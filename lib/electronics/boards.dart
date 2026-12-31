import 'dart:collection';
import 'dart:math' as math;

import '../core/tx.dart';
import 'schematic.dart';
import 'topology.dart';

/// Списък на връзките, извлечен от схемата – единственият източник за
/// прототипната и печатната платка. Символите за маса са само име на възел 0.
class NetList {
  NetList(Schematic sch) {
    final t = Topology(sch);
    for (final p in sch.parts) {
      if (p.type != 'gnd') pins[p] = [for (final g in p.pinPoints) t.nodeAt[g]!];
    }
  }
  final Map<Part, List<int>> pins = {};
  Map<int, int> get degree {
    final d = <int, int>{};
    for (final n in pins.values.expand((e) => e)) {
      d[n] = (d[n] ?? 0) + 1;
    }
    return d;
  }

  /// Еднакво ли е разбиването на изводите на групи в двете описания.
  bool matches(int Function(Part p, int pin) other) {
    final ab = <int, int>{}, ba = <int, int>{};
    for (final e in pins.entries) {
      for (final (k, n) in e.value.indexed) {
        final m = other(e.key, k);
        if ((ab[n] ??= m) != m || (ba[m] ??= n) != n) return false;
      }
    }
    return true;
  }
}

String _bg(double v, int n) => v.toStringAsFixed(n).replaceAll('.', ',');

class BoardError implements Exception {
  BoardError(this.text);
  final Tx text;
  @override
  String toString() => text.s;
}

class _Union {
  final _p = <Object, Object>{};
  Object find(Object a) {
    var r = a;
    while (_p.putIfAbsent(r, () => r) != r) {
      r = _p[r]!;
    }
    return _p[a] = r;
  }

  void join(Object a, Object b) => _p[find(a)] = find(b);
}

// ───────────────────────── Прототипна платка ─────────────────────────

/// Отвор: ред 0–9 са a–j (0–4 над канала, 5–9 под него); −2 и −1 са шините
/// „+“ и „−“ отгоре, 10 и 11 – отдолу. Колоните са от 1 до 63.
class Hole {
  const Hole(this.col, this.row);
  final int col, row;
  static const columns = 63, middle = 32;

  /// Отворите с еднакъв ключ са свързани вътре в платката. Захранващите шини
  /// са прекъснати в средата.
  String get group => row < 0 || row > 9 ? 'rail$row/${col < middle ? 0 : 1}' : 'col$col/${row < 5 ? 0 : 1}';
  String get name => switch (row) {
    -2 || 10 => '+$col',
    -1 || 11 => '−$col',
    _ => '${'abcdefghij'[row]}$col',
  };
  @override
  bool operator ==(Object o) => o is Hole && o.col == col && o.row == row;
  @override
  int get hashCode => col * 64 + row;
}

class Jumper {
  const Jumper(this.net, this.a, this.b);
  final int net;
  final Hole a, b;
}

