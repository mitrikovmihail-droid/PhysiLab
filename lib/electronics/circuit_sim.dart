import 'dart:math' as math;
import 'dart:typed_data';

import '../circuit_solver/engine.dart';
import '../circuit_solver/timed_steps.dart';
import 'parts.dart';
import '../digital/coupler.dart';
import 'schematic.dart';
import 'topology.dart';

enum SimMode { dc, ac, transient }

/// Настройки на времевия анализ.
class TranSetup {
  const TranSetup(
    this.tStop, {
    this.steps = 2000,
    this.fromDc = false,
    this.show,
    this.located = false,
    this.alignKnownEdges = false,
    this.substeps = 1,
  });

  /// Симулиран интервал в секунди.
  final double tStop;
  final int steps;

  /// Начало от установен режим вместо от зададените начални условия.
  final bool fromDc;

  /// Продължителност на показването в секунди (мащаб на времето).
  final double? show;
  double get dt => tStop / steps;

  /// Точно намиране на моментите на превключване вътре в стъпката.
  final bool located;

  /// Точни фронтове от зададените източници/ключове и вътрешна мрежа.
  final bool alignKnownEdges;
  final int substeps;
}

/// Компилирана схема: топология + netlist + решения. Един и същ резултат
/// храни показанията, формулите, маркерите, графиките и поведението.
class CircuitSim {
  CircuitSim(this.sch) : topo = Topology(sch) {
    if (sch.parts.where((p) => p.type != 'gnd').isEmpty) {
      throw CircuitError(CircuitFault.empty);
    }
    devs = [
      for (final p in sch.parts)
        Dev(p.id, p.type == 'logicIO' ? Coupler(p.routing) : p.def.model, p.p)..n = [for (final g in p.pinPoints) topo.nodeAt[g]! - 1],
    ];
    ties = [for (final n in topo.floatingIslands()) n - 1];
  }

  final Schematic sch;
  final Topology topo;
  late final List<Dev> devs;
  late final List<int> ties;

  CircuitEngine engine() => CircuitEngine(devs, topo.nodeCount, ties);

  Snapshot dc() => engine().solveDc();

  /// Честота на първия синусоидален източник.
  double get frequency {
    for (final p in sch.parts) {
      if (p.p.containsKey('f')) return p.p['f']!;
    }
    return 0;
  }

  AcSolution ac([double? f]) => solveAc(devs, topo.nodeCount, 2 * math.pi * (f ?? frequency), ties);

  /// Целият преходен процес, изчислен предварително – позволява връщане
  /// назад и повторение без натрупване на грешки.
  List<Snapshot> transient(TranSetup s, {void Function(Ctx, List<Dev>)? beforeAccept}) => _transient(s, null, beforeAccept);

  /// Независимо сравнение в точно зададени моменти, без интерполация през
  /// фронт. Редовната мрежа остава част от интеграцията, а се пазят само
  /// поисканите проби. Всеки момент трябва да е в [0, tStop] по ред.
  List<Snapshot> transientAt(TranSetup s, List<double> samples) => _transient(s, samples);

  List<Snapshot> _transient(TranSetup s, List<double>? samples, [void Function(Ctx, List<Dev>)? beforeAccept]) {
    final e = engine()..beforeAccept = beforeAccept;
    if (s.fromDc) {
      e.solveDc();
      e.ctx.first = true;
    }
    final out = <Snapshot>[];
    // t = 0+: много малка стъпка дава съгласувани начални токове.
    e.ctx.t = 0;
    e.start(s.dt * 1e-6 / s.substeps);
    e.ctx.first = true;
    if (samples == null && !s.alignKnownEdges && s.substeps == 1) {
      // Оригиналният път за модели без нужда от по-гъста вътрешна мрежа.
      out.add(e.snapshot());
      for (var i = 0; i < s.steps; i++) {
        s.located ? e.stepLocated(s.dt) : e.step(s.dt);
        out.add(e.snapshot());
      }
      return out;
    }
    final schedule = TimedSteps(e, s.tStop, located: s.located, alignKnownEdges: s.alignKnownEdges);
    final count = s.steps * s.substeps;
    final h = s.tStop / count;
    if (samples == null) {
      out.add(e.snapshot());
      for (var i = 1; i <= count; i++) {
        schedule.advanceTo(i * h);
        if (i % s.substeps == 0) out.add(e.snapshot());
      }
    } else {
      var tick = 1, previous = 0.0;
      for (final t in samples) {
        if (!t.isFinite || t < previous || t > s.tStop) throw ArgumentError.value(t, 'samples');
        while (tick <= count && tick * h <= t) {
          schedule.advanceTo(tick++ * h);
        }
        // t=0 означава непосредствено след съгласуване на началните условия.
        if (t > e.ctx.t) schedule.advanceTo(t);
        out.add(e.snapshot());
        previous = t;
      }
    }
    return out;
  }

  PartState state(int k, Snapshot s) {
    final d = devs[k];
    final ex = d.model.extra(d);
    return PartState(
      d.id,
      sch.parts[k].def,
      d.p,
      [for (final n in d.n) s.v[n + 1]],
      s.pins[k],
      s.states.isEmpty ? const [] : s.states[k],
      s.t,
      x: ex > 0 && s.x.isNotEmpty ? Float64List.sublistView(s.x, d.br, d.br + ex) : const [],
      nodeLeak: s.nodeLeak,
    );
  }

  int indexOf(String id) => sch.parts.indexWhere((p) => p.id == id);
  PartState stateOf(String id, Snapshot s) => state(indexOf(id), s);
}
