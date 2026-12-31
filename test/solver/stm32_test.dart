import 'package:flutter_test/flutter_test.dart';
import 'package:physilab/catalog/kit.dart';
import 'package:physilab/catalog/registry.dart';
import 'package:physilab/circuit_solver/stm32.dart';

import 'package:physilab/laboratory/lab_model.dart';

import 'node_balance_test.dart' show residual;

void main() {
  final demo = Registry.byId('cb.stm32f103')!.demos.first as CircuitDemo;
  test('ADC1 · 4096 интервала, ограничение и пресичане на периода', () {
    for (var k = 0; k < 4096; k++) {
      expect(Stm32Pwm.sample(3.3 * (k + .5) / 4096, 3.3), k);
    }
    expect(Stm32Pwm.sample(-1, 3.3), 0);
    expect(Stm32Pwm.sample(3.3, 3.3), 4095);
    expect(Stm32Pwm.counter(.002, 500), 0);
  });
  test('Фиксиран алгоритъм · всеки такт, LED и KCL', () {
    for (final (u, expected) in [(0.0, 0), (1.65, 128), (3.3, 255)]) {
      final s = demo.build();
      s.part('A').p['U'] = u;
      final m = CircuitSim(s), e = m.engine();
      var high = 0;
      for (var i = 1; i <= 512; i++) {
        e.step(.002 / 256);
        final snap = e.snapshot(), state = m.stateOf('M', snap);
        expect(state.s[3], i % 256);
        expect(state.s[2], expected);
        expect(
          demo.probes.last.read(state),
          u == 0
              ? 0
              : u == 1.65
              ? 2048
              : 4095,
        );
        expect(residual(m, snap), lessThan(1e-6));
        expect(state.i.reduce((a, b) => a + b).abs(), lessThan(1e-12));
        if (m.stateOf('D', snap).cur > 1e-4) high++;
      }
      expect(high, 2 * expected);
    }
  });
  test('GPIO · разрешение, хистерезис, отпадане на захранването', () {
    final s = demo.build(), m = CircuitSim(s), e = m.engine();
    for (final (v, inPin, bit) in [(3.3, 3.3, 1), (3.3, 1.65, 1), (3.3, .2, 0), (3.3, 1.65, 0), (2.0, 3.3, 0), (3.3, 3.3, 1)]) {
      s.part('U').p['U'] = v;
      s.part('E').p['U'] = inPin;
      e.step(1e-6);
      final snap = e.snapshot();
      expect(m.stateOf('M', snap).s[4], bit);
      expect(m.stateOf('R2', snap).u, closeTo(bit * 3.3 * 10000 / 10050, 1e-5));
    }
  });
  test('PA0 is latched once per period even if the input changes', () {
    final s = demo.build(), sim = CircuitSim(s), e = sim.engine();
    e.step(.0005);
    expect(sim.stateOf('M', e.snapshot()).s[1], 2048);
    s.part('A').p['U'] = 3.3;
    e.step(.00149);
    expect(sim.stateOf('M', e.snapshot()).s[1], 2048);
    e.step(.00001);
    expect(sim.stateOf('M', e.snapshot()).s[1], 4095);
  });
  test('Free lab resolves a single high count at full scale speed', () {
    final s = demo.build();
    s.part('A').p['U'] = 3.3 * 24 / 4096;
    s.part('M').p['f'] = 1000;
    final lab = LabModel(initial: s)
      ..power(true)
      ..setScale(.03);
    addTearDown(lab.dispose);
    final counts = <int>{};
    for (var i = 1; i <= 256; i++) {
      lab.advance(1 / 7680, budgetMs: 1e6);
      expect(lab.fault, isNull);
      final snap = lab.snap!, sim = lab.live!.sim;
      final state = sim.stateOf('M', snap);
      counts.add(state.s[3].toInt());
      expect(state.s[3], i % 256);
      expect(sim.stateOf('D', snap).cur > 1e-4, i == 256);
      expect(residual(sim, snap), lessThan(1e-6));
    }
    expect(counts.length, 256);
  });
}