class Breadboard {
  Breadboard(Schematic sch) : list = NetList(sch) {
    if (list.pins.isEmpty) throw BoardError(const Tx('Няма компоненти.', 'There are no parts.'));
    final supply = _supply();
    var col = 2, half = 0;
    int? lastNet, lastCol;
    for (final e in list.pins.entries) {
      final n = e.value, dip = n.length > 4, step = n.length == 2 ? 4 : 2, width = dip ? (n.length + 1) ~/ 2 * step - step : (n.length - 1) * step;
      var at = !dip && lastNet == n.first && lastCol != null && lastCol >= 2 ? lastCol : col;
      if (at + width > Hole.columns - 1) {
        // Втората половина на платката – под канала.
        if (half == 1) throw BoardError(const Tx('Схемата не се побира на една платка с 63 реда.', 'The circuit does not fit on one 63-row board.'));
        half = 1;
        at = 2;
      }
      if (dip && half == 1) {
        throw BoardError(const Tx('Интегралната схема не се побира на платката.', 'The integrated circuit does not fit on the board.'));
      }
      while (half == 1 && [for (var k = 0; k < n.length; k++) at + k * step].any(_blocked.contains)) {
        at++;
      }
      if (at + width > Hole.columns - 1) {
        throw BoardError(const Tx('Схемата не се побира на една платка с 63 реда.', 'The circuit does not fit on one 63-row board.'));
      }
      final holes = <Hole>[];
      for (var k = 0; k < n.length; k++) {
        final upper = dip ? k < (n.length + 1) ~/ 2 : half == 0;
        // Изводите на корпус DIP се броят обратно на часовника.
        final c = at + (dip && !upper ? (n.length - 1 - k) * step : k * step);
        holes.add(_free(c, upper ? 0 : 1));
      }
      places[e.key] = holes;
      if (dip) {
        // Долната половина под корпуса вече е заета.
        _blocked.addAll([for (var c = at; c <= at + width; c++) c]);
      }
      lastNet = n.last;
      lastCol = dip ? null : at + width;
      col = at + width + 2;
    }
    _wire(supply);
  }

  final NetList list;
  final Map<Part, List<Hole>> places = {};
  final List<Jumper> jumpers = [];
  final _used = <Hole>{};
  final _blocked = <int>{};

  /// Възелът с „+“ на източника отива на червената шина.
  int? _supply() {
    for (final e in list.pins.entries) {
      if (e.key.def.source && e.value.length == 2 && e.value.last == 0 && e.value.first != 0) return e.value.first;
    }
    return null;
  }

  Hole _free(int col, int half) {
    final rows = half == 0 ? [4, 3, 2, 1, 0] : [5, 6, 7, 8, 9];
    for (final r in rows) {
      final h = Hole(col, r);
      if (_used.add(h)) return h;
    }
    throw BoardError(Tx('Няма свободен отвор в колона $col.', 'There is no free hole in column $col.'));
  }

  Hole _rail(int row, int near) {
    for (var d = 0; d < Hole.columns; d++) {
      for (final c in [near + d, near - d]) {
        // Шината е прекъсната: остава се в същата половина.
        if (c < 1 || c > Hole.columns || (c < Hole.middle) != (near < Hole.middle)) continue;
        final h = Hole(c, row);
        if (_used.add(h)) return h;
      }
    }
    throw BoardError(const Tx('Захранващата шина е запълнена.', 'The supply rail is full.'));
  }

  void _wire(int? supply) {
    final groups = <int, Map<String, Hole>>{};
    for (final e in places.entries) {
      for (final (k, h) in e.value.indexed) {
        (groups[list.pins[e.key]![k]] ??= {})[h.group] = h;
      }
    }
    final rails = <int, Set<(int, bool)>>{};
    for (final e in groups.entries) {
      final net = e.key, l = e.value.values.toList()..sort((a, b) => a.row ~/ 5 != b.row ~/ 5 ? a.row - b.row : a.col - b.col);
      final rail = net == 0 ? 1 : (net == supply ? 0 : -1);
      if (rail >= 0) {
        for (final h in l) {
          final row = (h.row < 5 ? -2 : 10) + rail;
          jumpers.add(Jumper(net, _free(h.col, h.row ~/ 5), _rail(row, h.col)));
          (rails[net] ??= {}).add((row, h.col < Hole.middle));
        }
      } else {
        for (var i = 1; i < l.length; i++) {
          jumpers.add(Jumper(net, _free(l[i - 1].col, l[i - 1].row ~/ 5), _free(l[i].col, l[i].row ~/ 5)));
        }
      }
    }
    // Свързване на използваните части от шините през прекъсването и канала.
    for (final e in rails.entries) {
      final l = e.value.toList()..sort((a, b) => a.$1 != b.$1 ? a.$1 - b.$1 : (a.$2 ? -1 : 1));
      for (var i = 1; i < l.length; i++) {
        Hole end((int, bool) s, (int, bool) o) => _rail(s.$1, s.$1 == o.$1 ? (s.$2 ? Hole.middle - 1 : Hole.middle) : (s.$2 ? 1 : Hole.columns));
        jumpers.add(Jumper(e.key, end(l[i - 1], l[i]), end(l[i], l[i - 1])));
      }
    }
  }

