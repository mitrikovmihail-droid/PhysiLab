import 'package:flutter_test/flutter_test.dart';
import 'package:physilab/catalog/compact.dart';

void main() {
  test('Съставни единици → SI с правилен множител', () {
    const want = {
      'kV/m': ('V/m', 1e3), 'mm/s': ('m/s', 1e-3), 'mol/L': ('mol/m³', 1e3), 'g/mol': ('kg/mol', 1e-3), 'kJ/mol': ('J/mol', 1e3), //
      'g/cm³': ('kg/m³', 1e3), 'cm²': ('m²', 1e-4), 'µm²': ('m²', 1e-12), 'mPa·s': ('Pa·s', 1e-3), 'W/(m·K)': ('W/(m·K)', 1.0), //
      'mm²/s': ('m²/s', 1e-6),
      'kJ/(kg·K)': ('J/(kg·K)', 1e3),
      '1/cm³': ('1/m³', 1e6),
      'nV': ('V', 1e-9),
      '%': ('', .01),
      'T': ('T', 1.0), //
      'cm²/(V·s)': ('m²/(V·s)', 1e-4),
      'eV': ('J', 1.602176634e-19), 'keV': ('J', 1.602176634e-16), 'meV': ('J', 1.602176634e-22),
      'GeV': ('J', 1.602176634e-10),
      'mT': ('T', 1e-3),
      'min': ('s', 60.0),
      'mA/cm²': ('A/m²', 10.0),
      'kg/mol': ('kg/mol', 1.0), //
    };
    for (final MapEntry(:key, :value) in want.entries) {
      final (u, f) = siOf(key);
      expect(u, value.$1, reason: key);
      expect(f / value.$2, closeTo(1, 1e-12), reason: key);
    }
  });
}
