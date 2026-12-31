import 'dart:math' as math;
import 'dart:ui' show PointMode;

import 'package:flutter/gestures.dart';
import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';

import '../app/app_state.dart';
import '../core/tx.dart';
import '../electronics/schematic.dart';
import '../visualizations/circuit_painter.dart';
import '../visualizations/palette.dart';
import '../visualizations/pen.dart';
import 'lab_model.dart';

/// Работното поле: рисува схемата, приема жестове и движи симулацията.
class LabCanvas extends StatefulWidget {
  const LabCanvas(this.m, {super.key, required this.frame, required this.wiring, required this.labels, this.onWired});
  final LabModel m;

  /// Известява на всеки кадър – за осцилоскопа и показанията.
  final ValueNotifier<int> frame;
  final bool wiring, labels;
  final VoidCallback? onWired;
  @override
  State<LabCanvas> createState() => LabCanvasState();
}

class LabCanvasState extends State<LabCanvas> with SingleTickerProviderStateMixin {
  late final Ticker _ticker = createTicker(_tick);
  Duration _last = Duration.zero;
  double _acc = 0, _real = 0;

  double _scale = 22;
  Offset _off = Offset.zero;
  Size _size = Size.zero;

  /// Изгледът следва схемата, докато потребителят не го премести сам.
  bool _auto = true;

  /// Начало на проводник, който се прокарва.
  GP? from;
  GP? _target;
  List<GP> _ghost = const [];

  LabModel get m => widget.m;
  SchematicTransform get _tr => SchematicTransform(_scale, _off);

  @override
  void initState() {
    super.initState();
    m.addListener(_changed);
    _changed();
  }

  @override
  void didUpdateWidget(LabCanvas old) {
    super.didUpdateWidget(old);
    if (old.wiring && !widget.wiring) cancelWire();
    widget.frame.value++;
  }

  @override
  void dispose() {
    m.removeListener(_changed);
    _ticker.dispose();
    super.dispose();
  }

  void _changed() {
    final run = m.powered && !m.paused;
    if (run && !_ticker.isActive) {
      _last = Duration.zero;
      _ticker.start();
    } else if (!run && _ticker.isActive) {
      _ticker.stop();
    }
    widget.frame.value++;
  }

  void _tick(Duration d) {
    final dt = (d - _last).inMicroseconds / 1e6;
    _last = d;
    _acc += dt.clamp(0, .1);
    if (_acc + 1e-3 < 1 / AppState.read(context).effectiveFps) return;
    final s = _acc;
    _acc = 0;
    _real += s;
    m.advance(s * AppState.read(context).speed);
    widget.frame.value++;
  }

  void cancelWire() {
    from = null;
    _target = null;
    _ghost = const [];
    widget.frame.value++;
  }

  /// Показва цялата схема.
  void fit() {
    if (_size.isEmpty) return;
    if (m.sch.parts.isEmpty) {
      _scale = 22;
      _off = _size.center(Offset.zero);
    } else {
      // Горната ивица остава свободна за съобщенията.
      final top = math.min(56.0, _size.height * .18);
      final t = SchematicTransform.fit(m.sch, Size(_size.width, _size.height - top), pad: 1.8, maxScale: 26);
      _scale = t.scale;
      _off = t.offset + Offset(0, top);
    }
    _auto = true;
    widget.frame.value++;
  }

  /// Екранна точка (спрямо полето), в която е изчертана точка [g].
  Offset screen(GP g) => _tr.of(g.x.toDouble(), g.y.toDouble());

  GP get center {
    final o = _tr.inverse(_size.center(Offset.zero));
    return GP(o.dx.round(), o.dy.round());
  }

  void zoomBy(double k, [Offset? at]) {
    final c = at ?? _size.center(Offset.zero);
    final n = (_scale * k).clamp(6.0, 70.0);
    _off = c - (c - _off) * (n / _scale);
    _scale = n;
    _auto = false;
    widget.frame.value++;
  }

