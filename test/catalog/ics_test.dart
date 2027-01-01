import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:physilab/catalog/entry.dart';
import 'package:physilab/catalog/registry.dart';
import 'package:physilab/electronics/circuit_sim.dart';
import 'package:physilab/electronics/parts.dart';
import 'package:physilab/electronics/schematic.dart';
import 'package:physilab/features/demo/session.dart';
import 'package:physilab/laboratory/lab_model.dart';

CircuitSession open(String id, int k) {
  final e = Registry.byId(id)!;
  return CircuitSession(e, e.demos[k] as CircuitDemo);
}

/// Размах на напрежението между два извода в последната четвърт.
double swing(CircuitSession s, String part, int a, int b) {
  final i = s.sch.parts.indexWhere((p) => p.id == part), run = s.rt.run!;
  final u = [
    for (final q in run.skip(run.length * 3 ~/ 4))
      () {
        final x = s.rt.sim.state(i, q);
        return x.v[a] - x.v[b];
      }(),
  ];
  u.sort();
  return u.last - u.first;
}

void main() {
  test('SN74121 timing domain preserves old input and rejects extrapolation', () {
    final entry = Registry.byId('ics.74121')!;
    final demo = entry.demos.single as SceneDemo;
    final session = SceneSession(entry, demo);
    addTearDown(session.dispose);
    for (final r in [2000.0, 20000.0, 40000.0]) {
      final v = demo.compute({'R': r, 'C': 1e-7, 'T': .003});
      expect(v['t_w'], closeTo(log(2) * r * 1e-7, 1e-12));
      expect(v.unavailable, isEmpty);
    }
    session.importParams({'R': 100000});
    expect(session.exportParams()['R'], 100000);
    expect(session.vals['t_w'].isNaN, isTrue);
    expect(session.vals['t_o'].isNaN, isTrue);
    expect(session.limitNotes, isNotEmpty);
    session.importParams({'R': 40000});
    expect(session.vals['t_w'], closeTo(log(2) * 40000 * 1e-7, 1e-12));
    expect(session.limitNotes, isEmpty);
  });

  test('LM317 · урокът дава 5 V и диагноза при малък запас', () {
    final s = open('an.lm317', 0);
    final x = s.rt.sim.stateOf('RL', s.rt.snapshotAt(0));
    // (1,25 − 50 mΩ·I)·4 + 50 µA·720 Ω.
    expect(x.u, closeTo((1.25 - .05 * (x.u / 50 + 1.25 / 240)) * 4 + .036, 2e-4));
    expect(partMode(s.rt.sim.stateOf('VR', s.rt.snapshotAt(0)))!.bg, 'стабилизация');
    s.dispose();
  });
  test('LM317 · пулсиращият вход се мери спрямо масата и изходът губи стабилизация само в минимумите', () {
    final s = open('an.lm317', 1);
    expect(swing(s, 'VR', 0, 1) + 3, greaterThan(6));
    expect(swing(s, 'RL', 0, 1), inInclusiveRange(.5, .8));
    s.dispose();
  });
  test('LM358 · усилвател, повторител и ограничение на скоростта', () {
    final a = open('an.lm358', 0);
    final u = swing(a, 'U2', 0, 1);
    expect(swing(a, 'RA', 0, 1) / u, closeTo(3, .01));
    expect(swing(a, 'RB', 0, 1) / u, closeTo(1, .005));
    a.dispose();
    final b = open('an.lm358', 1);
    // Независимо интегриране на dE/dt = clamp(2π·0,7 MHz·(u₊ − u/3), ±0,3 V/µs),
    // u = E/(1 + 50/7500): 50 Ω изход и товар 10 kΩ ∥ 30 kΩ.
    const k = 1 + 50 / 7500;
    var y = 3.6, lo = 99.0, hi = 0.0;
    const n = 200000, h = 100e-6 / n;
    for (var i = 0; i < n; i++) {
      final x = 1.2 + .6 * sqrt2 * sin(2 * pi * 40000 * i * h);
      y += h * (2 * pi * 7e5 * (x - y / k / 3)).clamp(-3e5, 3e5);
      if (i > n * 3 ~/ 4) {
        lo = min(lo, y / k);
        hi = max(hi, y / k);
      }
    }
    expect(hi - lo, inInclusiveRange(3.5, 3.75));
    final coarse = (swing(b, 'RA', 0, 1) - (hi - lo)).abs();
    b.dispose();
    // Първи порядък: при четири пъти по-ситна стъпка грешката пада около четири пъти.
    final e = Registry.byId('an.lm358')!, d = e.demos[1] as CircuitDemo;
    final q = CircuitSession(
      e,
      CircuitDemo(d.title, d.build, mode: d.mode, tran: (_) => const TranSetup(100e-6, steps: 12000, fromDc: true), steps: d.steps, probes: d.probes),
    );
    final fine = (swing(q, 'RA', 0, 1) - (hi - lo)).abs();
    q.dispose();
    expect(coarse, lessThan(.02));
    expect(fine, lessThan(.35 * coarse));
  });
  test('LM386 · усилване 20 и близо 200 през C1 и 8 Ω', () {
    for (final (k, g) in [(0, 20.0), (1, 200.0)]) {
      final s = open('an.lm386', k);
      // 8 Ω след 1 Ω и XC1 = 0,723 Ω.
      expect(swing(s, 'RL', 0, 1) / swing(s, 'U1', 0, 1), closeTo(g * .885, g * .02));
      s.dispose();
    }
  });
  test('NE556 · канал 2 работи само докато Q1 е високо', () {
    final s = open('an.ne556', 0);
    final i = s.sch.parts.indexWhere((p) => p.id == 'IC');
    var on = 0, last = 0.0, late = 0;
    for (final q in s.rt.run!) {
      final x = s.rt.sim.state(i, q);
      // Каскадата реагира с една стъпка закъснение (под 0,2 ms), както при реален чип – със собственото му забавяне.
      late = x.s[1] == 1 && x.v[6] < .7 ? late + 1 : 0;
      expect(late, lessThan(2));
      if (x.s[1] == 1 && last == 0) on++;
      last = x.s[1];
    }
    expect(on, greaterThan(8));
    s.dispose();
  });
  group('Интегрални схеми в лабораторията', () {
    for (final id in ['an.lm317', 'an.lm358', 'an.lm386', 'an.ne556']) {
      test('$id · отваряне, завъртане, запис и възстановяване', () {
        final e = Registry.byId(id)!, d = e.demos.first as CircuitDemo;
        final json = d.build().toJson();
        final again = Schematic.fromJson(json);
        expect(again.toJson(), json);
        final m = LabModel(initial: again);
        expect(m.issues.where((i) => i.level == IssueLevel.error), isEmpty);
        expect(m.issues.where((i) => i.text.bg.startsWith('Несвързани')), isEmpty, reason: id);
        m.power(true);
        expect(m.fault, isNull);
        final chip = m.sch.parts.firstWhere((p) => p.type == e.part);
        for (var r = 0; r < 4; r++) {
          m
            ..select(chip.id)
            ..rotate();
          expect(m.fault, isNull, reason: '$id завъртане $r');
          for (var k = 0; k < 5; k++) {
            m.advance(.016);
          }
          expect(m.fault, isNull, reason: '$id завъртане $r');
        }
        m.dispose();
      });
    }
  });
}
