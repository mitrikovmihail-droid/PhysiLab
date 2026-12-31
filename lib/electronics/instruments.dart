part of 'parts.dart';

double signalGeneratorWave(Map<String, double> p, double t) {
  final a = (t * p['f']! + p['φ']! / 360) % 1;
  final y = switch (p['shape']!.round()) {
    1 => a < .5 ? 1.0 : -1.0,
    2 => 1 - 4 * (a - .5).abs(),
    _ => math.sin(2 * math.pi * a),
  };
  return p['off']! + p['U']! * y;
}

class _Generator extends VSourceModel {
  const _Generator() : super(signalGeneratorWave);
  @override
  void stampAc(AcCtx c, Dev d) {
    if (d['shape'] != 0) throw CircuitError(CircuitFault.unsupportedAc, [d.id]);
    super.stampAc(c, d);
    c.rhs(d.br, Complex.polar(d['U'], d['φ'] * math.pi / 180 - math.pi / 2));
  }
}

class _Dmm extends TwoTerminal {
  const _Dmm();
  @override
  int extra(Dev d) => 1;
  @override
  double current(Ctx c, Dev d) => c.x[d.br];
  @override
  void stamp(Ctx c, Dev d) {
    final mode = d.p['mode'] ?? 2,
        r = mode == 2
            ? 1000.0
            : mode == 1
            ? 0.1
            : 1e7;
    final b = d.br;
    c.branch(d.n[0], d.n[1], b);
    c.m(b, d.n[0], 1);
    c.m(b, d.n[1], -1);
    c.m(b, b, -r);
    if (mode == 2) c.rhs(b, c.sourceScale);
  }
}

class _Wattmeter extends DeviceModel {
  const _Wattmeter();
  @override
  int get pins => 4;
  @override
  void stamp(Ctx c, Dev d) {
    c.g(d.n[0], d.n[1], 100);
    c.g(d.n[2], d.n[3], 1e-7);
  }

  @override
  void currents(Ctx c, Dev d, List<double> out) {
    out[0] = (c.v(d.n[0]) - c.v(d.n[1])) * 100;
    out[1] = -out[0];
    out[2] = (c.v(d.n[2]) - c.v(d.n[3])) * 1e-7;
    out[3] = -out[2];
  }
}

const _level = PSpec('level', Tx('праг за нарастващ фронт', 'rising threshold'), 'V', 1.5, -20, 20);
const _range = PSpec('range', Tx('обхват V, A или Ω', 'range in V, A or Ω'), '', 100, .01, 1e7, log: true);
const _instruments = [
  PartType(
    id: 'signalGen',
    prefix: 'GEN',
    name: Tx('Генератор на сигнали', 'Signal generator'),
    group: PartGroup.meter,
    model: _Generator(),
    color: 0xFF40CADA,
    source: true,
    pins: _pol,
    params: [
      PSpec('U', Tx('амплитуда', 'peak amplitude'), 'V', 2, 0, 20),
      PSpec('off', Tx('отместване', 'offset'), 'V', 2.5, -20, 20),
      PSpec('f', Tx('честота', 'frequency'), 'Hz', 100, 1, 1e6, log: true),
      PSpec('φ', Tx('начална фаза', 'initial phase'), '°', 0, -180, 180),
      PSpec('shape', Tx('0 синус, 1 правоъгълна, 2 триъгълна', '0 sine, 1 square, 2 triangle'), '', 0, 0, 2, integer: true),
      PSpec('r', Tx('изходно съпротивление', 'output resistance'), 'Ω', 50, 1, 1000, log: true),
    ],
  ),
  PartType(
    id: 'ohmmeter',
    prefix: 'OHM',
    name: Tx('Омметър · 1 V, 1 kΩ', 'Ohmmeter · 1 V, 1 kΩ'),
    group: PartGroup.meter,
    model: _Dmm(),
    source: true,
    pins: _pol,
    color: 0xFFE9E059,
    params: [],
  ),
  PartType(
    id: 'multimeter',
    prefix: 'DMM',
    name: Tx('Мултиметър', 'Multimeter'),
    group: PartGroup.meter,
    model: _Dmm(),
    pins: _pol,
    color: 0xFFE9E059,
    params: [
      PSpec(
        'mode',
        Tx('0 V паралелно, 1 A последователно, 2 Ω без захранване', '0 V parallel, 1 A series, 2 Ω unpowered'),
        '',
        0,
        0,
        2,
        integer: true,
      ),
      _range,
    ],
  ),
  PartType(
    id: 'wattmeter',
    prefix: 'W',
    name: Tx('Ватметър', 'Wattmeter'),
    group: PartGroup.meter,
    model: _Wattmeter(),
    color: 0xFF75D7DF,
    pins: [
      PinDef('I+', GP(-2, -2), Tx('вход на тока', 'current in')),
      PinDef('I−', GP(2, -2), Tx('изход на тока', 'current out')),
      PinDef('U+', GP(-2, 2), Tx('положителен потенциал', 'positive potential')),
      PinDef('U−', GP(2, 2), Tx('отрицателен потенциал', 'negative potential')),
    ],
    islands: [
      [0, 1],
      [2, 3],
    ],
    body: [GP(-2, -2), GP(2, 2)],
    paths: [
      InnerPath(0, [(-2, -2), (2, -2)]),
      InnerPath(2, [(-2, 2), (2, 2)]),
    ],
    extras: _watts,
  ),
];
List<Readout> _watts(PartState s) => [Readout(const Tx('измерена мощност', 'measured power'), 'P_m', s.cur * (s.v[2] - s.v[3]), 'W')];
double _meterR(Map<String, double> p) => p['R']!;
final _receivers = [
  for (final (id, sym, name) in const [
    ('counter', 'Hz', Tx('Честотомер', 'Frequency counter')),
    ('scope', 'OSC', Tx('Осцилоскоп', 'Oscilloscope')),
    ('logic', 'LA', Tx('Логически анализатор', 'Logic analyser')),
    ('spectrum', 'FFT', Tx('Спектрален анализатор', 'Spectrum analyser')),
    ('probe', 'PR', Tx('Сонда 10:1', '10:1 probe')),
  ])
    PartType(
      id: id,
      prefix: sym,
      name: name,
      group: PartGroup.meter,
      model: const ResistorModel(_meterR),
      pins: _pol,
      color: 0xFF77C9F0,
      isLoad: false,
      params: [
        PSpec('R', const Tx('входно съпротивление', 'input resistance'), 'MΩ', id == 'probe' ? 10 : 1, .1, 100, scale: 1e6, log: true),
        if (['scope', 'counter', 'logic'].contains(id)) _level,
      ],
      extras: id == 'probe' ? (s) => [Readout(const Tx('изход след делител', 'divided output'), 'U_o', s.u / 10, 'V')] : null,
    ),
];
