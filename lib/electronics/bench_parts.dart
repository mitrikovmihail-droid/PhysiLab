part of 'parts.dart';

const _alphaR = PSpec('αR', Tx('температурен коефициент', 'temperature coefficient'), '1/K', .0039, -.01, .01);
const _thermalP = [
  PSpec('R', Tx('съпротивление при 25 °C', 'resistance at 25 °C'), 'Ω', 100, .1, 1e6, log: true),
  _alphaR,
  PSpec('Rθ', Tx('топлинно съпротивление', 'thermal resistance'), 'K/W', 100, 1, 1000, log: true),
  PSpec('Cθ', Tx('топлинен капацитет', 'heat capacity'), 'J/K', .1, 1e-4, 100, log: true),
  PSpec('Ta', Tx('околна температура', 'ambient temperature'), '°C', 25, -40, 85),
];
List<Readout> _thermalX(PartState s) => [Readout(const Tx('температура', 'temperature'), 'T', s.p['Ta']! + (s.x.isEmpty ? 0 : s.x[0]), '°C')];

PSpec _digit(String k, String bg, String en) => PSpec(k, Tx('декада $bg', '$en decade'), '', k == 'k' ? 1 : 0, 0, 9, step: 1, integer: true);
List<Readout> _delivered(PartState s) => [
  Readout(const Tx('ток, отдаден от „+“', 'current delivered from +'), 'I_o', -s.cur, 'A'),
  Readout(const Tx('мощност (отрицателна – поета)', 'power (negative – absorbed)'), 'P_o', -s.cur * s.u, 'W'),
];

