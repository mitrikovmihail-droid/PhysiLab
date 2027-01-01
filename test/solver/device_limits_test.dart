import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:physilab/circuit_solver/engine.dart';
import 'package:physilab/circuit_solver/semiconductors.dart';
import 'package:physilab/electronics/parts.dart';
import 'package:physilab/laboratory/acquisition.dart';

Dev item(String key, List<int> n, [Map<String, double> p = const {}]) {
  final t = PartLib.of(key);
  return Dev(key, t.model, {...t.defaults, ...p})..n = n;
}

void main() {
  test('F11: SCR positive gate sustains conduction below holding current', () {
    const model = ThyristorModel(bidirectional: false, gate: true);
    for (final ih in [0.099, 0.1]) {
      final d = Dev('scr', model, {'Igt': .0005, 'Ih': ih, 'Ron': .05})..n = [0, -1, 1];
      final c = Ctx(2);
      void at(double va, double vg) {
        c.x[0] = va;
        c.x[1] = vg;
        model.transition(c, d);
      }

      at(24, -.275);
      expect(d.s[0], 0, reason: 'negative gate does not trigger an SCR');
      at(24, .275);
      expect(d.s[0], 1);
      at(.904742762, .275);
      expect(d.s[0], 1, reason: 'positive gate sustains current below Ih');
      at(.904742762, 0);
      expect(d.s[0], 0, reason: 'gate removed, below Ih');
      at(24, .275);
      at(-1, .275);
      expect(d.s[0], 0, reason: 'reverse current turns SCR off even with positive gate');
    }
  });

  group('§23 · постояннотоков двигател', () {
    const k = .05, r = 2.0, j = 2e-5, b = 2e-5, la = 1e-3;
    ({CircuitEngine e, Dev m, Dev u}) rig(double load) {
      final m = item('motor', [0, -1], {'kφ': k, 'Ra': r, 'La': la, 'J': j, 'b': b, 'M': load}), u = item('vdc', [0, -1], {'U': 12});
      return (e: CircuitEngine([m, u], 2), m: m, u: u);
    }

    test('Блокиран вал, празен ход и товар срещу затворени формули', () {
      // Блокиран: M_товар > k·U/R, токът е U/R и цялата мощност е топлина.
      var x = rig(k * 12 / r * 1.01);
      var i = x.e.solveDc().pins[0][0];
      expect(i, closeTo(12 / r, 1e-9));
      expect(x.e.ctx.x[x.m.br + 1], 0);
      for (final load in [0.0, .01, .05, .2]) {
        x = rig(load);
        i = x.e.solveDc().pins[0][0];
        final w = x.e.ctx.x[x.m.br + 1];
        expect(w, closeTo((k * 12 / r - load) / (k * k / r + b), 1e-7));
        // Електрическа мощност = загуби в медта + триене + полезна.
        expect(12 * i, closeTo(i * i * r + b * w * w + load * w, 1e-8));
      }
    });

    test('Пуск, обръщане и спиране: енергиен баланс при намаляваща стъпка', () {
      double miss(int steps) {
        final x = rig(.02), h = .6 / steps;
        var elec = 0.0, loss = 0.0, lastP = 0.0, lastQ = 0.0;
        for (var n = 1; n <= steps; n++) {
          x.u.p['U'] = n * h < .2 ? 12 : (n * h < .4 ? -12 : 0);
          x.e.step(h);
          final i = x.e.snapshot().pins[0][0], w = x.e.ctx.x[x.m.br + 1];
          final p = x.u.p['U']! * i, q = i * i * r + b * w * w + .02 * w.abs();
          elec += (p + lastP) / 2 * h;
          loss += (q + lastQ) / 2 * h;
          lastP = p;
          lastQ = q;
        }
        final i = x.e.snapshot().pins[0][0], w = x.e.ctx.x[x.m.br + 1];
        expect(w, closeTo(0, 1e-6), reason: 'накъсо свързаният двигател спира');
        return (elec - loss - la * i * i / 2 - j * w * w / 2).abs() / elec;
      }

      final a = miss(3000), c = miss(12000);
      expect(a, lessThan(.02));
      expect(c, lessThan(a * .5));
    });

    test('Генераторен режим: завъртян ротор връща енергия', () {
      final x = rig(0);
      x.e.solveDc();
      x.e.ctx.first = true;
      x.u.p['U'] = 6;
      x.e.step(1e-3);
      x.e.step(1e-3);
      expect(x.e.snapshot().pins[0][0], lessThan(0), reason: 'e = kω > U, токът се обръща');
    });
  });

  group('§22 · контактор', () {
    test('Прагове по ток, хистерезис и закъснение не зависят от стъпката', () {
      for (final h in [1e-3, 5e-4, 2.5e-4]) {
        final d = item('contactor', [0, -1, 1, -1, 2, -1], {'td': .01, 'L': .01}), i = item('idc', [-1, 0], {'I': 0});
        final e = CircuitEngine([
          d,
          i,
          item('vdc', [3, -1], {'U': 5}),
          item('resistor', [3, 1]),
          item('resistor', [3, 2]),
        ], 5);
        final on = d['Ion'], off = on * d['k'];
        bool closed() => d.s[2] > .5;
        void hold(double a, double t) {
          i.p['I'] = a;
          for (var n = 0; n < (t / h).round(); n++) {
            e.step(h);
          }
        }

        hold(.999 * on, .05);
        expect(closed(), isFalse);
        hold(1.001 * on, .008);
        expect(closed(), isFalse, reason: 'още тече закъснението');
        hold(1.001 * on, .004);
        expect(closed(), isTrue, reason: 'h=$h');
        hold((on + off) / 2, .05);
        expect(closed(), isTrue, reason: 'между праговете състоянието се пази');
        // Прекъсване, по-кратко от закъснението, не отпуска котвата.
        hold(.5 * off, .006);
        hold(1.1 * on, .006);
        hold(.5 * off, .006);
        expect(closed(), isTrue);
        hold(.5 * off, .006);
        expect(closed(), isFalse);
      }
    });
  });

  group('§31 · защити при намаляване на стъпката', () {
    test('ДТЗ: времето до изключване клони към зададеното', () {
      for (final steps in [100, 400, 1600]) {
        final d = item('rcd', [0, 1, -1, 2]);
        final td = d['td'], h = td / steps;
        final e = CircuitEngine([
          d,
          item('vdc', [0, -1], {'U': 5}),
          item('resistor', [1, 2], {'R': 100}),
          item('resistor', [1, -1], {'R': 5 / (2 * d['Id'])}),
        ], 4);
        var t = 0.0;
        while (d.s[0] == 0 && t < 3 * td) {
          e.step(h);
          t += h;
        }
        expect(t, closeTo(td, 1.5 * h), reason: '$steps');
        final s = e.snapshot();
        expect(s.pins[0][0].abs(), lessThan(1e-8));
      }
    });

    test('GDT: праг, задържане и мъртво време', () {
      for (final h in [1e-5, 2.5e-6]) {
        final d = item('gdt', [0, -1]), u = item('vdc', [1, -1], {'U': 0});
        final e = CircuitEngine([
          d,
          u,
          item('resistor', [1, 0], {'R': 100}),
        ], 3);
        void at(double v, double t) {
          u.p['U'] = v;
          for (var n = 0; n < (t / h).round(); n++) {
            e.step(h);
          }
        }

        at(d['Ub'] * .999, 1e-4);
        expect(d.s[0], 0);
        at(-d['Ub'] * 1.001, 1e-4);
        expect(d.s[0], 1, reason: 'двуполярен елемент');
        at((100 + d['r']) * d['Ih'] * 1.01, 1e-4);
        expect(d.s[0], 1, reason: 'над тока на задържане');
        at((100 + d['r']) * d['Ih'] * .99, h);
        expect(d.s[0], 0);
        at(d['Ub'] * 1.1, d['td'] * .8);
        expect(d.s[0], 0, reason: 'още не е възстановен');
        at(d['Ub'] * 1.1, d['td'] * .3);
        expect(d.s[0], 1);
      }
    });
  });

  group('§26 · уредите натоварват веригата според входа си', () {
    test('Входно съпротивление при източник с 1 MΩ', () {
      for (final (id, r) in [('multimeter', 1e7), ('probe', 1e7), ('counter', 1e6), ('scope', 1e6), ('logic', 1e6), ('spectrum', 1e6)]) {
        final s = CircuitEngine([
          item(id, [0, -1], id == 'multimeter' ? {'mode': 0} : {}),
          item('vdc', [1, -1], {'U': 10}),
          item('resistor', [1, 0], {'R': 1e6}),
        ], 3).solveDc();
        expect(s.v[1], closeTo(10 * r / (r + 1e6), 1e-4), reason: id);
      }
      final amps = CircuitEngine([
        item('multimeter', [0, -1], {'mode': 1}),
        item('vdc', [1, -1], {'U': 1}),
        item('resistor', [1, 0], {'R': .9}),
      ], 3).solveDc();
      expect(amps.pins[0][0], closeTo(1, 1e-9), reason: 'шунт 0,1 Ω');
    });

    test('RMS, честота и спектър не зависят от гъстотата на пробите', () {
      final t = PartLib.of('multimeter');
      PartState st(double v) => PartState('PV', t, {...t.defaults, 'mode': 0}, [v, 0], [v / 1e7, -v / 1e7], const [], 0);
      for (final n in [512, 1024, 4096]) {
        // Цяло число периоди: DC 1,5 V и синус 2 V → RMS = √(2,25 + 2).
        final y = [for (var i = 0; i < n; i++) 1.5 + 2 * math.sin(2 * math.pi * 16 * i / n)];
        final a = Acquisition();
        for (final v in y) {
          a.capture(st(v));
        }
        final text = a.read(st(y.last), 1 / n);
        expect(text, contains('DC = 1,5 V'));
        expect(text, contains('RMS = 2,062 V'));
        expect(text, contains('AC RMS = 1,414 V'));
        expect(Acquisition.frequency(y, 1.5, 1 / n), closeTo(16, 2e-3));
        expect(Acquisition.spectrum(y)[16], closeTo(2, 1e-9));
      }
      // Извън обхвата уредът показва OL, а не число.
      final a = Acquisition()
        ..capture(st(150))
        ..capture(st(150));
      expect(a.read(st(150), 1e-3), 'OL');
      // Импулс, по-тесен от стъпката, не се измисля: без два фронта няма честота.
      expect(Acquisition.frequency([0, 0, 5, 0, 0, 0], 2.5, 1e-3), isNull);
    });
  });

  test('§22 · акумулатор: обратен ток, граници и един и същ заряд при h и h/4', () {
    double end(double h) {
      final cell = item('accumulator', [0, -1], {'Q': 36, 'z': .5});
      final e = CircuitEngine([
        cell,
        item('idc', [0, -1], {'I': .5}),
      ], 2);
      for (var n = 0; n < (10 / h).round(); n++) {
        e.step(h);
      }
      expect(e.snapshot().pins[0][0], closeTo(.5, 1e-9), reason: 'зареждане: токът влиза в +');
      return cell.s[0];
    }

    // 0,5 A · 10 s = 5 C от 36 C.
    for (final h in [.1, .025]) {
      expect(end(h), closeTo(.5 + 5 / 36, 1e-9));
    }
  });
}
