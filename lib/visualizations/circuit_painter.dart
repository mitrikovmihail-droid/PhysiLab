import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';
import 'package:flutter/rendering.dart' show CustomPainter;

import '../circuit_solver/engine.dart';
import '../circuit_solver/reactive.dart';
import '../core/format.dart';
import '../electronics/parts.dart';
import '../electronics/schematic.dart';
import '../simulation_engine/circuit_runtime.dart';
import '../simulation_engine/continuous_flow.dart';
import '../simulation_engine/flow_graph.dart';
import '../simulation_engine/flow_timeline.dart';
import 'label_layout.dart';
import 'palette.dart';
import 'part_painter.dart';
import 'pen.dart' show RenderQuality;

/// Цвят на компонент; при светодиод – действителният цвят на светлината.
Color partColor(Part p) => displayColor(p.type, p.id, p.p);

/// Преобразува координати от мрежата на схемата към екрана. Използва се
/// едновременно за проводниците, символите и маркерите, затова те не могат
/// да се разминат при мащабиране или завъртане на екрана.
class SchematicTransform {
  SchematicTransform(this.scale, this.offset);
  factory SchematicTransform.fit(Schematic s, Size size, {double pad = 1.6, double maxScale = 34}) {
    var (x0, y0, x1, y1) = s.bounds;
    // Място за надписите вдясно от вертикалните компоненти.
    for (final p in s.parts) {
      if (p.rot.isOdd && p.def.pins.length == 2) x1 = math.max(x1, p.at.x + 3.6);
    }
    final w = x1 - x0 + 2 * pad, h = y1 - y0 + 2 * pad;
    final k = math.min(math.min(size.width / w, size.height / h), maxScale);
    return SchematicTransform(k, Offset(size.width / 2 - (x0 + x1) / 2 * k, size.height / 2 - (y0 + y1) / 2 * k));
  }
  final double scale;
  final Offset offset;
  Offset of(double x, double y) => Offset(x * scale, y * scale) + offset;
  Offset fp(FP p) => of(p.x, p.y);
  Offset inverse(Offset o) => (o - offset) / scale;
}

/// Рисува схемата с динамичното поведение на компонентите и маркерите.
class CircuitPainter extends CustomPainter {
  CircuitPainter({
    required this.rt,
    required this.time,
    required this.tick,
    required this.q,
    this.labels = true,
    this.focus = const {},
    this.selected,
    this.transform,
    this.started = true,
    this.markerScale = 1,
    this.editable,
    this.liveSnap,
    this.livePhase,
    this.liveMax,
    super.repaint,
  });

  final CircuitRuntime? rt;

  /// Време на демонстрацията; чете се при изчертаване.
  final ValueGetter<double> time;

  /// Реално време за визуални пулсации.
  final ValueGetter<double> tick;
  final RenderQuality q;
  final bool labels;
  final Set<String> focus;
  final String? selected;
  final SchematicTransform? transform;
  final bool started;
  final double markerScale;

  /// Схема без решение (редактор или грешка).
  final Schematic? editable;

  /// Моментно състояние от непрекъснатата симулация в лабораторията.
  final Snapshot? Function()? liveSnap;
  final double Function(int branch)? livePhase;
  final ValueGetter<double>? liveMax;

  static const wireColor = Color(0xFF7F9BB8);

