import 'package:flutter_test/flutter_test.dart';
import 'package:physilab/catalog/kit.dart';
import 'package:physilab/catalog/protection.dart';
import 'package:physilab/catalog/registry.dart';
import 'package:physilab/features/demo/session.dart';

import 'node_balance_test.dart' show residual;

void main() {
  test('Дефектнотокова защита при нормален товар и обход', () {
    for (final r in [100.0, 1e6]) {
      final s = residualExample();
      s.part('R2').p['R'] = r;
      final m = CircuitSim(s), e = m.engine();
      for (var i = 1; i <= 100; i++) {
        e.step(.001);
        final snap = e.snapshot();
        expect(residual(m, snap), lessThan(1e-6));
        expect(m.stateOf('X', snap).s.first, i >= 20 && r == 100 ? 1 : 0, reason: '$r $i');
      }
    }
  });
  test('Термичният контакт остава отворен при охлаждане', () {
    final s = loop(Ser([const El('X', 'thermalCutoff', {}), r('R1', 100)]));
    final m = CircuitSim(s), e = m.engine();
    for (final (t, open) in [(99.9, 0), (100.0, 1), (20.0, 1)]) {
      s.part('X').p['T'] = t;
      e.step(.001);
      final snap = e.snapshot();
      expect(m.stateOf('X', snap).s.first, open);
      expect(residual(m, snap), lessThan(1e-6));
    }
  });
  test('Повторно запалване на GDT и KCL във всяка проба', () {
    final entry = Registry.byId('ps.gdt')!;
    final session = CircuitSession(entry, entry.demos.first as CircuitDemo);
    addTearDown(session.dispose);
    final m = session.rt.sim;
    var on = false, count = 0;
    for (final snap in session.rt.run!) {
      final next = m.stateOf('X', snap).s.first == 1;
      if (!on && next) count++;
      on = next;
      expect(residual(m, snap), lessThan(1e-6));
    }
    expect(count, 2);
    expect(on, isFalse);
  });
}
