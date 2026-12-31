import 'dart:math' as math;
import 'dart:ui';

import '../electronics/schematic.dart';

/// Избрано място за надписите на един компонент.
class LabelSlot {
  LabelSlot(this.name, this.value, {this.oneLine = false, this.align = -1});

  /// Правоъгълници за името и за показанието (в пиксели); показанието може да
  /// липсва, ако около компонента няма свободно място.
  final Rect name;
  final Rect? value;
  final bool oneLine;

  /// Подравняване на текста: −1 ляво, 0 център, 1 дясно.
  final int align;

  LabelSlot moved(double dy) => LabelSlot(name.translate(0, dy), value, oneLine: oneLine, align: align);
}

/// Подрежда надписите така, че да не закриват компоненти, проводници и други
/// надписи. За всеки компонент се оценяват няколко места и се избира това с
/// най-малко застъпване; при втори обход местата се уточняват взаимно.
/// Размерите на показанията са запазени предварително, затова надписите не
/// „подскачат“, когато стойностите се менят.
class LabelLayout {
  LabelLayout(Schematic s, Offset Function(double x, double y) at, double scale, double fs, List<Size> names, List<int> lines, Size canvas) {
    final bodies = <Rect>[], wires = <Rect>[];
    for (final p in s.parts) {
      var r = Rect.zero;
      final o = at(p.at.x.toDouble(), p.at.y.toDouble());
      var hx = 0.0, hy = 0.0;
      if (p.def.pins.length <= 2) {
        final gnd = p.type == 'gnd';
        final a = gnd ? .9 : 1.35, b = gnd ? 1.0 : 1.05;
        r = p.rot.isOdd
            ? Rect.fromCenter(center: o, width: b * 2 * scale, height: a * 2 * scale)
            : Rect.fromCenter(center: o, width: a * 2 * scale, height: b * 2 * scale);
        if (gnd) r = r.shift(Offset(0, .6 * scale));
      } else {
        for (final b in p.def.body) {
          final g = b.rot(p.rot);
          hx = math.max(hx, g.x.abs().toDouble());
          hy = math.max(hy, g.y.abs().toDouble());
        }
        // Крайните кристали на RGB корпуса са върху изводите и излизат извън тях.
        if (p.type == 'rgb') p.rot.isOdd ? hx = 2.9 : hy = 2.9;
        r = Rect.fromCenter(center: o, width: 2 * hx * scale * .86, height: 2 * hy * scale * .86);
      }
      bodies.add(r);
    }
    void seg(GP a, GP b) => wires.add(Rect.fromPoints(at(a.x.toDouble(), a.y.toDouble()), at(b.x.toDouble(), b.y.toDouble())).inflate(scale * .12));
    for (final w in s.wires) {
      for (var i = 0; i + 1 < w.pts.length; i++) {
        seg(w.pts[i], w.pts[i + 1]);
      }
    }
    for (final p in s.parts) {
      if (p.def.pins.length == 2) seg(p.pin(0), p.pin(1));
    }
    slots = List.filled(s.parts.length, null);
    symbols = [
      for (final (k, p) in s.parts.indexed)
        if (p.type != 'gnd') p.def.pins.length > 2 ? bodies[k] : bodies[k].deflate(scale * .35),
    ];

    double cost(int k, LabelSlot c) {
      var sum = 0.0;
      for (final r in [c.name, ?c.value]) {
        double hit(Rect q) {
          final i = r.intersect(q);
          return i.width > 0 && i.height > 0 ? i.width * i.height : 0;
        }

        // Излизане извън платното е по-лошо от застъпване.
        sum += 6 * (r.width * r.height - hit(Offset.zero & canvas));
        for (final b in bodies) {
          sum += 1.6 * hit(b);
        }
        for (final w in wires) {
          sum += 2.2 * hit(w);
        }
        for (var j = 0; j < slots.length; j++) {
          if (j == k || slots[j] == null) continue;
          sum += 3 * hit(slots[j]!.name);
          if (slots[j]!.value != null) sum += 3 * hit(slots[j]!.value!);
        }
      }
      return sum / (fs * fs);
    }

    for (var pass = 0; pass < 2; pass++) {
      for (var k = 0; k < s.parts.length; k++) {
        final p = s.parts[k];
        if (p.type == 'gnd') continue;
        final o = at(p.at.x.toDouble(), p.at.y.toDouble()), n = names[k], b = bodies[k];
        LabelSlot? best;
        var bc = double.infinity, i = 0;
        for (final c in _candidates(o, b, n, fs, scale, p, lines[k])) {
          final v = cost(k, c) + .35 * i++ + (c.value == null && lines[k] > 0 ? 6 : 0);
          if (v < bc) {
            bc = v;
            best = c;
          }
        }
        slots[k] = best;
      }
    }
    // Остатъчно докосване на две имена се разделя по равно; тялото на
    // компонента е взето с поле, затова отместване до 2 px не го закрива.
    for (var i = 0; i < slots.length; i++) {
      for (var j = i + 1; j < slots.length; j++) {
        final a = slots[i], b = slots[j];
        if (a == null || b == null) continue;
        final o = a.name.intersect(b.name);
        if (o.width <= 0 || o.height <= 0 || o.height > 4) continue;
        final d = a.name.center.dy < b.name.center.dy ? o.height / 2 : -o.height / 2;
        slots[i] = a.moved(-d);
        slots[j] = b.moved(d);
      }
    }
  }