  @override
  void paint(Canvas canvas, Size size) {
    final sch = editable ?? rt!.sch;
    final tr = transform ?? SchematicTransform.fit(sch, size);
    final t = time();
    final ok = rt != null && rt!.error == null;
    _wires(canvas, tr, sch, ok);
    Snapshot? snap;
    if (ok) snap = liveSnap != null ? liveSnap!() : (started ? rt!.snapshotAt(t) : null);
    final shown = <PartState?>[];
    for (var k = 0; k < sch.parts.length; k++) {
      final p = sch.parts[k];
      final active = snap != null && (liveSnap != null || rt!.activated(k, t));
      final st = snap != null
          ? rt!.sim.state(k, snap)
          : PartState(p.id, p.def, p.p, List.filled(p.def.pins.length, 0), List.filled(p.def.pins.length, 0), _idleState(p), 0);
      canvas.save();
      final o = tr.of(p.at.x.toDouble(), p.at.y.toDouble());
      canvas.translate(o.dx, o.dy);
      canvas.rotate(p.rot * math.pi / 2);
      canvas.scale(tr.scale);
      PartPainter(canvas, st, tick(), q, idle: !active, highlight: focus.contains(p.id) || selected == p.id, rot: p.rot).paint();
      canvas.restore();
      shown.add(active ? st : null);
    }
    _bounds = Offset.zero & size;
    _occupied.clear();
    final plan = _plan(tr, sch, _fs(tr), size);
    for (var k = 0; k < sch.parts.length; k++) {
      _partLabel(canvas, tr, sch.parts[k], shown[k], plan.slots[k]);
    }
    // Символите и надписите върху корпусите (317, 5 V, 555…) остават открити.
    _occupied.addAll(plan.symbols);
    _badges.clear();
    if (snap != null) {
      if (liveSnap == null && rt!.sequential(t)) {
        _sequential(canvas, tr, t - rt!.flowStart);
      } else {
        _continuous(canvas, tr, snap, liveSnap != null ? 0 : (rt!.timeline != null ? t - rt!.flowStart - rt!.timeline!.total : t));
      }
    }
    for (final (box, at, text) in _badges) {
      canvas.drawRRect(RRect.fromRectAndRadius(box, const Radius.circular(3)), Paint()..color = C.bg.withValues(alpha: .88));
      text.paint(canvas, at);
    }
  }

  static List<double> _idleState(Part p) => switch (p.type) {
    'tswitch' || 'pwm' => [p.p['on'] ?? 0],
    'lamp' => [293.15],
    _ => const [],
  };

  void _wires(Canvas c, SchematicTransform tr, Schematic sch, bool ok) {
    final p = Paint()
      ..color = wireColor
      ..strokeWidth = math.max(1.4, tr.scale * .12)
      ..strokeCap = StrokeCap.round;
    for (final w in sch.wires) {
      for (var i = 0; i + 1 < w.pts.length; i++) {
        c.drawLine(tr.of(w.pts[i].x.toDouble(), w.pts[i].y.toDouble()), tr.of(w.pts[i + 1].x.toDouble(), w.pts[i + 1].y.toDouble()), p);
      }
    }
    if (!ok) return;
    for (final g in rt!.sim.topo.junctions) {
      c.drawCircle(tr.of(g.x.toDouble(), g.y.toDouble()), math.max(2.4, tr.scale * .19), Paint()..color = const Color(0xFFB9D0E6));
    }
  }

  static final _tp = <String, TextPainter>{};
  static TextPainter _text(String s, double size, Color c, {bool bold = false, int align = -1}) {
    final key = '$s|${size.toStringAsFixed(1)}|${c.toARGB32()}|$bold|$align';
    if (_tp.length >= 500 && !_tp.containsKey(key)) _tp.remove(_tp.keys.first)!.dispose();
    return _tp.putIfAbsent(
      key,
      () => TextPainter(
        text: TextSpan(
          text: s,
          style: TextStyle(
            fontFamily: 'Manrope',
            fontFamilyFallback: const ['STIX'],
            fontSize: size,
            height: 1.15,
            fontWeight: bold ? FontWeight.w600 : FontWeight.w400,
            color: c,
          ),
        ),
        textAlign: const [TextAlign.left, TextAlign.center, TextAlign.right][align + 1],
        textDirection: TextDirection.ltr,
      )..layout(),
    );
  }

