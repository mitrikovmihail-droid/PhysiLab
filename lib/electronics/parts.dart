import 'dart:math' as math;

import '../circuit_solver/devices.dart';
import '../circuit_solver/engine.dart';
import '../circuit_solver/semiconductors.dart';
import '../core/tx.dart';
import 'schematic.dart' show GP;

/// Описание на променлив параметър.
class PSpec {
  const PSpec(
    this.key,
    this.name,
    this.unit,
    this.def,
    this.min,
    this.max, {
    this.log = false,
    this.scale = 1,
    this.step,
    this.toggle = false,
    this.integer = false,
  });
  final String key;
  final Tx name;
  final String unit;

  /// Стойности в показваната единица; SI = стойност·scale.
  final double def, min, max;
  final double scale;

  /// Логаритмичен плъзгач за величини, вариращи с порядъци.
  final bool log;
  final double? step;
  final bool toggle;
  final bool integer;

  double get si => def * scale;
}

class PinDef {
  const PinDef(this.name, this.at, this.role);
  final String name;
  final GP at;
  final Tx role;
}

/// Вътрешен път на тока в компонента, в координати на мрежата (преди
/// завъртане). Токът на пътя е токът, влизащ през извод [pin]
/// (при [out] = true – излизащ).
class InnerPath {
  const InnerPath(this.pin, this.pts, {this.out = false, this.gap = false});
  final int pin;
  final List<(double, double)> pts;
  final bool out;

  /// Между плочите на кондензатор няма пренос на заряд: маркерът спира.
  final bool gap;
}

/// Показвана изходна величина на компонент.
class Readout {
  const Readout(this.name, this.sym, this.value, this.unit);
  final Tx name;
  final String sym;
  final double value;
  final String unit;
}

/// Моментно състояние на компонент – единствен вход за изобразяване,
/// показания и обяснения.
class PartState {
  const PartState(
    this.id,
    this.type,
    this.p,
    this.v,
    this.i,
    this.s,
    this.t, {
    this.x = const [],
  });
  final String id;
  final PartType type;
  final Map<String, double> p;

  /// Потенциали и влизащи токове по изводи.
  final List<double> v, i;
  final List<double> s;
  final double t;

  /// Допълнителни неизвестни на модела.
  final List<double> x;

  double get u => v.length > 1 ? v[0] - v[1] : 0;
  double get cur => i.isEmpty ? 0 : i[0];

  /// Мощност, постъпваща в компонента: P = Σ uₖ·iₖ.
  double get power {
    var w = 0.0;
    for (var k = 0; k < v.length; k++) {
      w += v[k] * i[k];
    }
    return w;
  }
}

enum PartGroup {
  passive,
  semiconductor,
  supply,
  protection,
  electromech,
  analog,
  meter,
}

class PartType {
  const PartType({
    required this.id,
    required this.prefix,
    required this.name,
    required this.group,
    required this.model,
    required this.color,
    this.params = const [],
    this.pins = _two,
    this.body = _twoBody,
    this.paths = _straight,
    this.source = false,
    this.islands,
    this.extras,
    this.isLoad = true,
  });
  final String id, prefix;
  final Tx name;
  final PartGroup group;
  final DeviceModel model;

  /// Цветът на компонента (ARGB); маркерът го приема при преминаване.
  final int color;
  final List<PSpec> params;
  final List<PinDef> pins;
  final List<GP> body;
  final List<InnerPath> paths;

  /// Може да отдава енергия – допустимо начало на последователна демонстрация.
  final bool source;

  /// Групи галванично свързани изводи; null – всички са свързани.
  final List<List<int>>? islands;
  final List<Readout> Function(PartState s)? extras;
  final bool isLoad;

  Map<String, double> get defaults => {for (final q in params) q.key: q.si};
}

const _a = Tx('извод 1', 'terminal 1'), _b = Tx('извод 2', 'terminal 2');
const _two = [PinDef('1', GP(-2, 0), _a), PinDef('2', GP(2, 0), _b)];
const _twoBody = [GP(-2, -1), GP(2, 1)];
const _straight = [
  InnerPath(0, [(-2, 0), (2, 0)]),
];
const _pol = [
  PinDef('+', GP(-2, 0), Tx('положителен полюс', 'positive terminal')),
  PinDef('−', GP(2, 0), Tx('отрицателен полюс', 'negative terminal')),
];
const _ak = [
  PinDef('A', GP(-2, 0), Tx('анод', 'anode')),
  PinDef('K', GP(2, 0), Tx('катод', 'cathode')),
];
const _cap = [
  InnerPath(0, [(-2, 0), (-0.25, 0)]),
  InnerPath(0, [(-0.25, 0), (0.25, 0)], gap: true),
  InnerPath(0, [(0.25, 0), (2, 0)]),
];
const _tri = [
  InnerPath(0, [(1, -2), (1, -1), (0, -0.4), (0, 0)]),
  InnerPath(1, [(-2, 0), (0, 0)]),
  InnerPath(2, [(0, 0), (0, 0.4), (1, 1), (1, 2)], out: true),
];
const _triBody = [GP(-2, -2), GP(2, 2)];
const _fetPins = [
  PinDef('D', GP(1, -2), Tx('дрейн (сток)', 'drain')),
  PinDef('G', GP(-2, 0), Tx('гейт (управляващ електрод)', 'gate')),
  PinDef('S', GP(1, 2), Tx('сорс (исток)', 'source')),
];
const _bjtPins = [
  PinDef('C', GP(1, -2), Tx('колектор', 'collector')),
  PinDef('B', GP(-2, 0), Tx('база', 'base')),
  PinDef('E', GP(1, 2), Tx('емитер', 'emitter')),
];
const _fetIsl = [
  [0, 2],
  [1],
];
const _opPins = [
  PinDef('+', GP(-3, 1), Tx('неинвертиращ вход', 'non-inverting input')),
  PinDef('−', GP(-3, -1), Tx('инвертиращ вход', 'inverting input')),
  PinDef('OUT', GP(3, 0), Tx('изход', 'output')),
];
const _opPaths = [
  InnerPath(2, [(0, 0), (3, 0)], out: true),
];
const _opBody = [GP(-3, -2), GP(3, 2)];
const _scrPins = [
  PinDef('A', GP(-2, 0), Tx('анод', 'anode')),
  PinDef('K', GP(2, 0), Tx('катод', 'cathode')),
  PinDef('G', GP(1, 2), Tx('управляващ електрод', 'gate')),
];
const _scrPaths = [
  InnerPath(0, [(-2, 0), (0.6, 0)]),
  InnerPath(2, [(1, 2), (1, 1), (0.6, 0)]),
  InnerPath(1, [(0.6, 0), (2, 0)], out: true),
];

const _rP = PSpec(
  'R',
  Tx('съпротивление', 'resistance'),
  'Ω',
  100,
  1,
  1e6,
  log: true,
);
const _diodeParams = [
  PSpec(
    'Is',
    Tx('ток на насищане', 'saturation current'),
    'nA',
    2.52,
    1e-3,
    1e3,
    scale: 1e-9,
    log: true,
  ),
  PSpec(
    'n',
    Tx('коефициент на неидеалност', 'ideality factor'),
    '',
    1.752,
    1,
    4,
  ),
  PSpec(
    'Rs',
    Tx('последователно съпротивление', 'series resistance'),
    'Ω',
    0.568,
    0.01,
    20,
    log: true,
  ),
];

