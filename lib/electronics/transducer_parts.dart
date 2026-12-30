part of 'parts.dart';

final _transducers = [
  PartType(
    id: 'brushed',
    prefix: 'MB',
    name: const Tx('Четков двигател', 'Brushed motor'),
    group: PartGroup.electromech,
    model: const BrushedModel(),
    color: 0xFF81E09C,
    pins: _pol,
    params: _armature,
    extras: (s) {
      final angle = s.s.length > 2 ? s.s[2] : 0.0;
      final k = s.p['kφ']! * math.cos(angle).abs();
      return [
        Readout(const Tx('ъгъл', 'angle'), 'θ', angle, 'rad'),
        Readout(const Tx('ъглова скорост', 'angular velocity'), 'ω', s.x.length > 1 ? s.x[1] : 0, 'rad/s'),
        Readout(const Tx('момент', 'torque'), 'M', k * s.cur, 'N·m'),
        Readout(const Tx('ток в рамката', 'loop current'), 'I_a', s.cur * math.cos(angle).sign, 'A'),
      ];
    },
  ),
  PartType(
    id: 'solenoid',
    prefix: 'YA',
    name: const Tx('Соленоид', 'Solenoid'),
    group: PartGroup.electromech,
    model: const SolenoidModel(),
    color: 0xFFAB91FF,
    params: const [
      PSpec('L', Tx('начална индуктивност', 'initial inductance'), 'mH', 30, 1, 100, scale: .001),
      PSpec('a', Tx('градиент на индуктивност', 'inductance gradient'), 'H/m', 3, .5, 8),
      PSpec('r', Tx('съпротивление', 'resistance'), 'Ω', 20, 5, 50),
      PSpec('mass', Tx('маса', 'mass'), 'g', 20, 5, 100, scale: .001),
      PSpec('b', Tx('затихване', 'damping'), 'N·s/m', 1, .2, 5),
      PSpec('k', Tx('твърдост', 'spring constant'), 'N/m', 120, 25, 400),
      PSpec('xmax', Tx('ход', 'travel'), 'mm', 8, 2, 20, scale: .001),
    ],
    extras: (s) => [
      Readout(const Tx('положение', 'position'), 'x', s.s.isEmpty ? 0 : s.s[0], 'm'),
      Readout(const Tx('сила на привличане', 'attraction force'), 'F', s.p['a']! * s.cur * s.cur / 2, 'N'),
    ],
  ),
  PartType(
    id: 'microphone',
    prefix: 'MIC',
    name: const Tx('Микрофон', 'Microphone'),
    group: PartGroup.electromech,
    model: const VSourceModel(microphoneWave),
    color: 0xFF5FD6E1,
    pins: _pol,
    source: true,
    params: const [
      PSpec('Pa', Tx('амплитуда на звуковото налягане', 'peak sound pressure'), 'Pa', 1, 0, 10),
      PSpec('S', Tx('чувствителност', 'sensitivity'), 'mV/Pa', 5, 1, 30, scale: .001),
      PSpec('f', Tx('честота', 'frequency'), 'Hz', 440, 20, 20000, log: true),
      PSpec('r', Tx('вътрешно съпротивление', 'internal resistance'), 'Ω', 200, 50, 1000),
    ],
    extras: (s) => [Readout(const Tx('звуково налягане', 'sound pressure'), 'p', s.p['Pa']! * math.sin(2 * math.pi * s.p['f']! * s.t), 'Pa')],
  ),
  PartType(
    id: 'piezo',
    prefix: 'PZ',
    name: const Tx('Пиезоелемент', 'Piezoelectric element'),
    group: PartGroup.electromech,
    model: const PiezoModel(),
    color: 0xFF85A6EA,
    pins: _pol,
    source: true,
    paths: _cap,
    params: const [
      PSpec('F', Tx('амплитуда на силата', 'peak force'), 'N', 10, 0, 100),
      PSpec('d', Tx('пиезокоефициент', 'charge coefficient'), 'pC/N', 300, 10, 600, scale: 1e-12),
      PSpec('C', Tx('капацитет', 'capacitance'), 'nF', 10, .1, 100, scale: 1e-9, log: true),
      PSpec('Rp', Tx('утечка', 'leakage resistance'), 'MΩ', 100, 1, 1000, scale: 1e6, log: true),
      PSpec('f', Tx('честота', 'frequency'), 'Hz', 100, 10, 10000, log: true),
    ],
    extras: (s) => [
      Readout(const Tx('генериран заряд', 'generated charge'), 'Q', s.p['d']! * s.p['F']! * math.sin(2 * math.pi * s.p['f']! * s.t), 'C'),
    ],
  ),
  PartType(
    id: 'generator',
    prefix: 'G',
    name: const Tx('Електрически генератор', 'Electric generator'),
    group: PartGroup.electromech,
    model: const VSourceModel(generatorWave),
    color: 0xFFFFB550,
    source: true,
    pins: _pol,
    params: const [
      PSpec('f', Tx('честота на въртене', 'rotation frequency'), 'Hz', 50, 1, 100),
      PSpec('N', Tx('навивки', 'turns'), '', 100, 1, 300, integer: true),
      PSpec('B', Tx('магнитна индукция', 'flux density'), 'T', .5, .1, 1),
      PSpec('A', Tx('площ на рамката', 'loop area'), 'cm²', 10, 1, 50, scale: .0001),
      PSpec('r', Tx('съпротивление на намотката', 'winding resistance'), 'Ω', 2, .1, 50),
    ],
    extras: (s) => [
      Readout(const Tx('механична мощност', 'mechanical input'), 'P_m', -s.cur * generatorWave(s.p, s.t), 'W'),
      Readout(const Tx('загуби в намотката', 'winding losses'), 'P_r', s.cur * s.cur * s.p['r']!, 'W'),
    ],
  ),
];
