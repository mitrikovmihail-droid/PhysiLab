import '../digital/coding.dart';
import 'dsl.dart';
import 'telecom.dart' show qf;

double _db(double x) => 10 * log(x) / ln10;

Entry _e(
  String id,
  Level l,
  String bg,
  String en,
  String dbg,
  String den,
  String f,
  String tags,
  List<String> src,
  Tx cond,
  List<Demo> d, {
  Tx? limits,
  Tx? uses,
  Cat cat = Cat.links,
}) => Entry(id, cat, l, Tx(bg, en), Tx(dbg, den), formula: f, tags: tags, src: src, cond: cond, demos: d, limits: limits, uses: uses);

/// Кула с антена.
void _tower(Pen s, Offset o, double h, [Color c = C.steel]) {
  s.line(o, o - Offset(0, h), c, 3);
  s.line(o + Offset(-h * .18, 0), o - Offset(0, h), c, 1.6);
  s.line(o + Offset(h * .18, 0), o - Offset(0, h), c, 1.6);
  s.circle(o - Offset(0, h), 4, C.orange, fill: true);
}

/// Комплексен коефициент на отражение (модул, фаза) за товар R + jX.
(double, double) _gamma(double r, double x, double z0) {
  final nr = r - z0, dr = r + z0, d = dr * dr + x * x;
  final re = (nr * dr + x * x) / d, im = (x * dr - nr * x) / d;
  return (sqrt(re * re + im * im), atan2(im, re));
}

/// Линия с падаща и отразена вълна; [g] модул, [a] фаза на отражението.
void _standing(Pen s, double g, double a, double len, {String load = '', bool parts = true}) {
  const x0 = 60.0, x1 = 330.0, y = 130.0;
  s.line(const Offset(x0, y - 52), const Offset(x1, y - 52), C.orange, 4);
  s.line(const Offset(x0, y + 52), const Offset(x1, y + 52), C.orange, 4);
  s.circle(const Offset(38, y), 20, C.teal, w: 2);
  s.poly(wave(27, 49, y, 7, .29, 0), C.teal, w: 2);
  s.poly(const [Offset(38, y - 20), Offset(38, y - 52), Offset(x0, y - 52)], C.steel, w: 2);
  s.poly(const [Offset(38, y + 20), Offset(38, y + 52), Offset(x0, y + 52)], C.steel, w: 2);
  s.poly(const [Offset(x1, y - 52), Offset(355, y - 52), Offset(355, y - 26)], C.steel, w: 2);
  s.poly(const [Offset(x1, y + 52), Offset(355, y + 52), Offset(355, y + 26)], C.steel, w: 2);
  s.block(const Rect.fromLTWH(342, y - 26, 26, 52), C.violet, load);
  final w = s.t * 3;
  // d – електрическо разстояние до товара.
  double be(double x) => 2 * pi * len * (x1 - x) / (x1 - x0);
  double f(double x) => cos(w + be(x));
  double b(double x) => g * cos(w - be(x) + a);
  double env(double x) => sqrt(1 + g * g + 2 * g * cos(2 * be(x) - a));
  List<Offset> l(double Function(double) q, [double k = 22]) => [
    for (var i = 0; i <= 200; i++) Offset(x0 + (x1 - x0) * i / 200, y - k * q(x0 + (x1 - x0) * i / 200)),
  ];
  s.poly(l(env), C.yellow.withValues(alpha: .7), w: 1.3);
  s.poly(l((x) => -env(x)), C.yellow.withValues(alpha: .7), w: 1.3);
  if (parts) {
    s.poly(l(f), C.teal, w: 1.4);
    if (g > .01) s.poly(l(b), C.red, w: 1.4);
  }
  s.poly(l((x) => f(x) + b(x)), C.text, w: 2.4);
}