List<Readout> _uip(PartState s) => const [];

double _led(PartState s) => math.max(0, s.cur) / (s.p['Imax'] ?? 0.02);

/// Регистър на компонентите за електрически схеми. Нов компонент се добавя
/// с едно описание тук и символ в `visualizations/part_painter.dart`.
class PartLib {
  static PartType of(String id) =>
      all[id] ?? (throw ArgumentError('unknown part $id'));

  static final Map<String, PartType> all = {for (final t in _list) t.id: t};

  static final _list = <PartType>[
    const PartType(
      id: 'gnd',
      prefix: 'GND',
      name: Tx('Маса (0 V)', 'Ground (0 V)'),
      group: PartGroup.supply,
      model: GroundModel(),
      color: 0xFF8FA3B8,
      pins: [PinDef('0', GP(0, 0), Tx('опорен възел', 'reference node'))],
      body: [GP(-1, 0), GP(1, 1)],
      paths: [],
      isLoad: false,
    ),
    // ── Пасивни ──
    PartType(
      id: 'resistor',
      prefix: 'R',
      name: const Tx('Резистор', 'Resistor'),
      group: PartGroup.passive,
      model: const ResistorModel(),
      color: 0xFFFF9F43,
      params: const [
        _rP,
        PSpec(
          'Rθ',
          Tx('топлинно съпротивление', 'thermal resistance'),
          'K/W',
          80,
          1,
          400,
          log: true,
        ),
      ],
      extras: (s) => [
        Readout(
          const Tx('температура', 'temperature'),
          'T',
          25 + s.power * s.p['Rθ']!,
          '°C',
        ),
      ],
    ),
    const PartType(
      id: 'rheostat',
      prefix: 'R',
      name: Tx('Реостат', 'Rheostat'),
      group: PartGroup.passive,
      model: ResistorModel(_rheo),
      color: 0xFFF6B93B,
      params: [
        PSpec(
          'R',
          Tx('максимално съпротивление', 'maximum resistance'),
          'Ω',
          100,
          1,
          1e5,
          log: true,
        ),
        PSpec(
          'k',
          Tx('положение на плъзгача', 'slider position'),
          '',
          0.5,
          0,
          1,
        ),
      ],
      extras: _rheoX,
    ),
    const PartType(
      id: 'pot',
      prefix: 'RP',
      name: Tx('Потенциометър', 'Potentiometer'),
      group: PartGroup.passive,
      model: PotModel(),
      color: 0xFFF8A5C2,
      params: [
        PSpec(
          'R',
          Tx('пълно съпротивление', 'total resistance'),
          'Ω',
          1000,
          10,
          1e6,
          log: true,
        ),
        PSpec(
          'k',
          Tx('положение на плъзгача (от B)', 'wiper position (from B)'),
          '',
          0.5,
          0,
          1,
        ),
      ],
      pins: [
        PinDef('A', GP(-2, 0), Tx('край A', 'end A')),
        PinDef('W', GP(0, -2), Tx('плъзгач', 'wiper')),
        PinDef('B', GP(2, 0), Tx('край B', 'end B')),
      ],
      body: [GP(-2, -2), GP(2, 1)],
      paths: [
        InnerPath(0, [(-2, 0), (0, 0)]),
        InnerPath(1, [(0, -2), (0, 0)]),
        InnerPath(2, [(2, 0), (0, 0)]),
      ],
    ),
    const PartType(
      id: 'ntc',
      prefix: 'NTC',
      name: Tx('Терморезистор NTC', 'NTC thermistor'),
      group: PartGroup.passive,
      model: ResistorModel(ntcResistance),
      color: 0xFF54A0FF,
      params: [
        PSpec('T', Tx('температура', 'temperature'), '°C', 25, -40, 125),
        PSpec(
          'R',
          Tx('съпротивление при 25 °C', 'resistance at 25 °C'),
          'Ω',
          10000,
          100,
          1e6,
          log: true,
        ),
        PSpec(
          'β',
          Tx('материална константа β', 'material constant β'),
          'K',
          3950,
          2000,
          5000,
        ),
      ],
      extras: _ntcX,
    ),
    const PartType(
      id: 'ptc',
      prefix: 'PTC',
      name: Tx('Терморезистор PTC', 'PTC thermistor'),
      group: PartGroup.passive,
      model: ResistorModel(ptcResistance),
      color: 0xFFFF6B6B,
      params: [
        PSpec('T', Tx('температура', 'temperature'), '°C', 25, -40, 125),
        PSpec(
          'R',
          Tx('съпротивление при 25 °C', 'resistance at 25 °C'),
          'Ω',
          1000,
          100,
          1e5,
          log: true,
        ),
      ],
      extras: _ptcX,
    ),
    const PartType(
      id: 'ldr',
      prefix: 'LDR',
      name: Tx('Фоторезистор', 'Photoresistor (LDR)'),
      group: PartGroup.passive,
      model: ResistorModel(ldrResistance),
      color: 0xFFFFD32A,
      params: [
        PSpec(
          'E',
          Tx('осветеност', 'illuminance'),
          'lx',
          100,
          0.1,
          10000,
          log: true,
        ),
        PSpec(
          'R',
          Tx('съпротивление при 10 lx', 'resistance at 10 lx'),
          'Ω',
          15000,
          1000,
          1e5,
          log: true,
        ),
        PSpec('γ', Tx('коефициент γ', 'gamma coefficient'), '', 0.7, 0.5, 1),
      ],
      extras: _ldrX,
    ),
    const PartType(
      id: 'varistor',
      prefix: 'RV',
      name: Tx('Варистор', 'Varistor (MOV)'),
      group: PartGroup.passive,
      model: VaristorModel(),
      color: 0xFF9B59B6,
      params: [
        PSpec(
          'U1',
          Tx('напрежение при 1 mA', 'voltage at 1 mA'),
          'V',
          22,
          5,
          500,
          log: true,
        ),
        PSpec('α', Tx('нелинейност α', 'nonlinearity α'), '', 30, 10, 50),
      ],
    ),
    PartType(
      id: 'capacitor',
      prefix: 'C',
      name: const Tx('Кондензатор', 'Capacitor'),
      group: PartGroup.passive,
      model: const CapacitorModel(),
      color: 0xFF1ABC9C,
      params: const [
        PSpec(
          'C',
          Tx('капацитет', 'capacitance'),
          'µF',
          100,
          1e-6,
          1e4,
          scale: 1e-6,
          log: true,
        ),
        PSpec(
          'U0',
          Tx('начално напрежение', 'initial voltage'),
          'V',
          0,
          -20,
          20,
        ),
      ],
      paths: _cap,
      extras: (s) => [
        Readout(const Tx('заряд', 'charge'), 'q', s.p['C']! * s.u, 'C'),
        Readout(
          const Tx('енергия', 'energy'),
          'W',
          s.p['C']! * s.u * s.u / 2,
          'J',
        ),
      ],
    ),
    PartType(
      id: 'elcap',
      prefix: 'C',
      name: const Tx('Електролитен кондензатор', 'Electrolytic capacitor'),
      group: PartGroup.passive,
      model: const CapacitorModel(),
      color: 0xFF00B894,
      params: const [
        PSpec(
          'C',
          Tx('капацитет', 'capacitance'),
          'µF',
          470,
          0.1,
          1e4,
          scale: 1e-6,
          log: true,
        ),
        PSpec('U0', Tx('начално напрежение', 'initial voltage'), 'V', 0, 0, 50),
        PSpec(
          'Umax',
          Tx('максимално напрежение', 'rated voltage'),
          'V',
          25,
          6.3,
          450,
          log: true,
        ),
      ],
      pins: _pol,
      paths: _cap,
      extras: (s) => [
        Readout(const Tx('заряд', 'charge'), 'q', s.p['C']! * s.u, 'C'),
        Readout(
          const Tx('енергия', 'energy'),
          'W',
          s.p['C']! * s.u * s.u / 2,
          'J',
        ),
      ],
    ),
    PartType(
      id: 'inductor',
      prefix: 'L',
      name: const Tx('Бобина', 'Inductor'),
      group: PartGroup.passive,
      model: const InductorModel(),
      color: 0xFFA55EEA,
      params: const [
        PSpec(
          'L',
          Tx('индуктивност', 'inductance'),
          'mH',
          100,
          1e-3,
          1e4,
          scale: 1e-3,
          log: true,
        ),
        PSpec(
          'r',
          Tx('съпротивление на намотката', 'winding resistance'),
          'Ω',
          0.001,
          0.001,
          100,
          log: true,
        ),
      ],
      extras: (s) => [
        Readout(
          const Tx('енергия на магнитното поле', 'magnetic field energy'),
          'W',
          s.p['L']! * s.cur * s.cur / 2,
          'J',
        ),
        Readout(
          const Tx('потокосцепление', 'flux linkage'),
          'Ψ',
          s.p['L']! * s.cur,
          'Wb',
        ),
      ],
    ),
    PartType(
      id: 'transformer',
      prefix: 'TR',
      name: const Tx('Трансформатор', 'Transformer'),
      group: PartGroup.passive,
      model: const TransformerModel(),
      color: 0xFFE056FD,
      params: const [
        PSpec(
          'N1',
          Tx('навивки – първична', 'primary turns'),
          '',
          200,
          10,
          2000,
          integer: true,
        ),
        PSpec(
          'N2',
          Tx('навивки – вторична', 'secondary turns'),
          '',
          100,
          10,
          2000,
          integer: true,
        ),
        PSpec(
          'L1',
          Tx('индуктивност на първичната', 'primary inductance'),
          'H',
          2,
          1e-3,
          100,
          log: true,
        ),
        PSpec(
          'k',
          Tx('коефициент на връзка', 'coupling coefficient'),
          '',
          0.999,
          0.1,
          0.9999,
        ),
        PSpec(
          'r1',
          Tx('съпротивление – първична', 'primary resistance'),
          'Ω',
          0.5,
          0.01,
          100,
          log: true,
        ),
        PSpec(
          'r2',
          Tx('съпротивление – вторична', 'secondary resistance'),
          'Ω',
          0.2,
          0.01,
          100,
          log: true,
        ),
      ],
      pins: const [
        PinDef(
          'P1',
          GP(-2, -2),
          Tx('първична, начало (•)', 'primary start (•)'),
        ),
        PinDef('P2', GP(-2, 2), Tx('първична, край', 'primary end')),
        PinDef(
          'S1',
          GP(2, -2),
          Tx('вторична, начало (•)', 'secondary start (•)'),
        ),
        PinDef('S2', GP(2, 2), Tx('вторична, край', 'secondary end')),
      ],
      body: const [GP(-2, -2), GP(2, 2)],
      paths: const [
        InnerPath(0, [(-2, -2), (-1, -2), (-1, 2), (-2, 2)]),
        InnerPath(2, [(2, -2), (1, -2), (1, 2), (2, 2)]),
      ],
      islands: const [
        [0, 1],
        [2, 3],
      ],
      source: true,
    ),
    // ── Полупроводникови ──
    const PartType(
      id: 'diode',
      prefix: 'D',
      name: Tx('Изправителен диод', 'Rectifier diode'),
      group: PartGroup.semiconductor,
      model: DiodeModel(),
      color: 0xFF48DBFB,
      params: _diodeParams,
      pins: _ak,
    ),
    const PartType(
      id: 'schottky',
      prefix: 'D',
      name: Tx('Шотки диод', 'Schottky diode'),
      group: PartGroup.semiconductor,
      model: DiodeModel(),
      color: 0xFF0ABDE3,
      params: [
        PSpec(
          'Is',
          Tx('ток на насищане', 'saturation current'),
          'µA',
          1,
          1e-3,
          100,
          scale: 1e-6,
          log: true,
        ),
        PSpec(
          'n',
          Tx('коефициент на неидеалност', 'ideality factor'),
          '',
          1.05,
          1,
          2,
        ),
        PSpec(
          'Rs',
          Tx('последователно съпротивление', 'series resistance'),
          'Ω',
          0.05,
          0.01,
          5,
          log: true,
        ),
      ],
      pins: _ak,
    ),
    const PartType(
      id: 'zener',
      prefix: 'DZ',
      name: Tx('Ценеров диод', 'Zener diode'),
      group: PartGroup.semiconductor,
      model: DiodeModel(),
      color: 0xFF7D5FFF,
      params: [
        PSpec(
          'Uz',
          Tx('напрежение на пробив (при 5 mA)', 'zener voltage (at 5 mA)'),
          'V',
          5.1,
          2.4,
          75,
        ),
        ..._diodeParams,
      ],
      pins: _ak,
    ),
    const PartType(
      id: 'tvs',
      prefix: 'TVS',
      name: Tx('TVS диод', 'TVS diode'),
      group: PartGroup.semiconductor,
      model: DiodeModel(),
      color: 0xFFBE2EDD,
      params: [
        PSpec(
          'Uz',
          Tx('напрежение на пробив', 'breakdown voltage'),
          'V',
          15,
          5,
          200,
          log: true,
        ),
        PSpec(
          'Is',
          Tx('ток на насищане', 'saturation current'),
          'nA',
          1,
          1e-3,
          1e3,
          scale: 1e-9,
          log: true,
        ),
        PSpec(
          'n',
          Tx('коефициент на неидеалност', 'ideality factor'),
          '',
          1.5,
          1,
          3,
        ),
        PSpec(
          'Rs',
          Tx('динамично съпротивление', 'dynamic resistance'),
          'Ω',
          0.1,
          0.01,
          5,
          log: true,
        ),
      ],
      pins: _ak,
    ),
    PartType(
      id: 'led',
      prefix: 'LED',
      name: const Tx('Светодиод', 'LED'),
      group: PartGroup.semiconductor,
      model: const DiodeModel(),
      color: 0xFFFF4757,
      params: const [
        PSpec(
          'Is',
          Tx('ток на насищане', 'saturation current'),
          'nA',
          9.3e-11,
          1e-20,
          1e-3,
          scale: 1e-9,
          log: true,
        ),
        PSpec(
          'n',
          Tx('коефициент на неидеалност', 'ideality factor'),
          '',
          2,
          1,
          4,
        ),
        PSpec(
          'Rs',
          Tx('последователно съпротивление', 'series resistance'),
          'Ω',
          4,
          0.1,
          50,
          log: true,
        ),
        PSpec(
          'λ',
          Tx('дължина на вълната', 'wavelength'),
          'nm',
          630,
          400,
          680,
          scale: 1e-9,
        ),
        PSpec(
          'Inom',
          Tx('номинален ток', 'nominal current'),
          'mA',
          20,
          1,
          1000,
          scale: 1e-3,
          log: true,
        ),
        PSpec(
          'Imax',
          Tx('максимално допустим ток', 'absolute maximum current'),
          'mA',
          30,
          1,
          1500,
          scale: 1e-3,
          log: true,
        ),
      ],
      pins: _ak,
      extras: (s) => [
        Readout(
          const Tx('относителен светлинен поток', 'relative luminous flux'),
          'Φ/Φₙ',
          math.max(0, s.cur) / s.p['Inom']!,
          '',
        ),
        Readout(
          const Tx('натоварване спрямо максимума', 'load vs maximum'),
          'I/Iₘₐₓ',
          _led(s),
          '',
        ),
      ],
    ),
    PartType(
      id: 'photodiode',
      prefix: 'PD',
      name: const Tx('Фотодиод', 'Photodiode'),
      group: PartGroup.semiconductor,
      model: const DiodeModel(photo: _pdPhoto),
      color: 0xFFFFC312,
      params: const [
        PSpec(
          'Ee',
          Tx('облъченост', 'irradiance'),
          'mW/cm²',
          1,
          0,
          10,
          scale: 10,
        ),
        PSpec(
          'S',
          Tx('чувствителност', 'responsivity'),
          'A/W',
          0.55,
          0.05,
          0.7,
        ),
        PSpec(
          'A',
          Tx('активна площ', 'active area'),
          'mm²',
          7.5,
          0.1,
          100,
          scale: 1e-6,
          log: true,
        ),
        PSpec(
          'Is',
          Tx('тъмнинен ток', 'dark current'),
          'nA',
          2,
          0.01,
          100,
          scale: 1e-9,
          log: true,
        ),
        PSpec(
          'n',
          Tx('коефициент на неидеалност', 'ideality factor'),
          '',
          1.2,
          1,
          2,
        ),
        PSpec(
          'Rs',
          Tx('последователно съпротивление', 'series resistance'),
          'Ω',
          10,
          0.1,
          100,
          log: true,
        ),
      ],
      pins: _ak,
      extras: (s) => [
        Readout(
          const Tx('фототок', 'photocurrent'),
          'I_ph',
          _pdPhoto(s.p),
          'A',
        ),
      ],
      source: true,
    ),
    const PartType(
      id: 'npn',
      prefix: 'Q',
      name: Tx('NPN транзистор', 'NPN transistor'),
      group: PartGroup.semiconductor,
      model: BjtModel(1),
      color: 0xFF2ED573,
      params: _bjtP,
      pins: _bjtPins,
      body: _triBody,
      paths: _tri,
      extras: _bjtX,
    ),
    const PartType(
      id: 'pnp',
      prefix: 'Q',
      name: Tx('PNP транзистор', 'PNP transistor'),
      group: PartGroup.semiconductor,
      model: BjtModel(-1),
      color: 0xFFFFA502,
      params: _bjtP,
      pins: _bjtPins,
      body: _triBody,
      paths: _tri,
      extras: _bjtX,
    ),
    const PartType(
      id: 'nmos',
      prefix: 'M',
      name: Tx('MOSFET N-канален', 'N-channel MOSFET'),
      group: PartGroup.semiconductor,
      model: FetModel(1),
      color: 0xFF1E90FF,
      params: _mosP,
      pins: _fetPins,
      body: _triBody,
      paths: _tri,
      islands: _fetIsl,
      extras: _fetX,
    ),
    const PartType(
      id: 'pmos',
      prefix: 'M',
      name: Tx('MOSFET P-канален', 'P-channel MOSFET'),
      group: PartGroup.semiconductor,
      model: FetModel(-1),
      color: 0xFFFF6348,
      params: _mosP,
      pins: _fetPins,
      body: _triBody,
      paths: _tri,
      islands: _fetIsl,
      extras: _fetX,
    ),
    const PartType(
      id: 'njfet',
      prefix: 'J',
      name: Tx('JFET N-канален', 'N-channel JFET'),
      group: PartGroup.semiconductor,
      model: FetModel(1, jfet: true),
      color: 0xFF5352ED,
      params: [
        PSpec(
          'Idss',
          Tx('ток при U_GS = 0', 'current at V_GS = 0'),
          'mA',
          10,
          1,
          50,
          scale: 1e-3,
        ),
        PSpec(
          'Up',
          Tx('напрежение на отсечка', 'pinch-off voltage'),
          'V',
          -3,
          -8,
          -0.5,
        ),
        PSpec(
          'λ',
          Tx('модулация на канала', 'channel-length modulation'),
          '1/V',
          0.01,
          0,
          0.05,
        ),
      ],
      pins: _fetPins,
      body: _triBody,
      paths: _tri,
      islands: _fetIsl,
      extras: _fetX,
    ),
    const PartType(
      id: 'igbt',
      prefix: 'Q',
      name: Tx('IGBT', 'IGBT'),
      group: PartGroup.semiconductor,
      model: IgbtModel(),
      color: 0xFFFF7F50,
      params: [
        PSpec(
          'Ut',
          Tx('прагово напрежение', 'threshold voltage'),
          'V',
          5.5,
          3,
          7,
        ),
        PSpec(
          'K',
          Tx('крутост', 'transconductance parameter'),
          'A/V²',
          2,
          0.1,
          20,
          log: true,
        ),
      ],
      pins: [
        PinDef('C', GP(1, -2), Tx('колектор', 'collector')),
        PinDef('G', GP(-2, 0), Tx('гейт', 'gate')),
        PinDef('E', GP(1, 2), Tx('емитер', 'emitter')),
      ],
      body: _triBody,
      paths: _tri,
      islands: _fetIsl,
    ),
    const PartType(
      id: 'scr',
      prefix: 'VS',
      name: Tx('Тиристор (SCR)', 'Thyristor (SCR)'),
      group: PartGroup.semiconductor,
      model: ThyristorModel(bidirectional: false, gate: true),
      color: 0xFFF368E0,
      params: _thyP,
      pins: _scrPins,
      body: [GP(-2, -1), GP(2, 2)],
      paths: _scrPaths,
      extras: _thyX,
    ),
    const PartType(
      id: 'triac',
      prefix: 'VS',
      name: Tx('Триак', 'Triac'),
      group: PartGroup.semiconductor,
      model: ThyristorModel(bidirectional: true, gate: true),
      color: 0xFFFF9FF3,
      params: _thyP,
      pins: [
        PinDef('MT2', GP(-2, 0), Tx('главен извод 2', 'main terminal 2')),
        PinDef('MT1', GP(2, 0), Tx('главен извод 1', 'main terminal 1')),
        PinDef('G', GP(1, 2), Tx('управляващ електрод', 'gate')),
      ],
      body: [GP(-2, -1), GP(2, 2)],
      paths: _scrPaths,
      extras: _thyX,
    ),
    const PartType(
      id: 'diac',
      prefix: 'VD',
      name: Tx('Диак', 'Diac'),
      group: PartGroup.semiconductor,
      model: ThyristorModel(bidirectional: true, gate: false),
      color: 0xFFC56CF0,
      params: [
        PSpec(
          'Ubo',
          Tx('напрежение на отпушване', 'breakover voltage'),
          'V',
          32,
          20,
          45,
        ),
        PSpec(
          'Ih',
          Tx('ток на задържане', 'holding current'),
          'mA',
          1,
          0.1,
          20,
          scale: 1e-3,
          log: true,
        ),
        PSpec(
          'Ron',
          Tx('съпротивление в отпушено състояние', 'on resistance'),
          'Ω',
          10,
          0.1,
          100,
          log: true,
        ),
      ],
      extras: _thyX,
    ),
    const PartType(
      id: 'opto',
      prefix: 'OC',
      name: Tx('Оптрон', 'Optocoupler'),
      group: PartGroup.semiconductor,
      model: OptoModel(),
      color: 0xFFEE5253,
      params: [
        PSpec(
          'CTR',
          Tx('коефициент на предаване по ток', 'current transfer ratio'),
          '',
          1,
          0.2,
          5,
        ),
      ],
      pins: [
        PinDef('A', GP(-3, -1), Tx('анод на светодиода', 'LED anode')),
        PinDef('K', GP(-3, 1), Tx('катод на светодиода', 'LED cathode')),
        PinDef('C', GP(3, -1), Tx('колектор', 'collector')),
        PinDef('E', GP(3, 1), Tx('емитер', 'emitter')),
      ],
      body: [GP(-3, -2), GP(3, 2)],
      paths: [
        InnerPath(0, [(-3, -1), (-1.2, -1), (-1.2, 1), (-3, 1)]),
        InnerPath(2, [
          (3, -1),
          (1.4, -1),
          (1.0, -0.3),
          (1.0, 0.3),
          (1.4, 1),
          (3, 1),
        ]),
      ],
      islands: [
        [0, 1],
        [2, 3],
      ],
    ),
    // ── Захранване ──
    const PartType(
      id: 'vdc',
      prefix: 'U',
      name: Tx('Постояннотоков източник', 'DC voltage source'),
      group: PartGroup.supply,
      model: VSourceModel(dcWave),
      color: 0xFFFF5E57,
      params: [PSpec('U', Tx('напрежение', 'voltage'), 'V', 10, 0, 400)],
      pins: _pol,
      source: true,
      isLoad: false,
    ),
    PartType(
      id: 'battery',
      prefix: 'E',
      name: const Tx('Батерия', 'Battery'),
      group: PartGroup.supply,
      model: const VSourceModel(dcWave),
      color: 0xFFFF7675,
      params: const [
        PSpec(
          'U',
          Tx('електродвижещо напрежение (ЕДН)', 'electromotive force (EMF)'),
          'V',
          9,
          0.5,
          48,
        ),
        PSpec(
          'r',
          Tx('вътрешно съпротивление', 'internal resistance'),
          'Ω',
          0.5,
          0.001,
          20,
          log: true,
        ),
      ],
      pins: _pol,
      source: true,
      isLoad: false,
      extras: (s) => [
        Readout(
          const Tx('загуби във вътрешното съпротивление', 'internal loss'),
          'P_r',
          s.cur * s.cur * s.p['r']!,
          'W',
        ),
      ],
    ),
    const PartType(
      id: 'vac',
      prefix: 'U',
      name: Tx('Променливотоков източник', 'AC voltage source'),
      group: PartGroup.supply,
      model: VSourceModel(sineWave, acAmp: sineAmp),
      color: 0xFFFDCB6E,
      params: [
        PSpec('U', Tx('ефективно напрежение', 'RMS voltage'), 'V', 12, 0, 400),
        PSpec('f', Tx('честота', 'frequency'), 'Hz', 50, 0.1, 1e6, log: true),
        PSpec('φ', Tx('начална фаза', 'initial phase'), '°', 0, -180, 180),
      ],
      source: true,
      isLoad: false,
    ),
    const PartType(
      id: 'pulse',
      prefix: 'UG',
      name: Tx('Импулсен генератор', 'Pulse generator'),
      group: PartGroup.supply,
      model: VSourceModel(pulseWave),
      color: 0xFFE17055,
      params: [
        PSpec('U', Tx('амплитуда', 'amplitude'), 'V', 5, 0, 400),
        PSpec('f', Tx('честота', 'frequency'), 'Hz', 1, 0.01, 1e6, log: true),
        PSpec('D', Tx('коефициент на запълване', 'duty cycle'), '', 0.5, 0, 1),
      ],
      pins: _pol,
      source: true,
      isLoad: false,
    ),
    const PartType(
      id: 'idc',
      prefix: 'J',
      name: Tx('Източник на ток', 'Current source'),
      group: PartGroup.supply,
      model: ISourceModel(),
      color: 0xFFFAB1A0,
      params: [
        PSpec('I', Tx('ток', 'current'), 'mA', 10, 0, 10000, scale: 1e-3),
      ],
      pins: _pol,
      source: true,
      isLoad: false,
    ),
    PartType(
      id: 'solar',
      prefix: 'PV',
      name: const Tx('Слънчева клетка', 'Solar cell'),
      group: PartGroup.supply,
      model: const DiodeModel(photo: _solPhoto),
      color: 0xFF0984E3,
      params: const [
        PSpec('G', Tx('облъченост', 'irradiance'), 'W/m²', 1000, 0, 1200),
        PSpec(
          'Isc',
          Tx(
            'ток на късо съединение при 1000 W/m²',
            'short-circuit current at 1000 W/m²',
          ),
          'A',
          3,
          0.1,
          10,
        ),
        PSpec(
          'Is',
          Tx('ток на насищане', 'saturation current'),
          'nA',
          1,
          1e-3,
          1e3,
          scale: 1e-9,
          log: true,
        ),
        PSpec(
          'n',
          Tx('коефициент на неидеалност', 'ideality factor'),
          '',
          1.1,
          1,
          2,
        ),
        PSpec(
          'Rs',
          Tx('последователно съпротивление', 'series resistance'),
          'Ω',
          0.01,
          0.001,
          0.5,
          log: true,
        ),
        PSpec(
          'Rsh',
          Tx('шунтиращо съпротивление', 'shunt resistance'),
          'Ω',
          100,
          1,
          1e4,
          log: true,
        ),
      ],
      pins: _pol,
      source: true,
      isLoad: false,
      extras: (s) => [
        Readout(
          const Tx('отдавана мощност', 'delivered power'),
          'P',
          -s.power,
          'W',
        ),
      ],
    ),
    // ── Комутация и защита ──
    const PartType(
      id: 'switch',
      prefix: 'S',
      name: Tx('Превключвател', 'Switch'),
      group: PartGroup.protection,
      model: SwitchModel(),
      color: 0xFFDFE6E9,
      params: [
        PSpec('on', Tx('затворен', 'closed'), '', 1, 0, 1, toggle: true),
      ],
      isLoad: false,
    ),
    const PartType(
      id: 'button',
      prefix: 'SB',
      name: Tx('Бутон', 'Push button'),
      group: PartGroup.protection,
      model: SwitchModel(),
      color: 0xFFB2BEC3,
      params: [
        PSpec('on', Tx('натиснат', 'pressed'), '', 0, 0, 1, toggle: true),
      ],
      isLoad: false,
    ),
    const PartType(
      id: 'tswitch',
      prefix: 'S',
      name: Tx('Ключ, превключващ в момент t₀', 'Switch operating at t₀'),
      group: PartGroup.protection,
      model: SwitchModel(timedClosed),
      color: 0xFFDFE6E9,
      params: [
        PSpec(
          't0',
          Tx('момент на превключване', 'switching instant'),
          'ms',
          10,
          0,
          1e4,
          scale: 1e-3,
        ),
        PSpec(
          'on',
          Tx('първоначално затворен', 'initially closed'),
          '',
          0,
          0,
          1,
          toggle: true,
        ),
      ],
      isLoad: false,
    ),
    const PartType(
      id: 'pwm',
      prefix: 'S',
      name: Tx('ШИМ ключ', 'PWM switch'),
      group: PartGroup.protection,
      model: SwitchModel(pwmClosed),
      color: 0xFF55EFC4,
      params: [
        PSpec(
          'f',
          Tx('честота на комутация', 'switching frequency'),
          'kHz',
          20,
          0.001,
          500,
          scale: 1e3,
          log: true,
        ),
        PSpec(
          'D',
          Tx('коефициент на запълване', 'duty cycle'),
          '',
          0.5,
          0.02,
          0.98,
        ),
        PSpec(
          'inv',
          Tx('в противофаза', 'inverted phase'),
          '',
          0,
          0,
          1,
          toggle: true,
        ),
        PSpec(
          'Ron',
          Tx('съпротивление във включено състояние', 'on resistance'),
          'Ω',
          0.01,
          0.001,
          1,
          log: true,
        ),
      ],
      isLoad: false,
    ),
    PartType(
      id: 'fuse',
      prefix: 'FU',
      name: const Tx('Предпазител', 'Fuse'),
      group: PartGroup.protection,
      model: const FuseModel(),
      color: 0xFFFFEAA7,
      params: const [
        PSpec(
          'In',
          Tx('номинален ток', 'rated current'),
          'A',
          1,
          0.05,
          32,
          log: true,
        ),
        PSpec(
          'I2t',
          Tx('интеграл на топене I²t', 'melting integral I²t'),
          'A²s',
          2,
          0.01,
          1000,
          log: true,
        ),
        PSpec(
          'Rf',
          Tx('съпротивление', 'resistance'),
          'Ω',
          0.05,
          0.001,
          1,
          log: true,
        ),
      ],
      extras: (s) => [
        Readout(
          const Tx(
            'натрупан топлинен интеграл',
            'accumulated melting integral',
          ),
          '∫(I²−Iₙ²)dt',
          s.s.isEmpty ? 0 : s.s[0],
          'A²s',
        ),
      ],
      isLoad: false,
    ),
    PartType(
      id: 'breaker',
      prefix: 'QF',
      name: const Tx('Автоматичен прекъсвач', 'Circuit breaker'),
      group: PartGroup.protection,
      model: const FuseModel(magnetic: true),
      color: 0xFF74B9FF,
      params: const [
        PSpec(
          'In',
          Tx('номинален ток', 'rated current'),
          'A',
          10,
          1,
          63,
          log: true,
        ),
        PSpec(
          'm',
          Tx('кратност на мигновено изключване', 'instantaneous trip multiple'),
          '',
          5,
          3,
          20,
        ),
        PSpec(
          'I2t',
          Tx('топлинен праг', 'thermal threshold'),
          'A²s',
          2000,
          1,
          1e5,
          log: true,
        ),
        PSpec(
          'Rf',
          Tx('съпротивление', 'resistance'),
          'Ω',
          0.01,
          0.001,
          0.1,
          log: true,
        ),
      ],
      extras: (s) => [
        Readout(
          const Tx('топлинно натоварване', 'thermal load'),
          '∫(I²−Iₙ²)dt',
          s.s.isEmpty ? 0 : s.s[0],
          'A²s',
        ),
      ],
      isLoad: false,
    ),
    const PartType(
      id: 'relay',
      prefix: 'K',
      name: Tx('Реле', 'Relay'),
      group: PartGroup.protection,
      model: RelayModel(),
      color: 0xFF81ECEC,
      params: [
        PSpec(
          'L',
          Tx('индуктивност на намотката', 'coil inductance'),
          'mH',
          200,
          1,
          2000,
          scale: 1e-3,
          log: true,
        ),
        PSpec(
          'r',
          Tx('съпротивление на намотката', 'coil resistance'),
          'Ω',
          120,
          1,
          5000,
          log: true,
        ),
        PSpec(
          'Ion',
          Tx('ток на задействане', 'pick-up current'),
          'mA',
          60,
          1,
          500,
          scale: 1e-3,
        ),
        PSpec(
          'Ioff',
          Tx('ток на отпускане', 'drop-out current'),
          'mA',
          20,
          1,
          400,
          scale: 1e-3,
        ),
      ],
      pins: [
        PinDef('A1', GP(-3, -2), Tx('намотка', 'coil')),
        PinDef('A2', GP(-3, 2), Tx('намотка', 'coil')),
        PinDef('COM', GP(2, 2), Tx('общ контакт', 'common contact')),
        PinDef(
          'NO',
          GP(3, -2),
          Tx('нормално отворен контакт', 'normally open contact'),
        ),
        PinDef(
          'NC',
          GP(1, -2),
          Tx('нормално затворен контакт', 'normally closed contact'),
        ),
      ],
      body: [GP(-3, -2), GP(3, 2)],
      paths: [
        InnerPath(0, [(-3, -2), (-2, -2), (-2, 2), (-3, 2)]),
        InnerPath(3, [(3, -2), (3, -1), (2, 1), (2, 2)]),
        InnerPath(4, [(1, -2), (1, -1), (2, 1), (2, 2)]),
      ],
      islands: [
        [0, 1],
        [2, 3, 4],
      ],
    ),
    // ── Товари ──
    PartType(
      id: 'lamp',
      prefix: 'HL',
      name: const Tx('Електрическа крушка', 'Incandescent lamp'),
      group: PartGroup.electromech,
      model: const LampModel(),
      color: 0xFFFFF200,
      params: const [
        PSpec(
          'Un',
          Tx('номинално напрежение', 'rated voltage'),
          'V',
          12,
          1.5,
          240,
          log: true,
        ),
        PSpec(
          'Pn',
          Tx('номинална мощност', 'rated power'),
          'W',
          5,
          0.2,
          200,
          log: true,
        ),
        PSpec(
          'τ',
          Tx('топлинна времеконстанта', 'thermal time constant'),
          's',
          0.05,
          0.005,
          0.5,
          log: true,
        ),
      ],
      extras: (s) => [
        Readout(
          const Tx('температура на жичката', 'filament temperature'),
          'T',
          s.s.isEmpty ? 0 : s.s[0],
          'K',
        ),
        Readout(
          const Tx('съпротивление в момента', 'present resistance'),
          'R',
          s.s.isEmpty ? 0 : LampModel.resistance(s.p, s.s[0]),
          'Ω',
        ),
      ],
    ),
    PartType(
      id: 'motor',
      prefix: 'M',
      name: const Tx('Постояннотоков двигател', 'DC motor'),
      group: PartGroup.electromech,
      model: const MotorModel(),
      color: 0xFF7BED9F,
      params: const [
        PSpec(
          'kφ',
          Tx('константа на двигателя', 'motor constant'),
          'V·s/rad',
          0.05,
          0.005,
          1,
          log: true,
        ),
        PSpec(
          'Ra',
          Tx('съпротивление на котвата', 'armature resistance'),
          'Ω',
          2,
          0.05,
          50,
          log: true,
        ),
        PSpec(
          'La',
          Tx('индуктивност на котвата', 'armature inductance'),
          'mH',
          1,
          0.01,
          50,
          scale: 1e-3,
          log: true,
        ),
        PSpec(
          'J',
          Tx('инерционен момент', 'moment of inertia'),
          'g·cm²',
          200,
          1,
          1e4,
          scale: 1e-7,
          log: true,
        ),
        PSpec(
          'b',
          Tx('вискозно триене', 'viscous friction'),
          'µN·m·s',
          20,
          0.1,
          1000,
          scale: 1e-6,
          log: true,
        ),
        PSpec(
          'M',
          Tx('товарен момент', 'load torque'),
          'mN·m',
          20,
          0,
          500,
          scale: 1e-3,
        ),
      ],
      pins: _pol,
      extras: (s) => [
        Readout(
          const Tx('обороти', 'speed'),
          'n',
          s.x.length < 2 ? 0 : s.x[1] * 30 / math.pi,
          'min⁻¹',
        ),
        Readout(
          const Tx('обратно ЕДН', 'back EMF'),
          'e',
          s.x.length < 2 ? 0 : s.x[1] * s.p['kφ']!,
          'V',
        ),
        Readout(
          const Tx('въртящ момент', 'torque'),
          'M',
          s.cur * s.p['kφ']!,
          'N·m',
        ),
      ],
    ),
    PartType(
      id: 'emagnet',
      prefix: 'YA',
      name: const Tx('Електромагнит / соленоид', 'Electromagnet / solenoid'),
      group: PartGroup.electromech,
      model: const InductorModel(),
      color: 0xFFC44569,
      params: const [
        PSpec(
          'N',
          Tx('брой навивки', 'turns'),
          '',
          500,
          10,
          5000,
          integer: true,
        ),
        PSpec('l', Tx('дължина', 'length'), 'cm', 10, 1, 50, scale: 1e-2),
        PSpec(
          'r',
          Tx('съпротивление', 'resistance'),
          'Ω',
          6,
          0.1,
          100,
          log: true,
        ),
        PSpec(
          'L',
          Tx('индуктивност', 'inductance'),
          'mH',
          5,
          0.1,
          1000,
          scale: 1e-3,
          log: true,
        ),
      ],
      extras: (s) => [
        Readout(
          const Tx('индукция във въздушна сърцевина', 'air-core flux density'),
          'B',
          4e-7 * math.pi * s.p['N']! * s.cur / s.p['l']!,
          'T',
        ),
      ],
    ),
    const PartType(
      id: 'speaker',
      prefix: 'BA',
      name: Tx('Високоговорител', 'Loudspeaker'),
      group: PartGroup.electromech,
      model: InductorModel(),
      color: 0xFFCF6A87,
      params: [
        PSpec(
          'r',
          Tx('съпротивление на бобината', 'voice coil resistance'),
          'Ω',
          7.2,
          2,
          32,
        ),
        PSpec(
          'L',
          Tx('индуктивност', 'inductance'),
          'mH',
          0.5,
          0.01,
          5,
          scale: 1e-3,
          log: true,
        ),
        PSpec(
          'Bl',
          Tx('силов фактор B·l', 'force factor B·l'),
          'T·m',
          7,
          1,
          20,
        ),
      ],
      extras: _spkX,
    ),
    // ── Аналогови ──
    const PartType(
      id: 'opamp',
      prefix: 'DA',
      name: Tx('Операционен усилвател', 'Operational amplifier'),
      group: PartGroup.analog,
      model: OpAmpModel(),
      color: 0xFFA29BFE,
      params: [
        PSpec(
          'A',
          Tx('усилване без обратна връзка', 'open-loop gain'),
          '',
          1e5,
          1e3,
          1e7,
          log: true,
        ),
        PSpec('Us', Tx('захранване ±U', 'supply ±U'), 'V', 15, 3, 18),
      ],
      pins: _opPins,
      body: _opBody,
      paths: _opPaths,
      source: true,
      isLoad: false,
    ),
    const PartType(
      id: 'comparator',
      prefix: 'DA',
      name: Tx('Компаратор', 'Comparator'),
      group: PartGroup.analog,
      model: ComparatorModel(),
      color: 0xFF6C5CE7,
      params: [
        PSpec(
          'Uoh',
          Tx('високо изходно ниво', 'output high level'),
          'V',
          5,
          0,
          15,
        ),
        PSpec(
          'Uol',
          Tx('ниско изходно ниво', 'output low level'),
          'V',
          0,
          -15,
          5,
        ),
        PSpec(
          'Uh',
          Tx('вътрешен хистерезис', 'internal hysteresis'),
          'mV',
          0,
          0,
          500,
          scale: 1e-3,
        ),
        PSpec(
          'init',
          Tx('начално състояние', 'initial state'),
          '',
          1,
          0,
          1,
          toggle: true,
        ),
      ],
      pins: _opPins,
      body: _opBody,
      paths: _opPaths,
      source: true,
      isLoad: false,
    ),
    const PartType(
      id: 'ne555',
      prefix: 'DA',
      name: Tx('Таймер 555', '555 timer'),
      group: PartGroup.analog,
      model: Timer555Model(),
      color: 0xFF00CEC9,
      pins: [
        PinDef('VCC', GP(0, -4), Tx('захранване', 'supply')),
        PinDef('GND', GP(0, 4), Tx('маса', 'ground')),
        PinDef(
          'TRIG',
          GP(-4, 2),
          Tx('пусков вход (< ⅓ Ucc)', 'trigger input (< ⅓ Vcc)'),
        ),
        PinDef(
          'THR',
          GP(-4, 0),
          Tx('прагов вход (> ⅔ Ucc)', 'threshold input (> ⅔ Vcc)'),
        ),
        PinDef('OUT', GP(4, 0), Tx('изход', 'output')),
        PinDef('DIS', GP(-4, -2), Tx('разряден ключ', 'discharge')),
      ],
      body: [GP(-4, -4), GP(4, 4)],
      paths: [
        InnerPath(0, [(0, -4), (0, 0)]),
        InnerPath(4, [(4, 0), (0, 0)]),
        InnerPath(5, [(-4, -2), (0, -2), (0, 0)]),
        InnerPath(1, [(0, 0), (0, 4)], out: true),
      ],
      isLoad: false,
    ),
    const PartType(
      id: 'regulator',
      prefix: 'DA',
      name: Tx('Линеен стабилизатор', 'Linear regulator'),
      group: PartGroup.analog,
      model: RegulatorModel(),
      color: 0xFF0FB9B1,
      params: [
        PSpec(
          'Un',
          Tx('изходно напрежение', 'output voltage'),
          'V',
          5,
          1.2,
          24,
        ),
        PSpec(
          'Udo',
          Tx('минимална разлика вход–изход', 'dropout voltage'),
          'V',
          2,
          0.1,
          3,
        ),
      ],
      pins: [
        PinDef('IN', GP(-3, 0), Tx('вход', 'input')),
        PinDef('GND', GP(0, 2), Tx('маса', 'ground')),
        PinDef('OUT', GP(3, 0), Tx('изход', 'output')),
      ],
      body: [GP(-3, -2), GP(3, 2)],
      paths: [
        InnerPath(0, [(-3, 0), (0, 0)]),
        InnerPath(1, [(0, 0), (0, 2)], out: true),
        InnerPath(2, [(0, 0), (3, 0)], out: true),
      ],
    ),
    // ── Измервателни ──
    const PartType(
      id: 'ammeter',
      prefix: 'PA',
      name: Tx('Амперметър', 'Ammeter'),
      group: PartGroup.meter,
      model: AmmeterModel(),
      color: 0xFFF5F6FA,
      extras: _uip,
      isLoad: false,
    ),
    const PartType(
      id: 'voltmeter',
      prefix: 'PV',
      name: Tx('Волтметър', 'Voltmeter'),
      group: PartGroup.meter,
      model: ResistorModel(_vmR),
      color: 0xFFF5F6FA,
      isLoad: false,
    ),
  ];
}

