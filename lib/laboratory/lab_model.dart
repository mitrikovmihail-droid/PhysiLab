import 'dart:collection';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import '../circuit_solver/engine.dart';
import '../circuit_solver/reactive.dart';
import '../core/tx.dart';
import '../digital/coupler.dart';
import '../electronics/parts.dart';
import '../electronics/schematic.dart';
import '../electronics/topology.dart';
import '../simulation_engine/circuit_runtime.dart';
import 'router.dart';
import 'acquisition.dart';
import 'data_logger.dart';

enum IssueLevel { error, warning, info }

/// Съобщение от проверката на схемата.
class LabIssue {
  const LabIssue(this.level, this.text, [this.parts = const []]);
  final IssueLevel level;
  final Tx text;
  final List<String> parts;
}

/// Канал на виртуалния осцилоскоп: напрежение (U) или ток (I) на двуполюсник,
/// потенциал (φ) или ток (i) на отделен извод.
class LabProbe {
  const LabProbe(this.part, this.kind, [this.pin = 0]);
  final String part;
  final String kind;
  final int pin;

  double read(PartState s) => switch (kind) {
    'U' => s.u,
    'I' => s.cur,
    'φ' => s.v[pin],
    _ => s.i[pin],
  };
  String get unit => kind == 'U' || kind == 'φ' ? 'V' : 'A';
  String label(PartType t) => switch (kind) {
    'U' || 'I' => '$kind($part)',
    'φ' => 'φ($part.${t.pins[pin].name})',
    _ => 'I($part.${t.pins[pin].name})',
  };
  String get key => '$part|$kind|$pin';
  static LabProbe? parse(String s) {
    final k = s.split('|');
    return k.length == 3 && int.tryParse(k[2]) != null ? LabProbe(k[0], k[1], int.parse(k[2])) : null;
  }

  @override
  bool operator ==(Object o) => o is LabProbe && o.key == key;
  @override
  int get hashCode => key.hashCode;
}

/// Работната маса: редактиране на схемата, захранване и непрекъсната
/// симулация със същото изчислително ядро, което храни готовите опити.
class LabModel extends ChangeNotifier {
  LabModel({Schematic? initial, this.tranHint}) : sch = initial?.copy() ?? Schematic() {
    _refresh();
  }

  Schematic sch;

  /// Характерно време на отвореното копие на готов опит.
  final double? tranHint;

  String? selected;
  int? selectedWire;
  bool powered = false, paused = false;

  // ── История ──

  final List<Schematic> _undo = [], _redo = [];
  String? _tag;
  bool get canUndo => _undo.isNotEmpty;
  bool get canRedo => _redo.isNotEmpty;

  /// Запомня състоянието преди промяна; поредица от промени с един и същ
  /// етикет (плъзгач) се връща с едно действие.
  void _push([String? tag]) {
    if (tag != null && tag == _tag) return;
    _tag = tag;
    _undo.add(sch.copy());
    if (_undo.length > 60) _undo.removeAt(0);
    _redo.clear();
  }

  void undo() => _travel(_undo, _redo);
  void redo() => _travel(_redo, _undo);
  void _travel(List<Schematic> from, List<Schematic> to) {
    if (from.isEmpty) return;
    to.add(sch);
    sch = from.removeLast();
    _tag = null;
    if (selected != null && sch.parts.every((p) => p.id != selected)) selected = null;
    selectedWire = null;
    _structure();
  }

  // ── Редактиране ──

  Part? get part {
    for (final p in sch.parts) {
      if (p.id == selected) return p;
    }
    return null;
  }

  void select(String? id, {int? wire}) {
    selected = id;
    selectedWire = wire;
    notifyListeners();
  }

  static (int, int, int, int) _box(PartType t, GP at, int rot) {
    var x0 = at.x, y0 = at.y, x1 = at.x, y1 = at.y;
    for (final g in [...t.body, for (final p in t.pins) p.at]) {
      final q = at + g.rot(rot);
      x0 = math.min(x0, q.x);
      y0 = math.min(y0, q.y);
      x1 = math.max(x1, q.x);
      y1 = math.max(y1, q.y);
    }
    return (x0, y0, x1, y1);
  }

