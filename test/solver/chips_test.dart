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
    final d = Dev('VR', const Adjustable317(), {'limit': 1.5, 'drop': 2.5, 'Iadj': 0})..n = [0, 1, 2];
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
  test('LM317 · adjustment current adds Iadj·R2', () {
    final d = Dev('VR', const Adjustable317(), {'limit': 1.5, 'drop': 3, 'Iadj': 50e-6})..n = [0, 1, 2];
    final e = CircuitEngine([source(0, 12), d, load(1, 1000), load(1, 240, 2), load(2, 720)], 4);
    final s = e.solveDc();
    final reference = s.v[2] - s.v[3];
    // The solver ties every node to ground with 1 pS; at ADJ this is visible at 1e-9.
    expect(s.v[2], closeTo(reference * 4 + (50e-6 - 1e-12 * s.v[3]) * 720, 1e-9));
    expect(s.pins[1][2], closeTo(-50e-6, 1e-15));
    balance(e);
  });
  test('LM317 · random circuits agree with independent bisection for cold and warm starts', () {
    final rnd = Random(317);
    for (var trial = 0; trial < 400; trial++) {
      final drop = 1.5 + 1.5 * rnd.nextDouble(), limit = .1 + 1.4 * rnd.nextDouble(), adj = rnd.nextInt(2) * 50e-6;
      final r1 = 100 + 400 * rnd.nextDouble(), r2 = pow(10, 1 + 3 * rnd.nextDouble()).toDouble();
      final rl = pow(10, 5 * rnd.nextDouble() - .5).toDouble(), rs = rnd.nextInt(2) * rnd.nextDouble();
      // u: input, divider ADJ and output are found from the output voltage by bisection.
      double solve(double u) {
        // For a given output, node ADJ follows from its own monotone balance.
        double pass(double o) {
          double err(double i) {
            final vin = u - rs * i;
            var a = 0.0, b = max(vin, o) + 1;
            for (var k = 0; k < 56; k++) {
              final m = (a + b) / 2, ia = adj * min(1, max(0, vin - m));
              if ((o - m) / r1 + ia > m / r2) {
                a = m;
              } else {
                b = m;
              }
            }
            final ia = adj * min(1, max(0, vin - a));
            final main = min(limit, max(0, (min(a + 1.25, vin - drop) - o) / .05)).toDouble();
            return main + ia - i;
          }

          var a = 0.0, b = 2.0;
          for (var k = 0; k < 56; k++) {
            final m = (a + b) / 2;
            if (err(m) > 0) {
              a = m;
            } else {
              b = m;
            }
          }
          return a;
        }

        var a = 0.0, b = u + 1;
        for (var k = 0; k < 56; k++) {
          final m = (a + b) / 2, i = pass(m);
          final vin = u - rs * i;
          // Whole-network balance at OUT: everything entering the chip leaves through RL and R2.
          var x = 0.0, y = max(vin, m) + 1;
          for (var q = 0; q < 56; q++) {
            final n = (x + y) / 2, ia = adj * min(1, max(0, vin - n));
            if ((m - n) / r1 + ia > n / r2) {
              x = n;
            } else {
              y = n;
            }
          }
          if (i > m / rl + x / r2) {
            a = m;
          } else {
            b = m;
          }
        }
        return a;
      }

      final d = Dev('VR', const Adjustable317(), {'limit': limit, 'drop': drop, 'Iadj': adj});
      final u = source(0, 0);
      final warm = CircuitEngine([
        u,
        Dev('RS', const ResistorModel(), {'R': max(rs, 1e-9)})..n = [0, 1],
        d..n = [1, 2, 3],
        load(2, rl),
        load(2, r1, 3),
        load(3, r2),
      ], 5);
      for (final v in [12.0, 5.0, 12.0, 3.0, 40.0, 1.0]) {
        u.p['U'] = v;
        final s = warm.solveDc(), expected = trial < 60 ? solve(v) : null;
        if (expected != null) expect(s.v[3], closeTo(expected, 2e-6), reason: '$trial / $v');
        balance(warm);
        final chip = s.pins[2];
        expect(chip[0] * s.v[2] + chip[1] * s.v[3] + chip[2] * s.v[4], greaterThan(-1e-9));
        final hot = List.of(s.v);
        warm.reset();
        final cold = warm.solveDc();
        for (var k = 0; k < hot.length; k++) {
          expect(cold.v[k], closeTo(hot[k], 1e-6), reason: '$trial / $v / node $k');
        }
      }
    }
  });
  test('LM317 · open ADJ stays physical', () {
    final d = Dev('VR', const Adjustable317(), {'limit': 1.5, 'drop': 2.5, 'Iadj': 50e-6})..n = [0, 1, 2];
    final e = CircuitEngine([source(0, 12), d, load(1, 1000)], 4);
    final s = e.solveDc();
    expect(s.v[3], inInclusiveRange(0, 12.001));
    expect(s.v[2], closeTo(9.5, .001));
  });
  test('NE556 · external control voltage, open inputs and supply range', () {
    final u = source(0, 9), trigger = source(1, 1), control = source(3, 3);
    final d = Dev('IC', const DualTimer(), {})..n = [0, -1, 1, 2, 0, 3, 4, 5, 6, 7, 8, 9, 10, 11];
    final threshold = source(2, 0);
    final e = CircuitEngine([u, trigger, control, threshold, d, load(4, 1000), load(10, 1000)], 13);
    e.solveDc();
    expect(d.s[0], 1);
    trigger.p['U'] = 1.51;
    threshold.p['U'] = 2.99;
    e.step(1e-6);
    expect(d.s[0], 1);
    threshold.p['U'] = 3.01;
    e.step(1e-6);
    expect(d.s[0], 0);
    trigger.p['U'] = 1.49;
    e.step(1e-6);
    // Trigger has priority over threshold.
    expect(d.s[0], 1);
    balance(e);
    for (final (v, on) in [(4.6, 1.0), (4.3, 1.0), (4.1, 0.0), (4.4, 0.0), (4.6, 1.0), (16.0, 1.0), (16.1, 0.0)]) {
      u.p['U'] = v;
      e.step(1e-6);
      expect(d.s[2], on, reason: '$v V');
      balance(e);
    }
  });
  test('NE556 · two astable channels have independent RC timing', () {
    // 0 supply; channel k: 1+5k CV, OUT, DIS, timing node.
    final d = Dev('IC', const DualTimer(), {})..n = [0, -1, 4, 4, 0, 1, 2, 3, 8, 8, 0, 5, 6, 7];
    const ra = [10e3, 22e3], rb = [47e3, 10e3], cap = [10e-9, 33e-9];
    final parts = [source(0, 9), d];
    for (var k = 0; k < 2; k++) {
      final o = 4 * k;
      parts
        ..add(load(0, ra[k], 3 + o))
        ..add(load(3 + o, rb[k], 4 + o))
        ..add(Dev('C$k', const CapacitorModel(), {'C': cap[k]})..n = [4 + o, -1])
        ..add(load(2 + o, 1e4));
    }
    final e = CircuitEngine(parts, 10);
    const h = 2e-7;
    final edges = [<double>[], <double>[]];
    final previous = [0.0, 0.0];
    for (var i = 0; i < 20000; i++) {
      e.step(h);
      for (var k = 0; k < 2; k++) {
        if (d.s[k] != previous[k]) edges[k].add(e.ctx.t);
        previous[k] = d.s[k];
      }
      if (i % 500 == 0) balance(e);
    }
    for (var k = 0; k < 2; k++) {
      final t = edges[k];
      expect(t.length, greaterThan(5));
      // Edge 0: switch on. Edge 1: first discharge. The resistor of the discharge
      // transistor (15 Ω) lifts the final value; the pull conductances are negligible.
      final low = t[2] - t[1], high = t[3] - t[2];
      expect(high, closeTo(log(2) * (ra[k] + rb[k]) * cap[k], .004 * high), reason: 'high $k');
      expect(low, closeTo(log(2) * rb[k] * cap[k], .008 * low), reason: 'low $k');
    }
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
    expect(e.solveDc().v[5], closeTo(7.5 / (1 + 50 / 1e4), 1e-6));
    balance(e);
    b.p['U'] = 1;
    expect(e.solveDc().v[5], closeTo(1, 2e-5));
    balance(e);
  });
  test('LM358 · source and sink limits, supply return, undervoltage', () {
    final d = Dev('IC', const PoweredAmplifier(audio: false), {})..n = [0, -1, 1, 2, 2, 3, 4, 4];
    final u = source(0, 9), a = source(1, 5), b = source(3, 2), pull = load(4, 100, 0);
    final e = CircuitEngine([u, a, b, d, load(2, 100), pull], 6);
    final s = e.solveDc();
    // 30 mA and 20 mA in 100 Ω, plus the bias current of the inverting input tied to the output.
    expect(s.v[3], closeTo(3 + 2.2e-9 * 6 * 100, 1e-8));
    expect(s.v[5], closeTo(9 - 2 + 2.2e-9 * 2 * 100, 1e-8));
    expect(s.pins[3][0], closeTo(.03 + 9 / 12000, 1e-6));
    expect(s.pins[3][1], closeTo(-.02 - 9 / 12000, 1e-6));
    balance(e);
    u.p['U'] = 2.5;
    final off = e.solveDc();
    expect(off.v[3].abs(), lessThan(1e-6));
    expect(off.v[5], closeTo(2.5, 1e-6));
    balance(e);
  });
  test('LM358 · slew rate limits a step, the small-signal pole does not', () {
    final d = Dev('IC', const PoweredAmplifier(audio: false), {})..n = [0, -1, 1, 2, 2, -1, 3, 3];
    final a = source(1, 1);
    final e = CircuitEngine([source(0, 12), a, d, load(2, 1e4), load(3, 1e4)], 5);
    e.solveDc();
    a.p['U'] = 7;
    for (var i = 1; i <= 100; i++) {
      e.step(1e-7);
      // 0.3 V/µs for 10 µs → 3 V of the 6 V step.
      expect(e.snapshot().v[3], closeTo((1 + .3 * .1 * i) / 1.005, .02));
      balance(e);
    }
    for (var i = 0; i < 300; i++) {
      e.step(1e-7);
    }
    expect(e.snapshot().v[3], closeTo(7, .001));
  });
  test('LM358 · Schmitt trigger flips at the calculated thresholds', () {
    // Non-inverting input: node 2 = divider of output (R2) and reference 4 V (R1).
    final d = Dev('IC', const PoweredAmplifier(audio: false), {})..n = [0, -1, 2, 1, 3, -1, 4, 4];
    final a = source(1, 0);
    final e = CircuitEngine([source(0, 9), a, source(5, 4), d, load(5, 1e4, 2), load(3, 3e4, 2), load(4, 1e4)], 7);
    e.solveDc();
    double? up, down;
    var high = true;
    const n = 40000;
    for (var i = 1; i <= n; i++) {
      final v = 8 * (i <= n / 2 ? 2 * i / n : 2 - 2 * i / n);
      a.p['U'] = v;
      e.step(1e-5);
      final now = e.snapshot().v[4] > 4;
      if (high && !now) up = v;
      if (!high && now) down = v;
      high = now;
    }
    // Loaded output: E behind 50 Ω in series with 30k + 10k towards 4 V.
    final hi = 4 + (7.5 - 4) * 10000 / 40050, lo = 4 + (.005 - 4) * 10000 / 40050;
    expect(up, closeTo(hi, .02));
    expect(down, closeTo(lo, .02));
  });
  test('LM386 · bias, gain with and without the 1–8 capacitor, quiescent current', () {
    // 0 VS, 1 input, 2 OUT, 3 GAIN1, 4 GAIN8, 5 BYPASS, 6 capacitor/resistor midpoint.
    for (final (r, expected) in [(double.infinity, 20.0), (1200.0, 30000 / (150 + 1 / (1 / 1350 + 1 / 1200))), (1e-3, 200.0)]) {
      final d = Dev('IC', const PoweredAmplifier(audio: true), {})..n = [0, -1, 1, -1, 2, 3, 4, 5];
      final a = source(1, 0);
      final e = CircuitEngine([source(0, 6), a, d, load(2, 1e6), if (r.isFinite) load(3, r, 4)], 7);
      final rest = e.solveDc();
      expect(rest.v[3], closeTo(3, 1e-4));
      expect(-rest.pins[0][0], closeTo(.004, .0002));
      balance(e);
      a.p['U'] = .005;
      expect((e.solveDc().v[3] - rest.v[3]) / .005, closeTo(expected, expected * 1e-3));
      balance(e);
    }
  });
  test('LM386 · output power near the documented 325 mW at 6 V and 700 mW at 9 V', () {
    for (final (v, watts) in [(6.0, .325), (9.0, .7)]) {
      final d = Dev('IC', const PoweredAmplifier(audio: true), {})..n = [0, -1, 1, -1, 2, 3, 4, 5];
      final a = source(1, 1);
      final e = CircuitEngine([source(0, v), a, d, load(2, 8, 6), source(6, v / 2)], 8);
      final swing = e.solveDc().v[3] - v / 2;
      // Unclipped sine at the edge of clipping; the document allows 10 % THD.
      expect(swing * swing / 16, closeTo(watts, .16 * watts));
      balance(e);
    }
  });
  test('LM386 · bypass capacitor rejects supply ripple', () {
    double ripple(bool bypass) {
      final d = Dev('IC', const PoweredAmplifier(audio: true), {})..n = [0, -1, 1, -1, 2, 3, 4, 5];
      final u = source(0, 9);
      final e = CircuitEngine([
        u,
        source(1, 0),
        d,
        load(2, 1000),
        if (bypass) Dev('CB', const CapacitorModel(), {'C': 10e-6})..n = [5, -1],
      ], 7);
      e.solveDc();
      var lo = 99.0, hi = 0.0;
      const n = 400;
      for (var i = 1; i <= 4 * n; i++) {
        u.p['U'] = 9 + .1 * sin(2 * pi * i / n);
        e.step(1e-3 / n);
        if (i > 3 * n) {
          lo = min(lo, e.snapshot().v[3]);
          hi = max(hi, e.snapshot().v[3]);
        }
      }
      return (hi - lo) / .2;
    }

    expect(ripple(false), closeTo(.5 / 1.001, .001));
    // 7.5 kΩ with 10 µF at 1 kHz.
    expect(ripple(true), closeTo(.5 / sqrt(1 + pow(2 * pi * 1000 * 7500 * 10e-6, 2)), 1e-4));
  });
  for (final audio in [false, true]) {
    test('Dominant pole · ${audio ? 'LM386' : 'LM358'} independent half-power check', () {
      final d = Dev('IC', PoweredAmplifier(audio: audio), {})..n = audio ? [0, -1, 1, -1, 2, 3, 4, 5] : [0, -1, 1, -1, 2, -1, -1, 3];
      final a = source(1, audio ? 0 : .00003);
      final e = CircuitEngine([source(0, 9), a, d, load(2, 10000), if (!audio) load(3, 10000)], audio ? 7 : 5);
      final mean = e.solveDc().v[3];
      // LM358: 0.7 MHz / 100 V/mV. LM386: documented 300 kHz bandwidth.
      final f = audio ? 300000 : 7;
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
