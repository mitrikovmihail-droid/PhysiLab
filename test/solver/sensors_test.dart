import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:physilab/circuit_solver/engine.dart';
import 'package:physilab/circuit_solver/sensor_devices.dart';
import 'package:physilab/electronics/parts.dart';

Dev item(String key, List<int> n) {
  final t = PartLib.of(key);
  return Dev(key, t.model, t.defaults)..n = n;
}

void main() {
  final expected = {
    'temperature': .15,
    'humidity': .5,
    'pressure': .5,
    'hall': .62,
    'ultrasonic': 80 / 343.42,
    'optical': .5,
    'light': log(101) / log(10001),
    'infrared': .5 + .19 * (pow(313.15 / 300, 4) - pow(293.15 / 300, 4)),
    'accelerometer': .6,
    'gyroscope': .625,
    'motion': .86,
    'touch': 1.0,
  };
  for (final kind in SensorKind.values) {
    test('Loaded ${kind.name} and power removal', () {
      final d = item(kind.name, [0, -1, 1]), source = item('vdc', [0, -1])..p['U'] = 5;
      final e = CircuitEngine([
        d,
        source,
        item('resistor', [1, -1])..p['R'] = 1000,
      ], 3);
      e.step(.25);
      final s = e.snapshot();
      expect(s.v[2], closeTo(expected[kind.name]! * 2.5, 1e-7));
      expect(s.pins[0][2] + s.pins[2][0], closeTo(0, 1e-9));
      expect(s.pins[0][0] + s.pins[1][0], closeTo(0, 1e-9));
      source.p['U'] = 0;
      e.step(.1);
      expect(e.snapshot().v[2], closeTo(0, 1e-10));
    });
  }
  test('Reed pickup, retention, release and reverse field', () {
    final d = item('reed', [1, -1]),
        e = CircuitEngine([
          d,
          item('vdc', [0, -1]),
          item('resistor', [0, 1]),
        ], 3);
    for (final (x, z) in [(0.0, 0), (.011, 1), (.007, 1), (.005, 0), (-.012, 1)]) {
      d.p['x'] = x;
      e.step(.01);
      expect(d.s[0], z);
      expect(e.snapshot().pins[0][0].abs() > .001, z == 1);
    }
  });
}
