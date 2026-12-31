import 'dart:math' as math;

import 'numerics.dart' show simpson;

const _k = 2 * math.pi;

/// Диаграма на полувълнов дипол; θ е ъгълът от оста.
double dipole(double th) {
  final s = math.sin(th);
  return s.abs() < 1e-6 ? 0 : math.cos(math.pi / 2 * math.cos(th)) / s;
}

/// Взаимен импеданс на два успоредни полувълнови дипола на разстояние [d] (в λ).
(double, double) mutual(double d) {
  double at(double z, bool re) {
    var r = 0.0;
    for (final q in [z - .25, z + .25]) {
      final x = math.sqrt(d * d + q * q);
      r += re ? math.sin(_k * x) / x : math.cos(_k * x) / x;
    }
    return 30 * r * math.cos(_k * z);
  }

  return (simpson((z) => at(z, true), -.25, .25, 400), simpson((z) => at(z, false), -.25, .25, 400));
}

/// Триелементна антена Яги с диполи λ/2 и добавени реактивни съпротивления.
/// Връща усилване, отношение напред/назад (по мощност), R и X на входа, и диаграмата.
({double gain, double front, double r, double x, double Function(double phi) field}) yagi(double dr, double dd, double xr, double xd) {
  const r0 = 73.1296;
  final a = mutual(dr), b = mutual(dd), c = mutual(dr + dd);
  // Неизвестни са токовете в рефлектора и директора при ток 1 във вибратора.
  (double, double) mul((double, double) p, (double, double) q) => (p.$1 * q.$1 - p.$2 * q.$2, p.$1 * q.$2 + p.$2 * q.$1);
  (double, double) sub((double, double) p, (double, double) q) => (p.$1 - q.$1, p.$2 - q.$2);
  (double, double) div((double, double) p, (double, double) q) {
    final m = q.$1 * q.$1 + q.$2 * q.$2;
    return ((p.$1 * q.$1 + p.$2 * q.$2) / m, (p.$2 * q.$1 - p.$1 * q.$2) / m);
  }

  final det = sub(mul((r0, xr), (r0, xd)), mul(c, c));
  final i1 = div(sub(mul(c, b), mul((r0, xd), a)), det), i3 = div(sub(mul(c, a), mul((r0, xr), b)), det);
  final zr = r0 + mul(a, i1).$1 + mul(b, i3).$1, zi = mul(a, i1).$2 + mul(b, i3).$2;
  double f(double phi) {
    final p = -_k * dr * math.cos(phi), q = _k * dd * math.cos(phi);
    final u = mul(i1, (math.cos(p), math.sin(p))), v = mul(i3, (math.cos(q), math.sin(q)));
    final re = 1 + u.$1 + v.$1, im = u.$2 + v.$2;
    return math.sqrt(re * re + im * im);
  }

  return (gain: 120 / zr * f(0) * f(0), front: math.pow(f(0) / f(math.pi), 2) * 1.0, r: zr, x: zi, field: f);
}

/// Множител на решетка от [n] еднакви източника (нормиран).
double arrayFactor(int n, double psi) {
  final s = math.sin(psi / 2);
  return s.abs() < 1e-9 ? 1 : (math.sin(n * psi / 2) / (n * s)).abs();
}