  /// Поставя нов компонент на най-близкото свободно място до [near].
  Part addPart(String type, GP near) {
    _push();
    final t = PartLib.of(type);
    final boxes = [for (final p in sch.parts) _box(p.def, p.at, p.rot)];
    bool free(GP at) {
      final (a0, b0, a1, b1) = _box(t, at, 0);
      // Между компонентите остава място за надписи и проводници.
      if (boxes.any((b) => a0 <= b.$3 + 1 && b.$1 <= a1 + 1 && b0 <= b.$4 + 2 && b.$2 <= b1 + 2)) return false;
      for (final w in sch.wires) {
        for (var i = 0; i + 1 < w.pts.length; i++) {
          final p = w.pts[i], q = w.pts[i + 1];
          if (math.min(p.x, q.x) <= a1 && math.max(p.x, q.x) >= a0 && math.min(p.y, q.y) <= b1 && math.max(p.y, q.y) >= b0) return false;
        }
      }
      return true;
    }

    // Search square rings. Outside the current ring the weighted
    // distance is at least radius+1. Never fall back to an occupied point.
    var best = near;
    var cost = double.infinity;
    for (var radius = 0; radius <= cost; radius++) {
      void consider(int dx, int dy) {
        final d = math.sqrt(dx * dx + dy * dy * 1.3);
        if (d >= cost) return;
        final g = GP(near.x + dx, near.y + dy);
        if (free(g)) {
          cost = d;
          best = g;
        }
      }

      for (var i = -radius; i <= radius; i++) {
        consider(i, -radius);
        if (radius > 0) consider(i, radius);
        if (i.abs() != radius) {
          consider(-radius, i);
          consider(radius, i);
        }
      }
    }
    final p = sch.add(sch.nextId(t.prefix), type, best.x, best.y);
    selected = p.id;
    selectedWire = null;
    _structure();
    return p;
  }

  void removeSelected() {
    if (selected == null && selectedWire == null) return;
    _push();
    if (selected != null) {
      sch.parts.removeWhere((p) => p.id == selected);
      probes.removeWhere((q) => q.part == selected);
    } else {
      sch.wires.removeAt(selectedWire!);
    }
    selected = null;
    selectedWire = null;
    _structure();
  }

  void clear() {
    _push();
    sch = Schematic();
    selected = null;
    selectedWire = null;
    probes.clear();
    _structure();
  }

  /// Замества цялата схема (отваряне на запис).
  void open(Schematic s) {
    power(false);
    sch = s;
    _undo.clear();
    _redo.clear();
    _tag = null;
    probes.clear();
    autoScale = true;
    selected = null;
    selectedWire = null;
    _structure();
  }

  /// Заменя схемата с внесена; старата се връща с „Отмени“.
  void replace(Schematic s) {
    power(false);
    _push();
    sch = s;
    probes.clear();
    selected = null;
    selectedWire = null;
    _structure();
  }

  // Преместването винаги се изчислява от началното положение, за да не се
  // натрупват изкривявания на проводниците.
  Schematic? _drag;
  GP _delta = const GP(0, 0);

  void beginMove(String id) {
    _drag = sch.copy();
    _delta = const GP(0, 0);
    selected = id;
    selectedWire = null;
    notifyListeners();
  }

  void moveBy(int dx, int dy) {
    final o = _drag;
    if (o == null || (_delta.x == dx && _delta.y == dy)) return;
    _delta = GP(dx, dy);
    _place(o, selected!, (p) => p.at + _delta, 0, reroute: false);
    _live = null;
    notifyListeners();
  }

  void endMove() {
    final o = _drag;
    _drag = null;
    if (o == null) return;
    if (_delta == const GP(0, 0)) {
      _structure();
      return;
    }
    _place(o, selected!, (p) => p.at + _delta, 0, reroute: true);
    _tag = null;
    _undo.add(o);
    _redo.clear();
    _structure();
  }

  void rotate() {
    final p = part;
    if (p == null) return;
    _push();
    _place(sch.copy(), p.id, (q) => q.at, 1, reroute: true);
    _structure();
  }

