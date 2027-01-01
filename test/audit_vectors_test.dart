import 'dart:ui' show Canvas, PictureRecorder;

import 'package:flutter_test/flutter_test.dart';
import 'package:physilab/calculator/spec.dart';
import 'package:physilab/catalog/entry.dart';
import 'package:physilab/catalog/registry.dart';
import 'package:physilab/circuit_solver/engine.dart' show CircuitFault;
import 'package:physilab/features/demo/session.dart';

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

  test('F07: dual slope rejection at full periods', () {
    final sp = FormulaSpec.byId['an.dualslope/k']!;
    final result = sp.solve('T_1', {'k': 0, 'f_n': 50});
    expect(result.roots.first.value, .02);
    for (final root in result.roots) {
      expect(root.value * 50, closeTo((root.value * 50).round(), 1e-12));
    }
  });

  for (final (id, key, input, outputs) in [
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
    ('tc.ztransform', 'r', 1.1, 'A'),
    ('ln.waveguide', 'a', 2.0, 'λ_g'),
    ('ln.waveguide', 'f', 0.5, 'λ_g'),
    ('th.leidenfrost', 'T_p', 373.0, 't'),
  ]) {
    test('BOUNDS $id $key=$input', () {
      final demo = Registry.byId(id)!.demos.first as SceneDemo;
      final p = demo.params.singleWhere((p) => p.key == key);
      final values = demo.compute({key: input * p.scale});
      expect(demo.outs.where((o) => !values[o.key].isFinite).map((o) => o.key), outputs.split(','));
      for (final t in [0.0, .37, 2.9]) {
        final recorder = PictureRecorder();
        demo.paint(Pen(Canvas(recorder), values, t, units: demo.units));
        recorder.endRecording().dispose();
      }
    });
  }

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