final links = <Entry>[
  _e(
    'ln.antenna',
    Level.school,
    'Антена',
    'Antenna',
    'Променливият ток в проводник излъчва електромагнитна вълна. Диполът с дължина половин вълна излъчва най-силно настрани.',
    'An alternating current in a wire radiates an electromagnetic wave. A half-wave dipole radiates most strongly to the sides.',
    r'l = \frac{λ}{2}',
    'дипол диаграма на насоченост усилване dipole radiation pattern gain',
    ['balanis', 'up2:16'],
    const Tx('Тънък дипол в свободно пространство.', 'A thin dipole in free space.'),
    [
      SceneDemo(
        [
          p('f', 'честота', 'frequency', 'MHz', 100, 1, 6000, scale: 1e6, log: true),
          p('P', 'излъчена мощност', 'radiated power', 'W', 10, .01, 1000, log: true),
          p('r', 'разстояние', 'distance', 'km', 1, .1, 100, scale: 1e3, log: true),
        ],
        [
          o('λ', 'дължина на вълната', 'wavelength', 'm', (v) => K.c / v['f']),
          o('l', 'дължина на антената', 'antenna length', 'm', (v) => v['λ'] / 2),
          o('S', 'плътност на мощността', 'power density', 'W/m²', (v) => 1.64 * v['P'] / (4 * pi * sq(v['r']))),
          o('E', 'напрегнатост на полето', 'electric field (peak)', 'V/m', (v) => sqrt(2 * v['S'] * K.mu0 * K.c)),
        ],
        (v) => [
          st('Дължина на вълната', 'Wavelength', r'λ = \frac{c}{f}'),
          st('Полувълнов дипол', 'Half-wave dipole', r'l = \frac{λ}{2}'),
          st(
            'Плътност на мощността встрани',
            'Power density to the side',
            r'S = \frac{1.64 P}{4π r^2}',
            '1,64 (2,15 dBi) е усилването на дипола.',
            '1.64 (2.15 dBi) is the dipole gain.',
          ),
          st('Напрегнатост', 'Field strength', r'E = \sqrt{2 S μ_0 c}'),
        ],
        (s) {
          const o0 = Offset(125, 135);
          double pat(double th) => sin(th).abs() < 1e-6 ? 0 : (cos(pi / 2 * cos(th)) / sin(th)).abs();
          final k = 2 * pi / 46, w = s.t * 3;
          s.field(const Rect.fromLTWH(5, 15, 240, 240), (x, y) {
            final d = Offset(x, y) - o0, r = d.distance;
            if (r < 14) return const Color(0x00000000);
            return signed(1.4 * pat(atan2(d.dx, -d.dy)) * cos(k * r - w) * min(1, 26 / sqrt(r) / 3.2));
          }, step: 6);
          s.line(o0 - const Offset(0, 25), o0 - const Offset(0, 3), C.orange, 5);
          s.line(o0 + const Offset(0, 25), o0 + const Offset(0, 3), C.orange, 5);
          s.arrow(o0 + Offset(12, 20 * sin(w)), o0 + Offset(12, -20 * sin(w)), C.yellow, label: 'I', w: 2);
          const q = Offset(320, 135);
          s.circle(q, 56, C.line);
          s.poly([for (var i = 0; i <= 120; i++) q + Offset(sin(i * pi / 60), -cos(i * pi / 60)) * 56 * sq(pat(i * pi / 60))], C.yellow, w: 2.2);
          s.line(q - const Offset(0, 12), q + const Offset(0, 12), C.orange, 4);
          s.mid('l = ${fq(s['l'], 'm', 3)}', const Offset(320, 220), c: C.orange, bold: true, size: 14);
          s.mid(tr('диаграма на излъчване', 'radiation pattern'), const Offset(320, 62), size: 10, c: C.dim);
        },
      ),
    ],
    uses: const Tx('Радио, телевизия, телефони.', 'Radio, television, phones.'),
  ),
  _e(
    'ln.radio',
    Level.university,
    'Радиовълни и радиовръзка',
    'Radio waves and radio links',
    'С разстоянието мощността се разпределя върху все по-голяма сфера. Затова приетият сигнал е много слаб.',
    'With distance the power spreads over an ever larger sphere, so the received signal is very weak.',
    r'P_r = P_t G_t G_r (\frac{λ}{4π d})^2',
    'Фрис бюджет на връзката затихване Friis link budget path loss dBm',
    ['balanis', 'itu525'],
    const Tx('Свободно пространство и пряка видимост.', 'Free space and line of sight.'),
    [
      SceneDemo(
        [
          p('P_t', 'мощност на предавателя', 'transmit power', 'W', 1, .001, 100, log: true),
          p('G_t', 'усилване на предавателната антена', 'transmit antenna gain', 'dBi', 10, 0, 40),
          p('G_r', 'усилване на приемната антена', 'receive antenna gain', 'dBi', 2, 0, 40),
          p('f', 'честота', 'frequency', 'MHz', 1800, 30, 30000, scale: 1e6, log: true),
          p('d', 'разстояние', 'distance', 'km', 5, .05, 500, scale: 1e3, log: true),
        ],
        [
          o('λ', 'дължина на вълната', 'wavelength', 'm', (v) => K.c / v['f']),
          o('L', 'затихване в пространството', 'free-space loss', 'dB', (v) => 2 * _db(4 * pi * v['d'] / v['λ'])),
          o('p_t', 'мощност на предавателя', 'transmit level', 'dBm', (v) => _db(v['P_t'] * 1e3)),
          o('p_r', 'приета мощност', 'received level', 'dBm', (v) => v['p_t'] + v['G_t'] + v['G_r'] - v['L']),
          o('P_r', 'приета мощност', 'received power', 'W', (v) => 1e-3 * pow(10, v['p_r'] / 10)),
        ],
        (v) => [
          st('Дължина на вълната', 'Wavelength', r'λ = \frac{c}{f}'),
          st('Затихване', 'Free-space loss', r'L = 20 \lg\frac{4π d}{λ}'),
          st('Предавана мощност', 'Transmit level', r'p_t = 10 \lg(1000 P_t)'),
          st('Приета мощност', 'Received level', r'p_r = p_t + G_t + G_r - L'),
          st('Във ватове', 'In watts', r'P_r = 0.001 · 10^{p_r/10}'),
        ],
        (s) {
          _tower(s, const Offset(45, 150), 90);
          _tower(s, const Offset(355, 150), 60);
          s.ground(150, 10, 390);
          for (var i = 0; i < 6; i++) {
            final u = (s.t * .22 + i / 6) % 1, r = 12 + u * 300;
            s.path(
              Path()..addArc(Rect.fromCircle(center: const Offset(45, 60), radius: r), -.5, 1.05),
              C.teal.withValues(alpha: .9 * pow(1 - u, 1.4).toDouble()),
              w: 3 * (1 - u) + .6,
            );
          }
          s.dim(const Offset(45, 172), const Offset(355, 172), fq(s['d'], 'm', 3));
          double y(double q) => 265 - (q + 140) / 200 * 72;
          final l = [('Pₜ', s['p_t']), ('+Gₜ', s['p_t'] + s['G_t']), ('−L', s['p_t'] + s['G_t'] - s['L']), ('+Gᵣ', s['p_r'])];
          final n = (s.t * .8).floor() % 5;
          for (var i = 0; i < 4; i++) {
            final x = 60.0 + i * 78, a = y(l[i].$2.clamp(-140.0, 60.0));
            s.line(Offset(x, a), Offset(x + 60, a), i <= n ? C.yellow : C.dim, 3);
            if (i > 0) s.line(Offset(x - 18, y(l[i - 1].$2.clamp(-140.0, 60.0))), Offset(x, a), C.line, 1.2, true);
            s.mid(
              '${l[i].$1}: ${fmt(l[i].$2, 3)}',
              Offset(x + 30, a + (i == 2 || i == 3 ? 12 : -10)),
              size: 10.5,
              c: i <= n ? C.text : C.dim,
              bold: true,
            );
          }
          s.mid('dBm', const Offset(25, 200), size: 10, c: C.dim);
        },
      ),
    ],
    uses: const Tx('Мобилни мрежи, спътници, Wi-Fi.', 'Mobile networks, satellites, Wi-Fi.'),
  ),
  _e(
    'ln.reflection',
    Level.university,
    'Отражение и пречупване на радиовълни',
    'Reflection and refraction of radio waves',
    'Радиовълните се отразяват от земята и се пречупват в йоносферата. Пряката и отразената вълна се усилват или отслабват взаимно.',
    'Radio waves reflect from the ground and refract in the ionosphere. The direct and reflected waves reinforce or weaken each other.',
    r'\sin α = \frac{f_c}{f}',
    'йоносфера многолъчево разпространение къси вълни ionosphere multipath two-ray',
    ['balanis', 'pozar', 'up3:1'],
    const Tx('Гладка земя с коефициент на отражение −1.', 'Smooth ground with a reflection coefficient of −1.'),
    [
      SceneDemo(
        [
          p('h_1', 'височина на предавателя', 'transmitter height', 'm', 30, 5, 100),
          p('h_2', 'височина на приемника', 'receiver height', 'm', 2, 1, 30),
          p('d', 'разстояние', 'distance', 'm', 400, 50, 5000, log: true),
          p('f', 'честота', 'frequency', 'MHz', 900, 100, 6000, scale: 1e6, log: true),
        ],
        [
          o('λ', 'дължина на вълната', 'wavelength', 'm', (v) => K.c / v['f']),
          o('r_1', 'пряк път', 'direct path', 'm', (v) => sqrt(sq(v['d']) + sq(v['h_1'] - v['h_2']))),
          o('r_2', 'отразен път', 'reflected path', 'm', (v) => sqrt(sq(v['d']) + sq(v['h_1'] + v['h_2']))),
          o('φ', 'фазова разлика', 'phase difference', 'rad', (v) => 2 * pi * (v['r_2'] - v['r_1']) / v['λ']),
          o('F', 'усилване спрямо пряката вълна', 'gain relative to the direct wave', '', (v) => 2 * sin(v['φ'] / 2).abs()),
        ],
        (v) => [
          st('Пряк път', 'Direct path', r'r_1 = \sqrt{d^2 + (h_1 - h_2)^2}'),
          st('Отразен път', 'Reflected path', r'r_2 = \sqrt{d^2 + (h_1 + h_2)^2}'),
          st('Фазова разлика', 'Phase difference', r'φ = \frac{2π (r_2 - r_1)}{λ}', null, null, 1e-4),
          st(
            'Сбор на двете вълни',
            'Sum of both waves',
            r'F = 2 |\sin\frac{φ}{2}|',
            '0 – пълно затихване, 2 – двойно по-силно поле.',
            '0 – complete fading, 2 – double field strength.',
            1e-4,
          ),
        ],
        (s) {
          final h1 = 20 + s['h_1'] * .9,
              h2 = 14 + s['h_2'] * 1.4,
              a = Offset(45, 150 - h1),
              b = Offset(355, 150 - h2),
              xg = 45 + 310 * h1 / (h1 + h2),
              g = Offset(xg, 150);
          s.ground(150, 10, 390);
          s.line(const Offset(45, 150), a, C.steel, 4);
          s.line(const Offset(355, 150), b, C.steel, 4);
          s.line(a, b, C.teal, 1.6);
          s.poly([a, g, b], C.orange, w: 1.6);
          final l1 = (b - a).distance, l2 = (g - a).distance, l3 = (b - g).distance;
          for (var i = 0; i < 9; i++) {
            final u = (s.t * 55 + i * 36) % 324;
            if (u < l1) s.glow(Offset.lerp(a, b, u / l1)!, 7, C.teal);
            if (u < l2 + l3) s.glow(u < l2 ? Offset.lerp(a, g, u / l2)! : Offset.lerp(g, b, (u - l2) / l3)!, 7, C.orange);
          }
          final p0 = s.plot(const Rect.fromLTWH(45, 185, 250, 65), 0, 3, -2.2, 2.2, x: 't');
          final w = s.t * 2;
          p0.fn((x) => cos(2 * pi * x - w), C.teal, w: 1.2);
          p0.fn((x) => -cos(2 * pi * x - w - s['φ']), C.orange, w: 1.2);
          p0.fn((x) => cos(2 * pi * x - w) - cos(2 * pi * x - w - s['φ']), C.yellow, w: 2.4);
          s.mid('F = ${fmt(s['F'], 3)}', const Offset(345, 215), size: 17, c: s['F'] > 1 ? C.green : C.red, bold: true);
        },
        title: const Tx('Пряка и отразена вълна', 'Direct and reflected wave'),
      ),
      SceneDemo(
        [
          p('f', 'честота', 'frequency', 'MHz', 12, 2, 30, scale: 1e6),
          p('N', 'максимална плътност на електроните', 'peak electron density', '10¹¹ m⁻³', 8, .5, 30, scale: 1e11),
          ang('α', 'ъгъл над хоризонта', 'elevation angle', 25, 5, 85),
        ],
        [
          o('f_c', 'критична честота', 'critical frequency', 'Hz', (v) => K.e / (2 * pi) * sqrt(v['N'] / (K.eps0 * K.me))),
          o('f_m', 'най-висока връщаща се честота', 'maximum usable frequency', 'Hz', (v) => v['f_c'] / sin(v['α'])),
        ],
        (v) => [
          st('Критична честота', 'Critical frequency', r'f_c = \frac{e}{2π} \sqrt{\frac{N}{ε_0 m_e}}'),
          st(
            'Най-висока честота',
            'Maximum frequency',
            r'f_m = \frac{f_c}{\sin α}',
            v['f'] < v['f_m'] ? 'Вълната се връща на Земята.' : 'Вълната преминава в космоса.',
            v['f'] < v['f_m'] ? 'The wave returns to Earth.' : 'The wave escapes into space.',
          ),
        ],
        (s) {
          // Параболичен слой: показател n² = 1 − (f_c/f)²·q(2−q); лъчът се интегрира.
          final k = sq(s['f_c'] / s['f']),
              l = memo('iono', [k, s['α']], () {
                final l = <Offset>[];
                var x = 0.0, z = 0.0, vz = sin(s['α']);
                final vx = cos(s['α']);
                double dn(double z) => z < 1 || z > 3 ? 0 : -k * (2 - z);
                for (var i = 0; i < 4000 && z >= 0 && z < 3.4 && x < 12; i++) {
                  l.add(Offset(x, z));
                  vz += dn(z) * .005;
                  x += vx * .005;
                  z += vz * .005;
                }
                return l;
              });
          const sc = 34.0;
          Offset at(Offset q) => Offset(20 + q.dx * sc, 240 - q.dy * 55);
          s.field(const Rect.fromLTWH(0, 53, 400, 132), (x, y) {
            final z = (240 - y) / 55 - 1;
            return C.violet.withValues(alpha: max(0, z * (2 - z)) * .4);
          }, step: 8);
          s.ground(240, 0, 400);
          s.poly([for (final q in l) at(q)], C.yellow, w: 2);
          for (var i = 0; i < 6; i++) {
            final j = ((s.t * .12 + i / 6) % 1 * l.length).floor();
            if (l.isNotEmpty) s.glow(at(l[min(j, l.length - 1).round()]), 8, C.yellow);
          }
          s.mid(tr('йоносфера', 'ionosphere'), const Offset(350, 70), c: C.violet, bold: true);
          s.mid('f_c = ${fq(s['f_c'], 'Hz', 3)}', const Offset(330, 30), c: C.teal, bold: true, size: 13);
          _tower(s, const Offset(20, 240), 22);
        },
        title: const Tx('Връщане от йоносферата', 'Return from the ionosphere'),
      ),
    ],
    limits: const Tx('Кривината на Земята и магнитното поле не се отчитат.', 'Earth curvature and the magnetic field are neglected.'),
    uses: const Tx('Радио на къси вълни, мобилни мрежи.', 'Short-wave radio, mobile networks.'),
  ),
  _e(
    'ln.line',
    Level.university,
    'Предавателна линия',
    'Transmission line',
    'Сигналът се движи по линията с крайна скорост. Всеки малък участък има индуктивност и капацитет.',
    'A signal travels along the line at a finite speed. Every short section has inductance and capacitance.',
    r'v = \frac{1}{\sqrt{L C}}',
    'импулс закъснение отражение TDR delay reflection pulse',
    ['pozar', 'balanis'],
    const Tx('Линия без загуби.', 'A lossless line.'),
    [
      SceneDemo(
        [
          p('L', 'индуктивност на метър', 'inductance per metre', 'nH/m', 250, 100, 800, scale: 1e-9),
          p('C', 'капацитет на метър', 'capacitance per metre', 'pF/m', 100, 20, 200, scale: 1e-12),
          p('l', 'дължина', 'length', 'm', 20, 1, 1000, log: true),
          p('R', 'товар', 'load', 'Ω', 150, 1, 1000, log: true),
        ],
        [
          o('Z_0', 'вълново съпротивление', 'characteristic impedance', 'Ω', (v) => sqrt(v['L'] / v['C'])),
          o('v', 'скорост', 'speed', 'm/s', (v) => 1 / sqrt(v['L'] * v['C'])),
          o('t', 'време за преминаване', 'travel time', 's', (v) => v['l'] / v['v']),
          o('Γ', 'коефициент на отражение', 'reflection coefficient', '', (v) => (v['R'] - v['Z_0']) / (v['R'] + v['Z_0'])),
        ],
        (v) => [
          st('Вълново съпротивление', 'Characteristic impedance', r'Z_0 = \sqrt{\frac{L}{C}}'),
          st('Скорост', 'Speed', r'v = \frac{1}{\sqrt{L C}}'),
          st('Време за преминаване', 'Travel time', r't = \frac{l}{v}'),
          st(
            'Отражение от края',
            'Reflection at the end',
            r'Γ = \frac{R - Z_0}{R + Z_0}',
            'При R = Z₀ няма отражение.',
            'There is no reflection when R = Z₀.',
          ),
        ],
        (s) {
          const x0 = 50.0, x1 = 340.0;
          s.line(const Offset(x0, 180), const Offset(x1, 180), C.orange, 4);
          s.line(const Offset(x0, 215), const Offset(x1, 215), C.orange, 4);
          for (var i = 0; i < 9; i++) {
            final x = x0 + 16 + i * 32;
            s.spring(Offset(x - 11, 180), Offset(x + 11, 180), C.text, 4, 5);
            s.line(Offset(x + 16, 184), Offset(x + 16, 194), C.dim, 1.2);
            s.line(Offset(x + 11, 194), Offset(x + 21, 194), C.blue, 2);
            s.line(Offset(x + 11, 199), Offset(x + 21, 199), C.blue, 2);
            s.line(Offset(x + 16, 199), Offset(x + 16, 212), C.dim, 1.2);
          }
          s.block(const Rect.fromLTWH(352, 180, 22, 35), C.violet, 'R');
          final q = s.t * .45 % 2.3, gm = s['Γ'];
          double pul(double z) => exp(-sq(z / .055));
          double u(double z) => pul(z - q) + gm * pul(2 - z - q);
          s.line(const Offset(x0, 110), const Offset(x1, 110), C.line, 1);
          s.poly([for (var i = 0; i <= 200; i++) Offset(x0 + (x1 - x0) * i / 200, 110 - 38 * u(i / 200))], C.yellow, w: 2.6);
          if (q > 1.02) s.mid('Γ = ${fmt(gm, 3)}', const Offset(200, 45), c: gm < 0 ? C.red : C.orange, bold: true, size: 15);
          s.dim(const Offset(x0, 240), const Offset(x1, 240), '${fq(s['l'], 'm', 3)}  ·  ${fq(s['t'], 's', 3)}');
          s.caption(
            gm.abs() < .02
                ? tr('Съгласуван край – импулсът се поглъща', 'Matched end – the pulse is absorbed')
                : tr('Част от импулса се връща', 'Part of the pulse returns'),
          );
        },
      ),
    ],
    uses: const Tx('Мрежови кабели, печатни платки, антенни кабели.', 'Network cables, printed circuits, antenna cables.'),
  ),
  _e(
    'ln.impedance',
    Level.university,
    'Съгласуване на импеданси',
    'Impedance matching',
    'Най-много мощност стига до товара, когато съпротивлението му е равно на вълновото съпротивление на линията.',
    'Most power reaches the load when its impedance equals the characteristic impedance of the line.',
    r'Z_1 = \sqrt{Z_0 R}',
    'четвъртвълнов трансформатор quarter-wave transformer matching',
    ['pozar'],
    const Tx('Линия без загуби и активен товар.', 'A lossless line and a resistive load.'),
    [
      SceneDemo(
        [
          p('Z_0', 'вълново съпротивление', 'characteristic impedance', 'Ω', 50, 25, 300),
          p('R', 'товар', 'load', 'Ω', 112, 5, 1000, log: true),
          p('f', 'честота', 'frequency', 'MHz', 433, 10, 6000, scale: 1e6, log: true),
          p('k', 'коефициент на скоростта', 'velocity factor', '', .66, .5, 1),
        ],
        [
          o('Γ', 'отражение без съгласуване', 'reflection without matching', '', (v) => ((v['R'] - v['Z_0']) / (v['R'] + v['Z_0'])).abs()),
          o('η', 'предадена мощност', 'delivered power', '', (v) => 1 - sq(v['Γ'])),
          o('Z_1', 'съпротивление на вмъкнатата линия', 'impedance of the inserted line', 'Ω', (v) => sqrt(v['Z_0'] * v['R'])),
          o('l', 'дължина на вмъкнатата линия', 'length of the inserted line', 'm', (v) => v['k'] * K.c / (4 * v['f'])),
        ],
        (v) => [
          st('Отражение', 'Reflection', r'Γ = |\frac{R - Z_0}{R + Z_0}|'),
          st('Предадена част от мощността', 'Delivered fraction of power', r'η = 1 - Γ^2'),
          st('Четвъртвълнов трансформатор', 'Quarter-wave transformer', r'Z_1 = \sqrt{Z_0 R}'),
          st('Дължината му', 'Its length', r'l = \frac{k c}{4 f}', 'Двете отразени вълни се унищожават.', 'The two reflected waves cancel.'),
        ],
        (s) {
          for (final (y, m) in [(75.0, false), (180.0, true)]) {
            s.rect(Rect.fromLTWH(20, y - 14, m ? 230 : 310, 28), C.blue.withValues(alpha: .35), fill: true, round: 4);
            s.mid('Z₀', Offset(m ? 120 : 160, y + 26), c: C.blue, bold: true);
            if (m) {
              s.rect(Rect.fromLTWH(250, y - 21, 80, 42), C.green.withValues(alpha: .35), fill: true, round: 4);
              s.mid('Z₁ = ${fq(s['Z_1'], 'Ω', 3)}', Offset(290, y + 32), c: C.green, bold: true);
              s.mid('λ/4', Offset(290, y - 30), c: C.green, bold: true);
            }
            s.block(Rect.fromLTWH(332, y - 20, 34, 40), C.violet, 'R');
            final gm = m ? 0.0 : s['Γ'];
            for (var i = 0; i < 6; i++) {
              final u = (s.t * .3 + i / 6) % 1;
              s.glow(Offset(20 + 312 * u, y - 5), 9, C.teal, .95);
              if (gm > .01) s.glow(Offset(332 - 312 * u, y + 6), 9 * sqrt(gm), C.red, .9);
            }
          }
          final g = s.plot(const Rect.fromLTWH(60, 228, 280, 34), -1, 1, 0, 1.1, frame: false);
          g.fn((x) => 1 - sq((pow(10, x) - 1) / (pow(10, x) + 1)), C.yellow, w: 2);
          final x = (log(s['R'] / s['Z_0']) / ln10).clamp(-1.0, 1.0);
          g.dot(x, s['η'], C.yellow, label: '${fmt(s['η'] * 100, 3)} %');
          s.caption(tr('Предадена мощност според R/Z₀', 'Delivered power versus R/Z₀'));
        },
      ),
    ],
    uses: const Tx('Антени, усилватели, високочестотни платки.', 'Antennas, amplifiers, high-frequency boards.'),
  ),
  _e(
    'ln.standing',
    Level.university,
    'Стоящи вълни в линия',
    'Standing waves on a line',
    'Отразената вълна се наслагва с падащата. Появяват се места с голямо и малко напрежение.',
    'The reflected wave adds to the incident wave. Points of high and low voltage appear.',
    r'S = \frac{1 + |Γ|}{1 - |Γ|}',
    'КСВ VSWR SWR отражение reflection',
    ['pozar', 'balanis'],
    const Tx('Линия без загуби.', 'A lossless line.'),
    [
      SceneDemo(
        [
          p('R', 'активна част на товара', 'load resistance', 'Ω', 150, 1, 1000, log: true),
          p('X', 'реактивна част', 'load reactance', 'Ω', 0, -300, 300),
          p('Z_0', 'вълново съпротивление', 'characteristic impedance', 'Ω', 50, 25, 300),
          p('n', 'дължина в дължини на вълната', 'length in wavelengths', '', 1.5, .25, 3),
        ],
        [
          o('Γ', 'модул на отражението', 'reflection magnitude', '', (v) => _gamma(v['R'], v['X'], v['Z_0']).$1),
          o('S', 'коефициент на стояща вълна', 'standing wave ratio', '', (v) => (1 + v['Γ']) / (1 - v['Γ'])),
          o('L', 'обратни загуби', 'return loss', 'dB', (v) => v['Γ'] < 1e-9 ? double.infinity : -2 * _db(v['Γ'])),
        ],
        (v) => [
          st('Отражение', 'Reflection', r'Γ = \sqrt{\frac{(R - Z_0)^2 + X^2}{(R + Z_0)^2 + X^2}}'),
          st(
            'Коефициент на стояща вълна',
            'Standing wave ratio',
            r'S = \frac{1 + Γ}{1 - Γ}',
            'S = 1 е идеално съгласуване.',
            'S = 1 is a perfect match.',
          ),
          if (v['Γ'] > 1e-9)
            st('Обратни загуби', 'Return loss', r'L = -20 \lg Γ')
          else
            law('Обратни загуби', 'Return loss', null, 'Няма отразена вълна.', 'There is no reflected wave.'),
        ],
        (s) {
          final (g, a) = _gamma(s['R'], s['X'], s['Z_0']);
          _standing(s, g, a, s['n'], load: 'Z');
          s.mid(tr('падаща', 'incident'), const Offset(100, 40), c: C.teal, bold: true);
          s.mid(tr('отразена', 'reflected'), const Offset(180, 40), c: C.red, bold: true);
          s.mid(tr('сбор', 'sum'), const Offset(250, 40), bold: true);
          s.mid(
            'S = ${s['S'] > 999 ? '∞' : fmt(s['S'], 3)}',
            const Offset(200, 225),
            c: s['S'] < 1.5
                ? C.green
                : s['S'] < 3
                ? C.orange
                : C.red,
            bold: true,
            size: 18,
          );
        },
      ),
    ],
    uses: const Tx('Настройка на антени.', 'Antenna tuning.'),
  ),
  _e(
    'ln.coax',
    Level.university,
    'Коаксиален кабел',
    'Coaxial cable',
    'Вътрешният проводник е обвит с изолация и екран. Полето остава вътре, затова кабелът не излъчва и не приема смущения.',
    'The inner conductor is surrounded by insulation and a shield. The field stays inside, so the cable neither radiates nor picks up interference.',
    r'Z_0 = \frac{60}{\sqrt{ε_r}} \ln\frac{D}{d}',
    'екран RG-58 антенен кабел shield attenuation',
    ['pozar', 'up2:14'],
    const Tx('Линия без загуби; ε_r не зависи от честотата.', 'Lossless line; ε_r does not depend on frequency.'),
    [
      SceneDemo(
        [
          p('d', 'диаметър на вътрешния проводник', 'inner conductor diameter', 'mm', .9, .2, 5, scale: 1e-3),
          p('D', 'вътрешен диаметър на екрана', 'inner diameter of the shield', 'mm', 2.95, 1, 25, scale: 1e-3),
          p('ε_r', 'диелектрична проницаемост', 'relative permittivity', '', 2.25, 1, 4),
        ],
        [
          o('g', 'по-голямото от D и 1,05·d', 'larger of D and 1.05·d', 'm', (v) => max(v['D'], 1.05 * v['d']), show: false),
          o('C', 'капацитет на метър', 'capacitance per metre', 'F/m', (v) => 2 * pi * K.eps0 * v['ε_r'] / log(v['g'] / v['d'])),
          o('L', 'индуктивност на метър', 'inductance per metre', 'H/m', (v) => K.mu0 / (2 * pi) * log(v['g'] / v['d'])),
          o('Z_0', 'вълново съпротивление', 'characteristic impedance', 'Ω', (v) => sqrt(v['L'] / v['C'])),
          o('v', 'скорост на сигнала', 'signal speed', 'm/s', (v) => K.c / sqrt(v['ε_r'])),
        ],
        (v) => [
          if (v['D'] < 1.05 * v['d'])
            law(
              'Ограничение',
              'Constraint',
              r'D > d',
              'Екранът трябва да е по-голям от проводника. Използва се D = 1,05 d.',
              'The shield must be larger than the conductor. D = 1.05 d is used.',
            ),
          st('Капацитет', 'Capacitance', r'C = \frac{2π ε_0 ε_r}{\ln(g/d)}', 'g = D – диаметърът на екрана.', 'g = D – the shield diameter.'),
          st('Индуктивност', 'Inductance', r'L = \frac{μ_0}{2π} \ln\frac{g}{d}'),
          st('Вълново съпротивление', 'Characteristic impedance', r'Z_0 = \sqrt{\frac{L}{C}}'),
          st('Скорост', 'Speed', r'v = \frac{c}{\sqrt{ε_r}}'),
        ],
        (s) {
          const o0 = Offset(130, 135);
          final rr = 88.0, r = rr * s['d'] / s['g'], w = s.t * 3, a = cos(w);
          s.circle(o0, rr + 12, C.orange, fill: true);
          s.circle(o0, rr, Color.lerp(C.bg2, C.water, (s['ε_r'] - 1) / 5)!, fill: true);
          for (var i = 0; i < 16; i++) {
            final q = i * pi / 8, e = Offset(cos(q), sin(q)), k = a >= 0;
            final c = C.yellow.withValues(alpha: .15 + .85 * a.abs());
            s.line(o0 + e * (r + 2), o0 + e * (rr - 2), c, 1.3);
            final m = o0 + e * ((r + rr) / 2), n = Offset(-e.dy, e.dx) * 4, f = e * (k ? 6 : -6);
            s.poly([m + f, m - f * .2 + n, m - f * .2 - n], c, fill: true, close: true);
          }
          for (var i = 1; i < 4; i++) {
            s.circle(o0, r + (rr - r) * i / 4, C.violet.withValues(alpha: .2 + .7 * a.abs()), w: 1.3);
          }
          s.circle(o0, r, C.orange, fill: true);
          s.mid('E', const Offset(30, 30), c: C.yellow, bold: true, size: 14);
          s.mid('B', const Offset(50, 30), c: C.violet, bold: true, size: 14);
          s.mid('Z₀ = ${fq(s['Z_0'], 'Ω', 3)}', const Offset(320, 80), c: C.teal, bold: true, size: 18);
          s.mid('v = ${fmt(s['v'] / K.c * 100, 3)} % c', const Offset(320, 115), c: C.yellow, bold: true, size: 14);
          s.mid('C = ${fq(s['C'], 'F', 3)}/m', const Offset(320, 150), size: 12);
          s.mid('L = ${fq(s['L'], 'H', 3)}/m', const Offset(320, 172), size: 12);
        },
      ),
    ],
    uses: const Tx('Антени, телевизия, измервателна техника.', 'Antennas, television, measuring equipment.'),
  ),
  _e(
    'ln.fiber',
    Level.university,
    'Оптични комуникации',
    'Optical communications',
    'Данните се пренасят със светлинни импулси в стъклено влакно. Затихването и размиването на импулсите ограничават разстоянието.',
    'Data are carried by light pulses in a glass fibre. Attenuation and pulse spreading limit the distance.',
    r'P = P_0 - α L',
    'влакно затихване дисперсия лазер fibre attenuation dispersion laser',
    ['agrawal'],
    const Tx('Едномодово влакно; размиване само от хроматична дисперсия.', 'Single-mode fibre; spreading from chromatic dispersion only.'),
    [
      SceneDemo(
        [
          p('P_0', 'входна мощност', 'launch power', 'dBm', 0, -10, 10),
          p('α', 'затихване', 'attenuation', 'dB/km', .2, .15, 3),
          p('L', 'дължина', 'length', 'km', 80, 1, 200),
          p('D_c', 'дисперсия', 'dispersion', 'ps/(nm·km)', 17, 0, 20),
          p('Δλ', 'ширина на спектъра', 'spectral width', 'nm', .1, .001, 5, log: true),
          p('R', 'скорост', 'bit rate', 'Gbit/s', 2.5, .1, 40, log: true),
        ],
        [
          o('P', 'изходна мощност', 'output power', 'dBm', (v) => v['P_0'] - v['α'] * v['L']),
          o('Δt', 'размиване', 'pulse spreading', 'ps', (v) => v['D_c'] * v['Δλ'] * v['L']),
          o('T_b', 'продължителност на бита', 'bit duration', 'ps', (v) => 1000 / v['R']),
        ],
        (v) => [
          st('Мощност в края', 'Output power', r'P = P_0 - α L'),
          st('Размиване на импулса', 'Pulse spreading', r'Δt = D_c Δλ L'),
          st('Продължителност на бита', 'Bit duration', r'T_b = \frac{1000}{R}', 'В пикосекунди.', 'In picoseconds.'),
          law(
            'Проверка',
            'Check',
            r'Δt < \frac{T_b}{4}',
            v['Δt'] < v['T_b'] / 4 ? 'Импулсите се различават.' : 'Импулсите се застъпват – нужна е компенсация.',
            v['Δt'] < v['T_b'] / 4 ? 'The pulses are distinguishable.' : 'The pulses overlap – compensation is needed.',
          ),
        ],
        (s) {
          const x0 = 60.0, x1 = 340.0;
          s.block(const Rect.fromLTWH(15, 60, 45, 34), C.red, tr('лазер', 'laser'));
          s.block(const Rect.fromLTWH(340, 60, 45, 34), C.green, tr('фото', 'PD'));
          s.rect(const Rect.fromLTRB(x0, 66, x1, 88), C.blue.withValues(alpha: .3), fill: true);
          s.rect(const Rect.fromLTRB(x0, 73, x1, 81), C.water.withValues(alpha: .5), fill: true);
          final tb = s['T_b'], b = [1, 0, 1, 1, 0, 1], loss = pow(10, -s['α'] * s['L'] / 10).toDouble();
          for (var i = 0; i < 8; i++) {
            final u = (s.t * .16 + i / 8) % 1, q = pow(loss, u).toDouble(), wd = 6 + min(26, 10 * s['Δt'] * u / tb * 4);
            if (b[i % 6] == 1) s.glow(Offset(x0 + (x1 - x0) * u, 77), wd, C.red, .25 + .75 * pow(q, .25));
          }
          void eye(Rect r, double sg, double k, String l) {
            final g = s.plot(r, 0, 6, -.1, 1.2, x: 't/T_b');
            g.fn(
              (x) {
                var y = 0.0;
                for (var i = 0; i < 6; i++) {
                  if (b[i] == 1) y += .5 * (erfc((i - x) / (sg * sqrt(2))) - erfc((i + 1 - x) / (sg * sqrt(2))));
                }
                return y;
              },
              C.yellow,
              w: 2.2,
              n: 300,
            );
            s.mid(l, Offset(r.center.dx, r.top - 10), size: 11, c: C.dim);
          }

          eye(const Rect.fromLTWH(25, 145, 160, 90), .08, 1, '${fmt(s['P_0'], 3)} dBm');
          eye(const Rect.fromLTWH(220, 145, 160, 90), sqrt(.0064 + sq(s['Δt'] / tb)), loss, '${fmt(s['P'], 3)} dBm');
          s.dim(const Offset(x0, 105), const Offset(x1, 105), '${fmt(s['L'], 3)} km');
          s.caption(tr('Формата на импулсите е нормирана по мощност', 'The pulse shapes are normalised in power'));
        },
      ),
    ],
    uses: const Tx('Интернет, подводни кабели.', 'Internet, submarine cables.'),
  ),
  _e(
    'ln.mobile',
    Level.university,
    'Мобилни комуникации',
    'Mobile communications',
    'Територията е разделена на клетки. Телефонът се свързва с най-силната станция и я сменя, докато се движи.',
    'The area is divided into cells. A phone connects to the strongest station and changes it while moving.',
    r'q = \sqrt{3 N}',
    'клетка преместване 4G 5G LTE NR handover cell reuse',
    ['proakis:15', 'ts211', 'itu525'],
    const Tx('Затихване по степенен закон, без сенки от сгради.', 'Power-law path loss without building shadowing.'),
    [
      SceneDemo(
        [
          p('R', 'радиус на клетката', 'cell radius', 'km', 1, .1, 10, log: true),
          p('N', 'клетки в група (1, 3, 4, 7)', 'cells per cluster (1, 3, 4, 7)', '', 7, 1, 12, integer: true),
          p('n', 'степен на затихване', 'path-loss exponent', '', 3.5, 2, 5),
        ],
        [
          o('q', 'отношение на разстоянията', 'reuse distance ratio', '', (v) => sqrt(3 * v['N'])),
          o('D', 'разстояние до същата честота', 'distance to the same frequency', 'km', (v) => v['q'] * v['R']),
          o('γ', 'сигнал/смущения на границата', 'signal/interference at the edge', '', (v) => pow(v['q'], v['n']) / 6),
          o('L', 'сигнал/смущения', 'signal/interference', 'dB', (v) => _db(v['γ'])),
        ],
        (v) => [
          st('Повторение на честотите', 'Frequency reuse', r'q = \sqrt{3 N}'),
          st('Разстояние', 'Distance', r'D = q R'),
          st(
            'Сигнал/смущения',
            'Signal/interference',
            r'γ = \frac{q^n}{6}',
            'Шест съседни клетки със същата честота.',
            'Six neighbouring cells use the same frequency.',
          ),
          st('В децибели', 'In decibels', r'L = 10 \lg γ'),
        ],
        (s) {
          const r = 27.0;
          final c = [
            for (var i = -3; i <= 3; i++)
              for (var j = -3; j <= 3; j++) Offset(200 + r * sqrt(3) * (i + j / 2), 122 + r * 1.5 * j),
          ].where((o) => o.dx > 20 && o.dx < 380 && o.dy > 15 && o.dy < 225).toList();
          final a = s.t * .35, ph = Offset(200 + 125 * cos(a), 122 + 62 * sin(2 * a));
          var best = 0;
          for (var i = 0; i < c.length; i++) {
            if ((c[i] - ph).distance < (c[best] - ph).distance) best = i;
          }
          for (var i = 0; i < c.length; i++) {
            final h = [for (var k = 0; k < 6; k++) c[i] + Offset(sin(k * pi / 3), cos(k * pi / 3)) * r];
            if (i == best) s.poly(h, C.teal.withValues(alpha: .3), fill: true, close: true);
            s.poly(h, C.line, w: 1.2, close: true);
            _tower(s, c[i] + const Offset(0, 6), 13, i == best ? C.teal : C.dim);
          }
          final o0 = c[best] - const Offset(0, 7);
          s.line(o0, ph, C.yellow, 1.4, true);
          s.glow(Offset.lerp(o0, ph, s.t * 1.7 % 1)!, 6, C.yellow);
          s.glow(Offset.lerp(ph, o0, (s.t * 1.7 + .5) % 1)!, 6, C.orange);
          s.rect(Rect.fromCenter(center: ph, width: 9, height: 15), C.text, fill: true, round: 2);
          final d = (ph - c[best]).distance / r * s['R'];
          s.mid('d = ${fmt(d, 2)} km', const Offset(90, 252), c: C.yellow, bold: true, size: 13);
          s.mid('S/I = ${fmt(s['L'], 3)} dB', const Offset(290, 252), c: C.teal, bold: true, size: 13);
        },
        title: const Tx('Клетъчна мрежа', 'Cellular network'),
      ),
      SceneDemo(
        [
          p('μ', 'номерология', 'numerology', '', 1, 0, 4, integer: true),
          p('N', 'ресурсни блокове', 'resource blocks', '', 100, 11, 273, integer: true),
          p('m', 'битове за символ', 'bits per symbol', '', 6, 2, 8, integer: true),
          p('ν', 'потоци MIMO', 'MIMO layers', '', 2, 1, 4, integer: true),
          p('r', 'дял полезни битове', 'code rate', '', .7, .1, .93),
        ],
        [
          o('Δf', 'разстояние между носещите', 'subcarrier spacing', 'Hz', (v) => 15e3 * pow(2, v['μ'])),
          o('T', 'средна дължина на символа', 'mean symbol duration', 's', (v) => 1e-3 / (14 * pow(2, v['μ']))),
          o('B', 'заета честотна лента', 'occupied bandwidth', 'Hz', (v) => 12 * v['N'] * v['Δf']),
          o('R', 'скорост', 'bit rate', 'bit/s', (v) => 12 * v['N'] * v['m'] * v['ν'] * v['r'] / v['T']),
        ],
        (v) => [
          st('Разстояние между носещите', 'Subcarrier spacing', r'Δf = 15000 · 2^μ'),
          st('Дължина на символа', 'Symbol duration', r'T = \frac{0.001}{14 · 2^μ}', '14 символа във всеки слот.', '14 symbols in every slot.'),
          st('Честотна лента', 'Bandwidth', r'B = 12 N Δf', '12 носещи във всеки ресурсен блок.', '12 subcarriers per resource block.'),
          st('Скорост', 'Bit rate', r'R = \frac{12 N m ν r}{T}', 'Без служебните сигнали.', 'Without control signals.'),
        ],
        (s) {
          final x = (s.t * 4).floor() % 168;
          for (var j = 0; j < 12; j++) {
            for (var i = 0; i < 14; i++) {
              final k = i * 12 + j, on = k <= x, ref = i == 2 && j.isEven;
              s.rect(
                Rect.fromLTWH(40.0 + i * 16, 30.0 + j * 15.5, 14, 13.5),
                ref ? C.orange.withValues(alpha: on ? 1 : .3) : C.teal.withValues(alpha: on ? .35 + .6 * rnd(k, 3) : .1),
                fill: true,
                round: 2,
              );
            }
          }
          s.dim(const Offset(40, 228), const Offset(262, 228), '${tr('слот', 'slot')} ${fq(s['T'] * 14, 's', 3)}');
          s.mid('12 Δf', const Offset(20, 120), size: 10, c: C.dim);
          s.mid('Δf = ${fq(s['Δf'], 'Hz', 3)}', const Offset(330, 70), bold: true, size: 13);
          s.mid('B = ${fq(s['B'], 'Hz', 3)}', const Offset(330, 100), c: C.blue, bold: true, size: 13);
          s.mid(fq(s['R'], 'bit/s', 3), const Offset(330, 140), c: C.yellow, bold: true, size: 17);
          s.caption(tr('Един ресурсен блок: 12 носещи × 14 символа', 'One resource block: 12 subcarriers × 14 symbols'));
        },
        title: const Tx('Ресурсна мрежа на 5G', '5G resource grid'),
      ),
    ],
    uses: const Tx('Мобилни телефони, интернет на нещата.', 'Mobile phones, Internet of Things.'),
  ),
];

