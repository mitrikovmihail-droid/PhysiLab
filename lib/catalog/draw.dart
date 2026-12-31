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

/// Времедиаграми една под друга с общ курсор; функциите връщат 0…1.
double timeline(
  Pen s,
  List<(String, Color, double Function(double t))> rows,
  double span, {
  Rect r = const Rect.fromLTWH(96, 86, 284, 170),
  double period = 7,
  String unit = 's',
}) {
  final h = r.height / rows.length, now = (s.t / period % 1) * span;
  for (final (i, (name, c, f)) in rows.indexed) {
    final lo = r.top + h * (i + 1) - 7, a = h - 18;
    s.line(Offset(r.left, lo), Offset(r.right, lo), C.line.withValues(alpha: .6));
    s.text(name, Offset(r.left - 8, lo - a / 2 - 8), align: 1, c: c, size: 11);
    s.poly([for (var x = 0; x <= 560; x++) Offset(r.left + r.width * x / 560, lo - a * f(span * x / 560).clamp(0.0, 1.0))], c, w: 2);
    s.circle(Offset(r.left + r.width * now / span, lo - a * f(now).clamp(0.0, 1.0)), 4, C.yellow, fill: true);
  }
  s.line(Offset(r.left + r.width * now / span, r.top), Offset(r.left + r.width * now / span, r.bottom), C.yellow.withValues(alpha: .5), 1, true);
  s.text('${fmt(now, 3)} $unit', Offset(r.right, r.bottom + 2), align: 1, size: 11, c: C.dim);
  return now;
}

/// Седемсегментна цифра.
void seg7(Pen s, Rect r, int d, Color on, {double w = 6, Color? off}) {
  const m = [0x3F, 0x06, 0x5B, 0x4F, 0x66, 0x6D, 0x7D, 0x07, 0x7F, 0x6F];
  final y = r.center.dy,
      g = [
        (r.topLeft, r.topRight), (r.topRight, Offset(r.right, y)), (Offset(r.right, y), r.bottomRight), (r.bottomLeft, r.bottomRight), //
        (Offset(r.left, y), r.bottomLeft), (r.topLeft, Offset(r.left, y)), (Offset(r.left, y), Offset(r.right, y)),
      ];
  for (final (i, (a, b)) in g.indexed) {
    final u = (b - a) / (b - a).distance * w * .8, lit = m[d % 10] >> i & 1 == 1;
    if (lit || off != null) s.line(a + u, b - u, lit ? on : off!, w);
  }
}

/// Електронна лампа: катод долу, анод горе, решетки като пунктир. [flow] 0…1.
void tube(Pen s, double flow, {List<(String, Color)> grids = const [], Offset o = const Offset(82, 178), bool gas = false}) {
  s.poly([for (var a = 0; a <= 48; a++) o + Offset(48 * cos(a * pi / 24), 74 * sin(a * pi / 24))], C.line, w: 2);
  s.line(o + const Offset(-26, -48), o + const Offset(26, -48), C.steel, 5);
  s.line(o + const Offset(-24, 46), o + const Offset(24, 46), C.orange, 5);
  s.glow(o + const Offset(0, 48), 22, C.orange);
  for (final (i, (n, c)) in grids.indexed) {
    final y = 24 - 20.0 * i;
    for (var x = -26.0; x < 26; x += 9) {
      s.line(o + Offset(x, y), o + Offset(x + 5, y), c, 2.5);
    }
    s.text(n, o + Offset(52, y - 7), c: c, size: 10.5);
  }
  final n = (18 * flow).ceil();
  if (gas && flow > 0) s.glow(o, 44, C.violet);
  for (var i = 0; i < n; i++) {
    final k = (s.t * (.7 + .3 * rnd(i, 2)) + rnd(i, 1)) % 1;
    s.circle(o + Offset(-22 + 44 * rnd(i, 3), 42 - 86 * k), 2.3, C.teal, fill: true);
  }
}

/// Контакт: затворен или отворен.
void contact(Pen s, Offset o, bool closed, {Color c = C.orange, String? label, double k = 1}) {
  s.line(o + Offset(-46 * k, 0), o + Offset(-18 * k, 0), C.steel, 3);
  s.line(o + Offset(18 * k, 0), o + Offset(46 * k, 0), C.steel, 3);
  s.line(o + Offset(-18 * k, 0), o + (closed ? Offset(18 * k, 0) : Offset(14 * k, -20 * k)), c, 4);
  for (final x in [-18.0, 18.0]) {
    s.circle(o + Offset(x * k, 0), 4, C.text, fill: true);
  }
  if (closed) {
    for (var i = 0; i < 4; i++) {
      s.circle(o + Offset((-46 + 92 * ((s.t * .8 + i / 4) % 1)) * k, 0), 2.6, C.yellow, fill: true);
    }
  }
  if (label != null) s.mid(label, o + Offset(0, 20 * k), size: 11, c: closed ? C.green : C.dim);
}
