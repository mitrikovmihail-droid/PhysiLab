import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:physilab/circuit_solver/devices.dart';
import 'package:physilab/circuit_solver/engine.dart';

const _w = 2 * math.pi * 50;
Dev _r(String id, int a, int b, double r) => Dev(id, const ResistorModel(), {'R': r})..n = [a, b];
Dev _u() => Dev('U', const VSourceModel(sineWave, acAmp: sineAmp), {'U': 1, 'f': 50, 'φ': 90})..n = [0, -1];
Dev _c(int a, int b) => Dev('C', const CapacitorModel(), {'C': 1e-12})..n = [a, b];

void main() {
  test('F11: referenced high-impedance AC resistor does not see a fictitious load', () {
    final a = solveAc([_u(), _r('R', 0, 1, 1e12)], 3, _w);
    expect(a.nodeLeak, 0);
    expect(a.at(0).nodeLeak, 0);
    expect(a.v[2].re, closeTo(math.sqrt2, 1e-12));
    expect(a.v[2].im, closeTo(0, 1e-12));
    expect(a.pins[1][0].abs, closeTo(0, 1e-22));
    expect(a.pins[0][0].abs, closeTo(0, 1e-22));

    final b = solveAc([_u(), _r('R1', 0, 1, 1e12), _r('R2', 1, -1, 1e12)], 3, _w);
    expect(b.nodeLeak, 0);
    expect(b.v[2].re, closeTo(math.sqrt2 / 2, 1e-12));
    expect(b.v[2].im, closeTo(0, 1e-12));
    expect(b.pins[1][0].re, closeTo(math.sqrt2 / 2e12, 1e-21));
    expect(b.pins[2][0].re, closeTo(math.sqrt2 / 2e12, 1e-21));
    expect((b.pins[1][1] + b.pins[2][0]).abs, lessThan(1e-21));
  });

  test('F11: ordinary, floating and reactive AC networks retain stabilization', () {
    final ordinary = solveAc([_u(), _r('R', 0, 1, 1000)], 3, _w);
    expect(ordinary.nodeLeak, 1e-12);
    expect(ordinary.at(0).nodeLeak, 1e-12);
    expect(ordinary.v[2].re, closeTo(math.sqrt2 / (1 + 1e-9), 1e-12));

    final floating = solveAc([_u(), _r('R', 1, 2, 1e12)], 4, _w);
    expect(floating.nodeLeak, 1e-12);

    final reactive = solveAc([_u(), _r('R', 0, 1, 1e12), _c(1, -1)], 3, _w);
    expect(reactive.nodeLeak, 1e-12);
  });
}
