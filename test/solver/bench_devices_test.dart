import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:physilab/circuit_solver/bench_devices.dart';
import 'package:physilab/circuit_solver/engine.dart';
import 'package:physilab/circuit_solver/semiconductors.dart';
import 'package:physilab/circuit_solver/devices.dart';

Dev dev(String id, DeviceModel m, List<int> n, Map<String, double> p) => Dev(id, m, p)..n = [for (final k in n) k - 1];
Dev vdc(String id, int a, int b, double u, [double r = 0]) => dev(id, const VSourceModel(dcWave), [a, b], {'U': u, 'r': r});
Dev res(String id, int a, int b, double r) => dev(id, const ResistorModel(), [a, b], {'R': r});
Snapshot dc(List<Dev> d, int nodes) => CircuitEngine(d, nodes).solveDc();

/// Опорните стойности са от ngspice (tool/reference/lab_reference.py).
final ref = jsonDecode(File('test/fixtures/lab_reference.json').readAsStringSync()) as Map<String, dynamic>;
List<double> list(String k) => (ref[k] as List).cast<num>().map((e) => e.toDouble()).toList();

void main() {
  group('Източници с ограничение', () {
    const psu = LimitedSource();
    ({double v, double i}) run(double r, {double u = 12, double i = 1, double p = 100}) {
      final s = dc([
        dev('S', psu, [1, 0], {'U': u, 'I': i, 'P': p}),
        res('R', 1, 0, r),
      ], 2);
      return (v: s.v[1], i: -s.pins[0][0]);
    }

    test('CV, CC и граница по мощност', () {
      expect(run(100).v, closeTo(12, 1e-3));
      expect(run(5).i, closeTo(1, 1e-9));
      expect(run(5).v, closeTo(5, 1e-6));
      expect(run(1e-3).i, closeTo(1, 1e-9));
      final q = run(20, u: 60, i: 10, p: 50); // u² / R = P
      expect(q.v, closeTo(sqrt(50 * 20), 1e-4));
      expect(q.v * q.i, closeTo(50, 1e-4));
    });
    test('не приема енергия от по-високо напрежение', () {
      final s = dc([
        dev('S', psu, [1, 0], {'U': 5, 'I': 1, 'P': 100}),
        vdc('B', 2, 0, 12),
        res('R', 1, 2, 10),
      ], 3);
      expect(s.pins[0][0].abs(), lessThan(2e-6));
      expect(s.v[1], closeTo(12, 1e-4));
    });
    test('SMU: четири квадранта и предели', () {
      ({double v, double i}) smu(Map<String, double> p, double e, double r) {
        final s = dc([
          dev('S', const LimitedSource(smu: true), [1, 0], {'mode': 0, 'U': 5, 'Ic': .02, 'I': .01, 'Uc': 20, ...p}),
          vdc('B', 2, 0, e),
          res('R', 1, 2, r),
        ], 3);
        return (v: s.v[1], i: -s.pins[0][0]);
      }

      expect(smu({}, 0, 1000).i, closeTo(.005, 1e-8));
      expect(smu({}, 0, 100).i, closeTo(.02, 1e-9));
      expect(smu({}, 6, 1000).i, closeTo(-.001, 1e-8)); // поема мощност
      expect(smu({}, 30, 100).i, closeTo(-.02, 1e-9));
      expect(smu({'mode': 1}, 0, 1000).v, closeTo(10, 1e-6));
      expect(smu({'mode': 1}, 0, 1e4).v, closeTo(20, 1e-4));
      expect(smu({'mode': 1, 'I': -.01}, 0, 1e4).v, closeTo(-20, 1e-4));
    });
  });

  group('Електронен товар', () {
    ({double v, double i}) run(double mode, {double e = 12, double r = 1, Map<String, double> p = const {}}) {
      final s = dc([
        vdc('B', 1, 0, e, r),
        dev('L', const ElectronicLoad(), [1, 0], {'mode': mode, 'I': 2, 'R': 5, 'P': 20, 'Rmin': .05, ...p}),
      ], 2);
      return (v: s.v[1], i: s.pins[1][0]);
    }

    test('CC, CR, CP', () {
      expect(run(0).i, closeTo(2, 1e-9));
      expect(run(1).i, closeTo(2, 1e-6));
      // u² − E·u + P·r = 0, по-високият корен.
      expect(run(2).v, closeTo((12 + sqrt(144 - 80)) / 2, 1e-6));
    });
    test('източникът не може да даде тока', () => expect(run(0, e: 1, r: 1).i, closeTo(1 / 1.05, 1e-6)));
    test('тестерът за батерии намира вътрешното съпротивление', () {
      final e = CircuitEngine([
        vdc('B', 1, 0, 3.7, .08),
        dev('T', const BatteryTester(), [1, 0], {'I1': .1, 'I2': 1, 'f': 10}),
      ], 2);
      for (var i = 0; i < 400; i++) {
        e.step(5e-4);
      }
      expect((e.devs[1].s[0] - e.devs[1].s[1]) / .9, closeTo(.08, 1e-9));
    });
  });

  test('Мегаомметър: утечка 200 MΩ паралелно на капацитет', () {
    final c = [
      dev('M', const Megohmmeter(), [1, 0], {'U': 500, 'Ik': 1e-3}),
      res('R', 1, 0, 200e6),
      dev('C', const CapacitorModel(), [1, 0], {'C': 1e-8}),
    ];
    final s = dc(c, 2);
    expect(s.v[1] / -s.pins[0][0], closeTo(200e6, 1e5)); // паразитният 1 pS тежи 0,02 %
    final e = CircuitEngine(c, 2)..step(1e-9);
    e.ctx.first = true;
    for (var i = 0; i < 500; i++) {
      e.step(1e-5); // τ = 500 kΩ · 10 nF = 5 ms
    }
    expect(e.snapshot().v[1], closeTo(500 / 1.0025 * (1 - exp(-1.0025)), .1));
  });

  test('Декада: стойност, отклонение и резонансни паразити', () {
    final p = <String, double>{'k': 4, 'h': 7, 't': 2, 'o': 5, 'd': 3, 'δ': .001, 'Rc': .02, 'L': 5e-7, 'C': 5e-11, 'P': .5};
    expect(DecadeBox.nominal(p), closeTo(4725.3, 1e-9));
    expect(DecadeBox.maxCurrent(p), closeTo(sqrt(.5 / 1000), 1e-12));
    final d = [
      dev('S', VSourceModel(sineWave, acAmp: sineAmp), [1, 0], {'U': 1, 'f': 1e6}),
      dev('D', const DecadeBox(), [1, 0], p),
    ];
    final r = dc([
      vdc('B', 1, 0, 1),
      dev('D', const DecadeBox(), [1, 0], p),
    ], 2);
    expect(1 / r.pins[1][0], closeTo(4725.3 * 1.001 + .02, 1e-6));
    final a = solveAc(d, 2, 2 * pi * 1e6), y = a.pins[1][0], u = a.v[1];
    final w = 2 * pi * 1e6, rr = DecadeBox.actual(p), den = rr * rr + w * w * 25e-14;
    expect((y / u).re, closeTo(rr / den, 1e-9));
    expect((y / u).im, closeTo(-w * 5e-7 / den + w * 5e-11, 1e-9));
  });

  group('Гумел–Пун спрямо ngspice', () {
    const base = {'Is': 14e-15, 'β': 200.0, 'βr': 4.0, 'Ua': 100.0, 'Ikf': .2, 'Ise': 1e-14, 'ne': 1.5, 'τF': 4e-10, 'Cje': 2e-11, 'Cjc': 8e-12};
    for (final t in [300.15, 350.15]) {
      test('статични токове при $t K', () {
        final r = list('gp_$t');
        var k = 0;
        for (final vb in [.55, .65, .75, .82]) {
          for (final vc in [.1, 2.0, 20.0]) {
            final s = dc([
              vdc('C', 1, 0, vc),
              vdc('B', 2, 0, vb),
              dev('Q', const GummelPoon(), [1, 2, 0], {...base, 'T': t}),
            ], 3);
            // Нютоновият gmin и утечката 1 pS са под абсолютния допуск.
            expect(s.pins[2][0], closeTo(r[k], 2e-3 * r[k].abs() + 1e-10), reason: 'Ic $vb $vc');
            expect(s.pins[2][1], closeTo(r[k + 1], 2e-3 * r[k + 1].abs() + 1e-10), reason: 'Ib $vb $vc');
            k += 2;
          }
        }
      });
    }
  });

  test('Диод: запасен заряд и време на разсейване', () {
    // Ключът обръща тока: If = 10 mA → Ir; ts = τ·ln(1 + If/Ir).
    final p = {'Is': 1e-14, 'n': 1.0, 'Rs': .01, 'C0': 1e-15, 'φ': .75, 'm': .33, 'τt': 1e-6};
    final e = CircuitEngine([
      dev('S', VSourceModel((p, t) => t < 2e-5 ? 10 : -10), [1, 0], {'U': 10}),
      res('R', 1, 2, 1000),
      dev('D', const ChargeDiode(), [2, 0], p),
    ], 3)..solveDc();
    e.ctx.first = true;
    double? end;
    var charge = 0.0;
    for (var i = 0; i < 6000; i++) {
      e.step(5e-9);
      final s = e.snapshot();
      if (e.ctx.t > 2e-5 + 2e-9 && end == null) {
        charge -= s.pins[2][0] * 5e-9;
        if (s.v[2] < 0) end = e.ctx.t - 2e-5;
      }
    }
    final iF = (10 - .7185) / 1000, iR = (10 + .7) / 1000;
    expect(end!, closeTo(1e-6 * log(1 + iF / iR), 2e-8));
    expect(charge, closeTo(iR * end, .02 * iR * end));
  });

  group('MOSFET, подробен модел', () {
    const p = {'K': .5, 'Ut': 2.0, 'n': 1.4, 'λ': 0.0};
    test('подпраговият наклон е n·φ·ln10 на декада', () {
      final a = SmoothChannel.eval(p, 1.5, 5).$1, b = SmoothChannel.eval(p, 1.4, 5).$1;
      expect(.1 / (log(a / b) / ln10), closeTo(1.4 * .025852 * ln10, 2e-4));
    });
    test('силна инверсия: насищане и омична област', () {
      expect(SmoothChannel.eval(p, 5, 10).$1, closeTo(.5 / 2 / 1.4 * 9, 2e-3));
      expect(SmoothChannel.eval(p, 5, .5).$1, closeTo(.5 * (3 * .5 - 1.4 * .125), 1e-3));
    });
    test('производните са точни', () {
      for (final (g, d) in [(1.8, .1), (2.4, 3.0), (4.0, .5), (3.0, -.4)]) {
        final q = {...p, 'λ': .02};
        final (_, gm, gds) = SmoothChannel.eval(q, g, d);
        const h = 1e-6;
        expect(gm, closeTo((SmoothChannel.eval(q, g + h, d).$1 - SmoothChannel.eval(q, g - h, d).$1) / (2 * h), 1e-5 * gm.abs() + 1e-9));
        expect(gds, closeTo((SmoothChannel.eval(q, g, d + h).$1 - SmoothChannel.eval(q, g, d - h).$1) / (2 * h), 1e-5 * gds.abs() + 1e-7));
      }
    });
    test('вграденият диод провежда при обратно напрежение', () {
      final s = dc([
        vdc('B', 1, 0, -5),
        res('R', 1, 2, 100),
        dev('M', const DetailedMosfet(), [2, 0, 0], {...p, 'Cgs': 5e-10, 'Cgd': 5e-11, 'Cds': 2e-10, 'τt': 5e-8}),
      ], 3);
      expect(s.v[2], inInclusiveRange(-.75, -.55));
    });
    test('платото на Милер: Q = Cgd·ΔUds', () {
      final e = CircuitEngine([
        vdc('V', 1, 0, 24),
        res('RL', 1, 2, 24),
        dev('G', VSourceModel((p, t) => t < 1e-7 ? 0 : 10), [3, 0], {'U': 10}),
        res('RG', 3, 4, 100),
        dev('M', const DetailedMosfet(), [2, 4, 0], {...p, 'Cgs': 5e-10, 'Cgd': 5e-10, 'Cds': 1e-12, 'τt': 1e-9}),
      ], 5)..solveDc();
      e.ctx.first = true;
      var q = 0.0;
      for (var i = 0; i < 20000; i++) {
        e.step(1e-10);
        q += e.snapshot().pins[4][1] * 1e-10;
      }
      final s = e.snapshot();
      expect(q, closeTo(5e-10 * 10 + 5e-10 * (10 + 24 - s.v[2]), 2e-10));
    });
  });

  group('Реален операционен усилвател', () {
    const p = {'A0': 2e5, 'GBW': 1e6, 'SR': 5e5, 'Uos': 0.0, 'Ib': 0.0, 'Rin': 2e6, 'Ro': 75.0, 'Iq': 1.7e-3};
    List<Dev> follower(Dev source, [Map<String, double> q = const {}]) => [
      vdc('P', 3, 0, 15),
      vdc('N', 0, 4, 15),
      source,
      dev('A', const RealOpAmp(), [1, 2, 2, 3, 4], {...p, ...q}),
      res('R', 2, 0, 1e4),
    ];
    test('отместването се усилва 101 пъти', () {
      final s = dc([
        vdc('P', 3, 0, 15),
        vdc('N', 0, 4, 15),
        dev('A', const RealOpAmp(), [0, 1, 2, 3, 4], {...p, 'Uos': 1e-3}),
        res('R1', 1, 0, 100),
        res('R2', 1, 2, 1e4),
      ], 5);
      expect(s.v[2], closeTo(.101, 2e-4));
    });
    test('входният ток създава грешка Ib·R', () {
      final s = dc([
        vdc('P', 3, 0, 15),
        vdc('N', 0, 4, 15),
        dev('A', const RealOpAmp(), [1, 2, 2, 3, 4], {...p, 'Ib': 1e-7}),
        res('R1', 1, 0, 1e5),
      ], 5);
      expect(s.v[2], closeTo(-.01, 1e-5));
    });
    test('голям скок: скоростта е SR', () {
      final e = CircuitEngine(follower(dev('S', VSourceModel((p, t) => t < 1e-6 ? 0 : 5), [1, 0], {'U': 5})), 5)..solveDc();
      e.ctx.first = true;
      final v = <double>[];
      for (var i = 0; i < 1200; i++) {
        e.step(1e-8);
        v.add(e.snapshot().v[2]);
      }
      expect((v[700] - v[300]) / 4e-6, closeTo(5e5, 5e3));
      expect(v.last, closeTo(5, .1));
    });
    test('насищане на 1,5 V под захранването', () {
      final s = dc(follower(vdc('S', 1, 0, 20)), 5);
      expect(s.v[2], closeTo(13.5, .15));
    });
    test('честотна лента на повторител = GBW', () {
      final a = solveAc(follower(dev('S', VSourceModel(sineWave, acAmp: sineAmp), [1, 0], {'U': 1 / sqrt2, 'f': 1e6})), 5, 2 * pi * 1e6);
      expect(a.v[2].abs, closeTo(1 / sqrt2, .01));
    });
  });

  test('Насищане на бобината: ток спрямо ngspice и баланс на енергията', () {
    const p = {'L': .01, 'L∞': 5e-4, 'Isat': 1.0, 'r': .5};
    final e = CircuitEngine([
      vdc('B', 1, 0, 10),
      dev('L', const SaturableInductor(), [1, 0], p),
    ], 2);
    final want = list('sat_inductor');
    var given = 0.0, lost = 0.0, k = 0, last = 0.0;
    for (var i = 1; i <= 4000; i++) {
      e.step(5e-7);
      final j = e.snapshot().pins[1][0];
      given += 10 * (j + last) / 2 * 5e-7;
      lost += .5 * (j * j + last * last) / 2 * 5e-7;
      last = j;
      if (i % 800 == 0) expect(j, closeTo(want[k++], 3e-3 * want[k - 1] + 1e-4), reason: '$i');
    }
    expect(given - lost, closeTo(SaturableInductor.energy(p, last), 2e-3 * given));
  });

  group('Топлинна обратна връзка', () {
    const p = {'R': 100.0, 'αR': .0039, 'Rθ': 100.0, 'Cθ': .1, 'Ta': 25.0};
    test('установен режим: корен на квадратното уравнение', () {
      final s = dc([
        vdc('B', 1, 0, 10),
        dev('R', const ThermalResistor(), [1, 0], p),
      ], 2);
      // θ(1 + αθ) = Rθ·U²/R
      final th = (-1 + sqrt(1 + 4 * .0039 * 100)) / (2 * .0039);
      expect(s.x[s.x.length - 1], closeTo(th, 1e-5));
    });
    test('загряване без температурен коефициент: експонента', () {
      final e = CircuitEngine([
        vdc('B', 1, 0, 10),
        dev('R', const ThermalResistor(), [1, 0], {...p, 'αR': 0}),
      ], 2);
      for (var i = 0; i < 1000; i++) {
        e.step(.01);
      }
      expect(e.ctx.x.last, closeTo(100 * (1 - exp(-1)), .05));
    });
    test('отказ при Tmax: прекъсване и късо съединение', () {
      for (final f in [0.0, 1.0]) {
        final e = CircuitEngine([
          vdc('B', 1, 0, 20, 1),
          dev('R', const ThermalResistor(), [1, 0], {...p, 'αR': 0, 'Tmax': 125, 'fail': f}),
        ], 2);
        var at = 0.0;
        for (var i = 0; i < 2000; i++) {
          e.step(.01);
          if (e.devs[1].s[2] > 0 && at == 0) at = e.ctx.t;
        }
        final pw = pow(20 / 101, 2) * 100;
        expect(at, closeTo(-10 * log(1 - 100 / (pw * 100)), .03));
        expect(e.snapshot().pins[1][0], f == 0 ? lessThan(1e-7) : closeTo(20 / 1.01, 1e-3));
      }
    });
  });

  test('Електронен предпазител: ограничение, foldback, изключване с хистерезис', () {
    const p = {'Ron': .05, 'Im': 1.0, 'kf': .3, 'Uf': 12.0, 'Rθ': 60.0, 'τ': .01, 'Ta': 25.0, 'Tsd': 150.0, 'Th': 20.0};
    List<Dev> c(double r) => [
      vdc('B', 1, 0, 12),
      dev('F', const ElectronicFuse(), [1, 2], p),
      res('R', 2, 0, r),
    ];
    expect(dc(c(100), 3).pins[1][0], closeTo(12 / 100.05, 1e-8));
    final e = CircuitEngine(c(.01), 3);
    final temps = <double>[];
    var off = 0, prev = false;
    for (var i = 0; i < 40000; i++) {
      e.step(5e-6);
      temps.add(25 + e.devs[1].s[0]);
      final now = e.devs[1].s[1] > 0;
      if (now && !prev) off++;
      prev = now;
    }
    expect(e.devs[1].s[1] == 0 ? e.snapshot().pins[1][0] : .3, closeTo(.3, .01));
    expect(off, greaterThan(3));
    expect(temps.reduce(max), closeTo(150, .5));
    expect(temps.skip(temps.indexWhere((t) => t > 149.9)).reduce(min), closeTo(130, .5));
  });

  test('Реле: закъснение, отскоци, дъга и енергията ѝ', () {
    const p = {'L': .2, 'r': 120.0, 'Ion': .06, 'Ioff': .015, 'td': 5e-3, 'tr': 3e-3, 'tb': 8e-4, 'Ua': 14.0, 'tg': 1e-3, 'ra': 2.0, 'Ia': .4};
    final e = CircuitEngine([
      dev('S', VSourceModel((p, t) => t < .04 ? 12 : 0), [1, 0], {'U': 12}),
      dev('K', const MechanicalRelay(), [1, 0, 2, 3], p),
      vdc('B', 2, 0, 48),
      dev('L', const InductorModel(), [3, 0], {'L': .01, 'r': 24}),
    ], 4);
    final close = <double>[];
    var was = false, arc = false, arcEnd = 0.0, arcStart = 0.0;
    for (var i = 0; i < 80000; i++) {
      e.step(1e-6);
      final on = e.devs[1].s[5] > 0;
      if (on && !was) close.add(e.ctx.t);
      if (e.devs[1].s[4] != 0 && !arc && e.ctx.t > .04) arcStart = e.ctx.t;
      if (e.devs[1].s[4] == 0 && arc) arcEnd = e.ctx.t;
      arc = e.devs[1].s[4] != 0;
      was = on;
    }
    // Токът достига Ion след −τ·ln(1 − Ion·r/U).
    final t0 = -.2 / 120 * log(1 - .06 * 120 / 12);
    expect(close.length, 5);
    expect(close.first, closeTo(t0 + 5e-3, 3e-6));
    expect(close[1] - close.first, closeTo(8e-4, 3e-6));
    // Отпускане от 0,1 A до 15 mA, после разделяне.
    expect(arcStart, closeTo(.04 + .2 / 120 * log(.1 / .015) + 3e-3, 5e-6));
    // Без индуктивност дъгата би угаснала при Ua(t) = 48 − 26·Ia; бобината
    // удължава горенето с няколко времеконстанти L/R.
    final quasi = ((48 - 26 * .4) / 14 - 1) * 1e-3;
    expect(arcEnd - arcStart, inInclusiveRange(quasi, quasi + 3 * .01 / 26));
    // Отделената енергия надвишава запасената в бобината (LI²/2 при 2 A).
    expect(e.devs[1].s[6], greaterThan(.01 * 4 / 2));
    expect(e.snapshot().pins[1][2].abs(), lessThan(1e-9));
  });

  test('Локализиране на превключването: допуск 10⁻⁴ от стъпката', () {
    List<Dev> c() => [
      vdc('B', 1, 0, 12),
      dev('K', const RelayModel(), [1, 0, 2, 3, 0], {'L': .2, 'r': 120, 'Ion': .06, 'Ioff': .015}),
      vdc('V', 2, 0, 5),
      res('R', 3, 0, 10),
    ];
    final exact = -.2 / 120 * log(1 - .06 * 120 / 12);
    final e = CircuitEngine(c(), 4);
    for (var i = 0; i < 30; i++) {
      e.stepLocated(1e-4);
    }
    expect(e.events.length, 1);
    expect(e.events.first, closeTo(exact, 3e-6));
    expect(e.ctx.t, closeTo(3e-3, 1e-12));
    // Без локализиране моментът се закръгля до цяла стъпка.
    final f = CircuitEngine(c(), 4);
    double? at;
    for (var i = 0; i < 30; i++) {
      f.step(1e-4);
      if (f.devs[1].s[2] > 0) at ??= f.ctx.t;
    }
    expect((at! - exact).abs(), greaterThan((e.events.first - exact).abs()));
  });

  test('Компаратор върху синус: грешка на прехода под 1 µs при стъпка 100 µs', () {
    final e = CircuitEngine([
      dev('S', VSourceModel(sineWave), [1, 0], {'U': 1, 'f': 50}),
      vdc('R', 2, 0, .5),
      dev('C', const ComparatorModel(), [1, 2, 3], {'Uoh': 5, 'Uol': 0, 'Uh': 0, 'init': 0}),
      res('L', 3, 0, 1000),
    ], 4);
    for (var i = 0; i < 200; i++) {
      e.stepLocated(1e-4);
    }
    final a = asin(.5 / sqrt2) / (2 * pi * 50);
    expect(e.events.length, 2);
    expect(e.events[0], closeTo(a, 1e-7));
    expect(e.events[1], closeTo(.01 - a, 1e-7));
  });
}
