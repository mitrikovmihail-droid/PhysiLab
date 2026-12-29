import 'dart:math' as math;

import 'schematic.dart';

/// Израз за последователно-паралелна мрежа, от който се построява схемата.
sealed class Net {
  const Net();
  int get w;
  int get h;

  /// Изчертава блока от (x, y) до (x + w, y); y е редът на входа и изхода.
  void draw(Schematic s, int x, int y);

  /// Колко реда блокът заема над входния ред.
  int get up;
}

class El extends Net {
  const El(this.id, this.type, [this.p = const {}, this.flip = false]);
  final String id, type;
  final Map<String, double> p;

  /// Обърнат елемент: първият извод е отдясно (или отдолу).
  final bool flip;
  @override
  int get w => 6;
  @override
  int get h => 5;
  @override
  int get up => 2;
  @override
  void draw(Schematic s, int x, int y) {
    s.wires.add(Wire([GP(x, y), GP(x + 1, y)]));
    s.add(id, type, x + 3, y, rot: flip ? 2 : 0, p: p);
    s.wires.add(Wire([GP(x + 5, y), GP(x + 6, y)]));
  }
}

El r(String id, double ohm) => El(id, 'resistor', {'R': ohm});

class Ser extends Net {
  const Ser(this.items);
  final List<Net> items;
  @override
  int get w => items.fold(0, (a, b) => a + b.w);
  @override
  int get up => items.map((e) => e.up).reduce(math.max);
  @override
  int get h => up + items.map((e) => e.h - e.up).reduce(math.max);
  @override
  void draw(Schematic s, int x, int y) {
    for (final e in items) {
      e.draw(s, x, y);
      x += e.w;
    }
  }
}

class Par extends Net {
  const Par(this.items);
  final List<Net> items;
  @override
  int get w => items.map((e) => e.w).reduce(math.max) + 2;
  @override
  int get h => items.fold(0, (a, b) => a + b.h);

  /// Входните редове на клоновете спрямо горния край на блока.
  List<int> get _rows {
    var top = 0;
    return [
      for (final e in items)
        () {
          final row = top + e.up;
          top += e.h;
          return row;
        }(),
    ];
  }

  @override
  int get up {
    final q = _rows;
    return q.length.isOdd ? q[q.length ~/ 2] : (q.first + q.last) ~/ 2;
  }

  @override
  void draw(Schematic s, int x, int y) {
    final rows = [for (final q in _rows) y - up + q];
    final xl = x + 1, xr = x + w - 1;
    s.wires.add(Wire([GP(x, y), GP(xl, y)]));
    s.wires.add(Wire([GP(xr, y), GP(x + w, y)]));
    // Шините се чертаят на участъци между клоновете, за да има възел
    // при всеки клон и при входа.
    final stops = {...rows, y}.toList()..sort();
    for (var i = 0; i + 1 < stops.length; i++) {
      s.wires.add(Wire([GP(xl, stops[i]), GP(xl, stops[i + 1])]));
      s.wires.add(Wire([GP(xr, stops[i]), GP(xr, stops[i + 1])]));
    }
    for (var i = 0; i < items.length; i++) {
      final e = items[i];
      final pad = xr - xl - e.w, l = pad ~/ 2;
      if (l > 0) s.wires.add(Wire([GP(xl, rows[i]), GP(xl + l, rows[i])]));
      e.draw(s, xl + l, rows[i]);
      if (pad - l > 0) s.wires.add(Wire([GP(xl + l + e.w, rows[i]), GP(xr, rows[i])]));
    }
  }
}

/// Пълна схема: мрежата отгоре, източникът отдолу с „+“ вляво, така че
/// токът обикаля по часовниковата стрелка.
Schematic loop(Net net, {String src = 'U', String type = 'vdc', Map<String, double> p = const {'U': 10}, Net? ret}) {
  final s = Schematic();
  final y = net.up, w = math.max(net.w, 10);
  final bottom = net.h + 1;
  net.draw(s, 0, y);
  if (net.w < w) s.wires.add(Wire([GP(net.w, y), GP(w, y)]));
  final cx = ret == null ? w ~/ 2 : (w - ret.w) ~/ 2;
  s.wires.add(Wire([GP(0, y), GP(0, bottom), GP(cx - 2, bottom)]));
  s.add(src, type, cx, bottom, p: p);
  if (ret == null) {
    s.wires.add(Wire([GP(cx + 2, bottom), GP(w, bottom), GP(w, y)]));
  } else {
    ret.draw(s, w - ret.w, bottom);
    s.wires.add(Wire([GP(cx + 2, bottom), GP(w - ret.w, bottom)]));
    s.wires.add(Wire([GP(w, bottom), GP(w, y)]));
  }
  return s;
}