  /// Премества/завърта компонент спрямо [from] и повлича проводниците му.
  void _place(Schematic from, String id, GP Function(Part) at, int turn, {required bool reroute}) {
    final s = from.copy();
    final p = s.part(id);
    final old = p.pinPoints.toList();
    p.at = at(p);
    p.rot = (p.rot + turn) & 3;
    final now = p.pinPoints.toList();
    GP map(GP g) {
      final i = old.indexOf(g);
      return i < 0 ? g : now[i];
    }

    final others = {
      for (final q in s.parts)
        if (q.id != id) ...q.pinPoints,
    };
    final ends = {
      for (final w in s.wires) ...[w.pts.first, w.pts.last],
    };
    final touched = <int>{};
    for (var i = 0; i < s.wires.length; i++) {
      final w = s.wires[i].pts;
      // Край, който допира и чужд извод, остава на място – там е мостът.
      final n = WireRouter.stretch(w, (g) => others.contains(g) ? g : map(g));
      if (listEquals(n, w)) continue;
      s.wires[i] = Wire(n);
      touched.add(i);
    }
    for (var k = 0; k < old.length; k++) {
      final a = old[k], b = now[k];
      if (a == b) continue;
      if (others.contains(a)) {
        s.wires.add(Wire([a, if (a.x != b.x && a.y != b.y) GP(b.x, a.y), b]));
        touched.add(s.wires.length - 1);
      }
      if (!others.contains(a) && !ends.contains(a)) continue;
      // Свързан извод, попаднал върху чужд проводник, би дал ново съединение:
      // проводникът се заобикаля. Свободен извод, поставен върху проводник,
      // се свързва с него.
      for (var i = 0; i < s.wires.length; i++) {
        if (WireRouter.inside(b, s.wires[i].pts)) touched.add(i);
      }
    }
    if (reroute) {
      for (final i in touched) {
        final w = s.wires[i].pts;
        if (w.length < 2) continue;
        final r = WireRouter(s, ignoreWires: {i});
        if (!r.clear(w)) s.wires[i] = Wire(r.route(w.first, w.last));
      }
      s.wires.removeWhere((w) => w.pts.length < 2);
    }
    sch = s;
  }

  /// Нов проводник между две точки; пътят заобикаля компонентите.
  bool connect(GP a, GP b) {
    if (a == b) return false;
    final r = WireRouter(sch).route(a, b);
    if (r.length < 2) return false;
    _push();
    sch.wires.add(Wire(r));
    selectedWire = null;
    _structure();
    return true;
  }

  List<GP> preview(GP a, GP b) => WireRouter(sch).route(a, b);

  void setRouting(String id, Routing routing) {
    final io = sch.part(id);
    if (io.type != 'logicIO') throw ArgumentError(id);
    _push();
    io.routing = routing;
    _structure();
  }

  void setParam(String id, String key, double v) {
    _push('$id.$key');
    sch.part(id).p[key] = v;
    _meters.clear();
    if (key == 'mode' && powered && sch.part(id).type == 'multimeter') power(false);
    // Моделите четат същата карта, затова не е нужно ново изграждане.
    _e?.ctx.first = true;
    _timing();
    _diagnose();
    notifyListeners();
  }

  void toggle(Part p) {
    final k = switch (p.type) {
      'switch' || 'button' => 'on',
      'spdt' => 'pos',
      _ => null,
    };
    if (k != null) setParam(p.id, k, p.p[k]! > .5 ? 0 : 1);
  }

  bool isToggle(Part p) => const {'switch', 'button', 'spdt'}.contains(p.type);

  // ── Проверка на схемата ──

  List<LabIssue> issues = const [];

  void _structure() {
    _refresh();
    notifyListeners();
  }

  void _refresh() {
    probes.removeWhere((q) => sch.parts.every((p) => p.id != q.part));
    WireRouter.split(sch);
    _live = null;
    _timing();
    _diagnose();
    if (powered) _start(keep: true);
  }

  static const _ideal = {'vdc', 'vac', 'pulse', 'ammeter'};

