import 'dart:math' as math;

import 'package:flutter/rendering.dart';

import '../digital/logic.dart';
import 'palette.dart';
import 'pen.dart' show RenderQuality;

/// Геометрия на цифрова схема: положение на изводите и трасета на
/// проводниците. Обща за рисуването, маркерите и докосването на входове.
class LogicLayout {
  LogicLayout(this.c) {
    var maxX = 0.0, maxY = 0.0;
    for (final g in c.gates) {
      maxX = math.max(maxX, g.x);
      maxY = math.max(maxY, g.y + _h(g));
    }
    for (var i = 0; i < c.inputs.length; i++) {
      // Входът се подравнява с първия извод, до който води, ако е свободно.
      inputAt[c.inputs[i]] = Offset(0, _inputY(i));
      maxY = math.max(maxY, _inputY(i));
    }
    width = maxX * colW + colW * .5 + gateW + 56;
    height = math.max(maxY, 1) * rowH + 40;
    _route();
  }

  final LogicCircuit c;
  static const colW = 128.0, rowH = 40.0, gateW = 54.0, x0 = 58.0;
  final Map<String, Offset> inputAt = {};
  final List<LogicWire> wires = [];
  late double width, height;

  /// Изходите са нагъсто: имената им се пишат отдясно, а не отгоре.
  bool tight = false;

  static double _h(LGate g) => g.kind == GateKind.block ? math.max(g.rows, 2) * .62 + .3 : 1;
  double _inputY(int i) => i * 1.0 + .5;

  Rect body(LGate g) {
    final h = g.kind == GateKind.block ? _h(g) * rowH : 34.0;
    return Rect.fromLTWH(x0 + (g.x - .5) * colW, 14 + g.y * rowH, g.kind == GateKind.block ? 72 : gateW, h);
  }

  Offset inPin(LGate g, int k) {
    final b = body(g);
    return Offset(b.left - 8, b.top + b.height * (k + .5) / g.ins.length);
  }

  Offset outPin(LGate g, int k) {
    final b = body(g);
    return Offset(b.right + 8, b.top + b.height * (k + .5) / g.outs.length);
  }

  Offset inputPin(String n) => Offset(x0 - 20, 14 + inputAt[n]!.dy * rowH);

  Offset? driver(String net) {
    if (inputAt.containsKey(net)) return inputPin(net);
    for (final g in c.gates) {
      final k = g.outs.indexOf(net);
      if (k >= 0) return outPin(g, k);
    }
    return null;
  }

  /// Минава ли хоризонтална отсечка през чужд елемент?
  bool _blocked(double y, double x0, double x1, Set<LGate> skip) =>
      c.gates.any((g) => !skip.contains(g) && body(g).inflate(3).overlaps(Rect.fromLTRB(math.min(x0, x1), y - .5, math.max(x0, x1), y + .5)));

