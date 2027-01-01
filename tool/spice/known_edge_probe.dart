import 'dart:convert';
import 'dart:io';

import 'package:physilab/circuit_solver/devices.dart';
import 'package:physilab/circuit_solver/timed_steps.dart';
import 'package:physilab/circuit_solver/engine.dart';
import 'package:physilab/circuit_solver/semiconductors.dart';

Dev d(String id, DeviceModel m, List<int> n, Map<String, double> p) => Dev(id, m, p)..n = n;
Dev r(String id, int p, int n, double val) => d(id, ResistorModel(), [p, n], {'R': val});
Dev c(String id, int p, int n, double val) => d(id, CapacitorModel(), [p, n], {'C': val});
Dev l(String id, int p, int n, double val, double rs) => d(id, InductorModel(), [p, n], {'L': val, 'r': rs});
Dev dc(String id, int p, int n, double u) => d(id, VSourceModel(dcWave), [p, n], {'U': u});
Dev ac(String id, int p, int n, double u, double f) => d(id, VSourceModel(sineWave, acAmp: sineAmp), [p, n], {'U': u, 'f': f});
Dev pwm(String id, int p, int n, double f, double duty) => d(id, SwitchModel(pwmClosed), [p, n], {'f': f, 'D': duty, 'Ron': .01});
Dev pulse(String id, int p, int n, double f, double duty, double u) => d(id, VSourceModel(pulseWave), [p, n], {'f': f, 'D': duty, 'U': u});
Dev schottky(String id, int p, int n) => d(id, DiodeModel(), [p, n], {'Is': 1e-6, 'n': 1.05, 'Rs': .05});
Dev bjt(String id, int c, int b, int e, double beta, double pol) => d(id, BjtModel(pol), [c, b, e], {'Is': 1e-14, 'β': beta});
Dev ts(String id, int p, int n, double t0, double tw) => d(id, SwitchModel(timedClosed), [p, n], {'t0': t0, 'tw': tw, 'on': 0});
typedef Build = CircuitEngine Function();
void main() {
  final cases = <String, (double, int, Build)>{
    'an.amreceiver_0': (
      .0015,
      9000,
      () => CircuitEngine([
        ac('U1', 0, -1, 2, 1e5),
        ac('U2', 1, 0, .5, 98000),
        ac('U3', 2, 1, .5, 102000),
        r('R1', 2, 3, 1000),
        l('L1', 3, -1, 1e-4, .001),
        c('C1', 3, -1, 2.533e-8),
        schottky('D1', 3, 4),
        c('C2', 4, -1, 2.2e-9),
        r('R2', 4, -1, 22000),
      ], 6),
    ),
    'pw.boost_0': (
      .003,
      9000,
      () => CircuitEngine([
        dc('U', 0, -1, 5),
        l('L1', 0, 1, 1e-4, .02),
        pwm('S1', 1, -1, 50000, .58),
        schottky('D1', 1, 2),
        c('C1', 2, -1, 47e-6),
        r('R1', 2, -1, 30),
      ], 4),
    ),
    'pw.chargepump_1': (
      .008,
      6000,
      () => CircuitEngine([
        pulse('U1', 0, -1, 10000, .5, 5),
        c('C1', 0, 1, 1e-6),
        schottky('D1', 1, -1),
        schottky('D2', 2, 1),
        c('C2', 2, -1, 1e-5),
        r('RL', 2, -1, 5000),
      ], 4),
    ),
    'pw.sepic_0': (
      .0022,
      9000,
      () => CircuitEngine([
        dc('U', 0, -1, 9),
        l('L1', 0, 1, 1e-4, .02),
        pwm('S1', 1, -1, 1e5, .4),
        c('C1', 1, 2, 1e-5),
        l('L2', 2, -1, 1e-4, .02),
        schottky('D1', 2, 3),
        c('C2', 3, -1, 2.2e-5),
        r('RL', 3, -1, 10),
      ], 5),
    ),
    'sd.scs_0': (
      .008,
      3000,
      () => CircuitEngine([
        dc('U', 0, -1, 12),
        r('R1', 0, 1, 1000),
        bjt('VT1', 2, 3, 1, 50, -1),
        bjt('VT2', 3, 2, -1, 100, 1),
        r('R3', 2, -1, 10000),
        ts('S1', 0, 4, .001, .0005),
        r('R2', 4, 2, 22000),
        ts('S2', 2, -1, .005, .0005),
        c('C1', 2, -1, 1e-9),
        c('C2', 0, 3, 1e-9),
      ], 6),
    ),
  };
  for (final entry in cases.entries) {
    final (stop, base, build) = entry.value;
    for (final m in [1, 2, 4, 8]) {
      final e = build(), h = stop / (base * m);
      e.ctx.t = 0;
      try {
        e.start(h * 1e-6);
        e.ctx.first = true;
        final schedule = TimedSteps(e, stop, alignKnownEdges: entry.key != 'an.amreceiver_0');
        final qtimes = [for (var j = 1; j <= 12; j++) (j - .4142) / 12 * stop];
        final vals = <List<double>>[];
        var tick = 1;
        for (final t in qtimes) {
          while (tick <= base * m && tick * h <= t) {
            schedule.advanceTo(tick++ * h);
          }
          schedule.advanceTo(t);
          vals.add(e.snapshot().v.skip(1).toList());
        }
        stdout.writeln(jsonEncode({'id': entry.key, 'm': m, 'v': vals}));
      } catch (err) {
        stdout.writeln(jsonEncode({'id': entry.key, 'm': m, 'error': err.toString()}));
      }
    }
  }
}
