import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';

import '../core/format.dart';
import '../core/numerics.dart';
import '../core/tx.dart';
import 'palette.dart';

export 'dart:ui' show Offset, Rect, Color, Canvas, Path, Paint;

/// Стойности на параметрите и резултатите на една симулация.
class Vals {
  Vals(this.map);
  final Map<String, double> map;
  final unavailable = <String, Tx>{};
  double operator [](String k) => map[k] ?? (throw ArgumentError('missing "$k"'));
  bool has(String k) => map.containsKey(k);
}

/// Настройки за качеството на изчертаване.
class RenderQuality {
  const RenderQuality({this.level = 2, this.glow = true, this.particles = 1});

  /// 0 – ниско, 1 – средно, 2 – високо, 3 – максимално.
  final int level;
  final bool glow;

  /// Множител за броя декоративни частици.
  final double particles;
}

/// „Перо“ за научните сцени: виртуално платно 400×300 и помощни фигури.
/// Сцените четат стойностите само оттук и не извършват собствени изчисления
/// на резултатите.
class Pen {
  Pen(
    this.canvas,
    this.v,
    this.t, {
    this.y = const [],
    this.labels = true,
    this.q = const RenderQuality(),
    this.yaw = 0.6,
    this.pitch = 0.35,
    this.units = const {},
  });

  static const w = 400.0, h = 300.0;
  static const size = Size(w, h);

  final Canvas canvas;
  final Vals v;

  /// Симулационно време (s), независимо от кадровата честота.
  final double t;

  /// Състояние на диференциалния модел, ако има такъв.
  final List<double> y;
  final bool labels;
  final RenderQuality q;
  final double yaw, pitch;
  final Map<String, String> units;

  double operator [](String k) => v[k];

  static final Paint _p = Paint()..isAntiAlias = true;

  Paint _stroke(Color c, double w) => _p
    ..shader = null
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round
    ..strokeWidth = w
    ..color = c;
  Paint _fill(Color c) => _p
    ..shader = null
    ..style = PaintingStyle.fill
    ..color = c;

  // ── Основни фигури ──

  void line(Offset a, Offset b, [Color c = C.line, double w = 1.5, bool dash = false]) {
    if (!_ok(a) || !_ok(b)) return;
    if (!dash) {
      canvas.drawLine(a, b, _stroke(c, w));
      return;
    }
    final d = b - a, n = math.min(d.distance, 1200.0);
    if (n < 1) return;
    final u = d / d.distance;
    for (var s = 0.0; s < n; s += 8) {
      canvas.drawLine(a + u * s, a + u * math.min(s + 4.5, n), _stroke(c, w));
    }
  }

  static bool _ok(Offset o) => o.dx.isFinite && o.dy.isFinite && o.dx.abs() < 1e5 && o.dy.abs() < 1e5;

  void circle(Offset o, double r, Color c, {bool fill = false, double w = 1.5}) {
    if (!_ok(o) || !r.isFinite || r <= 0) return;
    canvas.drawCircle(o, r, fill ? _fill(c) : _stroke(c, w));
  }

  void rect(Rect r, Color c, {bool fill = false, double w = 1.5, double round = 0}) {
    if (!r.isFinite) return;
    canvas.drawRRect(RRect.fromRectAndRadius(r, Radius.circular(round)), fill ? _fill(c) : _stroke(c, w));
  }

  void poly(List<Offset> p, Color c, {double w = 1.8, bool close = false, bool fill = false}) {
    if (p.length < 2) return;
    final path = Path();
    var pen = false;
    for (final o in p) {
      if (!_ok(o)) {
        pen = false;
        continue;
      }
      pen ? path.lineTo(o.dx, o.dy) : path.moveTo(o.dx, o.dy);
      pen = true;
    }
    if (close) path.close();
    canvas.drawPath(path, fill ? _fill(c) : _stroke(c, w));
  }

  void path(Path p, Color c, {double w = 1.8, bool fill = false}) => canvas.drawPath(p, fill ? _fill(c) : _stroke(c, w));

