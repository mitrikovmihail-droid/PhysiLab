import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../catalog/entry.dart';
import '../electronics/parts.dart';
import '../visualizations/palette.dart';
import '../visualizations/part_painter.dart';
import '../visualizations/pen.dart' show RenderQuality;

/// Малки оригинални рисунки за разделите и записите.
class SectionGlyph extends CustomPainter {
  const SectionGlyph(this.kind, this.color);
  final String kind;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final k = size.shortestSide / 48;
    canvas.translate((size.width - 48 * k) / 2, (size.height - 48 * k) / 2);
    canvas.scale(k);
    final p = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..color = color;
    final f = Paint()..color = color;
    void l(double a, double b, double c, double d) => canvas.drawLine(Offset(a, b), Offset(c, d), p);
    void c(double x, double y, double r, [bool fill = false]) => canvas.drawCircle(Offset(x, y), r, fill ? f : p);
    void poly(List<double> q, {bool fill = false, bool close = false}) {
      final path = Path()..moveTo(q[0], q[1]);
      for (var i = 2; i < q.length; i += 2) {
        path.lineTo(q[i], q[i + 1]);
      }
      if (close) path.close();
      canvas.drawPath(path, fill ? f : p);
    }

    void wave(double x0, double x1, double y, double a, double n) {
      final path = Path()..moveTo(x0, y);
      for (var i = 1; i <= 60; i++) {
        path.lineTo(x0 + (x1 - x0) * i / 60, y - a * math.sin(2 * math.pi * n * i / 60));
      }
      canvas.drawPath(path, p);
    }