double _vmR(Map<String, double> p) => 1e10;
double _rheo(Map<String, double> p) => p['R']! * p['k']!;
List<Readout> _rx(double r) => [
  Readout(
    const Tx('съпротивление в момента', 'present resistance'),
    'R',
    r,
    'Ω',
  ),
];
List<Readout> _rheoX(PartState s) => _rx(_rheo(s.p));
List<Readout> _ntcX(PartState s) => _rx(ntcResistance(s.p));
List<Readout> _ptcX(PartState s) => _rx(ptcResistance(s.p));
List<Readout> _ldrX(PartState s) => _rx(ldrResistance(s.p));
double _pdPhoto(Map<String, double> p) => p['Ee']! * p['S']! * p['A']!;
double _solPhoto(Map<String, double> p) => p['Isc']! * p['G']! / 1000;
List<Readout> _spkX(PartState s) => [
  Readout(
    const Tx('сила върху мембраната', 'force on the cone'),
    'F',
    s.p['Bl']! * s.cur,
    'N',
  ),
];

const _bjtP = [
  PSpec(
    'β',
    Tx('коефициент на усилване по ток β', 'current gain β'),
    '',
    150,
    20,
    500,
    log: true,
  ),
  PSpec(
    'Is',
    Tx('ток на насищане', 'saturation current'),
    'fA',
    10,
    0.1,
    1000,
    scale: 1e-15,
    log: true,
  ),
];
const _mosP = [
  PSpec('Ut', Tx('прагово напрежение', 'threshold voltage'), 'V', 2, 0.5, 5),
  PSpec(
    'K',
    Tx('крутост K', 'transconductance parameter K'),
    'mA/V²',
    200,
    0.1,
    5000,
    scale: 1e-3,
    log: true,
  ),
  PSpec(
    'λ',
    Tx('модулация на канала', 'channel-length modulation'),
    '1/V',
    0.01,
    0,
    0.05,
  ),
];
const _thyP = [
  PSpec(
    'Igt',
    Tx('ток на отпушване по гейта', 'gate trigger current'),
    'mA',
    5,
    0.1,
    50,
    scale: 1e-3,
    log: true,
  ),
  PSpec(
    'Ih',
    Tx('ток на задържане', 'holding current'),
    'mA',
    10,
    0.1,
    100,
    scale: 1e-3,
    log: true,
  ),
  PSpec(
    'Ron',
    Tx('съпротивление в отпушено състояние', 'on resistance'),
    'Ω',
    0.05,
    0.001,
    1,
    log: true,
  ),
];