/// Уреди и подробни модели от виртуалната лаборатория.
final _bench = <PartType>[
  const PartType(
    id: 'labSupply',
    prefix: 'PSU',
    name: Tx('Лабораторно захранване CV/CC', 'CV/CC laboratory supply'),
    group: PartGroup.supply,
    model: LimitedSource(),
    color: 0xFF6FE3A5,
    source: true,
    isLoad: false,
    pins: _pol,
    params: [
      PSpec('U', Tx('зададено напрежение', 'voltage setting'), 'V', 12, 0, 60),
      PSpec('I', Tx('ограничение на тока', 'current limit'), 'A', 1, .001, 10, log: true),
      PSpec('P', Tx('граница на мощността', 'power limit'), 'W', 100, 1, 300, log: true),
    ],
    extras: _delivered,
  ),
  const PartType(
    id: 'smu',
    prefix: 'SMU',
    name: Tx('Източник-измервател SMU', 'Source-measure unit (SMU)'),
    group: PartGroup.meter,
    model: LimitedSource(smu: true),
    color: 0xFF7FD1FF,
    source: true,
    isLoad: false,
    pins: _pol,
    params: [
      PSpec('mode', Tx('режим: 0 – напрежение, 1 – ток', 'mode: 0 – voltage, 1 – current'), '', 0, 0, 1, toggle: true),
      PSpec('U', Tx('зададено напрежение', 'voltage setting'), 'V', 5, -40, 40),
      PSpec('Ic', Tx('предел на тока', 'current compliance'), 'mA', 20, .001, 1000, scale: 1e-3, log: true),
      PSpec('I', Tx('зададен ток', 'current setting'), 'mA', 10, -1000, 1000, scale: 1e-3),
      PSpec('Uc', Tx('предел на напрежението', 'voltage compliance'), 'V', 20, .1, 40),
    ],
    extras: _delivered,
  ),
  const PartType(
    id: 'eLoad',
    prefix: 'EL',
    name: Tx('Електронен товар CC/CR/CP', 'CC/CR/CP electronic load'),
    group: PartGroup.meter,
    model: ElectronicLoad(),
    color: 0xFFFFA26B,
    pins: _pol,
    params: [
      PSpec('mode', Tx('режим: 0 – CC, 1 – CR, 2 – CP', 'mode: 0 – CC, 1 – CR, 2 – CP'), '', 0, 0, 2, step: 1, integer: true),
      PSpec('I', Tx('зададен ток', 'current setting'), 'A', 1, .001, 30, log: true),
      PSpec('R', Tx('зададено съпротивление', 'resistance setting'), 'Ω', 10, .1, 1e4, log: true),
      PSpec('P', Tx('зададена мощност', 'power setting'), 'W', 10, .01, 300, log: true),
      PSpec('Rmin', Tx('минимално съпротивление', 'minimum resistance'), 'mΩ', 50, 1, 1000, scale: 1e-3, log: true),
    ],
  ),
  PartType(
    id: 'batteryTester',
    prefix: 'BT',
    name: const Tx('Тестер за батерии', 'Battery tester'),
    group: PartGroup.meter,
    model: const BatteryTester(),
    color: 0xFFB8E986,
    pins: _pol,
    params: const [
      PSpec('I1', Tx('малък ток', 'low current'), 'A', .1, .001, 10, log: true),
      PSpec('I2', Tx('голям ток', 'high current'), 'A', 1, .01, 30, log: true),
      PSpec('f', Tx('честота на импулсите', 'pulse frequency'), 'Hz', 10, .1, 1000, log: true),
    ],
    extras: (s) => [
      if (s.s.length > 1 && s.s[1] != 0)
        Readout(const Tx('вътрешно съпротивление ΔU/ΔI', 'internal resistance ΔU/ΔI'), 'R_i', (s.s[0] - s.s[1]) / (s.p['I2']! - s.p['I1']!), 'Ω'),
    ],
  ),
  PartType(
    id: 'megohmmeter',
    prefix: 'MΩ',
    name: const Tx('Мегаомметър', 'Insulation tester (megohmmeter)'),
    group: PartGroup.meter,
    model: const Megohmmeter(),
    color: 0xFFFF7A90,
    source: true,
    isLoad: false,
    pins: _pol,
    params: const [
      PSpec('U', Tx('изпитвателно напрежение', 'test voltage'), 'V', 500, 50, 1000),
      PSpec('Ik', Tx('ток при късо съединение', 'short-circuit current'), 'mA', 1, .1, 2, scale: 1e-3),
    ],
    extras: (s) => [Readout(const Tx('измерено съпротивление', 'measured resistance'), 'R', s.cur < 0 ? -s.u / s.cur : double.infinity, 'Ω')],
  ),
  PartType(
    id: 'decadeBox',
    prefix: 'RD',
    name: const Tx('Съпротивителна декада', 'Resistance decade box'),
    group: PartGroup.passive,
    model: const DecadeBox(),
    color: 0xFFFFC36B,
    params: [
      _digit('k', '×1 kΩ', '×1 kΩ'),
      _digit('h', '×100 Ω', '×100 Ω'),
      _digit('t', '×10 Ω', '×10 Ω'),
      _digit('o', '×1 Ω', '×1 Ω'),
      _digit('d', '×0,1 Ω', '×0.1 Ω'),
      const PSpec('δ', Tx('действително отклонение', 'actual deviation'), '%', .1, -5, 5, scale: .01),
      const PSpec('Rc', Tx('контакти и проводници', 'contacts and leads'), 'mΩ', 20, 1, 500, scale: 1e-3),
      const PSpec('L', Tx('паразитна индуктивност', 'parasitic inductance'), 'µH', .5, .01, 10, scale: 1e-6, log: true),
      const PSpec('C', Tx('паразитен капацитет', 'parasitic capacitance'), 'pF', 50, 1, 1000, scale: 1e-12, log: true),
      const PSpec('P', Tx('мощност на един резистор', 'rating of one resistor'), 'W', .5, .1, 5),
    ],
    extras: (s) => [
      Readout(const Tx('зададена стойност', 'dialled value'), 'R_n', DecadeBox.nominal(s.p), 'Ω'),
      Readout(const Tx('допустим ток', 'permitted current'), 'I_max', DecadeBox.maxCurrent(s.p), 'A'),
    ],
  ),
  const PartType(
    id: 'vna',
    prefix: 'VNA',
    name: Tx('Векторен анализатор на вериги', 'Vector network analyser'),
    group: PartGroup.meter,
    model: NetworkAnalyser(),
    color: 0xFFC9A7FF,
    source: true,
    isLoad: false,
    pins: [
      PinDef('P1', GP(-3, -1), Tx('порт 1', 'port 1')),
      PinDef('P2', GP(3, -1), Tx('порт 2', 'port 2')),
      PinDef('0', GP(0, 2), Tx('обща маса', 'common ground')),
    ],
    body: [GP(-3, -2), GP(3, 2)],
    paths: [
      InnerPath(0, [(0, 2), (-1, 1), (-1, -1), (-3, -1)], out: true),
      InnerPath(1, [(0, 2), (1, 1), (1, -1), (3, -1)], out: true),
    ],
    params: [
      PSpec('U', Tx('напрежение на генератора', 'generator voltage'), 'V', 1, .01, 5),
      PSpec('f', Tx('честота', 'frequency'), 'MHz', 10, 1e-4, 1e4, scale: 1e6, log: true),
      PSpec('Z0', Tx('опорно съпротивление', 'reference resistance'), 'Ω', 50, 10, 600),
      PSpec('dir', Tx('възбуден порт: 0 – P1, 1 – P2', 'driven port: 0 – P1, 1 – P2'), '', 0, 0, 1, toggle: true),
    ],
  ),
  const PartType(
    id: 'diodeQ',
    prefix: 'VD',
    name: Tx('Диод с натрупан заряд', 'Diode with stored charge'),
    group: PartGroup.semiconductor,
    model: ChargeDiode(),
    color: 0xFFFF6B81,
    pins: _ak,
    params: [
      ..._diodeParams,
      PSpec('C0', Tx('бариерен капацитет при 0 V', 'junction capacitance at 0 V'), 'pF', 4, .1, 1e4, scale: 1e-12, log: true),
      PSpec('φ', Tx('контактен потенциал', 'built-in potential'), 'V', .75, .3, 1.2),
      PSpec('m', Tx('градиент на прехода', 'grading coefficient'), '', .33, .2, .5),
      PSpec('τt', Tx('време на преминаване', 'transit time'), 'ns', 20, .1, 1e4, scale: 1e-9, log: true),
    ],
  ),
  const PartType(
    id: 'npnGP',
    prefix: 'VT',
    name: Tx('NPN транзистор по Гумел–Пун', 'NPN transistor, Gummel–Poon'),
    group: PartGroup.semiconductor,
    model: GummelPoon(),
    color: 0xFF2ED5A0,
    pins: _bjtPins,
    body: _triBody,
    paths: _tri,
    params: [
      PSpec('Is', Tx('ток на насищане', 'saturation current'), 'fA', 14, .01, 1e4, scale: 1e-15, log: true),
      PSpec('β', Tx('максимално усилване β', 'maximum gain β'), '', 200, 20, 800, log: true),
      PSpec('βr', Tx('обратно усилване', 'reverse gain'), '', 4, .1, 20),
      PSpec('Ua', Tx('напрежение на Ърли', 'Early voltage'), 'V', 100, 10, 1000, log: true),
      PSpec('Ikf', Tx('ток на коляното', 'knee current'), 'mA', 200, 1, 1e4, scale: 1e-3, log: true),
      PSpec('Ise', Tx('ток на утечка B–E', 'B–E leakage current'), 'fA', 10, 1e-3, 1e5, scale: 1e-15, log: true),
      PSpec('ne', Tx('показател на утечката', 'leakage ideality'), '', 1.5, 1.2, 2.5),
      PSpec('τF', Tx('време на преминаване', 'forward transit time'), 'ps', 400, 1, 1e5, scale: 1e-12, log: true),
      PSpec('Cje', Tx('капацитет B–E при 0 V', 'B–E capacitance at 0 V'), 'pF', 20, .1, 1000, scale: 1e-12, log: true),
      PSpec('Cjc', Tx('капацитет B–C при 0 V', 'B–C capacitance at 0 V'), 'pF', 8, .1, 1000, scale: 1e-12, log: true),
      PSpec('T', Tx('температура на кристала', 'junction temperature'), 'K', 300.15, 233, 423),
    ],
    extras: _bjtX,
  ),
  const PartType(
    id: 'nmosX',
    prefix: 'VT',
    name: Tx('MOSFET – подробен модел', 'MOSFET, detailed model'),
    group: PartGroup.semiconductor,
    model: DetailedMosfet(),
    color: 0xFF4BC0FF,
    pins: _fetPins,
    body: _triBody,
    paths: _tri,
    islands: _fetIsl,
    params: [
      PSpec('K', Tx('стръмност на предаване K', 'transconductance factor K'), 'A/V²', .5, .001, 50, log: true),
      PSpec('Ut', Tx('прагово напрежение', 'threshold voltage'), 'V', 2, .3, 5),
      PSpec('n', Tx('подпрагов наклон n', 'subthreshold slope factor n'), '', 1.4, 1, 3),
      PSpec('λ', Tx('модулация на канала', 'channel-length modulation'), '1/V', .01, 0, .1),
      PSpec('Cgs', Tx('капацитет гейт–сорс', 'gate–source capacitance'), 'pF', 500, 1, 1e4, scale: 1e-12, log: true),
      PSpec('Cgd', Tx('капацитет гейт–дрейн', 'gate–drain capacitance'), 'pF', 50, 1, 1e4, scale: 1e-12, log: true),
      PSpec('Cds', Tx('капацитет дрейн–сорс при 0 V', 'drain–source capacitance at 0 V'), 'pF', 200, 1, 1e4, scale: 1e-12, log: true),
      PSpec('τt', Tx('време на преминаване на диода', 'body-diode transit time'), 'ns', 50, .1, 1e4, scale: 1e-9, log: true),
    ],
    extras: _fetX,
  ),
  const PartType(
    id: 'opampR',
    prefix: 'DA',
    name: Tx('Реален операционен усилвател', 'Non-ideal op-amp'),
    group: PartGroup.analog,
    model: RealOpAmp(),
    color: 0xFFA29BFE,
    pins: [
      ..._opPins,
      PinDef('V+', GP(0, -3), Tx('положително захранване', 'positive supply')),
      PinDef('V−', GP(0, 3), Tx('отрицателно захранване', 'negative supply')),
    ],
    body: [GP(-3, -3), GP(3, 3)],
    paths: [
      InnerPath(3, [(0, -3), (0, 0)]),
      InnerPath(4, [(0, 0), (0, 3)], out: true),
      InnerPath(2, [(0, 0), (3, 0)], out: true),
    ],
    params: [
      PSpec('A0', Tx('усилване без обратна връзка', 'open-loop gain'), '', 2e5, 1e3, 1e7, log: true),
      PSpec('GBW', Tx('честота на единично усилване', 'gain–bandwidth product'), 'MHz', 1, .01, 1000, scale: 1e6, log: true),
      PSpec('SR', Tx('скорост на нарастване', 'slew rate'), 'V/µs', .5, .01, 5000, scale: 1e6, log: true),
      PSpec('Uos', Tx('напрежение на отместване', 'input offset voltage'), 'mV', 1, -10, 10, scale: 1e-3),
      PSpec('Ib', Tx('входен ток', 'input bias current'), 'nA', 80, 0, 1000, scale: 1e-9),
      PSpec('Rin', Tx('входно съпротивление', 'input resistance'), 'MΩ', 2, .1, 1e6, scale: 1e6, log: true),
      PSpec('Ro', Tx('изходно съпротивление', 'output resistance'), 'Ω', 75, 1, 1000, log: true),
      PSpec('Iq', Tx('собствена консумация', 'quiescent current'), 'mA', 1.7, .01, 20, scale: 1e-3, log: true),
    ],
  ),
  PartType(
    id: 'satInductor',
    prefix: 'L',
    name: const Tx('Бобина с насищане', 'Saturating inductor'),
    group: PartGroup.passive,
    model: const SaturableInductor(),
    color: 0xFF9B8CFF,
    params: const [
      PSpec('L', Tx('начална индуктивност', 'initial inductance'), 'mH', 10, .001, 1e4, scale: 1e-3, log: true),
      PSpec('L∞', Tx('индуктивност след насищане', 'saturated inductance'), 'mH', .5, 1e-4, 1000, scale: 1e-3, log: true),
      PSpec('Isat', Tx('ток на насищане', 'saturation current'), 'A', 1, .001, 100, log: true),
      PSpec('r', Tx('съпротивление на намотката', 'winding resistance'), 'Ω', .5, .001, 100, log: true),
    ],
    extras: (s) => [
      Readout(const Tx('диференциална индуктивност', 'incremental inductance'), 'L_d', SaturableInductor.inductance(s.p, s.cur), 'H'),
      Readout(const Tx('магнитна енергия', 'magnetic energy'), 'W', SaturableInductor.energy(s.p, s.cur), 'J'),
    ],
  ),
  const PartType(
    id: 'thermRes',
    prefix: 'R',
    name: Tx('Резистор със самозагряване', 'Self-heating resistor'),
    group: PartGroup.passive,
    model: ThermalResistor(),
    color: 0xFFFF8A5B,
    params: _thermalP,
    extras: _thermalX,
  ),
  const PartType(
    id: 'ratedRes',
    prefix: 'R',
    name: Tx('Резистор с топлинен отказ', 'Resistor with thermal failure'),
    group: PartGroup.passive,
    model: ThermalResistor(),
    color: 0xFFFF5B6E,
    params: [
      ..._thermalP,
      PSpec('Tmax', Tx('температура на отказ', 'failure temperature'), '°C', 250, 100, 600),
      PSpec('fail', Tx('отказ: 0 – прекъсване, 1 – късо', 'failure: 0 – open, 1 – short'), '', 0, 0, 1, toggle: true),
    ],
    extras: _thermalX,
  ),
  PartType(
    id: 'eFuse',
    prefix: 'EF',
    name: const Tx('Електронен предпазител', 'Electronic fuse'),
    group: PartGroup.protection,
    model: const ElectronicFuse(),
    color: 0xFFFFB35B,
    pins: const [PinDef('IN', GP(-2, 0), Tx('вход', 'input')), PinDef('OUT', GP(2, 0), Tx('изход', 'output'))],
    params: const [
      PSpec('Ron', Tx('съпротивление в отпушено състояние', 'on-resistance'), 'mΩ', 50, 1, 1000, scale: 1e-3, log: true),
      PSpec('Im', Tx('ограничение на тока', 'current limit'), 'A', 1, .01, 20, log: true),
      PSpec('kf', Tx('дял на тока след foldback', 'fold-back current fraction'), '', .3, .05, 1),
      PSpec('Uf', Tx('пад за пълен foldback', 'drop for full fold-back'), 'V', 12, 1, 60),
      PSpec('Rθ', Tx('топлинно съпротивление', 'thermal resistance'), 'K/W', 60, 1, 400, log: true),
      PSpec('τ', Tx('топлинна времеконстанта', 'thermal time constant'), 's', .1, 1e-4, 10, log: true),
      PSpec('Ta', Tx('околна температура', 'ambient temperature'), '°C', 25, -40, 85),
      PSpec('Tsd', Tx('праг на изключване', 'shutdown temperature'), '°C', 150, 100, 200),
      PSpec('Th', Tx('топлинен хистерезис', 'thermal hysteresis'), 'K', 20, 1, 50),
    ],
    extras: (s) => [Readout(const Tx('температура на кристала', 'junction temperature'), 'T_j', s.p['Ta']! + (s.s.isEmpty ? 0 : s.s[0]), '°C')],
  ),
  PartType(
    id: 'relayM',
    prefix: 'K',
    name: const Tx('Реле с отскоци и дъга', 'Relay with bounce and arc'),
    group: PartGroup.electromech,
    model: const MechanicalRelay(),
    color: 0xFFFFD166,
    pins: const [
      PinDef('A1', GP(-2, -2), Tx('намотка', 'coil')),
      PinDef('A2', GP(-2, 2), Tx('намотка', 'coil')),
      PinDef('COM', GP(2, -2), Tx('общ контакт', 'common contact')),
      PinDef('NO', GP(2, 2), Tx('нормално отворен контакт', 'normally open contact')),
    ],
    body: _triBody,
    islands: const [
      [0, 1],
      [2, 3],
    ],
    paths: const [
      InnerPath(0, [(-2, -2), (-2, -.9), (-1.5, -.9), (-1.5, .9), (-2, .9), (-2, 2)]),
      InnerPath(2, [(2, -2), (2, 2)]),
    ],
    params: const [
      PSpec('L', Tx('индуктивност на намотката', 'coil inductance'), 'mH', 200, 1, 5000, scale: 1e-3, log: true),
      PSpec('r', Tx('съпротивление на намотката', 'coil resistance'), 'Ω', 120, 1, 1e4, log: true),
      PSpec('Ion', Tx('ток на задействане', 'pull-in current'), 'mA', 60, 1, 1000, scale: 1e-3, log: true),
      PSpec('Ioff', Tx('ток на отпускане', 'drop-out current'), 'mA', 15, .5, 1000, scale: 1e-3, log: true),
      PSpec('td', Tx('движение до първи допир', 'travel to first touch'), 'ms', 5, .1, 50, scale: 1e-3),
      PSpec('tr', Tx('движение до разделяне', 'travel to separation'), 'ms', 3, .1, 50, scale: 1e-3),
      PSpec('tb', Tx('първи отскок', 'first bounce'), 'ms', .8, 0, 5, scale: 1e-3),
      PSpec('Ua', Tx('напрежение на дъгата', 'arc voltage'), 'V', 14, 8, 100),
      PSpec('tg', Tx('време за удвояване на напрежението', 'time for the arc voltage to double'), 'ms', 1, .1, 20, scale: 1e-3),
      PSpec('ra', Tx('диференциално съпротивление на дъгата', 'incremental arc resistance'), 'Ω', 2, .1, 50),
      PSpec('Ia', Tx('минимален ток на дъгата', 'minimum arc current'), 'mA', 400, 50, 2000, scale: 1e-3),
    ],
    extras: (s) => [if (s.s.length > 6) Readout(const Tx('енергия на дъгата', 'arc energy'), 'W_a', s.s[6], 'J')],
  ),
];

