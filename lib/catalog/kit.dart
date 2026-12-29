import 'dsl.dart';

export '../circuit_solver/devices.dart' show ntcResistance, ptcResistance, ldrResistance;
export '../electronics/circuit_sim.dart' show SimMode, TranSetup;
export '../electronics/schematic.dart' show Schematic;
export '../electronics/sp_layout.dart';
export 'dsl.dart';

import '../electronics/circuit_sim.dart';
import '../electronics/schematic.dart';

typedef StepsOf = List<CalcStep> Function(CircuitCtx c);

/// Кратки конструктори на готови схеми за трите режима.
CircuitDemo dc(String bg, String en, Schematic Function() b, {List<String> knobs = const [], StepsOf? steps, IvCurve? xy, Tx? note}) =>
    CircuitDemo(Tx(bg, en), b, knobs: knobs, steps: steps, xy: xy, note: note);

CircuitDemo acs(
  String bg,
  String en,
  Schematic Function() b,
  StepsOf steps, {
  List<String> knobs = const [],
  List<Probe> probes = const [],
  Tx? note,
}) => CircuitDemo(Tx(bg, en), b, mode: SimMode.ac, knobs: knobs, steps: steps, probes: probes, note: note);

/// [stop] – симулирано време, пресметнато от параметрите на схемата.
CircuitDemo tran(
  String bg,
  String en,
  Schematic Function() b,
  double Function(double Function(String part, String key) p) stop,
  StepsOf steps, {
  List<String> knobs = const [],
  List<Probe> probes = const [],
  int n = 2000,
  bool fromDc = false,
  double? show,
  Tx? note,
}) => CircuitDemo(
  Tx(bg, en),
  b,
  mode: SimMode.transient,
  tran: (s) => TranSetup(stop((q, k) => s.part(q).p[k]!), steps: n, fromDc: fromDc, show: show),
  knobs: knobs,
  steps: steps,
  probes: probes,
  note: note,
);

/// Общ закон като стъпка на схема.
CalcStep say(String bg, String en, [String? f, String? nbg, String? nen]) => law(bg, en, f, nbg, nen);

extension CtxRun on CircuitCtx {
  double get end => run!.last.t;

  /// Средна стойност на величина в интервала [a, b] от преходния процес.
  double mean(double Function(double t) f, double a, double b, [int n = 800]) {
    var s = 0.0;
    for (var i = 0; i < n; i++) {
      s += f(a + (b - a) * (i + .5) / n);
    }
    return s / n;
  }

  double rmsOf(double Function(double t) f, double a, double b, [int n = 800]) => sqrt(mean((t) => sq(f(t)), a, b, n));

  (double, double) range(double Function(double t) f, double a, double b, [int n = 800]) {
    var lo = double.infinity, hi = double.negativeInfinity;
    for (var i = 0; i <= n; i++) {
      final y = f(a + (b - a) * i / n);
      lo = min(lo, y);
      hi = max(hi, y);
    }
    return (lo, hi);
  }
}
