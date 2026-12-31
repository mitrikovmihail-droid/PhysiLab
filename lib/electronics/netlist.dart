import 'dart:math' as math;

import '../laboratory/router.dart';
import 'schematic.dart';
import 'topology.dart';

/// Схема от списък на връзките: всеки ред е
/// `име тип x,y[,завъртане] възел1 възел2 … ; параметър=стойност …`.
///
/// Проводниците се прокарват автоматично. [rails] задава хоризонтални шини
/// (възел → ред). Възелът „0“ без шина получава символ за маса при всеки
/// извод. Резултатът се сверява с топологията, затова грешно прокарана
/// връзка не може да остане незабелязана.
Schematic net(String text, {Map<String, int> rails = const {}}) {
  final s = Schematic(), pins = <String, List<GP>>{};
  for (final line in text.trim().split('\n')) {
    final l = line.trim();
    if (l.isEmpty) continue;
    final half = l.split(';'), h = half[0].trim().split(RegExp(r'\s+')), at = h[2].split(',').map(int.parse).toList();
    final p = {
      if (half.length > 1)
        for (final kv in half[1].trim().split(RegExp(r'\s+'))) kv.substring(0, kv.indexOf('=')): double.parse(kv.substring(kv.indexOf('=') + 1)),
    };
    final q = s.add(h[0], h[1], at[0], at[1], rot: at.length > 2 ? at[2] : 0, p: p);
    if (h.length - 3 != q.def.pins.length) throw FormatException('${h[0]}: ${q.def.pins.length} извода', l);
    for (var i = 0; i < q.def.pins.length; i++) {
      if (h[3 + i] != '-') (pins[h[3 + i]] ??= []).add(q.pin(i));
    }
  }
  connect(s, pins, rails: rails);
  return s;
}

/// Свързва изводите на всеки възел в [s] с автоматично прокарани проводници.
void connect(Schematic s, Map<String, List<GP>> pins, {Map<String, int> rails = const {}}) {
  // Изводите, които вече съвпадат, са свързани по определение.
  final tree = <String, Set<GP>>{};
  void lay(String n, List<GP> w) {
    if (w.length < 2) return;
    s.wires.add(Wire(w));
    tree[n]!.addAll(_points(w));
  }

  for (final e in rails.entries) {
    final l = pins[e.key]!, xs = l.map((g) => g.x).toList()..sort();
    tree[e.key] = {};
    lay(e.key, [GP(xs.first, e.value), GP(xs.last, e.value)]);
  }
  var gn = 0;
  final ground = pins['0'];
  if (ground != null && !rails.containsKey('0')) {
    final taken = {for (final q in s.parts) ...q.pinPoints};
    for (final g in ground.toSet()) {
      final d = [
        const GP(0, 1),
        const GP(1, 1),
        const GP(-1, 1),
        const GP(0, 2),
      ].firstWhere((d) => !taken.contains(g + d), orElse: () => const GP(0, 1));
      final o = g + d;
      s.add('GND${++gn}', 'gnd', o.x, o.y);
      s.wires.add(Wire(WireRouter.clean([g, if (d.x != 0) GP(o.x, g.y), o])));
    }
  }
  // Първо правите връзки към шините, после възлите от най-късия нататък.
  final order =
      [
        for (final e in pins.entries)
          if (e.key != '0' || rails.containsKey('0')) e.key,
      ]..sort((a, b) {
        final ra = rails.containsKey(a) ? 0 : 1, rb = rails.containsKey(b) ? 0 : 1;
        return ra != rb ? ra - rb : _span(pins[a]!).compareTo(_span(pins[b]!));
      });
  for (final n in order) {
    final left = pins[n]!.toSet(), t = tree[n] ??= {left.first};
    left.removeWhere(t.contains);
    while (left.isNotEmpty) {
      // Най-близкият извод до вече свързаната част.
      late GP a, b;
      var best = 1 << 30;
      final busy = {
        for (final o in tree.entries)
          if (o.key != n) ...o.value,
      };
      for (final p in left) {
        for (final q in t) {
          final d = (p.x - q.x).abs() + (p.y - q.y).abs() + (p.x != q.x && p.y != q.y ? 3 : 0);
          if (d < best && !busy.contains(q)) {
            best = d;
            a = p;
            b = q;
          }
        }
      }
      if (best == 1 << 30) break;
      lay(n, WireRouter(s).route(a, b));
      t.add(a);
      left.remove(a);
    }
  }
  // Шината стига само до последното си съединение.
  final ends = {
    for (final q in s.parts) ...q.pinPoints,
    for (final (i, w) in s.wires.indexed)
      if (i >= rails.length) ...[w.pts.first, w.pts.last],
  };
  for (var i = 0; i < rails.length && i < s.wires.length; i++) {
    final w = s.wires[i].pts, on = ends.where((g) => WireRouter.on(g, w.first, w.last)).map((g) => g.x).toList()..sort();
    if (on.length > 1) s.wires[i] = Wire([GP(on.first, w.first.y), GP(on.last, w.first.y)]);
  }
  final top = Topology(s), seen = <int, String>{};
  for (final e in pins.entries) {
    final k = {for (final g in e.value) top.nodeAt[g]};
    final clash = seen[k.first ?? -1];
    if (k.length != 1 || clash != null) throw StateError('Възел „${e.key}“ е ${clash == null ? 'прекъснат' : 'слят с „$clash“'}');
    seen[k.first!] = e.key;
  }
}