  /// Сияние с радиален градиент – много по-евтино от размиване.
  void glow(Offset o, double r, Color c, [double a = 0.6]) {
    if (!q.glow || !_ok(o) || !r.isFinite || r <= 0.1 || a <= 0) return;
    canvas.drawCircle(
      o,
      r,
      Paint()
        ..shader = RadialGradient(
          colors: [
            c.withValues(alpha: a.clamp(0, 1)),
            c.withValues(alpha: 0),
          ],
        ).createShader(Rect.fromCircle(center: o, radius: r)),
    );
  }

  /// Осветена сфера.
  void ball(Offset o, double r, Color c, [String? label]) {
    if (!_ok(o) || !r.isFinite || r <= 0) return;
    glow(o, r * 1.9, c, .3);
    canvas.drawCircle(
      o,
      r,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-.4, -.45),
          radius: 1.1,
          colors: [Color.lerp(c, const Color(0xFFFFFFFF), .55)!, c, Color.lerp(c, C.bg, .55)!],
          stops: const [0, .45, 1],
        ).createShader(Rect.fromCircle(center: o, radius: r)),
    );
    if (label != null) text(label, o, size: math.min(r * 1.1, 13), align: 0, bold: true);
  }

  void block(Rect r, Color c, [String? label]) {
    if (!r.isFinite) return;
    canvas.drawRRect(
      RRect.fromRectAndRadius(r, const Radius.circular(4)),
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color.lerp(c, const Color(0xFFFFFFFF), .25)!, Color.lerp(c, C.bg, .35)!],
        ).createShader(r),
    );
    rect(r, Color.lerp(c, const Color(0xFFFFFFFF), .4)!, w: 1, round: 4);
    if (label != null) text(label, r.center, align: 0, bold: true);
  }

  /// Гладко цветово поле: стойностите се смятат във възлите на груба мрежа, а
  /// видеопроцесорът интерполира цвета между тях.
  void field(Rect r, Color Function(double x, double y) f, {double step = 9}) {
    final st = q.level >= 2 ? step : step * 1.5;
    final nx = math.max(2, (r.width / st).round()), ny = math.max(2, (r.height / st).round());
    final pos = Float32List((nx + 1) * (ny + 1) * 2), col = Int32List((nx + 1) * (ny + 1)), ix = Uint16List(nx * ny * 6);
    var k = 0, m = 0;
    for (var j = 0; j <= ny; j++) {
      for (var i = 0; i <= nx; i++) {
        final x = r.left + r.width * i / nx, y = r.top + r.height * j / ny;
        pos[2 * k] = x;
        pos[2 * k + 1] = y;
        col[k++] = f(x, y).toARGB32();
        if (i < nx && j < ny) {
          final a = j * (nx + 1) + i, b = a + 1, c = a + nx + 1, d = c + 1;
          for (final v in [a, b, c, b, d, c]) {
            ix[m++] = v;
          }
        }
      }
    }
    canvas.drawVertices(ui.Vertices.raw(ui.VertexMode.triangles, pos, colors: col, indices: ix), BlendMode.dst, Paint());
  }

  // ── Текст ──

  static final _tp = <String, _Label>{};

  /// Последните изписани надписи (само при тестове, за проверка на NaN).
  static final debugTexts = <String>{};

  /// [align]: −1 – ляво подравняване, 0 – центрирано, 1 – дясно; o е по
  /// средата на реда. [aux] текстът се скрива с допълнителните означения.
  /// Надпис, центриран в точката [o].
  void mid(String s, Offset o, {double size = 11, Color c = C.text, bool bold = false, bool aux = false}) =>
      text(s, o, size: size, c: c, align: 0, bold: bold, aux: aux);

  void text(String s, Offset o, {double size = 11, Color c = C.text, int align = -1, bool bold = false, bool aux = false, double maxW = 390}) {
    if ((aux && !labels) || !_ok(o)) return;
    assert(() {
      if (debugTexts.length > 5000) debugTexts.clear();
      debugTexts.add(s);
      return true;
    }());
    final key = '$s|$size|${c.toARGB32()}|$bold|$maxW|$align';
    var tp = _tp[key];
    if (tp == null) {
      // Един пропуск не трябва да освобождава стотици надписи в същия кадър.
      if (_tp.length >= 400) _tp.remove(_tp.keys.first)!.dispose();
      tp = _tp[key] = _Label(s, size, c, bold, align, maxW);
    }
    // Надписът никога не излиза извън платното.
    final x = (o.dx - tp.width * (align + 1) / 2).clamp(2.0, math.max(2.0, w - tp.width - 2));
    final yy = (o.dy - tp.height / 2).clamp(1.0, math.max(1.0, h - tp.height - 1));
    tp.paint(canvas, Offset(x.toDouble(), yy.toDouble()));
  }

  /// „F = 12,5 N“ за величина от модела.
  String val(String key, [String? sym]) => '${sym ?? pretty(key)} = ${q_(key)}';
  String q_(String key) {
    final u = units[key] ?? '';
    return u == '°' ? '${fmt(deg(v[key]), 3)}°' : fq(v[key], u, 3);
  }

  static bool _inside(Offset o, double m) => o.dx >= m && o.dy >= m && o.dx <= Pen.w - m && o.dy <= h - m;

  /// Означението с истински долен индекс: „F_max“ се изчертава с индекс max.
  static String pretty(String k) => k;

  // ── Вектори и означения ──

  void arrow(Offset a, Offset b, Color c, {String? label, double w = 2.4, bool aux = false}) {
    if (aux && !labels) return;
    // Твърде дълга стрелка се скъсява до ръба, за да се вижда върхът ѝ.
    if (_ok(a) && _ok(b) && _inside(a, 8) && !_inside(b, 5)) {
      final d = b - a;
      var k = 1.0;
      if (d.dx > 0) k = math.min(k, (Pen.w - 5 - a.dx) / d.dx);
      if (d.dx < 0) k = math.min(k, (5 - a.dx) / d.dx);
      if (d.dy > 0) k = math.min(k, (h - 5 - a.dy) / d.dy);
      if (d.dy < 0) k = math.min(k, (5 - a.dy) / d.dy);
      b = a + d * k;
    }
    final d = b - a, n = d.distance;
    if (!_ok(a) || !_ok(b) || n < 1.5) return;
    final u = d / n, s = math.min(9.0, n * .5);
    final p = Offset(-u.dy, u.dx);
    canvas.drawLine(a, b - u * s * .8, _stroke(c, w));
    canvas.drawPath(
      Path()
        ..moveTo(b.dx, b.dy)
        ..lineTo((b - u * s + p * s * .45).dx, (b - u * s + p * s * .45).dy)
        ..lineTo((b - u * s - p * s * .45).dx, (b - u * s - p * s * .45).dy)
        ..close(),
      _fill(c),
    );
    if (label != null) {
      text(label, b + u * 9 + Offset(0, u.dy.abs() < .3 ? -8 : 0), c: c, align: u.dx > .3 ? -1 : (u.dx < -.3 ? 1 : 0), aux: true, bold: true);
    }
  }

  void vec(Offset a, double dx, double dy, Color c, {String? label, double w = 2.4}) => arrow(a, a + Offset(dx, dy), c, label: label, w: w);

  /// Размерна линия с надпис.
  void dim(Offset a, Offset b, String label, {Color c = C.dim}) {
    if (!labels) return;
    arrow(a, b, c, w: 1);
    arrow(b, a, c, w: 1);
    final d = b - a;
    if (d.distance < 1) return;
    final n = Offset(-d.dy, d.dx) / d.distance;
    text(label, (a + b) / 2 + n * (n.dy > 0 ? -9 : 9), c: c, align: 0);
  }

  /// Дъга за ъгъл; ъглите са в математическа посока (обратно на часовника).
  void angle(Offset o, double r, double a0, double a1, String label, [Color c = C.yellow]) {
    if (!labels) return;
    canvas.drawArc(Rect.fromCircle(center: o, radius: r), -a0, -(a1 - a0), false, _stroke(c, 1.4));
    final m = (a0 + a1) / 2;
    text(label, o + Offset(math.cos(m), -math.sin(m)) * (r + 11), c: c, align: 0);
  }

  void spring(Offset a, Offset b, [Color c = C.dim, int coils = 10, double r = 7]) {
    final d = b - a, n = d.distance;
    if (n < 2) return;
    final u = d / n, p = Offset(-u.dy, u.dx);
    final pts = <Offset>[a, a + u * n * .08];
    for (var i = 0; i < coils * 2; i++) {
      pts.add(a + u * (n * (.08 + .84 * (i + .5) / (coils * 2))) + p * (i.isEven ? r : -r));
    }
    pts
      ..add(a + u * n * .92)
      ..add(b);
    poly(pts, c, w: 2);
  }

  /// Опорна повърхност с щриховка.
  void ground(double y, [double x0 = 0, double x1 = w]) {
    line(Offset(x0, y), Offset(x1, y), C.steel, 2);
    for (var x = x0; x < x1 - 4; x += 10) {
      line(Offset(x + 6, y + 1), Offset(x, y + 7), C.steel.withValues(alpha: .5), 1);
    }
  }

  void wall(double x, double y0, double y1, [bool left = true]) {
    line(Offset(x, y0), Offset(x, y1), C.steel, 2);
    for (var y = y0; y < y1 - 4; y += 10) {
      line(Offset(x, y), Offset(x + (left ? -6 : 6), y + 6), C.steel.withValues(alpha: .5), 1);
    }
  }

  void grid([double step = 20]) {
    if (q.level == 0) return;
    for (var x = 0.0; x <= w; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x, h), _stroke(C.grid.withValues(alpha: .55), .5));
    }
    for (var y = 0.0; y <= h; y += step) {
      canvas.drawLine(Offset(0, y), Offset(w, y), _stroke(C.grid.withValues(alpha: .55), .5));
    }
  }

  void caption(String s, [Color c = C.dim]) => text(s, const Offset(w / 2, 288), c: c, align: 0, size: 10.5);

  Plot plot(Rect r, double x0, double x1, double y0, double y1, {String x = '', String y = '', bool frame = true}) =>
      Plot(this, r, x0, x1, y0 - _flat(y0, y1), y1 + _flat(y0, y1), x, y, frame);

  /// Разширение за постоянна величина: само грешка от закръгляне не е обхват.
  static double _flat(double a, double b) {
    if (a == b) return 1;
    final m = math.max(a.abs(), b.abs());
    return (b - a).abs() < 1e-9 * m ? .1 * m : 0;
  }

  // ── Проста ортографска 3D проекция ──

  (Offset, double) p3(double x, double y, double z, {Offset o = const Offset(200, 155), double s = 60}) {
    final cy = math.cos(yaw), sy = math.sin(yaw), cp = math.cos(pitch), sp = math.sin(pitch);
    final x1 = x * cy - y * sy, y1 = x * sy + y * cy;
    final z1 = z * cp + y1 * sp, d = y1 * cp - z * sp;
    return (Offset(o.dx + x1 * s, o.dy - z1 * s), d);
  }

  void line3(List<double> a, List<double> b, Color c, {double w = 1.5, Offset o = const Offset(200, 155), double s = 60}) =>
      line(p3(a[0], a[1], a[2], o: o, s: s).$1, p3(b[0], b[1], b[2], o: o, s: s).$1, c, w);

  void arrow3(List<double> a, List<double> b, Color c, {String? label, Offset o = const Offset(200, 155), double s = 60, double w = 2}) => arrow(
    p3(a[0], a[1], a[2], o: o, s: s).$1,
    p3(b[0], b[1], b[2], o: o, s: s).$1,
    c,
    label: label,
    w: w,
  );

  /// Рисува сфери, подредени по дълбочина.
  void balls3(List<(double, double, double, double, Color)> l, {Offset o = const Offset(200, 155), double s = 60}) {
    final m = [for (final b in l) (p3(b.$1, b.$2, b.$3, o: o, s: s), b.$4, b.$5)]..sort((a, b) => b.$1.$2.compareTo(a.$1.$2));
    for (final b in m) {
      ball(b.$1.$1, b.$2, Color.lerp(b.$3, C.bg, ((b.$1.$2 + 1.5) / 7).clamp(0, .5))!);
    }
  }
}

