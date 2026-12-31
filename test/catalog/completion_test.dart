import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:physilab/catalog/entry.dart';
import 'package:physilab/catalog/multiplex.dart';
import 'package:physilab/catalog/nonlinear.dart';
import 'package:physilab/catalog/registry.dart';
import 'package:physilab/catalog/transforms.dart';
import 'package:physilab/core/linalg.dart';
import 'package:physilab/core/radix.dart';
import 'package:physilab/electronics/circuit_sim.dart';
import 'package:physilab/electronics/schematic.dart';

SceneDemo scene(String id, int i) => Registry.byId(id)!.demos[i] as SceneDemo;
Schematic circuit(String id, int i) => (Registry.byId(id)!.demos[i] as CircuitDemo).build();

void main() {
  test('§36 · супервъзел: ръчно решение, произволни стойности и независимо изключване', () {
    // 12 V, 100 Ω, 200 Ω, 5 V, 300 Ω: V_A = (12/100 − 5/300)/(11/600) = 62/11.
    final sim = CircuitSim(circuit('dc.nodal', 1)), s = sim.dc();
    expect(sim.stateOf('R2', s).u, closeTo(62 / 11, 1e-9));
    expect(sim.stateOf('R3', s).u, closeTo(117 / 11, 1e-9));
    final rnd = Random(36);
    for (var k = 0; k < 60; k++) {
      final sch = circuit('dc.nodal', 1);
      double r() => pow(10, 1 + 4 * rnd.nextDouble()).toDouble();
      double u() => 40 * rnd.nextDouble() - 20;
      final r1 = r(), r2 = r(), r3 = r(), e1 = u(), e2 = u();
      sch.part('R1').p['R'] = r1;
      sch.part('R2').p['R'] = r2;
      sch.part('R3').p['R'] = r3;
      sch.part('E1').p['U'] = e1;
      sch.part('E2').p['U'] = e2;
      // Контурни токове: (R1+R2)·i1 − R2·i2 = E1, −R2·i1 + (R2+R3)·i2 = E2.
      final det = (r1 + r2) * (r2 + r3) - r2 * r2;
      final i1 = (e1 * (r2 + r3) + e2 * r2) / det, i2 = (e2 * (r1 + r2) + e1 * r2) / det;
      final m = CircuitSim(sch), q = m.dc();
      expect(m.stateOf('R2', q).u, closeTo(r2 * (i1 - i2), 1e-6));
      expect(m.stateOf('R3', q).u, closeTo(r3 * i2, 1e-6));
      expect(m.stateOf('R3', q).u - m.stateOf('R2', q).u, closeTo(e2, 1e-9));
    }
  });

  test('§34 · Телеген: всички проби, ориентации и две различни решения върху един граф', () {
    final sim = CircuitSim(circuit('dc.tellegen', 1)), run = sim.transient(const TranSetup(4e-3, steps: 400));
    final sch = circuit('dc.tellegen', 1);
    sch.part('U').p['U'] = -3;
    sch.part('R1').p['R'] = 270;
    final other = CircuitSim(sch), second = other.transient(const TranSetup(1e-3, steps: 400));
    final rnd = Random(34), ids = [for (final p in sim.sch.parts) p.id];
    var energy = 0.0;
    for (var i = 0; i < run.length; i++) {
      final a = [for (final id in ids) sim.stateOf(id, run[i])], b = [for (final id in ids) other.stateOf(id, second[second.length - 1 - i])];
      var own = 0.0, cross = 0.0, back = 0.0;
      for (var k = 0; k < ids.length; k++) {
        // Обръщането на ориентацията сменя едновременно знака на u и i.
        final sign = rnd.nextBool() ? 1 : -1;
        own += (sign * a[k].u) * (sign * a[k].cur);
        cross += a[k].u * b[k].cur;
        back += b[k].u * a[k].cur;
      }
      // Решателят има утечка 1 pS от всеки възел към земя: тя консумира точно ΣV²·1 pS.
      // В пробата t = 0+ утечката е 100 пъти по-малка (вж. Engine.start).
      final la = i == 0 ? 1e-14 : 1e-12, lb = i == run.length - 1 ? 1e-14 : 1e-12;
      double leak(double g, num x, num y) => g * x * y;
      final a1 = a[ids.indexOf('U')].u, a2 = a[ids.indexOf('C1')].u, b1 = b[ids.indexOf('U')].u, b2 = b[ids.indexOf('C1')].u;
      expect(own + leak(la, a1, a1) + leak(la, a2, a2), closeTo(0, 2e-13));
      // Взаимната сума няма смисъл на мощност, но следва само от KVL и KCL.
      expect(cross + leak(lb, a1, b1) + leak(lb, a2, b2), closeTo(0, 2e-13));
      expect(back + leak(la, a1, b1) + leak(la, a2, b2), closeTo(0, 2e-13));
      if (i > 0) energy += (sim.stateOf('C1', run[i]).power + sim.stateOf('C1', run[i - 1]).power) / 2 * (run[i].t - run[i - 1].t);
    }
    // Отделно от моментния баланс: интегралът на мощността в C е ½CU².
    final u = sim.stateOf('C1', run.last).u, c = sim.sch.part('C1').p['C']!;
    expect(energy, closeTo(c * u * u / 2, 2e-3 * c * u * u));
  });

  test('§42 · паразити: независимо комплексно пресмятане, граници и съсредоточен кабел', () {
    Complex inv(Complex z) => const Complex(1) / z;
    for (final kind in [0, 1, 2]) {
      final d = scene('ac.parasitics', kind);
      for (final r in [.1, .5, 2.0]) {
        for (final l in [1e-7, 1e-6, 1e-5]) {
          for (final c in [1e-10, 1e-9, 1e-8]) {
            for (var k = 3.0; k <= 8; k += .25) {
              final f = pow(10, k).toDouble(), w = 2 * pi * f;
              final coil = Complex(r, w * l), cap = Complex(0, w * c);
              final z = kind == 1 ? inv(inv(coil) + cap) : coil + inv(cap);
              final v = d.compute({'R': r, 'L': l, 'C': c, 'f': f});
              expect(v['Z'], closeTo(z.abs, 1e-9 * z.abs));
              expect(v['φ'], closeTo(z.arg, 1e-6));
            }
          }
        }
      }
    }
    // ESR е минимумът на |Z|, ESL мести резонанса, а извън него елементът е идеален.
    final cap = scene('ac.parasitics', 0).compute({});
    expect(impedance(cap['f_0'], .5, 1e-7, 1e-8, false).$1, closeTo(.5, 1e-9));
    expect(impedance(cap['f_0'] / 100, .5, 1e-7, 1e-8, false).$1 / (1 / (2 * pi * cap['f_0'] / 100 * 1e-8)), closeTo(1, 2e-4));
    // Точна отворена линия: Z = −j·Z0·cot(2πn). Съсредоточеният модел при n = 0,05 греши под 2 %.
    const l = 1e-7, c = 1e-10;
    double error(double n) {
      final f = n / sqrt(l * c), exact = sqrt(l / c) / tan(2 * pi * n);
      return (impedance(f, 1e-9, l, c, false).$1 - exact).abs() / exact;
    }

    expect(error(.02), lessThan(.06));
    expect(error(.01), lessThan(error(.02)));
    expect(error(.1), greaterThan(.1));
  });

  test('§43 · байт като текст: всички стойности, двата знака, грешни цифри и препълване', () {
    for (final b in radixBases) {
      for (var n = 0; n < 256; n++) {
        final t = n.toRadixString(b);
        expect(parseByte(t, b), (n, null));
        expect(parseByte(' 0${t.toUpperCase()} ', b).$1, n);
      }
      for (var n = 1; n <= 128; n++) {
        final value = parseByte('-${n.toRadixString(b)}', b).$1!;
        expect(value.toSigned(8), -n);
      }
      for (final n in [256, 257, 1000, 65536]) {
        final (v, e) = parseByte(n.toRadixString(b), b);
        expect(v, isNull);
        expect(e!.bg, contains('8 бита'));
      }
      expect(parseByte('-${129.toRadixString(b)}', b).$2!.bg, contains('−128'));
      expect(parseByte('9' * 400, 10).$1, isNull);
      for (final bad in ['', ' ', '-', '--1', '1.5', 'G', '1-', '0x1F', 'я']) {
        expect(parseByte(bad, b).$1, isNull, reason: '$bad / $b');
        expect(parseByte(bad, b).$2, isNotNull);
      }
    }
    expect(parseByte('2', 2).$2!.bg, contains('„2“'));
    expect(parseByte('8', 8).$1, isNull);
    expect(parseByte('A', 10).$1, isNull);
    expect(parseByte('1111_1111', 2).$1, 255);
    expect(parseByte('−128', 10).$1, 128);
    expect(parseByte('127', 10).$1!.toSigned(8), 127);
    expect(parseByte('255', 10).$1!.toSigned(8), -1);
  });

  test('§45 · WDM: преслушване, праг на грешката, гранични и съседни канали', () {
    final d = scene('tc.wdm', 1);
    // На половината ширина филтърът пропуска точно половината мощност.
    expect(gaussianFilter(30, 60), closeTo(.5, 1e-12));
    final v = d.compute({'Δ': 100e9, 'w': 60e9});
    expect(v['X'], closeTo(-40 * log(2) * pow(100 / 60, 2) / ln10, 1e-9));
    // 100 GHz при 1550 nm ≈ 0,8 nm (мрежата на ITU).
    expect(v['d'], closeTo(.8017e-9, 5e-13));
    expect(299792458 / 1550e-9 - 299792458 / (1550e-9 + v['d']), closeTo(100e9, 1e3));
    expect(v['e'], 0);
    // Граница: w = 2Δ. Под нея няма грешки, над нея съседната единица обръща нулите.
    for (final (w, wrong) in [(199e9, false), (201e9, true)]) {
      final q = d.compute({'A': 0, 'B': 255, 'Δ': 100e9, 'w': w});
      expect(q['e'], wrong ? 8 : 0);
    }
    for (var a = 0; a < 256; a += 5) {
      for (var b = 0; b < 256; b += 3) {
        int value(List<int> bits) => bits.fold(0, (n, x) => 2 * n + x);
        expect(value(demux(a, b, .49)), a);
        expect(value(demux(a, b, .51)), a | b);
      }
    }
  });

  test('§46 · хистерезис: сходимост по брой проби, ориентация и мощност', () {
    var last = double.infinity;
    for (final n in [40, 200, 1000, 5000, 25000]) {
      final path = bh(40, 100, 1.2, 280, n), w = loss(path), error = (w - 192).abs();
      expect(error, lessThan(last + 1e-9), reason: '$n');
      expect(loss(path.reversed.toList()), closeTo(-w, 1e-9));
      last = error;
    }
    expect(last, lessThan(1e-3));
    for (final f in [1.0, 50.0, 400.0]) {
      final v = scene('em.hysteresis', 0).compute({'f': f});
      expect(v['P'], closeTo(192 * f, 1e-9));
      expect(v['W'], closeTo(192, 1e-12));
    }
  });
}
