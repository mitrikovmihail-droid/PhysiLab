import 'dart:math' as math;

import 'flow_graph.dart';

/// Едно преминаване на маркер по ребро от графа.
class FlowLeg {
  FlowLeg(this.edge, this.reversed, this.current, this.t0, this.t1);
  final FlowEdge edge;

  /// Токът тече обратно на записаната посока на реброто.
  final bool reversed;

  /// Абсолютна стойност на тока в реброто.
  final double current;
  final double t0, t1;

  /// Доминиращ предходен участък – за непрекъсната светлинна следа и цвят.
  FlowLeg? prev;
  int colorIn = 0, colorOut = 0;

  int get startV => reversed ? edge.to : edge.from;
  int get endV => reversed ? edge.from : edge.to;

  /// Точка на изминато разстояние [d].
  FP at(double d) => edge.at(reversed ? edge.length - d : d);
}

/// Събитие във възел: разделяне, обединяване или и двете.
class FlowPulse {
  FlowPulse(this.vertex, this.t, this.incoming, this.outgoing, this.current);
  final int vertex;
  final double t;
  final int incoming, outgoing;

  /// Общ ток през възела.
  final double current;
  bool get split => outgoing > 1;
  bool get merge => incoming > 1;
}

/// Последователна демонстрация на постоянен ток.
///
/// Алгоритъм (независим от конкретната схема):
///  1. Ребрата с ток над прага се ориентират по посоката на тока.
///  2. Главният източник се „разрязва“: + е начало, − е край. Останалите
///     източници се разрязват само ако затварят ориентиран цикъл.
///  3. Възлите се обхождат в топологичен ред. Маркерът напуска възел едва
///     когато са пристигнали всички входящи – това е обединяването.
///  4. От възела тръгва по един маркер във всеки изходящ клон с действително
///     изчисления му ток – това е разделянето.
/// Позицията е чиста функция на времето, затова пауза, връщане и промяна на
/// скоростта не могат да разсинхронизират картината.
class FlowTimeline {
  FlowTimeline._(
    this.legs,
    this.pulses,
    this.total,
    this.arrivals,
    this.maxCurrent,
  );

  final List<FlowLeg> legs;
  final List<FlowPulse> pulses;
  final double total;

  /// Време, в което маркерът достига компонент с даден индекс.
  final Map<int, double> arrivals;
  final double maxCurrent;

