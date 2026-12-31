import 'dart:math' as math;

/// Вероятност за заето при [n] линии и трафик [a] (Ерланг B).
double erlangB(double a, int n) {
  var b = 1.0;
  for (var i = 1; i <= n; i++) {
    b = a * b / (i + a * b);
  }
  return b;
}

/// Вероятност за чакане (Ерланг C); 1, ако системата не е устойчива.
double erlangC(double a, int n) {
  if (a >= n) return 1;
  final b = erlangB(a, n);
  return b / (1 - a / n * (1 - b));
}

/// Разширен Ерланг B: дял [r] от отказаните опитват пак. Общ трафик и заето.
(double, double) erlangExtended(double a, int n, double r) {
  var lo = a, hi = a / math.max(1e-12, 1 - r) + 1e-12;
  for (var i = 0; i < 200; i++) {
    final m = (lo + hi) / 2;
    m - r * m * erlangB(m, n) < a ? lo = m : hi = m;
  }
  return (lo, erlangB(lo, n));
}

/// Енгсет: [s] източника с трафик [g] за свободен източник. Заето по време и по повиквания.
(double, double) engset(int s, int n, double g) {
  double e(int m) {
    if (n > m) return 0;
    var t = 1.0, sum = 1.0;
    for (var i = 1; i <= n; i++) {
      t *= g * (m - i + 1) / i;
      sum += t;
    }
    return t / sum;
  }

  return (e(s), e(s - 1));
}
