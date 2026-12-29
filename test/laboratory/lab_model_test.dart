import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:physilab/electronics/parts.dart';
import 'package:physilab/electronics/schematic.dart';
import 'package:physilab/electronics/topology.dart';
import 'package:physilab/laboratory/lab_model.dart';
import 'package:physilab/laboratory/router.dart';

/// Батерия + резистор + компонент, сглобени само през интерфейса на модела.
LabModel series(String type, {double u = 9, double r = 100}) {
  final m = LabModel();
  final v = m.addPart('vdc', const GP(0, 0)), a = m.addPart('resistor', const GP(0, -6)), b = m.addPart(type, const GP(8, -6));
  m
    ..setParam(v.id, 'U', u)
    ..setParam(a.id, 'R', r)
    ..connect(v.pin(0), a.pin(0))
    ..connect(a.pin(1), b.pin(0))
    ..connect(b.pin(1), v.pin(1));
  return m;
}

void run(LabModel m, double s) {
  for (var i = 0; i < (s * 60).round(); i++) {
    m.advance(1 / 60, budgetMs: 1e9);
  }
}

double current(LabModel m, String id) => m.live!.sim.stateOf(id, m.snap!).cur;
double voltage(LabModel m, String id) => m.live!.sim.stateOf(id, m.snap!).u;

