import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:physilab/circuit_solver/engine.dart';
import 'package:physilab/circuit_solver/junction_devices.dart';
import 'package:physilab/electronics/parts.dart';

Dev dev(String name, List<int> n, [Map<String, double> p = const {}]) {
  final t = PartLib.of(name);
  return Dev(name, t.model, {...t.defaults, ...p})..n = n;
}

void main() {
  test('Darlington active gain and collector-limited saturation', () {
    final q = dev('darlington', [0, 1, -1]);
    final r = dev('resistor', [2, 0], {'R': 10});
    final b = dev('resistor', [2, 1], {'R': 1e6});
    final e = CircuitEngine([
      q,
      r,
      b,
      dev('vdc', [2, -1], {'U': 5}),
    ], 4);
    final active = e.solveDc().pins.first;
    expect(active[0] / active[1], closeTo(150 * 80 + 150 + 80, 1));
    r.p['R'] = 1000;
    final off = e.solveDc();
    expect(off.pins.first[0], lessThan(.005));
    expect(off.v[1], lessThan(1.5));
  });
  test('RGB series junctions and common anode KCL', () {
    final d = dev('rgb', [0, 1, 2, 3]);
    final e = CircuitEngine([
      d,
      dev('vdc', [0, -1], {'U': 5}),
      for (var k = 1; k <= 3; k++) dev('resistor', [k, -1], {'R': 200}),
    ], 5);
    final s = e.solveDc();
    expect(s.pins.first.reduce((a, b) => a + b).abs(), lessThan(1e-12));
    for (var j = 1; j <= 3; j++) {
      final i = -s.pins.first[j];
      expect(i, closeTo(s.v[j + 1] / 200, 1e-9));
      final i0 = const [9.3e-20, 1.3e-25, 2.1e-27][j - 1];
      expect(5 - 204 * i, closeTo(2 * .025852 * log(1 + i / i0), 1e-5));
    }
  });
  test('Laser threshold and photon energy', () {
    final p = PartLib.of('laser').defaults;
    expect(laserPower(p, .02), 0);
    expect(laserPower(p, .04), closeTo(.6 * 1239.841984 / 650 * .02, 1e-9));
  });
  test('Varactor differential charge and biased small signal', () {
    final d = dev('varicap', [0, -1]);
    for (final v in [.1, 1.0, 6.0, 28.0]) {
      d.p['Ur'] = v;
      final q = VaractorModel.charge;
      final c = (q(d.p, -v + 1e-5) - q(d.p, -v - 1e-5)) / 2e-5;
      expect(c, closeTo(47e-12 / sqrt(1 + v / .7), 1e-19));
      final ac = solveAc(
        [
          d,
          dev('vac', [0, -1]),
        ],
        2,
        1e6,
      );
      final z = ac.v[1] / ac.pins[0][0];
      expect(z.im, closeTo(-1 / (1e6 * c), .01));
    }
  });
}