  void _diagnose() {
    final out = <LabIssue>[];
    final parts = sch.parts.where((p) => p.type != 'gnd').toList();
    if (parts.isEmpty) {
      issues = const [
        LabIssue(
          IssueLevel.info,
          Tx(
            'Добавете компоненти от бутона „Компонент“, после докоснете два извода, за да ги свържете.',
            'Add components with the “Component” button, then tap two terminals to connect them.',
          ),
        ),
      ];
      return;
    }
    final t = Topology(sch);
    int node(Part p, int k) => t.nodeAt[p.pin(k)]!;
    for (final meter in parts.where(_ohms)) {
      if (parts.any((p) => p != meter && !const {'resistor', 'rheostat', 'pot', 'switch', 'button'}.contains(p.type))) {
        out.add(
          LabIssue(
            IssueLevel.error,
            const Tx(
              'Измервайте Ω само в изолирана резистивна схема без захранване и други уреди.',
              'Use Ω only on an isolated resistor network with no power or other meters.',
            ),
            [meter.id],
          ),
        );
      }
    }
    if (parts.every((p) => !_ohms(p) && !p.def.source && (p.p['U0'] ?? 0) == 0)) {
      out.add(
        const LabIssue(
          IssueLevel.warning,
          Tx('Няма източник на енергия: добавете батерия или друг източник.', 'There is no energy source: add a battery or another source.'),
        ),
      );
    }
    final loose = [
      for (final (p, k) in t.danglingPins())
        if (p.type != 'gnd' && !p.def.optional.contains(k)) (p, k),
    ];
    if (loose.isNotEmpty) {
      final names = [for (final (p, k) in loose.take(6)) '${p.id}(${p.def.pins[k].name})'].join(', ');
      final more = loose.length > 6 ? ' …' : '';
      out.add(
        LabIssue(
          IssueLevel.warning,
          Tx('Несвързани изводи: $names$more.', 'Unconnected terminals: $names$more.'),
          {for (final (p, _) in loose) p.id}.toList(),
        ),
      );
    }
    for (final p in parts) {
      if (p.def.pins.length != 2 || node(p, 0) != node(p, 1)) continue;
      if (loose.any((e) => e.$1.id == p.id)) continue;
      if (p.def.source && p.type != 'idc' && p.type != 'solar') {
        out.add(
          LabIssue(
            _ideal.contains(p.type) ? IssueLevel.error : IssueLevel.warning,
            Tx('${p.id} е даден накъсо с проводник.', '${p.id} is short-circuited by a wire.'),
            [p.id],
          ),
        );
      } else if ((p.type == 'capacitor' || p.type == 'elcap') && (p.p['U0'] ?? 0) != 0) {
        out.add(
          LabIssue(
            IssueLevel.error,
            Tx('${p.id} е зареден. За разряд добавете последователно съпротивление.', '${p.id} is charged. Add series resistance for discharge.'),
            [p.id],
          ),
        );
      } else {
        out.add(
          LabIssue(
            IssueLevel.info,
            Tx(
              '${p.id}: изводите са свързани накъсо (U = 0 V). Токът зависи от елемента.',
              '${p.id}: shorted terminals (U = 0 V). Current depends on the device.',
            ),
            [p.id],
          ),
        );
      }
    }
    // Контур само от идеални източници и амперметри няма единствено решение.
    final root = List.generate(t.nodeCount, (i) => i);
    int find(int a) {
      while (root[a] != a) {
        a = root[a];
      }
      return a;
    }

    for (final p in parts.where((p) => _ideal.contains(p.type))) {
      final a = node(p, 0), b = node(p, 1);
      if (a == b) continue;
      if (find(a) == find(b)) {
        final mates = [
          for (final q in parts)
            if (_ideal.contains(q.type) && q.id != p.id && {find(node(q, 0)), find(node(q, 1))}.contains(find(a))) q.id,
        ];
        out.add(
          LabIssue(
            IssueLevel.error,
            Tx(
              '${p.id} и ${mates.join(', ')} образуват контур без съпротивление. Идеални източници не се свързват паралелно, а амперметър се включва последователно.',
              '${p.id} and ${mates.join(', ')} form a loop without resistance. Ideal sources are not connected in parallel, and an ammeter goes in series.',
            ),
            [p.id, ...mates],
          ),
        );
      } else {
        root[find(a)] = find(b);
      }
    }
    issues = out;
  }

