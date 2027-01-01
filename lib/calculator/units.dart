import '../core/tx.dart';
import '../core/units.dart';

const _pre = {'f': 1e-15, 'p': 1e-12, 'n': 1e-9, 'µ': 1e-6, 'm': 1e-3, '': 1.0, 'k': 1e3, 'M': 1e6, 'G': 1e9, 'T': 1e12};

const _prefixed = {
  'V': 'nµmkM', 'A': 'pnµmk', 'T': 'nµm', 'Ω': 'µmkMG', 'F': 'fpnµm', 'H': 'nµm', 'S': 'nµm', 'W': 'fpnµmkMG', 'VA': 'mkM', 'var': 'mkM', //
  'Wb': 'µm',
  'N·m': 'µmk',
  'V/m': 'µmkM',
  'A/m': 'mk',
  'W/m²': 'pnµmkMG',
  'bit/s': 'kMGT',
  'Bq': 'kMGT',
  'Gy': 'µm',
  'Sv': 'µm',
  'N/m': 'mk', //
  'Pa·s': 'm', 'mol': 'nµmk', 'J/K': 'mk', 'eV': 'mkMG', 'Bd': 'kMG', 'Hz': 'mkMGT', 'J': 'npµmkMG', 'lm': 'k', 'lx': 'k', 'cd': 'm', //
};

/// Допълнителни мерни единици за съставни величини: символ → множител.
const _extra = <String, Map<String, double>>{
  'm': {'pm': 1e-12, 'fm': 1e-15},
  's': {'ps': 1e-12},
  'kg': {'µg': 1e-9},
  'rad/s': {'min⁻¹': 0.10471975511965977, '°/s': 0.017453292519943295},
  'm/s': {'mm/s': 1e-3, 'km/s': 1e3},
  'm/s²': {'g₀': 9.80665, 'km/(h·s)': 1 / 3.6},
  'N': {'mN': 1e-3, 'MN': 1e6},
  'm³': {'cm³': 1e-6},
  'm²': {'µm²': 1e-12},
  'kg/m³': {'g/cm³': 1e3},
  'm³/s': {'L/s': 1e-3, 'L/min': 1e-3 / 60, 'm³/h': 1 / 3600},
  'Pa': {'hPa': 1e2, 'GPa': 1e9},
  'J': {'Wh': 3600, 'MeV': 1.602176634e-13, 'meV': 1.602176634e-22, 'keV': 1.602176634e-16, 'GeV': 1.602176634e-10},
  'C': {'nC': 1e-9, 'pC': 1e-12, 'A·h': 3600, 'mA·h': 3.6, 'mAh': 3.6},
  'J/(kg·K)': {'kJ/(kg·K)': 1e3},
  'mol/m³': {'mol/L': 1e3, 'mmol/L': 1},
  'kg/mol': {'g/mol': 1e-3},
  'J/mol': {'kJ/mol': 1e3},
  'bit': {'kbit': 1e3, 'Mbit': 1e6},
  'N·s': {'kN·s': 1e3},
  'Ω·m': {'Ω·mm²/m': 1e-6, 'Ω·cm': 1e-2},
  'kg·m²': {'g·cm²': 1e-7, 'kg·cm²': 1e-4},
  '1/m': {'1/cm': 1e2, '1/mm': 1e3},
  '1/s': {'1/ms': 1e3, '1/min': 1 / 60},
  '1/m³': {'1/cm³': 1e6},
  '': {'%': 1e-2},
  'm²/s': {'mm²/s': 1e-6, 'cm²/s': 1e-4},
  'V/m': {'kV/mm': 1e6, 'V/cm': 1e2},
};

/// Мерните единици за величина, чиято стойност в модела е в [base].
/// [difference] изключва единиците с отместване (температурна разлика).
List<Unit> unitsFor(String base, {bool difference = false, bool dimensionless = false}) {
  if (base == '°') {
    // В модела ъглите са в радиани.
    return const [Unit('°', Tx('градус', 'degree'), 0.017453292519943295), Unit('rad', Tx('радиан', 'radian'), 1)];
  }
  final out = <Unit>[];
  void add(Unit u) {
    if (out.every((e) => e.symbol != u.symbol)) out.add(u);
  }

  add(Unit(base, const Tx('единица', 'unit'), 1));
  for (final g in unitGroups) {
    final i = g.units.indexWhere((u) => u.symbol == base);
    if (i < 0 || base == 'e' || base == 'c' || base == 'a') continue;
    final b = g.units[i];
    if (g.id == 'temp') {
      if (!difference) {
        for (final u in g.units) {
          add(Unit(u.symbol, u.name, u.factor / b.factor, (u.offset - b.offset) / b.factor));
        }
      }
      continue;
    }
    for (final u in g.units) {
      add(Unit(u.symbol, u.name, u.factor / b.factor));
    }
  }
  final p = _prefixed[base];
  if (p != null) {
    for (final c in p.split('')) {
      add(Unit('$c$base', const Tx('единица', 'unit'), _pre[c]!));
    }
  }
  if (base.isNotEmpty || dimensionless) {
    for (final e in (_extra[base] ?? const <String, double>{}).entries) {
      add(Unit(e.key, const Tx('единица', 'unit'), e.value));
    }
  }
  final first = out.first;
  return [
    first,
    ...out.skip(1).where((u) => u.offset != 0),
    ...out.skip(1).where((u) => u.offset == 0).toList()..sort((a, b) => a.factor.compareTo(b.factor)),
  ];
}

/// Число от текст: запетая или точка, научен запис, проста дроб.
/// Връща null при всичко двусмислено или непълно.
double? parseNumber(String text) {
  var s = text.replaceAll(RegExp(r'[\s\u00A0\u202F]'), '').replaceAll('−', '-').replaceAll('·', '*').replaceAll('×', '*');
  if (s.isEmpty) return null;
  const digits = '⁰¹²³⁴⁵⁶⁷⁸⁹';
  s = s.replaceAllMapped(RegExp('10([⁻⁰¹²³⁴⁵⁶⁷⁸⁹]+)'), (m) {
    final e = m[1]!.split('').map((c) => c == '⁻' ? '-' : '${digits.indexOf(c)}').join();
    return '10^$e';
  });
  final slash = s.split('/');
  if (slash.length > 2) return null;
  double? one(String s) {
    final m = RegExp(r'^([+-]?)(?:(\d+(?:[.,]\d*)?|[.,]\d+)(?:[eEеЕ]([+-]?\d+)|\*10\^\(?([+-]?\d+)\)?)?|10\^\(?([+-]?\d+)\)?)$').firstMatch(s);
    if (m == null) return null;
    final mant = m[2] == null ? '1' : m[2]!.replaceAll(',', '.');
    final v = double.tryParse('${mant.startsWith('.') ? '0$mant' : mant}e${m[3] ?? m[4] ?? m[5] ?? '0'}');
    return v == null || !v.isFinite ? null : (m[1] == '-' ? -v : v);
  }

  final a = one(slash.first);
  if (a == null) return null;
  if (slash.length == 1) return a;
  final b = one(slash.last);
  return b == null || b == 0 ? null : a / b;
}
