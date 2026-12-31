import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../core/tx.dart';
import '../digital/board.dart';
import '../digital/four_state.dart';
import '../digital/logic.dart';
import '../visualizations/palette.dart';

Color levelColor(String v) => switch (v) {
  '1' => C.yellow,
  '0' => C.blue,
  'Z' => C.dim,
  _ => C.red,
};

/// Разположение на блоковете и изводите в мрежа.
class BoardLayout {
  BoardLayout(this.board) {
    for (final (i, n) in Board.inputs.indexed) {
      pins[n] = Offset(5, 2.0 * i + 1);
    }
    var y = 0.0;
    for (final b in board.blocks) {
      final m = b.model, h = math.max(m.inputs.length, m.outputs.length) * 2.0 + 1;
      final p = board.at[b.id];
      final o = p == null ? Offset(11 + (b.id - 1) % 3 * 13, y) : Offset(p.$1.toDouble(), p.$2.toDouble());
      if ((b.id - 1) % 3 == 2) y += h + 3;
      boxes[b.id] = o & Size(8, h);
      for (final (k, n) in m.inputs.indexed) {
        sinks[(b.id, n)] = o + Offset(-1, 2.0 * k + 1.5);
      }
      for (final (k, n) in m.outputs.indexed) {
        pins[b.out(n)] = o + Offset(9, 2.0 * k + 1.5);
      }
    }
  }
  final Board board;

  /// Източници (входове на схемата и изходи на блокове) и входни изводи.
  final Map<String, Offset> pins = {};
  final Map<(int, String), Offset> sinks = {};
  final Map<int, Rect> boxes = {};

  Rect get bounds => [
    for (final o in pins.values) Rect.fromCircle(center: o, radius: 4),
    for (final r in boxes.values) r.inflate(2),
  ].reduce((a, b) => a.expandToInclude(b));

  /// Проводникът е начупена линия с вертикална част пред входа.
  static List<Offset> route(Offset a, Offset b, int lane) {
    final x = b.dx - .8 - lane % 4 * .5;
    if (x > a.dx) return [a, Offset(x, a.dy), Offset(x, b.dy), b];
    // Обратна връзка: минава под изходния блок.
    final y = math.max(a.dy, b.dy) + 3.5 + lane % 4 * .5;
    return [a, Offset(a.dx + .8, a.dy), Offset(a.dx + .8, y), Offset(x, y), Offset(x, b.dy), b];
  }
}

/// Поле за чертане: докосване на източник, после на вход прави връзка;
/// влаченето на блок го мести.
class LogicCanvas extends StatefulWidget {
  const LogicCanvas(this.board, {super.key, required this.value, required this.onWire, required this.onMove, required this.onInput});
  final Board board;
  final String Function(String net) value;
  final void Function(int block, String pin, String net) onWire;
  final void Function(int block, int x, int y) onMove;
  final void Function(String input) onInput;
  @override
  State<LogicCanvas> createState() => LogicCanvasState();
}

class LogicCanvasState extends State<LogicCanvas> {
  double _s = 12, _s0 = 12;
  Offset _off = const Offset(8, 8);
  Size _size = Size.zero;
  String? _from;
  int? _drag;
  Offset _grab = Offset.zero;
  Offset? _moved;

  /// Екранно място на извод – за тестове и помощни технологии.
  Offset screen(Offset g) => g * _s + _off;
  BoardLayout get layout => BoardLayout(widget.board);
  Offset _inv(Offset p) => (p - _off) / _s;

  void fit() {
    final b = layout.bounds;
    if (_size.isEmpty) return;
    _s = math.min(_size.width / b.width, _size.height / b.height).clamp(5.0, 26.0);
    _off = _size.center(Offset.zero) - b.center * _s;
  }

  T? _near<T>(Map<T, Offset> m, Offset g) {
    T? best;
    var d = math.max(1.0, 20 / _s);
    for (final e in m.entries) {
      final q = (e.value - g).distance;
      if (q < d) {
        d = q;
        best = e.key;
      }
    }
    return best;
  }

