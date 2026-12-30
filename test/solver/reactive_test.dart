import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:physilab/circuit_solver/engine.dart';
import 'package:physilab/electronics/parts.dart';
import 'package:physilab/electronics/schematic.dart';

Dev device(String key) {
  final p = PartLib.of(key);
  return Dev(key, p.model, p.defaults)..n = [0, -1];
}

void main() {
  for (final name in ['varcap', 'ceramic', 'supercap', 'choke', 'ferrite']) {
    test('$name • impedance and rotated pins', () {
      final d = device(name), u = device('vac');
      final sch = Schematic()..add('X1', name, 4, 4, rot: 3);
      final copy = Schematic.fromJson(sch.toJson()).parts.single;
      expect(copy.p, d.p);
      expect(copy.pin(0), sch.parts.single.pin(0));
      for (final f in [10.0, 1000.0, 1e6, 1e8, 1e9]) {
        final w = 2 * pi * f;
        final ac = solveAc([u, d], 2, w);
        final z = ac.v[1] / ac.pins[1][0];
        final (double g, double b) = switch (name) {
          'ferrite' => (1 / 600, w * .6e-12 - 1 / (w * 1.6e-6)),
          'choke' => (0.0, -1 / (w * .05)),
          'varcap' => (0.0, w * 250e-12),
          'supercap' => (1e-5, w),
          _ => (0.0, w * 100e-9),
        };
        final r = .05 + g / (g * g + b * b), x = (name == 'ceramic' ? w * 1e-9 : 0) - b / (g * g + b * b);
        expect(z.re, closeTo(r, 1e-7 * max(1, z.abs)));
        expect(z.im, closeTo(x, 1e-7 * max(1, z.abs)));
      }
    });
  }
  test('Isolated tuning does not create charge', () {
    final d = device('varcap')..p['U0'] = 2;
    final e = CircuitEngine([d], 2);
    d.p['k'] = 1;
    e.step(1e-9);
    expect(d.s[0], closeTo(500e-12, 1e-19));
    expect(e.snapshot().v[1], closeTo(500 / 490, 1e-8));
  });
  test('Supercapacitor discharge • stored energy and losses', () {
    final d = device('supercap')..p['U0'] = 2;
    final load = device('resistor')..p['R'] = 1.95;
    final e = CircuitEngine([d, load], 2);
    const dt = .0005;
    double loss = 0, previous = 2.00004;
    for (var j = 0; j < 8000; j++) {
      e.step(dt);
      final u = d.s[0], i = d.s[2];
      final power = 2 * i * i + u * u / 1e5;
      loss += dt * (previous + power) / 2;
      previous = power;
    }
    expect(d.s[0], closeTo(2 * exp(-4 * .50001), 1e-6));
    expect(loss + .5 * d.s[0] * d.s[0], closeTo(2, 1e-6));
  });
}
