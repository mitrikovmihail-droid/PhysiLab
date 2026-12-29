import 'dsl.dart';

export '../circuit_solver/devices.dart' show ntcResistance, ptcResistance, ldrResistance;
export '../electronics/circuit_sim.dart' show SimMode, TranSetup;
export '../electronics/schematic.dart' show Schematic;
export '../electronics/sp_layout.dart';
export 'dsl.dart';

import '../electronics/circuit_sim.dart';
import '../electronics/schematic.dart';
import '../electronics/sp_layout.dart';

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

/// Транзисторно стъпало: делител (или източник [low]) на базата, товари
/// [load] в колектора и по избор резистор [re] в емитера.
Schematic stage({double u = 9, String srcType = 'vdc', El? up, El? low, El? rb, required List<El> load, String q = 'npn', Map<String, double> qp = const {}, El? re, String id = 'Q1'}) {
  final s = Schematic();
  final xq = rb == null ? 13 : 17, top = min(up == null ? -5 : -7, -4.0 - 4 * load.length).round(), bot = re == null ? 7 : 8;
  // Източник отляво.
  final my = (top + bot) ~/ 2;
  s
    ..add('U', srcType, 2, my, rot: 1, p: {'U': u})
    ..wire('2,${my - 2} 2,$top ${up == null ? xq + 1 : 8},$top')
    ..wire('2,${my + 2} 2,$bot ${low == null ? xq + 1 : 8},$bot');
  if (up != null) {
    s
      ..wire('8,$top ${xq + 1},$top')
      ..wire('8,$top 8,-6')
      ..add(up.id, up.type, 8, -4, rot: up.flip ? 3 : 1, p: up.p)
      ..wire('8,-2 8,0');
  }
  if (low != null) {
    s
      ..wire('8,0 8,2')
      ..add(low.id, low.type, 8, 4, rot: low.flip ? 3 : 1, p: low.p)
      ..wire('8,6 8,$bot')
      ..wire('8,$bot ${xq + 1},$bot');
  }
  if (rb == null) {
    s.wire('8,0 ${xq - 2},0');
  } else {
    s
      ..wire('8,0 10,0')
      ..add(rb.id, rb.type, 12, 0, p: rb.p)
      ..wire('14,0 ${xq - 2},0');
  }
  s.add(id, q, xq, 0, p: qp);
  var y = -2;
  for (final e in load.reversed) {
    if (y == -2) s.wire('${xq + 1},-2 ${xq + 1},-3');
    y = y == -2 ? -5 : y - 4;
    s.add(e.id, e.type, xq + 1, y, rot: e.flip ? 3 : 1, p: e.p);
  }
  if (y == -2) {
    s.wire('${xq + 1},-2 ${xq + 1},$top');
  } else if (y - 2 != top) {
    s.wire('${xq + 1},$top ${xq + 1},${y - 2}');
  }
  if (re == null) {
    s.wire('${xq + 1},2 ${xq + 1},$bot');
  } else {
    s
      ..wire('${xq + 1},2 ${xq + 1},3')
      ..add(re.id, re.type, xq + 1, 5, rot: 1, p: re.p)
      ..wire('${xq + 1},7 ${xq + 1},$bot');
  }
  return s;
}
