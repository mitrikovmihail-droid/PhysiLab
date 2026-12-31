import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:physilab/catalog/registry.dart';
import 'package:physilab/electronics/parts.dart';
import 'package:physilab/features/constants_screen.dart';
import 'package:physilab/features/entry/entry_screen.dart';
import 'package:physilab/features/favorites_screen.dart';
import 'package:physilab/features/search_screen.dart';
import 'package:physilab/features/settings_screen.dart';
import 'package:physilab/features/units_screen.dart';
import 'package:physilab/laboratory/lab_screen.dart';
import 'package:physilab/laboratory/logic_lab.dart';

import 'harness.dart';

/// §12 и §16: най-големият разрешен текст (2,2×), най-тесният екран,
/// двата езика, двете теми и завъртане, докато менюто е отворено.
void main() {
  setUpAll(loadAppFonts);

  Future<void> rotate(WidgetTester t) async {
    final s = t.view.physicalSize;
    for (var k = 0; k < 2; k++) {
      t.view.physicalSize = k == 0 ? Size(s.height, s.width) : s;
      await t.run(.3);
      expect(t.takeException(), isNull, reason: 'завъртане $k');
    }
  }

  for (final (w, h) in [(320.0, 568.0), (411.0, 914.0), (800.0, 1280.0)]) {
    for (final (lang, dark) in [('bg', true), ('en', false)]) {
      Future<void> open(WidgetTester t, Widget page) async {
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
        t.push(page);
        await t.run(.5);
        expect(t.takeException(), isNull, reason: '$page');
      }

      testWidgets('Екрани при 2,2× · ${w.round()}×${h.round()} $lang', (t) async {
        for (final page in <Widget>[
          const SearchScreen(),
          const ConstantsScreen(),
          const UnitsScreen(),
          const FavoritesScreen(),
          const SettingsScreen(),
          const LogicLab(),
          for (final id in ['dc.nodal', 'an.lm317', 'an.ne556', 'cb.atmega328p', 'tc.wdm', 'cd.radix', 'em.hysteresis', 'sq.jk'])
            EntryScreen(Registry.byId(id)!),
        ]) {
          await open(t, page);
          await rotate(t);
          await t.close();
        }
      });

      testWidgets('Лаборатория при 2,2× · палитра и менюта · ${w.round()}×${h.round()} $lang', (t) async {
        await open(t, const LabScreen());
        String s(String bg, String en) => lang == 'bg' ? bg : en;
        await t.tapVisible(find.byTooltip(s('Меню', 'Menu')));
        await t.run(.5);
        await rotate(t);
        await t.tapAt(const Offset(2, 2));
        await t.run(.5);
        await t.tapAnd(find.text(s('Компонент', 'Component')), .5);
        await rotate(t);
        // Всички групи в палитрата и първият компонент от всяка се виждат.
        final chips = find.descendant(of: find.byType(BottomSheet), matching: find.byType(ChoiceChip), skipOffstage: false);
        expect(chips.evaluate().length, PartGroup.values.length);
        for (var i = 0; i < PartGroup.values.length; i++) {
          final chip = chips.at(i);
          await t.tapVisible(chip);
          await t.run(.25);
          expect(t.widget<ChoiceChip>(chip).selected, isTrue);
          expect(t.takeException(), isNull, reason: PartGroup.values[i].name);
        }
        await t.close();
      });
    }
  }
}
