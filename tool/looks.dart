import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:physilab/catalog/registry.dart';
import 'package:physilab/visualizations/looks.dart';

import 'sheet.dart';

/// Лист с рисунките на външния вид: OUT=/път/лист.png flutter test tool/looks.dart
void main() => test('looks', () async {
  await loadFonts();
  await sheet(
    Platform.environment['OUT'] ?? 'build/looks.png',
    [
      for (final e in Registry.all)
        if (Looks.has(e.id)) (e.id, (c, s) => LookPainter(e.id).paint(c, s)),
    ],
    tile: const Size(240, 130),
    cols: 10,
  );
});
