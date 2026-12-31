import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:physilab/app/app_state.dart';
import 'package:physilab/catalog/registry.dart';
import 'package:physilab/features/entry/entry_screen.dart';
import 'package:physilab/features/home_screen.dart';
import 'package:physilab/laboratory/lab_canvas.dart';
import 'package:physilab/laboratory/lab_screen.dart';
import 'package:physilab/shared/widgets.dart';
import 'package:physilab/storage/store.dart';

import 'harness.dart';

void main() {
  setUpAll(loadAppFonts);

  const tiles = [
    ('Физични закони', 'Laws of physics'), ('Електротехника', 'Electrical engineering'), ('Електроника', 'Electronics'), //
    ('Електрически компоненти', 'Electrical components'),
    ('Цифрова електроника', 'Digital electronics'),
    ('Телекомуникации', 'Telecommunications'),
    ('Виртуална лаборатория', 'Virtual laboratory'), ('Физични константи', 'Physical constants'), ('Мерни единици', 'Units of measurement'),
    ('Любими', 'Favourites'),
  ];

  for (final (w, h) in [(320.0, 560.0), (390.0, 844.0), (1280.0, 800.0)]) {
    testWidgets('Начален екран ${w.round()}×${h.round()}: всички раздели се отварят и връщат', (t) async {
      await t.start(w: w, h: h);
      for (final (bg, _) in tiles) {
        await t.tapAnd(find.text(bg).first);
        expect(find.byType(BackButton), findsOneWidget, reason: bg);
        expect(t.takeException(), isNull, reason: bg);
        await t.tap(find.byType(BackButton));
        await t.run(.5);
        expect(find.byType(BackButton), findsNothing);
      }
      await t.close();
    });
  }

  testWidgets('Търсене на двата езика и отваряне на резултат', (t) async {
    final s = await t.start(h: 800);
    await t.tapAnd(find.text('Търсене на закон, компонент, формула…'));
    for (final q in ['Ом', 'diode', 'резонанс', 'E = m c^2', 'напрежение']) {
      await t.enterText(find.byType(EditableText), q);
      await t.run(.3);
      expect(find.byType(EntryTile), findsWidgets, reason: q);
    }
    await t.enterText(find.byType(EditableText), 'ъъъщщ');
    await t.run(.3);
    expect(find.byType(EntryTile), findsNothing);
    expect(find.textContaining('Няма резултати'), findsOneWidget);
    await t.enterText(find.byType(EditableText), 'кондензатор');
    await t.run(.3);
    await t.tapAnd(find.byType(EntryTile).first, .6);
    expect(find.byType(EntryScreen), findsOneWidget);
    expect(s.recent, hasLength(1));
    await t.close();
  });

  testWidgets('Любими и последно разглеждани се пазят след рестартиране', (t) async {
    final store = MemoryStore();
    await t.start(store: store, h: 800);
    t.push(EntryScreen(Registry.byId('em.ohm')!));
    await t.run(.5);
    await t.tap(find.byTooltip('Любими'));
    await t.run(.2);
    await t.close();
    final s = await t.start(store: store, h: 800);
    expect(s.favorites, ['em.ohm']);
    expect(s.recent, ['em.ohm']);
    expect(find.text('Последно разглеждани'), findsOneWidget);
    await t.tapAnd(find.text('Любими').first, .8);
    expect(find.byType(EntryTile), findsOneWidget);
    await t.close();
  });

  testWidgets('Настройки: език, тема, размери и нулиране', (t) async {
    final store = MemoryStore();
    final s = await t.start(store: store, h: 800);
    await t.tap(find.byTooltip('Настройки'));
    await t.run(.5);
    await t.tapAnd(find.text('Светла'));
    expect(s.dark, isFalse);
    expect(Theme.of(t.element(find.byType(HomeScreen, skipOffstage: false))).brightness, Brightness.light);
    for (final p in ['Ниско', 'Средно', 'Високо', 'Максимално', 'Автоматично']) {
      await t.tapAnd(find.text(p), .1);
      expect(s.profile.label.bg, p);
    }
    for (final (label, get) in <(String, bool Function())>[
      ('Намалено натоварване', () => s.reducedLoad), //
      ('Пестене на батерия', () => s.batterySaver),
      ('Намалено движение', () => s.reducedMotion),
      ('Светлинни ефекти', () => !s.glow),
    ]) {
      await t.tapAnd(find.text(label), .2);
      expect(get(), isTrue, reason: label);
    }
    expect((s.quality.level, s.effectiveFps), (0, 30));
    expect(AppState(store).reducedMotion, isTrue, reason: 'записано на диска');
    await t.tapAnd(find.text('Нулиране на настройките'));
    await t.tapAnd(find.text('Нулирай'));
    expect((s.dark, s.reducedLoad, s.glow, s.profile), (true, false, true, GraphicsProfile.auto));
    await t.tapAnd(find.text('English'));
    expect(s.lang, 'en');
    await t.run(.5);
    expect(find.text('Настройки'), findsNothing);
    await t.close();
    await t.start(store: store, h: 800);
    expect(find.text('Physics in action'), findsOneWidget);
    await t.close();
  });

  testWidgets('Параметър: точна стойност, недопустим вход, запис и начални стойности', (t) async {
    final store = MemoryStore();
    final s = await t.start(store: store, h: 900);
    t.push(EntryScreen(Registry.byId('mech.newton2')!));
    await t.run(.5);
    await t.tapAnd(find.text('Параметри'));
    await t.tapAnd(find.text('3 kg'));
    await t.enterText(find.byType(TextField), 'абв');
    await t.tapAnd(find.text('Приложи'));
    expect(find.textContaining('Допустимо'), findsOneWidget);
    await t.enterText(find.byType(TextField), '1e9');
    await t.tapAnd(find.text('Приложи'));
    expect(find.textContaining('Допустимо'), findsOneWidget);
    await t.enterText(find.byType(TextField), '2,5');
    await t.tapAnd(find.text('Приложи'));
    expect(find.text('2,5 kg'), findsWidgets);
    await t.tapAnd(find.text('Запази'));
    expect(s.savedParams('mech.newton2/0')['m'], 2.5);
    await t.run(4); // съобщението се скрива само
    expect(find.byType(SnackBar), findsNothing);
    await t.tapAnd(find.text('Начални'));
    expect(find.text('3 kg'), findsWidgets);
    await t.close();
    await t.start(store: store, h: 900);
    t.push(EntryScreen(Registry.byId('mech.newton2')!));
    await t.run(.5);
    await t.tapAnd(find.text('Параметри'));
    expect(find.text('2,5 kg'), findsWidgets, reason: 'запазените параметри се зареждат');
    await t.close();
  });

  testWidgets('Лаборатория: сглобяване с докосване, включване, запис и отваряне', (t) async {
    final store = MemoryStore();
    final s = await t.start(store: store, h: 800);
    t.push(const LabScreen());
    await t.run(.5);
    Future<void> add(String group, String name) async {
      await t.tapAnd(find.text('Компонент'), .5);
      await t.tapAnd(find.text(group), .3);
      await t.tapAnd(find.text(name).last, .5);
    }

    await add('Захранване', 'Батерия');
    await add('Пасивни', 'Резистор');
    final canvas = t.state<LabCanvasState>(find.byType(LabCanvas));
    final m = t.widget<LabCanvas>(find.byType(LabCanvas)).m;
    expect(m.sch.parts.map((p) => p.type), ['battery', 'resistor']);
    final box = t.getTopLeft(find.byType(LabCanvas));
    canvas.fit();
    await t.run(.3);
    Offset pin(int part, int k) => box + canvas.screen(m.sch.parts[part].pin(k));
    // Първият проводник – с докосване на два извода.
    await t.tapAt(pin(0, 0));
    await t.run(.1);
    await t.tapAt(pin(1, 0));
    await t.run(.2);
    expect(m.sch.wires, hasLength(greaterThanOrEqualTo(1)));
    // Вторият – с влачене в режим „Проводник“.
    await t.tapAnd(find.text('Проводник'), .2);
    final a = pin(0, 1), b = pin(1, 1);
    final g = await t.startGesture(a);
    for (var i = 1; i <= 10; i++) {
      await g.moveTo(Offset.lerp(a, b, i / 10)!);
      await t.pump(const Duration(milliseconds: 20));
    }
    await g.up();
    await t.run(.2);
    expect(m.sch.wires, hasLength(greaterThanOrEqualTo(2)));
    await t.tapAnd(find.text('Включи'), .5);
    expect(m.fault, isNull);
    final cur = m.snap!.pins[1][0].abs();
    final p = m.sch.parts;
    expect(cur, closeTo(p[0].p['U']! / (p[0].p['r']! + p[1].p['R']!), 1e-6));
    await t.tapAnd(find.byTooltip('Пауза'), .2);
    expect(m.paused, isTrue);
    // Запис и отваряне в нова лаборатория.
    await t.tap(find.byTooltip('Меню'));
    await t.run(.5);
    await t.tap(find.text('Запази'));
    await t.run(.5);
    await t.enterText(find.byType(TextField), 'Моята схема');
    await t.tap(find.text('Запази').last);
    await t.run(.5);
    expect(s.circuits.single['name'], 'Моята схема');
    await t.close();
    await t.start(store: store, h: 800);
    t.push(const LabScreen());
    await t.run(.5);
    await t.tap(find.byTooltip('Меню'));
    await t.run(.5);
    await t.tap(find.text('Отвори'));
    await t.run(.5);
    await t.tap(find.text('Моята схема').last);
    await t.run(.5);
    final n = t.widget<LabCanvas>(find.byType(LabCanvas)).m;
    expect(n.sch.parts.map((p) => p.type), ['battery', 'resistor']);
    expect(n.sch.wires.length, m.sch.wires.length);
    await t.close();
  });

  testWidgets('Демонстрационна схема се отваря като копие в лабораторията', (t) async {
    await t.start(h: 800);
    t.push(EntryScreen(Registry.byId('dc.series')!));
    await t.run(.5);
    await t.tap(find.byTooltip('Отвори копие в лабораторията'));
    await t.run(.8);
    final m = t.widget<LabCanvas>(find.byType(LabCanvas)).m;
    expect(m.sch.parts, isNotEmpty);
    m.setParam(m.sch.parts.firstWhere((p) => p.type == 'resistor').id, 'R', 777);
    await t.tap(find.byType(BackButton));
    await t.run(.6);
    expect(find.textContaining('777'), findsNothing, reason: 'оригиналът не се променя');
    await t.close();
  });

  testWidgets('Завъртане на екрана не губи състоянието', (t) async {
    await t.start(w: 400, h: 800);
    t.push(EntryScreen(Registry.byId('em.ohm')!));
    await t.run(.5);
    await t.tap(find.byIcon(Icons.play_arrow_rounded).first);
    await t.run(1);
    t.view.physicalSize = const Size(1600, 800);
    await t.run(.5);
    expect(t.takeException(), isNull);
    expect(find.byIcon(Icons.pause_rounded), findsWidgets, reason: 'демонстрацията продължава');
    await t.close();
  });

  testWidgets('Няма обръщения към платформени услуги за мрежа', (t) async {
    final calls = <String>[];
    t.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (c) async {
      calls.add(c.method);
      return null;
    });
    await t.start();
    t.push(EntryScreen(Registry.byId('em.ohm')!));
    await t.run(1);
    expect(calls.where((c) => c.contains('http') || c.contains('Launch')), isEmpty);
    await t.close();
  });
}
