import 'dart:math' as math;
import 'dart:typed_data';

import '../core/linalg.dart';
import 'schematic.dart';

/// Прав участък от проводник между две свързани точки.
class WireEdge {
  WireEdge(this.a, this.b, this.wire);
  final GP a, b;
  final int wire;
  double get length => (math.sqrt(math.pow(a.x - b.x, 2) + math.pow(a.y - b.y, 2)));
}

/// Топология, извлечена от геометрията на схемата.
///
/// Два проводника се свързват само ако краят на единия лежи върху другия
/// или двата имат обща зададена точка (край или ъгъл). Обикновено пресичане
/// НЕ е електрическа връзка.
class Topology {
  Topology(this.sch) {
    _splitWires();
    _numberNodes();
  }

  final Schematic sch;
  final List<WireEdge> edges = [];

  /// Електрически възел за всяка точка, в която има край на проводник или извод.
  final Map<GP, int> nodeAt = {};
  int nodeCount = 1;

  /// Точки, в които се срещат три или повече клона – рисуват се с точка.
  final Set<GP> junctions = {};

  static bool _on(GP p, GP a, GP b) {
    final cross = (b.x - a.x) * (p.y - a.y) - (b.y - a.y) * (p.x - a.x);
    if (cross != 0) return false;
    return p.x >= math.min(a.x, b.x) &&
        p.x <= math.max(a.x, b.x) && //
        p.y >= math.min(a.y, b.y) &&
        p.y <= math.max(a.y, b.y);
  }

  void _splitWires() {
    // Точки на контакт: изводи и краища на проводници.
    final contacts = <GP>{
      for (final p in sch.parts) ...p.pinPoints,
      for (final w in sch.wires)
        if (w.pts.isNotEmpty) ...[w.pts.first, w.pts.last],
    };
    final seen = <String>{};
    for (var wi = 0; wi < sch.wires.length; wi++) {
      final pts = sch.wires[wi].pts;
      for (var i = 0; i + 1 < pts.length; i++) {
        final a = pts[i], b = pts[i + 1];
        if (a == b) continue;
        final cuts = [
          a,
          b,
          for (final c in contacts)
            if (c != a && c != b && _on(c, a, b)) c,
        ];
        cuts.sort((p, q) => a.x != b.x ? (p.x - q.x) * (b.x - a.x).sign : (p.y - q.y) * (b.y - a.y).sign);
        for (var k = 0; k + 1 < cuts.length; k++) {
          final p = cuts[k], q = cuts[k + 1];
          if (p == q) continue;
          // Застъпени участъци от различни проводници се броят веднъж.
          final key = p.x < q.x || (p.x == q.x && p.y < q.y) ? '$p$q' : '$q$p';
          if (seen.add(key)) edges.add(WireEdge(p, q, wi));
        }
      }
    }
  }

  void _numberNodes() {
    final parent = <GP, GP>{};
    GP find(GP a) {
      parent.putIfAbsent(a, () => a);
      var r = a;
      while (parent[r] != r) {
        r = parent[r]!;
      }
      parent[a] = r;
      return r;
    }

    void union(GP a, GP b) => parent[find(a)] = find(b);
    for (final e in edges) {
      union(e.a, e.b);
    }
    GP? ground;
    for (final p in sch.parts) {
      for (final g in p.pinPoints) {
        find(g);
      }
      if (p.type == 'gnd') {
        if (ground != null) union(ground, p.pin(0));
        ground ??= p.pin(0);
      }
    }
    ground ??= _defaultGround();
    if (ground != null) nodeAt[find(ground)] = 0;
    for (final g in parent.keys.toList()) {
      final r = find(g);
      nodeAt.putIfAbsent(r, () => nodeCount++);
      nodeAt[g] = nodeAt[r]!;
    }
    // Степен на всяка точка: краища на участъци + изводи.
    final deg = <GP, int>{};
    for (final e in edges) {
      deg.update(e.a, (v) => v + 1, ifAbsent: () => 1);
      deg.update(e.b, (v) => v + 1, ifAbsent: () => 1);
    }
    for (final p in sch.parts) {
      for (final g in p.pinPoints) {
        deg.update(g, (v) => v + 1, ifAbsent: () => 1);
      }
    }
    deg.forEach((g, n) {
      if (n >= 3) junctions.add(g);
    });
  }

  /// Точките, през които схемата е свързана със „земята“: символите за маса, а
  /// без тях – опорната точка.
  late final List<GP> earth = () {
    final g = [
      for (final p in sch.parts)
        if (p.type == 'gnd') p.pin(0),
    ];
    if (g.isEmpty && _defaultGround() != null) g.add(_defaultGround()!);
    return g;
  }();

  /// Без символ за маса опорен е отрицателният полюс на първия източник.
  GP? _defaultGround() {
    for (final p in sch.parts) {
      if (p.def.source && p.def.pins.length == 2) return p.pin(1);
    }
    return sch.parts.isEmpty ? null : sch.parts.first.pinPoints.last;
  }

