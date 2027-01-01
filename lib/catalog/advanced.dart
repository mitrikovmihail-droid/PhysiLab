import 'dart:typed_data';
import 'dart:ui' show PointMode;
import 'dart:math' as math;

import 'dsl.dart';
import 'quantum.dart' show kind;

const _schem = Tx('Условна графика', 'Schematic graphic');

/// Собствена концентрация на Si (модел T^1,5 с Eg(T) по Варшни), 1/m³.
double niSi(double T) {
  final eg = egSi(T);
  return 1e6 * sqrt(2.86e19 * 3.10e19) * pow(T / 300, 1.5) * exp(-eg * K.e / (2 * K.kB * T));
}

double egSi(double T) => 1.17 - 4.73e-4 * T * T / (T + 636);

/// Параметри по Ходжкин–Хъксли (1952), 6,3 °C.
List<double> _hh(double t, List<double> y, double I, double dur) {
  final v = y[0], m = y[1], h = y[2], n = y[3];
  double f(double x) => x.abs() < 1e-7 ? 1 : x / (exp(x) - 1);
  final am = f(-(v + 40) / 10),
      bm = 4 * exp(-(v + 65) / 18),
      ah = .07 * exp(-(v + 65) / 20),
      bh = 1 / (1 + exp(-(v + 35) / 10)),
      an = .1 * f(-(v + 55) / 10),
      bn = .125 * exp(-(v + 65) / 80);
  final i = t > 5 && t < 5 + dur ? I : 0;
  return [
    i - 120 * m * m * m * h * (v - 50) - 36 * pow(n, 4) * (v + 77) - .3 * (v + 54.387),
    am * (1 - m) - bm * m,
    ah * (1 - h) - bh * h,
    an * (1 - n) - bn * n,
  ];
}

