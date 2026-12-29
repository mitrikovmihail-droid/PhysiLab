import 'kit.dart';

const _ideal = Tx('Линейни резистори и идеални проводници, установен постоянен ток.', 'Linear resistors and ideal wires, steady direct current.');
const _acc = Tx('Линейни елементи, синусоидален установен режим.', 'Linear elements, sinusoidal steady state.');
const _trc = Tx('Идеални елементи със съсредоточени параметри.', 'Ideal lumped elements.');

/// Контролна схема A (20 V) и B (50 V) – използват се и от тестовете.
Schematic controlA() => loop(
  Par([
    Ser([
      r('R1', 3),
      Par([r('R2', 3), r('R3', 3), r('R4', 3)]),
      Par([r('R5', 6), r('R6', 3)]),
    ]),
    r('R7', 6),
  ]),
  p: const {'U': 20},
);
Schematic controlB() => loop(
  Ser([
    r('R1', 4),
    r('R2', 6),
    Par([
      r('R3', 20),
      r('R4', 30),
      r('R5', 40),
      Ser([r('R6', 20), r('R7', 30)]),
    ]),
  ]),
  p: const {'U': 50},
);

Schematic bridge(
  String mid,
  String type,
  Map<String, double> p, {
  double r1 = 100,
  double r2 = 200,
  double r3 = 150,
  double r4 = 330,
  double u = 10,
}) => Schematic()
  ..add('U', 'vdc', 2, 8, rot: 1, p: {'U': u})
  ..add('R1', 'resistor', 8, 5, rot: 1, p: {'R': r1})
  ..add('R2', 'resistor', 8, 11, rot: 1, p: {'R': r2})
  ..add('R3', 'resistor', 16, 5, rot: 1, p: {'R': r3})
  ..add('R4', 'resistor', 16, 11, rot: 1, p: {'R': r4})
  ..add(mid, type, 12, 8, p: p)
  ..wire('2,6 2,2 8,2')
  ..wire('8,2 8,3')
  ..wire('8,2 16,2 16,3')
  ..wire('8,7 8,8')
  ..wire('8,8 8,9')
  ..wire('16,7 16,8')
  ..wire('16,8 16,9')
  ..wire('8,8 10,8')
  ..wire('14,8 16,8')
  ..wire('8,13 8,14')
  ..wire('16,13 16,14 8,14')
  ..wire('8,14 2,14 2,10');

/// Трифазна система в звезда; [rn] – съпротивление на неутралния проводник.
Schematic threePhaseY(double a, double b, double c) {
  final s = Schematic();
  for (final (i, r) in [a, b, c].indexed) {
    final y = 2 + i * 5;
    s
      ..add(
        'U${i + 1}',
        'vac',
        5,
        y,
        rot: 2,
        p: {
          'U': 230,
          'f': 50,
          'φ': const [0.0, -120.0, 120.0][i],
        },
      )
      ..add('R${i + 1}', 'resistor', 13, y, p: {'R': r, 'Rθ': 1})
      ..wire('1,$y 3,$y')
      ..wire('7,$y 11,$y')
      ..wire('15,$y 17,$y')
      ..wire('1,$y 1,${y + 5}')
      ..wire('17,$y 17,${y + 5}');
  }
  return s
    ..add('PA0', 'ammeter', 9, 17)
    ..wire('1,17 7,17')
    ..wire('11,17 17,17');
}

Map<String, double> _acv(CircuitCtx c, [String src = 'U']) => {
  'f': c.p(src, 'f'),
  'ω': 2 * pi * c.p(src, 'f'),
  'T': 1 / c.p(src, 'f'),
  'U': c.p(src, 'U'),
};
CalcStep _om(CircuitCtx c, Map<String, double> v) => c.st('Кръгова честота', 'Angular frequency', r'ω = 2 π f', 'rad/s', v);