  /// Основният параметър на компонента като надпис.
  static String mainValue(Part p) {
    final v = p.p;
    return switch (p.type) {
      'resistor' || 'ntc' || 'ptc' || 'ldr' || 'pot' || 'rheostat' => fq(v['R']!, 'Ω', 3),
      'capacitor' || 'elcap' || 'supercap' || 'ceramic' || 'varcap' => fq(effectiveC(v), 'F', 3),
      'inductor' || 'choke' || 'ferrite' => fq(v['L']!, 'H', 3),
      'vdc' || 'battery' || 'pulse' => fq(v['U']!, 'V', 3),
      'vac' => '${fq(v['U']!, 'V', 3)} RMS, ${fq(v['f']!, 'Hz', 3)}',
      'idc' => fq(v['I']!, 'A', 3),
      'vcvs' => 'k = ${fmt(v['k']!, 3)}',
      'vccs' => 'g = ${fq(v['k']!, 'S', 3)}',
      'zener' || 'tvs' => fq(v['Uz']!, 'V', 3),
      'fuse' || 'breaker' => fq(v['In']!, 'A', 3),
      'npn' || 'pnp' => 'β = ${fmt(v['β']!, 3)}',
      _ => '',
    };
  }

  static final _plans = <int, LabelLayout>{};

  /// Разположение на надписите; зависи само от схемата и мащаба и се пази.
  LabelLayout _plan(SchematicTransform tr, Schematic sch, double fs, Size size) {
    final key = Object.hash(
      tr.scale,
      tr.offset,
      size,
      labels,
      Object.hashAll([
        for (final p in sch.parts) ...[p.id, p.at.x, p.at.y, p.rot, p.type, labels ? mainValue(p) : ''],
        for (final w in sch.wires)
          for (final g in w.pts) g.x * 1000 + g.y,
      ]),
    );
    if (_plans.length > 24) _plans.clear();
    return _plans.putIfAbsent(
      key,
      () => LabelLayout(
        sch,
        tr.of,
        tr.scale,
        fs,
        [for (final p in sch.parts) _name(p, fs).size],
        // Брой редове на показанието: U и I, състояние на компонента.
        [
          for (final p in sch.parts)
            !labels || editable != null && rt == null
                ? 0
                : const {'voltmeter', 'ammeter'}.contains(p.type)
                ? 1
                : p.def.pins.length == 2
                ? (_moded.contains(p.type) ? 3 : 2)
                : (_moded.contains(p.type) ? 1 : 0),
        ],
        size,
      ),
    );
  }

  static const _moded = {
    'resistor',
    'led',
    'laser',
    'rgb',
    'lamp',
    'motor',
    'elcap',
    'supercap',
    'choke',
    'npn',
    'pnp',
    'nmos',
    'pmos',
    'njfet',
    'igbt',
    'scr',
    'triac',
    'relay',
    'contactor',
    'accumulator',
    'fuse',
    'breaker',
    'opamp',
    'lm317',
    'lm358',
    'lm386',
    'ne556',
    'diac',
  };

  TextPainter _name(Part p, double fs) {
    final main = labels ? mainValue(p) : '';
    return _text(main.isEmpty ? p.id : '${p.id}  $main', fs, partColor(p), bold: true);
  }

  late Rect _bounds;
  final _occupied = <Rect>[];

  /// Стойностите се рисуват накрая, за да не ги закриват маркерите.
  final _badges = <(Rect, Offset, TextPainter)>[];

  // Първо резервираме действителния размер на постоянните надписи.
  // Движещите се стойности се поставят само при свободно място.
  bool _badge(Offset pos, TextPainter text, double gap) {
    final w = text.width, h = text.height;
    for (final offset in [Offset(-w / 2, -gap - h), Offset(-w / 2, gap), Offset(gap, -h / 2), Offset(-gap - w, -h / 2)]) {
      final at = pos + offset, box = (at & text.size).inflate(2);
      if (!_bounds.contains(box.topLeft) || !_bounds.contains(box.bottomRight) || _occupied.any(box.overlaps)) continue;
      _badges.add((box, at, text));
      _occupied.add(box);
      return true;
    }
    return false;
  }