final advanced = <Entry>[
  Entry(
    'ad.crystal',
    Cat.advanced,
    Level.university,
    const Tx('Кристални решетки', 'Crystal lattices'),
    const Tx(
      'В кристалите атомите са подредени периодично. Видът на решетката определя плътността и запълването на пространството.',
      'In crystals atoms are arranged periodically. The lattice type determines density and packing.',
    ),
    formula: r'ρ = \frac{Z M}{N_A a^3}',
    tags: 'твърдо тяло кубична ОЦК СЦК запълване solid state bcc fcc packing',
    src: ['kittel:1', 'callister:3'],
    cond: const Tx('Идеален кубичен кристал с еднакви твърди сфери.', 'Ideal cubic crystal of identical hard spheres.'),
    demos: [
      SceneDemo(
        [
          p('k', 'решетка: 1 проста, 2 ОЦК, 3 СЦК', 'lattice: 1 simple, 2 bcc, 3 fcc', '', 3, 1, 3, integer: true),
          p('a', 'параметър на решетката', 'lattice constant', 'pm', 361.5, 250, 600, scale: 1e-12),
          p('M', 'моларна маса', 'molar mass', 'g/mol', 63.55, 10, 210, scale: 1e-3),
        ],
        [
          o('Z', 'атоми в клетката', 'atoms per cell', '', (v) => [1.0, 2.0, 4.0][v['k'].round() - 1]),
          o('r', 'радиус на атома', 'atomic radius', 'm', (v) => v['a'] * [.5, sqrt(3) / 4, sqrt(2) / 4][v['k'].round() - 1]),
          o('ρ', 'плътност', 'density', 'kg/m³', (v) => v['Z'] * v['M'] / (K.nA * pow(v['a'], 3))),
          o('η', 'запълване', 'packing factor', '', (v) => v['Z'] * 4 / 3 * pi * pow(v['r'] / v['a'], 3)),
        ],
        (v) => [
          law(
            const ['Проста кубична: 8·⅛ = 1 атом', 'Обемноцентрирана: 8·⅛ + 1 = 2 атома', 'Стенноцентрирана: 8·⅛ + 6·½ = 4 атома'][v['k'].round() -
                1],
            const ['Simple cubic: 8·⅛ = 1 atom', 'Body-centred: 8·⅛ + 1 = 2 atoms', 'Face-centred: 8·⅛ + 6·½ = 4 atoms'][v['k'].round() - 1],
            null,
          ),
          st(
            'Радиус на атома',
            'Atomic radius',
            [r'r = \frac{a}{2}', r'r = \frac{\sqrt{3} a}{4}', r'r = \frac{\sqrt{2} a}{4}'][v['k'].round() - 1],
            'Атомите се допират по най-гъстото направление.',
            'Atoms touch along the densest direction.',
          ),
          st('Плътност', 'Density', r'ρ = \frac{Z M}{N_A a^3}'),
          st('Коефициент на запълване', 'Packing factor', r'η = \frac{4 π Z r^3}{3 a^3}'),
        ],
        (s) {
          final k = s['k'].round(), w = s.t * .5, cw = cos(w), sw = sin(w);
          (double, double, double) rot(double x, double y, double z) => (x * cw - y * sw, x * sw + y * cw, z);
          final at = <(double, double, double, bool)>[
            for (final x in [-1.0, 1.0])
              for (final y in [-1.0, 1.0])
                for (final z in [-1.0, 1.0]) (x, y, z, false),
          ];
          if (k == 2) at.add((0, 0, 0, true));
          if (k == 3) at.addAll([(1, 0, 0, true), (-1, 0, 0, true), (0, 1, 0, true), (0, -1, 0, true), (0, 0, 1, true), (0, 0, -1, true)]);
          const o0 = Offset(150, 150);
          for (final (x, y, z, c) in at) {
            if (c) continue;
            for (final d in [(1, 0, 0), (0, 1, 0), (0, 0, 1)]) {
              if ((d.$1 == 1 && x < 0) || (d.$2 == 1 && y < 0) || (d.$3 == 1 && z < 0)) {
                final a = rot(x, y, z), b = rot(x + 2 * d.$1, y + 2 * d.$2, z + 2 * d.$3);
                s.line3([a.$1, a.$2, a.$3], [b.$1, b.$2, b.$3], C.dim, w: 1.2, o: o0, s: 62);
              }
            }
          }
          s.balls3(
            [
              for (final (x, y, z, c) in at)
                () {
                  final q = rot(x, y, z);
                  return (q.$1, q.$2, q.$3, 19.0, c ? C.orange : C.teal);
                }(),
            ],
            o: o0,
            s: 62,
          );
          s.text(
            [tr('проста кубична', 'simple cubic'), tr('ОЦК (Fe, W, Cr)', 'bcc (Fe, W, Cr)'), tr('СЦК (Cu, Al, Au)', 'fcc (Cu, Al, Au)')][k - 1],
            const Offset(12, 22),
            c: C.yellow,
            bold: true,
            size: 14,
          );
          s.text('ρ = ${fmt(s['ρ'], 4)} kg/m³', const Offset(388, 60), align: 1, c: C.teal, bold: true);
          s.text('η = ${fmt(s['η'] * 100, 3)} %', const Offset(388, 82), align: 1, c: C.orange, bold: true);
          s.text('Z = ${s['Z'].round()}', const Offset(388, 104), align: 1, bold: true);
          s.caption(tr('сферите са намалени, за да се вижда строежът', 'spheres are reduced to reveal the structure'));
        },
        is3d: true,
      ),
    ],
  ),
  Entry(
    'ad.bragg',
    Cat.advanced,
    Level.university,
    const Tx('Закон на Браг', 'Bragg’s law'),
    const Tx(
      'Рентгеновите лъчи се отразяват силно от кристал само под ъгли, при които вълните от съседните равнини се усилват.',
      'X-rays reflect strongly from a crystal only at angles where waves from neighbouring planes reinforce.',
    ),
    formula: r'2 d \sin θ = n λ',
    tags: 'дифракция рентген кристалография x-ray crystallography',
    src: ['kittel:2', 'up3:4'],
    cond: const Tx('Успоредни атомни равнини, монохроматичен сноп.', 'Parallel atomic planes, monochromatic beam.'),
    uses: const Tx('Определяне строежа на кристали, белтъци и ДНК.', 'Determining the structure of crystals, proteins and DNA.'),
    demos: [
      SceneDemo(
        [
          p('d', 'разстояние между равнините', 'plane spacing', 'pm', 282, 100, 500, scale: 1e-12),
          p('λ', 'дължина на вълната', 'wavelength', 'pm', 154, 50, 190, scale: 1e-12),
          ang('θ', 'ъгъл на падане към равнината', 'glancing angle', 15.9, 5, 60),
        ],
        [
          o('θ_1', 'ъгъл на първия максимум', 'first-maximum angle', '°', (v) => asin(v['λ'] / (2 * v['d']))),
          o('Δ', 'разлика в пътищата', 'path difference', 'm', (v) => 2 * v['d'] * sin(v['θ'])),
          o('n', 'порядък (не)цяло число', 'order (non-)integer', '', (v) => v['Δ'] / v['λ']),
        ],
        (v) => [
          st('Ъгъл на първия максимум', 'First-maximum angle', r'θ_1 = \arcsin(\frac{λ}{2 d})'),
          st('Разлика в пътищата', 'Path difference', r'Δ = 2 d \sin θ'),
          st('В дължини на вълната', 'In wavelengths', r'n = \frac{Δ}{λ}', 'Цяло n – усилване.', 'Integer n – reinforcement.'),
        ],
        (s) {
          final th = s['θ'], d = 56.0, wl = d * s['λ'] / s['d'], cx = 160.0;
          for (var j = 0; j < 3; j++) {
            for (var i = -5; i <= 5; i++) {
              s.ball(Offset(cx + i * 32.0, 130 + j * d), 5, C.steel);
            }
            s.line(Offset(2, 130 + j * d), Offset(322, 130 + j * d), C.grid, 1);
          }
          final din = Offset(cos(th), sin(th)), dout = Offset(cos(th), -sin(th));
          for (var j = 0; j < 2; j++) {
            final q = Offset(cx, 130 + j * d), ex = j * d * sin(th);
            const l = 128.0;
            List<Offset> wv(Offset o0, Offset dir, double s0) => [
              for (var i = 0; i <= 100; i++)
                () {
                  final x = (l + ex) * i / 100;
                  return o0 + dir * x + Offset(-dir.dy, dir.dx) * (6 * sin(2 * pi * ((s0 + x) / wl - s.t * 1.2)));
                }(),
            ];
            final c = j == 0 ? C.yellow : C.orange;
            s.poly(wv(q - din * (l + ex), din, 0), c, w: 1.8);
            s.poly(wv(q, dout, l + ex), c, w: 1.8);
          }
          s.angle(Offset(cx, 130), 38, pi - th, pi, 'θ');
          final I = sq(cos(pi * s['n'])), pl = s.plot(const Rect.fromLTWH(336, 150, 54, 90), 5, 60, 0, 1.05, x: 'θ, °', y: 'I');
          double inten(double x) {
            final f = pi * 2 * s['d'] * sin(rad(x)) / s['λ'], q = sin(f);
            return q.abs() < 1e-6 ? 1 : sq(sin(12 * f) / (12 * q));
          }

          pl.fn(inten, C.teal, n: 300, w: 1.2);
          pl.dot(deg(th), inten(deg(th)), C.yellow);
          s.text('n = ${fmt(s['n'], 3)}', const Offset(12, 20), c: I > .97 ? C.green : C.red, bold: true, size: 14);
          s.text(
            I > .97 ? tr('усилване', 'constructive') : tr('няма силно отражение', 'no strong reflection'),
            const Offset(100, 20),
            c: I > .97 ? C.green : C.dim,
            bold: true,
          );
          s.text('θ₁ = ${fmt(deg(s['θ_1']), 4)}°', const Offset(388, 20), align: 1, c: C.teal, bold: true, size: 13);
        },
      ),
    ],
  ),
  Entry(
    'ad.semiconductor',
    Cat.advanced,
    Level.university,
    const Tx('Полупроводници: зони и носители', 'Semiconductors: bands and carriers'),
    const Tx(
      'Топлината прехвърля електрони през забранената зона. Примесите многократно увеличават броя на носителите и проводимостта.',
      'Heat lifts electrons across the band gap. Doping greatly increases the number of carriers and the conductivity.',
    ),
    formula: r'n p = n_i^2',
    tags: 'силиций забранена зона легиране донор акцептор ферми silicon band gap doping donor acceptor fermi',
    src: ['sze:1', 'kittel:8'],
    cond: const Tx(
      'Силиций, пълна йонизация на донорите, невироден полупроводник. Подвижности при 300 K, мащабирани като T^(−2,4).',
      'Silicon, complete donor ionisation, non-degenerate. Mobilities at 300 K scaled as T^(−2.4).',
    ),
    limits: const Tx(
      'n_i по модел с Eg(T) на Варшни; при 300 K дава ≈ 1,0·10¹⁰ cm⁻³.',
      'n_i from a model with Varshni Eg(T); gives ≈ 1.0·10¹⁰ cm⁻³ at 300 K.',
    ),
    demos: [
      SceneDemo(
        [p('T', 'температура', 'temperature', 'K', 300, 200, 600), p('N_d', 'донори', 'donors', '1/cm³', 1e15, 1e10, 1e18, scale: 1e6, log: true)],
        [
          o('E_g', 'забранена зона', 'band gap', 'eV', (v) => egSi(v['T'])),
          o('n_i', 'собствена концентрация', 'intrinsic concentration', '1/m³', (v) => niSi(v['T'])),
          o('n', 'електрони', 'electrons', '1/m³', (v) => v['N_d'] / 2 + sqrt(sq(v['N_d'] / 2) + sq(v['n_i']))),
          o('p_h', 'дупки', 'holes', '1/m³', (v) => sq(v['n_i']) / v['n']),
          o('σ_e', 'проводимост', 'conductivity', 'S/m', (v) => K.e * (.135 * v['n'] + .048 * v['p_h']) * pow(v['T'] / 300, -2.4)),
        ],
        (v) => [
          st('Забранена зона (Варшни)', 'Band gap (Varshni)', r'E_g = 1.17 - \frac{4.73·10^{-4} T^2}{T + 636}'),
          st('Електрони', 'Electrons', r'n = \frac{N_d}{2} + \sqrt{\frac{N_d^2}{4} + n_i^2}'),
          st('Дупки', 'Holes', r'p_h = \frac{n_i^2}{n}', 'Закон за действие на масите.', 'Law of mass action.'),
          st('Проводимост', 'Conductivity', r'σ_e = e (0.135 n + 0.048 p_h) (\frac{T}{300})^{-2.4}'),
        ],
        (s) {
          const yc = 80.0, yv = 200.0;
          s.rect(const Rect.fromLTRB(20, 40, 230, yc), C.blue.withValues(alpha: .2), fill: true);
          s.rect(const Rect.fromLTRB(20, yv, 230, 250), C.violet.withValues(alpha: .25), fill: true);
          s.text(tr('зона на проводимост', 'conduction band'), const Offset(24, 30), size: 10, c: C.blue);
          s.text(tr('валентна зона', 'valence band'), const Offset(24, 262), size: 10, c: C.violet);
          s.dim(const Offset(40, yv), const Offset(40, yc), 'E_g = ${fmt(s['E_g'], 3)} eV');
          final nn = (3 + 3.2 * clamp01(log(s['n'] / 1e13) / log(1e11)) * 8).round(),
              np = (30 * clamp01(log(max(s['p_h'], 1e10) / 1e10) / log(1e12)) * 1).round();
          final nd = (14 * clampLog(s['N_d'], 1e16, 1e24)).round();
          for (var i = 0; i < nd; i++) {
            s.text('+', Offset(100 + i * 9.0, yc + 12), align: 0, c: C.orange, bold: true);
          }
          for (var i = 0; i < nn; i++) {
            s.ball(Offset(24 + (rnd(i, 1) * 200 + s.t * 24 * (1 + rnd(i, 3))) % 202, yc - 6 - 26 * sq(rnd(i, 2))), 3.4, C.blue);
          }
          for (var i = 0; i < np; i++) {
            s.circle(Offset(24 + (rnd(i, 4) * 200 + 1e4 - s.t * 10 * (1 + rnd(i, 3))) % 202, yv + 7 + 30 * sq(rnd(i, 5))), 3.4, C.violet, w: 1.6);
          }
          // Термична генерация: електрон прескача зоната.
          final u = cyc(s.t, 3) / 3, x = 120 + 90 * rnd((s.t / 3).floor());
          if (s['T'] > 250) s.ball(Offset(x, lerp(yv + 5, yc - 5, smooth(.2, .7, u))), 3.6, C.yellow);
          // Ниво на Ферми спрямо средата на зоната.
          final ef = K.kB * s['T'] / K.e * log(s['n'] / s['n_i']), y = (yc + yv) / 2 - ef / s['E_g'] * (yv - yc);
          s.line(Offset(20, y), Offset(230, y), C.yellow, 1.5, true);
          s.text('E_F', Offset(236, y), c: C.yellow, bold: true);
          final pl = s.plot(const Rect.fromLTWH(285, 60, 100, 130), 1.6, 5, 14, 26, x: '1000 / T', y: 'lg n, m⁻³');
          pl.fn((x) {
            final ni = niSi(1000 / x);
            return log(s['N_d'] / 2 + sqrt(sq(s['N_d'] / 2) + ni * ni)) / log(10);
          }, C.blue);
          pl.fn((x) => log(niSi(1000 / x)) / log(10), C.dim, w: 1.1);
          pl.dot(1000 / s['T'], log(s['n']) / log(10), C.yellow);
          s.text('n = ${fmt(s['n'] / 1e6, 3)} cm⁻³', const Offset(388, 222), align: 1, c: C.blue, bold: true);
          s.text('p = ${fmt(s['p_h'] / 1e6, 3)} cm⁻³', const Offset(388, 242), align: 1, c: C.violet, bold: true);
          s.text('σ = ${fmt(s['σ_e'], 3)} S/m', const Offset(388, 262), align: 1, c: C.teal, bold: true);
        },
      ),
    ],
  ),
  Entry(
    'ad.pn',
    Cat.advanced,
    Level.university,
    const Tx('PN преход', 'PN junction'),
    const Tx(
      'На границата между P и N област носителите дифундират и остава обеднен слой с вградено поле. Правото напрежение го стеснява, обратното го разширява.',
      'At the P–N boundary carriers diffuse, leaving a depletion layer with a built-in field. Forward bias narrows it, reverse bias widens it.',
    ),
    formula: r'U_{bi} = \frac{k_B T}{e} \ln \frac{N_a N_d}{n_i^2}',
    tags: 'диод обеднен слой вградено напрежение diode depletion built-in',
    src: ['sze:2'],
    cond: const Tx(
      'Рязък преход в силиций, приближение на обеднения слой, T = 300 K.',
      'Abrupt silicon junction, depletion approximation, T = 300 K.',
    ),
    uses: const Tx('Диоди, транзистори, слънчеви клетки, светодиоди.', 'Diodes, transistors, solar cells, LEDs.'),
    demos: [
      SceneDemo(
        [
          p('N_a', 'акцептори (P)', 'acceptors (P)', '1/cm³', 1e16, 1e14, 1e18, scale: 1e6, log: true),
          p('N_d', 'донори (N)', 'donors (N)', '1/cm³', 1e16, 1e14, 1e18, scale: 1e6, log: true),
          p('U', 'външно напрежение', 'applied voltage', 'V', 0, -20, .45),
        ],
        [
          o('U_bi', 'вградено напрежение', 'built-in voltage', 'V', (v) => K.kB * 300 / K.e * log(v['N_a'] * v['N_d'] / sq(niSi(300)))),
          o(
            'w',
            'ширина на обеднения слой',
            'depletion width',
            'm',
            (v) => sqrt(2 * 11.7 * K.eps0 / K.e * (1 / v['N_a'] + 1 / v['N_d']) * max(v['U_bi'] - v['U'], 0)),
          ),
          o('x_n', 'част в N областта', 'part in the N side', 'm', (v) => v['w'] * v['N_a'] / (v['N_a'] + v['N_d'])),
          o('E_m', 'максимално поле', 'maximum field', 'V/m', (v) => K.e * v['N_d'] * v['x_n'] / (11.7 * K.eps0)),
          o('C', 'бариерен капацитет', 'junction capacitance', 'F/m²', (v) => 11.7 * K.eps0 / v['w']),
        ],
        (v) => [
          CalcStep(
            const Tx('Вградено напрежение', 'Built-in voltage'),
            formula: r'U_{bi} = \frac{k_B·300}{e} \ln(\frac{N_a N_d}{n_i^2})',
            vars: {'n_i': niSi(300)},
            unit: 'V',
          ),
          st('Ширина на обеднения слой', 'Depletion width', r'w = \sqrt{\frac{2·11.7 ε_0}{e} (\frac{1}{N_a} + \frac{1}{N_d}) (U_{bi} - U)}'),
          st('Част в N областта', 'Part in the N side', r'x_n = w \frac{N_a}{N_a + N_d}'),
          st('Максимално поле', 'Maximum field', r'E_m = \frac{e N_d x_n}{11.7 ε_0}'),
          st('Капацитет на единица площ', 'Capacitance per unit area', r'C = \frac{11.7 ε_0}{w}'),
        ],
        (s) {
          final fr = s['N_a'] / (s['N_a'] + s['N_d']), w = 26 + 120 * sqrt(clamp01((s['U_bi'] - s['U']) / 21)), xn = w * fr, xp = w - xn;
          const r = Rect.fromLTRB(40, 50, 360, 130);
          s.rect(Rect.fromLTRB(40, 50, 200, 130), C.violet.withValues(alpha: .22), fill: true);
          s.rect(Rect.fromLTRB(200, 50, 360, 130), C.blue.withValues(alpha: .22), fill: true);
          s.rect(Rect.fromLTRB(200 - xp, 50, 200 + xn, 130), C.bg.withValues(alpha: .75), fill: true);
          s.rect(r, C.line);
          for (var i = 0; i < 5; i++) {
            for (var x = 200 - xp + 5; x < 198; x += 12) {
              s.text('−', Offset(x, 58 + i * 16), align: 0, c: C.violet, size: 11);
            }
            for (var x = 200 + xn - 5; x > 202; x -= 12) {
              s.text('+', Offset(x, 58 + i * 16), align: 0, c: C.orange, size: 11);
            }
          }
          final fwd = s['U'] > .05 ? clamp01(s['U'] / .45) : 0.0;
          for (var i = 0; i < 16; i++) {
            final wob = Offset(5 * sin(s.t * 3 + i * 2), 4 * cos(s.t * 2.6 + i));
            if (i < 16 * fwd * .5) {
              s.circle(Offset(45 + (s.t * 60 + i * 21) % 300, 58 + rnd(i, 2) * 64), 3.2, C.violet, w: 1.6);
              s.ball(Offset(355 - (s.t * 60 + i * 23) % 300, 58 + rnd(i, 3) * 64), 3.2, C.blue);
            } else {
              s.circle(Offset(lerp(48, 194 - xp, rnd(i, 1)), 60 + rnd(i, 2) * 60) + wob, 3.2, C.violet, w: 1.6);
              s.ball(Offset(lerp(206 + xn, 352, rnd(i, 4)), 60 + rnd(i, 5) * 60) + wob, 3.2, C.blue);
            }
          }
          s.text('P', const Offset(20, 90), size: 18, bold: true, c: C.violet);
          s.text('N', const Offset(368, 90), size: 18, bold: true, c: C.blue);
          s.arrow(Offset(200 + max(xn, 14), 142), Offset(200 - max(xp, 14), 142), C.yellow, label: 'E');
          s.text(s.val('U_bi'), const Offset(12, 22), c: C.yellow, bold: true, size: 13);
          s.text(s.val('w'), const Offset(388, 22), align: 1, c: C.teal, bold: true, size: 13);
          final a = s.plot(const Rect.fromLTWH(40, 172, 320, 34), 40, 360, -1.1, .05, y: 'E(x)');
          a.fn((x) => x < 200 - xp || x > 200 + xn ? 0 : (x < 200 ? -(x - 200 + xp) / xp : -(200 + xn - x) / xn), C.yellow, n: 300);
          final v = s['U_bi'] - s['U'],
              b = s.plot(
                const Rect.fromLTWH(40, 228, 320, 40),
                40,
                360,
                0,
                1.05,
                x: 'x',
                y: tr('потенциал, скок ${fmt(v, 3)} V', 'potential, step ${fmt(v, 3)} V'),
              );
          b.fn(
            (x) => x < 200 - xp ? 0 : (x > 200 + xn ? 1 : (x < 200 ? sq(x - 200 + xp) / xp / w : 1 - sq(200 + xn - x) / xn / w)),
            C.orange,
            n: 300,
          );
        },
      ),
    ],
  ),
  Entry(
    'ad.superconductivity',
    Cat.advanced,
    Level.university,
    const Tx('Свръхпроводимост', 'Superconductivity'),
    const Tx(
      'Под критичната температура съпротивлението изчезва, а магнитното поле се изтласква от материала (ефект на Майснер).',
      'Below the critical temperature the resistance vanishes and the magnetic field is expelled (Meissner effect).',
    ),
    formula: r'B_c(T) = B_{c0} (1 - \frac{T^2}{T_c^2})',
    tags: 'майснер критична температура meissner levitation mri',
    src: ['tinkham:1', 'kittel:10'],
    cond: const Tx('Свръхпроводник от I род; параболичен закон за критичното поле.', 'Type I superconductor; parabolic law for the critical field.'),
    uses: const Tx('Магнити за ЯМР, ускорители, SQUID.', 'MRI magnets, accelerators, SQUID.'),
    demos: [
      SceneDemo(
        [
          p('T_c', 'критична температура', 'critical temperature', 'K', 7.19, 1, 10),
          p('B_0', 'критично поле при 0 K', 'critical field at 0 K', 'mT', 80.3, 5, 200, scale: 1e-3),
          p('T', 'температура', 'temperature', 'K', 4.2, .1, 12),
          p('B', 'външно поле', 'applied field', 'mT', 20, 0, 200, scale: 1e-3),
        ],
        [
          o('B_c', 'критично поле', 'critical field', 'T', (v) => v['T'] < v['T_c'] ? v['B_0'] * (1 - sq(v['T'] / v['T_c'])) : 0),
          o('Δ', 'енергийна междина (БКШ, 0 K)', 'energy gap (BCS, 0 K)', 'J', (v) => 1.7638769888620456 * K.kB * v['T_c']),
        ],
        (v) => [
          if (v['T'] < v['T_c'])
            st(
              'Критично поле',
              'Critical field',
              r'B_c = B_0 (1 - \frac{T^2}{T_c^2})',
              v['B'] < v['B_c'] ? 'Полето е под критичното – материалът е свръхпроводящ.' : 'Полето е над критичното – свръхпроводимостта изчезва.',
              v['B'] < v['B_c']
                  ? 'The field is below critical – superconducting.'
                  : 'The field exceeds the critical value – superconductivity is destroyed.',
            )
          else
            law('Нормално състояние', 'Normal state', r'T ≥ T_c', 'Материалът е обикновен проводник.', 'The material is an ordinary conductor.'),
          st(
            'Енергийна междина по теорията БКШ',
            'BCS energy gap',
            r'Δ = 1.7638769888620456 k_B T_c',
            'При слабо свързване множителят е π/exp(γ), където γ е константата на Ойлер–Маскерони.',
            'In weak coupling the factor is π/exp(γ), where γ is the Euler–Mascheroni constant.',
          ),
        ],
        (s) {
          final sc = s['T'] < s['T_c'] && s['B'] < s['B_c'];
          const c = Offset(110, 140);
          const R = 40.0;
          // Обтичане на цилиндър от полето: потокова функция ψ = x(1 − R²/r²).
          for (var i = -6; i <= 6; i++) {
            if (s['B'] <= 0) break;
            final x0 = i * 15.0 + 7.5, pts = <Offset>[];
            for (var j = 0; j <= 60; j++) {
              final y = -115 + 230 * j / 60;
              if (!sc) {
                pts.add(c + Offset(x0, y));
              } else {
                pts.add(
                  c +
                      Offset(
                        bisect(
                              (x) => x * (1 - R * R / (x * x + y * y)) - x0.abs(),
                              y.abs() >= R ? x0.abs() : max(x0.abs(), sqrt(R * R - y * y)),
                              x0.abs() + R * 1.5,
                            ) *
                            x0.sign,
                        y,
                      ),
                );
              }
            }
            s.poly(pts, C.blue.withValues(alpha: .7), w: 1.3);
            final m = pts[(60 - (s.t * 14 + i * 7).floor() % 60)];
            s.circle(m, 2.6, C.blue, fill: true);
          }
          s.circle(c, R, sc ? C.teal : C.steel, fill: true);
          s.circle(c, R, C.line);
          s.text(sc ? 'R = 0' : 'R > 0', c, align: 0, bold: true, size: 13);
          s.text(
            sc ? tr('свръхпроводящо', 'superconducting') : tr('нормално', 'normal'),
            const Offset(110, 276),
            align: 0,
            bold: true,
            c: sc ? C.teal : C.red,
            size: 13,
          );
          final pl = s.plot(const Rect.fromLTWH(240, 40, 145, 100), 0, 12, 0, max(s['B_0'], s['B']) * 1.1e3, x: 'T, K', y: 'B, mT');
          double bc(double t) => t < s['T_c'] ? s['B_0'] * 1e3 * (1 - sq(t / s['T_c'])) : 0;
          pl.area(bc, 0, s['T_c'], C.teal.withValues(alpha: .25));
          pl.fn(bc, C.teal);
          pl.dot(s['T'], s['B'] * 1e3, C.yellow, guides: true);
          final q = s.plot(const Rect.fromLTWH(240, 180, 145, 70), 0, 12, 0, 1.1, x: 'T, K', y: tr('R (отн.)', 'R (rel.)'));
          q.fn((t) => t < s['T_c'] && s['B'] * 1e3 < bc(t) ? 0 : .55 + .03 * t, C.orange, n: 300);
          q.dot(s['T'], sc ? 0 : .55 + .03 * s['T'], C.yellow);
          s.text('B_c = ${fq(s['B_c'], 'T', 3)}', const Offset(388, 20), align: 1, c: C.teal, bold: true, size: 13);
        },
      ),
    ],
  ),
  Entry(
    'ad.plasma',
    Cat.advanced,
    Level.advanced,
    const Tx('Плазма', 'Plasma'),
    const Tx(
      'Йонизиран газ, в който електроните трептят общо около йоните и екранират електрични заряди на малко разстояние.',
      'An ionised gas whose electrons oscillate collectively about the ions and screen electric charges over a short distance.',
    ),
    formula: r'ω_p = \sqrt{\frac{n_e e^2}{ε_0 m_e}}',
    tags: 'дебай плазмена честота йоносфера debye frequency ionosphere',
    src: ['chen:1', 'chen:4'],
    cond: const Tx('Квазинеутрална, слабо свързана плазма; студени неподвижни йони.', 'Quasi-neutral, weakly coupled plasma; cold immobile ions.'),
    uses: const Tx('Радиовръзка през йоносферата, термоядрен синтез, осветление.', 'Radio via the ionosphere, fusion, lighting.'),
    demos: [
      SceneDemo(
        [
          p('n_e', 'електронна концентрация', 'electron density', '1/m³', 1e12, 1e10, 1e20, log: true),
          p('T', 'електронна температура', 'electron temperature', 'K', 1000, 300, 1e8, log: true),
        ],
        [
          o('f_p', 'плазмена честота', 'plasma frequency', 'Hz', (v) => sqrt(v['n_e'] * K.e * K.e / (K.eps0 * K.me)) / (2 * pi)),
          o('λ_D', 'дебаева дължина', 'Debye length', 'm', (v) => sqrt(K.eps0 * K.kB * v['T'] / (v['n_e'] * K.e * K.e))),
          o('N_D', 'частици в дебаевата сфера', 'particles in the Debye sphere', '', (v) => 4 / 3 * pi * pow(v['λ_D'], 3) * v['n_e']),
        ],
        (v) => [
          st(
            'Плазмена честота',
            'Plasma frequency',
            r'f_p = \frac{1}{2π} \sqrt{\frac{n_e e^2}{ε_0 m_e}}',
            'Радиовълни с по-ниска честота се отражават.',
            'Radio waves below this frequency are reflected.',
          ),
          st('Дебаева дължина', 'Debye length', r'λ_D = \sqrt{\frac{ε_0 k_B T}{n_e e^2}}'),
          st(
            'Частици в дебаевата сфера',
            'Particles in the Debye sphere',
            r'N_D = \frac{4}{3} π λ_D^3 n_e',
            v['N_D'] > 1 ? 'N_D ≫ 1 – истинска плазма с общо поведение.' : 'N_D е малко – моделът не е приложим.',
            v['N_D'] > 1 ? 'N_D ≫ 1 – a true plasma with collective behaviour.' : 'N_D is small – the model does not apply.',
          ),
        ],
        (s) {
          final d = 11 * sin(s.t * 3);
          for (var i = 0; i < 9; i++) {
            for (var j = 0; j < 6; j++) {
              final q = Offset(36 + i * 24.0, 60 + j * 26.0);
              s.ball(q, 5, C.red, '+');
              s.circle(q + Offset(d + 12 + 3 * sin(i * 3.0 + j), 9 + 3 * cos(j * 2.0 + i)), 3, C.blue, fill: true);
            }
          }
          s.vec(const Offset(130, 226), d * 4, 0, C.yellow, label: 'E');
          s.text('f_p = ${fq(s['f_p'], 'Hz', 3)}', const Offset(12, 22), c: C.yellow, bold: true, size: 14);
          final pl = s.plot(const Rect.fromLTWH(275, 60, 112, 120), .05, 5, 0, 3, x: 'r / λ_D', y: 'φ');
          pl.fn((r) => min(3, 1 / r), C.dim, w: 1.2);
          pl.fn((r) => min(3, exp(-r) / r), C.teal);
          pl.vline(1, C.orange, 'λ_D');
          s.text('λ_D = ${fq(s['λ_D'], 'm', 3)}', const Offset(388, 22), align: 1, c: C.orange, bold: true, size: 13);
          s.text(
            tr('сиво: свободен заряд, зелено: екраниран', 'grey: bare charge, green: screened'),
            const Offset(388, 212),
            align: 1,
            size: 9.5,
            c: C.dim,
          );
          s.text('N_D = ${fmt(s['N_D'], 3)}', const Offset(388, 240), align: 1, c: C.teal, bold: true);
          kind(s, _schem);
        },
      ),
    ],
  ),
  Entry(
    'ad.statistics',
    Cat.advanced,
    Level.advanced,
    const Tx('Статистическа механика: разпределения', 'Statistical mechanics: distributions'),
    const Tx(
      'Вероятността едно състояние да е заето зависи от енергията и вида на частиците: класически, фермиони или бозони.',
      'The probability that a state is occupied depends on energy and on the kind of particles: classical, fermions or bosons.',
    ),
    formula: r'f = \frac{1}{\e{(E-μ)/k_B T} ± 1}',
    tags: 'ферми дирак бозе айнщайн болцман fermi dirac bose einstein boltzmann entropy',
    src: ['kittel:6', 'up3:9'],
    cond: const Tx('Топлинно равновесие, невзаимодействащи частици.', 'Thermal equilibrium, non-interacting particles.'),
    demos: [
      SceneDemo(
        [
          p('T', 'температура', 'temperature', 'K', 300, 10, 3000),
          p('E', 'енергия над химичния потенциал', 'energy above the chemical potential', 'meV', 50, 1, 300, scale: 1e-3 * K.e),
        ],
        [
          o('x', 'отношение E/kT', 'ratio E/kT', '', (v) => v['E'] / (K.kB * v['T'])),
          o('f_F', 'Ферми–Дирак', 'Fermi–Dirac', '', (v) => 1 / (exp(v['x']) + 1)),
          o('f_M', 'Болцман', 'Boltzmann', '', (v) => exp(-v['x'])),
          o('f_B', 'Бозе–Айнщайн', 'Bose–Einstein', '', (v) => 1 / (exp(v['x']) - 1)),
        ],
        (v) => [
          st('Относителна енергия', 'Relative energy', r'x = \frac{E}{k_B T}'),
          st(
            'Ферми–Дирак (електрони)',
            'Fermi–Dirac (electrons)',
            r'f_F = \frac{1}{\e{x} + 1}',
            'Никога не надхвърля 1 – принцип на Паули.',
            'Never exceeds 1 – the Pauli principle.',
          ),
          st('Болцман (класически)', 'Boltzmann (classical)', r'f_M = \e{-x}'),
          st('Бозе–Айнщайн (фотони)', 'Bose–Einstein (photons)', r'f_B = \frac{1}{\e{x} - 1}', 'Може да е по-голямо от 1.', 'May exceed 1.'),
        ],
        (s) {
          final kt = K.kB * s['T'] / K.e * 1e3;
          final pl = s.plot(const Rect.fromLTWH(40, 40, 240, 215), -150, 300, 0, 2, x: 'E − μ, meV', y: 'f');
          pl.fn((e) => 1 / (exp(e / kt) + 1), C.teal, w: 2.4, n: 300);
          pl.fn((e) => min(2, exp(-e / kt)), C.dim, n: 300);
          pl.fn((e) => e <= 0 ? 2 : min(2, 1 / (exp(e / kt) - 1)), C.orange, n: 300, from: .5);
          pl.dot(s['E'] / K.e * 1e3, s['f_F'], C.yellow, guides: true);
          s.text(tr('Ферми–Дирак', 'Fermi–Dirac'), const Offset(150, 55), c: C.teal, bold: true);
          s.text(tr('Бозе–Айнщайн', 'Bose–Einstein'), const Offset(150, 73), c: C.orange, bold: true);
          s.text(tr('Болцман', 'Boltzmann'), const Offset(150, 91), c: C.dim, bold: true);
          // Нива, заети от фермиони според вероятността.
          for (var i = 0; i < 12; i++) {
            final e = -137.5 + i * 37.5, y = 255 - (e + 150) / 450 * 215;
            s.line(Offset(305, y), Offset(385, y), C.grid);
            for (var k = 0; k < 4; k++) {
              final f = 1 / (exp(e / kt) + 1);
              if (rnd(i * 4 + k, (s.t * 1.5 + rnd(i * 4 + k)).floor()) < f) s.ball(Offset(315 + k * 20.0, y), 4.5, C.blue);
            }
          }
          s.text('kT = ${fmt(kt, 3)} meV', const Offset(388, 20), align: 1, c: C.yellow, bold: true, size: 13);
          s.caption(tr('вдясно: случайно заемане на нива от електрони', 'right: random occupation of levels by electrons'));
        },
      ),
    ],
  ),
  Entry(
    'ad.materials',
    Cat.advanced,
    Level.school,
    const Tx('Физика на материалите: деформация', 'Physics of materials: deformation'),
    const Tx(
      'При малки натоварвания материалът се връща в изходна форма. След границата на провлачане деформацията остава.',
      'Under small loads a material returns to its original shape. Beyond the yield point the deformation is permanent.',
    ),
    formula: r'σ_m = E ε',
    tags: 'юнг хук опън провлачане young stress strain yield tensile',
    src: ['callister:6', 'up1:12'],
    cond: const Tx(
      'Едноосен опън. Еластичната част е по Хук, пластичната – опростен степенен закон.',
      'Uniaxial tension. The elastic part follows Hooke, the plastic part a simplified power law.',
    ),
    demos: [
      SceneDemo(
        [
          p('F', 'сила', 'force', 'kN', 15, 0, 40, scale: 1e3),
          p('d', 'диаметър на пръта', 'rod diameter', 'mm', 10, 6, 20, scale: 1e-3),
          p('L', 'дължина', 'length', 'm', 1, .1, 3),
          p('E', 'модул на Юнг', 'Young’s modulus', 'GPa', 200, 60, 420, scale: 1e9),
          p('σ_y', 'граница на провлачане', 'yield strength', 'MPa', 250, 50, 900, scale: 1e6),
        ],
        [
          o('S', 'сечение', 'cross-section', 'm²', (v) => pi * sq(v['d']) / 4),
          o('σ_m', 'механично напрежение', 'stress', 'Pa', (v) => v['F'] / v['S']),
          o('ε', 'относително удължение (еластично)', 'elastic strain', '', (v) => v['σ_m'] / v['E']),
          o('ΔL', 'удължение (еластично)', 'elastic elongation', 'm', (v) => v['ε'] * v['L']),
          o('n', 'запас спрямо провлачане', 'safety factor vs yield', '', (v) => v['σ_m'] == 0 ? double.infinity : v['σ_y'] / v['σ_m']),
        ],
        (v) => [
          st('Сечение', 'Cross-section', r'S = \frac{π d^2}{4}'),
          st('Напрежение', 'Stress', r'σ_m = \frac{F}{S}'),
          st('Относително удължение', 'Strain', r'ε = \frac{σ_m}{E}'),
          st(
            'Удължение',
            'Elongation',
            r'ΔL = ε L',
            v['σ_m'] > v['σ_y']
                ? 'Напрежението е над границата на провлачане – реалното удължение е по-голямо и остава.'
                : 'Деформацията е обратима.',
            v['σ_m'] > v['σ_y']
                ? 'The stress exceeds the yield strength – the real elongation is larger and permanent.'
                : 'The deformation is reversible.',
          ),
        ],
        (s) {
          final u = .5 - .5 * cos(s.t * 1.2), sm = s['σ_m'] * u, sy = s['σ_y'], ey = sy / s['E'];
          double strain(double g) => g <= sy ? g / s['E'] : ey + 30 * ey * sq((g - sy) / (sy * .6));
          final x = min(60, 16 * strain(sm) / ey), w = s['d'] * 1e3 * 1.3;
          s.block(const Rect.fromLTRB(20, 60, 36, 140), C.steel);
          final neck = sm > sy ? w * .18 * clamp01((sm - sy) / sy * 2) : 0.0;
          s.poly(
            [
              Offset(36, 100 - w / 2),
              Offset(110 + x / 2, 100 - w / 2 + neck),
              Offset(190 + x, 100 - w / 2),
              Offset(190 + x, 100 + w / 2),
              Offset(110 + x / 2, 100 + w / 2 - neck),
              Offset(36, 100 + w / 2),
            ],
            sm > sy ? C.red : C.orange,
            fill: true,
            close: true,
          );
          for (var i = 0; i < 8; i++) {
            final q = 48 + i * (142 + x) / 8;
            s.line(Offset(q, 100 - w / 2 + 2), Offset(q, 100 + w / 2 - 2), C.bg.withValues(alpha: .4), 1);
          }
          s.vec(Offset(194 + x, 100), 20 + 40 * u, 0, C.yellow, label: 'F');
          final top = sy * 1.7,
              em = strain(top),
              pl = s.plot(const Rect.fromLTWH(50, 170, 330, 90), 0, em * 100, 0, top / 1e6, x: 'ε, %', y: 'σ, MPa');
          final pts = [for (var i = 0; i <= 80; i++) (strain(top * i / 80) * 100, top * i / 80 / 1e6)];
          pl.pts(pts, C.teal, w: 2.2);
          pl.hline(sy / 1e6, C.red, tr('провлачане', 'yield'));
          if (sm < top) pl.dot(strain(sm) * 100, sm / 1e6, C.yellow, guides: true);
          s.text('σ = ${fq(s['σ_m'], 'Pa', 3)}', const Offset(388, 20), align: 1, c: s['σ_m'] > sy ? C.red : C.teal, bold: true, size: 13);
          s.text('ΔL = ${fq(s['ΔL'], 'm', 3)}', const Offset(388, 42), align: 1, bold: true);
          s.text(
            s['σ_m'] > sy ? tr('пластична деформация', 'plastic deformation') : tr('еластична деформация', 'elastic deformation'),
            const Offset(12, 24),
            bold: true,
            c: s['σ_m'] > sy ? C.red : C.green,
          );
        },
      ),
    ],
  ),
  Entry(
    'ad.nano',
    Cat.advanced,
    Level.advanced,
    const Tx('Нанотехнологии: квантови точки', 'Nanotechnology: quantum dots'),
    const Tx(
      'В кристалче от няколко нанометра електроните са затворени като в яма. По-малката точка свети с по-къса дължина на вълната.',
      'In a crystal of a few nanometres electrons are confined as in a well. A smaller dot glows at a shorter wavelength.',
    ),
    formula: r'E = E_g + \frac{ħ^2 π^2}{2 r^2}(\frac{1}{m_e^*} + \frac{1}{m_h^*}) - \frac{1.8 e^2}{4 π ε_0 ε r}',
    tags: 'квантова точка брюс qled brus',
    src: ['kittel:18'],
    cond: const Tx(
      'Модел на Брюс за CdSe: Eg = 1,74 eV; mₑ* = 0,13 m; mₕ* = 0,45 m; ε = 10,6.',
      'Brus model for CdSe: Eg = 1.74 eV; mₑ* = 0.13 m; mₕ* = 0.45 m; ε = 10.6.',
    ),
    limits: const Tx('За радиуси под около 2 nm моделът надценява енергията.', 'For radii below about 2 nm the model overestimates the energy.'),
    uses: const Tx('Дисплеи, биологични маркери.', 'Displays, biological markers.'),
    demos: [
      SceneDemo(
        [p('r', 'радиус', 'radius', 'nm', 3, 2, 6, scale: 1e-9)],
        [
          o('E_c', 'енергия на затваряне', 'confinement energy', 'J', (v) => sq(K.hbar * pi / v['r']) / (2 * K.me) * (1 / .13 + 1 / .45)),
          o('E_q', 'кулонова поправка', 'Coulomb correction', 'J', (v) => 1.8 * sq(K.e) / (4 * pi * K.eps0 * 10.6 * v['r'])),
          o('E', 'енергия на фотона', 'photon energy', 'eV', (v) => 1.74 + (v['E_c'] - v['E_q']) / K.e),
          o('λ', 'дължина на вълната', 'wavelength', 'm', (v) => K.h * K.c / (v['E'] * K.e)),
          o('N_a', 'дял на атомите по повърхността (≈)', 'fraction of surface atoms (≈)', '', (v) => 1.0 - pow(1 - .3e-9 / v['r'], 3)),
        ],
        (v) => [
          st('Енергия на затваряне', 'Confinement energy', r'E_c = \frac{ħ^2 π^2}{2 m_e r^2} (\frac{1}{0.13} + \frac{1}{0.45})'),
          st('Кулонова поправка', 'Coulomb correction', r'E_q = \frac{1.8 e^2}{4 π ε_0·10.6 r}'),
          st('Енергия на фотона', 'Photon energy', r'E = 1.74 + \frac{E_c - E_q}{e}', 'в eV', 'in eV'),
          st('Дължина на вълната', 'Wavelength', r'λ = \frac{h c}{E e}'),
        ],
        (s) {
          double lam(double r) =>
              K.h * K.c / (1.74 * K.e + sq(K.hbar * pi / r) / (2 * K.me) * (1 / .13 + 1 / .45) - 1.8 * sq(K.e) / (4 * pi * K.eps0 * 10.6 * r)) * 1e9;
          final nm = s['λ'] * 1e9, c = wavelengthColor(nm), R = s['r'] * 1e9 * 13;
          s.glow(const Offset(105, 125), R * 1.8 + 5 * sin(s.t * 3), c, .7);
          for (var i = -8; i <= 8; i++) {
            for (var j = -8; j <= 8; j++) {
              final q = Offset(i * 9.0 + (j.isOdd ? 4.5 : 0), j * 8.0);
              if (q.distance < R - 2) s.circle(const Offset(105, 125) + q, 3.4, (i + j).isEven ? c : C.steel, fill: true);
            }
          }
          s.dim(Offset(105, 135 + R), Offset(105 + R, 135 + R), 'r');
          for (var i = 0; i < 5; i++) {
            final d = 24 + i * 26.0, r = [2.0, 2.4, 3.0, 4.0, 5.5][i], q = wavelengthColor(lam(r * 1e-9));
            s.rect(Rect.fromLTWH(215 + d, 190, 18, 50), q.withValues(alpha: .7 + .2 * sin(s.t * 2 + i)), fill: true, round: 6);
            s.text(fmt(r, 2), Offset(224 + d, 250), align: 0, size: 9.5, c: C.dim);
          }
          s.text('r, nm', const Offset(388, 266), align: 1, size: 9.5, c: C.dim);
          final pl = s.plot(const Rect.fromLTWH(240, 55, 145, 100), 2, 6, 380, 720, x: 'r, nm', y: 'λ, nm');
          pl.fn((r) => lam(r * 1e-9), C.teal);
          pl.dot(s['r'] * 1e9, nm, c, guides: true);
          s.text('λ = ${fmt(nm, 3)} nm', const Offset(12, 22), c: c, bold: true, size: 15);
          s.text('E = ${fmt(s['E'], 3)} eV', const Offset(388, 22), align: 1, c: C.yellow, bold: true, size: 13);
        },
      ),
    ],
  ),
  Entry(
    'ad.geo',
    Cat.advanced,
    Level.university,
    const Tx('Геофизика: сеизмични вълни', 'Geophysics: seismic waves'),
    const Tx(
      'При земетресение надлъжните P-вълни пристигат първи, а напречните S-вълни – след тях. По закъснението се намира разстоянието до огнището.',
      'In an earthquake the longitudinal P waves arrive first and the transverse S waves later. The delay gives the distance to the source.',
    ),
    formula: r'd = \frac{Δt}{\frac{1}{v_S} - \frac{1}{v_P}}',
    tags: 'земетресение епицентър магнитуд earthquake epicentre magnitude seismograph',
    src: ['up1:16', 'feyn:II-39'],
    cond: const Tx(
      'Еднородна среда, прави лъчи – приблизително за местни трусове.',
      'Homogeneous medium, straight rays – approximate for local earthquakes.',
    ),
    demos: [
      SceneDemo(
        [
          p('G', 'модул на срязване', 'shear modulus', 'GPa', 32, 10, 80, scale: 1e9),
          p('B', 'модул на свиване', 'bulk modulus', 'GPa', 53, 20, 150, scale: 1e9),
          p('ρ', 'плътност', 'density', 'kg/m³', 2700, 2000, 3500),
          p('d', 'разстояние', 'distance', 'km', 120, 10, 500, scale: 1e3),
          p('M', 'магнитуд', 'magnitude', '', 5, 2, 9),
        ],
        [
          o('v_P', 'скорост на P', 'P speed', 'm/s', (v) => sqrt((v['B'] + 4 / 3 * v['G']) / v['ρ'])),
          o('v_S', 'скорост на S', 'S speed', 'm/s', (v) => sqrt(v['G'] / v['ρ'])),
          o('Δt', 'закъснение на S', 'S delay', 's', (v) => v['d'] / v['v_S'] - v['d'] / v['v_P']),
          o('E', 'излъчена енергия (Гутенберг–Рихтер)', 'radiated energy (Gutenberg–Richter)', 'J', (v) => pow(10, 4.8 + 1.5 * v['M']) * 1.0),
        ],
        (v) => [
          st('Скорост на P-вълните', 'P-wave speed', r'v_P = \sqrt{\frac{B + \frac{4}{3} G}{ρ}}'),
          st(
            'Скорост на S-вълните',
            'S-wave speed',
            r'v_S = \sqrt{\frac{G}{ρ}}',
            'S-вълни не минават през течности.',
            'S waves do not travel through liquids.',
          ),
          st('Закъснение', 'Delay', r'Δt = \frac{d}{v_S} - \frac{d}{v_P}', null, null, 1e-5),
          st(
            'Енергия',
            'Energy',
            r'E = 10^{4.8 + 1.5 M}',
            'Всяка единица магнитуд – около 32 пъти повече енергия.',
            'Each unit of magnitude is about 32 times more energy.',
          ),
        ],
        (s) {
          final tP = s['d'] / s['v_P'], tS = s['d'] / s['v_S'], T = tS * 1.35, t = cyc(s.t, 8) / 8 * T;
          const src = Offset(60, 110), sta = Offset(330, 40);
          s.rect(const Rect.fromLTRB(0, 52, 400, 165), C.orange.withValues(alpha: .13), fill: true);
          s.line(const Offset(0, 52), const Offset(400, 52), C.green, 3);
          final D = (sta - src).distance;
          s.canvas.save();
          s.canvas.clipRect(const Rect.fromLTRB(0, 52, 400, 165));
          s.circle(src, D * t / tP, C.teal, w: 2.5);
          s.circle(src, D * t / tS, C.red, w: 2.5);
          s.canvas.restore();
          s.glow(src, 16, C.yellow, .9);
          s.block(Rect.fromCenter(center: sta, width: 20, height: 22), C.steel);
          s.text(tr('станция', 'station'), sta + const Offset(0, -18), align: 0, size: 10, c: C.dim);
          s.text(tr('огнище', 'focus'), src + const Offset(0, 22), align: 0, size: 10, c: C.dim);
          final pl = s.plot(const Rect.fromLTWH(40, 190, 340, 66), 0, T, -1.1, 1.1, x: 't, s', y: tr('сеизмограма', 'seismogram'));
          double sig(double q) => q < tP
              ? 0
              : (.35 * exp(-(q - tP) / (T * .1)) * sin(60 * (q - tP) / T * 2) +
                    (q < tS ? 0 : .95 * exp(-(q - tS) / (T * .12)) * sin(40 * (q - tS) / T * 2)));
          pl.fn(sig, C.yellow, n: 500, w: 1.4, to: t);
          pl.vline(tP, C.teal, 'P');
          pl.vline(tS, C.red, 'S');
          s.text('Δt = ${fmt(s['Δt'], 3)} s', const Offset(12, 20), c: C.yellow, bold: true, size: 14);
          s.text('v_P = ${fmt(s['v_P'] / 1000, 3)} km/s', const Offset(12, 278), c: C.teal, bold: true);
          s.text('v_S = ${fmt(s['v_S'] / 1000, 3)} km/s', const Offset(388, 278), align: 1, c: C.red, bold: true);
        },
      ),
    ],
  ),
  Entry(
    'ad.atmosphere',
    Cat.advanced,
    Level.university,
    const Tx('Атмосферна физика: сила на Кориолис', 'Atmospheric physics: Coriolis force'),
    const Tx(
      'Заради въртенето на Земята движещият се въздух се отклонява – надясно в Северното полукълбо и наляво в Южното. Така се завъртат циклоните.',
      'Because the Earth rotates, moving air is deflected – to the right in the Northern Hemisphere and to the left in the Southern. This is how cyclones spin.',
    ),
    formula: r'a_K = 2 Ω v \sin φ',
    tags: 'циклон вятър геострофичен coriolis cyclone geostrophic wind',
    src: ['up1:6', 'usstd'],
    cond: const Tx('Хоризонтално движение; геострофичен вятър без триене.', 'Horizontal motion; frictionless geostrophic wind.'),
    demos: [
      SceneDemo(
        [
          ang('φ', 'географска ширина (− юг)', 'latitude (− south)', 45, -90, 90),
          p('v', 'скорост', 'speed', 'm/s', 20, 1, 60),
          p('G', 'градиент на налягането', 'pressure gradient', 'Pa/km', 1.5, .2, 5, scale: 1e-3),
        ],
        [
          o('f', 'параметър на Кориолис', 'Coriolis parameter', '1/s', (v) => 2 * 7.292115e-5 * sin(v['φ'])),
          o('a_K', 'ускорение', 'acceleration', 'm/s²', (v) => v['f'].abs() * v['v']),
          o('v_g', 'геострофичен вятър', 'geostrophic wind', 'm/s', (v) => v['f'].abs() < 1e-6 ? double.infinity : v['G'] / (1.225 * v['f'].abs())),
          o('R', 'радиус на инерционния кръг', 'inertial-circle radius', 'm', (v) => v['f'].abs() < 1e-6 ? double.infinity : v['v'] / v['f'].abs()),
        ],
        (v) => [
          CalcStep(const Tx('Параметър на Кориолис', 'Coriolis parameter'), formula: r'f = 2 Ω \sin φ', vars: const {'Ω': 7.292115e-5}, unit: '1/s'),
          st('Ускорение', 'Acceleration', r'a_K = |f| v'),
          if (v['f'].abs() > 1e-6) ...[
            st('Геострофичен вятър (ρ = 1,225)', 'Geostrophic wind (ρ = 1.225)', r'v_g = \frac{G}{1.225 |f|}'),
            st('Инерционен кръг', 'Inertial circle', r'R = \frac{v}{|f|}'),
          ] else
            law('На екватора', 'At the equator', r'f = 0', 'Няма хоризонтално отклонение.', 'There is no horizontal deflection.'),
        ],
        (s) {
          const c = Offset(110, 145);
          final sg = s['φ'] >= 0 ? 1.0 : -1.0, k = s['f'].abs() / 1.4584e-4;
          for (var i = 1; i <= 4; i++) {
            s.circle(c, i * 25.0, C.grid, w: 1.2);
          }
          s.text(tr('Н', 'L'), c, align: 0, size: 22, bold: true, c: C.red);
          // Вятърът духа почти по изобарите с леко втичане заради триенето при повърхността.
          for (var i = 0; i < 46 * s.q.particles; i++) {
            final u = (s.t * .12 + rnd(i, 1)) % 1, r = 104 * (1 - u) + 16, a = rnd(i, 2) * 6.28 + sg * k * 5.5 * u * (1 + 40 / r);
            final q = c + Offset(cos(a), -sin(a)) * r, da = sg * k * .16;
            s.line(q, c + Offset(cos(a - da), -sin(a - da)) * (r + 6), C.blue.withValues(alpha: .9 * sin(pi * u)), 2);
          }
          s.text(
            k < .02
                ? tr('няма въртене', 'no rotation')
                : (sg > 0 ? tr('Северно: обратно на часовника', 'North: counter-clockwise') : tr('Южно: по часовника', 'South: clockwise')),
            const Offset(110, 268),
            align: 0,
            bold: true,
            c: C.teal,
          );
          // Свободно движещо се тяло върху въртящата се Земя: инерционен кръг.
          final o0 = const Offset(255, 200), t = cyc(s.t, 6) / 6, w = k * 4.2;
          Offset q(double u) => o0 + (k < .02 ? Offset(120 * u, 0) : Offset(sin(w * u), sg * (1 - cos(w * u))) * (120 / max(w, .3)));
          s.poly([for (var i = 0; i <= 60; i++) q(i / 60)], C.dim, w: 1.4);
          s.line(o0, o0 + const Offset(120, 0), C.grid, 1, true);
          s.ball(q(t), 6, C.orange);
          final d = q(t + .01) - q(t), n = d / max(d.distance, 1e-6);
          s.vec(q(t), n.dx * 32, n.dy * 32, C.orange, label: 'v');
          if (k > .02) s.vec(q(t), -n.dy * sg * 26 * k, n.dx * sg * 26 * k, C.yellow, label: 'a_K');
          s.text(s.val('a_K'), const Offset(388, 22), align: 1, c: C.yellow, bold: true, size: 13);
          s.text(s['v_g'].isFinite ? 'v_g = ${fmt(s['v_g'], 3)} m/s' : '', const Offset(388, 44), align: 1, c: C.teal, bold: true);
          s.text('φ = ${fmt(deg(s['φ']), 3)}°', const Offset(12, 22), bold: true, size: 13);
        },
      ),
    ],
  ),
  Entry(
    'ad.bio',
    Cat.advanced,
    Level.advanced,
    const Tx('Биофизика: нервен импулс', 'Biophysics: nerve impulse'),
    const Tx(
      'Потокът на натриеви и калиеви йони през мембраната създава кратък електричен импулс. Той възниква само над определен праг.',
      'The flow of sodium and potassium ions through the membrane creates a short electric pulse. It fires only above a threshold.',
    ),
    formula: r'U = \frac{R T}{z F} \ln \frac{c_o}{c_i}',
    tags: 'мембрана нернст ходжкин хъксли потенциал membrane nernst hodgkin huxley action potential',
    src: ['hh'],
    cond: const Tx(
      'Модел на Ходжкин–Хъксли (1952) с оригиналните параметри за гигантски аксон на калмар, 6,3 °C.',
      'Hodgkin–Huxley model (1952) with the original squid giant axon parameters, 6.3 °C.',
    ),
    limits: const Tx('Учебен модел – не е за медицинска употреба.', 'Educational model – not for medical use.'),
    demos: [
      SceneDemo(
        [
          p('I', 'ток на стимула', 'stimulus current', 'µA/cm²', 10, 0, 40),
          p('d', 'продължителност', 'duration', 'ms', 1, .2, 20),
          p('c_o', '[K⁺] отвън', '[K⁺] outside', 'mmol/L', 20, 2, 100),
          p('c_i', '[K⁺] вътре', '[K⁺] inside', 'mmol/L', 400, 50, 450),
        ],
        [
          o('U_K', 'равновесен потенциал на K⁺', 'K⁺ equilibrium potential', 'V', (v) => K.kB * 279.45 / K.e * log(v['c_o'] / v['c_i'])),
          o('U_m', 'връх на импулса (модел)', 'pulse peak (model)', 'mV', (v) => _spike(v['I'], v['d']).map((e) => e[0]).reduce(math.max)),
        ],
        (v) => [
          CalcStep(
            const Tx('Уравнение на Нернст', 'Nernst equation'),
            formula: r'U_K = \frac{k_B T}{e} \ln(\frac{c_o}{c_i})',
            vars: const {'T': 279.45},
            unit: 'V',
          ),
          law('Уравнение на мембраната', 'Membrane equation', r'C \frac{dU}{dt} = I - g_{Na} m^3 h (U - U_{Na}) - g_K n^4 (U - U_K) - g_L (U - U_L)'),
          law(
            v['U_m'] > 0 ? 'Възниква импулс' : 'Няма импулс – под прага',
            v['U_m'] > 0 ? 'A pulse fires' : 'No pulse – below threshold',
            null,
            'Законът е „всичко или нищо“: по-силният стимул не прави по-висок импулс.',
            'It is “all or nothing”: a stronger stimulus does not make a taller pulse.',
          ),
        ],
        (s) {
          final r = _spike(s['I'], s['d']), t = cyc(s.t * 5, 40), k = (t / 40 * (r.length - 1)).round();
          final pl = s.plot(const Rect.fromLTWH(45, 47, 335, 86), 0, 40, -90, 55, x: 't, ms', y: 'U, mV');
          pl.pts([for (var i = 0; i <= k; i++) (i * 40 / (r.length - 1), r[i][0])], C.yellow, w: 2.2);
          pl.hline(-55, C.dim, tr('≈ праг', '≈ threshold'));
          pl.vline(5, C.orange);
          s.text(tr('стимул', 'stimulus'), const Offset(92, 40), size: 9.5, c: C.orange, aux: true);
          final y = r[k], gna = pow(y[1], 3) * y[2], gk = pow(y[3], 4);
          // Мембрана с отворени и затворени канали.
          s.rect(const Rect.fromLTRB(20, 195, 380, 217), C.steel.withValues(alpha: .5), fill: true);
          for (final (x, g, c, n, up) in [(120.0, clamp01(gna * 3.4), C.orange, 'Na⁺', false), (270.0, clamp01(gk * 3), C.violet, 'K⁺', true)]) {
            final w = 4 + 16 * g;
            s.rect(Rect.fromLTRB(x - w / 2, 193, x + w / 2, 219), C.bg, fill: true);
            s.line(Offset(x - w / 2, 193), Offset(x - w / 2, 219), c, 3);
            s.line(Offset(x + w / 2, 193), Offset(x + w / 2, 219), c, 3);
            for (var i = 0; i < 6; i++) {
              final u = (s.t * .9 + i / 6) % 1;
              if (g > .12) s.ball(Offset(x + 3 * sin(i * 2.0), up ? lerp(245, 168, u) : lerp(168, 245, u)), 4, c.withValues(alpha: g));
            }
            s.text(n, Offset(x + 26, 180), c: c, bold: true);
          }
          s.text(tr('отвън', 'outside'), const Offset(24, 182), size: 10, c: C.dim);
          s.text(tr('вътре', 'inside'), const Offset(24, 232), size: 10, c: C.dim);
          s.text('U = ${fmt(y[0], 3)} mV', const Offset(388, 18), align: 1, c: C.yellow, bold: true, size: 14);
          s.text('U_K = ${fmt(s['U_K'] * 1e3, 3)} mV', const Offset(388, 266), align: 1, c: C.violet, bold: true);
          s.text(
            s['U_m'] > 0 ? tr('импулс', 'pulse') : tr('под прага', 'below threshold'),
            const Offset(12, 18),
            bold: true,
            c: s['U_m'] > 0 ? C.green : C.red,
            size: 13,
          );
        },
      ),
    ],
  ),
  Entry(
    'ad.particles',
    Cat.advanced,
    Level.advanced,
    const Tx('Физика на елементарните частици', 'Particle physics'),
    const Tx(
      'Стандартният модел описва 12 частици на материята и преносителите на взаимодействията. В магнитно поле следата на частица издава импулса ѝ.',
      'The Standard Model describes 12 matter particles and the force carriers. In a magnetic field a particle’s track reveals its momentum.',
    ),
    formula: r'p = q B r',
    tags: 'стандартен модел кварк лептон бозон детектор quark lepton boson higgs detector',
    src: ['pdg', 'up3:11'],
    cond: const Tx(
      'Частица със заряд e, перпендикулярна на полето; масите са от PDG.',
      'Particle of charge e perpendicular to the field; masses from the PDG.',
    ),
    demos: [
      SceneDemo(
        [
          p('k', 'частица: 1 e, 2 µ, 3 π, 4 K, 5 p', 'particle: 1 e, 2 µ, 3 π, 4 K, 5 p', '', 2, 1, 5, integer: true),
          p('p', 'импулс', 'momentum', 'MeV/c', 300, 30, 2000),
          p('B', 'магнитно поле', 'magnetic field', 'T', 1.5, .1, 4),
        ],
        [
          o('m', 'маса', 'mass', 'MeV/c²', (v) => _parts[v['k'].round() - 1].$2),
          o('E', 'пълна енергия', 'total energy', 'MeV', (v) => sqrt(sq(v['p']) + sq(v['m']))),
          o('β', 'скорост v/c', 'speed v/c', '', (v) => v['p'] / v['E']),
          o('r', 'радиус на следата', 'track radius', 'm', (v) => v['p'] * 1e6 / (K.c * v['B'])),
        ],
        (v) => [
          st('Пълна енергия', 'Total energy', r'E = \sqrt{p^2 + m^2}', 'в единици, в които c = 1', 'in units where c = 1'),
          st('Скорост', 'Speed', r'β = \frac{p}{E}'),
          st(
            'Радиус на следата',
            'Track radius',
            r'r = \frac{p·10^6}{c B}',
            'p в MeV/c, r в метри; e се съкращава.',
            'p in MeV/c, r in metres; e cancels.',
          ),
        ],
        (s) {
          const c = Offset(105, 150);
          for (final (r, col) in [(100.0, C.steel), (78.0, C.blue), (52.0, C.teal)]) {
            s.circle(c, r, col.withValues(alpha: .5), w: 3);
          }
          for (var i = 0; i < 24; i++) {
            final a = i * pi / 12;
            for (final r in [20.0, 65.0]) {
              final q = c + Offset(cos(a), sin(a)) * r;
              s.circle(q, 1.4, C.grid, fill: true);
            }
          }
          final R = max(16, s['r'] * 100), n = _parts[s['k'].round() - 1];
          for (final (sg, col) in [(1.0, C.orange), (-1.0, C.violet)]) {
            final pts = <Offset>[];
            for (var i = 0; i <= 200; i++) {
              final a = i * .8 / 100 * 100 / R * .9, q = c + Offset(sg * R * (1 - cos(a)), -R * sin(a) * sg);
              if ((q - c).distance > 104 || a > 5.6) break;
              pts.add(q);
            }
            final m = (cyc(s.t, 2.5) / 2.5 * pts.length).floor().clamp(1, pts.length);
            s.poly(pts.sublist(0, m), col, w: 2.4);
            s.glow(pts[m - 1], 10, col, 1);
          }
          s.text('${n.$1}  p = ${fmt(s['p'], 3)} MeV/c', const Offset(12, 20), c: C.orange, bold: true, size: 13);
          s.text('r = ${fq(s['r'], 'm', 3)}   β = ${fmt(s['β'], 4)}', const Offset(12, 40), c: C.teal, bold: true);
          const t = [
            ['u', 'c', 't', 'g'],
            ['d', 's', 'b', 'γ'],
            ['e', 'µ', 'τ', 'Z'],
            ['νₑ', 'νµ', 'ντ', 'W'],
          ];
          for (var i = 0; i < 4; i++) {
            for (var j = 0; j < 4; j++) {
              final r = Rect.fromLTWH(228 + j * 40.0, 70 + i * 40.0, 36, 36), col = j == 3 ? C.red : (i < 2 ? C.violet : C.green);
              s.rect(r, col.withValues(alpha: .25), fill: true, round: 6);
              s.rect(r, col, round: 6, w: 1);
              s.text(t[i][j], r.center, align: 0, bold: true, size: 15);
            }
          }
          s.rect(const Rect.fromLTWH(228, 232, 156, 26), C.yellow.withValues(alpha: .2), fill: true, round: 6);
          s.text(tr('H – Хигс бозон', 'H – Higgs boson'), const Offset(306, 245), align: 0, bold: true, c: C.yellow);
          s.text(tr('кварки', 'quarks'), const Offset(228, 58), size: 9.5, c: C.violet);
          s.text(tr('лептони', 'leptons'), const Offset(228, 272), size: 9.5, c: C.green);
          s.text(tr('преносители', 'carriers'), const Offset(386, 58), align: 1, size: 9.5, c: C.red);
        },
      ),
    ],
  ),
  Entry(
    'ad.logistic',
    Cat.advanced,
    Level.advanced,
    const Tx('Нелинейна динамика: логистично изображение', 'Nonlinear dynamics: logistic map'),
    const Tx(
      'Проста формула с повторение може да дава равновесие, периодични цикли или хаос – само от промяна на един параметър.',
      'A simple iterated formula can give equilibrium, periodic cycles or chaos – just by changing one parameter.',
    ),
    formula: r'x_{n+1} = r x_n (1 - x_n)',
    tags: 'бифуркация популация ляпунов bifurcation feigenbaum population lyapunov',
    src: ['strogatz:10'],
    cond: const Tx('0 ≤ r ≤ 4, 0 < x₀ < 1.', '0 ≤ r ≤ 4, 0 < x₀ < 1.'),
    demos: [
      SceneDemo(
        [p('r', 'управляващ параметър', 'control parameter', '', 3.5, .5, 4), p('x_0', 'начална стойност', 'initial value', '', .2, .01, .99)],
        [
          o('x_1', 'първа стъпка', 'first step', '', (v) => v['r'] * v['x_0'] * (1 - v['x_0'])),
          o('x_s', 'неподвижна точка', 'fixed point', '', (v) => v['r'] > 1 ? 1 - 1 / v['r'] : 0),
          o('λ', 'показател на Ляпунов', 'Lyapunov exponent', '', (v) => _lyap(v['r'], v['x_0'])),
        ],
        (v) => [
          st('Първа стъпка', 'First step', r'x_1 = r x_0 (1 - x_0)'),
          if (v['r'] > 1)
            st(
              'Неподвижна точка',
              'Fixed point',
              r'x_s = 1 - \frac{1}{r}',
              v['r'] < 3 ? 'Устойчива.' : 'Неустойчива при r > 3.',
              v['r'] < 3 ? 'Stable.' : 'Unstable for r > 3.',
            ),
          law(
            v['λ'] > .005 ? 'Хаос: λ > 0' : 'Подредено поведение: λ ≤ 0',
            v['λ'] > .005 ? 'Chaos: λ > 0' : 'Regular behaviour: λ ≤ 0',
            r'λ = \frac{1}{N} ∑ \ln |r (1 - 2 x_n)|',
          ),
        ],
        (s) {
          final r = s['r'], xs = [s['x_0']];
          for (var i = 0; i < 60; i++) {
            xs.add(r * xs.last * (1 - xs.last));
          }
          final n = (cyc(s.t * 6, 66)).floor().clamp(1, 60);
          final a = s.plot(const Rect.fromLTWH(35, 44, 150, 98), 0, 1, 0, 1, x: 'xₙ', y: 'xₙ₊₁');
          a.fn((x) => r * x * (1 - x), C.teal);
          a.fn((x) => x, C.dim, w: 1);
          final web = <(double, double)>[(xs[0], 0)];
          for (var i = 0; i < n; i++) {
            web.add((xs[i], xs[i + 1]));
            web.add((xs[i + 1], xs[i + 1]));
          }
          a.pts(web, C.orange, w: 1.1);
          final b = s.plot(const Rect.fromLTWH(225, 44, 160, 98), 0, 60, 0, 1, x: 'n', y: 'xₙ');
          b.pts([for (var i = 0; i <= n; i++) (i * 1.0, xs[i])], C.yellow, w: 1.4);
          final bif = memo('bif', [1], () {
            final out = <(double, double)>[];
            for (var i = 0; i < 300; i++) {
              final q = 2.5 + 1.5 * i / 300;
              var x = .5;
              for (var k = 0; k < 300; k++) {
                x = q * x * (1 - x);
              }
              for (var k = 0; k < 22; k++) {
                x = q * x * (1 - x);
                out.add((q, x));
              }
            }
            return out;
          });
          final c = s.plot(const Rect.fromLTWH(35, 175, 350, 90), 2.5, 4, 0, 1, x: 'r', y: 'x');
          final st_ = s.q.level >= 2 ? 1 : 3;
          // Fixed plot coordinates. Batch the 6600 squares into one display-list operation.
          final points = memo('bifPoints', [st_.toDouble()], () {
            final data = Float32List(2 * ((bif.length + st_ - 1) ~/ st_));
            var j = 0;
            for (var i = 0; i < bif.length; i += st_) {
              final p = c.at(bif[i].$1, bif[i].$2);
              data[j++] = p.dx + .55;
              data[j++] = p.dy + .55;
            }
            return data;
          });
          s.canvas.drawRawPoints(
            PointMode.points,
            points,
            Paint()
              ..strokeWidth = 1.1
              ..color = C.blue.withValues(alpha: .7),
          );
          if (r >= 2.5) c.vline(r, C.yellow, 'r');
          s.text('λ = ${fmt(s['λ'], 3)}', const Offset(388, 16), align: 1, c: s['λ'] > .005 ? C.red : C.green, bold: true, size: 13);
          s.text(
            s['λ'] > .005 ? tr('хаос', 'chaos') : tr('подредено', 'regular'),
            const Offset(12, 16),
            c: s['λ'] > .005 ? C.red : C.green,
            bold: true,
            size: 13,
          );
        },
      ),
    ],
  ),
  Entry(
    'ad.lorenz',
    Cat.advanced,
    Level.advanced,
    const Tx('Теория на хаоса: атрактор на Лоренц', 'Chaos theory: Lorenz attractor'),
    const Tx(
      'Сравнете две близки траектории. Раздалечаването им за краен интервал не доказва хаос. Тук не се изчислява показател на Ляпунов.',
      'Compare two nearby trajectories. Finite-time separation does not prove chaos. No Lyapunov exponent is computed here.',
    ),
    formula: r"\t{ẋ = σ(y−x),  ẏ = x(ρ−z)−y,  ż = xy−βz}",
    tags: 'пеперуда странен атрактор butterfly strange attractor weather',
    src: ['strogatz:9'],
    cond: const Tx('β = 8/3; числено решение по Рунге–Кута 4.', 'β = 8/3; numerical fourth-order Runge–Kutta solution.'),
    limits: const Tx('Опростен модел на конвекция – не е прогноза за времето.', 'A simplified convection model – not a weather forecast.'),
    demos: [
      SceneDemo(
        [
          p('σ', 'параметър σ', 'parameter σ', '', 10, 1, 20),
          p('ρ', 'параметър ρ', 'parameter ρ', '', 28, .5, 60),
          p('δ', 'начална разлика', 'initial difference', '', 1e-3, 1e-6, .1, log: true),
        ],
        [
          o(
            'ρ_H',
            'праг на загуба на устойчивост',
            'local stability threshold',
            '',
            (v) => v['σ'] > 8 / 3 + 1 ? v['σ'] * (v['σ'] + 8 / 3 + 3) / (v['σ'] - 8 / 3 - 1) : double.infinity,
          ),
          o('x_e', 'равновесна точка', 'equilibrium point', '', (v) => v['ρ'] > 1 ? sqrt(8 / 3 * (v['ρ'] - 1)) : 0),
        ],
        (v) => [
          if (v['ρ'] > 1)
            st('Равновесни точки', 'Equilibrium points', r'x_e = \sqrt{\frac{8}{3} (ρ - 1)}', '±x_e при z = ρ − 1', '±x_e at z = ρ − 1'),
          if (v['ρ_H'].isFinite)
            st(
              'Праг, над който равновесията губят устойчивост',
              'Threshold where the equilibria lose stability',
              r'ρ_H = \frac{σ (σ + \frac{8}{3} + 3)}{σ - \frac{8}{3} - 1}',
              'При ρ > ρ_H ненулевите равновесия са локално неустойчиви. Това не гарантира хаос.',
              'For ρ > ρ_H the nonzero equilibria are locally unstable. This does not imply chaos.',
            )
          else
            law('При това σ прагът не съществува', 'No such threshold for this σ', r'σ ≤ β + 1'),
        ],
        (s) {
          final key = [s['σ'], s['ρ'], s['δ']];
          List<List<double>> run(double d) {
            var y = [1.0 + d, 1.0, 1.0];
            final out = [y];
            for (var i = 0; i < 6000; i++) {
              y = rk4((t, y) => [s['σ'] * (y[1] - y[0]), y[0] * (s['ρ'] - y[2]) - y[1], y[0] * y[1] - 8 / 3 * y[2]], 0, y, .006);
              out.add(y);
            }
            return out;
          }

          final (a, b) = memo('lorenz', key, () => (run(0), run(s['δ'])));
          final k = (cyc(s.t, 24) / 24 * 5999).floor() + 1, z0 = max(s['ρ'], 6), sc = 4.6 * 28 / z0;
          Offset q(List<double> y) => Offset(140 + (y[0] * .94 + y[1] * .34) * sc * .82, 235 - y[2] * sc * .92);
          s.poly([for (var i = math.max(0, k - 1800); i <= k; i += 2) q(a[i])], C.teal.withValues(alpha: .75), w: 1.1);
          s.poly([for (var i = math.max(0, k - 260); i <= k; i += 2) q(b[i])], C.orange, w: 1.4);
          s.ball(q(a[k]), 4.5, C.teal);
          s.ball(q(b[k]), 4.5, C.orange);
          final t0 = k * .006, pl = s.plot(const Rect.fromLTWH(275, 45, 112, 85), 0, 36, -1.05 * z0, 1.05 * z0, x: 't', y: 'x(t)');
          pl.pts([for (var i = 0; i <= k; i += 12) (i * .006, a[i][0])], C.teal, w: 1.2);
          pl.pts([for (var i = 0; i <= k; i += 12) (i * .006, b[i][0])], C.orange, w: 1);
          double ds(int i) => sqrt(sq(a[i][0] - b[i][0]) + sq(a[i][1] - b[i][1]) + sq(a[i][2] - b[i][2]));
          final pd = s.plot(const Rect.fromLTWH(275, 170, 112, 75), 0, 36, -8, 2.5, x: 't', y: tr('lg на разликата', 'lg of difference'));
          pd.pts([for (var i = 0; i <= k; i += 12) (i * .006, log(max(ds(i), 1e-8)) / log(10))], C.yellow, w: 1.3);
          s.text('t = ${fmt(t0, 3)}', const Offset(12, 20), bold: true);
          s.text(tr('разлика: ${fmt(ds(k), 2)}', 'difference: ${fmt(ds(k), 2)}'), const Offset(388, 20), align: 1, c: C.yellow, bold: true, size: 13);
        },
      ),
    ],
  ),
];

const _parts = [('e', .51099895), ('µ', 105.6583755), ('π', 139.57039), ('K', 493.677), ('p', 938.272089)];

double _lyap(double r, double x0) {
  var x = x0, s = 0.0;
  for (var i = 0; i < 300; i++) {
    x = r * x * (1 - x);
  }
  for (var i = 0; i < 2000; i++) {
    x = r * x * (1 - x);
    s += log(max((r * (1 - 2 * x)).abs(), 1e-12));
  }
  return s / 2000;
}

/// Решение на модела на Ходжкин–Хъксли за 40 ms (стъпка 0,02 ms, запис през 0,1 ms).
List<List<double>> _spike(double I, double d) => memo('hh', [I, d], () {
  var y = [-65.0, .0529, .5961, .3177];
  final out = [y];
  for (var i = 0; i < 2000; i++) {
    y = rk4((t, q) => _hh(t, q, I, d), i * .02, y, .02);
    if (i % 5 == 4) out.add(y);
  }
  return out;
});
