import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import '../../catalog/entry.dart';
import '../../circuit_solver/engine.dart';
import '../../core/linalg.dart';
import '../../core/numerics.dart';
import '../../digital/logic.dart';
import '../../electronics/circuit_sim.dart';
import '../../electronics/parts.dart';
import '../../electronics/schematic.dart';
import '../../simulation_engine/circuit_runtime.dart';
import '../../simulation_engine/demo_controller.dart';
import '../../visualizations/pen.dart';

/// Плъзгач към конкретен параметър.
class ParamRef {
  ParamRef(this.id, this.label, this.spec, this.get, this.set, this.color);
  final String id;
  final String label;
  final PSpec spec;

  /// Стойността е в SI; преобразуването към показваната единица е в UI.
  final double Function() get;
  final void Function(double v) set;
  final Color? color;
}

/// Работеща демонстрация: модел + часовник, без зависимост от уиджети.
sealed class DemoSession extends ChangeNotifier {
  DemoSession(this.entry);
  final Entry entry;
  final controller = DemoController();

  List<CalcStep> get steps;
  List<ParamRef> get params;
  List<Quantity> quantities();
  void resetParams();
  Map<String, double> exportParams() => {for (final p in params) p.id: p.get()};
  void importParams(Map<String, double> m) {
    for (final p in params) {
      final v = m[p.id];
      if (v != null && v.isFinite) p.set(v.clamp(p.spec.min * p.spec.scale, p.spec.max * p.spec.scale));
    }
  }

  static DemoSession create(Entry e, Demo d) => switch (d) {
    SceneDemo() => SceneSession(e, d),
    CircuitDemo() => CircuitSession(e, d),
    LogicDemo() => LogicSession(e, d),
  };

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }
}

class SceneSession extends DemoSession {
  SceneSession(super.entry, this.demo) : _p = {for (final s in demo.params) s.key: s.si} {
    _recompute();
  }
  final SceneDemo demo;
  final Map<String, double> _p;
  late Vals vals;
  OdeRunner? _ode;
  @override
  List<CalcStep> steps = const [];

  static const stepTime = 3.0;

  // Гранични случаи, при които ∞ е предел или липсва краен резултат.
  static const _limits = {
    'em.lorentz': Tx('При q = 0 няма циклотронна орбита.', 'There is no cyclotron orbit at q = 0.'),
    'op.prism': Tx('При пълно вътрешно отражение няма изходящ пречупен лъч.', 'Total internal reflection leaves no transmitted ray.'),
    'qu.bohr': Tx('При еднакви енергии няма излъчен фотон.', 'Equal energies give no emitted photon.'),
    'ad.materials': Tx('При нулево напрежение отношението няма крайна стойност.', 'The ratio has no finite value at zero stress.'),
    'ad.atmosphere': Tx('Моделът изключва |f| < 10⁻⁶ s⁻¹ близо до екватора.', 'The model excludes |f| < 10⁻⁶ s⁻¹ near the equator.'),
    'ad.lorenz': Tx('Краен праг на Хопф изисква σ > 11/3.', 'A finite Hopf threshold requires σ > 11/3.'),
    'cn.trs': Tx('При нулев шум отношението сигнал/шум е неограничено.', 'The signal-to-noise ratio is unbounded at zero noise.'),
    'tc.erlangc': Tx('При A ≥ n няма стационарна опашка.', 'No stationary queue exists when A ≥ n.'),
    'ln.waveguide': Tx('Под отсечката няма разпространяваща се мода.', 'Below cutoff the mode does not propagate.'),
    'th.leidenfrost': Tx('При нулев топлинен поток няма крайно време за изпарение.', 'Zero heat flux gives no finite evaporation time.'),
  };

  Set<String> get limitNotes {
    final notes = <String>{};
    for (final o in demo.outs) {
      if (vals[o.key].isFinite) continue;
      final note = vals.unavailable[o.key] ?? _limits[entry.id];
      if (note != null) notes.add(note.s);
    }
    return notes;
  }

  void _recompute() {
    vals = demo.compute(_p);
    final o = demo.ode;
    if (o != null) _ode = OdeRunner(o.f(vals), o.y0(vals), o.dt);
    steps = demo.resolved(vals);
    controller.setTimeline([for (var i = 0; i < steps.length; i++) i * stepTime], double.infinity);
    notifyListeners();
  }

  void paint(Canvas c, {required bool labels, required RenderQuality q, double yaw = .6, double pitch = .35}) {
    final t = controller.time * demo.rate;
    demo.paint(Pen(c, vals, t, y: _ode?.at(t) ?? const [], labels: labels, q: q, yaw: yaw, pitch: pitch, units: demo.units));
  }

