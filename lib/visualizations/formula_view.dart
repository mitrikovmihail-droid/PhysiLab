import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

import '../core/formula_ast.dart';
import '../core/tx.dart';

/// Изчислен блок от формула: размери спрямо базовата линия и рисуване.
class FormulaBox {
  FormulaBox(this.w, this.asc, this.desc, this.paint);
  final double w, asc, desc;
  final void Function(Canvas c, Offset o) paint; // o – ляв край на базовата линия
}

/// Собствен типографски изобразител за формули: дроби, индекси, степени,
/// корени, вектори и цветови акценти. Работи офлайн и без външни пакети.
class FormulaLayout {
  FormulaLayout(this.color, {this.colorOf});
  final Color color;

  /// Акцент по ключ на символ (цвят на съответния компонент).
  final Color? Function(String key)? colorOf;

  static const _spaced = '=≈≠<>≤≥→∝±⇒⇔∈+-×∧∨⊕∥';

  FormulaBox _text(String s, double size, {bool italic = false, Color? c, bool math_ = false}) {
    final tp = TextPainter(
      text: TextSpan(
        text: s,
        style: TextStyle(
          fontFamily: math_ ? 'STIXMath' : 'STIX',
          fontFamilyFallback: const ['STIXMath', 'STIX', 'Manrope'],
          fontSize: size,
          height: 1.2,
          fontStyle: italic ? FontStyle.italic : FontStyle.normal,
          color: c ?? color,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    final base = tp.computeDistanceToActualBaseline(TextBaseline.alphabetic);
    return FormulaBox(tp.width, size * 0.74, size * 0.22, (cv, o) => tp.paint(cv, o.translate(0, -base)));
  }

  FormulaBox _hbox(List<FormulaBox> l) {
    var w = 0.0, a = 0.0, d = 0.0;
    for (final b in l) {
      w += b.w;
      a = math.max(a, b.asc);
      d = math.max(d, b.desc);
    }
    return FormulaBox(w, a, d, (c, o) {
      var x = o.dx;
      for (final b in l) {
        b.paint(c, Offset(x, o.dy));
        x += b.w;
      }
    });
  }

  FormulaBox _space(double w) => FormulaBox(w, 0, 0, (_, _) {});

  static bool _italic(String s) => RegExp(r'^Δ?[a-zA-Zα-ωħφϕϑ]′*$').hasMatch(s);

  FormulaBox build(FNode n, double size) {
    switch (n) {
      case FRow(:final items):
        final out = <FormulaBox>[];
        for (var i = 0; i < items.length; i++) {
          final it = items[i];
          if (it is FFunc && i > 0 && items[i - 1] is! FOp) out.add(_space(size * 0.12));
          // Унарният минус е без разстояние след него.
          if (it is FOp && (it.op == '-' || it.op == '+') && (i == 0 || items[i - 1] is FOp)) {
            out.add(_text(it.op == '-' ? '−' : '+', size));
          } else {
            out.add(build(it, size));
          }
          if (it is FFunc || (it is FPow && it.base is FFunc)) {
            if (i + 1 < items.length && items[i + 1] is! FGroup) out.add(_space(size * 0.14));
          }
        }
        return _hbox(out);
      case FSym(:final base, :final sub, :final key):
        final c = colorOf?.call(key);
        final b = _text(base, size, italic: _italic(base), c: c);
        if (sub == null) return b;
        final s = FormulaLayout(c ?? color)._subBuild(sub, size * 0.68);
        final drop = size * 0.22;
        return FormulaBox(b.w + s.w + size * 0.03, b.asc, math.max(b.desc, drop + s.desc), (cv, o) {
          b.paint(cv, o);
          s.paint(cv, o.translate(b.w + size * 0.02, drop));
        });
      case FNum(:final text):
        return _text(Lang.bg ? text.replaceAll('.', ',') : text, size);
      case FOp(:final op):
        final big = '∑∫∮'.contains(op);
        final t = _text(op == '-' ? '−' : op, big ? size * 1.35 : size, math_: big);
        if (_spaced.contains(op)) return _hbox([_space(size * .22), t, _space(size * .22)]);
        if (op == '·') return _hbox([_space(size * .08), t, _space(size * .08)]);
        if (op == ',' || op == ';') return _hbox([t, _space(size * .25)]);
        return t;
      case FText(:final text):
        return _text(text, size);
      case FFunc(:final name):
        return name == 'log2' ? _hbox([_text('log', size), _shift(_text('2', size * .68), size * .22)]) : _text(name, size);
      case FFrac(:final num, :final den):
        final a = build(num, size * 0.86), b = build(den, size * 0.86);
        final w = math.max(a.w, b.w) + size * 0.3;
        final axis = size * 0.27, gap = size * 0.14;
        return FormulaBox(w + size * .12, axis + gap + a.desc + a.asc, -axis + gap + b.asc + b.desc, (cv, o) {
          final x = o.dx + size * .06;
          a.paint(cv, Offset(x + (w - a.w) / 2, o.dy - axis - gap - a.desc));
          b.paint(cv, Offset(x + (w - b.w) / 2, o.dy - axis + gap + b.asc));
          cv.drawLine(
            Offset(x, o.dy - axis),
            Offset(x + w, o.dy - axis),
            Paint()
              ..color = color
              ..strokeWidth = math.max(1, size * .055),
          );
        });
      case FSqrt(:final arg, :final index):
        final a = build(arg, size);
        final hw = size * .52, top = a.asc + size * .14;
        final idx = index == null ? null : build(index, size * .5);
        final pre = idx == null ? 0.0 : math.max(0.0, idx.w - size * .22);
        return FormulaBox(pre + hw + a.w + size * .1, top + size * .06, a.desc, (cv, o) {
          final p = Paint()
            ..color = color
            ..style = PaintingStyle.stroke
            ..strokeJoin = StrokeJoin.round
            ..strokeWidth = math.max(1, size * .06);
          final x = o.dx + pre;
          cv.drawPath(
            Path()
              ..moveTo(x + size * .04, o.dy - size * .28)
              ..lineTo(x + size * .15, o.dy - size * .34)
              ..lineTo(x + size * .3, o.dy + a.desc * .8)
              ..lineTo(x + hw - size * .04, o.dy - top)
              ..lineTo(x + hw + a.w + size * .05, o.dy - top),
            p,
          );
          idx?.paint(cv, Offset(o.dx, o.dy - size * .5));
          a.paint(cv, Offset(x + hw, o.dy));
        });
      case FPow(:final base, :final exp):
        final b = build(base, size), e = build(exp, size * .68);
        final rise = math.max(size * .42, b.asc - e.asc * .45);
        return FormulaBox(b.w + e.w + size * .06, math.max(b.asc, rise + e.asc), b.desc, (cv, o) {
          b.paint(cv, o);
          e.paint(cv, o.translate(b.w + size * .04, -rise));
        });
      case FSub(:final base, :final sub):
        final b = build(base, size), e = _subBuild(sub, size * .68);
        final drop = size * (base is FOp ? .34 : .22);
        return FormulaBox(b.w + e.w + size * .05, b.asc, math.max(b.desc, drop + e.desc), (cv, o) {
          b.paint(cv, o);
          e.paint(cv, o.translate(b.w + size * .02, drop));
        });
      case FExp(:final arg):
        final b = _text('e', size), e = build(arg, size * .72);
        final rise = size * .42 + e.desc;
        return FormulaBox(b.w + e.w + size * .06, rise + e.asc, b.desc, (cv, o) {
          b.paint(cv, o);
          e.paint(cv, o.translate(b.w + size * .04, -rise));
        });
      case FGroup(:final open, :final inner):
        final a = build(inner, size);
        final close = {'(': ')', '[': ']', '|': '|'}[open]!;
        final h = a.asc + a.desc;
        if (h < size * 1.25) return _hbox([_text(open, size), a, _text(close, size)]);
        // Разтегнати скоби, изчертани като криви.
        final w = size * .34;
        void brace(Canvas cv, double x, double y0, double y1, bool left) {
          final p = Paint()
            ..color = color
            ..style = PaintingStyle.stroke
            ..strokeWidth = math.max(1, size * .06);
          final path = Path();
          final xo = left ? x + w * .8 : x + w * .2, xi = left ? x + w * .1 : x + w * .9;
          switch (open) {
            case '(':
              path
                ..moveTo(xo, y0)
                ..quadraticBezierTo(xi, (y0 + y1) / 2, xo, y1);
            case '[':
              path
                ..moveTo(xo, y0)
                ..lineTo(xi, y0)
                ..lineTo(xi, y1)
                ..lineTo(xo, y1);
            default:
              path
                ..moveTo(x + w / 2, y0)
                ..lineTo(x + w / 2, y1);
          }
          cv.drawPath(path, p);
        }
        return FormulaBox(a.w + 2 * w, a.asc + size * .08, a.desc + size * .08, (cv, o) {
          final y0 = o.dy - a.asc - size * .06, y1 = o.dy + a.desc + size * .06;
          brace(cv, o.dx, y0, y1, true);
          a.paint(cv, o.translate(w, 0));
          brace(cv, o.dx + w + a.w, y0, y1, false);
        });
      case FColor(:final tag, :final inner):
        return FormulaLayout(Color(int.parse(tag, radix: 16) | 0xFF000000), colorOf: colorOf).build(inner, size);
      case FAccent(:final kind, :final inner):
        final a = build(inner, size);
        return FormulaBox(a.w, a.asc + size * .22, a.desc, (cv, o) {
          a.paint(cv, o);
          final p = Paint()
            ..color = color
            ..style = PaintingStyle.stroke
            ..strokeWidth = math.max(1, size * .05);
          final y = o.dy - a.asc - size * .06, x1 = o.dx + math.max(a.w, size * .5);
          if (kind == 'hat') {
            cv.drawPath(
              Path()
                ..moveTo(o.dx + a.w * .2, y + 2)
                ..lineTo(o.dx + a.w * .5, y - 2)
                ..lineTo(o.dx + a.w * .8, y + 2),
              p,
            );
            return;
          }
          cv.drawLine(Offset(o.dx, y), Offset(x1, y), p);
          if (kind == 'vec') {
            cv.drawLine(Offset(x1, y), Offset(x1 - size * .16, y - size * .1), p);
            cv.drawLine(Offset(x1, y), Offset(x1 - size * .16, y + size * .1), p);
          }
        });
    }
  }

  FormulaBox _shift(FormulaBox b, double dy) => FormulaBox(b.w, b.asc - dy, b.desc + dy, (c, o) => b.paint(c, o.translate(0, dy)));
  FormulaBox _subBuild(FNode n, double size) => n is FText ? _text(n.text, size, italic: n.text.length == 1 && _italic(n.text)) : build(n, size);

  /// Разделя реда при знаците за равенство, за да се пренася на тесен екран.
  List<FormulaBox> lines(FNode n, double size, double maxW) {
    final whole = build(n, size);
    if (whole.w <= maxW || n is! FRow) return [whole];
    List<List<FNode>> split(List<FNode> items, String ops) {
      final parts = <List<FNode>>[[]];
      for (final it in items) {
        if (it is FOp && ops.contains(it.op) && parts.last.isNotEmpty) parts.add([]);
        parts.last.add(it);
      }
      return parts;
    }

    List<FormulaBox> pack(List<List<FNode>> parts) {
      final out = <FormulaBox>[];
      var cur = <FNode>[];
      for (final p in parts) {
        final t = [...cur, ...p];
        if (cur.isNotEmpty && build(FRow(t), size).w > maxW) {
          out.add(build(FRow(cur), size));
          cur = p;
        } else {
          cur = t;
        }
      }
      if (cur.isNotEmpty) out.add(build(FRow(cur), size));
      return out;
    }

    var r = pack(split(n.items, '=≈'));
    if (r.any((b) => b.w > maxW)) r = pack(split(n.items, '=≈+-;⇒'));
    return r;
  }
}

/// Формула като уиджет. При недостиг на място се пренася, а ако и това не
/// стига – намалява шрифта.
class FormulaView extends LeafRenderObjectWidget {
  const FormulaView(this.node, {super.key, required this.color, this.size = 20, this.colorOf, this.semantic});
  FormulaView.src(String src, {Key? key, required Color color, double size = 20, Color? Function(String)? colorOf})
    : this(FormulaParser.parse(src), key: key, color: color, size: size, colorOf: colorOf, semantic: src);

  final FNode node;
  final Color color;
  final double size;
  final Color? Function(String key)? colorOf;
  final String? semantic;

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderFormula(this, MediaQuery.textScalerOf(context).scale(size));

  @override
  void updateRenderObject(BuildContext context, covariant RenderObject renderObject) =>
      (renderObject as _RenderFormula).update(this, MediaQuery.textScalerOf(context).scale(size));
}

class _RenderFormula extends RenderBox {
  _RenderFormula(this._w, this._size);
  FormulaView _w;
  double _size;
  List<FormulaBox> _lines = const [];
  double _used = 0;

  void update(FormulaView w, double size) {
    _w = w;
    _size = size;
    markNeedsLayout();
    markNeedsSemanticsUpdate();
  }

  List<FormulaBox> _fit(double maxW) {
    final l = FormulaLayout(_w.color, colorOf: _w.colorOf);
    var s = _size;
    var r = l.lines(_w.node, s, maxW);
    for (var i = 0; i < 6 && r.any((b) => b.w > maxW); i++) {
      s *= .88;
      r = l.lines(_w.node, s, maxW);
    }
    _used = s;
    return r;
  }

  Size _measure(List<FormulaBox> l) {
    var w = 0.0, h = 0.0;
    for (final b in l) {
      w = math.max(w, b.w);
      h += b.asc + b.desc + _used * .3;
    }
    return Size(w, h);
  }

  @override
  void performLayout() {
    _lines = _fit(constraints.maxWidth);
    size = constraints.constrain(_measure(_lines));
  }

  @override
  Size computeDryLayout(BoxConstraints constraints) => constraints.constrain(_measure(_fit(constraints.maxWidth)));
  @override
  double computeMinIntrinsicWidth(double height) => 40;
  @override
  double computeMaxIntrinsicWidth(double height) => _measure(_fit(double.infinity)).width;
  @override
  double computeMinIntrinsicHeight(double width) => _measure(_fit(width)).height;
  @override
  double computeMaxIntrinsicHeight(double width) => _measure(_fit(width)).height;

  @override
  void paint(PaintingContext context, Offset offset) {
    var y = offset.dy;
    for (var i = 0; i < _lines.length; i++) {
      final b = _lines[i];
      y += _used * .15 + b.asc;
      b.paint(context.canvas, Offset(offset.dx, y));
      y += b.desc + _used * .15;
    }
  }

  @override
  void describeSemanticsConfiguration(SemanticsConfiguration config) {
    super.describeSemanticsConfiguration(config);
    if (_w.semantic != null) {
      config
        ..label = _w.semantic!.replaceAll(RegExp(r'\\(frac|t|v|c)'), '').replaceAll(RegExp(r'[{}\\]'), ' ')
        ..textDirection = TextDirection.ltr;
    }
  }
}