/// Режим на биполярен транзистор според поляризацията на двата прехода.
Tx bjtMode(PartState s) {
  final pol = s.type.id == 'pnp' ? -1 : 1;
  final be = pol * (s.v[1] - s.v[2]), bc = pol * (s.v[1] - s.v[0]);
  if (be < 0.5 && bc < 0.5) return const Tx('запушен', 'cut-off');
  if (be >= 0.5 && bc < 0.4) return const Tx('активен', 'active');
  if (be >= 0.5) return const Tx('наситен', 'saturation');
  return const Tx('инверсен', 'reverse active');
}

Tx fetMode(PartState s) {
  final j = s.type.id == 'njfet';
  final pol = s.type.id == 'pmos' ? -1 : 1;
  final ov = pol * (s.v[1] - s.v[2]) - FetModel.vtOf(s.p, j);
  if (ov <= 0) return const Tx('запушен', 'cut-off');
  return pol * (s.v[0] - s.v[2]) < ov
      ? const Tx('линеен (омичен)', 'triode (ohmic)')
      : const Tx('насищане на канала', 'saturation');
}

/// Текстово състояние на компонента за надписа под символа.
Tx? partMode(PartState s) => switch (s.type.id) {
  'npn' || 'pnp' => bjtMode(s),
  'nmos' || 'pmos' || 'njfet' => fetMode(s),
  'scr' || 'triac' || 'diac' =>
    s.s.isNotEmpty && s.s[0] != 0
        ? const Tx('отпушен', 'conducting')
        : const Tx('запушен', 'blocking'),
  'fuse' =>
    s.s.length > 1 && s.s[1] > 0.5 ? const Tx('изгорял', 'blown') : null,
  'breaker' =>
    s.s.length > 1 && s.s[1] > 0.5 ? const Tx('изключил', 'tripped') : null,
  'relay' =>
    s.s.length > 2 && s.s[2] > 0.5
        ? const Tx('задействано', 'energised')
        : const Tx('отпуснато', 'released'),
  'led' => _led(s) > 1 ? const Tx('претоварване!', 'overload!') : null,
  'elcap' =>
    s.u < -0.5
        ? const Tx('обратен поляритет!', 'reverse polarity!')
        : (s.u > s.p['Umax']!
              ? const Tx('превишено напрежение!', 'overvoltage!')
              : null),
  'opamp' =>
    s.s.isNotEmpty && s.s[0] != 0 ? const Tx('насищане', 'saturated') : null,
  'motor' =>
    s.x.length > 1 && s.x[1].abs() < 1e-6 && s.cur.abs() > 1e-6
        ? const Tx('спрян ротор', 'stalled')
        : null,
  _ => null,
};

