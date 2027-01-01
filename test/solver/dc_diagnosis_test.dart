import 'package:flutter_test/flutter_test.dart';
import 'package:physilab/catalog/entry.dart';
import 'package:physilab/catalog/registry.dart';
import 'package:physilab/circuit_solver/dc_diagnosis.dart';
import 'package:physilab/circuit_solver/devices.dart';
import 'package:physilab/circuit_solver/engine.dart';
import 'package:physilab/circuit_solver/semiconductors.dart';
import 'package:physilab/features/demo/session.dart';

Dev _r(String id, int a, int b, double value) => Dev(id, const ResistorModel(), {'R': value})..n = [a, b];
Dev _c(String id, int a, int b) => Dev(id, const CapacitorModel(), {'C': 1e-6})..n = [a, b];
Dev _d(String id, int a, int b) => Dev(id, const DiodeModel(), {'Is': 2.52e-9, 'n': 1.752, 'Rs': .568})..n = [a, b];
Dev _u(int a) => Dev('U', const VSourceModel(dcWave), {'U': 1})..n = [a, -1];

List<Dev> _mono(String param, double value) {
  double v(String p) => p == param ? value : 1e4;
  return [
    _r('R3', 1, 2, v('R3')),
    _d('D1', 1, -1),
    Dev('DA1', const ComparatorModel(), {'Uoh': 12, 'Uol': -12, 'Uh': 0, 'init': 1})..n = [0, 1, 2],
    _r('R1', 2, 0, v('R1')),
    _r('R2', 0, -1, v('R2')),
    _d('D2', 0, 3),
    _r('R4', 3, -1, v('R4')),
    Dev('C1', const CapacitorModel(), {'C': 1e-7})..n = [1, -1],
    Dev('C2', const CapacitorModel(), {'C': 1e-9})..n = [4, 3],
    Dev('U1', const VSourceModel(pulseWave), {'U': 10, 'f': 200, 'D': .8, 'td': .001})..n = [4, -1],
  ];
}

void main() {
  test('F11: both fixed comparator states must contradict before diagnosis', () {
    for (final (p, value, want) in [
      ('R1', 1e4, false),
      ('R1', 1e6, true),
      ('R1', 990e3, true),
      ('R2', 1.0, true),
      ('R2', 1.01, true),
      ('R3', 1.0, true),
      ('R3', 1.01, true),
      ('R4', 1.0, true),
      ('R4', 1.01, true),
    ]) {
      expect(contradictoryComparatorDc(_mono(p, value), 6, [], 'DA1'), want, reason: '$p $value');
    }
  });

  test('F11: unsupported Gummel–Poon active model values are not solved', () {
    final e = Registry.byId('sm.gummelpoon')!, demo = e.demos.first as CircuitDemo;
    final session = CircuitSession(e, demo);
    addTearDown(session.dispose);
    expect(session.rt.error, isNull);
    session.importParams({'UB.U': 396});
    expect(session.rt.error?.fault, CircuitFault.modelDomain);
    session.importParams({'UB.U': .65, 'UC.U': 0});
    expect(session.rt.error?.fault, CircuitFault.modelDomain);
    session.importParams({'UC.U': 5});
    expect(session.rt.error, isNull);
  });

  test('F11: ideal DC-open capacitor neither loads nor anchors high-impedance node', () {
    final unloaded = CircuitEngine([_u(0), _r('R', 0, 1, 1e12), _c('C', 1, -1)], 3);
    final a = unloaded.solveDc();
    expect(a.nodeLeak, 0);
    expect(a.v[2], closeTo(1, 1e-12));
    expect(a.pins[1][0], closeTo(0, 1e-22));
    expect(a.pins[2][0], 0);
    final divider = CircuitEngine([_u(0), _r('R1', 0, 1, 1e12), _r('R2', 1, -1, 1e12), _c('C', 1, -1)], 3);
    final b = divider.solveDc();
    expect(b.nodeLeak, 0);
    expect(b.v[2], closeTo(.5, 1e-12));
    expect(b.pins[1][0], closeTo(.5e-12, 1e-21));
    expect(b.pins[2][0], closeTo(.5e-12, 1e-21));
    expect(b.pins[3][0], 0);
    final floating = CircuitEngine([_u(0), _r('R', 1, 2, 1e12), _c('C', 1, -1)], 4);
    expect(floating.dcNodeLeak, 1e-12, reason: 'capacitor is not a conductive path to ground');
    expect(floating.solveDc().nodeLeak, 1e-12);
  });

  test('high impedance conductive DC does not see a fictitious 1 TΩ load', () {
    final unloaded = CircuitEngine([_u(0), _r('R', 0, 1, 1e12)], 3);
    final a = unloaded.solveDc();
    expect(a.v[2], closeTo(1, 1e-12));
    expect(a.pins[1][0], closeTo(0, 1e-22));
    expect(a.nodeLeak, 0);
    final divider = CircuitEngine([_u(0), _r('R1', 0, 1, 1e12), _r('R2', 1, -1, 1e12)], 3);
    final s = divider.solveDc();
    expect(s.v[2], closeTo(.5, 1e-12));
    expect(s.pins[1][0], closeTo(.5e-12, 1e-21));
    expect(s.pins[2][0], closeTo(.5e-12, 1e-21));
    expect(s.nodeLeak, 0);
    expect(CircuitEngine([_u(0), _r('R', 0, 1, 1000)], 3).solveDc().nodeLeak, 1e-12);
    expect(CircuitEngine([_u(0), _r('R', 1, 2, 1e12)], 4).dcNodeLeak, 1e-12, reason: 'floating branch remains stabilized');
  });
}
