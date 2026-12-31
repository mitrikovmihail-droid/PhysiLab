import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../core/linalg.dart';
import '../visualizations/palette.dart';

/// Диаграма на Смит: окръжности r = const и дъги x = const в равнината на Γ.
class SmithPainter extends CustomPainter {
  SmithPainter(this.points, {this.mark});
  final List<Complex> points;
  final int? mark;

  static void grid(Canvas c, Offset o, double r) {
    final p = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = C.grid.withValues(alpha: 1);
    c
      ..save()
      ..clipPath(Path()..addOval(Rect.fromCircle(center: o, radius: r)));
    for (final v in const [.2, .5, 1.0, 2.0, 5.0]) {
      c.drawCircle(o + Offset(r * v / (1 + v), 0), r / (1 + v), p);
      c.drawCircle(o + Offset(r, -r / v), r / v, p);
      c.drawCircle(o + Offset(r, r / v), r / v, p);
    }
    c
      ..drawLine(o - Offset(r, 0), o + Offset(r, 0), p)
      ..restore()
      ..drawCircle(o, r, p..color = C.dim);
  }

  @override
  void paint(Canvas c, Size size) {
    final o = size.center(Offset.zero), r = size.shortestSide / 2 - 6;
    grid(c, o, r);
    if (points.isEmpty) return;
    Offset at(Complex g) => o + Offset(g.re, -g.im) * r;
    final path = Path()..moveTo(at(points[0]).dx, at(points[0]).dy);
    for (final g in points.skip(1)) {
      path.lineTo(at(g).dx, at(g).dy);
    }
    c.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4
        ..color = C.yellow,
    );
    final m = points[math.min(mark ?? 0, points.length - 1)];
    c.drawCircle(at(m), 5, Paint()..color = C.teal);
  }

  @override
  bool shouldRepaint(SmithPainter old) => old.points != points || old.mark != mark;
}
