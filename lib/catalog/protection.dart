import 'kit.dart';

const warning = Tx(
  'Само виртуален опит с учебни прагове. Не използвайте за избор, монтаж или изпитване на реални защити.',
  'Virtual experiment with illustrative thresholds only. Never use to select, install or test real protection devices.',
);

Schematic residualExample() => Schematic()
  ..add('U', 'vdc', 0, 4, rot: 1, p: {'U': 5})
  ..add('X', 'rcd', 8, 4)
  ..add('R1', 'resistor', 14, 4, rot: 1, p: {'R': 200})
  ..add('R2', 'resistor', 18, 6, rot: 1, p: {'R': 100})
  ..wire('0,2 6,2')
  ..wire('10,2 14,2')
  ..wire('14,2 18,2 18,4')
  ..wire('10,6 14,6')
  ..wire('0,6 6,6')
  ..wire('0,6 0,8 18,8');

final protection = [
  Entry(
    'ps.thermalCutoff',
    Cat.supply,
    Level.university,
    const Tx('Термичен предпазител', 'Thermal cutoff'),
    const Tx(
      'Задайте температурата на корпуса. При достигане на прага предпазителят остава прекъснат до нов опит.',
      'Set the body temperature. At the threshold the cutoff opens until the next experiment.',
    ),
    cond: warning,
    part: 'thermalCutoff',
    tags: 'температура temperature fuse',
    src: ['up2:10'],
    limits: const Tx(
      'Без топлообмен и собствено загряване. Отвореното състояние е 10 GΩ.',
      'No thermal exchange or self-heating. Open resistance 10 GΩ.',
    ),
    demos: [
      dc(
        'Праг по температура',
        'Temperature threshold',
        () => loop(Ser([const El('X', 'thermalCutoff', {}), r('R1', 100)])),
        knobs: ['X.T', 'X.Tc'],
        steps: (c) => [
          c.st('Запас до изключване', 'Temperature margin', 'Δ = T_c - T', 'K', {
            'Δ': c.p('X', 'Tc') - c.p('X', 'T'),
            'T_c': c.p('X', 'Tc'),
            'T': c.p('X', 'T'),
          }),
          law(
            'Състояние',
            'State',
            null,
            'При Δ ≤ 0 веригата прекъсва. В лабораторията охлаждането не възстановява контакта.',
            'At Δ ≤ 0 the fuse opens. Cooling in the lab does not restore conduction.',
          ),
        ],
      ),
    ],
  ),
  Entry(
    'ps.gdt',
    Cat.supply,
    Level.university,
    const Tx('Газоразряден защитен елемент', 'Gas discharge tube'),
    const Tx(
      'Сравнете напрежението преди и след пробива. Наблюдавайте изгасването при спад на тока.',
      'Compare terminal voltage before and after breakdown. Watch extinction as current drops.',
    ),
    cond: warning,
    part: 'gdt',
    tags: 'GDT discharge tube разряд',
    src: ['sadiku'],
    limits: const Tx(
      'Двустранен ключ с време за възстановяване. Без плазмена динамика, остатъчно напрежение и паспортна импулсна енергия.',
      'Bidirectional switch with dead time. No plasma dynamics, arc voltage or rated surge energy.',
    ),
    demos: [
      tran(
        'Ограничен импулс',
        'Current-limited pulse',
        () => loop(Ser([r('R1', 1000), const El('X', 'gdt', {})]), type: 'pulse', p: const {'U': 120, 'f': 100, 'D': .5, 'td': .002}),
        (p) => .02,
        (c) => [
          law(
            'Пробив',
            'Breakdown',
            null,
            'При |U| ≥ Ub се включва проводящият клон. Под Ih разрядът угасва и започва мъртвото време.',
            'At |U| ≥ Ub the conducting branch turns on. Below Ih it opens and starts recovery.',
          ),
          c.st('Максимален ток при проводене', 'On-state current bound', 'I = U / (R + r)', 'A', {
            'U': c.p('U', 'U'),
            'R': c.p('R1', 'R'),
            'r': c.p('X', 'r'),
            'I': c.p('U', 'U') / (c.p('R1', 'R') + c.p('X', 'r')),
          }),
        ],
        knobs: ['X.Ub', 'X.Ih', 'X.td'],
        probes: const [Probe.u('X'), Probe.i('X')],
        n: 800,
      ),
    ],
  ),
  Entry(
    'ps.rcd',
    Cat.supply,
    Level.university,
    const Tx('Дефектнотокова защита', 'Residual current device'),
    const Tx(
      'Двата полюса прекъсват, ако дисбалансът се задържи достатъчно дълго. R2 е виртуален обходен клон.',
      'Both poles open if imbalance persists. R2 is a virtual bypass.',
    ),
    cond: warning,
    part: 'rcd',
    tags: 'RCD утечка leakage',
    src: ['up2:10'],
    limits: const Tx(
      'Модул на моментната сума, фиксирано време над прага. Без класове на защита или стандартизирани характеристики.',
      'Absolute instantaneous sum and definite delay. No protection classes or standard trip curves.',
    ),
    demos: [
      tran(
        'Продължителност на дисбаланса',
        'Duration of imbalance',
        residualExample,
        (p) => .08,
        (c) {
          final x = c.at('X', .002);
          return [
            c.st(
              'Дисбаланс при 2 ms',
              'Imbalance at 2 ms',
              'I_s = I_A + I_B',
              'A',
              {'I_s': x.i[0] + x.i[2], 'I_A': x.i[0], 'I_B': x.i[2]},
              'И двата тока са положителни отляво надясно. При балансиран товар се компенсират.',
              'Both current arrows point right. With a balanced load the currents cancel.',
            ),
            law(
              'Времева проверка',
              'Timing check',
              null,
              'Когато |Is| е под прага, таймерът се нулира. След сработване е нужен нов опит.',
              'Below threshold the timer resets. Start a new experiment to reset a tripped contact.',
            ),
          ];
        },
        knobs: ['R2.R', 'X.Id', 'X.td'],
        probes: const [Probe.i('R1'), Probe.i('R2')],
        n: 800,
      ),
    ],
  ),
];
