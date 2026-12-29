import 'dart:math' as math;

import 'flow_graph.dart';

/// Верига от последователни ребра без разклонение между тях.
class FlowBranch {
  FlowBranch(this.items, this.length);

  /// (ребро, обърнато спрямо посоката на клона, разстояние до началото)
  final List<({FlowEdge edge, bool rev, double at})> items;
  final double length;
}

/// Непрекъснат поток за променлив ток, преходни процеси и установен режим.
/// Маркерите във всеки клон се отместват пропорционално на пренесения заряд
/// ∫i·dt – посоката и скоростта следват моментната стойност на тока.
class ContinuousFlow {
  ContinuousFlow(this.graph) {
    final deg = <int, List<FlowEdge>>{};
    for (final e in graph.edges) {
      deg.putIfAbsent(e.from, () => []).add(e);
      deg.putIfAbsent(e.to, () => []).add(e);
    }
    final used = <int>{};
    for (final seed in graph.edges) {
      if (!used.add(seed.id)) continue;
      final chain = <({FlowEdge edge, bool rev})>[(edge: seed, rev: false)];
      void extend(bool forward) {
        while (true) {
          final last = forward ? chain.last : chain.first;
          final v = forward == last.rev ? last.edge.from : last.edge.to;
          final next = deg[v]!.where((e) => !used.contains(e.id)).toList();
          if (deg[v]!.length != 2 || next.length != 1) return;
          final e = next.first;
          used.add(e.id);
          final rev = forward ? e.to == v : e.from == v;
          forward
              ? chain.add((edge: e, rev: rev))
              : chain.insert(0, (edge: e, rev: rev));
        }
      }

      extend(true);
      extend(false);
      var s = 0.0;
      branches.add(
        FlowBranch([
          for (final c in chain)
            () {
              final r = (edge: c.edge, rev: c.rev, at: s);
              s += c.edge.length;
              return r;
            }(),
        ], s),
      );
    }
  }

  final FlowGraph graph;
  final List<FlowBranch> branches = [];

  /// Ток по посоката на клона.
  double branchCurrent(FlowBranch b, List<double> cur) =>
      cur[b.items.first.edge.id] * (b.items.first.rev ? -1 : 1);

  /// Положения на маркерите за клон при изминат път [phase].
  Iterable<({FlowEdge edge, double d, double s})> markers(
    FlowBranch b,
    double phase,
    double spacing,
  ) sync* {
    final n = math.max(1, (b.length / spacing).floor());
    final gap = b.length / n;
    var s = phase % gap;
    if (s < 0) s += gap;
    var k = 0;
    for (; s < b.length; s += gap) {
      while (k + 1 < b.items.length && b.items[k + 1].at <= s) {
        k++;
      }
      final it = b.items[k];
      final local = s - it.at;
      yield (edge: it.edge, d: it.rev ? it.edge.length - local : local, s: s);
    }
  }
}
