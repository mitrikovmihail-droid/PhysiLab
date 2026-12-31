import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:physilab/app/theme.dart';
import 'package:physilab/core/tx.dart';
import 'package:physilab/features/demo/panels.dart';

void main() {
  for (final scale in [1.0, 2.0]) {
    testWidgets('Байт като текст: грешка, смяна на основа, минус, прилагане ×$scale', (t) async {
      t.view.physicalSize = const Size(360, 640);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      int? got;
      await t.pumpWidget(
        MaterialApp(
          theme: buildTheme(true),
          builder: (c, w) => MediaQuery(
            data: MediaQuery.of(c).copyWith(textScaler: TextScaler.linear(scale)),
            child: w!,
          ),
          home: Builder(
            builder: (c) => TextButton(
              onPressed: () async => got = await showDialog<int>(context: c, builder: (_) => const ByteDialog(Tx('байт', 'byte'), 173)),
              child: const Text('x'),
            ),
          ),
        ),
      );
      await t.tap(find.text('x'));
      await t.pumpAndSettle();
      final field = find.byKey(const ValueKey('byte-text'));
      String text() => t.widget<TextField>(field).controller!.text;
      bool ready() => t.widget<FilledButton>(find.byType(FilledButton)).onPressed != null;
      Future<void> base(int b) async {
        await t.ensureVisible(find.byKey(ValueKey('base-$b')));
        await t.tap(find.byKey(ValueKey('base-$b')));
        await t.pump();
      }

      expect(text(), '10101101');
      await base(16);
      expect(text(), 'AD');
      await t.enterText(field, 'AG');
      await t.pump();
      expect(ready(), isFalse);
      expect(find.textContaining('„G“'), findsOneWidget);
      // Невалидният текст не се губи и не се подменя при смяна на основата.
      await base(10);
      expect(text(), 'AG');
      await t.enterText(field, '256');
      await t.pump();
      expect(ready(), isFalse);
      await t.enterText(field, '-128');
      await t.pump();
      expect(ready(), isTrue);
      expect(find.textContaining('int8 = -128'), findsOneWidget);
      await t.tap(find.byType(FilledButton));
      await t.pumpAndSettle();
      expect(got, 128);
      expect(t.takeException(), isNull);
    });
  }
}
