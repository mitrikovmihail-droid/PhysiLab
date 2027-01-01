import 'kit.dart';
import 'supply.dart' show graetz;

const _ccm = Tx('Непрекъснат ток през бобината, малки пулсации.', 'Continuous inductor current, small ripple.');
const _smpl = Tx('Комутационните загуби и насищането на сърцевината не се моделират.', 'Switching losses and core saturation are not modelled.');

/// Средни стойности в края на преходния процес на преобразувател.
List<CalcStep> _conv(CircuitCtx c, String bg, String en, String f, double ideal) {
  final e = c.end, T = 1 / c.p('S1', 'f'), a = c.mean((t) => c.at('R1', t).u, e - 10 * T, e, 1200);
  final (lo, hi) = c.range((t) => c.at('R1', t).u, e - 10 * T, e);
  final (il, ih) = c.range((t) => c.at('L1', t).cur, e - 10 * T, e);
  final pin = -c.mean((t) => c.at('U', t).power, e - 10 * T, e, 2400), po = c.mean((t) => c.at('R1', t).power, e - 10 * T, e, 1200);
  return [
    c.st(bg, en, f, 'V', {'D': c.p('S1', 'D'), 'U_o': ideal}),
    say(
      'Изчислено от симулацията',
      'From the simulation',
      null,
      'Средно ${fq(a, 'V', 4)}, пулсации ${fq(hi - lo, 'V', 2)}.',
      'Average ${fq(a, 'V', 4)}, ripple ${fq(hi - lo, 'V', 2)}.',
    ),
    say(
      'Ток през бобината',
      'Inductor current',
      null,
      'От ${fq(z0(il, 1e-4), 'A', 3)} до ${fq(ih, 'A', 3)}.',
      'From ${fq(z0(il, 1e-4), 'A', 3)} to ${fq(ih, 'A', 3)}.',
    ),
    if (pin > 1e-9 && po <= pin * 1.02)
      say(
        'КПД',
        'Efficiency',
        r'η = \frac{P_o}{P_i}',
        '${fmt(min(1, po / pin) * 100, 3)} % – загубите са в диода и ключа.',
        '${fmt(min(1, po / pin) * 100, 3)} % – the losses are in the diode and the switch.',
      ),
  ];
}

Schematic _psu() => Schematic()
  ..add('U', 'vac', 2, 8, rot: 1, p: {'U': 230, 'f': 50})
  ..add('TR1', 'transformer', 8, 8, p: {'N1': 460, 'N2': 20, 'L1': 5, 'k': .9999, 'r1': 5, 'r2': .1})
  ..add('D1', 'diode', 14, 5, rot: 3)
  ..add('D2', 'diode', 21, 5, rot: 3)
  ..add('D3', 'diode', 14, 13, rot: 3)
  ..add('D4', 'diode', 21, 13, rot: 3)
  ..add('C1', 'elcap', 27, 9, rot: 1, p: {'C': 1e-3})
  ..add('DA1', 'regulator', 32, 2, p: {'Un': 5})
  ..add('C2', 'capacitor', 38, 9, rot: 1, p: {'C': 100e-6})
  ..add('R1', 'resistor', 43, 9, rot: 1, p: {'R': 25})
  ..wire('2,6 6,6')
  ..wire('2,10 6,10')
  ..wire('10,6 12,6 12,8 14,8')
  ..wire('14,7 14,8')
  ..wire('14,8 14,11')
  ..wire('10,10 18,10 18,8 21,8')
  ..wire('21,7 21,8')
  ..wire('21,8 21,11')
  ..wire('14,3 14,2 21,2')
  ..wire('21,3 21,2')
  ..wire('21,2 27,2')
  ..wire('27,2 27,7')
  ..wire('27,2 29,2')
  ..wire('14,15 14,16 21,16')
  ..wire('21,15 21,16')
  ..wire('21,16 27,16')
  ..wire('27,11 27,16')
  ..wire('32,4 32,16')
  ..wire('27,16 32,16')
  ..wire('32,16 38,16')
  ..wire('35,2 38,2')
  ..wire('38,2 38,7')
  ..wire('38,11 38,16')
  ..wire('38,2 43,2 43,7')
  ..wire('38,16 43,16 43,11');