  /// Проверка: връзките през отворите и мостовете дават същия списък.
  bool get equivalent {
    final u = _Union();
    for (final j in jumpers) {
      u.join(j.a.group, j.b.group);
    }
    final id = <Object, int>{};
    return list.matches((p, k) => id.putIfAbsent(u.find(places[p]![k].group), () => id.length));
  }
}

// ───────────────────────── Печатна платка ─────────────────────────

/// Разположение на отворите на компонент в стъпки от 1,27 mm.
class Footprint {
  const Footprint(this.name, this.pads, this.w, this.h);
  final String name;
  final List<(int, int)> pads;
  final int w, h;

  static Footprint of(Part p) {
    final n = p.def.pins.length;
    if (p.def.source || p.def.group.name == 'meter') return Footprint('TERM-$n', [for (var k = 0; k < n; k++) (k * 4, 0)], (n - 1) * 4, 2);
    if (n <= 2) return Footprint(n == 1 ? 'PIN' : 'AXIAL-10.16', n == 1 ? const [(0, 0)] : const [(0, 0), (8, 0)], n == 1 ? 0 : 8, 0);
    if (n <= 4) return Footprint(n == 3 ? 'TO-92-WIDE' : 'SIP-4', [for (var k = 0; k < n; k++) (k * 2, 0)], (n - 1) * 2, 0);
    final m = (n + 1) ~/ 2;
    return Footprint('DIP-${2 * m}', [for (var k = 0; k < n; k++) k < m ? (k * 2, 6) : ((n - 1 - k) * 2, 0)], (m - 1) * 2, 6);
  }
}

typedef Cell = (int x, int y, int layer);

class PcbTrack {
  const PcbTrack(this.net, this.a, this.b);
  final int net;
  final Cell a, b;
}

/// Нарушение, намерено от проверката на правилата.
class DrcIssue {
  const DrcIssue(this.text, {this.error = true});
  final Tx text;
  final bool error;
}

/// Двуслойна учебна платка с метализирани отвори: автоматично разполагане,
/// прокарване по мрежа 1,27 mm (вълнов алгоритъм) и проверка на правилата.
class Pcb {
  Pcb(Schematic sch, {this.current = const {}}) : list = NetList(sch) {
    if (list.pins.isEmpty) throw BoardError(const Tx('Няма компоненти.', 'There are no parts.'));
    if (list.pins.length > 60) throw BoardError(const Tx('Поддържат се до 60 компонента.', 'Up to 60 parts are supported.'));
    _place();
    _route();
  }

  static const pitch = 1.27, track = .5, pad = 1.5, drill = .8, via = 1.0, viaDrill = .5, clearance = .2, edge = 1.0;
  final NetList list;

  /// Най-голям ток на всеки възел, ако симулацията го е дала (A).
  final Map<int, double> current;
  final Map<Part, (int, int)> at = {};
  int w = 0, h = 0;
  final List<PcbTrack> tracks = [];
  final List<(int net, int x, int y)> vias = [];
  final Set<int> failed = {};

  (int, int) padAt(Part p, int k) {
    final (x, y) = at[p]!;
    final (a, b) = Footprint.of(p).pads[k];
    return (x + a, y + b);
  }

