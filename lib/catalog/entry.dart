import '../core/numerics.dart';
import '../core/step.dart';
import '../core/tx.dart';
import '../circuit_solver/engine.dart' show Snapshot, CircuitError;
import '../digital/logic.dart';
import '../electronics/circuit_sim.dart';
import '../electronics/parts.dart';
import '../electronics/schematic.dart';
import '../visualizations/pen.dart';

export '../core/step.dart';
export '../core/tx.dart';
export '../electronics/parts.dart' show PSpec;
export '../visualizations/pen.dart' show Vals, Pen;

/// Раздели от началния екран.
enum Section {
  laws(Tx('Физични закони', 'Laws of physics')),
  electrotech(Tx('Електротехника', 'Electrical engineering')),
  electronics(Tx('Електроника', 'Electronics')),
  components(Tx('Електрически компоненти', 'Electrical components')),
  digital(Tx('Цифрова електроника', 'Digital electronics')),
  telecom(Tx('Телекомуникации', 'Telecommunications'));

  const Section(this.name_);
  final Tx name_;
}

enum Cat {
  mechanics(Section.laws, Tx('Класическа механика', 'Classical mechanics')),
  em(Section.laws, Tx('Електричество и магнетизъм', 'Electricity and magnetism')),
  thermo(Section.laws, Tx('Термодинамика и молекулна физика', 'Thermodynamics and molecular physics')),
  fluids(Section.laws, Tx('Флуиди и аеродинамика', 'Fluids and aerodynamics')),
  waves(Section.laws, Tx('Трептения, вълни и акустика', 'Oscillations, waves and acoustics')),
  optics(Section.laws, Tx('Оптика', 'Optics')),
  quantum(Section.laws, Tx('Атомна и квантова физика', 'Atomic and quantum physics')),
  nuclear(Section.laws, Tx('Ядрена физика', 'Nuclear physics')),
  relativity(Section.laws, Tx('Относителност и астрофизика', 'Relativity and astrophysics')),
  advanced(Section.laws, Tx('Допълнителни научни области', 'Further scientific fields')),
  dcCircuits(Section.electrotech, Tx('Постоянен ток', 'Direct current')),
  acCircuits(Section.electrotech, Tx('Променлив ток и преходни процеси', 'Alternating current and transients')),
  machines(Section.electrotech, Tx('Електрически машини', 'Electrical machines')),
  analog(Section.electronics, Tx('Аналогова електроника', 'Analogue electronics')),
  power(Section.electronics, Tx('Захранване и преобразуватели', 'Power supplies and converters')),
  meters(Section.electronics, Tx('Измервателни инструменти', 'Measuring instruments')),
  passive(Section.components, Tx('Пасивни компоненти', 'Passive components')),
  semi(Section.components, Tx('Полупроводникови компоненти', 'Semiconductor devices')),
  supply(Section.components, Tx('Захранващи и защитни', 'Supply and protection')),
  electromech(Section.components, Tx('Електромеханични', 'Electromechanical')),
  sensors(Section.components, Tx('Сензори и преобразуватели', 'Sensors and transducers')),
  tubes(Section.components, Tx('Електронни лампи и дисплеи', 'Electron tubes and displays')),
  wiring(Section.components, Tx('Съединители и кабели', 'Connectors and cables')),
  gates(Section.digital, Tx('Логически елементи', 'Logic gates')),
  sequential(Section.digital, Tx('Тригери, броячи и регистри', 'Flip-flops, counters and registers')),
  combinational(Section.digital, Tx('Комбинационни схеми', 'Combinational circuits')),
  ics(Section.digital, Tx('Логически интегрални схеми', 'Logic integrated circuits')),
  telecom(Section.telecom, Tx('Сигнали и модулации', 'Signals and modulation')),
  links(Section.telecom, Tx('Преносна среда и антени', 'Transmission media and antennas')),
  coding(Section.telecom, Tx('Кодиране и капацитет', 'Coding and capacity'));

  const Cat(this.section, this.name_);
  final Section section;
  final Tx name_;
}

