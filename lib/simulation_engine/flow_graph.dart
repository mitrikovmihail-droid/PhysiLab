import 'dart:math' as math;

import '../electronics/circuit_sim.dart';
import '../electronics/schematic.dart';

/// Точка в координати на схемата (дробни единици на мрежата).
typedef FP = ({double x, double y});

enum EdgeKind { wire, device, gap }

/// Ориентирано ребро от графа на тока: участък от проводник или вътрешен
/// път в компонент. Геометрията съвпада с изчертаната.
class FlowEdge {
  FlowEdge(this.id, this.from, this.to, this.pts, this.kind, {this.part = -1, this.sourceLike = false}) {
    var s = 0.0;
    cum = [0];
    for (var i = 1; i < pts.length; i++) {
      s += _dist(pts[i - 1], pts[i]);
      cum.add(s);
    }
    length = s;
  }

  final int id;
  final int from, to;
  final List<FP> pts;
  final EdgeKind kind;

  /// Индекс на компонента (−1 за проводник).
  final int part;
  final bool sourceLike;
  late final List<double> cum;
  late final double length;

  /// Точка на разстояние [d] от началото.
  FP at(double d) {
    if (d <= 0) return pts.first;
    if (d >= length) return pts.last;
    var i = 1;
    while (cum[i] < d) {
      i++;
    }
    final seg = cum[i] - cum[i - 1];
    final k = seg == 0 ? 0.0 : (d - cum[i - 1]) / seg;
    final a = pts[i - 1], b = pts[i];
    return (x: a.x + (b.x - a.x) * k, y: a.y + (b.y - a.y) * k);
  }

  static double _dist(FP a, FP b) => math.sqrt((a.x - b.x) * (a.x - b.x) + (a.y - b.y) * (a.y - b.y));
}

/// Граф на тока за произволна схема. Строи се еднократно от топологията;
/// токовете по ребрата се подават от решението на изчислителното ядро.
class FlowGraph {
  FlowGraph(this.sim) {
    for (final e in sim.topo.edges) {
      _add(_v(_gp(e.a)), _v(_gp(e.b)), [_gp(e.a), _gp(e.b)], EdgeKind.wire);
      _wireEdges.add(edges.length - 1);
    }
    for (var k = 0; k < sim.sch.parts.length; k++) {
      final p = sim.sch.parts[k];
      for (final path in p.def.paths) {
        final pts = [for (final q in path.pts) _place(p, q)];
        // Вътрешните точки са частни за компонента и не се смесват с
        // проводник, който минава под тялото му.
        int key(int i) {
          final isPin = p.pinPoints.any((g) => (g.x - pts[i].x).abs() < 1e-9 && (g.y - pts[i].y).abs() < 1e-9);
          return isPin ? _v(pts[i]) : _inner(k, pts[i]);
        }

        _add(key(0), key(pts.length - 1), pts, path.gap ? EdgeKind.gap : EdgeKind.device, part: k, sourceLike: p.def.source);
        _pathRef.add((edge: edges.length - 1, part: k, pin: path.pin, sign: path.out ? -1.0 : 1.0));
      }
    }
  }

  final CircuitSim sim;
  final List<FlowEdge> edges = [];
  final List<int> _wireEdges = [];
  final List<({int edge, int part, int pin, double sign})> _pathRef = [];
  final Map<String, int> _ids = {};
  final List<FP> vertices = [];

  /// Възли, в които се затваря непоказаният захранващ ток на елементи без
  /// изводи за захранване (ОУ, компаратор). Там клонът се прекъсва.
  late final Set<int> returns = sim.sch.parts.any((p) => p.def.paths.any((q) => q.out)) ? {for (final g in sim.topo.earth) _v(_gp(g))} : const {};

  static FP _gp(GP g) => (x: g.x.toDouble(), y: g.y.toDouble());

  static FP _place(Part p, (double, double) q) {
    final (x, y) = q;
    final (rx, ry) = switch (p.rot & 3) {
      0 => (x, y),
      1 => (-y, x),
      2 => (-x, -y),
      _ => (y, -x),
    };
    return (x: p.at.x + rx, y: p.at.y + ry);
  }

  int _id(String key, FP p) => _ids.putIfAbsent(key, () {
    vertices.add(p);
    return vertices.length - 1;
  });
  int _v(FP p) => _id('${p.x.toStringAsFixed(3)},${p.y.toStringAsFixed(3)}', p);
  int _inner(int k, FP p) => _id('$k:${p.x.toStringAsFixed(3)},${p.y.toStringAsFixed(3)}', p);

  void _add(int a, int b, List<FP> pts, EdgeKind kind, {int part = -1, bool sourceLike = false}) =>
      edges.add(FlowEdge(edges.length, a, b, pts, kind, part: part, sourceLike: sourceLike));

  /// Ток по всяко ребро, положителен по посоката from→to.
  List<double> currents(List<List<double>> pins) {
    final out = List<double>.filled(edges.length, 0);
    final w = sim.topo.wireCurrents(pins);
    for (var i = 0; i < w.length; i++) {
      out[_wireEdges[i]] = w[i];
    }
    for (final r in _pathRef) {
      out[r.edge] = pins[r.part][r.pin] * r.sign;
    }
    return out;
  }

  /// Токът под този праг не се изобразява: в клона „няма ток“.
  static double threshold(List<double> cur) {
    var m = 0.0;
    for (final c in cur) {
      m = math.max(m, c.abs());
    }
    return math.max(m * 1e-5, 1e-8);
  }
}