  @override
  List<ParamRef> get params => [
    for (final s in demo.params)
      ParamRef(s.key, '', s, () => _p[s.key]!, (v) {
        _p[s.key] = v;
        _recompute();
      }, null),
  ];

  @override
  List<Quantity> quantities() => [
    for (final o in demo.outs)
      if (o.show) Quantity(o.key, o.name, o.unit, vals[o.key]),
  ];

  @override
  void resetParams() {
    for (final s in demo.params) {
      _p[s.key] = s.si;
    }
    _recompute();
  }
}

class CircuitSession extends DemoSession {
  CircuitSession(super.entry, this.demo) : sch = demo.build() {
    _build();
  }
  final CircuitDemo demo;
  Schematic sch;
  late CircuitRuntime rt;

  /// Обхватите на изведените плъзгачи според работната точка на схемата.
  late final Map<String, PSpec> _specs = {
    for (final p in demo.build().parts)
      for (final s in p.def.params) '${p.id}.${s.key}': s.around(p.p[s.key]!),
  };

  void _build() {
    rt = CircuitRuntime(
      sch,
      demo.mode,
      tran: demo.tran,
      validate: demo.validate,
      classifyFault: demo.classifyFault,
      stepBuilder: demo.steps == null
          ? null
          : (sim, env, ac, run) => demo.steps!(CircuitCtx(sim, env, run: run, ac: ac == null ? null : _acView(sim, ac))),
    );
    _sync();
  }

  AcView _acView(CircuitSim sim, AcSolution s) {
    Complex u(String id) {
      final d = sim.devs[sim.indexOf(id)];
      return s.v[d.n[0] + 1] - s.v[d.n[1] + 1];
    }

    Complex i(String id) => s.pins[sim.indexOf(id)][0];
    return AcView((p) => u(p).abs / math.sqrt2, (p) => i(p).abs / math.sqrt2, (p) => (u(p) / i(p)).arg, (p) => (u(p) * i(p).conj).re / 2);
  }

  void _sync() {
    // Непрекъснатите режими нямат край; преходният спира на tStop.
    controller.setTimeline(rt.cues, rt.error == null ? rt.end : double.infinity);
    notifyListeners();
  }

  @override
  List<CalcStep> get steps => rt.steps;

  ParamRef _ref(Part p, PSpec s) => ParamRef('${p.id}.${s.key}', p.id, s, () => p.p[s.key]!, (v) {
    p.p[s.key] = v;
    rt.recompute();
    _sync();
  }, null);

  /// Изведените параметри; останалите са достъпни след избор на компонент.
  @override
  List<ParamRef> get params => [
    for (final k in demo.knobs)
      () {
        final i = k.indexOf('.');
        final p = sch.part(k.substring(0, i)), key = k.substring(i + 1);
        assert(p.def.params.any((s) => s.key == key), k);
        return _ref(p, _specs[k]!);
      }(),
  ];

  List<ParamRef> partParams(String id) {
    final p = sch.part(id);
    return [for (final s in p.def.params) _ref(p, s)];
  }

  @override
  Map<String, double> exportParams() => {
    for (final p in sch.parts)
      for (final e in p.p.entries) '${p.id}.${e.key}': e.value,
  };

  @override
  void importParams(Map<String, double> m) {
    for (final p in sch.parts) {
      for (final s in p.def.params) {
        final v = m['${p.id}.${s.key}'];
        if (v != null && v.isFinite) p.p[s.key] = v;
      }
    }
    rt.recompute();
    _sync();
  }

  @override
  void resetParams() {
    sch = demo.build();
    _build();
  }

  Snapshot? get snapshot => rt.error != null ? null : rt.snapshotAt(controller.time);

  @override
  List<Quantity> quantities() {
    final s = snapshot;
    if (s == null) return const [];
    return [
      for (var k = 0; k < sch.parts.length; k++)
        if (sch.parts[k].type != 'gnd') ...partQuantities(k, s),
    ];
  }

  List<Quantity> partQuantities(int k, Snapshot s) => quantitiesOf(rt.sim.state(k, s));
}

/// Паразитната проводимост 1 pS на решавача не се показва като ток.
double _noLeak(PartState s) => s.nodeLeak > 0 && s.cur.abs() < 2 * s.nodeLeak * (1 + s.v.fold(0.0, (m, v) => math.max(m, v.abs())) * 10) ? 0 : s.cur;

/// Показанията на един компонент от решението на изчислителното ядро.
List<Quantity> quantitiesOf(PartState st) => [
  if (st.type.pins.length == 2) ...[
    Quantity('U_{${st.id}}', Tx('${st.id}: напрежение', '${st.id}: voltage'), 'V', st.u),
    Quantity('I_{${st.id}}', Tx('${st.id}: ток', '${st.id}: current'), 'A', _noLeak(st)),
    if (st.type.isLoad) Quantity('P_{${st.id}}', Tx('${st.id}: мощност', '${st.id}: power'), 'W', st.power),
  ],
  for (final r in st.type.extras?.call(st) ?? const []) Quantity(r.sym, Tx('${st.id}: ${r.name.bg}', '${st.id}: ${r.name.en}'), r.unit, r.value),
];

