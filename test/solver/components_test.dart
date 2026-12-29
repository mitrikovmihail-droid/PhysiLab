import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:physilab/circuit_solver/engine.dart';
import 'package:physilab/electronics/circuit_sim.dart';
import 'package:physilab/electronics/parts.dart';
import 'package:physilab/electronics/schematic.dart';
import 'package:physilab/electronics/sp_layout.dart';

/// Поведение на компонентите спрямо аналитични стойности.
class Rig {
  Rig(this.s, [double? stop, int steps = 2000]) : sim = CircuitSim(s) {
    run = stop == null ? [sim.dc()] : sim.transient(TranSetup(stop, steps: steps));
  }
  final Schematic s;
  final CircuitSim sim;
  late final List<Snapshot> run;
  PartState at(String id, [int i = -1]) => sim.stateOf(id, run[i < 0 ? run.length - 1 : i]);
  double i(String id) => at(id).cur;
  double u(String id) => at(id).u;
}

El e(String id, String type, [Map<String, double> p = const {}]) => El(id, type, p);
const vt = 1.380649e-23 * 300 / 1.602176634e-19;

void main() {
  group('Преходни процеси', () {
    test('RC зареждане: u = U(1 − e^(−t/RC))', () {
      final x = Rig(
        loop(
          Ser([
            r('R', 1000),
            e('C', 'capacitor', {'C': 1e-6}),
          ]),
          p: {'U': 10},
        ),
        5e-3,
      );
      for (final k in [200, 400, 1000, 2000]) {
        final t = x.run[k].t;
        expect(x.at('C', k).u, closeTo(10 * (1 - math.exp(-t / 1e-3)), 2e-4));
      }
    });
    test('RL включване: i = U/R(1 − e^(−tR/L))', () {
      final x = Rig(
        loop(
          Ser([
            r('R', 10),
            e('L', 'inductor', {'L': .1, 'r': 0}),
          ]),
          p: {'U': 10},
        ),
        .05,
      );
      for (final k in [200, 400, 2000]) {
        expect(x.at('L', k).cur, closeTo(1 - math.exp(-x.run[k].t / .01), 2e-5));
      }
    });
    test('RLC: затихващи трептения по аналитичното решение', () {
      const rr = 20.0, l = .1, c = 1e-6;
      final x = Rig(
        loop(
          Ser([
            r('R', rr),
            e('L', 'inductor', {'L': l, 'r': 0}),
            e('C', 'capacitor', {'C': c}),
          ]),
          p: {'U': 10},
        ),
        .01,
        8000,
      );
      const a = rr / (2 * l);
      final w = math.sqrt(1 / (l * c) - a * a);
      for (final k in [500, 2000, 8000]) {
        final t = x.run[k].t;
        expect(x.at('C', k).u, closeTo(10 * (1 - math.exp(-a * t) * (math.cos(w * t) + a / w * math.sin(w * t))), .01));
      }
    });
    test('Запазване на енергията: източник = резистор + кондензатор', () {
      final x = Rig(
        loop(
          Ser([
            r('R', 1000),
            e('C', 'capacitor', {'C': 1e-6}),
          ]),
          p: {'U': 10},
        ),
        1e-2,
        4000,
      );
      var src = 0.0, heat = 0.0;
      for (var k = 1; k < x.run.length; k++) {
        final dt = x.run[k].t - x.run[k - 1].t;
        double p(String id, int j) => x.at(id, j).u * x.at(id, j).cur;
        src -= (p('U', k) + p('U', k - 1)) / 2 * dt;
        heat += (p('R', k) + p('R', k - 1)) / 2 * dt;
      }
      expect(src, closeTo(1e-4, 1e-7));
      expect(heat, closeTo(5e-5, 1e-7));
    });
  });

  group('Полупроводници', () {
    test('Диод: уравнението на Шокли и запушване при обратно свързване', () {
      final x = Rig(loop(Ser([r('R', 1000), e('D', 'diode')]), p: {'U': 5}));
      final d = x.at('D');
      expect(d.cur, closeTo(d.p['Is']! * (math.exp((d.u - d.cur * d.p['Rs']!) / (d.p['n']! * vt)) - 1), 1e-9));
      final b = Rig(loop(Ser([r('R', 1000), const El('D', 'diode', {}, true)]), p: {'U': 5}));
      expect(b.i('D').abs(), lessThan(1e-8));
      expect(b.u('R').abs(), lessThan(1e-5));
    });
    test('Ценеров диод стабилизира при промяна на входа', () {
      double u(double v) => -Rig(
        loop(
          Ser([
            r('R', 500),
            const El('D', 'zener', {'Uz': 5.1, 'Rs': .5}, true),
          ]),
          p: {'U': v},
        ),
      ).u('D');
      expect(u(9), closeTo(5.1, .03));
      // Два тока през стабилитрона: Δu = 2·Uт·ln(i₂/i₁) + Rs·Δi.
      final i1 = (9 - u(9)) / 500, i2 = (12 - u(12)) / 500;
      expect(u(12) - u(9), closeTo(2 * vt * math.log(i2 / i1) + .5 * (i2 - i1), 1e-4));
      expect((u(12) - u(9)) / 3, lessThan(.02), reason: 'промяната на входа се потиска над 50 пъти');
      expect(u(3), closeTo(3, .001), reason: 'под Uz не пробива');
    });
    test('Светодиод: по-голям ток – по-голяма яркост, обратно – не свети', () {
      double i(double rr) => Rig(loop(Ser([r('R', rr), e('D', 'led')]), p: {'U': 5})).i('D');
      expect(i(150), greaterThan(i(300)));
      expect(i(300), greaterThan(i(1000)));
      expect(Rig(loop(Ser([r('R', 300), const El('D', 'led', {}, true)]), p: {'U': 5})).i('D').abs(), lessThan(1e-9));
    });
    Schematic bjt(String t, double ub, double rc) {
      final n = t == 'npn', k = n ? 1.0 : -1.0;
      return Schematic()
        ..add('Q', t, 10, 6)
        ..add('RC', 'resistor', 11, 1, rot: 1, p: {'R': rc})
        ..add('RB', 'resistor', 5, 6, p: {'R': 1e4})
        ..add('UB', 'vdc', 1, 9, rot: 1, p: {'U': k * ub})
        ..add('UC', 'vdc', 16, 4, rot: 1, p: {'U': k * 12})
        ..add('G', 'gnd', 11, 12)
        ..wire('1,7 1,6 3,6')
        ..wire('7,6 8,6')
        ..wire('11,3 11,4')
        ..wire('11,-1 16,-1 16,2')
        ..wire('11,8 11,12')
        ..wire('1,11 1,12 11,12')
        ..wire('16,6 16,12 11,12');
    }

    test('NPN и PNP: активен режим Ic = β·Ib, огледални токове', () {
      final a = Rig(bjt('npn', 2, 300)).at('Q'), b = Rig(bjt('pnp', 2, 300)).at('Q');
      expect(a.i[0] / a.i[1], closeTo(a.p['β']!, a.p['β']! * .01));
      for (var k = 0; k < 3; k++) {
        expect(b.i[k], closeTo(-a.i[k], a.i[k].abs() * .02));
      }
      expect(a.i[0] + a.i[1] + a.i[2], closeTo(0, 1e-15));
    });
    test('BJT: насищане и запушване', () {
      final sat = Rig(bjt('npn', 5, 10000)).at('Q');
      expect(sat.v[0] - sat.v[2], lessThan(.2));
      expect(sat.i[0] / sat.i[1], lessThan(10));
      final off = Rig(bjt('npn', 0, 1000)).at('Q');
      expect(off.i[0].abs(), lessThan(1e-9));
    });
    Schematic fet(String t, double ug, double ud, [Map<String, double> p = const {}]) => Schematic()
      ..add('Q', t, 10, 6, p: p)
      ..add('UG', 'vdc', 4, 8, rot: 1, p: {'U': ug})
      ..add('UD', 'vdc', 16, 6, rot: 1, p: {'U': ud})
      ..add('G', 'gnd', 11, 12)
      ..wire('4,6 8,6')
      ..wire('11,4 11,3 16,3 16,4')
      ..wire('11,8 11,12')
      ..wire('4,10 4,12 11,12')
      ..wire('16,8 16,12 11,12');
    test('MOSFET: квадратичен закон, линейна област, запушване', () {
      const p = {'Ut': 2.0, 'K': .2, 'λ': 0.0};
      expect(Rig(fet('nmos', 4, 10, p)).at('Q').i[0], closeTo(.4, 1e-6));
      expect(Rig(fet('nmos', 4, 1, p)).at('Q').i[0], closeTo(.2 * (2 * 1 - .5), 1e-6));
      expect(Rig(fet('nmos', 1.9, 10, p)).at('Q').i[0].abs(), lessThan(1e-8));
      expect(Rig(fet('pmos', -4, -10, p)).at('Q').i[0], closeTo(-.4, 1e-6));
      expect(Rig(fet('nmos', 4, 10, p)).at('Q').i[1], 0, reason: 'гейтът не тегли постоянен ток');
    });
    test('JFET: Id = Idss(1 − Ugs/Up)²', () {
      const p = {'Idss': .01, 'Up': -4.0, 'λ': 0.0};
      expect(Rig(fet('njfet', 0, 12, p)).at('Q').i[0], closeTo(.01, 1e-7));
      expect(Rig(fet('njfet', -2, 12, p)).at('Q').i[0], closeTo(.0025, 1e-7));
      expect(Rig(fet('njfet', -5, 12, p)).at('Q').i[0].abs(), lessThan(1e-8));
    });

    Schematic thy(String t, {required String type, required Map<String, double> src, Map<String, double> gate = const {}}) => Schematic()
      ..add('VS', t, 10, 4)
      ..add('R', 'resistor', 5, 4, p: {'R': 100})
      ..add('U', type, 1, 8, rot: 1, p: src)
      ..add('RG', 'resistor', 11, 8, rot: 1, p: {'R': 100})
      ..add('UG', 'pulse', 11, 12, rot: 1, p: {'U': 5, 'f': 10, 'D': .05, 'td': 0, ...gate})
      ..add('G', 'gnd', 14, 15)
      ..wire('1,6 1,4 3,4')
      ..wire('7,4 8,4')
      ..wire('12,4 14,4 14,15')
      ..wire('1,10 1,15 14,15')
      ..wire('11,14 11,15');
    test('Тиристор: отпушва се от импулс, остава отпушен и гасне при i < Ih', () {
      final x = Rig(thy('scr', type: 'vdc', src: {'U': 12}, gate: {'td': .01}), .05, 5000);
      expect(x.at('VS', 500).i[0].abs(), lessThan(1e-5), reason: 'преди импулса е запушен');
      expect(x.at('VS', 5000).i[0], closeTo((12 - .9) / 100, .002), reason: 'след импулса (5 ms) остава отпушен');
      // При синусоида проводи само до края на положителния полупериод.
      final y = Rig(thy('scr', type: 'vac', src: {'U': 24, 'f': 50, 'φ': 0}, gate: {'td': .003, 'f': 1, 'D': .001}), .05, 5000);
      expect(y.at('VS', 500).i[0], greaterThan(.2));
      expect(y.at('VS', 1500).i[0].abs(), lessThan(1e-4));
      expect(y.at('VS', 2500).i[0].abs(), lessThan(1e-4), reason: 'без нов импулс не се отпушва');
    });
    test('Триак проводи и в двете посоки', () {
      final x = Rig(thy('triac', type: 'vac', src: {'U': 24, 'f': 50, 'φ': 0}, gate: {'f': 100, 'D': .3, 'td': .003}), .04, 4000);
      expect(x.at('VS', 500).i[0], greaterThan(.2));
      expect(x.at('VS', 1500).i[0], lessThan(-.2));
    });
    test('Диак: пробив едва над Ubo', () {
      double i(double u) => Rig(
        loop(
          Ser([
            r('R', 1000),
            e('D', 'diac', {'Ubo': 32}),
          ]),
          p: {'U': u},
        ),
        1e-3,
        100,
      ).i('D');
      expect(i(30).abs(), lessThan(1e-5));
      expect(i(36), closeTo((36 - .9) / 1000, 1e-3));
    });
  });

  group('Ключове, защита и релета', () {
    test('Предпазител: изгаря след t = I²t/(I² − Iн²), при номинален ток – не', () {
      final p = {'In': 1.0, 'I2t': .3, 'Rf': .05};
      final s = loop(Ser([e('F', 'fuse', p), r('R', 4.95)]), p: {'U': 10});
      final x = Rig(s, .3, 3000);
      final k = x.run.indexWhere((q) => x.sim.stateOf('F', q).cur.abs() < 1e-6);
      expect(x.run[k].t, closeTo(.3 / (4 - 1), 5e-4));
      expect(x.i('F').abs(), lessThan(1e-6), reason: 'остава изгорял');
      final y = Rig(loop(Ser([e('F', 'fuse', p), r('R', 9.95)]), p: {'U': 10}), 5, 1000);
      expect(y.i('F'), closeTo(1, 1e-3));
    });
    test('Автоматичен прекъсвач: мигновено при късо, бавно при претоварване', () {
      final p = {'In': 1.0, 'm': 5.0, 'I2t': 3.0, 'Rf': .01};
      double off(double rr) {
        final x = Rig(loop(Ser([e('Q', 'breaker', p), r('R', rr)]), p: {'U': 10}), 2, 4000);
        final k = x.run.indexWhere((q) => x.sim.stateOf('Q', q).cur.abs() < 1e-6);
        return k < 0 ? double.infinity : x.run[k].t;
      }

      expect(off(.99), lessThan(2e-3));
      expect(off(4.99), closeTo(3 / (4 - 1), .01));
      expect(off(19.99), double.infinity);
    });
    test('Реле: задейства при Ion, пуска при Ioff (хистерезис)', () {
      Schematic s(double u) => Schematic()
        ..add('K', 'relay', 10, 6, p: {'L': .2, 'r': 100, 'Ion': .06, 'Ioff': .02})
        ..add('U', 'vdc', 3, 6, rot: 1, p: {'U': u})
        ..add('UL', 'vdc', 20, 6, rot: 1, p: {'U': 10})
        ..add('RA', 'resistor', 16, 2, p: {'R': 10})
        ..add('RB', 'resistor', 16, 0, p: {'R': 10})
        ..wire('3,4 7,4')
        ..wire('3,8 7,8')
        ..wire('13,4 13,2 14,2')
        ..wire('11,4 11,0 14,0')
        ..wire('18,2 20,2')
        ..wire('18,0 20,0 20,2 20,4')
        ..wire('12,8 20,8');
      final on = Rig(s(12), .05), off = Rig(s(5), .05);
      expect(on.i('RA').abs(), closeTo(10 / 10.02, 1e-4), reason: 'контакт 20 mΩ');
      expect(on.i('RB').abs(), lessThan(1e-6));
      expect(off.i('RA').abs(), lessThan(1e-6));
      expect(off.i('RB').abs(), closeTo(10 / 10.02, 1e-4));
      // Моментът на задействане: i = U/r(1 − e^(−t r/L)) = Ion.
      final k = on.run.indexWhere((q) => on.sim.stateOf('RA', q).cur.abs() > .5);
      expect(on.run[k].t, closeTo(-.2 / 100 * math.log(1 - .06 / .12), 6e-5));
    });
    test('ШИМ: средното напрежение е D·U', () {
      final x = Rig(
        loop(
          Ser([
            e('S', 'pwm', {'f': 1000, 'D': .3}),
            r('R', 100),
          ]),
          p: {'U': 10},
        ),
        .01,
        10000,
      );
      final m = x.run.skip(1).fold(0.0, (a, q) => a + x.sim.stateOf('R', q).u) / 10000;
      expect(m, closeTo(3, .02));
    });
  });

  group('Товари', () {
    test('Крушка: номинална мощност при Un и пусков ток', () {
      final x = Rig(loop(e('HL', 'lamp', {'Un': 12, 'Pn': 6, 'τ': .05}), p: {'U': 12}));
      expect(x.i('HL'), closeTo(.5, 1e-3));
      final y = Rig(loop(e('HL', 'lamp', {'Un': 12, 'Pn': 6, 'τ': .05}), p: {'U': 12}), 1, 4000);
      final cold = y.at('HL', 0).cur, hot = y.i('HL');
      expect(cold / hot, closeTo(math.pow(2700 / 293.15, 1.2), 1), reason: 'студената жичка е ≈14 пъти по-нискоомна');
      expect(hot, closeTo(.5, .005));
      // При половин напрежение токът е повече от половината – нелинеен товар.
      final h = Rig(loop(e('HL', 'lamp', {'Un': 12, 'Pn': 6}), p: {'U': 6})).i('HL');
      expect(h, inInclusiveRange(.27, .4));
    });
    test('Двигател: установен режим и пусков ток', () {
      const p = {'kφ': .05, 'Ra': 2.0, 'La': 1e-3, 'J': 2e-5, 'b': 2e-5, 'M': .02};
      // k·i = b·ω + M;  U = R·i + k·ω.
      const w = (12 * .05 / 2 - .02) / (.05 * .05 / 2 + 2e-5), i = (2e-5 * w + .02) / .05;
      final x = Rig(loop(e('M', 'motor', p), p: {'U': 12}));
      expect(x.at('M').x[1], closeTo(w, 1e-6));
      expect(x.i('M'), closeTo(i, 1e-9));
      final y = Rig(loop(e('M', 'motor', p), p: {'U': 12}), .3, 6000);
      expect(y.at('M').x[1], closeTo(w, w * 1e-3));
      expect(y.run.map((q) => y.sim.stateOf('M', q).cur).reduce(math.max), greaterThan(5), reason: 'пусковият ток ≈ U/R');
      // Недостатъчен момент: роторът стои, токът е U/R.
      final z = Rig(loop(e('M', 'motor', {...p, 'M': .4}), p: {'U': 12}));
      expect(z.at('M').x[1], 0);
      expect(z.i('M'), closeTo(6, 1e-9));
    });
  });

  group('Аналогови', () {
    Schematic amp({required double ra, required double rb, required double uin, double us = 15}) => Schematic()
      ..add('DA', 'opamp', 12, 6, p: {'Us': us})
      ..add('UI', 'vdc', 2, 9, rot: 1, p: {'U': uin})
      ..add('R1', 'resistor', 5, 5, p: {'R': ra})
      ..add('R2', 'resistor', 12, 1, p: {'R': rb})
      ..add('G', 'gnd', 9, 12)
      ..add('RL', 'resistor', 17, 9, rot: 1, p: {'R': 1e4})
      ..wire('2,7 2,5 3,5')
      ..wire('7,5 9,5')
      ..wire('8,5 8,1 10,1')
      ..wire('14,1 17,1 17,6')
      ..wire('15,6 17,6 17,7')
      ..wire('9,7 9,12')
      ..wire('2,11 2,12 9,12')
      ..wire('17,11 17,12 9,12');
    test('Инвертиращ усилвател: −R2/R1 и насищане', () {
      final x = Rig(amp(ra: 1e3, rb: 1e4, uin: .5));
      expect(x.at('DA').v[2], closeTo(-5, 1e-3));
      expect(x.at('DA').v[1].abs(), lessThan(1e-3), reason: 'виртуална маса');
      expect(Rig(amp(ra: 1e3, rb: 1e4, uin: 3)).at('DA').v[2], closeTo(-13.5, 1e-9));
    });
    test('Компаратор с хистерезис', () {
      Schematic s(double u, double init) => Schematic()
        ..add('DA', 'comparator', 12, 6, p: {'Uoh': 5, 'Uol': 0, 'Uh': .2, 'init': init})
        ..add('UI', 'vdc', 6, 9, rot: 1, p: {'U': u})
        ..add('G', 'gnd', 9, 12)
        ..add('R', 'resistor', 17, 9, rot: 1, p: {'R': 1e4})
        ..wire('6,7 9,7')
        ..wire('9,5 8,5 8,12 9,12')
        ..wire('15,6 17,6 17,7')
        ..wire('6,11 6,12 8,12')
        ..wire('9,12 17,12 17,11');
      double out(double u, double init) => Rig(s(u, init), 1e-3, 50).u('R');
      expect([out(.05, 1), out(.05, 0), out(-.05, 1), out(-.05, 0)], [5, 0, 5, 0].map((v) => closeTo(v, 1e-9)));
      expect([out(.15, 0), out(-.15, 1)], [5, 0].map((v) => closeTo(v, 1e-9)));
    });
    test('Стабилизатор: 5 V при достатъчен вход, Uвх − Udo под него', () {
      Schematic s(double u) => Schematic()
        ..add('DA', 'regulator', 8, 4, p: {'Un': 5, 'Udo': 2})
        ..add('U', 'vdc', 2, 7, rot: 1, p: {'U': u})
        ..add('R', 'resistor', 14, 7, rot: 1, p: {'R': 50})
        ..add('G', 'gnd', 8, 10)
        ..wire('2,5 2,4 5,4')
        ..wire('11,4 14,4 14,5')
        ..wire('8,6 8,10')
        ..wire('2,9 2,10 8,10')
        ..wire('14,9 14,10 8,10');
      expect(Rig(s(12)).u('R'), closeTo(5, 1e-6));
      expect(Rig(s(8)).u('R'), closeTo(5, 1e-6));
      expect(Rig(s(6)).u('R'), closeTo(4, 1e-6));
      expect(-Rig(s(12)).i('U'), closeTo(.1 + 12 / 2000, 1e-3), reason: 'входният ток е изходният + собствена консумация');
    });
    test('Таймер 555: период 0,693(R1 + 2R2)C', () {
      final s = Schematic()
        ..add('DA', 'ne555', 12, 8)
        ..add('U', 'vdc', 0, 8, rot: 1, p: {'U': 9})
        ..add('R1', 'resistor', 5, 3, rot: 1, p: {'R': 10000})
        ..add('R2', 'resistor', 5, 8, rot: 1, p: {'R': 47000})
        ..add('C', 'capacitor', 5, 13, rot: 1, p: {'C': 1e-7})
        ..add('RL', 'resistor', 19, 11, rot: 1, p: {'R': 1e4})
        ..add('G', 'gnd', 12, 16)
        ..wire('0,6 0,1 5,1')
        ..wire('5,1 12,1 12,4')
        ..wire('5,5 5,6')
        ..wire('5,6 8,6')
        ..wire('5,10 5,11')
        ..wire('5,10 8,10')
        ..wire('8,10 8,8')
        ..wire('16,8 19,8 19,9')
        ..wire('12,12 12,16')
        ..wire('0,10 0,16 5,16 5,15')
        ..wire('5,16 12,16')
        ..wire('19,13 19,16 12,16');
      final x = Rig(s, .05, 20000);
      final rise = <double>[];
      for (var k = 1; k < x.run.length; k++) {
        if (x.at('RL', k - 1).u < 4 && x.at('RL', k).u >= 4) rise.add(x.run[k].t);
      }
      final period = (rise.last - rise[1]) / (rise.length - 2);
      expect(period, closeTo(math.ln2 * (10000 + 2 * 47000) * 1e-7, 3e-5));
    });
    test('Трансформатор: отношение на навивките и пренесено съпротивление', () {
      final s = Schematic()
        ..add('T', 'transformer', 10, 6, p: {'N1': 1000, 'N2': 100, 'L1': 100, 'k': .999999, 'r1': 1e-6, 'r2': 1e-6})
        ..add('U', 'vac', 3, 6, rot: 1, p: {'U': 230, 'f': 50, 'φ': 0})
        ..add('R', 'resistor', 17, 6, rot: 1, p: {'R': 10})
        ..wire('3,4 8,4')
        ..wire('3,8 8,8')
        ..wire('12,4 17,4')
        ..wire('12,8 17,8');
      final sim = CircuitSim(s), a = sim.ac();
      final v = a.v[sim.devs[2].n[0] + 1] - a.v[sim.devs[2].n[1] + 1];
      expect(v.abs / math.sqrt2, closeTo(23, .01));
    });
    test('Автотрансформатор: напрежението на отвода е пропорционално на навивките', () {
      final s = Schematic()
        ..add('T', 'autotransformer', 8, 6)
        ..add('U', 'vac', 8, 12, p: {'U': 100, 'f': 50, 'φ': 0})
        ..add('V', 'voltmeter', 13, 4)
        ..wire('6,6 6,12')
        ..wire('10,6 15,6 15,12 10,12')
        ..wire('8,4 11,4')
        ..wire('15,4 15,6');
      final sim = CircuitSim(s), a = sim.ac(), d = sim.devs[0];
      final n = d['N2'] / d['N1'];
      final v = a.v[d.n[1] + 1] - a.v[d.n[2] + 1];
      expect(v.abs / math.sqrt2, closeTo(100 * n, 1));
    });
  });

  group('Нелинейни съпротивления', () {
    test('Термистори, фоторезистор и варистор', () {
      double rr(String t, Map<String, double> p) {
        final x = Rig(loop(e('X', t, p), p: {'U': 1}));
        return 1 / x.i('X');
      }

      expect(rr('ntc', {'R': 1e4, 'β': 3950, 'T': 25}), closeTo(1e4, 1e-3));
      expect(rr('ntc', {'R': 1e4, 'β': 3950, 'T': 50}), closeTo(1e4 * math.exp(3950 * (1 / 323.15 - 1 / 298.15)), 1e-3));
      expect(rr('ptc', {'R': 1000, 'T': 100}), greaterThan(rr('ptc', {'R': 1000, 'T': 25})));
      expect(rr('ldr', {'R': 1e4, 'E': 1000, 'γ': .7}), closeTo(1e4 * math.pow(100, -.7), 1e-3));
      double mov(double u) => Rig(
        loop(
          Ser([
            r('R', 10),
            e('X', 'varistor', {'U1': 30, 'α': 25}),
          ]),
          p: {'U': u},
        ),
      ).i('X');
      expect(mov(20), lessThan(1e-6));
      expect(mov(60), greaterThan(1));
    });
    test('Потенциометър: ненатоварен делител k·U', () {
      for (final k in [.1, .5, .8]) {
        final s = Schematic()
          ..add('P', 'pot', 6, 6, p: {'R': 1000, 'k': k})
          ..add('U', 'vdc', 6, 10, p: {'U': 10})
          ..add('V', 'voltmeter', 11, 4)
          ..wire('4,6 4,10')
          ..wire('8,6 13,6 13,10 8,10')
          ..wire('6,4 9,4')
          ..wire('13,4 13,6');
        expect(Rig(s).u('V'), closeTo(10 * k, 1e-4));
      }
    });
  });

  group('Диагностика на невъзможни схеми', () {
    CircuitFault fault(Schematic s) {
      try {
        CircuitSim(s).dc();
      } on CircuitError catch (e) {
        return e.fault;
      }
      fail('очакваше се грешка');
    }

    test('празна схема, късо съединение и противоречиви източници', () {
      expect(fault(Schematic()), CircuitFault.empty);
      final short = Schematic()
        ..add('U', 'vdc', 5, 5, p: {'U': 5})
        ..wire('3,5 3,2 7,2 7,5');
      expect(fault(short), isNot(CircuitFault.empty));
      final fight = Schematic()
        ..add('U1', 'vdc', 5, 5, p: {'U': 5})
        ..add('U2', 'vdc', 5, 2, p: {'U': 9})
        ..wire('3,5 3,2')
        ..wire('7,5 7,2');
      expect(fault(fight), isNot(CircuitFault.empty));
    });
  });
}
