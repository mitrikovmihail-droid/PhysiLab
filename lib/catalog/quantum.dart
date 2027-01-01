import 'dart:math' as math;

import 'dsl.dart';

const _schem = Tx('Условна графика', 'Schematic graphic');
const _prob = Tx('Разпределение на вероятностите', 'Probability distribution');

/// Етикет, който казва какво точно показва сцената: модел, вероятност или условна графика.
void kind(Pen s, Tx t, [Offset at = const Offset(388, 274)]) => s.text(t.s, at, align: 1, size: 9.5, c: C.dim);

double _rad(int n, int l, double r) {
  // Радиална функция на водорода R_nl(r), r в a₀, нормирана: ∫R²r²dr = 1.
  final rho = 2 * r / n;
  double lag(int k, double a, double x) {
    var p0 = 1.0, p1 = 1 + a - x;
    if (k == 0) return p0;
    for (var i = 1; i < k; i++) {
      final p2 = ((2 * i + 1 + a - x) * p1 - (i + a) * p0) / (i + 1);
      p0 = p1;
      p1 = p2;
    }
    return p1;
  }

  double f(int k) => k <= 1 ? 1 : k * f(k - 1);
  final N = sqrt(pow(2 / n, 3) * f(n - l - 1) / (2 * n * f(n + l)));
  return N * exp(-rho / 2) * pow(rho, l) * lag(n - l - 1, 2.0 * l + 1, rho);
}

/// Ъглова част |Y_l0|² (m = 0).
double _ang(int l, double ct) => switch (l) {
  0 => 1 / (4 * pi),
  1 => 3 / (4 * pi) * ct * ct,
  2 => 5 / (16 * pi) * sq(3 * ct * ct - 1),
  _ => 7 / (16 * pi) * sq(5 * ct * ct * ct - 3 * ct),
};

double _barrierT(double E, double u, double m, double a) {
  if ((E - u).abs() < 1e-6 * u) return 1 / (1 + m * u * a * a / (2 * K.hbar * K.hbar));
  if (E < u) {
    final k = sqrt(2 * m * (u - E)) / K.hbar, x = k * a, sh = x > 300 ? double.infinity : (exp(x) - exp(-x)) / 2;
    return 1 / (1 + sq(u * sh) / (4 * E * (u - E)));
  }
  final k = sqrt(2 * m * (E - u)) / K.hbar;
  return 1 / (1 + sq(u * sin(k * a)) / (4 * E * (E - u)));
}

const elementSymbols = 'H He Li Be B C N O F Ne Na Mg Al Si P S Cl Ar K Ca Sc Ti V Cr Mn Fe Co Ni Cu Zn Ga Ge As Se Br Kr';

/// Електронна конфигурация до Z = 36 с изключенията Cr и Cu.
List<(String, int, int)> config(int z) {
  final out = <(String, int, int)>[];
  var left = z;
  for (final (n, cap) in const [('1s', 2), ('2s', 2), ('2p', 6), ('3s', 2), ('3p', 6), ('4s', 2), ('3d', 10), ('4p', 6)]) {
    if (left <= 0) break;
    var k = math.min(left, cap);
    if (n == '4s' && (z == 24 || z == 29)) k = 1;
    out.add((n, k, cap));
    left -= k;
  }
  return out;
}

