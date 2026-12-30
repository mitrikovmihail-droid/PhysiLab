import 'package:flutter_test/flutter_test.dart';
import 'package:physilab/catalog/kit.dart';
import 'package:physilab/catalog/registry.dart';
import 'package:physilab/core/linalg.dart';

import 'node_balance_test.dart' show residual;

void main() {
  for (final id in ['quartz', 'ceramicRes', 'saw']) {
    test('Импеданс и преходни остатъци $id', () {
      final demo = Registry.byId('cp.$id')!.demos.first as CircuitDemo;
      final s = demo.build(), m = CircuitSim(s), p = s.part('X').p;
      final l = p['Ls']!, c = p['C']!, r = p['r']!, cp = p['Cp'] ?? 0.0;
      final f = 1 / (2 * pi * sqrt(l * c)), q = 2 * pi * f * l / (r + 100);
      double gain(double hz) => m.ac(hz).pins[m.indexOf('RL')][0].abs * 50 / sqrt(2);
      for (final scale in [.1, .8, 1.0, 1.0001, 1.1, 2.0]) {
        final w = 2 * pi * f * scale;
        const one = Complex(1);
        final z = one / (one / Complex(r, w * l - 1 / (w * c)) + Complex(0, w * cp));
        expect(gain(f * scale), closeTo(50 / (z + const Complex(100)).abs, 1e-8));
      }
      if (id == 'saw') {
        final d = 1 / (2 * q);
        for (final k in [-1, 1]) {
          expect(gain(f * (sqrt(1 + d * d) + k * d)), closeTo(gain(f) / sqrt(2), 1e-8));
        }
      }
      final e = m.engine();
      for (var i = 0; i < 500; i++) {
        e.step(1 / (100 * f));
        expect(residual(m, e.snapshot()), lessThan(1e-7));
      }
    });
  }
}
