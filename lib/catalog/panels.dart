import '../digital/display.dart';
import 'dsl.dart';

const panelNames = {
  Panel.segment: Tx('Седемсегментен LED дисплей', 'Seven-segment LED display'),
  Panel.matrix: Tx('Светодиодна матрица 4×4', '4×4 LED matrix'),
  Panel.lcd: Tx('LCD индикатор за две цифри', 'Two-digit LCD indicator'),
  Panel.oled: Tx('OLED графичен модул', 'OLED graphic module'),
};

List<bool> parallel(int command, {required bool power, bool write = false, bool data = false, int address = 0}) => [
  power,
  write,
  data,
  address.isOdd,
  address & 2 != 0,
  for (var i = 0; i < 4; i++) command & (1 << i) != 0,
];

int displayBits(Panel panel, Vals v) {
  final state = [0, 0, 0, 0], power = v['V'] == 1;
  if (!panel.memory) {
    panel.drive(state, [
      power,
      if (panel == Panel.segment) v['A'] == 1,
      for (var i = 0; i < (panel == Panel.segment ? 7 : 8); i++) v['D'].round() & (1 << i) != 0,
    ]);
  } else {
    void send(int word, {bool data = false, int address = 0}) {
      for (final edge in [false, true]) {
        panel.drive(state, parallel(word, power: power, write: edge, data: data, address: address));
      }
    }

    send(2);
    for (var i = 0; i < panel.width; i++) {
      send(v['D_$i'].round(), data: true, address: i);
    }
    send(v['K'].round());
  }
  return panel.visible(state);
}

final displayLessons = [
  for (final p0 in Panel.values)
    Entry(
      'cb.${p0.name}',
      Cat.combinational,
      Level.school,
      panelNames[p0]!,
      p0.memory
          ? const Tx(
              'При включване се изпраща команда 2, после се записват данните по адреси. Изберете последната команда и сравнете дисплея.',
              'Power-up sends command 2, then writes each address. Select the final command and compare the display.',
            )
          : const Tx(
              'Променете логическите нива на изводите и наблюдавайте светлината и сумарния ток.',
              'Change pin levels and observe the light pattern and total current.',
            ),
      tags: 'LED LCD OLED 7 сегмента дисплей индикация display matrix refresh',
      src: ['mano'],
      cond: p0.memory
          ? const Tx(
              'Собствен паралелен протокол. Нарастващ WR записва D3…D0. DC=1 избира данни на адрес A1A0, DC=0 команда. 0 изчиства, 1 гаси, 2 показва. Без модел на течния кристал или стареене.',
              'Custom parallel interface. Rising WR captures D3…D0. DC=1 writes address A1A0, DC=0 sends a command. 0 clears, 1 blanks, 2 shows. No crystal dynamics or ageing.',
            )
          : const Tx(
              'Идеални драйвери, 5 V, пад 2 V, отделни 330 Ω за всеки диод. Без общо ограничение на тока и без топлинен модел.',
              'Ideal drivers, 5 V, 2 V drop and separate 330 Ω per diode. No shared current limit or thermal model.',
            ),
      demos: [
        SceneDemo(
          [
            p('V', 'захранване 0/1', 'power 0/1', '', 1, 0, 1, integer: true),
            if (!p0.memory) ...[
              if (p0 == Panel.segment) p('A', 'общ анод (1) или катод (0)', 'common anode (1) or cathode (0)', '', 0, 0, 1, integer: true),
              p('D', 'код на изводите', 'pin code', '', p0 == Panel.segment ? 91 : 101, 0, p0 == Panel.segment ? 127 : 255, integer: true),
            ] else ...[
              for (var i = 0; i < p0.width; i++)
                p('D_$i', 'данни на адрес $i', 'data at address $i', '', [9.0, 6.0, 6.0, 9.0][i], 0, 15, integer: true),
              p('K', 'последна команда', 'last command', '', 2, 0, 2, integer: true),
            ],
          ],
          [
            o('M', 'маска на видимите елементи', 'visible mask', '', (v) => displayBits(p0, v).toDouble()),
            o('N', 'активни елементи', 'active elements', '', (v) => bitCount(v['M'].round()).toDouble()),
            if (!p0.memory) o('I', 'сумарен ток', 'total current', 'A', (v) => v['N'] * 3 / 330),
          ],
          (v) => [
            law('Изводи', 'Pins', null, p0.pins.join(' · '), p0.pins.join(' · ')),
            if (p0.memory)
              law(
                'Обновяване по фронт',
                'Edge refresh',
                null,
                p0 == Panel.lcd ? 'Адреси 0 и 1 са шестнадесетични символи.' : 'Адреси 0…3 са редове. D0 е лявата точка.',
                p0 == Panel.lcd ? 'Addresses 0 and 1 hold hexadecimal characters.' : 'Addresses 0…3 select rows. D0 is the left pixel.',
              )
            else
              st(
                'Ток на активните диоди',
                'Active diode current',
                'I = N (5 - 2) / 330',
                p0 == Panel.segment
                    ? 'Бит 0 е a. При общ анод ниско ниво включва сегмента.'
                    : 'Битове 0…3 избират ред с 1, битове 4…7 избират колона с 0.',
                p0 == Panel.segment ? 'Bit 0 is a. Common anode uses active-low drive.' : 'Bits 0…3 select a row high, bits 4…7 select a column low.',
              ),
          ],
          (s) {
            p0.paint(s.canvas, const Rect.fromLTWH(64, 46, 272, 170), s['M'].round());
            s.mid(
              p0.memory ? 'WR ↑  ·  D3 D2 D1 D0' : 'D = ${s['D'].round().toRadixString(2).padLeft(p0 == Panel.segment ? 7 : 8, '0')}',
              const Offset(200, 254),
              c: C.teal,
            );
          },
        ),
      ],
    ),
];
