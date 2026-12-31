import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:physilab/circuit_solver/chips.dart';
import 'package:physilab/circuit_solver/devices.dart';
import 'package:physilab/circuit_solver/engine.dart';

Dev source(int node, double v) => Dev('S$node', const VSourceModel(dcWave), {'U': v})..n = [node, -1];
Dev load(int node, double r, [int ground = -1]) => Dev('R$node', const ResistorModel(), {'R': r})..n = [node, ground];

void balance(CircuitEngine e) {
  final s = e.snapshot();
  final kcl = List.filled(e.nodeCount, 0.0);
  var power = 0.0;
  for (final (i, d) in e.devs.indexed) {
    for (final (k, n) in d.n.indexed) {
      kcl[n + 1] += s.pins[i][k];
      power += s.v[n + 1] * s.pins[i][k];
    }
  }
  expect(kcl.map((x) => x.abs()).reduce(max), lessThan(1e-7));
  expect(power.abs(), lessThan(1e-6));
}

void main() {
  test('LM317 · divider, headroom and current limit', () {
    final d = Dev('VR', const Adjustable317(), {'limit': 1.5, 'drop': 2.5})..n = [0, 1, 2];
    final u = source(0, 12), r = load(1, 1000);
    final e = CircuitEngine([u, d, r, load(1, 240, 2), load(2, 720)], 4);
    expect(e.solveDc().v[2], closeTo(5 / (1 + .2 * (1 / 1000 + 1 / 960)), 1e-7));
    balance(e);
    u.p['U'] = 5;
    expect(e.solveDc().v[2], closeTo(2.5 / (1 + .05 * (1 / 1000 + 1 / 960)), 1e-7));
    balance(e);
    r.p['R'] = .1;
    expect(e.solveDc().v[2], closeTo(1.5 / (10 + 1 / 960), 1e-7));
    balance(e);
    r.p['R'] = 1000;
    u.p['U'] = 12;
    expect(e.solveDc().v[2], closeTo(5, .01));
    balance(e);
  });
  test('NE556 · independent channels, reset, hysteresis and discharge current', () {
    final d = Dev('IC', const DualTimer(), {})..n = [0, -1, 1, 1, 2, 3, 4, 5, 6, 6, 7, 8, 9, 10];
    final a = source(1, 1), b = source(6, 7), r = source(2, 9);
    final e = CircuitEngine([source(0, 9), a, b, r, source(7, 9), d, load(4, 1000), load(9, 1000), load(5, 1000, 0), load(10, 1000, 0)], 12);
    final s = e.solveDc();
    expect(s.v[4], closeTo(6, 1e-6));
    expect(s.v[5], closeTo(9000 / 1030, 1e-6));
    expect(s.v[11], closeTo(135 / 1015, 1e-6));
    expect(d.s, [1, 0, 1]);
    balance(e);
    a.p['U'] = b.p['U'] = 4;
    e.step(1e-6);
    expect(d.s, [1, 0, 1]);
    r.p['U'] = 0;
    b.p['U'] = 1;
    e.step(1e-6);
    expect(d.s, [0, 1, 1]);
    balance(e);
  });
  test('LM358 · followers and independent clipping', () {
    final d = Dev('IC', const PoweredAmplifier(audio: false), {})..n = [0, -1, 1, 2, 2, 3, 4, 4];
    final a = source(1, 2), b = source(3, 3);
    final e = CircuitEngine([source(0, 9), a, b, d, load(2, 1e4), load(4, 1e4)], 6);
    final s = e.solveDc();
    expect(s.v[3], closeTo(2, 3e-5));
    expect(s.v[5], closeTo(3, 4e-5));
    balance(e);
    b.p['U'] = 8;
    expect(e.solveDc().v[5], closeTo(7.5 / (1 + 50 * (1 / 1e4 + 1 / 2e6)), 1e-7));
    balance(e);
    b.p['U'] = 1;
    expect(e.solveDc().v[5], closeTo(1, 2e-5));
    balance(e);
  });
  for (final audio in [false, true]) {
    test('Dominant pole · ${audio ? 'LM386' : 'LM358'} independent half-power check', () {
      final d = Dev('IC', PoweredAmplifier(audio: audio), {'gain': 20})..n = audio ? [0, -1, 1, -1, 2] : [0, -1, 1, -1, 2, -1, -1, 3];
      final a = source(1, audio ? 0 : .00003);
      final e = CircuitEngine([source(0, 9), a, d, load(2, 10000), if (!audio) load(3, 10000)], audio ? 4 : 5);
      final mean = e.solveDc().v[3];
      final f = audio ? 300000 : 10;
      const n = 500;
      var sum = 0.0;
      for (var i = 1; i <= 5 * n; i++) {
        a.p['U'] = (audio ? 0 : .00003) + (audio ? .05 : .00001) * sin(2 * pi * i / n);
        e.step(1 / (f * n));
        if (i > 4 * n) sum += pow(e.snapshot().v[3] - mean, 2);
      }
      final gain = sqrt(2 * sum / n);
      expect(gain, closeTo(1 / sqrt2 * 10000 / (10000 + (audio ? 1 : 50)), .005));
      balance(e);
    });
  }
}
