import 'dart:math' as math;

import '../electronics/schematic.dart';

/// Геометрични операции с проводници в лабораторията.
class WireRouter {
  WireRouter(this.s, {Set<String> ignore = const {}, Set<int> ignoreWires = const {}}) {
    for (final p in s.parts) {
      if (ignore.contains(p.id)) continue;
      _pins.addAll(p.pinPoints);
      var x0 = 1 << 20, y0 = 1 << 20, x1 = -(1 << 20), y1 = -(1 << 20);
      for (final b in p.def.body) {
        final g = p.at + b.rot(p.rot);
        x0 = math.min(x0, g.x);
        y0 = math.min(y0, g.y);
        x1 = math.max(x1, g.x);
        y1 = math.max(y1, g.y);
      }
      final two = p.def.pins.length <= 2;
      for (var x = x0; x <= x1; x++) {
        for (var y = y0; y <= y1; y++) {
          final g = GP(x, y);
          // Оста на двуполюсника е заета, местата до нея са нежелани.
          final axis = two && (p.rot.isOdd ? x == p.at.x : y == p.at.y);
          final inside = x > x0 && x < x1 && y > y0 && y < y1;
          _body[g] = math.max(_body[g] ?? 0, axis || inside ? 60 : 6);
        }
      }
    }
    for (var i = 0; i < s.wires.length; i++) {
      if (ignoreWires.contains(i)) continue;
      final w = s.wires[i].pts;
      if (w.isEmpty) continue;
      // Общ ъгъл на два проводника е съединение, затова и ъглите са забранени.
      _pins.addAll(w);
      for (var k = 0; k + 1 < w.length; k++) {
        for (final (a, b) in _units(w[k], w[k + 1])) {
          _segs.add(_key(a, b));
          _onWire
            ..add(a)
            ..add(b);
        }
      }
    }
  }

  final Schematic s;

  /// Точки, през които чужд проводник не бива да минава: преминаването би
  /// създало нежелана електрическа връзка.
  final Set<GP> _pins = {};
  final Map<GP, int> _body = {};
  final Set<(GP, GP)> _segs = {};
  final Set<GP> _onWire = {};

  static (GP, GP) _key(GP a, GP b) => a.x < b.x || (a.x == b.x && a.y < b.y) ? (a, b) : (b, a);
  static Iterable<(GP, GP)> _units(GP a, GP b) sync* {
    final dx = (b.x - a.x).sign, dy = (b.y - a.y).sign;
    final n = math.max((b.x - a.x).abs(), (b.y - a.y).abs());
    for (var i = 0; i < n; i++) {
      yield (GP(a.x + dx * i, a.y + dy * i), GP(a.x + dx * (i + 1), a.y + dy * (i + 1)));
    }
  }

  static bool on(GP p, GP a, GP b) =>
      (b.x - a.x) * (p.y - a.y) == (b.y - a.y) * (p.x - a.x) &&
      p.x >= math.min(a.x, b.x) &&
      p.x <= math.max(a.x, b.x) &&
      p.y >= math.min(a.y, b.y) &&
      p.y <= math.max(a.y, b.y);

  /// Лежи ли точката върху линията, без да е неин край.
  static bool inside(GP g, List<GP> w) {
    if (w.isEmpty || g == w.first || g == w.last) return false;
    for (var i = 0; i + 1 < w.length; i++) {
      if (on(g, w[i], w[i + 1])) return true;
    }
    return false;
  }

  /// Разделя проводниците във всички точки на свързване. Така всеки участък
  /// между два възела се мести, избира и изтрива самостоятелно, а краищата
  /// му пазят електрическите връзки.
  static void split(Schematic s) {
    final contacts = <GP>{
      for (final p in s.parts) ...p.pinPoints,
      for (final w in s.wires)
        if (w.pts.isNotEmpty) ...[w.pts.first, w.pts.last],
    };
    final corners = <GP>{};
    for (final w in s.wires) {
      for (final g in w.pts.toSet()) {
        if (!corners.add(g)) contacts.add(g);
      }
    }
    final out = <Wire>[];
    for (final w in s.wires) {
      if (w.pts.length < 2) continue;
      var cur = <GP>[w.pts.first];
      for (var i = 0; i + 1 < w.pts.length; i++) {
        for (final (_, b) in _units(w.pts[i], w.pts[i + 1])) {
          cur.add(b);
          if (contacts.contains(b)) {
            out.add(Wire(clean(cur)));
            cur = [b];
          }
        }
      }
      if (cur.length > 1) out.add(Wire(clean(cur)));
    }
    s.wires
      ..clear()
      ..addAll(out.where((w) => w.pts.length > 1));
  }

  /// Премахва повторените точки и тези по средата на права отсечка.
  static List<GP> clean(List<GP> l) {
    final o = <GP>[];
    for (final p in l) {
      if (o.isNotEmpty && o.last == p) continue;
      while (o.length > 1 && on(o.last, o[o.length - 2], p)) {
        o.removeLast();
      }
      o.add(p);
    }
    return o;
  }

