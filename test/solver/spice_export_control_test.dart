import 'package:flutter_test/flutter_test.dart';
import 'package:physilab/circuit_solver/devices.dart';
import 'package:physilab/circuit_solver/engine.dart';
import 'package:physilab/circuit_solver/semiconductors.dart';

import '../../tool/spice/export.dart' show card, periodicControl, timedControl, prescribedEdges, ngspice44ThermalVoltage, ngspice44EmissionScale;

/// Independent interpretation of the finite analog *control* ramp. Compare
/// state immediately before/after its 0.5 threshold with the actual source.
double controlAt(String ctl, double t) {
  if (ctl.startsWith('DC ')) return double.parse(ctl.substring(3));
  final v = ctl.substring(ctl.indexOf('(') + 1, ctl.length - 1).split(' ').map(double.parse).toList();
  if (ctl.startsWith('PULSE')) {
    final [a, b, td, tr, tf, pw, per] = v;
    if (t < td) return a;
    final x = (t - td) % per;
    if (x < tr) return a + (b - a) * x / tr;
    if (x < tr + pw) return b;
    if (x < tr + pw + tf) return b + (a - b) * (x - tr - pw) / tf;
    return a;
  }
  if (t <= v.first) return v[1];
  for (var i = 2; i < v.length; i += 2) {
    if (t <= v[i]) return v[i - 1] + (v[i + 1] - v[i - 1]) * (t - v[i - 2]) / (v[i] - v[i - 2]);
  }
  return v.last;
}

void main() {
  test('periodic PWM state at start, centred edges, both polarities and endpoints', () {
    for (final f in [100.0, 100000.0]) {
      final period = 1 / f;
      const bias = 1e-9;
      for (final d in [0.0, .02, .4, .98, 1.0]) {
        for (final inv in [false, true]) {
          final p = {'f': f, 'D': d, 'inv': inv ? 1.0 : 0.0};
          final (initial, ctl) = periodicControl(f, d, 0, inverted: inv);
          expect(initial, pwmClosed(p, 0));
          final times = [
            0.0,
            for (var i = 0; i <= 5; i++) (i + .01) * period,
            if (d > 0 && d < 1)
              for (var n = 0; n <= 5; n++)
                for (final edge in [(n - bias) * period, (n + d - bias) * period])
                  for (final delta in [-period * 1e-8, period * 1e-8])
                    if (edge + delta >= 0) edge + delta,
          ];
          for (final t in times) {
            expect(controlAt(ctl, t) > .5, pwmClosed(p, t), reason: '$p at $t; $ctl');
          }
        }
      }
    }
  });
  test('pulse delay, initial high and duty endpoints', () {
    for (final f in [100.0, 100000.0]) {
      final period = 1 / f;
      for (final delay in [0.0, period / 3, 2 * period]) {
        for (final d in [0.0, .4, 1.0]) {
          final p = {'f': f, 'D': d, 'td': delay, 'U': 1.0, 'Ulow': 0.0};
          final (initial, ctl) = periodicControl(f, d, delay);
          expect(initial, pulseWave(p, 0) > .5);
          final times = [
            0.0,
            for (var n = 0; n <= 5; n++) (n + .1) * period,
            for (var n = 0; n <= 4; n++)
              for (final edge in [delay + (n - 1e-9) * period, delay + (n + d - 1e-9) * period])
                for (final delta in [-period * 1e-8, period * 1e-8])
                  if (edge + delta >= 0) edge + delta,
          ];
          for (final t in times) {
            expect(controlAt(ctl, t) > .5, pulseWave(p, t) > .5, reason: '$p at $t; $ctl');
          }
        }
      }
    }
  });
  test('timed switch starts with actual state and centres both edges', () {
    for (final on in [0.0, 1.0]) {
      for (final start in [0.0, .003]) {
        for (final width in [0.0, .001]) {
          final p = {'on': on, 't0': start, 'tw': width};
          final (initial, ctl) = timedControl(p);
          expect(initial, timedClosed(p, 0));
          final times = [
            0.0,
            .001,
            .005,
            for (final edge in [start - 1e-12, if (width > 0) start + width - 1e-12])
              for (final delta in [-1e-13, 1e-13])
                if (edge + delta >= 0) edge + delta,
          ];
          for (final t in times) {
            expect(controlAt(ctl, t) > .5, timedClosed(p, t), reason: '$p at $t; $ctl');
          }
        }
      }
    }
  });
  test('strict reference event metadata includes actual threshold crossings', () {
    final pwm = Dev('S', const SwitchModel(pwmClosed), {'f': 1e5, 'D': .4, 'Ron': .01})..n = [0, -1];
    final edges = prescribedEdges([pwm], 2e-5);
    expect(edges.length, 4);
    expect(edges[0], closeTo((.4 - 1e-9) / 1e5, 1e-18));
    expect(edges[1], closeTo((1 - 1e-9) / 1e5, 1e-18));
    expect(edges[3], closeTo((2 - 1e-9) / 1e5, 1e-18));
    pwm.p['D'] = 1;
    expect(prescribedEdges([pwm], 2e-5), isEmpty);
  });
  test('shifted native reverse breakdown keeps the exact physical knee and zero CJO', () {
    final diode = Dev('D', const DiodeModel(), {'Is': 1e-9, 'n': 1.5, 'Rs': .1, 'Uz': 15.0})..n = [-1, 1];
    final net = card(diode, 'tvs', 'x1')!;
    expect(net, contains('Vx1b n2 x1b 15.0'));
    expect(net, contains('Dx1b x1b x1j x1bm'));
    expect(net, contains('IS=0.005 N=${2 * ngspice44EmissionScale} RS=0 CJO=0'));
    expect(net, contains('Ix1b n2 x1j DC 0.005'));
    expect(net, contains('Bx1bc x1b x1j I=ternary_fcn'));
    expect(net, contains(')-1e-13*(v(x1b)-v(x1j))'));
  });
  test('exact native switch and SI diode normalization', () {
    final pwm = Dev('S', const SwitchModel(pwmClosed), {'f': 1e5, 'D': .4, 'Ron': .01})..n = [0, -1];
    final sw = card(pwm, 'pwm', 's')!;
    expect(sw, contains('Ss n1 0 sc 0 sm ON'));
    expect(sw, contains('ROFF=1e309'));
    expect(sw, contains('RON=0.01'));
    expect(sw, contains('PULSE(1 0'));
    pwm.p['inv'] = 1;
    expect(card(pwm, 'pwm', 's'), contains(' sm OFF'));
    expect(card(pwm, 'pwm', 's'), contains('PULSE(0 1'));
    final diode = Dev('D', const DiodeModel(), {'Is': 2.52e-9, 'n': 1.752, 'Rs': .568})..n = [0, -1];
    final net = card(diode, 'diode', 'd')!;
    final n = double.parse(RegExp(r' N=([^ ]+)').firstMatch(net)!.group(1)!);
    expect(n, closeTo(1.752 * ngspice44EmissionScale, 1e-15));
    expect(n * ngspice44ThermalVoltage, closeTo(1.752 * thermalVoltage, 1e-16));
    expect(net, contains('IS=2.52e-9'));
    expect(net, contains('CJO=0'));
  });
}