enum Level {
  basic(Tx('Основно', 'Basic')),
  school(Tx('Средно', 'Secondary')),
  university(Tx('Университетско', 'University')),
  advanced(Tx('Напреднало', 'Advanced'));

  const Level(this.name_);
  final Tx name_;
}

/// Запис в каталога: закон, модел или компонент.
class Entry {
  Entry(
    this.id,
    this.cat,
    this.level,
    this.name,
    this.desc, {
    required this.demos,
    required this.cond,
    this.limits,
    required this.src,
    this.formula,
    this.tags = '',
    this.uses,
    this.part,
    this.pins,
  });
  final String id;
  final Cat cat;
  final Level level;
  final Tx name;
  final Tx desc;

  /// Условия за приложимост и предположения.
  final Tx cond;
  final Tx? limits;

  /// Ключове към `sources.dart`.
  final List<String> src;

  /// Водеща формула за списъците и търсачката.
  final String? formula;
  final String tags;
  final Tx? uses;

  /// Тип компонент (за символ, изводи и параметри).
  final String? part;
  final List<(String, Tx)>? pins;
  final List<Demo> demos;

  bool get isComponent => cat.section == Section.components || cat == Cat.meters;
}

sealed class Demo {
  const Demo(this.title);
  final Tx title;
}

/// Изходна величина на модела.
class Out {
  const Out(this.key, this.name, this.unit, this.f, {this.show = true});
  final String key;
  final Tx name;
  final String unit;
  final double Function(Vals v) f;
  final bool show;
}

/// Диференциален модел на сцената.
class OdeModel {
  const OdeModel(this.y0, this.f, this.dt);
  final List<double> Function(Vals v) y0;
  final Deriv Function(Vals v) f;
  final double dt;
}

/// Изрично условие, при което формулата е физически приложима.
/// Не променя числената стойност; извън областта моделът няма резултат.
class DomainRule {
  const DomainRule(this.reason, this.valid);
  final Tx reason;
  final bool Function(Vals v, double result) valid;
}

/// Научна сцена: параметри → изчислени величини → стъпки и рисунка.
class SceneDemo extends Demo {
  const SceneDemo(
    this.params,
    this.outs,
    this.steps,
    this.paint, {
    Tx title = const Tx('Интерактивна симулация', 'Interactive simulation'),
    this.ode,
    this.rate = 1,
    this.is3d = false,
    this.domains = const {},
  }) : super(title);
  final List<PSpec> params;
  final List<Out> outs;
  final List<CalcStep> Function(Vals v) steps;
  final void Function(Pen p) paint;
  final OdeModel? ode;

  /// Симулирани секунди за една реална секунда.
  final double rate;
  final bool is3d;
  final Map<String, DomainRule> domains;

  Vals compute(Map<String, double> p) {
    final v = Vals({for (final s in params) s.key: p[s.key] ?? s.si});
    for (final o in outs) {
      final result = o.f(v), rule = domains[o.key];
      if (rule != null && !rule.valid(v, result)) {
        v.unavailable[o.key] = rule.reason;
        v.map[o.key] = double.nan;
      } else {
        v.map[o.key] = result;
      }
    }
    return v;
  }

  /// Стъпките, допълнени със стойностите, единиците и ъглите на модела.
  List<CalcStep> resolved(Vals v) {
    final u = units;
    final ang = {
      for (final e in u.entries)
        if (e.value == '°') e.key,
    };
    return [
      for (final s in steps(v))
        CalcStep(
          s.title,
          formula: s.formula,
          note: v.unavailable[s.resultKey] ?? s.note,
          focus: s.focus,
          at: s.at,
          lawOnly: s.lawOnly || v.unavailable.containsKey(s.resultKey),
          tol: s.tol, //
          vars: s.vars.isEmpty ? v.map : {...v.map, ...s.vars},
          angles: ang,
          unit: s.unit.isNotEmpty || s.lawOnly ? s.unit : (u[s.resultKey] ?? ''),
        ),
    ];
  }

  Map<String, String> get units => {for (final s in params) s.key: _base(s), for (final o in outs) o.key: o.unit};

  /// Базовата единица на параметър с мащаб (cm → m, nm → m).
  static String _base(PSpec s) => s.unit == '°' ? '°' : (s.scale == 1 ? s.unit : siUnitOf(s.unit));
}

