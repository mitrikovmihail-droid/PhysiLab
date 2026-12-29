import 'dsl.dart';

const _sr = Tx('Инерциални отправни системи, без гравитация.', 'Inertial frames, no gravity.');
const _schem = Tx('Размерите и разстоянията са условни.', 'Sizes and distances are schematic.');
double _g(double b) => 1 / sqrt(1 - b * b);
final _beta = p('β', 'скорост като дял от c', 'speed as a fraction of c', '', .8, 0, .99);
const mE = K.mEarth, rE = K.rEarth, mS = K.mSun;

void stars(Pen s, [int n = 60, int salt = 0]) {
  for (var i = 0; i < n; i++) {
    s.circle(
      Offset(rnd(i, 11 + salt) * 400, rnd(i, 12 + salt) * 300),
      .5 + rnd(i, 13) * .8,
      C.text.withValues(alpha: .25 + .4 * rnd(i, 14)),
      fill: true,
    );
  }
}

void rocket(Pen s, Offset o, double len, Color c) {
  final h = 11.0;
  s.poly(
    [
      o + Offset(-len / 2, -h),
      o + Offset(len / 2 - len * .25, -h),
      o + Offset(len / 2, 0),
      o + Offset(len / 2 - len * .25, h),
      o + Offset(-len / 2, h),
    ],
    c,
    fill: true,
    close: true,
  );
  s.poly(
    [o + Offset(-len / 2, -h), o + Offset(-len / 2 - 8 * len / 90, -h - 7), o + Offset(-len / 2 + 14 * len / 90, -h)],
    c,
    fill: true,
    close: true,
  );
  s.poly([o + Offset(-len / 2, h), o + Offset(-len / 2 - 8 * len / 90, h + 7), o + Offset(-len / 2 + 14 * len / 90, h)], c, fill: true, close: true);
  s.circle(o + Offset(len * .12, 0), 4, C.bg, fill: true);
}

/// Решава уравнението на Кеплер M = E − e·sin E.
double kepler(double M, double e) {
  var E = M;
  for (var i = 0; i < 30; i++) {
    E -= (E - e * sin(E) - M) / (1 - e * cos(E));
  }
  return E;
}

const planets = <(String, String, double, double, double, Color)>[
  // име, голяма полуос (AU), ексцентрицитет, маса (M⊕)
  ('Меркурий', 'Mercury', .3871, .2056, .0553, C.steel),
  ('Венера', 'Venus', .7233, .0068, .815, C.orange),
  ('Земя', 'Earth', 1, .0167, 1, C.blue),
  ('Марс', 'Mars', 1.5237, .0934, .1074, C.red),
  ('Юпитер', 'Jupiter', 5.2034, .0484, 317.8, C.orange),
  ('Сатурн', 'Saturn', 9.5371, .0539, 95.16, C.yellow),
  ('Уран', 'Uranus', 19.1913, .0473, 14.54, C.teal),
  ('Нептун', 'Neptune', 30.069, .0086, 17.15, C.blue),
];

/// Разстояние и възраст в плоска ΛCDM Вселена.
double _energy(double z, double om) => sqrt(om * pow(1 + z, 3) + 1 - om);

