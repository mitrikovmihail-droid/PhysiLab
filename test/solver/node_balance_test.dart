import 'package:physilab/core/linalg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:physilab/catalog/entry.dart';
import 'package:physilab/catalog/registry.dart';
import 'package:physilab/features/demo/session.dart';
import 'package:physilab/laboratory/lab_model.dart';
import 'package:physilab/electronics/circuit_sim.dart';
import 'package:physilab/circuit_solver/engine.dart';

double residual(CircuitSim sim, Snapshot s) {
  final sums = List<double>.filled(sim.topo.nodeCount, 0);
  for (final (i, p) in sim.sch.parts.indexed) {
    for (final (k, current) in s.pins[i].indexed) {
      if (!current.isFinite) return double.infinity;
      sums[sim.topo.nodeAt[p.pin(k)]!] += current;
    }
  }
  // Скритите захранвания се затварят през опорния възел.
  return sums.skip(1).fold(0.0, (v, i) => i.abs() > v || !i.isFinite ? i.abs() : v);
}

void main() {
  test('pw.acdc: cold start at 1 MHz with an uncharged output capacitor', () {
    final e = Registry.byId('pw.acdc')!, demo = e.demos.first as CircuitDemo;
    final x = CircuitSession(e, demo);
    addTearDown(x.dispose);
    x.partParams('U').firstWhere((p) => p.id == 'U.f').set(1e6);
    expect(x.rt.error, isNull);
    expect(x.rt.run!.last.t, closeTo(4e-6, 1e-14));
    for (final s in x.rt.run!) {
      expect(residual(x.rt.sim, s), lessThan(1e-6));
    }
  });
  test('F1: баланс по възли, всички съхранени моменти', () {
    final violations = <String, int>{};
    var count = 0;
    for (final e in Registry.all) {
      for (final (j, d) in e.demos.indexed) {
        if (d is! CircuitDemo) continue;
        final x = CircuitSession(e, d);
        expect(x.rt.error, isNull, reason: e.id);
        count++;
        final ac = x.rt.acSol;
        if (ac != null) {
          final z = List.filled(x.rt.sim.topo.nodeCount, Complex.zero);
          for (final (i, p) in x.sch.parts.indexed) {
            for (final (k, current) in ac.pins[i].indexed) {
              z[x.rt.sim.topo.nodeAt[p.pin(k)]!] += current;
            }
          }
          for (final i in z.skip(1)) {
            expect(i.abs, lessThan(1e-6), reason: e.id);
          }
        }
        for (final s
            in x.rt.run ??
                [
                  for (final t in [0.0, .07, .29, .45, .91, 1.8]) x.rt.snapshotAt(t),
                ]) {
          if (!(residual(x.rt.sim, s) <= 1e-6)) violations.update('${e.id}/$j', (n) => n + 1, ifAbsent: () => 1);
        }
        x.dispose();
      }
    }
    expect(count, greaterThanOrEqualTo(172));
    expect(violations, isEmpty);
  }, timeout: const Timeout(Duration(minutes: 5)));
  for (final id in ['cp.supercap/0', 'ps.relay/1', 'sd.triac/0', 'ps.breaker/0']) {
    test('F1: лаборатория $id', () {
      final d = Registry.byId(id.split('/')[0])!.demos[int.parse(id.split('/')[1])] as CircuitDemo;
      final m = LabModel(initial: d.build())..power(true);
      addTearDown(m.dispose);
      for (var i = 0; i < 600; i++) {
        expect(m.fault, isNull);
        expect(residual(m.live!.sim, m.snap!), lessThanOrEqualTo(1e-6), reason: 't=${m.time}');
        m.advance(1 / 60, budgetMs: 1e9);
      }
    });
  }
}
