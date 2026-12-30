import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:physilab/circuit_solver/engine.dart';
import 'package:physilab/electronics/parts.dart';

Dev item(String key, [Map<String, double> p = const {}]) {
  final t = PartLib.of(key);
  return Dev(key, t.model, {...t.defaults, ...p})..n = [0, -1];
}

void main() {
  test('Solenoid equilibrium, clipping and spring return', () {
    final d = item('solenoid'), s = item('vdc', {'U': 12});
    final e = CircuitEngine([s, d], 2);
    e.solveDc();
    expect(d.s[0], closeTo(3 * .6 * .6 / (2 * 120), 1e-10));
    s.p['U'] = 24;
    e.solveDc();
    expect(d.s[0], .008);
    s.p['U'] = 0;
    e.ctx.first = true;
    for (var j = 0; j < 6000; j++) {
      e.step(.0001);
    }
    expect(d.s[0], closeTo(0, 1e-7));
  });
  test('Split ring: stall and reverse torque', () {
    final d = item('brushed'), s = item('vdc', {'U': 6});
    final e = CircuitEngine([d, s], 2);
    d.s[2] = pi / 2;
    e.solveDc();
    expect(d.s[4], 0);
    for (final sign in [-1, 1]) {
      e.reset();
      s.p['U'] = sign * 6.0;
      e.solveDc();
      expect(d.s[4], closeTo(sign * (6 * .05 / 2 - .02) / (.05 * .05 / 2 + .00002), 1e-7));
    }
  });
  test('Mechanical input = copper loss + load power', () {
    final d = item('generator'), r = item('resistor');
    final e = CircuitEngine([d, r], 2);
    for (var j = 0; j < 400; j++) {
      e.step(.0001);
      final s = e.snapshot(), i = s.pins[1][0];
      final emf = 5 * pi * sin(100 * pi * s.t);
      expect(emf * i, closeTo(s.v[1] * i + 2 * i * i, 1e-8));
    }
  });
  test('Microphone: loaded peak at quarter period', () {
    final e = CircuitEngine([
      item('microphone'),
      item('resistor', {'R': 200}),
    ], 2);
    e.step(1 / (440 * 4));
    expect(e.snapshot().v[1], closeTo(.0025, 1e-10));
  });
  test('Piezo: terminal charge balance for each step', () {
    final e = CircuitEngine([
      item('piezo'),
      item('resistor', {'R': 1e6}),
    ], 2);
    var integral = 0.0, previous = 0.0;
    for (var j = 0; j < 2000; j++) {
      e.step(.00001);
      final s = e.snapshot(), u = s.v[1];
      final loss = u * (1e-6 + 1e-8);
      integral += (previous + loss) * .000005;
      previous = loss;
      expect(1e-8 * u + integral, closeTo(3e-9 * sin(200 * pi * s.t), 1e-13));
    }
  });
}