  /// Галванично отделени групи възли без опорна точка: връща по един възел.
  List<int> floatingIslands() {
    final parent = List.generate(nodeCount, (i) => i);
    int find(int a) {
      while (parent[a] != a) {
        a = parent[a] = parent[parent[a]];
      }
      return a;
    }

    final used = <int>{};
    for (final p in sch.parts) {
      final groups = p.def.islands ?? [List.generate(p.def.pins.length, (i) => i)];
      for (final g in groups) {
        for (final k in g) {
          final n = nodeAt[p.pin(k)]!;
          used.add(n);
          parent[find(n)] = find(nodeAt[p.pin(g.first)]!);
        }
      }
    }
    final roots = <int, int>{};
    for (final n in used) {
      if (n != 0 && find(n) != find(0)) roots[find(n)] = n;
    }
    return roots.values.toList();
  }

  /// Свободни изводи – не са свързани с нищо друго.
  List<(Part, int)> danglingPins() {
    final touch = <GP, int>{};
    for (final e in edges) {
      touch.update(e.a, (v) => v + 1, ifAbsent: () => 1);
      touch.update(e.b, (v) => v + 1, ifAbsent: () => 1);
    }
    for (final p in sch.parts) {
      for (final g in p.pinPoints) {
        touch.update(g, (v) => v + 1, ifAbsent: () => 1);
      }
    }
    return [
      for (final p in sch.parts)
        for (var k = 0; k < p.def.pins.length; k++)
          if (touch[p.pin(k)]! < 2) (p, k),
    ];
  }

  late final _WireSolver _solver = _WireSolver(this);

  /// Ток във всеки участък (положителен от a към b) при зададени токове,
  /// влизащи в изводите. Спазва първия закон на Кирхоф във всяка точка.
  List<double> wireCurrents(List<List<double>> pinCurrents) => _solver.solve(pinCurrents);
}

/// Разпределя тока по геометрията на проводниците. За дърво решението е
/// еднозначно; при затворени контури от проводник се приема съпротивление,
/// пропорционално на дължината. Обратните матрици се кешират.
class _WireSolver {
  _WireSolver(this.t) {
    final byNode = <int, List<GP>>{};
    final pts = <GP>{
      for (final e in t.edges) ...[e.a, e.b],
      for (final p in t.sch.parts) ...p.pinPoints,
    };
    for (final g in pts) {
      byNode.putIfAbsent(t.nodeAt[g]!, () => []).add(g);
    }
    for (final MapEntry(key: node, value: list) in byNode.entries) {
      _groups.add(_group(node, list));
    }
  }

  final Topology t;
  final List<({List<GP> pts, List<int> edges, List<Float64List> inv})> _groups = [];

  ({List<GP> pts, List<int> edges, List<Float64List> inv}) _group(int node, List<GP> list) {
    final idx = {for (var i = 0; i < list.length; i++) list[i]: i};
    final n = list.length;
    final m = List.generate(n, (_) => Float64List(n));
    final es = <int>[];
    void link(int i, int j, double g) {
      m[i][i] += g;
      m[j][j] += g;
      m[i][j] -= g;
      m[j][i] -= g;
    }

    for (var k = 0; k < t.edges.length; k++) {
      final e = t.edges[k];
      final i = idx[e.a];
      if (i == null || t.nodeAt[e.a] != node) continue;
      es.add(k);
      link(i, idx[e.b]!, 1 / e.length);
    }
    // Всеки символ за маса е отделна връзка към „земята“. Токът на непоказаното
    // захранване (операционен усилвател, компаратор) се затваря само през нея и
    // не създава мним ток в останалите проводници.
    final earth = node == 0 ? [for (final g in t.earth) idx[g]!] : const <int>[];
    for (final i in earth) {
      m[i][i] += 0.1;
    }
    // Без връзка със „земята“ сумата на токовете е нула и малка проводимост
    // прави матрицата обратима, без да влияе осезаемо.
    if (earth.isEmpty) {
      for (var i = 0; i < n; i++) {
        m[i][i] += 1e-9;
      }
    }
    final inv = List.generate(n, (_) => Float64List(n));
    for (var c = 0; c < n; c++) {
      final a = [for (final r in m) Float64List.fromList(r)];
      final b = Float64List(n)..[c] = 1;
      solveInPlace(a, b);
      for (var r = 0; r < n; r++) {
        inv[r][c] = b[r];
      }
    }
    return (pts: list, edges: es, inv: inv);
  }

  List<double> solve(List<List<double>> pin) {
    final out = List<double>.filled(t.edges.length, 0);
    final inj = <GP, double>{};
    for (var i = 0; i < t.sch.parts.length; i++) {
      final p = t.sch.parts[i];
      for (var k = 0; k < pin[i].length; k++) {
        inj.update(p.pin(k), (v) => v - pin[i][k], ifAbsent: () => -pin[i][k]);
      }
    }
    for (final g in _groups) {
      if (g.edges.isEmpty) continue;
      final n = g.pts.length;
      final v = Float64List(n);
      for (var c = 0; c < n; c++) {
        final q = inj[g.pts[c]] ?? 0;
        if (q == 0) continue;
        for (var r = 0; r < n; r++) {
          v[r] += g.inv[r][c] * q;
        }
      }
      final idx = {for (var i = 0; i < n; i++) g.pts[i]: i};
      for (final k in g.edges) {
        final e = t.edges[k];
        out[k] = (v[idx[e.a]!] - v[idx[e.b]!]) / e.length;
      }
    }
    return out;
  }
}
