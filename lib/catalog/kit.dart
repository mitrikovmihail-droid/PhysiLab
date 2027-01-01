import 'dsl.dart';
import '../circuit_solver/engine.dart' show CircuitError;

export '../circuit_solver/devices.dart' show ntcResistance, ptcResistance, ldrResistance;
export '../electronics/circuit_sim.dart' show CircuitSim, SimMode, TranSetup;
export '../electronics/netlist.dart' show net;
export '../electronics/schematic.dart' show Schematic;
export '../electronics/sp_layout.dart';
export '../circuit_solver/devices.dart' show thermalVoltage;
export 'dsl.dart';

import '../core/linalg.dart' show Complex;
import '../electronics/circuit_sim.dart';
import '../electronics/schematic.dart';
import '../electronics/sp_layout.dart';

typedef StepsOf = List<CalcStep> Function(CircuitCtx c);

/// Кратки конструктори на готови схеми за трите режима.
CircuitDemo dc(
  String bg,
  String en,
  Schematic Function() b, {
  List<String> knobs = const [],
  StepsOf? steps,
  Tx? note,
  CircuitError? Function(CircuitSim sim)? validate,
}) => CircuitDemo(Tx(bg, en), b, knobs: knobs, steps: steps, note: note, validate: validate);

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
  bool located = false,
  bool alignKnownEdges = false,
  int substeps = 1,
  Tx? note,
  CircuitError Function(CircuitSim sim, CircuitError error)? classifyFault,
}) => CircuitDemo(
  Tx(bg, en),
  b,
  mode: SimMode.transient,
  tran: (s) => TranSetup(
    stop((q, k) => s.part(q).p[k]!),
    steps: n,
    fromDc: fromDc,
    show: show,
    located: located,
    alignKnownEdges: alignKnownEdges,
    substeps: substeps,
  ),
  knobs: knobs,
  steps: steps,
  probes: probes,
  note: note,
  classifyFault: classifyFault,
);

/// Общ закон като стъпка на схема.
CalcStep say(String bg, String en, [String? f, String? nbg, String? nen]) => law(bg, en, f, nbg, nen);

/// Записаните сравнения „формула – симулация“ за последно построените стъпки;
/// проверява ги тестът на каталога.
final agreements = <({String what, double theory, double sim, double tol})>[];

/// Стъпка, която поставя формулата до резултата от симулацията. [theory] се
/// смята от формулата, [sim] – от решената схема; при началните стойности
/// двете трябва да съвпаднат в рамките на [tol].
CalcStep cmp(String bg, String en, String f, String unit, double theory, double sim, {double tol = .05, String nbg = '', String nen = ''}) {
  assert(() {
    agreements.add((what: bg, theory: theory, sim: sim, tol: tol));
    return true;
  }());
  String q(double v) => v.isFinite ? (unit.isEmpty ? fmt(v, 3) : fq(v, unit, 3)) : '–';
  return law(
    bg,
    en,
    f,
    'По формулата: ${q(theory)}. От симулацията: ${q(sim)}.${nbg.isEmpty ? '' : ' $nbg'}',
    'Formula: ${q(theory)}. Simulation: ${q(sim)}.${nen.isEmpty ? '' : ' $nen'}',
  );
}

extension CtxRun on CircuitCtx {
  /// Ефективно напрежение на [part] за последните [n] периода на [src], без постоянната съставка.
  double acRms(String part, String src, [int n = 1]) {
    final a = end - n / this.p(src, 'f'), m = mean((t) => at(part, t).u, a, end);
    return rmsOf((t) => at(part, t).u - m, a, end);
  }

  /// Среден период между нарастващите преминавания на [f] през [level] в [a, b].
  double period(double Function(double t) f, double level, double a, double b, [int n = 4000]) {
    double? first, last;
    var k = 0, y = f(a);
    for (var i = 1; i <= n; i++) {
      final t = a + (b - a) * i / n, z = f(t);
      if (y < level && z >= level) {
        last = t - (b - a) / n * (z - level) / (z - y);
        first == null ? first = last : k++;
      }
      y = z;
    }
    return k == 0 ? double.nan : (last! - first!) / k;
  }

  /// Комплексна амплитуда на напрежението на [part] при честота [f].
  Complex uAt(String part, double f) {
    final s = sim.ac(f), d = sim.devs[sim.indexOf(part)];
    return s.v[d.n[0] + 1] - s.v[d.n[1] + 1];
  }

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
Schematic stage({
  double u = 9,
  String srcType = 'vdc',
  El? up,
  El? low,
  El? rb,
  required List<El> load,
  String q = 'npn',
  Map<String, double> qp = const {},
  El? re,
  String id = 'Q1',
}) {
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

/// Ключ към плюса на захранването (PNP или P-MOSFET): базата/гейтът се
/// дърпат към маса през R1 и ключа S1; [pull] – резистор към емитера/сорса.
Schematic highSide(String q, Map<String, double> qp, List<El> load, {double u = 12, required El r1, El? pull}) {
  final yb = 12 + 4 * load.length, my = (2 + yb) ~/ 2;
  final s = Schematic()
    ..add('U', 'vdc', 2, my, rot: 1, p: {'U': u})
    ..wire('2,${my - 2} 2,2 8,2')
    ..add('Q1', q, 9, 8, rot: 2, p: qp)
    ..wire('8,2 8,6')
    ..add(r1.id, r1.type, 16, 8, p: r1.p)
    ..wire('11,8 13,8')
    ..wire('13,8 14,8')
    ..wire('18,8 20,8 20,9')
    ..add('S1', 'switch', 20, 11, rot: 1)
    ..wire('20,13 20,$yb 8,$yb')
    ..wire('2,${my + 2} 2,$yb 8,$yb')
    ..wire('8,10 8,11');
  if (pull != null) {
    s
      ..wire('8,2 13,2 13,3')
      ..add(pull.id, pull.type, 13, 5, rot: 1, p: pull.p)
      ..wire('13,7 13,8');
  }
  var y = 13;
  for (final e in load) {
    s.add(e.id, e.type, 8, y, rot: e.flip ? 3 : 1, p: e.p);
    y += 4;
  }
  return s..wire('8,${y - 2} 8,$yb');
}