final electrical = <Entry>[
  Entry(
    'dc.series',
    Cat.dcCircuits,
    Level.basic,
    const Tx('Последователно свързване', 'Series connection'),
    const Tx(
      'През всички елементи тече един и същ ток. Напреженията и съпротивленията се събират.',
      'The same current flows through every element. Voltages and resistances add up.',
    ),
    formula: r'R = R_1 + R_2 + R_3',
    tags: 'сериен series резистори',
    src: ['up2:10'],
    cond: _ideal,
    uses: const Tx('Делители на напрежение, ограничаване на ток.', 'Voltage dividers, current limiting.'),
    demos: [
      dc(
        'Три резистора последователно',
        'Three resistors in series',
        () => loop(Ser([r('R1', 100), r('R2', 220), r('R3', 330)]), p: const {'U': 13}),
        knobs: const ['U.U', 'R1.R', 'R2.R', 'R3.R'],
      ),
      dc(
        'Две лампи последователно',
        'Two lamps in series',
        () => loop(
          const Ser([
            El('HL1', 'lamp', {'Un': 12, 'Pn': 5}),
            El('HL2', 'lamp', {'Un': 12, 'Pn': 10}),
          ]),
          p: const {'U': 24},
        ),
        knobs: const ['U.U', 'HL1.Pn', 'HL2.Pn'],
      ),
      dc(
        'Прекъсната верига',
        'Broken circuit',
        () => loop(
          Ser([
            const El('S1', 'switch', {'on': 0}),
            r('R1', 100),
            r('R2', 100),
          ]),
          p: const {'U': 12},
        ),
        knobs: const ['S1.on', 'U.U'],
      ),
    ],
  ),
  Entry(
    'dc.parallel',
    Cat.dcCircuits,
    Level.basic,
    const Tx('Паралелно свързване', 'Parallel connection'),
    const Tx(
      'Всички клонове са под едно и също напрежение, а токовете им се събират. По-малкото съпротивление получава по-голям ток.',
      'All branches share the same voltage and their currents add up. A smaller resistance carries a larger current.',
    ),
    formula: r'\frac{1}{R} = \frac{1}{R_1} + \frac{1}{R_2} + \frac{1}{R_3}',
    tags: 'успоредно parallel клон възел',
    src: ['up2:10'],
    cond: _ideal,
    uses: const Tx('Домашна електрическа инсталация.', 'Household wiring.'),
    demos: [
      dc('Два клона', 'Two branches', () => loop(Par([r('R1', 100), r('R2', 200)]), p: const {'U': 12}), knobs: const ['U.U', 'R1.R', 'R2.R']),
      dc(
        'Четири клона',
        'Four branches',
        () => loop(Par([r('R1', 100), r('R2', 200), r('R3', 300), r('R4', 600)]), p: const {'U': 12}),
        knobs: const ['U.U', 'R1.R', 'R2.R', 'R3.R', 'R4.R'],
      ),
      dc(
        'Клон с изключвател',
        'Branch with a switch',
        () => loop(
          Par([
            const El('HL1', 'lamp', {'Un': 12, 'Pn': 5}),
            Ser([
              const El('S1', 'switch', {'on': 1}),
              const El('HL2', 'lamp', {'Un': 12, 'Pn': 10}),
            ]),
          ]),
          p: const {'U': 12},
        ),
        knobs: const ['S1.on', 'U.U'],
      ),
    ],
  ),
  Entry(
    'dc.mixed',
    Cat.dcCircuits,
    Level.school,
    const Tx('Смесено свързване', 'Series–parallel circuits'),
    const Tx(
      'Схемата се опростява стъпка по стъпка до едно еквивалентно съпротивление, а после токовете се разпределят обратно по клоновете.',
      'The circuit is reduced step by step to one equivalent resistance, then the currents are distributed back to the branches.',
    ),
    formula: r'I = \frac{U}{R_{eq}}',
    tags: 'еквивалентно съпротивление equivalent mixed',
    src: ['up2:10', 'sadiku'],
    cond: _ideal,
    demos: [
      dc(
        'Един резистор и два паралелни',
        'One resistor and two in parallel',
        () => loop(
          Ser([
            r('R1', 100),
            Par([r('R2', 200), r('R3', 200)]),
          ]),
          p: const {'U': 20},
        ),
        knobs: const ['U.U', 'R1.R', 'R2.R', 'R3.R'],
      ),
      dc('Схема с три последователни разклонения', 'Circuit with nested branches', controlA, knobs: const ['U.U', 'R1.R', 'R4.R', 'R6.R', 'R7.R']),
      dc('Четири различни клона', 'Four unequal branches', controlB, knobs: const ['U.U', 'R1.R', 'R3.R', 'R4.R', 'R5.R', 'R6.R']),
      dc(
        'Стълбовидна верига',
        'Ladder network',
        () => loop(
          Ser([
            r('R1', 10),
            Par([
              r('R2', 20),
              Ser([
                r('R3', 10),
                Par([
                  r('R4', 20),
                  Ser([r('R5', 10), r('R6', 10)]),
                ]),
              ]),
            ]),
          ]),
          p: const {'U': 20},
        ),
        knobs: const ['U.U', 'R1.R', 'R3.R', 'R6.R'],
      ),
    ],
  ),
  Entry(
    'dc.divider',
    Cat.dcCircuits,
    Level.basic,
    const Tx('Делител на напрежение', 'Voltage divider'),
    const Tx(
      'Два последователни резистора разделят напрежението пропорционално на съпротивленията си. Товарът намалява изходното напрежение.',
      'Two series resistors divide the voltage in proportion to their resistances. A load lowers the output voltage.',
    ),
    formula: r'U_{out} = U \frac{R_2}{R_1 + R_2}',
    tags: 'потенциометър divider potentiometer товар',
    src: ['aoe:1', 'up2:10'],
    cond: _ideal,
    uses: const Tx('Измерване, регулиране на ниво, датчици.', 'Measurement, level control, sensors.'),
    demos: [
      dc(
        'Ненатоварен делител',
        'Unloaded divider',
        () => loop(Ser([r('R1', 1000), r('R2', 2000)]), p: const {'U': 9}),
        knobs: const ['U.U', 'R1.R', 'R2.R'],
        steps: (c) => [c.st('Правило за делителя', 'Divider rule', r'U_{R2} = U \frac{R_2}{R_1 + R_2}', 'V')],
      ),
      dc(
        'Натоварен делител',
        'Loaded divider',
        () => loop(
          Ser([
            r('R1', 1000),
            Par([r('R2', 2000), r('R3', 2000)]),
          ]),
          p: const {'U': 9},
        ),
        knobs: const ['U.U', 'R1.R', 'R2.R', 'R3.R'],
        note: const Tx(
          'R3 е товарът. Колкото е по-малък, толкова повече спада изходното напрежение.',
          'R3 is the load. The smaller it is, the more the output voltage drops.',
        ),
      ),
      dc(
        'Регулиране с потенциометър',
        'Adjusting with a potentiometer',
        () => Schematic()
          ..add('U', 'vdc', 2, 7, rot: 1, p: {'U': 10})
          ..add('RP1', 'pot', 9, 7, rot: 1, p: {'R': 1000, 'k': .4})
          ..add('R1', 'resistor', 15, 10, rot: 1, p: {'R': 10000})
          ..wire('2,5 2,2 9,2 9,5')
          ..wire('11,7 15,7 15,8')
          ..wire('9,9 9,13')
          ..wire('2,9 2,13 9,13')
          ..wire('9,13 15,13 15,12'),
        knobs: const ['RP1.k', 'R1.R', 'U.U'],
        steps: (c) {
          final R = c.p('RP1', 'R'), k = c.p('RP1', 'k'), a = R * (1 - k), b = R * k;
          final v = {'R': R, 'k': k, 'R_a': a, 'R_b': b, 'R_q': b * c.p('R1', 'R') / (b + c.p('R1', 'R')), 'U_R1': z0(c.env['U_R1']!, 1e-4)};
          return [
            c.st('Горна част на потенциометъра', 'Upper part of the potentiometer', r'R_a = R (1 - k)', 'Ω', v),
            c.st('Долна част', 'Lower part', r'R_b = R k', 'Ω', v),
            c.st('Долната част паралелно с товара', 'Lower part in parallel with the load', r'R_q = \frac{R_b R_1}{R_b + R_1}', 'Ω', v),
            c.st('Изходно напрежение', 'Output voltage', r'U_{R1} = U \frac{R_q}{R_a + R_q}', 'V', v, null, null, 1e-4),
          ];
        },
      ),
    ],
  ),
  Entry(
    'dc.currentdivider',
    Cat.dcCircuits,
    Level.school,
    const Tx('Делител на ток', 'Current divider'),
    const Tx(
      'Токът от източника се разпределя между паралелни клонове обратнопропорционално на съпротивленията им.',
      'The source current splits between parallel branches in inverse proportion to their resistances.',
    ),
    formula: r'I_1 = I \frac{R_2}{R_1 + R_2}',
    tags: 'шунт current divider shunt',
    src: ['sadiku', 'aoe:1'],
    cond: _ideal,
    uses: const Tx('Шунтове за амперметри.', 'Ammeter shunts.'),
    demos: [
      dc(
        'Източник на ток и два клона',
        'Current source with two branches',
        () => loop(Par([r('R1', 100), r('R2', 300)]), src: 'J', type: 'idc', p: const {'I': .04}),
        knobs: const ['J.I', 'R1.R', 'R2.R'],
        steps: (c) => [
          c.st('Ток през R1', 'Current through R1', r'I_{R1} = I_J \frac{R_2}{R_1 + R_2}', 'A', {}, null, null, 1e-4),
          c.st('Ток през R2', 'Current through R2', r'I_{R2} = I_J \frac{R_1}{R_1 + R_2}', 'A', {}, null, null, 1e-4),
        ],
      ),
    ],
  ),
  Entry(
    'dc.bridge',
    Cat.dcCircuits,
    Level.school,
    const Tx('Мост на Уитстън', 'Wheatstone bridge'),
    const Tx(
      'Когато отношенията на съпротивленията в двете рамена са равни, през средния клон не тече ток. Така се мерят съпротивления с голяма точност.',
      'When the resistance ratios of both arms are equal, no current flows in the middle branch. This allows precise resistance measurement.',
    ),
    formula: r'\frac{R_1}{R_2} = \frac{R_3}{R_4}',
    tags: 'мостова схема тензодатчик bridge strain gauge balance',
    src: ['up2:10', 'sadiku'],
    cond: _ideal,
    uses: const Tx('Измерване на съпротивление, везни, тензодатчици.', 'Resistance measurement, scales, strain gauges.'),
    demos: [
      dc(
        'Уравновесен мост',
        'Balanced bridge',
        () => bridge('PA1', 'ammeter', {}, r1: 100, r2: 200, r3: 150, r4: 300),
        knobs: const ['R4.R', 'R1.R', 'U.U'],
        steps: (c) => _bridge(c),
      ),
      dc(
        'Неуравновесен мост с резистор',
        'Unbalanced bridge with a resistor',
        () => bridge('R5', 'resistor', {'R': 100}),
        knobs: const ['R1.R', 'R2.R', 'R3.R', 'R4.R', 'R5.R'],
        steps: (c) => _bridge(c),
      ),
    ],
  ),
  Entry(
    'dc.thevenin',
    Cat.dcCircuits,
    Level.university,
    const Tx('Теорема на Тевенен и Нортон', 'Thévenin’s and Norton’s theorems'),
    const Tx(
      'Всяка линейна верига с два извода може да се замени с един източник и едно съпротивление.',
      'Any linear two-terminal network can be replaced by one source and one resistance.',
    ),
    formula: r'I = \frac{U_T}{R_T + R_L}',
    tags: 'еквивалентен източник нортон equivalent norton thevenin',
    src: ['sadiku', 'aoe:1'],
    cond: _ideal,
    demos: [
      dc(
        'Изходна схема',
        'Original circuit',
        () => loop(
          Ser([
            r('R1', 60),
            Par([r('R2', 120), r('R3', 80)]),
          ]),
          p: const {'U': 18},
        ),
        knobs: const ['U.U', 'R1.R', 'R2.R', 'R3.R'],
        steps: (c) {
          final u = c.p('U', 'U'), a = c.p('R1', 'R'), b = c.p('R2', 'R'), v = {'U_T': u * b / (a + b), 'R_T': a * b / (a + b), 'I_N': u / a};
          return [
            c.st('Напрежение на Тевенен (R3 е изключен)', 'Thévenin voltage (R3 removed)', r'U_T = U \frac{R_2}{R_1 + R_2}', 'V', v),
            c.st(
              'Съпротивление на Тевенен',
              'Thévenin resistance',
              r'R_T = \frac{R_1 R_2}{R_1 + R_2}',
              'Ω',
              v,
              'Източникът се заменя с проводник.',
              'The source is replaced by a wire.',
            ),
            c.st('Ток на Нортон', 'Norton current', r'I_N = \frac{U_T}{R_T}', 'A', v),
            c.st('Ток през товара R3', 'Current through load R3', r'I_{R3} = \frac{U_T}{R_T + R_3}', 'A', v),
          ];
        },
      ),
      dc(
        'Еквивалентна схема',
        'Equivalent circuit',
        () => loop(Ser([r('R1', 40), r('R3', 80)]), p: const {'U': 12}),
        knobs: const ['U.U', 'R1.R', 'R3.R'],
        note: const Tx(
          'Тук U = U_T, а R1 = R_T от изходната схема: токът през R3 е същият.',
          'Here U = U_T and R1 = R_T of the original circuit: the current through R3 is the same.',
        ),
      ),
    ],
  ),
  Entry(
    'dc.superposition',
    Cat.dcCircuits,
    Level.university,
    const Tx('Принцип на наслагването', 'Superposition theorem'),
    const Tx(
      'В линейна верига с няколко източника токът е сбор от токовете, които всеки източник би създал сам.',
      'In a linear circuit with several sources, each current is the sum of the currents each source would produce alone.',
    ),
    formula: r"I = I' + I''",
    tags: 'суперпозиция източници sources',
    src: ['sadiku'],
    cond: _ideal,
    demos: [
      dc(
        'Два източника',
        'Two sources',
        () => _twoSources(12, 9),
        knobs: const ['U1.U', 'U2.U', 'R1.R', 'R2.R', 'R3.R'],
        steps: (c) {
          double q(double a, double b, double cc) => a * b / (a + b) + cc;
          final a = c.p('R1', 'R'), b = c.p('R2', 'R'), g = c.p('R3', 'R');
          final v = {'I_a': c.p('U1', 'U') / q(b, g, a) * b / (b + g), 'I_b': c.p('U2', 'U') / q(a, g, b) * a / (a + g)};
          return [
            c.st(
              'Дял само от U1 (U2 е заменен с проводник)',
              'Contribution of U1 only (U2 replaced by a wire)',
              r'I_a = \frac{U_1}{R_1 + \frac{R_2 R_3}{R_2 + R_3}} \frac{R_2}{R_2 + R_3}',
              'A',
              v,
            ),
            c.st('Дял само от U2', 'Contribution of U2 only', r'I_b = \frac{U_2}{R_2 + \frac{R_1 R_3}{R_1 + R_3}} \frac{R_1}{R_1 + R_3}', 'A', v),
            c.st('Общ ток през R3', 'Total current through R3', r'I_{R3} = I_a + I_b', 'A', v),
          ];
        },
      ),
      dc('Действа само първият източник', 'First source only', () => _twoSources(12, 0), knobs: const ['U1.U', 'R1.R', 'R2.R', 'R3.R']),
    ],
  ),
  Entry(
    'dc.maxpower',
    Cat.dcCircuits,
    Level.school,
    const Tx('Максимална мощност в товара', 'Maximum power transfer'),
    const Tx(
      'Товарът получава най-голяма мощност, когато съпротивлението му е равно на вътрешното съпротивление на източника. КПД тогава е 50 %.',
      'A load receives the greatest power when its resistance equals the source’s internal resistance. The efficiency is then 50 %.',
    ),
    formula: r'P_{max} = \frac{ℰ^2}{4 r}',
    tags: 'съгласуване matching efficiency кпд',
    src: ['sadiku', 'up2:10'],
    cond: _ideal,
    demos: [
      dc(
        'Източник с вътрешно съпротивление',
        'Source with internal resistance',
        () => loop(r('R1', 4), src: 'E', type: 'battery', p: const {'U': 12, 'r': 4}),
        knobs: const ['R1.R', 'E.r', 'E.U'],
        steps: (c) {
          final v = {
            'r': c.p('E', 'r'),
            'ℰ': c.p('E', 'U'),
            'P_m': sq(c.p('E', 'U')) / (4 * c.p('E', 'r')),
            'η': c.p('R1', 'R') / (c.p('R1', 'R') + c.p('E', 'r')),
          };
          return [
            c.st('Мощност в товара', 'Load power', r'P_{R1} = \frac{ℰ^2 R_1}{(R_1 + r)^2}', 'W', v),
            c.st(
              'Най-голяма възможна мощност',
              'Maximum available power',
              r'P_m = \frac{ℰ^2}{4 r}',
              'W',
              v,
              'Достига се при R₁ = r.',
              'Reached when R₁ = r.',
            ),
            c.st('КПД', 'Efficiency', r'η = \frac{R_1}{R_1 + r}', '', v),
          ];
        },
      ),
      SceneDemo(
        [
          p('ℰ', 'ЕДН', 'EMF', 'V', 12, 1, 48),
          p('r', 'вътрешно съпротивление', 'internal resistance', 'Ω', 4, .5, 20),
          p('R', 'товар', 'load', 'Ω', 4, .5, 60),
        ],
        [
          o('P', 'мощност в товара', 'load power', 'W', (v) => sq(v['ℰ'] / (v['R'] + v['r'])) * v['R']),
          o('P_m', 'максимална мощност', 'maximum power', 'W', (v) => sq(v['ℰ']) / (4 * v['r'])),
          o('η', 'КПД', 'efficiency', '', (v) => v['R'] / (v['R'] + v['r'])),
        ],
        (v) => [
          st('Мощност в товара', 'Load power', r'P = \frac{ℰ^2 R}{(R + r)^2}'),
          st('Максимална мощност', 'Maximum power', r'P_m = \frac{ℰ^2}{4 r}'),
          st('КПД', 'Efficiency', r'η = \frac{R}{R + r}'),
        ],
        (s) {
          final top = 60.0, a = s.plot(const Rect.fromLTWH(45, 45, 330, 125), 0, top, 0, s['P_m'] * 1.1, x: 'R, Ω', y: 'P, W');
          double P(double R) => sq(s['ℰ'] / (R + s['r'])) * R;
          a.fn(P, C.orange, w: 2.4, n: 300);
          a.vline(s['r'], C.dim, 'R = r');
          a.dot(s['R'], s['P'], C.yellow, guides: true, label: fq(s['P'], 'W', 3));
          final sw = top * (.5 - .5 * cos(s.t * .5));
          a.dot(sw, P(sw), C.dim, size: 3);
          final b = s.plot(const Rect.fromLTWH(45, 205, 330, 60), 0, top, 0, 1.05, x: 'R, Ω', y: 'η');
          b.fn((R) => R / (R + s['r']), C.teal);
          b.dot(s['R'], s['η'], C.yellow, guides: true, label: '${fmt(s['η'] * 100, 3)} %');
          s.text('P_{max} = ${fq(s['P_m'], 'W', 3)}', const Offset(388, 20), align: 1, c: C.orange, bold: true, size: 13);
        },
        title: const Tx('Мощност и КПД според товара', 'Power and efficiency vs load'),
      ),
    ],
  ),
  Entry(
    'dc.stardelta',
    Cat.dcCircuits,
    Level.university,
    const Tx('Преобразуване звезда–триъгълник', 'Star–delta transformation'),
    const Tx(
      'Три съпротивления в триъгълник могат да се заменят с три в звезда, без да се промени нищо в останалата верига.',
      'Three resistances in a delta can be replaced by three in a star without changing anything in the rest of the circuit.',
    ),
    formula: r'R_a = \frac{R_1 R_3}{R_1 + R_3 + R_5}',
    tags: 'звезда триъгълник wye delta kennelly',
    src: ['sadiku'],
    cond: _ideal,
    demos: [
      dc(
        'Мостова схема с триъгълник',
        'Bridge containing a delta',
        () => bridge('R5', 'resistor', {'R': 50}, r1: 100, r2: 40, r3: 50, r4: 88, u: 24),
        knobs: const ['R1.R', 'R3.R', 'R5.R', 'R2.R', 'R4.R'],
        steps: (c) {
          final a = c.p('R1', 'R'),
              b = c.p('R3', 'R'),
              d = c.p('R5', 'R'),
              n = a + b + d,
              ra = a * b / n,
              rb = a * d / n,
              rc = b * d / n,
              x = rb + c.p('R2', 'R'),
              y = rc + c.p('R4', 'R'),
              q = ra + x * y / (x + y);
          final v = {'R_a': ra, 'R_b': rb, 'R_c': rc, 'R_{eq}': q, 'R_eq': q, 'I': c.env['I_U']!};
          return [
            c.st('Рамо към източника', 'Arm toward the source', r'R_a = \frac{R_1 R_3}{R_1 + R_3 + R_5}', 'Ω', v),
            c.st('Рамо към R2', 'Arm toward R2', r'R_b = \frac{R_1 R_5}{R_1 + R_3 + R_5}', 'Ω', v),
            c.st('Рамо към R4', 'Arm toward R4', r'R_c = \frac{R_3 R_5}{R_1 + R_3 + R_5}', 'Ω', v),
            c.st('Общо съпротивление', 'Total resistance', r'R_{eq} = R_a + \frac{(R_b + R_2)(R_c + R_4)}{R_b + R_2 + R_c + R_4}', 'Ω', v),
            c.st('Ток от източника', 'Source current', r'I = \frac{U}{R_{eq}}', 'A', v),
          ];
        },
      ),
    ],
  ),
  Entry(
    'dc.batteries',
    Cat.dcCircuits,
    Level.school,
    const Tx('Свързване на източници', 'Connecting sources'),
    const Tx(
      'Последователните батерии дават по-голямо напрежение. Паралелните делят тока и имат по-малко общо вътрешно съпротивление.',
      'Batteries in series give a higher voltage. In parallel they share the current and have a lower total internal resistance.',
    ),
    formula: r'I = \frac{n ℰ}{R + n r}',
    tags: 'батерии серийно паралелно battery pack cells',
    src: ['up2:10'],
    cond: _ideal,
    limits: const Tx('В практиката паралелно се свързват само еднакви батерии.', 'In practice only identical batteries are connected in parallel.'),
    demos: [
      dc(
        'Две батерии последователно',
        'Two batteries in series',
        () => loop(
          r('R1', 10),
          src: 'E1',
          type: 'battery',
          p: const {'U': 1.5, 'r': .3},
          ret: const Ser([
            El('E2', 'battery', {'U': 1.5, 'r': .3}),
          ]),
        ),
        knobs: const ['R1.R', 'E1.U', 'E2.U', 'E1.r'],
      ),
      dc(
        'Две батерии паралелно',
        'Two batteries in parallel',
        () => Schematic()
          ..add('E1', 'battery', 2, 7, rot: 1, p: {'U': 1.5, 'r': .3})
          ..add('E2', 'battery', 8, 7, rot: 1, p: {'U': 1.5, 'r': .3})
          ..add('R1', 'resistor', 14, 7, rot: 1, p: {'R': 1})
          ..wire('2,5 2,3 8,3')
          ..wire('8,3 8,5')
          ..wire('8,3 14,3 14,5')
          ..wire('2,9 2,11 8,11')
          ..wire('8,9 8,11')
          ..wire('8,11 14,11 14,9'),
        knobs: const ['R1.R', 'E1.U', 'E2.U'],
      ),
    ],
  ),
  // ── Променлив ток ──
  Entry(
    'ac.basic',
    Cat.acCircuits,
    Level.school,
    const Tx('Променлив ток: R, L и C', 'Alternating current: R, L and C'),
    const Tx(
      'При резистора токът и напрежението са синфазни. При бобината токът изостава с 90°, а при кондензатора изпреварва с 90°.',
      'In a resistor current and voltage are in phase. In an inductor the current lags by 90°, in a capacitor it leads by 90°.',
    ),
    formula: r'X_L = ω L,  X_C = \frac{1}{ω C}',
    tags: 'реактивно съпротивление фаза reactance phase',
    src: ['up2:15', 'sadiku'],
    cond: _acc,
    demos: [
      acs(
        'Бобина',
        'Inductor',
        () => loop(const El('L1', 'inductor', {'L': .5, 'r': 1e-6}), type: 'vac', p: const {'U': 24, 'f': 50}),
        (c) {
          final v = {..._acv(c), 'X_L': 2 * pi * c.p('U', 'f') * c.p('L1', 'L'), 'I': c.ac!.irms('L1')};
          return [
            _om(c, v),
            c.st('Индуктивно съпротивление', 'Inductive reactance', r'X_L = ω L_1', 'Ω', v),
            c.st('Ефективен ток', 'RMS current', r'I = \frac{U}{X_L}', 'A', v, null, null, 1e-3),
            say(
              'Токът изостава с 90°',
              'The current lags by 90°',
              r'φ = +90°',
              'Бобината връща енергията на източника – средната мощност е нула.',
              'The coil returns the energy to the source – the average power is zero.',
            ),
          ];
        },
        knobs: const ['U.U', 'U.f', 'L1.L'],
        probes: const [
          Probe.u('L1'),
          Probe.i('L1', scale: 100, label: 'i(L1)·100'),
        ],
      ),
      acs(
        'Кондензатор',
        'Capacitor',
        () => loop(const El('C1', 'capacitor', {'C': 10e-6}), type: 'vac', p: const {'U': 24, 'f': 50}),
        (c) {
          final v = {..._acv(c), 'X_C': 1 / (2 * pi * c.p('U', 'f') * c.p('C1', 'C')), 'I': c.ac!.irms('C1')};
          return [
            _om(c, v),
            c.st('Капацитивно съпротивление', 'Capacitive reactance', r'X_C = \frac{1}{ω C_1}', 'Ω', v),
            c.st(
              'Ефективен ток',
              'RMS current',
              r'I = \frac{U}{X_C}',
              'A',
              v,
              'Зарядите само се натрупват и оттеглят от плочите – през диелектрика не минават.',
              'Charges only build up on and leave the plates – none cross the dielectric.',
              1e-3,
            ),
            say('Токът изпреварва с 90°', 'The current leads by 90°', r'φ = -90°'),
          ];
        },
        knobs: const ['U.U', 'U.f', 'C1.C'],
        probes: const [
          Probe.u('C1'),
          Probe.i('C1', scale: 100, label: 'i(C1)·100'),
        ],
      ),
      acs(
        'Резистор',
        'Resistor',
        () => loop(r('R1', 100), type: 'vac', p: const {'U': 24, 'f': 50}),
        (c) {
          final v = {..._acv(c), 'I': c.ac!.irms('R1'), 'P': c.ac!.power('R1')};
          return [
            c.st('Ефективен ток', 'RMS current', r'I = \frac{U}{R_1}', 'A', v),
            c.st('Активна мощност', 'Active power', r'P = U I', 'W', v, 'Токът и напрежението са синфазни.', 'Current and voltage are in phase.'),
          ];
        },
        knobs: const ['U.U', 'U.f', 'R1.R'],
        probes: const [
          Probe.u('R1'),
          Probe.i('R1', scale: 100, label: 'i(R1)·100'),
        ],
      ),
    ],
  ),
  Entry(
    'ac.rl',
    Cat.acCircuits,
    Level.school,
    const Tx('Последователна RL верига при променлив ток', 'Series RL circuit with AC'),
    const Tx(
      'Импедансът е геометричен сбор от активното и индуктивното съпротивление. Токът изостава от напрежението.',
      'The impedance is the vector sum of resistance and inductive reactance. The current lags the voltage.',
    ),
    formula: r'Z = \sqrt{R^2 + (ω L)^2}',
    tags: 'импеданс фазова разлика impedance phase',
    src: ['up2:15', 'sadiku'],
    cond: _acc,
    demos: [
      acs(
        'R и L последователно',
        'R and L in series',
        () => loop(
          Ser([
            r('R1', 100),
            const El('L1', 'inductor', {'L': .3, 'r': 1e-6}),
          ]),
          type: 'vac',
          p: const {'U': 24, 'f': 50},
        ),
        (c) {
          final v = _z(c, l: c.p('L1', 'L'), r: c.p('R1', 'R'));
          return [
            _om(c, v),
            c.st('Индуктивно съпротивление', 'Inductive reactance', r'X_L = ω L_1', 'Ω', v),
            c.st('Импеданс', 'Impedance', r'Z = \sqrt{R_1^2 + X_L^2}', 'Ω', v),
            c.st('Ефективен ток', 'RMS current', r'I = \frac{U}{Z}', 'A', v),
            c.st('Напрежение върху R1', 'Voltage across R1', r'U_R = I R_1', 'V', v),
            c.st(
              'Напрежение върху L1',
              'Voltage across L1',
              r'U_L = I X_L',
              'V',
              v,
              'U_R + U_L ≠ U: събират се като вектори.',
              'U_R + U_L ≠ U: they add as vectors.',
              1e-3,
            ),
          ];
        },
        knobs: const ['U.U', 'U.f', 'R1.R', 'L1.L'],
        probes: const [Probe.u('U'), Probe.u('R1'), Probe.u('L1')],
      ),
    ],
  ),
  Entry(
    'ac.rc',
    Cat.acCircuits,
    Level.school,
    const Tx('Последователна RC верига при променлив ток', 'Series RC circuit with AC'),
    const Tx(
      'С нарастване на честотата кондензаторът пропуска повече ток. Токът изпреварва напрежението.',
      'As the frequency rises the capacitor passes more current. The current leads the voltage.',
    ),
    formula: r'Z = \sqrt{R^2 + \frac{1}{(ω C)^2}}',
    tags: 'импеданс impedance capacitor',
    src: ['up2:15', 'sadiku'],
    cond: _acc,
    demos: [
      acs(
        'R и C последователно',
        'R and C in series',
        () => loop(
          Ser([
            r('R1', 100),
            const El('C1', 'capacitor', {'C': 22e-6}),
          ]),
          type: 'vac',
          p: const {'U': 24, 'f': 50},
        ),
        (c) {
          final v = _z(c, cap: c.p('C1', 'C'), r: c.p('R1', 'R'));
          return [
            _om(c, v),
            c.st('Капацитивно съпротивление', 'Capacitive reactance', r'X_C = \frac{1}{ω C_1}', 'Ω', v),
            c.st('Импеданс', 'Impedance', r'Z = \sqrt{R_1^2 + X_C^2}', 'Ω', v),
            c.st('Ефективен ток', 'RMS current', r'I = \frac{U}{Z}', 'A', v, null, null, 1e-4),
            c.st('Напрежение върху R1', 'Voltage across R1', r'U_R = I R_1', 'V', v, null, null, 1e-4),
            c.st('Напрежение върху C1', 'Voltage across C1', r'U_C = I X_C', 'V', v, null, null, 1e-3),
          ];
        },
        knobs: const ['U.U', 'U.f', 'R1.R', 'C1.C'],
        probes: const [Probe.u('U'), Probe.u('R1'), Probe.u('C1')],
      ),
    ],
  ),
  Entry(
    'ac.rlc',
    Cat.acCircuits,
    Level.university,
    const Tx('RLC вериги при променлив ток', 'RLC circuits with AC'),
    const Tx(
      'Индуктивното и капацитивното съпротивление действат в противоположни посоки. При паралелен резонанс токът от източника е най-малък.',
      'Inductive and capacitive reactance act in opposite senses. At parallel resonance the source current is smallest.',
    ),
    formula: r'Z = \sqrt{R^2 + (X_L - X_C)^2}',
    tags: 'резонанс паралелен токов кръг resonance tank',
    src: ['up2:15', 'sadiku'],
    cond: _acc,
    demos: [
      acs(
        'Последователен RLC кръг',
        'Series RLC circuit',
        () => loop(
          Ser([
            r('R1', 50),
            const El('L1', 'inductor', {'L': .2, 'r': 1e-6}),
            const El('C1', 'capacitor', {'C': 47e-6}),
          ]),
          type: 'vac',
          p: const {'U': 24, 'f': 50},
        ),
        (c) {
          final v = _z(c, l: c.p('L1', 'L'), cap: c.p('C1', 'C'), r: c.p('R1', 'R'));
          return [
            _om(c, v),
            c.st('Индуктивно съпротивление', 'Inductive reactance', r'X_L = ω L_1', 'Ω', v),
            c.st('Капацитивно съпротивление', 'Capacitive reactance', r'X_C = \frac{1}{ω C_1}', 'Ω', v),
            c.st('Импеданс', 'Impedance', r'Z = \sqrt{R_1^2 + (X_L - X_C)^2}', 'Ω', v),
            c.st(
              'Ефективен ток',
              'RMS current',
              r'I = \frac{U}{Z}',
              'A',
              v,
              v['X_L']! > v['X_C']! ? 'X_L > X_C: веригата е индуктивна, токът изостава.' : 'X_L < X_C: веригата е капацитивна, токът изпреварва.',
              v['X_L']! > v['X_C']! ? 'X_L > X_C: inductive circuit, current lags.' : 'X_L < X_C: capacitive circuit, current leads.',
              1e-3,
            ),
          ];
        },
        knobs: const ['U.f', 'R1.R', 'L1.L', 'C1.C'],
        probes: const [Probe.u('R1'), Probe.u('L1'), Probe.u('C1')],
      ),
      acs(
        'Паралелен резонанс',
        'Parallel resonance',
        () => loop(
          Par([
            const El('L1', 'inductor', {'L': .1, 'r': 1e-6}),
            r('R1', 500),
            const El('C1', 'capacitor', {'C': 100e-6}),
          ]),
          type: 'vac',
          p: const {'U': 12, 'f': 50.33},
        ),
        (c) {
          final u = c.p('U', 'U'), w = 2 * pi * c.p('U', 'f'), il = u / (w * c.p('L1', 'L')), ic = u * w * c.p('C1', 'C'), ir = u / c.p('R1', 'R');
          final v = {
            ..._acv(c),
            'I_L': il,
            'I_C': ic,
            'I_R': ir,
            'I': sqrt(sq(ir) + sq(il - ic)),
            'f_0': 1 / (2 * pi * sqrt(c.p('L1', 'L') * c.p('C1', 'C'))),
          };
          return [
            c.st('Резонансна честота', 'Resonant frequency', r'f_0 = \frac{1}{2π\sqrt{L_1 C_1}}', 'Hz', v),
            _om(c, v),
            c.st('Ток през бобината', 'Inductor current', r'I_L = \frac{U}{ω L_1}', 'A', v),
            c.st('Ток през кондензатора', 'Capacitor current', r'I_C = U ω C_1', 'A', v),
            c.st('Ток през резистора', 'Resistor current', r'I_R = \frac{U}{R_1}', 'A', v),
            c.st(
              'Ток от източника',
              'Source current',
              r'I = \sqrt{I_R^2 + (I_L - I_C)^2}',
              'A',
              v,
              'При резонанс голям ток циркулира само между L1 и C1.',
              'At resonance a large current circulates only between L1 and C1.',
            ),
          ];
        },
        knobs: const ['U.f', 'L1.L', 'C1.C', 'R1.R'],
        probes: const [Probe.i('L1'), Probe.i('C1'), Probe.i('U', scale: -1)],
      ),
    ],
  ),
  Entry(
    'ac.power',
    Cat.acCircuits,
    Level.university,
    const Tx('Мощности и фактор на мощността', 'AC power and power factor'),
    const Tx(
      'Активната мощност върши работа, реактивната само се обменя. Кондензатор, свързан паралелно на индуктивен товар, намалява тока от мрежата.',
      'Active power does work; reactive power is only exchanged. A capacitor across an inductive load reduces the current drawn from the grid.',
    ),
    formula: r'P = U I \cos φ',
    tags: 'активна реактивна пълна компенсация косинус фи power factor correction reactive apparent',
    src: ['sadiku', 'mohan'],
    cond: _acc,
    uses: const Tx('Компенсация на двигатели и предприятия.', 'Correction for motors and factories.'),
    demos: [
      acs(
        'Индуктивен товар',
        'Inductive load',
        () => loop(
          Ser([
            const El('R1', 'resistor', {'R': 40, 'Rθ': 1 / 5}),
            const El('L1', 'inductor', {'L': .1, 'r': 1e-6}),
          ]),
          type: 'vac',
          p: const {'U': 230, 'f': 50},
        ),
        (c) {
          final v = _z(c, l: c.p('L1', 'L'), r: c.p('R1', 'R')), i = v['I']!, u = c.p('U', 'U');
          final w = {...v, 'S': u * i, 'P': sq(i) * c.p('R1', 'R'), 'Q': sq(i) * v['X_L']!, 'λ': c.p('R1', 'R') / v['Z']!};
          return [
            c.st('Импеданс', 'Impedance', r'Z = \sqrt{R_1^2 + X_L^2}', 'Ω', w),
            c.st('Ток', 'Current', r'I = \frac{U}{Z}', 'A', w),
            c.st('Пълна мощност', 'Apparent power', r'S = U I', 'V·A', w),
            c.st('Активна мощност', 'Active power', r'P = I^2 R_1', 'W', w),
            c.st('Реактивна мощност', 'Reactive power', r'Q = I^2 X_L', 'var', w),
            c.st('Фактор на мощността cos φ', 'Power factor cos φ', r'λ = \frac{P}{S}', '', w),
          ];
        },
        knobs: const ['R1.R', 'L1.L', 'U.f'],
        probes: const [
          Probe.u('U'),
          Probe.i('R1', scale: 50, label: 'i·50'),
        ],
      ),
      acs(
        'Компенсация с кондензатор',
        'Correction with a capacitor',
        () => loop(
          Par([
            Ser([
              const El('R1', 'resistor', {'R': 40, 'Rθ': 1 / 5}),
              const El('L1', 'inductor', {'L': .1, 'r': 1e-6}),
            ]),
            const El('C1', 'capacitor', {'C': 38.65e-6}),
          ]),
          type: 'vac',
          p: const {'U': 230, 'f': 50},
        ),
        (c) {
          final v = _z(c, l: c.p('L1', 'L'), r: c.p('R1', 'R')), z = v['Z']!, u = c.p('U', 'U'), w = v['ω']!, i = v['I']!;
          final ip = i * c.p('R1', 'R') / z,
              iq = i * v['X_L']! / z,
              ic = u * w * c.p('C1', 'C'),
              q = {...v, 'I_1': i, 'I_P': ip, 'I_Q': iq, 'I_C': ic, 'I_s': sqrt(sq(ip) + sq(iq - ic)), 'C_k': c.p('L1', 'L') / sq(z)};
          return [
            c.st('Ток на товара', 'Load current', r'I_1 = \frac{U}{Z}', 'A', q),
            c.st('Активна съставка', 'Active component', r'I_P = I_1 \frac{R_1}{Z}', 'A', q),
            c.st('Реактивна съставка', 'Reactive component', r'I_Q = I_1 \frac{X_L}{Z}', 'A', q),
            c.st('Ток през кондензатора', 'Capacitor current', r'I_C = U ω C_1', 'A', q),
            c.st('Ток от мрежата', 'Grid current', r'I_s = \sqrt{I_P^2 + (I_Q - I_C)^2}', 'A', q),
            c.st('Капацитет за пълна компенсация', 'Capacitance for full correction', r'C_k = \frac{L_1}{Z^2}', 'F', q),
          ];
        },
        knobs: const ['C1.C', 'R1.R', 'L1.L'],
        probes: const [
          Probe.u('U'),
          Probe.i('U', scale: -50, label: 'i(U)·50'),
        ],
      ),
    ],
  ),
  Entry(
    'ac.threephase',
    Cat.acCircuits,
    Level.university,
    const Tx('Трифазен ток', 'Three-phase current'),
    const Tx(
      'Три напрежения, изместени на 120°, пренасят енергия равномерно. При еднакви товари през неутралния проводник не тече ток.',
      'Three voltages shifted by 120° deliver energy evenly. With equal loads no current flows in the neutral conductor.',
    ),
    formula: r'U_L = \sqrt{3} U_{ph}',
    tags: 'звезда триъгълник неутрала фаза star delta neutral',
    src: ['sadiku'],
    cond: const Tx('Симетрична система напрежения 230 V / 50 Hz.', 'Symmetrical 230 V / 50 Hz voltage system.'),
    uses: const Tx('Електропреносна мрежа, трифазни двигатели.', 'Power grid, three-phase motors.'),
    demos: [
      acs(
        'Звезда с неутрален проводник',
        'Star with a neutral conductor',
        () => threePhaseY(100, 100, 100),
        (c) {
          final v = {
            'U_f': c.p('U1', 'U'),
            'U_L': c.p('U1', 'U') * sqrt(3),
            'I_1': c.ac!.irms('R1'),
            'P': [
              for (final k in ['R1', 'R2', 'R3']) c.ac!.power(k),
            ].reduce((a, b) => a + b),
            'I_N': c.ac!.irms('PA0'),
          };
          final eq = c.p('R1', 'R') == c.p('R2', 'R') && c.p('R2', 'R') == c.p('R3', 'R');
          return [
            c.st('Линейно напрежение', 'Line voltage', r'U_L = \sqrt{3} U_f', 'V', v),
            c.st('Ток в първата фаза', 'Current in phase 1', r'I_1 = \frac{U_f}{R_1}', 'A', v, null, null, 1e-3),
            c.st('Обща мощност', 'Total power', r'P = \frac{U_f^2}{R_1} + \frac{U_f^2}{R_2} + \frac{U_f^2}{R_3}', 'W', v, null, null, 1e-3),
            say(
              eq ? 'Неутралният проводник е без ток' : 'През неутралния проводник тече ${fq(v['I_N']!, 'A', 3)}',
              eq ? 'The neutral carries no current' : 'The neutral carries ${fq(v['I_N']!, 'A', 3)}',
              r'i_1 + i_2 + i_3 = i_N',
            ),
          ];
        },
        knobs: const ['R1.R', 'R2.R', 'R3.R'],
        probes: const [Probe.u('R1'), Probe.u('R2'), Probe.u('R3')],
      ),
      acs(
        'Триъгълник',
        'Delta',
        () {
          final s = Schematic();
          for (final (i, y) in [2, 8, 14].indexed) {
            s
              ..add(
                'U${i + 1}',
                'vac',
                5,
                y,
                rot: 2,
                p: {
                  'U': 230,
                  'f': 50,
                  'φ': const [0.0, -120.0, 120.0][i],
                },
              )
              ..wire('1,$y 3,$y');
          }
          return s
            ..wire('1,2 1,8')
            ..wire('1,8 1,14')
            ..add('R1', 'resistor', 13, 5, rot: 1, p: {'R': 100, 'Rθ': 1})
            ..add('R2', 'resistor', 13, 11, rot: 1, p: {'R': 100, 'Rθ': 1})
            ..add('R3', 'resistor', 19, 8, rot: 1, p: {'R': 100, 'Rθ': 1})
            ..wire('7,2 13,2')
            ..wire('13,2 13,3')
            ..wire('13,7 13,8')
            ..wire('7,8 13,8')
            ..wire('13,8 13,9')
            ..wire('13,13 13,14')
            ..wire('7,14 13,14')
            ..wire('13,2 19,2 19,6')
            ..wire('19,10 19,14 13,14');
        },
        (c) {
          final v = {
            'U_f': c.p('U1', 'U'),
            'U_L': c.ac!.urms('R1'),
            'I_R': c.ac!.irms('R1'),
            'I_L': c.ac!.irms('U1'),
            'P': [
              for (final k in ['R1', 'R2', 'R3']) c.ac!.power(k),
            ].reduce((a, b) => a + b),
          };
          return [
            c.st('Напрежение върху всеки резистор', 'Voltage across each resistor', r'U_L = \sqrt{3} U_f', 'V', v),
            c.st('Ток през R1', 'Current through R1', r'I_R = \frac{U_L}{R_1}', 'A', v),
            c.st('Обща мощност', 'Total power', r'P = \frac{U_L^2}{R_1} + \frac{U_L^2}{R_2} + \frac{U_L^2}{R_3}', 'W', v),
            say(
              'При еднакви товари линейният ток е √3 пъти фазния',
              'With equal loads the line current is √3 times the phase current',
              r'I_L = \sqrt{3} I_R',
            ),
          ];
        },
        knobs: const ['R1.R', 'R2.R', 'R3.R'],
        probes: const [Probe.u('R1'), Probe.u('R2'), Probe.u('R3', scale: -1)],
      ),
    ],
  ),
  // ── Преходни процеси ──
  Entry(
    'tr.rc',
    Cat.acCircuits,
    Level.school,
    const Tx('Преходен процес в RC верига', 'RC transient'),
    const Tx(
      'Кондензаторът се зарежда и разрежда експоненциално. За време τ = RC напрежението изминава 63 % от пътя до крайната стойност.',
      'A capacitor charges and discharges exponentially. In a time τ = RC the voltage covers 63 % of the way to its final value.',
    ),
    formula: r'u_C = U (1 - \e{-t/RC})',
    tags: 'зареждане разреждане времеконстанта charging discharging time constant',
    src: ['up2:10', 'aoe:1'],
    cond: _trc,
    uses: const Tx('Закъснения, изглаждане, таймери.', 'Delays, smoothing, timers.'),
    demos: [
      tran(
        'Зареждане',
        'Charging',
        () => loop(
          Ser([
            r('R1', 10000),
            const El('C1', 'capacitor', {'C': 100e-6}),
          ]),
          p: const {'U': 10},
        ),
        (q) => 5 * q('R1', 'R') * q('C1', 'C'),
        (c) {
          final t = c.p('R1', 'R') * c.p('C1', 'C'),
              u = c.p('U', 'U'),
              v = {'τ': t, 'U': u, 'I_0': u / c.p('R1', 'R'), 'u_τ': c.at('C1', t).u, 'u_5': c.at('C1', 5 * t).u, 'W': c.p('C1', 'C') * u * u / 2};
          return [
            c.st('Времеконстанта', 'Time constant', r'τ = R_1 C_1', 's', v),
            c.st('Начален ток', 'Initial current', r'I_0 = \frac{U}{R_1}', 'A', v),
            c.st('Напрежение след τ', 'Voltage after τ', r'u_τ = U (1 - \e{-1})', 'V', v, null, null, 2e-3),
            c.st(
              'Напрежение след 5τ',
              'Voltage after 5τ',
              r'u_5 = U (1 - \e{-5})',
              'V',
              v,
              'Практически напълно зареден.',
              'Practically fully charged.',
              1e-3,
            ),
            c.st('Натрупана енергия', 'Stored energy', r'W = \frac{C_1 U^2}{2}', 'J', v),
          ];
        },
        knobs: const ['U.U', 'R1.R', 'C1.C'],
        probes: const [Probe.u('C1'), Probe.u('R1')],
      ),
      tran(
        'Разреждане',
        'Discharging',
        () => loop(r('R1', 10000), src: 'C1', type: 'capacitor', p: const {'C': 100e-6, 'U0': 10}),
        (q) => 5 * q('R1', 'R') * q('C1', 'C'),
        (c) {
          final t = c.p('R1', 'R') * c.p('C1', 'C'), u = c.p('C1', 'U0'), v = {'τ': t, 'U_0': u, 'I_0': u / c.p('R1', 'R'), 'u_τ': c.at('C1', t).u};
          return [
            c.st('Времеконстанта', 'Time constant', r'τ = R_1 C_1', 's', v),
            c.st('Начален ток', 'Initial current', r'I_0 = \frac{U_0}{R_1}', 'A', v),
            c.st(
              'Напрежение след τ',
              'Voltage after τ',
              r'u_τ = U_0 \e{-1}',
              'V',
              v,
              'Кондензаторът е източникът; токът намалява заедно с напрежението.',
              'The capacitor is the source; the current falls together with the voltage.',
              2e-3,
            ),
          ];
        },
        knobs: const ['C1.U0', 'R1.R', 'C1.C'],
        probes: const [
          Probe.u('C1'),
          Probe.i('R1', scale: 1000, label: 'i·10³'),
        ],
      ),
      tran(
        'Правоъгълни импулси през RC',
        'Square wave through RC',
        () => loop(
          Ser([
            r('R1', 1000),
            const El('C1', 'capacitor', {'C': 1e-6}),
          ]),
          type: 'pulse',
          p: const {'U': 5, 'f': 100, 'D': .5},
        ),
        (q) => 3 / q('U', 'f'),
        (c) {
          final v = {'τ': c.p('R1', 'R') * c.p('C1', 'C'), 'T': 1 / c.p('U', 'f'), 'f': c.p('U', 'f')};
          return [
            c.st('Времеконстанта', 'Time constant', r'τ = R_1 C_1', 's', v),
            c.st(
              'Период на импулсите',
              'Pulse period',
              r'T = \frac{1}{f}',
              's',
              v,
              v['τ']! * 5 < v['T']! / 2
                  ? 'τ е много по-малка от T/2 – кондензаторът успява да се зареди.'
                  : 'τ е сравнима с T/2 – кондензаторът не успява да се зареди напълно.',
              v['τ']! * 5 < v['T']! / 2
                  ? 'τ is much shorter than T/2 – the capacitor charges fully.'
                  : 'τ is comparable to T/2 – the capacitor cannot charge fully.',
            ),
          ];
        },
        knobs: const ['U.f', 'R1.R', 'C1.C'],
        probes: const [Probe.u('U'), Probe.u('C1')],
        n: 3000,
      ),
    ],
  ),
  Entry(
    'tr.rl',
    Cat.acCircuits,
    Level.school,
    const Tx('Преходен процес в RL верига', 'RL transient'),
    const Tx(
      'Бобината се противопоставя на промяната на тока. Токът нараства плавно с времеконстанта τ = L/R.',
      'An inductor opposes changes of current. The current rises smoothly with time constant τ = L/R.',
    ),
    formula: r'i = \frac{U}{R} (1 - \e{-tR/L})',
    tags: 'самоиндукция бобина self-induction',
    src: ['up2:14', 'sadiku'],
    cond: _trc,
    demos: [
      tran(
        'Нарастване на тока',
        'Current rise',
        () => loop(
          Ser([
            r('R1', 10),
            const El('L1', 'inductor', {'L': .5, 'r': 1e-6}),
          ]),
          p: const {'U': 10},
        ),
        (q) => 5 * q('L1', 'L') / q('R1', 'R'),
        (c) {
          final t = c.p('L1', 'L') / c.p('R1', 'R'),
              u = c.p('U', 'U'),
              v = {'τ': t, 'I_m': u / c.p('R1', 'R'), 'i_τ': c.at('R1', t).cur, 'W': c.p('L1', 'L') * sq(u / c.p('R1', 'R')) / 2};
          return [
            c.st('Времеконстанта', 'Time constant', r'τ = \frac{L_1}{R_1}', 's', v),
            c.st('Краен ток', 'Final current', r'I_m = \frac{U}{R_1}', 'A', v),
            c.st('Ток след τ', 'Current after τ', r'i_τ = I_m (1 - \e{-1})', 'A', v, null, null, 5e-3),
            c.st('Енергия в полето', 'Energy in the field', r'W = \frac{L_1 I_m^2}{2}', 'J', v),
          ];
        },
        knobs: const ['U.U', 'R1.R', 'L1.L'],
        probes: const [Probe.u('L1'), Probe.u('R1')],
      ),
    ],
  ),
  Entry(
    'tr.rlc',
    Cat.acCircuits,
    Level.university,
    const Tx('Преходен процес в RLC верига', 'RLC transient'),
    const Tx(
      'Енергията се прехвърля между кондензатора и бобината. Според съпротивлението процесът е трептящ, критичен или апериодичен.',
      'Energy swings between the capacitor and the inductor. Depending on the resistance the process is oscillatory, critical or aperiodic.',
    ),
    formula: r'α = \frac{R}{2L},  ω_0 = \frac{1}{\sqrt{LC}}',
    tags: 'затихване трептящ кръг критично damped oscillation critical',
    src: ['up2:14', 'sadiku'],
    cond: _trc,
    demos: [
      tran(
        'Включване към постоянно напрежение',
        'Step response',
        () => loop(
          Ser([
            r('R1', 20),
            const El('L1', 'inductor', {'L': .1, 'r': 1e-6}),
            const El('C1', 'capacitor', {'C': 10e-6}),
          ]),
          p: const {'U': 10},
        ),
        (q) => min(8 * 2 * pi * sqrt(q('L1', 'L') * q('C1', 'C')), max(12 * 2 * q('L1', 'L') / q('R1', 'R'), 6 * q('R1', 'R') * q('C1', 'C'))),
        _rlc,
        knobs: const ['R1.R', 'L1.L', 'C1.C', 'U.U'],
        probes: const [Probe.u('C1'), Probe.u('L1'), Probe.u('R1')],
        n: 3000,
      ),
      tran(
        'Свободни трептения',
        'Free oscillations',
        () => loop(
          Ser([
            r('R1', 5),
            const El('L1', 'inductor', {'L': .1, 'r': 1e-6}),
          ]),
          src: 'C1',
          type: 'capacitor',
          p: const {'C': 10e-6, 'U0': 10},
        ),
        (q) => 8 * 2 * pi * sqrt(q('L1', 'L') * q('C1', 'C')),
        _rlc,
        knobs: const ['R1.R', 'L1.L', 'C1.C'],
        probes: const [
          Probe.u('C1'),
          Probe.i('L1', scale: 100, label: 'i(L1)·100'),
        ],
        n: 3000,
      ),
    ],
  ),
  Entry(
    'tr.switching',
    Cat.acCircuits,
    Level.university,
    const Tx('Превключване на вериги с кондензатор', 'Switching capacitor circuits'),
    const Tx(
      'Напрежението върху кондензатор не може да се промени скокообразно. След превключване той се презарежда през новия път.',
      'The voltage across a capacitor cannot jump. After switching it recharges along the new path.',
    ),
    formula: r'u_C(0^+) = u_C(0^-)',
    tags: 'ключ комутация switch',
    src: ['sadiku'],
    cond: _trc,
    demos: [
      tran(
        'Включване на втори резистор',
        'Adding a second resistor',
        () => loop(
          Ser([
            r('R1', 1000),
            Par([
              const El('C1', 'capacitor', {'C': 100e-6}),
              Ser([
                const El('S1', 'tswitch', {'t0': .5}),
                r('R2', 1000),
              ]),
            ]),
          ]),
          p: const {'U': 10},
        ),
        (q) => 1.0,
        (c) {
          final a = c.p('R1', 'R'),
              b = c.p('R2', 'R'),
              v = {'τ_1': a * c.p('C1', 'C'), 'R_p': a * b / (a + b), 'τ_2': a * b / (a + b) * c.p('C1', 'C'), 'u_∞': c.p('U', 'U') * b / (a + b)};
          return [
            c.st('Зареждане през R1', 'Charging through R1', r'τ_1 = R_1 C_1', 's', v),
            c.st(
              'След включването: съпротивление, „виждано“ от C1',
              'After switching: resistance seen by C1',
              r'R_p = \frac{R_1 R_2}{R_1 + R_2}',
              'Ω',
              v,
            ),
            c.st('Нова времеконстанта', 'New time constant', r'τ_2 = R_p C_1', 's', v),
            c.st('Ново крайно напрежение', 'New final voltage', r'u_∞ = U \frac{R_2}{R_1 + R_2}', 'V', v),
          ];
        },
        knobs: const ['R1.R', 'R2.R', 'C1.C'],
        probes: const [Probe.u('C1')],
      ),
    ],
  ),
];