Schematic _hbridge() => Schematic()
  ..add('U', 'vdc', 2, 8, rot: 1, p: {'U': 325})
  ..add('S1', 'pwm', 8, 5, rot: 1, p: {'f': 50, 'D': .5})
  ..add('S2', 'pwm', 20, 5, rot: 1, p: {'f': 50, 'D': .5, 'inv': 1})
  ..add('S3', 'pwm', 8, 11, rot: 1, p: {'f': 50, 'D': .5, 'inv': 1})
  ..add('S4', 'pwm', 20, 11, rot: 1, p: {'f': 50, 'D': .5})
  ..add('R1', 'resistor', 11, 8, p: {'R': 50, 'Rθ': .1})
  ..add('L1', 'inductor', 17, 8, p: {'L': .15, 'r': .01})
  ..wire('2,6 2,2 8,2')
  ..wire('8,2 8,3')
  ..wire('8,2 20,2 20,3')
  ..wire('8,7 8,8')
  ..wire('8,8 8,9')
  ..wire('20,7 20,8')
  ..wire('20,8 20,9')
  ..wire('8,8 9,8')
  ..wire('13,8 15,8')
  ..wire('19,8 20,8')
  ..wire('8,13 8,14')
  ..wire('20,13 20,14 8,14')
  ..wire('8,14 2,14 2,10');

