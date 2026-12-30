import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:physilab/catalog/waves.dart';
import 'package:physilab/core/numerics.dart';
import 'package:physilab/core/step.dart';
import 'package:physilab/core/tx.dart';
import 'package:physilab/electronics/schematic.dart';
import 'package:physilab/laboratory/lab_model.dart';

void main() {
  for (final b in [0.0, .3, 2 * sqrt(2.5), 2 * sqrt(2.5) + 1e-12, 20.0]) {
    test('Damped motion b=$b', () {
      final w = sqrt(10);
      (double, double) f(double t) => dampedMotion(.05, w, b, t);
      expect(f(0), (.05, 0.0));
      final y = OdeRunner((t, y) => [y[1], -2 * b * y[1] - 10 * y[0]], [.05, 0], .0001);
      for (final t in [.1, 1.0, 2.0]) {
        final (x, v) = f(t);
        final expected = y.at(t);
        expect(x, closeTo(expected[0], 1e-9));
        expect(v, closeTo(expected[1], 1e-9));
        const h = 1e-5;
        expect((f(t + h).$2 - f(t - h).$2) / (2 * h) + 2 * b * v + 10 * x, closeTo(0, 1e-7));
      }
      expect(f(10000).$1.isFinite, isTrue);
    });
  }
  test('ADC invalid reference', () {
    for (final u in [0.0, -1.0, double.nan]) {
      expect(() => adcCode(1, u, 4), throwsArgumentError);
    }
  });
  test('Indeterminate values are not proof of equality', () {
    double check(double x, double y) => CalcStep(const Tx('тест', 'test'), formula: 'x = y', vars: {'x': x, 'y': y}).mismatch!;
    expect(check(double.infinity, double.negativeInfinity), double.infinity);
    expect(check(double.nan, double.nan), double.infinity);
    expect(check(double.negativeInfinity, double.negativeInfinity), 0);
  });
  for (final type in ['solar', 'resistor', 'capacitor']) {
    test('Shorted $type', () {
      final m = LabModel(), p = m.addPart(type, const GP(0, 0));
      addTearDown(m.dispose);
      if (type == 'solar') m.setParam(p.id, 'G', 0);
      if (type == 'capacitor') m.setParam(p.id, 'U0', 5);
      m
        ..connect(p.pin(0), p.pin(1))
        ..power(true);
      if (type == 'capacitor') {
        expect(m.fault, isNotNull);
        expect(m.snap, isNull);
      } else {
        expect(m.snap!.pins.first.first, closeTo(0, 1e-10));
        expect(m.liveIssues().first.text.en, contains('short-circuit current'));
      }
    });
  }
}
