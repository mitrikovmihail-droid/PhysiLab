import '../digital/logic.dart';
import '../digital/packages.dart';
import 'compact.dart';
import 'draw.dart';
import 'kit.dart';

const _cond =
    'Идеални нива 0 и 1. Паметта започва от 0, докато при истински чип началното ѝ състояние е неопределено.|Ideal levels 0 and 1. Memory starts at 0, while in a real chip its initial state is undefined.';
const _z = ' Когато Z = 1, изходите са изключени и показаната 0 не е ниво.| When Z = 1 the outputs are disconnected and the shown 0 is not a level.';

/// Сценарий: стъпки, разделени с „;“. `X=1` задава вход, `D:5` – група D0…Dn
/// като число, `CLK^` – импулс 0→1→0, `CLK^3` – три импулса, `CLKv` – 1→0→1.
List<Map<String, bool>> icScript(List<String> inputs, String text) {
  final names = {for (final i in inputs) i.replaceFirst(RegExp(r'^\d+-'), ''): i};
  final steps = <Map<String, bool>>[];
  for (final part in text.split(';')) {
    final now = <String, bool>{};
    for (final w in part.trim().split(RegExp(r'\s+')).where((w) => w.isNotEmpty)) {
      final pulse = RegExp(r'^(.+?)([v^])(\d*)$').firstMatch(w);
      if (pulse != null && names.containsKey(pulse[1])) {
        final n = names[pulse[1]]!, up = pulse[2] == '^';
        for (var i = 0; i < (int.tryParse(pulse[3]!) ?? 1); i++) {
          steps
            ..add({...now, n: up})
            ..add({n: !up});
          now.clear();
        }
        continue;
      }
      final bus = w.split(':');
      if (bus.length == 2) {
        final m = [
          for (final k in names.keys)
            if (k.startsWith(bus[0]) && int.tryParse(k.substring(bus[0].length)) != null) k,
        ]..sort((a, b) => int.parse(a.substring(bus[0].length)).compareTo(int.parse(b.substring(bus[0].length))));
        if (m.isEmpty) throw ArgumentError(w);
        for (final (i, k) in m.indexed) {
          now[names[k]!] = int.parse(bus[1]) >> i & 1 == 1;
        }
        continue;
      }
      final cut = w.lastIndexOf('=');
      now[names[w.substring(0, cut)] ?? (throw ArgumentError(w))] = w.endsWith('1');
    }
    if (now.isNotEmpty) steps.add(now);
  }
  return steps;
}

/// Страница за един корпус. [bus] са изходи, които се четат и като число.
Entry _ic(
  String id,
  String name,
  String what,
  String formula,
  String script, {
  String cond = _cond,
  String bus = '',
  bool z = false,
  String? limits,
  String tags = '',
  List<Demo> more = const [],
}) {
  final p = packages.singleWhere((p) => p.id == id);
  final (nb, ne) = _two(name);
  final (wb, we) = _two(what);
  final (cb, ce) = _two(cond);
  final (zb, ze) = _two(z ? _z : '|');
  final (db, de) = switch (id) {
    '74HC160' => ('Nexperia 74HC160 Rev. 4', 'Nexperia 74HC160 Rev. 4'),
    '74HC189' => ('TI D2684 (1982)', 'TI D2684 (1982)'),
    _ => _two(p.doc.isEmpty ? 'няма достъпен паспорт|no data sheet available' : 'TI ${p.doc}|TI ${p.doc}'),
  };
  final sample = p.build(), gates = sample.gates.every((g) => g.kind != GateKind.block);
  List<Map<String, bool>> all() => [
    // Всеки канал показва различна комбинация, а с времето минава през всички.
    for (var k = 0; k < 1 << sample.gates.first.ins.length; k++)
      {
        for (final (i, g) in sample.gates.indexed)
          for (final (j, n) in g.ins.indexed) n: (k + i) >> j & 1 == 1,
      },
  ];
  return en(
    'ics.${id.toLowerCase()}',
    Cat.ics,
    Level.university,
    '$id – $nb|$id – $ne',
    '$wb|$we',
    '$cb$zb|$ce$ze',
    limits: limits ?? 'Идеален логически модел. За токове, прагове и закъснения използвайте паспорта на конкретния корпус.|Ideal logic model. Consult the specific device data sheet for currents, thresholds and delays.',
    src: 'mano aoe',
    formula: formula,
    tags: '$id корпус DIP изводи pinout логическа ИС $tags',
    demos: [
      LogicDemo(
        const Tx('Работа на схемата', 'The chip at work'),
        p.build,
        clocked: true,
        table: false,
        script: gates ? all() : icScript(sample.inputs, script),
        steps: (c) {
          String l(List<String> n) => n.map((e) => '$e = ${c[e] ? 1 : 0}').join(', ');
          final b = bus.isEmpty ? <String>[] : [for (final n in bus.split(' ')) c.outputs.firstWhere((o) => o == n || o.endsWith('-$n'))];
          return [
            law('Правило', 'Rule', formula, wb, we),
            law(
              'Изводи',
              'Pins',
              null,
              'Числото преди името е номерът на извода. ${p.power}. Документ: $db.',
              'The number before the name is the pin number. ${p.power}. Document: $de.',
            ),
            law('Входове', 'Inputs', null, l(c.inputs), l(c.inputs)),
            law(
              'Изходи',
              'Outputs',
              null,
              '${l(c.outputs)}${b.isEmpty ? '' : '. Число: ${c.number(b)}'}',
              '${l(c.outputs)}${b.isEmpty ? '' : '. Number: ${c.number(b)}'}',
            ),
          ];
        },
      ),
      ...more,
    ],
  );
}

(String, String) _two(String s) {
  final i = s.indexOf('|');
  return (s.substring(0, i), s.substring(i + 1));
}

/// Генератор с един И-НЕ тригер на Шмит, резистор и кондензатор.
SceneDemo _schmitt(double u, double hi, double lo) => sc(
  '''
  U|захранване|supply|V|$u|2|15
  a|горен праг (дял от U)|upper threshold (fraction of U)||$hi|0.5|0.8
  b|долен праг (дял от U)|lower threshold (fraction of U)||$lo|0.2|0.45
  R|резистор|resistor|kΩ|100|1|1000|log
  C|кондензатор|capacitor|nF|10|0.1|10000|log''',
  r'''
  h|хистерезис|hysteresis|V|(a - b) U
  T|период на генератора|oscillator period|s|R C \ln \frac{a (1 - b)}{b (1 - a)}|Свободният вход държи 1; кондензаторът се зарежда и разрежда между двата прага.|The spare input is held at 1; the capacitor charges and discharges between the thresholds.
  f|честота|frequency|Hz|\frac{1}{T}''',
  title: 'Генератор с хистерезис|Hysteresis oscillator',
  draw: (s) {
    final a = s['a'], b = s['b'], t1 = log((1 - b) / (1 - a)), t2 = log(a / b), T = t1 + t2;
    double v(double x) {
      final q = x % T;
      return q < t1 ? 1 - (1 - b) * exp(-q) : a * exp(-(q - t1));
    }

    timeline(
      s,
      [
        (tr('U_C, праг − … +', 'U_C, − … + level'), C.teal, (t) => (v(t) - b) / (a - b)),
        (tr('изход', 'output'), C.orange, (x) => x % T < t1 ? 1 : 0),
      ],
      3 * T,
      unit: 'RC',
    );
    vals(s, ['h', 'T', 'f']);
  },
);

/// Аналогов ключ с крайно съпротивление.
SceneDemo _ron(double def, double lo, double hi) => sc(
  '''
  U_i|входно напрежение|input voltage|V|3|-10|10
  R_n|съпротивление на ключа|switch resistance|Ω|$def|$lo|$hi|log
  R_L|товар|load|kΩ|10|0.1|1000|log
  C|капацитет на изхода|output capacitance|pF|50|5|1000|log''',
  r'''
  U_o|изход при включен канал|output with the channel on|V|U_i \frac{R_L}{R_L + R_n}
  δ|загуба на сигнал|signal loss||\frac{R_n}{R_L + R_n}
  f|гранична честота|cut-off frequency|Hz|\frac{R_n + R_L}{2 π R_n R_L C}|Сигналът трябва да остава между двете захранвания.|The signal must stay between the two supplies.''',
  title: 'Съпротивление на канала|Channel resistance',
  x: 'R_L',
  y: 'U_o',
);

