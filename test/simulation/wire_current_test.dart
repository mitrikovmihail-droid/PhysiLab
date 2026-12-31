import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:physilab/catalog/entry.dart';
import 'package:physilab/catalog/registry.dart';
import 'package:physilab/features/demo/session.dart';
import 'package:physilab/simulation_engine/continuous_flow.dart';

/// §17: показаният ток по всеки проводник е токът на компонента, до който води.
void main() {
  test('Ток по проводниците = ток през изводите във всяка схема', () {
    final bad = <String>[];
    var checks = 0;
    for (final e in Registry.all) {
      for (final (k, d) in e.demos.indexed) {
        if (d is! CircuitDemo) continue;
        final x = DemoSession.create(e, d) as CircuitSession, rt = x.rt, sch = rt.sch;
        final flow = ContinuousFlow(rt.graph), at = <String>{};
        for (final t in const [40.0, 41.3, 47.7]) {
          final pins = rt.snapshotAt(t).pins;
          final cur = rt.graph.currents(pins);
          final top = cur.fold(0.0, (m, c) => math.max(m, c.abs())), tol = math.max(1e-9, top * 1e-6);
          // Сума на токовете във всяка точка: нула навсякъде освен при масата,
          // където се затваря непоказаното захранване.
          final sum = <String, double>{};
          final gnd = {for (final g in rt.sim.topo.earth) '$g'};
          for (final (i, w) in rt.sim.topo.edges.indexed) {
            sum.update('${w.a}', (v) => v - cur[i], ifAbsent: () => -cur[i]);
            sum.update('${w.b}', (v) => v + cur[i], ifAbsent: () => cur[i]);
          }
          for (final (i, p) in sch.parts.indexed) {
            for (var j = 0; j < p.def.pins.length; j++) {
              sum.update('${p.pin(j)}', (v) => v - pins[i][j], ifAbsent: () => -pins[i][j]);
            }
          }
          sum.forEach((g, v) {
            checks++;
            if (!gnd.contains(g) && v.abs() > tol) at.add('$g ${v.toStringAsExponential(2)}');
          });
          // По неразклонен клон токът е един и същ.
          for (final b in flow.branches) {
            final i0 = flow.branchCurrent(b, cur);
            for (final q in b.items) {
              checks++;
              if ((cur[q.edge.id] * (q.rev ? -1 : 1) - i0).abs() > tol) at.add('клон ${q.edge.id}');
            }
          }
        }
        if (at.isNotEmpty) bad.add('${e.id}/$k: ${at.take(3).join('; ')}');
        x.dispose();
      }
    }
    expect(checks, greaterThan(10000));
    expect(bad, isEmpty, reason: '${bad.length} схеми\n${bad.join('\n')}');
  });
}
