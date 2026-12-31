import 'package:flutter/widgets.dart';

import '../../calculator/spec.dart';
import '../../core/formula_ast.dart';
import '../../core/units.dart';
import '../../visualizations/palette.dart';
import '../../visualizations/pen.dart';

/// Точки от закона около решеното състояние: резултатът спрямо [axis].
(CalcQuantity, List<(double, double)>) graphPoints(Solution s, int root, String axis, [int n = 100]) {
  final q = s.spec.quantity(axis);
  if (!s.ok) return (q, const []);
  final v = s.values(root), x = v[axis]!, p = q.spec;
  var (a, b) = x == 0 ? (p == null ? (-1.0, 1.0) : (p.min * p.scale, p.max * p.scale)) : (x > 0 ? (0.0, 2 * x) : (2 * x, 0.0));
  if (q.angle && p != null) (a, b) = (p.min * p.scale, p.max * p.scale);
  if (q.integer) {
    a = p!.min * p.scale;
    b = (2 * x).clamp(a + 1, a + 200);
    n = (b - a).round();
  }
  final out = <(double, double)>[];
  for (var i = 0; i <= n; i++) {
    final t = a + (b - a) * i / n;
    if (!q.inside(t)) continue;
    final y = FormulaEvaluator((k) => k == axis ? t : v[k]).eval(s.spec.rhs);
    if (y.isFinite) out.add((t, y));
  }
  return (q, out);
}

class GraphPainter extends CustomPainter {
  GraphPainter(this.s, this.root, this.axis, this.units, {this.light = false});
  final Solution s;
  final int root;
  final String axis;
  final Map<String, Unit> units;
  final bool light;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = C.bg);
    canvas.save();
    final k = size.width / 400;
    canvas.scale(k);
    final h = size.height / k;
    final pen = Pen(canvas, Vals(const {}), 0);
    final (q, pts) = graphPoints(s, root, axis);
    final r = s.spec.result, ux = units[q.key]!, uy = units[r.key]!;
    final l = [for (final (x, y) in pts) (toUnit(x, ux), toUnit(y, uy))];
    if (l.length > 1) {
      final cy = toUnit(s.values(root)[r.key]!, uy), cx = toUnit(s.values(root)[q.key]!, ux);
      final ys = [for (final p in l) p.$2]..sort();
      var lo = ys.first, hi = ys.last;
      // Полюс: показваме областта около решението.
      final m = ys[ys.length ~/ 2], w = (ys[(ys.length * .85).floor()] - ys[(ys.length * .15).floor()]).abs() + (cy - m).abs();
      if (w > 0 && hi - lo > 12 * w) {
        lo = lo < m - 4 * w ? m - 4 * w : lo;
        hi = hi > m + 4 * w ? m + 4 * w : hi;
      }
      if (lo > 0) lo = 0;
      if (hi < 0) hi = 0;
      final x0 = l.map((e) => e.$1).reduce((a, b) => a < b ? a : b), x1 = l.map((e) => e.$1).reduce((a, b) => a > b ? a : b);
      final pad = hi == lo ? 1.0 : (hi - lo) * .08;
      String unit(Unit u) => u.symbol.isEmpty ? '–' : u.symbol;
      final p = pen.plot(
        Rect.fromLTWH(58, 30, 316, h - 66),
        x0,
        x1,
        lo == 0 ? 0 : lo - pad,
        hi == 0 && lo != 0 ? 0 : hi + pad,
        x: '${q.key}, ${unit(ux)}',
        y: '${r.key}, ${unit(uy)}',
      );
      p.pts(l, C.teal, w: 2.2);
      p.dot(cx, cy, C.yellow, guides: true);
    } else {
      pen.text(plainFormula(FormulaParser.parse(s.spec.formula)), Offset(200, h / 2), size: 16, c: C.dim, align: 0);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(GraphPainter o) => true;
}