  void _place() {
    // Компонентите се редят по силата на връзките с вече поставените.
    final left = list.pins.keys.toList(), order = <Part>[left.removeAt(0)];
    while (left.isNotEmpty) {
      final near = {for (final p in order.reversed.take(4)) ...list.pins[p]!}..remove(0);
      left.sort((a, b) => list.pins[b]!.where(near.contains).length - list.pins[a]!.where(near.contains).length);
      order.add(left.removeAt(0));
    }
    const gap = 4;
    final area = order.fold(0, (s, p) => s + (Footprint.of(p).w + gap) * (Footprint.of(p).h + gap + 2));
    final width = math.max(math.sqrt(area * 1.6).ceil(), order.map((p) => Footprint.of(p).w).reduce(math.max)) + 2 * gap;
    var x = gap, y = gap, row = 0;
    for (final p in order) {
      final f = Footprint.of(p);
      if (x + f.w + gap > width && x > gap) {
        x = gap;
        y += row + gap + 2;
        row = 0;
      }
      at[p] = (x, y);
      x += f.w + gap;
      row = math.max(row, f.h);
      w = math.max(w, x);
    }
    h = y + row + gap;
  }

  void _route() {
    final nets = <int, List<(int, int)>>{};
    for (final e in list.pins.entries) {
      for (final (k, n) in e.value.indexed) {
        (nets[n] ??= []).add(padAt(e.key, k));
        _padNet[padAt(e.key, k)] = n;
      }
    }
    int span(int n) {
      final l = nets[n]!, xs = l.map((e) => e.$1), ys = l.map((e) => e.$2);
      return xs.reduce(math.max) - xs.reduce(math.min) + ys.reduce(math.max) - ys.reduce(math.min);
    }

    var order = nets.keys.where((n) => nets[n]!.length > 1).toList()..sort((a, b) => span(a) - span(b));
    List<PcbTrack> best = const [];
    var bestVias = <(int, int, int)>[], bestFail = <int>{...order, -1};
    for (var attempt = 0; attempt < 8 && bestFail.isNotEmpty; attempt++) {
      tracks.clear();
      vias.clear();
      failed.clear();
      final own = <Cell, int>{
        for (final e in nets.entries)
          for (final (x, y) in e.value) ...{(x, y, 0): e.key, (x, y, 1): e.key},
      };
      for (final n in order) {
        if (!_net(n, nets[n]!, own)) failed.add(n);
      }
      if (failed.length < bestFail.length) {
        bestFail = {...failed};
        best = [...tracks];
        bestVias = [...vias];
      }
      // Неуспелите възли минават първи при следващия опит.
      order = [...failed, ...order.where((n) => !failed.contains(n))];
    }
    tracks
      ..clear()
      ..addAll(best);
    vias
      ..clear()
      ..addAll(bestVias);
    failed
      ..clear()
      ..addAll(bestFail);
  }

  /// Преходът не се побира до площадка на друг възел.
  bool _nearPad(int n, Cell c) => [(1, 0), (-1, 0), (0, 1), (0, -1)].any((d) => (_padNet[(c.$1 + d.$1, c.$2 + d.$2)] ?? n) != n);
  final _padNet = <(int, int), int>{};