final relativity = <Entry>[
  Entry(
    're.dilation',
    Cat.relativity,
    Level.school,
    const Tx('Специална относителност: забавяне на времето', 'Special relativity: time dilation'),
    const Tx(
      'Скоростта на светлината е еднаква за всички. Затова движещият се часовник тиктака по-бавно, гледан отстрани.',
      'The speed of light is the same for everyone. Therefore a moving clock ticks more slowly as seen from outside.',
    ),
    formula: r'Δt = \frac{Δt_0}{\sqrt{1 - \frac{v^2}{c^2}}}',
    tags: 'светлинен часовник айнщайн сто близнаци мюон light clock einstein twins muon',
    src: ['up3:5'],
    cond: _sr,
    uses: const Tx('Време на живот на мюоните, GPS, ускорители.', 'Muon lifetimes, GPS, accelerators.'),
    demos: [
      SceneDemo(
        [_beta, p('t_0', 'собствено време', 'proper time', 's', 1, .1, 10)],
        [
          o('γ', 'Лоренцов фактор', 'Lorentz factor', '', (v) => _g(v['β'])),
          o('t', 'време за неподвижен наблюдател', 'time for the observer at rest', 's', (v) => v['γ'] * v['t_0']),
          o('v', 'скорост', 'speed', 'm/s', (v) => v['β'] * K.c),
        ],
        (v) => [
          st('Скорост', 'Speed', r'v = β c'),
          st('Лоренцов фактор', 'Lorentz factor', r'γ = \frac{1}{\sqrt{1 - β^2}}'),
          st(
            'Забавено време',
            'Dilated time',
            r't = γ t_0',
            'Светлината в движещия се часовник изминава по-дълъг път със същата скорост.',
            'Light in the moving clock travels a longer path at the same speed.',
          ),
        ],
        (s) {
          // И в двата часовника светлината се движи с еднаква скорост на екрана.
          const h = 90.0, c = 90.0;
          final b = s['β'], g = s['γ'], t = s.t;
          void clock(double x, double y, double ph, Color col) {
            s.line(Offset(x - 16, y), Offset(x + 16, y), C.line, 4);
            s.line(Offset(x - 16, y + h), Offset(x + 16, y + h), C.line, 4);
            final u = ph % 2, q = Offset(x, y + h - h * (u < 1 ? u : 2 - u));
            s.glow(q, 12, col, .9);
            s.circle(q, 3.5, col, fill: true);
          }

          clock(60, 50, t * c / h, C.yellow);
          s.text(tr('в покой', 'at rest'), const Offset(60, 158), align: 0, c: C.dim);
          s.text(
            tr('${(t * c / h / 2).floor()} такта', 'ticks: ${(t * c / h / 2).floor()}'),
            const Offset(60, 30),
            align: 0,
            bold: true,
            c: C.yellow,
          );
          final span = 250 / max(b * c, 1), tt = cyc(t, min(span, 12)), x = 130 + b * c * tt, ph = tt * c / h / g;
          final n = (ph).floor(), pts = <Offset>[];
          for (var i = 0; i <= n; i++) {
            pts.add(Offset(130 + b * c * i * h * g / c, i.isEven ? 50 + h : 50));
          }
          final u = ph % 2;
          pts.add(Offset(x, 50 + h - h * (u < 1 ? u : 2 - u)));
          s.poly(pts, C.teal.withValues(alpha: .7), w: 1.6);
          clock(x, 50, ph, C.teal);
          s.text(tr('в движение', 'moving'), const Offset(260, 158), align: 0, c: C.dim);
          s.vec(Offset(x, 30), 20 + 30 * b, 0, C.orange, label: 'v');
          final pl = s.plot(const Rect.fromLTWH(60, 188, 300, 70), 0, 1, 1, 8, x: 'v / c', y: 'γ');
          pl.fn((x) => min(8, _g(min(x, .9999))), C.violet);
          pl.dot(b, g, C.yellow, guides: true, label: 'γ = ${fmt(g, 3)}');
          s.text(s.val('t'), const Offset(388, 14), align: 1, c: C.teal, bold: true, size: 13);
        },
      ),
    ],
  ),
  Entry(
    're.contraction',
    Cat.relativity,
    Level.school,
    const Tx('Скъсяване на дължините', 'Length contraction'),
    const Tx(
      'Движещо се тяло изглежда по-късо по посоката на движение. В собствената си система то остава непроменено.',
      'A moving body is measured shorter along its direction of motion. In its own frame it is unchanged.',
    ),
    formula: r'L = L_0 \sqrt{1 - \frac{v^2}{c^2}}',
    tags: 'лоренц lorentz',
    src: ['up3:5'],
    cond: _sr,
    limits: const Tx(
      'Показана е измерената (едновременна) дължина, а не изгледът с отчетено закъснение на светлината.',
      'The measured (simultaneous) length is shown, not the appearance including light travel time.',
    ),
    demos: [
      SceneDemo(
        [_beta, p('L_0', 'собствена дължина', 'proper length', 'm', 100, 1, 500)],
        [
          o('γ', 'Лоренцов фактор', 'Lorentz factor', '', (v) => _g(v['β'])),
          o('L', 'измерена дължина', 'measured length', 'm', (v) => v['L_0'] / v['γ']),
        ],
        (v) => [
          st('Лоренцов фактор', 'Lorentz factor', r'γ = \frac{1}{\sqrt{1 - β^2}}'),
          st(
            'Скъсена дължина',
            'Contracted length',
            r'L = \frac{L_0}{γ}',
            'Размерите напречно на движението не се променят.',
            'Dimensions across the motion do not change.',
          ),
        ],
        (s) {
          stars(s);
          rocket(s, const Offset(150, 80), 180, C.steel);
          s.dim(const Offset(60, 112), const Offset(240, 112), 'L₀ = ${fq(s['L_0'], 'm', 3)}');
          s.text(tr('в собствената система', 'in its own frame'), const Offset(12, 40), c: C.dim);
          final l = 180 / s['γ'], x = (s.t * (30 + 150 * s['β'])) % 560 - 80;
          rocket(s, Offset(x, 190), l, C.teal);
          s.dim(Offset(x - l / 2, 222), Offset(x + l / 2, 222), 'L = ${fq(s['L'], 'm', 3)}');
          s.vec(Offset(x + l / 2 + 6, 190), 40 * s['β'], 0, C.orange, label: 'v');
          s.text(tr('за неподвижен наблюдател', 'for an observer at rest'), const Offset(12, 150), c: C.dim);
          s.text('γ = ${fmt(s['γ'], 4)}', const Offset(388, 24), align: 1, c: C.yellow, bold: true, size: 14);
        },
      ),
    ],
  ),
  Entry(
    're.lorentz',
    Cat.relativity,
    Level.university,
    const Tx('Лоренцови трансформации', 'Lorentz transformations'),
    const Tx(
      'Свързват координатите и времето на едно събитие в две системи, движещи се една спрямо друга. Едновременността е относителна.',
      'They relate the coordinates and time of an event in two relatively moving frames. Simultaneity is relative.',
    ),
    formula: r"x' = γ (x - v t),  t' = γ (t - \frac{v x}{c^2})",
    tags: 'минковски пространство-време едновременност интервал minkowski spacetime simultaneity interval',
    src: ['up3:5', 'griff:12'],
    cond: _sr,
    demos: [
      SceneDemo(
        [p('β', 'скорост v/c', 'speed v/c', '', .5, -.9, .9), p('x', 'координата', 'position', 'm', 2, -4, 4), p('w', 'ct', 'ct', 'm', 3, -1, 5)],
        [
          o('γ', 'Лоренцов фактор', 'Lorentz factor', '', (v) => _g(v['β'])),
          o("x_1", "x′", "x′", 'm', (v) => v['γ'] * (v['x'] - v['β'] * v['w'])),
          o('w_1', "ct′", "ct′", 'm', (v) => v['γ'] * (v['w'] - v['β'] * v['x'])),
          o('S', 'интервал s² = (ct)² − x²', 'interval s² = (ct)² − x²', 'm²', (v) => sq(v['w']) - sq(v['x'])),
        ],
        (v) => [
          st('Лоренцов фактор', 'Lorentz factor', r'γ = \frac{1}{\sqrt{1 - β^2}}'),
          st('Нова координата x′', 'New coordinate x′', r"x_1 = γ (x - β w)", 'w = ct, x₁ = x′, w₁ = ct′', 'w = ct, x₁ = x′, w₁ = ct′'),
          st('Ново време ct′', 'New time ct′', r"w_1 = γ (w - β x)"),
          st(
            'Интервалът е един и същ',
            'The interval is invariant',
            r"S = w_1^2 - x_1^2",
            v['S'] > 0 ? 'Времеподобен – възможна е причинна връзка.' : 'Пространственоподобен – няма причинна връзка.',
            v['S'] > 0 ? 'Time-like – a causal link is possible.' : 'Space-like – no causal link.',
          ),
        ],
        (s) {
          const o0 = Offset(170, 220), u = 30.0;
          Offset q(double x, double w) => o0 + Offset(x, -w) * u;
          final b = s['β'], g = s['γ'];
          s.canvas.save();
          s.canvas.clipRect(const Rect.fromLTRB(20, 20, 320, 280));
          for (var i = -8; i <= 8; i++) {
            // Мрежа на движещата се система.
            final a = i.toDouble();
            s.line(q(g * (a - 12 * b), g * (-12 + a * b)), q(g * (a + 12 * b), g * (12 + a * b)), C.violet.withValues(alpha: .35), 1);
            s.line(q(g * (-12 + b * a), g * (a - 12 * b)), q(g * (12 + b * a), g * (a + 12 * b)), C.violet.withValues(alpha: .35), 1);
            s.line(q(a, -12), q(a, 12), C.grid, .7);
            s.line(q(-12, a), q(12, a), C.grid, .7);
          }
          s.line(q(-9, -9), q(9, 9), C.yellow, 1.4, true);
          s.line(q(9, -9), q(-9, 9), C.yellow, 1.4, true);
          s.arrow(q(-5, 0), q(4.9, 0), C.text, label: 'x', w: 1.8);
          s.arrow(q(0, -2), q(0, 6), C.text, label: 'ct', w: 1.8);
          s.arrow(q(-4 * g, -4 * g * b), q(4 / max(1, b.abs() + .6) * g * .9, 4 / max(1, b.abs() + .6) * g * b * .9), C.violet, label: "x′", w: 1.8);
          final k = 5.4 / g / 1.0;
          s.arrow(q(-1.5 * g * b, -1.5 * g), q(k * g * b, k * g), C.violet, label: "ct′", w: 1.8);
          final m = cyc(s.t, 4) * 1.6;
          s.ball(q(b * m, m), 5, C.teal);
          s.canvas.restore();
          final e = q(s['x'], s['w']);
          s.glow(e, 14, C.orange, .8);
          s.circle(e, 5, C.orange, fill: true);
          for (final (i, l, c) in [
            (0, 'x = ${fmt(s['x'], 3)} m', C.text),
            (1, 'ct = ${fmt(s['w'], 3)} m', C.text),
            (3, "x′ = ${fmt(s['x_1'], 3)} m", C.violet),
            (4, "ct′ = ${fmt(s['w_1'], 3)} m", C.violet),
            (6, 's² = ${fmt(s['S'], 3)} m²', C.orange),
          ]) {
            s.text(l, Offset(392, 60 + i * 20), align: 1, c: c, bold: true);
          }
          s.text(tr('– – светлина', '– – light'), const Offset(392, 220), align: 1, c: C.yellow, size: 10);
        },
      ),
    ],
  ),
  Entry(
    're.velocity',
    Cat.relativity,
    Level.university,
    const Tx('Релативистично събиране на скорости', 'Relativistic velocity addition'),
    const Tx(
      'Скоростите не се събират просто. Резултатът никога не надхвърля скоростта на светлината.',
      'Velocities do not simply add. The result never exceeds the speed of light.',
    ),
    formula: r"w = \frac{u + v}{1 + \frac{u v}{c^2}}",
    tags: 'скорост светлина speed limit',
    src: ['up3:5'],
    cond: const Tx('Успоредни скорости.', 'Parallel velocities.'),
    demos: [
      SceneDemo(
        [
          p('u', 'скорост на снаряда спрямо кораба (в c)', 'projectile speed relative to the ship (in c)', '', .6, 0, 1),
          p('v', 'скорост на кораба (в c)', 'ship speed (in c)', '', .7, 0, .99),
        ],
        [
          o('w_k', 'класически сбор', 'classical sum', '', (v) => v['u'] + v['v']),
          o('w', 'действителна скорост (в c)', 'actual speed (in c)', '', (v) => (v['u'] + v['v']) / (1 + v['u'] * v['v'])),
        ],
        (v) => [
          st('Класическо събиране (неточно)', 'Classical addition (inaccurate)', r'w_k = u + v'),
          st(
            'Релативистично събиране',
            'Relativistic addition',
            r'w = \frac{u + v}{1 + u v}',
            'Скоростите са в единици c.',
            'Speeds are in units of c.',
          ),
        ],
        (s) {
          stars(s, 40);
          final t = cyc(s.t, 5), a = 60 + s['v'] * 62 * t, b = 60 + s['w'] * 62 * t, c = 60 + 62 * t;
          s.line(const Offset(60, 30), const Offset(60, 170), C.dim, 1, true);
          s.text('v = ${fmt(s['v'], 3)} c', const Offset(10, 48), c: C.steel, bold: true);
          rocket(s, Offset(a, 65), 44, C.steel);
          s.text('w = ${fmt(s['w'], 4)} c', const Offset(10, 95), c: C.orange, bold: true);
          s.ball(Offset(b, 110), 6, C.orange);
          s.text('c', const Offset(10, 138), c: C.yellow, bold: true);
          s.poly([for (var i = 0; i <= 20; i++) Offset(c - 10 + i, 150 + 5 * sin(i * .9))], C.yellow, w: 2);
          final pl = s.plot(const Rect.fromLTWH(60, 195, 300, 68), 0, 1, 0, 2, x: 'u / c', y: 'w / c');
          pl.fn((x) => x + s['v'], C.dim, w: 1.2);
          pl.fn((x) => (x + s['v']) / (1 + x * s['v']), C.orange, w: 2.2);
          pl.hline(1, C.yellow, 'c');
          pl.dot(s['u'], s['w'], C.orange, guides: true);
        },
      ),
    ],
  ),
  Entry(
    're.emc2',
    Cat.relativity,
    Level.school,
    const Tx('E = mc² и релативистична енергия', 'E = mc² and relativistic energy'),
    const Tx(
      'Масата е форма на енергия. Кинетичната енергия расте неограничено, когато скоростта наближава c.',
      'Mass is a form of energy. Kinetic energy grows without limit as the speed approaches c.',
    ),
    formula: r'E = m c^2',
    tags: 'енергия на покой импулс еквивалентност маса и енергия rest energy momentum mass–energy equivalence',
    src: ['up3:5'],
    cond: _sr,
    uses: const Tx('Ядрена енергия, PET, ускорители на частици.', 'Nuclear energy, PET, particle accelerators.'),
    demos: [
      SceneDemo(
        [
          p('m', 'маса', 'mass', 'g', 1, 1e-3, 1000, scale: 1e-3, log: true),
          p('β', 'скорост като дял от c', 'speed as a fraction of c', '', .6, 0, .995),
        ],
        [
          o('E_0', 'енергия на покой', 'rest energy', 'J', (v) => v['m'] * K.c * K.c),
          o('γ', 'Лоренцов фактор', 'Lorentz factor', '', (v) => _g(v['β'])),
          o('E_k', 'кинетична енергия', 'kinetic energy', 'J', (v) => (v['γ'] - 1) * v['E_0']),
          o('p', 'импулс', 'momentum', 'kg·m/s', (v) => v['γ'] * v['m'] * v['β'] * K.c),
          o('E', 'пълна енергия', 'total energy', 'J', (v) => v['γ'] * v['E_0']),
        ],
        (v) => [
          st('Енергия на покой', 'Rest energy', r'E_0 = m c^2'),
          st('Лоренцов фактор', 'Lorentz factor', r'γ = \frac{1}{\sqrt{1 - β^2}}'),
          st('Импулс', 'Momentum', r'p = γ m β c'),
          st('Кинетична енергия', 'Kinetic energy', r'E_k = (γ - 1) E_0'),
          st('Връзка енергия–импулс', 'Energy–momentum relation', r'E = \sqrt{(p c)^2 + (m c^2)^2}'),
        ],
        (s) {
          s.ball(const Offset(60, 70), 14 + 3 * sin(s.t * 2), C.orange, 'm');
          for (var i = 0; i < 10; i++) {
            final u = (s.t * .6 + i / 10) % 1, a = i * .628;
            s.glow(const Offset(60, 70) + Offset(cos(a), sin(a)) * (20 + 34 * u), 5, C.yellow, 1 - u);
          }
          s.text(s.val('E_0'), const Offset(140, 40), c: C.yellow, bold: true, size: 15);
          s.text(tr('≈ ${fmt(s['E_0'] / 3.6e12, 3)} GWh', '≈ ${fmt(s['E_0'] / 3.6e12, 3)} GWh'), const Offset(140, 62), c: C.dim);
          s.text(s.val('E_k'), const Offset(140, 88), c: C.teal, bold: true, size: 13);
          final pl = s.plot(const Rect.fromLTWH(50, 135, 330, 125), 0, 1, 0, 5, x: 'v / c', y: 'E_k / mc²');
          pl.fn((x) => min(5, _g(min(x, .9999)) - 1), C.teal, w: 2.4, n: 300);
          pl.fn((x) => x * x / 2, C.dim, w: 1.4);
          pl.dot(s['β'], min(5, s['γ'] - 1), C.yellow, guides: true);
          s.text(tr('сиво: класическа формула mv²/2', 'grey: classical mv²/2'), const Offset(200, 282), align: 0, size: 10, c: C.dim);
        },
      ),
    ],
  ),
  Entry(
    're.redshift',
    Cat.relativity,
    Level.school,
    const Tx('Червено отместване', 'Redshift'),
    const Tx(
      'Светлината от отдалечаващ се източник се измества към червеното, а от приближаващ – към синьото.',
      'Light from a receding source is shifted toward red, from an approaching one toward blue.',
    ),
    formula: r'1 + z = \sqrt{\frac{1 + β}{1 - β}}',
    tags: 'доплер спектър галактика doppler blueshift galaxy',
    src: ['up3:5', 'hartle:5'],
    cond: const Tx(
      'Релативистичен ефект на Доплер при движение по линията на наблюдение.',
      'Relativistic Doppler effect for motion along the line of sight.',
    ),
    demos: [
      SceneDemo(
        [
          p('β', 'скорост на отдалечаване v/c', 'recession speed v/c', '', .1, -.5, .8),
          p('λ_0', 'излъчена дължина', 'emitted wavelength', 'nm', 500, 380, 700, scale: 1e-9),
        ],
        [
          o('q', 'отношение на дължините 1 + z', 'wavelength ratio 1 + z', '', (v) => sqrt((1 + v['β']) / (1 - v['β']))),
          o('z', 'червено отместване', 'redshift', '', (v) => v['q'] - 1),
          o('λ', 'приета дължина', 'observed wavelength', 'm', (v) => v['λ_0'] * v['q']),
        ],
        (v) => [
          st('Отношение на дължините', 'Wavelength ratio', r'q = \sqrt{\frac{1 + β}{1 - β}}'),
          st(
            'Червено отместване',
            'Redshift',
            r'z = q - 1',
            v['z'] < 0 ? 'z < 0 – синьо отместване (приближаване).' : 'z ≥ 0 – отдалечаване.',
            v['z'] < 0 ? 'z < 0 – blueshift (approach).' : 'z ≥ 0 – recession.',
          ),
          st('Приета дължина', 'Observed wavelength', r'λ = λ_0 q'),
        ],
        (s) {
          stars(s, 30);
          Color col(double nm) => nm > 750 ? const Color(0xFF7A1010) : (nm < 380 ? C.violet : wavelengthColor(nm));
          final b = s['β'], x = 90 - b * 40 * sin(0) - b * 30 * (cyc(s.t, 4) - 2);
          s.glow(Offset(x, 70), 26, C.yellow, .8);
          s.ball(Offset(x, 70), 9, C.yellow);
          s.vec(Offset(x, 40), -b * 70, 0, C.orange, label: 'v');
          final wl = 16 * s['q'];
          s.poly(
            [for (var i = 0; i <= 230; i++) Offset(x + 14 + i * (340 - x) / 230, 70 + 9 * sin(2 * pi * (i * (340 - x) / 230 / wl - s.t * 1.5)))],
            col(s['λ'] * 1e9),
            w: 2,
          );
          s.ball(const Offset(365, 70), 9, C.blue);
          double px(double nm) => 20 + (nm - 300) / 700 * 360;
          for (final (y, k) in [(130.0, 1.0), (190.0, s['q'])]) {
            s.rect(Rect.fromLTWH(20, y, 360, 34), const Color(0xFF05080F), fill: true);
            for (var i = 0; i < 360; i += 2) {
              final nm = 300 + i / 360 * 700;
              if (nm > 380 && nm < 750) s.rect(Rect.fromLTWH(20.0 + i, y, 2.4, 34), wavelengthColor(nm).withValues(alpha: .8), fill: true);
            }
            for (final l in [410.2, 434.0, 486.1, 656.3]) {
              if (l * k < 1000 && l * k > 300) s.line(Offset(px(l * k), y), Offset(px(l * k), y + 34), const Color(0xFF05080F), 2.6);
            }
            final m = s['λ_0'] * 1e9 * k;
            if (m < 1000 && m > 300) s.arrow(Offset(px(m), y - 12), Offset(px(m), y - 1), C.text, w: 2);
          }
          s.text(tr('в лабораторията', 'in the laboratory'), const Offset(20, 173), size: 10, c: C.dim);
          s.text(tr('от източника', 'from the source'), const Offset(20, 233), size: 10, c: C.dim);
          s.text('z = ${fmt(s['z'], 3)}   λ = ${fmt(s['λ'] * 1e9, 4)} nm', const Offset(200, 262), align: 0, c: C.yellow, bold: true, size: 14);
        },
      ),
    ],
  ),
  Entry(
    're.general',
    Cat.relativity,
    Level.advanced,
    const Tx('Основи на общата теория на относителността', 'Basics of general relativity'),
    const Tx(
      'Гравитацията е изкривяване на пространство-времето. Близо до маса часовниците вървят по-бавно, а светлината променя посоката и честотата си.',
      'Gravity is the curvature of spacetime. Near a mass clocks run slower and light changes direction and frequency.',
    ),
    formula: r'Δτ = Δt \sqrt{1 - \frac{2 G M}{r c^2}}',
    tags: 'ото гравитационно забавяне gps кривина curvature equivalence',
    src: ['hartle:9', 'hartle:6'],
    cond: const Tx(
      'Външна метрика на Шварцшилд, невъртяща се сферична маса; кръгова орбита за спътника.',
      'Exterior Schwarzschild metric, non-rotating spherical mass; circular satellite orbit.',
    ),
    limits: const Tx(
      'Мрежата е нагледна (повърхнина на Флам с увеличена дълбочина).',
      'The grid is illustrative (Flamm surface with exaggerated depth).',
    ),
    uses: const Tx('GPS коригира часовниците с около 38 µs на денонощие.', 'GPS corrects its clocks by about 38 µs per day.'),
    demos: [
      SceneDemo(
        [p('h', 'височина на орбитата', 'orbit altitude', 'km', 20200, 300, 36000, scale: 1e3)],
        [
          o('r', 'радиус на орбитата', 'orbit radius', 'm', (v) => rE + v['h']),
          o(
            'δ_g',
            'гравитационен ефект за денонощие',
            'gravitational effect per day',
            's',
            (v) => 86400 * K.gG * mE / sq(K.c) * (1 / rE - 1 / v['r']),
          ),
          o('v', 'скорост на спътника', 'satellite speed', 'm/s', (v) => sqrt(K.gG * mE / v['r'])),
          o('δ_v', 'ефект от движението за денонощие', 'motion effect per day', 's', (v) => -86400 * sq(v['v'] / K.c) / 2),
          o('δ', 'общо избързване', 'total gain', 's', (v) => v['δ_g'] + v['δ_v']),
        ],
        (v) => [
          law('Уравнения на Айнщайн', 'Einstein field equations', r'G_{μν} = \frac{8 π G}{c^4} T_{μν}'),
          CalcStep(
            const Tx('Гравитационен ефект', 'Gravitational effect'),
            formula: r'δ_g = 86400 \frac{G M}{c^2} (\frac{1}{R_E} - \frac{1}{r})',
            vars: const {'M': mE, 'R_E': rE},
            unit: 's',
            note: const Tx('Високо часовникът избързва.', 'Higher up the clock runs faster.'),
          ),
          CalcStep(const Tx('Скорост по орбитата', 'Orbital speed'), formula: r'v = \sqrt{\frac{G M}{r}}', vars: const {'M': mE}, unit: 'm/s'),
          st('Ефект от движението', 'Effect of motion', r'δ_v = -86400 \frac{v^2}{2 c^2}'),
          st('Общо за денонощие', 'Total per day', r'δ = δ_g + δ_v', null, null, 1e-5),
        ],
        (s) {
          const o0 = Offset(165, 130);
          double f(double r) => -1.15 / sqrt(r * r + .35);
          final seg = s.q.level >= 2 ? 22 : 14;
          for (var i = -7; i <= 7; i++) {
            for (final ax in [true, false]) {
              s.poly(
                [
                  for (var j = 0; j <= seg; j++)
                    () {
                      final a = i / 7 * 2.6, b = (j / seg * 2 - 1) * 2.6;
                      return s.p3(ax ? a : b, ax ? b : a, f(sqrt(a * a + b * b)) + .3, o: o0, s: 54).$1;
                    }(),
                ],
                C.blue.withValues(alpha: .5),
                w: 1,
              );
            }
          }
          s.ball(s.p3(0, 0, f(0) + .75, o: o0, s: 54).$1, 20, C.blue);
          final R = .9 + 1.4 * s['h'] / 3.6e7, a = s.t * 1.1 * pow(1.6 / R, 1.5);
          s.ball(s.p3(R * cos(a), R * sin(a), f(R) + .45, o: o0, s: 54).$1, 5, C.orange);
          void clk(Offset c, double w, String l, Color col) {
            s.circle(c, 20, col, w: 2);
            s.line(c, c + Offset(sin(w), -cos(w)) * 15, col, 2);
            s.text(l, c + const Offset(0, 30), align: 0, size: 10, c: col);
          }

          clk(const Offset(352, 60), s.t, tr('на Земята', 'on Earth'), C.blue);
          clk(const Offset(352, 140), s.t * (1 + s['δ'] * 3000), tr('в орбита', 'in orbit'), C.orange);
          s.text('δ = ${fmt(s['δ'] * 1e6, 3)} µs / ${tr('денонощие', 'day')}', const Offset(200, 250), align: 0, c: C.yellow, bold: true, size: 14);
          s.text(
            tr(
              'гравитация ${fmt(s['δ_g'] * 1e6, 3)} µs, движение ${fmt(s['δ_v'] * 1e6, 3)} µs',
              'gravity ${fmt(s['δ_g'] * 1e6, 3)} µs, motion ${fmt(s['δ_v'] * 1e6, 3)} µs',
            ),
            const Offset(200, 272),
            align: 0,
            c: C.dim,
          );
        },
        is3d: true,
      ),
    ],
  ),
  Entry(
    're.kepler12',
    Cat.relativity,
    Level.school,
    const Tx('Закони на Кеплер I и II', 'Kepler’s laws I and II'),
    const Tx(
      'Планетите се движат по елипси със Слънцето в единия фокус. Радиус-векторът описва равни площи за равни времена.',
      'Planets move on ellipses with the Sun at one focus. The radius vector sweeps equal areas in equal times.',
    ),
    formula: r'r = \frac{a (1 - e^2)}{1 + e \cos ν}',
    tags: 'елипса площи перихелий ellipse areas perihelion',
    src: ['up1:13'],
    cond: const Tx('Две тела, масата на планетата е пренебрежима.', 'Two bodies, planet mass negligible.'),
    demos: [
      SceneDemo(
        [
          p('a', 'голяма полуос', 'semi-major axis', 'AU', 1, .3, 30, scale: K.au),
          p('e', 'ексцентрицитет', 'eccentricity', '', .5, 0, .85),
          p('M', 'маса на звездата', 'star mass', 'M☉', 1, .1, 10, scale: mS),
        ],
        [
          o('r_p', 'перихелий', 'perihelion', 'm', (v) => v['a'] * (1 - v['e'])),
          o('r_a', 'афелий', 'aphelion', 'm', (v) => v['a'] * (1 + v['e'])),
          o('v_p', 'скорост в перихелия', 'speed at perihelion', 'm/s', (v) => sqrt(K.gG * v['M'] * (2 / v['r_p'] - 1 / v['a']))),
          o('v_a', 'скорост в афелия', 'speed at aphelion', 'm/s', (v) => sqrt(K.gG * v['M'] * (2 / v['r_a'] - 1 / v['a']))),
        ],
        (v) => [
          law('I закон: елипса', 'Law I: ellipse', r'r = \frac{a (1 - e^2)}{1 + e \cos ν}'),
          st('Перихелий', 'Perihelion', r'r_p = a (1 - e)'),
          st('Афелий', 'Aphelion', r'r_a = a (1 + e)'),
          st('Скорост в перихелия', 'Speed at perihelion', r'v_p = \sqrt{G M (\frac{2}{r_p} - \frac{1}{a})}'),
          st(
            'Скорост в афелия от равните площи',
            'Speed at aphelion from equal areas',
            r'v_a = \frac{r_p v_p}{r_a}',
            'II закон: r·v е еднакво в перихелия и афелия.',
            'Law II: r·v is the same at perihelion and aphelion.',
          ),
        ],
        (s) {
          stars(s, 40);
          final e = s['e'], a = 125.0, b = a * sqrt(1 - e * e), c = Offset(190, 145), sun = c + Offset(a * e, 0);
          Offset at(double M) {
            final E = kepler(M, e);
            return c + Offset(a * cos(E), -b * sin(E));
          }

          s.poly([for (var i = 0; i <= 120; i++) c + Offset(a * cos(i * pi / 60), -b * sin(i * pi / 60))], C.dim, w: 1.4);
          for (var k = 0; k < 12; k++) {
            s.poly(
              [sun, for (var i = 0; i <= 10; i++) at(2 * pi * (k + i / 10) / 12)],
              (k.isEven ? C.teal : C.violet).withValues(alpha: .22),
              fill: true,
              close: true,
            );
          }
          final M = s.t * .9, q = at(M), q1 = at(M + .02);
          s.glow(sun, 30, C.yellow, .9);
          s.ball(sun, 11, C.yellow);
          s.circle(c - Offset(a * e, 0), 2.5, C.dim, fill: true);
          s.line(sun, q, C.orange, 1.6);
          s.ball(q, 7, C.blue);
          final d = (q1 - q) * 28;
          s.vec(q, d.dx * .6, d.dy * .6, C.orange, label: 'v');
          s.text('v_p = ${fq(s['v_p'], 'm/s', 3)}', const Offset(388, 22), align: 1, c: C.orange, bold: true);
          s.text('v_a = ${fq(s['v_a'], 'm/s', 3)}', const Offset(12, 22), c: C.orange, bold: true);
          s.caption(tr('всички оцветени сектори имат еднаква площ и време', 'all coloured sectors have equal area and time'));
        },
      ),
    ],
  ),
  Entry(
    're.kepler3',
    Cat.relativity,
    Level.school,
    const Tx('Трети закон на Кеплер и планетите', 'Kepler’s third law and the planets'),
    const Tx(
      'Квадратът на периода е пропорционален на куба на голямата полуос. По-далечните планети се движат по-бавно.',
      'The square of the period is proportional to the cube of the semi-major axis. Farther planets move more slowly.',
    ),
    formula: r'\frac{T^2}{a^3} = \frac{4 π^2}{G M}',
    tags: 'слънчева система планета спътник solar system planet period',
    src: ['up1:13'],
    cond: const Tx('Масата на планетата е пренебрежима спрямо звездата.', 'Planet mass negligible compared with the star.'),
    demos: [
      SceneDemo(
        [p('k', 'планета (1 Меркурий … 8 Нептун)', 'planet (1 Mercury … 8 Neptune)', '', 3, 1, 8, integer: true)],
        [
          o('a', 'голяма полуос', 'semi-major axis', 'm', (v) => planets[v['k'].round() - 1].$3 * K.au),
          o('T', 'период', 'period', 's', (v) => 2 * pi * sqrt(pow(v['a'], 3) / (K.gG * mS))),
          o('T_a', 'период в години', 'period in years', '', (v) => v['T'] / 31557600),
          o('v', 'средна орбитална скорост', 'mean orbital speed', 'm/s', (v) => 2 * pi * v['a'] / v['T']),
        ],
        (v) => [
          CalcStep(const Tx('Период', 'Period'), formula: r'T = 2 π \sqrt{\frac{a^3}{G M}}', vars: const {'M': mS}, unit: 's'),
          st('В години (365,25 d)', 'In years (365.25 d)', r'T_a = \frac{T}{31557600}'),
          st('Средна скорост (кръгова орбита)', 'Mean speed (circular orbit)', r'v = \frac{2 π a}{T}'),
        ],
        (s) {
          stars(s, 50);
          const c = Offset(150, 150);
          final k = s['k'].round() - 1, outer = k > 3;
          s.glow(c, 24, C.yellow, .9);
          s.ball(c, 7, C.yellow);
          final sel = outer ? planets.sublist(4) : planets.sublist(0, 4), top = sel.last.$3;
          for (final (i, q) in sel.indexed) {
            final r = 125 * pow(q.$3 / top, .75),
                T = pow(q.$3, 1.5),
                w = 2 * pi / (T * (outer ? 1.2 : 6)) * (outer ? 1 : 1),
                a = s.t * w + i * 1.3,
                me = i + (outer ? 4 : 0) == k;
            s.circle(c, r * 1.0, me ? C.teal : C.grid, w: me ? 1.8 : 1);
            s.ball(c + Offset(cos(a), -sin(a)) * (r * 1.0), me ? 7 : 4.5, q.$6);
          }
          final q = planets[k];
          s.text(tr(q.$1, q.$2), const Offset(12, 20), bold: true, size: 16, c: C.yellow);
          s.text('a = ${fmt(q.$3, 4)} AU', const Offset(388, 24), align: 1, bold: true);
          s.text('T = ${fmt(s['T_a'], 4)} ${tr('год.', 'yr')}', const Offset(388, 44), align: 1, bold: true, c: C.teal);
          s.text('v = ${fmt(s['v'] / 1000, 3)} km/s', const Offset(388, 64), align: 1, bold: true, c: C.orange);
          s.text('e = ${fmt(q.$4, 3)}   m = ${fmt(q.$5, 4)} M⊕', const Offset(388, 84), align: 1, size: 10, c: C.dim);
          final pl = s.plot(const Rect.fromLTWH(296, 130, 92, 120), -.5, 1.6, -.8, 2.4, x: 'lg a', y: 'lg T');
          pl.fn((x) => 1.5 * x, C.teal);
          for (final e in planets) {
            pl.dot(log(e.$3) / log(10), 1.5 * log(e.$3) / log(10), C.blue, size: 2.4);
          }
          pl.dot(log(q.$3) / log(10), 1.5 * log(q.$3) / log(10), C.yellow);
          s.caption(_schem.s);
        },
      ),
    ],
  ),
  Entry(
    're.orbits',
    Cat.relativity,
    Level.university,
    const Tx('Космически скорости и орбити', 'Cosmic velocities and orbits'),
    const Tx(
      'При първа космическа скорост тялото обикаля Земята, при втора – напуска я завинаги. Междинните скорости дават елипси.',
      'At the first cosmic velocity a body orbits the Earth; at the second it leaves forever. Speeds in between give ellipses.',
    ),
    formula: r'v_1 = \sqrt{\frac{G M}{R}},  v_2 = \sqrt{2} v_1',
    tags: 'спътник първа втора трета космическа скорост escape velocity satellite orbital',
    src: ['up1:13'],
    cond: const Tx(
      'Без атмосфера; старт хоризонтално от височина h; само гравитацията на Земята.',
      'No atmosphere; horizontal launch at altitude h; Earth’s gravity only.',
    ),
    demos: [
      SceneDemo(
        [
          p('v', 'начална скорост', 'launch speed', 'km/s', 9, 5, 12, scale: 1e3),
          p('h', 'височина на старта', 'launch altitude', 'km', 300, 100, 2000, scale: 1e3),
        ],
        [
          o('r', 'разстояние до центъра', 'distance to the centre', 'm', (v) => rE + v['h']),
          o('v_1', 'първа космическа', 'first cosmic velocity', 'm/s', (v) => sqrt(K.gG * mE / v['r'])),
          o('v_2', 'втора космическа', 'escape velocity', 'm/s', (v) => sqrt(2) * v['v_1']),
          o('ε', 'енергия на килограм', 'energy per kilogram', 'J/kg', (v) => sq(v['v']) / 2 - K.gG * mE / v['r']),
          o('e', 'ексцентрицитет', 'eccentricity', '', (v) => (v['r'] * sq(v['v']) / (K.gG * mE) - 1).abs()),
        ],
        (v) => [
          CalcStep(
            const Tx('Първа космическа скорост', 'First cosmic velocity'),
            formula: r'v_1 = \sqrt{\frac{G M}{r}}',
            vars: const {'M': mE},
            unit: 'm/s',
          ),
          st('Втора космическа скорост', 'Escape velocity', r'v_2 = \sqrt{2} v_1'),
          CalcStep(
            const Tx('Специфична енергия', 'Specific energy'),
            formula: r'ε = \frac{v^2}{2} - \frac{G M}{r}',
            vars: const {'M': mE},
            unit: 'J/kg',
            tol: 1e-5,
            note: v['ε'] < 0
                ? const Tx('ε < 0 – затворена орбита.', 'ε < 0 – closed orbit.')
                : const Tx('ε ≥ 0 – тялото напуска Земята.', 'ε ≥ 0 – the body escapes.'),
          ),
          st('Ексцентрицитет', 'Eccentricity', r'e = |\frac{v^2}{v_1^2} - 1|', null, null, 1e-5),
        ],
        (s) {
          stars(s, 40);
          final gm = K.gG * mE,
              e = s['e'],
              fast = s['v'] >= s['v_1'],
              per = fast ? s['r'] : s['r'] * (1 - e) / (1 + e),
              L = s['r'] * s['v'],
              pp = L * L / gm;
          final far = e < 1 ? (fast ? s['r'] * (1 + e) / (1 - e) : s['r']) : 9e7,
              sc = min(48 / rE, 190 / min(far + (fast ? s['r'] : per), 9e7)),
              c = Offset(fast ? 95 : 200, 150);
          final hit = per < rE;
          Offset pos(double nu) {
            final r = pp / (1 + e * cos(nu));
            // Стартовата точка е отляво: перигей при бърз старт, апогей при бавен.
            return c + Offset((fast ? -1 : 1) * cos(nu), fast ? -sin(nu) : sin(nu)) * (r * sc);
          }

          final nm = e >= 1 ? acos(-1 / e) - .06 : pi, pts = <Offset>[];
          for (var i = 0; i <= 240; i++) {
            final nu = fast ? lerp(0, e >= 1 ? nm : 2 * pi, i / 240) : pi + 2 * pi * i / 240;
            if (hit && pp / (1 + e * cos(nu)) < rE) break;
            pts.add(pos(nu));
          }
          s.poly(pts, C.teal, w: 1.8);
          s.ball(c, rE * sc, C.blue);
          // Движение с постоянна секторна скорост.
          final run = memo(
            'orb2',
            [s['v'], s['h']],
            () => OdeRunner(
              (t, y) {
                final r3 = pow(y[0] * y[0] + y[1] * y[1], 1.5);
                return [y[2], y[3], -gm * y[0] / r3, -gm * y[1] / r3];
              },
              [-s['r'], 0, 0, s['v']],
              10,
            ),
          );
          final T = e < .98 ? 2 * pi * sqrt(pow(pp / (1 - e * e), 3) / gm) : 5e4,
              y = run.at(cyc(s.t, 9) / 9 * min(T, 1.2e5)),
              rr = sqrt(y[0] * y[0] + y[1] * y[1]);
          if (rr > rE * .99) s.ball(c + Offset(y[0], -y[1]) * sc, 5, C.orange);
          s.text(tr('v₁ = ${fmt(s['v_1'] / 1000, 4)} km/s', 'v₁ = ${fmt(s['v_1'] / 1000, 4)} km/s'), const Offset(12, 20), c: C.teal, bold: true);
          s.text('v₂ = ${fmt(s['v_2'] / 1000, 4)} km/s', const Offset(388, 20), align: 1, c: C.red, bold: true);
          s.text('v = ${fmt(s['v'] / 1000, 4)} km/s', const Offset(200, 20), align: 0, c: C.orange, bold: true, size: 13);
          s.text(
            hit
                ? tr('пада обратно на Земята', 'falls back to Earth')
                : (s['ε'] >= 0
                      ? tr('напуска Земята', 'escapes the Earth')
                      : (e < .01 ? tr('кръгова орбита', 'circular orbit') : tr('елиптична орбита', 'elliptical orbit'))),
            const Offset(200, 282),
            align: 0,
            bold: true,
            c: C.yellow,
            size: 13,
          );
        },
      ),
    ],
  ),
  Entry(
    're.hohmann',
    Cat.relativity,
    Level.university,
    const Tx('Орбитална механика: преход на Хоман', 'Orbital mechanics: Hohmann transfer'),
    const Tx(
      'Най-икономичното прехвърляне между две кръгови орбити минава по елипса, която се допира до тях. Нужни са два кратки импулса.',
      'The most economical transfer between two circular orbits follows an ellipse tangent to both and needs two short burns.',
    ),
    formula: r'v = \sqrt{G M (\frac{2}{r} - \frac{1}{a})}',
    tags: 'спътник импулс delta-v transfer satellite vis-viva',
    src: ['up1:13', 'hartle:3'],
    cond: const Tx(
      'Компланарни кръгови орбити, мигновени импулси, само гравитацията на Земята.',
      'Coplanar circular orbits, impulsive burns, Earth’s gravity only.',
    ),
    demos: [
      SceneDemo(
        [
          p('h_1', 'ниска орбита', 'low orbit', 'km', 300, 200, 5000, scale: 1e3),
          p('h_2', 'висока орбита', 'high orbit', 'km', 35786, 6000, 60000, scale: 1e3),
        ],
        [
          o('r_1', 'радиус 1', 'radius 1', 'm', (v) => rE + v['h_1']),
          o('r_2', 'радиус 2', 'radius 2', 'm', (v) => rE + v['h_2']),
          o('a', 'полуос на прехода', 'transfer semi-major axis', 'm', (v) => (v['r_1'] + v['r_2']) / 2),
          o('Δv_1', 'първи импулс', 'first burn', 'm/s', (v) => sqrt(K.gG * mE * (2 / v['r_1'] - 1 / v['a'])) - sqrt(K.gG * mE / v['r_1'])),
          o('Δv_2', 'втори импулс', 'second burn', 'm/s', (v) => sqrt(K.gG * mE / v['r_2']) - sqrt(K.gG * mE * (2 / v['r_2'] - 1 / v['a']))),
          o('t', 'време за прехвърляне', 'transfer time', 's', (v) => pi * sqrt(pow(v['a'], 3) / (K.gG * mE))),
        ],
        (v) => [
          st('Голяма полуос', 'Semi-major axis', r'a = \frac{r_1 + r_2}{2}'),
          CalcStep(
            const Tx('Първи импулс', 'First burn'),
            formula: r'Δv_1 = \sqrt{G M (\frac{2}{r_1} - \frac{1}{a})} - \sqrt{\frac{G M}{r_1}}',
            vars: const {'M': mE},
            unit: 'm/s',
            tol: 1e-5,
          ),
          CalcStep(
            const Tx('Втори импулс', 'Second burn'),
            formula: r'Δv_2 = \sqrt{\frac{G M}{r_2}} - \sqrt{G M (\frac{2}{r_2} - \frac{1}{a})}',
            vars: const {'M': mE},
            unit: 'm/s',
            tol: 1e-5,
          ),
          CalcStep(const Tx('Време за прехвърляне', 'Transfer time'), formula: r't = π \sqrt{\frac{a^3}{G M}}', vars: const {'M': mE}, unit: 's'),
        ],
        (s) {
          stars(s, 40);
          const c = Offset(200, 150);
          final sc = 128 / s['r_2'], r1 = max(s['r_1'] * sc, 20), r2 = 128.0, a = (r1 + r2) / 2, e = (r2 - r1) / (r2 + r1), b = a * sqrt(1 - e * e);
          s.ball(c, max(7, rE * sc), C.blue);
          s.circle(c, r1, C.teal, w: 1.5);
          s.circle(c, r2, C.violet, w: 1.5);
          Offset el(double M) {
            final E = kepler(M, e);
            return c + Offset(a * (cos(E) - e), -b * sin(E));
          }

          s.poly([for (var i = 0; i <= 60; i++) el(pi * i / 60)], C.orange, w: 1.8);
          final u = cyc(s.t, 10);
          Offset q;
          if (u < 3) {
            q = c + Offset(cos(2 * pi * (u / 3)), -sin(2 * pi * (u / 3))) * r1;
          } else if (u < 6.5) {
            q = el(pi * (u - 3) / 3.5);
          } else {
            final w = pi + (u - 6.5) * pi / 3.5;
            q = c + Offset(cos(w), -sin(w)) * r2;
          }
          if ((u - 3).abs() < .35) s.glow(c + Offset(r1, 0), 22, C.yellow, 1 - (u - 3).abs() / .35);
          if ((u - 6.5).abs() < .35) s.glow(c - Offset(r2, 0), 22, C.yellow, 1 - (u - 6.5).abs() / .35);
          s.ball(q, 5, C.orange);
          s.text('Δv₁ = ${fmt(s['Δv_1'] / 1000, 4)} km/s', const Offset(388, 20), align: 1, c: C.yellow, bold: true);
          s.text('Δv₂ = ${fmt(s['Δv_2'] / 1000, 4)} km/s', const Offset(12, 20), c: C.yellow, bold: true);
          s.text('t = ${fmt(s['t'] / 3600, 3)} h', const Offset(388, 282), align: 1, c: C.orange, bold: true);
        },
      ),
    ],
  ),
  Entry(
    're.binary',
    Cat.relativity,
    Level.university,
    const Tx('Гравитационни взаимодействия: двойна система', 'Gravitational interaction: binary system'),
    const Tx(
      'Две тела обикалят около общия си център на масите. По-тежкото описва по-малка орбита.',
      'Two bodies orbit their common centre of mass. The heavier one traces the smaller orbit.',
    ),
    formula: r'm_1 r_1 = m_2 r_2',
    tags: 'барицентър двойна звезда луна прилив barycentre binary star moon',
    src: ['up1:13'],
    cond: const Tx('Точкови маси, кръгови или елиптични орбити по Нютон.', 'Point masses, Newtonian circular or elliptical orbits.'),
    demos: [
      SceneDemo(
        [
          p('m_1', 'маса 1', 'mass 1', 'M☉', 2, .1, 10, scale: mS),
          p('m_2', 'маса 2', 'mass 2', 'M☉', 1, .1, 10, scale: mS),
          p('a', 'разстояние', 'separation', 'AU', 1, .1, 20, scale: K.au),
          p('e', 'ексцентрицитет', 'eccentricity', '', .2, 0, .7),
        ],
        [
          o('r_1', 'полуос на тяло 1', 'semi-axis of body 1', 'm', (v) => v['a'] * v['m_2'] / (v['m_1'] + v['m_2'])),
          o('r_2', 'полуос на тяло 2', 'semi-axis of body 2', 'm', (v) => v['a'] * v['m_1'] / (v['m_1'] + v['m_2'])),
          o('T', 'период', 'period', 's', (v) => 2 * pi * sqrt(pow(v['a'], 3) / (K.gG * (v['m_1'] + v['m_2'])))),
          o('F', 'сила при средно разстояние', 'force at the mean distance', 'N', (v) => K.gG * v['m_1'] * v['m_2'] / sq(v['a'])),
        ],
        (v) => [
          st('Орбита на първото тяло', 'Orbit of the first body', r'r_1 = a \frac{m_2}{m_1 + m_2}'),
          st('Орбита на второто тяло', 'Orbit of the second body', r'r_2 = a \frac{m_1}{m_1 + m_2}'),
          st('Период', 'Period', r'T = 2 π \sqrt{\frac{a^3}{G (m_1 + m_2)}}'),
          st('Сила', 'Force', r'F = \frac{G m_1 m_2}{a^2}'),
        ],
        (s) {
          stars(s, 50);
          const c = Offset(200, 150);
          final e = s['e'], f1 = s['m_2'] / (s['m_1'] + s['m_2']), A = 112 / (max(f1, 1 - f1) * (1 + e)), b = sqrt(1 - e * e);
          Offset q(double M) {
            final E = kepler(M, e);
            return Offset(cos(E) - e, -b * sin(E)) * A;
          }

          for (final (k, col) in [(f1, C.orange), (f1 - 1, C.blue)]) {
            s.poly([for (var i = 0; i <= 80; i++) c + q(2 * pi * i / 80) * k], col.withValues(alpha: .5), w: 1.2);
          }
          final u = q(s.t * 1.1), p1 = c + u * f1, p2 = c + u * (f1 - 1), d = (p2 - p1) / (p2 - p1).distance;
          s.line(p1, p2, C.dim, 1, true);
          s.vec(p1, d.dx * 34, d.dy * 34, C.yellow, label: 'F');
          s.vec(p2, -d.dx * 34, -d.dy * 34, C.yellow, label: 'F');
          s.ball(p1, 7.0 + 7.0 * pow(1 - f1, .33).toDouble(), C.orange);
          s.ball(p2, 7.0 + 7.0 * pow(f1, .33).toDouble(), C.blue);
          s.line(c - const Offset(5, 0), c + const Offset(5, 0), C.text);
          s.line(c - const Offset(0, 5), c + const Offset(0, 5), C.text);
          s.text(s.val('F'), const Offset(12, 20), c: C.yellow, bold: true);
          s.text('T = ${fmt(s['T'] / 31557600, 3)} ${tr('год.', 'yr')}', const Offset(388, 20), align: 1, c: C.teal, bold: true, size: 13);
          s.caption(tr('кръстчето е общият център на масите', 'the cross marks the common centre of mass'));
        },
      ),
    ],
  ),
  Entry(
    're.blackhole',
    Cat.relativity,
    Level.advanced,
    const Tx('Черни дупки', 'Black holes'),
    const Tx(
      'Ако маса се събере в достатъчно малък обем, дори светлината не може да излезе. Границата е хоризонтът на събитията.',
      'If mass is packed into a small enough volume, not even light can escape. The boundary is the event horizon.',
    ),
    formula: r'r_s = \frac{2 G M}{c^2}',
    tags: 'хоризонт шварцшилд фотонна сфера event horizon schwarzschild hawking',
    src: ['hartle:12', 'hartle:9'],
    cond: const Tx(
      'Невъртяща се, незаредена черна дупка (метрика на Шварцшилд). Лъчите са изчислени числено.',
      'Non-rotating, uncharged black hole (Schwarzschild metric). Rays are integrated numerically.',
    ),
    demos: [
      SceneDemo(
        [
          p('M', 'маса', 'mass', 'M☉', 10, 1, 1e10, scale: mS, log: true),
          p('q', 'прицелно разстояние b/r_s', 'impact parameter b/r_s', '', 2.8, 1, 6),
        ],
        [
          o('r_s', 'радиус на хоризонта', 'horizon radius', 'm', (v) => 2 * K.gG * v['M'] / sq(K.c)),
          o('r_f', 'фотонна сфера', 'photon sphere', 'm', (v) => 1.5 * v['r_s']),
          o('r_i', 'последна устойчива орбита', 'innermost stable orbit', 'm', (v) => 3 * v['r_s']),
          o('b_k', 'критично прицелно разстояние', 'critical impact parameter', '', (v) => sqrt(27) / 2),
          o('T_H', 'температура на Хокинг', 'Hawking temperature', 'K', (v) => K.hbar * pow(K.c, 3) / (8 * pi * K.gG * v['M'] * K.kB)),
        ],
        (v) => [
          st('Радиус на Шварцшилд', 'Schwarzschild radius', r'r_s = \frac{2 G M}{c^2}'),
          st('Фотонна сфера', 'Photon sphere', r'r_f = \frac{3}{2} r_s'),
          st('Последна устойчива орбита', 'Innermost stable circular orbit', r'r_i = 3 r_s'),
          st(
            'Критично b (в r_s)',
            'Critical b (in r_s)',
            r'b_k = \frac{\sqrt{27}}{2}',
            'Лъч с по-малко b пада в дупката.',
            'A ray with smaller b falls in.',
          ),
          st(
            'Температура на Хокинг (теоретична, ненаблюдавана)',
            'Hawking temperature (theoretical, not observed)',
            r'T_H = \frac{ħ c^3}{8 π G M k_B}',
          ),
        ],
        (s) {
          stars(s, 50);
          const c = Offset(210, 150), u = 22.0; // 1 r_s = 22 px
          List<Offset> path(double b) => memo('bh$b', [b], () {
            // u'' = −u + 1,5·u² (u = r_s/r), φ – ъгълът.
            final out = <Offset>[];
            const r0 = 10.0;
            var ph = asin(b / r0), w = 1 / r0, dw = sqrt(max(0, 1 / (b * b) - w * w * (1 - w)));
            const h = .01;
            for (var i = 0; i < 2400; i++) {
              final r = 1 / w;
              out.add(c + Offset(-cos(ph), -sin(ph)) * (r * u));
              if (r < 1 || r > 11) break;
              final y = rk4((t, y) => [y[1], -y[0] + 1.5 * y[0] * y[0]], 0, [w, dw], h);
              w = y[0];
              dw = y[1];
              ph += h;
              if (w < .09) break;
            }
            return out;
          });
          for (final b in [1.5, 2.2, 2.65, 3.2, 4.0, 5.0]) {
            for (final sg in [1.0, -1.0]) {
              s.poly([for (final q in path(b)) Offset(q.dx, 150 + (q.dy - 150) * sg)], C.blue.withValues(alpha: .4), w: 1);
            }
          }
          final p0 = path(s['q']);
          s.poly(p0, C.yellow, w: 2.4);
          final i = (cyc(s.t, 4) / 4 * (p0.length - 1)).floor();
          s.glow(p0[i], 12, C.yellow, 1);
          s.circle(p0[i], 3.5, C.text, fill: true);
          s.circle(c, 1.5 * u, C.orange, w: 1.4);
          s.circle(c, 3 * u, C.teal.withValues(alpha: .6), w: 1.2);
          s.circle(c, u, const Color(0xFF000000), fill: true);
          s.circle(c, u, C.violet, w: 1.6);
          s.text('r_s = ${fq(s['r_s'], 'm', 3)}', const Offset(12, 20), c: C.violet, bold: true, size: 14);
          s.text(
            s['q'] < s['b_k'] ? tr('лъчът пада в дупката', 'the ray is captured') : tr('лъчът се отклонява', 'the ray is deflected'),
            const Offset(388, 20),
            align: 1,
            c: C.yellow,
            bold: true,
          );
          s.text(tr('фотонна сфера', 'photon sphere'), const Offset(12, 270), c: C.orange, size: 10);
          s.text(tr('последна устойчива орбита', 'innermost stable orbit'), const Offset(388, 270), align: 1, c: C.teal, size: 10);
        },
      ),
    ],
  ),
  Entry(
    're.lensing',
    Cat.relativity,
    Level.advanced,
    const Tx('Гравитационни лещи', 'Gravitational lensing'),
    const Tx(
      'Масивно тяло огъва светлината и работи като леща. При точно подреждане далечният източник се вижда като пръстен на Айнщайн.',
      'A massive body bends light and acts as a lens. With perfect alignment the distant source appears as an Einstein ring.',
    ),
    formula: r'α = \frac{4 G M}{c^2 b}',
    tags: 'айнщайнов пръстен отклонение на светлината einstein ring eddington',
    src: ['hartle:11', 'up3:11'],
    cond: const Tx('Слабо поле, точкова леща, малки ъгли.', 'Weak field, point lens, small angles.'),
    demos: [
      SceneDemo(
        [
          p('M', 'маса на лещата', 'lens mass', 'M☉', 1e12, 1e6, 1e14, scale: mS, log: true),
          p('D_l', 'разстояние до лещата (10⁹ св. г.)', 'distance to the lens (10⁹ ly)', '', 3, .5, 8),
          p('D_s', 'разстояние до източника (10⁹ св. г.)', 'distance to the source (10⁹ ly)', '', 10, 8.5, 20),
          p('y', 'отместване на източника (в θ_E)', 'source offset (in θ_E)', '', .3, 0, 2),
        ],
        [
          o(
            'θ_E',
            'радиус на Айнщайн',
            'Einstein radius',
            'rad',
            (v) => sqrt(4 * K.gG * v['M'] / sq(K.c) * (v['D_s'] - v['D_l']) / (v['D_l'] * v['D_s'] * 1e9 * K.ly)),
          ),
          o('θ_s', 'в дъгови секунди', 'in arcseconds', '″', (v) => deg(v['θ_E']) * 3600),
          o('x_1', 'външен образ (в θ_E)', 'outer image (in θ_E)', '', (v) => (v['y'] + sqrt(sq(v['y']) + 4)) / 2),
          o('x_2', 'вътрешен образ (в θ_E)', 'inner image (in θ_E)', '', (v) => (v['y'] - sqrt(sq(v['y']) + 4)) / 2),
        ],
        (v) => [
          CalcStep(
            const Tx('Радиус на Айнщайн', 'Einstein radius'),
            formula: r'θ_E = \sqrt{\frac{4 G M}{c^2} \frac{D_s - D_l}{10^9 a D_l D_s}}',
            vars: const {'a': K.ly},
            unit: 'rad',
            note: const Tx('a – една светлинна година в метри', 'a – one light-year in metres'),
          ),
          st('Външен образ', 'Outer image', r'x_1 = \frac{y + \sqrt{y^2 + 4}}{2}'),
          st('Вътрешен образ', 'Inner image', r'x_2 = \frac{y - \sqrt{y^2 + 4}}{2}'),
        ],
        (s) {
          stars(s, 40);
          const c = Offset(125, 150), R = 62.0;
          // Образ на кръгъл източник през точкова леща: θ = β ± преобразуване за всяка точка от контура.
          final y = s['y'];
          for (var k = 5; k >= 1; k--) {
            final rs = .05 * k + .02 * sin(s.t * 2);
            for (final sg in [1.0, -1.0]) {
              final pts = <Offset>[];
              for (var i = 0; i <= 90; i++) {
                final a = i * pi / 45,
                    bx = y + rs * cos(a),
                    by = rs * sin(a),
                    b = max(sqrt(bx * bx + by * by), 1e-4),
                    x = (b + sg * sqrt(b * b + 4)) / 2;
                pts.add(c + Offset(bx / b * x, -by / b * x) * R);
              }
              s.poly(pts, C.blue.withValues(alpha: .5), w: 2.6, close: true);
            }
          }
          s.circle(c, R, C.dim, w: .8);
          s.glow(c, 24, C.orange, .8);
          s.ball(c, 8, C.orange);
          s.circle(c + Offset(y * R, 0), 4, C.teal);
          s.text(tr('истинско положение ○', 'true position ○'), const Offset(12, 262), size: 10, c: C.teal);
          s.text('θ_E = ${fmt(s['θ_s'], 3)}″', const Offset(12, 20), c: C.yellow, bold: true, size: 14);
          // Страничен изглед.
          const e = Offset(270, 230), l = Offset(320, 150), q = Offset(370, 60);
          s.ball(e, 5, C.green);
          s.ball(l, 8, C.orange);
          s.ball(q, 6, C.blue);
          for (final d in [const Offset(15, 9), const Offset(-15, -9)]) {
            s.line(q, l + d, C.yellow, 1.4);
            s.line(l + d, e, C.yellow, 1.4);
            final u = cyc(s.t, 3) / 3, g = u < .5 ? Offset.lerp(q, l + d, u * 2)! : Offset.lerp(l + d, e, u * 2 - 1)!;
            s.circle(g, 3, C.text, fill: true);
          }
          s.text(tr('източник', 'source'), q + const Offset(-10, -14), align: 0, size: 9.5, c: C.blue);
          s.text(tr('леща', 'lens'), l + const Offset(20, 14), size: 9.5, c: C.orange);
          s.text(tr('ние', 'us'), e + const Offset(0, 16), align: 0, size: 9.5, c: C.green);
        },
      ),
    ],
  ),
  Entry(
    're.gwaves',
    Cat.relativity,
    Level.advanced,
    const Tx('Гравитационни вълни', 'Gravitational waves'),
    const Tx(
      'Две сливащи се компактни тела излъчват вълни в пространство-времето. Честотата и амплитудата им растат до сливането – „чуруликане“.',
      'Two merging compact bodies radiate waves in spacetime. Their frequency and amplitude grow until the merger – a “chirp”.',
    ),
    formula: r'M_c = \frac{(m_1 m_2)^{3/5}}{(m_1 + m_2)^{1/5}}',
    tags: 'лиго сливане черни дупки ligo chirp merger',
    src: ['maggiore:4', 'hartle:16'],
    cond: const Tx('Нютоново приближение (водещ ред) за кръгова орбита.', 'Leading-order (Newtonian) inspiral on a circular orbit.'),
    limits: const Tx(
      'Не описва самото сливане и затихването след него; горната честота е по последната устойчива орбита.',
      'Does not describe the merger and ringdown; the upper frequency is that of the innermost stable orbit.',
    ),
    demos: [
      SceneDemo(
        [
          p('m_1', 'маса 1', 'mass 1', 'M☉', 36, 1.2, 80, scale: mS),
          p('m_2', 'маса 2', 'mass 2', 'M☉', 29, 1.2, 80, scale: mS),
          p('D', 'разстояние (млн. св. г.)', 'distance (million ly)', '', 1300, 10, 5000),
          p('f', 'честота на вълната', 'wave frequency', 'Hz', 35, 10, 60),
        ],
        [
          o('M_c', 'чърп маса', 'chirp mass', 'kg', (v) => pow(v['m_1'] * v['m_2'], .6) / pow(v['m_1'] + v['m_2'], .2) * 1.0),
          o('τ', 'време до сливането', 'time to merger', 's', (v) => 5 / 256 * pow(pi * v['f'], -8 / 3) * pow(K.gG * v['M_c'] / pow(K.c, 3), -5 / 3)),
          o(
            'h',
            'относителна деформация',
            'strain',
            '',
            (v) => 4 / (v['D'] * 1e6 * K.ly) * pow(K.gG * v['M_c'] / sq(K.c), 5 / 3) * pow(pi * v['f'] / K.c, 2 / 3),
          ),
          o('ΔL', 'промяна на 4 km рамо', 'change of a 4 km arm', 'm', (v) => v['h'] * 4000),
          o(
            'f_i',
            'честота при последната устойчива орбита',
            'frequency at the last stable orbit',
            'Hz',
            (v) => pow(K.c, 3) / (pow(6, 1.5) * pi * K.gG * (v['m_1'] + v['m_2'])),
          ),
        ],
        (v) => [
          st('Чърп маса', 'Chirp mass', r'M_c = \frac{(m_1 m_2)^{0.6}}{(m_1 + m_2)^{0.2}}'),
          st('Време до сливането', 'Time to merger', r'τ = \frac{5}{256} (π f)^{-\frac{8}{3}} (\frac{G M_c}{c^3})^{-\frac{5}{3}}'),
          CalcStep(
            const Tx('Относителна деформация', 'Strain'),
            formula: r'h = \frac{4}{10^6 a D} (\frac{G M_c}{c^2})^{\frac{5}{3}} (\frac{π f}{c})^{\frac{2}{3}}',
            vars: const {'a': K.ly},
            note: const Tx('a – светлинна година в метри; D – в милиони св. г.', 'a – light-year in metres; D in million ly'),
          ),
          st('Промяна на рамото на детектора', 'Detector arm change', r'ΔL = 4000 h'),
        ],
        (s) {
          final T = 6.0,
              u = cyc(s.t, T + 1.2),
              k = clamp01(1 - u / T),
              a = 8 + 34 * pow(max(k, .0), .25),
              ph = 26 * (1 - pow(k, 5 / 8)) + (u > T ? (u - T) * 14 : 0);
          const c = Offset(110, 105);
          for (var i = 0; i < 7; i++) {
            // Двойна спирала на излъчената вълна.
            for (final d in [0.0, pi]) {
              if (i == 0) {
                s.poly(
                  [for (var r = 14.0; r < 105; r += 3) c + Offset(cos(d + 2 * ph * .5 - r * .09), -sin(d + 2 * ph * .5 - r * .09)) * r],
                  C.blue.withValues(alpha: .4),
                  w: 2,
                );
              }
            }
          }
          if (u < T) {
            final f1 = s['m_2'] / (s['m_1'] + s['m_2']);
            for (final (r, sz) in [(f1, 1 - f1), (f1 - 1, f1)]) {
              final q = c + Offset(cos(ph), -sin(ph)) * (a * r * 1.6);
              s.circle(q, 6 + 7 * sz, const Color(0xFF000000), fill: true);
              s.circle(q, 6 + 7 * sz, C.violet, w: 2);
            }
          } else {
            s.glow(c, 40, C.yellow, clamp01(1.2 - (u - T)));
            s.circle(c, 15, const Color(0xFF000000), fill: true);
            s.circle(c, 15, C.violet, w: 2);
          }
          final fi = s['f_i'], gm = K.gG * s['M_c'] / pow(K.c, 3);
          double fr(double tau) => 1 / pi * pow(5 / (256 * tau), 3 / 8) * pow(gm, -5 / 8);
          double phase(double tau) => -2.0 * pow(5 * gm, -5 / 8) * pow(tau, 5 / 8);
          final t0 = 5 / 256 * pow(pi * fi, -8 / 3) * pow(gm, -5 / 3), span = 5 / 256 * pow(pi * min(s['f'], fi * .8), -8 / 3) * pow(gm, -5 / 3) - t0;
          final win = min(span, 14 / s['f']) * 1.0;
          final pl = s.plot(const Rect.fromLTWH(40, 215, 335, 50), -win, 0, -1.1, 1.1, x: 't, s', y: 'h(t)');
          double amp(double t) => pow(fr(t0 - t) / fi, 2 / 3).toDouble();
          // Точките са равномерни по фаза: честотата расте и равномерните
          // по време отчети биха дали лъжливо биене (наслагване на спектри).
          final f0 = phase(t0 + win), cycles = (phase(t0) - f0) / (2 * pi);
          if (cycles < 160) {
            final n = (cycles * 16).ceil() + 20;
            pl.pts(
              memo('chirp', [s['m_1'], s['m_2'], s['f']], () {
                return [
                  for (var i = 0; i <= n; i++)
                    () {
                      final q = lerp(f0, phase(t0), i / n), t = t0 - pow(-q / 2 * pow(5 * gm, 5 / 8), 8 / 5).toDouble();
                      return (t, amp(t) * cos(q));
                    }(),
                ];
              }),
              C.teal,
              w: 1.5,
            );
          } else {
            // Периодите са по-тесни от пиксел: рисува се ивицата между обвивките.
            pl.pts(
              [
                for (var i = 0; i <= 80; i++) (-win * (1 - i / 80), amp(-win * (1 - i / 80))),
                for (var i = 80; i >= 0; i--) (-win * (1 - i / 80), -amp(-win * (1 - i / 80))),
              ],
              C.teal.withValues(alpha: .7),
              fill: true,
              close: true,
            );
          }
          pl.vline(-win * k, C.yellow);
          s.text('h = ${fmt(s['h'], 3)}', const Offset(388, 24), align: 1, c: C.yellow, bold: true, size: 14);
          s.text('ΔL = ${fq(s['ΔL'], 'm', 3)}', const Offset(388, 46), align: 1, c: C.orange, bold: true);
          s.text('M_c = ${fmt(s['M_c'] / mS, 3)} M☉', const Offset(388, 68), align: 1, bold: true);
          s.text(s.val('τ'), const Offset(388, 90), align: 1, c: C.teal);
          // Пробен пръстен (силно увеличена деформация).
          final d = .28 * cos(2 * ph) * (1.2 - k);
          s.poly(
            [for (var i = 0; i <= 40; i++) Offset(300, 155) + Offset(cos(i * pi / 20) * 28 * (1 + d), sin(i * pi / 20) * 28 * (1 - d))],
            C.blue,
            w: 2,
          );
          s.text(tr('пробен пръстен (×10²¹)', 'test ring (×10²¹)'), const Offset(300, 200), align: 0, size: 9.5, c: C.dim);
        },
      ),
    ],
  ),
  Entry(
    're.hubble',
    Cat.relativity,
    Level.school,
    const Tx('Закон на Хъбъл–Льометр', 'Hubble–Lemaître law'),
    const Tx(
      'Галактиките се отдалечават толкова по-бързо, колкото са по-далеч. Разширява се самото пространство.',
      'The farther a galaxy is, the faster it recedes. Space itself is expanding.',
    ),
    formula: r'v = H_0 d',
    tags: 'разширяване вселена галактика expansion universe galaxy',
    src: ['up3:11', 'planck18'],
    cond: const Tx(
      'Малки червени отмествания (z ≪ 1). H₀ ≈ 67–73 km/s/Mpc според метода.',
      'Small redshifts (z ≪ 1). H₀ ≈ 67–73 km/s/Mpc depending on the method.',
    ),
    demos: [
      SceneDemo(
        [p('H', 'константа на Хъбъл', 'Hubble constant', 'km/s/Mpc', 70, 50, 100), p('d', 'разстояние', 'distance', 'Mpc', 100, 1, 400)],
        [
          o('v', 'скорост на отдалечаване', 'recession speed', 'km/s', (v) => v['H'] * v['d']),
          o('z', 'червено отместване', 'redshift', '', (v) => v['v'] * 1000 / K.c),
          o('t_H', 'време на Хъбъл (млрд. години)', 'Hubble time (billion years)', '', (v) => 1e6 * K.pc / (v['H'] * 1000) / (31557600 * 1e9)),
        ],
        (v) => [
          st('Скорост на отдалечаване', 'Recession speed', r'v = H d', 'km/s', 'km/s'),
          st('Червено отместване', 'Redshift', r'z = \frac{1000 v}{c}'),
          CalcStep(
            const Tx('Време на Хъбъл', 'Hubble time'),
            formula: r't_H = \frac{10^6 a}{1000 H·31557600·10^9}',
            vars: const {'a': K.pc},
            note: const Tx(
              'a – един парсек в метри; груба оценка за възрастта на Вселената',
              'a – one parsec in metres; a rough estimate of the age of the Universe',
            ),
          ),
        ],
        (s) {
          final k = .5 + .5 * cyc(s.t, 7) / 7;
          const c = Offset(120, 145);
          s.canvas.save();
          s.canvas.clipRect(const Rect.fromLTRB(5, 35, 235, 255));
          for (var i = -8; i <= 8; i++) {
            s.line(c + Offset(i * 34 * k, -140), c + Offset(i * 34 * k, 140), C.grid, .7);
            s.line(c + Offset(-140, i * 34 * k), c + Offset(140, i * 34 * k), C.grid, .7);
          }
          for (var i = 0; i < 26; i++) {
            final q = Offset(rnd(i, 1) - .5, rnd(i, 2) - .5) * 260, r = q.distance;
            if (r < 25) continue;
            s.glow(c + q * k, 9, Color.lerp(C.blue, C.red, clamp01(r / 170))!, .9);
            s.circle(c + q * k, 2.6, C.text, fill: true);
            s.vec(c + q * k, q.dx * .14, q.dy * .14, C.orange, w: 1.3);
          }
          s.canvas.restore();
          s.ball(c, 6, C.green);
          s.text(tr('ние', 'us'), c + const Offset(9, 9), size: 10, c: C.green);
          final pl = s.plot(const Rect.fromLTWH(275, 70, 110, 140), 0, 400, 0, 40000, x: 'd, Mpc', y: 'v, km/s');
          pl.fn((x) => s['H'] * x, C.teal);
          for (var i = 0; i < 22; i++) {
            final x = 20 + rnd(i, 4) * 370;
            pl.dot(x, max(0, s['H'] * x + (rnd(i, 5) - .5) * 2400), C.dim, size: 1.6);
          }
          pl.dot(s['d'], s['v'], C.yellow, guides: true);
          s.text('v = ${fmt(s['v'], 4)} km/s', const Offset(388, 24), align: 1, c: C.yellow, bold: true, size: 14);
          s.caption(tr('сивите точки са условни, не са наблюдения', 'grey dots are illustrative, not observations'));
        },
      ),
    ],
  ),
  Entry(
    're.cosmology',
    Cat.relativity,
    Level.advanced,
    const Tx('Космология: разширяване на Вселената', 'Cosmology: expansion of the Universe'),
    const Tx(
      'Мащабът на Вселената зависи от съдържанието ѝ: материята забавя разширяването, а тъмната енергия го ускорява.',
      'The scale of the Universe depends on its content: matter slows the expansion while dark energy accelerates it.',
    ),
    formula: r'H^2 = H_0^2 (\frac{Ω_m}{a^3} + Ω_Λ)',
    tags: 'фридман тъмна енергия големия взрив възраст friedmann dark energy big bang age',
    src: ['hartle:18', 'planck18'],
    cond: const Tx(
      'Плоска Вселена с материя и космологична константа; излъчването е пренебрегнато.',
      'Flat universe with matter and a cosmological constant; radiation neglected.',
    ),
    demos: [
      SceneDemo(
        [
          p('H', 'константа на Хъбъл', 'Hubble constant', 'km/s/Mpc', 67.7, 50, 100),
          p('Ω_m', 'дял на материята', 'matter fraction', '', .31, .05, .99),
          p('z', 'червено отместване', 'redshift', '', 1, 0, 10),
        ],
        [
          o('Ω_L', 'дял на тъмната енергия', 'dark-energy fraction', '', (v) => 1 - v['Ω_m']),
          o('t_H', 'време на Хъбъл (млрд. год.)', 'Hubble time (bn years)', '', (v) => 1e6 * K.pc / (v['H'] * 1000) / (31557600 * 1e9)),
          o('t_0', 'възраст (млрд. год.)', 'age (bn years)', '', (v) => v['t_H'] * _age(1, v['Ω_m'])),
          o('a', 'мащаб при z', 'scale factor at z', '', (v) => 1 / (1 + v['z'])),
          o('t_b', 'време на гледане назад (млрд. год.)', 'look-back time (bn years)', '', (v) => v['t_0'] - v['t_H'] * _age(v['a'], v['Ω_m'])),
          o('q', 'H(z)/H₀', 'H(z)/H₀', '', (v) => _energy(v['z'], v['Ω_m'])),
        ],
        (v) => [
          st('Дял на тъмната енергия', 'Dark-energy fraction', r'Ω_L = 1 - Ω_m'),
          st(
            'Възраст на Вселената',
            'Age of the Universe',
            r't_0 = t_H \frac{2}{3 \sqrt{Ω_L}} \ln(\frac{1 + \sqrt{Ω_L}}{\sqrt{Ω_m}})',
            'в милиарди години',
            'in billions of years',
          ),
          st('Мащаб при z', 'Scale factor at z', r'a = \frac{1}{1 + z}'),
          st('Темп на разширяване', 'Expansion rate', r'q = \sqrt{Ω_m (1 + z)^3 + Ω_L}', 'q = H(z)/H₀', 'q = H(z)/H₀'),
        ],
        (s) {
          final om = s['Ω_m'], th = s['t_H'];
          double a(double t) =>
              pow(om / (1 - om), 1 / 3) * pow((exp(1.5 * sqrt(1 - om) * t / th) - exp(-1.5 * sqrt(1 - om) * t / th)) / 2, 2 / 3).toDouble();
          final top = 2 * s['t_0'], now = cyc(s.t, 9) / 9 * top;
          final pl = s.plot(const Rect.fromLTWH(45, 40, 335, 125), 0, top, 0, max(2, a(top)) * 1.05, x: tr('t, млрд. год.', 't, bn yr'), y: 'a(t)');
          pl.fn(a, C.teal, w: 2.4);
          pl.fn((t) => pow(1.5 * t / th, 2 / 3) * 1.0, C.dim, w: 1.2, to: top);
          pl.vline(s['t_0'], C.yellow, tr('днес', 'today'));
          pl.dot(now, a(now), C.orange);
          pl.dot(s['t_0'] - s['t_b'], s['a'], C.violet, label: 'z = ${fmt(s['z'], 3)}');
          final k = a(now) / max(2, a(top));
          for (var i = 0; i < 40; i++) {
            final q = Offset((rnd(i, 1) - .5) * 360, (rnd(i, 2) - .5) * 66);
            s.glow(const Offset(212, 222) + Offset(q.dx * k, q.dy * k), 7, i % 3 == 0 ? C.orange : C.blue, .9);
          }
          s.text('t₀ = ${fmt(s['t_0'], 4)} ${tr('млрд. години', 'bn years')}', const Offset(388, 18), align: 1, c: C.yellow, bold: true, size: 13);
          s.text(tr('сиво: само материя', 'grey: matter only'), const Offset(12, 18), c: C.dim, size: 10);
          s.text(
            tr('поглед назад: ${fmt(s['t_b'], 4)} млрд. години', 'look-back: ${fmt(s['t_b'], 4)} bn years'),
            const Offset(200, 278),
            align: 0,
            c: C.violet,
            bold: true,
          );
        },
      ),
    ],
  ),
  Entry(
    're.stars',
    Cat.relativity,
    Level.school,
    const Tx('Звезди: светимост и температура', 'Stars: luminosity and temperature'),
    const Tx(
      'Цветът на звездата показва температурата ѝ. Светимостта зависи от размера и силно от температурата.',
      'A star’s colour reveals its temperature. Its luminosity depends on size and strongly on temperature.',
    ),
    formula: r'L = 4 π R^2 σ T^4',
    tags: 'слънце херцшпрунг ръсел диаграма sun hertzsprung russell hr',
    src: ['up3:11', 'up2:1'],
    cond: const Tx('Звездата се приема за абсолютно черно тяло.', 'The star is treated as a black body.'),
    demos: [
      SceneDemo(
        [
          p('R', 'радиус (в слънчеви)', 'radius (solar)', '', 1, .01, 1000, log: true),
          p('T', 'температура на повърхността', 'surface temperature', 'K', 5772, 2500, 40000, log: true),
          p('d', 'разстояние', 'distance', 'AU', 1, .1, 100, scale: K.au, log: true),
        ],
        [
          o('L', 'светимост', 'luminosity', 'W', (v) => 4 * pi * sq(v['R'] * K.rSun) * K.sigma * pow(v['T'], 4)),
          o('L_s', 'светимост спрямо Слънцето', 'luminosity relative to the Sun', '', (v) => v['L'] / 3.828e26),
          o('λ_m', 'максимум на излъчването', 'peak wavelength', 'm', (v) => K.wien / v['T']),
          o('E', 'облъченост', 'irradiance', 'W/m²', (v) => v['L'] / (4 * pi * sq(v['d']))),
        ],
        (v) => [
          CalcStep(
            const Tx('Светимост', 'Luminosity'),
            formula: r'L = 4 π (R a)^2 σ T^4',
            vars: const {'a': K.rSun},
            unit: 'W',
            note: const Tx('a – радиусът на Слънцето', 'a – the solar radius'),
          ),
          CalcStep(const Tx('Спрямо Слънцето', 'Relative to the Sun'), formula: r'L_s = \frac{L}{3.828·10^{26}}'),
          CalcStep(const Tx('Закон на Вин', 'Wien’s law'), formula: r'λ_m = \frac{b}{T}', vars: const {'b': K.wien}, unit: 'm'),
          st('Облъченост на разстояние d', 'Irradiance at distance d', r'E = \frac{L}{4 π d^2}'),
        ],
        (s) {
          stars(s, 50);
          final c = blackbody(s['T']), r = 12 + 48 * clamp01(log(s['R'] / .01) / log(1e5));
          s.glow(const Offset(95, 130), r * 1.7 + 4 * sin(s.t * 2), c, .8);
          s.circle(const Offset(95, 130), r, c, fill: true);
          s.text('L = ${fmt(s['L_s'], 3)} L☉', const Offset(12, 20), c: C.yellow, bold: true, size: 14);
          s.text(s.val('λ_m'), const Offset(12, 268), c: c, bold: true);
          final pl = s.plot(const Rect.fromLTWH(225, 45, 160, 195), 4.7, 3.3, -5, 6.5, x: 'lg T', y: 'lg(L / L☉)');
          // Условна главна последователност: L ∝ M^3,5.
          for (var i = 0; i < 90; i++) {
            final m = pow(10, -1 + 2.4 * rnd(i, 1)).toDouble(), l = 3.5 * log(m) / log(10), t = log(5772 * pow(m, .54)) / log(10);
            pl.dot(t + (rnd(i, 2) - .5) * .05, l + (rnd(i, 3) - .5) * .4, blackbody(pow(10, t).toDouble()), size: 1.6);
          }
          pl.dot(log(s['T']) / log(10), log(s['L_s']) / log(10), C.yellow, size: 5);
          s.text(tr('бели джуджета', 'white dwarfs'), const Offset(232, 222), size: 9, c: C.dim, aux: true);
          s.text(tr('гиганти', 'giants'), const Offset(380, 70), align: 1, size: 9, c: C.dim, aux: true);
          s.caption(tr('диаграма на Херцшпрунг–Ръсел (условни звезди)', 'Hertzsprung–Russell diagram (illustrative stars)'));
        },
      ),
    ],
  ),
];

/// t(a)/t_H за плоска Вселена (затворена формула).
double _age(double a, double om) {
  final ol = 1 - om, x = sqrt(ol / om) * pow(a, 1.5);
  return 2 / (3 * sqrt(ol)) * log(x + sqrt(1 + x * x));
}
