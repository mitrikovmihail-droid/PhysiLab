import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart' show OffsetLayer;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:physilab/core/tx.dart';
import 'package:physilab/digital/board.dart';
import 'package:physilab/electronics/component_tester.dart';
import 'package:physilab/electronics/netlist.dart';
import 'package:physilab/electronics/parts.dart';
import 'package:physilab/electronics/schematic.dart';
import 'package:physilab/laboratory/board_views.dart';
import 'package:physilab/laboratory/lab_model.dart';
import 'package:physilab/laboratory/lab_screen.dart';
import 'package:physilab/laboratory/lab_tools.dart';
import 'package:physilab/laboratory/logic_canvas.dart';
import 'package:physilab/laboratory/logic_lab.dart';
import 'package:physilab/laboratory/phone_sensors.dart';
import 'package:physilab/shared/section_art.dart';

import 'harness.dart';

Schematic _amp() => net(
  '''
  U1 vdc 0,0 v 0 ; U=9
  R1 resistor 12,0 v b ; R=220000
  R2 resistor 22,0 v c ; R=1000
  Q1 npn 32,0 c b e
  R3 resistor 42,0 e 0 ; R=100''',
  rails: const {'v': -6, '0': 8},
);

/// Снимки за преглед: SHOTS=/папка flutter test test/ui/lab_tools_test.dart
Future<void> _shot(WidgetTester t, String name) async {
  final dir = Platform.environment['SHOTS'];
  if (dir == null) return;
  final layer = t.binding.renderViews.first.debugLayer! as OffsetLayer;
  await t.runAsync(() async {
    final img = await layer.toImage(Offset.zero & (t.view.physicalSize), pixelRatio: 1);
    final b = await img.toByteData(format: ui.ImageByteFormat.png);
    File('$dir/$name.png').writeAsBytesSync(b!.buffer.asUint8List());
  });
}

