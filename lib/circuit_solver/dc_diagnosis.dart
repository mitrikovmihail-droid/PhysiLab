import 'devices.dart';
import 'engine.dart';
import 'semiconductors.dart';

/// Test both possible output levels of the one-comparator teaching monostable.
/// The user-facing diagnosis must be based on two converged fixed-state
/// solutions, not merely on failure of the original nonlinear iteration.
/// Call only for the specified monotone resistor/diode monostable circuit.
bool contradictoryComparatorDc(List<Dev> devices, int nodes, List<int> ties, String id) {
  final comparator = devices.singleWhere((d) => d.id == id);
  if (comparator.model is! ComparatorModel) return false;
  final h = (comparator.p['Uh'] ?? 0) / 2;
  bool contradicts(bool high) {
    final forced = [
      for (final d in devices)
        if (d.id == id)
          Dev(d.id, const VSourceModel(dcWave), {'U': d[high ? 'Uoh' : 'Uol']})..n = [d.n[2], -1]
        else
          Dev(d.id, d.model, {...d.p})..n = [...d.n],
    ];
    try {
      final x = CircuitEngine(forced, nodes, [...ties]).solveDc();
      final v = x.v[comparator.n[0] + 1] - x.v[comparator.n[1] + 1];
      return high ? v < -h - 1e-12 : v > h + 1e-12;
    } on CircuitError {
      return false; // no proof of contradiction if a fixed-state solve fails
    }
  }

  return contradicts(true) && contradicts(false);
}