/// Надпис с долни индекси: „v_x“, „U_{R1}“ или Unicode букви като ₓ.
class _Label {
  _Label(String s, double size, Color c, bool bold, int align, double maxW) {
    for (final e in _uni.entries) {
      if (s.contains(e.key)) s = s.replaceAll(e.key, '_${e.value}');
    }
    TextPainter mk(String x, double sz) => TextPainter(
      text: TextSpan(
        text: x,
        style: TextStyle(
          fontFamily: 'Manrope',
          fontFamilyFallback: const ['STIX', 'STIXMath'],
          fontSize: sz,
          fontWeight: bold ? FontWeight.w600 : FontWeight.w400,
          color: c,
        ),
      ),
      textAlign: align == 0 ? TextAlign.center : TextAlign.left,
      textDirection: TextDirection.ltr,
    )..layout(maxWidth: maxW);
    if (!s.contains('_')) {
      runs.add((mk(s, size), Offset.zero));
    } else {
      var x = 0.0, last = 0;
      void add(String t, bool sub) {
        if (t.isEmpty) return;
        final p = mk(t, sub ? size * .74 : size);
        runs.add((p, Offset(x, sub ? size * .52 : 0)));
        x += p.width;
      }

      for (final m in _sub.allMatches(s)) {
        add(s.substring(last, m.start), false);
        add(m[1] ?? m[2]!, true);
        last = m.end;
      }
      add(s.substring(last), false);
    }
    final l = runs.last;
    width = l.$2.dx + l.$1.width;
    height = runs.first.$1.height;
  }
  static final _sub = RegExp(r'_(?:\{([^}]*)\}|([A-Za-zА-Яа-яα-ωΑ-Ω0-9]+))');
  static const _uni = {
    'ₐ': 'a',
    'ₑ': 'e',
    'ₓ': 'x',
    'ₙ': 'n',
    'ₘ': 'm',
    'ₖ': 'k',
    'ᵢ': 'i',
    'ᵣ': 'r',
    'ₛ': 's',
    'ₜ': 't',
    'ₚ': 'p',
    'ₕ': 'h',
    'ₒ': 'o',
    'ₗ': 'l',
    'ᵥ': 'v', //
  };
  final runs = <(TextPainter, Offset)>[];
  double width = 0, height = 0;
  void paint(Canvas c, Offset o) {
    for (final (p, d) in runs) {
      p.paint(c, o + d);
    }
  }

