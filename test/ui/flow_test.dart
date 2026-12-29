import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:physilab/storage/store.dart';

import '../../integration_test/flow.dart';
import 'harness.dart';

void main() {
  setUpAll(loadAppFonts);
  testWidgets('Пълен потребителски сценарий', (t) async {
    t.view
      ..physicalSize = const Size(780, 1688)
      ..devicePixelRatio = 2;
    addTearDown(t.view.reset);
    await userFlow(t, MemoryStore());
  });
}
