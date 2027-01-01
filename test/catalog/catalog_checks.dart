import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:physilab/catalog/kit.dart' show agreements;
import 'package:physilab/catalog/entry.dart';
import 'package:physilab/catalog/registry.dart';
import 'package:physilab/catalog/sources.dart';
import 'package:physilab/circuit_solver/engine.dart' show CircuitFault;
import 'package:physilab/core/formula_ast.dart';
import 'package:physilab/electronics/parts.dart';
import 'package:physilab/features/demo/session.dart';
import 'package:physilab/visualizations/pen.dart';

import '../../tool/sheet.dart';

final _bad = RegExp('NaN|Infinity');

void _checkSteps(String where, List<CalcStep> steps) {
  for (final s in steps) {
    expect(s.title.bg.trim(), isNotEmpty, reason: where);
    expect(s.title.en.trim(), isNotEmpty, reason: where);
    if (s.formula == null) continue;
    expect(() => FormulaParser.parse(s.formula!), returnsNormally, reason: '$where: ${s.formula}');
    if (s.lawOnly) continue;
    final m = s.mismatch;
    expect(m, isNotNull, reason: '$where: „${s.title.bg}“ ${s.formula} не може да се изчисли');
    expect(m!, lessThan(s.tol), reason: '$where: „${s.title.bg}“ ${s.formula} ≠ ${s.result}');
  }
}

/// Пълна проверка на една категория: данни, формули, изчертаване и схеми.
void checkCategories(List<Cat> cats) {
  setUpAll(loadFonts);
  for (final c in cats) {
    group(c.name, () {
      for (final e in Registry.all.where((e) => e.cat == c)) {
        test('${e.id} – ${e.name.bg}', () {
          expect(e.demos, isNotEmpty);
          for (final t in [e.name, e.desc, e.cond, if (e.limits != null) e.limits!, if (e.uses != null) e.uses!, ...?e.pins?.map((p) => p.$2)]) {
            expect(t.bg.trim(), isNotEmpty);
            expect(t.en.trim(), isNotEmpty);
            expect(RegExp('[А-Яа-я]').hasMatch(t.en), isFalse, reason: 'кирилица в английския текст: ${t.en}');
          }
          expect(e.src, isNotEmpty);
          for (final s in e.src) {
            expect(sources.containsKey(s.split(':').first), isTrue, reason: 'непознат източник $s');
          }
          if (e.formula != null) FormulaParser.parse(e.formula!);
          if (e.part != null) expect(PartLib.all.containsKey(e.part), isTrue, reason: 'непознат компонент ${e.part}');
          for (final d in e.demos) {
            switch (d) {
              case SceneDemo():
                _scene(e, d);
              case CircuitDemo():
                _circuit(e, d);
              case LogicDemo():
                _logic(e, d);
            }
          }
        });
      }
    });
  }
}

void _scene(Entry e, SceneDemo d) {
  // По подразбиране, крайни стойности поотделно и заедно, и случайни точки.
  final rnd = math.Random(7);
  double at(PSpec s, double f) {
    final v = s.log ? s.min * math.pow(s.max / s.min, f) : s.min + (s.max - s.min) * f;
    return (s.integer ? v.roundToDouble() : v) * s.scale;
  }

  final sets = <Map<String, double>>[
    {},
    for (final s in d.params) ...[
      {s.key: s.min * s.scale},
      {s.key: s.max * s.scale},
    ],
    {for (final s in d.params) s.key: s.min * s.scale},
    {for (final s in d.params) s.key: s.max * s.scale},
    for (var i = 0; i < 6; i++) {for (final s in d.params) s.key: at(s, rnd.nextDouble())},
  ];
  for (final s in d.params) {
    expect(s.def, inInclusiveRange(s.min, s.max), reason: '${e.id}.${s.key}');
  }
  for (final m in sets) {
    final v = d.compute(m), w = '${e.id} $m';
    for (final o in d.outs) {
      if (v[o.key].isNaN) {
        expect(d.domains.containsKey(o.key) && v.unavailable.containsKey(o.key), isTrue, reason: '$w: unexpected NaN ${o.key}');
        expect(v.unavailable[o.key]!.bg, isNotEmpty);
        expect(v.unavailable[o.key]!.en, isNotEmpty);
      } else {
        expect(v.unavailable.containsKey(o.key), isFalse, reason: '$w: ${o.key}');
      }
    }
    _checkSteps(w, d.resolved(v));
    final session = SceneSession(e, d)..importParams(m);
    for (final t in [0.0, .37, 2.9, 11.3]) {
      session.controller.seek(t);
      final rec = PictureRecorder();
      session.paint(Canvas(rec), labels: true, q: const RenderQuality());
      rec.endRecording().dispose();
    }
    for (final k in Pen.debugTexts) {
      expect(_bad.hasMatch(k), isFalse, reason: '$w: надпис „$k“');
    }
    Pen.debugTexts.clear();
    session.dispose();
  }
}

void _circuit(Entry e, CircuitDemo d) {
  agreements.clear();
  final s = CircuitSession(e, d);
  for (final a in agreements) {
    expect(
      (a.sim - a.theory).abs(),
      lessThanOrEqualTo(a.tol * a.theory.abs() + 1e-9),
      reason: '${e.id}/${d.title.bg}: ${a.what}: формула ${a.theory}, симулация ${a.sim}',
    );
  }
  expect(s.rt.error, isNull, reason: '${e.id}/${d.title.bg}: ${s.rt.error?.fault} ${s.rt.error?.parts}');
  _checkSteps('${e.id}/${d.title.bg}', s.steps);
  expect(s.steps, isNotEmpty, reason: '${e.id}/${d.title.bg}');
  // Плъзгачите в крайни положения: схемата се решава или дава ясна диагноза.
  for (final p in [...s.params]) {
    final old = p.get();
    for (final x in [p.spec.min, p.spec.max]) {
      p.set(x * p.spec.scale);
      if (e.id == 'sm.gummelpoon' && (p.id == 'UB.U' && x > 1 || p.id == 'UC.U' && (x < .65 || x > 20))) {
        expect(s.rt.error?.fault, CircuitFault.modelDomain, reason: '${p.id}=$x');
        continue;
      }
      if (s.rt.error == null) _checkSteps('${e.id}/${d.title.bg} ${p.id}=$x', s.steps);
      expect(s.rt.error, isNull, reason: '${e.id}/${d.title.bg} ${p.id}=$x');
    }
    p.set(old);
  }
  for (final q in d.probes) {
    s.sch.part(q.part);
  }
  s.dispose();
}

void _logic(Entry e, LogicDemo d) {
  final s = LogicSession(e, d);
  _checkSteps('${e.id}/${d.title.bg}', s.steps);
  s.dispose();
}