String siUnitOf(String u) => switch (u) {
  'cm' || 'mm' || 'µm' || 'nm' || 'pm' || 'fm' || 'km' || 'Mm' || 'AU' || 'ly' || 'Å' || 'R⊕' => 'm',
  'g' || 'mg' || 'u' || 't' || 'M☉' || 'M⊕' || 'M_J' => 'kg',
  'ms' || 'µs' || 'ns' || 'ps' || 'fs' || 'min' || 'h' || 'd' || 'a' => 's',
  'mA' || 'µA' || 'nA' || 'kA' => 'A',
  'µV' || 'mV' || 'kV' || 'MV' => 'V',
  'mΩ' || 'kΩ' || 'MΩ' || 'GΩ' => 'Ω',
  'µF' || 'nF' || 'pF' || 'fF' => 'F',
  'mH' || 'µH' || 'nH' => 'H',
  'kHz' || 'MHz' || 'GHz' || 'THz' => 'Hz',
  'kPa' || 'MPa' || 'GPa' || 'hPa' || 'bar' || 'atm' => 'Pa',
  'kJ' || 'MJ' => 'J',
  'eV' || 'meV' || 'keV' || 'MeV' || 'GeV' => 'J',
  'MK' => 'K',
  'mT' || 'µT' || 'nT' => 'T',
  'mC' || 'µC' || 'nC' || 'pC' => 'C',
  'cm²' || 'mm²' => 'm²',
  'L' || 'cm³' || 'mL' => 'm³',
  'mW' || 'kW' || 'µW' || 'nW' || 'pW' || 'MW' => 'W',
  'km/s' || 'c' || 'km/h' || 'mm/s' => 'm/s',
  'kN' || 'mN' || 'MN' => 'N',
  'mol/L' => 'mol/m³',
  'g/cm³' => 'kg/m³',
  'g/mol' => 'kg/mol',
  'kJ/mol' => 'J/mol',
  'mW/m²' => 'W/m²',
  'kbit' || 'Mbit' => 'bit',
  'mPa·s' => 'Pa·s',
  'kbit/s' || 'Mbit/s' || 'Gbit/s' => 'bit/s',
  'kBd' || 'MBd' || 'GBd' => 'Bd',
  'A·h' || 'mA·h' || 'Ah' || 'mAh' => 'C',
  'Pa/km' => 'Pa/m',
  'mN·m' => 'N·m',
  'mN·m·s' => 'N·m·s',
  'kN/m' => 'N/m',
  'pC/N' => 'C/N',
  'pm/V' => 'm/V',
  '1/cm³' || '10²⁸/m³' || '10¹¹ m⁻³' || '10²² m⁻³' => '1/m³',
  'mWb' => 'Wb',
  'nC/m³' => 'C/m³',
  'GV/(m·s)' => 'V/(m·s)',
  'nH/m' => 'H/m',
  'pF/m' => 'F/m',
  'µV/K' => 'V/K',
  '°/s' => 'rad/s',
  '10⁻⁹ m²/s' => 'm²/s',
  'g/m' => 'kg/m',
  'g·m²' => 'kg·m²',
  'km/(s·Mpc)' => '1/s',
  '%' || '10⁻⁶' || '10⁻³' => '',
  '10⁻⁵ eV²' => 'J²',
  _ => siAliases[u] ?? u,
};

/// Съставни единици (kV/m, mol/L …), разчетени от параметрите на сцените.
final siAliases = <String, String>{};

/// Сигнал за осцилоскопа: напрежение върху или ток през компонент.
class Probe {
  const Probe.u(this.part, {this.color, this.scale = 1, this.pins = (0, 1), this.label})
    : current = false,
      pin = 0,
      state = -1,
      isRegister = false,
      unit = 'V';
  const Probe.i(this.part, {this.color, this.scale = 1, this.pin = 0, this.label})
    : current = true,
      pins = (0, 1),
      state = -1,
      isRegister = false,
      unit = 'A';
  const Probe.x(this.part, int index, this.unit, {this.color, this.scale = 1, this.label})
    : state = index,
      current = false,
      pins = (0, 1),
      pin = 0,
      isRegister = false;

