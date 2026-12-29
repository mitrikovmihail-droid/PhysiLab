import 'dart:math' as math;

import 'dsl.dart';
import 'quantum.dart' show kind;

const _mev = 1e6 * K.e;
const _edu = Tx(
  'Опростен учебен модел – не е предназначен за работа с радиоактивни вещества.',
  'Simplified educational model – not intended for work with radioactive materials.',
);
const _schem = Tx('Условна графика', 'Schematic graphic');

/// Избрани нуклиди: име, Z, A, маса на неутралния атом в u (AME2020).
const nuclides = <(String, int, int, double)>[
  ('²H', 1, 2, 2.01410177784),
  ('³H', 1, 3, 3.01604928132),
  ('³He', 2, 3, 3.01602932197),
  ('⁴He', 2, 4, 4.00260325413),
  ('⁷Li', 3, 7, 7.01600343),
  ('¹²C', 6, 12, 12.0),
  ('¹⁴N', 7, 14, 14.00307400425),
  ('¹⁶O', 8, 16, 15.99491461926),
  ('⁵⁶Fe', 26, 56, 55.93493554),
  ('⁶²Ni', 28, 62, 61.92834487),
  ('²⁰⁸Pb', 82, 208, 207.97665192),
  ('²³⁵U', 92, 235, 235.04392819),
  ('²³⁸U', 92, 238, 238.05078694),
];
const _mH = 1.00782503190, _mN = 1.00866491590;

/// Полуемпирична формула на Вайцзекер (MeV).
double weizsacker(int z, int a) {
  final n = a - z, A = a.toDouble();
  final d = z.isEven && n.isEven ? 1 : (z.isOdd && n.isOdd ? -1 : 0);
  return 15.75 * A - 17.8 * pow(A, 2 / 3) - .711 * z * (z - 1) / pow(A, 1 / 3) - 23.7 * sq((a - 2 * z).toDouble()) / A + d * 11.18 / sqrt(A);
}

/// Ядро като сбор от протони и неутрони (без реални траектории на нуклоните).
void nucleus(Pen s, Offset c, int z, int n, double r, {double t = 0, double jitter = .6}) {
  final a = z + n, m = math.min(a, 90), rn = r / max(1.0, .95 * pow(m, 1 / 2.2)), pr = _mix(z, a, m);
  for (var i = 0; i < m; i++) {
    final f = sqrt((i + .5) / m), th = i * 2.399963;
    final q = c + Offset(cos(th), sin(th)) * (f * (r - rn)) + Offset(sin(t * 5 + i), cos(t * 6 + i * 1.7)) * jitter;
    s.ball(q, rn, pr[i] ? C.red : C.steel, rn > 7 ? (pr[i] ? 'p' : 'n') : null);
  }
}

final _mixes = <int, List<bool>>{};

/// Разбъркан, но постоянен ред на протоните и неутроните; броят им е точен (пропорционален над 90).
List<bool> _mix(int z, int a, int m) => _mixes[z * 1000 + a] ??= () {
  final ids = [for (var i = 0; i < m; i++) i]..sort((x, y) => rnd(x, 8).compareTo(rnd(y, 8)));
  final pr = List.filled(m, false);
  for (final i in ids.take((z * m / a).round())) {
    pr[i] = true;
  }
  return pr;
}();

String iso(String el, int z, int a) {
  const d = '⁰¹²³⁴⁵⁶⁷⁸⁹';
  return '${a.toString().split('').map((e) => d[int.parse(e)]).join()}$el';
}

