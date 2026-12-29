import 'dart:math' as math;

import 'linalg.dart';

typedef Deriv = List<double> Function(double t, List<double> y);

/// Една стъпка по класическия метод на Рунге–Кута от 4-ти ред.
List<double> rk4(Deriv f, double t, List<double> y, double h) {
  final n = y.length;
  List<double> ax(List<double> k, double c) =>
      List.generate(n, (i) => y[i] + c * k[i], growable: false);
  final k1 = f(t, y);
  final k2 = f(t + h / 2, ax(k1, h / 2));
  final k3 = f(t + h / 2, ax(k2, h / 2));
  final k4 = f(t + h, ax(k3, h));
  return List.generate(
    n,
    (i) => y[i] + h / 6 * (k1[i] + 2 * k2[i] + 2 * k3[i] + k4[i]),
    growable: false,
  );
}

/// Интегрира ОДУ с фиксирана стъпка и позволява превъртане във времето.
/// Стъпката не зависи от кадровата честота, затова резултатът е повторим.
class OdeRunner {
  OdeRunner(this.f, this.y0, this.dt) : _y = y0;
  final Deriv f;
  final List<double> y0;
  final double dt;
  List<double> _y;
  int _n = 0;

  List<double> at(double t) {
    final target = (t / dt).floor();
    if (target < _n) {
      _y = y0;
      _n = 0;
    }
    while (_n < target) {
      _y = rk4(f, _n * dt, _y, dt);
      _n++;
    }
    // Остатъкът под една стъпка се добавя само за показване.
    final rest = t - _n * dt;
    return rest <= 0 ? _y : rk4(f, _n * dt, _y, rest);
  }
}

/// Интеграл по съставната формула на Симпсън.
double simpson(double Function(double) f, double a, double b, [int n = 200]) {
  if (n.isOdd) n++;
  final h = (b - a) / n;
  var s = f(a) + f(b);
  for (var i = 1; i < n; i++) {
    s += f(a + i * h) * (i.isOdd ? 4 : 2);
  }
  return s * h / 3;
}

/// Корен чрез разполовяване; изисква смяна на знака в [a, b].
double bisect(double Function(double) f, double a, double b, [int it = 80]) {
  final fa = f(a);
  for (var i = 0; i < it; i++) {
    final m = (a + b) / 2;
    if ((f(m) > 0) == (fa > 0)) {
      a = m;
    } else {
      b = m;
    }
  }
  return (a + b) / 2;
}

/// Бързо преобразуване на Фурие (Кули–Тюки, радикс 2).
List<Complex> fft(List<Complex> x, {bool inverse = false}) {
  final n = x.length;
  assert(n & (n - 1) == 0);
  if (n == 1) return x;
  final even = fft([for (var i = 0; i < n; i += 2) x[i]], inverse: inverse);
  final odd = fft([for (var i = 1; i < n; i += 2) x[i]], inverse: inverse);
  final out = List.filled(n, Complex.zero);
  final sign = inverse ? 1 : -1;
  for (var k = 0; k < n ~/ 2; k++) {
    final t = Complex.polar(1, sign * 2 * math.pi * k / n) * odd[k];
    out[k] = even[k] + t;
    out[k + n ~/ 2] = even[k] - t;
  }
  return out;
}

/// Едностранен амплитуден спектър на реален сигнал (амплитуда на синусоида).
List<double> amplitudeSpectrum(List<double> x) {
  final n = x.length;
  final s = fft([for (final v in x) Complex(v)]);
  return List.generate(n ~/ 2, (k) => s[k].abs * (k == 0 ? 1 : 2) / n);
}

/// Допълнителна функция на грешката (числено приближение на Press et al.,
/// относителна грешка < 1,2·10⁻⁷).
double erfc(double x) {
  final z = x.abs();
  final t = 1 / (1 + 0.5 * z);
  final r =
      t *
      math.exp(
        -z * z -
            1.26551223 +
            t *
                (1.00002368 +
                    t *
                        (0.37409196 +
                            t *
                                (0.09678418 +
                                    t *
                                        (-0.18628806 +
                                            t *
                                                (0.27886807 +
                                                    t *
                                                        (-1.13520398 +
                                                            t *
                                                                (1.48851587 +
                                                                    t *
                                                                        (-0.82215223 +
                                                                            t * 0.17087277)))))))),
      );
  return x >= 0 ? r : 2 - r;
}

/// Функция на Бесел J₀/J₁/… от цял ред чрез интегралното представяне.
double besselJ(int n, double x) =>
    simpson((t) => math.cos(n * t - x * math.sin(t)), 0, math.pi, 120) /
    math.pi;

/// Детерминиран псевдослучаен генератор за повторими визуализации.
class Rng {
  Rng(int seed) : _s = (seed * 2654435761 + 12345) & 0x7fffffff;
  int _s;
  double next() {
    _s = (_s * 1103515245 + 12345) & 0x7fffffff;
    return (_s >> 8) / (0x7fffffff >> 8);
  }

  double gauss() {
    final u = math.max(next(), 1e-12);
    return math.sqrt(-2 * math.log(u)) * math.cos(2 * math.pi * next());
  }
}

double lerp(double a, double b, double t) => a + (b - a) * t;
double clamp01(double x) => x < 0 ? 0 : (x > 1 ? 1 : x);
double smooth(double a, double b, double x) {
  final t = clamp01((x - a) / (b - a));
  return t * t * (3 - 2 * t);
}

double deg(double rad) => rad * 180 / math.pi;
double rad(double deg) => deg * math.pi / 180;
