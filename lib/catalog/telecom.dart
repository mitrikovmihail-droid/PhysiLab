import 'dsl.dart';

double _lg(double x) => log(x) / ln10;

/// Q-функция: вероятност гаусов шум да надхвърли x·σ.
double qf(double x) => .5 * erfc(x / sqrt(2));

List<int> _bits(num v, [int n = 8]) => [for (var i = n - 1; i >= 0; i--) v.round() >> i & 1];

PSpec _byte(int def) => p('D', 'предавани данни (0…255)', 'transmitted data (0…255)', '', def.toDouble(), 0, 255, integer: true);
String _bin(Vals v) => _bits(v['D']).join();

/// Стъпаловиден цифров сигнал [b] върху оста 0…b.length.
void _bitPlot(Pen s, Rect r, List<int> b, Color c, double x) {
  final g = s.plot(r, 0, b.length.toDouble(), -.2, 1.25);
  g.pts(
    [
      for (var i = 0; i < b.length; i++) ...[(i.toDouble(), b[i].toDouble()), (i + 1.0, b[i].toDouble())],
    ],
    c,
    w: 2.2,
  );
  for (var i = 0; i < b.length; i++) {
    s.mid('${b[i]}', Offset(g.at(i + .5, 0).dx, r.top - 6), c: x >= i && x < i + 1 ? C.yellow : C.dim, bold: true);
  }
  g.vline(x, C.yellow);
}

/// Цифрова манипулация: битове отгоре, модулиран сигнал отдолу.
void _keyed(Pen s, double Function(double x, int bit, int i) f, {String? cap}) {
  final b = _bits(s['D']), x = s.t * .7 % 8;
  _bitPlot(s, const Rect.fromLTWH(25, 40, 355, 60), b, C.teal, x);
  final g = s.plot(const Rect.fromLTWH(25, 135, 355, 115), 0, 8, -1.25, 1.25, x: 't/T');
  g.fn((q) => f(q, b[min(q, 7.999).floor()], min(q, 7.999).floor()), C.line, n: 1200, w: 1.2);
  if (x > .01) g.fn((q) => f(q, b[q.floor()], q.floor()), C.orange, n: 1000, w: 2, from: 0, to: x);
  for (var i = 1; i < 8; i++) {
    g.vline(i.toDouble(), C.grid);
  }
  g.dot(x, f(x, b[x.floor()], x.floor()), C.yellow);
  if (cap != null) s.caption(cap);
}

/// Съзвездие с шум: [pts] са идеалните точки при единична средна енергия.
void _constellation(Pen s, Rect r, List<Offset> pts, double sigma, {double lim = 1.6, List<String>? labels, int? active}) {
  final g = s.plot(r, -lim, lim, -lim, lim, x: 'I', y: 'Q');
  final q = Rng(7), n = (s.t * 60).clamp(0, 420).toInt();
  for (var i = 0; i < n; i++) {
    final k = (q.next() * pts.length).floor() % pts.length, o0 = pts[k] + Offset(q.gauss(), q.gauss()) * sigma;
    if (o0.dx.abs() < lim && o0.dy.abs() < lim) g.dot(o0.dx, o0.dy, C.blue.withValues(alpha: .55), size: 1.8);
  }
  for (var i = 0; i < pts.length; i++) {
    s.circle(g.at(pts[i].dx, pts[i].dy), 3.4, i == active ? C.yellow : C.red, fill: true);
    if (labels != null) s.mid(labels[i], g.at(pts[i].dx, pts[i].dy) + const Offset(0, -11), size: 9.5, c: C.text, bold: true);
  }
  if (active != null) s.arrow(g.at(0, 0), g.at(pts[active].dx, pts[active].dy), C.yellow, w: 2);
}

/// Точки на квадратна QAM с единична средна енергия.
List<Offset> qamPoints(int m) {
  final k = sqrt(m).round(), a = sqrt(2 * (m - 1) / 3);
  return [
    for (var i = 0; i < k; i++)
      for (var j = 0; j < k; j++) Offset((2 * i - k + 1) / a, (2 * j - k + 1) / a),
  ];
}

/// Приближена вероятност за грешен символ при M-QAM (Proakis).
double qamSer(int m, double snr) {
  final q = 2 * (1 - 1 / sqrt(m)) * qf(sqrt(3 * snr / (m - 1)));
  return 1 - sq(1 - q);
}

const _car = Tx('Носещата е показана с намалена честота, за да се вижда.', 'The carrier is shown at a reduced frequency so that it is visible.');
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
  Cat cat = Cat.telecom,
}) => Entry(id, cat, l, Tx(bg, en), Tx(dbg, den), formula: f, tags: tags, src: src, cond: cond, demos: d, limits: limits, uses: uses);