void main() {
  group('Прокарване на проводници', () {
    test('ортогонален път, който не минава през чужди изводи и тела', () {
      final s = Schematic()
        ..add('R1', 'resistor', 0, 0)
        ..add('R2', 'resistor', 8, 0)
        ..add('R3', 'resistor', 16, 0);
      final p = WireRouter(s).route(s.part('R1').pin(1), s.part('R3').pin(0));
      expect(p.first, s.part('R1').pin(1));
      expect(p.last, s.part('R3').pin(0));
      for (var i = 0; i + 1 < p.length; i++) {
        expect(p[i].x == p[i + 1].x || p[i].y == p[i + 1].y, isTrue);
        for (final g in s.part('R2').pinPoints) {
          expect(WireRouter.on(g, p[i], p[i + 1]), isFalse, reason: 'минава през R2');
        }
      }
    });

    test('нов проводник не създава случайна връзка с чужд възел', () {
      final m = LabModel();
      final parts = [for (var i = 0; i < 6; i++) m.addPart('resistor', GP((i % 3) * 7, (i ~/ 3) * 6))];
      m.connect(parts[0].pin(1), parts[5].pin(0));
      final t = Topology(m.sch);
      final a = t.nodeAt[parts[0].pin(1)]!;
      expect(t.nodeAt[parts[5].pin(0)], a);
      for (final p in parts) {
        for (final g in p.pinPoints) {
          if (g != parts[0].pin(1) && g != parts[5].pin(0)) expect(t.nodeAt[g], isNot(a));
        }
      }
    });
  });

  group('Редактиране', () {
    test('поставените компоненти не се застъпват', () {
      final m = LabModel();
      for (final t in PartLib.all.keys) {
        m.addPart(t, const GP(0, 0));
      }
      final cells = <GP, String>{};
      for (final p in m.sch.parts) {
        for (final g in p.pinPoints) {
          expect(cells.containsKey(g), isFalse, reason: '${p.id} / ${cells[g]}');
          cells[g] = p.id;
        }
      }
    });

    test('преместване и завъртане запазват електрическите връзки', () {
      final m = series('resistor');
      List<int> nodes() {
        final t = Topology(m.sch);
        return [
          for (final p in m.sch.parts)
            for (final g in p.pinPoints) t.nodeAt[g]!,
        ];
      }

      // Сравнява се кои изводи са свързани помежду си, а не номерата.
      String shape(List<int> n) => [for (final a in n) n.indexOf(a)].join(',');
      final before = shape(nodes());
      for (final (dx, dy) in [(3, 2), (-7, 5), (0, -9), (14, 1), (-4, -4)]) {
        for (final id in ['R1', 'R2', m.sch.parts.first.id]) {
          m
            ..beginMove(id)
            ..moveBy(dx ~/ 2, dy ~/ 2)
            ..moveBy(dx, dy)
            ..endMove();
          expect(shape(nodes()), before, reason: '$id → $dx,$dy');
          m.select(id);
          m.rotate();
          expect(shape(nodes()), before, reason: '$id завъртян');
        }
      }
    });

    test('допиращи се изводи се разделят с нов проводник при преместване', () {
      final s = Schematic()
        ..add('R1', 'resistor', 0, 0)
        ..add('R2', 'resistor', 4, 0);
      final m = LabModel(initial: s)
        ..beginMove('R2')
        ..moveBy(5, 3)
        ..endMove();
      final t = Topology(m.sch);
      expect(t.nodeAt[m.sch.part('R1').pin(1)], t.nodeAt[m.sch.part('R2').pin(0)]);
    });

    test('отмяна и връщане', () {
      final m = series('resistor');
      final full = jsonEncode(m.sch.toJson());
      var n = 0;
      while (m.canUndo) {
        m.undo();
        n++;
      }
      expect(m.sch.parts, isEmpty);
      expect(n, 8); // 3 компонента + 2 параметъра + 3 проводника
      while (m.canRedo) {
        m.redo();
      }
      expect(jsonEncode(m.sch.toJson()), full);
    });

    test('движение на плъзгача се отменя с едно действие', () {
      final m = series('resistor');
      for (final v in <double>[120, 150, 180]) {
        m.setParam('R1', 'R', v);
      }
      m.undo();
      expect(m.sch.part('R1').p['R'], 100);
    });

    test('оригиналът на готов опит не се променя', () {
      final s = series('resistor').sch;
      final before = jsonEncode(s.toJson());
      LabModel(initial: s)
        ..setParam('R1', 'R', 555)
        ..select('R2')
        ..removeSelected();
      expect(jsonEncode(s.toJson()), before);
    });

    test('изтриване на компонент и проводник', () {
      final m = series('resistor')
        ..select(null, wire: 0)
        ..removeSelected();
      expect(m.sch.wires.length, 2);
      m
        ..select('R2')
        ..removeSelected();
      expect(m.sch.parts.map((p) => p.id), isNot(contains('R2')));
    });

    test('запис и възстановяване дават същата схема, канали и мащаб', () {
      final m = series('capacitor')..toggleProbe(const LabProbe('C1', 'U'));
      m.setScale(1e-3);
      final j = jsonDecode(jsonEncode(m.toJson())) as Map<String, dynamic>;
      final k = LabModel()..restore(j);
      expect(jsonEncode(k.toJson()), jsonEncode(m.toJson()));
    });
  });

  group('Симулация', () {
    test('закон на Ом: 12 V върху 100 Ω + 200 Ω → 40 mA', () {
      final m = series('resistor', u: 12)
        ..setParam('R2', 'R', 200)
        ..power(true);
      run(m, .2);
      expect(current(m, 'R1'), closeTo(.04, 1e-9));
      expect(voltage(m, 'R2'), closeTo(8, 1e-7));
    });

    test('зареждане на кондензатор следва U(1 − e^(−t/RC))', () {
      final m = series('capacitor', u: 10, r: 1000)..setParam('C1', 'C', 1e-3);
      m.power(true);
      for (final s in [1.0, 1.0, 2.0]) {
        run(m, s);
        expect(voltage(m, 'C1'), closeTo(10 * (1 - math.exp(-m.time / 1.0)), 2e-3), reason: 't = ${m.time}');
      }
    });

    test('промяна на параметър при включено захранване действа веднага', () {
      final m = series('resistor', u: 12)..power(true);
      run(m, .1);
      expect(current(m, 'R1'), closeTo(.06, 1e-9));
      m.setParam('R2', 'R', 1100);
      run(m, .1);
      expect(current(m, 'R1'), closeTo(.01, 1e-9));
    });

    test('редактиране под напрежение запазва заряда на кондензатора', () {
      final m = series('capacitor', u: 10, r: 1000)..setParam('C1', 'C', 1e-3);
      m.power(true);
      run(m, 3);
      final u = voltage(m, 'C1');
      m
        ..beginMove('C1')
        ..moveBy(3, 1)
        ..endMove();
      expect(m.powered, isTrue);
      expect(voltage(m, 'C1'), closeTo(u, u * 1e-3));
    });

    test('пауза спира времето', () {
      final m = series('capacitor')..power(true);
      run(m, .5);
      m.pause(true);
      final t = m.time;
      run(m, .5);
      expect(m.time, t);
      m.pause(false);
      run(m, .1);
      expect(m.time, greaterThan(t));
    });

    test('маркерите изминават път, пропорционален на пренесения заряд', () {
      final m = series('resistor')..power(true);
      run(m, .5);
      final a = [for (var b = 0; b < m.live!.flow.branches.length; b++) m.phase(b)];
      run(m, .5);
      final b = [for (var k = 0; k < a.length; k++) m.phase(k)];
      for (var k = 0; k < a.length; k++) {
        expect(b[k].abs(), closeTo(2 * a[k].abs(), .35));
        expect(b[k].abs(), greaterThan(1));
      }
    });

    test('осцилоскопът записва синусоида с правилна амплитуда и период', () {
      final m = LabModel();
      final v = m.addPart('vac', const GP(0, 0)), r = m.addPart('resistor', const GP(0, -6));
      m
        ..setParam(v.id, 'U', 10)
        ..setParam(v.id, 'f', 50)
        ..connect(v.pin(0), r.pin(0))
        ..connect(v.pin(1), r.pin(1))
        ..toggleProbe(LabProbe(r.id, 'U'))
        ..power(true);
      run(m, LabModel.scopeSeconds + 1.0);
      final y = m.trace(LabProbe(r.id, 'U'));
      expect(y.reduce(math.max), closeTo(10 * math.sqrt2, 2e-2));
      expect(y.reduce(math.min), closeTo(-10 * math.sqrt2, 2e-2));
      var up = 0;
      for (var i = 1; i < y.length; i++) {
        if (y[i - 1] < 0 && y[i] >= 0) up++;
      }
      expect(up, closeTo(m.scopeSpan * 50, 1));
    });

    test('автоматичният мащаб отговаря на честотата', () {
      final m = LabModel();
      final v = m.addPart('vac', const GP(0, 0));
      m.setParam(v.id, 'f', 1000);
      expect(m.timeScale, closeTo(1 / 4000, 1e-12));
      expect(m.allowed(1), isFalse);
      m.setScale(1);
      expect(m.timeScale, lessThanOrEqualTo(30 / 1000));
    });
  });

  group('Диагностика', () {
    bool has(LabModel m, String part, IssueLevel l) => m.issues.any((i) => i.level == l && i.parts.contains(part));

    test('празна маса', () => expect(LabModel().issues.single.level, IssueLevel.info));

    test('несвързани изводи и липсващ източник', () {
      final m = LabModel()..addPart('resistor', const GP(0, 0));
      expect(has(m, 'R1', IssueLevel.warning), isTrue);
      expect(m.issues.length, 2);
    });

    test('идеален източник, даден накъсо, не се включва', () {
      final m = LabModel();
      final v = m.addPart('vdc', const GP(0, 0));
      m
        ..connect(v.pin(0), v.pin(1))
        ..power(true);
      expect(has(m, v.id, IssueLevel.error), isTrue);
      expect(m.powered, isFalse);
      expect(m.fault, isNotNull);
    });

    test('батерия накъсо: предупреждение и ток U/r', () {
      final m = LabModel();
      final v = m.addPart('battery', const GP(0, 0));
      m
        ..setParam(v.id, 'r', .05)
        ..connect(v.pin(0), v.pin(1))
        ..power(true);
      run(m, .1);
      expect(m.powered, isTrue);
      expect(current(m, v.id).abs(), closeTo(9 / .05, 1e-4));
      expect(m.liveIssues().any((i) => i.parts.contains(v.id)), isTrue);
    });

    test('амперметър паралелно на източник', () {
      final m = LabModel();
      final v = m.addPart('vdc', const GP(0, 0)), a = m.addPart('ammeter', const GP(0, -6));
      m
        ..connect(v.pin(0), a.pin(0))
        ..connect(v.pin(1), a.pin(1));
      expect(m.issues.any((i) => i.level == IssueLevel.error && i.parts.contains(a.id) && i.parts.contains(v.id)), isTrue);
    });

    test('претоварен светодиод и отворена верига', () {
      final m = series('led', u: 9, r: 10)..power(true);
      run(m, .1);
      expect(m.liveIssues().any((i) => i.parts.contains('LED1') || i.parts.contains(m.sch.parts.last.id)), isTrue);
      final k = series('switch')..setParam('S1', 'on', 0);
      k.power(true);
      run(k, .1);
      expect(k.liveIssues().single.level, IssueLevel.info);
    });

    test('редовна схема няма забележки', () => expect(series('resistor').issues, isEmpty));
  });
}