/// Режим на уредите и моделите от този файл за надписа под символа.
Tx? _benchMode(PartState s) {
  final st = s.s.isEmpty ? 0.0 : s.s[0];
  switch (s.type.id) {
    case 'labSupply':
      if (st == 0) return const Tx('CV – напрежение', 'CV – voltage');
      if (st < 0) return const Tx('без отдаване', 'not sourcing');
      return s.u * s.p['I']! > s.p['P']! ? const Tx('CP – мощност', 'CP – power') : const Tx('CC – ток', 'CC – current');
    case 'smu':
      return st == 0 ? const Tx('зададена величина', 'setpoint held') : const Tx('! предел', '! compliance');
    case 'eLoad':
      return s.u > 0 && s.u / s.cur <= s.p['Rmin']! * 1.001 ? const Tx('! напълно отпушен', '! fully on') : null;
    case 'decadeBox':
      return s.cur.abs() > DecadeBox.maxCurrent(s.p) ? const Tx('претоварване!', 'overload!') : null;
    case 'opampR':
      if (s.x.isEmpty) return null;
      return s.x[0].abs() > (s.v[3] - s.v[4]) / 2 - RealOpAmp.headroom - .15 ? const Tx('насищане', 'saturated') : null;
    case 'satInductor':
      return s.cur.abs() > s.p['Isat']! ? const Tx('наситена', 'saturated') : null;
    case 'ratedRes':
      if (s.s.length < 3 || s.s[2] == 0) return null;
      return s.p['fail']! > .5 ? const Tx('отказ: късо съединение', 'failed short') : const Tx('отказ: прекъсване', 'failed open');
    case 'eFuse':
      if (s.s.length > 1 && s.s[1] > 0) return const Tx('топлинно изключване', 'thermal shutdown');
      return s.u > s.cur * s.p['Ron']! * 1.01 && s.cur > 0 ? const Tx('ограничава тока', 'current limiting') : const Tx('отпушен', 'on');
    case 'relayM':
      if (s.s.length < 6) return null;
      return s.s[4] != 0
          ? const Tx('дъга', 'arcing')
          : s.s[5] > 0
          ? const Tx('затворен контакт', 'contact closed')
          : const Tx('отворен контакт', 'contact open');
  }
  return null;
}
