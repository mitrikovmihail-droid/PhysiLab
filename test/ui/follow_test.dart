import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:physilab/catalog/registry.dart';
import 'package:physilab/features/entry/entry_screen.dart';

import 'harness.dart';

void main() {
  setUpAll(loadAppFonts);
  double offset(WidgetTester t) => t.state<ScrollableState>(find.byType(Scrollable).first).position.pixels;

  testWidgets('Стъпките се следват, но не и след като читателят се върне нагоре', (t) async {
    await t.start(set: (s) => s.lang = 'bg');
    t.push(EntryScreen(Registry.byId('dc.nodal')!));
    await t.run(.5);
    await t.tapVisible(find.byIcon(Icons.play_arrow_rounded, skipOffstage: false).first);
    await t.run(5);
    final down = offset(t);
    expect(down, greaterThan(100), reason: 'новите стъпки остават видими');
    await t.drag(find.byType(CustomScrollView), const Offset(0, 1500));
    await t.run(.3);
    expect(offset(t), 0);
    await t.run(6);
    expect(offset(t), 0, reason: 'няколко нови стъпки не местят екрана');
    await t.drag(find.byType(CustomScrollView), const Offset(0, -3000));
    await t.run(3);
    expect(offset(t), greaterThanOrEqualTo(down), reason: 'при стъпките следването продължава');
    await t.close();
  });

  testWidgets('Дълго име на опит се вижда цялото и се избира с докосване', (t) async {
    for (final scale in [1.0, 1.6]) {
      await t.start(
        w: 320,
        h: 640,
        set: (s) => s
          ..lang = 'bg'
          ..textScale = scale,
      );
      final e = Registry.byId('dc.nodal')!;
      t.push(EntryScreen(e));
      await t.run(.5);
      final chip = find.byKey(const ValueKey('demo-1'), skipOffstage: false);
      final text = find.text(e.demos[1].title.bg, skipOffstage: false);
      expect(t.getRect(chip).contains(t.getRect(text).topLeft), isTrue);
      expect(t.getRect(chip).contains(t.getRect(text).bottomRight), isTrue, reason: 'мащаб $scale');
      await t.tapVisible(chip);
      await t.run(.3);
      expect(t.widget<ChoiceChip>(chip).selected, isTrue);
      await t.close();
    }
  });
}
