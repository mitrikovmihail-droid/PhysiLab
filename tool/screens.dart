import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:physilab/app/app.dart';
import 'package:physilab/app/app_state.dart';
import 'package:physilab/catalog/entry.dart';
import 'package:physilab/catalog/registry.dart';
import 'package:physilab/electronics/circuit_sim.dart';
import 'package:physilab/features/entry/entry_screen.dart';
import 'package:physilab/laboratory/lab_canvas.dart';
import 'package:physilab/laboratory/lab_model.dart';
import 'package:physilab/laboratory/lab_screen.dart';
import 'package:physilab/storage/store.dart';

import 'sheet.dart';

/// Снимки на екраните за визуален преглед:
/// OUT=/път [ONLY=home,lab] [SIZE=390x844] [LANG2=en] [LIGHT=1] [TEXT=1.3] flutter test tool/screens.dart
void main() {
  final env = Platform.environment;
  final out = env['OUT'] ?? 'build/screens';
  final wh = (env['SIZE'] ?? '390x844').split('x').map(double.parse).toList();
  final only = env['ONLY']?.split(',');

  setUpAll(() async {
    await loadFonts();
    final icons = File('${Platform.environment['FLUTTER_ROOT'] ?? '/opt/sdk/flutter'}/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf');
    await (FontLoader('MaterialIcons')..addFont(icons.readAsBytes().then((b) => ByteData.sublistView(b)))).load();
    Directory(out).createSync(recursive: true);
  });

  void shot(String name, Future<void> Function(WidgetTester t, Future<void> Function(String) snap) f) {
    if (only != null && !only.contains(name)) return;
    testWidgets(name, (t) async {
      t.view.physicalSize = Size(wh[0], wh[1]) * 1.6;
      t.view.devicePixelRatio = 1.6;
      addTearDown(t.view.reset);
      final s = AppState(MemoryStore())
        ..update((s) {
          s.lang = env['LANG2'] ?? 'bg';
          s.dark = env['LIGHT'] == null;
          s.textScale = double.parse(env['TEXT'] ?? '1');
          s.formulaScale = s.textScale;
        });
      final key = GlobalKey();
      await t.pumpWidget(RepaintBoundary(key: key, child: PhysiLabApp(s)));
      await t.pump(const Duration(milliseconds: 400));
      await f(t, (n) async {
        await t.runAsync(() async {
          final img = await (key.currentContext!.findRenderObject()! as RenderRepaintBoundary).toImage(pixelRatio: 1.6);
          final b = await img.toByteData(format: ui.ImageByteFormat.png);
          File('$out/$n.png').writeAsBytesSync(b!.buffer.asUint8List());
        });
      });
    });
  }

  Future<void> run(WidgetTester t, double s) async {
    for (var i = 0; i < s * 30; i++) {
      await t.pump(const Duration(milliseconds: 34));
    }
  }

  void push(WidgetTester t, Widget w) => t.state<NavigatorState>(find.byType(Navigator).first).push(MaterialPageRoute<void>(builder: (_) => w));

  shot('home', (t, snap) async => snap('home'));
  for (final id in (env['ENTRY'] ?? 'ohm_law').split(',')) {
    shot('entry', (t, snap) async {
      push(t, EntryScreen(Registry.byId(id)!));
      await run(t, .6);
      await snap('entry_${id}_0');
      await t.tap(find.byIcon(Icons.play_arrow_rounded).first);
      await run(t, double.parse(env['T'] ?? '6'));
      await snap('entry_${id}_1');
      for (var k = 1; k < 4; k++) {
        await t.tap(
          find.text(
            const [
              ['Параметри', 'Parameters'],
              ['Стойности', 'Values'],
              ['Теория', 'Theory'],
            ][k - 1][env['LANG2'] == 'en' ? 1 : 0],
          ),
        );
        await run(t, .2);
        await snap('entry_${id}_${k + 1}');
      }
      await t.pumpWidget(const SizedBox());
    });
  }
  for (final (i, name) in const ['catalog', 'laws', 'constants', 'units', 'favorites', 'search', 'settings'].indexed) {
    shot('pages', (t, snap) async {
      final f = find.text(
        const [
          ['Електрически компоненти', 'Electrical components'],
          ['Физични закони', 'Laws of physics'],
          ['Физични константи', 'Physical constants'],
          ['Мерни единици', 'Units of measurement'],
          ['Любими', 'Favourites'],
          ['Търсене на закон, компонент, формула…', 'Search a law, component, formula…'],
          ['', ''],
        ][i][env['LANG2'] == 'en' ? 1 : 0],
      );
      if (name == 'settings') {
        await t.tap(find.byTooltip(env['LANG2'] == 'en' ? 'Settings' : 'Настройки'));
      } else {
        await t.ensureVisible(f);
        await t.tap(f);
      }
      await run(t, .6);
      if (name == 'search') {
        await t.enterText(find.byType(EditableText), env['LANG2'] == 'en' ? 'capac' : 'кондензатор');
        await run(t, .6);
      }
      await snap('page_$name');
    });
  }
  shot('lab', (t, snap) async {
    push(t, const LabScreen());
    await run(t, .6);
    await snap('lab_0');
    Future<void> add(String group, String name) async {
      await t.tap(find.text('Компонент'));
      await run(t, .5);
      await t.ensureVisible(find.text(group));
      await t.tap(find.text(group));
      await run(t, .3);
      if (name == 'Батерия') await snap('lab_palette');
      await t.tap(find.text(name));
      await run(t, .5);
    }

    await add('Захранване', 'Батерия');
    await add('Пасивни', 'Резистор');
    await add('Пасивни', 'Кондензатор');
    await snap('lab_1');
    final m = t.widget<LabCanvas>(find.byType(LabCanvas)).m;
    final p = m.sch.parts;
    m.connect(p[0].pin(0), p[1].pin(0));
    m.connect(p[1].pin(1), p[2].pin(0));
    m.connect(p[2].pin(1), p[0].pin(1));
    m.setParam(p[2].id, 'C', 1e-3);
    m.toggleProbe(LabProbe(p[2].id, 'U'));
    t.state<LabCanvasState>(find.byType(LabCanvas)).fit();
    await t.pump();
    await t.tap(find.text('Включи'));
    await run(t, 3);
    await snap('lab_2');
    m.power(false);
    await t.pumpWidget(const SizedBox());
  });
  for (final id in (env['LABDEMO'] ?? 'tr.rc').split(',')) {
    shot('labdemo', (t, snap) async {
      final d = Registry.byId(id)!.demos.whereType<CircuitDemo>().first;
      final s = d.build();
      push(t, LabScreen(initial: s, title: Registry.byId(id)!.name.s, tranHint: d.mode == SimMode.transient ? d.tran!(s).tStop : null));
      await run(t, .6);
      final m = t.widget<LabCanvas>(find.byType(LabCanvas)).m;
      m.power(true);
      for (final p in s.parts.where((p) => p.type != 'gnd').take(2)) {
        m.toggleProbe(p.def.pins.length == 2 ? LabProbe(p.id, 'U') : LabProbe(p.id, 'φ'));
      }
      m.select(s.parts.last.id);
      await run(t, double.parse(env['T'] ?? '5'));
      await snap('labdemo_$id');
      m.power(false);
      await t.pumpWidget(const SizedBox());
    });
  }
}