  /// Забележки, които зависят от моментните стойности.
  List<LabIssue> liveIssues() {
    final s = snap, r = _live;
    if (!powered || s == null || r == null) return const [];
    final out = <LabIssue>[];
    var any = false;
    for (var k = 0; k < sch.parts.length; k++) {
      final p = sch.parts[k];
      if (p.type == 'gnd') continue;
      final st = r.sim.state(k, s);
      if (st.i.any((i) => i.abs() > 2e-9)) any = true;
      if (p.def.pins.length == 2 && r.sim.topo.nodeAt[p.pin(0)] == r.sim.topo.nodeAt[p.pin(1)]) {
        final amps = st.cur.abs().toStringAsPrecision(5);
        out.add(
          LabIssue(IssueLevel.info, Tx('${p.id} · ток при късо съединение |I| = $amps A', '${p.id} · short-circuit current |I| = $amps A'), [p.id]),
        );
      }
      if (p.def.source && st.cur.abs() > 100) {
        out.add(
          LabIssue(
            IssueLevel.warning,
            Tx('Късо съединение: през ${p.id} тече много голям ток.', 'Short circuit: a very large current flows through ${p.id}.'),
            [p.id],
          ),
        );
      }
      final m = partMode(st);
      if (m != null && (m.bg.contains('!') || p.type == 'fuse' || p.type == 'breaker')) {
        out.add(LabIssue(IssueLevel.warning, Tx('${p.id}: ${m.bg}', '${p.id}: ${m.en}'), [p.id]));
      }
    }
    if (!any && issues.isEmpty) {
      out.add(
        const LabIssue(
          IssueLevel.info,
          Tx(
            'Не тече ток: веригата е прекъсната (отворен ключ, запушен диод или волтметър, включен последователно).',
            'No current flows: the circuit is open (open switch, blocking diode, or a voltmeter in series).',
          ),
        ),
      );
    }
    return out;
  }

  // ── Захранване и симулация ──

  CircuitRuntime? _live;
  CircuitEngine? _e;
  Snapshot? snap;
  CircuitError? fault;

  /// Схемата заедно с графа на тока; null – ако не е решима или се мести.
  CircuitRuntime? get live => _live;

  void power(bool on) {
    powered = on;
    paused = false;
    recording = false;
    heat.clear();
    if (on) {
      _start(keep: false);
    } else {
      _e = null;
      snap = null;
      fault = null;
      _live = null;
      _resetBuffers();
    }
    notifyListeners();
  }

  void pause(bool v) {
    paused = v;
    notifyListeners();
  }

  void _start({required bool keep}) {
    final oldE = keep ? _e : null;
    fault = null;
    _e = null;
    final bad = issues.where((i) => i.level == IssueLevel.error);
    if (bad.isNotEmpty) {
      _stop(CircuitError(CircuitFault.singular, bad.first.parts));
      return;
    }
    try {
      final rt = CircuitRuntime.live(sch);
      final e = rt.sim.engine();
      if (oldE != null) {
        // Включената схема се редактира „в движение“: кондензатори, бобини и
        // ротори запазват енергията си.
        for (final d in e.devs) {
          for (final o in oldE.devs) {
            if (o.id != d.id || o.model.runtimeType != d.model.runtimeType) continue;
            d.s.setAll(0, o.s);
            for (var i = 0; i < d.model.extra(d); i++) {
              e.ctx.x[d.br + i] = oldE.ctx.x[o.br + i];
            }
          }
        }
        e.ctx.t = oldE.ctx.t;
      }
      e.ctx.first = true;
      _phase = Float64List(rt.flow.branches.length);
      e.step(_h * 1e-3);
      e.ctx.first = true;
      snap = e.snapshot();
      _live = rt;
      _e = e;
      _imax = math.max(1e-12, rt.graph.currents(snap!.pins).fold(0.0, (m, c) => math.max(m, c.abs())));
      _acc = 0;
      _resetBuffers();
    } on CircuitError catch (err) {
      _stop(err);
    }
  }

  void _stop(CircuitError err) {
    fault = err;
    powered = false;
    snap = null;
    _live = null;
    _e = null;
  }

  // ── Мащаб на времето ──

  bool autoScale = true;

