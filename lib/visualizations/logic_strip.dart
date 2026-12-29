import 'dart:math' as math;

import 'package:flutter/rendering.dart';

import '../digital/logic.dart';
import 'palette.dart';

/// Таблица на истинност (колона = комбинация) или времедиаграма на сигналите.
class LogicStripPainter extends CustomPainter {
  LogicStripPainter({required this.circuit, this.table, required this.history, required this.progress, super.repaint});
  final LogicCircuit circuit;

  /// Редове (входове, изходи); null – рисува се времедиаграма.
  final List<(List<bool>, List<bool>)>? table;
  final List<Map<String, bool>> history;

  /// Изминала част от текущия такт 0…1.
  final double Function() progress;

  static const hi = Color(0xFF3DDC84);
  static const _slots = 12;

  @override
  void paint(Canvas c, Size z) {
    if (z.height < 24) return;
    final names = [...circuit.inputs, ...circuit.outputs], ni = circuit.inputs.length;
    c.drawRect(Offset.zero & z, Paint()..color = C.bg);
    final row = math.min(24.0, (z.height - 8) / names.length), fs = math.min(12.0, row * .62), y0 = (z.height - row * names.length) / 2;
    const left = 46.0;
    for (var i = 0; i < names.length; i++) {
      _t(c, names[i], Offset(left - 8, y0 + row * (i + .5)), fs, i < ni ? C.blue : C.yellow, 1);
    }
    final grid = Paint()
      ..color = C.line
      ..strokeWidth = .8;
    c.drawLine(Offset(8, y0 + row * ni), Offset(z.width - 8, y0 + row * ni), grid);
    final t = table;
    if (t != null) {
      final w = math.min(54.0, (z.width - left - 8) / t.length);
      final now = [for (final i in circuit.inputs) circuit[i]];
      for (var k = 0; k < t.length; k++) {
        final x = left + w * k, v = [...t[k].$1, ...t[k].$2];
        var same = true;
        for (var i = 0; i < ni; i++) {
          if (now[i] != v[i]) same = false;
        }
        if (same) {
          c.drawRRect(
            RRect.fromRectAndRadius(Rect.fromLTWH(x + 1, y0, w - 2, row * names.length), const Radius.circular(4)),
            Paint()..color = C.teal.withValues(alpha: .28),
          );
        }
        for (var i = 0; i < v.length; i++) {
          _t(c, v[i] ? '1' : '0', Offset(x + w / 2, y0 + row * (i + .5)), fs, v[i] ? hi : C.dim, 0);
        }
      }
      return;
    }
    // Времедиаграма: последните _slots стъпки; последната се изчертава плавно.
    final w = (z.width - left - 10) / _slots, n = history.length, from = math.max(0, n - _slots);
    for (var k = 0; k <= _slots; k++) {
      c.drawLine(Offset(left + w * k, y0), Offset(left + w * k, y0 + row * names.length), grid..color = C.grid);
    }
    for (var i = 0; i < names.length; i++) {
      double y(bool v) => y0 + row * (i + (v ? .18 : .82));
      final p = Path();
      for (var k = from; k < n; k++) {
        final v = history[k][names[i]] ?? false, x = left + w * (k - from), e = k == n - 1 ? x + w * progress().clamp(0.0, 1.0) : x + w;
        k == from ? p.moveTo(x, y(v)) : p.lineTo(x, y(v));
        p.lineTo(e, y(v));
      }
      c.drawPath(
        p,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.8
          ..strokeJoin = StrokeJoin.round
          ..color = i < ni ? C.blue : C.yellow,
      );
    }
  }

  void _t(Canvas c, String s, Offset o, double size, Color col, int align) {
    final tp = TextPainter(
      text: TextSpan(
        text: s,
        style: TextStyle(fontFamily: 'Manrope', fontFamilyFallback: const ['STIX'], fontSize: size, fontWeight: FontWeight.w600, color: col),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(c, Offset(o.dx - tp.width * (align + 1) / 2, o.dy - tp.height / 2));
    tp.dispose();
  }

  @override
  bool shouldRepaint(LogicStripPainter old) => true;
}
