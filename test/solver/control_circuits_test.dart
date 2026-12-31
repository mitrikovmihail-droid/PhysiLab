import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:physilab/electronics/circuit_sim.dart';
import 'package:physilab/electronics/explain.dart';
import 'package:physilab/electronics/schematic.dart';
import 'package:physilab/electronics/sp_layout.dart';
import 'package:physilab/simulation_engine/flow_graph.dart';
import 'package:physilab/simulation_engine/flow_timeline.dart';

Schematic controlA() => loop(
  Par([
    Ser([
      r('R1', 3),
      Par([r('R2', 3), r('R3', 3), r('R4', 3)]),
      Par([r('R5', 6), r('R6', 3)]),
    ]),
    r('R7', 6),
  ]),
  p: {'U': 20},
);

Schematic controlB() => loop(
  Ser([
    r('R1', 4),
    r('R2', 6),
    Par([
      r('R3', 20),
      r('R4', 30),
      r('R5', 40),
      Ser([r('R6', 20), r('R7', 30)]),
    ]),
  ]),
  p: {'U': 50},
);

void main() {
  Map<String, double> currents(Schematic s) {
    final sim = CircuitSim(s);
    final snap = sim.dc();
    return {for (final p in s.parts) p.id: sim.stateOf(p.id, snap).cur};
  }

  test('Контролна схема A', () {
    final i = currents(controlA());
    // Точни стойности, получени на ръка: U/Req = 20/3 и делене по клонове.
    expect(-i['U']!, closeTo(20 / 3, 1e-9));
    expect(i['R1']!, closeTo(10 / 3, 1e-9));
    expect(i['R7']!, closeTo(10 / 3, 1e-9));
    for (final k in ['R2', 'R3', 'R4', 'R5']) {
      expect(i[k]!, closeTo(10 / 9, 1e-9));
    }
    expect(i['R6']!, closeTo(20 / 9, 1e-9));
  });

  test('Контролна схема B', () {
    final i = currents(controlB());
    // 1/Rp = 1/20 + 1/30 + 1/40 + 1/50 = 77/600.
    const rp = 600 / 77, total = 50 / (10 + rp);
    expect(rp, closeTo(7.79, 0.005));
    expect(-i['U']!, closeTo(total, 1e-9));
    expect(total, closeTo(2.81, 0.005));
    final up = total * rp;
    expect(i['R3']!, closeTo(up / 20, 1e-9));
    expect(i['R4']!, closeTo(up / 30, 1e-9));
    expect(i['R5']!, closeTo(up / 40, 1e-9));
    expect(i['R6']!, closeTo(up / 50, 1e-9));
    expect([i['R3']!, i['R4']!, i['R5']!, i['R6']!].map((e) => e.toStringAsFixed(2)), ['1.09', '0.73', '0.55', '0.44']);
  });

  test('Мощност и падове: A = 400/3 W, B = 2500/(10 + 600/77) W', () {
    for (final (build, power) in [(controlA, 400 / 3), (controlB, 2500 / (10 + 600 / 77))]) {
      final sim = CircuitSim(build()), snap = sim.dc();
      var loads = 0.0;
      for (final p in sim.sch.parts.where((p) => p.type == 'resistor')) {
        final s = sim.stateOf(p.id, snap);
        expect(s.power, closeTo(s.cur * s.cur * p.p['R']!, 1e-9));
        loads += s.power;
      }
      expect(loads, closeTo(power, 1e-7));
      expect(-sim.stateOf('U', snap).power, closeTo(power, 1e-7));
    }
    final a = CircuitSim(controlA()), s = a.dc();
    // 20 V = 10 V върху R1 + 10/3 V + 20/3 V.
    expect(a.stateOf('R1', s).u, closeTo(10, 1e-9));
    expect(a.stateOf('R2', s).u, closeTo(10 / 3, 1e-9));
    expect(a.stateOf('R5', s).u, closeTo(20 / 3, 1e-9));
  });

  for (final (name, build) in [('A', controlA), ('B', controlB)]) {
    test('Схема $name: маркери, разделяне и обединяване', () {
      final sim = CircuitSim(build());
      final snap = sim.dc();
      final g = FlowGraph(sim);
      final cur = g.currents(snap.pins);
      final tl = FlowTimeline.build(g, cur, primary: sim.indexOf('U'));
      // Начало от + и край в −.
      final src = sim.sch.part('U');
      final first = tl.legs.first.at(0);
      expect((first.x, first.y), (src.pin(0).x.toDouble(), src.pin(0).y.toDouble()));
      final last = tl.legs.reduce((a, b) => a.t1 >= b.t1 ? a : b);
      final end = last.at(last.edge.length);
      expect((end.x, end.y), (src.pin(1).x.toDouble(), src.pin(1).y.toDouble()));
      // Всеки участък започва точно там, където свършва предходният.
      for (final l in tl.legs) {
        final p = l.prev;
        if (p == null) continue;
        final a = p.at(p.edge.length), b = l.at(0);
        expect(math.max((a.x - b.x).abs(), (a.y - b.y).abs()), lessThan(1e-9));
        expect(p.t1, lessThanOrEqualTo(l.t0 + 1e-9));
      }
      // Запазване на тока при всяко разделяне/обединяване.
      for (final q in tl.pulses) {
        double s(Iterable<FlowLeg> l) => l.fold(0.0, (a, e) => a + e.current);
        final i = s(tl.legs.where((l) => l.endV == q.vertex));
        final o = s(tl.legs.where((l) => l.startV == q.vertex));
        expect(i, closeTo(o, 1e-6));
      }
      expect(tl.pulses.where((q) => q.split), isNotEmpty);
      expect(tl.pulses.where((q) => q.merge), isNotEmpty);
      final ex = DcExplainer(sim, snap, tl).build();
      final all = [...ex.before, ...ex.during.map((e) => e.$2), ...ex.after];
      for (final s in all) {
        // ignore: avoid_print
        if (s.mismatch != null) expect(s.mismatch!, lessThan(s.tol), reason: s.formula);
      }
    });
  }
}