  /// Симулирани секунди за една секунда на екрана.
  double timeScale = 1;
  double _maxScale = double.infinity;
  int _sub = 5, _every = 1;
  double get _h => timeScale / 60 / _sub;
  double get time => _e?.ctx.t ?? 0;

  static const scales = [10.0, 1.0, .1, 1e-2, 1e-3, 1e-4, 1e-5, 1e-6, 1e-7];
  bool allowed(double s) => s <= _maxScale;

  void setScale(double? s) {
    autoScale = s == null;
    if (s != null) timeScale = s;
    _timing();
    _resetBuffers();
    _e?.ctx.first = true;
    notifyListeners();
  }

  void _timing() {
    final f = <double>[], rs = <double>[], cs = <double>[], ls = <double>[];
    var slow = 0.0, timerHz = 0.0;
    for (final p in sch.parts) {
      if (p.p.containsKey('f') && p.p['f']! > 0) f.add(p.p['f']!);
      switch (p.type) {
        case 'pic18f452':
          timerHz = math.max(timerHz, 1024 * p.p['f']!);
        case 'stm32f103c8t6' || 'atmega328p' || 'pic16f84a':
          timerHz = math.max(timerHz, 256 * p.p['f']!);
        case 'resistor' || 'rheostat' || 'pot' || 'ntc' || 'ptc' || 'ldr':
          rs.add(p.p['R']!);
        case 'lamp':
          rs.add(p.p['Un']! * p.p['Un']! / p.p['Pn']!);
        case 'capacitor' || 'elcap' || 'supercap' || 'ceramic' || 'varcap':
          cs.add(effectiveC(p.p));
        case 'inductor' || 'ferrite' || 'choke' || 'relay' || 'contactor' || 'emagnet' || 'speaker':
          ls.add(p.p['L']!);
        case 'accumulator':
          slow = p.p['Q']! / 20;
        case 'solenoid':
          slow = .03;
        case 'stepper' || 'servo' || 'bldc':
          slow = .05;
        case 'brushed' || 'motor':
          slow = 1;
      }
    }
    final fmax = f.fold(0.0, math.max);
    _maxScale = fmax > 0 ? 30 / fmax : double.infinity;
    if (autoScale) {
      timeScale = slow > 0 ? slow : 1;
      if (tranHint != null) {
        timeScale = tranHint! / 14;
      } else if (f.isNotEmpty) {
        timeScale = 1 / (4 * f.reduce(math.min));
      } else {
        rs.sort();
        final r = rs.isEmpty ? 100.0 : rs[rs.length ~/ 2];
        final c = cs.fold(0.0, math.max), l = ls.fold(0.0, math.max);
        final tau = [if (c > 0) r * c, if (l > 0) l / r, if (l > 0 && c > 0) 2 * math.pi * math.sqrt(l * c) / 2].fold(0.0, math.max);
        if (tau > 0) timeScale = math.max(.6 * tau, slow);
        // Закръгляне до 1-2-5, за да е удобна времевата база.
        final e = math.pow(10, (math.log(timeScale) / math.ln10).floor()).toDouble();
        timeScale = [1, 2, 5, 10].firstWhere((k) => k * e >= timeScale * .999) * e;
      }
    }
    if (timeScale > _maxScale) timeScale = _maxScale;
    final h0 = _h;
    // Even a single PWM count must span at least one solver step.
    _sub = math.max(5, (math.max(100 * fmax, timerHz) * timeScale / 60).ceil());
    _every = math.max(1, (scopeSeconds * 60 * _sub / 3000).ceil());
    if ((_h - h0).abs() > 1e-9 * h0) {
      _e?.ctx.first = true;
      _resetBuffers();
    }
  }

  // ── Напредване на времето ──

  double _acc = 0, _imax = 1;
  Float64List _phase = Float64List(0);
  double phase(int b) => b < _phase.length ? _phase[b] : 0;
  double get maxCurrent => _imax;

  /// Отношение на постигнатата към желаната скорост (1 – без забавяне).
  double load = 1;