List<Readout> _bjtX(PartState s) => [
  Readout(const Tx('ток на базата', 'base current'), 'I_B', s.i[1].abs(), 'A'),
  Readout(
    const Tx('ток на колектора', 'collector current'),
    'I_C',
    s.i[0].abs(),
    'A',
  ),
  Readout(
    const Tx('напрежение колектор–емитер', 'collector–emitter voltage'),
    'U_CE',
    s.v[0] - s.v[2],
    'V',
  ),
  Readout(
    const Tx('напрежение база–емитер', 'base–emitter voltage'),
    'U_BE',
    s.v[1] - s.v[2],
    'V',
  ),
];
List<Readout> _fetX(PartState s) => [
  Readout(
    const Tx('напрежение гейт–сорс', 'gate–source voltage'),
    'U_GS',
    s.v[1] - s.v[2],
    'V',
  ),
  Readout(
    const Tx('напрежение дрейн–сорс', 'drain–source voltage'),
    'U_DS',
    s.v[0] - s.v[2],
    'V',
  ),
  Readout(const Tx('ток на дрейна', 'drain current'), 'I_D', s.i[0].abs(), 'A'),
];
List<Readout> _thyX(PartState s) => [
  Readout(
    const Tx('проводи', 'conducting'),
    'S',
    s.s.isEmpty ? 0 : s.s[0].abs(),
    '',
  ),
];

/// Символът за маса няма собствен ток – участва само в топологията.
class GroundModel extends DeviceModel {
  const GroundModel();
  @override
  int get pins => 1;
  @override
  void stamp(Ctx c, Dev d) {}
  @override
  void stampAc(AcCtx c, Dev d) {}
  @override
  void currents(Ctx c, Dev d, List<double> out) => out[0] = 0;
}