    switch (kind) {
      case 'laws' || 'mechanics':
        l(8, 6, 40, 6);
        l(24, 6, 34, 34);
        c(35, 37, 5, true);
        canvas.drawArc(const Rect.fromLTWH(-6, -24, 60, 60), 1.05, 1.05, false, p..strokeWidth = 1.2);
      case 'electrotech' || 'dcCircuits':
        poly([12, 34, 6, 34, 6, 12, 14, 12]);
        canvas.drawRect(const Rect.fromLTWH(14, 8, 20, 8), p);
        poly([34, 12, 42, 12, 42, 34, 28, 34]);
        l(20, 27, 20, 41);
        l(27, 30, 27, 38);
        l(12, 34, 20, 34);
      case 'electronics' || 'analog' || 'semi':
        c(26, 24, 17);
        l(4, 24, 18, 24);
        l(18, 14, 18, 34);
        poly([18, 20, 32, 11, 32, 3]);
        poly([18, 28, 32, 37, 32, 45]);
      case 'components' || 'passive':
        l(3, 16, 11, 16);
        canvas.drawRect(const Rect.fromLTWH(11, 11, 26, 10), p);
        l(37, 16, 45, 16);
        l(3, 36, 21, 36);
        l(21, 28, 21, 44);
        l(27, 28, 27, 44);
        l(27, 36, 45, 36);
      case 'digital' || 'gates' || 'combinational':
        canvas.drawPath(
          Path()
            ..moveTo(12, 9)
            ..lineTo(24, 9)
            ..arcToPoint(const Offset(24, 39), radius: const Radius.circular(15))
            ..lineTo(12, 39)
            ..close(),
          p,
        );
        l(3, 17, 12, 17);
        l(3, 31, 12, 31);
        l(39, 24, 46, 24);
      case 'sequential':
        poly([3, 16, 3, 8, 12, 8, 12, 16, 21, 16, 21, 8, 30, 8, 30, 16, 39, 16, 39, 8, 45, 8]);
        poly([3, 38, 12, 38, 12, 28, 30, 28, 30, 38, 45, 38]);
      case 'telecom' || 'links':
        l(24, 20, 16, 44);
        l(24, 20, 32, 44);
        l(19, 35, 29, 35);
        c(24, 17, 3, true);
        for (final r in [9.0, 15.0]) {
          canvas.drawArc(Rect.fromCircle(center: const Offset(24, 17), radius: r), -.7, 1.4, false, p);
          canvas.drawArc(Rect.fromCircle(center: const Offset(24, 17), radius: r), math.pi - .7, 1.4, false, p);
        }
      case 'lab':
        canvas.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(4, 8, 40, 28), const Radius.circular(3)), p);
        wave(9, 39, 22, 8, 2);
        l(14, 42, 34, 42);
      case 'constants':
        final t = TextPainter(
          text: TextSpan(
            text: 'ħ',
            style: TextStyle(fontFamily: 'STIX', fontStyle: FontStyle.italic, fontSize: 44, height: 1, color: color),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        t.paint(canvas, Offset(24 - t.width / 2, 24 - t.height / 2));
      case 'units':
        canvas.drawRect(const Rect.fromLTWH(3, 16, 42, 16), p);
        for (var i = 1; i < 8; i++) {
          l(3 + i * 5.25, 16, 3 + i * 5.25, i.isEven ? 25 : 21);
        }
      case 'calculator':
        canvas.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(9, 4, 30, 40), const Radius.circular(4)), p);
        canvas.drawRect(const Rect.fromLTWH(14, 9, 20, 8), p);
        for (var i = 0; i < 9; i++) {
          c(16 + (i % 3) * 8, 24.0 + (i ~/ 3) * 7, 1.6, true);
        }
      case 'experiments':
        poly([19, 5, 19, 18, 8, 39, 10, 43, 38, 43, 40, 39, 29, 18, 29, 5]);
        l(16, 5, 32, 5);
        l(13, 31, 35, 31);
        c(21, 37, 1.8, true);
        c(28, 35, 1.8, true);
      case 'favorites':
        poly([
          for (var i = 0; i < 10; i++) ...[
            24 + (i.isEven ? 19 : 8) * math.sin(i * math.pi / 5),
            25 - (i.isEven ? 19 : 8) * math.cos(i * math.pi / 5),
          ],
        ], close: true);
      case 'search':
        c(20, 20, 13);
        l(30, 30, 42, 42);
      case 'settings':
        for (final (y, x) in [(11.0, 31.0), (24.0, 15.0), (37.0, 27.0)]) {
          l(5, y, x - 5, y);
          c(x, y, 5);
          l(x + 5, y, 43, y);
        }
      case 'em':
        c(14, 24, 7);
        c(34, 24, 7);
        l(11, 24, 17, 24);
        l(14, 21, 14, 27);
        l(31, 24, 37, 24);
        canvas.drawArc(const Rect.fromLTWH(12, 6, 24, 18), math.pi * 1.1, math.pi * .8, false, p);
        canvas.drawArc(const Rect.fromLTWH(12, 24, 24, 18), math.pi * .1, math.pi * .8, false, p);
      case 'thermo':
        canvas.drawPath(
          Path()
            ..moveTo(19, 30)
            ..lineTo(19, 8)
            ..arcToPoint(const Offset(29, 8), radius: const Radius.circular(5))
            ..lineTo(29, 30),
          p,
        );
        c(24, 36, 8, true);
        l(24, 34, 24, 16);
      case 'fluids':
        wave(4, 44, 14, 4, 2);
        wave(4, 44, 25, 4, 2);
        wave(4, 44, 36, 4, 2);
      case 'waves' || 'acCircuits':
        l(4, 24, 44, 24);
        wave(4, 44, 24, 14, 1.5);
      case 'optics':
        poly([24, 8, 40, 38, 8, 38], close: true);
        l(2, 30, 16, 24);
        l(32, 24, 46, 28);
        l(32, 25, 45, 34);
      case 'quantum':
        c(24, 24, 3.5, true);
        for (var i = 0; i < 3; i++) {
          canvas.save();
          canvas.translate(24, 24);
          canvas.rotate(i * math.pi / 3);
          canvas.drawOval(Rect.fromCenter(center: Offset.zero, width: 42, height: 15), p);
          canvas.restore();
        }
      case 'nuclear':
        for (final (x, y, fill) in [
          (19.0, 19.0, true),
          (29.0, 18.0, false),
          (24.0, 27.0, false),
          (15.0, 28.0, false),
          (32.0, 28.0, true),
          (24.0, 36.0, true),
        ]) {
          c(x, y, 5, fill);
        }
      case 'relativity':
        c(24, 24, 7, true);
        canvas.drawOval(const Rect.fromLTWH(3, 17, 42, 14), p);
        canvas.drawArc(const Rect.fromLTWH(12, 12, 24, 24), math.pi * 1.1, math.pi * .8, false, p);
      case 'advanced':
        for (var i = 0; i < 3; i++) {
          for (var j = 0; j < 3; j++) {
            c(9 + i * 15, 9 + j * 15, 3, true);
            if (i < 2) l(12 + i * 15, 9 + j * 15, 21 + i * 15, 9 + j * 15);
            if (j < 2) l(9 + i * 15, 12 + j * 15, 9 + i * 15, 21 + j * 15);
          }
        }
      case 'machines' || 'electromech':
        c(24, 24, 18);
        c(24, 24, 3, true);
        for (var i = 0; i < 6; i++) {
          final a = i * math.pi / 3;
          l(24 + 8 * math.cos(a), 24 + 8 * math.sin(a), 24 + 14 * math.cos(a + .3), 24 + 14 * math.sin(a + .3));
        }
      case 'power' || 'supply':
        l(4, 24, 18, 24);
        l(18, 10, 18, 38);
        canvas.drawLine(const Offset(27, 17), const Offset(27, 31), p..strokeWidth = 5);
        p.strokeWidth = 2.2;
        l(29, 24, 44, 24);
        l(8, 12, 8, 18);
        l(5, 15, 11, 15);
      case 'meters':
        c(24, 26, 18);
        canvas.drawArc(const Rect.fromLTWH(12, 14, 24, 24), math.pi * 1.15, math.pi * .7, false, p..strokeWidth = 1.4);
        p.strokeWidth = 2.2;
        l(24, 30, 33, 18);
      case 'sensors':
        c(12, 24, 5, true);
        for (final r in [12.0, 20.0, 28.0]) {
          canvas.drawArc(Rect.fromCircle(center: const Offset(12, 24), radius: r), -.7, 1.4, false, p);
        }
      case 'coding':
        for (var i = 0; i < 4; i++) {
          for (var j = 0; j < 4; j++) {
            canvas.drawRect(
              Rect.fromLTWH(6 + i * 9.5, 6 + j * 9.5, 7, 7),
              (i * 7 + j * 5 + i * j) % 3 == 0 ? f : p
                ..strokeWidth = 1.4,
            );
          }
        }
      default:
        c(24, 24, 16);
    }
  }

  @override
  bool shouldRepaint(SectionGlyph old) => old.kind != kind || old.color != color;
}

