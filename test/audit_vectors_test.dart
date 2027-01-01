import 'dart:math' as math;
import 'dart:ui' show Canvas, PictureRecorder;

import 'package:flutter_test/flutter_test.dart';
import 'package:physilab/calculator/spec.dart';
import 'package:physilab/catalog/entry.dart';
import 'package:physilab/catalog/registry.dart';
import 'package:physilab/circuit_solver/engine.dart' show CircuitFault;
import 'package:physilab/features/demo/session.dart';
import 'package:physilab/visualizations/pen.dart' show RenderQuality;

void main() {
  test('F07: saturated inverses give intervals, not arbitrary samples', () {
    final plc = FormulaSpec.byId['mc.plc/p']!;
    expect(plc.solve('t_p', {'p': 1, 'T_s': .01}).message, contains('t_p ≥ T_s'));
    expect(plc.solve('T_s', {'p': 1, 't_p': .025}).message, contains('0 < T_s ≤ t_p'));
    final field = FormulaSpec.byId['em.vecpot/k']!;
    expect(field.solve('r', {'k': .02, 'R': .02}).message, contains('r ≥ R'));
    expect(field.solve('R', {'k': .02, 'r': .02}).message, contains('R ≥ r'));
  });

  test('F07: exact zero before inversion of squared quantities', () {
    for (final (id, key) in [('tc.spectrum/U_ef', 'A_3'), ('ln.standing/Γ', 'X'), ('qu.bornoppenheimer/E_n', 'n')]) {
      final sp = FormulaSpec.byId[id]!;
      final known = {for (final q in sp.quantities) q.key: q.value}..remove(key);
      final solution = sp.solve(key, known);
      expect(solution.roots.map((r) => r.value), contains(0.0), reason: id);
    }
  });

  test('F07: bounded fifth harmonic and physical vibration levels', () {
    final sp = FormulaSpec.byId['em.laplace/φ_5']!;
    final known = {for (final q in sp.quantities) q.key: q.value}..remove('q');
    final roots = sp.solve('q', known).roots;
    for (final x in [.1, .5, .9]) {
      expect(roots.any((r) => (r.value - x).abs() < 1e-8), isTrue);
    }
    final vibration = FormulaSpec.byId['qu.bornoppenheimer/E_n']!;
    final data = {for (final q in vibration.quantities) q.key: q.value}..remove('n');
    expect(vibration.solve('n', data).roots.single.value, 0);
  });

  test('F07: recover phase after many complete AC periods', () {
    final sp = FormulaSpec.byId['ps.acsource/u']!;
    final values = {'U': 230.0, 't': .30001, 'f': 10000.0, 'φ': -1.4221366970809661};
    final u = sp.solve('u', values).roots.single.value;
    final inverse = sp.solve('φ', {...values, 'u': u}..remove('φ'));
    expect(inverse.roots.any((r) => (r.value - values['φ']!).abs() < 1e-9), isTrue);
  });

  test('F07: exact AC zero crossing after thousands of periods', () {
    final sp = FormulaSpec.byId['ps.acsource/u']!;
    final known = {'U': 230.0, 't': .30001, 'f': 10000.0, 'u': 0.0};
    final inverse = sp.solve('φ', known);
    expect(inverse.ok, isTrue);
    expect(inverse.roots, hasLength(2));
    expect(inverse.roots.any((r) => (r.value + .2 * math.pi).abs() < 1e-10), isTrue);
    for (final root in inverse.roots) {
      expect(root.value, inInclusiveRange(-math.pi, math.pi));
      final direct = sp.solve('u', {...known, 'φ': root.value}..remove('u'));
      // This is a voltage roundoff at accumulated phase ≈18850 rad, not a
      // percentage of the exact zero target.
      expect(direct.roots.single.value.abs(), lessThan(3e-8));
    }
    expect(sp.solve('φ', {...known, 'u': 500.0}).ok, isFalse);
  });

  test('F07: thin-film destructive interference retains small reflectance', () {
    final sp = FormulaSpec.byId['op.thinfilm/R']!;
    for (final b in [.2, -.2]) {
      for (final target in [0.0, 1e-12, 1e-18]) {
        final known = {'r_1': .2, 'r_2': b, 'R': target};
        final solution = sp.solve('δ', known);
        expect(solution.ok, isTrue, reason: '$b/$target');
        expect(solution.roots, hasLength(target == 0 ? 1 : 2));
        for (final root in solution.roots) {
          final direct = sp.solve('R', {...known, 'δ': root.value}..remove('R'));
          final v = direct.roots.single.value;
          // The tiny nonzero value is resolved rather than replaced by zero.
          if (target > 0) expect(v, closeTo(target, 1e-6 * target));
          if (target == 0) expect(v, lessThan(1e-30));
        }
      }
    }
  });

  test('Morse well: unsupported bound levels have no modeled energy or animation', () {
    final entry = Registry.byId('qu.bornoppenheimer')!, demo = entry.demos.first as SceneDemo;
    final inputs = {'D': 1.602176634e-19, 'a': 40e9, 'μ': .0004};
    final valid = demo.compute({...inputs, 'n': 2.0});
    expect(valid['E_n'].isFinite, isTrue);
    final invalid = demo.compute({...inputs, 'n': 5.0});
    expect(invalid['E_n'].isNaN, isTrue);
    expect(invalid.unavailable, contains('E_n'));
    expect(invalid['D_0'].isFinite, isTrue);
    final formula = FormulaSpec.byId['qu.bornoppenheimer/E_n']!;
    final known = {'D': inputs['D']!, 'ω': invalid['ω'], 'n': 5.0};
    expect(formula.solve('E_n', known).error, CalcError.domain);
    expect(formula.solve('E_n', {...known, 'n': 2.0}).ok, isTrue);
    final session = SceneSession(entry, demo)..importParams({...inputs, 'n': 5.0});
    addTearDown(session.dispose);
    expect(session.limitNotes, contains(demo.domains['E_n']!.reason.s));
    final recorder = PictureRecorder();
    session.paint(Canvas(recorder), labels: true, q: const RenderQuality());
    recorder.endRecording().dispose();
  });

  test('F07: periodic representatives reproduce the observable', () {
    for (final (id, key) in [('op.thinfilm/R', 'δ'), ('op.michelson/I', 'φ'), ('op.fabryperot/T', 'δ'), ('wv.interference/k', 'n')]) {
      final sp = FormulaSpec.byId[id]!;
      final known = {for (final q in sp.quantities) q.key: q.value}..remove(key);
      final roots = sp.solve(key, known).roots;
      expect(roots, isNotEmpty, reason: id);
      for (final root in roots) {
        final input = {...known, key: root.value}..remove(sp.result.key);
        final back = sp.solve(sp.result.key, input);
        expect(back.roots.single.value, closeTo(sp.result.value, 1e-9 * sp.result.value.abs()), reason: id);
      }
    }
  });

  test('F07: dual slope rejection at full periods', () {
    final sp = FormulaSpec.byId['an.dualslope/k']!;
    final result = sp.solve('T_1', {'k': 0, 'f_n': 50});
    expect(result.roots.first.value, .02);
    for (final root in result.roots) {
      expect(root.value * 50, closeTo((root.value * 50).round(), 1e-12));
    }
  });

  const boundaries = [
    ('em.lorentz', 'Z', 0.0, 'r,T'),
    ('op.prism', 'φ', 65.0, 'δ'),
    ('op.prism', 'α', 40.0, 'δ'),
    ('qu.bohr', 'n_1', 2.0, 'λ'),
    ('ad.materials', 'F', 0.0, 'n'),
    ('ad.atmosphere', 'φ', 0.0, 'v_g,R'),
    ('ad.lorenz', 'σ', 1.0, 'ρ_H'),
    ('cn.trs', 'n', 0.0, 'k_1'),
    ('tc.erlangc', 'A', 50.0, 'W,L'),
    ('tc.erlangc', 'A', 25.05, 'W,L'),
    ('tc.erlangc', 'n', 1.0, 'W,L'),
    ('tc.ztransform', 'r', 1.1, 'A,m'),
    ('ln.waveguide', 'a', 2.0, 'λ_g'),
    ('ln.waveguide', 'f', 0.5, 'λ_g'),
    ('th.leidenfrost', 'T_p', 373.0, 't'),
  ];
  test('BOUNDS: all one-parameter scenes, no unexplained nonfinite outputs', () {
    var scenes = 0, cases = 0;
    for (final e in Registry.all) {
      for (final (index, d) in e.demos.indexed) {
        if (d is! SceneDemo) continue;
        scenes++;
        for (final p in d.params) {
          final samples = {p.min, p.max, if (!p.integer) (p.min + p.max) / 2, if (p.min <= 0 && p.max >= 0) 0.0};
          for (final a in samples) {
            cases++;
            final v = d.compute({p.key: a * p.scale});
            for (final o in d.outs) {
              if (v[o.key].isFinite) continue;
              if (v.unavailable.containsKey(o.key)) {
                expect(d.domains, contains(o.key));
                continue;
              }
              final matched = boundaries.any((b) => b.$1 == e.id && index == 0 && b.$2 == p.key && b.$3 == a && b.$4.split(',').contains(o.key));
              expect(matched, isTrue, reason: '${e.id}/$index ${p.key}=$a → ${o.key}');
            }
          }
        }
      }
    }
    expect(scenes, greaterThanOrEqualTo(790));
    expect(cases, greaterThanOrEqualTo(8017));
  });

  for (final (id, key, input, outputs) in boundaries) {
    test('BOUNDS $id $key=$input', () {
      final demo = Registry.byId(id)!.demos.first as SceneDemo;
      final p = demo.params.singleWhere((p) => p.key == key);
      final session = SceneSession(Registry.byId(id)!, demo)..importParams({key: input * p.scale});
      addTearDown(session.dispose);
      final values = session.vals;
      expect(session.limitNotes, isNotEmpty);
      expect(demo.outs.where((o) => !values[o.key].isFinite).map((o) => o.key), outputs.split(','));
      for (final t in [0.0, .37, 2.9]) {
        final recorder = PictureRecorder();
        session.controller.seek(t);
        session.paint(Canvas(recorder), labels: true, q: const RenderQuality());
        recorder.endRecording().dispose();
      }
    });
  }

  test('A growing pole has no decay time or stationary sinusoidal gain', () {
    final d = Registry.byId('tc.ztransform')!.demos.first as SceneDemo;
    for (final r in [1.0, 1.1]) {
      final v = d.compute({'r': r});
      expect(v.unavailable.keys, containsAll(['A', 'm']));
      expect(v['h'].isFinite, isTrue);
    }
    expect(d.compute({'r': .5})['m'], closeTo(1.4426950408889634, 1e-12));
  });

  test('74HC189 DIP and disabled write', () {
    final c = (Registry.byId('ics.74hc189')!.demos.first as LogicDemo).build();
    expect(c.inputs, ['1-A0', '15-A1', '14-A2', '13-A3', '2-/CS', '3-/WE', '4-D1', '6-D2', '10-D3', '12-D4']);
    expect(c.outputs, ['5-/Q1', '7-/Q2', '9-/Q3', '11-/Q4', 'Z']);
    c.apply({'2-/CS': false, '3-/WE': false, '4-D1': true});
    c.apply({'2-/CS': true, '4-D1': false});
    expect(c['Z'], isTrue);
    c.apply({'2-/CS': false, '3-/WE': true});
    expect(c['Z'], isFalse);
    expect(c['5-/Q1'], isFalse);
    expect(c['7-/Q2'], isTrue);
  });

  test('Shockley zero-bias slope and weak forward emission', () {
    for (final id in ['sd.diode', 'sd.schottky', 'sd.led']) {
      final d = Registry.byId(id)!.demos[1] as SceneDemo;
      final zero = d.compute({'U': 0});
      expect(zero['I'], 0);
      final resistance = zero['n'] * zero['U_T'] / zero['Is'] + zero['Rs'];
      expect(zero['r_d'], closeTo(resistance, resistance * 1e-14));
      final weak = d.compute({'U': .001});
      expect(weak['I'], greaterThan(0));
      expect(d.resolved(weak).any((step) => step.title.en == 'Reverse bias'), isFalse);
    }
  });

  test('SPECIAL: 73 original circuit, logic and ADC vectors', () {
    for (final (id, key, high) in [
      ('an.monostable', 'R3.R', false),
      ('an.monostable', 'R2.R', false),
      ('an.monostable', 'R4.R', false),
      ('an.monostable', 'R1.R', true),
      ('sd.lascr', 'VS1.Ih', true),
      ('sm.gummelpoon', 'UB.U', true),
    ]) {
      final e = Registry.byId(id)!;
      final x = CircuitSession(e, e.demos.first as CircuitDemo);
      final r = x.partParams(key.split('.').first).firstWhere((a) => a.id.endsWith(key.split('.').last));
      final v = high ? r.spec.max : r.spec.min;
      for (final val in [v, (high ? 0.99 : 1.01) * v]) {
        r.set(val * r.spec.scale);
        final fault = switch (id) {
          'an.monostable' => CircuitFault.noStableDc,
          'sm.gummelpoon' => CircuitFault.modelDomain,
          _ => null,
        };
        expect(x.rt.error?.fault, fault, reason: '$id $key=$val');
      }
      x.dispose();
    }
    for (final id in ['ics.74ls47', 'ics.74hc160', 'ics.74hc189']) {
      final c = (Registry.byId(id)!.demos.first as LogicDemo).build();
      int run(int x) {
        c.apply({for (final (i, k) in c.inputs.indexed) k: x & (1 << i) != 0});
        var mask = 0;
        for (final (i, k) in c.outputs.indexed) {
          if (c.nets[k]!) mask |= 1 << i;
        }
        return mask;
      }

      if (id.endsWith('47')) {
        for (var n = 0; n < 16; n++) {
          const segments = [63, 6, 91, 79, 102, 109, 124, 7, 127, 103, 88, 76, 98, 105, 120, 0];
          expect(127 ^ (run(n | 112) & 127), segments[n]);
        }
      } else if (id.endsWith('160')) {
        run(448);
        for (var n = 1; n <= 20; n++) {
          run(449);
          expect(run(451) & 15, n % 10);
        }
      } else {
        for (var n = 0; n < 16; n++) {
          expect(run(n | (n << 6)) & 31, 16);
        }
        for (var n = 0; n < 16; n++) {
          expect(run(n | 32) & 31, 15 - n);
        }
      }
    }
    for (final id in ['cb.esp32', 'cb.esp8266', 'cb.pico']) {
      final d = Registry.byId(id)!.demos.first as SceneDemo;
      for (final a in [0.0, 0.5, 1.0]) {
        final v = d.compute({'U': a * d.params.firstWhere((p) => p.key == 'U').max});
        final codes = id == 'cb.esp8266' ? [0, 800, 1023] : [0, 2048, 4095];
        expect(v['n'], codes[(2 * a).round()]);
        if (id == 'cb.pico') expect(v['T'], closeTo(300.15, 1e-12));
        if (id == 'cb.esp8266') expect(v['U_A'], closeTo(a * 1.5625, 1e-12));
      }
    }
  });
}
