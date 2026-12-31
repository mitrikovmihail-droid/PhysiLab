import 'package:flutter_test/flutter_test.dart';
import 'package:physilab/circuit_solver/devices.dart';
import 'package:physilab/circuit_solver/engine.dart';

/// A pathological part whose two regions always contradict each other. No
/// steady state exists, so any returned number would be invented.
class _Undecided extends TwoTerminal {
  const _Undecided();
  @override
  int get stateSize => 1;
  @override
  void stamp(Ctx c, Dev d) => c.g(d.n[0], d.n[1], d.s[0] == 0 ? 1e-9 : 1);
  @override
  bool region(Ctx c, Dev d) {
    final next = vd(c, d) > .75 ? 1.0 : 0.0;
    if (next == d.s[0]) return false;
    d.s[0] = next;
    return true;
  }

  @override
  double current(Ctx c, Dev d) => vd(c, d) * (d.s[0] == 0 ? 1e-9 : 1);
}

void main() {
  test('a linear circuit without a consistent region is reported, not averaged', () {
    final e = CircuitEngine([
      Dev('S', const VSourceModel(dcWave), {'U': 1})..n = [0, -1],
      Dev('R', const ResistorModel(), {'R': 1})..n = [0, 1],
      Dev('X', const _Undecided(), {})..n = [1, -1],
    ], 3);
    expect(e.solveDc, throwsA(isA<CircuitError>().having((x) => x.fault, 'fault', CircuitFault.noConvergence)));
    expect(() => e.step(1e-3), throwsA(isA<CircuitError>()));
  });
}
