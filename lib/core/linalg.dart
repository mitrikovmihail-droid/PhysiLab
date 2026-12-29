import 'dart:math' as math;
import 'dart:typed_data';

/// Грешка при изродена (сингулярна) система.
class SingularMatrix implements Exception {
  SingularMatrix(this.column);
  final int column;
}

/// Решава A·x = b с Гаусова елиминация и частичен избор на главен елемент.
/// [a] и [b] се презаписват; решението остава в [b].
void solveInPlace(List<Float64List> a, Float64List b, [int? size]) {
  final n = size ?? b.length;
  for (var k = 0; k < n; k++) {
    var p = k;
    var best = a[k][k].abs();
    for (var i = k + 1; i < n; i++) {
      final v = a[i][k].abs();
      if (v > best) {
        best = v;
        p = i;
      }
    }
    if (!(best > 1e-18)) throw SingularMatrix(k);
    if (p != k) {
      final t = a[p];
      a[p] = a[k];
      a[k] = t;
      final u = b[p];
      b[p] = b[k];
      b[k] = u;
    }
    final rk = a[k];
    final inv = 1 / rk[k];
    for (var i = k + 1; i < n; i++) {
      final ri = a[i];
      final f = ri[k] * inv;
      if (f == 0) continue;
      for (var j = k + 1; j < n; j++) {
        ri[j] -= f * rk[j];
      }
      b[i] -= f * b[k];
    }
  }
  for (var i = n - 1; i >= 0; i--) {
    var s = b[i];
    final ri = a[i];
    for (var j = i + 1; j < n; j++) {
      s -= ri[j] * b[j];
    }
    b[i] = s / ri[i];
  }
}

class Complex {
  const Complex(this.re, [this.im = 0]);
  factory Complex.polar(double r, double phi) =>
      Complex(r * math.cos(phi), r * math.sin(phi));
  static const zero = Complex(0);
  static const i = Complex(0, 1);
  final double re, im;

  double get abs => math.sqrt(re * re + im * im);
  double get abs2 => re * re + im * im;
  double get arg => math.atan2(im, re);
  Complex get conj => Complex(re, -im);

  Complex operator +(Complex o) => Complex(re + o.re, im + o.im);
  Complex operator -(Complex o) => Complex(re - o.re, im - o.im);
  Complex operator *(Complex o) =>
      Complex(re * o.re - im * o.im, re * o.im + im * o.re);
  Complex operator /(Complex o) {
    final d = o.abs2;
    return Complex((re * o.re + im * o.im) / d, (im * o.re - re * o.im) / d);
  }

  Complex operator -() => Complex(-re, -im);
  Complex scale(double k) => Complex(re * k, im * k);
  @override
  String toString() => '$re${im < 0 ? '-' : '+'}${im.abs()}j';
}

/// Решава комплексна линейна система; [a] и [b] се презаписват.
List<Complex> solveComplex(List<List<Complex>> a, List<Complex> b) {
  final n = b.length;
  for (var k = 0; k < n; k++) {
    var p = k;
    for (var i = k + 1; i < n; i++) {
      if (a[i][k].abs2 > a[p][k].abs2) p = i;
    }
    if (!(a[p][k].abs2 > 1e-36)) throw SingularMatrix(k);
    if (p != k) {
      final t = a[p];
      a[p] = a[k];
      a[k] = t;
      final u = b[p];
      b[p] = b[k];
      b[k] = u;
    }
    for (var i = k + 1; i < n; i++) {
      if (a[i][k].abs2 == 0) continue;
      final f = a[i][k] / a[k][k];
      for (var j = k; j < n; j++) {
        a[i][j] = a[i][j] - f * a[k][j];
      }
      b[i] = b[i] - f * b[k];
    }
  }
  for (var i = n - 1; i >= 0; i--) {
    var s = b[i];
    for (var j = i + 1; j < n; j++) {
      s = s - a[i][j] * b[j];
    }
    b[i] = s / a[i][i];
  }
  return b;
}