  void _tap(Offset p) {
    final g = _inv(p), l = layout, sink = _near(l.sinks, g), pin = _near(l.pins, g), f = _from;
    if (f != null && sink != null) {
      widget.onWire(sink.$1, sink.$2, f);
      setState(() => _from = null);
    } else if (pin != null) {
      if (pin == f && Board.inputs.contains(pin)) {
        // Второ докосване на същия вход сменя нивото му.
        widget.onInput(pin);
        setState(() => _from = null);
      } else {
        setState(() => _from = pin == f ? null : pin);
      }
    } else {
      setState(() => _from = null);
    }
  }

  void _start(ScaleStartDetails d) {
    _s0 = _s;
    final g = _inv(d.localFocalPoint), l = layout;
    _drag = null;
    if (d.pointerCount > 1) return;
    for (final e in l.boxes.entries) {
      if (e.value.contains(g)) {
        _drag = e.key;
        _grab = g - e.value.topLeft;
        _moved = e.value.topLeft;
      }
    }
  }

  void _update(ScaleUpdateDetails d) => setState(() {
    if (_drag != null) {
      final o = _inv(d.localFocalPoint) - _grab;
      _moved = Offset(o.dx.roundToDouble(), o.dy.roundToDouble());
      return;
    }
    _off += d.focalPointDelta;
    if (d.scale != 1) {
      final n = (_s0 * d.scale).clamp(4.0, 40.0);
      _off = d.localFocalPoint - (d.localFocalPoint - _off) * (n / _s);
      _s = n;
    }
  });

  void _end(ScaleEndDetails _) {
    final id = _drag, o = _moved;
    if (id != null && o != null && o != layout.boxes[id]!.topLeft) widget.onMove(id, o.dx.round(), o.dy.round());
    setState(() => _drag = _moved = null);
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      if (_size != box.biggest) {
        _size = box.biggest;
        fit();
      }
      final b = _drag == null || _moved == null ? widget.board : widget.board.move(_drag!, _moved!.dx.round(), _moved!.dy.round());
      return Stack(
        children: [
          Semantics(
            label: const Tx('Чертеж на цифровата схема', 'Drawing of the logic circuit').s,
            child: GestureDetector(
              onTapUp: (d) => _tap(d.localPosition),
              onScaleStart: _start,
              onScaleUpdate: _update,
              onScaleEnd: _end,
              child: ColoredBox(
                color: C.bg,
                child: ClipRect(
                  child: CustomPaint(size: Size.infinite, painter: LogicPainter(BoardLayout(b), widget.value, _s, _off, _from)),
                ),
              ),
            ),
          ),
          Positioned(
            left: 8,
            right: 56,
            bottom: 8,
            child: Text(
              _from == null
                  ? const Tx('Докоснете изход или вход A–H, после вход на блок.', 'Tap an output or input A–H, then a block input.').s
                  : const Tx(
                      'Изберете вход на блок. Второ докосване на A–H сменя нивото.',
                      'Choose a block input. A second tap on A–H toggles its level.',
                    ).s,
              style: const TextStyle(fontFamily: 'Manrope', color: C.dim, fontSize: 12),
            ),
          ),
          Positioned(
            right: 4,
            bottom: 4,
            child: IconButton(
              tooltip: const Tx('Покажи всичко', 'Show all').s,
              icon: const Icon(Icons.fit_screen_rounded, color: C.text),
              onPressed: () => setState(fit),
            ),
          ),
        ],
      );
    },
  );
}

class LogicPainter extends CustomPainter {
  LogicPainter(this.l, this.value, this.s, this.off, this.from);
  final BoardLayout l;
  final String Function(String) value;
  final double s;
  final Offset off;
  final String? from;

  /// Квадратен знак на елемента: & ≥1 =1 1.
  static String? sign(Block b) {
    if (b.type == 'tri') return '1 ▽';
    if (b.type.startsWith('line')) return '◇';
    final g = b.model.gates;
    if (g.length != 1) return null;
    return switch (g.single.kind) {
      GateKind.and || GateKind.nand => '&',
      GateKind.or || GateKind.nor => '≥1',
      GateKind.xor => '=1',
      GateKind.xnor => '=',
      GateKind.not || GateKind.buf => '1',
      GateKind.block => null,
    };
  }