  bool _net(int n, List<(int, int)> pads, Map<Cell, int> own) {
    final tree = <Cell>{(pads.first.$1, pads.first.$2, 0), (pads.first.$1, pads.first.$2, 1)}, left = pads.skip(1).toSet()..remove(pads.first);
    while (left.isNotEmpty) {
      final from = <Cell, Cell?>{for (final c in tree) c: null}, cost = <Cell, int>{for (final c in tree) c: 0};
      // Равнища по цена: ход 1, ход срещу посоката на слоя 2, преход 8.
      final q = SplayTreeMap<int, List<Cell>>()..[0] = [...tree];
      Cell? hit;
      while (q.isNotEmpty && hit == null) {
        final k = q.firstKey()!, l = q[k]!, c = l.removeLast();
        if (l.isEmpty) q.remove(k);
        if (cost[c]! < k) continue;
        if (left.contains((c.$1, c.$2))) {
          hit = c;
          break;
        }
        void go(Cell d, int price) {
          if (d.$1 < 1 || d.$2 < 1 || d.$1 > w - 1 || d.$2 > h - 1) return;
          if ((own[d] ?? n) != n || k + price >= (cost[d] ?? 1 << 30)) return;
          if (d.$3 != c.$3 && !pads.contains((c.$1, c.$2)) && _nearPad(n, c)) return;
          cost[d] = k + price;
          from[d] = c;
          (q[k + price] ??= []).add(d);
        }

        for (final (dx, dy) in const [(1, 0), (-1, 0), (0, 1), (0, -1)]) {
          go((c.$1 + dx, c.$2 + dy, c.$3), (dx != 0) == (c.$3 == 0) ? 1 : 2);
        }
        go((c.$1, c.$2, 1 - c.$3), 8);
      }
      if (hit == null) return false;
      var c = hit;
      while (true) {
        tree
          ..add(c)
          ..addAll(left.contains((c.$1, c.$2)) ? [(c.$1, c.$2, 1 - c.$3)] : const []);
        own[c] = n;
        final p = from[c];
        if (p == null) break;
        if (p.$3 != c.$3) {
          if (!pads.contains((c.$1, c.$2))) vias.add((n, c.$1, c.$2));
        } else {
          tracks.add(PcbTrack(n, p, c));
        }
        c = p;
      }
      left.remove((hit.$1, hit.$2));
    }
    return true;
  }

  /// Свързаността, възстановена само от медта, съвпада със схемата.
  bool get equivalent {
    final u = _Union();
    for (final t in tracks) {
      u.join(t.a, t.b);
    }
    for (final (_, x, y) in vias) {
      u.join((x, y, 0), (x, y, 1));
    }
    for (final e in list.pins.entries) {
      for (var k = 0; k < e.value.length; k++) {
        final (x, y) = padAt(e.key, k);
        u.join((x, y, 0), (x, y, 1));
      }
    }
    final id = <Object, int>{};
    return list.matches((p, k) {
      final (x, y) = padAt(p, k);
      return id.putIfAbsent(u.find((x, y, 0)), () => id.length);
    });
  }

  /// Нужна ширина на външна писта (mm) при мед 35 µm – приближение на
  /// IPC-2221: I = 0,048·ΔT^0,44·A^0,725, A в квадратни милове.
  static double widthFor(double i, {double rise = 10}) => math.pow(i.abs() / (.048 * math.pow(rise, .44)), 1 / .725) / 1.378 * .0254;

