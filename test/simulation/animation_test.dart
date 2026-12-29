import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:physilab/catalog/entry.dart';
import 'package:physilab/catalog/registry.dart';
import 'package:physilab/circuit_solver/engine.dart' show Snapshot;
import 'package:physilab/electronics/circuit_sim.dart';
import 'package:physilab/electronics/explain.dart';
import 'package:physilab/electronics/schematic.dart';
import 'package:physilab/electronics/sp_layout.dart';
import 'package:physilab/simulation_engine/continuous_flow.dart';
import 'package:physilab/simulation_engine/demo_controller.dart';
import 'package:physilab/simulation_engine/flow_graph.dart';
import 'package:physilab/simulation_engine/flow_timeline.dart';

/// Случайна мрежа и независимо пресметнати токове по правилата за
/// последователно и паралелно свързване.
class RandomNet {
  RandomNet(this.rnd);
  final math.Random rnd;
  int _n = 0;
  final Map<String, double> ohm = {};

  Net make(int depth) {
    final k = depth == 0 ? 0 : rnd.nextInt(3);
    if (k == 0) {
      final id = 'R${++_n}';
      ohm[id] = (rnd.nextInt(99) + 1).toDouble();
      return r(id, ohm[id]!);
    }
    final items = [for (var i = 0; i < 2 + rnd.nextInt(2); i++) make(depth - 1)];
    return k == 1 ? Ser(items) : Par(items);
  }

  static double req(Net n) => switch (n) {
    El e => e.p['R']!,
    Ser s => s.items.fold(0.0, (a, b) => a + req(b)),
    Par p => 1 / p.items.fold(0.0, (a, b) => a + 1 / req(b)),
  };

  static void share(Net n, double i, Map<String, double> out) {
    switch (n) {
      case El e:
        out[e.id] = i;
      case Ser s:
        for (final e in s.items) {
          share(e, i, out);
        }
      case Par p:
        final u = i * req(p);
        for (final e in p.items) {
          share(e, u / req(e), out);
        }
    }
  }
}

({CircuitSim sim, Snapshot snap, FlowGraph g, List<double> cur, FlowTimeline tl}) dcFlow(Schematic s, [String src = 'U']) {
  final sim = CircuitSim(s), snap = sim.dc(), g = FlowGraph(sim), cur = g.currents(snap.pins);
  return (sim: sim, snap: snap, g: g, cur: cur, tl: FlowTimeline.build(g, cur, primary: sim.indexOf(src)));
}

/// Общи свойства, които важат за всяка схема.
void checkFlow(FlowGraph g, List<double> cur, FlowTimeline tl, String why) {
  final th = FlowGraph.threshold(cur);
  // Във всеки жив клон минава точно един маркер; в мъртъв – нито един.
  final used = <int, int>{};
  for (final l in tl.legs) {
    used.update(l.edge.id, (v) => v + 1, ifAbsent: () => 1);
    expect(cur[l.edge.id].abs(), greaterThan(th), reason: '$why: маркер в клон без ток');
    // Посоката на движение е посоката на изчисления ток.
    expect(l.reversed, cur[l.edge.id] < 0, reason: why);
    expect(l.current, closeTo(cur[l.edge.id].abs(), 1e-15), reason: why);
  }
  expect(used.values.every((v) => v == 1), isTrue, reason: why);

  final into = <int, List<FlowLeg>>{}, out = <int, List<FlowLeg>>{};
  for (final l in tl.legs) {
    into.putIfAbsent(l.endV, () => []).add(l);
    out.putIfAbsent(l.startV, () => []).add(l);
  }
  for (final v in {...into.keys, ...out.keys}) {
    final i = into[v] ?? const [], o = out[v] ?? const [];
    // Без скок: маркерите свършват и тръгват от една и съща точка.
    for (final l in i) {
      final p = l.at(l.edge.length);
      expect((p.x - g.vertices[v].x).abs() + (p.y - g.vertices[v].y).abs(), lessThan(1e-9), reason: why);
    }
    for (final l in o) {
      final p = l.at(0);
      expect((p.x - g.vertices[v].x).abs() + (p.y - g.vertices[v].y).abs(), lessThan(1e-9), reason: why);
      // Обединяване: тръгва се едва след последния пристигнал.
      if (i.isNotEmpty) expect(l.t0, closeTo(i.map((e) => e.t1).reduce(math.max), 1e-9), reason: why);
      // При разделяне всички тръгват едновременно.
      expect(l.t0, closeTo(o.first.t0, 1e-9), reason: why);
    }
    if (i.length > 1 || o.length > 1) {
      final p = tl.pulses.singleWhere((p) => p.vertex == v);
      expect(p.split, o.length > 1, reason: why);
      expect(p.merge, i.length > 1, reason: why);
    }
  }
}