  static FlowTimeline build(
    FlowGraph g,
    List<double> cur, {
    double speed = 4,
    int mainColor = 0xFF1ABC9C,
    int Function(int part)? colorOf,
    int primary = -1,
  }) {
    final th = FlowGraph.threshold(cur);
    final live = <int, bool>{}; // ребро → обърнато
    var maxI = 0.0;
    for (final e in g.edges) {
      if (cur[e.id].abs() > th) {
        live[e.id] = cur[e.id] < 0;
        maxI = math.max(maxI, cur[e.id].abs());
      }
    }
    int start(int id) => live[id]! ? g.edges[id].to : g.edges[id].from;
    int end(int id) => live[id]! ? g.edges[id].from : g.edges[id].to;

    // Разрязване на източници, докато графът стане ацикличен.
    final cut = <int>{};
    void cutPart(int part) {
      for (final id in live.keys) {
        if (g.edges[id].part == part) cut.add(id);
      }
    }

    if (primary >= 0) cutPart(primary);
    while (true) {
      final cyc = _cycle(g, live, cut, start, end);
      if (cyc == null) break;
      final src = cyc.where((id) => g.edges[id].sourceLike).toList();
      if (src.isEmpty) {
        cut.add(cyc.first); // не би трябвало да се случва за пасивна част
      } else {
        cut.add(src.first);
      }
    }

    final out = <int, List<int>>{}, into = <int, List<int>>{};
    for (final id in live.keys) {
      if (cut.contains(id)) continue;
      out.putIfAbsent(start(id), () => []).add(id);
      into.putIfAbsent(end(id), () => []).add(id);
    }

    final legs = <FlowLeg>[], pulses = <FlowPulse>[];
    final legAt = <int, FlowLeg>{};
    final arrivals = <int, double>{};
    final pending = {for (final e in into.entries) e.key: e.value.length};
    final palette = [
      mainColor,
      0xFFFF9F43,
      0xFF54A0FF,
      0xFFA55EEA,
      0xFF2ED573,
      0xFFFF6B81,
    ];

    int colour(int part) =>
        colorOf?.call(part) ?? g.sim.sch.parts[part].def.color;

    /// Цветът на първия компонент напред по клона.
    int branchColor(int id, int fallback) {
      final seen = <int>{};
      var e = id;
      while (seen.add(e)) {
        if (g.edges[e].part >= 0) return colour(g.edges[e].part);
        final n = out[end(e)];
        if (n == null || n.length != 1 || (into[end(e)]?.length ?? 0) > 1)
          return fallback;
        e = n.first;
      }
      return fallback;
    }

    final ready = <(int, double)>[];
    void fire(int v, double t) {
      final ins = into[v] ?? const [], outs = out[v] ?? const [];
      FlowLeg? prev;
      for (final id in ins) {
        final l = legAt[id]!;
        if (prev == null || l.current > prev.current) prev = l;
      }
      if (ins.length > 1 || outs.length > 1) {
        var s = 0.0;
        for (final id in outs.isEmpty ? ins : outs) {
          s += cur[id].abs();
        }
        pulses.add(FlowPulse(v, t, ins.length, outs.length, s));
      }
      for (var k = 0; k < outs.length; k++) {
        final id = outs[k];
        final e = g.edges[id];
        final leg = FlowLeg(
          e,
          live[id]!,
          cur[id].abs(),
          t,
          t + math.max(e.length, 0.01) / speed,
        );
        leg.prev = prev;
        final base = ins.length == 1 ? prev!.colorOut : mainColor;
        leg.colorIn = outs.length > 1
            ? branchColor(id, palette[k % palette.length])
            : base;
        leg.colorOut = e.part >= 0 ? colour(e.part) : leg.colorIn;
        legs.add(leg);
        legAt[id] = leg;
        if (e.part >= 0) arrivals.putIfAbsent(e.part, () => t);
        final w = end(id);
        if ((pending[w] = pending[w]! - 1) == 0) {
          ready.add((w, _maxArrival(into[w]!, legAt)));
        }
      }
    }

    // Начала: възли с изходящ, но без входящ ток. Първо – главният източник.
    final roots = [
      for (final v in out.keys)
        if (!into.containsKey(v)) v,
    ];
    bool primaryRoot(int v) =>
        primary >= 0 &&
        live.keys.any(
          (id) =>
              cut.contains(id) && g.edges[id].part == primary && end(id) == v,
        );
    roots.sort((a, b) => (primaryRoot(b) ? 1 : 0) - (primaryRoot(a) ? 1 : 0));
    void drain() {
      while (ready.isNotEmpty) {
        final (v, t) = ready.removeAt(0);
        fire(v, t);
      }
    }

    // Начало, принадлежащо на компонент, чийто вход вече е достигнат
    // (вторична намотка, изход на усилвател), тръгва след този вход.
    for (final v in roots) {
      var t = 0.0;
      for (final id in live.keys) {
        if (g.edges[id].part < 0) continue;
        if ((cut.contains(id) && end(id) == v) || start(id) == v) {
          final part = g.edges[id].part;
          for (final l in legs) {
            if (l.edge.part == part) t = math.max(t, l.t0);
          }
        }
      }
      fire(v, t);
      drain();
    }
    var total = 0.0;
    for (final l in legs) {
      total = math.max(total, l.t1);
    }
    return FlowTimeline._(legs, pulses, total, arrivals, maxI);
  }

  static double _maxArrival(List<int> ins, Map<int, FlowLeg> legAt) {
    var t = 0.0;
    for (final id in ins) {
      t = math.max(t, legAt[id]!.t1);
    }
    return t;
  }

  /// Търси ориентиран цикъл с обхождане в дълбочина.
  static List<int>? _cycle(
    FlowGraph g,
    Map<int, bool> live,
    Set<int> cut,
    int Function(int) start,
    int Function(int) end,
  ) {
    final adj = <int, List<int>>{};
    for (final id in live.keys) {
      if (!cut.contains(id)) adj.putIfAbsent(start(id), () => []).add(id);
    }
    final color = <int, int>{};
    final path = <int>[];
    List<int>? dfs(int v) {
      color[v] = 1;
      for (final id in adj[v] ?? const <int>[]) {
        final w = end(id);
        path.add(id);
        if (color[w] == 1) {
          final i = path.indexWhere((e) => start(e) == w);
          return path.sublist(i);
        }
        if (color[w] == null) {
          final r = dfs(w);
          if (r != null) return r;
        }
        path.removeLast();
      }
      color[v] = 2;
      return null;
    }

    for (final v in adj.keys.toList()) {
      if (color[v] == null) {
        path.clear();
        final r = dfs(v);
        if (r != null) return r;
      }
    }
    return null;
  }

  /// Участъците, по които в момента [t] има движещ се маркер.
  Iterable<FlowLeg> activeAt(double t) =>
      legs.where((l) => t >= l.t0 && t < l.t1);

  /// Маркери, пристигнали във възел и изчакващи обединяване.
  Iterable<FlowLeg> waitingAt(double t) sync* {
    for (final p in pulses) {
      if (!p.merge || t >= p.t) continue;
      for (final l in legs) {
        if (l.endV == p.vertex && t >= l.t1) yield l;
      }
    }
  }
}

/// Плавен преход на цвета вътре в компонента: първата четвърт запазва
/// входящия цвят, към средата маркерът приема цвета на компонента.
double colorProgress(FlowLeg l, double d) {
  if (l.edge.part < 0 || l.edge.length == 0) return d > 0 ? 1 : 0;
  final x = ((d / l.edge.length - 0.12) / 0.45).clamp(0.0, 1.0);
  return x * x * (3 - 2 * x);
}