final nuclear = <Entry>[
  Entry(
    'nu.structure',
    Cat.nuclear,
    Level.school,
    const Tx('Строеж на ядрото и изотопи', 'Nuclear structure and isotopes'),
    const Tx(
      'Ядрото е от протони и неутрони. Атоми с еднакъв брой протони и различен брой неутрони са изотопи на един елемент.',
      'The nucleus consists of protons and neutrons. Atoms with the same number of protons but different neutrons are isotopes of one element.',
    ),
    formula: r'R = r_0 \root{3}{A}',
    tags: 'протон неутрон масово число нуклид proton neutron mass number',
    src: ['krane:3', 'up3:10'],
    cond: const Tx('r₀ = 1,2 fm; сферично ядро с постоянна плътност.', 'r₀ = 1.2 fm; spherical nucleus of constant density.'),
    demos: [
      SceneDemo(
        [
          p('Z', 'брой протони', 'number of protons', '', 6, 1, 92, integer: true),
          p('N', 'брой неутрони', 'number of neutrons', '', 6, 0, 146, integer: true),
        ],
        [
          o('A', 'масово число', 'mass number', '', (v) => v['Z'] + v['N']),
          o('R', 'радиус на ядрото', 'nuclear radius', 'm', (v) => 1.2e-15 * pow(v['A'], 1 / 3)),
          o('ρ', 'плътност', 'density', 'kg/m³', (v) => v['A'] * K.u / (4 / 3 * pi * pow(v['R'], 3))),
          o('E_c', 'енергия на кулоново отблъскване', 'Coulomb repulsion energy', 'J', (v) => .6 * K.ke * v['Z'] * (v['Z'] - 1) * K.e * K.e / v['R']),
        ],
        (v) => [
          st('Масово число', 'Mass number', r'A = Z + N'),
          CalcStep(const Tx('Радиус на ядрото', 'Nuclear radius'), formula: r'R = r_0 \root{3}{A}', vars: const {'r_0': 1.2e-15}, unit: 'm'),
          CalcStep(
            const Tx('Плътност', 'Density'),
            formula: r'ρ = \frac{A u}{\frac{4}{3} π R^3}',
            vars: const {'u': K.u},
            unit: 'kg/m³',
            note: const Tx('Почти еднаква за всички ядра.', 'Almost the same for all nuclei.'),
          ),
          st(
            'Кулоново отблъскване',
            'Coulomb repulsion',
            r'E_c = \frac{3}{5} \frac{k_e Z (Z-1) e^2}{R}',
            'Ядреното взаимодействие го надделява на къси разстояния.',
            'The nuclear force overcomes it at short range.',
          ),
        ],
        (s) {
          final z = s['Z'].round(), n = s['N'].round();
          nucleus(s, const Offset(120, 145), z, n, 26 + 62 * clamp01(s['R'] / 7.5e-15), t: s.t);
          const el =
              'H He Li Be B C N O F Ne Na Mg Al Si P S Cl Ar K Ca Sc Ti V Cr Mn Fe Co Ni Cu Zn Ga Ge As Se Br Kr Rb Sr Y Zr Nb Mo Tc Ru Rh Pd Ag Cd In Sn Sb Te I Xe Cs Ba La Ce Pr Nd Pm Sm Eu Gd Tb Dy Ho Er Tm Yb Lu Hf Ta W Re Os Ir Pt Au Hg Tl Pb Bi Po At Rn Fr Ra Ac Th Pa U';
          s.text(iso(el.split(' ')[z - 1], z, z + n), const Offset(12, 26), size: 24, bold: true, c: C.yellow);
          s.text('Z = $z   N = $n   A = ${z + n}', const Offset(12, 272), bold: true);
          final pl = s.plot(const Rect.fromLTWH(262, 45, 122, 150), 0, 150, 0, 95, x: 'N', y: 'Z');
          pl.fn((x) => x, C.grid, w: 1, to: 95);
          // Линия на стабилност от минимума на формулата на Вайцзекер.
          pl.pts(
            [
              for (var a = 2; a <= 240; a += 4)
                () {
                  final zz = a / (1.98 + .0155 * pow(a, 2 / 3));
                  return (a - zz, zz);
                }(),
            ],
            C.teal,
            w: 2.4,
          );
          pl.dot(n * 1.0, z * 1.0, C.yellow, size: 5);
          s.text(tr('линия на стабилност', 'line of stability'), const Offset(388, 212), align: 1, size: 10, c: C.teal);
          s.text(s.val('R'), const Offset(388, 24), align: 1, c: C.orange, bold: true, size: 13);
          s.text('● p', const Offset(270, 240), c: C.red, bold: true);
          s.text('● n', const Offset(310, 240), c: C.steel, bold: true);
          kind(s, _schem);
        },
        title: const Tx('Протони и неутрони', 'Protons and neutrons'),
      ),
      SceneDemo(
        [p('x', 'дял на ³⁵Cl', 'fraction of ³⁵Cl', '%', 75.76, 0, 100, scale: .01)],
        [
          o('y', 'дял на ³⁷Cl', 'fraction of ³⁷Cl', '', (v) => 1 - v['x']),
          o('A_r', 'средна атомна маса', 'mean atomic mass', 'u', (v) => v['x'] * 34.968853 + (1 - v['x']) * 36.965903),
        ],
        (v) => [
          st('Дял на другия изотоп', 'Fraction of the other isotope', r'y = 1 - x'),
          CalcStep(
            const Tx('Средна атомна маса', 'Mean atomic mass'),
            formula: r'A_r = x m_{35} + y m_{37}',
            vars: const {'m_35': 34.968853, 'm_37': 36.965903},
            unit: 'u',
            note: const Tx('Затова в таблицата хлорът има маса 35,45.', 'That is why chlorine is listed with mass 35.45.'),
          ),
        ],
        (s) {
          for (var i = 0; i < 100; i++) {
            final h = rnd(i) < s['x'], q = Offset(60 + (i % 10) * 20.0 + 2 * sin(s.t * 2 + i), 45 + (i ~/ 10) * 20.0 + 2 * cos(s.t * 2.3 + i));
            s.ball(q, h ? 7 : 8, h ? C.teal : C.orange);
          }
          s.text('³⁵Cl  ${fmt(s['x'] * 100, 4)} %', const Offset(290, 90), c: C.teal, bold: true, size: 13);
          s.text('³⁷Cl  ${fmt(s['y'] * 100, 4)} %', const Offset(290, 115), c: C.orange, bold: true, size: 13);
          s.text('Ar = ${fmt(s['A_r'], 4)}', const Offset(290, 150), c: C.yellow, bold: true, size: 15);
          s.caption(tr('химичните свойства на двата изотопа са почти еднакви', 'both isotopes have nearly identical chemistry'));
        },
        title: const Tx('Изотопи на хлора', 'Chlorine isotopes'),
      ),
    ],
  ),
  Entry(
    'nu.decay',
    Cat.nuclear,
    Level.school,
    const Tx('Закон за радиоактивното разпадане', 'Radioactive decay law'),
    const Tx(
      'Кога ще се разпадне отделно ядро е случайно, но за голям брой ядра е вярно: за един период на полуразпад остава половината.',
      'When a single nucleus decays is random, but for a large number half remain after each half-life.',
    ),
    formula: r'N = N_0 \e{-λ t}',
    tags: 'полуразпад активност бекерел half-life activity becquerel датиране',
    src: ['krane:6', 'up3:10'],
    cond: _edu,
    uses: const Tx('Датиране с ¹⁴C, медицина, измерване.', '¹⁴C dating, medicine, measurement.'),
    demos: [
      SceneDemo(
        [
          p('N_0', 'начален брой ядра', 'initial number of nuclei', '', 400, 50, 600, integer: true),
          p('T', 'период на полуразпад', 'half-life', 's', 3, .5, 10),
          p('t', 'изминало време', 'elapsed time', 's', 6, 0, 20),
        ],
        [
          o('λ', 'константа на разпадане', 'decay constant', '1/s', (v) => log(2) / v['T']),
          o('N', 'останали ядра (очаквани)', 'remaining nuclei (expected)', '', (v) => v['N_0'] * exp(-v['λ'] * v['t'])),
          o('A', 'активност', 'activity', 'Bq', (v) => v['λ'] * v['N']),
          o('τ', 'средно време на живот', 'mean lifetime', 's', (v) => 1 / v['λ']),
        ],
        (v) => [
          st('Константа на разпадане', 'Decay constant', r'λ = \frac{\ln 2}{T}'),
          st('Останали ядра', 'Remaining nuclei', r'N = N_0 \e{-λ t}'),
          st('Активност', 'Activity', r'A = λ N'),
          st('Средно време на живот', 'Mean lifetime', r'τ = \frac{1}{λ}'),
        ],
        (s) {
          final n = s['N_0'].round(), span = max(5 * s['T'], s['t'] * 1.1), t = cyc(s.t * span / 12, span);
          final cols = 25, sp = 7.0;
          var alive = 0;
          for (var i = 0; i < n; i++) {
            // Случайно време на разпад по експоненциалния закон.
            final td = -log(rnd(i, 5) + 1e-9) / s['λ'], q = Offset(18 + (i % cols) * sp, 40 + (i ~/ cols) * sp);
            if (td > t) {
              alive++;
              s.circle(q, 2.7, C.orange, fill: true);
            } else {
              s.circle(q, 2.4, C.steel.withValues(alpha: .4), fill: true);
              if (t - td < span * .03) s.glow(q, 9, C.yellow, 1);
            }
          }
          s.text(tr('останали: $alive', 'remaining: $alive'), const Offset(12, 20), c: C.orange, bold: true, size: 13);
          final pl = s.plot(const Rect.fromLTWH(225, 45, 160, 165), 0, span, 0, n * 1.05, x: 't, s', y: 'N');
          pl.fn((x) => n * exp(-s['λ'] * x), C.teal);
          for (var k = 1; k <= 4; k++) {
            if (k * s['T'] < span) pl.vline(k * s['T'], C.grid, '${k}T');
          }
          pl.dot(t, alive * 1.0, C.orange, size: 4.5);
          pl.dot(s['t'], s['N'], C.yellow, guides: true);
          s.text('N(t) = ${fmt(s['N'], 3)}', const Offset(388, 20), align: 1, c: C.yellow, bold: true, size: 13);
          s.text(s.val('A'), const Offset(388, 246), align: 1, c: C.teal, bold: true);
          s.caption(tr('оранжево – случайна симулация, зелено – теория', 'orange – random simulation, green – theory'));
        },
      ),
    ],
  ),
  Entry(
    'nu.chain',
    Cat.nuclear,
    Level.university,
    const Tx('Последователни разпади', 'Decay chains'),
    const Tx(
      'Ако дъщерното ядро също е радиоактивно, количеството му първо расте, а после намалява. При дълъг живот на майчиното ядро активностите се изравняват.',
      'If the daughter is also radioactive its amount first rises, then falls. With a long-lived parent the activities become equal.',
    ),
    formula: r'\frac{dN_2}{dt} = λ_1 N_1 - λ_2 N_2',
    tags: 'бейтман равновесие bateman equilibrium',
    src: ['krane:6'],
    cond: _edu,
    demos: [
      SceneDemo(
        [
          p('T_1', 'полуразпад на A', 'half-life of A', 's', 5, 1, 50),
          p('T_2', 'полуразпад на B', 'half-life of B', 's', 2.1, .5, 20),
          p('t', 'време', 'time', 's', 5, 0, 40),
        ],
        [
          o('λ_1', 'константа на A', 'decay constant of A', '1/s', (v) => log(2) / v['T_1']),
          o('λ_2', 'константа на B', 'decay constant of B', '1/s', (v) => log(2) / v['T_2']),
          o('n_1', 'дял A', 'fraction A', '', (v) => exp(-v['λ_1'] * v['t'])),
          o('n_2', 'дял B', 'fraction B', '', (v) => _chainB(v['λ_1'], v['λ_2'], v['t'])),
          o('n_3', 'дял C (стабилен)', 'fraction C (stable)', '', (v) => 1 - v['n_1'] - v['n_2']),
        ],
        (v) => [
          st('Константа на A', 'Decay constant of A', r'λ_1 = \frac{\ln 2}{T_1}'),
          st('Константа на B', 'Decay constant of B', r'λ_2 = \frac{\ln 2}{T_2}'),
          st('Дял на A', 'Fraction of A', r'n_1 = \e{-λ_1 t}'),
          if ((v['λ_1'] / v['λ_2'] - 1).abs() > 1e-3)
            st('Дял на B (Бейтман)', 'Fraction of B (Bateman)', r'n_2 = \frac{λ_1}{λ_2 - λ_1} (\e{-λ_1 t} - \e{-λ_2 t})', null, null, 1e-5),
          st('Дял на C', 'Fraction of C', r'n_3 = 1 - n_1 - n_2'),
        ],
        (s) {
          final span = max(6 * max(s['T_1'], s['T_2']) * .8, s['t'] * 1.1), t = cyc(s.t * span / 12, span);
          for (final (i, l, c) in [(0, 'A', C.orange), (1, 'B', C.violet), (2, 'C', C.teal)]) {
            final x = 70 + i * 130.0;
            s.ball(Offset(x, 60), 22, c, l);
            if (i < 2) {
              s.arrow(Offset(x + 30, 60), Offset(x + 98, 60), C.dim);
              final act = i == 0 ? s['λ_1'] * exp(-s['λ_1'] * t) : s['λ_2'] * _chainB(s['λ_1'], s['λ_2'], t);
              final f = clamp01(act / s['λ_1'] * 1.2);
              for (var k = 0; k < 3; k++) {
                s.glow(Offset(x + 30 + ((s.t * 50 + k * 23) % 68), 60), 9, C.yellow, f);
              }
            }
          }
          final pl = s.plot(const Rect.fromLTWH(45, 110, 330, 140), 0, span, 0, 1.05, x: 't, s', y: 'N / N₀');
          pl.fn((x) => exp(-s['λ_1'] * x), C.orange);
          pl.fn((x) => _chainB(s['λ_1'], s['λ_2'], x), C.violet);
          pl.fn((x) => 1 - exp(-s['λ_1'] * x) - _chainB(s['λ_1'], s['λ_2'], x), C.teal);
          pl.vline(t, C.dim);
          pl.dot(s['t'], s['n_2'], C.yellow, label: fmt(s['n_2'], 3));
        },
      ),
    ],
  ),
  Entry(
    'nu.alpha',
    Cat.nuclear,
    Level.school,
    const Tx('Алфа-разпад', 'Alpha decay'),
    const Tx(
      'Тежко ядро изпуска ядро на хелий (2 протона и 2 неутрона). Масовото число намалява с 4, а атомният номер – с 2.',
      'A heavy nucleus emits a helium nucleus (2 protons, 2 neutrons). The mass number drops by 4 and the atomic number by 2.',
    ),
    formula: r'\t{X(A, Z) → Y(A−4, Z−2) + α}',
    tags: 'хелий радон радий helium radium polonium',
    src: ['krane:8', 'ame'],
    cond: _edu,
    uses: const Tx('Димни датчици, радиоизотопни генератори.', 'Smoke detectors, radioisotope generators.'),
    demos: [
      SceneDemo(
        [p('k', 'ядро: 1 ²²⁶Ra, 2 ²³⁸U, 3 ²¹⁰Po, 4 ²⁴¹Am', 'nucleus: 1 ²²⁶Ra, 2 ²³⁸U, 3 ²¹⁰Po, 4 ²⁴¹Am', '', 1, 1, 4, integer: true)],
        [
          o('m_X', 'маса на майчиния атом', 'parent atomic mass', 'u', (v) => _alphas[v['k'].round() - 1].$5),
          o('m_Y', 'маса на дъщерния атом', 'daughter atomic mass', 'u', (v) => _alphas[v['k'].round() - 1].$6),
          o('A', 'масово число', 'mass number', '', (v) => _alphas[v['k'].round() - 1].$3 * 1.0),
          o('Q', 'освободена енергия', 'released energy', 'MeV', (v) => (v['m_X'] - v['m_Y'] - 4.00260325413) * _uMeV),
          o('E_α', 'енергия на алфа-частицата', 'alpha energy', 'MeV', (v) => v['Q'] * (v['A'] - 4) / v['A']),
        ],
        (v) => [
          law(_alphas[v['k'].round() - 1].$7, _alphas[v['k'].round() - 1].$7, null),
          CalcStep(
            const Tx('Освободена енергия', 'Released energy'),
            formula: r'Q = (m_X - m_Y - m_α)·931.49410',
            vars: const {'m_α': 4.00260325413},
            unit: 'MeV',
            tol: 1e-5,
          ),
          st(
            'Енергия на алфа-частицата',
            'Alpha-particle energy',
            r'E_α = Q \frac{A - 4}{A}',
            'Останалото е откат на дъщерното ядро.',
            'The rest is recoil of the daughter nucleus.',
          ),
        ],
        (s) {
          final (x, z, a, y, _, _, _) = _alphas[s['k'].round() - 1];
          final u = cyc(s.t, 5);
          const o0 = Offset(150, 145);
          if (u < 1.8) {
            nucleus(s, o0, z, a - z, 58, t: s.t, jitter: .6 + u * .7);
            s.text(x, o0 + const Offset(0, 82), align: 0, bold: true, size: 15);
          } else {
            final w = u - 1.8;
            nucleus(s, o0 - Offset(w * 4, 0), z - 2, a - z - 2, 55, t: s.t);
            s.text(y, o0 + Offset(-w * 4, 82), align: 0, bold: true, size: 15);
            if (w < .3) s.glow(o0 + const Offset(55, 0), 40, C.yellow, 1 - w / .3);
            nucleus(s, o0 + Offset(70 + w * 60, -w * 12), 2, 2, 13, t: s.t);
            s.text('α', o0 + Offset(70 + w * 60, -22 - w * 12), align: 0, bold: true, c: C.yellow, size: 14);
          }
          s.text('Q = ${fmt(s['Q'], 4)} MeV', const Offset(12, 22), c: C.yellow, bold: true, size: 14);
          s.text('E_α = ${fmt(s['E_α'], 4)} MeV', const Offset(388, 22), align: 1, c: C.orange, bold: true, size: 13);
          kind(s, _schem);
        },
      ),
    ],
  ),
  Entry(
    'nu.beta',
    Cat.nuclear,
    Level.school,
    const Tx('Бета-разпад', 'Beta decay'),
    const Tx(
      'Неутрон се превръща в протон и излъчва електрон и антинеутрино (β⁻), или протон се превръща в неутрон и излъчва позитрон (β⁺).',
      'A neutron turns into a proton emitting an electron and an antineutrino (β⁻), or a proton turns into a neutron emitting a positron (β⁺).',
    ),
    formula: r"\t{n → p + e⁻ + ν̄}",
    tags: 'неутрино позитрон електрон neutrino positron PET',
    src: ['krane:9', 'ame'],
    cond: _edu,
    uses: const Tx('PET диагностика (β⁺), датиране с ¹⁴C (β⁻).', 'PET imaging (β⁺), ¹⁴C dating (β⁻).'),
    demos: [
      SceneDemo(
        [p('k', 'разпад: 1 ¹⁴C (β⁻), 2 ⁶⁰Co (β⁻), 3 ¹⁸F (β⁺)', 'decay: 1 ¹⁴C (β⁻), 2 ⁶⁰Co (β⁻), 3 ¹⁸F (β⁺)', '', 1, 1, 3, integer: true)],
        [
          o('m_X', 'маса на майчиния атом', 'parent atomic mass', 'u', (v) => _betas[v['k'].round() - 1].$5),
          o('m_Y', 'маса на дъщерния атом', 'daughter atomic mass', 'u', (v) => _betas[v['k'].round() - 1].$6),
          o('q', 'брой електронни маси за изваждане', 'electron masses to subtract', '', (v) => v['k'] == 3 ? 2 : 0),
          o('Q', 'енергия на разпада', 'decay energy', 'keV', (v) => (v['m_X'] - v['m_Y'] - v['q'] * K.me / K.u) * _uMeV * 1000),
        ],
        (v) => [
          law(
            _betas[v['k'].round() - 1].$7,
            _betas[v['k'].round() - 1].$7,
            null,
            v['k'] == 3
                ? 'При β⁺ се изваждат две електронни маси, защото масите са на неутрални атоми.'
                : 'Енергията се разпределя между електрона и антинеутриното – затова спектърът е непрекъснат.',
            v['k'] == 3
                ? 'For β⁺ two electron masses are subtracted because the masses are of neutral atoms.'
                : 'The energy is shared between the electron and antineutrino, hence the continuous spectrum.',
          ),
          CalcStep(
            const Tx('Енергия на разпада', 'Decay energy'),
            formula: r'Q = (m_X - m_Y - q m_{eu})·931494.10',
            vars: const {'m_eu': K.me / K.u},
            unit: 'keV',
            tol: 1e-5,
          ),
        ],
        (s) {
          final (x, z, a, y, _, _, _) = _betas[s['k'].round() - 1];
          final plus = s['k'] == 3, u = cyc(s.t, 5);
          const o0 = Offset(110, 125);
          final after = u >= 1.8, w = u - 1.8, z2 = plus ? z - 1 : z + 1;
          nucleus(s, o0, after ? z2 : z, a - (after ? z2 : z), 44, t: s.t);
          s.text(after ? y : x, o0 + const Offset(0, 66), align: 0, bold: true, size: 15);
          if (after) {
            if (w < .3) s.glow(o0, 40, C.yellow, 1 - w / .3);
            s.ball(o0 + Offset(48 + w * 75, -20 - w * 12), 6, plus ? C.red : C.blue, plus ? '+' : '−');
            s.text(plus ? 'e⁺' : 'e⁻', o0 + Offset(48 + w * 75, -36 - w * 12), align: 0, bold: true, c: C.blue);
            final q = o0 + Offset(48 + w * 88, 24 + w * 10);
            s.line(o0 + const Offset(40, 20), q, C.dim, 1, true);
            s.circle(q, 3, C.dim, fill: true);
            s.text(plus ? 'ν' : 'ν̄', q + const Offset(8, -8), c: C.dim, bold: true, size: 13);
          }
          // Форма на разрешения бета-спектър (без функцията на Ферми).
          final Q = s['Q'], mc = 510.999;
          double sh(double T) => T <= 0 || T >= Q ? 0 : sqrt(T * T + 2 * T * mc) * (T + mc) * sq(Q - T);
          var mx = 0.0;
          for (var i = 1; i < 100; i++) {
            mx = max(mx, sh(Q * i / 100));
          }
          final pl = s.plot(
            const Rect.fromLTWH(60, 218, 290, 48),
            0,
            Q * 1.05,
            0,
            mx * 1.1,
            x: 'T, keV',
            y: tr('спектър на електроните', 'electron spectrum'),
          );
          pl.area(sh, 0, Q, C.blue.withValues(alpha: .3));
          pl.fn(sh, C.blue);
          s.text('Q = ${fmt(Q, 4)} keV', const Offset(388, 22), align: 1, c: C.yellow, bold: true, size: 14);
          s.text(plus ? 'β⁺' : 'β⁻', const Offset(12, 26), size: 22, bold: true, c: C.teal);
        },
      ),
    ],
  ),
  Entry(
    'nu.gamma',
    Cat.nuclear,
    Level.school,
    const Tx('Гама-лъчение и проникване през материята', 'Gamma radiation and penetration of matter'),
    const Tx(
      'Алфа се спира от хартия, бета – от няколко милиметра алуминий, а гама само отслабва експоненциално и изисква дебел олово или бетон.',
      'Alpha stops in paper, beta in a few millimetres of aluminium, while gamma is only attenuated exponentially and needs thick lead or concrete.',
    ),
    formula: r'I = I_0 \e{-μ x}',
    tags: 'екраниране полуслой защита shielding half-value layer',
    src: ['krane:7', 'pdg'],
    cond: const Tx(
      'Тесен сноп гама-лъчи с енергия 662 keV (¹³⁷Cs). μ: Pb ≈ 124 1/m, Fe ≈ 58 1/m, бетон ≈ 18 1/m, вода ≈ 8,6 1/m.',
      'Narrow 662 keV gamma beam (¹³⁷Cs). μ: Pb ≈ 124 1/m, Fe ≈ 58 1/m, concrete ≈ 18 1/m, water ≈ 8.6 1/m.',
    ),
    limits: const Tx(
      'Учебен модел: вторичното разсеяно лъчение (натрупване) не е включено, затова не е за проектиране на защита.',
      'Educational model: scattered secondary radiation (build-up) is not included, so it is not for shielding design.',
    ),
    demos: [
      SceneDemo(
        [
          p('k', 'материал: 1 олово, 2 желязо, 3 бетон, 4 вода', 'material: 1 lead, 2 iron, 3 concrete, 4 water', '', 1, 1, 4, integer: true),
          p('x', 'дебелина', 'thickness', 'cm', 1, 0, 40, scale: .01),
        ],
        [
          o('μ', 'коефициент на отслабване', 'attenuation coefficient', '1/m', (v) => const [124.0, 58.0, 18.0, 8.6][v['k'].round() - 1]),
          o('x_h', 'полуслой', 'half-value layer', 'm', (v) => log(2) / v['μ']),
          o('T', 'преминал дял', 'transmitted fraction', '', (v) => exp(-v['μ'] * v['x'])),
        ],
        (v) => [
          st(
            'Полуслой',
            'Half-value layer',
            r'x_h = \frac{\ln 2}{μ}',
            'Дебелината, която намалява гама-снопа наполовина.',
            'The thickness that halves the gamma beam.',
          ),
          st('Преминал дял', 'Transmitted fraction', r'T = \e{-μ x}'),
        ],
        (s) {
          for (final (i, l, c) in [(0, 'α', C.orange), (1, 'β', C.blue), (2, 'γ', C.violet)]) {
            final y = 60 + i * 45.0;
            s.text(l, Offset(14, y), size: 18, bold: true, c: c);
          }
          final w = 10 + 90 * clamp01(s['x'] / .4), k = s['μ'] * s['x'] / w;
          s.rect(const Rect.fromLTRB(110, 35, 113, 175), C.text, fill: true);
          s.text(tr('хартия', 'paper'), const Offset(111, 190), align: 0, size: 9.5, c: C.dim);
          s.block(const Rect.fromLTRB(170, 35, 180, 175), C.steel);
          s.text('Al', const Offset(175, 190), align: 0, size: 9.5, c: C.dim);
          s.block(Rect.fromLTRB(240, 35, 240 + w, 175), C.violet);
          s.text(
            [tr('олово', 'lead'), tr('желязо', 'iron'), tr('бетон', 'concrete'), tr('вода', 'water')][s['k'].round() - 1],
            Offset(240 + w / 2, 190),
            align: 0,
            size: 9.5,
            c: C.dim,
          );
          for (var i = 0; i < 14; i++) {
            final x = 35 + (s.t * 110 + i * 26.4) % 370, r = rnd(i, ((s.t * 110 + i * 26.4) / 370).floor());
            if (x < 110) s.ball(Offset(x, 60), 4.5, C.orange);
            if (x < 170 + 6 * r) s.circle(Offset(x, 105), 3, C.blue, fill: true);
            final stop = k <= 0 ? 1e9 : 240 - log(r + 1e-9) / k;
            if (x < min(stop, stop < 240 + w ? stop : 1e9)) {
              s.poly([for (var j = 0; j <= 10; j++) Offset(x - 8 + j * 1.6, 150 + 4 * sin(j * 1.4))], C.violet, w: 1.6);
            }
          }
          final m = s['x_h'] * 7, pl = s.plot(const Rect.fromLTWH(60, 212, 290, 52), 0, max(m, s['x'] * 1.1) * 100, 0, 1.05, x: 'x, cm', y: 'I / I₀');
          pl.fn((x) => exp(-s['μ'] * x / 100), C.violet);
          pl.dot(s['x'] * 100, s['T'], C.yellow, guides: true);
          s.text('T = ${fmt(s['T'] * 100, 3)} %', const Offset(388, 18), align: 1, c: C.yellow, bold: true, size: 14);
        },
      ),
    ],
  ),
  Entry(
    'nu.interaction',
    Cat.nuclear,
    Level.university,
    const Tx('Взаимодействие на гама-лъчи с материята', 'Interaction of gamma rays with matter'),
    const Tx(
      'Според енергията преобладава фотоефект, Комптъново разсейване или раждане на двойка електрон–позитрон.',
      'Depending on energy, the photoelectric effect, Compton scattering or electron–positron pair production dominates.',
    ),
    formula: r'E_γ ≥ 2 m_e c^2',
    tags: 'фотоефект комптън раждане на двойки pair production photoelectric klein nishina',
    src: ['krane:7', 'hh'],
    cond: const Tx(
      'Сечението на Комптън е по Клайн–Нишина. Останалите процеси са показани качествено.',
      'The Compton cross-section follows Klein–Nishina. The other processes are shown qualitatively.',
    ),
    demos: [
      SceneDemo(
        [p('E', 'енергия на фотона', 'photon energy', 'MeV', 1.33, .02, 10, scale: _mev, log: true)],
        [
          o('ε', 'енергия в единици mₑc²', 'energy in units of mₑc²', '', (v) => v['E'] / (K.me * K.c * K.c)),
          o('E_pr', 'праг за двойка', 'pair threshold', 'J', (v) => 2 * K.me * K.c * K.c),
          o('E_ex', 'енергия за движение на двойката', 'kinetic energy of the pair', 'J', (v) => max(0, v['E'] - v['E_pr'])),
          o('E_m', 'макс. енергия на Комптънов електрон', 'max Compton electron energy', 'J', (v) => v['E'] * 2 * v['ε'] / (1 + 2 * v['ε'])),
          o('σ_K', 'сечение на Комптън за електрон', 'Compton cross-section per electron', 'm²', (v) => _kn(v['ε'])),
        ],
        (v) => [
          st('Относителна енергия', 'Relative energy', r'ε = \frac{E}{m_e c^2}'),
          st('Максимална енергия на Комптънов електрон', 'Maximum Compton electron energy', r'E_m = E \frac{2 ε}{1 + 2 ε}'),
          st('Праг за раждане на двойка', 'Pair-production threshold', r'E_{pr} = 2 m_e c^2'),
          if (v['E_ex'] > 0)
            st('Кинетична енергия на двойката', 'Kinetic energy of the pair', r'E_{ex} = E - E_{pr}')
          else
            law('Двойка не може да се роди', 'No pair production', r'E < 2 m_e c^2'),
        ],
        (s) {
          final u = cyc(s.t, 4) / 4, pair = s['E_ex'] > 0;
          for (final (i, t) in [(0, tr('фотоефект', 'photoelectric')), (1, tr('Комптън', 'Compton')), (2, tr('двойка e⁻e⁺', 'pair e⁻e⁺'))]) {
            final x = 70 + i * 130.0, o0 = Offset(x, 110);
            s.text(t, Offset(x, 26), align: 0, bold: true, c: i == 2 && !pair ? C.dim : C.teal);
            s.ball(o0, 6, C.red);
            s.circle(o0, 24, C.grid);
            void ph(Offset q, Offset d, Color c, double wl) => s.poly(
              [for (var k = 0; k <= 24; k++) q + d * (k - 12.0) + Offset(-d.dy, d.dx) * (4 * sin(2 * pi * k / wl) * exp(-sq((k - 12) / 7)))],
              c,
              w: 1.6,
            );
            if (u < .4) {
              ph(Offset(x - 55 + u / .4 * 45, 110), const Offset(1, 0), C.violet, 5);
              if (i < 2) s.ball(o0 + const Offset(-17, 17), 4, C.blue);
            } else if (i == 2 && !pair) {
              ph(Offset(x - 10 + (u - .4) * 100, 110), const Offset(1, 0), C.violet, 5);
            } else {
              final w = (u - .4) * 80;
              if (i == 0) s.ball(o0 + Offset(w, w * .8), 4, C.blue, '−');
              if (i == 1) {
                s.ball(o0 + Offset(w * .9, w * .7), 4, C.blue, '−');
                ph(o0 + Offset(w, -w * .9), const Offset(.74, -.67), C.orange, 8);
              }
              if (i == 2) {
                s.ball(o0 + Offset(w, w * .7), 4, C.blue, '−');
                s.ball(o0 + Offset(w, -w * .7), 4, C.red, '+');
              }
            }
          }
          final pl = s.plot(const Rect.fromLTWH(50, 190, 320, 70), -2, 1, 0, 7e-29, x: 'lg(E / MeV)', y: 'σ(Compton), m²');
          pl.fn((x) => _kn(pow(10, x) * _mev / (K.me * K.c * K.c)), C.teal);
          pl.dot(log(s['E'] / _mev) / log(10), s['σ_K'], C.yellow, guides: true);
          pl.vline(log(1.022) / log(10), C.orange, '1,022 MeV'.replaceAll(',', Lang.bg ? ',' : '.'));
          kind(s, _schem, const Offset(388, 170));
        },
      ),
    ],
  ),
  Entry(
    'nu.binding',
    Cat.nuclear,
    Level.school,
    const Tx('Масов дефект и енергия на свързване', 'Mass defect and binding energy'),
    const Tx(
      'Ядрото е по-леко от частите си. Липсващата маса е енергията, която го държи цяло – най-голяма на нуклон около желязото и никела.',
      'A nucleus is lighter than its parts. The missing mass is the energy holding it together – largest per nucleon near iron and nickel.',
    ),
    formula: r'E_b = Δm c^2',
    tags: 'вайцзекер дефект нуклон weizsacker semi-empirical',
    src: ['ame', 'krane:3'],
    cond: const Tx(
      'Измерени маси на неутрални атоми (AME2020). Кривата е по полуемпиричната формула на Вайцзекер.',
      'Measured neutral-atom masses (AME2020). The curve follows the Weizsäcker semi-empirical formula.',
    ),
    demos: [
      SceneDemo(
        [p('k', 'ядро (1 ²H … 9 ⁵⁶Fe … 13 ²³⁸U)', 'nucleus (1 ²H … 9 ⁵⁶Fe … 13 ²³⁸U)', '', 4, 1, 13, integer: true)],
        [
          o('Z', 'протони', 'protons', '', (v) => nuclides[v['k'].round() - 1].$2 * 1.0),
          o('A', 'масово число', 'mass number', '', (v) => nuclides[v['k'].round() - 1].$3 * 1.0),
          o('m', 'маса на атома', 'atomic mass', 'u', (v) => nuclides[v['k'].round() - 1].$4),
          o('Δm', 'масов дефект', 'mass defect', 'u', (v) => v['Z'] * _mH + (v['A'] - v['Z']) * _mN - v['m']),
          o('E_b', 'енергия на свързване', 'binding energy', 'MeV', (v) => v['Δm'] * _uMeV),
          o('ε', 'енергия на нуклон', 'energy per nucleon', 'MeV', (v) => v['E_b'] / v['A']),
        ],
        (v) => [
          CalcStep(
            const Tx('Масов дефект', 'Mass defect'),
            formula: r'Δm = Z m_H + (A - Z) m_n - m',
            vars: const {'m_H': _mH, 'm_n': _mN},
            unit: 'u',
          ),
          CalcStep(
            const Tx('Енергия на свързване', 'Binding energy'),
            formula: r'E_b = Δm·931.49410',
            unit: 'MeV',
            note: const Tx('1 u·c² = 931,494 MeV', '1 u·c² = 931.494 MeV'),
          ),
          st('На един нуклон', 'Per nucleon', r'ε = \frac{E_b}{A}'),
        ],
        (s) {
          final (name, z, a, _) = nuclides[s['k'].round() - 1];
          final u = .5 - .5 * cos(s.t * 1.1), m = math.min(a, 40);
          const o0 = Offset(95, 105);
          for (var i = 0; i < m; i++) {
            final f = sqrt((i + .5) / m),
                th = i * 2.4,
                r = lerp(f * (12 + 24 * sqrt(m / 40)), 30 + f * 48, u),
                pr = ((i + 1) * z / a).floor() > (i * z / a).floor();
            s.ball(o0 + Offset(cos(th), sin(th)) * r, 5.5, pr ? C.red : C.steel);
          }
          if (u < .15) s.glow(o0, 60, C.yellow, 1 - u / .15);
          s.text(name, const Offset(12, 24), size: 20, bold: true, c: C.yellow);
          s.text('Δm = ${fmt(s['Δm'], 5)} u', const Offset(388, 24), align: 1, bold: true);
          s.text('E_b = ${fmt(s['E_b'], 5)} MeV', const Offset(388, 46), align: 1, bold: true, c: C.teal);
          s.text('ε = ${fmt(s['ε'], 4)} MeV', const Offset(388, 68), align: 1, bold: true, c: C.orange, size: 14);
          final pl = s.plot(const Rect.fromLTWH(200, 95, 185, 155), 0, 245, 0, 9.5, x: 'A', y: 'E_b / A, MeV');
          pl.pts([for (var q = 6; q <= 240; q += 2) (q * 1.0, weizsacker((q / (1.98 + .0155 * pow(q, 2 / 3))).round(), q) / q)], C.teal, w: 1.8);
          for (final e in nuclides) {
            pl.dot(e.$3 * 1.0, (e.$2 * _mH + (e.$3 - e.$2) * _mN - e.$4) * _uMeV / e.$3, C.blue, size: 2);
          }
          pl.dot(a * 1.0, s['ε'], C.yellow, size: 5);
          s.caption(tr('енергия се освобождава при движение към върха на кривата', 'energy is released when moving toward the peak of the curve'));
        },
      ),
    ],
  ),
  Entry(
    'nu.fission',
    Cat.nuclear,
    Level.school,
    const Tx('Ядрено делене', 'Nuclear fission'),
    const Tx(
      'Бавен неутрон кара ²³⁵U да се раздели на две по-леки ядра и няколко неутрона, като освобождава енергия. Изкуствено регулиране на неутроните поддържа реакцията постоянна.',
      'A slow neutron splits ²³⁵U into two lighter nuclei and several neutrons, releasing energy. Controlling the neutrons keeps the reaction steady.',
    ),
    formula: r'\t{n + ²³⁵U → ¹⁴¹Ba + ⁹²Kr + 3n}',
    tags: 'верижна реакция реактор уран chain reaction reactor uranium',
    src: ['krane:13', 'ame'],
    cond: _edu,
    limits: const Tx(
      'Представен е само един от многото канали на делене; развитието на верижната реакция е чисто математически модел.',
      'Only one of many fission channels is shown; the chain reaction is a purely mathematical model.',
    ),
    uses: const Tx('Ядрени електроцентрали.', 'Nuclear power plants.'),
    demos: [
      SceneDemo(
        [
          p('k', 'коефициент на размножение', 'multiplication factor', '', 1, .5, 1.5),
          p('g', 'брой поколения', 'number of generations', '', 6, 1, 12, integer: true),
          p('P', 'топлинна мощност', 'thermal power', 'MW', 3000, 1, 4000, scale: 1e6),
        ],
        [
          o('Δm', 'масов дефект', 'mass defect', 'u', (v) => 235.04392819 + _mN - 140.9144033 - 91.9261731 - 3 * _mN),
          o('Q', 'енергия на едно делене', 'energy per fission', 'MeV', (v) => v['Δm'] * _uMeV),
          o('n_f', 'деления за секунда', 'fissions per second', '1/s', (v) => v['P'] / (200 * _mev)),
          o('N_g', 'неутрони след g поколения (от 100)', 'neutrons after g generations (from 100)', '', (v) => 100.0 * pow(v['k'], v['g'])),
        ],
        (v) => [
          CalcStep(
            const Tx('Масов дефект', 'Mass defect'),
            formula: r'Δm = m_U - m_{Ba} - m_{Kr} - 2 m_n',
            vars: const {'m_U': 235.04392819, 'm_Ba': 140.9144033, 'm_Kr': 91.9261731, 'm_n': _mN},
            unit: 'u',
          ),
          CalcStep(
            const Tx('Енергия в момента на делене', 'Prompt energy release'),
            formula: r'Q = Δm·931.49410',
            unit: 'MeV',
            note: const Tx('Заедно с последващите разпади общо ≈ 200 MeV.', 'Together with later decays about 200 MeV in total.'),
          ),
          CalcStep(const Tx('Деления за секунда при 200 MeV', 'Fissions per second at 200 MeV'), formula: r'n_f = \frac{P}{200·10^6 e}', unit: '1/s'),
          st(
            'Неутрони след g поколения',
            'Neutrons after g generations',
            r'N_g = 100 k^g',
            'k = 1 – устойчив режим, k < 1 – затихва, k > 1 – нараства.',
            'k = 1 – steady, k < 1 – dies out, k > 1 – grows.',
          ),
        ],
        (s) {
          final u = cyc(s.t, 5);
          const o0 = Offset(125, 100);
          if (u < 1.2) {
            nucleus(s, o0, 92, 143, 44, t: s.t);
            s.ball(Offset(10 + u / 1.2 * 72, 100), 5.5, C.steel, 'n');
            s.text('²³⁵U', o0 + const Offset(0, 60), align: 0, bold: true);
          } else {
            final w = u - 1.2, d = w < .6 ? w * 40 : 24 + (w - .6) * 34;
            if (w > .55 && w < .95) s.glow(o0, 75, C.yellow, 1 - (w - .55) / .4);
            nucleus(s, o0 + Offset(-d, w * 4), 56, 85, 35, t: s.t);
            nucleus(s, o0 + Offset(d * 1.3, -w * 4), 36, 56, 29, t: s.t);
            if (w > .6) {
              s.text('¹⁴¹Ba', o0 + Offset(-d, 52), align: 0, bold: true, size: 10.5);
              s.text('⁹²Kr', o0 + Offset(d * 1.3, -44), align: 0, bold: true, size: 10.5);
              for (var i = 0; i < 3; i++) {
                final a = -.9 + i * 1.0;
                s.ball(o0 + Offset(cos(a), sin(a)) * ((w - .6) * 95), 5.5, C.steel, 'n');
              }
            }
          }
          s.text('Q = ${fmt(s['Q'], 4)} MeV', const Offset(388, 20), align: 1, c: C.yellow, bold: true, size: 14);
          final g = s['g'],
              top = 100 * max(1.05, pow(s['k'], g) * 1.1),
              pl = s.plot(const Rect.fromLTWH(55, 190, 315, 70), 0, g, 0, top, x: tr('поколение', 'generation'), y: tr('неутрони', 'neutrons'));
          for (var i = 0; i <= g; i++) {
            pl.dot(i * 1.0, 100.0 * pow(s['k'], i), s['k'] > 1.001 ? C.red : (s['k'] < .999 ? C.blue : C.green), size: 4);
          }
          pl.fn((x) => 100.0 * pow(s['k'], x), C.dim, w: 1);
          s.text(
            s['k'] > 1.001
                ? tr('надкритичен', 'supercritical')
                : (s['k'] < .999 ? tr('подкритичен', 'subcritical') : tr('критичен (устойчив)', 'critical (steady)')),
            const Offset(388, 170),
            align: 1,
            bold: true,
            c: s['k'] > 1.001 ? C.red : (s['k'] < .999 ? C.blue : C.green),
          );
        },
      ),
    ],
  ),
  Entry(
    'nu.fusion',
    Cat.nuclear,
    Level.school,
    const Tx('Ядрен синтез', 'Nuclear fusion'),
    const Tx(
      'Леки ядра се сливат в по-тежко и освобождават енергия. Нужна е огромна температура, за да преодолеят електрическото отблъскване.',
      'Light nuclei merge into a heavier one, releasing energy. A huge temperature is needed to overcome electric repulsion.',
    ),
    formula: r'\t{²H + ³H → ⁴He + n + Q}',
    tags: 'деутерий тритий слънце токамак deuterium tritium sun tokamak',
    src: ['krane:14', 'ame', 'chen'],
    cond: _edu,
    uses: const Tx('Енергията на звездите; експериментални реактори.', 'The energy of stars; experimental reactors.'),
    demos: [
      SceneDemo(
        [
          p('T', 'температура', 'temperature', 'MK', 150, 1, 1000, scale: 1e6, log: true),
          p('m', 'маса на горивото', 'fuel mass', 'mg', 1, .1, 1000, scale: 1e-6, log: true),
        ],
        [
          o('Δm', 'масов дефект', 'mass defect', 'u', (v) => 2.01410177784 + 3.01604928132 - 4.00260325413 - _mN),
          o('Q', 'енергия на една реакция', 'energy per reaction', 'MeV', (v) => v['Δm'] * _uMeV),
          o('E_n', 'енергия на неутрона', 'neutron energy', 'MeV', (v) => v['Q'] * 4.00260325413 / (4.00260325413 + _mN)),
          o('E_t', 'средна топлинна енергия', 'mean thermal energy', 'J', (v) => 1.5 * K.kB * v['T']),
          o('W', 'енергия от горивото', 'energy from the fuel', 'J', (v) => v['m'] / (5.03015 * K.u) * v['Q'] * _mev),
        ],
        (v) => [
          CalcStep(
            const Tx('Масов дефект', 'Mass defect'),
            formula: r'Δm = m_D + m_T - m_{He} - m_n',
            vars: const {'m_D': 2.01410177784, 'm_T': 3.01604928132, 'm_He': 4.00260325413, 'm_n': _mN},
            unit: 'u',
          ),
          CalcStep(const Tx('Енергия на реакцията', 'Reaction energy'), formula: r'Q = Δm·931.49410', unit: 'MeV'),
          CalcStep(
            const Tx('Енергия на неутрона', 'Neutron energy'),
            formula: r'E_n = Q \frac{m_{He}}{m_{He} + m_n}',
            vars: const {'m_He': 4.00260325413, 'm_n': _mN},
            unit: 'MeV',
          ),
          st('Средна топлинна енергия на частица', 'Mean thermal energy per particle', r'E_t = \frac{3}{2} k_B T'),
          CalcStep(
            const Tx('Енергия от цялото гориво', 'Energy from all the fuel'),
            formula: r'W = \frac{m}{5.03015 u} Q·10^6 e',
            vars: const {'u': K.u},
            unit: 'J',
          ),
        ],
        (s) {
          final u = cyc(s.t, 4.5);
          const o0 = Offset(200, 115);
          if (u < 1.6) {
            final d = 150 * (1 - u / 1.6) + 14;
            nucleus(s, o0 - Offset(d, 0), 1, 1, 15, t: s.t);
            nucleus(s, o0 + Offset(d, 0), 1, 2, 18, t: s.t);
            s.text('²H', o0 + Offset(-d, 30), align: 0, bold: true, c: C.teal);
            s.text('³H', o0 + Offset(d, 32), align: 0, bold: true, c: C.orange);
          } else {
            final w = u - 1.6;
            s.glow(o0, 95, C.yellow, clamp01(1 - w / 1.2));
            nucleus(s, o0 + Offset(-w * 18, w * 4), 2, 2, 20, t: s.t);
            s.ball(o0 + Offset(w * 72, -w * 16), 8, C.steel, 'n');
            s.text('⁴He  ${fmt(s['Q'] - s['E_n'], 3)} MeV', o0 + Offset(-w * 18, 34 + w * 4), align: 0, bold: true, c: C.red);
            s.text('n  ${fmt(s['E_n'], 3)} MeV', o0 + Offset(w * 60, -22 - w * 16), align: 0, bold: true);
          }
          // Йони в плазма – скоростта расте с √T.
          final sp = 14 * pow(s['T'] / 1e6, .33);
          for (var i = 0; i < 34 * s.q.particles; i++) {
            final a = rnd(i, 1) * 6.28, x = (rnd(i, 2) * 370 + cos(a) * sp * s.t) % 370, y = (rnd(i, 3) * 40 + sin(a) * sp * s.t * .2) % 40;
            s.circle(Offset(15 + x, 208 + y), 2.4, [C.teal, C.orange, C.blue][i % 3], fill: true);
          }
          s.rect(const Rect.fromLTRB(10, 202, 390, 254), C.violet, round: 8, w: 1.4);
          s.text(
            'T = ${fq(s['T'], 'K', 3)}   3kT/2 = ${fmt(s['E_t'] / K.e / 1000, 3)} keV',
            const Offset(200, 268),
            align: 0,
            bold: true,
            c: C.violet,
          );
          s.text('Q = ${fmt(s['Q'], 4)} MeV', const Offset(12, 20), c: C.yellow, bold: true, size: 14);
          s.text(s.val('W'), const Offset(388, 20), align: 1, c: C.teal, bold: true, size: 13);
        },
      ),
    ],
  ),
];

