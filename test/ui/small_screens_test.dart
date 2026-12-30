import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' show Icons, Widget;
import 'package:physilab/catalog/registry.dart';
import 'package:physilab/features/constants_screen.dart';
import 'package:physilab/features/entry/entry_screen.dart';
import 'package:physilab/features/favorites_screen.dart';
import 'package:physilab/features/search_screen.dart';
import 'package:physilab/features/settings_screen.dart';
import 'package:physilab/features/units_screen.dart';
import 'package:physilab/laboratory/lab_screen.dart';

import 'harness.dart';

/// Отворена клавиатура и разделен екран: наличната височина е много малка.
void main() {
  setUpAll(loadAppFonts);
  final screens = <String, Widget Function()>{
    'закон': () => EntryScreen(Registry.byId('em.ohm')!),
    'сцена': () => EntryScreen(Registry.byId('mech.newton2')!),
    'преходен процес': () => EntryScreen(Registry.byId('tr.rc')!),
    'логическа схема': () => EntryScreen(Registry.byId('sq.jk')!),
    'лаборатория': LabScreen.new,
    'търсене': SearchScreen.new,
    'константи': ConstantsScreen.new,
    'единици': UnitsScreen.new,
    'любими': FavoritesScreen.new,
    'настройки': SettingsScreen.new,
  };
  for (final MapEntry(key: name, value: build) in screens.entries) {
    for (final (w, h, kb) in [(360.0, 640.0, 330.0), (320.0, 480.0, 260.0), (360.0, 260.0, 0.0), (640.0, 320.0, 200.0), (840.0, 260.0, 0.0)]) {
      testWidgets('$name ${w.round()}×${h.round()}, клавиатура ${kb.round()}', (t) async {
        await t.start(w: w, h: h);
        t.view.viewInsets = FakeViewPadding(bottom: kb * 2);
        final page = build();
        t.push(page);
        await t.run(.6);
        expect(t.takeException(), isNull);
        final play = find.byIcon(Icons.play_arrow_rounded);
        if (page is EntryScreen || play.evaluate().isNotEmpty) {
          await t.tapVisible(find.byIcon(Icons.play_arrow_rounded, skipOffstage: false).first);
          if (page is EntryScreen) expect(find.byIcon(Icons.pause_rounded), findsWidgets);
          await t.run(1);
        }
        // Клавиатурата се скрива постепенно, както на истински телефон.
        for (final k in [.7, .4, .1, 0.0]) {
          t.view.viewInsets = FakeViewPadding(bottom: kb * 2 * k);
          await t.pump(const Duration(milliseconds: 40));
          expect(t.takeException(), isNull, reason: 'клавиатура $k');
        }
        await t.close();
      });
    }
  }
}