void main() {
  test('Анимационното ядро не зависи от схемата: 60 случайни мрежи', () {
    for (var seed = 0; seed < 60; seed++) {
      final rn = RandomNet(math.Random(seed));
      final net = rn.make(3);
      final f = dcFlow(loop(net, p: {'U': 12}));
      final want = <String, double>{};
      RandomNet.share(net, 12 / RandomNet.req(net), want);
      for (final e in want.entries) {
        expect(f.sim.stateOf(e.key, f.snap).cur, closeTo(e.value, e.value * 1e-8), reason: 'мрежа $seed ${e.key}');
      }
      checkFlow(f.g, f.cur, f.tl, 'мрежа $seed');
      expect(f.tl.arrivals.length, f.sim.sch.parts.length - 1, reason: 'мрежа $seed: всеки компонент е достигнат');
    }
  });

  test('Всички постояннотокови схеми от каталога', () {
    var n = 0;
    for (final e in Registry.all) {
      for (final d in e.demos) {
        if (d is! CircuitDemo || d.mode != SimMode.dc) continue;
        final s = d.build();
        final src = s.parts.indexWhere((p) => p.def.source);
        final f = dcFlow(s, src < 0 ? s.parts.first.id : s.parts[src].id);
        checkFlow(f.g, f.cur, f.tl, '${e.id}/${d.title.bg}');
        n++;
      }
    }
    expect(n, greaterThan(60));
  });

  test('Маркерът се движи непрекъснато с постоянна скорост', () {
    final f = dcFlow(
      loop(
        Ser([
          r('R1', 10),
          Par([r('R2', 20), r('R3', 30)]),
        ]),
      ),
    );
    for (final l in f.tl.legs) {
      final v = l.edge.length / (l.t1 - l.t0);
      FP? prev;
      for (var k = 0; k <= 200; k++) {
        final p = l.at(l.edge.length * k / 200);
        if (prev != null) {
          final step = math.sqrt(math.pow(p.x - prev.x, 2) + math.pow(p.y - prev.y, 2));
          expect(step, lessThanOrEqualTo(l.edge.length / 200 + 1e-9));
        }
        prev = p;
      }
      if (l.edge.length > .05) expect(v, closeTo(4, 1e-9));
    }
  });

  test('Различни токове в клоновете дават различни стойности на маркерите', () {
    final f = dcFlow(loop(Par([r('R1', 10), r('R2', 20), r('R3', 40)]), p: {'U': 40}));
    double at(String id) => f.tl.legs.singleWhere((l) => l.edge.part == f.sim.indexOf(id)).current;
    expect([at('R1'), at('R2'), at('R3')].map((e) => e.toStringAsFixed(6)), ['4.000000', '2.000000', '1.000000']);
    expect(f.tl.pulses.where((p) => p.split).fold(0.0, (m, p) => math.max(m, p.current)), closeTo(7, 1e-6));
  });

  test('Цветът на ореола и следата става цвета на компонента след преминаването му', () {
    final f = dcFlow(
      loop(
        Ser([
          r('R1', 10),
          const El('HL', 'lamp', {'Un': 6, 'Pn': 3}),
        ]),
      ),
    );
    final legs = f.tl.legs;
    for (final id in ['R1', 'HL']) {
      final k = f.sim.indexOf(id);
      final l = legs.singleWhere((l) => l.edge.part == k);
      expect(l.colorOut, f.sim.sch.parts[k].def.color);
      // Следващият проводник носи новия цвят.
      final next = legs.where((x) => identical(x.prev, l)).first;
      expect(next.colorIn, l.colorOut);
      // Преходът е плавен, монотонен и завършен до края на компонента.
      var last = 0.0;
      for (var i = 0; i <= 50; i++) {
        final c = colorProgress(l, l.edge.length * i / 50);
        expect(c, greaterThanOrEqualTo(last));
        expect(c - last, lessThan(.1));
        last = c;
      }
      expect(colorProgress(l, 0), 0);
      expect(last, 1);
    }
  });

  test('При отворен ключ няма движение, след затваряне – отново има', () {
    final s = loop(
      Par([
        r('R1', 10),
        Ser([
          const El('SA', 'switch', {'on': 0}),
          r('R2', 10),
        ]),
      ]),
    );
    var f = dcFlow(s);
    expect(f.tl.legs.any((l) => l.edge.part == f.sim.indexOf('R2')), isFalse);
    expect(f.tl.legs.any((l) => l.edge.part == f.sim.indexOf('R1')), isTrue);
    expect(f.tl.pulses, isEmpty, reason: 'неактивен клон не е разделяне');
    s.part('SA').p['on'] = 1;
    f = dcFlow(s);
    expect(f.tl.legs.any((l) => l.edge.part == f.sim.indexOf('R2')), isTrue);
    expect(f.tl.pulses.length, 2);
    // Напълно прекъсната верига – никакви маркери.
    final open = dcFlow(
      loop(
        Ser([
          const El('SA', 'switch', {'on': 0}),
          r('R2', 10),
        ]),
      ),
    );
    expect(open.tl.legs, isEmpty);
    expect(open.tl.total, 0);
  });

  test('Обърнат източник обръща посоката на всички маркери', () {
    final net = Ser([
      r('R1', 10),
      Par([r('R2', 20), r('R3', 30)]),
    ]);
    final a = dcFlow(loop(net, p: {'U': 10})), b = dcFlow(loop(net, p: {'U': -10}));
    final da = {for (final l in a.tl.legs) l.edge.id: l.reversed}, db = {for (final l in b.tl.legs) l.edge.id: l.reversed};
    expect(db.keys.toSet(), da.keys.toSet());
    for (final k in da.keys) {
      expect(db[k], !da[k]!);
    }
  });

  test('Поява на формулите в момента, когато маркерът достига компонента', () {
    final sim = CircuitSim(
      loop(
        Ser([
          r('R1', 10),
          Par([r('R2', 20), r('R3', 30)]),
        ]),
      ),
    );
    final snap = sim.dc(), g = FlowGraph(sim);
    final tl = FlowTimeline.build(g, g.currents(snap.pins), primary: sim.indexOf('U'));
    final ex = DcExplainer(sim, snap, tl).build();
    var last = -1.0;
    for (final (part, step) in ex.during) {
      final t = tl.arrivals[part] ?? tl.arrivals.values.first;
      expect(t, greaterThanOrEqualTo(last - 1e-9), reason: 'стъпките следват движението: ${step.title.bg}');
      last = t;
    }
    expect(ex.during.map((e) => e.$1).toSet(), containsAll([sim.indexOf('R1'), sim.indexOf('R2'), sim.indexOf('R3')]));
  });

  test('Пауза, продължаване, стъпка назад, повторение и смяна на параметър', () {
    final c = DemoController()..setTimeline([0, 2, 4, 6], 8);
    expect(c.visibleSteps, 0);
    c
      ..play()
      ..tick(2.5);
    expect((c.time, c.visibleSteps), (2.5, 2));
    c
      ..pause()
      ..tick(5);
    expect(c.time, 2.5, reason: 'на пауза времето стои');
    c
      ..play()
      ..tick(.5);
    expect(c.time, 3);
    c.previous();
    expect(c.visibleSteps, 1);
    c.next();
    expect(c.visibleSteps, 2);
    c
      ..setSpeed(2)
      ..tick(1);
    expect(c.time, closeTo(4, 1e-5), reason: 'двойна скорост');
    // Нови параметри: същата стъпка, същата част от нея.
    c
      ..seek(5)
      ..setTimeline([0, 1, 2, 3], 4);
    expect(c.visibleSteps, 3);
    expect(c.time, closeTo(2.5, 1e-9));
    c.tick(100);
    expect((c.finished, c.playing, c.time), (true, false, 4.0));
    c.restart();
    expect((c.time, c.playing), (0.0, true));
    c
      ..reset()
      ..tick(3);
    expect((c.time, c.visibleSteps), (0.0, 0));
    c.dispose();
  });

  test('Непрекъснат поток: преместването е пропорционално на заряда, границата между ребрата е гладка', () {
    final sim = CircuitSim(
      loop(
        Ser([
          r('R1', 10),
          Par([r('R2', 20), r('R3', 40)]),
        ]),
      ),
    );
    final g = FlowGraph(sim), snap = sim.dc(), cur = g.currents(snap.pins);
    final flow = ContinuousFlow(g);
    // Всяко ребро принадлежи на точно един клон.
    expect(flow.branches.expand((b) => b.items).map((e) => e.edge.id).toSet().length, g.edges.length);
    expect(flow.branches.expand((b) => b.items).length, g.edges.length);
    for (final b in flow.branches) {
      final i = flow.branchCurrent(b, cur);
      for (final it in b.items) {
        expect(cur[it.edge.id] * (it.rev ? -1 : 1), closeTo(i, 1e-7), reason: 'един ток в целия клон');
      }
      // Малко нарастване на фазата мести всеки маркер с точно толкова.
      const gap = 1.3, d = .01;
      final p0 = flow.markers(b, .4, gap).toList(), p1 = flow.markers(b, .4 + d, gap).toList();
      if (p0.length != p1.length) continue;
      for (var k = 0; k < p0.length; k++) {
        expect(p1[k].s - p0[k].s, closeTo(d, 1e-9));
        final a = p0[k].edge.at(p0[k].d), c = p1[k].edge.at(p1[k].d);
        expect(math.sqrt(math.pow(a.x - c.x, 2) + math.pow(a.y - c.y, 2)), lessThan(d * 1.0001));
      }
    }
  });

  test('Геометрията е в координатите на схемата и не зависи от мащаба', () {
    // Мащабирането е трансформация на платното; графът не я познава.
    final s = loop(Ser([r('R1', 10), r('R2', 20)]));
    final a = FlowGraph(CircuitSim(s)), b = FlowGraph(CircuitSim(s));
    for (var i = 0; i < a.edges.length; i++) {
      expect(a.edges[i].at(.7), b.edges[i].at(.7));
    }
    // Проводниците на графа покриват точно изчертаните.
    final drawn = s.wires.fold(0.0, (q, w) {
      var l = 0.0;
      for (var i = 1; i < w.pts.length; i++) {
        l += (w.pts[i].x - w.pts[i - 1].x).abs() + (w.pts[i].y - w.pts[i - 1].y).abs();
      }
      return q + l;
    });
    expect(a.edges.where((e) => e.part < 0).fold(0.0, (q, e) => q + e.length), closeTo(drawn, 1e-9));
  });
}
