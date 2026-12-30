import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:physilab/circuit_solver/engine.dart';
import 'package:physilab/core/linalg.dart';
import 'package:physilab/electronics/parts.dart';

Dev item(String key, [Map<String, double> p = const {}]) {
  final t = PartLib.of(key);
  return Dev(key, t.model, {...t.defaults, ...p})..n = [0, -1];
}

void main() {
  for (final kind in ['stepper', 'servo', 'bldc']) {
    test('$kind command reversal, phase currents and energy', () {
      final d = item(kind), u = item('vdc', {'U': 6});
      final e = CircuitEngine([d, u], 2);
      for (final sign in [-1, 1]) {
        e.reset();
        if (kind == 'bldc') d.p['duty'] = .7 * sign;
        if (kind == 'stepper') d.p['reverse'] = sign < 0 ? 1 : 0;
        if (kind == 'servo') d.p['target'] = sign * pi / 4;
        final sectors = <int>{};
        for (var j = 0; j < 8000; j++) {
          e.step(.0001);
          final z = d.s, x = e.ctx.x;
          final electrical = 6 * z[2] * x[d.br];
          final heat = 4 * x[d.br] * x[d.br];
          if ((electrical - heat - z[3] * x[d.br + 1]).abs() > 1e-8) fail('$kind at $j');
          if (kind == 'bldc') {
            sectors.add(z[7].round() * 3 + z[8].round());
            if ((z[4] + z[5] + z[6]).abs() > 1e-10) fail('phase imbalance');
          }
        }
        if (kind == 'bldc') {
          expect(sectors.length, 6);
          expect(sign * d.s[1], greaterThan(1));
        }
        if (kind == 'servo') expect(d.s[0], closeTo(sign * pi / 4, .005));
        if (kind == 'stepper') expect(sign * d.s[0], greaterThan(.1));
      }
    });
  }
  test('Balanced machines: per-phase impedances and air-gap power', () {
    const w = 100 * pi;
    for (final sync in [false, true]) {
      final d = item(sync ? 'synchronous' : 'induction');
      final u = item('vac', {'U': 100, 'f': 50});
      for (final load in [0.0, .04, .2, 1.0]) {
        d.p[sync ? 'delta' : 'slip'] = load;
        final ac = solveAc([d, u], 2, w);
        final curr = ac.pins[0][0] / ac.v[1];
        if (!sync && load == 0) {
          expect(curr.abs, 0);
          continue;
        }
        final emf = sync ? Complex.polar(90, -load) : Complex.zero;
        final r = sync ? 2.0 : 2 + 1 / load;
        final ref = (const Complex(100) - emf) / Complex(r, .03 * w);
        expect((curr.scale(100) - ref).abs, lessThan(1e-8));
        final irms = curr.scale(100);
        final shaft = sync ? (emf * irms.conj).re : irms.abs2 * (1 - load) / load;
        final loss = irms.abs2 * (sync ? 2 : 3);
        expect(100 * irms.re, closeTo(loss + shaft, 1e-7));
      }
    }
  });
}