/// Едновибратор: поредица от импулси и отговорът му.
Entry _mono(
  String id,
  String title,
  String what,
  String cond,
  String k, {
  required bool retrigger,
  required String doc,
  String? limits,
  String tags = '',
  double r = 100,
  double c = 100,
}) {
  final (tb, te) = _two(title);
  final ttl121 = id == '74121';
  // Retain the old upper slider bound so a saved invalid value is not silently
  // clamped on import. Only the manufacturer-supported domain yields results.
  final ttlDomain = DomainRule(
    const Tx('SN74121 изисква R = 2–40 kΩ и C = 10 pF–10 µF.', 'SN74121 requires R = 2–40 kΩ and C = 10 pF–10 µF.'),
    (v, _) => v['R'] >= 2000 && v['R'] <= 40000 && v['C'] >= 1e-11 && v['C'] <= 1e-5,
  );
  return en(
    'ics.${id.toLowerCase()}',
    Cat.ics,
    Level.university,
    '$id – $tb|$id – $te',
    what,
    cond,
    limits: limits ?? 'Коефициентът важи за достатъчно голям C; за малък C се ползва графиката в паспорта.|The factor holds for a large enough C; for small C use the data-sheet graph.',
    src: 'aoe',
    formula: 't_w = $k R C',
    tags: '$id едновибратор one-shot monostable импулс $tags',
    demos: [
      sc(
        '''
        R|резистор|resistor|kΩ|$r|${ttl121 ? 2 : 5}|1000|log
        C|кондензатор|capacitor|nF|$c|10|10000|log
        T|време между двата пуска|time between the two triggers|ms|3|0.1|1000|log''',
        '''
        t_w|широчина на един импулс|single pulse width|s|$k R C|Документ: TI $doc.|Document: TI $doc.
        t_o|обща продължителност след двата пуска|total high time after both triggers|s|=''',
        domains: ttl121 ? {'t_w': ttlDomain, 't_o': ttlDomain} : const {},
        fn: {'t_o': (v) => v['T'] >= v['t_w'] ? 2 * v['t_w'] : (retrigger ? v['T'] + v['t_w'] : v['t_w'] * 1.0)},
        draw: (s) {
          final w = s['t_w'];
          if (!w.isFinite) {
            s.text(tr('Извън областта на SN74121: R = 2–40 kΩ', 'Outside SN74121 model domain: R = 2–40 kΩ'), const Offset(195, 100), align: 0, c: C.yellow);
            s.text(tr('SN74121 извън обхвата на R или C', 'SN74121 R or C out of range'), const Offset(195, 100), align: 0, c: C.yellow);
          }
          final T = s['T'], span = (T + w) * 1.4, a = span * .08;
          double q(double t) {
            final x = t - a;
            if (x < 0) return 0;
            if (x < w) return 1;
            return (retrigger || T >= w) && x >= T && x < T + w ? 1 : 0;
          }

          double cap(double t) {
            if (q(t) == 0) return .08;
            final x = t - a, z = (retrigger || T >= w) && x >= T ? x - T : x;
            return .08 + .8 * z / w;
          }

          timeline(
            s,
            [
              (tr('пуск', 'trigger'), C.orange, (t) => (t >= a && t < a + span * .02) || (t >= a + T && t < a + T + span * .02) ? 1 : 0),
              ('U_C', C.dim, cap),
              ('Q', C.green, q),
              ('/Q', C.red, (t) => 1 - q(t)),
            ],
            span,
            unit: 's',
          );
          s.text(
            T >= w
                ? tr('два отделни импулса', 'two separate pulses')
                : (retrigger ? tr('вторият пуск удължава', 'second trigger extends') : tr('вторият пуск се пренебрегва', 'second trigger ignored')),
            const Offset(390, 14),
            align: 1,
            c: C.yellow,
          );
          vals(s, ['t_w', 't_o']);
        },
      ),
    ],
  );
}

const _lcd = 'Течните кристали се управляват само с променливо напрежение.|Liquid crystals must be driven with alternating voltage only.';

