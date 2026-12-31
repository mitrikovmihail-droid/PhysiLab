import 'dart:math' as math;

import 'numerics.dart' show Rng;

/// Кодове за защита от грешки, използвани в демонстрациите.
int _deg(int x) => x.bitLength - 1;
int _mod(int a, int g) {
  while (a.bitLength >= g.bitLength) {
    a ^= g << (_deg(a) - _deg(g));
  }
  return a;
}

int ones(int x) {
  var n = 0;
  for (; x > 0; x &= x - 1) {
    n++;
  }
  return n;
}

/// Код на Голей (23, 12, 7), g = x¹¹+x¹⁰+x⁶+x⁵+x⁴+x²+1.
int golayEncode(int d) => d << 11 | _mod(d << 11, 0xc75);
final Map<int, int> _golay = () {
  final t = {0: 0};
  for (var i = 0; i < 23; i++) {
    t[_mod(1 << i, 0xc75)] = 1 << i;
    for (var j = 0; j < i; j++) {
      t[_mod(1 << i | 1 << j, 0xc75)] = 1 << i | 1 << j;
      for (var k = 0; k < j; k++) {
        t[_mod(1 << i | 1 << j | 1 << k, 0xc75)] = 1 << i | 1 << j | 1 << k;
      }
    }
  }
  return t;
}();
int golayDecode(int w) => w ^ _golay[_mod(w, 0xc75)]!;

/// Редове и колони с нечетен брой единици (последните са проверочните).
(List<int>, List<int>) parity2d(List<List<int>> g) =>
    ([for (final r in g) r.reduce((a, b) => a ^ b)], [for (var c = 0; c < g.first.length; c++) g.fold(0, (a, r) => a ^ r[c])]);

/// Редове на матрицата на Адамар от ред 2^k (0 → +1, 1 → −1).
int walsh(int row, int col) => ones(row & col) & 1;

/// Конволюционен код със скорост 1/2, пораждащи полиноми 7 и 5.
List<int> conv75(List<int> b) {
  var s = 0;
  return [
    for (final x in [...b, 0, 0])
      ...() {
        final r = x << 2 | s;
        s = r >> 1;
        return [ones(r & 7) & 1, ones(r & 5) & 1];
      }(),
  ];
}

/// Декодер на Витерби: битове, състояния по пътя и брой несъвпадения.
({List<int> bits, List<int> states, int metric}) viterbi75(List<int> y) {
  const inf = 1 << 20;
  var m = [0, inf, inf, inf];
  final from = <List<int>>[];
  for (var i = 0; i < y.length; i += 2) {
    final n = List.filled(4, inf), f = List.filled(4, 0);
    for (var s = 0; s < 4; s++) {
      for (var x = 0; x < 2; x++) {
        final r = x << 2 | s, c = m[s] + ((ones(r & 7) & 1) ^ y[i]) + ((ones(r & 5) & 1) ^ y[i + 1]);
        if (c < n[r >> 1]) {
          n[r >> 1] = c;
          f[r >> 1] = s;
        }
      }
    }
    m = n;
    from.add(f);
  }
  final st = [0];
  for (final f in from.reversed) {
    st.insert(0, f[st.first]);
  }
  return (bits: [for (var i = 1; i < st.length - 2; i++) st[i] >> 1], states: st, metric: m[0]);
}

/// Проверочна матрица на Галагер (20, 3, 4) от 1962 г.: 15 проверки по 4 бита.
const gallager = [
  [0, 1, 2, 3], [4, 5, 6, 7], [8, 9, 10, 11], [12, 13, 14, 15], [16, 17, 18, 19], //
  [0, 4, 8, 12], [1, 5, 9, 16], [2, 6, 13, 17], [3, 10, 14, 18], [7, 11, 15, 19],
  [0, 5, 10, 15], [1, 6, 11, 18], [2, 7, 12, 16], [3, 8, 13, 19], [4, 9, 14, 17],
];

/// Обръщане на битове: списък от думи след всяка стъпка.
List<List<int>> bitFlip(List<int> y, {int steps = 10}) {
  final o = [
    [...y],
  ];
  for (var n = 0; n < steps; n++) {
    final w = [...o.last], bad = List.filled(w.length, 0);
    for (final c in gallager) {
      if (c.fold(0, (a, i) => a ^ w[i]) == 1) {
        for (final i in c) {
          bad[i]++;
        }
      }
    }
    final m = bad.reduce(math.max);
    if (m == 0) break;
    for (var i = 0; i < w.length; i++) {
      if (bad[i] == m) w[i] ^= 1;
    }
    o.add(w);
  }
  return o;
}

