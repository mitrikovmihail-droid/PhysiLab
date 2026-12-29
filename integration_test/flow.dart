import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:physilab/app/app.dart';
import 'package:physilab/app/app_state.dart';
import 'package:physilab/catalog/registry.dart';
import 'package:physilab/features/entry/entry_screen.dart';
import 'package:physilab/laboratory/lab_canvas.dart';
import 'package:physilab/laboratory/lab_screen.dart';
import 'package:physilab/shared/widgets.dart';
import 'package:physilab/storage/store.dart';

/// Целият път на потребителя през приложението: търсене → демонстрация →
/// промяна на параметър → запис → любими → схема → лаборатория → настройки →
/// повторно стартиране. Изпълнява се и на устройство (app_test.dart), и на
/// компютър (test/ui/flow_test.dart). [shot] прави снимка на екрана.
Future<void> userFlow(WidgetTester t, Store store, {Future<void> Function(String name)? shot}) async {
  Future<void> run(double s) async {
    for (var i = 0; i < s * 10; i++) {
      await t.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> tap(Finder f, [double s = .6]) async {
    await t.ensureVisible(f.first);
    await t.pump(const Duration(milliseconds: 100));
    await t.tap(f.first);
    await run(s);
    expect(t.takeException(), isNull, reason: '$f');
  }

  Future<void> snap(String n) async => shot?.call(n);

  var app = AppState(store)
    ..resetSettings()
    ..saveParams('mech.newton2/0', null);
  app.favorites.forEach(app.toggleFavorite);
  await t.pumpWidget(PhysiLabApp(app));
  await run(1);
  expect(find.text('Физиката в действие'), findsOneWidget);
  await snap('01_home');

  // Търсене и отваряне на закона на Ом.
  await tap(find.text('Търсене на закон, компонент, формула…'));
  await t.enterText(find.byType(EditableText), 'закон на Ом');
  await run(.5);
  await tap(find.byType(EntryTile), 1);
  expect(find.byType(EntryScreen), findsOneWidget);
  await tap(find.byIcon(Icons.play_arrow_rounded), 2.0);
  await snap('02_ohm');
  await tap(find.byTooltip('Любими'));
  final id = t.widget<EntryScreen>(find.byType(EntryScreen)).entry.id;
  expect(app.favorites, contains(id));
  await tap(find.byType(BackButton));
  await tap(find.byType(BackButton));

  // Механика: точна стойност на параметър и запис.
  final nav = t.state<NavigatorState>(find.byType(Navigator).first);
  nav.push(MaterialPageRoute<void>(builder: (_) => EntryScreen(Registry.byId('mech.newton2')!)));
  await run(1);
  await tap(find.text('Параметри'));
  await tap(find.text('3 kg'));
  await t.enterText(find.byType(TextField), '2,5');
  await tap(find.text('Приложи'));
  expect(find.text('2,5 kg'), findsWidgets);
  await tap(find.text('Запази'));
  expect(app.savedParams('mech.newton2/0')['m'], 2.5);
  await snap('03_params');
  await tap(find.byType(BackButton));

  // Последователна схема и копие в лабораторията.
  nav.push(MaterialPageRoute<void>(builder: (_) => EntryScreen(Registry.byId('dc.series')!)));
  await run(1);
  await tap(find.byIcon(Icons.play_arrow_rounded), 4);
  await snap('04_series');
  await tap(find.byTooltip('Отвори копие в лабораторията'), 1);
  expect(find.byType(LabScreen), findsOneWidget);
  final m = t.widget<LabCanvas>(find.byType(LabCanvas)).m;
  if (find.text('Включи').evaluate().isNotEmpty) await tap(find.text('Включи'), 2);
  expect(m.fault, isNull);
  expect(m.snap, isNotNull);
  await snap('05_lab');
  await tap(find.byType(BackButton));
  await tap(find.byType(BackButton));

  // Настройки: светла тема и английски; запазват се след рестартиране.
  await tap(find.byTooltip('Настройки'));
  await tap(find.text('Светла'));
  await tap(find.text('English'));
  expect(find.text('Настройки'), findsNothing);
  await snap('06_settings_en');
  await t.pumpWidget(const SizedBox());
  await run(.5);
  app = AppState(store);
  await t.pumpWidget(PhysiLabApp(app));
  await run(1);
  expect(find.text('Physics in action'), findsOneWidget);
  expect(app.dark, isFalse);
  expect(app.favorites, contains(id));
  await snap('07_restarted');
  await t.pumpWidget(const SizedBox());
  await run(.5);
}
