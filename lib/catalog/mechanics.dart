import 'dsl.dart';

const _g = K.g;

/// Количка с колела.
void _cart(Pen s, double x, double y, double w, Color c, [String? l]) {
  s.block(Rect.fromLTWH(x - w / 2, y - 34, w, 24), c, l);
  for (final k in [-.3, .3]) {
    s.circle(Offset(x + w * k, y - 6), 6, C.dim, fill: true);
    s.circle(Offset(x + w * k, y - 6), 2.4, C.bg, fill: true);
  }
}

/// Състояние на два удрящи се блока в еднорещна задача.
({double x1, double x2, bool after}) _collide(double t, double v1, double v2, double u1, double u2) {
  // Разстоянието до удара е избрано така, че той да е в t = 2 s.
  const tc = 2.0;
  final d = t - tc;
  return (x1: d < 0 ? v1 * d : u1 * d, x2: d < 0 ? v2 * d : u2 * d, after: d >= 0);
}

final mechanics = <Entry>[
  Entry(
    'mech.newton1',
    Cat.mechanics,
    Level.basic,
    const Tx('Първи закон на Нютон', 'Newton’s first law'),
    const Tx(
      'Тяло запазва покоя си или равномерното си праволинейно движение, докато сумата от силите върху него е нула.',
      'A body stays at rest or in uniform straight-line motion as long as the net force on it is zero.',
    ),
    formula: r'∑\vec{F} = 0 ⇒ \vec{v} = \t{const}',
    tags: 'инерция inertia law of inertia',
    src: ['up1:5'],
    cond: const Tx('Важи в инерциални отправни системи.', 'Valid in inertial reference frames.'),
    limits: const Tx(
      'Триенето на количката и въздушното съпротивление са пренебрегнати, освен зададената спирачна сила.',
      'Cart friction and air drag are neglected except for the applied braking force.',
    ),
    demos: [
      SceneDemo(
        [
          p('v_0', 'начална скорост', 'initial speed', 'm/s', 2, 0, 5),
          p('m', 'маса', 'mass', 'kg', 2, .5, 10),
          p('F', 'резултантна сила', 'net force', 'N', 0, -4, 4),
        ],
        [
          o('a', 'ускорение', 'acceleration', 'm/s²', (v) => v['F'] / v['m']),
          o('v', 'проекция на скоростта след 2 s', 'velocity along x after 2 s', 'm/s', (v) => v['v_0'] + v['a'] * 2),
        ],
        (v) => [
          law(
            'Закон за инерцията',
            'Law of inertia',
            r'∑\vec{F} = 0 ⇒ \vec{v} = \t{const}',
            'Не е нужна сила, за да се поддържа движение – сила е нужна, за да се промени то.',
            'No force is needed to maintain motion – a force is needed to change it.',
          ),
          st('Ускорение от резултантната сила', 'Acceleration from the net force', r'a = \frac{F}{m}'),
          st(
            'Проекция на скоростта след 2 s',
            'Velocity along x after 2 s',
            r'v = v_0 + a·2',
            v['F'] == 0
                ? 'Векторът на скоростта не се променя: това е първият закон.'
                : 'Силата променя проекцията на скоростта; при смяна на знака посоката се обръща.',
            v['F'] == 0
                ? 'The velocity does not change: this is the first law.'
                : 'The force changes the velocity component; a sign change means reversal of direction.',
          ),
        ],
        (s) {
          s.ground(200);
          final a = s['a'], v0 = s['v_0'];
          // Лентата се превърта заедно с количката (30 px = 1 m).
          final x = v0 * s.t + a * s.t * s.t / 2, v = v0 + a * s.t;
          final px = 60 + ((x * 30) % 280 + 280) % 280;
          for (var k = 0; k < 14; k++) {
            s.line(Offset(k * 30.0, 212), Offset(k * 30.0, 218), C.dim, 1);
          }
          _cart(s, px, 200, 58, C.teal, fq(s['m'], 'kg', 2));
          s.vec(Offset(px, 158), v * 16, 0, C.blue, label: 'v = ${fq(v, 'm/s', 2)}');
          if (s['F'] != 0) s.vec(Offset(px, 138), s['F'] * 18, 0, C.red, label: 'F');
          final pl = s.plot(const Rect.fromLTWH(50, 30, 300, 80), 0, 8, min(-6, v0 + a * 8), max(10, v0 + a * 8), x: 't, s', y: 'v, m/s');
          pl.fn((t) => v0 + a * t, C.blue);
          pl.dot(cyc(s.t, 8), v0 + a * cyc(s.t, 8), C.yellow);
        },
      ),
    ],
  ),
  Entry(
    'mech.newton2',
    Cat.mechanics,
    Level.basic,
    const Tx('Втори закон на Нютон', 'Newton’s second law'),
    const Tx(
      'Ускорението на тяло е право пропорционално на резултантната сила и обратно пропорционално на масата му.',
      'The acceleration of a body is proportional to the net force and inversely proportional to its mass.',
    ),
    formula: r'\vec{F} = m \vec{a}',
    tags: 'сила маса ускорение force',
    src: ['up1:5', 'up1:6'],
    cond: const Tx(
      'Постоянна маса, инерциална отправна система, скорости много по-малки от c.',
      'Constant mass, inertial frame, speeds much smaller than c.',
    ),
    demos: [
      SceneDemo(
        [
          p('F', 'теглеща сила', 'pulling force', 'N', 6, 0, 20),
          p('m', 'маса', 'mass', 'kg', 3, .5, 10),
          p('μ', 'коефициент на триене', 'friction coefficient', '', .05, 0, .5),
        ],
        [
          o('F_f', 'сила на триене', 'friction force', 'N', (v) => min(v['F'], v['μ'] * v['m'] * _g)),
          o('a', 'ускорение', 'acceleration', 'm/s²', (v) => (v['F'] - v['F_f']) / v['m']),
          o('v', 'проекция на скоростта след 2 s', 'velocity along x after 2 s', 'm/s', (v) => v['a'] * 2),
        ],
        (v) => [
          if (v['F'] > v['μ'] * v['m'] * _g)
            st('Сила на триене при плъзгане', 'Kinetic friction force', r'F_f = μ m g')
          else
            law(
              'Триене при покой',
              'Static friction',
              r'F_f = F',
              'Теглещата сила не надвишава максималното триене – тялото не тръгва.',
              'The pull does not exceed the maximum friction – the body does not start moving.',
            ),
          st(
            'Ускорение',
            'Acceleration',
            r'a = \frac{F - F_f}{m}',
            'Ускорението определя резултантната сила, а не самата теглеща сила.',
            'Acceleration is set by the net force, not by the pull alone.',
          ),
          st('Скорост след 2 s от покой', 'Speed after 2 s from rest', r'v = a·2'),
        ],
        (s) {
          s.ground(210);
          final a = s['a'], T = a > 0 ? min(6.0, sqrt(2 * 280 / (18 * a))) : 6.0, t = cyc(s.t, T + .6), tt = min(t, T);
          final x = 60 + 18 * a * tt * tt / 2, v = a * tt;
          final w = 34 + 14 * pow(s['m'], 1 / 3).toDouble();
          s.block(Rect.fromLTWH(x - w / 2, 210 - w * .8, w, w * .8), C.orange, fq(s['m'], 'kg', 2));
          s.vec(Offset(x + w / 2, 210 - w * .4), s['F'] * 6, 0, C.red, label: 'F');
          s.vec(Offset(x - w / 2, 205), -s['F_f'] * 6, 0, C.violet, label: 'F_f');
          s.vec(Offset(x, 195 - w), v * 12, 0, C.blue, label: 'v');
          s.text('v = ${fq(v, 'm/s', 3)}', const Offset(14, 262), c: C.blue);
          s.text(s.val('a'), const Offset(200, 262), c: C.yellow, align: 0);
          s.text('t = ${fq(tt, 's', 2)}', const Offset(386, 262), c: C.dim, align: 1);
          final pl = s.plot(const Rect.fromLTWH(50, 28, 300, 74), 0, 20, 0, max(.1, 20 / s['m']), x: 'F, N', y: 'a, m/s²');
          pl.fn((f) => max(0, f / s['m'] - s['μ'] * _g), C.yellow);
          pl.dot(s['F'], a, C.red, guides: true);
        },
      ),
    ],
  ),
  Entry(
    'mech.newton3',
    Cat.mechanics,
    Level.basic,
    const Tx('Трети закон на Нютон', 'Newton’s third law'),
    const Tx(
      'Две тела си действат със сили, равни по големина и противоположни по посока. Силите са приложени към различни тела и не се уравновесяват.',
      'Two bodies act on each other with forces equal in magnitude and opposite in direction. The forces act on different bodies and do not cancel.',
    ),
    formula: r'\vec{F}_{12} = -\vec{F}_{21}',
    tags: 'действие противодействие action reaction',
    src: ['up1:5'],
    cond: const Tx('Взаимодействие на две тела; триенето е пренебрегнато.', 'Two interacting bodies; friction is neglected.'),
    demos: [
      SceneDemo(
        [
          p('m_1', 'маса на кънкьор 1', 'mass of skater 1', 'kg', 80, 30, 120),
          p('m_2', 'маса на кънкьор 2', 'mass of skater 2', 'kg', 50, 30, 120),
          p('F', 'сила на взаимно отблъскване', 'mutual push force', 'N', 200, 50, 400),
          p('τ', 'време на контакт', 'contact time', 's', .4, .1, 1),
        ],
        [
          o('a_1', 'ускорение на 1', 'acceleration of 1', 'm/s²', (v) => v['F'] / v['m_1']),
          o('a_2', 'ускорение на 2', 'acceleration of 2', 'm/s²', (v) => v['F'] / v['m_2']),
          o('v_1', 'скорост на 1', 'speed of 1', 'm/s', (v) => v['a_1'] * v['τ']),
          o('v_2', 'скорост на 2', 'speed of 2', 'm/s', (v) => v['a_2'] * v['τ']),
        ],
        (v) => [
          law('Действие и противодействие', 'Action and reaction', r'\vec{F}_{12} = -\vec{F}_{21}'),
          st('Ускорение на първия', 'Acceleration of the first', r'a_1 = \frac{F}{m_1}'),
          st(
            'Ускорение на втория',
            'Acceleration of the second',
            r'a_2 = \frac{F}{m_2}',
            'Силите са равни, но по-лекият получава по-голямо ускорение.',
            'The forces are equal, but the lighter one gets the greater acceleration.',
          ),
          st('Скорост на първия след отблъскване', 'Speed of the first after the push', r'v_1 = a_1 τ'),
          st(
            'Скорост на втория след отблъскване',
            'Speed of the second after the push',
            r'v_2 = a_2 τ',
            'Импулсите са равни и противоположни: m₁v₁ = m₂v₂.',
            'The momenta are equal and opposite: m₁v₁ = m₂v₂.',
          ),
        ],
        (s) {
          s.ground(215);
          final t = cyc(s.t, 6), c = s['τ'] * 2; // контактът е показан забавено 2×
          final tc = min(t, c) / 2, ta = max(0.0, t - c);
          double x(double a, double v) => a * tc * tc / 2 + v * ta;
          final x1 = 178 - 26 * x(s['a_1'], s['v_1']), x2 = 222 + 26 * x(s['a_2'], s['v_2']);
          void man(double x, double m, Color c, double dir) {
            final h = 60 + m * .35;
            s.ball(Offset(x, 210 - h), 10, c);
            s.line(Offset(x, 220 - h), Offset(x, 180), c, 7 + m / 25);
            s.line(Offset(x, 180), Offset(x - 7, 212), c, 5);
            s.line(Offset(x, 180), Offset(x + 7, 212), c, 5);
            s.line(Offset(x, 228 - h), Offset(x + dir * 20, 232 - h), c, 4);
          }

          man(x1, s['m_1'], C.blue, 1);
          man(x2, s['m_2'], C.orange, -1);
          if (t < c) {
            s.vec(Offset(x1 - 12, 120), -s['F'] * .28, 0, C.red, label: 'F₂₁');
            s.vec(Offset(x2 + 12, 120), s['F'] * .28, 0, C.red, label: 'F₁₂');
            s.glow(const Offset(200, 138), 24, C.yellow);
          } else {
            s.vec(Offset(x1, 105), -s['v_1'] * 40, 0, C.teal, label: 'v₁');
            s.vec(Offset(x2, 105), s['v_2'] * 40, 0, C.teal, label: 'v₂');
          }
          s.text(s.val('v_1'), const Offset(14, 40), c: C.blue);
          s.text(s.val('v_2'), const Offset(386, 40), c: C.orange, align: 1);
          s.caption(t < c ? tr('контакт (забавено)', 'contact (slowed)') : tr('движение по инерция', 'coasting'));
        },
      ),
    ],
  ),
  Entry(
    'mech.gravitation',
    Cat.mechanics,
    Level.school,
    const Tx('Закон за всемирното привличане', 'Law of universal gravitation'),
    const Tx(
      'Всеки две тела се привличат със сила, пропорционална на масите и обратно пропорционална на квадрата на разстоянието.',
      'Any two bodies attract each other with a force proportional to their masses and inversely proportional to the square of the distance.',
    ),
    formula: r'F = G \frac{m_1 m_2}{r^2}',
    tags: 'гравитация gravity нютон newton',
    src: ['up1:13', 'codata'],
    cond: const Tx(
      'Точкови маси или сферично симетрични тела; r е между центровете.',
      'Point masses or spherically symmetric bodies; r is centre to centre.',
    ),
    limits: const Tx(
      'При силни полета и скорости, близки до c, е нужна общата теория на относителността.',
      'Strong fields and speeds near c require general relativity.',
    ),
    demos: [
      SceneDemo(
        [
          p('m_1', 'маса на планетата', 'planet mass', 'M⊕', 1, .1, 20, scale: K.mEarth, log: true),
          p('m_2', 'маса на спътника', 'satellite mass', 'kg', 1000, 1, 10000, log: true),
          p('r', 'разстояние между центровете', 'centre distance', 'Mm', 12, 7, 50, scale: 1e6),
        ],
        [
          o('F', 'гравитационна сила', 'gravitational force', 'N', (v) => K.gG * v['m_1'] * v['m_2'] / sq(v['r'])),
          o('g_r', 'ускорение на това разстояние', 'acceleration at this distance', 'm/s²', (v) => K.gG * v['m_1'] / sq(v['r'])),
        ],
        (v) => [
          st(
            'Гравитационна сила',
            'Gravitational force',
            r'F = G \frac{m_1 m_2}{r^2}',
            'Силата действа и върху двете тела с една и съща големина.',
            'The force acts on both bodies with the same magnitude.',
          ),
          st(
            'Ускорение на спътника',
            'Satellite acceleration',
            r'g_r = \frac{F}{m_2}',
            'Масата на спътника се съкращава: ускорението не зависи от нея.',
            'The satellite’s mass cancels: its acceleration does not depend on it.',
          ),
        ],
        (s) {
          final rP = 16 + 9 * pow(s['m_1'] / K.mEarth, 1 / 3).toDouble();
          const a = Offset(80, 190);
          final b = Offset(80 + s['r'] / 1e6 * 5.6, 190);
          for (var k = 1; k < 7; k++) {
            s.circle(a, k * 38 + (s.t * -14) % 38, C.blue.withValues(alpha: .5 / k));
          }
          s.ball(a, rP, C.blue, '1');
          s.ball(b, 8, C.orange, '2');
          final f = clampLog(s['F'], 1, 1e6) * 60 + 8;
          s.vec(b.translate(-8, 0), -f, 0, C.red);
          s.text('F', b.translate(-12 - f / 2, -12), c: C.red, bold: true);
          s.vec(a.translate(rP, 0), min(f, b.dx - a.dx - rP - f - 12), 0, C.red);
          s.dim(Offset(a.dx, 245), Offset(b.dx, 245), 'r');
          final pl = s.plot(const Rect.fromLTWH(210, 26, 170, 90), 7, 50, 0, s['g_r'] * sq(s['r'] / 7e6), x: 'r, Mm', y: 'gᵣ, m/s²');
          pl.fn((r) => s['g_r'] * sq(s['r'] / (r * 1e6)), C.teal);
          pl.dot(s['r'] / 1e6, s['g_r'], C.red, guides: true);
          s.text(s.val('F'), const Offset(14, 30), c: C.red, bold: true, size: 13);
          s.caption(tr('дължината на вектора F е в логаритмичен мащаб', 'vector F is drawn on a logarithmic scale'));
        },
      ),
    ],
  ),
  Entry(
    'mech.uniform',
    Cat.mechanics,
    Level.basic,
    const Tx('Равномерно праволинейно движение', 'Uniform linear motion'),
    const Tx('Тялото изминава равни пътища за равни интервали от време.', 'The body covers equal distances in equal time intervals.'),
    formula: r's = v t',
    tags: 'скорост път speed distance velocity',
    src: ['up1:3'],
    cond: const Tx('Скоростта е постоянна по големина и посока.', 'Velocity is constant in magnitude and direction.'),
    demos: [
      SceneDemo(
        [p('v', 'скорост', 'speed', 'm/s', 2, .2, 5), p('t', 'време', 'time', 's', 5, 1, 10)],
        [o('s', 'изминат път', 'distance', 'm', (v) => v['v'] * v['t'])],
        (v) => [
          law('Определение на скоростта', 'Definition of speed', r'v = \frac{Δs}{Δt}'),
          st(
            'Изминат път',
            'Distance travelled',
            r's = v t',
            'На графиката s(t) е права, а наклонът ѝ е скоростта.',
            'The graph s(t) is a straight line whose slope is the speed.',
          ),
        ],
        (s) {
          final t = cyc(s.t, s['t'] + 1), tt = min(t, s['t']), k = 340 / s['s'];
          s.ground(120);
          for (var i = 0; i <= tt.floor(); i++) {
            s.circle(Offset(30 + s['v'] * i * k, 102), 4, C.teal.withValues(alpha: .5), fill: true);
          }
          _cart(s, 30 + s['v'] * tt * k, 120, 40, C.teal);
          s.vec(Offset(30 + s['v'] * tt * k, 74), s['v'] * 9, 0, C.blue, label: 'v');
          final pl = s.plot(const Rect.fromLTWH(50, 160, 300, 95), 0, 10, 0, 50, x: 't, s', y: 's, m');
          pl.fn((x) => s['v'] * x, C.teal, to: tt);
          pl.dot(tt, s['v'] * tt, C.yellow, guides: true, label: fq(s['v'] * tt, 'm', 3));
        },
      ),
    ],
  ),
  Entry(
    'mech.accelerated',
    Cat.mechanics,
    Level.basic,
    const Tx('Равноускорително движение', 'Uniformly accelerated motion'),
    const Tx(
      'При постоянно ускорение скоростта расте линейно, а пътят – с квадрата на времето.',
      'With constant acceleration, speed grows linearly and distance grows with the square of time.',
    ),
    formula: r's = v_0 t + \frac{a t^2}{2}',
    tags: 'ускорение acceleration',
    src: ['up1:3'],
    cond: const Tx('Ускорението е постоянно и по посока на движението.', 'Acceleration is constant and along the motion.'),
    demos: [
      SceneDemo(
        [
          p('v_0', 'начална скорост', 'initial speed', 'm/s', 1, 0, 10),
          p('a', 'ускорение', 'acceleration', 'm/s²', 1.5, .1, 5),
          p('t', 'време', 'time', 's', 4, 1, 8),
        ],
        [
          o('v', 'крайна скорост', 'final speed', 'm/s', (v) => v['v_0'] + v['a'] * v['t']),
          o('s', 'път', 'distance', 'm', (v) => v['v_0'] * v['t'] + v['a'] * sq(v['t']) / 2),
          o('v_2', 'v²', 'v²', 'm²/s²', (v) => sq(v['v']), show: false),
        ],
        (v) => [
          st('Скорост', 'Speed', r'v = v_0 + a t'),
          st(
            'Път',
            'Distance',
            r's = v_0 t + \frac{a t^2}{2}',
            'Това е лицето под графиката v(t): правоъгълник и триъгълник.',
            'This is the area under the v(t) graph: a rectangle plus a triangle.',
          ),
          st('Проверка без времето', 'Check without time', r'v = \sqrt{v_0^2 + 2 a s}'),
        ],
        (s) {
          final t = cyc(s.t, s['t'] + 1), tt = min(t, s['t']), k = 330 / s['s'];
          double pos(double x) => s['v_0'] * x + s['a'] * x * x / 2;
          s.ground(110);
          for (var i = 0; i <= (tt * 2).floor(); i++) {
            s.circle(Offset(35 + pos(i / 2) * k, 93), 3.5, C.orange.withValues(alpha: .5), fill: true);
          }
          final v = s['v_0'] + s['a'] * tt;
          _cart(s, 35 + pos(tt) * k, 110, 40, C.orange);
          s.vec(Offset(35 + pos(tt) * k, 62), v * 4, 0, C.blue, label: 'v');
          final a = s.plot(const Rect.fromLTWH(34, 155, 150, 95), 0, s['t'], 0, s['v'], x: 't, s', y: 'v, m/s');
          a.area((x) => s['v_0'] + s['a'] * x, 0, tt, C.blue);
          a.fn((x) => s['v_0'] + s['a'] * x, C.blue);
          a.dot(tt, v, C.yellow, label: fmt(v, 3));
          final b = s.plot(const Rect.fromLTWH(230, 155, 150, 95), 0, s['t'], 0, s['s'], x: 't, s', y: 's, m');
          b.fn(pos, C.orange);
          b.dot(tt, pos(tt), C.yellow, label: fmt(pos(tt), 3));
        },
      ),
    ],
  ),
  Entry(
    'mech.freefall',
    Cat.mechanics,
    Level.basic,
    const Tx('Свободно падане', 'Free fall'),
    const Tx(
      'Без въздушно съпротивление всички тела падат с еднакво ускорение независимо от масата си.',
      'Without air resistance all bodies fall with the same acceleration regardless of mass.',
    ),
    formula: r'h = \frac{g t^2}{2}',
    tags: 'падане галилей galileo gravity',
    src: ['up1:3'],
    cond: const Tx('Само гравитационна сила; g е постоянно по височината.', 'Gravity only; g is constant over the height.'),
    limits: const Tx('Въздушното съпротивление не се отчита.', 'Air resistance is not included.'),
    demos: [
      SceneDemo(
        [p('h', 'височина', 'height', 'm', 20, 1, 100), p('g', 'ускорение на свободното падане', 'gravitational acceleration', 'm/s²', _g, 1.6, 25)],
        [
          o('t', 'време на падане', 'fall time', 's', (v) => sqrt(2 * v['h'] / v['g'])),
          o('v', 'скорост при удара', 'impact speed', 'm/s', (v) => sqrt(2 * v['g'] * v['h'])),
        ],
        (v) => [
          law('Път при падане от покой', 'Distance fallen from rest', r'h = \frac{g t^2}{2}'),
          st(
            'Време на падане',
            'Fall time',
            r't = \sqrt{\frac{2h}{g}}',
            'Масата не участва: перо и чук падат заедно във вакуум.',
            'Mass does not appear: a feather and a hammer fall together in vacuum.',
          ),
          st('Скорост при удара', 'Impact speed', r'v = \sqrt{2 g h}'),
        ],
        (s) {
          final slow = max(1.0, 2.5 / s['t']); // забавяне при кратко падане
          final t = min(cyc(s.t / slow, s['t'] + .8 / slow), s['t']);
          final k = 210 / s['h'], y = 40 + s['g'] * t * t / 2 * k;
          s.ground(258, 20, 200);
          for (var i = 0; i < 12; i++) {
            final ti = s['t'] * i / 8;
            if (ti <= t) s.circle(Offset(75, 40 + s['g'] * ti * ti / 2 * k), 4, C.teal.withValues(alpha: .4));
          }
          s.ball(Offset(75, y), 9, C.teal);
          s.ball(Offset(140, y), 15, C.orange);
          final v = s['g'] * t;
          s.vec(Offset(75, y + 9), 0, v / s['v'] * 45, C.blue, label: 'v');
          s.dim(const Offset(26, 40), const Offset(26, 250), 'h');
          final pl = s.plot(const Rect.fromLTWH(240, 40, 140, 90), 0, s['t'], 0, s['v'], x: 't, s', y: 'v, m/s');
          pl.fn((x) => s['g'] * x, C.blue);
          pl.dot(t, v, C.yellow, label: fmt(v, 3));
          final p2 = s.plot(const Rect.fromLTWH(240, 165, 140, 90), 0, s['t'], 0, s['h'], x: 't, s', y: 'y, m');
          p2.fn((x) => s['h'] - s['g'] * x * x / 2, C.teal);
          p2.dot(t, s['h'] - s['g'] * t * t / 2, C.yellow);
          if (slow > 1.05) s.caption(tr('показано ${fmt(slow, 2)} пъти забавено', 'shown ${fmt(slow, 2)} times slower'));
        },
      ),
    ],
  ),
  Entry(
    'mech.horizontal',
    Cat.mechanics,
    Level.school,
    const Tx('Хоризонтално хвърляне', 'Horizontal projectile'),
    const Tx(
      'Хоризонталното движение е равномерно, а вертикалното – свободно падане. Двете са независими.',
      'The horizontal motion is uniform and the vertical motion is free fall. They are independent.',
    ),
    formula: r'x = v_0 \sqrt{\frac{2h}{g}}',
    tags: 'хвърляне projectile',
    src: ['up1:4'],
    cond: const Tx('Без въздушно съпротивление, плоска Земя, постоянно g.', 'No air drag, flat ground, constant g.'),
    demos: [
      SceneDemo(
        [p('v_0', 'начална скорост', 'initial speed', 'm/s', 12, 1, 30), p('h', 'височина', 'height', 'm', 15, 2, 40)],
        [
          o('t', 'време на полета', 'flight time', 's', (v) => sqrt(2 * v['h'] / _g)),
          o('x', 'далечина', 'range', 'm', (v) => v['v_0'] * v['t']),
          o('v_y', 'вертикална скорост при падане', 'vertical speed at impact', 'm/s', (v) => _g * v['t']),
          o('v', 'скорост при падане', 'impact speed', 'm/s', (v) => sqrt(sq(v['v_0']) + sq(v['v_y']))),
        ],
        (v) => [
          st(
            'Време на полета',
            'Flight time',
            r't = \sqrt{\frac{2h}{g}}',
            'Определя се само от височината – както при обикновено падане.',
            'It depends only on the height – as in ordinary free fall.',
          ),
          st('Далечина', 'Range', r'x = v_0 t'),
          st('Вертикална скорост', 'Vertical speed', r'v_y = g t'),
          st('Скорост при удара', 'Impact speed', r'v = \sqrt{v_0^2 + v_y^2}'),
        ],
        (s) {
          final slow = max(1.0, 2.5 / s['t']), t = min(cyc(s.t / slow, s['t'] + .8), s['t']);
          final k = min(330 / max(s['x'], 1), 200 / s['h']);
          Offset at(double q) => Offset(50 + s['v_0'] * q * k, 250 - (s['h'] - _g * q * q / 2) * k);
          s.ground(258);
          s.block(Rect.fromLTRB(8, 258 - s['h'] * k, 50, 258), C.steel);
          s.poly([for (var i = 0; i <= 50; i++) at(s['t'] * i / 50)], C.dim.withValues(alpha: .5), w: 1);
          s.poly([for (var i = 0; i <= 40; i++) at(t * i / 40)], C.orange, w: 2.2);
          for (var i = 0; i <= 8; i++) {
            final q = s['t'] * i / 8;
            if (q > t) break;
            s.circle(Offset(50, at(q).dy), 3, C.violet.withValues(alpha: .7), fill: true);
            s.line(Offset(50, at(q).dy), at(q), C.grid, 1);
          }
          s.ball(at(t), 8, C.orange);
          s.vec(at(t), s['v_0'] * 2.2, 0, C.blue, label: 'vₓ');
          s.vec(at(t), 0, _g * t * 2.2, C.red, label: 'v_y');
          s.text(s.val('x'), const Offset(390, 276), align: 1, c: C.orange);
          s.text(s.val('t'), const Offset(200, 276), align: 0, c: C.dim);
          s.text(s.val('v'), const Offset(386, 22), align: 1, c: C.blue);
        },
      ),
    ],
  ),
  Entry(
    'mech.projectile',
    Cat.mechanics,
    Level.school,
    const Tx('Хвърляне под ъгъл', 'Projectile motion'),
    const Tx(
      'Тяло, хвърлено под ъгъл, описва парабола. Без съпротивление далечината е най-голяма при 45°.',
      'A body thrown at an angle follows a parabola. Without drag the range is greatest at 45°.',
    ),
    formula: r'L = \frac{v_0^2 \sin(2α)}{g}',
    tags: 'парабола trajectory range',
    src: ['up1:4'],
    cond: const Tx('Без въздушно съпротивление; начална и крайна точка на едно ниво.', 'No air drag; launch and landing at the same level.'),
    demos: [
      SceneDemo(
        [p('v_0', 'начална скорост', 'initial speed', 'm/s', 20, 5, 40), ang('α', 'ъгъл на хвърляне', 'launch angle', 50, 5, 85)],
        [
          o('T', 'време на полета', 'flight time', 's', (v) => 2 * v['v_0'] * sin(v['α']) / _g),
          o('H', 'максимална височина', 'maximum height', 'm', (v) => sq(v['v_0'] * sin(v['α'])) / (2 * _g)),
          o('L', 'далечина', 'range', 'm', (v) => sq(v['v_0']) * sin(2 * v['α']) / _g),
        ],
        (v) => [
          law('Компоненти на скоростта', 'Velocity components', r'v_x = v_0 \cos α, v_y = v_0 \sin α - g t'),
          st('Време на полета', 'Flight time', r'T = \frac{2 v_0 \sin α}{g}'),
          st('Максимална височина', 'Maximum height', r'H = \frac{v_0^2 \sin^2 α}{2g}'),
          st(
            'Далечина',
            'Range',
            r'L = \frac{v_0^2 \sin(2α)}{g}',
            'Ъглите α и 90° − α дават една и съща далечина.',
            'Angles α and 90° − α give the same range.',
          ),
        ],
        (s) {
          final mx = sq(s['v_0']) / _g, k = min(350 / mx, 210 / (mx / 2));
          Offset at(double a, double q) => Offset(25 + s['v_0'] * cos(a) * q * k, 255 - (s['v_0'] * sin(a) * q - _g * q * q / 2) * k);
          final a = s['α'], slow = max(1.0, 2.5 / s['T']), t = min(cyc(s.t / slow, s['T'] + .7), s['T']);
          s.ground(258);
          for (final d in [15, 30, 45, 60, 75]) {
            final b = rad(d.toDouble()), tb = 2 * s['v_0'] * sin(b) / _g;
            s.poly([for (var i = 0; i <= 40; i++) at(b, tb * i / 40)], C.grid, w: 1);
          }
          s.poly([for (var i = 0; i <= 40; i++) at(a, s['T'] * i / 40)], C.dim.withValues(alpha: .6), w: 1);
          s.poly([for (var i = 0; i <= 40; i++) at(a, t * i / 40)], C.teal, w: 2.4);
          final b = at(a, t);
          s.ball(b, 8, C.teal);
          s.vec(b, s['v_0'] * cos(a) * 1.6, 0, C.blue, label: 'vₓ');
          s.vec(b, 0, -(s['v_0'] * sin(a) - _g * t) * 1.6, C.red, label: 'v_y');
          s.angle(const Offset(25, 255), 34, 0, a, 'α');
          s.text('${s.val('H')}   ${s.val('L')}   ${s.val('T')}', const Offset(200, 278), align: 0);
        },
      ),
    ],
  ),
  Entry(
    'mech.circular',
    Cat.mechanics,
    Level.school,
    const Tx('Движение по окръжност и центростремително ускорение', 'Circular motion and centripetal acceleration'),
    const Tx(
      'При равномерно движение по окръжност скоростта непрекъснато сменя посоката си, затова има ускорение, насочено към центъра.',
      'In uniform circular motion the velocity keeps changing direction, so there is an acceleration toward the centre.',
    ),
    formula: r'a_c = \frac{v^2}{r}',
    tags: 'центростремителна сила centripetal force',
    src: ['up1:4', 'up1:6'],
    cond: const Tx('Постоянна по големина скорост.', 'Constant speed.'),
    limits: const Tx(
      '„Центробежната“ сила се появява само в неинерциалната система на въртящото се тяло.',
      'The “centrifugal” force appears only in the rotating, non-inertial frame.',
    ),
    demos: [
      SceneDemo(
        [p('r', 'радиус', 'radius', 'm', 1.5, .5, 3), p('v', 'скорост', 'speed', 'm/s', 3, .5, 8), p('m', 'маса', 'mass', 'kg', 1, .1, 5)],
        [
          o('ω', 'ъглова скорост', 'angular speed', 'rad/s', (v) => v['v'] / v['r']),
          o('T', 'период', 'period', 's', (v) => 2 * pi / v['ω']),
          o('a_c', 'центростремително ускорение', 'centripetal acceleration', 'm/s²', (v) => sq(v['v']) / v['r']),
          o('F_c', 'центростремителна сила', 'centripetal force', 'N', (v) => v['m'] * v['a_c']),
        ],
        (v) => [
          st('Ъглова скорост', 'Angular speed', r'ω = \frac{v}{r}'),
          st('Период', 'Period', r'T = \frac{2π}{ω}'),
          st(
            'Центростремително ускорение',
            'Centripetal acceleration',
            r'a_c = \frac{v^2}{r}',
            'Насочено е към центъра и е перпендикулярно на скоростта.',
            'It points to the centre and is perpendicular to the velocity.',
          ),
          st(
            'Необходима сила',
            'Required force',
            r'F_c = m a_c',
            'Ролята ѝ може да играе опън, гравитация, триене – това не е отделен вид сила.',
            'Tension, gravity or friction can play this role – it is not a separate kind of force.',
          ),
        ],
        (s) {
          const c = Offset(200, 145);
          final r = s['r'] * 38, a = s['ω'] * s.t, b = c + Offset(cos(a), -sin(a)) * r;
          s.circle(c, r, C.grid);
          s.line(c, b, C.dim, 1.5);
          s.circle(c, 3, C.dim, fill: true);
          for (var i = 1; i < 26; i++) {
            final q = a - i * .05;
            s.circle(c + Offset(cos(q), -sin(q)) * r, 3, C.orange.withValues(alpha: .5 * (1 - i / 26)), fill: true);
          }
          s.ball(b, 9, C.orange);
          s.vec(b, -sin(a) * s['v'] * 11, -cos(a) * s['v'] * 11, C.blue, label: 'v');
          final l = min(r - 12, 14 + s['a_c'] * 3);
          s.vec(b, -cos(a) * l, sin(a) * l, C.red, label: 'a');
          s.text(s.val('a_c'), const Offset(12, 20), c: C.red);
          s.text(s.val('F_c'), const Offset(12, 38), c: C.yellow);
          s.text(s.val('T'), const Offset(388, 20), align: 1, c: C.dim);
        },
      ),
    ],
  ),
  Entry(
    'mech.friction',
    Cat.mechanics,
    Level.school,
    const Tx('Сила на триене', 'Friction'),
    const Tx(
      'При покой триенето уравновесява приложената сила до максимална стойност. След тръгване триенето при плъзгане е почти постоянно и по-малко.',
      'At rest, friction balances the applied force up to a maximum. Once sliding starts, kinetic friction is nearly constant and smaller.',
    ),
    formula: r'F_f = μ N',
    tags: 'триене static kinetic coulomb',
    src: ['up1:6'],
    cond: const Tx('Сухо триене на твърди тела (модел на Кулон–Амонтон).', 'Dry friction of solids (Coulomb–Amontons model).'),
    limits: const Tx(
      'μ зависи от материалите и повърхността; моделът не описва смазка и високи скорости.',
      'μ depends on materials and surface; the model excludes lubrication and high speeds.',
    ),
    demos: [
      SceneDemo(
        [
          p('m', 'маса', 'mass', 'kg', 4, .5, 10),
          p('F', 'приложена сила', 'applied force', 'N', 15, 0, 60),
          p('μ_s', 'коефициент при покой', 'static coefficient', '', .5, .1, 1),
          p('μ_k', 'коефициент при плъзгане', 'kinetic coefficient', '', .35, .05, .9),
        ],
        [
          o('N', 'нормална реакция', 'normal force', 'N', (v) => v['m'] * _g),
          o('F_max', 'максимално триене при покой', 'maximum static friction', 'N', (v) => v['μ_s'] * v['N']),
          o('F_f', 'сила на триене', 'friction force', 'N', (v) => v['F'] <= v['F_max'] ? v['F'] : min(v['μ_k'], v['μ_s']) * v['N']),
          o('a', 'ускорение', 'acceleration', 'm/s²', (v) => (v['F'] - v['F_f']) / v['m']),
          o('μ', 'ефективен коефициент', 'effective coefficient', '', (v) => min(v['μ_k'], v['μ_s']), show: false),
        ],
        (v) => [
          st('Нормална реакция', 'Normal force', r'N = m g'),
          st('Граница на триенето при покой', 'Limit of static friction', r'F_{max} = μ_s N'),
          if (v['F'] <= v['F_max'])
            law(
              'Тялото остава в покой',
              'The body stays at rest',
              r'F_f = F ≤ F_{max}',
              'Триенето нараства заедно с приложената сила.',
              'Friction grows together with the applied force.',
            )
          else
            st(
              'Триене при плъзгане',
              'Kinetic friction',
              r'F_f = μ N',
              'μ тук е коефициентът при плъзгане; той не може да надвишава този при покой.',
              'μ here is the kinetic coefficient; it cannot exceed the static one.',
            ),
          st('Ускорение', 'Acceleration', r'a = \frac{F - F_f}{m}'),
        ],
        (s) {
          s.ground(130);
          final a = s['a'], t = cyc(s.t, 4), x = 110 + min(220.0, a * t * t * 8) + (a == 0 && s['F'] > 0 ? sin(s.t * 40) * .5 : 0);
          s.block(Rect.fromLTWH(x - 32, 82, 64, 48), C.orange, fq(s['m'], 'kg', 2));
          s.vec(Offset(x + 32, 100), s['F'] * 1.7, 0, C.red, label: 'F');
          s.vec(Offset(x - 32, 126), -s['F_f'] * 1.7, 0, C.violet, label: 'F_f');
          s.vec(Offset(x, 82), 0, -s['N'] * .55, C.green, label: 'N');
          s.vec(Offset(x, 130), 0, s['N'] * .35, C.blue, label: 'mg');
          final m = max(60.0, s['F_max'] * 1.2),
              pl = s.plot(const Rect.fromLTWH(60, 185, 290, 78), 0, m, 0, s['F_max'] * 1.2, x: 'F, N', y: 'F_f, N');
          pl.fn((f) => f, C.violet, to: s['F_max']);
          pl.fn((f) => s['μ'] * s['N'], C.violet, from: s['F_max'] * 1.0001);
          pl.dot(s['F'], s['F_f'], C.yellow, label: fq(s['F_f'], 'N', 3));
          pl.vline(s['F_max'], C.dim, tr('тръгване', 'slip'));
        },
      ),
    ],
  ),
  Entry(
    'mech.hooke',
    Cat.mechanics,
    Level.basic,
    const Tx('Закон на Хук', 'Hooke’s law'),
    const Tx(
      'Еластичната сила на пружина е пропорционална на деформацията и е насочена срещу нея.',
      'The elastic force of a spring is proportional to its deformation and directed against it.',
    ),
    formula: r'F = -k x',
    tags: 'пружина spring еластичност',
    src: ['up1:7', 'up1:15'],
    cond: const Tx(
      'Малки деформации в областта на еластичност; пружината е без маса.',
      'Small deformations within the elastic range; massless spring.',
    ),
    demos: [
      SceneDemo(
        [p('m', 'маса на теглилката', 'load mass', 'kg', 1, .1, 5), p('k', 'коефициент на еластичност', 'spring constant', 'N/m', 100, 30, 500)],
        [
          o('F', 'сила на тежестта', 'weight', 'N', (v) => v['m'] * _g),
          o('x', 'удължение в равновесие', 'equilibrium extension', 'm', (v) => v['F'] / v['k']),
          o('W', 'потенциална енергия', 'elastic energy', 'J', (v) => v['k'] * sq(v['x']) / 2),
        ],
        (v) => [
          st('Тежест на теглилката', 'Weight of the load', r'F = m g'),
          st(
            'Удължение в равновесие',
            'Equilibrium extension',
            r'x = \frac{F}{k}',
            'Еластичната сила kx уравновесява тежестта.',
            'The elastic force kx balances the weight.',
          ),
          st('Натрупана енергия', 'Stored energy', r'W = \frac{k x^2}{2}'),
        ],
        (s) {
          final k = min(300.0, 110 / max(s['x'], .01));
          // Успокояване около равновесието: затихващо трептене.
          final w = sqrt(s['k'] / s['m']), x = s['x'] * (1 - exp(-1.1 * s.t) * cos(min(w, 9) * s.t));
          s.line(const Offset(50, 30), const Offset(190, 30), C.steel, 4);
          s.spring(const Offset(80, 30), const Offset(80, 110), C.dim);
          s.spring(const Offset(150, 30), Offset(150, 110 + x * k), C.teal);
          s.block(Rect.fromLTWH(128, 110 + x * k, 44, 34), C.orange, fq(s['m'], 'kg', 2));
          s.line(const Offset(60, 110), const Offset(215, 110), C.dim, 1, true);
          s.dim(const Offset(205, 110), Offset(205, 110 + x * k), 'x');
          s.vec(Offset(150, 144 + x * k), 0, 34, C.blue, label: 'mg');
          s.vec(Offset(134, 110 + x * k), 0, -34 * x / s['x'], C.red, label: 'Fₑ');
          final pl = s.plot(
            const Rect.fromLTWH(262, 50, 118, 150),
            0,
            max(.2, s['x'] * 1.3),
            0,
            max(.2, s['x'] * 1.3) * s['k'],
            x: 'x, m',
            y: 'F, N',
          );
          pl.area((q) => s['k'] * q, 0, x, C.teal);
          pl.fn((q) => s['k'] * q, C.teal);
          pl.dot(x, s['k'] * x, C.yellow, label: fmt(s['k'] * x, 3));
          s.text(s.val('x'), const Offset(262, 232), c: C.yellow);
          s.text(s.val('W'), const Offset(262, 250), c: C.teal);
        },
      ),
    ],
  ),
  Entry(
    'mech.work',
    Cat.mechanics,
    Level.basic,
    const Tx('Механична работа', 'Mechanical work'),
    const Tx(
      'Работата е произведение от силата, преместването и косинуса на ъгъла между тях.',
      'Work is the product of force, displacement and the cosine of the angle between them.',
    ),
    formula: r'A = F s \cos α',
    tags: 'работа work energy',
    src: ['up1:7'],
    cond: const Tx('Постоянна сила и праволинейно преместване.', 'Constant force and straight displacement.'),
    demos: [
      SceneDemo(
        [p('F', 'сила', 'force', 'N', 20, 1, 50), p('s', 'преместване', 'displacement', 'm', 5, 1, 10), ang('α', 'ъгъл', 'angle', 35, 0, 180)],
        [
          o('F_x', 'компонента по пътя', 'component along the path', 'N', (v) => v['F'] * cos(v['α'])),
          o('A', 'работа', 'work', 'J', (v) => v['F'] * v['s'] * cos(v['α'])),
        ],
        (v) => [
          st('Компонента по движението', 'Component along the motion', r'F_x = F \cos α'),
          st(
            'Работа',
            'Work',
            r'A = F s \cos α',
            v['α'] > pi / 2 + 1e-9
                ? 'Силата се противопоставя на движението – работата е отрицателна.'
                : 'Само компонентата по посока на движението върши работа.',
            v['α'] > pi / 2 + 1e-9 ? 'The force opposes the motion – the work is negative.' : 'Only the component along the motion does work.',
          ),
        ],
        (s) {
          s.ground(170);
          final f = min(cyc(s.t, 5) / 4, 1.0), x = 60 + f * s['s'] * 25;
          s.block(Rect.fromLTWH(x - 24, 130, 48, 40), C.orange);
          s.vec(Offset(x, 140), cos(s['α']) * s['F'] * 2.2, -sin(s['α']) * s['F'] * 2.2, C.red, label: 'F');
          s.vec(Offset(x, 158), cos(s['α']) * s['F'] * 2.2, 0, C.yellow, label: 'Fₓ');
          s.angle(Offset(x, 140), 26, 0, s['α'], 'α');
          s.dim(const Offset(60, 194), Offset(60 + s['s'] * 25, 194), 's');
          final pl = s.plot(const Rect.fromLTWH(60, 215, 270, 50), 0, 10, min(0, s['F_x']) * 1.1, max(s['F_x'], 0) * 1.1, x: 's, m', y: 'Fₓ, N');
          pl.area((_) => s['F_x'], 0, f * s['s'], s['A'] < 0 ? C.red : C.teal);
          s.text('A = ${fq(s['A'] * f, 'J', 3)}', const Offset(14, 24), c: C.teal, bold: true, size: 14);
        },
      ),
    ],
  ),
  Entry(
    'mech.power',
    Cat.mechanics,
    Level.basic,
    const Tx('Мощност', 'Mechanical power'),
    const Tx('Мощността показва колко бързо се извършва работата.', 'Power tells how fast work is done.'),
    formula: r'P = \frac{A}{t}',
    tags: 'мощност power ват watt',
    src: ['up1:7'],
    cond: const Tx('Средна мощност при равномерно повдигане; без загуби.', 'Average power for uniform lifting; no losses.'),
    demos: [
      SceneDemo(
        [
          p('m', 'маса на товара', 'load mass', 'kg', 50, 1, 200),
          p('h', 'височина', 'height', 'm', 4, 1, 10),
          p('t', 'време', 'time', 's', 5, 1, 20),
        ],
        [
          o('A', 'работа', 'work', 'J', (v) => v['m'] * _g * v['h']),
          o('P', 'мощност', 'power', 'W', (v) => v['A'] / v['t']),
          o('v', 'скорост', 'speed', 'm/s', (v) => v['h'] / v['t']),
        ],
        (v) => [
          st('Работа срещу тежестта', 'Work against gravity', r'A = m g h'),
          st('Мощност', 'Power', r'P = \frac{A}{t}'),
          st('Скорост на повдигане', 'Lifting speed', r'v = \frac{h}{t}', 'Еквивалентно: P = F·v.', 'Equivalently: P = F·v.'),
        ],
        (s) {
          void crane(double x, double t, Color c, String l) {
            final f = min(cyc(s.t, 22) % (t + 1) / t, 1.0), y = 240 - f * s['h'] * 17;
            s.line(Offset(x - 30, 40), Offset(x + 30, 40), C.steel, 4);
            s.circle(Offset(x, 50), 9, C.dim);
            s.line(Offset(x, 59), Offset(x, y - 34), C.dim, 1.5);
            s.block(Rect.fromLTWH(x - 22, y - 34, 44, 34), c, fq(s['m'], 'kg', 3));
            s.text(l, Offset(x, 268), align: 0, c: c);
          }

          s.ground(242);
          crane(110, s['t'], C.orange, 't = ${fq(s['t'], 's', 3)}, P = ${fq(s['P'], 'W', 3)}');
          crane(290, s['t'] * 2, C.blue, '2t: P/2 = ${fq(s['P'] / 2, 'W', 3)}');
          s.dim(const Offset(200, 240), Offset(200, 240 - s['h'] * 17), 'h');
          s.caption(tr('Еднаква работа, различно време', 'Same work, different time'));
        },
      ),
    ],
  ),
  Entry(
    'mech.kinetic',
    Cat.mechanics,
    Level.basic,
    const Tx('Кинетична енергия', 'Kinetic energy'),
    const Tx(
      'Енергията на движещо се тяло расте с квадрата на скоростта: двойна скорост означава четирикратна енергия и спирачен път.',
      'The energy of a moving body grows with the square of speed: double speed means four times the energy and stopping distance.',
    ),
    formula: r'E_k = \frac{m v^2}{2}',
    tags: 'енергия спирачен път braking distance',
    src: ['up1:7'],
    cond: const Tx('v ≪ c. Спирачният път е при постоянна сила на триене.', 'v ≪ c. The stopping distance assumes constant friction.'),
    demos: [
      SceneDemo(
        [
          p('m', 'маса', 'mass', 'kg', 1200, 500, 3000),
          p('v', 'скорост', 'speed', 'm/s', 15, 2, 35),
          p('μ', 'коефициент на триене', 'friction coefficient', '', .7, .1, 1),
        ],
        [
          o('E_k', 'кинетична енергия', 'kinetic energy', 'J', (v) => v['m'] * sq(v['v']) / 2),
          o('F_f', 'спирачна сила', 'braking force', 'N', (v) => v['μ'] * v['m'] * _g),
          o('s', 'спирачен път', 'stopping distance', 'm', (v) => v['E_k'] / v['F_f']),
        ],
        (v) => [
          st('Кинетична енергия', 'Kinetic energy', r'E_k = \frac{m v^2}{2}'),
          st('Спирачна сила', 'Braking force', r'F_f = μ m g'),
          st(
            'Спирачен път',
            'Stopping distance',
            r's = \frac{E_k}{F_f}',
            'Работата на триенето отнема цялата кинетична енергия. Масата се съкращава.',
            'The work of friction removes all kinetic energy. The mass cancels.',
          ),
        ],
        (s) {
          final a = s['μ'] * _g,
              T = s['v'] / a,
              t = cyc(s.t, T + 1.6),
              q = min(max(t - .6, 0), T).toDouble(),
              x = s['v'] * q - a * q * q / 2,
              v = z0(s['v'] - a * q);
          final sc = 270 / max(s['s'], 12);
          s.ground(120);
          s.line(Offset(70, 121), Offset(70 + x * sc, 121), C.red, 3);
          _cart(s, 70 + x * sc, 120, 54, C.blue);
          s.vec(Offset(70 + x * sc, 76), v * 2, 0, C.teal, label: 'v');
          s.dim(const Offset(70, 140), Offset(70 + s['s'] * sc, 140), 's = ${fq(s['s'], 'm', 3)}');
          final e = s.v['m'] * v * v / 2;
          final pl = s.plot(const Rect.fromLTWH(60, 175, 180, 82), 0, 35, 0, s['m'] * 35 * 35 / 2000, x: 'v, m/s', y: 'Eₖ, kJ');
          pl.fn((u) => s['m'] * u * u / 2000, C.orange);
          pl.dot(v, e / 1000, C.yellow);
          s.text('Eₖ = ${fq(e, 'J', 3)}', const Offset(262, 200), c: C.orange, bold: true);
          s.text('v = ${fq(v, 'm/s', 3)}', const Offset(262, 220), c: C.teal);
        },
      ),
    ],
  ),
  Entry(
    'mech.potential',
    Cat.mechanics,
    Level.basic,
    const Tx('Потенциална енергия', 'Gravitational potential energy'),
    const Tx(
      'Повдигнато тяло притежава енергия, която зависи от масата и височината над избраното нулево ниво.',
      'A raised body has energy that depends on its mass and height above the chosen zero level.',
    ),
    formula: r'E_p = m g h',
    tags: 'енергия височина height',
    src: ['up1:8'],
    cond: const Tx('Близо до земната повърхност, където g е постоянно.', 'Near the Earth’s surface, where g is constant.'),
    demos: [
      SceneDemo(
        [p('m', 'маса', 'mass', 'kg', 2, .1, 10), p('h', 'височина', 'height', 'm', 3, .2, 10)],
        [o('E_p', 'потенциална енергия', 'potential energy', 'J', (v) => v['m'] * _g * v['h'])],
        (v) => [
          st(
            'Потенциална енергия',
            'Potential energy',
            r'E_p = m g h',
            'Равна е на работата за повдигане на тялото. Не зависи от пътя, а само от височината.',
            'It equals the work needed to lift the body. It depends on height only, not on the path.',
          ),
        ],
        (s) {
          final f = smooth(0, 3, cyc(s.t, 5)), y = s['h'] * f, k = 21.0;
          s.ground(258);
          for (var i = 0; i <= 10; i++) {
            s.line(Offset(40, 250 - i * k), Offset(i % 5 == 0 ? 54 : 47, 250 - i * k), C.dim, 1);
            if (i % 5 == 0) s.text('$i m', Offset(36, 250 - i * k), align: 1, c: C.dim, size: 9);
          }
          final r = 8 + 5 * pow(s['m'], 1 / 3).toDouble();
          // Два пътя до една и съща височина.
          s.ball(Offset(110, 250 - r - y * k), r, C.orange);
          final top = 250 - s['h'] * k;
          s.poly([Offset(170, 258), Offset(290, top + 8), Offset(290, 258)], C.steel, close: true);
          s.ball(Offset(170 + 120 * f - 6, 250 - y * k - r), r, C.orange);
          s.block(Rect.fromLTWH(330, 250 - 190 * s['E_p'] * f / 1000, 34, 190 * s['E_p'] * f / 1000 + .1), C.teal);
          s.rect(const Rect.fromLTWH(330, 60, 34, 190), C.dim, w: 1);
          s.text('Eₚ', const Offset(347, 48), align: 0, c: C.teal);
          s.text('Eₚ = ${fq(s['m'] * _g * y, 'J', 3)}', const Offset(200, 24), align: 0, c: C.teal, bold: true, size: 14);
        },
      ),
    ],
  ),
  Entry(
    'mech.energy',
    Cat.mechanics,
    Level.school,
    const Tx('Запазване на механичната енергия', 'Conservation of mechanical energy'),
    const Tx(
      'Без триене сумата от кинетичната и потенциалната енергия остава постоянна – едната преминава в другата.',
      'Without friction the sum of kinetic and potential energy stays constant – one turns into the other.',
    ),
    formula: r'E_k + E_p = \t{const}',
    tags: 'енергия conservation',
    src: ['up1:8'],
    cond: const Tx('Действат само консервативни сили.', 'Only conservative forces act.'),
    limits: const Tx('Точково тяло без търкаляне и без триене.', 'A point body without rolling or friction.'),
    demos: [
      SceneDemo(
        [p('m', 'маса', 'mass', 'kg', 1, .1, 5), p('h', 'начална височина', 'initial height', 'm', 2, .3, 3)],
        [
          o('E', 'пълна енергия', 'total energy', 'J', (v) => v['m'] * _g * v['h']),
          o('v_max', 'скорост в най-ниската точка', 'speed at the lowest point', 'm/s', (v) => sqrt(2 * _g * v['h'])),
        ],
        (v) => [
          st('Пълна енергия в началото', 'Total energy at the start', r'E = m g h'),
          law('В най-ниската точка', 'At the lowest point', r'm g h = \frac{m v_{max}^2}{2}'),
          st(
            'Максимална скорост',
            'Maximum speed',
            r'v_{max} = \sqrt{2 g h}',
            'Не зависи от масата и формата на улея.',
            'It does not depend on the mass or the shape of the track.',
          ),
        ],
        (s) {
          // y = x²/2 (m); координатата x се получава от числено решение.
          Offset at(double x) => Offset(200 + x * 62, 200 - x * x / 2 * 56);
          s.poly([for (var i = -26; i <= 26; i++) at(i / 10).translate(0, 9)], C.steel, w: 3);
          final x = s.y[0], y = x * x / 2, ep = s['m'] * _g * y, ek = max(0.0, s['E'] - ep);
          s.line(Offset(20, at(sqrt(2 * s['h'])).dy), Offset(380, at(sqrt(2 * s['h'])).dy), C.dim, 1, true);
          s.ball(at(x), 9, C.orange);
          void bar(double px, double v, Color c, String l) {
            s.rect(Rect.fromLTWH(px, 232, 100, 12), C.grid, fill: true, round: 3);
            s.rect(Rect.fromLTWH(px, 232, 100 * clamp01(v / s['E']), 12), c, fill: true, round: 3);
            s.text('$l = ${fq(v, 'J', 3)}', Offset(px, 254), c: c);
          }

          bar(24, ep, C.teal, 'Eₚ');
          bar(150, ek, C.red, 'Eₖ');
          bar(276, ep + ek, C.yellow, 'E');
          s.text('v = ${fq(sqrt(2 * ek / s['m']), 'm/s', 3)}', const Offset(200, 20), align: 0, c: C.blue);
        },
        ode: OdeModel(
          (v) => [sqrt(2 * v['h']), 0],
          (v) => (t, y) {
            // Уравнение на Лагранж за y = x²/2: x″(1+x²) + x x′² + g x = 0.
            final x = y[0], u = y[1];
            return [u, -(x * u * u + _g * x) / (1 + x * x)];
          },
          .004,
        ),
      ),
    ],
  ),
  Entry(
    'mech.impulse',
    Cat.mechanics,
    Level.school,
    const Tx('Импулс и импулс на сила', 'Momentum and impulse'),
    const Tx(
      'Промяната на импулса е равна на произведението от силата и времето на действие. По-дългото спиране означава по-малка сила.',
      'The change in momentum equals force times the time it acts. A longer stop means a smaller force.',
    ),
    formula: r'Δp = F Δt',
    tags: 'импулс momentum airbag',
    src: ['up1:9'],
    cond: const Tx('F е средната сила за времето Δt.', 'F is the average force during Δt.'),
    uses: const Tx('Въздушни възглавници, каски, спортни постелки.', 'Airbags, helmets, sports mats.'),
    demos: [
      SceneDemo(
        [
          p('m', 'маса', 'mass', 'kg', 70, 1, 100),
          p('v', 'начална скорост', 'initial speed', 'm/s', 10, 1, 20),
          p('Δt', 'време на спиране', 'stopping time', 'ms', 100, 5, 500, scale: 1e-3, log: true),
        ],
        [o('p', 'импулс', 'momentum', 'kg·m/s', (v) => v['m'] * v['v']), o('F', 'средна сила', 'average force', 'N', (v) => v['p'] / v['Δt'])],
        (v) => [
          st('Импулс преди удара', 'Momentum before impact', r'p = m v'),
          st(
            'Средна сила при пълно спиране',
            'Average force for a full stop',
            r'F = \frac{p}{Δt}',
            'Въздушната възглавница увеличава Δt и така намалява силата.',
            'An airbag increases Δt and so reduces the force.',
          ),
        ],
        (s) {
          final d = 14 + 60 * clamp01((log(s['Δt'] / .005)) / log(100)), t = cyc(s.t, 4);
          s.ground(150);
          s.wall(330, 60, 150, false);
          final stop = 330 - 18.0, hit = stop - d, tt = t < 1.4 ? t / 1.4 : 1.0, q = clamp01((t - 1.4) / 1.0);
          final x = 60 + (hit - 60) * tt + d * (2 * q - q * q);
          s.rect(Rect.fromLTRB(x + 18, 80, 330, 150), C.teal.withValues(alpha: .35), fill: true, round: 8);
          s.ball(Offset(x, 131), 18, C.orange);
          if (t < 1.4) s.vec(Offset(x, 100), s['v'] * 5, 0, C.blue, label: 'v');
          if (q > 0 && q < 1) s.vec(Offset(x, 131), -20 - 60 * clampLog(s['F'], 10, 1e6), 0, C.red, label: 'F');
          final m = s['p'] / .02, pl = s.plot(const Rect.fromLTWH(60, 190, 280, 72), 0, 500, 0, min(m, s['F'] * 1.25), x: 't, ms', y: 'F, N');
          pl.pts([(0, 0), (0, s['F']), (s['Δt'] * 1e3, s['F']), (s['Δt'] * 1e3, 0)], C.red);
          pl.area((_) => s['F'], 0, s['Δt'] * 1e3, C.red);
          s.text('${s.val('F')}   (${fmt(s['F'] / (s['m'] * _g), 3)}·mg)', const Offset(200, 24), align: 0, c: C.red, bold: true);
          s.text(tr('площта = Δp = ${s.q_('p')}', 'area = Δp = ${s.q_('p')}'), const Offset(200, 276), align: 0, c: C.dim);
        },
      ),
    ],
  ),
  Entry(
    'mech.elastic',
    Cat.mechanics,
    Level.school,
    const Tx('Еластичен удар', 'Elastic collision'),
    const Tx(
      'При абсолютно еластичен удар се запазват и импулсът, и кинетичната енергия.',
      'In a perfectly elastic collision both momentum and kinetic energy are conserved.',
    ),
    formula: r"v_1' = \frac{(m_1 - m_2)v_1 + 2 m_2 v_2}{m_1 + m_2}",
    tags: 'запазване на импулса conservation of momentum collision',
    src: ['up1:9'],
    cond: const Tx('Челен удар, затворена система, без загуби.', 'Head-on collision, closed system, no losses.'),
    demos: [
      SceneDemo(
        [
          p('m_1', 'маса 1', 'mass 1', 'kg', 2, .5, 10),
          p('m_2', 'маса 2', 'mass 2', 'kg', 1, .5, 10),
          p('v_1', 'скорост 1', 'velocity 1', 'm/s', 2, .5, 4),
          p('v_2', 'скорост 2', 'velocity 2', 'm/s', -1, -4, .4),
        ],
        [
          o(
            'u_1',
            'скорост 1 след удара',
            'velocity 1 after',
            'm/s',
            (v) => ((v['m_1'] - v['m_2']) * v['v_1'] + 2 * v['m_2'] * v['v_2']) / (v['m_1'] + v['m_2']),
          ),
          o(
            'u_2',
            'скорост 2 след удара',
            'velocity 2 after',
            'm/s',
            (v) => ((v['m_2'] - v['m_1']) * v['v_2'] + 2 * v['m_1'] * v['v_1']) / (v['m_1'] + v['m_2']),
          ),
          o('p', 'общ импулс', 'total momentum', 'kg·m/s', (v) => v['m_1'] * v['v_1'] + v['m_2'] * v['v_2']),
          o('E_k', 'обща кинетична енергия', 'total kinetic energy', 'J', (v) => v['m_1'] * sq(v['v_1']) / 2 + v['m_2'] * sq(v['v_2']) / 2),
        ],
        (v) => [
          st('Общ импулс преди удара', 'Total momentum before', r'p = m_1 v_1 + m_2 v_2'),
          st('Кинетична енергия преди удара', 'Kinetic energy before', r'E_k = \frac{m_1 v_1^2}{2} + \frac{m_2 v_2^2}{2}'),
          st('Скорост на тяло 1 след удара', 'Velocity of body 1 after', r'u_1 = \frac{(m_1 - m_2)v_1 + 2 m_2 v_2}{m_1 + m_2}'),
          st('Скорост на тяло 2 след удара', 'Velocity of body 2 after', r'u_2 = \frac{(m_2 - m_1)v_2 + 2 m_1 v_1}{m_1 + m_2}'),
          st('Проверка на импулса', 'Momentum check', r'p = m_1 u_1 + m_2 u_2'),
          st('Проверка на енергията', 'Energy check', r'E_k = \frac{m_1 u_1^2}{2} + \frac{m_2 u_2^2}{2}'),
        ],
        (s) => _collisionScene(s, s['u_1'], s['u_2']),
      ),
    ],
  ),
  Entry(
    'mech.inelastic',
    Cat.mechanics,
    Level.school,
    const Tx('Нееластичен удар', 'Inelastic collision'),
    const Tx(
      'При абсолютно нееластичен удар телата продължават заедно. Импулсът се запазва, но част от кинетичната енергия се превръща в топлина и деформация.',
      'In a perfectly inelastic collision the bodies move on together. Momentum is conserved, but part of the kinetic energy becomes heat and deformation.',
    ),
    formula: r'v = \frac{m_1 v_1 + m_2 v_2}{m_1 + m_2}',
    tags: 'запазване на импулса collision',
    src: ['up1:9'],
    cond: const Tx('Челен удар, затворена система.', 'Head-on collision, closed system.'),
    demos: [
      SceneDemo(
        [
          p('m_1', 'маса 1', 'mass 1', 'kg', 2, .5, 10),
          p('m_2', 'маса 2', 'mass 2', 'kg', 1, .5, 10),
          p('v_1', 'скорост 1', 'velocity 1', 'm/s', 2, .5, 4),
          p('v_2', 'скорост 2', 'velocity 2', 'm/s', -1, -4, .4),
        ],
        [
          o('p', 'общ импулс', 'total momentum', 'kg·m/s', (v) => v['m_1'] * v['v_1'] + v['m_2'] * v['v_2']),
          o('v', 'обща скорост', 'common velocity', 'm/s', (v) => v['p'] / (v['m_1'] + v['m_2'])),
          o('Q', 'превърната енергия', 'converted energy', 'J', (v) => v['m_1'] * v['m_2'] / (2 * (v['m_1'] + v['m_2'])) * sq(v['v_1'] - v['v_2'])),
        ],
        (v) => [
          st('Общ импулс', 'Total momentum', r'p = m_1 v_1 + m_2 v_2'),
          st('Обща скорост след удара', 'Common velocity after', r'v = \frac{p}{m_1 + m_2}'),
          st('Енергия, превърната в топлина', 'Energy converted to heat', r'Q = \frac{m_1 m_2}{2(m_1 + m_2)}(v_1 - v_2)^2'),
        ],
        (s) => _collisionScene(s, s['v'], s['v']),
      ),
    ],
  ),
  Entry(
    'mech.rotation',
    Cat.mechanics,
    Level.school,
    const Tx('Въртеливо движение', 'Rotational motion'),
    const Tx(
      'Ъгловите величини се подчиняват на същите зависимости като линейните: φ ↔ s, ω ↔ v, ε ↔ a.',
      'Angular quantities obey the same relations as linear ones: φ ↔ s, ω ↔ v, ε ↔ a.',
    ),
    formula: r'φ = ω_0 t + \frac{ε t^2}{2}',
    tags: 'ъглова скорост angular velocity',
    src: ['up1:10'],
    cond: const Tx('Постоянно ъглово ускорение около неподвижна ос.', 'Constant angular acceleration about a fixed axis.'),
    demos: [
      SceneDemo(
        [
          p('ω_0', 'начална ъглова скорост', 'initial angular speed', 'rad/s', 1, 0, 5),
          p('ε', 'ъглово ускорение', 'angular acceleration', 'rad/s²', .6, -1, 3),
          p('r', 'радиус', 'radius', 'm', .8, .2, 1.2),
          p('t', 'време', 'time', 's', 4, 1, 8),
        ],
        [
          o('ω', 'ъглова скорост', 'angular speed', 'rad/s', (v) => v['ω_0'] + v['ε'] * v['t']),
          o('φ', 'ъгъл на завъртане', 'angle turned', 'rad', (v) => v['ω_0'] * v['t'] + v['ε'] * sq(v['t']) / 2),
          o('v', 'линейна скорост на ръба', 'rim speed', 'm/s', (v) => v['ω'] * v['r']),
        ],
        (v) => [
          st('Ъглова скорост', 'Angular speed', r'ω = ω_0 + ε t'),
          st('Ъгъл на завъртане', 'Angle turned', r'φ = ω_0 t + \frac{ε t^2}{2}'),
          st(
            'Скорост на точка от ръба',
            'Speed of a rim point',
            r'v = ω r',
            'Точките по-далеч от оста се движат по-бързо.',
            'Points farther from the axis move faster.',
          ),
        ],
        (s) {
          final t = min(cyc(s.t, s['t'] + 1), s['t']), a = s['ω_0'] * t + s['ε'] * t * t / 2, w = s['ω_0'] + s['ε'] * t;
          const c = Offset(130, 140);
          final r = s['r'] * 88;
          s.circle(c, r, C.steel.withValues(alpha: .35), fill: true);
          s.circle(c, r, C.steel, w: 3);
          for (var k = 0; k < 6; k++) {
            final q = a + k * pi / 3;
            s.line(c, c + Offset(cos(q), -sin(q)) * r, C.steel, 1.5);
          }
          for (final f in [.5, 1.0]) {
            final b = c + Offset(cos(a), -sin(a)) * r * f;
            s.ball(b, 6, f == 1 ? C.orange : C.teal);
            s.vec(b, -sin(a) * w * r * f * .22, -cos(a) * w * r * f * .22, f == 1 ? C.orange : C.teal, label: f == 1 ? 'v' : null);
          }
          final p1 = s.plot(
            const Rect.fromLTWH(270, 40, 110, 80),
            0,
            s['t'],
            min(0, min(s['ω'], s['ω_0'])),
            max(max(s['ω'], s['ω_0']), .1),
            x: 't, s',
            y: 'ω, rad/s',
          );
          p1.fn((x) => s['ω_0'] + s['ε'] * x, C.blue);
          p1.dot(t, w, C.yellow);
          final p2 = s.plot(const Rect.fromLTWH(270, 165, 110, 80), 0, s['t'], min(0, s['φ']), max(s['φ'], .1), x: 't, s', y: 'φ, rad');
          p2.fn((x) => s['ω_0'] * x + s['ε'] * x * x / 2, C.violet);
          p2.dot(t, a, C.yellow);
          s.text('ω = ${fq(w, 'rad/s', 3)}   φ = ${fq(a, 'rad', 3)}', const Offset(14, 270), c: C.text);
        },
      ),
    ],
  ),
  Entry(
    'mech.torque',
    Cat.mechanics,
    Level.school,
    const Tx('Момент на сила', 'Torque'),
    const Tx(
      'Въртящото действие на сила зависи от големината ѝ, от разстоянието до оста и от ъгъла.',
      'The turning effect of a force depends on its size, the distance to the axis and the angle.',
    ),
    formula: r'M = F r \sin α',
    tags: 'момент ключ wrench',
    src: ['up1:10'],
    cond: const Tx('α е ъгълът между рамото r и силата.', 'α is the angle between r and the force.'),
    demos: [
      SceneDemo(
        [
          p('F', 'сила', 'force', 'N', 50, 5, 200),
          p('r', 'дължина на ключа', 'wrench length', 'm', .3, .1, .5),
          ang('α', 'ъгъл', 'angle', 90, 10, 170),
        ],
        [
          o('d', 'рамо на силата', 'lever arm', 'm', (v) => v['r'] * sin(v['α'])),
          o('M', 'момент', 'torque', 'N·m', (v) => v['F'] * v['r'] * sin(v['α'])),
        ],
        (v) => [
          st(
            'Рамо на силата',
            'Lever arm',
            r'd = r \sin α',
            'Най-краткото разстояние от оста до линията на силата.',
            'The shortest distance from the axis to the line of action.',
          ),
          st('Момент', 'Torque', r'M = F r \sin α', 'При α = 90° рамото е най-голямо.', 'At α = 90° the lever arm is greatest.'),
        ],
        (s) {
          const c = Offset(80, 170);
          final l = s['r'] * 480, b = c + Offset(l, 0);
          final turn = .06 * sin(s.t * 2);
          final bb = c + Offset(cos(turn), -sin(turn)) * l;
          s.line(c, bb, C.steel, 14);
          s.circle(c, 20, C.steel, w: 9);
          s.poly([for (var k = 0; k < 6; k++) c + Offset(cos(k * pi / 3 + turn), -sin(k * pi / 3 + turn)) * 14], C.orange, close: true, fill: true);
          final f = 25 + s['F'] * .5, a = s['α'];
          s.vec(bb, cos(a) * f, -sin(a) * f, C.red, label: 'F');
          s.angle(b, 22, 0, a, 'α');
          final u = Offset(cos(a), -sin(a)), foot = b + u * ((c - b).dx * u.dx + (c - b).dy * u.dy);
          s.line(b - u * 60, foot + u * (foot.dy < c.dy ? 40 : -40), C.red.withValues(alpha: .4), 1, true);
          s.line(c, foot, C.teal, 2);
          s.text('d', (c + foot) / 2 + const Offset(6, -16), c: C.teal, aux: true, bold: true);
          s.dim(Offset(c.dx, 210), Offset(b.dx, 210), 'r');
          final q = clamp01(s['M'] / 100);
          for (var k = 0; k < 14; k++) {
            final z = -.6 + k * .12 * q;
            s.circle(c + Offset(cos(z), -sin(z)) * 40, 2, C.yellow, fill: true);
          }
          s.text(s.val('M'), const Offset(200, 30), align: 0, size: 15, c: C.yellow, bold: true);
          s.text(s.val('d'), const Offset(200, 52), align: 0, c: C.teal);
        },
      ),
    ],
  ),
  Entry(
    'mech.inertia',
    Cat.mechanics,
    Level.university,
    const Tx('Инерционен момент', 'Moment of inertia'),
    const Tx(
      'Инерционният момент показва как масата е разпределена спрямо оста. При търкаляне по наклон тела с по-малък I/(mr²) стигат първи.',
      'The moment of inertia shows how mass is distributed about an axis. Rolling down an incline, bodies with smaller I/(mr²) arrive first.',
    ),
    formula: r'I = ∑ m_i r_i^2',
    tags: 'търкаляне rolling цилиндър сфера пръстен',
    src: ['up1:10', 'up1:11'],
    cond: const Tx('Търкаляне без приплъзване от покой; хомогенни тела.', 'Rolling without slipping from rest; uniform bodies.'),
    demos: [
      SceneDemo(
        [
          p('m', 'маса', 'mass', 'kg', 1, .1, 5),
          p('r', 'радиус', 'radius', 'm', .1, .02, .3),
          ang('α', 'наклон', 'incline', 12, 3, 30),
          p('L', 'дължина на наклона', 'incline length', 'm', 2, .5, 5),
        ],
        [
          o('I_1', 'плътна сфера', 'solid sphere', 'kg·m²', (v) => .4 * v['m'] * sq(v['r'])),
          o('I_2', 'плътен цилиндър', 'solid cylinder', 'kg·m²', (v) => .5 * v['m'] * sq(v['r'])),
          o('I_3', 'тънък пръстен', 'thin hoop', 'kg·m²', (v) => v['m'] * sq(v['r'])),
          o('a_1', 'ускорение на сферата', 'sphere acceleration', 'm/s²', (v) => _g * sin(v['α']) / 1.4),
          o('a_2', 'ускорение на цилиндъра', 'cylinder acceleration', 'm/s²', (v) => _g * sin(v['α']) / 1.5),
          o('a_3', 'ускорение на пръстена', 'hoop acceleration', 'm/s²', (v) => _g * sin(v['α']) / 2),
        ],
        (v) => [
          st('Плътна сфера', 'Solid sphere', r'I_1 = \frac{2}{5} m r^2'),
          st('Плътен цилиндър', 'Solid cylinder', r'I_2 = \frac{1}{2} m r^2'),
          st('Тънък пръстен', 'Thin hoop', r'I_3 = m r^2'),
          law('Търкаляне без приплъзване', 'Rolling without slipping', r'a = \frac{g \sin α}{1 + \frac{I}{m r^2}}'),
          st('Ускорение на сферата', 'Sphere acceleration', r'a_1 = \frac{g \sin α}{1 + \frac{I_1}{m r^2}}'),
          st(
            'Ускорение на пръстена',
            'Hoop acceleration',
            r'a_3 = \frac{g \sin α}{1 + \frac{I_3}{m r^2}}',
            'Радиусът и масата се съкращават – важна е само формата.',
            'Radius and mass cancel – only the shape matters.',
          ),
        ],
        (s) {
          final a = s['α'], tEnd = sqrt(2 * s['L'] / s['a_3']), t = cyc(s.t, tEnd + 1.2), u = Offset(cos(a), sin(a)), n = Offset(sin(a), -cos(a));
          final len = min(340.0, 112 / sin(a));
          for (final (i, k, c, nm) in [
            (0, 'a_1', C.teal, tr('сфера', 'sphere')),
            (1, 'a_2', C.orange, tr('цилиндър', 'cylinder')),
            (2, 'a_3', C.violet, tr('пръстен', 'hoop')),
          ]) {
            final o0 = Offset(28, 48 + i * 62.0), d = min(s[k] * t * t / 2, s['L']) / s['L'] * len;
            s.line(o0, o0 + u * len, C.steel, 2);
            final b = o0 + u * d + n * 13, q = d / 13;
            i == 0 ? s.ball(b, 13, c) : s.circle(b, i == 2 ? 11 : 13, c, fill: i == 1, w: 4);
            s.line(b, b + Offset(cos(q), sin(q)) * 12, C.bg, 2);
            if (i == 2) s.line(b + Offset(cos(q), sin(q)) * 8, b + Offset(cos(q), sin(q)) * 13, C.text, 2);
            s.text('$nm: a = ${fq(s[k], 'm/s²', 3)}', Offset(12, 254 + i * 16.0), c: c, size: 10.5);
          }
        },
      ),
    ],
  ),
  Entry(
    'mech.angmomentum',
    Cat.mechanics,
    Level.university,
    const Tx('Момент на импулса', 'Angular momentum'),
    const Tx(
      'Без външен въртящ момент моментът на импулса се запазва. Когато фигуристката прибере ръце, инерционният момент намалява и тя се върти по-бързо.',
      'With no external torque, angular momentum is conserved. When a skater pulls in the arms, the moment of inertia drops and the spin speeds up.',
    ),
    formula: r'L = I ω',
    tags: 'ъглов момент фигуристка skater conservation',
    src: ['up1:11'],
    cond: const Tx('Нулев външен въртящ момент.', 'Zero external torque.'),
    demos: [
      SceneDemo(
        [
          p('I_0', 'инерционен момент на тялото', 'body moment of inertia', 'kg·m²', 1.2, .5, 3),
          p('m', 'маса на всяка тежест', 'mass of each weight', 'kg', 3, .5, 10),
          p('r_1', 'начално разстояние', 'initial distance', 'm', .8, .4, 1),
          p('r_2', 'крайно разстояние', 'final distance', 'm', .2, .05, .4),
          p('ω_1', 'начална ъглова скорост', 'initial angular speed', 'rad/s', 3, .5, 8),
        ],
        [
          o('I_1', 'начален инерционен момент', 'initial moment of inertia', 'kg·m²', (v) => v['I_0'] + 2 * v['m'] * sq(v['r_1'])),
          o('I_2', 'краен инерционен момент', 'final moment of inertia', 'kg·m²', (v) => v['I_0'] + 2 * v['m'] * sq(v['r_2'])),
          o('L', 'момент на импулса', 'angular momentum', 'kg·m²/s', (v) => v['I_1'] * v['ω_1']),
          o('ω_2', 'крайна ъглова скорост', 'final angular speed', 'rad/s', (v) => v['L'] / v['I_2']),
        ],
        (v) => [
          st('Начален инерционен момент', 'Initial moment of inertia', r'I_1 = I_0 + 2 m r_1^2'),
          st('Момент на импулса', 'Angular momentum', r'L = I_1 ω_1'),
          st('Краен инерционен момент', 'Final moment of inertia', r'I_2 = I_0 + 2 m r_2^2'),
          st(
            'Крайна ъглова скорост',
            'Final angular speed',
            r'ω_2 = \frac{L}{I_2}',
            'Кинетичната енергия расте: допълнителната енергия идва от работата на мускулите.',
            'Kinetic energy grows: the extra energy comes from muscular work.',
          ),
        ],
        (s) {
          final a = s.y[0], t = cyc(s.t, 12), f = _pull(t), r = lerp(s['r_1'], s['r_2'], f), i = s['I_0'] + 2 * s['m'] * r * r, w = s['L'] / i;
          const c = Offset(140, 150);
          s.circle(c, 120, C.grid);
          for (final q in [a, a + pi]) {
            final b = c + Offset(cos(q), sin(q) * .45) * r * 110;
            s.line(c, b, C.text, 5);
            s.ball(b, 7 + s['m'], C.orange);
          }
          s.ball(c, 17, C.teal);
          s.vec(c, 0, -90, C.violet, label: 'L');
          final p1 = s.plot(const Rect.fromLTWH(285, 50, 95, 80), 0, s['r_1'] * 1.1, 0, s['ω_2'] * 1.1, x: 'r, m', y: 'ω, rad/s');
          p1.fn((q) => s['L'] / (s['I_0'] + 2 * s['m'] * q * q), C.blue);
          p1.dot(r, w, C.yellow);
          s.text('I = ${fq(i, 'kg·m²', 3)}', const Offset(285, 165), c: C.orange);
          s.text('ω = ${fq(w, 'rad/s', 3)}', const Offset(285, 185), c: C.blue);
          s.text('L = ${fq(i * w, 'kg·m²/s', 3)}', const Offset(285, 205), c: C.violet);
        },
        ode: OdeModel(
          (v) => [0],
          (v) => (t, y) {
            final r = lerp(v['r_1'], v['r_2'], _pull(t % 12));
            return [v['L'] / (v['I_0'] + 2 * v['m'] * r * r)];
          },
          .01,
        ),
      ),
    ],
  ),
  Entry(
    'mech.equilibrium',
    Cat.mechanics,
    Level.school,
    const Tx('Равновесие на твърдо тяло', 'Equilibrium of a rigid body'),
    const Tx(
      'Тялото е в равновесие, когато сумата от силите и сумата от моментите спрямо всяка точка са нула.',
      'A body is in equilibrium when the sum of forces and the sum of torques about any point are both zero.',
    ),
    formula: r'∑\vec{F} = 0, ∑\vec{M} = 0',
    tags: 'статика греда beam statics support reaction',
    src: ['up1:12'],
    cond: const Tx('Хомогенна греда върху две опори; малки деформации.', 'Uniform beam on two supports; small deformations.'),
    uses: const Tx('Мостове, рафтове, конструкции.', 'Bridges, shelves, structures.'),
    demos: [
      SceneDemo(
        [
          p('L', 'дължина на гредата', 'beam length', 'm', 4, 1, 8),
          p('M_b', 'маса на гредата', 'beam mass', 'kg', 20, 0, 100),
          p('m', 'маса на товара', 'load mass', 'kg', 60, 1, 150),
          p('k', 'положение на товара x/L', 'load position x/L', '', .3, 0, 1),
        ],
        [
          o('x', 'разстояние на товара', 'load distance', 'm', (v) => v['k'] * v['L']),
          o('R_B', 'реакция в опора B', 'reaction at B', 'N', (v) => (v['M_b'] * _g * v['L'] / 2 + v['m'] * _g * v['x']) / v['L']),
          o('R_A', 'реакция в опора A', 'reaction at A', 'N', (v) => (v['M_b'] + v['m']) * _g - v['R_B']),
        ],
        (v) => [
          st('Положение на товара', 'Load position', r'x = k L'),
          st(
            'Моменти спрямо опора A',
            'Torques about support A',
            r'R_B = \frac{M_b g \frac{L}{2} + m g x}{L}',
            'Изборът на A за ос премахва неизвестната R_A от уравнението.',
            'Choosing A as the axis removes the unknown R_A from the equation.',
          ),
          st('Равновесие на силите', 'Balance of forces', r'R_A = (M_b + m) g - R_B'),
        ],
        (s) {
          const a = 60.0, b = 340.0, y = 150.0;
          final x = lerp(a, b, s['k']) + 0.0, sag = 5 * s['m'] / 150;
          s.poly([for (var i = 0; i <= 20; i++) Offset(lerp(a - 12, b + 12, i / 20), y + sag * sin(pi * i / 20))], C.orange, w: 9);
          for (final (px, l) in [(a, 'A'), (b, 'B')]) {
            s.poly([Offset(px, y + 5), Offset(px - 12, y + 26), Offset(px + 12, y + 26)], C.steel, close: true, fill: true);
            s.text(l, Offset(px, y + 40), align: 0, bold: true);
          }
          s.ground(y + 27, 30, 370);
          s.ball(Offset(x, y - 20 + sag), 15, C.teal, fmt(s['m'], 3));
          final k = 70 / max(s['R_A'], s['R_B']), wob = 1 + .03 * sin(s.t * 3);
          s.vec(const Offset(a, y), 0, -s['R_A'] * k * wob, C.red, label: 'R_A = ${fq(s['R_A'], 'N', 3)}');
          s.vec(const Offset(b, y), 0, -s['R_B'] * k * wob, C.red, label: 'R_B = ${fq(s['R_B'], 'N', 3)}');
          s.vec(Offset(x, y + 6), 0, s['m'] * _g * k, C.blue, label: 'mg');
          if (s['M_b'] > 0) s.vec(const Offset(200, y + 6), 0, s['M_b'] * _g * k, C.violet, label: 'M_b g');
        },
      ),
    ],
  ),
  Entry(
    'mech.lever',
    Cat.mechanics,
    Level.basic,
    const Tx('Лост', 'Lever'),
    const Tx(
      'Лостът е в равновесие, когато произведенията от силите и рамената им са равни.',
      'A lever balances when the products of the forces and their arms are equal.',
    ),
    formula: r'F_1 d_1 = F_2 d_2',
    tags: 'архимед прости механизми simple machine',
    src: ['up1:12', 'cp:9'],
    cond: const Tx('Лек твърд лост; силите са перпендикулярни на него.', 'Light rigid lever; forces perpendicular to it.'),
    demos: [
      SceneDemo(
        [
          p('F_1', 'тежест на товара', 'load weight', 'N', 300, 10, 1000),
          p('d_1', 'рамо на товара', 'load arm', 'm', .5, .1, 2),
          p('d_2', 'рамо на силата', 'effort arm', 'm', 1.5, .1, 2),
        ],
        [
          o('F_2', 'необходима сила', 'required effort', 'N', (v) => v['F_1'] * v['d_1'] / v['d_2']),
          o('n', 'печалба в сила', 'mechanical advantage', '', (v) => v['d_2'] / v['d_1']),
        ],
        (v) => [
          law('Условие за равновесие', 'Balance condition', r'F_1 d_1 = F_2 d_2'),
          st('Необходима сила', 'Required effort', r'F_2 = \frac{F_1 d_1}{d_2}'),
          st(
            'Печалба в сила',
            'Mechanical advantage',
            r'n = \frac{d_2}{d_1}',
            'Колкото печелим в сила, толкова губим в път.',
            'What is gained in force is lost in distance.',
          ),
        ],
        (s) {
          const c = Offset(200, 170);
          final a = .12 * sin(s.t * 1.2), l1 = s['d_1'] * 85, l2 = s['d_2'] * 85, u = Offset(cos(a), sin(a));
          s.poly([c.translate(0, 5), c.translate(-16, 40), c.translate(16, 40)], C.steel, close: true, fill: true);
          s.ground(210);
          final p1 = c - u * l1, p2 = c + u * l2;
          s.line(c - u * (l1 + 14), c + u * (l2 + 14), C.orange, 6);
          s.block(Rect.fromCenter(center: p1.translate(0, -20), width: 34, height: 32), C.teal);
          s.vec(p1, 0, 22 + s['F_1'] * .05, C.blue, label: 'F₁');
          s.vec(p2, 0, 22 + min(s['F_2'], 1500) * .05, C.red, label: 'F₂');
          s.dim(Offset(c.dx - l1, 235), Offset(c.dx, 235), 'd₁');
          s.dim(Offset(c.dx, 235), Offset(c.dx + l2, 235), 'd₂');
          s.text('F₁d₁ = ${fq(s['F_1'] * s['d_1'], 'N·m', 3)}', const Offset(14, 30), c: C.blue);
          s.text('F₂d₂ = ${fq(s['F_2'] * s['d_2'], 'N·m', 3)}', const Offset(386, 30), c: C.red, align: 1);
          s.text(s.val('F_2'), const Offset(200, 60), align: 0, c: C.red, bold: true, size: 14);
        },
      ),
    ],
  ),
  Entry(
    'mech.pulley',
    Cat.mechanics,
    Level.basic,
    const Tx('Макари и полиспаст', 'Pulleys and block and tackle'),
    const Tx(
      'Неподвижната макара сменя само посоката на силата. Всяко допълнително носещо въже намалява необходимата сила, но увеличава изтегленото въже.',
      'A fixed pulley only changes the direction of the force. Each extra supporting rope reduces the effort but increases the rope pulled.',
    ),
    formula: r'F = \frac{m g}{n}',
    tags: 'полиспаст simple machine',
    src: ['cp:9'],
    cond: const Tx('Леки макари и въже, без триене.', 'Light pulleys and rope, no friction.'),
    demos: [
      SceneDemo(
        [
          p('m', 'маса на товара', 'load mass', 'kg', 40, 1, 100),
          p('n', 'брой носещи въжета', 'supporting ropes', '', 2, 1, 4, integer: true),
          p('h', 'височина на повдигане', 'lift height', 'm', 1, .2, 2),
        ],
        [
          o('G_t', 'тежест', 'weight', 'N', (v) => v['m'] * _g),
          o('F', 'необходима сила', 'effort', 'N', (v) => v['G_t'] / v['n']),
          o('s', 'изтеглено въже', 'rope pulled', 'm', (v) => v['n'] * v['h']),
          o('A', 'работа', 'work', 'J', (v) => v['F'] * v['s']),
        ],
        (v) => [
          st('Тежест', 'Weight', r'G_t = m g'),
          st(
            'Необходима сила',
            'Effort',
            r'F = \frac{G_t}{n}',
            'Тежестта се разпределя поравно между носещите въжета.',
            'The weight is shared equally by the supporting ropes.',
          ),
          st('Изтеглено въже', 'Rope pulled', r's = n h'),
          st('Работа', 'Work', r'A = F s', 'Равна е на mgh – печалба в работа няма.', 'It equals mgh – there is no gain in work.'),
        ],
        (s) {
          final n = s['n'].round(), f = smooth(0, 3, cyc(s.t, 4.5)), y = 215 - f * s['h'] * 40;
          s.line(const Offset(70, 30), const Offset(330, 30), C.steel, 5);
          final cx = 170.0, step = 22.0, x0 = cx - (n - 1) * step / 2;
          for (var i = 0; i < n; i++) {
            s.line(Offset(x0 + i * step, 52), Offset(x0 + i * step, y - 40), C.yellow, 2);
          }
          for (var i = 0; i < (n + 1) ~/ 2; i++) {
            s.circle(Offset(x0 + (n.isOdd ? 0 : step) + (2 * i + .5) * step - (n.isOdd ? 0 : step * 2) + (n.isOdd ? 0 : step), 52), 11, C.dim, w: 3);
          }
          for (var i = 0; i < n ~/ 2; i++) {
            s.circle(Offset(x0 + (n.isOdd ? 1.5 : .5) * step + 2 * i * step, y - 40), 11, C.dim, w: 3);
          }
          s.block(Rect.fromLTWH(cx - 30, y - 28, 60, 36), C.orange, fq(s['m'], 'kg', 3));
          final hx = x0 + n * step + 0.0, hy = 100 + f * s['s'] * 18;
          s.line(Offset(hx, 52), Offset(hx, hy), C.yellow, 2);
          s.vec(Offset(hx, hy), 0, 24 + s['F'] * .05, C.red, label: 'F');
          s.vec(Offset(cx, y + 8), 0, 24 + s['G_t'] * .03, C.blue, label: 'mg');
          s.text(s.val('F'), const Offset(300, 120), c: C.red, bold: true);
          s.text('s = ${fq(f * s['s'], 'm', 3)}', const Offset(300, 142), c: C.yellow);
          s.text('h = ${fq(f * s['h'], 'm', 3)}', const Offset(300, 162), c: C.orange);
        },
      ),
    ],
  ),
  Entry(
    'mech.incline',
    Cat.mechanics,
    Level.school,
    const Tx('Наклонена равнина', 'Inclined plane'),
    const Tx(
      'Тежестта се разлага на компонента по наклона и компонента, перпендикулярна на него.',
      'The weight splits into a component along the incline and one perpendicular to it.',
    ),
    formula: r'a = g(\sin α - μ \cos α)',
    tags: 'наклон simple machine friction',
    src: ['up1:5', 'up1:6'],
    cond: const Tx(
      'Плъзгащо се тяло без търкаляне; едно и също μ при покой и плъзгане.',
      'Sliding body without rolling; the same μ at rest and in motion.',
    ),
    demos: [
      SceneDemo(
        [
          p('m', 'маса', 'mass', 'kg', 2, .5, 10),
          ang('α', 'ъгъл на наклона', 'incline angle', 30, 5, 60),
          p('μ', 'коефициент на триене', 'friction coefficient', '', .2, 0, 1),
        ],
        [
          o('F_1', 'компонента по наклона', 'component along the incline', 'N', (v) => v['m'] * _g * sin(v['α'])),
          o('N', 'нормална реакция', 'normal force', 'N', (v) => v['m'] * _g * cos(v['α'])),
          o('F_f', 'триене', 'friction', 'N', (v) => min(v['F_1'], v['μ'] * v['N'])),
          o('a', 'ускорение', 'acceleration', 'm/s²', (v) => (v['F_1'] - v['F_f']) / v['m']),
        ],
        (v) => [
          st('Компонента по наклона', 'Component along the incline', r'F_1 = m g \sin α'),
          st('Нормална реакция', 'Normal force', r'N = m g \cos α'),
          if (tan(v['α']) > v['μ'])
            st('Триене', 'Friction', r'F_f = μ N')
          else
            law('Триене при покой', 'Static friction', r'F_f = F_1', 'tg α ≤ μ: тялото не се плъзга.', 'tan α ≤ μ: the body does not slide.'),
          st('Ускорение', 'Acceleration', r'a = \frac{F_1 - F_f}{m}'),
        ],
        (s) {
          final a = s['α'],
              base = min(330.0, 200 / tan(a)),
              top = Offset(40, 250 - base * tan(a)),
              foot = Offset(40 + base, 250.0),
              L = (foot - top).distance,
              u = Offset(cos(a), sin(a)),
              n = Offset(sin(a), -cos(a));
          s.poly([top, foot, const Offset(40, 250)], C.steel.withValues(alpha: .35), fill: true, close: true);
          s.poly([top, foot, const Offset(40, 250)], C.steel, close: true, w: 2);
          final T = s['a'] > 0 ? sqrt(2 * (L - 60) / (s['a'] * 22)) : 4.0, t = min(cyc(s.t, T + .7), T), d = 26 + s['a'] * 22 * t * t / 2;
          final b = top + u * d + n * 15;
          s.canvas.save();
          s.canvas.translate(b.dx, b.dy);
          s.canvas.rotate(a);
          s.block(const Rect.fromLTWH(-20, -15, 40, 30), C.orange);
          s.canvas.restore();
          final k = 60 / (s['m'] * _g);
          s.arrow(b, b + Offset(0, 60), C.blue, label: 'mg');
          s.arrow(b, b + u * s['F_1'] * k, C.yellow, label: 'F₁');
          s.arrow(b, b + n * s['N'] * k, C.green, label: 'N');
          if (s['F_f'] > 0) s.arrow(b - n * 13, b - n * 13 - u * s['F_f'] * k, C.violet, label: 'F_f');
          s.angle(foot, 40, pi - a, pi, 'α');
          s.text(s.val('a'), const Offset(386, 24), align: 1, c: C.red, bold: true, size: 13);
          if (s['a'] == 0) s.text(tr('покой', 'at rest'), const Offset(386, 42), align: 1, c: C.dim);
        },
      ),
    ],
  ),
  Entry(
    'mech.pendulum',
    Cat.mechanics,
    Level.school,
    const Tx('Математическо махало', 'Simple pendulum'),
    const Tx(
      'При малки отклонения периодът зависи само от дължината и земното ускорение. При големи амплитуди той расте – тук движението се решава числено по точното уравнение.',
      'For small swings the period depends only on length and gravity. For large amplitudes it grows – here the motion is solved numerically from the exact equation.',
    ),
    formula: r'T = 2π\sqrt{\frac{l}{g}}',
    tags: 'махало трептене oscillation period',
    src: ['up1:15'],
    cond: const Tx('Лека неразтеглива нишка, без съпротивление.', 'Light inextensible string, no drag.'),
    limits: const Tx(
      'Формулата за T₀ е точна само за малки ъгли; T е точният период за всяка амплитуда.',
      'The formula for T₀ is exact only for small angles; T is the exact period for any amplitude.',
    ),
    demos: [
      SceneDemo(
        [
          p('l', 'дължина', 'length', 'm', 1, .2, 3),
          p('g', 'земно ускорение', 'gravity', 'm/s²', _g, 1.6, 25),
          ang('θ', 'начален ъгъл', 'initial angle', 25, 2, 90),
        ],
        [
          o('T_0', 'период при малки ъгли', 'small-angle period', 's', (v) => 2 * pi * sqrt(v['l'] / v['g'])),
          o('M', 'средно на 1 и cos(θ/2)', 'mean of 1 and cos(θ/2)', '', (v) => _agm(1, cos(v['θ'] / 2))),
          o('T', 'действителен период', 'actual period', 's', (v) => v['T_0'] / v['M']),
          o('v_max', 'максимална скорост', 'maximum speed', 'm/s', (v) => sqrt(2 * v['g'] * v['l'] * (1 - cos(v['θ'])))),
        ],
        (v) => [
          law('Уравнение на движението', 'Equation of motion', r"θ'' = -\frac{g}{l} \sin θ"),
          st('Период при малки ъгли', 'Small-angle period', r'T_0 = 2π \sqrt{\frac{l}{g}}', 'Масата не влияе.', 'The mass has no effect.'),
          st(
            'Поправка за амплитудата',
            'Amplitude correction',
            r'T = \frac{T_0}{M}',
            'M е аритметично-геометричното средно на 1 и cos(θ/2) (Гаус). При малки ъгли T ≈ T₀(1 + θ²/16).',
            'M is the arithmetic–geometric mean of 1 and cos(θ/2) (Gauss). For small angles T ≈ T₀(1 + θ²/16).',
          ),
          st('Скорост в най-ниската точка', 'Speed at the lowest point', r'v_{max} = \sqrt{2 g l (1 - \cos θ)}'),
        ],
        (s) {
          const c = Offset(140, 40);
          final L = 60 + s['l'] * 35, a = s.y[0], b = c + Offset(sin(a), cos(a)) * L;
          s.line(c.translate(-30, 0), c.translate(30, 0), C.steel, 4);
          s.line(c, c.translate(0, L + 20), C.dim, 1, true);
          s.poly([for (var i = -20; i <= 20; i++) c + Offset(sin(s['θ'] * i / 20), cos(s['θ'] * i / 20)) * L], C.grid);
          s.line(c, b, C.text, 1.5);
          s.ball(b, 13, C.orange);
          final v = s.y[1] * s['l'];
          s.vec(b, cos(a) * v * 14, -sin(a) * v * 14, C.blue, label: 'v');
          s.angle(c, 44, -pi / 2, -pi / 2 + a, 'θ');
          final pl = s.plot(const Rect.fromLTWH(272, 208, 110, 65), 0, s['T'] * 2, -s['θ'] * 57.3, s['θ'] * 57.3, x: 't, s', y: 'θ, °');
          pl.fn((x) => deg(s['θ']) * cos(2 * pi * x / s['T']), C.teal);
          pl.dot(s.t % (2 * s['T']), deg(a), C.yellow);
          s.text(s.val('T'), const Offset(388, 20), align: 1, c: C.yellow, bold: true, size: 13);
          s.text(s.val('T_0'), const Offset(12, 20), c: C.dim);
        },
        ode: OdeModel(
          (v) => [v['θ'], 0],
          (v) =>
              (t, y) => [y[1], -v['g'] / v['l'] * sin(y[0])],
          .002,
        ),
      ),
    ],
  ),
  Entry(
    'mech.gyroscope',
    Cat.mechanics,
    Level.university,
    const Tx('Жироскоп и прецесия', 'Gyroscope and precession'),
    const Tx(
      'Моментът на тежестта не събаря бързо въртящия се жироскоп, а бавно завърта оста му – прецесия.',
      'Gravity’s torque does not topple a fast spinning gyroscope but slowly turns its axis – precession.',
    ),
    formula: r'Ω = \frac{m g d}{I ω}',
    tags: 'прецесия precession',
    src: ['up1:11'],
    cond: const Tx('Бързо въртене: Ω ≪ ω; нутацията е пренебрегната.', 'Fast spin: Ω ≪ ω; nutation is neglected.'),
    uses: const Tx('Навигация, стабилизация на спътници и кораби.', 'Navigation, stabilisation of satellites and ships.'),
    demos: [
      SceneDemo(
        [
          p('m', 'маса на диска', 'disc mass', 'kg', .5, .1, 2),
          p('r', 'радиус на диска', 'disc radius', 'm', .06, .03, .12),
          p('d', 'разстояние до опората', 'distance to pivot', 'm', .08, .02, .15),
          p('ω', 'ъглова скорост', 'spin rate', 'rad/s', 200, 80, 600),
        ],
        [
          o('I', 'инерционен момент', 'moment of inertia', 'kg·m²', (v) => v['m'] * sq(v['r']) / 2),
          o('L', 'момент на импулса', 'angular momentum', 'kg·m²/s', (v) => v['I'] * v['ω']),
          o('M', 'момент на тежестта', 'gravity torque', 'N·m', (v) => v['m'] * _g * v['d']),
          o('Ω', 'скорост на прецесия', 'precession rate', 'rad/s', (v) => v['M'] / v['L']),
        ],
        (v) => [
          st('Инерционен момент на диска', 'Disc moment of inertia', r'I = \frac{m r^2}{2}'),
          st('Момент на импулса', 'Angular momentum', r'L = I ω'),
          st('Момент на тежестта', 'Torque of gravity', r'M = m g d'),
          st(
            'Скорост на прецесия',
            'Precession rate',
            r'Ω = \frac{M}{L}',
            'dL/dt = M: векторът L се завърта към посоката на момента.',
            'dL/dt = M: the vector L turns toward the torque.',
          ),
        ],
        (s) {
          final f = s['Ω'] * s.t, ax = [cos(f), sin(f), 0.0], k = .8 + s['d'] * 8, R = .35 + s['r'] * 7;
          const o0 = Offset(200, 150);
          s.line3([0, 0, 0], [0, 0, -1.6], C.steel, w: 4, o: o0);
          s.circle(s.p3(0, 0, -1.6, o: o0).$1, 5, C.steel, fill: true);
          final cc = [ax[0] * k, ax[1] * k, 0.0];
          s.line3([0, 0, 0], [ax[0] * (k + .5), ax[1] * (k + .5), 0], C.dim, w: 3, o: o0);
          final e1 = [-sin(f), cos(f), 0.0], e2 = [0.0, 0.0, 1.0];
          List<double> q(double a, double r) => [for (var i = 0; i < 3; i++) cc[i] + r * (cos(a) * e1[i] + sin(a) * e2[i])];
          s.poly(
            [
              for (var i = 0; i < 40; i++)
                () {
                  final z = q(i * pi / 20, R);
                  return s.p3(z[0], z[1], z[2], o: o0).$1;
                }(),
            ],
            C.orange.withValues(alpha: .35),
            fill: true,
            close: true,
          );
          s.poly(
            [
              for (var i = 0; i < 40; i++)
                () {
                  final z = q(i * pi / 20, R);
                  return s.p3(z[0], z[1], z[2], o: o0).$1;
                }(),
            ],
            C.orange,
            close: true,
            w: 3,
          );
          for (var i = 0; i < 3; i++) {
            s.line3(cc, q(s.t * 6 + i * 2 * pi / 3, R), C.orange, w: 2, o: o0);
          }
          s.arrow3(cc, [cc[0] + ax[0] * 1.2, cc[1] + ax[1] * 1.2, 0], C.blue, label: 'L', o: o0);
          s.arrow3(cc, [cc[0], cc[1], -1], C.green, label: 'mg', o: o0);
          s.arrow3([0, 0, 0], [e1[0] * .9, e1[1] * .9, 0], C.red, label: 'M', o: o0);
          s.poly(
            [for (var i = 0; i <= 60; i++) s.p3((k + .5) * cos(i * pi / 30), (k + .5) * sin(i * pi / 30), 0, o: o0).$1],
            C.violet.withValues(alpha: .5),
            w: 1,
          );
          s.text(s.val('Ω'), const Offset(12, 22), c: C.violet, bold: true);
          s.text(
            tr('въртенето на диска е показано забавено', 'disc spin is shown slowed down'),
            const Offset(200, 288),
            c: C.dim,
            align: 0,
            size: 10,
          );
        },
        is3d: true,
      ),
    ],
  ),
  Entry(
    'mech.young',
    Cat.mechanics,
    Level.university,
    const Tx('Еластичност и деформация на материалите', 'Elasticity and deformation of materials'),
    const Tx(
      'В еластичната област напрежението е пропорционално на относителната деформация. Коефициентът е модулът на Юнг.',
      'In the elastic range stress is proportional to strain. The coefficient is Young’s modulus.',
    ),
    formula: r'σ_n = E ε',
    tags: 'юнг напрежение деформация stress strain young modulus',
    src: ['up1:12', 'callister'],
    cond: const Tx('Малки деформации под границата на еластичност; едноосов опън.', 'Small strains below the elastic limit; uniaxial tension.'),
    limits: const Tx('Пластичната деформация и разрушаването не се моделират.', 'Plastic deformation and fracture are not modelled.'),
    demos: [
      SceneDemo(
        [
          p('F', 'сила на опън', 'tensile force', 'N', 5000, 100, 20000),
          p('d', 'диаметър на пръта', 'rod diameter', 'mm', 8, 4, 20, scale: 1e-3),
          p('l', 'дължина', 'length', 'm', 2, .2, 5),
          p('E', 'модул на Юнг', 'Young’s modulus', 'GPa', 200, 1, 400, scale: 1e9, log: true),
        ],
        [
          o('S', 'напречно сечение', 'cross-section', 'm²', (v) => pi * sq(v['d']) / 4),
          o('σ_n', 'механично напрежение', 'stress', 'Pa', (v) => v['F'] / v['S']),
          o('ε', 'относителна деформация', 'strain', '', (v) => v['σ_n'] / v['E']),
          o('Δl', 'удължение', 'elongation', 'm', (v) => v['ε'] * v['l']),
        ],
        (v) => [
          st('Напречно сечение', 'Cross-section', r'S = \frac{π d^2}{4}'),
          st('Механично напрежение', 'Stress', r'σ_n = \frac{F}{S}'),
          st('Относителна деформация', 'Strain', r'ε = \frac{σ_n}{E}'),
          st(
            'Удължение',
            'Elongation',
            r'Δl = ε l',
            'Ориентировъчно: стомана ≈ 200 GPa, алуминий ≈ 70 GPa, мед ≈ 120 GPa.',
            'Typical values: steel ≈ 200 GPa, aluminium ≈ 70 GPa, copper ≈ 120 GPa.',
          ),
        ],
        (s) {
          final f = smooth(0, 2.5, cyc(s.t, 5)), mag = min(60.0, s['ε'] * 6000) * f, w = 8 + s['d'] * 900;
          s.wall(40, 60, 140);
          s.block(Rect.fromLTRB(40, 100 - w / 2, 260 + mag, 100 + w / 2), C.steel);
          for (var i = 0; i < 9; i++) {
            final x = 60 + i * 24 * (1 + mag / 220);
            for (var j = -1; j <= 1; j++) {
              s.circle(Offset(x, 100 + j * w * .3), 2.4, C.teal, fill: true);
            }
          }
          s.line(Offset(260, 70), Offset(260, 130), C.dim, 1, true);
          s.vec(Offset(260 + mag, 100), 20 + 50 * f * clamp01(s['F'] / 20000), 0, C.red, label: 'F');
          s.dim(const Offset(260, 142), Offset(260 + max(mag, 2), 142), 'Δl');
          final pl = s.plot(const Rect.fromLTWH(60, 180, 180, 80), 0, max(s['ε'] * 1.4, 1e-5) * 1e3, 0, s['σ_n'] * 1.4 / 1e6, x: 'ε, ‰', y: 'σ, MPa');
          pl.fn((e) => e * 1e-3 * s['E'] / 1e6, C.teal);
          pl.dot(s['ε'] * f * 1e3, s['σ_n'] * f / 1e6, C.yellow);
          s.text(s.val('σ_n'), const Offset(262, 200), c: C.red);
          s.text('ε = ${fmt(s['ε'], 3)}', const Offset(262, 220), c: C.yellow);
          s.text(s.val('Δl'), const Offset(262, 240), c: C.teal, bold: true);
          s.caption(tr('удължението е показано увеличено', 'elongation is exaggerated'));
        },
      ),
    ],
  ),
];