  void _partLabel(Canvas c, SchematicTransform tr, Part p, PartState? st, LabelSlot? slot) {
    if (slot == null) return;
    final fs = _fs(tr);
    void put(TextPainter t, Rect r) {
      final x = switch (slot.align) {
        0 => r.center.dx - t.width / 2,
        1 => r.right - t.width,
        _ => r.left,
      };
      final at = Offset(x.clamp(1.0, math.max(1.0, _bounds.width - t.width - 1)), r.top.clamp(1.0, math.max(1.0, _bounds.height - t.height - 1)));
      final box = (at & t.size).inflate(.8);
      _occupied.add(box);
      c.drawRRect(RRect.fromRectAndRadius(box, const Radius.circular(2)), Paint()..color = C.bg.withValues(alpha: .8));
      t.paint(c, at);
    }

    put(_name(p, fs), slot.name);
    if (!labels || st == null || slot.value == null) return;
    final String s;
    if (p.type == 'voltmeter') {
      s = fq(st.u, 'V', 4);
    } else if (p.type == 'ammeter') {
      s = fq(_zeroI(st.cur), 'A', 4);
    } else if (p.def.pins.length == 2) {
      final u = fq(st.u.abs() < 1e-7 ? 0 : st.u.abs(), 'V', 3), i = fq(_zeroI(st.cur.abs()), 'A', 3);
      s = slot.oneLine ? '$u · $i' : '$u\n$i';
    } else {
      s = '';
    }
    final m = partMode(st);
    final txt = [if (s.isNotEmpty) s, if (m != null) m.s].join('\n');
    if (txt.isNotEmpty) put(_text(txt, fs * .92, C.text, align: slot.align), slot.value!);
  }

  /// Действителните правоъгълници на имената – за проверка на застъпването.
  @visibleForTesting
  Map<String, Rect> nameRects(Size size) {
    final sch = editable ?? rt!.sch, tr = transform ?? SchematicTransform.fit(sch, size), slots = _plan(tr, sch, _fs(tr), size).slots;
    return {
      for (var k = 0; k < sch.parts.length; k++)
        if (slots[k] != null) sch.parts[k].id: slots[k]!.name,
    };
  }

  double _fs(SchematicTransform tr) => (tr.scale * .62).clamp(7.5, 15.0);

  /// Остатъчният ток под 10⁻⁷ от най-големия при променлив ток е изчислителен шум.
  double _zeroI(double i) => rt?.acSol != null && i.abs() < rt!.maxCurrent * 1e-7 ? 0 : _zero(i);

  static double _zero(double v) => v.abs() < 1e-9 ? 0 : v;

  // ── Маркери ──

  double _radius(double i, double max, double scale) => (.20 + .22 * math.sqrt((i / max).clamp(0, 1))) * scale * markerScale;

  /// Маркер: ореол, цветен пръстен и светло ядро.
  void _marker(Canvas c, Offset o, double r, Color col, [double a = 1]) {
    if (q.glow) {
      final g = r * (q.level >= 2 ? 3.4 : 2.4);
      c.drawCircle(
        o,
        g,
        Paint()
          ..shader = RadialGradient(
            colors: [
              col.withValues(alpha: .75 * a),
              col.withValues(alpha: .22 * a),
              col.withValues(alpha: 0),
            ],
            stops: const [0, .45, 1],
          ).createShader(Rect.fromCircle(center: o, radius: g)),
      );
    }
    c.drawCircle(o, r, Paint()..color = col.withValues(alpha: a));
    c.drawCircle(o, r * .5, Paint()..color = Color.lerp(col, const Color(0xFFFFFFFF), .88)!.withValues(alpha: a));
  }