List<CalcStep> _rlc(CircuitCtx c) {
  final a = c.p('R1', 'R') / (2 * c.p('L1', 'L')), w0 = 1 / sqrt(c.p('L1', 'L') * c.p('C1', 'C'));
  final v = {'α': a, 'ω_0': w0, 'R_k': 2 * sqrt(c.p('L1', 'L') / c.p('C1', 'C')), if (a < w0) 'f_d': sqrt(w0 * w0 - a * a) / (2 * pi)};
  return [
    c.st('Коефициент на затихване', 'Damping rate', r'α = \frac{R_1}{2 L_1}', '1/s', v),
    c.st('Собствена честота', 'Natural frequency', r'ω_0 = \frac{1}{\sqrt{L_1 C_1}}', 'rad/s', v),
    c.st('Критично съпротивление', 'Critical resistance', r'R_k = 2 \sqrt{\frac{L_1}{C_1}}', 'Ω', v),
    if (a < w0)
      c.st(
        'Честота на трептенията',
        'Oscillation frequency',
        r'f_d = \frac{\sqrt{ω_0^2 - α^2}}{2π}',
        'Hz',
        v,
        'R₁ < R_k: процесът е трептящ.',
        'R₁ < R_k: the process oscillates.',
      )
    else
      say('Апериодичен процес', 'Aperiodic process', r'α ≥ ω_0', 'R₁ ≥ R_k: няма трептене.', 'R₁ ≥ R_k: no oscillation.'),
  ];
}

