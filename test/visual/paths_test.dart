import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:physilab/electronics/parts.dart';
import 'package:physilab/visualizations/part_painter.dart';
import 'package:physilab/visualizations/pen.dart';

/// §17: маркерът се движи по начертания символ, а не до него.
void main() {
  test('Вътрешният път на тока минава по начертана линия или в корпуса', () async {
    const half = 9, px = 20.0, w = 2 * half * 20;
    final bad = <String>[];
    var points = 0;
    for (final t in PartLib.all.values) {
      if (t.paths.isEmpty) continue;
      final n = t.pins.length, rec = PictureRecorder(), c = Canvas(rec);
      c
        ..translate(half * px, half * px)
        ..scale(px);
      PartPainter(
        c,
        PartState('X', t, t.defaults, List.filled(n, 0), List.filled(n, 0), List.filled(12, 0), 0),
        0,
        const RenderQuality(),
        idle: true,
      ).paint();
      final img = await rec.endRecording().toImage(w, w);
      final d = (await img.toByteData())!.buffer.asUint8List();
      // Има ли рисунка на разстояние до [r] от точката.
      bool near(double x, double y, double r) {
        final cx = (x + half) * px, cy = (y + half) * px, k = r * px;
        for (var j = (cy - k).floor(); j <= cy + k; j++) {
          for (var i = (cx - k).floor(); i <= cx + k; i++) {
            if (i < 0 || j < 0 || i >= w || j >= w) continue;
            if (d[4 * (j * w + i) + 3] > 60) return true;
          }
        }
        return false;
      }

      // Правоъгълник на корпуса: вътре пътят е условен.
      final bx = t.body.map((g) => g.x.abs()).reduce(math.max), by = t.body.map((g) => g.y.abs()).reduce(math.max);
      for (final p in t.paths) {
        for (var i = 0; i + 1 < p.pts.length; i++) {
          final (ax, ay) = p.pts[i];
          final (cx, cy) = p.pts[i + 1];
          for (var q = 0.0; q <= 1; q += .1) {
            final x = ax + (cx - ax) * q, y = ay + (cy - ay) * q;
            // Само участъкът извън вътрешността.
            if (x.abs() < bx * .92 && y.abs() < by * .92) continue;
            points++;
            if (!near(x, y, .3)) bad.add('${t.id} ${p.pin}: (${x.toStringAsFixed(1)}, ${y.toStringAsFixed(1)})');
          }
        }
      }
    }
    expect(points, greaterThan(500));
    expect(bad, isEmpty, reason: bad.join('\n'));
  });
}
