import 'package:flutter_test/flutter_test.dart';
import 'package:physilab/circuit_solver/engine.dart';
import 'package:physilab/electronics/parts.dart';

Dev device(String key, List<int> n, [Map<String, double> p = const {}]) {
  final t = PartLib.of(key);
  return Dev(key, t.model, {...t.defaults, ...p})..n = n;
}

void main() {
  test('Discharge, energy balance, cutoff and recharge', () {
    final cell = device('accumulator', [0, -1], {'Q': 36, 'z': .5});
    final u = device('vdc', [1, -1], {'U': 0});
    final r = device('resistor', [1, 0], {'R': .9});
    final e = CircuitEngine([cell, u, r], 3);
    double energy(double z) => 36 * z * (3 + .6 * z);
    for (final target in [0.0, 1.0]) {
      u.p['U'] = target * 5;
      for (var j = 0; j < 800; j++) {
        final z = cell.s[0];
        e.step(.05);
        final s = e.snapshot(), i = s.pins[0][0];
        expect(s.v[1] - u.p['U']! + .9 * i, closeTo(0, 1e-8));
        expect(cell.s[0], inInclusiveRange(0, 1));
        if (cell.s[1] == 0) expect(energy(cell.s[0]) - energy(z), closeTo(.05 * i * (s.v[1] - .1 * i), 1e-9));
      }
      expect(cell.s[0], closeTo(target, 1e-9));
      expect(e.snapshot().pins[0][0], closeTo(0, 1e-9));
    }
  });
  test('Delayed NO/NC under load, coil and contact balance', () {
    final d = device('contactor', [0, -1, 1, -1, 2, -1], {'L': .01, 'td': .01});
    final supply = device('vdc', [0, -1], {'U': 12});
    final e = CircuitEngine([
      d,
      supply,
      device('vdc', [3, -1], {'U': 5}),
      device('resistor', [3, 1]),
      device('resistor', [3, 2]),
    ], 5);
    for (var j = 0; j < 44; j++) {
      if (j == 22) supply.p['U'] = 0;
      e.step(.001);
      final s = e.snapshot(), i = s.pins[0];
      final on = j >= 9 && j < 31;
      expect(i[2], closeTo(on ? 5 / 100.02 : 0, 1e-8));
      expect(i[4], closeTo(on ? 0 : 5 / 100.02, 1e-8));
      expect(i[0] + s.pins[1][0], closeTo(0, 1e-8));
      expect(i[2] - s.pins[3][0], closeTo(0, 1e-8));
      expect(i[4] - s.pins[4][0], closeTo(0, 1e-8));
    }
  });
}