  /// След добавяне: новият компонент да се вижда.
  void reveal() {
    if (_auto) fit();
  }

  // ── Разпознаване на докоснатото ──

  double get _r => math.max(.75, 17 / _scale);

  GP? _pinAt(Offset g, double r) {
    GP? best;
    var d = r;
    for (final p in m.sch.parts) {
      for (final q in p.pinPoints) {
        final e = (Offset(q.x.toDouble(), q.y.toDouble()) - g).distance;
        if (e < d) {
          d = e;
          best = q;
        }
      }
    }
    return best;
  }

  (int, GP)? _wireAt(Offset g, double r) {
    (int, GP)? best;
    var d = r;
    for (var i = 0; i < m.sch.wires.length; i++) {
      final w = m.sch.wires[i].pts;
      for (var k = 0; k + 1 < w.length; k++) {
        final a = Offset(w[k].x.toDouble(), w[k].y.toDouble()), b = Offset(w[k + 1].x.toDouble(), w[k + 1].y.toDouble());
        final v = b - a;
        final t = (((g - a).dx * v.dx + (g - a).dy * v.dy) / v.distanceSquared).clamp(0.0, 1.0);
        final q = a + v * t;
        final e = (q - g).distance;
        if (e < d) {
          d = e;
          best = (i, GP(q.dx.round(), q.dy.round()));
        }
      }
    }
    return best;
  }

  Part? _partAt(Offset g) {
    Part? best;
    var d = double.infinity;
    for (final p in m.sch.parts) {
      var r = Rect.fromCircle(center: Offset(p.at.x.toDouble(), p.at.y.toDouble()), radius: .6);
      for (final b in p.def.body) {
        final q = p.at + b.rot(p.rot);
        r = r.expandToInclude(Rect.fromCircle(center: Offset(q.x.toDouble(), q.y.toDouble()), radius: .15));
      }
      final e = (Offset(p.at.x.toDouble(), p.at.y.toDouble()) - g).distance;
      if (r.contains(g) && e < d) {
        d = e;
        best = p;
      }
    }
    return best;
  }

  GP _snap(Offset g) => _pinAt(g, _r * 1.4) ?? _wireAt(g, _r)?.$2 ?? GP(g.dx.round(), g.dy.round());

  // ── Жестове ──

  void _tap(TapUpDetails d) {
    final g = _tr.inverse(d.localPosition);
    if (from != null) {
      final to = _snap(g);
      final ends = _pinAt(g, _r * 1.4) != null || _wireAt(g, _r) != null;
      if (to == from) {
        cancelWire();
        return;
      }
      m.connect(from!, to);
      // Проводник, завършил на празно място, продължава оттам.
      from = ends ? null : to;
      _ghost = const [];
      _target = null;
      if (ends) widget.onWired?.call();
      widget.frame.value++;
      return;
    }
    final pin = _pinAt(g, _r);
    if (pin != null || widget.wiring) {
      from = pin ?? _snap(g);
      m.select(null);
      widget.frame.value++;
      return;
    }
    final p = _partAt(g);
    if (p != null) {
      if (m.isToggle(p)) m.toggle(p);
      m.select(p.id);
      return;
    }
    final w = _wireAt(g, _r);
    w == null ? m.select(null) : m.select(null, wire: w.$1);
  }

  Offset _start = Offset.zero;
  double _scale0 = 1;
  bool _moving = false, _drawing = false;

  void _onStart(ScaleStartDetails d) {
    _scale0 = _scale;
    _start = _tr.inverse(d.localFocalPoint);
    _moving = _drawing = false;
    if (d.pointerCount > 1) return;
    final pin = _pinAt(_start, _r);
    if (widget.wiring) {
      from = pin ?? _snap(_start);
      _drawing = true;
      return;
    }
    final p = _partAt(_start);
    if (p != null) {
      _moving = true;
      m.beginMove(p.id);
    }
  }

