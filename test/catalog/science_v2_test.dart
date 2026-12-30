import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:physilab/catalog/entry.dart';
import 'package:physilab/catalog/registry.dart';
import 'package:physilab/catalog/multiplex.dart';
import 'package:physilab/catalog/nonlinear.dart';
import 'package:physilab/catalog/transforms.dart';
import 'package:physilab/features/demo/session.dart';

void main() {
  SceneDemo scene(String id, [int i = 0]) => Registry.byId(id)!.demos[i] as SceneDemo;
  test('Cu, текуща плътност, дрейф и поток във вакуум', () {
    final w = scene('em.resistivity').compute({});
    expect(w['R'], closeTo(.168, 1e-12));
    expect(w['I'], closeTo(5 / 84, 1e-12));
    expect(w['J'] * 1e-6, closeTo(w['I'], 1e-12));
    for (final e in [-1.0, 0.0, 1.0]) {
      final m = scene('em.drude').compute({'E': e});
      expect(m['v'].sign, -e);
      expect(m['J'], closeTo(59878400 * e, 100000));
    }
    final wave = scene('em.poynting').compute({'E_0': 10});
    expect(wave['S_m'], closeTo(50 / 376.730313, .000001));
    expect(scene('em.maxwellLocal', 2).compute({'b': 4, 'r': .2})['E'], closeTo(-.4, 1e-10));
  });
  test('Един възел 87/11 V и независими контурни токове', () {
    for (final id in ['dc.nodal', 'dc.mesh', 'dc.millman']) {
      final e = Registry.byId(id)!;
      final x = CircuitSession(e, e.demos.first as CircuitDemo);
      final m = x.rt.sim, s = m.dc();
      expect(m.stateOf('R3', s).u, closeTo(87 / 11, 1e-8));
      expect(m.stateOf('R1', s).cur, closeTo(45 / 1100, 1e-9));
      expect(m.stateOf('R2', s).cur, closeTo(32 / 2200, 1e-9));
      x.dispose();
    }
  });
  test('Лаплас срещу стъпково интегриране', () {
    final e = Registry.byId('dc.laplace')!;
    for (final (i, d) in e.demos.cast<CircuitDemo>().indexed) {
      final x = CircuitSession(e, d), m = x.rt.sim, s = x.rt.run![400];
      final y = i == 1 ? m.stateOf('R1', s).cur : m.stateOf('C1', s).u;
      expect(y, closeTo([3.16060279, .15803013, 8.646238][i], .002));
      x.dispose();
    }
  });
  test('Фаза на серийна и паралелна верига', () {
    final f = 1e6 / (2 * pi);
    expect(impedance(f, 1, 1e-6, 1e-6, false).$1, closeTo(1, 1e-12));
    expect(impedance(f, 1, 1e-6, 1e-6, true).$2, closeTo(-pi / 4, 1e-12));
  });
  test('Всички байтове и 65536 двойки канали', () {
    for (var a = 0; a < 256; a++) {
      for (final b in [2, 8, 10, 16]) {
        expect(byteOf(a.toRadixString(b), b), a);
      }
      for (var b = 0; b < 256; b++) {
        final bits = interleave(a, b);
        if (recover(bits, 0) != a || recover(bits, 1) != b) fail('$a $b');
      }
    }
    for (final s in ['', '8', '-1', 'FF', '400']) {
      expect(() => byteOf(s, 8), throwsFormatException);
    }
    final w = scene('tc.wdm').compute({'λ': 1500e-9, 'd': 50e-9});
    expect(w['Δ'], closeTo(6.44714963e12, 1e5));
  });
  test('Затворен B-H цикъл, посока и загуби', () {
    final path = bh(40, 100, 1.2, 280);
    expect(path.first, path.last);
    expect(path[200].$2, closeTo(-.48, 1e-9));
    expect(path[600].$2, closeTo(.48, 1e-9));
    expect(loss(path), closeTo(192, .03));
    expect(loss(path.reversed.toList()), closeTo(-192, .03));
  });
  test('HB, точно едночленно уравнение и сходимост', () {
    for (final a in [0.0, .4, .8]) {
      final first = Balance.solve(a, 1), u = first.coeff.first;
      expect(u + .75 * a * u * u * u, closeTo(1, 1e-10));
      var previous = first.rms;
      for (var n = 2; n <= 4; n++) {
        final r = Balance.solve(a, n);
        expect(r.residual, lessThan(1e-11));
        expect(r.rms, lessThan(previous + 1e-12));
        previous = r.rms;
      }
    }
  });
}