  void _route() {
    // Всеки сигнал получава собствена вертикална писта пред колоната на
    // приемника, за да не се застъпват проводници на различни сигнали. Ако
    // пътят е преграден от елемент, сигналът минава по отделна линия отдолу.
    final track = <String, int>{};
    final used = <int, int>{};
    final lanes = <String, int>{};
    final bottom = c.gates.fold(0.0, (m, g) => math.max(m, body(g).bottom)) + 12;
    final low = math.max(bottom, 14 + (c.inputs.length - .5) * rowH + 16);
    double lane(String net) => low + lanes.putIfAbsent(net, () => lanes.length) * 12;
    final tall = <String, int>{};
    double drop(String net, double x) => x + 6 + (tall.putIfAbsent(net, () => tall.length) % 4) * 6;
    for (final g in c.gates) {
      for (var k = 0; k < g.ins.length; k++) {
        final net = g.ins[k], a = driver(net);
        if (a == null) continue;
        final b = inPin(g, k);
        final col = (g.x * 2).round();
        final key = '$net@$col';
        final t = track.putIfAbsent(key, () => used.update(col, (v) => v + 1, ifAbsent: () => 0));
        final vx = b.dx - 8 - (t % 7) * 7.0;
        final src = c.gates.where((e) => e.outs.contains(net)).toSet();
        if (b.dx > a.dx + 6) {
          final x = math.max(vx, a.dx + 3);
          if (_blocked(a.dy, a.dx, x, {...src, g})) {
            final y = lane(net), ax = drop(net, a.dx);
            wires.add(LogicWire(net, [a, Offset(ax, a.dy), Offset(ax, y), Offset(x, y), Offset(x, b.dy), b]));
          } else {
            wires.add(LogicWire(net, [a, Offset(x, a.dy), Offset(x, b.dy), b]));
          }
        } else {
          // Обратна връзка: минава под/над елементите.
          final e = src.first;
          final below = e.y >= g.y;
          final y = below ? math.max(body(e).bottom, body(g).bottom) + 7 + (t % 4) * 5 : math.min(body(e).top, body(g).top) - 6 - (t % 4) * 5;
          final ax = a.dx + 5 + (t % 4) * 5;
          wires.add(LogicWire(net, [a, Offset(ax, a.dy), Offset(ax, y), Offset(vx, y), Offset(vx, b.dy), b]));
        }
      }
    }
    final ends = <double>[];
    var outLow = low + lanes.length * 12 + 6;
    for (final o in c.outputs) {
      final a = driver(o);
      if (a == null) continue;
      final x = math.max(a.dx + 8, width - 40), src = c.gates.where((e) => e.outs.contains(o)).toSet();
      if (_blocked(a.dy, a.dx, x, src) || ends.any((y) => (y - a.dy).abs() < 24)) {
        final ax = drop(o, a.dx);
        outLow += ends.isEmpty || ends.last < outLow - 30 ? 8 : 0;
        wires.add(LogicWire(o, [a, Offset(ax, a.dy), Offset(ax, outLow), Offset(x, outLow)], output: true));
        ends.add(outLow);
        outLow += 32;
      } else {
        wires.add(LogicWire(o, [a, Offset(x, a.dy)], output: true));
        tight = tight || ends.any((y) => (y - a.dy).abs() < 34);
        ends.add(a.dy);
      }
    }
    if (tight) width += 50;
    for (final w in wires) {
      for (final p in w.pts) {
        height = math.max(height, p.dy + 16);
      }
    }
  }
}

class LogicWire {
  LogicWire(this.net, this.pts, {this.output = false});
  final String net;
  final List<Offset> pts;
  final bool output;
  double get length {
    var s = 0.0;
    for (var i = 1; i < pts.length; i++) {
      s += (pts[i] - pts[i - 1]).distance;
    }
    return s;
  }

  Offset at(double d) {
    for (var i = 1; i < pts.length; i++) {
      final n = (pts[i] - pts[i - 1]).distance;
      if (d <= n && n > 0) return Offset.lerp(pts[i - 1], pts[i], d / n)!;
      d -= n;
    }
    return pts.last;
  }
}

class LogicPainter extends CustomPainter {
  LogicPainter(this.c, this.layout, {required this.since, required this.q, this.started = true, super.repaint});
  final LogicCircuit c;
  final LogicLayout layout;

  /// Секунди от последната промяна на входовете.
  final ValueGetter<double> since;
  final RenderQuality q;
  final bool started;

  /// Показвано време за едно закъснение на елемент.
  static const delay = .42;
  static const hi = Color(0xFF3DDC84), lo = Color(0xFF4A6583);

  static (double, Offset) fit(LogicLayout l, Size s) {
    final k = math.min(math.min(s.width / l.width, s.height / l.height), 1.9);
    return (k, Offset((s.width - l.width * k) / 2, (s.height - l.height * k) / 2));
  }

