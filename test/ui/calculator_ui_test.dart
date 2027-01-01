import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:physilab/calculator/spec.dart';
import 'package:physilab/catalog/registry.dart';
import 'package:physilab/features/calculator/calculator_screen.dart';
import 'package:physilab/features/entry/entry_screen.dart';
import 'package:physilab/features/experiments_screen.dart';
import 'package:physilab/laboratory/lab_screen.dart';

import 'harness.dart';

void main() {
  setUpAll(loadAppFonts);
  String result(WidgetTester t) => t.widget<Text>(find.byKey(const ValueKey('calc-result'))).data!;

  Future<void> shot(WidgetTester t, String name) async {
    final dir = Platform.environment['SHOTS'];
    if (dir == null) return;
    final b = t.renderObject<RenderRepaintBoundary>(find.byType(RepaintBoundary).first);
    await t.runAsync(() async {
      final img = await b.toImage(pixelRatio: 1.5);
      final d = await img.toByteData(format: ui.ImageByteFormat.png);
      File('$dir/$name.png').writeAsBytesSync(d!.buffer.asUint8List());
    });
  }

  testWidgets('Меню → калкулатор → закон на Ом → копиране → история → лаборатория', (t) async {
    final copied = <String>[];
    t.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (c) async {
      if (c.method == 'Clipboard.setData') copied.add((c.arguments as Map)['text'] as String);
      return null;
    });
    final app = await t.start(w: 400, h: 860);
    // Редът в менюто: мерни единици, калкулатор, любими.
    final titles = t.widgetList<Text>(find.byType(Text)).map((e) => e.data).toList();
    final i = titles.indexOf('Калкулатор');
    expect(titles.indexOf('Мерни единици'), lessThan(i));
    expect(titles.indexOf('Любими'), greaterThan(i));
    await t.tapAnd(find.text('Калкулатор'), .6);
    await t.enterText(find.byType(TextField), 'закон на ом');
    await t.run(.3);
    await shot(t, 'home');
    t.push(CalculatorScreen(FormulaSpec.byId['em.ohm/I']!));
    await t.run(.6);
    await t.enterText(find.byKey(const ValueKey('calc-U')), '50');
    await t.enterText(find.byKey(const ValueKey('calc-R')), '25');
    await t.run(.4);
    expect(result(t), 'I = 2');
    expect(find.text('100 W'), findsOneWidget);
    await shot(t, 'ohm');
    expect(app.calculations, isEmpty, reason: 'натисканията не се записват');
    await t.enterText(find.byKey(const ValueKey('calc-R')), '0');
    await t.run(.2);
    expect(find.byKey(const ValueKey('calc-result')), findsNothing);
    expect(find.textContaining('Няма крайна стойност'), findsOneWidget);
    await t.enterText(find.byKey(const ValueKey('calc-R')), '');
    await t.run(.2);
    expect(find.text('Въведете число'), findsOneWidget);
    await t.enterText(find.byKey(const ValueKey('calc-R')), '25');
    await t.run(.2);
    await t.tapAnd(find.text('Копирай'));
    await t.tapAnd(find.text('Само резултата'));
    expect(copied.last, 'I = 2 A');
    await t.run(.2);
    expect(app.calculations.single.value, 2);
    await t.tapAnd(find.textContaining('Отвори във виртуалната'), .8);
    final lab = t.widget<LabScreen>(find.byType(LabScreen));
    expect(lab.initial!.part('U').p['U'], 50);
    expect(lab.initial!.part('R1').p['R'], 25);
    await t.close();
  });

  testWidgets('F07: changing the unknown preserves the computed double', (t) async {
    await t.start(w: 400, h: 860);
    final sp = FormulaSpec.byId['em.ohm/I']!;
    t.push(CalculatorScreen(sp));
    await t.run(.5);
    await t.enterText(find.byKey(const ValueKey('calc-U')), '1');
    await t.enterText(find.byKey(const ValueKey('calc-R')), '3');
    await t.run(.2);
    await t.tapAnd(find.textContaining('съпротивление').first);
    final text = t.widget<TextField>(find.byKey(const ValueKey('calc-I'))).controller!.text;
    expect(double.parse(text.replaceAll(',', '.')), 1 / 3);
    await t.close();
  });

  testWidgets('F07: saturated PLC pulse width shows an interval', (t) async {
    await t.start(w: 360, h: 720);
    final sp = FormulaSpec.byId['mc.plc/p']!;
    t.push(CalculatorScreen(sp));
    await t.run(.5);
    final q = sp.quantity('t_p');
    await t.tapAnd(find.text('${q.name.s} ${plainFormula(q.symbol)}').first);
    expect(find.textContaining('t_p ≥ T_s'), findsOneWidget);
    expect(find.byKey(const ValueKey('calc-result')), findsNothing);
    await t.close();
  });

  testWidgets('Morse well: invalid bound level explains domain instead of a result', (t) async {
    await t.start(w: 400, h: 860);
    final sp = FormulaSpec.byId['qu.bornoppenheimer/E_n']!;
    t.push(CalculatorScreen(sp));
    await t.run(.5);
    await t.enterText(find.byKey(const ValueKey('calc-D')), '1');
    await t.enterText(find.byKey(const ValueKey('calc-ω')), '8.785685272000586e14');
    await t.enterText(find.byKey(const ValueKey('calc-n')), '5');
    await t.run(.2);
    expect(find.byKey(const ValueKey('calc-result')), findsNothing);
    expect(find.textContaining(sp.demo.domains['E_n']!.reason.s), findsOneWidget);
    await t.enterText(find.byKey(const ValueKey('calc-n')), '2');
    await t.run(.2);
    expect(find.byKey(const ValueKey('calc-result')), findsOneWidget);
    await t.close();
  });

  testWidgets('Възстановяване от историята и бутон в страницата на закона', (t) async {
    final app = await t.start(w: 400, h: 860);
    t.push(CalculatorScreen(FormulaSpec.byId['em.ohm/I']!));
    await t.run(.5);
    await t.tapAnd(find.textContaining('съпротивление').first);
    await t.enterText(find.byKey(const ValueKey('calc-I')), '2/3');
    await t.run(.3);
    await t.testTextInput.receiveAction(TextInputAction.done);
    await t.run(.3);
    expect(app.calculations.single.unknown, 'R');
    t.push(CalculatorScreen(FormulaSpec.byId['em.ohm/I']!, restore: app.calculations.single));
    await t.run(.5);
    expect(t.widget<TextField>(find.byKey(const ValueKey('calc-I')).last).controller!.text, '2/3');
    t.push(EntryScreen(Registry.byId('em.ohm')!));
    await t.run(.6);
    await t.tap(find.byTooltip('Калкулатор'));
    await t.run(.6);
    expect(find.text('Коя формула да пресметнем?'), findsOneWidget);
    await t.close();
  });

  for (final (w, h, lang, dark) in [
    (320.0, 568.0, 'bg', true),
    (320.0, 568.0, 'en', false),
    (411.0, 914.0, 'en', false),
    (900.0, 600.0, 'bg', true),
  ]) {
    testWidgets('Калкулаторът се побира при голям текст · ${w.round()}×${h.round()} $lang', (t) async {
      t.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
      await t.start(
        w: w,
        h: h,
        set: (s) => s
          ..lang = lang
          ..dark = dark
          ..textScale = 1.6
          ..formulaScale = 1.8,
      );
      for (final p in <Widget>[
        const CalculatorHome(),
        const ExperimentsScreen(),
        for (final id in ['em.ohm/I', 'ac.rlc/Z', 'mech.projectile/L', 'qu.tunnel/T', 'th.zeroth/T']) CalculatorScreen(FormulaSpec.byId[id]!),
      ]) {
        t.push(p);
        await t.run(.5);
        expect(t.takeException(), isNull, reason: '$p');
      }
      await t.close();
    });
  }

  testWidgets('Опит: измерване в таблица', (t) async {
    await t.start(w: 411, h: 914);
    t.push(const ExperimentsScreen());
    await t.run(.5);
    await shot(t, 'experiments');
    await t.tapAnd(find.text(Registry.byId('mech.pendulum')!.name.bg), .8);
    await t.tap(find.byTooltip('Измервания'));
    await t.run(.5);
    await t.tapAnd(find.text('Запиши измерване'));
    await t.tapAnd(find.text('Запиши измерване'));
    expect(t.widget<DataTable>(find.byType(DataTable)).rows, hasLength(2));
    expect(t.takeException(), isNull);
    await t.close();
  });
}
