import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:physilab/app/app_state.dart';
import 'package:physilab/catalog/kit.dart';
import 'package:physilab/catalog/mixed.dart';
import 'package:physilab/digital/board.dart';
import 'package:physilab/digital/coupler.dart';
import 'package:physilab/circuit_solver/devices.dart';
import 'package:physilab/circuit_solver/engine.dart';
import 'package:physilab/laboratory/lab_model.dart';
import 'package:physilab/storage/store.dart';

import 'node_balance_test.dart' show residual;

void main() {
  final demo = mixed.demos.single as CircuitDemo;
  test('Mixed IO · all ADC bins, loaded DAC, switch, driver and power balance', () {
    for (var i = 0; i < 16; i++) {
      final sch = demo.build();
      sch.part('A').p['U'] = 5 * (i + .5) / 16;
      final sim = CircuitSim(sch), snap = sim.dc();
      final state = sim.stateOf('IO', snap);
      expect(state.s[2], i);
      expect(state.s[5], i ^ 8);
      expect(sim.stateOf('R1', snap).u, closeTo(5 * (i ^ 8) / 16 * 10 / 11, 1e-7));
      expect(sim.stateOf('R2', snap).u, closeTo(i < 8 ? 50 / 11 : 0, 1e-7));
      expect(sim.stateOf('R3', snap).cur.abs(), closeTo(i < 8 ? 5 / 1005 : 5 / (1e10 + 1000), 1e-10));
      expect(residual(sim, snap), lessThan(1e-7));
      expect(state.i.reduce((a, b) => a + b).abs(), lessThan(1e-12));
      expect(state.power, greaterThanOrEqualTo(0));
      expect(sch.parts.fold(0.0, (p, q) => p + sim.stateOf(q.id, snap).power), closeTo(0, 1e-7));
    }
  });
  test('Mixed IO · external clock, hysteresis, sample and hold, power loss', () {
    final b = Board().add('sq.d/0').connect(1, 'D', 'D').connect(1, 'C', 'CLK');
    final d = Dev('io', Coupler(Routing(b, ['A', 'B', 'E', 'B1.Q'])), {'f': 1000})..n = [0, -1, 1, 2, 3, 4, 5, 0, -1];
    Dev source(int i, double v) => Dev('S$i', const VSourceModel(dcWave), {'U': v})..n = [i, -1];
    final u = source(0, 5), a = source(1, 4), clk = source(2, 0), en = source(3, 5);
    final e = CircuitEngine([u, a, clk, en, d], 7);
    e.step(.0001);
    expect(d.s[5], 4);
    clk.p['U'] = 5;
    e.step(.0008);
    expect(d.s[5], 4);
    e.step(.0001);
    expect(d.s[5], 12);
    clk.p['U'] = 2.5;
    a.p['U'] = 0;
    en.p['U'] = 0;
    e.step(.001);
    expect(d.s[3], 1);
    expect(d.s[5], 8);
    clk.p['U'] = 0;
    e.step(.001);
    clk.p['U'] = 5;
    e.step(.001);
    expect(d.s[5], 0);
    u.p['U'] = 2;
    e.step(.001);
    expect(d.s, everyElement(0));
  });
  test('Mixed IO · copy, undo, redo, restart, archive, invalid net', () async {
    final m = LabModel(initial: demo.build());
    addTearDown(m.dispose);
    final old = m.sch.part('IO').routing!;
    m.setRouting('IO', Routing.direct);
    m.undo();
    expect(m.sch.part('IO').routing!.json(), old.json());
    m.redo();
    expect(m.sch.part('IO').routing!.bits, ['A', 'B', 'C', 'D']);
    m.undo();
    final s = AppState(MemoryStore()), dest = AppState(MemoryStore());
    await s.saveCircuit('Mixed', m.toJson());
    final data = await s.exportArchive();
    await dest.importArchive(data);
    final lab = LabModel()..restore(dest.circuits.single['data'] as Map<String, dynamic>);
    addTearDown(lab.dispose);
    expect(lab.sch.part('IO').routing!.json(), old.json());
    lab.power(true);
    expect(lab.fault, isNull);
    expect(lab.live!.sim.stateOf('IO', lab.snap!).s[5], 12);
    final json = jsonDecode(data);
    json['circuits'][0]['data']['sch']['parts'][0]['routing']['bits'][0] = 'missing';
    await expectLater(dest.importArchive(jsonEncode(json)), throwsFormatException);
    expect(dest.circuits, hasLength(1));
  });
}
