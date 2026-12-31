import 'kit.dart';

const _field = Tx(
  'Вакуум, SI. Дивергенцията е поток на единица обем, ротацията е ориентирана циркулация на единица площ. Сравнете с интегралните уравнения на Максуел.',
  'Vacuum in SI units. Divergence is flux per unit volume. Curl is oriented circulation per unit area. Compare with the integral Maxwell equations.',
);
const _local = Tx(
  'Локални аналитични полета с цилиндрична или сферична симетрия. Не се решава обща тримерна гранична задача.',
  'Local analytic fields with cylindrical or spherical symmetry. No general 3D boundary problem is solved.',
);

/// Посока на полето в точка [r] от екрана (y надолу) при положителна
/// дивергенция или ротация. Оста z сочи към нас, затова положителната ротация
/// е обратно на часовниковата стрелка.
Offset localFieldDirection(int mode, Offset r) => switch (mode) {
  0 => r,
  1 => Offset(r.dx, -r.dy),
  _ => Offset(r.dy, -r.dx),
};

void _vectors(Pen s, int mode, double strength, String label) {
  const center = Offset(200, 148);
  s.circle(center, 93, C.steel);
  for (int j = -2; j <= 2; j++) {
    for (int k = -2; k <= 2; k++) {
      final r = Offset(j * 40, k * 40);
      if (r.distance > 94 || r.distance == 0) continue;
      final direction = localFieldDirection(mode, r);
      final a = center + r;
      if (strength.abs() > 1e-10) s.arrow(a, a + direction * strength * .32, mode.isEven ? C.yellow : C.teal, w: 1.6);
    }
  }
  s.mid(label, const Offset(200, 22), size: 15, bold: true);
  s.mid('r = ${fq(s['r'], 'm', 3)}', const Offset(200, 267));
  if (mode >= 2) s.mid(const Tx('⊙ z към нас', '⊙ z towards us').s, const Offset(340, 60));
}

final fieldLaws = [
  Entry(
    'em.maxwellLocal',
    Cat.em,
    Level.university,
    const Tx('Диференциални уравнения на Максуел', 'Differential Maxwell equations'),
    const Tx(
      'Локалните източници на електричното поле са зарядите. Променливите полета се свързват чрез ротациите. E и B са вектори, ρ е обемна плътност на заряда, J е плътност на тока.',
      'Charges source the electric field locally. Time-varying fields couple through curls. E and B are vectors, ρ is volume charge density and J is current density.',
    ),
    tags: 'дивергенция ротация Максуел ток на отместване divergence curl displacement current',
    cond: _field,
    limits: _local,
    src: ['up2:16', 'up2:6'],
    demos: [for (var j = 0; j < 4; j++) _fieldDemo(j)],
  ),
  Entry(
    'em.poynting',
    Cat.em,
    Level.university,
    const Tx('Вектор на Пойнтинг', 'Poynting vector'),
    const Tx(
      'Потокът на електромагнитна енергия е S = E × H. Във вакуум H = B/μ₀. При обръщане на разпространението се обръщат H и S.',
      'Electromagnetic energy flux is S = E × H. In vacuum H = B/μ₀. Reversing propagation reverses H and S.',
    ),
    formula: r'S_m = \frac{E_0^2}{2 μ_0 c}',
    tags: 'поток интензитет energy flux intensity',
    cond: const Tx('Плоска синусоидална вълна във вакуум, площ перпендикулярна на лъча.', 'Sinusoidal plane wave in vacuum crossing a normal area.'),
    src: ['up2:16'],
    demos: [
      SceneDemo(
        [
          p('E_0', 'амплитуда на полето', 'field amplitude', 'V/m', 100, 1, 1000, log: true),
          p('A', 'площ', 'area', 'm²', .1, .01, 1),
          p('d', 'посока 0 надясно, 1 наляво', 'direction 0 right, 1 left', '', 0, 0, 1, integer: true),
        ],
        [
          o('H_0', 'амплитуда на H', 'magnetic field amplitude', 'A/m', (v) => v['E_0'] / (K.mu0 * K.c)),
          o('S_m', 'среден модул', 'mean magnitude', 'W/m²', (v) => v['E_0'] * v['H_0'] / 2),
          o('P', 'средна мощност', 'mean power', 'W', (v) => v['S_m'] * v['A']),
        ],
        (v) => [
          st('Магнитно поле', 'Magnetic field', r'H_0 = E_0 / (μ_0 c)'),
          st('Среден поток', 'Mean flux', 'S_m = E_0 H_0 / 2'),
          st(
            'Пренесена мощност',
            'Transmitted power',
            'P = S_m A',
            'В стационарна вълна без поглъщане еднакви успоредни сечения пропускат еднаква средна мощност.',
            'With no absorption, equal parallel sections of this travelling wave transmit equal mean power.',
          ),
        ],
        (s) {
          final dir = 1 - 2 * s['d'];
          final phi = 2 * pi * s.t / 4;
          final a = s.plot(const Rect.fromLTWH(44, 40, 326, 82), 0, 2, -1, 1, x: 'x/λ', y: 'E/E₀');
          a.fn((x) => cos(2 * pi * x - dir * phi), C.blue);
          final b = s.plot(const Rect.fromLTWH(44, 162, 326, 75), 0, 2, 0, 2 * s['S_m'], x: 'x/λ', y: '|S| (W/m²)');
          b.fn((x) => 2 * s['S_m'] * sq(cos(2 * pi * x - dir * phi)), C.orange);
          final shift = Offset(dir * 80, 0);
          s.arrow(const Offset(200, 265) - shift, const Offset(200, 265) + shift, C.teal, label: 'S');
        },
      ),
    ],
  ),
];

