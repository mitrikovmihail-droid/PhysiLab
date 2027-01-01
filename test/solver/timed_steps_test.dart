import 'package:flutter_test/flutter_test.dart';
import 'package:physilab/circuit_solver/devices.dart';
import 'package:physilab/circuit_solver/engine.dart';
import 'package:physilab/circuit_solver/timed_steps.dart';
import 'package:physilab/catalog/entry.dart';
import 'package:physilab/catalog/registry.dart';
import 'package:physilab/electronics/circuit_sim.dart';

void main() {
  test('edge alignment and inner substeps retain exactly the requested outer frames', () {
    for (final id in ['pw.boost', 'an.amreceiver']) {
      final demo = Registry.byId(id)!.demos.first as CircuitDemo;
      final sch = demo.build(), setup = demo.tran!(sch);
      expect(setup.alignKnownEdges || setup.substeps > 1, isTrue);
      final run = CircuitSim(sch).transient(setup);
      expect(run, hasLength(setup.steps + 1));
      expect(run.last.t, closeTo(setup.tStop, 1e-12));
    }
  });

  test('known pulse edges are solved on the correct side at exact requested times', () {
    final dev = Dev('U', const VSourceModel(pulseWave), {'U': 5, 'f': 1000, 'D': .3})..n = [0, -1];
    final load = Dev('R', const ResistorModel(), {'R': 1000})..n = [0, -1];
    final engine = CircuitEngine([dev, load], 2)..start(1e-10);
    final schedule = TimedSteps(engine, .002);
    for (final (t, want) in [(0.00029, 5), (0.0003 - 1e-10, 5), (0.0003 + 1e-10, 0), (.0008, 0), (.001 + 1e-10, 5)]) {
      schedule.advanceTo(t);
      expect(engine.ctx.t, closeTo(t, 1e-15));
      expect(engine.snapshot().v[1], closeTo(want, 1e-12));
    }
  });

  test('time integration cannot reuse a differently spaced constant BDF2 history', () {
    final source = Dev('U', const VSourceModel(dcWave), {'U': 1})..n = [0, -1];
    final resistor = Dev('R', const ResistorModel(), {'R': 1000})..n = [0, 1];
    final capacitor = Dev('C', const CapacitorModel(), {'C': 1e-6})..n = [1, -1];
    final engine = CircuitEngine([source, resistor, capacitor], 3)..start(1e-10);
    final schedule = TimedSteps(engine, .001);
    schedule.advanceTo(.0001);
    final before = engine.snapshot().v[2], dt = .00001;
    schedule.advanceTo(.00011);
    // First step after the spacing change must be backward Euler.
    expect(engine.snapshot().v[2], closeTo((before + dt / .001) / (1 + dt / .001), 1e-9));
  });
}