  @override
  void paint(Canvas c, Size size) {
    Offset o(Offset g) => g * s + off;
    void text(String t, Offset at, double k, Color col, {double align = .5, double width = 8}) {
      final p = TextPainter(
        text: TextSpan(
          text: t,
          style: TextStyle(fontFamily: 'Manrope', color: col, fontSize: k * s, fontWeight: FontWeight.w600),
        ),
        textDirection: TextDirection.ltr,
        maxLines: 1,
        ellipsis: '…',
      )..layout(maxWidth: width * s);
      p.paint(c, o(at) - Offset(p.width * align, p.height / 2));
    }

    var lane = 0;
    for (final b in l.board.blocks) {
      for (final e in b.links.entries) {
        final a = l.pins[e.value], z = l.sinks[(b.id, e.key)];
        if (a == null || z == null) continue;
        final r = BoardLayout.route(a, z, lane++), p = Path()..moveTo(o(r[0]).dx, o(r[0]).dy);
        for (final q in r.skip(1)) {
          p.lineTo(o(q).dx, o(q).dy);
        }
        c.drawPath(
          p,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = math.max(1.4, s * .16)
            ..color = levelColor(value(e.value)),
        );
      }
    }
    for (final b in l.board.blocks) {
      final r = l.boxes[b.id]!, q = Rect.fromPoints(o(r.topLeft), o(r.bottomRight)), m = b.model;
      c
        ..drawRect(q, Paint()..color = C.bg2)
        ..drawRect(
          q,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.6
            ..color = C.text,
        );
      text('B${b.id}', r.topCenter - const Offset(0, .8), 1, C.dim);
      text(sign(b) ?? (b.type.startsWith('ic.') ? b.type.substring(3) : ''), r.center, 1.2, C.text, width: 4.4);
      final line = Paint()
        ..color = C.text
        ..strokeWidth = 1.4;
      for (final n in m.inputs) {
        final p = l.sinks[(b.id, n)]!;
        c.drawLine(o(p), o(p + const Offset(1, 0)), line);
        c.drawCircle(o(p), s * .28, Paint()..color = b.links.containsKey(n) ? C.text : C.orange);
        text(n, p + const Offset(1.3, 0), .9, C.dim, align: 0, width: 3);
      }
      final inverted = m.gates.length == 1 && const {GateKind.nand, GateKind.nor, GateKind.not, GateKind.xnor}.contains(m.gates.single.kind);
      for (final n in m.outputs) {
        final p = l.pins[b.out(n)]!;
        c.drawLine(o(p - const Offset(1, 0)), o(p), line);
        if (inverted) {
          c
            ..drawCircle(o(p - const Offset(.7, 0)), s * .3, Paint()..color = C.bg)
            ..drawCircle(
              o(p - const Offset(.7, 0)),
              s * .3,
              Paint()
                ..style = PaintingStyle.stroke
                ..color = C.text,
            );
        }
        text(n, p - const Offset(1.3, 0), .9, C.dim, align: 1, width: 3);
      }
    }
    for (final e in l.pins.entries) {
      final v = value(e.key), on = e.key == from;
      if (on) c.drawCircle(o(e.value), s * .9, Paint()..color = C.teal.withValues(alpha: .4));
      c.drawCircle(o(e.value), s * .36, Paint()..color = levelColor(v));
      if (Board.inputs.contains(e.key)) {
        text(const {'0', '1'}.contains(e.key) ? e.key : '${e.key} = $v', e.value - const Offset(.8, 0), 1.1, C.text, align: 1);
      } else {
        text(v, e.value + const Offset(.5, -.8), .9, levelColor(v), align: 0);
      }
    }
  }

  @override
  bool shouldRepaint(LogicPainter old) => true;
}

/// Следващо ниво при докосване в режима с четири нива.
L4 nextLevel(L4 v) => L4.values[(v.index + 1) % 4];
