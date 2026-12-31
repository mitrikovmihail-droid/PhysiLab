import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';

import '../core/formula_ast.dart';
import '../visualizations/formula_view.dart';

/// Ред от документа: заглавие, текст, формула или рисунка.
sealed class PdfBlock {
  const PdfBlock();
}

class PdfText extends PdfBlock {
  const PdfText(this.text, {this.size = 11, this.bold = false, this.dim = false, this.gap = 4});
  final String text;
  final double size, gap;
  final bool bold, dim;
}

class PdfFormula extends PdfBlock {
  const PdfFormula(this.node);
  final FNode node;
}

class PdfPicture extends PdfBlock {
  const PdfPicture(this.paint, this.aspect);
  final void Function(Canvas c, Size s) paint;
  final double aspect;
}

/// Малък PDF 1.4 от изображения на страници A4. Формулите и буквите са
/// нарисувани със същия код и шрифтове като на екрана, затова изглеждат
/// еднакво навсякъде. Текстът в документа не може да се маркира.
Future<Uint8List> buildPdf(String title, List<PdfBlock> blocks, {double dpi = 170}) async {
  const pw = 595.0, ph = 842.0, m = 48.0;
  const ink = Color(0xFF10233A), dim = Color(0xFF4C6480);
  final k = dpi / 72, pages = <Uint8List>[];
  var rec = ui.PictureRecorder();
  late Canvas c;
  var y = m;
  void begin() {
    rec = ui.PictureRecorder();
    c = Canvas(rec)..scale(k);
    c.drawRect(const Rect.fromLTWH(0, 0, pw, ph), Paint()..color = const Color(0xFFFFFFFF));
    y = m;
  }

  final w = (pw * k).round(), h = (ph * k).round();
  Future<void> end() async {
    final pic = rec.endRecording(), img = await pic.toImage(w, h);
    final rgba = (await img.toByteData())!.buffer.asUint8List();
    final rgb = Uint8List(w * h * 3);
    for (var i = 0, j = 0; i < rgba.length; i += 4) {
      rgb[j++] = rgba[i];
      rgb[j++] = rgba[i + 1];
      rgb[j++] = rgba[i + 2];
    }
    pic.dispose();
    img.dispose();
    pages.add(Uint8List.fromList(zlib.encode(rgb)));
  }

  begin();
  Future<void> room(double need) async {
    if (y + need <= ph - m || y == m) return;
    await end();
    begin();
  }

  for (final b in blocks) {
    switch (b) {
      case PdfText():
        final tp = TextPainter(
          text: TextSpan(
            text: b.text,
            style: TextStyle(
              fontFamily: 'Manrope',
              fontFamilyFallback: const ['STIX', 'STIXMath'],
              fontSize: b.size,
              height: 1.35,
              fontWeight: b.bold ? FontWeight.w800 : FontWeight.w400,
              color: b.dim ? dim : ink,
            ),
          ),
          textDirection: TextDirection.ltr,
        )..layout(maxWidth: pw - 2 * m);
        await room(tp.height + b.gap);
        tp.paint(c, Offset(m, y));
        y += tp.height + b.gap;
      case PdfFormula():
        var size = 15.0;
        final l = FormulaLayout(ink);
        var lines = l.lines(b.node, size, pw - 2 * m);
        while (lines.any((e) => e.w > pw - 2 * m) && size > 7) {
          size *= .9;
          lines = l.lines(b.node, size, pw - 2 * m);
        }
        for (final f in lines) {
          final hh = f.asc + f.desc + 7;
          await room(hh);
          f.paint(c, Offset(m, y + 3 + f.asc));
          y += hh;
        }
      case PdfPicture():
        final ww = math.min(pw - 2 * m, 380.0), hh = ww / b.aspect;
        await room(hh + 10);
        c.save();
        c.translate(m, y);
        c.clipRect(Rect.fromLTWH(0, 0, ww, hh));
        b.paint(c, Size(ww, hh));
        c.restore();
        y += hh + 10;
    }
  }
  await end();

  final out = BytesBuilder(), offsets = <int>[];
  void raw(String s) => out.add(latin1.encode(s));
  void obj(String s) {
    offsets.add(out.length);
    raw('${offsets.length} 0 obj\n$s\nendobj\n');
  }

  void stream(String dict, List<int> data) {
    offsets.add(out.length);
    raw('${offsets.length} 0 obj\n<< $dict /Length ${data.length} >>\nstream\n');
    out.add(data);
    raw('\nendstream\nendobj\n');
  }

  final hex = StringBuffer('FEFF');
  for (final u in title.codeUnits) {
    hex.write(u.toRadixString(16).padLeft(4, '0'));
  }
  raw('%PDF-1.4\n');
  final n = pages.length;
  obj('<< /Type /Catalog /Pages 2 0 R >>');
  obj('<< /Type /Pages /Count $n /Kids [${[for (var i = 0; i < n; i++) '${4 + 3 * i} 0 R'].join(' ')}] >>');
  obj('<< /Title <$hex> /Producer (PhysiLab) >>');
  for (var i = 0; i < n; i++) {
    final id = 4 + 3 * i;
    obj(
      '<< /Type /Page /Parent 2 0 R /MediaBox [0 0 595 842] /Contents ${id + 1} 0 R '
      '/Resources << /XObject << /P ${id + 2} 0 R >> >> >>',
    );
    stream('', latin1.encode('q 595 0 0 842 0 0 cm /P Do Q'));
    stream('/Type /XObject /Subtype /Image /Width $w /Height $h /ColorSpace /DeviceRGB /BitsPerComponent 8 /Filter /FlateDecode', pages[i]);
  }
  final xref = out.length;
  raw('xref\n0 ${offsets.length + 1}\n0000000000 65535 f \n');
  for (final o in offsets) {
    raw('${'$o'.padLeft(10, '0')} 00000 n \n');
  }
  raw('trailer\n<< /Size ${offsets.length + 1} /Root 1 0 R /Info 3 0 R >>\nstartxref\n$xref\n%%EOF\n');
  return out.toBytes();
}
