import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:physilab/circuit_solver/engine.dart';
import 'package:physilab/core/tx.dart';
import 'package:physilab/digital/board.dart';
import 'package:physilab/digital/four_state.dart';
import 'package:physilab/electronics/circuit_sim.dart';
import 'package:physilab/electronics/component_tester.dart';
import 'package:physilab/electronics/netlist.dart';
import 'package:physilab/electronics/schematic.dart';
import 'package:physilab/electronics/steady_state.dart';
import 'package:physilab/export/csv.dart';
import 'package:physilab/laboratory/data_logger.dart';

Part part(String type, [Map<String, double> p = const {}]) => Part('X', type, const GP(0, 0), p: p);
double val(TestReport r, String k) => r.values.firstWhere((e) => e.$1 == k).$2;

void main() {
  group('Много честоти едновременно', () {
    final s = net('''
      U1 vac 0,0 a m ; U=5 f=50
      U2 vac 10,0 m n ; U=2 f=400 φ=30
      U3 vdc 20,0 n 0 ; U=3
      R1 resistor 30,0 a b ; R=1000
      C1 capacitor 40,0 b 0 ; C=1e-6''');
    test('наслагване: амплитуди и ефективна стойност', () {
      final q = SteadyState(s);
      double g(double f) => 1 / sqrt(1 + pow(2 * pi * f * 1e-3, 2));
      expect(q.dcOf('C1'), closeTo(3, 1e-6));
      expect(q.rms('C1'), closeTo(sqrt(9 + pow(5 * g(50), 2) + pow(2 * g(400), 2)), 1e-6));
      // Мощността в резистора е сборът по честоти.
      final i = [5 / sqrt(1 + pow(1 / (2 * pi * 50 * 1e-3), 2)), 2 / sqrt(1 + pow(1 / (2 * pi * 400 * 1e-3), 2))];
      expect(q.power('R1'), closeTo((i[0] * i[0] + i[1] * i[1]) / 1000, 1e-7));
    });
    test('съвпада с установения преходен процес', () {
      final q = SteadyState(s), sim = CircuitSim(s), run = sim.transient(const TranSetup(.06, steps: 24000));
      for (final x in run.skip(20000).where((e) => (e.t * 1e6).round() % 700 == 0)) {
        expect(sim.stateOf('C1', x).u, closeTo(q.at('C1', x.t), .01));
      }
    });
    test('импулсен източник: хармоници срещу преходния процес', () {
      final p = net('''
        U1 pulse 0,0 a 0 ; U=6 f=1000 D=0.3
        R1 resistor 10,0 a b ; R=1000
        C1 capacitor 20,0 b 0 ; C=2e-7''');
      final q = SteadyState(p, harmonics: 60), sim = CircuitSim(p), run = sim.transient(const TranSetup(6e-3, steps: 12000));
      expect(q.dcOf('C1'), closeTo(1.8, 1e-6));
      for (final x in run.skip(10000).where((e) => (e.t * 1e6).round() % 70 == 0)) {
        expect(sim.stateOf('C1', x).u, closeTo(q.at('C1', x.t), .02));
      }
    });
    test('нелинеен елемент се отказва', () {
      final d = net('U1 vac 0,0 a 0\nD1 diode 10,0 a b\nR1 resistor 20,0 b 0');
      expect(() => SteadyState(d), throwsA(isA<CircuitError>().having((e) => e.fault, 'вид', CircuitFault.unsupportedAc)));
    });
  });

  group('S-параметри', () {
    test('последователен импеданс Z: S11 = Z/(Z + 2Z0), S21 = 2Z0/(Z + 2Z0)', () {
      final s = net('N1 vna 0,0 a b 0\nR1 resistor 20,0 a b ; R=100'), p = SParams.measure(s, 'N1', 1e6);
      expect(p.s11.re, closeTo(.5, 1e-6));
      expect(p.s21.re, closeTo(.5, 1e-6));
      expect((p.s12 - p.s21).abs, lessThan(1e-9));
      expect(SParams.vswr(p.s11), closeTo(3, 1e-5));
      expect(SParams.impedance(p.s11).re, closeTo(3, 1e-5)); // 100 + 50 Ω спрямо 50 Ω
    });
    test('LC филтър без загуби: |S11|² + |S21|² = 1', () {
      final s = net('''
        N1 vna 0,0 a b 0
        L1 inductor 20,0 a b ; L=1e-6 r=0
        C1 capacitor 30,0 b 0 ; C=2e-10''');
      for (final p in SParams.sweep(s, 'N1', 1e5, 1e8, 31)) {
        expect(p.s11.abs2 + p.s21.abs2, closeTo(1, 1e-5));
        final w = 2 * pi * p.f, z = 50.0;
        // ABCD матрица: A = 1 − ω²LC, B = jωL, C = jωC, D = 1.
        final den = sqrt(pow(2 - w * w * 2e-16, 2) + pow(w * 1e-6 / z + w * 2e-10 * z, 2));
        expect(p.s21.abs, closeTo(2 / den, 1e-5));
      }
    });
  });

  group('Тестер за компоненти', () {
    test('R, C, L', () {
      expect(val(ComponentTester.run(part('resistor', {'R': 4700})), 'R'), closeTo(4700, 1));
      final c = ComponentTester.run(part('capacitor', {'C': 1e-7}));
      expect(c.kind, TestKind.capacitor);
      expect(val(c, 'C'), closeTo(1e-7, 1e-10));
      final e = ComponentTester.run(part('supercap', {'C': 1e-3, 'r': .5}));
      expect(e.kind, isNot(TestKind.unknown));
      final l = ComponentTester.run(part('inductor', {'L': .01, 'r': 5}));
      expect(val(l, 'L'), closeTo(.01, 1e-5));
      expect(val(l, 'r'), closeTo(5, 1e-3));
    });
    test('диоди', () {
      final d = ComponentTester.run(part('diode'));
      expect(d.kind, TestKind.diode);
      expect(val(d, 'U_F'), inInclusiveRange(.5, .75));
      expect(d.pins, 'A = A, K = K');
      expect(val(ComponentTester.run(part('zener', {'Uz': 12})), 'U_Z'), closeTo(12, .15));
    });
    for (final (t, k) in [('npn', TestKind.npn), ('pnp', TestKind.pnp), ('npnGP', TestKind.npn)]) {
      test(t, () {
        final r = ComponentTester.run(part(t, {'β': 180}));
        expect(r.kind, k);
        expect(r.pins, 'C = C, B = B, E = E');
        expect(val(r, 'h_FE'), closeTo(180, t == 'npnGP' ? 25 : 2));
      });
    }
    test('MOSFET и JFET', () {
      final n = ComponentTester.run(part('nmos', {'Ut': 2, 'K': .05}));
      expect(n.kind, TestKind.nmos);
      expect(n.values.single.$2, closeTo(2 + sqrt(2 * 2.5e-4 / .05), .02));
      expect(ComponentTester.run(part('pmos')).kind, TestKind.pmos);
      final x = ComponentTester.run(part('nmosX'));
      expect((x.kind, x.pins), (TestKind.nmos, 'D = D, G = G, S = S'));
      final j = ComponentTester.run(part('njfet', {'Idss': .01, 'Up': -3}));
      expect(j.kind, TestKind.njfet);
      expect(val(j, 'U_P'), closeTo(-3, .1));
    });
  });

  group('Термокамера', () {
    test('лъчението в обхвата: Планк при 300 K', () {
      // Независим сбор по средните точки с много ситна стъпка.
      var s = 0.0;
      const n = 20000, h = 5.5e-6 / n;
      for (var i = 0; i < n; i++) {
        final l = 7.5e-6 + (i + .5) * h;
        s += 1.191042972e-16 / pow(l, 5) / (exp(1.438776877e-2 / (l * 300)) - 1) * h;
      }
      expect(Thermography.band(300), closeTo(s, 1e-6 * s));
    });
    test('правилна настройка връща истинската температура', () {
      expect(Thermography.shown(350, .6, 295, .6), closeTo(350, 1e-6));
      expect(Thermography.shown(350, .1, 295, .95), lessThan(305)); // лъскав метал изглежда студен
      expect(Thermography.shown(295, .1, 295, .95), closeTo(295, 1e-6));
    });
  });

  test('Записвач: интервал, липсващи отчети, капацитет и CSV', () {
    final d = DataLogger(['U(R1)', 'I(R1)'], ['V', 'A'], interval: .01, capacity: 6);
    for (final t in [0.0, .004, .0101, .02, .05, .06, .07]) {
      d.offer(t, () => [t, t == .05 ? double.nan : 1]);
    }
    expect(d.rows.length, 6);
    expect(d.missing, 3); // 30 и 40 ms са прескочени, при 50 ms токът е NaN
    expect(d.rows[3].$2, [null, null]);
    expect(d.rows[5].$2, [.05, null]);
    Lang.current = 'en';
    final csv = csvText(d.table());
    expect(csv.split('\r\n').take(3), ['Time (s),U(R1) (V),I(R1) (A)', '0.0,0.0,1.0', '0.01,0.0101,1.0']);
    expect(csv.split('\r\n')[4], '0.03,,');
    Lang.current = 'bg';
    expect(csvText(d.table()).split('\r\n')[2], '0,01;0,0101;1,0');
  });

  group('Четири нива', () {
    test('таблици', () {
      expect(L4.and([L4.zero, L4.x]), L4.zero);
      expect(L4.and([L4.one, L4.x]), L4.x);
      expect(L4.or([L4.one, L4.x]), L4.one);
      expect(L4.xor([L4.one, L4.x]), L4.x);
      expect(L4.tri(L4.one, L4.zero), L4.z);
      expect(L4.tri(L4.one, L4.x), L4.x);
      for (final a in L4.values) {
        expect(L4.resolve([a, L4.z]), a);
        for (final b in L4.values) {
          expect(L4.resolve([a, b]), L4.resolve([b, a]));
          for (final c in L4.values) {
            expect(
              L4.resolve([
                L4.resolve([a, b]),
                c,
              ]),
              L4.resolve([
                a,
                L4.resolve([b, c]),
              ]),
            );
          }
        }
      }
    });
    test('обща линия: изчакване, управление и конфликт', () {
      var b = Board().add('tri').add('tri').add('line2');
      b = b.connect(1, 'A', '1').connect(1, 'EN', 'A').connect(2, 'A', '0').connect(2, 'EN', 'B');
      b = b.connect(3, 'A', 'B1.Y').connect(3, 'B', 'B2.Y');
      final f = FourState(b);
      expect(f['B3.Y'], L4.z);
      f.apply({'A': L4.one});
      expect(f['B3.Y'], L4.one);
      f.apply({'B': L4.one});
      expect(f['B3.Y'], L4.x);
      f.apply({'A': L4.zero});
      expect(f['B3.Y'], L4.zero);
    });
    test('свободен вход е X, но не разваля определен резултат', () {
      final f = FourState(Board().add('and4').connect(1, 'A', '0'));
      expect(f['B1.Y'], L4.zero);
      f.apply({});
      final g = FourState(Board().add('and4').connect(1, 'A', '1'));
      expect(g['B1.Y'], L4.x);
    });
    test('при известни входове съвпада с двоичния модел', () {
      final rnd = Random(5);
      var n = 0;
      for (final type in Module.all.keys.where((k) => !const {'tri', 'line2', 'line4'}.contains(k))) {
        var b = Board().add(type);
        if (b.blocks.single.model.oscillates) continue;
        final ins = b.blocks.single.model.inputs;
        if (ins.length > 8) continue;
        const src = ['A', 'B', 'C', 'D', 'E', 'F', 'G', 'H'];
        for (final (i, p) in ins.indexed) {
          b = b.connect(1, p, src[i]);
        }
        final two = b.compile(), four = FourState(b);
        var ok = !two.oscillates;
        for (var k = 0; k < 20 && ok; k++) {
          final s = src[rnd.nextInt(max(1, ins.length))], v = rnd.nextBool();
          two.apply({s: v});
          four.apply({s: L4.of(v)});
          if (two.oscillates) break;
          for (final o in b.blocks.single.outputs) {
            // X е допустим отговор само за памет, чието начало е неизвестно.
            if (four[o].known) expect(four[o], L4.of(two[o]), reason: '$type $o');
          }
          n++;
        }
      }
      expect(n, greaterThan(1000));
    });
  });
}