void main() {
  setUpAll(loadAppFonts);

  group('Всички инструменти се отварят на малък екран и при голям шрифт', () {
    final pages = <String, Widget Function()>{
      'spice': () => SpicePage(LabModel(initial: _amp()), onReplaced: () {}),
      'breadboard': () => BreadboardPage(_amp()),
      'pcb': () => PcbPage(_amp(), live: const {1: 3}),
      'symbols': () => const SymbolsPage(),
      'sensors': () => const SensorsPage(),
      'sparam': () => SParamPage(net('N1 vna 0,0 a b 0 ; f=1e7\nL1 inductor 20,0 a b ; L=1e-6 r=0\nC1 capacitor 30,0 b 0 ; C=2e-10'), 'N1'),
      'logger': () => Scaffold(body: LoggerSheet(LabModel(initial: _amp()))),
    };
    for (final e in pages.entries) {
      for (final (w, h, k) in [(320.0, 568.0, 1.0), (390.0, 844.0, 1.0), (360.0, 640.0, 1.6)]) {
        testWidgets('${e.key} $w×$h ×$k', (t) async {
          t.platformDispatcher.textScaleFactorTestValue = k;
          addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
          await t.start(w: w, h: h);
          t.push(e.value());
          await t.run(.6);
          expect(t.takeException(), isNull);
          if (w == 390) await _shot(t, e.key);
          await t.close();
        });
      }
    }
  });

  testWidgets('Лаборатория: инструменти, топлинен изглед, запис на данни и CSV файл', (t) async {
    MethodCall? saved;
    t.binding.defaultBinaryMessenger.setMockMethodCallHandler(const MethodChannel('com.mitrikov.physilab/archive'), (c) async {
      saved = c;
      return 'ok';
    });
    await t.start(w: 390, h: 844);
    t.push(LabScreen(initial: _amp()));
    await t.run(.6);
    await t.tapAnd(find.text(const Tx('Включи', '').s));
    Future<void> tool(String name) async {
      await t.tapAnd(find.byTooltip('Меню'));
      await t.tapAnd(find.text('Инструменти'));
      await t.tapAnd(find.text(name));
    }

    await tool('Топлинен изглед');
    await t.run(1);
    await _shot(t, 'thermal');
    await tool('Записвач на данни');
    expect(find.textContaining('изберете поне един канал'), findsOneWidget);
    await t.tapAt(const Offset(20, 60));
    await t.run(.5);
    final canvas = t.state(find.byType(LabScreen));
    expect(canvas.mounted, isTrue);
    await t.close();
    expect(saved, isNull);
  });

  testWidgets('Записвач: запис, спиране и съдържание на файла', (t) async {
    Uint8List? bytes;
    t.binding.defaultBinaryMessenger.setMockMethodCallHandler(const MethodChannel('com.mitrikov.physilab/archive'), (c) async {
      bytes = (c.arguments as Map)['bytes'] as Uint8List;
      return 'ok';
    });
    await t.start();
    final m = LabModel(initial: _amp())
      ..toggleProbe(const LabProbe('R2', 'U'))
      ..power(true);
    t.push(Scaffold(body: LoggerSheet(m)));
    await t.run(.5);
    await t.tapAnd(find.text('Запиши'));
    for (var i = 0; i < 60; i++) {
      m.advance(1 / 60, budgetMs: 1e9);
    }
    await t.tapAnd(find.text('Спри'));
    expect(m.logger!.rows.length, greaterThan(15));
    expect(m.logger!.missing, 0);
    await t.tapAnd(find.text('CSV'));
    final text = utf8.decode(bytes!);
    expect(text, contains('U(R2) (V)'));
    expect(text.split('\r\n').length, m.logger!.rows.length + 4);
    m.dispose();
    await t.close();
  });

  test('Топлинен изглед: T = 25 °C + P·Rθ и собствена температура на модела', () {
    final m = LabModel(initial: net('U1 vdc 0,0 a 0 ; U=10\nR1 resistor 10,0 a 0 ; R=1000\nD1 opampR 40,0 0 a x a 0'))
      ..toggleThermal()
      ..power(true);
    for (var i = 0; i < 60; i++) {
      m.advance(1 / 60, budgetMs: 1e9);
    }
    expect(m.temperature(m.sch.part('R1')), closeTo(25 + .1 * m.sch.part('R1').p['Rθ']!, .01));
    expect(m.temperature(m.sch.part('D1')), isNull);
    m.dispose();
  });

  testWidgets('SPICE: внасяне, отмяна и съобщение за грешка', (t) async {
    await t.start();
    final m = LabModel(initial: _amp());
    t.push(SpicePage(m, onReplaced: () {}));
    await t.run(.5);
    await t.enterText(find.byType(TextField), 'проба\nV1 a 0 DC 5\nX1 a 0 z\n.end');
    await t.tapAnd(find.text('Внеси в лабораторията'));
    expect(find.textContaining('Ред 3'), findsOneWidget);
    expect(m.sch.parts.length, greaterThan(4));
    await t.enterText(find.byType(TextField), 'проба\nV1 a 0 DC 5\nR1 a 0 1k\n.end');
    await t.tapAnd(find.text('Внеси в лабораторията'));
    expect(m.sch.parts.map((p) => p.id), containsAll(['V1', 'R1']));
    m.undo();
    expect(m.sch.parts.any((p) => p.id == 'Q1'), isTrue);
    m.dispose();
    await t.close();
  });

  testWidgets('Сензори: показания, спиране и липсващ сензор', (t) async {
    final b = t.binding.defaultBinaryMessenger;
    b.setMockMethodCallHandler(const MethodChannel('com.mitrikov.physilab/sensors'), (_) async => ['accelerometer']);
    var listening = false;
    b.setMockStreamHandler(
      const EventChannel('com.mitrikov.physilab/sensor/accelerometer'),
      MockStreamHandler.inline(
        onListen: (_, s) {
          listening = true;
          s
            ..success([10.0, 0.0, 0.0, 9.81])
            ..success([10.1, double.nan, 0.0, 9.81])
            ..success([10.2, 0.0, 6.937, 6.937]);
        },
        onCancel: (_) => listening = false,
      ),
    );
    await t.start();
    t.push(const SensorsPage());
    await t.run(.6);
    expect(t.widget<ChoiceChip>(find.ancestor(of: find.text('Жироскоп'), matching: find.byType(ChoiceChip))).onSelected, isNull);
    await t.tapAnd(find.text('Акселерометър'));
    expect(find.textContaining('45'), findsWidgets);
    expect(listening, isTrue);
    t.nav.pop();
    await t.run(.6);
    expect(listening, isFalse);
    await t.close();
  });

  testWidgets('Чертане на цифров проводник, местене и ниво X', (t) async {
    await t.start(w: 390, h: 844);
    t.push(const LogicLab());
    await t.run(.5);
    await t.tapAnd(find.byTooltip('Добави блок'));
    await t.scrollUntilVisible(find.text(Module.all['nand4']!.title.s), 400, scrollable: find.byType(Scrollable).last, maxScrolls: 200);
    await t.tapAnd(find.text(Module.all['nand4']!.title.s));
    await t.tapAnd(find.text('Четири нива: 0, 1, X, Z'));
    expect(find.text('B1.Y = X'), findsOneWidget);
    await t.tapAnd(find.byTooltip('Чертеж'));
    LogicCanvasState s() => t.state(find.byType(LogicCanvas));
    Future<void> at(Offset g) async {
      await t.tapAt(t.getTopLeft(find.byType(LogicCanvas)) + s().screen(g));
      await t.run(.2);
    }

    await at(s().layout.pins['A']!);
    await at(s().layout.sinks[(1, 'A')]!);
    expect(s().widget.board.blocks.single.links, {'A': 'A'});
    // A = 0 определя изхода на NAND независимо от свободните входове.
    expect(s().widget.value('B1.Y'), '1');
    final before = s().layout.boxes[1]!;
    await t.dragFrom(
      t.getTopLeft(find.byType(LogicCanvas)) + s().screen(before.center),
      Offset(0, s().screen(const Offset(0, 5)).dy - s().screen(Offset.zero).dy + 20),
    );
    await t.run(.3);
    expect(s().layout.boxes[1]!.top, greaterThan(before.top));
    expect(s().widget.value('B1.Y'), '1');
    final b = s().widget.board, r = Board.read(jsonDecode(jsonEncode(b.json())));
    expect(r.at, b.at);
    expect(r.json(), b.json());
    await _shot(t, 'logic');
    expect(t.takeException(), isNull);
    await t.close();
  });

  test('Стар запис без места и повреден запис', () {
    expect(Board.read({'version': 1, 'blocks': <Object>[]}).at, isEmpty);
    expect(
      () => Board.read({
        'version': 1,
        'blocks': <Object>[],
        'at': {
          '1': [1],
        },
      }),
      throwsFormatException,
    );
  });

  test('Всеки компонент има символ, означение и различни изводи', () async {
    for (final p in PartLib.all.values) {
      final rec = ui.PictureRecorder();
      PartGlyph(p.id, true).paint(Canvas(rec), const Size(64, 64));
      final img = await rec.endRecording().toImage(64, 64);
      final d = (await img.toByteData())!.buffer.asUint8List();
      expect(d.any((b) => b != 0), isTrue, reason: '${p.id}: празен символ');
      expect(p.prefix, isNotEmpty);
      expect(p.pins.map((e) => e.name).toSet().length, p.pins.length, reason: p.id);
    }
  });

  test('Тестерът дава отговор за всеки двуполюсник и триполюсник', () {
    final unknown = <String>[];
    for (final p in PartLib.all.values.where(ComponentTester.supports)) {
      final r = ComponentTester.run(Part('X', p.id, const GP(0, 0)));
      expect(r.text, isNotEmpty);
      expect(r.values.every((v) => !v.$2.isNaN), isTrue, reason: '${p.id} ${r.values}');
      if (r.kind == TestKind.unknown) unknown.add(p.id);
    }
    // ignore: avoid_print
    print('неразпознати: $unknown');
  });
}