  void _onUpdate(ScaleUpdateDetails d) {
    if (d.pointerCount > 1 && (_moving || _drawing)) {
      if (_moving) m.endMove();
      if (_drawing) cancelWire();
      _moving = _drawing = false;
      _scale0 = _scale / d.scale;
    }
    final g = _tr.inverse(d.localFocalPoint);
    if (_moving) {
      final k = g - _start;
      m.moveBy(k.dx.round(), k.dy.round());
    } else if (_drawing) {
      final t = _snap(g);
      if (t != _target) {
        _target = t;
        _ghost = m.preview(from!, t);
        widget.frame.value++;
      }
    } else {
      _off += d.focalPointDelta;
      _auto = false;
      if (d.scale != 1) {
        final n = (_scale0 * d.scale).clamp(6.0, 70.0);
        _off = d.localFocalPoint - (d.localFocalPoint - _off) * (n / _scale);
        _scale = n;
      }
      widget.frame.value++;
    }
  }

  void _onEnd(ScaleEndDetails d) {
    if (_moving) m.endMove();
    if (_drawing) {
      final a = from, b = _target;
      cancelWire();
      if (a != null && b != null && a != b) {
        m.connect(a, b);
        widget.onWired?.call();
      }
    }
    _moving = _drawing = false;
  }

