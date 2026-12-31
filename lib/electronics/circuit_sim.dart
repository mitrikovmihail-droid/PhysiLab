import 'dart:math' as math;
import 'dart:typed_data';

import '../circuit_solver/engine.dart';
import 'parts.dart';
import '../digital/coupler.dart';
import 'schematic.dart';
import 'topology.dart';

enum SimMode { dc, ac, transient }

/// Настройки на времевия анализ.
class TranSetup {
  const TranSetup(this.tStop, {this.steps = 2000, this.fromDc = false, this.show, this.located = false});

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
  List<Snapshot> transient(TranSetup s) {
    final e = engine();
    if (s.fromDc) {
      e.solveDc();
      e.ctx.first = true;
    }
    final out = <Snapshot>[];
    // t = 0+: много малка стъпка дава съгласувани начални токове.
    e.ctx.t = 0;
    e.start(s.dt * 1e-6);
    e.ctx.first = true;
    out.add(e.snapshot());
    for (var i = 0; i < s.steps; i++) {
      s.located ? e.stepLocated(s.dt) : e.step(s.dt);
      out.add(e.snapshot());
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
    );
  }

  int indexOf(String id) => sch.parts.indexWhere((p) => p.id == id);
  PartState stateOf(String id, Snapshot s) => state(indexOf(id), s);
}