  @override
  void paint(Canvas canvas, Size size) {
    final (k, o) = fit(layout, size);
    canvas.save();
    canvas.translate(o.dx, o.dy);
    canvas.scale(k);
    final t = since() / delay;
    final change = {for (final e in c.events) e.net: e};
    // Стойност, която вече е достигнала началото/края на проводника.
    bool val(String n, [double lag = 0]) {
      final e = change[n];
      return e != null && t < e.t + lag ? !e.value : c[n];
    }

    final p = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final ends = <String, List<LogicWire>>{};
    for (final w in layout.wires) {
      ends.putIfAbsent(w.net, () => []).add(w);
      final e = change[w.net];
      final f = e == null ? 1.0 : (t - e.t).clamp(0.0, 1.0);
      final path = Path()..moveTo(w.pts.first.dx, w.pts.first.dy);
      for (final x in w.pts.skip(1)) {
        path.lineTo(x.dx, x.dy);
      }
      final old = e == null ? c[w.net] : !e.value;
      canvas.drawPath(
        path,
        p
          ..color = (f >= 1 ? c[w.net] : old) ? hi : lo
          ..strokeWidth = (f >= 1 ? c[w.net] : old) ? 2.4 : 1.8,
      );
      if (e != null && f < 1 && f > 0) {
        final len = w.length, n = 24;
        final part = Path()..moveTo(w.pts.first.dx, w.pts.first.dy);
        for (var i = 1; i <= n; i++) {
          final x = w.at(len * f * i / n);
          part.lineTo(x.dx, x.dy);
        }
        final col = e.value ? hi : lo;
        canvas.drawPath(
          part,
          p
            ..color = col
            ..strokeWidth = 2.6,
        );
        final m = w.at(len * f);
        final c2 = e.value ? hi : const Color(0xFF7FA6D0);
        if (q.glow) {
          canvas.drawCircle(
            m,
            13,
            Paint()
              ..shader = RadialGradient(colors: [c2.withValues(alpha: .8), c2.withValues(alpha: 0)])
                  .createShader(Rect.fromCircle(center: m, radius: 13)),
          );
        }
        canvas.drawCircle(m, 4, Paint()..color = c2);
        canvas.drawCircle(m, 2, Paint()..color = const Color(0xFFFFFFFF));
      }
    }
    // Точки на разклонение – там, където два проводника на един сигнал се делят.
    ends.forEach((net, ws) {
      if (ws.length < 2) return;
      final xs = [for (final w in ws) w.pts[1]]..sort((a, b) => a.dx.compareTo(b.dx));
      for (var i = 0; i < xs.length - 1; i++) {
        canvas.drawCircle(xs[i], 3, Paint()..color = val(net) ? hi : lo);
      }
    });
    for (final g in c.gates) {
      _gate(canvas, g, [for (final o in g.outs) val(o)]);
    }
    for (final n in c.inputs) {
      final a = layout.inputPin(n);
      final v = val(n);
      final r = Rect.fromCenter(center: a.translate(-17, 0), width: 30, height: 24);
      canvas.drawRRect(RRect.fromRectAndRadius(r, const Radius.circular(6)), Paint()..color = v ? hi : const Color(0xFF1F3654));
      canvas.drawRRect(
        RRect.fromRectAndRadius(r, const Radius.circular(6)),
        p
          ..color = v ? hi : lo
          ..strokeWidth = 1.4,
      );
      _t(canvas, v ? '1' : '0', r.center, 13, v ? C.bg : C.text);
      _t(canvas, n, r.center.translate(0, -18), 11, C.dim);
    }
    for (final w in layout.wires.where((w) => w.output)) {
      final a = w.pts.last.translate(9, 0);
      final v = val(w.net, 1);
      if (v && q.glow) {
        canvas.drawCircle(
          a,
          22,
          Paint()
            ..shader = RadialGradient(colors: [hi.withValues(alpha: .7), hi.withValues(alpha: 0)])
                .createShader(Rect.fromCircle(center: a, radius: 22)),
        );
      }
      canvas.drawCircle(a, 9, Paint()..color = v ? hi : const Color(0xFF1F3654));
      canvas.drawCircle(
        a,
        9,
        p
          ..color = v ? hi : lo
          ..strokeWidth = 1.4,
      );
      _t(canvas, v ? '1' : '0', a, 11, v ? C.bg : C.text);
      _t(canvas, w.net, layout.tight ? a.translate(14, 0) : a.translate(0, -17), 11, C.dim, align: layout.tight ? -1 : 0);
    }
    canvas.restore();
  }

