import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:physilab/catalog/entry.dart';
import 'package:physilab/catalog/registry.dart';
import 'package:physilab/electronics/circuit_sim.dart';
import 'package:physilab/features/demo/session.dart';

/// §17: преместването на маркерите във времето срещу изчисления ток.
void main() {
  final all = [
    for (final e in Registry.all)
      for (final (j, d) in e.demos.indexed)
        if (d is CircuitDemo && d.mode != SimMode.dc) (e, j, d),
  ];

  test('Скоростта на всеки маркер е пропорционална на моментния ток, със същия знак', () {
    var reversals = 0, still = 0;
    for (final (e, j, d) in all) {
      final x = CircuitSession(e, d);
      final rt = x.rt, ac = rt.acSol;
      final h = ac != null ? .02 : rt.setup!.dt / rt.timeScale, samples = ac != null ? 97 : 60;
      for (var b = 0; b < rt.flow.branches.length; b++) {
        double current(double t) => rt.flow.branchCurrent(rt.flow.branches[b], rt.graph.currents(rt.snapshotAt(t).pins));
        double last = 0;
        for (var n = 0; n < samples; n++) {
          // Преходните проби се четат точно върху мрежата на решателя.
          final t = ac != null ? 4.0 * n / samples : (1 + (rt.run!.length - 3) * n ~/ samples) * h;
          final a = rt.phase(b, t, const []), z = rt.phase(b, t + h, const []);
          // AC: интегралът на тока по Симпсън; преходни: трапец между две проби.
          final mid = ac != null ? 4 * current(t + h / 2) : 2 * (current(t) + current(t + h));
          final want = 5 / rt.maxCurrent * (current(t) + mid + current(t + h)) / 6 * h;
          expect(z - a, closeTo(want, 1e-6), reason: '${e.id}/$j клон $b, t=$t');
          final now = current(t);
          if (now * last < 0) reversals++;
          if (now.abs() < 1e-9 * rt.maxCurrent) still++;
          if (now != 0) last = now;
        }
      }
      x.dispose();
    }
    expect(reversals, greaterThan(200), reason: 'AC и преходните схеми действително обръщат посоката');
    expect(still, greaterThan(0));
  });

  test('При AC маркерът се връща на място след пълен период и е неподвижен при нулев ток', () {
    var n = 0;
    for (final (e, _, d) in all.where((q) => q.$3.mode == SimMode.ac)) {
      final x = CircuitSession(e, d), rt = x.rt;
      for (var b = 0; b < rt.flow.branches.length; b++) {
        final swing = [for (var i = 0; i < 40; i++) rt.phase(b, i / 10, const [])];
        expect(rt.phase(b, 4.3, const []), closeTo(rt.phase(b, .3, const []), 1e-6));
        // Размахът е 2·I/ω: амплитудата на заряда, а не на тока.
        final peak = [for (var i = 0; i < 400; i++) rt.flow.branchCurrent(rt.flow.branches[b], rt.graph.currents(rt.snapshotAt(i / 100).pins))]
            .reduce(math.max);
        final want = 2 * peak / rt.acSol!.w * 5 / rt.maxCurrent / rt.timeScale;
        expect(swing.reduce(math.max) - swing.reduce(math.min), closeTo(want, .02 * want + 1e-6), reason: e.id);
        n++;
      }
      x.dispose();
    }
    expect(n, greaterThan(20));
  });

  test('Във всеки възел: пристигащ минус тръгващ път = 0 (разделяне и обединяване във времето)', () {
    for (final (e, j, d) in all.take(60)) {
      final x = CircuitSession(e, d), rt = x.rt;
      for (final t in [.4, 1.3, 2.9]) {
        final cur = rt.graph.currents(rt.snapshotAt(t).pins);
        final sum = List.filled(rt.graph.vertices.length, 0.0), count = List.filled(sum.length, 0);
        for (final q in rt.graph.edges.where((q) => q.part < 0)) {
          sum[q.from] -= cur[q.id];
          sum[q.to] += cur[q.id];
          count[q.from]++;
          count[q.to]++;
        }
        final pins = {
          for (final q in rt.graph.edges.where((q) => q.part >= 0)) ...[q.from, q.to],
        };
        for (var v = 0; v < sum.length; v++) {
          if (count[v] > 2 && !pins.contains(v)) expect(sum[v].abs(), lessThan(1e-6 + 1e-6 * rt.maxCurrent), reason: '${e.id}/$j възел $v');
        }
      }
      x.dispose();
    }
  });
}
