import 'dsl.dart';

/// Общи малки рисунки за сцените: газ, термометър, лъч, стълбове, нива.

/// Частици, които се отразяват от стените; [v] е скорост в пиксели за секунда.
void gas(Pen s, Rect r, int n, double v, Color c, {int seed = 0, double size = 2.6, bool box = true}) {
  if (box) s.rect(r, C.line, w: 2);
  double fold(double x, double l) {
    final m = x % (2 * l);
    return m < l ? m : 2 * l - m;
  }

  for (var i = 0; i < n; i++) {
    final a = 2 * pi * rnd(i, seed + 1), k = v * (.6 + .8 * rnd(i, seed + 2)) * s.t;
    final w = r.width - 2 * size, h = r.height - 2 * size;
    s.circle(
      Offset(r.left + size + fold(rnd(i, seed + 3) * w + k * cos(a), w), r.top + size + fold(rnd(i, seed + 4) * h + k * sin(a), h)),
      size,
      c,
      fill: true,
    );
  }
}

/// Хоризонтални стълбчета за сравнение на величини от модела.
void bars(Pen s, List<(String, double, Color)> l, {Rect r = const Rect.fromLTWH(110, 40, 220, 80), String Function(double)? f}) {
  final m = l.fold(1e-300, (a, e) => max(a, e.$2.abs())), h = r.height / l.length;
  final neg = l.any((e) => e.$2 < 0), x0 = neg ? r.center.dx : r.left, w = neg ? r.width / 2 : r.width;
  s.line(Offset(x0, r.top - 4), Offset(x0, r.bottom + 4), C.line);
  for (final (i, (name, v, c)) in l.indexed) {
    final y = r.top + h * i, x = x0 + w * v / m;
    s.rect(Rect.fromLTRB(min(x0, x), y + 3, max(x0, x), y + h - 3), c, fill: true, round: 2);
    s.text(name, Offset(r.left - 8, y + h / 2 - 7), align: 1, c: c, size: 11);
    if (f != null) s.text(f(v), Offset(max(x0, x) + 5, y + h / 2 - 7), c: C.dim, size: 10);
  }
}

/// Синусоидален лъч (вълнов пакет) от a до b.
void photon(Pen s, Offset a, Offset b, Color c, {double lambda = 14, double amp = 5, double w = 1.8}) {
  final d = b - a, l = d.distance;
  if (l < 1) return;
  final u = d / l, n = Offset(-u.dy, u.dx);
  s.poly([for (var x = 0.0; x <= l; x += 1.5) a + u * x + n * (amp * sin(2 * pi * (x / lambda - s.t * 1.2)))], c, w: w);
}

/// Енергийни нива; [e] са в произволна обща единица.
void levels(Pen s, Rect r, List<(String, double, Color)> e, {double? lo, double? hi}) {
  final a = lo ?? e.map((v) => v.$2).reduce(min), b = hi ?? e.map((v) => v.$2).reduce(max), d = b == a ? 1 : b - a;
  for (final (n, v, c) in e) {
    final y = r.bottom - r.height * (v - a) / d;
    if (y < r.top - 1 || y > r.bottom + 1) continue;
    s.line(Offset(r.left, y), Offset(r.right, y), c, 2.2);
    s.text(n, Offset(r.right + 6, y - 7), c: c, size: 10.5);
  }
}

/// Синтетично движение „напред и пауза“ в [0, 1] с период [T].
double sweep(double t, double T, [double hold = .8]) => (t % (T + hold) / T).clamp(0.0, 1.0);