  @override
  Widget build(BuildContext context) {
    final app = AppState.of(context);
    return LayoutBuilder(
      builder: (context, box) {
        if (_size != box.biggest) {
          // При отваряне на панел центърът на изгледа остава на място.
          final d = box.biggest.center(Offset.zero) - _size.center(Offset.zero);
          _size = box.biggest;
          _auto ? WidgetsBinding.instance.addPostFrameCallback((_) => mounted ? fit() : null) : _off += d;
        }
        return Semantics(
          label: const Tx('Работно поле със схемата', 'Workspace with the circuit').s,
          child: Listener(
            onPointerSignal: (e) {
              if (e is PointerScrollEvent) zoomBy(math.exp(-e.scrollDelta.dy / 400), e.localPosition);
            },
            child: GestureDetector(
              onTapUp: _tap,
              onScaleStart: _onStart,
              onScaleUpdate: _onUpdate,
              onScaleEnd: _onEnd,
              child: ColoredBox(
                color: C.bg,
                child: ClipRect(
                  child: RepaintBoundary(
                    child: CustomPaint(size: Size.infinite, painter: _LabPainter(this, app.quality, widget.labels, widget.frame)),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _LabPainter extends CustomPainter {
  _LabPainter(this.s, this.q, this.labels, Listenable repaint) : super(repaint: repaint);
  final LabCanvasState s;
  final RenderQuality q;
  final bool labels;

  @override
  void paint(Canvas c, Size size) {
    final m = s.m, tr = s._tr, k = tr.scale;
    // Мрежа от точки; при намаляване се разрежда.
    final step = k < 11 ? 4 : (k < 18 ? 2 : 1);
    final a = tr.inverse(Offset.zero), b = tr.inverse(size.bottomRight(Offset.zero));
    final dots = <Offset>[
      for (var x = (a.dx / step).floor() * step; x <= b.dx; x += step)
        for (var y = (a.dy / step).floor() * step; y <= b.dy; y += step) tr.of(x.toDouble(), y.toDouble()),
    ];
    c.drawPoints(
      PointMode.points,
      dots,
      Paint()
        ..color = C.grid
        ..strokeWidth = 2
        ..strokeCap = StrokeCap.round,
    );
    final w = m.selectedWire;
    if (w != null && w < m.sch.wires.length) {
      _line(c, tr, m.sch.wires[w].pts, C.yellow.withValues(alpha: .45), k * .4);
    }
    CircuitPainter(
      rt: m.live,
      editable: m.live == null ? m.sch : null,
      time: () => 0,
      tick: () => s._real,
      q: q,
      labels: labels,
      selected: m.selected,
      transform: tr,
      liveSnap: () => m.snap,
      livePhase: m.phase,
      liveMax: () => m.maxCurrent,
      focus: {
        for (final i in m.issues)
          if (i.level == IssueLevel.error) ...i.parts,
      },
    ).paint(c, size);
    if (m.thermal) _heat(c, tr);
    // Изводи: празен кръг – свободен, плътен – свързан.
    final loose = <GP>{};
    final seen = <GP, int>{};
    for (final p in m.sch.parts) {
      for (final g in p.pinPoints) {
        seen.update(g, (v) => v + 1, ifAbsent: () => 1);
      }
    }
    for (final g in seen.keys) {
      if (seen[g]! > 1) continue;
      final hit = m.sch.wires.any((w) {
        for (var i = 0; i + 1 < w.pts.length; i++) {
          final p = w.pts[i], q = w.pts[i + 1];
          if (p.x == q.x ? g.x == p.x && (g.y - p.y) * (g.y - q.y) <= 0 : g.y == p.y && (g.x - p.x) * (g.x - q.x) <= 0) return true;
        }
        return false;
      });
      if (!hit) loose.add(g);
    }
    for (final g in loose) {
      final o = tr.of(g.x.toDouble(), g.y.toDouble());
      c.drawCircle(o, math.max(3.5, k * .2), Paint()..color = C.bg);
      c.drawCircle(
        o,
        math.max(3.5, k * .2),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.8
          ..color = C.yellow,
      );
    }
    if (s._ghost.length > 1) _line(c, tr, s._ghost, C.teal.withValues(alpha: .8), k * .16);
    final f = s.from;
    if (f != null) {
      final o = tr.of(f.x.toDouble(), f.y.toDouble());
      c.drawCircle(o, math.max(8, k * .5), Paint()..color = C.teal.withValues(alpha: .3));
      c.drawCircle(o, math.max(4, k * .22), Paint()..color = C.teal);
    }
  }

  /// Топлинен изглед: цветно петно и температура върху всеки компонент.
  void _heat(Canvas c, SchematicTransform tr) {
    final m = s.m;
    for (final p in m.sch.parts) {
      final t = m.temperature(p);
      if (t == null || !t.isFinite) continue;
      final o = tr.of(p.at.x.toDouble(), p.at.y.toDouble()), r = tr.scale * 2.2, col = heatColor(t);
      c.drawCircle(
        o,
        r,
        Paint()
          ..shader = RadialGradient(colors: [col.withValues(alpha: .85), col.withValues(alpha: .35), col.withValues(alpha: 0)])
              .createShader(Rect.fromCircle(center: o, radius: r)),
      );
      final text = TextPainter(
        text: TextSpan(
          text: '${t.round()} °C',
          style: TextStyle(
            fontFamily: 'Manrope',
            color: C.text,
            fontSize: math.max(10, tr.scale * .6),
            fontWeight: FontWeight.w700,
            backgroundColor: C.bg.withValues(alpha: .7),
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      text.paint(c, o - Offset(text.width / 2, text.height / 2));
    }
  }

  static void _line(Canvas c, SchematicTransform tr, List<GP> l, Color col, double w) {
    final p = Path()..moveTo(tr.of(l[0].x.toDouble(), l[0].y.toDouble()).dx, tr.of(l[0].x.toDouble(), l[0].y.toDouble()).dy);
    for (final g in l.skip(1)) {
      final o = tr.of(g.x.toDouble(), g.y.toDouble());
      p.lineTo(o.dx, o.dy);
    }
    c.drawPath(
      p,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = w
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..color = col,
    );
  }

  @override
  bool shouldRepaint(_LabPainter old) => true;
}

/// Условен цвят за температура от 20 до 150 °C.
Color heatColor(double t) {
  const stops = [Color(0xFF1B2A8A), Color(0xFF7A2AA8), Color(0xFFE0402F), Color(0xFFFF9D1E), Color(0xFFFFF3B0)];
  final x = ((t - 20) / 130).clamp(0.0, 1.0) * (stops.length - 1), i = math.min(x.floor(), stops.length - 2);
  return Color.lerp(stops[i], stops[i + 1], x - i)!;
}