final power = <Entry>[
  Entry(
    'pw.bridge',
    Cat.power,
    Level.school,
    const Tx('Мост на Грец', 'Bridge rectifier'),
    const Tx(
      'Четири диода насочват и двете полувълни в една посока през товара.',
      'Four diodes steer both half-waves in the same direction through the load.',
    ),
    part: 'diode',
    formula: r'U_{sr} = \frac{2 U_m}{π}',
    tags: 'двуполупериоден изправител full-wave graetz',
    src: ['mohan', 'aoe:9'],
    cond: const Tx('Диоди по Шокли, 300 K.', 'Shockley diodes, 300 K.'),
    limits: const Tx('Времето за възстановяване не се моделира.', 'Recovery time is not modelled.'),
    uses: const Tx('Захранващи блокове.', 'Power supplies.'),
    demos: [
      tran(
        'Без изглаждащ кондензатор',
        'Without a smoothing capacitor',
        () => graetz(12, 100),
        (q) => 2.5 / q('U', 'f'),
        (c) => _rect(c, false),
        knobs: const ['U.U', 'R1.R', 'U.f'],
        probes: const [Probe.u('U'), Probe.u('R1')],
      ),
      tran(
        'С изглаждащ кондензатор',
        'With a smoothing capacitor',
        () => graetz(12, 100, cap: 470e-6),
        (q) => 4 / q('U', 'f'),
        (c) => _rect(c, true),
        knobs: const ['C1.C', 'R1.R', 'U.U'],
        probes: const [Probe.u('U'), Probe.u('R1')],
        n: 4000,
      ),
    ],
  ),
  Entry(
    'pw.linear',
    Cat.power,
    Level.school,
    const Tx('Линеен стабилизатор', 'Linear regulator'),
    const Tx(
      'Поддържа постоянно изходно напрежение, като превръща излишъка в топлина.',
      'Holds a constant output voltage by turning the excess into heat.',
    ),
    part: 'regulator',
    formula: r'P = (U_{in} - U_{out}) I',
    tags: '7805 LDO dropout КПД',
    src: ['aoe:9'],
    cond: const Tx('Идеално регулиране с краен минимален пад.', 'Ideal regulation with a finite dropout.'),
    limits: const Tx('Топлинната и токовата защита не се моделират.', 'Thermal and current protection are not modelled.'),
    uses: const Tx('Малки захранвания с нисък шум.', 'Small low-noise supplies.'),
    demos: [
      dc(
        'Стабилизатор 5 V',
        '5 V regulator',
        () => Schematic()
          ..add('U', 'vdc', 2, 7, rot: 1, p: {'U': 12})
          ..add('DA1', 'regulator', 9, 3, p: {'Un': 5})
          ..add('R1', 'resistor', 16, 7, rot: 1, p: {'R': 25})
          ..wire('2,5 2,3 6,3')
          ..wire('12,3 16,3 16,5')
          ..wire('9,5 9,11')
          ..wire('2,9 2,11 9,11')
          ..wire('9,11 16,11 16,9'),
        knobs: const ['U.U', 'R1.R', 'DA1.Un', 'DA1.Udo'],
        steps: (c) => [
          if (c.p('U', 'U') == 0)
            const CalcStep(Tx('Без входна мощност КПД не е определен.', 'Efficiency is undefined without input power.'))
          else
            c.st(
              'КПД (без собствената консумация)',
              'Efficiency (without own consumption)',
              r'η = \frac{U_{R1}}{U}',
              '',
              {'η': c.env['U_R1']! / c.p('U', 'U')},
              'Колкото по-голяма е разликата, толкова повече се губи.',
              'The bigger the difference, the greater the loss.',
            ),
        ],
      ),
      tran(
        'Входно напрежение с пулсации',
        'Input with ripple',
        () => Schematic()
          ..add('U', 'vdc', 2, 5, rot: 1, p: {'U': 9})
          ..add('U2', 'vac', 2, 10, rot: 1, p: {'U': 1.5, 'f': 100})
          ..add('DA1', 'regulator', 9, 2, p: {'Un': 5})
          ..add('R1', 'resistor', 16, 7, rot: 1, p: {'R': 25})
          ..wire('2,3 2,2 6,2')
          ..wire('2,7 2,8')
          ..wire('12,2 16,2 16,5')
          ..wire('9,4 9,13')
          ..wire('2,12 2,13 9,13')
          ..wire('9,13 16,13 16,9'),
        (q) => 3 / q('U2', 'f'),
        (c) {
          final (lo, hi) = c.range((t) => c.at('DA1', t).v[0] - c.at('DA1', t).v[1], 0, c.end);
          final (a, b) = c.range((t) => c.at('R1', t).u, 0, c.end);
          return [
            say('Вход', 'Input', null, 'От ${fq(lo, 'V', 3)} до ${fq(hi, 'V', 3)}.', 'From ${fq(lo, 'V', 3)} to ${fq(hi, 'V', 3)}.'),
            say('Изход', 'Output', null, 'От ${fq(a, 'V', 3)} до ${fq(b, 'V', 3)}.', 'From ${fq(a, 'V', 3)} to ${fq(b, 'V', 3)}.'),
            say('Условие за стабилизация', 'Regulation condition', r'U_{in} ≥ U_{out} + U_{do}'),
          ];
        },
        knobs: const ['U.U', 'U2.U', 'DA1.Un'],
        probes: const [
          Probe.u('DA1', label: 'u(IN)'),
          Probe.u('R1'),
        ],
      ),
    ],
  ),
  Entry(
    'pw.buck',
    Cat.power,
    Level.university,
    const Tx('Импулсен понижаващ преобразувател', 'Buck converter (switching regulator)'),
    const Tx(
      'Ключът подава импулси, а бобината и кондензаторът ги изглаждат. Изходното напрежение се определя от запълването.',
      'The switch delivers pulses which the inductor and capacitor smooth. The output is set by the duty cycle.',
    ),
    part: 'pwm',
    formula: r'U_{out} = D U_{in}',
    tags: 'импулсен стабилизатор DC-DC ШИМ step-down switching',
    src: ['mohan', 'aoe:9'],
    cond: _ccm,
    limits: _smpl,
    uses: const Tx('Компютри, зарядни устройства.', 'Computers, chargers.'),
    demos: [
      tran(
        'Понижаване от 12 V',
        'Stepping down from 12 V',
        () => loop(
          const Ser([
            El('S1', 'pwm', {'f': 50e3, 'D': .42}),
            Par([
              El('D1', 'schottky', {}, true),
              Ser([
                El('L1', 'inductor', {'L': 100e-6, 'r': .02}),
                Par([
                  El('C1', 'capacitor', {'C': 47e-6}),
                  El('R1', 'resistor', {'R': 5}),
                ]),
              ]),
            ]),
          ]),
          p: const {'U': 12},
        ),
        (q) => 60 / q('S1', 'f'),
        (c) => _conv(c, 'Идеално изходно напрежение', 'Ideal output voltage', r'U_o = D U', c.p('S1', 'D') * c.p('U', 'U')),
        knobs: const ['S1.D', 'R1.R', 'L1.L', 'C1.C'],
        probes: const [Probe.u('R1'), Probe.i('L1')],
        n: 6000,
      ),
    ],
  ),
  Entry(
    'pw.boost',
    Cat.power,
    Level.university,
    const Tx('Повишаващ и инвертиращ DC–DC преобразувател', 'Boost and inverting DC–DC converters'),
    const Tx(
      'Бобината натрупва енергия при затворен ключ и я отдава към изхода при отворен. Така напрежението може да се повиши.',
      'The inductor stores energy while the switch is closed and releases it to the output when it opens. This way the voltage can be raised.',
    ),
    part: 'pwm',
    formula: r'U_{out} = \frac{U_{in}}{1 - D}',
    tags: 'DC-DC step-up buck-boost повишаващ',
    src: ['mohan', 'aoe:9'],
    cond: _ccm,
    limits: _smpl,
    uses: const Tx('Устройства с батерия, LED драйвери, слънчеви системи.', 'Battery devices, LED drivers, solar systems.'),
    demos: [
      tran(
        'Повишаване от 5 V',
        'Stepping up from 5 V',
        () => loop(
          const Ser([
            El('L1', 'inductor', {'L': 100e-6, 'r': .02}),
            Par([
              El('S1', 'pwm', {'f': 50e3, 'D': .58}),
              Ser([
                El('D1', 'schottky', {}),
                Par([
                  El('C1', 'capacitor', {'C': 47e-6}),
                  El('R1', 'resistor', {'R': 30}),
                ]),
              ]),
            ]),
          ]),
          p: const {'U': 5},
        ),
        (q) => 150 / q('S1', 'f'),
        (c) => _conv(c, 'Идеално изходно напрежение', 'Ideal output voltage', r'U_o = \frac{U}{1 - D}', c.p('U', 'U') / (1 - c.p('S1', 'D'))),
        knobs: const ['S1.D', 'R1.R', 'L1.L', 'C1.C'],
        probes: const [Probe.u('R1'), Probe.i('L1')],
        n: 9000,
        alignKnownEdges: true,
      ),
      tran(
        'Инвертиращ преобразувател',
        'Inverting converter',
        () => loop(
          const Ser([
            El('S1', 'pwm', {'f': 50e3, 'D': .5}),
            Par([
              El('L1', 'inductor', {'L': 100e-6, 'r': .02}),
              Ser([
                El('D1', 'schottky', {}, true),
                Par([
                  El('C1', 'capacitor', {'C': 47e-6}),
                  El('R1', 'resistor', {'R': 20}),
                ]),
              ]),
            ]),
          ]),
          p: const {'U': 9},
        ),
        (q) => 150 / q('S1', 'f'),
        (c) => _conv(
          c,
          'Идеално изходно напрежение',
          'Ideal output voltage',
          r'U_o = -U \frac{D}{1 - D}',
          -c.p('U', 'U') * c.p('S1', 'D') / (1 - c.p('S1', 'D')),
        ),
        knobs: const ['S1.D', 'R1.R', 'L1.L'],
        probes: const [Probe.u('R1'), Probe.i('L1')],
        n: 9000,
        alignKnownEdges: true,
      ),
    ],
  ),
  Entry(
    'pw.acdc',
    Cat.power,
    Level.university,
    const Tx('AC–DC захранващ блок', 'AC–DC power supply'),
    const Tx(
      'Четири стъпала: трансформатор, мост, изглаждащ кондензатор и стабилизатор.',
      'Four stages: transformer, bridge, smoothing capacitor and regulator.',
    ),
    formula: r'U_2 = U_1 \frac{N_2}{N_1}',
    tags: 'адаптер токоизправител adapter power supply',
    src: ['aoe:9'],
    cond: const Tx('Модели на отделните компоненти, 300 K.', 'Models of the individual components, 300 K.'),
    limits: const Tx('Насищането на трансформатора не се моделира.', 'Transformer saturation is not modelled.'),
    uses: const Tx('Битова електроника.', 'Consumer electronics.'),
    demos: [
      tran(
        'Пълна схема',
        'Complete circuit',
        _psu,
        (q) => 4 / q('U', 'f'),
        (c) {
          final e = c.end;
          final (lo, hi) = c.range((t) => c.at('C1', t).u, e - 2 / c.p('U', 'f'), e);
          final o = c.mean((t) => c.at('R1', t).u, e - 1 / c.p('U', 'f'), e);
          return [
            c.st('Вторично напрежение (идеално)', 'Secondary voltage (ideal)', r'U_2 = U \frac{N_2}{N_1}', 'V', {
              'N_1': c.p('TR1', 'N1'),
              'N_2': c.p('TR1', 'N2'),
              'U_2': c.p('U', 'U') * c.p('TR1', 'N2') / c.p('TR1', 'N1'),
            }),
            say(
              'След моста и кондензатора',
              'After the bridge and capacitor',
              null,
              'От ${fq(lo, 'V', 3)} до ${fq(hi, 'V', 3)}.',
              'From ${fq(lo, 'V', 3)} to ${fq(hi, 'V', 3)}.',
            ),
            say('Стабилизиран изход', 'Regulated output', null, fq(o, 'V', 4), fq(o, 'V', 4)),
          ];
        },
        knobs: const ['R1.R', 'C1.C', 'TR1.N2'],
        probes: const [
          Probe.u('TR1', pins: (2, 3), label: 'u(TR1)'),
          Probe.u('C1'),
          Probe.u('R1'),
        ],
        n: 5000,
      ),
    ],
  ),
  Entry(
    'pw.inverter',
    Cat.power,
    Level.university,
    const Tx('Инвертор', 'Inverter'),
    const Tx(
      'Четири ключа обръщат посоката на тока през товара и създават променливо напрежение от постоянно.',
      'Four switches reverse the current through the load and create AC from DC.',
    ),
    part: 'pwm',
    formula: r'U_1 = \frac{4 U}{π}',
    tags: 'H-мост DC-AC ШИМ синус H-bridge SPWM',
    src: ['mohan'],
    cond: const Tx('Идеални ключове без мъртво време.', 'Ideal switches without dead time.'),
    limits: _smpl,
    uses: const Tx('Соларни системи, UPS, електромобили.', 'Solar systems, UPS, electric vehicles.'),
    demos: [
      tran(
        'Правоъгълен инвертор с RL товар',
        'Square-wave inverter with an RL load',
        _hbridge,
        (q) => 3 / q('S1', 'f'),
        (c) {
          final u = c.p('U', 'U'),
              w = 2 * pi * c.p('S1', 'f'),
              z = sqrt(sq(c.p('R1', 'R')) + sq(w * c.p('L1', 'L'))),
              v = {'U_1': 4 * u / pi, 'ω': w, 'f': c.p('S1', 'f'), 'I_1': 4 * u / pi / z};
          return [
            c.st(
              'Амплитуда на първия хармоник',
              'Fundamental amplitude',
              r'U_1 = \frac{4 U}{π}',
              'V',
              v,
              'Правоъгълното напрежение съдържа и нечетни хармоници.',
              'The square wave also contains odd harmonics.',
            ),
            c.st('Кръгова честота', 'Angular frequency', r'ω = 2π f', 'rad/s', v),
            c.st(
              'Амплитуда на първия хармоник на тока',
              'Fundamental current amplitude',
              r'I_1 = \frac{U_1}{\sqrt{R_1^2 + (ω L_1)^2}}',
              'A',
              v,
              'Бобината изглажда тока.',
              'The inductor smooths the current.',
            ),
          ];
        },
        knobs: const ['R1.R', 'L1.L', 'U.U'],
        probes: const [
          Probe.i('L1', scale: 50, label: 'i·50'),
          Probe.u('S3'),
        ],
      ),
      SceneDemo(
        [
          p('U_d', 'постоянно напрежение', 'DC voltage', 'V', 325, 24, 400),
          p('m', 'дълбочина на модулация', 'modulation index', '', .9, .1, 1),
          p('N', 'импулси за период', 'pulses per period', '', 15, 9, 41, integer: true),
          p('f', 'изходна честота', 'output frequency', 'Hz', 50, 10, 100),
        ],
        [
          o('U_1', 'амплитуда на изхода', 'output amplitude', 'V', (v) => v['m'] * v['U_d']),
          o('U', 'ефективна стойност', 'RMS value', 'V', (v) => v['U_1'] / sqrt(2)),
          o('f_c', 'честота на комутация', 'switching frequency', 'Hz', (v) => v['N'] * v['f']),
        ],
        (v) => [
          st('Амплитуда на първия хармоник', 'Fundamental amplitude', r'U_1 = m U_d'),
          st('Ефективна стойност', 'RMS value', r'U = \frac{U_1}{\sqrt{2}}'),
          st('Честота на комутация', 'Switching frequency', r'f_c = N f'),
        ],
        (s) {
          final n = s['N'].round(), m = s['m'];
          double tri(double x) => 1 - 4 * ((x * n) % 1 - .5).abs();
          final a = s.plot(const Rect.fromLTWH(40, 25, 340, 85), 0, 1, -1.1, 1.1, x: 't/T');
          a.fn(tri, C.dim, w: 1, n: 900);
          a.fn((x) => m * sin(2 * pi * x), C.yellow, w: 2);
          final b = s.plot(const Rect.fromLTWH(40, 145, 340, 115), 0, 1, -1.15 * s['U_d'], 1.15 * s['U_d'], y: 'u, V');
          double out(double x) {
            final r = m * sin(2 * pi * x), c = tri(x);
            return ((r > c ? 1 : 0) - (-r > c ? 1 : 0)) * s['U_d'];
          }

          b.fn(out, C.teal, w: 1.4, n: 1400);
          b.fn((x) => s['U_1'] * sin(2 * pi * x), C.yellow, w: 2);
          final x = cyc(s.t, 8) / 8;
          a.vline(x, C.red);
          b.vline(x, C.red);
          s.caption(tr('Ширината на импулсите следва синусоидата', 'The pulse width follows the sine wave'));
        },
        title: const Tx('Синусоидална ШИМ', 'Sinusoidal PWM'),
      ),
    ],
  ),
];