  /// Придвижва симулацията с [dt] секунди екранно време. Бюджетът [budgetMs]
  /// пази плавността: на бавно устройство симулацията тече по-бавно, но
  /// стъпката и точността не се променят.
  void advance(double dt, {double budgetMs = 9}) {
    final e = _e, rt = _live;
    if (!powered || paused || e == null || rt == null) return;
    final h = _h;
    _acc += dt.clamp(0, .1) * timeScale;
    final want = (_acc / h + 1e-6).floor();
    if (want == 0) return;
    final sum = [for (final p in snap!.pins) List<double>.filled(p.length, 0)];
    final sw = Stopwatch()..start();
    var done = 0;
    try {
      for (; done < want; done++) {
        if (done > 0 && sw.elapsedMicroseconds > budgetMs * 1000) break;
        e.step(h);
        final s = snap = e.snapshot();
        for (var i = 0; i < sum.length; i++) {
          for (var k = 0; k < sum[i].length; k++) {
            sum[i][k] += s.pins[i][k];
          }
        }
        _sample(rt, s);
      }
    } on CircuitError catch (err) {
      _stop(err);
      notifyListeners();
      return;
    }
    _acc = done < want ? 0 : _acc - done * h;
    load += (done / want - load) * .1;
    // Среден ток за кадъра → отместване на маркерите, пропорционално на заряда.
    for (final p in sum) {
      for (var k = 0; k < p.length; k++) {
        p[k] /= done;
      }
    }
    final cur = rt.graph.currents(sum), now = rt.graph.currents(snap!.pins);
    _imax = math.max(now.fold(1e-12, (double m, c) => math.max(m, c.abs())), _imax * math.exp(-dt / 2.5));
    final k = 5 / _imax * (done * h / timeScale);
    for (var b = 0; b < _phase.length; b++) {
      _phase[b] += rt.flow.branchCurrent(rt.flow.branches[b], cur) * k;
    }
  }

  // ── Осцилоскоп ──

  static const scopeSeconds = 8;
  final List<LabProbe> probes = [];
  final Map<LabProbe, ListQueue<double>> _scope = {};
  int _tickN = 0;

  double get scopeSpan => scopeSeconds * timeScale;
  int get _cap => scopeSeconds * 60 * _sub ~/ _every;

  void toggleProbe(LabProbe q) {
    if (!probes.remove(q)) {
      if (probes.length >= 4) probes.removeAt(0);
      probes.add(q);
    }
    _scope.removeWhere((k, _) => !probes.contains(k));
    notifyListeners();
  }

  final _meters = <String, Acquisition>{};
  bool _ohms(Part p) => p.type == 'ohmmeter' || p.type == 'multimeter' && p.p['mode'] == 2;
  void _resetBuffers() {
    _scope.clear();
    _meters.clear();
  }

  String? instrument(PartState s) {
    if (_ohms(sch.part(s.id))) return Acquisition.resistance(s);
    return _meters[s.id]?.read(s, _h);
  }

  // ── Записвач на данни ──

  DataLogger? logger;
  List<LabProbe> _logged = const [];
  bool recording = false;

  /// Най-малкият интервал е стъпката на симулацията.
  double get minInterval => _h;

  void startLog(double interval) {
    if (probes.isEmpty || !powered) return;
    _logged = [...probes];
    logger = DataLogger(
      [for (final q in _logged) q.label(sch.part(q.part).def)],
      [for (final q in _logged) q.unit],
      interval: math.max(interval, _h),
    );
    recording = true;
    notifyListeners();
  }

  void stopLog() {
    recording = false;
    notifyListeners();
  }

  void _log(CircuitRuntime rt, Snapshot s) {
    final l = logger;
    if (!recording || l == null) return;
    if (l.full || _logged.any((q) => sch.parts.every((p) => p.id != q.part))) {
      recording = false;
      return;
    }
    l.offer(s.t, () => [for (final q in _logged) q.read(rt.sim.state(rt.sim.indexOf(q.part), s))]);
  }

  /// Най-големият ток през извод на всеки възел в момента (за ширината на
  /// пистите). Празно, ако схемата не е включена.
  Map<int, double> netCurrents() {
    final s = snap, r = _live, out = <int, double>{};
    if (s == null || r == null) return out;
    final t = Topology(sch);
    for (final (i, p) in sch.parts.indexed) {
      for (final (k, g) in p.pinPoints.indexed) {
        final n = t.nodeAt[g]!, a = r.sim.state(i, s).i[k].abs();
        if (a.isFinite) out[n] = math.max(out[n] ?? 0, a);
      }
    }
    return out;
  }