  static Color colorOn(FlowLeg l, double d) => Color.lerp(Color(l.colorIn), Color(l.colorOut), colorProgress(l, d))!;

  void _sequential(Canvas c, SchematicTransform tr, double t) {
    final tl = rt!.timeline!;
    if (t < 0) return;
    // Импулси при действителните възли на разделяне и обединяване.
    for (final p in tl.pulses) {
      final f = (t - p.t) / .8;
      if (f < 0 || f > 1) continue;
      final o = tr.fp(rt!.graph.vertices[p.vertex]);
      final col = p.merge ? C.green : C.yellow;
      c.drawCircle(
        o,
        tr.scale * (.3 + 1.3 * f),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = tr.scale * .16 * (1 - f)
          ..color = col.withValues(alpha: (1 - f) * .9),
      );
      if (labels && f < .95) {
        final tp = _text('Σ ${fq(p.current, 'A', 3)}', (tr.scale * .6).clamp(8, 14), col, bold: true);
        _badge(o, tp, tr.scale * .9);
      }
    }
    for (final l in tl.waitingAt(t)) {
      _marker(c, tr.fp(l.at(l.edge.length)), _radius(l.current, tl.maxCurrent, tr.scale) * (1 + .15 * math.sin(tick() * 8)), Color(l.colorOut));
    }
    for (final l in tl.activeAt(t)) {
      final d = (t - l.t0) / (l.t1 - l.t0) * l.edge.length;
      if (l.edge.kind == EdgeKind.gap) continue; // през диелектрика няма пренос
      final r = _radius(l.current, tl.maxCurrent, tr.scale);
      _trail(c, tr, l, d, r);
      final o = tr.fp(l.at(d));
      final col = colorOn(l, d);
      _marker(c, o, r, col);
      if (labels) {
        final tp = _text(fq(l.current, 'A', 3), (tr.scale * .62).clamp(8, 14), Color.lerp(col, const Color(0xFFFFFFFF), .35)!, bold: true);
        _badge(o, tp, r * 2);
      }
    }
  }

  /// Затихваща следа по вече изминатата траектория, включително през
  /// предходните участъци, с цвета, който маркерът е имал там.
  void _trail(Canvas c, SchematicTransform tr, FlowLeg leg, double d, double r) {
    final n = q.level >= 2 ? 16 : (q.level == 1 ? 10 : 6);
    const len = 2.6;
    FlowLeg? l = leg;
    var pos = d;
    Offset? last = tr.fp(leg.at(d));
    for (var k = 1; k <= n && l != null; k++) {
      pos -= len / n;
      while (l != null && pos < 0) {
        l = l.prev;
        if (l != null) pos += l.edge.length;
      }
      if (l == null || l.edge.kind == EdgeKind.gap) return;
      final o = tr.fp(l.at(pos));
      final f = 1 - k / n;
      c.drawLine(
        last!,
        o,
        Paint()
          ..strokeCap = StrokeCap.round
          ..strokeWidth = r * 1.7 * f + .5
          ..color = colorOn(l, pos).withValues(alpha: .6 * f * f),
      );
      last = o;
    }
  }