  void dispose() {
    for (final (p, _) in runs) {
      p.dispose();
    }
  }
}

/// Координатна система с оси, криви и точки.
class Plot {
  Plot(this.p, this.r, this.x0, this.x1, this.y0, this.y1, String xl, String yl, bool frame) {
    if (frame) {
      p.rect(r, C.bg2.withValues(alpha: .7), fill: true, round: 3);
      final ax = at(x0, 0).dy.clamp(r.top, r.bottom), ay = at(0, y0).dx.clamp(r.left, r.right);
      p.arrow(Offset(r.left, ax), Offset(r.right + 6, ax), C.line, w: 1.1);
      p.arrow(Offset(ay, r.bottom), Offset(ay, r.top - 6), C.line, w: 1.1);
    }
    if (frame && xl.contains(', ')) _ticks(x0, x1, r.width / 62, true, r.right - 9.0 * xl.length * .62);
    if (frame && yl.contains(', ')) _ticks(y0, y1, r.height / 40, false, r.top + 7);
    p.text(xl, Offset(r.right + 2, r.bottom + 8), size: 9.5, c: C.dim, align: 1);
    p.text(yl, Offset(r.left + 1, r.top - 9), size: 9.5, c: C.dim);
  }
  final Pen p;
  final Rect r;
  final double x0, x1, y0, y1;

