import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:physilab/calculator/spec.dart';
import 'package:physilab/catalog/entry.dart';
import 'package:physilab/catalog/registry.dart';
import 'package:physilab/core/formula_ast.dart';

void main() {
  test('F01: signed velocity is not scalar speed', () {
    final d = Registry.byId('mech.newton1')!.demos.first as SceneDemo;
    final v = d.compute({'v_0': 2, 'm': 2, 'F': -4});
    expect(v['v'], -2);
    expect(d.outs.singleWhere((o) => o.key == 'v').name.en, contains('velocity'));
  });

  test('F02: both negative drawable bounds are inclusive', () {
    final q = CalcQuantity(
      const FSym('F', null, 'F'),
      const Tx('сила', 'force'),
      'N',
      -3,
      spec: const PSpec('F', Tx('сила', 'force'), 'N', -3, -4, -2),
    );
    expect(q.drawable(-4), isTrue);
    expect(q.drawable(-2), isTrue);
    expect(q.drawable(-4.01), isFalse);
    expect(q.drawable(-1.99), isFalse);
  });

  test('F05: matched balun has unique positive root', () {
    final sp = FormulaSpec.byId['ln.balun/Γ']!;
    final s = sp.solve('R', {'Γ': 0, 'Z_2': 300});
    expect(s.ok, isTrue);
    expect(s.roots, hasLength(1));
    expect(s.roots.single.value, closeTo(300, 1e-8));
  });

  test('F05: heat-pipe horizontal state is a valid zero height pressure root', () {
    final sp = FormulaSpec.byId['cp.heatpipe/Q']!;
    final known = {for (final q in sp.quantities) q.key: q.value}..remove('h');
    final s = sp.solve('h', known);
    expect(s.ok, isTrue);
    expect(s.roots.any((r) => r.value.abs() < 1e-10), isTrue);
  });

  test('F06: Fresnel inverse uses physical refraction angle', () {
    final beta = math.asin(math.sin(math.pi / 4) / 1.52);
    final d = Registry.byId('op.fresneleq')!.demos.first as SceneDemo;
    final v = d.compute({'n_1': 1, 'n_2': 1.52, 'α': math.pi / 4});
    for (final pol in ['r_s', 'r_p']) {
      final sp = FormulaSpec.byId['op.fresneleq/$pol']!;
      final known = {
        for (final q in sp.quantities)
          if (q.key != 'β') q.key: v[q.key],
      };
      final s = sp.solve('β', known);
      expect(s.ok, isTrue, reason: pol);
      expect(s.roots, hasLength(1), reason: pol);
      expect(s.roots.single.value, closeTo(beta, 1e-8), reason: pol);
      expect(sp.solve(pol, {...known, 'β': -beta}).error, CalcError.range);
    }
  });

  test('F09: ESP8266 packet time uses bit rate, not carrier frequency', () {
    final demo = Registry.byId('cb.esp8266')!.demos.first as SceneDemo;
    expect(demo.params.singleWhere((p) => p.key == 'R').unit, 'Mbit/s');
    expect(demo.compute({'L': 64, 'R': 1e7})['t'], closeTo(73.6e-6, 1e-12));
  });
}