  void _continuous(Canvas c, SchematicTransform tr, Snapshot s, double t) {
    final g = rt!.graph, f = rt!.flow;
    final cur = g.currents(s.pins);
    final max = liveMax?.call() ?? rt!.maxCurrent;
    final th = math.max(FlowGraph.threshold(cur), max * 1e-4);
    if (labels) {
      final incoming = List<double>.filled(g.vertices.length, 0);
      final outgoing = List<double>.filled(g.vertices.length, 0);
      final degree = List<int>.filled(g.vertices.length, 0);
      for (final e in g.edges) {
        final i = cur[e.id];
        if (i.abs() < th) continue;
        incoming[i > 0 ? e.to : e.from] += i.abs();
        outgoing[i > 0 ? e.from : e.to] += i.abs();
        degree[e.from]++;
        degree[e.to]++;
      }
      for (var n = 0; n < degree.length; n++) {
        if (degree[n] >= 3 && incoming[n] > 0 && (incoming[n] - outgoing[n]).abs() < 1e-6) {
          _badge(tr.fp(g.vertices[n]), _text('Σ ${fq(incoming[n], "A", 3)}', _fs(tr), C.yellow, bold: true), tr.scale * .7);
        }
      }
    }
    for (var b = 0; b < f.branches.length; b++) {
      final br = f.branches[b];
      final i = f.branchCurrent(br, cur);
      if (i.abs() < th) continue;
      final phase = livePhase?.call(b) ?? rt!.phase(b, t, cur);
      final a = (.25 + .75 * math.sqrt((i.abs() / max).clamp(0, 1))).toDouble();
      final r = _radius(i.abs(), max, tr.scale) * .72;
      var placed = false;
      for (final m in f.markers(br, phase, q.level == 0 ? 3.4 : 2.4)) {
        if (m.edge.kind == EdgeKind.gap) continue;
        // Плавно появяване в краищата на клона (действителните възли).
        final edge = math.min(m.s, br.length - m.s);
        final fade = (edge / .35).clamp(0.0, 1.0);
        final col = _branchColor(m.edge, m.d, br, i > 0);
        final pos = tr.fp(m.edge.at(m.d));
        if (m.edge.kind == EdgeKind.wire) {
          final rev = br.items.firstWhere((q) => q.edge.id == m.edge.id).rev;
          for (var j = 1; j <= 4; j++) {
            final d = m.d - j * .13 * (rev ? -i.sign : i.sign);
            if (d < 0 || d > m.edge.length) break;
            c.drawCircle(tr.fp(m.edge.at(d)), r * (1 - j * .16), Paint()..color = col.withValues(alpha: a * (5 - j) / 7));
          }
          if (labels && !placed) placed = _badge(pos, _text(fq(i.abs(), 'A', 3), _fs(tr), C.text, bold: true), 2 * r);
        }
        _marker(c, pos, r * (.6 + .4 * fade), col, a * (.4 + .6 * fade));
      }
    }
  }

  /// Цвят в непрекъснатия поток: последният преминат компонент по
  /// посоката на тока; вътре в компонента – плавен преход към неговия.
  Color _branchColor(FlowEdge e, double d, FlowBranch br, bool forward) {
    final items = br.items;
    final k = items.indexWhere((x) => x.edge.id == e.id);
    int? before;
    if (forward) {
      for (var j = k - 1; j >= 0 && before == null; j--) {
        if (items[j].edge.part >= 0) before = items[j].edge.part;
      }
    } else {
      for (var j = k + 1; j < items.length && before == null; j++) {
        if (items[j].edge.part >= 0) before = items[j].edge.part;
      }
    }
    Color of(int p) => partColor(rt!.sch.parts[p]);

    // Без предходен компонент клонът носи цвета на първия компонент напред;
    // източниците не оцветяват потока.
    int? ahead;
    final src = before != null && rt!.sch.parts[before].def.source;
    if (before == null || src) {
      for (final x in forward ? items.skip(k) : items.take(k + 1).toList().reversed) {
        if (!src && x.edge.part >= 0 && !rt!.sch.parts[x.edge.part].def.source) {
          ahead = x.edge.part;
          break;
        }
      }
    }
    final base = before != null && !src ? of(before) : (ahead != null ? of(ahead) : C.teal);
    if (e.part < 0) return base;
    final along = (items[k].rev ? e.length - d : d);
    final x = (((forward ? along : e.length - along) / e.length - .12) / .45).clamp(0.0, 1.0);
    return Color.lerp(base, of(e.part), x * x * (3 - 2 * x))!;
  }

  @override
  bool shouldRepaint(CircuitPainter old) => true;
}