  Offset at(double x, double y) => Offset(r.left + (x - x0) / (x1 - x0) * r.width, r.bottom - (y - y0) / (y1 - y0) * r.height);

  /// Деления на оста с „кръгли“ стойности (1, 2 или 5 по степен на 10).
  void _ticks(double a, double b, double n, bool horizontal, double end) {
    final raw = (b - a).abs() / math.max(1.5, n);
    if (!raw.isFinite || raw <= 0) return;
    final e = math.pow(10.0, (math.log(raw) / math.ln10).floorToDouble()).toDouble();
    final step = [1.0, 2.0, 5.0, 10.0].firstWhere((k) => k * e >= raw * .999) * e;
    final lo = math.min(a, b), hi = math.max(a, b);
    final first = (lo / step).ceilToDouble();
    for (var i = 0; i < 100; i++) {
      final v = (first + i) * step;
      if (v > hi + step * 1e-6) break;
      final t = v.abs() < step * 1e-6 ? 0.0 : v;
      if (horizontal) {
        final o = Offset(at(t, 0).dx, r.bottom);
        p.line(o, o - const Offset(0, 3), C.line, .8);
        if (o.dx < end) p.text(fmt(t, 3), o + const Offset(0, 7), size: 8, c: C.dim.withValues(alpha: .8), align: 0);
      } else {
        final o = Offset(r.left, at(0, t).dy);
        p.line(o, o + const Offset(3, 0), C.line, .8);
        if (o.dy > end) p.text(fmt(t, 3), o - const Offset(3, 0), size: 8, c: C.dim.withValues(alpha: .8), align: 1);
      }
    }
  }