  void _t(Canvas c, String s, Offset o, double size, Color col, {int align = 0}) {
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

  void _gate(Canvas cv, LGate g, List<bool> outs) {
    final b = layout.body(g);
    final on = outs.any((e) => e);
    final col = on ? hi : C.blue;
    final p = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..strokeJoin = StrokeJoin.round
      ..color = col;
    final fill = Paint()..color = col.withValues(alpha: on ? .22 : .1);
    final inv = {GateKind.not, GateKind.nand, GateKind.nor, GateKind.xnor}.contains(g.kind);
    for (var k = 0; k < g.ins.length; k++) {
      final a = layout.inPin(g, k);
      var x = b.left;
      if (g.kind == GateKind.or || g.kind == GateKind.nor || g.kind == GateKind.xor || g.kind == GateKind.xnor) {
        final f = (a.dy - b.top) / b.height;
        x += 10 * 4 * f * (1 - f) * .55;
      }
      cv.drawLine(a, Offset(x, a.dy), p);
    }
    for (var k = 0; k < g.outs.length; k++) {
      cv.drawLine(Offset(b.right, layout.outPin(g, k).dy), layout.outPin(g, k), p);
    }
    final r = inv ? b.right - 9 : b.right;
    final path = Path();
    switch (g.kind) {
      case GateKind.and || GateKind.nand:
        final rad = b.height / 2;
        path
          ..moveTo(b.left, b.top)
          ..lineTo(r - rad, b.top)
          ..arcToPoint(Offset(r - rad, b.bottom), radius: Radius.circular(rad))
          ..lineTo(b.left, b.bottom)
          ..close();
      case GateKind.or || GateKind.nor || GateKind.xor || GateKind.xnor:
        path
          ..moveTo(b.left, b.top)
          ..quadraticBezierTo(r - b.width * .3, b.top, r, b.center.dy)
          ..quadraticBezierTo(r - b.width * .3, b.bottom, b.left, b.bottom)
          ..quadraticBezierTo(b.left + 11, b.center.dy, b.left, b.top);
        if (g.kind == GateKind.xor || g.kind == GateKind.xnor) {
          cv.drawPath(
            Path()
              ..moveTo(b.left - 5, b.top)
              ..quadraticBezierTo(b.left + 6, b.center.dy, b.left - 5, b.bottom),
            p,
          );
        }
      case GateKind.not || GateKind.buf:
        path
          ..moveTo(b.left, b.top)
          ..lineTo(r, b.center.dy)
          ..lineTo(b.left, b.bottom)
          ..close();
      case GateKind.block:
        path.addRRect(RRect.fromRectAndRadius(b, const Radius.circular(5)));
    }
    cv.drawPath(path, fill);
    cv.drawPath(path, p);
    if (inv) cv.drawCircle(Offset(b.right - 4.5, b.center.dy), 4.5, p);
    if (g.kind == GateKind.block) {
      _t(cv, g.label, b.topCenter.translate(0, -8), 11, C.text);
      for (var k = 0; k < g.inNames.length; k++) {
        final n = g.inNames[k];
        final y = layout.inPin(g, k).dy;
        if (n == '>') {
          cv.drawPath(
            Path()
              ..moveTo(b.left, y - 6)
              ..lineTo(b.left + 9, y)
              ..lineTo(b.left, y + 6),
            p..strokeWidth = 1.5,
          );
        } else {
          _t(cv, n, Offset(b.left + 5, y), 10, C.dim, align: -1);
        }
      }
      for (var k = 0; k < g.outNames.length; k++) {
        _t(cv, g.outNames[k], Offset(b.right - 5, layout.outPin(g, k).dy), 10, C.dim, align: 1);
      }
      if (g.info != null) _t(cv, g.info!(g), b.bottomCenter.translate(0, 8), 11, C.yellow);
    }
  }

  @override
  bool shouldRepaint(LogicPainter old) => true;
}