  late final List<LabelSlot?> slots;

  /// Местата на символите, които движещите се стойности не бива да закриват.
  late final List<Rect> symbols;

  static Iterable<LabelSlot> _candidates(Offset o, Rect b, Size n, double fs, double scale, Part p, int lines) sync* {
    final g = scale * .22,
        one = Size(fs * 8.3, fs * 1.27 * math.max(1, lines - 1)),
        two = Size(fs * (lines >= 3 ? 6.2 : 4.5), fs * 1.27 * math.max(lines, 1));
    final has = lines > 0;
    Rect c(double y, Size s) => Rect.fromLTWH(o.dx - s.width / 2, y, s.width, s.height);
    LabelSlot side(bool right, double y) {
      final h = n.height + (has ? two.height : 0), t = y - h / 2;
      Rect r(double top, Size s) => Rect.fromLTWH(right ? b.right + g : b.left - g - s.width, top, s.width, s.height);
      return LabelSlot(r(t, n), has ? r(t + n.height, two) : null, align: right ? -1 : 1);
    }

    final up = b.top - g * .6, dn = b.bottom + g * .6;
    final pin2 = p.def.pins.length == 2;
    if (p.rot.isOdd && pin2) {
      yield side(true, o.dy);
      yield side(false, o.dy);
      yield side(true, o.dy - scale);
      yield side(true, o.dy + scale);
      yield side(false, o.dy - scale);
      yield side(false, o.dy + scale);
    } else {
      // При изправен потенциометър проводниците са отгоре и отдолу.
      if (p.rot.isOdd && p.def.pins.length == 3) {
        yield side(false, o.dy);
        yield side(false, b.top);
        yield side(false, b.bottom);
      }
      if (has && pin2) yield LabelSlot(c(up - n.height, n), c(dn, one), oneLine: true, align: 0);
      if (has) {
        yield LabelSlot(c(up - n.height, n), c(dn, two), align: 0);
        yield LabelSlot(c(up - n.height - two.height, n), c(up - two.height, two), align: 0);
        if (pin2) yield LabelSlot(c(up - n.height - one.height, n), c(up - one.height, one), oneLine: true, align: 0);
        yield LabelSlot(c(dn, n), c(dn + n.height, two), align: 0);
      } else {
        yield LabelSlot(c(up - n.height, n), null, align: 0);
        yield LabelSlot(c(dn, n), null, align: 0);
      }
      if (!pin2) {
        yield side(true, o.dy);
        yield side(true, b.top);
        yield side(true, b.bottom);
        yield side(false, b.top);
        yield side(false, b.bottom);
      }
    }
    if (has) {
      if (p.rot.isOdd && pin2) {
        yield LabelSlot(Rect.fromLTWH(b.right + g, o.dy - n.height / 2, n.width, n.height), null);
        yield LabelSlot(Rect.fromLTWH(b.left - g - n.width, o.dy - n.height / 2, n.width, n.height), null, align: 1);
      } else {
        yield LabelSlot(c(up - n.height, n), null, align: 0);
        yield LabelSlot(c(dn, n), null, align: 0);
      }
    }
  }
}