/// Вероятност за изтриване на синтетичните канали при полярен код с дължина 2ⁿ.
List<double> polarBec(int n, double e) {
  var z = [e];
  for (var i = 0; i < n; i++) {
    z = [
      for (final x in z) ...[2 * x - x * x, x * x],
    ];
  }
  return z;
}

/// Турбо код 1/3: два рекурсивни кода (1, 5/7) с пренареждане и max-log-MAP.
/// Връща брой грешни битове след всяка итерация (първо – без декодиране).
List<int> turboErrors(int n, double ebn0, int iterations, int seed) {
  final g = Rng(seed), u = [for (var i = 0; i < n; i++) g.next() < .5 ? 0 : 1];
  final p = [for (var i = 0; i < n; i++) i];
  for (var i = n - 1; i > 0; i--) {
    final j = (g.next() * (i + 1)).floor().clamp(0, i), t = p[i];
    p[i] = p[j];
    p[j] = t;
  }
  final lc = 4 * ebn0 / 3, sd = math.sqrt(1.5 / ebn0);
  double rx(int b) => lc * (1 - 2 * b + sd * g.gauss());
  final x = [for (final b in u) rx(b)],
      a = [for (final b in _rsc(u)) rx(b)],
      b = [
        for (final v in _rsc([for (final i in p) u[i]])) rx(v),
      ];
  int err(double Function(int i) l) => [for (var i = 0; i < n; i++) (l(i) < 0 ? 1 : 0) ^ u[i]].fold(0, (s, v) => s + v);
  final o = [err((i) => x[i])], xp = [for (final i in p) x[i]];
  var e2 = List.filled(n, 0.0);
  for (var k = 0; k < iterations; k++) {
    final e1 = _maxLog(x, a, e2), q = _maxLog(xp, b, [for (final i in p) e1[i]]);
    e2 = List.filled(n, 0.0);
    for (var i = 0; i < n; i++) {
      e2[p[i]] = q[i];
    }
    o.add(err((i) => x[i] + e1[i] + e2[i]));
  }
  return o;
}

(int, int) _step(int s, int u) {
  final a = u ^ (s >> 1) ^ (s & 1);
  return (a << 1 | s >> 1, a ^ (s & 1));
}

List<int> _rsc(List<int> u) {
  var s = 0;
  return [
    for (final b in u)
      () {
        final (n, p) = _step(s, b);
        s = n;
        return p;
      }(),
  ];
}

/// Външна информация за всеки бит; решетката не се затваря в края.
List<double> _maxLog(List<double> x, List<double> p, List<double> la) {
  final n = x.length;
  double g(int i, int u, int c) => ((1 - 2 * u) * (x[i] + la[i]) + (1 - 2 * c) * p[i]) / 2;
  final a = List.generate(n + 1, (_) => List.filled(4, -1e9)), b = List.generate(n + 1, (i) => List.filled(4, i == n ? 0.0 : -1e9));
  a[0][0] = 0;
  for (var i = 0; i < n; i++) {
    for (var s = 0; s < 4; s++) {
      for (var u = 0; u < 2; u++) {
        final (t, c) = _step(s, u);
        a[i + 1][t] = math.max(a[i + 1][t], a[i][s] + g(i, u, c));
      }
    }
  }
  for (var i = n - 1; i >= 0; i--) {
    for (var s = 0; s < 4; s++) {
      for (var u = 0; u < 2; u++) {
        final (t, c) = _step(s, u);
        b[i][s] = math.max(b[i][s], b[i + 1][t] + g(i, u, c));
      }
    }
  }
  return [
    for (var i = 0; i < n; i++)
      () {
        final m = [-1e9, -1e9];
        for (var s = 0; s < 4; s++) {
          for (var u = 0; u < 2; u++) {
            final (t, c) = _step(s, u);
            m[u] = math.max(m[u], a[i][s] + b[i + 1][t] + (1 - 2 * c) * p[i] / 2);
          }
        }
        return m[0] - m[1];
      }(),
  ];
}

/// Вероятност за повече от [t] грешки от [n] символа.
double tail(int n, int t, double p) {
  if (p <= 0) return 0;
  if (p >= 1) return n > t ? 1 : 0;
  var c = n * math.log(1 - p), s = 0.0;
  for (var i = 0; i <= n; i++) {
    if (i > t) s += math.exp(c);
    c += math.log((n - i) / (i + 1)) + math.log(p / (1 - p));
    if (i + 1 > n) break;
  }
  return math.min(1, s);
}
