import 'dart:math' as math;

import '../circuit_solver/engine.dart';
import '../core/linalg.dart';
import '../core/step.dart';
import '../electronics/circuit_sim.dart';
import '../electronics/explain.dart';
import '../electronics/schematic.dart';
import '../visualizations/palette.dart' show displayColor;
import 'continuous_flow.dart';
import 'flow_graph.dart';
import 'flow_timeline.dart';

typedef StepBuilder = List<CalcStep> Function(CircuitSim sim, Map<String, double> env, AcSolution? ac, List<Snapshot>? run);

/// Свързва изчислителното ядро с представянето: решава схемата веднъж при
/// всяка промяна и предоставя състоянието за произволен момент от
/// демонстрацията.
class CircuitRuntime {
  CircuitRuntime(this.sch, this.mode, {this.tran, this.stepBuilder, this.validate, this.classifyFault}) {
    recompute();
  }

  /// Само топологията и графът на тока – за непрекъснатата симулация в
  /// лабораторията, където времето се придвижва стъпка по стъпка.
  CircuitRuntime.live(this.sch) : mode = SimMode.transient, tran = null, stepBuilder = null, validate = null, classifyFault = null {
    sim = CircuitSim(sch);
    graph = FlowGraph(sim);
    flow = ContinuousFlow(graph);
  }

  final Schematic sch;
  final SimMode mode;
  final TranSetup Function(Schematic s)? tran;
  final StepBuilder? stepBuilder;
  final CircuitError? Function(CircuitSim sim)? validate;
  final CircuitError Function(CircuitSim sim, CircuitError error)? classifyFault;

  late CircuitSim sim;
  late FlowGraph graph;
  late ContinuousFlow flow;
  FlowTimeline? timeline;
  Snapshot? dcSnap;
  AcSolution? acSol;
  List<Snapshot>? run;
  TranSetup? setup;
  CircuitError? error;

  List<CalcStep> steps = const [];
  List<double> cues = const [0];
  double end = double.infinity;

  /// Начало на движението на маркера в последователната демонстрация.
  double flowStart = 0;
  Map<String, double> env = {};

  static const stepTime = 2.8;

  /// Мащаб: симулирани секунди за една секунда от демонстрацията.
  double timeScale = 1;
  double _imax = 1;
  List<List<double>>? _charge;

  void recompute() {
    error = null;
    timeline = null;
    dcSnap = null;
    acSol = null;
    run = null;
    _charge = null;
    steps = const [];
    cues = const [0];
    end = double.infinity;
    CircuitSim? built;
    try {
      sim = built = CircuitSim(sch);
      graph = FlowGraph(sim);
      flow = ContinuousFlow(graph);
      final invalid = validate?.call(sim);
      if (invalid != null) throw invalid;
      switch (mode) {
        case SimMode.dc:
          _dc();
        case SimMode.ac:
          _ac();
        case SimMode.transient:
          _tran();
      }
    } on CircuitError catch (e) {
      error = built == null ? e : classifyFault?.call(built, e) ?? e;
    }
  }

  void _dc() {
    final s = dcSnap = sim.dc();
    env = circuitEnv(sim, s);
    final cur = graph.currents(s.pins);
    _imax = cur.fold(1e-12, (m, c) => math.max(m, c.abs()));
    // Главен източник е този, който отдава най-голяма мощност.
    var primary = -1;
    var best = 0.0;
    for (var k = 0; k < sch.parts.length; k++) {
      if (!sch.parts[k].def.source || sch.parts[k].def.pins.length != 2) continue;
      final w = -sim.state(k, s).power;
      if (w > best) {
        best = w;
        primary = k;
      }
    }
    var tl = FlowTimeline.build(graph, cur, primary: primary, colorOf: _color);
    // Скоростта се подбира така, че обиколката да трае 7–16 s.
    final len = tl.total * 4;
    final speed = len == 0 ? 4.0 : (len / 4).clamp(len / 16, len / 7).toDouble();
    if ((speed - 4).abs() > .01) tl = FlowTimeline.build(graph, cur, primary: primary, speed: speed, colorOf: _color);
    timeline = tl;
    final ex = DcExplainer(sim, s, tl).build();
    env = {...env, ...DcExplainer(sim, s, tl).env};
    final custom = stepBuilder?.call(sim, env, null, null) ?? const [];
    final out = <CalcStep>[];
    var t = 0.0;
    // Предварителните изчисления са общо най-много 9 s, за да не чака движението.
    final lead = [...custom, ...ex.before];
    final gap = lead.isEmpty ? 0.0 : math.min(stepTime, 9 / lead.length);
    for (final q in lead) {
      out.add(q.withTime(t));
      t += gap;
    }
    flowStart = t;
    for (final (part, q) in ex.during) {
      out.add(q.withTime(t + (tl.arrivals[part] ?? tl.total)));
    }
    t += tl.total + .4;
    for (final q in ex.after) {
      out.add(q.withTime(t));
      t += stepTime;
    }
    _setSteps(out);
    end = double.infinity;
  }