  // ── Топлинен изглед ──

  bool thermal = false;
  static const ambient = 25.0;

  /// Приети топлинни съпротивления корпус–въздух (K/W), когато моделът няма
  /// собствена температура. Стойностите са типични, не паспортни.
  static const rth = {
    'resistor': 150.0, 'rheostat': 40.0, 'pot': 80.0, 'diode': 100.0, 'schottky': 100.0, 'zener': 150.0, 'tvs': 80.0, 'led': 250.0, //
    'npn': 200.0, 'pnp': 200.0, 'npnGP': 200.0, 'nmos': 62.0, 'pmos': 62.0, 'nmosX': 62.0, 'njfet': 250.0, 'eLoad': 1.0,
  };

  /// Усреднена мощност на компонентите за около половин екранна секунда.
  final Map<String, double> heat = {};
  void toggleThermal() {
    thermal = !thermal;
    heat.clear();
    notifyListeners();
  }

  /// Температура в °C или null, ако за компонента няма топлинен модел.
  double? temperature(Part p) {
    final s = snap, r = _live;
    if (s == null || r == null) return null;
    // Собственото топлинно съпротивление на компонента има предимство.
    if (rth[p.type] case final k?) return ambient + (p.p['Rθ'] ?? k) * math.max(0, heat[p.id] ?? 0);
    final st = r.sim.stateOf(p.id, s);
    for (final q in p.def.extras?.call(st) ?? const <Readout>[]) {
      if ((q.sym == 'T' || q.sym == 'T_j') && (q.unit == '°C' || q.unit == 'K')) return q.unit == 'K' ? q.value - 273.15 : q.value;
    }
    return null;
  }

  void _sample(CircuitRuntime rt, Snapshot s) {
    _log(rt, s);
    if (thermal) {
      final a = math.min(1.0, _h / (.5 * timeScale));
      for (final (i, p) in sch.parts.indexed) {
        if (!rth.containsKey(p.type)) continue;
        final w = rt.sim.state(i, s).power;
        heat[p.id] = heat.containsKey(p.id) ? heat[p.id]! + a * (w - heat[p.id]!) : w;
      }
    }
    for (final (i, p) in sch.parts.indexed) {
      if (Acquisition.kinds.contains(p.type) && !_ohms(p)) {
        _meters.putIfAbsent(p.id, Acquisition.new).capture(rt.sim.state(i, s));
      }
    }
    if (++_tickN % _every != 0) return;
    for (final q in probes) {
      final k = rt.sim.indexOf(q.part);
      final l = _scope.putIfAbsent(q, ListQueue.new)..add(q.read(rt.sim.state(k, s)));
      while (l.length > _cap) {
        l.removeFirst();
      }
    }
  }

  /// Стойностите на канала за целия екран; преди включването – нула.
  List<double> trace(LabProbe q) {
    final l = _scope[q];
    final n = _cap;
    if (l == null || l.isEmpty) return const [0, 0];
    return [...List.filled(math.max(0, n - l.length), 0.0), ...l];
  }

  // ── Запис ──

  Map<String, Object> toJson() => {
    'version': 2,
    'sch': sch.toJson(),
    'probes': [for (final p in probes) p.key],
    'auto': autoScale,
    'scale': timeScale,
  };

  void restore(Map<String, dynamic> j) {
    if (!const [null, 1, 2].contains(j['version'])) throw const FormatException('Unknown circuit version');
    open(Schematic.fromJson((j['sch'] as Map).cast<String, dynamic>()));
    for (final k in (j['probes'] as List? ?? const []).whereType<String>()) {
      final q = LabProbe.parse(k);
      if (q != null && sch.parts.any((p) => p.id == q.part && q.pin >= 0 && q.pin < p.def.pins.length)) probes.add(q);
    }
    if (j['auto'] == false && j['scale'] is num) setScale((j['scale'] as num).toDouble());
    notifyListeners();
  }
}
