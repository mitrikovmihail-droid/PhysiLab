import 'package:flutter_test/flutter_test.dart';
import 'package:physilab/catalog/kit.dart';
import 'package:physilab/catalog/registry.dart';
import 'package:physilab/circuit_solver/mcu8.dart';

import 'node_balance_test.dart' show residual;

void main() {
  for (final chip in Mcu8.values) {
    final demo = Registry.byId('cb.${chip.id}')!.demos.first as CircuitDemo;
    test('${chip.name} · counter, GPIO, gated output and rail currents', () {
      final pic16 = chip == Mcu8.pic16, pic18 = chip == Mcu8.pic18;
      final n = pic18 ? 1024 : 256;
      for (final u in [0.0, 2.5, 5.0]) {
        final sch = demo.build();
        sch.part('A').p['U'] = u;
        final sim = CircuitSim(sch), e = sim.engine();
        final period = 1 / (pic16 ? 100 : 500);
        final ticks = pic16
            ? 128
            : u == 0
            ? 0
            : pic18
            ? (u == 5 ? 1023 : 512)
            : (u == 5 ? 256 : 129);
        var count = 0;
        for (var i = 1; i <= n; i++) {
          e.step(period / n);
          final snap = e.snapshot(), m = sim.stateOf('M', snap);
          expect(m.s[7], (i % n) ~/ (pic18 ? 4 : 1));
          if (pic16) {
            expect(m.s[1], u == 5 ? 1 : 0);
            expect(m.s[5], ((i % n >= 128) != (u == 5)) ? 1 : 0);
          } else {
            expect(
              m.s[1],
              u == 5
                  ? 1023
                  : u == 0
                  ? 0
                  : 512,
            );
            expect(m.s[5], i % n < ticks ? 1 : 0);
          }
          if (sim.stateOf('D', snap).cur > 1e-4) count++;
          expect(residual(sim, snap), lessThan(1e-6));
          expect(m.i.reduce((a, b) => a + b).abs(), lessThan(1e-12));
        }
        expect(count, ticks);
        sch.part('E').p['U'] = 0;
        e.step(period / n);
        expect(sim.stateOf('R2', e.snapshot()).u, closeTo(0, 1e-6));
        expect(sim.stateOf('M', e.snapshot()).s[5], 0);
        sch.part('U').p['U'] = 3;
        e.step(period / n);
        expect(sim.stateOf('M', e.snapshot()).s, everyElement(0));
      }
    });
    if (chip != Mcu8.pic16) {
      test('${chip.name} · every ADC interval sampled once per cycle', () {
        final sch = demo.build(), sim = CircuitSim(sch), e = sim.engine();
        for (var i = 0; i < 1024; i++) {
          sch.part('A').p['U'] = 5 * (i + .5) / 1024;
          e.step(.002);
          final r = sim.stateOf('M', e.snapshot()).s;
          expect(r[1], i);
          expect(r[8], chip == Mcu8.avr ? i ~/ 4 : i);
        }
      });
    }
  }
}