const _uMeV = 931.49410372;

double _chainB(double l1, double l2, double t) => (l1 / l2 - 1).abs() < 1e-6 ? l1 * t * exp(-l1 * t) : l1 / (l2 - l1) * (exp(-l1 * t) - exp(-l2 * t));

/// Пълно сечение на Клайн–Нишина за един електрон (m²).
double _kn(double e) {
  const re = 2.8179403205e-15;
  if (e < 1e-3) return 8 / 3 * pi * re * re * (1 - 2 * e);
  final l = log(1 + 2 * e);
  return 2 * pi * re * re * ((1 + e) / (e * e) * (2 * (1 + e) / (1 + 2 * e) - l / e) + l / (2 * e) - (1 + 3 * e) / sq(1 + 2 * e));
}

// Майчин нуклид, Z, A, дъщерен, маси (AME2020, u), уравнение.
const _alphas = [
  ('²²⁶Ra', 88, 226, '²²²Rn', 226.0254103, 222.0175782, '²²⁶Ra → ²²²Rn + α'),
  ('²³⁸U', 92, 238, '²³⁴Th', 238.0507870, 234.0435999, '²³⁸U → ²³⁴Th + α'),
  ('²¹⁰Po', 84, 210, '²⁰⁶Pb', 209.9828737, 205.9744652, '²¹⁰Po → ²⁰⁶Pb + α'),
  ('²⁴¹Am', 95, 241, '²³⁷Np', 241.0568293, 237.0481736, '²⁴¹Am → ²³⁷Np + α'),
];
const _betas = [
  ('¹⁴C', 6, 14, '¹⁴N', 14.0032419887, 14.0030740043, '¹⁴C → ¹⁴N + e⁻ + ν̄'),
  ('⁶⁰Co', 27, 60, '⁶⁰Ni', 59.9338155, 59.9307851, '⁶⁰Co → ⁶⁰Ni + e⁻ + ν̄'),
  ('¹⁸F', 9, 18, '¹⁸O', 18.000937325, 17.999159612, '¹⁸F → ¹⁸O + e⁺ + ν'),
];
