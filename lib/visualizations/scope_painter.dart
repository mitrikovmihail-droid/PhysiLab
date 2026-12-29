import 'dart:math' as math;

import 'package:flutter/rendering.dart';

import '../core/format.dart';
import 'palette.dart';

class Trace {
  const Trace(this.name, this.unit, this.color, this.data);
  final String name, unit;
  final Color color;

  /// Равномерно разположени стойности в показвания интервал.
  final List<double> data;
}

/// Осцилоскоп: всяка величина има собствен мащаб, изписан в легендата.
class ScopePainter extends CustomPainter {
  ScopePainter(this.traces, {required this.cursor, required this.span, this.t0 = 0, this.xUnit = 's', this.xLabel, super.repaint});
  final List<Trace> traces;

  /// Положение на курсора 0…1; null – без курсор.
  final double? Function() cursor;
  final double span, t0;
  final String xUnit;
  final String? xLabel;

  @override
  void paint(Canvas canvas, Size size) {
    final r = Rect.fromLTRB(6, 20, size.width - 6, size.height - 15);
    canvas.drawRect(Offset.zero & size, Paint()..color = C.bg);
    final g = Paint()
      ..color = C.grid
      ..strokeWidth = .7;
    for (var i = 0; i <= 10; i++) {
      final x = r.left + r.width * i / 10;
      canvas.drawLine(Offset(x, r.top), Offset(x, r.bottom), g);
    }
    for (var i = 0; i <= 6; i++) {
      final y = r.top + r.height * i / 6;
      canvas.drawLine(Offset(r.left, y), Offset(r.right, y), g);
    }
    final f = cursor();
    var lx = r.left;
    // Величините с еднаква единица споделят обща скала.
    final scale = <String, (double, double)>{};
    for (final t in traces) {
      final lo = t.data.fold(0.0, math.min), hi = t.data.fold(0.0, math.max);
      final o = scale[t.unit];
      scale[t.unit] = o == null ? (lo, hi) : (math.min(o.$1, lo), math.max(o.$2, hi));
    }
    canvas.save();
    canvas.clipRect(r.inflate(1));
    for (final t in traces) {
      var (lo, hi) = scale[t.unit]!;
      if (hi - lo < 1e-15) {
        hi += 1e-15;
        lo -= 1e-15;
      }
      final pad = (hi - lo) * .06;
      lo -= pad;
      hi += pad;
      double y(double v) => r.bottom - (v - lo) / (hi - lo) * r.height;
      final n = t.data.length;
      final path = Path();
      final step = math.max(1, n ~/ (r.width * 1.5));
      // При разреждане се чертаят минимумът и максимумът от всяка група.
      for (var i = 0; i < n; i += step) {
        var a = t.data[i], b = a;
        for (var j = i; j < math.min(n, i + step); j++) {
          a = math.min(a, t.data[j]);
          b = math.max(b, t.data[j]);
        }
        final x = r.left + r.width * i / (n - 1);
        i == 0 ? path.moveTo(x, y(a)) : path.lineTo(x, y(a));
        if (b > a) path.lineTo(x, y(b));
      }
      canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.7
          ..strokeJoin = StrokeJoin.round
          ..color = t.color,
      );
      if (f != null && n > 1) {
        final i = (f * (n - 1)).clamp(0, n - 1).toDouble();
        final v = t.data[i.floor()] + (t.data[math.min(n - 1, i.floor() + 1)] - t.data[i.floor()]) * (i - i.floor());
        canvas.drawCircle(Offset(r.left + r.width * f, y(v)), 3.2, Paint()..color = t.color);
      }
    }
    if (f != null) {
      canvas.drawLine(Offset(r.left + r.width * f, r.top), Offset(r.left + r.width * f, r.bottom), Paint()..color = C.text.withValues(alpha: .5));
    }
    canvas.restore();
    for (final t in traces) {
      String v = '';
      if (f != null && t.data.isNotEmpty) v = ' ${fq(t.data[(f * (t.data.length - 1)).round().clamp(0, t.data.length - 1)], t.unit, 3)}';
      final tp = TextPainter(
        text: TextSpan(
          text: '${t.name}$v',
          style: TextStyle(fontFamily: 'Manrope', fontSize: 11, fontWeight: FontWeight.w600, color: t.color),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(lx, 3));
      lx += tp.width + 12;
      tp.dispose();
    }
    final tp = TextPainter(
      text: TextSpan(
        text: xLabel ?? '${fq(span / 10, xUnit, 3)}/div',
        style: const TextStyle(fontFamily: 'Manrope', fontSize: 10, color: C.dim),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, Offset(r.right - tp.width, r.bottom + 1));
    tp.dispose();
  }

  @override
  bool shouldRepaint(ScopePainter old) => true;
}