class LogicSession extends DemoSession {
  LogicSession(super.entry, this.demo) : circuit = demo.build() {
    _apply();
  }
  final LogicDemo demo;
  LogicCircuit circuit;

  static const slot = 2.6;
  int _index = -1;
  bool manual = false;
  double _changedAt = 0;

  /// Таблицата на истинност се строи веднъж от отделно копие на схемата.
  late final List<(List<bool>, List<bool>)>? table = demo.table && !demo.clocked && circuit.inputs.length <= 4 ? demo.build().truthTable() : null;

  /// Записани нива за времедиаграмата: по един ред на приложена комбинация.
  final List<Map<String, bool>> history = [];

  double get sinceChange => controller.time - _changedAt;

  void _apply() {
    circuit = demo.build();
    history.clear();
    _index = -1;
    steps = demo.steps(circuit);
    controller.setTimeline([for (var i = 0; i < steps.length; i++) i * 3.0], double.infinity);
    _to(0);
  }

  @override
  List<CalcStep> steps = const [];

  void _to(int index) {
    if (index < _index) {
      circuit = demo.build();
      history.clear();
      _index = -1;
    }
    while (_index < index) {
      _index++;
      if (demo.script.isNotEmpty) circuit.apply(demo.script[_index % demo.script.length]);
      history.add(Map.of(circuit.nets));
      if (history.length > 400) history.removeRange(0, 200);
    }
    steps = demo.steps(circuit);
    _changedAt = index * slot;
  }

  /// Синхронизира входовете с часовника на демонстрацията.
  void sync() {
    if (manual || demo.script.isEmpty) return;
    final k = (controller.time / slot).floor();
    if (k != _index) _to(k);
  }

  /// Ръчно превключване на вход: сценарият спира.
  void toggle(String input) {
    manual = true;
    circuit.apply({input: !circuit[input]});
    _changedAt = controller.time;
    history.add(Map.of(circuit.nets));
    steps = demo.steps(circuit);
    if (!controller.playing) controller.play();
    notifyListeners();
  }

  @override
  List<ParamRef> get params => const [];
  @override
  List<Quantity> quantities() => [
    for (final i in circuit.inputs) Quantity(i, const Tx('вход', 'input'), '', circuit[i] ? 1 : 0),
    for (final o in circuit.outputs) Quantity(o, const Tx('изход', 'output'), '', circuit[o] ? 1 : 0),
  ];
  @override
  void resetParams() {
    manual = false;
    controller.reset();
    _apply();
    notifyListeners();
  }
}

/// Разбираемо съобщение за неизправна верига.
Tx faultText(CircuitError e) {
  final p = e.parts.take(4).join(', ');
  return switch (e.fault) {
    CircuitFault.empty => const Tx('Добавете компоненти и ги свържете с проводници.', 'Add components and connect them with wires.'),
    CircuitFault.noGround => const Tx('Липсва опорен възел.', 'There is no reference node.'),
    CircuitFault.singular || CircuitFault.shortCircuit => Tx(
      'Веригата няма единствено решение${p.isEmpty ? '' : ' (виж: $p)'}. Обичайна причина: два идеални източника, свързани паралелно, или източник, даден накъсо.',
      'The circuit has no unique solution${p.isEmpty ? '' : ' (see: $p)'}. Usual cause: two ideal sources in parallel, or a shorted source.',
    ),
    CircuitFault.noConvergence => const Tx(
      'Изчислението не се сближи за тези стойности. Върнете последната промяна или намалете напрежението.',
      'The calculation did not converge for these values. Undo the last change or lower the voltage.',
    ),
    CircuitFault.unsupportedAc => Tx('Компонентът $p няма линеен модел за променлив ток.', 'Component $p has no linear AC model.'),
    CircuitFault.open => const Tx('Веригата е отворена.', 'The circuit is open.'),
    CircuitFault.badValue => Tx('Недопустима стойност на параметър: $p.', 'Invalid parameter value: $p.'),
    CircuitFault.noStableDc => const Tx(
      'Няма устойчива постояннотокова точка: и двете фиксирани нива на компаратора водят до превключване. Променете параметрите.',
      'No stable DC operating point: both fixed comparator output levels lead to switching. Change the parameters.',
    ),
    CircuitFault.modelDomain => Tx(
      'Извън областта на учебния модел ($p). Няма достоверен резултат при тези стойности.',
      'Outside the teaching model’s domain ($p). No reliable result for these values.',
    ),
  };
}