  /// Може ли пътят да се използва, без да създава странични връзки.
  bool clear(List<GP> l) {
    for (var i = 1; i + 1 < l.length; i++) {
      if (_onWire.contains(l[i])) return false;
    }
    for (var i = 0; i + 1 < l.length; i++) {
      for (final (a, b) in _units(l[i], l[i + 1])) {
        if (_segs.contains(_key(a, b))) return false;
        if (b != l.last && _pins.contains(b)) return false;
        if (b != l.last && (_body[b] ?? 0) >= 60) return false;
      }
    }
    return true;
  }

  static const _dx = [1, 0, -1, 0], _dy = [0, 1, 0, -1];

  /// Най-евтиният ортогонален път (алгоритъм на Дейкстра по мрежата) с малко
  /// завои, който заобикаля компоненти и чужди изводи.
  List<GP> route(GP a, GP b) {
    if (a == b) return [a];
    final (bx0, by0, bx1, by1) = s.bounds;
    const m = 5;
    final x0 = math.min(math.min(a.x, b.x), bx0.toInt()) - m, y0 = math.min(math.min(a.y, b.y), by0.toInt()) - m;
    final x1 = math.max(math.max(a.x, b.x), bx1.toInt()) + m, y1 = math.max(math.max(a.y, b.y), by1.toInt()) + m;
    final w = x1 - x0 + 1, h = y1 - y0 + 1, n = w * h * 4;
    if (n > 400000) return clean([a, GP(b.x, a.y), b]);
    final dist = List<int>.filled(n, 1 << 30), prev = List<int>.filled(n, -1);
    int id(int x, int y, int d) => ((y - y0) * w + (x - x0)) * 4 + d;
    // Цените са малки цели числа, затова кофите заместват приоритетна опашка.
    final buckets = <List<int>>[[]];
    void push(int k, int c) {
      while (buckets.length <= c) {
        buckets.add([]);
      }
      buckets[c].add(k);
    }

    for (var d = 0; d < 4; d++) {
      dist[id(a.x, a.y, d)] = 0;
      push(id(a.x, a.y, d), 0);
    }
    for (var c = 0; c < buckets.length; c++) {
      for (var q = 0; q < buckets[c].length; q++) {
        final k = buckets[c][q];
        if (dist[k] != c) continue;
        final d = k & 3, x = (k >> 2) % w + x0, y = (k >> 2) ~/ w + y0;
        if (x == b.x && y == b.y) {
          final o = <GP>[];
          for (var i = k; i >= 0; i = prev[i]) {
            o.add(GP((i >> 2) % w + x0, (i >> 2) ~/ w + y0));
          }
          return clean(o.reversed.toList());
        }
        for (var nd = 0; nd < 4; nd++) {
          if ((nd ^ d) == 2 && c > 0) continue;
          final nx = x + _dx[nd], ny = y + _dy[nd];
          if (nx < x0 || nx > x1 || ny < y0 || ny > y1) continue;
          final g = GP(nx, ny);
          final end = g == b;
          if (!end && _pins.contains(g)) continue;
          var e = 2 + (nd == d || c == 0 ? 0 : 5) + (end ? 0 : (_body[g] ?? 0));
          if (_segs.contains(_key(GP(x, y), g))) e += 40;
          // Завой върху чужд проводник изглежда като съединение.
          if (nd != d && c > 0 && _onWire.contains(GP(x, y))) e += 60;
          final nk = id(nx, ny, nd);
          if (c + e < dist[nk]) {
            dist[nk] = c + e;
            prev[nk] = k;
            push(nk, c + e);
          }
        }
      }
    }
    return clean([a, GP(b.x, a.y), b]);
  }

  /// Премества краищата на проводник, като запазва правите ъгли.
  static List<GP> stretch(List<GP> pts, GP Function(GP) map) {
    final l = List.of(pts);
    GP a = l.first, b = l.last;
    final na = map(a), nb = map(b);
    if (na == a && nb == b) return l;
    if (l.length == 2) {
      if (na.x == nb.x || na.y == nb.y) return clean([na, nb]);
      final horizontal = a.y == b.y;
      if (horizontal) {
        final mx = (na.x + nb.x) ~/ 2;
        return clean([na, GP(mx, na.y), GP(mx, nb.y), nb]);
      }
      final my = (na.y + nb.y) ~/ 2;
      return clean([na, GP(na.x, my), GP(nb.x, my), nb]);
    }
    final h0 = l[0].y == l[1].y, h1 = l[l.length - 1].y == l[l.length - 2].y;
    if (l.length == 3) return clean([na, h0 ? GP(nb.x, na.y) : GP(na.x, nb.y), nb]);
    l[0] = na;
    l[1] = h0 ? GP(l[1].x, na.y) : GP(na.x, l[1].y);
    l[l.length - 1] = nb;
    l[l.length - 2] = h1 ? GP(l[l.length - 2].x, nb.y) : GP(nb.x, l[l.length - 2].y);
    return clean(l);
  }
}