List<CalcStep> _rect(CircuitCtx c, bool cap) {
  final e = c.end, T = 1 / c.p('U', 'f'), um = c.p('U', 'U') * sqrt(2), av = c.mean((t) => c.at('R1', t).u, e - T, e, 2000);
  final (lo, hi) = c.range((t) => c.at('R1', t).u, e - T, e);
  return [
    c.st('Амплитуда на входа', 'Input amplitude', r'U_m = \sqrt{2} U', 'V', {'U_m': um}),
    if (!cap)
      c.st('Средна стойност за идеални диоди', 'Average for ideal diodes', r'U_{sr} = \frac{2 U_m}{π}', 'V', {'U_m': um, 'U_sr': 2 * um / pi}),
    say(
      'Средно напрежение върху товара',
      'Average load voltage',
      null,
      '${fq(av, 'V', 3)}. Токът винаги минава през два диода.',
      '${fq(av, 'V', 3)}. The current always passes through two diodes.',
    ),
    if (cap)
      say(
        'Пулсации',
        'Ripple',
        r'ΔU ≈ \frac{I}{2 f C}',
        'Измерени: ${fq(hi - lo, 'V', 3)}. Приближението ги надценява.',
        'Measured: ${fq(hi - lo, 'V', 3)}. The approximation overestimates them.',
      ),
  ];
}
