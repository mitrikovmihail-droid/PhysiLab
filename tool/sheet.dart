import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

/// Помощни функции за визуална проверка: рендират рисунки в PNG.
Future<void> loadFonts() async {
  TestWidgetsFlutterBinding.ensureInitialized();
  for (final (f, files) in [
    ('Manrope', ['Manrope_400Regular', 'Manrope_600SemiBold', 'Manrope_800ExtraBold']),
    ('STIX', ['STIXTwoText_400Regular', 'STIXTwoText_400Regular_Italic']),
    ('STIXMath', ['STIXTwoMath_400Regular']),
  ]) {
    final l = FontLoader(f);
    for (final x in files) {
      l.addFont(Future.value(ByteData.view(File('assets/fonts/$x.ttf').readAsBytesSync().buffer)));
    }
    await l.load();
  }
}

/// Рендира множество плочки в един лист.
Future<void> sheet(
  String path,
  List<(String, void Function(Canvas c, Size s))> tiles, {
  Size tile = const Size(400, 300),
  int cols = 4,
  double scale = 1,
}) async {
  final rec = ui.PictureRecorder();
  final c = Canvas(rec)..scale(scale);
  final rows = (tiles.length / cols).ceil();
  c.drawRect(Rect.fromLTWH(0, 0, cols * tile.width, rows * (tile.height + 16)), Paint()..color = const Color(0xFF000000));
  for (var i = 0; i < tiles.length; i++) {
    c.save();
    c.translate((i % cols) * tile.width, (i ~/ cols) * (tile.height + 16));
    final tp = TextPainter(
      text: TextSpan(
        text: tiles[i].$1,
        style: const TextStyle(fontFamily: 'Manrope', fontSize: 11, color: Color(0xFFFFFF00)),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(c, Offset.zero);
    c.translate(0, 16);
    c.clipRect(Offset.zero & tile);
    c.drawRect(Offset.zero & tile, Paint()..color = const Color(0xFF0B172A));
    tiles[i].$2(c, tile);
    c.restore();
  }
  final img = await rec.endRecording().toImage((cols * tile.width * scale).round(), (rows * (tile.height + 16) * scale).round());
  final b = await img.toByteData(format: ui.ImageByteFormat.png);
  File(path)
    ..parent.createSync(recursive: true)
    ..writeAsBytesSync(b!.buffer.asUint8List());
}
