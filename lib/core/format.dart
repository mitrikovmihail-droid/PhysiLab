import 'dart:math' as math;

import 'tx.dart';

/// Форматиране на числа. Закръгля се само тук – ядрото смята с пълна точност.
const _sup = {
  '-': '⁻', '0': '⁰', '1': '¹', '2': '²', '3': '³', '4': '⁴', //
  '5': '⁵', '6': '⁶', '7': '⁷', '8': '⁸', '9': '⁹',
};

String superscript(int n) => '$n'.split('').map((c) => _sup[c]!).join();

String localDecimal(String s) => Lang.bg ? s.replaceAll('.', ',') : s;

String _trim(String s) {
  if (!s.contains('.')) return s;
  s = s.replaceFirst(RegExp(r'0+$'), '');
  return s.endsWith('.') ? s.substring(0, s.length - 1) : s;
}

/// Мантиса и порядък; порядък 0 означава обикновен десетичен запис.
(String, int) _parts(double v, int sig) {
  if (v == 0) return ('0', 0);
  final a = v.abs();
  var e = (math.log(a) / math.ln10).floor();
  // Корекция при закръгляне нагоре (9,9996 → 10).
  if (double.parse((a / math.pow(10.0, e)).toStringAsFixed(sig - 1)) >= 10) e++;
  if (e >= 6 || e < -3) {
    return (_trim((v / math.pow(10.0, e)).toStringAsFixed(sig - 1)), e);
  }
  final d = math.max(0, sig - 1 - e);
  return (_trim(v.toStringAsFixed(math.min(d, 12))), 0);
}

/// Обикновен текст: 1234,5 или 6,022×10²³.
String fmt(double v, [int sig = 4]) {
  if (v.isNaN) return '—';
  if (v.isInfinite) return v > 0 ? '∞' : '−∞';
  final (m, e) = _parts(v, sig);
  final s = localDecimal(m).replaceFirst('-', '−');
  return e == 0 ? s : '$s×10${superscript(e)}';
}

/// Същото, но като разметка за формулния изобразител.
String fmtTex(double v, [int sig = 4]) {
  if (v.isNaN) return r'\t{—}';
  if (v.isInfinite) return v > 0 ? '∞' : '-∞';
  final (m, e) = _parts(v, sig);
  return e == 0 ? m : '$m·10^{$e}';
}

/// Стойността, която потребителят реално вижда след закръгляне.
double shown(double v, [int sig = 4]) {
  if (v == 0 || !v.isFinite) return v;
  final (m, e) = _parts(v, sig);
  return double.parse(m) * math.pow(10.0, e);
}

/// Точно ли е представена стойността след закръгляне (избор между = и ≈).
bool exactShown(double v, [int sig = 4]) => v == 0 || !v.isFinite || (shown(v, sig) - v).abs() <= v.abs() * 1e-9;

const _prefixable = {
  'A', 'V', 'Ω', 'W', 'F', 'H', 'Hz', 'J', 's', 'Pa', 'N', 'm', 'T', 'C', //
  'Wb',
  'S',
  'eV',
  'bit/s',
  'VA',
  'var',
  'V/m',
  'A/m',
  'Bq',
  'Gy',
  'N·m',
  'W/m²',
};
const _prefix = {
  -15: 'f', -12: 'p', -9: 'n', -6: 'µ', -3: 'm', 0: '', //
  3: 'k', 6: 'M', 9: 'G', 12: 'T',
};

/// Величина с единица и удобен SI представка: 0,0012 A → 1,2 mA.
String fq(double v, String unit, [int sig = 4]) {
  if (!v.isFinite || v == 0 || !_prefixable.contains(unit)) {
    return unit.isEmpty ? fmt(v, sig) : '${fmt(v, sig)} $unit';
  }
  final e = (math.log(shown(v, sig).abs()) / math.ln10 + 1e-12).floor();
  var p = (e / 3).floor() * 3;
  if (unit == 'm' && p >= 6) return '${fmt(v, sig)} m';
  if (unit == 's' && p >= 3) return '${fmt(v, sig)} s';
  // 0,1…1 остава без представка само за единици, при които е обичайно.
  if (!_prefix.containsKey(p)) return '${fmt(v, sig)} $unit';
  if (p == -3 && v.abs() >= 0.1) p = 0;
  return '${fmt(v / math.pow(10.0, p), sig)} ${_prefix[p]}$unit';
}