final quantum = <Entry>[
  Entry(
    'qu.atoms',
    Cat.quantum,
    Level.basic,
    const Tx('Модели на атома', 'Models of the atom'),
    const Tx(
      'Представата за атома се развива: Томсън – положителна сфера с електрони; Ръдърфорд – малко ядро; Бор – определени орбити; квантов модел – облак от вероятност.',
      'The picture of the atom evolved: Thomson – positive sphere with electrons; Rutherford – tiny nucleus; Bohr – fixed orbits; quantum model – a cloud of probability.',
    ),
    formula: r'r_n = \frac{n^2}{Z} a_0',
    tags: 'томсън ръдърфорд бор thomson rutherford bohr orbital',
    src: ['up3:6', 'up3:8'],
    cond: const Tx(
      'Първите три модела са исторически и не описват атома правилно. Валиден е квантовият модел.',
      'The first three models are historical and do not describe the atom correctly. The quantum model is the valid one.',
    ),
    limits: const Tx(
      'Размерите не са в мащаб: ядрото е около 100 000 пъти по-малко от атома.',
      'Sizes are not to scale: the nucleus is about 100,000 times smaller than the atom.',
    ),
    demos: [
      SceneDemo(
        [
          p('k', 'модел: 1 Томсън, 2 Ръдърфорд, 3 Бор, 4 квантов', 'model: 1 Thomson, 2 Rutherford, 3 Bohr, 4 quantum', '', 4, 1, 4, integer: true),
          p('n', 'главно квантово число', 'principal quantum number', '', 1, 1, 3, integer: true),
        ],
        [
          o('r', 'характерен радиус на водорода', 'characteristic hydrogen radius', 'm', (v) => K.a0 * sq(v['n'])),
          o('d', 'радиус на ядрото (протон)', 'nuclear radius (proton)', 'm', (v) => .841e-15),
          o('q', 'отношение атом/ядро', 'atom-to-nucleus ratio', '', (v) => v['r'] / v['d']),
        ],
        (v) => [
          law(
            const ['Модел на Томсън (1904)', 'Модел на Ръдърфорд (1911)', 'Модел на Бор (1913)', 'Квантов модел (1926)'][v['k'].round() - 1],
            const ['Thomson model (1904)', 'Rutherford model (1911)', 'Bohr model (1913)', 'Quantum model (1926)'][v['k'].round() - 1],
            null,
            const [
              'Опровергано от опита на Ръдърфорд с алфа-частици.',
              'Не обяснява защо електронът не пада върху ядрото.',
              'Обяснява спектъра на водорода, но не и по-сложните атоми.',
              'Електронът няма траектория; |ψ|² дава вероятността да го открием.',
            ][v['k'].round() - 1],
            const [
              'Disproved by Rutherford’s alpha-particle experiment.',
              'Cannot explain why the electron does not fall into the nucleus.',
              'Explains the hydrogen spectrum but not more complex atoms.',
              'The electron has no trajectory; |ψ|² gives the probability of finding it.',
            ][v['k'].round() - 1],
          ),
          st('Характерен радиус', 'Characteristic radius', r'r = n^2 a_0'),
          st('Колко пъти атомът е по-голям от ядрото', 'How many times larger the atom is than the nucleus', r'q = \frac{r}{d}'),
        ],
        (s) {
          const o0 = Offset(200, 140);
          final k = s['k'].round(), n = s['n'].round();
          s.text(
            [tr('Томсън', 'Thomson'), tr('Ръдърфорд', 'Rutherford'), tr('Бор', 'Bohr'), tr('Квантов модел', 'Quantum model')][k - 1],
            const Offset(200, 18),
            align: 0,
            c: C.yellow,
            bold: true,
            size: 15,
          );
          switch (k) {
            case 1:
              s.circle(o0, 95, C.red.withValues(alpha: .25), fill: true);
              s.circle(o0, 95, C.red);
              for (var i = 0; i < 7; i++) {
                final a = i * 2.4, r = 20 + i * 10.0;
                s.ball(o0 + Offset(cos(a) * r + 2 * sin(s.t * 3 + i), sin(a) * r + 2 * cos(s.t * 3.4 + i)), 7, C.blue, '−');
              }
            case 2:
              s.ball(o0, 7, C.red, '+');
              for (var i = 0; i < 3; i++) {
                final a = i * pi / 3, th = s.t * (2 + .3 * i) + i;
                Offset q(double u) => o0 + Offset(100 * cos(u) * cos(a) - 34 * sin(u) * sin(a), 100 * cos(u) * sin(a) + 34 * sin(u) * cos(a));
                s.poly([for (var j = 0; j <= 60; j++) q(j * pi / 30)], C.grid, w: 1.2);
                s.ball(q(th), 6, C.blue, '−');
              }
            case 3:
              s.ball(o0, 7, C.red, '+');
              for (var i = 1; i <= 3; i++) {
                s.circle(o0, 13.0 * i * i, i == n ? C.teal : C.grid, w: i == n ? 2 : 1);
                s.text('n=$i', o0 + Offset(13.0 * i * i + 3, -8), size: 9, c: C.dim, aux: true);
              }
              final a = s.t * 4 / n / n / n;
              s.ball(o0 + Offset(cos(a), -sin(a)) * (13.0 * n * n), 6, C.blue, '−');
            default:
              final sc = 100 / (n * n * 2.0 + 2.5), pts = memo('atomcloud', [n.toDouble()], () => sampleOrbital(n, 0, 900));
              final m = (900 * s.q.particles).round();
              for (var i = 0; i < m; i++) {
                final (x, y) = pts[i];
                final f = (s.t * .35 + rnd(i)) % 1;
                s.circle(o0 + Offset(x, y) * sc, 1.5, C.blue.withValues(alpha: .9 * sin(pi * f)), fill: true);
              }
              s.ball(o0, 4, C.red);
          }
          kind(s, k == 4 ? _prob : _schem);
        },
      ),
    ],
  ),
  Entry(
    'qu.rutherford',
    Cat.quantum,
    Level.university,
    const Tx('Разсейване на Ръдърфорд', 'Rutherford scattering'),
    const Tx(
      'Повечето алфа-частици преминават почти без отклонение, а малко се отблъскват назад. Това доказва съществуването на малко положително ядро.',
      'Most alpha particles pass almost undeflected while a few bounce back. This proves the existence of a tiny positive nucleus.',
    ),
    formula: r'b = \frac{Z_1 Z_2 k_e e^2}{2 E} \cot(θ/2)',
    tags: 'алфа злато gold foil ядро',
    src: ['krane:11', 'up3:8'],
    cond: const Tx(
      'Кулоново взаимодействие с неподвижно точково ядро, нерелативистично.',
      'Coulomb interaction with a fixed point nucleus, non-relativistic.',
    ),
    demos: [
      SceneDemo(
        [
          p('E', 'енергия на алфа-частицата', 'alpha energy', 'MeV', 5, 1, 10, scale: 1e6 * K.e),
          p('Z', 'атомен номер на мишената', 'target atomic number', '', 79, 13, 92, integer: true),
          p('b', 'прицелно разстояние', 'impact parameter', 'fm', 30, 1, 150, scale: 1e-15),
        ],
        [
          o('d', 'най-малко разстояние при челен удар', 'head-on closest approach', 'm', (v) => 2 * v['Z'] * K.ke * K.e * K.e / v['E']),
          o('θ', 'ъгъл на разсейване', 'scattering angle', '°', (v) => 2 * atan(v['d'] / (2 * v['b']))),
        ],
        (v) => [
          st('Най-малко разстояние (челен удар)', 'Closest approach (head-on)', r'd = \frac{2 Z k_e e^2}{E}'),
          st(
            'Ъгъл на разсейване',
            'Scattering angle',
            r'θ = 2 \arctan(\frac{d}{2 b})',
            'Малко прицелно разстояние – голямо отклонение.',
            'Small impact parameter – large deflection.',
          ),
        ],
        (s) {
          const o0 = Offset(215, 150);
          final d = s['d'] * 1e15, sc = min(1.4, 80 / max(d, 40));
          // Траектории (хиперболи): r'' = (d/2)·v²/r² при v = 1.
          List<Offset> path(double b) => memo('ruth$b', [d, b, sc], () {
            final r = OdeRunner(
              (t, y) {
                final r2 = y[0] * y[0] + y[1] * y[1], r3 = r2 * sqrt(r2);
                return [y[2], y[3], d / 2 * y[0] / r3, d / 2 * y[1] / r3];
              },
              [-220 / sc, b, 1, 0],
              max(.05, d / 400),
            );
            return [for (var i = 0; i <= 260; i++) o0 + Offset(r.at(i * 700 / sc / 260)[0], -r.at(i * 700 / sc / 260)[1]) * sc];
          });
          final b0 = s['b'] * 1e15;
          for (var i = -5; i <= 5; i++) {
            if (i != 0) s.poly(path(i * 22 / sc / 1.4), C.grid, w: 1.2);
          }
          final p0 = path(b0);
          s.poly(p0, C.yellow, w: 2);
          for (var i = -5; i <= 5; i++) {
            final q = i == 0 ? p0 : path(i * 22 / sc / 1.4), u = ((s.t * .28 + rnd(i + 9) * (i == 0 ? 0 : 1)) % 1) * 260;
            s.ball(Offset.lerp(q[u.floor()], q[math.min(260, u.floor() + 1)], u % 1)!, i == 0 ? 5 : 3, i == 0 ? C.yellow : C.orange);
          }
          s.ball(o0, 8, C.red, '+');
          s.text('θ = ${fmt(deg(s['θ']), 3)}°', const Offset(388, 20), align: 1, c: C.yellow, bold: true, size: 14);
          s.text(s.val('d'), const Offset(12, 20), c: C.red, bold: true);
          s.line(const Offset(20, 278), Offset(20 + 50 * sc, 278), C.line, 2);
          s.text('50 fm', Offset(26 + 50 * sc, 278), size: 10, c: C.dim);
        },
      ),
    ],
  ),
  Entry(
    'qu.bohr',
    Cat.quantum,
    Level.school,
    const Tx('Атом на Бор и енергийни нива', 'Bohr atom and energy levels'),
    const Tx(
      'Електронът има само определени енергии. При преход към по-ниско ниво се излъчва фотон с точно определена дължина на вълната.',
      'The electron can only have certain energies. A transition to a lower level emits a photon of a definite wavelength.',
    ),
    formula: r'E_n = -\frac{13.6\t{ eV}·Z^2}{n^2}',
    tags: 'водород ридберг преход фотон балмер hydrogen rydberg transition',
    src: ['up3:6', 'nistasd'],
    cond: const Tx(
      'Едноелектронни атоми и йони (H, He⁺, Li²⁺); безкрайно тежко ядро.',
      'One-electron atoms and ions (H, He⁺, Li²⁺); infinitely heavy nucleus.',
    ),
    limits: const Tx(
      'Орбитите са условни – енергиите обаче съвпадат с тези от уравнението на Шрьодингер.',
      'The orbits are schematic, but the energies match the Schrödinger equation.',
    ),
    demos: [
      SceneDemo(
        [
          p('n_1', 'начално ниво', 'initial level', '', 3, 2, 7, integer: true),
          p('n_2', 'крайно ниво', 'final level', '', 2, 1, 6, integer: true),
          p('Z', 'атомен номер', 'atomic number', '', 1, 1, 3, integer: true),
        ],
        [
          o('E_1', 'енергия на началното ниво', 'initial energy', 'J', (v) => -K.h * K.c * K.rydberg * sq(v['Z'] / v['n_1'])),
          o('E_2', 'енергия на крайното ниво', 'final energy', 'J', (v) => -K.h * K.c * K.rydberg * sq(v['Z'] / v['n_2'])),
          o('ΔE', 'енергия на прехода', 'transition energy', 'J', (v) => (v['E_1'] - v['E_2']).abs()),
          o('E_f', 'енергия на фотона', 'photon energy', 'eV', (v) => v['ΔE'] / K.e),
          o('λ', 'дължина на вълната', 'wavelength', 'm', (v) => v['ΔE'] == 0 ? double.infinity : K.h * K.c / v['ΔE']),
        ],
        (v) => [
          st('Начално ниво', 'Initial level', r'E_1 = -\frac{h c R_∞ Z^2}{n_1^2}'),
          st('Крайно ниво', 'Final level', r'E_2 = -\frac{h c R_∞ Z^2}{n_2^2}'),
          st('Енергия на прехода', 'Transition energy', r'ΔE = |E_1 - E_2|'),
          if (v['ΔE'] > 0) ...[
            st('В електронволти', 'In electronvolts', r'E_f = \frac{ΔE}{e}'),
            st(
              'Дължина на вълната',
              'Wavelength',
              r'λ = \frac{h c}{ΔE}',
              v['n_1'] > v['n_2'] ? 'Фотонът се излъчва.' : 'Фотонът се поглъща.',
              v['n_1'] > v['n_2'] ? 'The photon is emitted.' : 'The photon is absorbed.',
            ),
          ] else
            law('Няма преход', 'No transition', null, 'Началното и крайното ниво съвпадат.', 'The initial and final levels coincide.'),
        ],
        (s) {
          const o0 = Offset(125, 150);
          final n1 = s['n_1'].round(), n2 = s['n_2'].round(), T = 4.0, u = cyc(s.t, T), em = n1 > n2;
          final sc = 115 / sq(math.max(n1, n2).toDouble()), nm = s['λ'] * 1e9, vis = nm > 380 && nm < 750, c = vis ? wavelengthColor(nm) : C.violet;
          for (var n = 1; n <= math.max(n1, n2); n++) {
            s.circle(o0, max(5, sc * n * n), n == n1 || n == n2 ? C.teal : C.grid, w: n == n1 || n == n2 ? 1.8 : 1);
          }
          s.ball(o0, 4, C.red);
          final jump = smooth(1.8, 2.2, u), r = lerp(max(5, sc * n1 * n1), max(5, sc * n2 * n2), jump);
          s.ball(o0 + Offset(cos(s.t * 2.2), -sin(s.t * 2.2)) * r, 5, C.blue, '−');
          if (n1 != n2) {
            final a = 2.0 * 2.2, d = em ? (u - 2) * 95 : (2 - u) * 95;
            if (d > 0 && d < 190) {
              final b = o0 + Offset(cos(a), -sin(a)) * max(5, sc * sq(math.min(n1, n2).toDouble())), v = const Offset(.55, -.83);
              s.poly(
                [for (var i = 0; i <= 40; i++) b + v * (d + i - 20.0) + Offset(-v.dy, v.dx) * (5 * exp(-sq((i - 20) / 9)) * sin(i * 1.1))],
                c,
                w: 2,
              );
            }
          }
          // Енергийна стълбица.
          double y(double e) => 252 + 205 * (e / (13.606 * sq(s['Z']))) + 0;
          double ey(int n) => 40 + 210 * (1 / n / n);
          assert(y(0) > 0);
          for (var n = 1; n <= 7; n++) {
            s.line(Offset(285, ey(n)), Offset(385, ey(n)), n == n1 || n == n2 ? C.teal : C.dim, n == n1 || n == n2 ? 2 : 1);
            if (n <= 3) s.text('n=$n  ${fmt(-13.6057 * sq(s['Z'] / n), 3)} eV', Offset(385, ey(n) + 9), align: 1, size: 9.5, c: C.dim);
          }
          s.line(const Offset(285, 40), const Offset(385, 40), C.red, 1, true);
          if (n1 != n2) s.arrow(Offset(300, ey(n1)), Offset(300, ey(n2)), c, w: 2.6);
          s.text(n1 == n2 ? '—' : s.val('λ'), const Offset(12, 20), c: c, bold: true, size: 14);
          s.text(
            vis ? tr('видима светлина', 'visible light') : (nm < 380 ? tr('ултравиолетова', 'ultraviolet') : tr('инфрачервена', 'infrared')),
            const Offset(12, 40),
            c: C.dim,
            size: 10,
          );
          s.text(s.val('E_f'), const Offset(12, 280), c: C.yellow, bold: true);
        },
      ),
    ],
  ),
  Entry(
    'qu.spectra',
    Cat.quantum,
    Level.school,
    const Tx('Атомни спектри', 'Atomic spectra'),
    const Tx(
      'Всеки елемент излъчва и поглъща собствен набор от линии – „пръстов отпечатък“, по който се разпознава.',
      'Every element emits and absorbs its own set of lines – a “fingerprint” by which it is recognised.',
    ),
    formula: r'\frac{1}{λ} = R (\frac{1}{n_2^2} - \frac{1}{n_1^2})',
    tags: 'балмер лайман пашен линии balmer lyman lines spectroscopy',
    src: ['nistasd', 'up3:6'],
    cond: const Tx(
      'Линиите на водорода са изчислени с приведена маса; линиите на He, Na, Hg и Ne са справочни (NIST).',
      'Hydrogen lines are computed with the reduced mass; He, Na, Hg and Ne lines are reference values (NIST).',
    ),
    demos: [
      SceneDemo(
        [
          p('n', 'горно ниво (серия на Балмер)', 'upper level (Balmer series)', '', 3, 3, 9, integer: true),
          p('k', 'елемент: 1 H, 2 He, 3 Na, 4 Hg, 5 Ne', 'element: 1 H, 2 He, 3 Na, 4 Hg, 5 Ne', '', 1, 1, 5, integer: true),
        ],
        [
          o('R_H', 'константа на Ридберг за водорода', 'Rydberg constant for hydrogen', '1/m', (v) => K.rydberg / (1 + K.me / K.mp)),
          o('λ', 'дължина на вълната (вакуум)', 'wavelength (vacuum)', 'm', (v) => 1 / (v['R_H'] * (1 / 4 - 1 / sq(v['n'])))),
        ],
        (v) => [
          st('Константа на Ридберг за водорода', 'Rydberg constant for hydrogen', r'R_H = \frac{R_∞}{1 + \frac{m_e}{m_p}}'),
          st('Линия на Балмер', 'Balmer line', r'λ = \frac{1}{R_H (\frac{1}{4} - \frac{1}{n^2})}'),
        ],
        (s) {
          const lines = [
            <double>[],
            [447.1, 471.3, 492.2, 501.6, 587.6, 667.8, 706.5],
            [589.0, 589.6, 568.8, 498.3],
            [404.7, 435.8, 546.1, 577.0, 579.1],
            [585.2, 588.2, 603.0, 607.4, 614.3, 616.4, 621.7, 626.6, 633.4, 638.3, 640.2, 650.7, 659.9, 667.8, 692.9, 703.2],
          ];
          final k = s['k'].round() - 1, h = k == 0;
          final l = h ? [for (var n = 3; n <= 9; n++) 1e9 / (s['R_H'] * (.25 - 1 / (n * n)))] : lines[k];
          double x(double nm) => 20 + (nm - 380) / 370 * 360;
          s.text(['H', 'He', 'Na', 'Hg', 'Ne'][k], const Offset(20, 24), bold: true, size: 20, c: C.yellow);
          for (var i = 0; i < 360; i++) {
            final c = wavelengthColor(380 + i * 370 / 360);
            s.rect(Rect.fromLTWH(20.0 + i, 130, 1.5, 40), c.withValues(alpha: .85), fill: true);
          }
          s.rect(const Rect.fromLTWH(20, 60, 360, 40), const Color(0xFF05080F), fill: true);
          for (final nm in l) {
            final sel = h && (nm - s['λ'] * 1e9).abs() < .01;
            final f = .75 + .25 * sin(s.t * 3 + nm);
            s.line(Offset(x(nm), 60), Offset(x(nm), 100), wavelengthColor(nm).withValues(alpha: f), sel ? 4 : 2);
            s.line(Offset(x(nm), 130), Offset(x(nm), 170), const Color(0xFF05080F), sel ? 3.4 : 1.8);
            if (sel) s.arrow(Offset(x(nm), 40), Offset(x(nm), 57), C.text, w: 2);
          }
          s.text(tr('спектър на излъчване', 'emission spectrum'), const Offset(20, 111), size: 10, c: C.dim);
          s.text(tr('спектър на поглъщане', 'absorption spectrum'), const Offset(20, 181), size: 10, c: C.dim);
          for (var nm = 400; nm <= 750; nm += 50) {
            s.line(Offset(x(nm * 1.0), 200), Offset(x(nm * 1.0), 205), C.dim, 1);
            s.text('$nm', Offset(x(nm * 1.0), 214), align: 0, size: 9.5, c: C.dim);
          }
          s.text('λ, nm', const Offset(380, 230), align: 1, size: 10, c: C.dim);
          s.text(
            h ? 'H: n = ${s['n'].round()} → 2:  λ = ${fmt(s['λ'] * 1e9, 5)} nm' : '${l.map((e) => fmt(e, 4)).take(8).join('; ')} nm',
            const Offset(200, 256),
            align: 0,
            bold: true,
            c: C.text,
          );
        },
      ),
    ],
  ),
  Entry(
    'qu.planck',
    Cat.quantum,
    Level.basic,
    const Tx('Кванти на Планк', 'Planck’s quanta'),
    const Tx(
      'Светлината пренася енергия на порции – фотони. Колкото е по-висока честотата, толкова по-голяма е порцията.',
      'Light carries energy in portions – photons. The higher the frequency, the larger the portion.',
    ),
    formula: r'E = h f',
    tags: 'фотон енергия photon energy',
    src: ['up3:6', 'codata'],
    cond: const Tx('Във вакуум.', 'In vacuum.'),
    demos: [
      SceneDemo(
        [
          p('λ', 'дължина на вълната', 'wavelength', 'nm', 550, 10, 2000, scale: 1e-9, log: true),
          p('P', 'мощност на източника', 'source power', 'W', 1, 1e-3, 100, log: true),
        ],
        [
          o('f', 'честота', 'frequency', 'Hz', (v) => K.c / v['λ']),
          o('E', 'енергия на фотона', 'photon energy', 'J', (v) => K.h * v['f']),
          o('E_v', 'енергия в eV', 'energy in eV', 'eV', (v) => v['E'] / K.e),
          o('N', 'фотони за секунда', 'photons per second', '1/s', (v) => v['P'] / v['E']),
        ],
        (v) => [
          st('Честота', 'Frequency', r'f = \frac{c}{λ}'),
          st('Енергия на фотона', 'Photon energy', r'E = h f'),
          st('В електронволти', 'In electronvolts', r'E_v = \frac{E}{e}'),
          st('Фотони за секунда', 'Photons per second', r'N = \frac{P}{E}'),
        ],
        (s) {
          final nm = s['λ'] * 1e9, c = nm > 380 && nm < 750 ? wavelengthColor(nm) : (nm < 380 ? C.violet : C.red);
          s.block(const Rect.fromLTRB(14, 110, 50, 190), C.steel, 'hf');
          final wl = 5 + 22 * clamp01(log(nm / 10) / log(200)), n = (4 + 5 * clampLog(s['P'], 1e-3, 100)).round();
          for (var i = 0; i < n; i++) {
            final x = 50 + ((s.t * 110 + i * 340 / n) % 340), y = 125 + 50 * rnd(i);
            s.poly([for (var k = 0; k <= 44; k++) Offset(x - 22 + k, y + 8 * exp(-sq((k - 22) / 11)) * sin(2 * pi * k / wl))], c, w: 1.8);
          }
          s.text(s.val('E_v'), const Offset(200, 30), align: 0, c: c, bold: true, size: 17);
          s.text(s.val('f'), const Offset(200, 56), align: 0, c: C.text);
          s.text('N = ${fmt(s['N'], 3)} /s', const Offset(200, 250), align: 0, c: C.teal, bold: true);
          s.text(
            nm < 10
                ? 'X'
                : nm < 380
                ? tr('ултравиолет', 'ultraviolet')
                : (nm < 750 ? tr('видима', 'visible') : tr('инфрачервена', 'infrared')),
            const Offset(200, 220),
            align: 0,
            c: C.dim,
          );
          kind(s, _schem);
        },
      ),
    ],
  ),
  Entry(
    'qu.photo',
    Cat.quantum,
    Level.school,
    const Tx('Фотоелектричен ефект', 'Photoelectric effect'),
    const Tx(
      'Светлината избива електрони от метал само ако честотата ѝ е над определен праг. По-силна светлина дава повече, но не и по-бързи електрони.',
      'Light ejects electrons from a metal only above a threshold frequency. Brighter light gives more, but not faster, electrons.',
    ),
    formula: r'h f = A + E_k',
    tags: 'айнщайн отделителна работа фотоефект einstein work function stopping',
    src: ['up3:6'],
    cond: const Tx(
      'Един фотон избива най-много един електрон. Отделителни работи: Cs 2,1; Na 2,3; Zn 4,3; Cu 4,7 eV.',
      'One photon ejects at most one electron. Work functions: Cs 2.1; Na 2.3; Zn 4.3; Cu 4.7 eV.',
    ),
    uses: const Tx('Фотоелементи, фотоумножители.', 'Photocells, photomultipliers.'),
    demos: [
      SceneDemo(
        [
          p('λ', 'дължина на вълната', 'wavelength', 'nm', 400, 150, 750, scale: 1e-9),
          p('A', 'отделителна работа', 'work function', 'eV', 2.3, 1.9, 5.5, scale: K.e),
          p('Φ', 'интензивност', 'intensity', '%', 50, 5, 100),
        ],
        [
          o('E', 'енергия на фотона', 'photon energy', 'J', (v) => K.h * K.c / v['λ']),
          o('λ_0', 'гранична дължина', 'threshold wavelength', 'm', (v) => K.h * K.c / v['A']),
          o('E_k', 'макс. кинетична енергия', 'max kinetic energy', 'J', (v) => max(0, v['E'] - v['A'])),
          o('U_s', 'спиращо напрежение', 'stopping voltage', 'V', (v) => v['E_k'] / K.e),
          o('v', 'максимална скорост', 'maximum speed', 'm/s', (v) => sqrt(2 * v['E_k'] / K.me)),
        ],
        (v) => [
          st('Енергия на фотона', 'Photon energy', r'E = \frac{h c}{λ}'),
          st('Гранична дължина на вълната', 'Threshold wavelength', r'λ_0 = \frac{h c}{A}'),
          if (v['E_k'] > 0) ...[
            st('Кинетична енергия', 'Kinetic energy', r'E_k = E - A'),
            st('Спиращо напрежение', 'Stopping voltage', r'U_s = \frac{E_k}{e}'),
            st('Скорост на електрона', 'Electron speed', r'v = \sqrt{\frac{2 E_k}{m_e}}'),
          ] else
            law(
              'Няма фотоефект',
              'No photoemission',
              r'λ ≥ λ_0',
              'Енергията на фотона е по-малка от отделителната работа.',
              'The photon energy is below the work function.',
            ),
        ],
        (s) {
          final nm = s['λ'] * 1e9, c = nm > 380 ? wavelengthColor(nm) : C.violet, ok = s['E_k'] > 0;
          s.block(const Rect.fromLTRB(20, 175, 210, 205), C.steel, tr('метал', 'metal'));
          final n = (2 + s['Φ'] / 10).round();
          for (var i = 0; i < n; i++) {
            final u = (s.t * .5 + i / n) % 1, x = 40 + 150 * rnd(i, 3), hit = Offset(x, 175);
            if (u < .5) {
              final q = Offset.lerp(hit + const Offset(-75, -135), hit, u * 2)!, d = const Offset(.485, .874);
              s.poly(
                [for (var k = 0; k <= 26; k++) q + d * (k - 13.0) + Offset(-d.dy, d.dx) * (5 * exp(-sq((k - 13) / 6)) * sin(k * 45 / nm * 18))],
                c,
                w: 1.7,
              );
            } else {
              final w = (u - .5) * 2;
              if (ok) {
                final sp = 40 + 110 * sqrt(clamp01(s['E_k'] / K.e / 4));
                s.ball(hit + Offset(.45 + .5 * rnd(i, 5), -.8) * (w * sp * 1.4), 5, C.blue, '−');
              } else {
                s.glow(hit, 10, C.red, 1 - w);
              }
            }
          }
          final pl = s.plot(const Rect.fromLTWH(250, 60, 135, 130), 0, 9, -5.6, 5, x: 'hf, eV', y: 'E_k, eV');
          final a = s['A'] / K.e, e = s['E'] / K.e;
          pl.fn((x) => x - a, C.dim, from: 0, to: a, w: 1);
          pl.fn((x) => x - a, C.teal, from: a, to: 9);
          pl.dot(e, max(0, e - a), c, guides: true);
          s.text('hf = ${fmt(e, 3)} eV', const Offset(12, 20), c: c, bold: true, size: 13);
          s.text('A = ${fmt(a, 3)} eV', const Offset(12, 40), c: C.orange, bold: true);
          s.text(
            ok ? 'E_k = ${fmt(e - a, 3)} eV   ${s.val('v')}' : tr('няма избити електрони', 'no electrons ejected'),
            const Offset(200, 240),
            align: 0,
            bold: true,
            c: ok ? C.teal : C.red,
            size: 13,
          );
          kind(s, _schem);
        },
      ),
    ],
  ),
  Entry(
    'qu.compton',
    Cat.quantum,
    Level.university,
    const Tx('Ефект на Комптън', 'Compton effect'),
    const Tx(
      'При сблъсък с електрон фотонът му предава енергия и дължината на вълната му нараства. Светлината се държи като частица с импулс.',
      'Colliding with an electron, a photon transfers energy and its wavelength increases. Light behaves as a particle with momentum.',
    ),
    formula: r"Δλ = \frac{h}{m_e c}(1 - \cos θ)",
    tags: 'рентген разсейване scattering x-ray',
    src: ['up3:6', 'krane:7'],
    cond: const Tx('Свободен електрон в покой.', 'Free electron at rest.'),
    demos: [
      SceneDemo(
        [
          p('λ', 'начална дължина на вълната', 'initial wavelength', 'pm', 5, .5, 100, scale: 1e-12, log: true),
          ang('θ', 'ъгъл на разсейване', 'scattering angle', 90, 1, 180),
        ],
        [
          o('Δλ', 'промяна', 'shift', 'm', (v) => K.h / (K.me * K.c) * (1 - cos(v['θ']))),
          o('λ_1', 'дължина след удара', 'final wavelength', 'm', (v) => v['λ'] + v['Δλ']),
          o('E_e', 'енергия, предадена на електрона', 'energy given to the electron', 'J', (v) => K.h * K.c * (1 / v['λ'] - 1 / v['λ_1'])),
          o('φ', 'ъгъл на електрона', 'electron angle', '°', (v) => atan2(sin(v['θ']) / v['λ_1'], 1 / v['λ'] - cos(v['θ']) / v['λ_1'])),
        ],
        (v) => [
          st('Промяна на дължината', 'Wavelength shift', r'Δλ = \frac{h}{m_e c} (1 - \cos θ)'),
          st('Дължина след удара', 'Final wavelength', r'λ_1 = λ + Δλ'),
          st('Енергия на електрона', 'Electron energy', r'E_e = \frac{h c}{λ} - \frac{h c}{λ_1}', null, null, 1e-5),
        ],
        (s) {
          const o0 = Offset(185, 150);
          final u = cyc(s.t, 4), th = s['θ'], ph = s['φ'], w0 = 9.0, w1 = min(40, w0 * s['λ_1'] / s['λ']);
          void ph_(Offset q, Offset d, double w, Color c) => s.poly(
            [for (var k = 0; k <= 50; k++) q + d * (k - 25.0) + Offset(-d.dy, d.dx) * (8 * exp(-sq((k - 25) / 13)) * sin(2 * pi * k / w))],
            c,
            w: 2,
          );
          s.line(const Offset(10, 150), const Offset(390, 150), C.grid, 1, true);
          final d1 = Offset(cos(th), -sin(th)), de = Offset(cos(ph), sin(ph));
          s.line(o0, o0 + d1 * 125, C.dim, 1, true);
          s.line(o0, o0 + de * 125, C.dim, 1, true);
          if (u < 1.6) {
            ph_(Offset(lerp(20, 185, u / 1.6), 150), const Offset(1, 0), w0, C.violet);
            s.ball(o0, 8, C.blue, '−');
          } else {
            if (u < 1.9) s.glow(o0, 26, C.yellow, 1 - (u - 1.6) / .3);
            ph_(o0 + d1 * ((u - 1.6) * 100), d1, w1, C.orange);
            s.ball(o0 + de * ((u - 1.6) * 80 * clamp01(.25 + s['E_e'] / (K.h * K.c / s['λ']))), 8, C.blue, '−');
          }
          s.angle(o0, 40, 0, th, 'θ', C.orange);
          s.angle(o0, 30, -ph, 0, 'φ', C.blue);
          s.text(s.val('Δλ'), const Offset(12, 20), c: C.yellow, bold: true, size: 14);
          s.text('λ₁ = ${fq(s['λ_1'], 'm', 4)}', const Offset(388, 20), align: 1, c: C.orange, bold: true, size: 13);
          s.text('E_e = ${fmt(s['E_e'] / K.e / 1000, 4)} keV', const Offset(12, 274), c: C.blue, bold: true);
        },
      ),
    ],
  ),
  Entry(
    'qu.xray',
    Cat.quantum,
    Level.university,
    const Tx('Рентгеново лъчение', 'X-rays'),
    const Tx(
      'Бързи електрони, спирани от метален анод, излъчват непрекъснат спектър с рязка граница и характеристични линии на анода.',
      'Fast electrons stopped by a metal anode emit a continuous spectrum with a sharp edge plus characteristic anode lines.',
    ),
    formula: r'λ_{min} = \frac{h c}{e U}',
    tags: 'мозли анод x-ray tube moseley bremsstrahlung',
    src: ['up3:8', 'krane:8'],
    cond: const Tx(
      'K_α по закона на Мозли (екраниране 1). Формата на спектъра е по Крамерс, височината на линиите е условна.',
      'K_α from Moseley’s law (screening 1). Spectrum shape after Kramers, line height is schematic.',
    ),
    uses: const Tx('Медицинска диагностика, дефектоскопия, кристалография.', 'Medical imaging, flaw detection, crystallography.'),
    demos: [
      SceneDemo(
        [
          p('U', 'ускоряващо напрежение', 'tube voltage', 'kV', 40, 10, 120, scale: 1e3),
          p('Z', 'атомен номер на анода', 'anode atomic number', '', 42, 24, 74, integer: true),
        ],
        [
          o('λ_m', 'най-къса дължина на вълната', 'shortest wavelength', 'm', (v) => K.h * K.c / (K.e * v['U'])),
          o('λ_K', 'линия K_α', 'K_α line', 'm', (v) => 4 / (3 * K.rydberg * sq(v['Z'] - 1))),
          o('E_K', 'енергия на K_α', 'K_α energy', 'eV', (v) => K.h * K.c / v['λ_K'] / K.e),
        ],
        (v) => [
          st('Граница на спектъра (Дюан–Хънт)', 'Spectrum edge (Duane–Hunt)', r'λ_m = \frac{h c}{e U}'),
          st('Закон на Мозли', 'Moseley’s law', r'λ_K = \frac{4}{3 R_∞ (Z - 1)^2}'),
          st('Енергия на K_α', 'K_α energy', r'E_K = \frac{h c}{e λ_K}'),
        ],
        (s) {
          s.rect(const Rect.fromLTRB(15, 25, 235, 120), C.blue.withValues(alpha: .1), fill: true, round: 30);
          s.rect(const Rect.fromLTRB(15, 25, 235, 120), C.blue, round: 30);
          s.block(const Rect.fromLTRB(32, 58, 44, 88), C.orange);
          s.poly(const [Offset(186, 45), Offset(214, 45), Offset(214, 102), Offset(172, 102)], C.steel, fill: true, close: true);
          for (var i = 0; i < 9; i++) {
            final u = (s.t * 1.1 + i / 9) % 1;
            s.circle(Offset(46 + 134 * u * u, 66 + (i % 3) * 7), 3, C.blue, fill: true);
          }
          for (var i = 0; i < 4; i++) {
            final u = (s.t * .8 + i / 4) % 1, a = 1.1 + i * .32, d = Offset(cos(a), sin(a)), b = const Offset(180, 74) + d * (u * 95);
            s.poly(
              [for (var k = 0; k <= 20; k++) b + d * (k * 1.0) + Offset(-d.dy, d.dx) * (3.5 * sin(k * 1.3))],
              C.violet.withValues(alpha: 1 - u),
              w: 1.4,
            );
          }
          final lm = s['λ_m'] * 1e12, lk = s['λ_K'] * 1e12, top = max(160.0, 1.3 * lk);
          final exc = s['U'] * K.e > K.h * K.c * K.rydberg * sq(s['Z'] - 1); // нужна е енергия за йонизация на K-слоя
          double I(double l) => l <= lm ? 0 : (l / lm - 1) / (l * l) * lm * lm * 4 + (exc ? 1.0 * exp(-sq((l - lk) / (top * .006))) : 0);
          final pl = s.plot(const Rect.fromLTWH(40, 165, 340, 90), 0, top, 0, 2.1, x: 'λ, pm', y: 'I');
          pl.fn(I, C.violet, n: 500, w: 2);
          pl.vline(lm, C.yellow, 'λ_min');
          if (exc) pl.vline(lk, C.orange, 'K_α');
          s.text(s.val('λ_m'), const Offset(388, 30), align: 1, c: C.yellow, bold: true, size: 13);
          s.text('K_α: ${fmt(s['E_K'] / 1000, 4)} keV', const Offset(388, 52), align: 1, c: C.orange, bold: true);
          if (!exc) s.text(tr('K_α не се възбужда', 'K_α is not excited'), const Offset(388, 72), align: 1, c: C.dim, size: 10);
        },
      ),
    ],
  ),
  Entry(
    'qu.debroglie',
    Cat.quantum,
    Level.school,
    const Tx('Вълни на де Бройл', 'De Broglie waves'),
    const Tx(
      'Всяка частица има и вълнови свойства. Дължината на вълната е обратнопропорционална на импулса.',
      'Every particle also has wave properties. The wavelength is inversely proportional to momentum.',
    ),
    formula: r'λ = \frac{h}{p}',
    tags: 'вълна частица дуализъм електронен микроскоп wave particle duality',
    src: ['up3:6'],
    cond: const Tx('Релативистична формула за електрон, ускорен от напрежение U.', 'Relativistic formula for an electron accelerated by voltage U.'),
    uses: const Tx('Електронен микроскоп, електронна дифракция.', 'Electron microscope, electron diffraction.'),
    demos: [
      SceneDemo(
        [p('U', 'ускоряващо напрежение', 'accelerating voltage', 'V', 100, 1, 300000, log: true)],
        [
          o('E_k', 'кинетична енергия', 'kinetic energy', 'J', (v) => K.e * v['U']),
          o('p', 'импулс', 'momentum', 'kg·m/s', (v) => sqrt(2 * K.me * v['E_k'] * (1 + v['E_k'] / (2 * K.me * K.c * K.c)))),
          o('λ', 'дължина на вълната', 'wavelength', 'm', (v) => K.h / v['p']),
        ],
        (v) => [
          st('Кинетична енергия', 'Kinetic energy', r'E_k = e U'),
          st('Импулс (релативистичен)', 'Momentum (relativistic)', r'p = \sqrt{2 m_e E_k (1 + \frac{E_k}{2 m_e c^2})}'),
          st('Дължина на вълната на де Бройл', 'De Broglie wavelength', r'λ = \frac{h}{p}'),
        ],
        (s) {
          // Дифракция на електрони: точка по точка се изгражда интерференчна картина.
          final w = 10 + 60 * clamp01(log(s['λ'] / 1.9e-12) / log(1.2e-9 / 1.9e-12));
          s.poly(
            [for (var k = 0; k <= 120; k++) Offset(20 + k * 1.4, 90 + 26 * exp(-sq((k - 60) / 28)) * cos(2 * pi * (k * 1.4 / w * 1.0 - s.t * 1.2)))],
            C.blue,
            w: 2,
          );
          s.arrow(const Offset(105, 135), const Offset(165, 135), C.text, label: 'p', w: 2);
          s.block(const Rect.fromLTRB(214, 40, 220, 82), C.steel);
          s.block(const Rect.fromLTRB(214, 88, 220, 96), C.steel);
          s.block(const Rect.fromLTRB(214, 102, 220, 146), C.steel);
          s.rect(const Rect.fromLTRB(300, 40, 386, 150), const Color(0xFF05080F), fill: true);
          final n = (cyc(s.t, 12) / 12 * 700 * s.q.particles).round() + 5, sp = w * .7;
          for (var i = 0; i < n; i++) {
            // Метод на отхвърлянето: плътност ∝ cos²(πy/sp)·обвивка.
            var y = 0.0;
            for (var k = 0; k < 12; k++) {
              y = (rnd(i * 13 + k, 1) - .5) * 108;
              if (rnd(i * 13 + k, 2) < sq(cos(pi * y / sp)) * exp(-sq(y / 42))) break;
            }
            s.circle(Offset(302 + 82 * rnd(i, 7), 95 + y), 1.2, C.green, fill: true);
          }
          s.text(tr('екран: електрон по електрон', 'screen: electron by electron'), const Offset(388, 162), align: 1, size: 9.5, c: C.dim);
          final pl = s.plot(const Rect.fromLTWH(50, 195, 300, 62), 0, 5.5, -12, -8.7, x: 'lg U', y: 'lg λ');
          double lam(double u) => K.h / sqrt(2 * K.me * K.e * u * (1 + K.e * u / (2 * K.me * K.c * K.c)));
          pl.fn((x) => log(lam(pow(10, x).toDouble())) / log(10), C.teal);
          pl.dot(log(s['U']) / log(10), log(s['λ']) / log(10), C.yellow);
          s.text(s.val('λ'), const Offset(12, 22), c: C.yellow, bold: true, size: 14);
          s.text(s.val('p'), const Offset(200, 22), c: C.text);
        },
      ),
    ],
  ),
  Entry(
    'qu.heisenberg',
    Cat.quantum,
    Level.university,
    const Tx('Принцип на неопределеност на Хайзенберг', 'Heisenberg uncertainty principle'),
    const Tx(
      'Положението и импулсът не могат да бъдат едновременно точно определени. По-тесен вълнов пакет означава по-широк спектър от импулси.',
      'Position and momentum cannot both be sharply defined. A narrower wave packet means a wider spread of momenta.',
    ),
    formula: r'Δx Δp ≥ \frac{ħ}{2}',
    tags: 'вълнов пакет wave packet uncertainty',
    src: ['griffq:1', 'up3:7'],
    cond: const Tx(
      'Гаусов пакет в свободно пространство – случаят с минимална неопределеност при t = 0.',
      'Gaussian packet in free space – the minimum-uncertainty case at t = 0.',
    ),
    limits: const Tx('Това е свойство на природата, а не грешка на уреда.', 'This is a property of nature, not an instrument error.'),
    demos: [
      SceneDemo(
        [
          p('Δx', 'неопределеност на положението', 'position uncertainty', 'nm', .5, .1, 2, scale: 1e-9),
          p('t', 'време на разпръскване', 'spreading time', 'fs', 2, 0, 50, scale: 1e-15),
        ],
        [
          o('Δp', 'минимална неопределеност на импулса', 'minimum momentum uncertainty', 'kg·m/s', (v) => K.hbar / (2 * v['Δx'])),
          o('Δv', 'неопределеност на скоростта', 'velocity uncertainty', 'm/s', (v) => v['Δp'] / K.me),
          o('σ_t', 'ширина след време t', 'width after time t', 'm', (v) => v['Δx'] * sqrt(1 + sq(K.hbar * v['t'] / (2 * K.me * sq(v['Δx']))))),
        ],
        (v) => [
          st('Минимална неопределеност на импулса', 'Minimum momentum uncertainty', r'Δp = \frac{ħ}{2 Δx}'),
          st('Неопределеност на скоростта (електрон)', 'Velocity uncertainty (electron)', r'Δv = \frac{Δp}{m_e}'),
          st('Разпръскване на пакета', 'Spreading of the packet', r'σ_t = Δx \sqrt{1 + (\frac{ħ t}{2 m_e Δx^2})^2}'),
        ],
        (s) {
          final dx = s['Δx'] * 1e9;
          final a = s.plot(const Rect.fromLTWH(30, 40, 340, 85), -6, 6, -1.1, 1.1, x: 'x, nm', y: 'Re ψ');
          a.fn((x) => exp(-sq(x / dx) / 4) * cos(9 * x - s.t * 5), C.blue, n: 360);
          a.fn((x) => exp(-sq(x / dx) / 4), C.dim, w: 1);
          a.fn((x) => -exp(-sq(x / dx) / 4), C.dim, w: 1);
          final sk = 1 / (2 * dx), b = s.plot(const Rect.fromLTWH(30, 165, 340, 80), -6, 6, 0, 1.15, x: 'p/ħ − k₀, nm⁻¹', y: '|φ(p)|²');
          b.fn((k) => exp(-sq(k / sk) / 2), C.orange, n: 300, w: 2.2);
          b.area((k) => exp(-sq(k / sk) / 2), -sk, sk, C.orange.withValues(alpha: .25));
          a.area((x) => exp(-sq(x / dx) / 4), -dx, dx, C.blue.withValues(alpha: .2));
          s.text(s.val('Δx'), const Offset(12, 18), c: C.blue, bold: true, size: 13);
          s.text(s.val('Δp'), const Offset(388, 18), align: 1, c: C.orange, bold: true, size: 13);
          s.text('Δx·Δp = ħ/2', const Offset(200, 270), align: 0, c: C.yellow, bold: true, size: 13);
          kind(s, _prob, const Offset(388, 290));
        },
      ),
    ],
  ),
  Entry(
    'qu.well',
    Cat.quantum,
    Level.university,
    const Tx('Уравнение на Шрьодингер: потенциална яма', 'Schrödinger equation: potential well'),
    const Tx(
      'Затворената частица може да има само определени енергии. Състоянията са стоящи вълни, а |ψ|² е вероятността да я открием.',
      'A confined particle can only have certain energies. Its states are standing waves and |ψ|² is the probability of finding it.',
    ),
    formula: r'E_n = \frac{n^2 h^2}{8 m L^2}',
    tags: 'вълнова функция квантуване schrodinger wave function infinite well',
    src: ['griffq:2', 'up3:7'],
    cond: const Tx('Едномерна безкрайно дълбока яма, електрон.', 'One-dimensional infinite well, electron.'),
    demos: [
      SceneDemo(
        [
          p('n', 'квантово число', 'quantum number', '', 2, 1, 6, integer: true),
          p('L', 'ширина на ямата', 'well width', 'nm', 1, .2, 5, scale: 1e-9),
        ],
        [
          o('E_n', 'енергия', 'energy', 'J', (v) => sq(v['n'] * K.h / v['L']) / (8 * K.me)),
          o('E_v', 'енергия в eV', 'energy in eV', 'eV', (v) => v['E_n'] / K.e),
          o('N_0', 'брой вътрешни възли', 'number of interior nodes', '', (v) => v['n'] - 1),
          o('P', 'вероятност в първата четвърт', 'probability in the first quarter', '', (v) => .25 - sin(v['n'] * pi / 2) / (2 * v['n'] * pi)),
        ],
        (v) => [
          law('Уравнение на Шрьодингер', 'Schrödinger equation', r'-\frac{ħ^2}{2m} \frac{d^2ψ}{dx^2} = E ψ'),
          law('Решение в ямата', 'Solution in the well', r'ψ_n = \sqrt{\frac{2}{L}} \sin(\frac{n π x}{L})'),
          st('Енергия на нивото', 'Level energy', r'E_n = \frac{n^2 h^2}{8 m_e L^2}'),
          st('В електронволти', 'In electronvolts', r'E_v = \frac{E_n}{e}'),
          st('Вероятност в първата четвърт', 'Probability in the first quarter', r'P = \frac{1}{4} - \frac{\sin(\frac{n π}{2})}{2 n π}'),
        ],
        (s) {
          final n = s['n'].round();
          s.line(const Offset(60, 20), const Offset(60, 262), C.line, 4);
          s.line(const Offset(260, 20), const Offset(260, 262), C.line, 4);
          s.line(const Offset(60, 262), const Offset(260, 262), C.line, 4);
          for (var k = 1; k <= 6; k++) {
            final y = 262 - 218 * k * k / 36;
            s.line(Offset(62, y), Offset(258, y), k == n ? C.yellow : C.grid, k == n ? 1.6 : 1, k != n);
            s.text('n=$k', Offset(268, y), size: 9.5, c: k == n ? C.yellow : C.dim, bold: k == n);
          }
          final y0 = min(225, 262 - 218 * n * n / 36), c = cos(s.t * 3);
          s.poly([for (var i = 0; i <= 100; i++) Offset(60 + i * 2, y0 - 26 * sin(n * pi * i / 100) * c)], C.blue, w: 2.4);
          s.poly(
            [Offset(60, y0), for (var i = 0; i <= 100; i++) Offset(60 + i * 2, y0 - 30 * sq(sin(n * pi * i / 100))), Offset(260, y0)],
            C.orange.withValues(alpha: .35),
            fill: true,
            close: true,
          );
          s.text('Re ψ', const Offset(388, 60), align: 1, c: C.blue, bold: true);
          s.text('|ψ|²', const Offset(388, 80), align: 1, c: C.orange, bold: true);
          s.text(s.val('E_v'), const Offset(388, 30), align: 1, c: C.yellow, bold: true, size: 13);
          kind(s, _prob);
        },
        title: const Tx('Стационарни състояния', 'Stationary states'),
      ),
      SceneDemo(
        [
          p('a', 'тегло на състояние n = 1', 'weight of state n = 1', '', .5, 0, 1),
          p('m', 'второ състояние', 'second state', '', 2, 2, 5, integer: true),
          p('L', 'ширина на ямата', 'well width', 'nm', 1, .2, 5, scale: 1e-9),
        ],
        [
          o('b', 'тегло на второто състояние', 'weight of the second state', '', (v) => 1 - v['a']),
          o('E_1', 'енергия на n = 1', 'energy of n = 1', 'J', (v) => sq(K.h / v['L']) / (8 * K.me)),
          o('E_m', 'средна енергия', 'mean energy', 'J', (v) => v['E_1'] * (v['a'] + v['b'] * sq(v['m']))),
          o('T', 'период на люлеене на вероятността', 'probability oscillation period', 's', (v) => K.h / (v['E_1'] * (sq(v['m']) - 1))),
        ],
        (v) => [
          law('Суперпозиция', 'Superposition', r'ψ = \sqrt{a} ψ_1 + \sqrt{b} ψ_m'),
          st(
            'Тегло на второто състояние',
            'Weight of the second state',
            r'b = 1 - a',
            'Сумата от вероятностите е 1.',
            'The probabilities add up to 1.',
          ),
          st('Енергия на основното състояние', 'Ground-state energy', r'E_1 = \frac{h^2}{8 m_e L^2}'),
          st(
            'Средна енергия',
            'Mean energy',
            r'E_m = E_1 (a + b m^2)',
            'При едно измерване се получава само E₁ или само E_m – никога средната стойност.',
            'A single measurement gives only one of the two level energies – never the mean.',
          ),
          st('Период', 'Period', r'T = \frac{h}{E_1 (m^2 - 1)}'),
        ],
        (s) {
          final m = s['m'].round(), w = 2.0, a = sqrt(s['a']), b = sqrt(s['b']);
          (double, double) psi(double x) {
            final p1 = a * sqrt(2) * sin(pi * x), p2 = b * sqrt(2) * sin(m * pi * x), q = w * s.t;
            return (p1 + p2 * cos(q), -p2 * sin(q)); // обща фаза на ψ₁ е изнесена
          }

          final pl = s.plot(const Rect.fromLTWH(40, 40, 320, 95), 0, 1, -2.2, 2.2, x: 'x / L', y: 'Re ψ, Im ψ');
          pl.fn((x) => psi(x).$1, C.blue);
          pl.fn((x) => psi(x).$2, C.violet);
          final q = s.plot(const Rect.fromLTWH(40, 175, 320, 85), 0, 1, 0, 4.2, x: 'x / L', y: '|ψ|²');
          double d(double x) => sq(psi(x).$1) + sq(psi(x).$2);
          q.area(d, 0, 1, C.orange.withValues(alpha: .35));
          q.fn(d, C.orange, w: 2.2);
          final mean = simpson((x) => x * d(x), 0, 1, 100);
          q.vline(mean, C.yellow, '⟨x⟩');
          s.text(s.val('T'), const Offset(388, 18), align: 1, c: C.yellow, bold: true, size: 13);
          s.text(tr('интерференция между две състояния', 'interference of two states'), const Offset(12, 18), c: C.dim, size: 10);
          kind(s, _prob, const Offset(388, 290));
        },
        title: const Tx('Суперпозиция на състояния', 'Superposition of states'),
      ),
    ],
  ),
  Entry(
    'qu.tunnel',
    Cat.quantum,
    Level.university,
    const Tx('Квантово тунелиране', 'Quantum tunnelling'),
    const Tx(
      'Частица може да премине през бариера, по-висока от енергията ѝ. Вероятността намалява експоненциално с ширината на бариерата.',
      'A particle can pass a barrier higher than its energy. The probability falls exponentially with barrier width.',
    ),
    formula: r'T ≈ \e{-2 κ a}',
    tags: 'бариера тунелен микроскоп barrier stm flash',
    src: ['griffq:2', 'up3:7'],
    cond: const Tx('Правоъгълна бариера, електрон; точно решение.', 'Rectangular barrier, electron; exact solution.'),
    uses: const Tx('Тунелен микроскоп, флаш памет, алфа-разпад.', 'Tunnelling microscope, flash memory, alpha decay.'),
    demos: [
      SceneDemo(
        [
          p('E', 'енергия на електрона', 'electron energy', 'eV', 2, .2, 9.9, scale: K.e),
          p('U_0', 'височина на бариерата', 'barrier height', 'eV', 5, 1, 10, scale: K.e),
          p('a', 'ширина на бариерата', 'barrier width', 'nm', .2, .05, 1, scale: 1e-9),
        ],
        [
          o('κ', 'коефициент на затихване', 'decay constant', '1/m', (v) => sqrt(2 * K.me * (v['U_0'] - v['E']).abs()) / K.hbar),
          o('T', 'вероятност за преминаване', 'transmission probability', '', (v) => _barrierT(v['E'], v['U_0'], K.me, v['a'])),
          o('R', 'вероятност за отражение', 'reflection probability', '', (v) => 1 - v['T']),
        ],
        (v) => [
          if (v['E'] < v['U_0']) ...[
            st('Коефициент на затихване', 'Decay constant', r'κ = \frac{\sqrt{2 m_e (U_0 - E)}}{ħ}'),
            if (v['κ'] * v['a'] < 300 && (v['E'] / v['U_0'] - 1).abs() > 1e-5)
              st('Точна вероятност', 'Exact probability', r'T = \frac{1}{1 + \frac{U_0^2 (\e{κ a} - \e{-κ a})^2}{16 E (U_0 - E)}}'),
          ] else if ((v['E'] / v['U_0'] - 1).abs() > 1e-5) ...[
            st('Вълново число над бариерата', 'Wavenumber above the barrier', r'κ = \frac{\sqrt{2 m_e (E - U_0)}}{ħ}'),
            st(
              'Преминаване над бариерата',
              'Transmission above the barrier',
              r'T = \frac{1}{1 + \frac{U_0^2 \sin^2(κ a)}{4 E (E - U_0)}}',
              'Дори над бариерата има отражение – чисто квантов ефект.',
              'There is reflection even above the barrier – a purely quantum effect.',
            ),
          ],
          st('Отражение', 'Reflection', r'R = 1 - T'),
        ],
        (s) {
          // Точни вълнови функции с вълнови числа в нм⁻¹, показани в мащаб 130 px/nm.
          final E = s['E'], u = s['U_0'], a = s['a'], T = s['T'], k = sqrt(2 * K.me * E) / K.hbar;
          const x0 = 180.0;
          const yb = 205.0;
          final px = 130e9, w = a * px, sc = 14.0, ye = yb - E / K.e * sc;
          s.rect(Rect.fromLTWH(x0, yb - u / K.e * sc, w, u / K.e * sc), C.orange.withValues(alpha: .35), fill: true);
          s.rect(Rect.fromLTWH(x0, yb - u / K.e * sc, w, u / K.e * sc), C.orange);
          s.line(const Offset(10, yb), const Offset(390, yb), C.line);
          s.line(Offset(10, ye), Offset(390, ye), C.dim, 1, true);
          s.text('E', Offset(12, ye - 9), c: C.yellow, bold: true, aux: true);
          s.text('U₀', Offset(x0 + w / 2, yb - u / K.e * sc - 9), align: 0, c: C.orange, bold: true, aux: true);
          // Решаваме отдясно наляво: ψ = t·e^{ikx} след бариерата.
          final sg = 2 * K.me * (u - E) / sq(K.hbar), kp = sqrt(sg.abs());
          (double, double, double, double) inside(double d) {
            // ψ и ψ' в бариерата на разстояние d от десния край при ψ(a)=1, ψ'(a)=ik.
            final ch = sg > 0 ? (exp(kp * d) + exp(-kp * d)) / 2 : cos(kp * d),
                sh = kp * d < 1e-9 ? d : (sg > 0 ? (exp(kp * d) - exp(-kp * d)) / 2 : sin(kp * d)) / kp;
            return (ch, -k * sh, -sg * sh, k * ch); // Re ψ, Im ψ, Re ψ', Im ψ'
          }

          final (r0, i0, dr, di) = inside(a);
          // Падаща и отразена амплитуда: A = (ψ + ψ'/ik)/2, B = (ψ − ψ'/ik)/2.
          final ar = (r0 + di / k) / 2, ai = (i0 - dr / k) / 2, br = (r0 - di / k) / 2, bi = (i0 + dr / k) / 2, nA = sqrt(ar * ar + ai * ai);
          final ph = 3 * s.t, cp = cos(ph), sp = sin(ph);
          double psi(double x) {
            double re, im;
            if (x > a) {
              re = cos(k * (x - a));
              im = sin(k * (x - a));
            } else if (x >= 0) {
              final q = inside(a - x);
              re = q.$1;
              im = q.$2;
            } else {
              final c = cos(k * x), d = sin(k * x);
              re = ar * c - ai * d + br * c + bi * d;
              im = ar * d + ai * c - br * d + bi * c;
            }
            return (re * cp + im * sp) / nA;
          }

          s.poly([for (var i = 0; i <= 380; i++) Offset(10.0 + i, ye - 24 * psi((10.0 + i - x0) / px))], C.blue, w: 2);
          s.text('T = ${fmt(T, 3)}', const Offset(388, 20), align: 1, c: C.yellow, bold: true, size: 15);
          final pl = s.plot(const Rect.fromLTWH(60, 235, 290, 40), 0, 1, -12, 0, x: 'a, nm', y: 'lg T');
          pl.fn((x) => max(-12, log(_barrierT(E, u, K.me, x * 1e-9)) / log(10)), C.teal);
          pl.dot(a * 1e9, max(-12, log(T) / log(10)), C.yellow);
          s.text('Re ψ', const Offset(12, 20), c: C.blue, bold: true);
        },
      ),
    ],
  ),
  Entry(
    'qu.orbitals',
    Cat.quantum,
    Level.university,
    const Tx('Орбитали на водорода', 'Hydrogen orbitals'),
    const Tx(
      'Квантовите числа n и l определят формата и размера на облака от вероятност около ядрото.',
      'The quantum numbers n and l set the shape and size of the probability cloud around the nucleus.',
    ),
    formula: r'P(r) = r^2 |R_{nl}(r)|^2',
    tags: 'квантови числа орбитала облак quantum numbers orbital s p d',
    src: ['griffq:4', 'up3:8'],
    cond: const Tx('Водороден атом, магнитно квантово число m = 0, без спин.', 'Hydrogen atom, magnetic quantum number m = 0, spin ignored.'),
    demos: [
      SceneDemo(
        [
          p('n', 'главно квантово число', 'principal quantum number', '', 2, 1, 4, integer: true),
          p('l_0', 'орбитално квантово число (≤ n−1)', 'orbital quantum number (≤ n−1)', '', 1, 0, 3, integer: true),
        ],
        [
          o('l', 'използвано l', 'l used', '', (v) => min(v['l_0'], v['n'] - 1)),
          o('r_m', 'среден радиус', 'mean radius', 'm', (v) => K.a0 / 2 * (3 * sq(v['n']) - v['l'] * (v['l'] + 1))),
          o('E_n', 'енергия', 'energy', 'eV', (v) => -K.h * K.c * K.rydberg / K.e / sq(v['n'])),
          o('N_r', 'радиални възли', 'radial nodes', '', (v) => v['n'] - v['l'] - 1),
        ],
        (v) => [
          law('Вълнова функция', 'Wave function', r'ψ = R_{nl}(r) Y_{lm}(θ,φ)'),
          st('Енергия на нивото', 'Level energy', r'E_n = -\frac{h c R_∞}{e n^2}'),
          st('Среден радиус', 'Mean radius', r'r_m = \frac{a_0}{2} (3 n^2 - l (l+1))'),
          st('Радиални възли', 'Radial nodes', r'N_r = n - l - 1'),
        ],
        (s) {
          final n = s['n'].round(), l = s['l'].round(), rm = n * n * 2.0 + 3, sc = 118 / rm;
          const o0 = Offset(130, 145);
          final pts = memo('orb', [n * 10.0 + l], () => sampleOrbital(n, l, 2600));
          final m = (2600 * s.q.particles).round();
          for (var i = 0; i < m; i++) {
            final (x, y) = pts[i];
            final f = (s.t * .3 + rnd(i)) % 1;
            s.circle(o0 + Offset(x, y) * sc, 1.2, (y < 0 || l.isEven ? C.teal : C.violet).withValues(alpha: .85 * sin(pi * f)), fill: true);
          }
          s.circle(o0, 2.5, C.red, fill: true);
          s.text('$n${'spdf'[l]}', const Offset(14, 22), size: 20, bold: true, c: C.yellow);
          final mx = memo('orbmax', [
            n * 10.0 + l,
          ], () => [for (var i = 1; i < 200; i++) sq(_rad(n, l, i * rm / 200) * i * rm / 200)].reduce((a, b) => a > b ? a : b));
          final pl = s.plot(const Rect.fromLTWH(270, 60, 115, 110), 0, rm, 0, mx * 1.1, x: 'r / a₀', y: 'P(r)');
          pl.area((r) => sq(_rad(n, l, r) * r), 0, rm, C.orange.withValues(alpha: .3));
          pl.fn((r) => sq(_rad(n, l, r) * r), C.orange);
          pl.vline(s['r_m'] / K.a0, C.yellow, '⟨r⟩');
          s.text('E = ${fmt(s['E_n'], 4)} eV', const Offset(388, 215), align: 1, c: C.text, bold: true);
          s.text('⟨r⟩ = ${fq(s['r_m'], 'm', 3)}', const Offset(388, 235), align: 1, c: C.yellow);
          s.text(
            tr('всяка точка е едно възможно измерване', 'each dot is one possible measurement'),
            const Offset(200, 288),
            align: 0,
            size: 10,
            c: C.dim,
          );
          kind(s, _prob, const Offset(388, 258));
        },
      ),
    ],
  ),
  Entry(
    'qu.pauli',
    Cat.quantum,
    Level.school,
    const Tx('Принцип на Паули и електронни слоеве', 'Pauli principle and electron shells'),
    const Tx(
      'Два електрона в един атом не могат да имат еднакви квантови числа. Затова слоевете се запълват един след друг и възниква периодичната система.',
      'No two electrons in an atom may share all quantum numbers. That is why shells fill one after another, giving the periodic table.',
    ),
    formula: r'N_{max} = 2 n^2',
    tags: 'слой конфигурация периодична система хунд shell configuration periodic table hund',
    src: ['up3:8', 'nistasd'],
    cond: const Tx(
      'Основно състояние на атомите до Z = 36, с изключенията Cr и Cu.',
      'Ground states of atoms up to Z = 36, including the exceptions Cr and Cu.',
    ),
    demos: [
      SceneDemo(
        [p('Z', 'атомен номер', 'atomic number', '', 11, 1, 36, integer: true), p('n', 'слой', 'shell', '', 3, 1, 4, integer: true)],
        [
          o('N_m', 'капацитет на слоя', 'shell capacity', '', (v) => 2 * sq(v['n'])),
          o(
            'N_n',
            'електрони в слоя',
            'electrons in the shell',
            '',
            (v) => config(v['Z'].round()).where((e) => e.$1.startsWith('${v['n'].round()}')).fold(0.0, (a, b) => a + b.$2),
          ),
        ],
        (v) => [
          law('Квантови числа', 'Quantum numbers', r'n = 1, 2, …;  l = 0 … n-1;  m = -l … l;  s = ±½'),
          st('Максимален брой електрони в слоя', 'Maximum electrons in the shell', r'N_m = 2 n^2'),
          law(
            'Конфигурация: ${config(v['Z'].round()).map((e) => '${e.$1}(${e.$2})').join(' ')}',
            'Configuration: ${config(v['Z'].round()).map((e) => '${e.$1}(${e.$2})').join(' ')}',
            null,
          ),
        ],
        (s) {
          final z = s['Z'].round(), cf = config(z), shell = [0, 0, 0, 0];
          for (final e in cf) {
            shell[int.parse(e.$1[0]) - 1] += e.$2;
          }
          const o0 = Offset(110, 130);
          s.ball(o0, 13, C.red, '$z+');
          for (var i = 0; i < 4; i++) {
            if (shell[i] == 0) continue;
            final r = 30 + i * 24.0;
            s.circle(o0, r, i + 1 == s['n'].round() ? C.teal : C.grid, w: i + 1 == s['n'].round() ? 2 : 1.2);
            for (var k = 0; k < shell[i]; k++) {
              final a = 2 * pi * k / shell[i] + s.t * (.6 - .1 * i);
              s.circle(o0 + Offset(cos(a), sin(a)) * r, 3.6, C.blue, fill: true);
            }
          }
          s.text(elementSymbols.split(' ')[z - 1], const Offset(12, 24), size: 24, bold: true, c: C.yellow);
          s.text('Z = $z', const Offset(12, 48), c: C.dim);
          for (final (i, e) in cf.indexed) {
            final y = 22 + i * 30.0, orb = e.$3 ~/ 2;
            s.text(e.$1, Offset(242, y + 8), bold: true, align: 1, c: C.teal);
            for (var k = 0; k < orb; k++) {
              final x = 250 + k * 27.0;
              s.rect(Rect.fromLTWH(x, y, 24, 18), C.line, w: 1);
              // Правило на Хунд: първо по един електрон във всяка орбитала.
              if (e.$2 > k) s.arrow(Offset(x + 8, y + 16), Offset(x + 8, y + 2), C.orange, w: 1.4);
              if (e.$2 > orb + k) s.arrow(Offset(x + 16, y + 2), Offset(x + 16, y + 16), C.blue, w: 1.4);
            }
          }
          s.text(
            'n = ${s['n'].round()}: ${s['N_n'].round()} / ${s['N_m'].round()}',
            const Offset(110, 256),
            align: 0,
            c: C.teal,
            bold: true,
            size: 13,
          );
          kind(s, _schem);
        },
      ),
    ],
  ),
  Entry(
    'qu.stern',
    Cat.quantum,
    Level.university,
    const Tx('Спин и опит на Щерн–Герлах', 'Spin and the Stern–Gerlach experiment'),
    const Tx(
      'В нееднородно магнитно поле сноп от сребърни атоми се разделя на две – спинът на електрона има само две възможни проекции.',
      'In a non-uniform magnetic field a beam of silver atoms splits in two – the electron spin has only two possible projections.',
    ),
    formula: r'μ_z = ±μ_B',
    tags: 'спин магнитен момент spin magnetic moment',
    src: ['up3:8', 'griffq:4'],
    cond: const Tx('Атоми с един несдвоен електрон (Ag); g ≈ 2.', 'Atoms with one unpaired electron (Ag); g ≈ 2.'),
    demos: [
      SceneDemo(
        [
          p('G', 'градиент на полето', 'field gradient', 'T/m', 1000, 100, 2000),
          p('L', 'дължина на магнита', 'magnet length', 'cm', 3.5, 1, 10, scale: .01),
          p('v', 'скорост на атомите', 'atom speed', 'm/s', 550, 200, 1000),
          p('D', 'разстояние до екрана', 'distance to the screen', 'cm', 10, 0, 50, scale: .01),
        ],
        [
          o('F', 'сила', 'force', 'N', (v) => K.muB * v['G']),
          o('a', 'ускорение', 'acceleration', 'm/s²', (v) => v['F'] / (107.8682 * K.u)),
          o('z', 'отклонение на екрана', 'deflection on the screen', 'm', (v) => v['a'] * v['L'] / sq(v['v']) * (v['L'] / 2 + v['D'])),
        ],
        (v) => [
          st('Сила върху атома', 'Force on the atom', r'F = μ_B G'),
          CalcStep(
            const Tx('Ускорение (Ag, 107,8682 u)', 'Acceleration (Ag, 107.8682 u)'),
            formula: r'a = \frac{F}{m}',
            vars: const {'m': 107.8682 * K.u},
            unit: 'm/s²',
          ),
          st(
            'Отклонение',
            'Deflection',
            r'z = \frac{a L}{v^2} (\frac{L}{2} + D)',
            'Класически бихме очаквали непрекъсната ивица, а се виждат две петна.',
            'Classically one would expect a continuous band, but two spots appear.',
          ),
        ],
        (s) {
          final z = 14 + 70 * clamp01(s['z'] / 2e-3);
          s.block(const Rect.fromLTRB(12, 135, 48, 165), C.orange, 'Ag');
          s.poly(
            const [Offset(110, 60), Offset(220, 60), Offset(220, 115), Offset(165, 128), Offset(110, 115)],
            C.red.withValues(alpha: .5),
            fill: true,
            close: true,
          );
          s.text('N', const Offset(165, 85), align: 0, bold: true, size: 16);
          s.poly(
            const [
              Offset(110, 172),
              Offset(140, 172),
              Offset(150, 185),
              Offset(180, 185),
              Offset(190, 172),
              Offset(220, 172),
              Offset(220, 240),
              Offset(110, 240),
            ],
            C.blue.withValues(alpha: .5),
            fill: true,
            close: true,
          );
          s.text('S', const Offset(165, 215), align: 0, bold: true, size: 16);
          s.rect(const Rect.fromLTRB(345, 40, 352, 260), C.steel, fill: true);
          double y(double x, double sg) =>
              150 -
              sg *
                  (x < 110
                      ? 0
                      : x < 220
                      ? z * .3 * sq((x - 110) / 110)
                      : z * (.3 + .7 * (x - 220) / 125));
          for (final sg in [1.0, -1.0]) {
            s.poly([for (var x = 48.0; x <= 345; x += 6) Offset(x, y(x, sg))], C.grid, w: 1);
            s.glow(Offset(345, y(345, sg)), 14, C.teal, .8);
            s.text(sg > 0 ? '↑ +½' : '↓ −½', Offset(360, y(345, sg)), c: C.teal, bold: true, size: 12);
          }
          for (var i = 0; i < 12; i++) {
            final x = 48 + (s.t * 80 + i * 25) % 297, k = ((s.t * 80 + i * 25) / 297).floor(), sg = rnd(k * 12 + i) > .5 ? 1.0 : -1.0;
            s.ball(Offset(x, y(x, sg)), 3.6, x < 110 ? C.dim : (sg > 0 ? C.orange : C.violet));
          }
          s.text(s.val('z'), const Offset(12, 24), c: C.yellow, bold: true, size: 14);
          s.text(s.val('F'), const Offset(12, 46), c: C.text);
          s.caption(tr('отклонението е увеличено за яснота', 'deflection enlarged for clarity'));
        },
      ),
    ],
  ),
  Entry(
    'qu.qubit',
    Cat.quantum,
    Level.advanced,
    const Tx('Кубит и сфера на Блох', 'Qubit and the Bloch sphere'),
    const Tx(
      'Кубитът е суперпозиция на 0 и 1. Състоянието му е точка върху сферата на Блох, а квантовите операции са завъртания.',
      'A qubit is a superposition of 0 and 1. Its state is a point on the Bloch sphere and quantum gates are rotations.',
    ),
    formula: r'\t{|ψ⟩} = \cos(\frac{θ}{2}) \t{|0⟩} + \e{iφ} \sin(\frac{θ}{2}) \t{|1⟩}',
    tags: 'квантов компютър адамар quantum computing hadamard gate',
    src: ['griffq:4', 'feyn:III-7'],
    cond: const Tx('Чисто състояние на изолиран кубит, без декохерентност.', 'Pure state of an isolated qubit, no decoherence.'),
    demos: [
      SceneDemo(
        [ang('θ', 'полярен ъгъл', 'polar angle', 60, 0, 180), ang('φ', 'фаза', 'phase', 45, 0, 360)],
        [
          o('P_0', 'вероятност за 0', 'probability of 0', '', (v) => sq(cos(v['θ'] / 2))),
          o('P_1', 'вероятност за 1', 'probability of 1', '', (v) => sq(sin(v['θ'] / 2))),
        ],
        (v) => [
          law('Състояние', 'State', r'\t{|ψ⟩ = α|0⟩ + β|1⟩}', '|α|² + |β|² = 1', '|α|² + |β|² = 1'),
          st('Вероятност за 0', 'Probability of 0', r'P_0 = \cos^2(\frac{θ}{2})'),
          st('Вероятност за 1', 'Probability of 1', r'P_1 = \sin^2(\frac{θ}{2})'),
          law(
            'Проверка',
            'Check',
            r'P_0 + P_1 = 1',
            'Фазата φ не променя тези вероятности, но влияе при следващи операции.',
            'The phase φ does not change these probabilities but matters in later operations.',
          ),
        ],
        (s) {
          const o0 = Offset(150, 150);
          const sc = 95.0;
          s.circle(o0, sc, C.blue.withValues(alpha: .1), fill: true);
          s.circle(o0, sc, C.blue.withValues(alpha: .6));
          for (final f in [
            (double a) => [cos(a), sin(a), 0.0],
            (double a) => [cos(a), 0.0, sin(a)],
          ]) {
            s.poly(
              [
                for (var i = 0; i <= 60; i++)
                  () {
                    final v = f(i * pi / 30);
                    return s.p3(v[0], v[1], v[2], o: o0, s: sc).$1;
                  }(),
              ],
              C.grid,
              w: 1,
            );
          }
          s.arrow3([0, 0, 0], [1.2, 0, 0], C.dim, label: 'x', o: o0, s: sc, w: 1.2);
          s.arrow3([0, 0, 0], [0, 1.2, 0], C.dim, label: 'y', o: o0, s: sc, w: 1.2);
          s.arrow3([0, 0, -1], [0, 0, 1.2], C.dim, o: o0, s: sc, w: 1.2);
          s.text('|0⟩', o0 + const Offset(8, -108), bold: true, c: C.teal);
          s.text('|1⟩', o0 + const Offset(8, 108), bold: true, c: C.orange);
          final th = s['θ'], ph = s['φ'] + .0;
          final v = [sin(th) * cos(ph), sin(th) * sin(ph), cos(th)];
          s.line3([0, 0, 0], [v[0], v[1], 0], C.yellow.withValues(alpha: .5), w: 1, o: o0, s: sc);
          s.line3([v[0], v[1], 0], v, C.yellow.withValues(alpha: .5), w: 1, o: o0, s: sc);
          s.arrow3([0, 0, 0], v, C.yellow, o: o0, s: sc, w: 3);
          s.glow(s.p3(v[0], v[1], v[2], o: o0, s: sc).$1, 12 + 3 * sin(s.t * 3), C.yellow, .8);
          for (final (i, k, c) in [(0, 'P_0', C.teal), (1, 'P_1', C.orange)]) {
            final x = 300 + i * 45.0;
            s.rect(Rect.fromLTRB(x, 60, x + 28, 230), C.bg2, fill: true);
            s.rect(Rect.fromLTRB(x, 230 - 170 * s[k], x + 28, 230), c, fill: true);
            s.text('P($i)', Offset(x + 14, 245), align: 0, c: c, bold: true);
            s.text('${fmt(s[k] * 100, 3)}%', Offset(x + 14, 48), align: 0, size: 10.5, c: c);
          }
          kind(s, const Tx('Математически модел', 'Mathematical model'));
        },
        is3d: true,
      ),
    ],
  ),
  Entry(
    'qu.measurement',
    Cat.quantum,
    Level.advanced,
    const Tx('Квантово измерване', 'Quantum measurement'),
    const Tx(
      'Едно измерване дава случаен резултат – 0 или 1. Едва при много еднакво подготвени кубити честотите се доближават до изчислените вероятности.',
      'A single measurement gives a random result, 0 or 1. Only over many identically prepared qubits do the frequencies approach the calculated probabilities.',
    ),
    formula: r'\t{P(k) = |⟨k|ψ⟩|²}',
    tags: 'борн вероятност колапс статистика born rule collapse statistics',
    src: ['griffq:1', 'griffq:3'],
    cond: const Tx('Проективно измерване в базис {0, 1}, идеален детектор.', 'Projective measurement in the {0, 1} basis, ideal detector.'),
    demos: [
      SceneDemo(
        [
          ang('θ', 'ъгъл на състоянието', 'state angle', 70, 0, 180),
          p('N', 'брой измервания', 'number of measurements', '', 200, 10, 1000, integer: true),
        ],
        [
          o('P_1', 'вероятност за 1', 'probability of 1', '', (v) => sq(sin(v['θ'] / 2))),
          o('n_1', 'очакван брой „1“', 'expected number of “1”', '', (v) => v['N'] * v['P_1']),
          o('σ_n', 'статистическо отклонение', 'statistical deviation', '', (v) => sqrt(v['N'] * v['P_1'] * (1 - v['P_1']))),
        ],
        (v) => [
          law('Правило на Борн', 'Born rule', r'\t{P(k) = |⟨k|ψ⟩|²}'),
          st('Вероятност за 1', 'Probability of 1', r'P_1 = \sin^2(\frac{θ}{2})'),
          st('Очакван брой', 'Expected count', r'n_1 = N P_1'),
          st(
            'Стандартно отклонение',
            'Standard deviation',
            r'σ_n = \sqrt{N P_1 (1 - P_1)}',
            'След измерването кубитът остава в измереното състояние.',
            'After the measurement the qubit stays in the measured state.',
          ),
        ],
        (s) {
          final N = s['N'].round(), run = (s.t / 10).floor(), k = math.min(N, (cyc(s.t, 10) / 8 * N).floor()), p1 = s['P_1'];
          var ones = 0;
          final hist = <(double, double)>[];
          for (var i = 0; i < k; i++) {
            if (rnd(i + run * 1009, 3) < p1) ones++;
            if (i % math.max(1, N ~/ 150) == 0) hist.add((i + 1.0, ones / (i + 1)));
          }
          final last = k > 0 && rnd(k - 1 + run * 1009, 3) < p1;
          s.ball(const Offset(50, 60), 16, C.yellow, 'ψ');
          s.arrow(const Offset(72, 60), const Offset(112, 60), C.dim);
          s.block(const Rect.fromLTRB(115, 38, 175, 82), C.steel, tr('уред', 'device'));
          s.arrow(const Offset(178, 60), const Offset(216, 60), C.dim);
          s.ball(const Offset(240, 60), 16, k == 0 ? C.dim : (last ? C.orange : C.teal), k == 0 ? '?' : (last ? '1' : '0'));
          s.text(tr('№ $k', 'no. $k'), const Offset(240, 90), align: 0, size: 10, c: C.dim);
          for (final (i, n, c) in [(0, k - ones, C.teal), (1, ones, C.orange)]) {
            final x = 295 + i * 48.0, f = k == 0 ? 0.0 : n / k;
            s.rect(Rect.fromLTRB(x, 110 - 80 * f, x + 34, 110), c, fill: true);
            s.line(Offset(x - 4, 110 - 80 * (i == 1 ? p1 : 1 - p1)), Offset(x + 38, 110 - 80 * (i == 1 ? p1 : 1 - p1)), C.yellow, 2);
            s.text('$i: $n', Offset(x + 17, 122), align: 0, c: c, bold: true);
          }
          final pl = s.plot(
            const Rect.fromLTWH(45, 155, 330, 95),
            0,
            N * 1.0,
            0,
            1,
            x: tr('брой измервания', 'measurements'),
            y: tr('дял на 1', 'fraction of 1'),
          );
          pl.hline(p1, C.yellow, 'P(1) = ${fmt(p1, 3)}');
          if (hist.length > 1) pl.pts(hist, C.orange, w: 1.6);
          s.text(
            tr('жълто – теория, стълбове – отброени резултати', 'yellow – theory, bars – counted results'),
            const Offset(200, 286),
            align: 0,
            size: 10,
            c: C.dim,
          );
        },
      ),
    ],
  ),
];

/// Извадка от |ψ_nl0|² в равнина през оста z (метод на отхвърлянето); координати в a₀.
List<(double, double)> sampleOrbital(int n, int l, int count) {
  final g = math.Random(7), rm = n * n * 2.0 + 8, out = <(double, double)>[];
  var mr = 0.0;
  for (var i = 1; i <= 400; i++) {
    mr = math.max(mr, sq(_rad(n, l, i * rm / 400) * i * rm / 400));
  }
  final ma = _ang(l, 1).clamp(l == 0 ? 0 : 1e-9, 10);
  while (out.length < count) {
    final r = g.nextDouble() * rm;
    if (g.nextDouble() * mr * 1.02 > sq(_rad(n, l, r) * r)) continue;
    final ct = 2 * g.nextDouble() - 1;
    if (g.nextDouble() * ma > _ang(l, ct)) continue;
    final st = sqrt(1 - ct * ct), ph = 2 * pi * g.nextDouble();
    out.add((r * st * cos(ph), -r * ct));
  }
  return out;
}