  int _color(int k) {
    final p = sch.parts[k];
    return displayColor(p.type, p.id, p.p).toARGB32();
  }

  void _setSteps(List<CalcStep> l) {
    steps = l;
    cues = [for (final s in l) s.at!];
  }

  void _spread(double span) {
    final l = stepBuilder?.call(sim, env, acSol, run) ?? const <CalcStep>[];
    final dt = l.isEmpty ? 0.0 : math.min(3.2, span / l.length);
    _setSteps([for (var i = 0; i < l.length; i++) l[i].withTime(l[i].at ?? i * dt)]);
  }

  void _ac() {
    final a = acSol = sim.ac();
    final f = sim.frequency;
    timeScale = f <= 0 ? 1 : 1 / (f * 4); // един период за 4 s
    final peak = [
      for (final p in a.pins) [for (final z in p) z.abs],
    ];
    _imax = peak.expand((e) => e).fold(1e-12, math.max);
    env = {};
    for (var k = 0; k < sch.parts.length; k++) {
      final p = sch.parts[k];
      if (p.def.pins.length != 2) continue;
      env['U_${p.id}'] = (_node(k, 0) - _node(k, 1)).abs / math.sqrt2;
      env['I_${p.id}'] = a.pins[k][0].abs / math.sqrt2;
    }
    env.addAll({
      for (final e in circuitEnv(sim, a.at(0)).entries)
        if (!e.key.startsWith(RegExp(r'[UIP]_[A-Za-z]'))) e.key: e.value,
    });
    _spread(double.infinity);
  }

  Complex _node(int part, int pin) => acSol!.v[sim.devs[part].n[pin] + 1];

  /// Комплексно напрежение и ток на двуполюсник (върхови стойности).
  (Complex, Complex) phasor(String id) {
    final k = sim.indexOf(id);
    return (_node(k, 0) - _node(k, 1), acSol!.pins[k][0]);
  }

  void _tran() {
    final s = setup = tran!(sch);
    final show = s.show ?? 14;
    timeScale = s.tStop / show;
    final r = run = sim.transient(s);
    end = show;
    _imax = 1e-12;
    final cur = [for (final e in r) graph.currents(e.pins)];
    // Мащабът се определя от 98-ия процентил: краткотраен пик (идеален
    // кондензатор при включване) да не „замрази“ останалото движение.
    final peaks = [for (final c in cur) c.fold(0.0, (double m, x) => math.max(m, x.abs()))]..sort();
    _imax = math.max(1e-12, peaks[(peaks.length * .98).floor().clamp(0, peaks.length - 1)]);
    final q = [for (final _ in flow.branches) List<double>.filled(r.length, 0)];
    for (var i = 1; i < r.length; i++) {
      final dt = r[i].t - r[i - 1].t;
      for (var b = 0; b < q.length; b++) {
        q[b][i] = q[b][i - 1] + (flow.branchCurrent(flow.branches[b], cur[i]) + flow.branchCurrent(flow.branches[b], cur[i - 1])) * dt / 2;
      }
    }
    _charge = q;
    env = circuitEnv(sim, r.last);
    _spread(show * .9);
  }

  /// Симулирано време за момент [t] от демонстрацията.
  double simTime(double t) => t * timeScale;

  Snapshot snapshotAt(double t) {
    if (dcSnap != null) return dcSnap!;
    if (acSol != null) return acSol!.at(simTime(t));
    final r = run!;
    final x = (simTime(t) / setup!.dt).clamp(0.0, r.length - 1.0);
    return r[x.round()];
  }

  /// Изминат път на маркерите по клон [b] (в единици на мрежата).
  double phase(int b, double t, List<double> cur) {
    const v = 5.0;
    final k = v / _imax;
    if (_charge != null) {
      final x = (simTime(t) / setup!.dt).clamp(0.0, run!.length - 1.0);
      final i = x.floor(), j = math.min(i + 1, run!.length - 1);
      return (_charge![b][i] + (_charge![b][j] - _charge![b][i]) * (x - i)) * k / timeScale;
    }
    final br = flow.branches[b];
    if (acSol != null) {
      // ∫cos(ωt+φ)dt = cos(ω(t − T/4)+φ)/ω
      final w = acSol!.w;
      final back = graph.currents(acSol!.at(simTime(t) - math.pi / (2 * w)).pins);
      return flow.branchCurrent(br, back) / w * k / timeScale;
    }
    return flow.branchCurrent(br, cur) * k * t;
  }

  double get maxCurrent => _imax;

  /// Достигнат ли е компонентът от маркера в последователния режим.
  bool activated(int part, double t) {
    final tl = timeline;
    if (tl == null) return t > 0;
    if (t < flowStart) return false;
    final a = tl.arrivals[part];
    return t - flowStart >= (a ?? tl.total);
  }

  /// Последователен режим: маркерът още обикаля веригата.
  bool sequential(double t) => timeline != null && t - flowStart < timeline!.total + .3;
}