double _pull(double t) => smooth(2.5, 4.5, t) - smooth(8.5, 10.5, t);

void _collisionScene(Pen s, double u1, double u2) {
  s.ground(130);
  final t = cyc(s.t, 5), q = _collide(t, s['v_1'], s['v_2'], u1, u2);
  final w1 = 22 + 12 * pow(s['m_1'], 1 / 3).toDouble(), w2 = 22 + 12 * pow(s['m_2'], 1 / 3).toDouble();
  const k = 26.0;
  final x1 = 200 - w1 / 2 + q.x1 * k, x2 = 200 + w2 / 2 + q.x2 * k;
  s.block(Rect.fromLTWH(x1 - w1 / 2, 130 - w1 * .8, w1, w1 * .8), C.teal, fmt(s['m_1'], 3));
  s.block(Rect.fromLTWH(x2 - w2 / 2, 130 - w2 * .8, w2, w2 * .8), C.orange, fmt(s['m_2'], 3));
  final v1 = q.after ? u1 : s['v_1'], v2 = q.after ? u2 : s['v_2'];
  s.vec(Offset(x1, 60), v1 * 14, 0, C.teal, label: 'v₁ = ${fmt(v1, 3)}');
  s.vec(Offset(x2, 40), v2 * 14, 0, C.orange, label: 'v₂ = ${fmt(v2, 3)}');
  if ((t - 2).abs() < .25) s.glow(const Offset(200, 112), 40 * (1 - (t - 2).abs() / .25), C.yellow, .9);
  final m1 = s['m_1'],
      m2 = s['m_2'],
      p1 = m1 * v1,
      p2 = m2 * v2,
      e = m1 * v1 * v1 / 2 + m2 * v2 * v2 / 2,
      e0 = m1 * sq(s['v_1']) / 2 + m2 * sq(s['v_2']) / 2;
  final pm = m1 * s['v_1'].abs() + m2 * s['v_2'].abs() + 1e-9, pk = 150 / pm / 1.6;
  s.text('p', const Offset(30, 178), c: C.dim);
  s.line(const Offset(200, 160), const Offset(200, 222), C.dim, 1);
  s.rect(Rect.fromLTRB(min(200, 200 + p1 * pk), 164, max(200, 200 + p1 * pk), 176), C.teal, fill: true);
  s.rect(Rect.fromLTRB(min(200, 200 + p2 * pk), 180, max(200, 200 + p2 * pk), 192), C.orange, fill: true);
  final pt = p1 + p2;
  s.rect(Rect.fromLTRB(min(200, 200 + pt * pk), 200, max(200, 200 + pt * pk), 214), C.yellow, fill: true);
  s.text('Σp = ${fq(pt, 'kg·m/s', 3)}', const Offset(14, 207), c: C.yellow);
  s.rect(const Rect.fromLTWH(100, 240, 240, 12), C.grid, fill: true, round: 3);
  s.rect(Rect.fromLTWH(100, 240, 240 * clamp01(e / e0), 12), C.red, fill: true, round: 3);
  s.text('Eₖ = ${fq(e, 'J', 3)}', const Offset(14, 246), c: C.red);
  s.caption(q.after ? tr('след удара', 'after the collision') : tr('преди удара', 'before the collision'));
}

/// Аритметично-геометрично средно; дава точния период на махалото.
double _agm(double a, double b) {
  for (var i = 0; i < 6; i++) {
    (a, b) = ((a + b) / 2, sqrt(a * b));
  }
  return a;
}