const catColors = <Cat, Color>{
  Cat.mechanics: C.orange, Cat.em: C.blue, Cat.thermo: C.red, Cat.fluids: Color(0xFF38BDF8), Cat.waves: C.teal, //
  Cat.optics: C.yellow, Cat.quantum: C.violet, Cat.nuclear: C.green, Cat.relativity: C.pink, Cat.advanced: Color(0xFF94A3FF),
  Cat.dcCircuits: C.orange, Cat.acCircuits: C.teal, Cat.machines: C.green, Cat.analog: C.violet, Cat.power: C.red, Cat.meters: C.yellow,
  Cat.passive: C.orange,
  Cat.semi: C.green,
  Cat.supply: C.red,
  Cat.electromech: C.teal,
  Cat.sensors: C.blue,
  Cat.tubes: C.yellow,
  Cat.wiring: C.violet,
  Cat.gates: C.green,
  Cat.sequential: C.blue,
  Cat.combinational: C.violet,
  Cat.ics: C.orange,
  Cat.telecom: C.teal,
  Cat.links: C.orange,
  Cat.coding: C.violet,
};

/// За компоненти – истинският им схемен символ; за останалите – темата.
class EntryGlyph extends CustomPainter {
  const EntryGlyph(this.e, this.dark);
  final Entry e;
  final bool dark;
  @override
  void paint(Canvas canvas, Size size) {
    if (e.part == null) {
      final c = catColors[e.cat]!;
      SectionGlyph(e.cat.name, dark ? c : Color.lerp(c, const Color(0xFF000000), .42)!).paint(canvas, size);
      return;
    }
    PartGlyph(e.part!, dark).paint(canvas, size);
  }

  @override
  bool shouldRepaint(EntryGlyph old) => old.e != e || old.dark != dark;
}

/// Схемният символ на компонент, нарисуван с фабричните му параметри.
class PartGlyph extends CustomPainter {
  const PartGlyph(this.type, this.dark);
  final String type;
  final bool dark;
  @override
  void paint(Canvas canvas, Size size) {
    final t = PartLib.of(type);
    var m = 1.5;
    for (final g in [...t.body, for (final q in t.pins) q.at]) {
      m = math.max(m, math.max(g.x.abs(), g.y.abs()).toDouble());
    }
    if (!dark) {
      canvas.drawRRect(RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(6)), Paint()..color = C.bg);
    }
    canvas.translate(size.width / 2, size.height / 2);
    canvas.scale(size.shortestSide / 2 / (m + .15));
    PartPainter(
      canvas,
      PartState('', t, t.defaults, List.filled(t.pins.length, 0), List.filled(t.pins.length, 0), const [], 0),
      0,
      const RenderQuality(level: 1, glow: false),
      idle: true,
    ).paint();
  }

  @override
  bool shouldRepaint(PartGlyph old) => old.type != type || old.dark != dark;
}