/// Ред от битове в квадратчета; [bad] са в червено, [chk] – контролни.
void _row(Pen s, Offset o, Bits b, {double w = 24, Set<int> bad = const {}, Set<int> chk = const {}, int shown = 99, List<String>? cap}) {
  for (var i = 0; i < b.length; i++) {
    final r = Rect.fromLTWH(o.dx + i * w, o.dy, w - 3, w - 3),
        c = bad.contains(i)
            ? C.red
            : chk.contains(i)
            ? C.orange
            : C.teal;
    s.rect(r, c.withValues(alpha: i < shown ? .35 : .08), fill: true, round: 3);
    s.rect(r, c, w: bad.contains(i) ? 2.2 : 1, round: 3);
    if (i < shown) s.mid('${b[i]}', r.center, size: w * .55, bold: true);
    if (cap != null) s.mid(cap[i], r.center - Offset(0, w * .78), size: 9, c: C.dim);
  }
}

Bits _flip(Bits b, Iterable<int> pos) {
  final l = [...b];
  for (final i in pos) {
    if (i >= 0 && i < l.length) l[i] ^= 1;
  }
  return l;
}

Set<int> _err(Vals v, List<String> k) => {
  for (final q in k)
    if (v[q] > 0) v[q].round() - 1,
};

final coding = <Entry>[
  _e(
    'cd.parity',
    Level.school,
    'Откриване на грешки',
    'Error detection',
    'Към данните се добавя контролен бит, така че броят на единиците да е четен. Нечетен брой означава грешка.',
    'A check bit is added so that the number of ones is even. An odd number means an error.',
    r'p = d_1 ⊕ d_2 ⊕ … ⊕ d_n',
    'четност контролен бит повторение parity check bit repetition',
    ['hamming', 'proakis:7'],
    const Tx('Грешките в отделните битове са независими.', 'Bit errors are independent.'),
    [
      SceneDemo(
        [
          p('D', 'данни (0…255)', 'data (0…255)', '', 178, 0, 255, integer: true),
          p('e_1', 'първи сгрешен бит (0 – няма)', 'first flipped bit (0 – none)', '', 3, 0, 9, integer: true),
          p('e_2', 'втори сгрешен бит (0 – няма)', 'second flipped bit (0 – none)', '', 0, 0, 9, integer: true),
        ],
        [
          o(
            's',
            'сбор на приетите единици',
            'number of received ones',
            '',
            (v) => _flip(_par(v['D'].round()), _err(v, ['e_1', 'e_2'])).fold(0, (a, b) => a + b).toDouble(),
          ),
        ],
        (v) => [
          law('Контролен бит', 'Check bit', r'p = d_1 ⊕ d_2 ⊕ … ⊕ d_8', 'p = ${_par(v['D'].round()).last}', 'p = ${_par(v['D'].round()).last}'),
          law(
            'Проверка',
            'Check',
            null,
            v['s'].round().isOdd
                ? 'Единиците са ${v['s'].round()} – нечетен брой, има грешка.'
                : 'Единиците са ${v['s'].round()} – четен брой.${_err(v, ['e_1', 'e_2']).length == 2 ? ' Двойната грешка остава незабелязана!' : ''}',
            v['s'].round().isOdd
                ? 'There are ${v['s'].round()} ones – odd, so there is an error.'
                : 'There are ${v['s'].round()} ones – even.${_err(v, ['e_1', 'e_2']).length == 2 ? ' The double error goes unnoticed!' : ''}',
          ),
        ],
        (s) {
          final a = _par(s['D'].round()), e = _err(s.v, ['e_1', 'e_2']), b = _flip(a, e), k = (s.t * 3).floor() % 16;
          s.mid(tr('изпратено', 'sent'), const Offset(200, 30), c: C.dim);
          _row(s, const Offset(65, 45), a, w: 30, chk: {8});
          for (var i = 0; i < 9; i++) {
            s.line(Offset(78.5 + i * 30, 76), Offset(78.5 + i * 30, 124), e.contains(i) ? C.red : C.line, 1.4, true);
            s.glow(Offset(78.5 + i * 30, 76 + 48 * (s.t * .8 % 1)), 5, e.contains(i) && s.t * .8 % 1 > .5 ? C.red : C.teal);
          }
          _row(s, const Offset(65, 128), b, w: 30, chk: {8}, bad: e);
          s.mid(tr('прието', 'received'), const Offset(200, 172), c: C.dim);
          final n = min(k, 9).round(), sum = b.take(n).fold(0, (x, y) => x + y);
          s.mid('Σ = $sum', const Offset(200, 205), size: 20, bold: true, c: C.yellow);
          if (n == 9) {
            s.mid(
              sum.isOdd ? tr('ГРЕШКА', 'ERROR') : tr('приема се', 'accepted'),
              const Offset(200, 242),
              size: 17,
              bold: true,
              c: sum.isOdd ? C.red : C.green,
            );
          }
        },
        title: const Tx('Бит за четност', 'Parity bit'),
      ),
      SceneDemo(
        [
          p('p', 'вероятност за грешен бит', 'bit error probability', '', .1, .001, .5, log: true),
          p('b', 'предаван бит', 'transmitted bit', '', 1, 0, 1, integer: true),
        ],
        [
          o(
            'P',
            'вероятност за грешка след гласуване',
            'error probability after voting',
            '',
            (v) => 3 * sq(v['p']) * (1 - v['p']) + sq(v['p']) * v['p'],
          ),
        ],
        (v) => [
          law(
            'Повторение',
            'Repetition',
            null,
            'Всеки бит се изпраща три пъти, а приемникът гласува с мнозинство.',
            'Each bit is sent three times and the receiver takes a majority vote.',
          ),
          st(
            'Остатъчна грешка',
            'Residual error',
            r'P = 3 p^2 (1 - p) + p^3',
            'Поне два от трите бита са сгрешени.',
            'At least two of the three bits are wrong.',
          ),
        ],
        (s) {
          final bit = s['b'].round(), k = (s.t / 1.6).floor(), u = s.t / 1.6 % 1;
          final e = [for (var i = 0; i < 3; i++) rnd(k * 3 + i, 9) < s['p']],
              r = [for (final q in e) q ? 1 - bit : bit],
              v = r.fold(0, (a, b) => a + b) > 1 ? 1 : 0;
          s.circle(const Offset(50, 130), 22, C.blue, fill: true);
          s.mid('$bit', const Offset(50, 130), size: 20, bold: true);
          for (var i = 0; i < 3; i++) {
            final y = 65.0 + i * 65;
            s.line(const Offset(72, 130), Offset(120, y), C.line, 1.6);
            s.line(Offset(120, y), Offset(250, y), C.line, 1.6);
            s.line(Offset(250, y), const Offset(308, 130), C.line, 1.6);
            final q = min(u * 1.5, 1), x = 120 + 130 * q;
            s.glow(Offset(x, y), 10, e[i] && q > .5 ? C.red : C.teal);
            if (u > .6) s.mid('${r[i]}', Offset(235, y - 14), c: e[i] ? C.red : C.green, bold: true, size: 15);
          }
          s.circle(const Offset(330, 130), 22, u > .75 ? (v == bit ? C.green : C.red) : C.line, fill: u > .75, w: 2);
          if (u > .75) s.mid('$v', const Offset(330, 130), size: 20, bold: true);
          s.mid('P = ${fmt(s['P'], 3)}', const Offset(200, 252), c: C.yellow, bold: true, size: 15);
        },
        title: const Tx('Троен повтор', 'Triple repetition'),
      ),
    ],
    uses: const Tx('Памети, серийни връзки.', 'Memories, serial links.'),
    cat: Cat.coding,
  ),
  _e(
    'cd.hamming',
    Level.university,
    'Код на Хеминг',
    'Hamming code',
    'Три контролни бита проверяват различни групи. Резултатът от проверките е номерът на сгрешения бит.',
    'Three check bits test different groups. The result of the checks is the number of the wrong bit.',
    r'S = 4 s_4 + 2 s_2 + s_1',
    'корекция синдром ECC correction syndrome',
    ['hamming'],
    const Tx('Най-много една грешка в дума от 7 бита.', 'At most one error in a 7-bit word.'),
    [
      SceneDemo(
        [
          p('D', 'данни (0…15)', 'data (0…15)', '', 11, 0, 15, integer: true),
          p('e_1', 'сгрешен бит (0 – няма)', 'flipped bit (0 – none)', '', 6, 0, 7, integer: true),
          p('e_2', 'втори сгрешен бит (0 – няма)', 'second flipped bit (0 – none)', '', 0, 0, 7, integer: true),
        ],
        [
          o('s_1', 'проверка 1', 'check 1', '', (v) => (_ham(v) & 1).toDouble()),
          o('s_2', 'проверка 2', 'check 2', '', (v) => (_ham(v) >> 1 & 1).toDouble()),
          o('s_4', 'проверка 4', 'check 4', '', (v) => (_ham(v) >> 2).toDouble()),
          o('S', 'синдром', 'syndrome', '', (v) => 4 * v['s_4'] + 2 * v['s_2'] + v['s_1']),
        ],
        (v) {
          final a = hammingEncode(toBits(v['D'].round(), 4)), e = _err(v, ['e_1', 'e_2']), d = fromBits(hammingDecode(_flip(a, e)));
          return [
            law('Изпратена дума', 'Sent word', null, a.join(' '), a.join(' ')),
            law('Проверка 1', 'Check 1', r's_1 = r_1 ⊕ r_3 ⊕ r_5 ⊕ r_7', '= ${v['s_1'].round()}', '= ${v['s_1'].round()}'),
            law('Проверка 2', 'Check 2', r's_2 = r_2 ⊕ r_3 ⊕ r_6 ⊕ r_7', '= ${v['s_2'].round()}', '= ${v['s_2'].round()}'),
            law('Проверка 4', 'Check 4', r's_4 = r_4 ⊕ r_5 ⊕ r_6 ⊕ r_7', '= ${v['s_4'].round()}', '= ${v['s_4'].round()}'),
            st(
              'Синдром',
              'Syndrome',
              r'S = 4 s_4 + 2 s_2 + s_1',
              v['S'] == 0 ? 'Нула – няма открита грешка.' : 'Обръща се бит ${v['S'].round()}.',
              v['S'] == 0 ? 'Zero – no error detected.' : 'Bit ${v['S'].round()} is flipped back.',
            ),
            law(
              'Резултат',
              'Result',
              null,
              d == v['D'].round() ? 'Данните са верни: $d.' : 'При две грешки кодът поправя погрешен бит: $d.',
              d == v['D'].round() ? 'The data are correct: $d.' : 'With two errors the code corrects a wrong bit: $d.',
            ),
          ];
        },
        (s) {
          final a = hammingEncode(toBits(s['D'].round(), 4)),
              e = _err(s.v, ['e_1', 'e_2']),
              b = _flip(a, e),
              sy = hammingSyndrome(b),
              k = (s.t / 1.5).floor() % 5;
          final cap = ['p1', 'p2', 'd1', 'p4', 'd2', 'd3', 'd4'];
          _row(s, const Offset(70, 30), a, w: 38, chk: {0, 1, 3}, cap: cap);
          _row(s, const Offset(70, 85), b, w: 38, chk: {0, 1, 3}, bad: e);
          for (var q = 0; q < 3; q++) {
            final y = 138.0 + q * 28, m = 1 << q, on = k == q, bit = sy >> q & 1, done = k >= q;
            for (var i = 0; i < 7; i++) {
              if ((i + 1) & m == 0) continue;
              final x = 87.5 + i * 38;
              s.circle(Offset(x, y), 7, on ? C.yellow : C.dim, fill: b[i] == 1, w: 1.6);
              if (on) s.line(Offset(x, 121), Offset(x, y - 8), C.yellow.withValues(alpha: .4), 1);
            }
            s.mid('s$m', Offset(45, y), c: on ? C.yellow : C.dim, bold: true);
            if (done) s.mid('$bit', Offset(355, y), c: bit == 1 ? C.red : C.green, bold: true, size: 16);
          }
          if (k >= 3) {
            s.mid('S = $sy', const Offset(110, 245), c: C.yellow, bold: true, size: 18);
            if (sy > 0) s.arrow(Offset(87.5 + (sy - 1) * 38, 228), Offset(87.5 + (sy - 1) * 38, 124), C.green);
            final d = fromBits(hammingDecode(b));
            s.mid('${hammingDecode(b).join()} = $d', const Offset(270, 245), c: d == s['D'].round() ? C.green : C.red, bold: true, size: 18);
          }
        },
      ),
    ],
    uses: const Tx('Компютърна памет.', 'Computer memory.'),
    cat: Cat.coding,
  ),
  _e(
    'cd.crc',
    Level.university,
    'Контролна сума CRC',
    'CRC checksum',
    'Данните се делят на избран полином. Остатъкът се изпраща с тях и приемникът повтаря делението.',
    'The data are divided by a chosen polynomial. The remainder is sent with them and the receiver repeats the division.',
    r'\t{CRC} = x^r D(x) \t{mod} G(x)',
    'полином остатък Ethernet polynomial remainder',
    ['proakis:7', 'mano'],
    const Tx('Полином x⁴ + x + 1.', 'Polynomial x⁴ + x + 1.'),
    [
      SceneDemo(
        [
          p('D', 'данни (0…255)', 'data (0…255)', '', 181, 0, 255, integer: true),
          p('e_1', 'сгрешен бит (0 – няма)', 'flipped bit (0 – none)', '', 0, 0, 12, integer: true),
          p('e_2', 'втори сгрешен бит (0 – няма)', 'second flipped bit (0 – none)', '', 0, 0, 12, integer: true),
        ],
        [],
        (v) {
          final d = toBits(v['D'].round(), 8), c = crc(d, _g4), w = _flip([...d, ...c], _err(v, ['e_1', 'e_2'])), ok = crcOk(w, _g4);
          return [
            law('Остатък при изпращане', 'Remainder at the sender', r'R = x^4 D(x) \t{mod} (x^4 + x + 1)', 'R = ${c.join()}', 'R = ${c.join()}'),
            law('Изпратени битове', 'Transmitted bits', null, '${d.join()} ${c.join()}', '${d.join()} ${c.join()}'),
            law(
              'Проверка',
              'Check',
              null,
              ok ? 'Остатъкът е 0000 – данните се приемат.' : 'Остатъкът е ${crcSteps(w, _g4).last.sublist(8).join()} – има грешка.',
              ok
                  ? 'The remainder is 0000 – the data are accepted.'
                  : 'The remainder is ${crcSteps(w, _g4).last.sublist(8).join()} – there is an error.',
            ),
          ];
        },
        (s) {
          final d = toBits(s['D'].round(), 8),
              e = _err(s.v, ['e_1', 'e_2']),
              w = _flip([...d, ...crc(d, _g4)], e),
              l = crcSteps(w, _g4),
              k = (s.t / 1.1).floor() % (l.length + 3),
              ok = crcOk(w, _g4);
          _row(s, const Offset(55, 22), w, w: 25, chk: {8, 9, 10, 11}, bad: e);
          for (var i = 1; i < l.length && i <= k; i++) {
            final y = 22.0 + i * 25;
            final from = l[i - 1].indexOf(1);
            for (var q = 0; q < 5; q++) {
              if (i == k) s.rect(Rect.fromLTWH(54 + (from + q) * 25, 21 + (i - 1) * 25, 24, 24), C.yellow, w: 2, round: 3);
            }
            for (var q = 0; q < 12; q++) {
              s.mid(
                '${l[i][q]}',
                Offset(66 + q * 25, y + 11),
                size: 13,
                c: q > 7
                    ? C.orange
                    : l[i][q] == 1
                    ? C.text
                    : C.line,
                bold: true,
              );
            }
          }
          if (k >= l.length - 1) {
            s.mid(
              ok ? tr('остатък 0 – вярно', 'remainder 0 – correct') : tr('остатък ≠ 0 – грешка', 'remainder ≠ 0 – error'),
              const Offset(200, 268),
              size: 16,
              c: ok ? C.green : C.red,
              bold: true,
            );
          }
        },
      ),
    ],
    uses: const Tx('Ethernet, Wi-Fi, USB, дискове.', 'Ethernet, Wi-Fi, USB, disks.'),
    cat: Cat.coding,
  ),
  _e(
    'cd.bch',
    Level.advanced,
    'Код BCH',
    'BCH code',
    'По-силен код, който поправя няколко грешки в една дума. Този пример поправя до две от 15 бита.',
    'A stronger code that corrects several errors in a word. This example corrects up to two of 15 bits.',
    r'g(x) = x^8 + x^7 + x^6 + x^4 + 1',
    'поле на Галоа синдром Galois field syndrome QR',
    ['proakis:7'],
    const Tx('BCH (15, 7); най-много две грешки.', 'BCH (15, 7); at most two errors.'),
    [
      SceneDemo(
        [
          p('D', 'данни (0…127)', 'data (0…127)', '', 77, 0, 127, integer: true),
          for (var i = 1; i < 4; i++)
            p('e_$i', '$i. сгрешен бит (0 – няма)', 'flipped bit $i (0 – none)', '', [4.0, 11.0, 0.0][i - 1], 0, 15, integer: true),
        ],
        [],
        (v) {
          final w = bchEncode(toBits(v['D'].round(), 7)),
              r = _flip(w, _err(v, ['e_1', 'e_2', 'e_3'])),
              f = bchErrors(r),
              ok = f != null && fromBits(_flip(r, f).sublist(0, 7)) == v['D'].round();
          final s1 = bchSyndrome(r, 1), s3 = bchSyndrome(r, 3);
          return [
            law('Кодиране', 'Encoding', r'c(x) = x^8 d(x) + (x^8 d(x) \t{mod} g(x))', w.join(), w.join()),
            law(
              'Синдроми',
              'Syndromes',
              r'S_1 = r(α), S_3 = r(α^3)',
              'S₁ = $s1, S₃ = $s3 (в полето от 16 елемента)',
              'S₁ = $s1, S₃ = $s3 (in the 16-element field)',
            ),
            law(
              'Полином на грешките',
              'Error locator',
              r'σ(x) = 1 + S_1 x + \frac{S_3 + S_1^3}{S_1} x^2',
              f == null
                  ? 'Няма решение – грешките са твърде много.'
                  : f.isEmpty
                  ? 'Няма грешки.'
                  : 'Корените сочат битове ${f.map((i) => i + 1).join(' и ')}.',
              f == null
                  ? 'No solution – there are too many errors.'
                  : f.isEmpty
                  ? 'No errors.'
                  : 'The roots point to bits ${f.map((i) => i + 1).join(' and ')}.',
            ),
            law(
              'Резултат',
              'Result',
              null,
              ok ? 'Данните са възстановени: ${v['D'].round()}.' : 'Данните не могат да се възстановят правилно.',
              ok ? 'The data are recovered: ${v['D'].round()}.' : 'The data cannot be recovered correctly.',
            ),
          ];
        },
        (s) {
          final w = bchEncode(toBits(s['D'].round(), 7)),
              e = _err(s.v, ['e_1', 'e_2', 'e_3']),
              r = _flip(w, e),
              f = bchErrors(r),
              k = s.t / 1.4 % 6,
              chk = {for (var i = 7; i < 15; i++) i};
          _row(s, const Offset(18, 40), w, w: 24.5, chk: chk, cap: [for (var i = 1; i < 16; i++) '$i']);
          s.mid(tr('изпратено', 'sent'), const Offset(200, 78), c: C.dim, size: 10);
          if (k > 1) _row(s, const Offset(18, 98), r, w: 24.5, chk: chk, bad: e);
          if (k > 1) s.mid(tr('прието', 'received'), const Offset(200, 136), c: C.dim, size: 10);
          if (k > 2) s.mid('S₁ = ${bchSyndrome(r, 1)}     S₃ = ${bchSyndrome(r, 3)}', const Offset(200, 160), c: C.yellow, bold: true, size: 15);
          if (k > 3) {
            if (f == null) {
              s.mid(tr('твърде много грешки', 'too many errors'), const Offset(200, 210), c: C.red, bold: true, size: 17);
            } else {
              final q = _flip(r, f), ok = fromBits(q.sublist(0, 7)) == s['D'].round();
              _row(s, const Offset(18, 190), q, w: 24.5, chk: chk);
              for (final i in f) {
                s.arrow(Offset(29 + i * 24.5, 122), Offset(29 + i * 24.5, 187), C.green);
              }
              s.mid('${tr('данни', 'data')}: ${fromBits(q.sublist(0, 7))}', const Offset(200, 240), c: ok ? C.green : C.red, bold: true, size: 18);
            }
          }
        },
      ),
    ],
    limits: const Tx('Три или повече грешки може да останат неразпознати.', 'Three or more errors may go unrecognised.'),
    uses: const Tx('Флаш памети, спътникова телевизия, баркодове.', 'Flash memories, satellite TV, barcodes.'),
    cat: Cat.coding,
  ),
  _e(
    'cd.gain',
    Level.university,
    'Корекция на грешки – полза',
    'Benefit of error correction',
    'Сравнение на вероятността за грешка без код и с код на Хеминг в шумен канал.',
    'Comparison of the error probability without coding and with a Hamming code in a noisy channel.',
    r'P_w = 1 - (1 - p)^7 - 7 p (1 - p)^6',
    'FEC крива на грешките waterfall BER coding gain',
    ['proakis:7', 'hamming'],
    const Tx('BPSK, бял гаусов шум, твърдо решение.', 'BPSK, white Gaussian noise, hard decisions.'),
    [
      SceneDemo(
        [p('L', 'отношение E_b/N_0', 'E_b/N_0 ratio', 'dB', 7, 0, 12)],
        [
          o('γ', 'отношение E_b/N_0', 'E_b/N_0 ratio', '', (v) => pow(10.0, v['L'] / 10).toDouble()),
          o('P_0', 'грешен блок от 4 бита без код', 'uncoded 4-bit block error', '', (v) => 1 - pow(1 - qf(sqrt(2 * v['γ'])), 4).toDouble()),
          o('p', 'грешен бит в канала с код', 'channel bit error with coding', '', (v) => qf(sqrt(2 * v['γ'] * 4 / 7))),
          o('P_w', 'грешен блок с код', 'coded block error', '', (v) => _pw(v['p'])),
        ],
        (v) => [
          st('Отношение', 'Ratio', r'γ = 10^{L/10}'),
          law(
            'Грешен бит с код',
            'Bit error with coding',
            r'p = \t{Q}(\sqrt{2 γ · 4/7})',
            'p = ${fmt(v['p'], 3)}. Енергията се разпределя върху 7 бита вместо 4.',
            'p = ${fmt(v['p'], 3)}. The energy is spread over 7 bits instead of 4.',
          ),
          st('Повече от една грешка', 'More than one error', r'P_w = 1 - (1 - p)^7 - 7 p (1 - p)^6', null, null, 1e-3),
          law(
            'Сравнение',
            'Comparison',
            null,
            v['P_w'] < v['P_0'] ? 'Кодът намалява грешките ${fmt(v['P_0'] / v['P_w'], 3)} пъти.' : 'При толкова силен шум кодът не помага.',
            v['P_w'] < v['P_0'] ? 'The code reduces errors ${fmt(v['P_0'] / v['P_w'], 3)} times.' : 'With this much noise the code does not help.',
          ),
        ],
        (s) {
          final g = s.plot(const Rect.fromLTWH(50, 30, 325, 210), 0, 12, -7, 0, x: 'E_b/N₀, dB', y: 'lg P');
          double l10(double x) => log(max(x, 1e-12)) / ln10;
          double un(double l) => l10(1 - pow(1 - qf(sqrt(2 * pow(10, l / 10))), 4).toDouble());
          double co(double l) => l10(_pw(qf(sqrt(2 * pow(10, l / 10) * 4 / 7))));
          g.fn(un, C.orange, w: 2.2);
          g.fn(co, C.teal, w: 2.2);
          final x = s['L'];
          g.vline(x, C.dim);
          g.dot(x, max(-7, un(x)), C.orange);
          g.dot(x, max(-7, co(x)), C.teal);
          s.mid(tr('без код', 'uncoded'), const Offset(310, 55), c: C.orange, bold: true);
          s.mid(tr('с код (7, 4)', 'coded (7, 4)'), const Offset(310, 75), c: C.teal, bold: true);
          final q = s.t * 1.2 % 12;
          g.dot(q, max(-7, co(q)), C.teal, size: 2.6);
        },
      ),
    ],
    uses: const Tx('Космически връзки, мобилни мрежи.', 'Space links, mobile networks.'),
    cat: Cat.coding,
  ),
  _e(
    'cd.capacity',
    Level.university,
    'Капацитет на канала',
    'Channel capacity',
    'Шанън доказва, че всеки канал има граница на скоростта. Под нея предаването без грешки е възможно, над нея – не.',
    'Shannon proved that every channel has a rate limit. Below it error-free transmission is possible, above it is not.',
    r'C = B \frac{\ln(1 + S/N)}{\ln2}',
    'Шанън Хартли граница скорост Shannon Hartley limit rate',
    ['shannon', 'proakis:6'],
    const Tx('Канал с бял гаусов шум.', 'White Gaussian noise channel.'),
    [
      SceneDemo(
        [
          p('B', 'честотна лента', 'bandwidth', 'MHz', 20, .003, 400, scale: 1e6, log: true),
          p('L', 'отношение сигнал/шум', 'signal-to-noise ratio', 'dB', 20, -10, 40),
          p('R', 'желана скорост', 'desired rate', 'Mbit/s', 100, .01, 4000, scale: 1e6, log: true),
        ],
        [
          o('γ', 'отношение сигнал/шум', 'signal-to-noise ratio', '', (v) => pow(10.0, v['L'] / 10).toDouble()),
          o('C', 'капацитет', 'capacity', 'bit/s', (v) => v['B'] * log(1 + v['γ']) / log(2)),
          o('η', 'спектрална ефективност', 'spectral efficiency', 'bit/s/Hz', (v) => v['C'] / v['B']),
        ],
        (v) => [
          st('Отношение сигнал/шум', 'Signal-to-noise ratio', r'γ = 10^{L/10}'),
          st('Капацитет', 'Capacity', r'C = B \frac{\ln(1 + γ)}{\ln2}'),
          st('Спектрална ефективност', 'Spectral efficiency', r'η = \frac{C}{B}'),
          law(
            'Проверка',
            'Check',
            v['R'] < v['C'] ? r'R < C' : r'R ≥ C',
            v['R'] < v['C']
                ? 'С подходящ код грешките могат да станат произволно редки.'
                : 'Скоростта е над границата – предаване без грешки не е възможно.',
            v['R'] < v['C']
                ? 'With a suitable code errors can be made arbitrarily rare.'
                : 'The rate is above the limit – error-free transmission is impossible.',
          ),
        ],
        (s) {
          final ok = s['R'] < s['C'], k = s['R'] / s['C'], h = 22 + 34 * clamp01(s['η'] / 13), n = 16;
          s.rect(Rect.fromLTRB(70, 95 - h, 330, 95 + h), C.blue.withValues(alpha: .25), fill: true, round: 6);
          s.line(Offset(70, 95 - h), Offset(330, 95 - h), C.blue, 3);
          s.line(Offset(70, 95 + h), Offset(330, 95 + h), C.blue, 3);
          for (var i = 0; i < n; i++) {
            final u = (s.t * .35 + i / n) % 1,
                lost = !ok && rnd(i + (s.t * .35 + i / n).floor() * n) < 1 - 1 / k,
                y = 95 + (rnd(i, 1) - .5) * 1.7 * h;
            if (lost && u > .2) {
              final z = u - .2;
              if (z < .25) s.circle(Offset(70 + z * 60, 95 - h - z * 160), 4, C.red.withValues(alpha: 1 - z * 4), fill: true);
            } else {
              s.circle(Offset(15 + 370 * u, u < .13 || u > .9 ? 95 + (y - 95) * .6 : y), 4, C.teal, fill: true);
            }
          }
          final g = s.plot(const Rect.fromLTWH(50, 180, 240, 70), -10, 40, 0, 14, x: 'dB', y: 'C/B');
          g.fn((l) => log(1 + pow(10, l / 10)) / log(2), C.yellow, w: 2.2);
          g.dot(s['L'], s['η'], C.yellow);
          final r = s['R'] / s['B'];
          if (r < 14) g.hline(r, ok ? C.green : C.red, 'R/B');
          s.mid('C = ${fq(s['C'], 'bit/s', 3)}', const Offset(342, 195), c: C.yellow, bold: true, size: 12);
          s.mid(ok ? 'R < C' : 'R > C', const Offset(342, 225), c: ok ? C.green : C.red, bold: true, size: 17);
        },
      ),
    ],
    uses: const Tx('Проектиране на модеми и мобилни мрежи.', 'Design of modems and mobile networks.'),
    cat: Cat.coding,
  ),
];

const _g4 = [1, 0, 0, 1, 1];
Bits _par(int d) {
  final b = toBits(d, 8);
  return [...b, b.fold(0, (x, y) => x ^ y)];
}

int _ham(Vals v) => hammingSyndrome(_flip(hammingEncode(toBits(v['D'].round(), 4)), _err(v, ['e_1', 'e_2'])));

/// Повече от една грешка в 7 бита, без загуба на точност при малко p.
double _pw(double p) => [
  for (var k = 2; k < 8; k++) const [0, 0, 21, 35, 35, 21, 7, 1][k] * pow(p, k) * pow(1 - p, 7 - k),
].fold(0.0, (a, b) => a + b);