  List<DrcIssue> check() {
    final out = <DrcIssue>[
      for (final n in failed) DrcIssue(Tx('Възел $n не е прокаран докрай.', 'Net $n is not fully routed.')),
      if (failed.isEmpty && !equivalent) const DrcIssue(Tx('Медта не отговаря на схемата.', 'The copper does not match the schematic.')),
    ];
    // Мед: окръжности (площадки, преходи) и отсечки.
    final copper = <({int net, int? layer, double x0, double y0, double x1, double y1, double r})>[
      for (final e in list.pins.entries)
        for (final (k, n) in e.value.indexed)
          () {
            final (x, y) = padAt(e.key, k);
            return (net: n, layer: null, x0: x * pitch, y0: y * pitch, x1: x * pitch, y1: y * pitch, r: pad / 2);
          }(),
      for (final (n, x, y) in vias) (net: n, layer: null, x0: x * pitch, y0: y * pitch, x1: x * pitch, y1: y * pitch, r: via / 2),
      for (final t in tracks)
        (net: t.net, layer: t.a.$3, x0: t.a.$1 * pitch, y0: t.a.$2 * pitch, x1: t.b.$1 * pitch, y1: t.b.$2 * pitch, r: track / 2),
    ];
    var worst = double.infinity;
    for (var i = 0; i < copper.length; i++) {
      for (var j = i + 1; j < copper.length; j++) {
        final a = copper[i], b = copper[j];
        if (a.net == b.net || a.layer != null && b.layer != null && a.layer != b.layer) continue;
        // Всички отсечки са успоредни на осите: разстояние между правоъгълници.
        double gap(double a0, double a1, double b0, double b1) =>
            math.max(0, math.max(math.min(b0, b1) - math.max(a0, a1), math.min(a0, a1) - math.max(b0, b1)));
        final dx = gap(a.x0, a.x1, b.x0, b.x1), dy = gap(a.y0, a.y1, b.y0, b.y1);
        worst = math.min(worst, math.sqrt(dx * dx + dy * dy) - a.r - b.r);
      }
    }
    if (worst < clearance - 1e-9) {
      out.add(DrcIssue(Tx('Разстоянието между възлите е ${_bg(worst, 2)} mm.', 'The spacing between nets is ${worst.toStringAsFixed(2)} mm.')));
    }
    for (final e in current.entries) {
      final need = widthFor(e.value);
      if (need > track) {
        out.add(
          DrcIssue(
            Tx(
              'Възел ${e.key}: при ${_bg(e.value, 2)} A пистата трябва да е поне ${_bg(need, 1)} mm.', //
              'Net ${e.key}: at ${e.value.toStringAsFixed(2)} A the track should be at least ${need.toStringAsFixed(1)} mm.',
            ),
            error: false,
          ),
        );
      }
    }
    return out;
  }

  double get widthMm => w * pitch;
  double get heightMm => h * pitch;

  String _c(num cells, [bool flip = false]) => ((flip ? h - cells : cells) * pitch * 1e6).round().toString();

  /// Gerber RS-274X: [layer] 0 – горна мед, 1 – долна мед, 2 – контур.
  String gerber(int layer) {
    final b = StringBuffer(
      '%FSLAX46Y46*%\n%MOMM*%\nG04 PhysiLab*\n%LPD*%\n%ADD10C,${layer == 2 ? '0.1' : track}*%\n%ADD11C,$pad*%\n%ADD12C,$via*%\nG01*\n',
    );
    if (layer == 2) {
      b.write('D10*\nX0Y0D02*\nX${_c(w)}Y0D01*\nX${_c(w)}Y${_c(h)}D01*\nX0Y${_c(h)}D01*\nX0Y0D01*\n');
    } else {
      b.write('D10*\n');
      for (final t in tracks.where((t) => t.a.$3 == layer)) {
        b.write('X${_c(t.a.$1)}Y${_c(t.a.$2, true)}D02*\nX${_c(t.b.$1)}Y${_c(t.b.$2, true)}D01*\n');
      }
      b.write('D11*\n');
      for (final e in list.pins.entries) {
        for (var k = 0; k < e.value.length; k++) {
          final (x, y) = padAt(e.key, k);
          b.write('X${_c(x)}Y${_c(y, true)}D03*\n');
        }
      }
      b.write('D12*\n');
      for (final (_, x, y) in vias) {
        b.write('X${_c(x)}Y${_c(y, true)}D03*\n');
      }
    }
    return (b..write('M02*\n')).toString();
  }

  /// Файл за пробиване във формат Excellon (mm).
  String drillFile() {
    String xy(int x, int y) => 'X${(x * pitch).toStringAsFixed(3)}Y${((h - y) * pitch).toStringAsFixed(3)}';
    return [
      'M48', 'METRIC,TZ', 'T1C$drill', 'T2C$viaDrill', '%', 'G90', 'T1', //
      for (final e in list.pins.entries)
        for (var k = 0; k < e.value.length; k++) xy(padAt(e.key, k).$1, padAt(e.key, k).$2),
      'T2',
      for (final (_, x, y) in vias) xy(x, y),
      'T0', 'M30', '',
    ].join('\n');
  }
}
