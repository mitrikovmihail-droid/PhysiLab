import 'package:flutter_test/flutter_test.dart';
import 'package:physilab/digital/board.dart';
import 'package:physilab/laboratory/logic_lab.dart';

import 'harness.dart';

void main() {
  setUpAll(loadAppFonts);
  testWidgets('Свързване на AND, запис и възстановяване на тесен екран', (tester) async {
    final app = await tester.start(w: 320, h: 568);
    tester.push(const LogicLab());
    await tester.run(.5);
    Future<void> tap(Finder f) async {
      await tester.tapVisible(f);
      await tester.run(.5);
    }

    await tap(find.byTooltip('Добави блок'));
    await tap(find.text(Module.all['gt.and/0']!.title.s));
    await tap(find.text('A ← …'));
    await tap(find.text('B1 · A ← 1'));
    await tap(find.text('B ← …'));
    await tap(find.text('B1 · B ← 1'));
    expect(find.text('B1.Y = 1'), findsOneWidget);
    await tap(find.byTooltip('Запази копие'));
    expect(app.store.read('logic/boards'), isNotNull);
    await tap(find.byTooltip('Отмени'));
    await tap(find.byTooltip('Отвори'));
    await tap(find.text('Схема #1'));
    expect(find.text('B1.Y = 1'), findsOneWidget);
    await tester.close();
  });
}