/// PhysiLab 3.1 · предложения 326–412.
final v31Ics = <Entry>[
  _ic(
    '74HC03',
    '4 × И-НЕ с отворен дрейн|quad NAND, open drain',
    'Изходът само дърпа към маса. За ниво 1 трябва външен резистор, а няколко изхода могат да се свържат заедно.|The output only pulls to ground. Level 1 needs an external resistor, and several outputs may be tied together.',
    r'Y = \bar{A B}',
    '',
    cond: 'Показаната 1 означава отпуснат изход с издърпващ резистор към плюса.|The shown 1 means a released output with a pull-up resistor.',
    tags: 'open drain pull-up',
  ),
  _ic(
    '74HC05',
    '6 × НЕ с отворен дрейн|hex inverter, open drain',
    'Шест инвертора, които само дърпат към маса. Свързани изходи образуват жично И.|Six inverters that only pull to ground. Tied outputs form a wired AND.',
    r'Y = \bar{A}',
    '',
    cond: 'Показаната 1 означава отпуснат изход с издърпващ резистор към плюса.|The shown 1 means a released output with a pull-up resistor.',
    tags: 'open drain',
  ),
  _ic(
    '74HC11',
    '3 × И с три входа|triple 3-input AND',
    'Изходът е 1 само ако и трите входа са 1.|The output is 1 only if all three inputs are 1.',
    r'Y = A B C',
    '',
  ),
  _ic(
    '74HC21',
    '2 × И с четири входа|dual 4-input AND',
    'Изходът е 1 само ако и четирите входа са 1.|The output is 1 only if all four inputs are 1.',
    r'Y = A B C D',
    '',
  ),
  _ic(
    '74HC27',
    '3 × ИЛИ-НЕ с три входа|triple 3-input NOR',
    'Изходът е 1 само ако и трите входа са 0.|The output is 1 only if all three inputs are 0.',
    r'Y = \bar{A + B + C}',
    '',
  ),
  _ic(
    '74LS47',
    'дешифратор за 7 сегмента, общ анод|7-segment decoder, common anode',
    'Превръща двоична цифра в сегменти. Изходите са активно ниски и с отворен колектор – за индикатор с общ анод.|Turns a binary digit into segments. Outputs are active-low open-collector, for a common-anode display.',
    r'\v{/a … /g} = f(DCBA)',
    '/LT=1 /RBI=1 /BI=1; A=1; A=0 B=1; A=1; A=0 B=0 C=1; A=1; A=0 B=1; A=1; A=0 B=0 C=0 D=1; A=1; /LT=0; /LT=1 A=0 D=0 /RBI=0',
    limits: 'Модел SN74LS47. Извод 4 е представен като вход BI и отделно показание RBO. Няма обща двупосочна линия или електрически модел на AiP74HC47.|SN74LS47 model. Pin 4 is shown as BI input and separate RBO indication. A shared bidirectional line and AiP74HC47 electrical behavior are not modeled.',
    tags: '74HC47 7447 общ анод',
  ),
  _ic(
    '74HC73',
    '2 × JK тригер|dual JK flip-flop',
    'Сменя състоянието при спадащ фронт. J = K = 1 обръща изхода, /R = 0 нулира веднага.|Changes on the falling edge. J = K = 1 toggles the output, /R = 0 resets at once.',
    r'Q_{n+1} = J \bar{Q} + \bar{K} Q',
    '/1R=1 /2R=1 1J=1 2J=1 2K=1; 1CLK^ 2CLK^; 1K=1 1CLK^2 2CLK^; 1J=0 1CLK^; /2R=0',
  ),
  _ic(
    '74HC85',
    '4-битов компаратор|4-bit comparator',
    'Сравнява две числа. При равенство решават входовете за каскада от по-младшия чип.|Compares two numbers. If equal, the cascade inputs from the lower chip decide.',
    r'A > B, A = B, A < B',
    'I(A=B)=1 A:5 B:3; B:5; B:9; A:9 I(A=B)=0 I(A>B)=1; I(A>B)=0 I(A<B)=1; A:15',
  ),
  _mono(
    '74121',
    'едновибратор без повторно пускане|non-retriggerable one-shot',
    'Валиден фронт задейства импулс с приблизителна широчина, определена от външните R и C. Нов пуск по време на импулса не го изменя.|A valid edge triggers a pulse of approximate width set by external R and C. Another trigger during the pulse does not change it.',
    'Един канал, TTL 5 V. A1/A2: спадащ фронт при B=1 и другия A=1 (или двата A едновременно); B: нарастващ фронт при поне един A=0. Сцената предполага валидни пускове.|Single channel, TTL 5 V. A1/A2: falling edge with B=1 and the other A=1 (or both A inputs falling together); B: rising edge with at least one A=0. The scene assumes valid triggers.',
    r'\ln(2)',
    retrigger: false,
    doc: 'SDLS042A',
    limits: 'Модел на TTL SN74121 (TI SDLS042, стр. 1): външен R 2–40 kΩ, C 10 pF–10 µF. Формулата е учебно приближение, не гаранция за точност. Извън областта резултатите не се изчисляват. Няма модел на 74HC121.|TTL SN74121 model (TI SDLS042, p. 1): external R 2–40 kΩ, C 10 pF–10 µF. The formula is a teaching approximation, not a guaranteed accuracy. Results are unavailable outside this domain. No 74HC121 model.',
    tags: '74HC121 SN74121',
    r: 20,
  ),
  _mono(
    '74HC123',
    '2 × едновибратор с повторно пускане|dual retriggerable one-shot',
    'Нов пуск по време на импулса го удължава. Нулирането го прекъсва.|A new trigger during the pulse extends it. Reset ends it.',
    'Захранване 4,5 V; всеки канал има свои R и C.|4.5 V supply; each channel has its own R and C.',
    '0.45',
    retrigger: true,
    doc: 'SCHS142F',
  ),
  _ic(
    '74HC125',
    '4 × буфер с трето състояние|quad tri-state buffer',
    'При /OE = 0 изходът повтаря входа. При /OE = 1 се изключва и не пречи на общата шина.|With /OE = 0 the output follows the input. With /OE = 1 it disconnects and leaves the bus free.',
    r'\v{/OE} = 0 ⇒ Y = A',
    '1A=1 2A=1 3A=0 4A=1; /1OE=1; /2OE=1 2A=0; /1OE=0; 1A=0; /2OE=0',
    z: true,
    tags: 'three state',
  ),
  _ic(
    '74HC132',
    '4 × И-НЕ с тригер на Шмит|quad Schmitt NAND',
    'И-НЕ с два различни прага на входа. Бавен или шумен сигнал дава чист фронт.|A NAND with two different input thresholds. A slow or noisy signal gives a clean edge.',
    r'Y = \bar{A B}',
    '',
    more: [_schmitt(5, .55, .35)],
    tags: 'хистерезис генератор',
  ),
  _ic(
    '74HC138',
    'дешифратор 3 → 8|3-to-8 decoder',
    'Адресът избира един от осемте изхода. Избраният е 0, останалите са 1.|The address selects one of eight outputs. The selected one is 0, the rest are 1.',
    r'\v{/Y}_n = 0 ⇔ n = A_2 A_1 A_0',
    'E3=1 A:0; A:1; A:2; A:3; A:4; A:5; A:6; A:7; /E1=1; /E1=0 E3=0',
    tags: 'адрес избор на чип',
  ),
  _ic(
    '74HC139',
    '2 × дешифратор 2 → 4|dual 2-to-4 decoder',
    'Два независими дешифратора с активно ниски изходи.|Two independent decoders with active-low outputs.',
    r'\v{/Y}_n = 0 ⇔ n = A_1 A_0',
    '1A:0 2A:3; 1A:1 2A:2; 1A:2 2A:1; 1A:3 2A:0; /1E=1; /2E=1',
  ),
  _ic(
    '74HC147',
    'приоритетен шифратор 10 → 4|10-to-4 priority encoder',
    'Дава кода на най-големия активен вход. Входовете и кодът са активно ниски, а нула има, когато никой не е активен.|Gives the code of the highest active input. Inputs and code are active-low; zero means none is active.',
    r'\v{/Y} = \bar{max(n)}',
    '/I:511; /I3=0; /I7=0; /I9=0; /I9=1 /I7=1; /I3=1',
    tags: 'клавиатура BCD',
  ),
  _ic(
    '74HC148',
    'приоритетен шифратор 8 → 3|8-to-3 priority encoder',
    'Дава номера на най-старшия активен вход. /EO и /EI позволяват каскадно свързване.|Gives the number of the highest active input. /EO and /EI allow cascading.',
    r'\v{/A} = \bar{max(n)}',
    '/I:255 /EI=0; /I2=0; /I6=0; /I7=0; /I:254; /EI=1',
  ),
  _ic(
    '74HC151',
    'мултиплексор 8 : 1|8-to-1 multiplexer',
    'Адресът избира кой вход да се появи на изхода. Вторият изход е обърнат.|The address selects which input appears at the output. The second output is inverted.',
    r'Y = I_{S}',
    'I:178; S:1; S:2; S:3; S:4; S:5; S:6; S:7; /E=1',
  ),
  _ic(
    '74HC153',
    '2 × мултиплексор 4 : 1|dual 4-to-1 multiplexer',
    'Два мултиплексора с общ адрес и отделно разрешаване.|Two multiplexers with a common address and separate enables.',
    r'Y = I_{S}',
    '1I:6 2I:12; S:1; S:2; S:3; /1E=1; /2E=1',
  ),
  _ic(
    '74HC157',
    '4 × мултиплексор 2 : 1|quad 2-to-1 multiplexer',
    'Един общ избор превключва четири линии. При забрана изходите стават 0, а не се изключват.|One select switches four lines. When disabled the outputs become 0, they do not disconnect.',
    r'Y = \bar{S} I_0 + S I_1',
    '1I0=1 2I1=1 3I0=1 4I1=1; S=1; S=0; /E=1',
  ),
  _ic(
    '74HC160',
    'десетичен синхронен брояч|synchronous decade counter',
    'Брои от 0 до 9. /MR нулира веднага, а зареждането чака фронт.|Counts from 0 to 9. /MR clears at once, loading waits for an edge.',
    r'N_{n+1} = (N + 1) \t{ mod } 10',
    '/MR=1 /LOAD=1 ENP=1 ENT=1; CLK^10; /LOAD=0 D:7 CLK^; /LOAD=1 CLK^2; /MR=0',
    bus: 'Q0 Q1 Q2 Q3',
    limits: 'Изводите и всички 16 състояния са по Nexperia 74HC160, Rev. 4, фиг. 6. Времеви и аналогови параметри не се моделират.|Pins and all 16 states follow Nexperia 74HC160, Rev. 4, Fig. 6. Timing and analogue characteristics are not modelled.',
    tags: 'BCD',
  ),
  _ic(
    '74HC161',
    '4-битов синхронен брояч|4-bit synchronous counter',
    'Всички битове се сменят на един фронт. /MR нулира веднага.|All bits change on one edge. /MR clears at once.',
    r'N_{n+1} = (N + 1) \t{ mod } 16',
    '/MR=1 /LOAD=1 ENP=1 ENT=1; CLK^4; /LOAD=0 D:13 CLK^; /LOAD=1 CLK^3; /MR=0',
    bus: 'Q0 Q1 Q2 Q3',
  ),
  _ic(
    '74HC163',
    '4-битов брояч със синхронно нулиране|4-bit counter with synchronous clear',
    'Като 74HC161, но нулирането чака следващия фронт на такта.|Like the 74HC161, but clearing waits for the next clock edge.',
    r'\v{/SR} = 0, ↑ ⇒ N = 0',
    '/SR=1 /LOAD=1 ENP=1 ENT=1; CLK^5; /SR=0; CLK^; /SR=1 CLK^2',
    bus: 'Q0 Q1 Q2 Q3',
  ),
  _ic(
    '74HC164',
    '8-битов регистър, сериен вход|8-bit serial-in shift register',
    'На всеки фронт данните се преместват с едно място. Нов бит е A И B.|On each edge the data shift by one place. The new bit is A AND B.',
    r'Q_0 = A B,  Q_{i+1} = Q_i',
    '/MR=1 A=1 B=1; CLK^2; B=0 CLK^2; B=1 CLK^; B=0 CLK^3; /MR=0',
  ),
  _ic(
    '74HC165',
    '8-битов регистър, паралелен вход|8-bit parallel-in shift register',
    '/PL = 0 записва осемте входа веднага. После те излизат един по един.|/PL = 0 loads the eight inputs at once. Then they come out one by one.',
    r'Q_7 ← D_7, D_6, …',
    'D:178; /PL=1; CLK^7; INH=1 CLK^',
  ),
  _ic(
    '74HC173',
    '4-битов регистър с трето състояние|4-bit tri-state register',
    'Записва по фронт само ако /E1 и /E2 са 0. Изходите се включват отделно.|Loads on an edge only if /E1 and /E2 are 0. The outputs are enabled separately.',
    r'\v{/E} = 0, ↑ ⇒ Q = D',
    'D:11 CLK^; D:4; /E1=1 CLK^; /OE1=1; /OE1=0 /E1=0 CLK^; MR=1',
    bus: 'Q0 Q1 Q2 Q3',
    z: true,
  ),
  _ic(
    '74HC174',
    '6 × D тригер|hex D flip-flop',
    'Шест бита се записват на един и същ нарастващ фронт. Общото нулиране е веднага.|Six bits are stored on the same rising edge. The common reset is immediate.',
    r'↑ ⇒ Q = D',
    '/MR=1 D:41; CLK^; D:22; CLK^; /MR=0',
    bus: 'Q0 Q1 Q2 Q3 Q4 Q5',
  ),
  _ic(
    '74HC181',
    '4-битово АЛУ|4-bit ALU',
    'S избира една от 16 функции. M = 1 дава логически действия, M = 0 – аритметични.|S selects one of 16 functions. M = 1 gives logic operations, M = 0 arithmetic.',
    r'S = 9, M = 0: F = A + B',
    'A:9 B:5 S:9 M=0 /Cn=1; /Cn=0; S:6; M=1; S:11; S:14; S:0; B:9 S:6 M=0 /Cn=1',
    bus: 'F0 F1 F2 F3',
    cond: 'Данните са с активно високо ниво, тогава преносите /Cn и /Cn+4 са активно ниски. A=B е с отворен колектор.|Data are active-high, so the carries /Cn and /Cn+4 are active-low. A=B is open-collector.',
    limits: 'Функциите и изводите са по паспорта на SN74LS181; HC версията е архивна.|Functions and pins follow the SN74LS181 data sheet; the HC version is archival.',
    tags: 'аритметично логическо устройство',
  ),
  _ic(
    '74HC189',
    'RAM памет 16 × 4|16 × 4 RAM',
    'Помни 16 думи по 4 бита. При четене изходите дават обърнатите записани битове.|Stores 16 words of 4 bits. On reading, the outputs give the stored bits inverted.',
    r'\v{/Q} = \bar{M[A]}',
    '/WE=1; D:6 A:3 /WE=0; /WE=1; D:9 A:5 /WE=0; /WE=1; A:3; A:5; /CS=1',
    z: true,
    limits: 'Учебен модел на SN74HC189 по TI D2684. Z е показание за изключени изходи. Няма електрическа симулация на обща шина или времена на достъп.|Educational SN74HC189 model based on TI D2684. Z indicates disabled outputs. Shared bus electrical behavior and access timing are not simulated.',
    tags: 'памет адрес',
  ),
  _ic(
    '74HC190',
    'десетичен брояч нагоре/надолу|decade up/down counter',
    'D/U избира посоката. Зареждането е веднага, без такт.|D/U selects the direction. Loading is immediate, without a clock.',
    r'N → N ± 1',
    'A=1 B=1 C=1; /LOAD=1; CLK^3; D/U=1 CLK^3; /CTEN=1 CLK^',
    bus: 'QA QB QC QD',
    cond: 'Посоката се сменя само докато тактът е 1. Кодове над 9 не се разглеждат. Паметта започва от 0.|Change direction only while the clock is 1. Codes above 9 are not covered. Memory starts at 0.',
  ),
  _ic(
    '74HC193',
    '4-битов брояч с два такта|4-bit dual-clock counter',
    'Един вход брои нагоре, друг – надолу. /CO и /BO тактуват следващия чип.|One input counts up, the other down. /CO and /BO clock the next chip.',
    r'N → (N ± 1) \t{ mod } 16',
    'UP=1 DOWN=1 /LOAD=0 A=0 B=1 C=1 D=1; /LOAD=1; UPv3; DOWNv3; CLR=1',
    bus: 'QA QB QC QD',
  ),
  _ic(
    '74HC194',
    'универсален регистър|universal shift register',
    'Мести наляво, мести надясно, зарежда или пази – според S1 и S0.|Shifts left, shifts right, loads or holds, according to S1 and S0.',
    r'S_1 S_0 = 00, 01, 10, 11',
    '/MR=1 S:3 D:6 CLK^; S:1 DSR=1 CLK^2; S:2 DSL=0 CLK^3; S:0 CLK^; /MR=0',
    bus: 'Q0 Q1 Q2 Q3',
  ),
  _mono(
    '74HC221',
    '2 × едновибратор без повторно пускане|dual non-retriggerable one-shot',
    'Различен от 74HC123: нов пуск по време на импулса се пренебрегва.|Unlike the 74HC123, a new trigger during the pulse is ignored.',
    'Захранване 4,5 V; входът B е с тригер на Шмит.|4.5 V supply; input B has a Schmitt trigger.',
    '0.7',
    retrigger: false,
    doc: 'SCHS166F',
  ),
  _ic(
    '74HC240',
    '8 × инвертиращ буфер|octal inverting buffer',
    'Две групи по четири обръщащи буфера за шина.|Two groups of four inverting bus buffers.',
    r'\v{/OE} = 0 ⇒ Y = \bar{A}',
    '1A:5 2A:12; 1A:10; /1OE=1; /2OE=1; /1OE=0',
    z: true,
  ),
  _ic(
    '74HC244',
    '8 × буфер|octal buffer',
    'Две групи по четири буфера, които усилват сигнала към шина.|Two groups of four buffers that drive a bus.',
    r'\v{/OE} = 0 ⇒ Y = A',
    '1A:5 2A:12; 1A:10; /1OE=1; /2OE=1; /1OE=0',
    z: true,
  ),
  _ic(
    '74HC245',
    '8 × двупосочен буфер|octal bus transceiver',
    'DIR избира дали A управлява B, или обратно. Нищо не се запомня.|DIR selects whether A drives B or the reverse. Nothing is stored.',
    r'\v{DIR} = 1: A → B',
    'DIR=1 A:201; DIR=0 B:92; B:15; /OE=1',
    cond: 'Y1…Y8 показват сигнала от приемащата страна. A→B и B→A са показания, не изводи. Идеални нива.|Y1…Y8 show the signal on the receiving side. A→B and B→A are indicators, not pins. Ideal levels.',
    bus: 'Y1 Y2 Y3 Y4 Y5 Y6 Y7 Y8',
  ),
  _ic(
    '74HC257',
    '4 × мултиплексор 2 : 1 с трето състояние|quad 2-to-1 tri-state multiplexer',
    'Като 74HC157, но при забрана изходите се изключват от шината.|Like the 74HC157, but when disabled the outputs leave the bus.',
    r'Y = \bar{S} I_0 + S I_1',
    '1I0=1 2I1=1 3I0=1 4I1=1; S=1; S=0; /OE=1',
    z: true,
  ),
  _ic(
    '74HC259',
    'адресируема защелка|addressable latch',
    'Записва един бит на избрания адрес, а другите седем се пазят.|Writes one bit at the selected address while the other seven are kept.',
    r'Q_A = D',
    '/LE=1 /MR=1 D=1 A:2; /LE=0; /LE=1 A:5; /LE=0; /LE=1; D=0 A:2 /LE=0; /LE=1; /MR=0; D=1 A:6 /LE=0',
    tags: 'демултиплексор',
  ),
  _ic(
    '74HC273',
    '8 × D тригер с нулиране|octal D flip-flop with reset',
    'Записва цял байт на нарастващ фронт. Няма трето състояние.|Stores a whole byte on the rising edge. It has no tri-state.',
    r'↑ ⇒ Q = D',
    '/MR=1 D:170; CLK^; D:15; CLK^; /MR=0',
    bus: 'Q0 Q1 Q2 Q3 Q4 Q5 Q6 Q7',
  ),
  _ic(
    '74HC283',
    '4-битов суматор|4-bit full adder',
    'Събира две числа и входен пренос. C4 отива към следващия чип.|Adds two numbers and a carry-in. C4 goes to the next chip.',
    r'16 C_4 + S = A + B + C_0',
    'A:5 B:3; C0=1; A:9 B:9; A:15 B:15; C0=0 A:7 B:8',
    bus: 'S1 S2 S3 S4 C4',
  ),
  for (final (id, le, d) in [('74HC373', 'LE', 'D'), ('74HC573', 'LE', 'D')])
    _ic(
      id,
      '8 × прозрачна защелка|octal transparent latch',
      'Докато LE = 1, изходите следват входовете. При LE = 0 пазят последното.${id == '74HC573' ? ' Входовете са от едната страна на корпуса, изходите – от другата.' : ''}|While LE = 1 the outputs follow the inputs. With LE = 0 they keep the last value.${id == '74HC573' ? ' Inputs are on one side of the package and outputs on the other.' : ''}',
      r'\v{LE} = 1 ⇒ Q = D',
      '$d:85 $le=1; $d:240; $le=0; $d:15; /OE=1; /OE=0',
      z: true,
      bus: 'Q0 Q1 Q2 Q3 Q4 Q5 Q6 Q7',
    ),
  for (final id in ['74HC374', '74HC574'])
    _ic(
      id,
      '8 × D тригер с трето състояние|octal tri-state D flip-flop',
      'Записва байт само в мига на нарастващия фронт.${id == '74HC574' ? ' Входовете са от едната страна на корпуса, изходите – от другата.' : ''}|Stores a byte only at the instant of the rising edge.${id == '74HC574' ? ' Inputs are on one side of the package and outputs on the other.' : ''}',
      r'↑ ⇒ Q = D',
      'D:85 CLK^; D:240; CLK^; D:15; /OE=1; /OE=0',
      z: true,
      bus: 'Q0 Q1 Q2 Q3 Q4 Q5 Q6 Q7',
    ),
  _ic(
    '74HC390',
    '2 × десетичен брояч (÷2 и ÷5)|dual decade counter (÷2 and ÷5)',
    'Всяка половина има делител на 2 и на 5. Q0 към /CPB дава броене 0–9.|Each half has a divide-by-2 and a divide-by-5. Q0 to /CPB gives counting 0–9.',
    r'10 = 2 · 5',
    '/1CPA=1 /1CPB=1; /1CPA=0; /1CPA=1; /1CPA=0 /1CPB=0; /1CPA=1 /1CPB=1; /1CPB=0; /1CPB=1; /1CPB=0; /1CPB=1; /1CPB=0; /1CPB=1; /1CPB=0; 1MR=1',
    bus: '1Q1 1Q2 1Q3',
    cond: 'Числото е състоянието на делителя на 5. Битовете в него се сменят последователно. Идеални нива.|The number is the state of the divide-by-5. Its bits change in sequence. Ideal levels.',
  ),
  _ic(
    '74HC393',
    '2 × 4-битов брояч|dual 4-bit ripple counter',
    'Брои по спадащ фронт. Всеки следващ бит се превключва от предишния.|Counts on the falling edge. Each bit is switched by the previous one.',
    r'f_{Qn} = \frac{f}{2^{n+1}}',
    '/1CP^10; 1MR=1; 1MR=0 /2CP^3',
    bus: '1Q0 1Q1 1Q2 1Q3',
    cond: 'При реалния чип битовете се сменят с малко закъснение един след друг; тук – едновременно.|In the real chip bits change slightly one after another; here all at once.',
  ),
  _ic(
    '74HC595',
    '8-битов регистър с памет|8-bit shift register with storage',
    'Единият такт мести битовете, другият ги показва наведнъж. Така дисплеят не мига.|One clock shifts the bits, the other shows them all at once. So the display does not flicker.',
    r'\v{SRCLK}: Q_{i+1} = Q_i;  \v{RCLK}: Q → \v{out}',
    '/SRCLR=1 SER=1 SRCLK^2; SER=0 SRCLK^; SER=1 SRCLK^; RCLK^; SRCLK^2; RCLK^; /OE=1; /OE=0 /SRCLR=0; RCLK^',
    z: true,
    tags: 'SPI светодиоди',
  ),
  _ic(
    'CD4002',
    '2 × ИЛИ-НЕ с четири входа|dual 4-input NOR',
    'Изходът е 1 само ако и четирите входа са 0.|The output is 1 only if all four inputs are 0.',
    r'Y = \bar{A + B + C + D}',
    '',
  ),
  _ic(
    'CD4012',
    '2 × И-НЕ с четири входа|dual 4-input NAND',
    'Изходът е 0 само ако и четирите входа са 1.|The output is 0 only if all four inputs are 1.',
    r'Y = \bar{A B C D}',
    '',
  ),
  _ic(
    'CD4014',
    '8-битов регистър, синхронно зареждане|8-bit register, synchronous load',
    'При P/S = 1 следващият фронт записва осемте входа. После те се изместват към Q8.|With P/S = 1 the next edge stores the eight inputs. Then they shift towards Q8.',
    r'\v{P/S} = 1, ↑ ⇒ Q = P',
    'P:77 P/S=1; CLK^; P/S=0 CLK^5',
  ),
  _ic(
    'CD4015',
    '2 × 4-битов регистър|dual 4-bit shift register',
    'Два независими регистъра със сериен вход и паралелни изходи.|Two independent registers with serial input and parallel outputs.',
    r'Q_1 = D,  Q_{i+1} = Q_i',
    '1D=1 1CLK^; 1D=0 1CLK^2; 2D=1 2CLK^3; 1D=1 1CLK^; 2R=1',
  ),
  _ic(
    'CD4016',
    '4 × аналогов ключ|quad analog switch',
    'Управляващ сигнал свързва двата края на ключа. Токът тече и в двете посоки.|A control signal connects the two ends of the switch. Current flows both ways.',
    r'C = 1: B = A',
    '1A=1 2A=1 3A=1; 1C=1; 2C=1; 1A=0; 1C=0',
    z: true,
    more: [_ron(300, 100, 2000)],
    tags: 'bilateral switch',
  ),
  _ic(
    'CD4020',
    '14-битов делител|14-stage divider',
    'Дели честотата до 16384 пъти. Битове 2 и 3 не са изведени.|Divides the frequency by up to 16384. Bits 2 and 3 have no pins.',
    r'f_{Qn} = \frac{f}{2^n}',
    '/CLK^17; R=1',
    cond: 'Брои по спадащ фронт. При реалния чип битовете се сменят последователно с малко закъснение.|Counts on the falling edge. In the real chip bits change in sequence with a small delay.',
  ),
  _ic(
    'CD4021',
    '8-битов регистър, асинхронно зареждане|8-bit register, asynchronous load',
    'P/S = 1 записва входовете веднага, без да чака такт – това е разликата от CD4014.|P/S = 1 stores the inputs at once without a clock – that is the difference from the CD4014.',
    r'\v{P/S} = 1 ⇒ Q = P',
    'P:77; P/S=1; P/S=0; CLK^6',
    tags: 'джойстик NES',
  ),
  _ic(
    'CD4022',
    'брояч до 8 с отделни изходи|divide-by-8 counter with decoded outputs',
    'Само един от осемте изхода е 1 и се мести с всеки такт.|Only one of the eight outputs is 1 and it moves with each clock.',
    r'Q_n = 1 ⇔ N = n',
    'CLK^9; INH=1 CLK^; INH=0; R=1',
    tags: 'Джонсън',
  ),
  _ic(
    'CD4023',
    '3 × И-НЕ с три входа|triple 3-input NAND',
    'Изходът е 0 само ако и трите входа са 1.|The output is 0 only if all three inputs are 1.',
    r'Y = \bar{A B C}',
    '',
  ),
  _ic(
    'CD4024',
    '7-битов делител|7-stage divider',
    'Всеки изход има два пъти по-ниска честота от предишния.|Each output has half the frequency of the previous one.',
    r'f_{Qn} = \frac{f}{2^n}',
    '/CLK^12; R=1',
    bus: 'Q1 Q2 Q3 Q4 Q5 Q6 Q7',
  ),
  _ic(
    'CD4025',
    '3 × ИЛИ-НЕ с три входа|triple 3-input NOR',
    'Изходът е 1 само ако и трите входа са 0.|The output is 1 only if all three inputs are 0.',
    r'Y = \bar{A + B + C}',
    '',
  ),
  _ic(
    'CD4026',
    'десетичен брояч с изход за 7 сегмента|decade counter with 7-segment output',
    'Брои и сам управлява сегментите. На изхода няма двоичен код.|It counts and drives the segments itself. There is no binary code at the output.',
    r'N_{n+1} = (N + 1) \t{ mod } 10',
    'DEI=1; CLK^10; DEI=0; DEI=1 CLK^2; R=1',
    tags: 'индикатор',
    limits: 'Изводите и диаграмата са прочетени от сканирания паспорт. Токът на сегмент е малък.|Pins and timing were read from the scanned data sheet. Segment current is small.',
  ),
  _ic(
    'CD4027',
    '2 × JK тригер|dual JK flip-flop',
    'Сменя състоянието при нарастващ фронт. S и R действат веднага.|Changes on the rising edge. S and R act at once.',
    r'Q_{n+1} = J \bar{Q} + \bar{K} Q',
    '1J=1 1K=1 1CLK^3; 1J=0 1CLK^; 1S=1; 1S=0 1R=1; 1S=1; 1S=0 1R=0',
    cond: 'S = R = 1 е забранено: и двата изхода стават 1. Идеални нива.|S = R = 1 is not allowed: both outputs become 1. Ideal levels.',
  ),
  _ic(
    'CD4028',
    'дешифратор BCD → 10|BCD-to-decimal decoder',
    'Избраният изход е 1. При код над 9 всички изходи са 0.|The selected output is 1. For a code above 9 all outputs are 0.',
    r'Q_n = 1 ⇔ n = DCBA',
    'A=1; A=0 B=1; A=1; A=0 B=0 C=1; A=1; B=1; C=0 A=0 B=0 D=1; A=1; B=1',
  ),
  _ic(
    'CD4029',
    'реверсивен брояч, двоичен или десетичен|up/down counter, binary or decade',
    'B/D избира до 15 или до 9, U/D – посоката. PE записва входовете веднага.|B/D selects up to 15 or up to 9, U/D the direction. PE loads the inputs at once.',
    r'N → N ± 1',
    'B/D=0 U/D=1 J:7 PE=1; PE=0; CLK^4; U/D=0 CLK^3; B/D=1 U/D=1 J:14 PE=1; PE=0 CLK^3',
    bus: 'Q1 Q2 Q3 Q4',
  ),
  _ic(
    'CD4040',
    '12-битов делител|12-stage divider',
    'Всички 12 бита са изведени – удобно за делене на 2 до 4096.|All 12 bits have pins – handy for dividing by 2 to 4096.',
    r'f_{Qn} = \frac{f}{2^n}',
    '/CLK^17; R=1',
    bus: 'Q1 Q2 Q3 Q4 Q5 Q6 Q7 Q8 Q9 Q10 Q11 Q12',
    cond: 'Брои по спадащ фронт. При реалния чип битовете се сменят последователно с малко закъснение.|Counts on the falling edge. In the real chip bits change in sequence with a small delay.',
  ),
  _ic(
    'CD4043',
    '4 × RS защелка|quad RS latch',
    'S записва 1, R записва 0. Ако са подадени заедно, побеждава S.|S stores 1, R stores 0. If both are applied, S wins.',
    r'S = 1 ⇒ Q = 1',
    'EN=1; S1=1; S1=0 S3=1; S3=0; R1=1; R1=0; S2=1 R2=1; EN=0; EN=1',
    z: true,
  ),
  en(
    'ics.cd4046',
    Cat.ics,
    Level.advanced,
    'CD4046 – фазово заключена верига|CD4046 – phase-locked loop',
    'Съдържа генератор, управляван с напрежение, и два фазови сравнителя. Заедно следят честотата на входа.|It contains a voltage-controlled oscillator and two phase comparators. Together they track the input frequency.',
    'Линеен VCO; сравнител I (изключващо ИЛИ) с нискочестотен RC филтър.|Linear VCO; comparator I (exclusive OR) with an RC low-pass filter.',
    limits: 'Крайните честоти се отчитат от графиките в TI SCHS043B за избраните R1, R2 и C1.|The end frequencies are read from the graphs in TI SCHS043B for the chosen R1, R2 and C1.',
    src: 'aoe haykin',
    formula: r'2 f_C ≈ \frac{1}{π} \sqrt{\frac{2 π f_L}{τ}}',
    tags: 'PLL VCO фазов компаратор захващане заключване',
    demos: [
      sc(
        r'''
        U|захранване|supply|V|10|5|15
        f_1|най-ниска честота на VCO|lowest VCO frequency|kHz|8|1|50
        f_2|най-висока честота на VCO|highest VCO frequency|kHz|60|51|1000|log
        f|входна честота|input frequency|kHz|40|1|1000|log
        τ|времеконстанта на филтъра|filter time constant|ms|1|0.05|100|log''',
        r'''
        f_0|средна честота|centre frequency|Hz|\frac{f_1 + f_2}{2}
        f_L|полуобхват на задържане|half lock range|Hz|\frac{f_2 - f_1}{2}
        f_C|полуобхват на захващане|half capture range|Hz|\frac{1}{2 π} \sqrt{\frac{2 π f_L}{τ}}
        U_v|нужно управляващо напрежение|required control voltage|V|U \frac{f - f_1}{f_2 - f_1}|Извън 0…U веригата не може да следи входа.|Outside 0…U the loop cannot follow the input.
        φ|фазова разлика при сравнител I|phase difference with comparator I|°|\frac{π (f - f_1)}{f_2 - f_1}''',
        draw: (s) {
          final ok = s['U_v'] >= 0 && s['U_v'] <= s['U'], d = (s['φ'] / 2 / pi).clamp(0.0, .5);
          double sq2(double x) => x % 1 < .5 ? 1 : 0;
          timeline(
            s,
            [
              (tr('вход', 'input'), C.orange, sq2),
              ('VCO', C.blue, (t) => sq2(ok ? t - d : t * (s['f'] > s['f_2'] ? .8 : 1.25))),
              ('XOR', C.green, (t) => sq2(t) != sq2(ok ? t - d : t * (s['f'] > s['f_2'] ? .8 : 1.25)) ? 1 : 0),
              ('U_v', C.teal, (_) => ok ? s['U_v'] / s['U'] : (s['f'] > s['f_2'] ? 1 : 0)),
            ],
            4,
            unit: 'T',
          );
          s.text(
            ok ? tr('заключена', 'locked') : tr('извън обхвата', 'out of range'),
            const Offset(390, 14),
            align: 1,
            c: ok ? C.green : C.red,
            bold: true,
          );
          vals(s, ['f_L', 'f_C', 'φ']);
        },
      ),
    ],
  ),
  en(
    'ics.cd4047',
    Cat.ics,
    Level.university,
    'CD4047 – генератор и едновибратор|CD4047 – astable and one-shot',
    'С един R и един C прави правоъгълен сигнал или единичен импулс. Q и /Q са точно противоположни.|With one R and one C it makes a square wave or a single pulse. Q and /Q are exactly opposite.',
    'Изходът на осцилатора е с двойно по-висока честота от Q; след делителя запълването на Q е 50 %.|The oscillator output runs at twice the frequency of Q; after the divider Q has a 50 % duty.',
    limits: 'Коефициентите са от TI SCHS044C.|The factors come from TI SCHS044C.',
    src: 'aoe',
    formula: r'T_Q = 4.40 R C,  t_M = 2.48 R C',
    tags: 'инвертор двутактен astable monostable',
    demos: [
      sc(
        r'''
        R|резистор|resistor|kΩ|100|10|1000|log
        C|кондензатор|capacitor|nF|10|0.1|1000|log''',
        r'''
        T|период на Q|period of Q|s|4.40 R C
        f|честота на Q|frequency of Q|Hz|\frac{1}{T}
        f_o|честота на осцилатора (извод 13)|oscillator frequency (pin 13)|Hz|\frac{1}{2.20 R C}
        t_M|импулс в режим на едновибратор|pulse in one-shot mode|s|2.48 R C''',
        draw: (s) {
          final T = s['T'] * 1e3;
          timeline(
            s,
            [
              (tr('извод 13', 'pin 13'), C.orange, (t) => t % (T / 2) < T / 4 ? 1 : 0),
              ('Q (10)', C.green, (t) => t % T < T / 2 ? 1 : 0),
              ('/Q (11)', C.red, (t) => t % T < T / 2 ? 0 : 1),
              (tr('единичен', 'one-shot'), C.blue, (t) => t > .3 * T && t < .3 * T + s['t_M'] * 1e3 ? 1 : 0),
            ],
            3 * T,
            unit: 'ms',
          );
          vals(s, ['f', 'f_o', 't_M']);
        },
      ),
    ],
  ),
  _ic(
    'CD4049',
    '6 × инвертиращ буфер|hex inverting buffer',
    'Обръща сигнала и може да го свали към по-ниско напрежение.|Inverts the signal and can shift it down to a lower voltage.',
    r'Y = \bar{A}',
    '',
    cond: 'Захранването е на извод 1. Входът може да надвишава захранването в границите от паспорта. Не е с тригер на Шмит.|The supply is on pin 1. The input may exceed the supply within data-sheet limits. Not a Schmitt trigger.',
    tags: 'ниво преобразуване',
  ),
  _ic(
    'CD4050',
    '6 × буфер|hex buffer',
    'Повтаря сигнала и може да го свали към по-ниско напрежение.|Repeats the signal and can shift it down to a lower voltage.',
    r'Y = A',
    '',
    cond: 'Захранването е на извод 1. Входът може да надвишава захранването в границите от паспорта.|The supply is on pin 1. The input may exceed the supply within data-sheet limits.',
    tags: 'ниво преобразуване',
  ),
  _ic(
    'CD4051',
    'аналогов мултиплексор 8 : 1|8-channel analog multiplexer',
    'Свързва един от осем канала към общ извод – за аналогови и цифрови сигнали.|Connects one of eight channels to a common pin – for analog and digital signals.',
    r'X = X_{CBA}',
    'X:178; A=1; A=0 B=1; A=1; A=0 B=0 C=1; A=1; B=1; INH=1',
    z: true,
    more: [_ron(125, 50, 1000)],
    cond: 'Проверен с цифрови нива. Аналоговият сигнал трябва да е между VEE и VDD.|Checked with digital levels. The analog signal must lie between VEE and VDD.',
  ),
  _ic(
    'CD4052',
    '2 × аналогов мултиплексор 4 : 1|dual 4-channel analog multiplexer',
    'Два мултиплексора с общ адрес – удобни за стерео или диференциални сигнали.|Two multiplexers with a common address – handy for stereo or differential signals.',
    r'X = X_{BA},  Y = Y_{BA}',
    'X:6 Y:9; A=1; A=0 B=1; A=1; INH=1',
    z: true,
    more: [_ron(125, 50, 1000)],
    cond: 'Проверен с цифрови нива. Аналоговият сигнал трябва да е между VEE и VDD.|Checked with digital levels. The analog signal must lie between VEE and VDD.',
  ),
  _ic(
    'CD4053',
    '3 × аналогов превключвател|triple 2-channel analog switch',
    'Три независими превключвателя, всеки със собствено управление.|Three independent changeover switches, each with its own control.',
    r'a = a_x \bar{A} + a_y A',
    'ax=1 by=1 cx=1; A=1; B=1; C=1; INH=1',
    z: true,
    more: [_ron(125, 50, 1000)],
    cond: 'Проверен с цифрови нива. Аналоговият сигнал трябва да е между VEE и VDD.|Checked with digital levels. The analog signal must lie between VEE and VDD.',
  ),
  _ic(
    'CD4060',
    '14-битов делител с генератор|14-stage divider with oscillator',
    'Сам прави такта с резистор и кондензатор или с кварц и го дели до 16384 пъти.|It makes its own clock with a resistor and capacitor or a crystal and divides it by up to 16384.',
    r'T ≈ 2.2 R_x C_x',
    'φI^17; R=1',
    cond: 'Битове 1, 2, 3 и 11 не са изведени. Формулата е за Rs от 2 до 10 пъти Rx (TI SCHS049C).|Bits 1, 2, 3 and 11 have no pins. The formula needs Rs of 2 to 10 times Rx (TI SCHS049C).',
    tags: 'таймер кварц',
    more: [
      sc(
        r'''
          R|времезадаващ резистор Rx|timing resistor Rx|kΩ|50|5|1000|log
          C|кондензатор Cx|capacitor Cx|nF|1|0.1|1000|log
          n|избран изход (4–10, 12–14)|chosen output (4–10, 12–14)||14|4|14|int''',
        r'''
          f|честота на генератора|oscillator frequency|Hz|\frac{1}{2.2 R C}
          f_n|честота на изхода|output frequency|Hz|\frac{f}{2^n}
          T|период на изхода|output period|s|\frac{2^n}{f}''',
        title: 'Генератор и таймер|Oscillator and timer',
        x: 'n',
        y: 'T',
      ),
    ],
  ),
  _ic(
    'CD4066',
    '4 × аналогов ключ с ниско съпротивление|quad low-resistance analog switch',
    'Подобрен CD4016: същите изводи, но по-малко съпротивление на канала.|An improved CD4016: same pins, lower channel resistance.',
    r'C = 1: B = A',
    '1A=1 2A=1 3A=1; 1C=1; 2C=1; 1A=0; 1C=0',
    z: true,
    more: [_ron(125, 50, 1000)],
    cond: 'Съпротивлението зависи от захранването, сигнала и температурата; не е нула.|The resistance depends on supply, signal and temperature; it is not zero.',
    tags: 'bilateral switch',
  ),
  _ic(
    'CD4070',
    '4 × изключващо ИЛИ|quad XOR',
    'Изходът е 1, когато двата входа са различни.|The output is 1 when the two inputs differ.',
    r'Y = A ⊕ B',
    '',
  ),
  _ic('CD4071', '4 × ИЛИ|quad OR', 'Изходът е 1, ако поне един вход е 1.|The output is 1 if at least one input is 1.', r'Y = A + B', ''),
  _ic(
    'CD4072',
    '2 × ИЛИ с четири входа|dual 4-input OR',
    'Изходът е 0 само ако и четирите входа са 0.|The output is 0 only if all four inputs are 0.',
    r'Y = A + B + C + D',
    '',
  ),
  _ic(
    'CD4073',
    '3 × И с три входа|triple 3-input AND',
    'Изходът е 1 само ако и трите входа са 1.|The output is 1 only if all three inputs are 1.',
    r'Y = A B C',
    '',
  ),
  _ic('CD4081', '4 × И|quad AND', 'Изходът е 1 само ако и двата входа са 1.|The output is 1 only if both inputs are 1.', r'Y = A B', ''),
  _ic(
    'CD4082',
    '2 × И с четири входа|dual 4-input AND',
    'Изходът е 1 само ако и четирите входа са 1.|The output is 1 only if all four inputs are 1.',
    r'Y = A B C D',
    '',
  ),
  _ic(
    'CD4093',
    '4 × И-НЕ с тригер на Шмит|quad Schmitt NAND',
    'Двата прага на входа махат шума. С един елемент се прави прост генератор.|The two input thresholds remove noise. One gate makes a simple oscillator.',
    r'Y = \bar{A B}',
    '',
    more: [_schmitt(10, .59, .39)],
    tags: 'хистерезис генератор',
  ),
  _ic(
    'CD4094',
    '8-битов регистър с памет|8-bit shift-and-store register',
    'Докато STR = 1, изходите следват регистъра; при 0 пазят. QS и QS′ водят към следващия чип.|While STR = 1 the outputs follow the register; with 0 they hold. QS and QS′ feed the next chip.',
    r'Q_1 = D,  Q_{i+1} = Q_i',
    'OE=1 STR=0 D=1 CLK^2; D=0 CLK^; D=1 CLK^; STR=1; STR=0 CLK^3; STR=1; OE=0',
    z: true,
    tags: 'шина',
  ),
  _mono(
    'CD4098',
    '2 × едновибратор|dual one-shot',
    'Пуска се от нарастващ или спадащ фронт. Нов пуск удължава импулса.|It triggers on a rising or falling edge. A new trigger extends the pulse.',
    'C ≥ 10 nF; R поне 5 kΩ. С връзка от изхода към входа повторното пускане се забранява.|C ≥ 10 nF; R at least 5 kΩ. Linking the output to the input disables retriggering.',
    '0.5',
    retrigger: true,
    doc: 'SCHS065C',
  ),
  _ic(
    'CD4511',
    'дешифратор за 7 сегмента, общ катод|7-segment decoder, common cathode',
    'Запомня цифрата и светва сегментите с 1. При код над 9 дисплеят остава тъмен.|Stores the digit and lights segments with 1. For codes above 9 the display stays dark.',
    r'a … g = f(DCBA)',
    '/LT=1 /BL=1; A=1; A=0 B=1; A=1; A=0 B=0 C=1; A=1; B=1 A=0; LE=1; A=1; LE=0; A=0 B=0 C=0 D=1; A=1; B=1; /LT=0; /LT=1 /BL=0',
    tags: 'индикатор',
  ),
  _ic(
    'CD4518',
    '2 × десетичен брояч|dual decade counter',
    'Брои от 0 до 9 по нарастващ фронт на CLK или по спадащ на EN.|Counts from 0 to 9 on the rising edge of CLK or the falling edge of EN.',
    r'N_{n+1} = (N + 1) \t{ mod } 10',
    '1EN=1 1CLK^11; 1EN=0; 1EN^2; 1R=1',
    bus: '1Q1 1Q2 1Q3 1Q4',
  ),
  _ic(
    'CD4520',
    '2 × 4-битов брояч|dual 4-bit counter',
    'Брои от 0 до 15 по нарастващ фронт на CLK или по спадащ на EN.|Counts from 0 to 15 on the rising edge of CLK or the falling edge of EN.',
    r'N_{n+1} = (N + 1) \t{ mod } 16',
    '1EN=1 1CLK^12; 1EN=0; 1EN^2; 1R=1',
    bus: '1Q1 1Q2 1Q3 1Q4',
  ),
  _mono(
    'CD4538',
    '2 × прецизен едновибратор|dual precision one-shot',
    'Широчината на импулса е точно R·C. Нов пуск я удължава.|The pulse width is exactly R·C. A new trigger extends it.',
    'R поне 4 kΩ; C от 5 nF до 100 µF.|R at least 4 kΩ; C from 5 nF to 100 µF.',
    '1.0',
    retrigger: true,
    doc: 'SCHS093C',
    limits: 'Данните са за CD14538B. В паспорта му TI пише, че той заменя CD4538B и е съвместим по изводи.|Data are for the CD14538B. Its TI data sheet states that it replaces the CD4538B and is pin-compatible.',
    tags: 'CD14538',
  ),
  en(
    'ics.cd4541',
    Cat.ics,
    Level.university,
    'CD4541 – програмируем таймер|CD4541 – programmable timer',
    'Генератор и брояч в един корпус. Два извода избират деление на 256, 1024, 8192 или 65536.|An oscillator and counter in one package. Two pins select division by 256, 1024, 8192 or 65536.',
    'f между 1 и 100 kHz; Rs ≈ 2R и поне 10 kΩ.|f between 1 and 100 kHz; Rs ≈ 2R and at least 10 kΩ.',
    limits: 'Таблицата и формулата са от TI SCHS085E.|The table and formula come from TI SCHS085E.',
    src: 'aoe',
    formula: r'f = \frac{1}{2.3 R C},  T = \frac{2^N}{f}',
    tags: 'дълъг таймер закъснение часове RC генератор',
    demos: [
      sc(
        r'''
        R|резистор|resistor|kΩ|50|5|1000|log
        C|кондензатор|capacitor|nF|1|0.1|100|log
        a|вход A|input A||1|0|1|int
        b|вход B|input B||1|0|1|int''',
        r'''
        f|честота на генератора|oscillator frequency|Hz|\frac{1}{2.3 R C}
        #Избор на делене|Division select|AB = 00: 2^{13},  01: 2^{10},  10: 2^8,  11: 2^{16}
        N|брой стъпала|stages||=
        T|период при повтарящ се режим|period in recycle mode|s|\frac{2^N}{f}
        t|закъснение при еднократен режим|delay in single-shot mode|s|\frac{2^{N - 1}}{f}''',
        fn: {'N': (v) => v['a'] > .5 ? (v['b'] > .5 ? 16 : 8) : (v['b'] > .5 ? 10 : 13)},
        draw: (s) {
          final h = s['t'];
          timeline(s, [
            ('RESET', C.orange, (t) => t < .15 * h ? 1 : 0),
            (tr('повтаря', 'recycle'), C.green, (t) => t < .15 * h ? 0 : (((t - .15 * h) / h).floor().isOdd ? 1 : 0)),
            (tr('еднократно', 'single'), C.blue, (t) => t >= 1.15 * h ? 1 : 0),
          ], 4.2 * h);
          vals(s, ['f', 'N', 'T']);
        },
      ),
    ],
  ),
  _ic(
    'CD4543',
    'дешифратор за LCD с 7 сегмента|7-segment decoder for LCD',
    'PH обръща всички сегменти. Със сигнал на PH и на общия електрод течният кристал получава променливо напрежение.|PH inverts all segments. With a signal on PH and the common electrode the liquid crystal sees alternating voltage.',
    r'a … g = f(DCBA) ⊕ \v{PH}',
    'LD=1; A=1 B=1; PH=1; PH=0; A=0 C=1; PH=1; PH=0; LD=0 D=1; BL=1',
    limits: _lcd,
    tags: 'LCD течни кристали',
  ),
];