  /// Persistent device state, distinct from the MNA solution vector.
  const Probe.register(this.part, int index, this.unit, {this.color, this.scale = 1, required this.label})
    : state = index,
      current = false,
      pins = (0, 1),
      pin = 0,
      isRegister = true;
  final bool isRegister;
  final String part;
  final bool current;
  final (int, int) pins;
  final int pin;

  /// Индекс на допълнителна величина на модела (напр. ω на двигател).
  final int state;
  final String unit;
  final int? color;
  final double scale;
  final String? label;

  /// pins.$2 = −1 означава спрямо маса.
  double read(PartState s) =>
      scale * (state >= 0 ? (isRegister ? s.s : s.x)[state] : (current ? s.i[pin] : s.v[pins.$1] - (pins.$2 < 0 ? 0 : s.v[pins.$2])));
  String get name => label ?? (state >= 0 ? 'x($part)' : '${current ? 'i' : 'u'}($part)');
}

/// Контекст за обясненията на схема, която не е постояннотокова.
class CircuitCtx {
  CircuitCtx(this.sim, this.env, {this.ac, this.run});
  final CircuitSim sim;
  final Map<String, double> env;
  final AcView? ac;
  final List<Snapshot>? run;
  double p(String part, String key) => sim.sch.part(part).p[key]!;

  late final Snapshot _dc = sim.dc();

  /// Състояние на компонент в установен постояннотоков режим.
  PartState dcAt(String part) => sim.stateOf(part, _dc);

  /// Състояние на компонент в момент [t] от преходния процес (най-близкия изчислен).
  PartState at(String part, double t) {
    final r = run!, dt = r.last.t / (r.length - 1);
    return sim.state(sim.indexOf(part), r[(t / dt).round().clamp(0, r.length - 1)]);
  }

  /// Стъпка с величините на схемата; [v] съдържа допълнителните стойности.
  CalcStep st(String bg, String en, String f, String unit, [Map<String, double> v = const {}, String? nbg, String? nen, double tol = 1e-5]) =>
      CalcStep(Tx(bg, en), formula: f, unit: unit, vars: {...env, ...v}, note: nbg == null ? null : Tx(nbg, nen!), tol: tol);
}

/// Ефективни стойности и фази от фазорното решение.
class AcView {
  AcView(this.urms, this.irms, this.phase, this.power);
  final double Function(String part) urms, irms;

  /// Фазова разлика φ(u) − φ(i) за компонента (rad).
  final double Function(String part) phase;

  /// Активна мощност (W).
  final double Function(String part) power;
}

/// Готова електрическа демонстрационна схема.
class CircuitDemo extends Demo {
  const CircuitDemo(
    super.title,
    this.build, {
    this.mode = SimMode.dc,
    this.tran,
    this.probes = const [],
    this.steps,
    this.knobs = const [],
    this.note,
    this.validate,
    this.classifyFault,
  });
  final Schematic Function() build;
  final SimMode mode;
  final TranSetup Function(Schematic s)? tran;
  final List<Probe> probes;

  /// Стъпки за обяснението; при постоянен ток null → автоматично.
  final List<CalcStep> Function(CircuitCtx c)? steps;

  /// Параметри, изведени като плъзгачи: „R1.R“.
  final List<String> knobs;

  /// Волт-амперна характеристика под схемата: компонент и обхват.
  final Tx? note;

  /// Физическа област и доказана диагноза, специфични за учебната схема.
  final CircuitError? Function(CircuitSim sim)? validate;
  final CircuitError Function(CircuitSim sim, CircuitError error)? classifyFault;
}

/// Цифрова схема с входове, които потребителят превключва.
class LogicDemo extends Demo {
  const LogicDemo(super.title, this.build, {this.clocked = false, this.script = const [], required this.steps, this.table = true});
  final LogicCircuit Function() build;
  final bool clocked;

  /// Последователност от входни комбинации за демонстрацията.
  final List<Map<String, bool>> script;
  final List<CalcStep> Function(LogicCircuit c) steps;
  final bool table;
}