int _span(List<GP> l) {
  var d = 0;
  for (final a in l) {
    for (final b in l) {
      d = math.max(d, (a.x - b.x).abs() + (a.y - b.y).abs());
    }
  }
  return d;
}

Iterable<GP> _points(List<GP> w) sync* {
  for (var i = 0; i + 1 < w.length; i++) {
    final a = w[i], b = w[i + 1], n = math.max((a.x - b.x).abs(), (a.y - b.y).abs());
    for (var k = 0; k <= n; k++) {
      yield GP(a.x + (b.x - a.x).sign * k, a.y + (b.y - a.y).sign * k);
    }
  }
}

/// Подрежда произволен списък от елементи в един ред, с по една хоризонтална
/// шина за всеки възел над тях. Не е красиво, но е еднозначно: пресичанията
/// не са връзки, а всяко съединение е с точка.
Schematic busLayout(List<(String id, String type, List<String> nodes, Map<String, double> p)> list) {
  final s = Schematic(), rails = <String, int>{'0': -5}, spans = <String, List<int>>{};
  for (final e in list) {
    for (final n in e.$3) {
      rails.putIfAbsent(n, () => -5 - rails.length);
    }
  }
  var x = 0;
  for (final (id, type, nodes, p) in list) {
    final q = Part(id, type, const GP(0, 0), p: p), pins = q.def.pins;
    final xs = [for (final b in q.def.body) b.x, for (final k in pins) k.at.x], ys = [for (final b in q.def.body) b.y, for (final k in pins) k.at.y];
    final left = xs.reduce(math.min), right = xs.reduce(math.max), low = ys.reduce(math.max);
    // Извод с друг извод над него се извежда отстрани и чак тогава нагоре.
    final blocked = [for (final a in pins) pins.any((b) => b.at.x == a.at.x && b.at.y < a.at.y) || a.at.y > 0];
    final outL = [
      for (var i = 0; i < pins.length; i++)
        if (blocked[i] && pins[i].at.x < 0) i,
    ];
    final at = GP(x + 1 + outL.length - left, 0);
    s.add(id, type, at.x, at.y, p: p);
    var l = 0, r = 0;
    for (var i = 0; i < pins.length; i++) {
      final g = at + pins[i].at, y = rails[nodes[i]]!;
      var c = g.x;
      if (blocked[i]) {
        final side = outL.contains(i), k = side ? ++l : ++r, turn = g.y > 0 && pins[i].at.y >= low ? g.y + k + (side ? 0 : outL.length) : g.y;
        c = side ? at.x + left - k : at.x + right + k;
        s.wires.add(Wire(WireRouter.clean([g, GP(g.x, turn), GP(c, turn), GP(c, y)])));
      } else {
        s.wires.add(Wire([g, GP(c, y)]));
      }
      (spans[nodes[i]] ??= []).add(c);
    }
    x = at.x + right + r + 1;
  }
  for (final e in spans.entries) {
    final a = e.value.reduce(math.min), b = e.value.reduce(math.max);
    if (a != b) s.wires.add(Wire([GP(a, rails[e.key]!), GP(b, rails[e.key]!)]));
  }
  if (spans['0'] case final g?) {
    final c = g.reduce(math.min);
    s
      ..add('GND1', 'gnd', c - 1, -4)
      ..wires.add(Wire([GP(c, -5), GP(c - 1, -5), GP(c - 1, -4)]));
  }
  final top = Topology(s), seen = <int, String>{};
  for (final (k, e) in list.indexed) {
    for (final (i, n) in e.$3.indexed) {
      final t = top.nodeAt[s.parts[k].pin(i)]!;
      if ((seen[t] ??= n) != n) throw StateError('Възлите „$n“ и „${seen[t]}“ са слети');
      if (seen.entries.any((q) => q.value == n && q.key != t)) throw StateError('Възел „$n“ е прекъснат');
    }
  }
  return s;
}
