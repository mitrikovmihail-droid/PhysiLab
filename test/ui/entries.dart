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
      final play = find.byIcon(Icons.play_arrow_rounded);
      expect(play, findsWidgets);
      await t.tap(play.first);
      await t.run(1);
      expect(t.takeException(), isNull);
      for (final tab in en ? ['Parameters', 'Values', 'Theory'] : ['Параметри', 'Стойности', 'Теория']) {
        await t.tapAnd(find.text(tab).first, .15);
        expect(t.takeException(), isNull, reason: tab);
      }
      await t.close();
      expect(t.takeException(), isNull);
    });
  }
}