List<CalcStep> _bridge(CircuitCtx c) {
  final a = c.p('R1', 'R'), b = c.p('R2', 'R'), d = c.p('R3', 'R'), e = c.p('R4', 'R');
  final v = {'a': a / b, 'b': d / e};
  final bal = (a * e / (b * d) - 1).abs() < 1e-6;
  return [
    c.st('Отношение на лявото рамо', 'Left-arm ratio', r'a = \frac{R_1}{R_2}', '', v),
    c.st('Отношение на дясното рамо', 'Right-arm ratio', r'b = \frac{R_3}{R_4}', '', v),
    say(
      bal ? 'Мостът е уравновесен' : 'Мостът не е уравновесен',
      bal ? 'The bridge is balanced' : 'The bridge is not balanced',
      null,
      bal
          ? 'Двете средни точки имат еднакъв потенциал – през средния клон не тече ток.'
          : 'Двете средни точки са с различен потенциал и през средния клон тече ток.',
      bal
          ? 'Both midpoints have the same potential – no current in the middle branch.'
          : 'The midpoints differ in potential and current flows through the middle branch.',
    ),
  ];
}

Schematic _twoSources(double a, double b) => Schematic()
  ..add('U1', 'vdc', 2, 7, rot: 1, p: {'U': a})
  ..add('R1', 'resistor', 6, 2, p: {'R': 30})
  ..add('R3', 'resistor', 10, 7, rot: 1, p: {'R': 60})
  ..add('R2', 'resistor', 14, 2, p: {'R': 60})
  ..add('U2', 'vdc', 18, 7, rot: 1, p: {'U': b})
  ..wire('2,5 2,2 4,2')
  ..wire('8,2 10,2')
  ..wire('10,2 12,2')
  ..wire('10,2 10,5')
  ..wire('16,2 18,2 18,5')
  ..wire('2,9 2,12 10,12')
  ..wire('10,9 10,12')
  ..wire('10,12 18,12 18,9');

/// Величини на последователна верига при променлив ток; [cap] = 0 – без кондензатор.
Map<String, double> _z(CircuitCtx c, {double l = 0, double cap = 0, required double r}) {
  final v = _acv(c), w = v['ω']!, xl = w * l, xc = cap == 0 ? 0.0 : 1 / (w * cap), z = sqrt(r * r + sq(xl - xc)), i = c.p('U', 'U') / z;
  return {
    ...v,
    if (l > 0) ...{'X_L': xl, 'U_L': c.ac!.urms('L1')},
    if (cap > 0) ...{'X_C': xc, 'U_C': c.ac!.urms('C1')},
    'Z': z,
    'I': i,
    'U_R': c.ac!.urms('R1'),
  };
}
