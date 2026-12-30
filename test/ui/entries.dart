import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:physilab/catalog/registry.dart';
import 'package:physilab/features/entry/entry_screen.dart';

import 'harness.dart';

/// Отваря всеки запис от частта [k] от [n], пуска демонстрацията, минава през
/// разделите и всички демонстрации. Препълване, изключение или липсващ
/// бутон проваля теста. Езикът, темата и размерът на текста се редуват.
void sweep(int k, int n) {
  setUpAll(loadAppFonts);
  final list = [
    for (final (i, e) in Registry.all.indexed)
      if (i % n == k) e,
  ];
  for (final (i, e) in list.indexed) {
    testWidgets(e.id, (t) async {
      final en = i % 3 == 1, light = i % 4 == 2, big = i % 5 == 3, wide = i % 7 == 4;
      final s = await t.start(
        w: wide ? 740 : 360,
        h: wide ? 360 : 640,
        set: (s) => s
          ..lang = en ? 'en' : 'bg'
          ..dark = !light
          ..textScale = big ? 1.4 : 1
          ..formulaScale = big ? 1.4 : 1,
      );
      t.push(EntryScreen(e));
      await t.run(.5);
      expect(s.recent.first, e.id);
      for (var j = 0; j < e.demos.length; j++) {
        if (j > 0) {
          final chip = find.byKey(ValueKey('demo-$j'), skipOffstage: false);
          await t.tapVisible(chip);
          await t.run(.35);
          expect(t.widget<ChoiceChip>(chip).selected, isTrue);
        }
        final play = find.byIcon(Icons.play_arrow_rounded, skipOffstage: false).first;
        await t.tapVisible(play);
        await t.run(.1);
        expect(find.byIcon(Icons.pause_rounded), findsWidgets, reason: '${e.id}/$j');
        await t.run(.9);
        expect(t.takeException(), isNull);
      }
      for (final tab in en ? ['Parameters', 'Values', 'Theory'] : ['Параметри', 'Стойности', 'Теория']) {
        await t.tapAnd(find.text(tab).first, .15);
        expect(t.takeException(), isNull, reason: tab);
      }
      await t.close();
      expect(t.takeException(), isNull);
    });
  }
}