final telecom = <Entry>[
  _e(
    'tc.analogdigital',
    Level.basic,
    'Аналогов и цифров сигнал',
    'Analogue and digital signals',
    'Аналоговият сигнал се мени плавно. Цифровият има само отделни нива и понася шум по-лесно.',
    'An analogue signal changes smoothly. A digital signal has only separate levels and tolerates noise better.',
    r'N = 2^n',
    'битове нива квантуване quantisation levels bits',
    ['haykin:3', 'proakis:1'],
    const Tx('Равномерно квантуване.', 'Uniform quantisation.'),
    [
      SceneDemo(
        [
          p('n', 'битове', 'bits', '', 3, 1, 8, integer: true),
          p('k', 'отчети за един период', 'samples per period', '', 16, 4, 60, integer: true),
          p('U_m', 'амплитуда', 'amplitude', 'V', 1, .1, 10),
        ],
        [
          o('N', 'брой нива', 'number of levels', '', (v) => pow(2.0, v['n']).toDouble()),
          o('q', 'стъпка на квантуване', 'quantisation step', 'V', (v) => 2 * v['U_m'] / v['N']),
          o('L', 'отношение сигнал/шум от квантуване', 'signal-to-quantisation-noise ratio', 'dB', (v) => 10 * _lg(1.5 * sq(v['N']))),
        ],
        (v) => [
          st('Брой нива', 'Number of levels', r'N = 2^n'),
          st('Стъпка', 'Step', r'q = \frac{2 U_m}{N}'),
          st(
            'Отношение сигнал/шум',
            'Signal-to-noise ratio',
            r'L = 10 \lg(\frac{3}{2} N^2)',
            'За синусоида с пълна амплитуда. Всеки бит добавя около 6 dB.',
            'For a full-scale sine wave. Each bit adds about 6 dB.',
          ),
        ],
        (s) {
          final g = s.plot(const Rect.fromLTWH(40, 30, 340, 215), 0, 2, -1.15, 1.15, x: 't/T', y: 'u/Uₘ'), n = s['N'], k = s['k'];
          double qz(double u) => (((u + 1) / 2 * n).floorToDouble().clamp(0, n - 1) + .5) / n * 2 - 1;
          if (n <= 16) {
            for (var i = 0; i < n; i++) {
              g.hline((i + .5) / n * 2 - 1, C.grid);
            }
          }
          g.fn((x) => sin(2 * pi * x), C.teal, w: 2);
          final x = s.t * .25 % 2;
          final l = <(double, double)>[];
          for (var i = 0; i / k < x; i++) {
            final u = qz(sin(2 * pi * i / k));
            l
              ..add((i / k, u))
              ..add((min((i + 1) / k, x), u));
          }
          g.pts(l, C.yellow, w: 2.2);
          g.vline(x, C.yellow);
          final code = ((sin(2 * pi * (x * k).floor() / k) + 1) / 2 * n).floor().clamp(0, n - 1).toInt();
          s.mid(code.toInt().toRadixString(2).padLeft(s['n'].round(), '0'), const Offset(320, 16), c: C.yellow, bold: true, size: 15);
        },
      ),
      SceneDemo(
        [p('σ', 'шум', 'noise', 'V', .18, 0, .6), _byte(178)],
        [o('P', 'вероятност за грешен бит', 'bit error probability', '', (v) => v['σ'] == 0 ? 0 : qf(.5 / v['σ']))],
        (v) => [
          law(
            'Праг',
            'Threshold',
            r'u > 0.5 ⇒ 1',
            'Приемникът решава само дали нивото е над прага и възстановява чист сигнал.',
            'The receiver only decides whether the level is above the threshold and restores a clean signal.',
          ),
          law('Вероятност за грешка', 'Error probability', r'P = \t{Q}(\frac{0.5}{σ})', 'P = ${fmt(v['P'], 3)}', 'P = ${fmt(v['P'], 3)}'),
        ],
        (s) {
          final b = _bits(s['D']),
              x = s.t * .7 % 8,
              g = s.plot(const Rect.fromLTWH(25, 30, 355, 100), 0, 8, -1, 2),
              h = s.plot(const Rect.fromLTWH(25, 170, 355, 70), 0, 8, -.2, 1.25),
              r = Rng(3);
          final l = [for (var i = 0; i < 320; i++) (i / 40, b[i ~/ 40] + s['σ'] * r.gauss())];
          g.pts(l, C.orange, w: 1.4);
          g.hline(.5, C.yellow);
          g.vline(x, C.yellow);
          for (var i = 0; i < 8; i++) {
            final u = l[i * 40 + 20].$2, v = u > .5 ? 1 : 0;
            g.dot(i + .5, min(2, max(-1, u)), C.yellow, size: 3);
            if (x > i + .5) {
              h.pts([(i.toDouble(), v.toDouble()), (min(i + 1.0, x + .5), v.toDouble())], v == b[i] ? C.green : C.red, w: 3);
              s.mid('$v', h.at(i + .5, 1.45), c: v == b[i] ? C.green : C.red, bold: true);
            }
          }
          s.caption(tr('Възстановените битове; грешните са в червено', 'Recovered bits; errors are red'));
        },
        title: const Tx('Възстановяване при шум', 'Recovery from noise'),
      ),
    ],
    uses: const Tx('Телефония, звук, измерване.', 'Telephony, audio, measurement.'),
  ),
  _e(
    'tc.sinepulse',
    Level.basic,
    'Синусоидален и импулсен сигнал',
    'Sine and pulse signals',
    'Синусоидата съдържа една честота, а импулсите – много. По-късият импулс заема по-широка честотна лента.',
    'A sine wave contains a single frequency and pulses contain many. A shorter pulse needs a wider bandwidth.',
    r'B = \frac{1}{τ}',
    'запълване импулс честотна лента duty bandwidth pulse',
    ['haykin:2'],
    const Tx('Правоъгълни импулси с безкрайно стръмни фронтове.', 'Rectangular pulses with infinitely steep edges.'),
    [
      SceneDemo(
        [
          p('f', 'честота на повторение', 'repetition frequency', 'kHz', 1, .1, 100, scale: 1e3, log: true),
          p('D', 'запълване', 'duty cycle', '%', 25, 5, 50, scale: .01),
          p('U', 'амплитуда', 'amplitude', 'V', 5, .5, 10),
        ],
        [
          o('T', 'период', 'period', 's', (v) => 1 / v['f']),
          o('τ', 'продължителност на импулса', 'pulse duration', 's', (v) => v['D'] * v['T']),
          o('U_0', 'средна стойност', 'mean value', 'V', (v) => v['D'] * v['U']),
          o('U_ef', 'ефективна стойност', 'RMS value', 'V', (v) => v['U'] * sqrt(v['D'])),
          o('B', 'първа нула на спектъра', 'first null of the spectrum', 'Hz', (v) => 1 / v['τ']),
        ],
        (v) => [
          st('Продължителност', 'Duration', r'τ = D T'),
          st('Средна стойност', 'Mean value', r'U_0 = D U'),
          st('Ефективна стойност', 'RMS value', r'U_{ef} = U \sqrt{D}'),
          st('Честотна лента', 'Bandwidth', r'B = \frac{1}{τ}', 'До първата нула на спектъра.', 'Up to the first null of the spectrum.'),
        ],
        (s) {
          final g = s.plot(const Rect.fromLTWH(35, 25, 345, 90), 0, 4, -.2, 1.3, x: 't/T'),
              h = s.plot(const Rect.fromLTWH(35, 150, 345, 100), 0, 21, 0, 1.1, x: 'n', y: 'Uₙ/U'),
              d = s['D'],
              x = s.t * .5 % 4;
          g.pts(
            [
              for (var i = 0; i < 4; i++) ...[(i + 0.0, 1.0), (i + d, 1.0), (i + d, 0.0), (i + 1.0, 0.0), (i + 1.0, 1.0)],
            ],
            C.teal,
            w: 2.2,
          );
          g.dot(x, x % 1 < d ? 1 : 0, C.yellow);
          double c(int n) => n == 0 ? d : (2 * sin(pi * n * d) / (pi * n)).abs();
          h.fn((n) => n < .05 ? 2 * d : (2 * sin(pi * n * d) / (pi * n)).abs(), C.line, w: 1.2, n: 300);
          for (var n = 0; n <= 20; n++) {
            s.line(h.at(n.toDouble(), 0), h.at(n.toDouble(), c(n)), C.violet, 5);
          }
          if (1 / d < 21) h.vline(1 / d, C.yellow, '1/τ');
        },
      ),
    ],
  ),
  _e(
    'tc.am',
    Level.school,
    'Амплитудна модулация (AM)',
    'Amplitude modulation (AM)',
    'Амплитудата на високочестотната носеща следва предавания сигнал.',
    'The amplitude of a high-frequency carrier follows the transmitted signal.',
    r'u = U_c (1 + m \cos Ω t) \cos ω t',
    'радио странични ленти дълбочина radio sidebands depth',
    ['haykin:2', 'proakis:3'],
    const Tx('Един модулиращ тон.', 'A single modulating tone.'),
    [
      SceneDemo(
        [
          p('U_c', 'амплитуда на носещата', 'carrier amplitude', 'V', 10, 1, 50),
          p('m', 'дълбочина на модулация', 'modulation depth', '', .6, 0, 1.4),
          p('F', 'честота на сигнала', 'signal frequency', 'kHz', 2, .1, 10, scale: 1e3),
          p('f_c', 'носеща честота', 'carrier frequency', 'kHz', 600, 150, 1600, scale: 1e3),
          p('R', 'товар', 'load', 'Ω', 50, 10, 300),
        ],
        [
          o('P_c', 'мощност на носещата', 'carrier power', 'W', (v) => sq(v['U_c']) / (2 * v['R'])),
          o('P', 'обща мощност', 'total power', 'W', (v) => v['P_c'] * (1 + sq(v['m']) / 2)),
          o('η', 'част в страничните ленти', 'fraction in the sidebands', '', (v) => sq(v['m']) / (2 + sq(v['m']))),
          o('B', 'честотна лента', 'bandwidth', 'Hz', (v) => 2 * v['F']),
        ],
        (v) => [
          st('Мощност на носещата', 'Carrier power', r'P_c = \frac{U_c^2}{2 R}'),
          st('Обща мощност', 'Total power', r'P = P_c (1 + \frac{m^2}{2})'),
          st(
            'Полезна част',
            'Useful fraction',
            r'η = \frac{m^2}{2 + m^2}',
            'Информацията е само в страничните ленти.',
            'The information is only in the sidebands.',
          ),
          st('Честотна лента', 'Bandwidth', r'B = 2 F'),
        ],
        (s) {
          final m = s['m'], g = s.plot(const Rect.fromLTWH(30, 20, 350, 140), 0, 2, -2.5, 2.5, x: 't'), x = s.t * .25 % 2;
          double a(double q) => 1 + m * cos(2 * pi * q);
          g.fn((q) => a(q) * cos(2 * pi * 20 * q), C.blue, n: 1400, w: 1.3);
          g.fn(a, C.yellow, w: 2);
          g.fn((q) => -a(q), C.yellow.withValues(alpha: .5), w: 1.4);
          g.dot(x, a(x), C.yellow);
          final h = s.plot(const Rect.fromLTWH(60, 190, 290, 65), -3, 3, 0, 1.2, x: 'f − f_c, F');
          s.line(h.at(0, 0), h.at(0, 1), C.blue, 5);
          for (final q in [-1.0, 1.0]) {
            s.line(h.at(q, 0), h.at(q, m / 2), C.orange, 5);
          }
          if (m > 1) s.caption(tr('Премодулация: обвивката се изкривява', 'Overmodulation: the envelope is distorted'), C.red);
        },
      ),
    ],
    limits: _car,
    uses: const Tx('Радиоразпръскване на средни вълни, авиация.', 'Medium-wave broadcasting, aviation.'),
  ),
  _e(
    'tc.fm',
    Level.school,
    'Честотна модулация (FM)',
    'Frequency modulation (FM)',
    'Предаваният сигнал променя честотата на носещата, а амплитудата остава постоянна. Затова шумът пречи по-малко.',
    'The signal changes the carrier frequency while the amplitude stays constant, so noise matters less.',
    r'B ≈ 2 (Δf + F)',
    'девиация Карсън Бесел deviation Carson Bessel',
    ['haykin:2', 'proakis:3'],
    const Tx('Един модулиращ тон.', 'A single modulating tone.'),
    [
      SceneDemo(
        [
          p('Δf', 'девиация', 'frequency deviation', 'kHz', 75, 1, 100, scale: 1e3),
          p('F', 'честота на сигнала', 'signal frequency', 'kHz', 15, 5, 20, scale: 1e3),
        ],
        [
          o('β', 'индекс на модулация', 'modulation index', '', (v) => v['Δf'] / v['F']),
          o('B', 'честотна лента (Карсън)', 'bandwidth (Carson)', 'Hz', (v) => 2 * (v['Δf'] + v['F'])),
        ],
        (v) => [
          st('Индекс на модулация', 'Modulation index', r'β = \frac{Δf}{F}'),
          st('Правило на Карсън', 'Carson’s rule', r'B = 2 (Δf + F)', 'Съдържа около 98 % от мощността.', 'It contains about 98 % of the power.'),
        ],
        (s) {
          final be = s['β'],
              g = s.plot(const Rect.fromLTWH(30, 15, 350, 60), 0, 2, -1.2, 1.2),
              h = s.plot(const Rect.fromLTWH(30, 90, 350, 70), 0, 2, -1.2, 1.2, x: 't'),
              x = s.t * .25 % 2,
              bs = min(be, 6);
          g.fn((q) => cos(2 * pi * q), C.yellow, w: 2);
          h.fn((q) => cos(2 * pi * 16 * q + bs * sin(2 * pi * q)), C.blue, n: 1600, w: 1.5);
          g.dot(x, cos(2 * pi * x), C.yellow);
          h.vline(x, C.yellow);
          final n = min(24, be.ceil() + 4).round();
          final j = memo('fm', [be], () => [for (var i = 0; i <= n; i++) besselJ(i, be).abs()]);
          final z = s.plot(const Rect.fromLTWH(30, 190, 350, 62), -n - 1, n + 1.0, 0, 1.05, x: '(f − f_c)/F');
          for (var i = -n; i <= n; i++) {
            final c = i.abs() <= be + 1 ? C.orange : C.dim;
            s.line(z.at(i.toDouble(), 0), z.at(i.toDouble(), j[i.abs()]), c, 3.4);
          }
          z.vline(-be - 1, C.teal);
          z.vline(be + 1, C.teal, 'B/2');
        },
      ),
    ],
    limits: _car,
    uses: const Tx('УКВ радио, радиостанции.', 'FM radio, two-way radios.'),
  ),
  _e(
    'tc.pm',
    Level.university,
    'Фазова модулация (PM)',
    'Phase modulation (PM)',
    'Сигналът измества фазата на носещата. Моментната честота следва производната на сигнала.',
    'The signal shifts the carrier phase. The instantaneous frequency follows the derivative of the signal.',
    r'u = U_c \cos(ω t + k_p s(t))',
    'фаза моментна честота phase instantaneous frequency',
    ['haykin:2', 'proakis:3'],
    const Tx('Един модулиращ тон.', 'A single modulating tone.'),
    [
      SceneDemo(
        [
          p('Δφ', 'фазово отклонение', 'phase deviation', 'rad', 3, .1, 6),
          p('F', 'честота на сигнала', 'signal frequency', 'kHz', 1, .1, 20, scale: 1e3),
        ],
        [
          o('Δf', 'отклонение на честотата', 'frequency deviation', 'Hz', (v) => v['Δφ'] * v['F']),
          o('B', 'честотна лента', 'bandwidth', 'Hz', (v) => 2 * (v['Δφ'] + 1) * v['F']),
        ],
        (v) => [
          st(
            'Отклонение на честотата',
            'Frequency deviation',
            r'Δf = Δφ F',
            'При PM то расте с честотата на сигнала – за разлика от FM.',
            'In PM it grows with the signal frequency – unlike FM.',
          ),
          st('Честотна лента', 'Bandwidth', r'B = 2 (Δφ + 1) F'),
        ],
        (s) {
          final b = s['Δφ'],
              x = s.t * .25 % 2,
              g = s.plot(const Rect.fromLTWH(30, 15, 350, 62), 0, 2, -1.2, 1.2),
              h = s.plot(const Rect.fromLTWH(30, 95, 350, 75), 0, 2, -1.2, 1.2),
              z = s.plot(const Rect.fromLTWH(30, 190, 220, 62), 0, 2, -1.2, 1.2, x: 't', y: 'Δf');
          g.fn((q) => cos(2 * pi * q), C.yellow, w: 2);
          g.dot(x, cos(2 * pi * x), C.yellow, label: 's');
          h.fn((q) => cos(2 * pi * 16 * q + b * cos(2 * pi * q)), C.blue, n: 1600, w: 1.5);
          h.fn((q) => cos(2 * pi * 16 * q), C.line, n: 1600, w: .8);
          h.vline(x, C.yellow);
          z.fn((q) => -sin(2 * pi * q), C.violet, w: 2);
          z.dot(x, -sin(2 * pi * x), C.violet);
          const o0 = Offset(325, 221);
          s.circle(o0, 34, C.line);
          final a = b * cos(2 * pi * x);
          s.arrow(o0, o0 + Offset(cos(a), -sin(a)) * 34, C.yellow, label: 'φ');
        },
      ),
    ],
    limits: _car,
    uses: const Tx('Спътникови връзки, основа на PSK.', 'Satellite links, the basis of PSK.'),
  ),
  _e(
    'tc.ask',
    Level.school,
    'Амплитудна манипулация (ASK)',
    'Amplitude-shift keying (ASK)',
    'Битът определя дали носещата е силна или изключена.',
    'The bit decides whether the carrier is strong or switched off.',
    r's = b \cos ω t',
    'OOK дистанционно RFID on-off keying',
    ['proakis:3', 'haykin:6'],
    const Tx('Правоъгълни битове.', 'Rectangular bits.'),
    [
      SceneDemo(
        [
          _byte(178),
          p('a', 'ниво при 0', 'level for 0', '', 0, 0, .9),
          p('R_b', 'скорост', 'bit rate', 'kbit/s', 10, .1, 1000, scale: 1e3, log: true),
        ],
        [
          o('T_b', 'продължителност на бита', 'bit duration', 's', (v) => 1 / v['R_b']),
          o('B', 'честотна лента', 'bandwidth', 'Hz', (v) => 2 * v['R_b']),
        ],
        (v) => [
          law('Предавани битове', 'Transmitted bits', null, _bin(v), _bin(v)),
          st('Продължителност на бита', 'Bit duration', r'T_b = \frac{1}{R_b}'),
          st('Честотна лента между нулите', 'Null-to-null bandwidth', r'B = 2 R_b'),
        ],
        (s) => _keyed(s, (x, b, i) => (b == 1 ? 1 : s['a']) * sin(2 * pi * 5 * x)),
      ),
    ],
    limits: _car,
    uses: const Tx('RFID, дистанционни, оптични връзки.', 'RFID, remote controls, optical links.'),
  ),
  _e(
    'tc.fsk',
    Level.school,
    'Честотна манипулация (FSK)',
    'Frequency-shift keying (FSK)',
    'Нулата и единицата се предават с две различни честоти.',
    'Zero and one are transmitted with two different frequencies.',
    r'B ≈ 2 (Δf + R_b)',
    'Bluetooth модем MSK modem',
    ['proakis:3', 'haykin:6'],
    const Tx('Фазата е непрекъсната.', 'Continuous phase.'),
    [
      SceneDemo(
        [
          _byte(178),
          p('R_b', 'скорост', 'bit rate', 'kbit/s', 10, 1, 1000, scale: 1e3, log: true),
          p('h', 'индекс на модулация', 'modulation index', '', 2, .5, 4),
        ],
        [
          o('Δf', 'отклонение от средната честота', 'deviation from the centre frequency', 'Hz', (v) => v['h'] * v['R_b'] / 2),
          o('B', 'честотна лента', 'bandwidth', 'Hz', (v) => 2 * (v['Δf'] + v['R_b'])),
        ],
        (v) => [
          law('Предавани битове', 'Transmitted bits', null, _bin(v), _bin(v)),
          st('Отклонение', 'Deviation', r'Δf = \frac{h R_b}{2}'),
          st(
            'Честотна лента',
            'Bandwidth',
            r'B = 2 (Δf + R_b)',
            'Правило на Карсън. h = 0,5 е най-икономичният случай MSK.',
            'Carson’s rule. h = 0.5 is the most economical case, MSK.',
          ),
        ],
        (s) {
          final b = _bits(s['D']), h = s['h'];
          // Натрупана фаза в началото на всеки бит – за непрекъснат сигнал.
          final ph = [0.0];
          for (final q in b) {
            ph.add(ph.last + 2 * pi * (5 + (q == 1 ? h / 2 : -h / 2)));
          }
          _keyed(s, (x, q, i) => sin(ph[i] + 2 * pi * (5 + (q == 1 ? h / 2 : -h / 2)) * (x - i)));
        },
      ),
    ],
    limits: _car,
    uses: const Tx('Bluetooth, сензорни мрежи.', 'Bluetooth, sensor networks.'),
  ),
  _e(
    'tc.psk',
    Level.university,
    'Фазова манипулация (PSK)',
    'Phase-shift keying (PSK)',
    'Битовете избират фазата на носещата. При QPSK всяка от четирите фази носи два бита.',
    'Bits select the carrier phase. In QPSK each of the four phases carries two bits.',
    r'P_b = \t{Q}(\sqrt{2 E_b / N_0})',
    'BPSK QPSK съзвездие constellation',
    ['proakis:4', 'haykin:6', 'ts211'],
    const Tx('Канал с бял гаусов шум и точна синхронизация.', 'White Gaussian noise channel and perfect synchronisation.'),
    [
      SceneDemo(
        [_byte(178)],
        [],
        (v) => [
          law('Предавани битове', 'Transmitted bits', null, _bin(v), _bin(v)),
          law('Правило', 'Rule', r's = \cos(ω t + π (1 - b))', '1 – фаза 0°, 0 – фаза 180°.', '1 – phase 0°, 0 – phase 180°.'),
        ],
        (s) => _keyed(
          s,
          (x, b, i) => (b == 1 ? 1 : -1) * sin(2 * pi * 4 * x),
          cap: tr('При смяна на бита фазата скача с 180°', 'When the bit changes the phase jumps by 180°'),
        ),
        title: const Tx('BPSK във времето', 'BPSK in time'),
      ),
      SceneDemo(
        [p('L', 'отношение E_b/N_0', 'E_b/N_0 ratio', 'dB', 8, 0, 14), _byte(27)],
        [
          o('γ', 'отношение E_b/N_0', 'E_b/N_0 ratio', '', (v) => pow(10.0, v['L'] / 10).toDouble()),
          o('P_b', 'вероятност за грешен бит', 'bit error probability', '', (v) => qf(sqrt(2 * v['γ']))),
        ],
        (v) => [
          st('Отношение', 'Ratio', r'γ = 10^{L/10}'),
          law('Вероятност за грешка', 'Error probability', r'P_b = \t{Q}(\sqrt{2 γ})', 'P_b = ${fmt(v['P_b'], 3)}', 'P_b = ${fmt(v['P_b'], 3)}'),
          law(
            'Два бита на символ',
            'Two bits per symbol',
            null,
            'QPSK предава два пъти повече битове в същата честотна лента.',
            'QPSK sends twice as many bits in the same bandwidth.',
          ),
        ],
        (s) {
          final d = _bits(s['D']), k = (s.t * .7).floor() % 4, i = d[2 * k], q = d[2 * k + 1], a = 1 / sqrt(2);
          final l = [
            for (final (x, y) in [(0, 0), (0, 1), (1, 0), (1, 1)]) Offset((1 - 2 * x) * a, (1 - 2 * y) * a),
          ];
          _constellation(
            s,
            const Rect.fromLTWH(30, 25, 215, 215),
            l,
            sqrt(1 / (4 * s['γ'])),
            labels: const ['00', '01', '10', '11'],
            active: 2 * i + q,
          );
          final g = s.plot(const Rect.fromLTWH(275, 40, 110, 80), 0, 1, -1.2, 1.2, x: 't/T');
          g.fn((x) => ((1 - 2 * i) * cos(2 * pi * 2 * x) - (1 - 2 * q) * sin(2 * pi * 2 * x)) * a, C.orange, w: 2);
          s.mid('$i$q', const Offset(330, 165), size: 26, c: C.yellow, bold: true);
          s.mid('P_b = ${fmt(s['P_b'], 2)}', const Offset(330, 205), c: C.teal, bold: true, size: 13);
        },
        title: const Tx('QPSK и шум', 'QPSK and noise'),
      ),
    ],
    limits: _car,
    uses: const Tx('GPS, спътници, Wi-Fi, 4G и 5G.', 'GPS, satellites, Wi-Fi, 4G and 5G.'),
  ),
  _e(
    'tc.qam',
    Level.university,
    'Квадратурна модулация (QAM)',
    'Quadrature amplitude modulation (QAM)',
    'Едновременно се променят амплитудата и фазата, затова един символ носи много битове. Колкото повече точки, толкова по-чист канал е нужен.',
    'Amplitude and phase change together, so a symbol carries many bits. More points need a cleaner channel.',
    r'k = \frac{\ln M}{\ln2}',
    '16-QAM 64-QAM 256-QAM съзвездие constellation',
    ['proakis:4', 'ts211'],
    const Tx('Канал с бял гаусов шум; квадратно съзвездие.', 'White Gaussian noise channel; square constellation.'),
    [
      SceneDemo(
        [
          p('m', 'битове за символ, делени на две', 'half the bits per symbol', '', 2, 1, 4, integer: true),
          p('L', 'отношение сигнал/шум', 'signal-to-noise ratio', 'dB', 20, 0, 35),
          p('R_s', 'символи в секунда', 'symbol rate', 'MBd', 5, .1, 100, scale: 1e6, log: true),
        ],
        [
          o('k', 'битове за символ', 'bits per symbol', '', (v) => 2 * v['m']),
          o('M', 'брой точки', 'number of points', '', (v) => pow(2.0, v['k']).toDouble()),
          o('γ', 'отношение сигнал/шум', 'signal-to-noise ratio', '', (v) => pow(10.0, v['L'] / 10).toDouble()),
          o('R', 'скорост', 'bit rate', 'bit/s', (v) => v['k'] * v['R_s']),
          o('P_s', 'вероятност за грешен символ', 'symbol error probability', '', (v) => qamSer(v['M'].round(), v['γ'])),
        ],
        (v) => [
          st('Битове за символ', 'Bits per symbol', r'k = 2 m'),
          st('Точки', 'Points', r'M = 2^k'),
          st('Скорост', 'Bit rate', r'R = k R_s'),
          law(
            'Вероятност за грешка',
            'Error probability',
            r'P_s = 1 - (1 - 2 (1 - \frac{1}{\sqrt{M}}) \t{Q}(\sqrt{\frac{3 γ}{M - 1}}))^2',
            'P_s = ${fmt(v['P_s'], 3)}',
            'P_s = ${fmt(v['P_s'], 3)}',
          ),
        ],
        (s) {
          final m = s['M'].round(), l = qamPoints(m), k = (s.t * 1.2).floor();
          _constellation(s, const Rect.fromLTWH(30, 22, 225, 225), l, sqrt(1 / (2 * s['γ'])), active: (rnd(k) * m).floor() % m);
          s.mid('$m-QAM', const Offset(325, 60), size: 20, c: C.yellow, bold: true);
          s.mid('${s['k'].round()} ${tr('бита/символ', 'bits/symbol')}', const Offset(325, 90), size: 12);
          s.mid(fq(s['R'], 'bit/s', 3), const Offset(325, 125), size: 16, c: C.teal, bold: true);
          final e = s['P_s'];
          s.mid(
            'P_s = ${fmt(e, 2)}',
            const Offset(325, 160),
            size: 13,
            c: e < 1e-3
                ? C.green
                : e < .05
                ? C.orange
                : C.red,
            bold: true,
          );
        },
      ),
    ],
    uses: const Tx('Wi-Fi, кабелна телевизия, 4G и 5G.', 'Wi-Fi, cable TV, 4G and 5G.'),
  ),
  _e(
    'tc.ofdm',
    Level.advanced,
    'Много носещи (OFDM)',
    'Orthogonal frequency-division multiplexing (OFDM)',
    'Данните се разделят между много бавни носещи. Честотите им са подбрани така, че да не си пречат.',
    'Data are split among many slow subcarriers. Their frequencies are chosen so that they do not interfere.',
    r'Δf = \frac{1}{T_u}',
    'ортогонални подносещи цикличен префикс subcarriers cyclic prefix',
    ['proakis:11', 'ts211'],
    const Tx('Точна честотна синхронизация.', 'Perfect frequency synchronisation.'),
    [
      SceneDemo(
        [
          p('N', 'брой носещи', 'number of subcarriers', '', 6, 2, 12, integer: true),
          p('Δf', 'разстояние между тях', 'subcarrier spacing', 'kHz', 15, 15, 120, scale: 1e3),
          p('T_g', 'защитен интервал', 'guard interval', 'µs', 4.7, .5, 17, scale: 1e-6),
          p('k', 'битове за символ', 'bits per symbol', '', 6, 2, 8, integer: true),
        ],
        [
          o('T_u', 'полезно време', 'useful symbol time', 's', (v) => 1 / v['Δf']),
          o('T_s', 'общо време', 'total symbol time', 's', (v) => v['T_u'] + v['T_g']),
          o('B', 'честотна лента', 'bandwidth', 'Hz', (v) => (v['N'] + 1) * v['Δf']),
          o('R', 'скорост', 'bit rate', 'bit/s', (v) => v['N'] * v['k'] / v['T_s']),
        ],
        (v) => [
          st(
            'Полезно време',
            'Useful time',
            r'T_u = \frac{1}{Δf}',
            'Тогава всяка носеща е нула в честотите на останалите.',
            'Then each subcarrier is zero at the frequencies of the others.',
          ),
          st('Общо време', 'Total time', r'T_s = T_u + T_g', 'Защитният интервал поглъща отраженията.', 'The guard interval absorbs echoes.'),
          st('Скорост', 'Bit rate', r'R = \frac{N k}{T_s}'),
        ],
        (s) {
          final n = s['N'].round(),
              g = s.plot(const Rect.fromLTWH(30, 22, 350, 105), -1, n.toDouble(), -.3, 1.15, x: 'f/Δf'),
              cols = [C.teal, C.blue, C.violet, C.orange, C.green, C.pink],
              h = s.plot(const Rect.fromLTWH(30, 160, 350, 90), 0, 1, -1.05, 1.05, x: 't/T_u'),
              a = (s.t * .8).floor() % n;
          double sinc(double x) => x.abs() < 1e-6 ? 1 : sin(pi * x) / (pi * x);
          for (var i = 0; i < n; i++) {
            g.fn((x) => sinc(x - i), i == a ? C.yellow : cols[i % 6].withValues(alpha: .75), w: i == a ? 2.4 : 1.3, n: 260);
            s.line(g.at(i.toDouble(), 0), g.at(i.toDouble(), 1), C.grid, 1);
          }
          g.dot(a.toDouble(), 1, C.yellow);
          double sum(double t) {
            var y = 0.0;
            for (var i = 0; i < n; i++) {
              y += (rnd(i, 5) > .5 ? 1 : -1) * cos(2 * pi * (i + 1) * t) + (rnd(i, 6) > .5 ? 1 : -1) * sin(2 * pi * (i + 1) * t);
            }
            return y / (n * 1.42);
          }

          h.fn((t) => (rnd(a, 5) > .5 ? .5 : -.5) * cos(2 * pi * (a + 1) * t), C.yellow.withValues(alpha: .6), w: 1.2, n: 300);
          h.fn(sum, C.orange, w: 2, n: 500);
          h.dot(s.t * .2 % 1, sum(s.t * .2 % 1), C.orange);
          s.caption(tr('Горе: спектри на носещите. Долу: сборът им във времето', 'Top: subcarrier spectra. Bottom: their sum in time'));
        },
      ),
    ],
    uses: const Tx('Wi-Fi, цифрова телевизия, 4G и 5G.', 'Wi-Fi, digital TV, 4G and 5G.'),
  ),
  _e(
    'tc.noise',
    Level.university,
    'Шум',
    'Noise',
    'Топлинното движение на електроните създава случайно напрежение във всеки резистор.',
    'Thermal motion of electrons produces a random voltage in every resistor.',
    r'P_n = k_B T B',
    'топлинен шум Найкуист Джонсън thermal Johnson Nyquist gaussian',
    ['haykin:1', 'aoe:8'],
    const Tx('Честоти, при които hf ≪ kT.', 'Frequencies for which hf ≪ kT.'),
    [
      SceneDemo(
        [
          p('R', 'съпротивление', 'resistance', 'kΩ', 100, .05, 10000, scale: 1e3, log: true),
          p('T', 'температура', 'temperature', 'K', 300, 4, 600),
          p('B', 'честотна лента', 'bandwidth', 'kHz', 20, .1, 10000, scale: 1e3, log: true),
        ],
        [
          o('U_n', 'ефективно напрежение на шума', 'RMS noise voltage', 'V', (v) => sqrt(4 * K.kB * v['T'] * v['R'] * v['B'])),
          o('P_n', 'мощност на шума', 'noise power', 'W', (v) => K.kB * v['T'] * v['B']),
          o('L_n', 'мощност на шума', 'noise power', 'dBm', (v) => 10 * _lg(v['P_n'] / 1e-3)),
        ],
        (v) => [
          st('Напрежение на шума', 'Noise voltage', r'U_n = \sqrt{4 k_B T R B}'),
          st('Мощност на шума', 'Noise power', r'P_n = k_B T B', 'Не зависи от съпротивлението.', 'It does not depend on the resistance.'),
          st('В децибели', 'In decibels', r'L_n = 10 \lg\frac{P_n}{0.001}'),
        ],
        (s) {
          final u = s['U_n'],
              full = 4 * sqrt(4 * K.kB * 300 * 1e5 * 2e4),
              a = min(1.2, max(.03, u / full * 4 / 3)),
              g = s.plot(const Rect.fromLTWH(30, 30, 240, 210), -3, 0, -4, 4, x: 't', y: 'u/σ'),
              h = s.plot(const Rect.fromLTWH(285, 30, 95, 210), 0, .45, -4, 4);
          final n0 = (s.t * 60).floor(), v = [for (var i = 0; i < 180; i++) _gauss(n0 - i)];
          g.pts([for (var i = 0; i < 180; i++) (-i / 60, v[i].clamp(-4.0, 4.0))], C.orange, w: 1.3);
          g.hline(1, C.yellow, 'σ');
          g.hline(-1, C.yellow);
          final c = List.filled(16, 0);
          for (var i = 0; i < 1500; i++) {
            final k = ((_gauss(n0 - i) + 4) * 2).floor();
            if (k >= 0 && k < 16) c[k]++;
          }
          for (var k = 0; k < 16; k++) {
            final p0 = h.at(0, -4 + (k + 1) / 2), p1 = h.at(c[k] / 1500 * 2, -4 + k / 2);
            s.rect(Rect.fromPoints(p0, p1).deflate(.6), C.blue.withValues(alpha: .6), fill: true);
          }
          s.poly([for (var i = 0; i <= 60; i++) h.at(exp(-sq(-4 + i / 7.5) / 2) / sqrt(2 * pi), -4 + i / 7.5)], C.yellow, w: 2);
          s.mid('σ = ${fq(u, 'V', 3)}', Offset(150, 16), c: a > 0 ? C.yellow : C.dim, bold: true, size: 14);
        },
      ),
    ],
    uses: const Tx('Чувствителност на приемници.', 'Receiver sensitivity.'),
  ),
  _e(
    'tc.snr',
    Level.school,
    'Отношение сигнал/шум (SNR)',
    'Signal-to-noise ratio (SNR)',
    'Показва колко пъти сигналът е по-мощен от шума. Определя качеството на връзката.',
    'Shows how many times more powerful the signal is than the noise. It determines the link quality.',
    r'L = 10 \lg\frac{P_s}{P_n}',
    'децибел качество decibel quality',
    ['haykin:1', 'proakis:4'],
    const Tx('Сигналът и шумът са независими.', 'Signal and noise are independent.'),
    [
      SceneDemo(
        [
          p('L', 'отношение сигнал/шум', 'signal-to-noise ratio', 'dB', 10, -10, 40),
          p('P_s', 'мощност на сигнала', 'signal power', 'pW', 100, 1, 1e4, scale: 1e-12, log: true),
        ],
        [
          o('γ', 'отношение на мощностите', 'power ratio', '', (v) => pow(10.0, v['L'] / 10).toDouble()),
          o('P_n', 'мощност на шума', 'noise power', 'W', (v) => v['P_s'] / v['γ']),
          o('a', 'отношение на напреженията', 'voltage ratio', '', (v) => sqrt(v['γ'])),
        ],
        (v) => [
          st('Отношение на мощностите', 'Power ratio', r'γ = 10^{L/10}'),
          st('Мощност на шума', 'Noise power', r'P_n = \frac{P_s}{γ}'),
          st('Отношение на напреженията', 'Voltage ratio', r'a = \sqrt{γ}'),
        ],
        (s) {
          final a = 1 / sqrt(2) / s['a'], g = s.plot(const Rect.fromLTWH(30, 30, 350, 170), 0, 3, -3, 3, x: 't'), k = (s.t * 6).floor() * 400;
          g.pts([for (var i = 0; i <= 400; i++) (i * 3 / 400, (sin(2 * pi * i * 3 / 400) + a * _gauss(k + i)).clamp(-3.0, 3.0))], C.orange, w: 1.2);
          g.fn((x) => sin(2 * pi * x), C.teal, w: 2.4);
          final w = 300.0, q = s['γ'] / (1 + s['γ']);
          s.rect(Rect.fromLTWH(50, 228, w * q, 20), C.teal, fill: true);
          s.rect(Rect.fromLTWH(50 + w * q, 228, w * (1 - q), 20), C.orange, fill: true);
          s.mid('${tr('сигнал', 'signal')} ${fmt(q * 100, 3)} %', const Offset(110, 262), c: C.teal, bold: true);
          s.mid('${tr('шум', 'noise')} ${fmt((1 - q) * 100, 2)} %', const Offset(300, 262), c: C.orange, bold: true);
        },
      ),
    ],
  ),
  _e(
    'tc.spectrum',
    Level.school,
    'Честотен спектър',
    'Frequency spectrum',
    'Всеки сигнал може да се представи като сбор от синусоиди. Спектърът показва амплитудата на всяка от тях.',
    'Every signal can be represented as a sum of sine waves. The spectrum shows the amplitude of each.',
    r's(t) = \t{Σ} A_n \sin(2π f_n t)',
    'хармоници честотна област frequency domain harmonics',
    ['haykin:2'],
    const Tx('Периодичен сигнал.', 'Periodic signal.'),
    [
      SceneDemo(
        [
          for (var i = 1; i <= 4; i++) p('A_$i', 'амплитуда на хармоник $i', 'amplitude of harmonic $i', '', [1.0, .5, 0.0, .3][i - 1], 0, 1),
          p('f_1', 'основна честота', 'fundamental frequency', 'Hz', 440, 20, 5000, log: true),
        ],
        [
          o('U_ef', 'ефективна стойност', 'RMS value', '', (v) => sqrt((sq(v['A_1']) + sq(v['A_2']) + sq(v['A_3']) + sq(v['A_4'])) / 2)),
          o('f_4', 'четвърти хармоник', 'fourth harmonic', 'Hz', (v) => 4 * v['f_1']),
        ],
        (v) => [
          st(
            'Честоти на хармониците',
            'Harmonic frequencies',
            r'f_4 = 4 f_1',
            'Хармониците са кратни на основната честота.',
            'Harmonics are multiples of the fundamental frequency.',
          ),
          st(
            'Теорема на Парсевал',
            'Parseval’s theorem',
            r'U_{ef} = \sqrt{\frac{A_1^2 + A_2^2 + A_3^2 + A_4^2}{2}}',
            'Мощностите на отделните честоти се събират.',
            'The powers of the individual frequencies add up.',
          ),
        ],
        (s) {
          final x = s.t * .3 % 2,
              g = s.plot(const Rect.fromLTWH(25, 25, 215, 215), 0, 2, -2.9, 2.9, x: 't/T'),
              cols = [C.teal, C.blue, C.violet, C.orange];
          double u(double t) => [for (var i = 1; i <= 4; i++) s['A_$i'] * sin(2 * pi * i * t)].fold(0.0, (a, b) => a + b);
          for (var i = 1; i <= 4; i++) {
            if (s['A_$i'] > 0) g.fn((t) => s['A_$i'] * sin(2 * pi * i * t), cols[i - 1].withValues(alpha: .6), w: 1.2, n: 300);
          }
          g.fn(u, C.yellow, w: 2.4, n: 300);
          g.dot(x, u(x), C.yellow);
          final h = s.plot(const Rect.fromLTWH(275, 60, 105, 180), 0, 5, 0, 1.1, x: 'n', y: 'Aₙ');
          for (var i = 1; i <= 4; i++) {
            s.line(h.at(i.toDouble(), 0), h.at(i.toDouble(), s['A_$i']), cols[i - 1], 9);
          }
        },
      ),
    ],
    uses: const Tx('Звук, радио, диагностика на машини.', 'Sound, radio, machine diagnostics.'),
  ),
  _e(
    'tc.fourier',
    Level.university,
    'Ред и преобразуване на Фурие',
    'Fourier series and transform',
    'Правоъгълният сигнал е сбор от нечетни синусоиди. Всяка следваща го прави по-точен.',
    'A square wave is a sum of odd sine waves. Each added term makes it more accurate.',
    r's = \frac{4}{π} \t{Σ} \frac{\sin(n ω t)}{n}',
    'хармоници Гибс Gibbs harmonics series',
    ['haykin:2'],
    const Tx('Периодичен сигнал.', 'Periodic signal.'),
    [
      SceneDemo(
        [
          p('K', 'брой синусоиди', 'number of sine waves', '', 5, 1, 30, integer: true),
          p('F', 'форма (0 правоъг., 1 триъг., 2 трион)', 'shape (0 square, 1 triangle, 2 saw)', '', 0, 0, 2, integer: true),
        ],
        [
          o('n_m', 'най-висок хармоник', 'highest harmonic', '', (v) => v['F'].round() == 2 ? v['K'] : 2 * v['K'] - 1),
          o('w', 'дял от мощността', 'fraction of the power', '', (v) {
            final f = v['F'].round();
            var e = 0.0;
            for (var i = 0; i < v['K']; i++) {
              e += sq(_four(f, i).$2) / 2;
            }
            return e / [1.0, 1 / 3, 1 / 3][f];
          }),
        ],
        (v) => [
          law(
            'Коефициенти',
            'Coefficients',
            [r'b_n = \frac{4}{π n}, n = 1, 3, 5', r'b_n = ±\frac{8}{π^2 n^2}, n = 1, 3, 5', r'b_n = \frac{2}{π n}(-1)^{n+1}'][v['F'].round()],
          ),
          v['F'].round() == 2
              ? law('Най-висок хармоник', 'Highest harmonic', r'n_m = K', '${v['K'].round()}', '${v['K'].round()}')
              : st('Най-висок хармоник', 'Highest harmonic', r'n_m = 2 K - 1'),
          law(
            'Точност',
            'Accuracy',
            null,
            'Избраните членове съдържат ${fmt(v['w'] * 100, 4)} % от мощността.',
            'The chosen terms contain ${fmt(v['w'] * 100, 4)} % of the power.',
          ),
        ],
        (s) {
          final f = s['F'].round(), k = s['K'].round(), ph = s.t * .9;
          // Въртящи се вектори: проекцията на края им рисува сигнала.
          var o0 = const Offset(85, 130);
          const r = 46.0;
          for (var i = 0; i < k; i++) {
            final (n, b) = _four(f, i);
            final a = n * ph;
            if (b.abs() * r > 1) s.circle(o0, b.abs() * r, C.line, w: .9);
            final q = o0 + Offset(b * r * cos(a), -b * r * sin(a));
            s.line(o0, q, C.teal, 1.8);
            o0 = q;
          }
          double u(double t) {
            var y = 0.0;
            for (var i = 0; i < k; i++) {
              final (n, b) = _four(f, i);
              y += b * sin(n * t);
            }
            return y;
          }

          final g = s.plot(const Rect.fromLTWH(185, 50, 195, 160), 0, 12, -80 / r, 80 / r);
          double ideal(double t) {
            final x = t / (2 * pi) % 1;
            return switch (f) {
              0 => x < .5 ? 1.0 : -1.0,
              1 =>
                x < .25
                    ? 4 * x
                    : x < .75
                    ? 2 - 4 * x
                    : 4 * x - 4,
              _ => x < .5 ? 2 * x : 2 * x - 2,
            };
          }

          g.fn((x) => ideal(ph - x), C.dim, w: 1, n: 500);
          g.fn((x) => u(ph - x), C.yellow, w: 2.2, n: 500);
          s.line(o0, Offset(185, o0.dy), C.yellow.withValues(alpha: .6), 1, true);
          s.circle(o0, 4, C.yellow, fill: true);
        },
      ),
    ],
    uses: const Tx('Обработка на сигнали, JPEG, MP3.', 'Signal processing, JPEG, MP3.'),
  ),
  _e(
    'tc.sampling',
    Level.school,
    'Дискретизация',
    'Sampling',
    'Сигналът се измерва през равни интервали. Ако отчетите са достатъчно чести, може да се възстанови точно.',
    'The signal is measured at equal intervals. If the samples are frequent enough, it can be restored exactly.',
    r's(t) = \t{Σ} s_n \t{sinc}(\frac{t}{T_s} - n)',
    'отчет възстановяване ЦАП sample reconstruction',
    ['haykin:3', 'shannon'],
    const Tx('Сигнал с ограничена честотна лента.', 'Band-limited signal.'),
    [
      SceneDemo(
        [
          p('f', 'честота на сигнала', 'signal frequency', 'kHz', 3, .5, 10, scale: 1e3),
          p('f_s', 'честота на отчитане', 'sampling frequency', 'kHz', 16, 2, 96, scale: 1e3, log: true),
          p('n', 'битове за отчет', 'bits per sample', '', 16, 8, 24, integer: true),
        ],
        [
          o('T_s', 'интервал', 'sampling interval', 's', (v) => 1 / v['f_s']),
          o('k', 'отчети за период', 'samples per period', '', (v) => v['f_s'] / v['f']),
          o('R', 'поток от данни', 'data rate', 'bit/s', (v) => v['f_s'] * v['n']),
        ],
        (v) => [
          st('Интервал', 'Interval', r'T_s = \frac{1}{f_s}'),
          st(
            'Отчети за период',
            'Samples per period',
            r'k = \frac{f_s}{f}',
            v['k'] > 2 ? 'Повече от два – сигналът се възстановява.' : 'Не повече от два – сигналът не може да се възстанови.',
            v['k'] > 2 ? 'More than two – the signal can be restored.' : 'Not more than two – the signal cannot be restored.',
          ),
          st('Поток от данни', 'Data rate', r'R = f_s n'),
        ],
        (s) {
          final k = s['k'], g = s.plot(const Rect.fromLTWH(30, 40, 350, 190), 0, 4, -1.3, 1.3, x: 't/T'), x = s.t * .35 % 4;
          double f(double t) => sin(2 * pi * t + .6);
          double rec(double t) {
            var y = 0.0;
            final c = (t * k).round();
            for (var i = c - 60; i <= c + 60; i++) {
              final z = t * k - i;
              y += f(i / k) * (z.abs() < 1e-9 ? 1 : sin(pi * z) / (pi * z)) * .5 * (1 + cos(pi * z / 61));
            }
            return y;
          }

          g.fn(f, C.teal, w: 2);
          g.pts(memo('smp', [k], () => [for (var i = 0; i <= 200; i++) (i / 50, rec(i / 50).clamp(-1.3, 1.3))]), C.orange, w: 1.6);
          for (var i = 0; i / k <= 4 && i < 400; i++) {
            if (i / k > x) break;
            s.line(g.at(i / k, 0), g.at(i / k, f(i / k)), C.yellow, 1.2);
            g.dot(i / k, f(i / k), C.yellow, size: 2.8);
          }
          g.vline(x, C.yellow);
          s.mid(tr('сигнал', 'signal'), const Offset(90, 20), c: C.teal, bold: true);
          s.mid(tr('отчети', 'samples'), const Offset(190, 20), c: C.yellow, bold: true);
          s.mid(tr('възстановен', 'restored'), const Offset(300, 20), c: C.orange, bold: true);
        },
      ),
    ],
    uses: const Tx('Цифров звук, измерване.', 'Digital audio, measurement.'),
  ),
  _e(
    'tc.nyquist',
    Level.school,
    'Теорема на Найкуист–Шанън',
    'Nyquist–Shannon theorem',
    'Честотата на отчитане трябва да е повече от два пъти най-високата честота в сигнала. Иначе се появява фалшива честота.',
    'The sampling frequency must exceed twice the highest signal frequency. Otherwise a false frequency appears.',
    r'f_s > 2 f_m',
    'наслагване фалшива честота aliasing',
    ['shannon', 'haykin:3'],
    const Tx('Сигнал с ограничена честотна лента.', 'Band-limited signal.'),
    [
      SceneDemo(
        [
          p('f', 'честота на сигнала', 'signal frequency', 'kHz', 7, .5, 20, scale: 1e3),
          p('f_s', 'честота на отчитане', 'sampling frequency', 'kHz', 8, 2, 48, scale: 1e3),
        ],
        [
          o('f_N', 'граница на Найкуист', 'Nyquist limit', 'Hz', (v) => v['f_s'] / 2),
          o('m', 'най-близко кратно', 'nearest multiple', '', (v) => (v['f'] / v['f_s']).roundToDouble()),
          o('f_a', 'видима честота', 'apparent frequency', 'Hz', (v) => (v['f'] - v['m'] * v['f_s']).abs()),
        ],
        (v) => [
          st('Граница на Найкуист', 'Nyquist limit', r'f_N = \frac{f_s}{2}'),
          law(
            'Проверка',
            'Check',
            v['f'] < v['f_N'] ? r'f < f_N' : r'f ≥ f_N',
            v['f'] < v['f_N'] ? 'Условието е изпълнено – сигналът се предава вярно.' : 'Условието е нарушено – появява се фалшива честота.',
            v['f'] < v['f_N'] ? 'The condition is met – the signal is preserved.' : 'The condition is violated – a false frequency appears.',
          ),
          st(
            'Видима честота',
            'Apparent frequency',
            r'f_a = |f - m f_s|',
            'm е най-близкото цяло число до f/f_s.',
            'm is the integer nearest to f/f_s.',
          ),
        ],
        (s) {
          final n = 10.0,
              r = s['f'] / s['f_s'],
              ra = r - s['m'],
              x = s.t * 1.1 % n,
              bad = s['f'] >= s['f_N'],
              g = s.plot(const Rect.fromLTWH(30, 30, 350, 140), 0, n, -1.25, 1.25, x: 't/Tₛ');
          g.fn((t) => cos(2 * pi * r * t), C.teal, w: 1.5, n: 900);
          g.fn((t) => cos(2 * pi * ra * t), bad ? C.red : C.orange, w: 2.4, n: 400);
          for (var i = 0; i <= x; i++) {
            g.dot(i.toDouble(), cos(2 * pi * r * i), C.yellow, size: 4);
          }
          g.vline(x, C.yellow);
          final h = s.plot(const Rect.fromLTWH(30, 205, 350, 45), 0, 2.2, 0, 1.2, x: 'f/fₛ');
          s.rect(Rect.fromPoints(h.at(0, 1.1), h.at(.5, 0)), C.green.withValues(alpha: .16), fill: true);
          if (r < 2.2) s.line(h.at(r, 0), h.at(r, 1), C.teal, 4);
          s.line(h.at(ra.abs(), 0), h.at(ra.abs(), .8), bad ? C.red : C.orange, 4);
          h.vline(.5, C.green, 'f_N');
        },
      ),
    ],
    uses: const Tx('Звукозапис (44,1 kHz), осцилоскопи.', 'Audio recording (44.1 kHz), oscilloscopes.'),
  ),
];

/// n-ти член на реда: (номер на хармоника, коефициент).
(int, double) _four(int f, int i) => switch (f) {
  0 => (2 * i + 1, 4 / (pi * (2 * i + 1))),
  1 => (2 * i + 1, (i.isEven ? 8 : -8) / sq(pi * (2 * i + 1))),
  _ => (i + 1, (i.isEven ? 2 : -2) / (pi * (i + 1))),
};

/// Повторяем гаусов шум за даден номер на отчет.
double _gauss(int i) => sqrt(-2 * log(max(rnd(i, 31), 1e-9))) * cos(2 * pi * rnd(i, 47));