  /// Крива, прекъсната там, където излиза извън полето на графиката.
  void _curve(List<(double, double)> l, Color c, double w) {
    bool out(int i) => i < 0 || i >= l.length || !l[i].$2.isFinite || l[i].$2 > math.max(y0, y1) || l[i].$2 < math.min(y0, y1);
    p.poly(
      [
        for (var i = 0; i < l.length; i++)
          if (out(i) && out(i - 1) && out(i + 1)) const Offset(double.nan, 0) else _clip(l[i].$1.clamp(math.min(x0, x1), math.max(x0, x1)), l[i].$2),
      ],
      c,
      w: w,
    );
  }

  Offset _clip(double x, double y) {
    if (!y.isFinite) return const Offset(double.nan, 0);
    final o = at(x, y);
    return Offset(o.dx, o.dy.clamp(r.top - 1, r.bottom + 1));
  }

  void fn(double Function(double x) f, Color c, {double w = 1.8, int n = 160, double? from, double? to}) {
    final a = from ?? x0, b = to ?? x1;
    if (b <= a) return;
    _curve(
      [
        for (var i = 0; i <= n; i++)
          () {
            final x = a + (b - a) * i / n;
            return (x, f(x));
          }(),
      ],
      c,
      w,
    );
  }

  void pts(List<(double, double)> l, Color c, {double w = 1.8, bool fill = false, bool close = false}) =>
      fill || close ? p.poly([for (final e in l) _clip(e.$1.clamp(x0, x1), e.$2)], c, w: w, fill: fill, close: close) : _curve(l, c, w);

  /// Запълнена площ под крива.
  void area(double Function(double x) f, double a, double b, Color c, {double base = 0, int n = 80}) {
    if (b == a) return;
    p.poly(
      [
        _clip(a, base),
        for (var i = 0; i <= n; i++)
          () {
            final x = a + (b - a) * i / n;
            return _clip(x, f(x));
          }(),
        _clip(b, base),
      ],
      c.withValues(alpha: .28),
      fill: true,
      close: true,
    );
  }

  void dot(double x, double y, Color c, {String? label, double size = 4, bool guides = false}) {
    if (!x.isFinite || !y.isFinite) return;
    final o = _clip(x.clamp(math.min(x0, x1), math.max(x0, x1)), y);
    if (guides) {
      p.line(o, Offset(o.dx, r.bottom), c.withValues(alpha: .5), 1, true);
      p.line(o, Offset(r.left, o.dy), c.withValues(alpha: .5), 1, true);
    }
    p.glow(o, size * 3, c);
    p.circle(o, size, c, fill: true);
    if (label != null) p.text(label, o + const Offset(7, -9), c: c, size: 10, aux: true);
  }

  void hline(double y, Color c, [String? label]) {
    p.line(at(x0, y), at(x1, y), c, 1, true);
    if (label != null) p.text(label, at(x1, y) + const Offset(-2, -7), c: c, size: 9.5, align: 1, aux: true);
  }

  void vline(double x, Color c, [String? label]) {
    p.line(at(x, y0), at(x, y1), c, 1, true);
    if (label != null) p.text(label, at(x, y1) + const Offset(3, 6), c: c, size: 9.5, aux: true);
  }
}
