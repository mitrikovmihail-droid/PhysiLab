import 'dart:io';
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:physilab/catalog/entry.dart';
import 'package:physilab/catalog/registry.dart';
import 'package:physilab/circuit_solver/engine.dart';
import 'package:physilab/features/demo/session.dart';

/// Нереалистични крайности без решение; потребителят получава обяснение.
const _known = {
  'an.pushpull U4.U=400.0',
  'an.pushpull U5.U=400.0', // 400 V право през p-n преходи
  'an.ceamp C3.C=100000000.0', // 100 F при стъпка под 1 ps: C/h надхвърля точността на double
  'an.oscillator R3.R=1.0', // усилване ≈ 20 000 в моста на Вин
  // Без устойчиво постояннотоково състояние:
  'an.monostable R3.R=1.0', // 7 A през защитния диод: компараторът се превключва непрекъснато
  'an.monostable R2.R=1.0', 'an.monostable R4.R=1.0',
  'an.monostable R1.R=1000000.0', // β·U < U_D: няма изход, който се задържа
  'sm.gummelpoon UB.U=400.0', // извън изрично обявената област на учебния модел
  'sm.gummelpoon UC.U=0.0', 'sm.gummelpoon UC.U=400.0',
  'pw.acdc C2.U0=-20.0', // стабилизатор без токова защита срещу обратно зареден C
};

/// Всяка схема: всеки параметър на всеки компонент (не само изведените
/// плъзгачи) в двата края на обхвата му. Допустим изход е или решение, което
/// спазва закона за тока, или обяснимо съобщение – никога изключение или NaN.
void sweepCircuits(int part, int of) {
  final all = [
    for (final e in Registry.all)
      for (final d in e.demos)
        if (d is CircuitDemo) (e, d),
  ];
  final faults = <String>[];
  for (var i = part; i < all.length; i += of) {
    final (e, d) = all[i];
    test('схема ${e.id} · ${d.title.bg}', () {
      final x = CircuitSession(e, d);
      void check(String what) {
        final err = x.rt.error;
        if (err != null) {
          faults.add('${e.id} $what ${err.fault.name}');
          expect(_known, contains('${e.id} $what'), reason: err.fault.name);
          if (e.id == 'an.monostable') expect(err.fault, CircuitFault.noStableDc);
          if (e.id == 'sm.gummelpoon') expect(err.fault, CircuitFault.modelDomain);
          expect(faultText(err).bg, isNotEmpty);
          return;
        }
        final snaps = x.rt.run == null
            ? [x.rt.snapshotAt(0), x.rt.snapshotAt(1.7)]
            : [x.rt.run!.first, x.rt.run![x.rt.run!.length ~/ 2], x.rt.run!.last];
        for (final s in snaps) {
          _kcl(x, s, '${e.id} $what');
        }
        for (final q in x.steps) {
          // 0/0 (отношение при нулево захранване) се показва като „—“.
          if (q.result?.isNaN ?? false) expect(q.evaluate().isNaN, isTrue, reason: '$what: ${q.formula}');
        }
        for (final q in x.quantities()) {
          expect(q.value.isNaN, isFalse, reason: '$what: ${q.key}');
        }
      }

      check('начало');
      expect(x.rt.error, isNull);
      for (final p in x.sch.parts) {
        for (final r in x.partParams(p.id)) {
          final v0 = r.get();
          for (final v in [r.spec.min, r.spec.max]) {
            r.set(v * r.spec.scale);
            check('${p.id}.${r.id.split('.').last}=$v');
          }
          r.set(v0);
        }
      }
      x.dispose();
    });
  }
  tearDownAll(() {
    if (Platform.environment['FAULTS'] != null) File('${Platform.environment['FAULTS']}/faults_$part.txt').writeAsStringSync(faults.join('\n'));
  });
}

/// Запазваме проверката по елемент и добавяме независима сума по възел.
/// Операционният усилвател и компараторът са без изводи за захранване:
/// изходният им ток се затваря през скрит източник, затова не се проверяват.
void _kcl(CircuitSession x, Snapshot s, String what) {
  final sim = x.rt.sim;
  final sums = List<double>.filled(sim.topo.nodeCount, 0);
  final scales = List<double>.filled(sums.length, 0);
  for (final (i, p) in x.sch.parts.indexed) {
    for (final (k, current) in s.pins[i].indexed) {
      final node = sim.topo.nodeAt[p.pin(k)]!;
      sums[node] += current;
      scales[node] += current.abs();
    }
  }
  for (var n = 1; n < sums.length; n++) {
    // Включени са числените шунтове на MNA. При крайни параметри
    // разрешаваме и относителната грешка на нелинейните итерации.
    final r = sums[n] + s.v[n] * (s.nodeLeak + (sim.ties.contains(n - 1) ? 1 : 0));
    if (!r.isFinite || r.abs() > (s.nodeLeak == 0 ? 1e-18 : 1e-6) + scales[n] * 1e-6) {
      fail('$what: node $n, t=${s.t}, residual=$r A, scale=${scales[n]}');
    }
  }
  for (var k = 0; k < s.pins.length; k++) {
    final p = s.pins[k];
    if (p.length < 2 || const {'opamp', 'comparator'}.contains(x.sch.parts[k].type)) continue;
    final sum = p.fold(0.0, (double a, b) => a + b), m = p.fold(1e-9, (double a, b) => math.max(a, b.abs()));
    expect(sum.isFinite, isTrue, reason: what);
    // Вътрешните възли на съставните части имат същия числен шунт 1 pS към маса.
    final leak = 2e-12 * s.v.fold<double>(0, (a, b) => math.max(a, b.abs()));
    expect((sum.abs() - leak) / m, lessThan(1e-6), reason: '$what: ${x.sch.parts[k].id} $p');
  }
}