SceneDemo _fieldDemo(int j) {
  const names = [
    Tx('Електричен поток', 'Electric flux'),
    Tx('Магнитен поток', 'Magnetic flux'),
    Tx('Индукция', 'Induction'),
    Tx('Ток на отместване', 'Displacement current'),
  ];
  return SceneDemo(
    [
      p('r', 'радиус', 'radius', 'cm', 10, 1, 50, scale: .01),
      if (j == 0) p('ρ', 'плътност на заряда', 'charge density', 'nC/m³', 2, -10, 10, scale: 1e-9),
      if (j == 1) p('a', 'градиент', 'gradient', 'T/m', .5, -1, 1),
      if (j == 2) p('b', 'производна на B по време', 'magnetic field rate', 'T/s', 3, -10, 10),
      if (j == 3) ...[
        p('J', 'плътност на тока', 'current density', 'A/m²', .02, -.1, .1),
        p('u', 'производна на E по време', 'electric field rate', 'GV/(m·s)', 5, -10, 10, scale: 1e9),
      ],
    ],
    [
      if (j == 0) ...[
        o('D', 'дивергенция на E', 'divergence of E', 'V/m²', (v) => v['ρ'] / K.eps0),
        o('E', 'радиално поле', 'radial field', 'V/m', (v) => v['D'] * v['r'] / 3),
      ],
      if (j == 1) ...[
        o('D', 'дивергенция на B', 'divergence of B', 'T/m', (v) => v['a'] - v['a']),
        o('B', 'поле при (r,0)', 'field at (r,0)', 'T', (v) => v['a'] * v['r']),
      ],
      if (j == 2) ...[
        o('D', 'ротация на E по z', 'z curl of E', 'V/m²', (v) => -v['b']),
        o('E', 'тангенциално поле', 'tangential field', 'V/m', (v) => v['D'] * v['r'] / 2),
      ],
      if (j == 3) ...[
        o('J_d', 'плътност на тока на отместване', 'displacement current density', 'A/m²', (v) => K.eps0 * v['u']),
        o('D', 'ротация на B по z', 'z curl of B', 'T/m', (v) => K.mu0 * (v['J'] + v['J_d'])),
        o('B', 'тангенциално поле', 'tangential field', 'T', (v) => v['D'] * v['r'] / 2),
      ],
    ],
    (v) => switch (j) {
      0 => [st('div E = ρ/ε₀', 'div E = ρ/ε₀', 'D = ρ / ε_0'), st('В равномерно заредена сфера', 'Inside a uniformly charged sphere', 'E = D r / 3')],
      1 => [
        st(
          'div B = 0',
          'div B = 0',
          'D = a - a',
          'B = (ax, −ay, 0). Потокът през затворена повърхност е нула.',
          'B = (ax, −ay, 0). The net flux through a closed surface is zero.',
        ),
        st('По оста x', 'On the x axis', 'B = a r'),
      ],
      2 => [
        st('rot E = −∂B/∂t', 'curl E = −∂B/∂t', 'D = -b'),
        st('Поле при равномерно променяща се индукция по z', 'Uniform axial magnetic field ramp', 'E = D r / 2'),
      ],
      _ => [
        st('Променливо E по z', 'Time-varying axial E', 'J_d = ε_0 u'),
        st('rot B = μ₀(J + ε₀∂E/∂t)', 'curl B = μ₀(J + ε₀∂E/∂t)', 'D = μ_0 (J + J_d)'),
        st('В равномерна цилиндрична област', 'Inside a uniform cylindrical region', 'B = D r / 2'),
      ],
    },
    (s) => _vectors(s, j, switch (j) {
      0 => s['ρ'] / 1e-8,
      1 => s['a'],
      2 => -s['b'] / 10,
      _ => (s['J'] + s['J_d']) / .2,
    }, ['div E = ρ/ε₀', 'div B = 0', 'rot E = −∂B/∂t', 'rot B = μ₀(J + ε₀∂E/∂t)'][j]),
    title: names[j],
  );
}
