import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:physilab/app/app_state.dart';
import 'package:physilab/calculator/extra.dart';
import 'package:physilab/calculator/spec.dart';
import 'package:physilab/calculator/units.dart';
import 'package:physilab/catalog/entry.dart';
import 'package:physilab/catalog/experiments.dart';
import 'package:physilab/catalog/registry.dart';
import 'package:physilab/core/formula_ast.dart';
import 'package:physilab/export/csv.dart';
import 'package:physilab/export/pdf.dart';
import 'package:physilab/features/demo/session.dart';
import 'package:physilab/storage/archive.dart';
import 'package:physilab/storage/calculation.dart';
import 'package:physilab/storage/store.dart';

import '../ui/harness.dart';

Matcher near(num v, [double rel = 1e-9]) => closeTo(v, math.max(v.abs() * rel, 1e-300));

bool _satisfies(FormulaSpec sp, Solution s, double want) {
  final back = sp.solve(sp.result.key, s.values()..remove(sp.result.key));
  return back.ok && (back.roots.single.value - want).abs() <= 1e-9 * want.abs();
}

void main() {
  FormulaSpec spec(String id) => FormulaSpec.byId[id]!;

  group('Закон на Ом', () {
    test('I, U, R и P при контролните стойности', () {
      for (final (find, known, want) in [
        ('I', {'U': 50.0, 'R': 25.0}, 2.0),
        ('U', {'I': 2.0, 'R': 25.0}, 50.0),
        ('R', {'U': 50.0, 'I': 2.0}, 25.0),
      ]) {
        final s = spec('em.ohm/I').solve(find, known);
        expect(s.ok, isTrue);
        expect(s.roots.single.value, near(want));
        expect(s.related().single.$2, near(100), reason: 'P');
      }
    });
    test('R = 0 и U = I = 0 дават обяснение, не число', () {
      expect(spec('em.ohm/I').solve('I', {'U': 50, 'R': 0}).error, CalcError.infinite);
      expect(spec('em.ohm/I').solve('R', {'U': 0, 'I': 0}).error, CalcError.indeterminate);
      expect(spec('em.ohm/I').solve('R', {'U': 5, 'I': 0}).error, CalcError.none);
      expect(spec('em.ohm/I').solve('I', {'U': 5, 'R': -3}).error, CalcError.range);
      expect(spec('em.ohm/I').solve('I', {'U': 5}).error, CalcError.missing);
    });
    test('Мерни единици: 50 V и 2000 mA', () {
      final q = spec('em.ohm/I').quantity('I'), mA = q.units.firstWhere((u) => u.symbol == 'mA');
      final s = spec('em.ohm/I').solve('R', {'U': 50, 'I': fromUnit(parseNumber('2000')!, mA)});
      expect(s.roots.single.value, near(25));
      final text = explain(s, {'I': mA}, const CalcFormat()).map((l) => l.plain).join('\n');
      expect(text, contains('I = 2000 mA = 2 A'));
      expect(text, contains('R = U/I'));
      expect(text, contains('R = 25 Ω'));
    });
  });

  test('Числа: запетая, точка, научен запис и дроби', () {
    for (final (s, v) in [
      ('2,5', 2.5),
      ('2.5', 2.5),
      ('.5', .5),
      ('-3e-3', -.003),
      ('−4', -4.0),
      ('1/2', .5),
      ('6,02·10^23', 6.02e23),
      ('6,02×10²³', 6.02e23),
      ('10^-6', 1e-6),
      ('10⁻⁶', 1e-6),
      ('1 000', 1000.0),
    ]) {
      expect(parseNumber(s), v, reason: s);
    }
    for (final s in ['', '-', 'abc', '1/0', '1/2/3', '1,234.5', '1e999', '--2', '2+3']) {
      expect(parseNumber(s), isNull, reason: s);
    }
  });

  test('Единици: температура с отместване, разлика без отместване, ъгли', () {
    final t = unitsFor('K'), c = t.firstWhere((u) => u.symbol == '°C');
    expect(fromUnit(25, c), near(298.15));
    expect(unitsFor('K', difference: true).any((u) => u.offset != 0), isFalse);
    expect(fromUnit(180, unitsFor('°').first), near(math.pi));
    expect(fromUnit(36, unitsFor('m/s').firstWhere((u) => u.symbol == 'km/h')), near(10));
  });

  // Независими очаквания, пресметнати на ръка или от справочник.
  for (final (id, find, known, want) in <(String, String, Map<String, double>, List<double>)>[
    ('mech.accelerated/s', 't', {'s': 20, 'v_0': 0, 'a': 10}, [2]),
    ('mech.accelerated/s', 'v_0', {'s': 30, 't': 2, 'a': 10}, [5]),
    ('dc.series/R', 'R_2', {'R': 100, 'R_1': 30, 'R_3': 50}, [20]),
    ('dc.parallel/R', 'R_2', {'R': 6, 'R_1': 10}, [15]),
    ('dc.divider/U_{out}', 'R_1', {'U_{out}': 4, 'U': 12, 'R_2': 1000}, [2000]),
    ('ac.rlc/f_0', 'C', {'f_0': 1000, 'L': .001}, [2.5330295910584444e-5]),
    ('tr.rc/u_C', 't', {'u_C': 6, 'U': 12, 'τ': 1}, [math.ln2]),
    ('an.lm317/U_o', 'R_2', {'U_o': 5, 'R_1': 240, 'I_a': 0}, [720]),
    ('op.converging/b', 'f', {'b': .3, 'a': .15}, [.1]),
  ]) {
    test('$id → $find', () {
      final key = FormulaSpec.byId.containsKey(id) ? id : id.replaceAll(RegExp('[{}]'), '');
      final k = {for (final e in known.entries) e.key.replaceAll(RegExp('[{}]'), ''): e.value};
      final sp = spec(key);
      final s = sp.solve(find, {
        for (final q in sp.quantities)
          if (k.containsKey(q.key.replaceAll(RegExp('[{}]'), ''))) q.key: k[q.key.replaceAll(RegExp('[{}]'), '')]!,
      });
      expect(s.ok, isTrue, reason: s.ok ? '' : s.message);
      expect([for (final r in s.roots) r.value], [for (final w in want) near(w, 1e-8)]);
    });
  }

  test('Два корена се показват и двата', () {
    // Два ъгъла на хвърляне за една и съща далечина.
    final sp = FormulaSpec.of('mech.projectile').firstWhere((s) => s.formula.contains(r'\sin') && s.quantities.any((q) => q.key == 'L'));
    final v = {for (final q in sp.quantities) q.key: q.value};
    v['L'] = v['L']! * .8;
    final s = sp.solve('α', v..remove('α'));
    expect(s.roots, hasLength(2));
    expect(s.roots[0].value + s.roots[1].value, near(math.pi / 2, 1e-9));
  });

  test('Всички формули: всяка величина се възстановява от останалите', () {
    var solved = 0;
    final rnd = math.Random(3);
    expect(FormulaSpec.all.map((s) => s.id).toSet(), hasLength(FormulaSpec.all.length));
    for (final sp in FormulaSpec.all) {
      // Случайна точка от обхвата на модела, а не само началната.
      final p = {for (final s in sp.demo.params) s.key: s.integer ? s.si : (s.min + (s.max - s.min) * (.15 + .7 * rnd.nextDouble())) * s.scale};
      final m = sp.demo.compute(p).map;
      if (sp.quantities.any((q) => !m[q.key]!.isFinite || m[q.key] == 0)) continue;
      final step = sp.demo.resolved(sp.demo.compute(p)).where((s) => s.formula == sp.formula);
      if (step.isEmpty) continue; // друг режим на модела
      for (final q in sp.quantities) {
        final s = sp.solve(q.key, {
          for (final o in sp.quantities)
            if (o != q) o.key: m[o.key]!,
        });
        if (s.error == CalcError.indeterminate) continue;
        // Насищане: 10 % промяна не личи в резултата – данните не определят величината.
        double at(double k) => FormulaEvaluator((x) => x == q.key ? m[x]! * k : m[x]).eval(sp.rhs);
        if (q.key != sp.result.key && (at(1.1) - at(1)).abs() < 1e-9 * at(1).abs()) continue;
        final periodic = q.key != sp.result.key && sp.formula.contains(RegExp(r'\\(sin|cos|tan)'));
        final hit = s.roots.any((r) => (r.value - m[q.key]!).abs() <= 1e-5 * m[q.key]!.abs());
        expect(
          hit || periodic || s.roots.isNotEmpty && q.key != sp.result.key && _satisfies(sp, s, m[sp.result.key]!),
          isTrue,
          reason: '${sp.id} ${sp.formula} → ${q.key} = ${m[q.key]}, намерено ${s.ok ? [for (final r in s.roots) r.value] : s.error}',
        );
        if (hit) {
          solved++;
          final lines = explain(s, const {}, const CalcFormat());
          expect(lines.length, greaterThanOrEqualTo(3));
          expect(lines.map((l) => l.plain).join(), isNot(matches(RegExp('NaN|Infinity|Instance'))), reason: sp.id);
        }
      }
    }
    expect(solved, greaterThan(2400));
  });

  test('Описания, единици и модели са съгласувани', () {
    for (final s in FormulaSpec.all) {
      for (final q in s.quantities) {
        expect(q.name.bg.trim(), isNotEmpty, reason: '${s.id} ${q.key}');
        expect(RegExp('[А-Яа-я]').hasMatch(q.name.en), isFalse, reason: '${s.id} ${q.name.en}');
        expect(q.units, isNotEmpty);
        if (q.spec != null) {
          expect(q.unit0.symbol, q.spec!.unit, reason: '${s.id} ${q.key}');
          expect(toUnit(q.value, q.unit0), near(q.spec!.def), reason: 'absolute default ${s.id} ${q.key}');
        }
      }
    }
    expect(calculatorModels.keys.where((k) => Registry.byId(k) == null), isEmpty);
    expect(labLinks.keys.where((k) => Registry.byId(k.split('/').first) == null), isEmpty);
    for (final (_, l) in experiments) {
      for (final x in l) {
        expect(Registry.byId(x.id)?.demos[x.demo], isA<SceneDemo>(), reason: x.id);
      }
    }
  });

  test('Схемата за лабораторията получава стойностите без загуба и дава същия ток', () {
    final sch = (Registry.byId('em.ohm')!.demos[labLinks['em.ohm']!.demo] as CircuitDemo).build();
    sch.part('U').p['U'] = 50;
    sch.part('R1').p['R'] = 25;
    final s = CircuitSession(Registry.byId('em.ohm')!, CircuitDemo(const Tx('а', 'a'), () => sch));
    addTearDown(s.dispose);
    expect(s.rt.error, isNull);
    final i = s.rt.sim.stateOf('R1', s.rt.sim.dc()).i[0].abs();
    expect(i, near(2, 1e-6));
    for (final e in labLinks.entries) {
      final c = (Registry.byId(e.key.split('/').first)!.demos[e.value.demo] as CircuitDemo).build();
      for (final t in e.value.set.values) {
        expect(c.part(t.split('.').first).p.containsKey(t.split('.').last), isTrue, reason: '${e.key} $t');
      }
    }
  });

  Calculation calc(int n) => Calculation('em.ohm/I', 'I', {'U': ('$n', 'V'), 'R': ('1', 'Ω')}, 'A', n.toDouble(), DateTime.utc(2027, 1, 1, 0, n));

  test('История: 11 → 10, без повторение, и преживява рестарт', () async {
    final store = MemoryStore(), app = AppState(store);
    for (var i = 1; i <= 11; i++) {
      await app.addCalculation(calc(i));
      await app.addCalculation(calc(i));
    }
    expect([for (final c in app.calculations) c.value], [11, 10, 9, 8, 7, 6, 5, 4, 3, 2]);
    expect(AppState(store).calculations.first.inputs['U'], ('11', 'V'));
    await app.clearCalculations();
    expect(app.calculations, isEmpty);
  });

  test('Архив: изчисленията са във версия 3, старите версии се четат', () async {
    final a = AppState(MemoryStore()), old = await a.exportArchive();
    expect(jsonDecode(old)['version'], 1);
    await a.addCalculation(calc(1));
    final text = await a.exportArchive();
    expect(jsonDecode(text)['version'], 3);
    final b = AppState(MemoryStore());
    for (var i = 2; i <= 11; i++) {
      await b.addCalculation(calc(i));
    }
    await b.importArchive(old);
    expect(b.calculations, hasLength(10));
    await b.importArchive(text);
    expect(b.calculations.first.value, 11);
    expect(b.calculations, hasLength(10));
    final bad = jsonDecode(text) as Map..['calculations'] = [1];
    expect(() => LabArchive.decode(jsonEncode(bad)), throwsFormatException);
  });

  test('CSV: разделител по език, кавички и защита от формули', () {
    Lang.current = 'bg';
    expect(
      csvText([
        ['Напрежение', 1.5, 'a;b', '=1+1'],
      ]),
      'Напрежение;1,5;"a;b";\'=1+1',
    );
    Lang.current = 'en';
    expect(
      csvText([
        ['Voltage', 1.5, 'say "x"'],
      ]),
      'Voltage,1.5,"say ""x"""',
    );
    Lang.current = 'bg';
    expect(csvBytes([]).take(3), [0xEF, 0xBB, 0xBF]);
  });

  testWidgets('PDF: валидна структура, страници и заглавие на кирилица', (t) async {
    await loadAppFonts();
    await t.runAsync(() async {
      final s = spec('em.ohm/I').solve('R', {'U': 50, 'I': 2});
      final pdf = await buildPdf('Закон на Ом', [
        for (var i = 0; i < 12; i++) ...[
          const PdfText('Закон на Ом · Ω µ ² — проверка', size: 14),
          for (final l in explain(s, const {}, const CalcFormat())) PdfFormula(l.node),
        ],
      ]);
      final text = latin1.decode(pdf);
      expect(text.startsWith('%PDF-1.4'), isTrue);
      expect(text, contains('FEFF04170430043A043E043D'.toLowerCase().replaceFirst('feff', 'FEFF')));
      final at = int.parse(RegExp(r'startxref\n(\d+)').firstMatch(text)![1]!);
      expect(text.substring(at, at + 4), 'xref');
      expect(int.parse(RegExp(r'/Count (\d+)').firstMatch(text)![1]!), greaterThan(1));
      if (Platform.environment['PDF'] case final out?) File(out).writeAsBytesSync(pdf);
    });
  });
}
