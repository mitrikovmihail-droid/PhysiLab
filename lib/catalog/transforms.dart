import 'kit.dart';

CircuitDemo _laplace(String kind) {
  final rc = kind == 'RC', rl = kind == 'RL';
  const rTotal = 20.000001, l = .1, cap = 10e-6;
  final alpha = rTotal / (2 * l), wd = sqrt(1 / (l * cap) - sq(alpha));
  final t = rc
      ? 20 * cap
      : rl
      ? l / rTotal
      : pi / wd;
  return tran(
    '$kind · стъпало',
    '$kind · step',
    () => loop(
      Ser([
        r('R1', 20),
        if (!rc) const El('L1', 'inductor', {'L': l, 'r': 1e-6}),
        if (!rl) const El('C1', 'capacitor', {'C': cap}),
      ]),
      p: const {'U': 5},
    ),
    (q) => t * 6,
    (c) {
      final u = c.p('U', 'U');
      final y = rl ? c.at('R1', t).cur : c.at('C1', t).u;
      final exact = rl
          ? u / rTotal * (1 - exp(-1))
          : rc
          ? u * (1 - exp(-1))
          : u * (1 + exp(-alpha * t));
      final vals = {'U': u, 'R': rc ? 20.0 : rTotal, 'C': cap, 'L': l, 'α': alpha, 'ω': wd, 't': t, 'X': exact, 'Y': y, 'Δ': y - exact};
      return [
        law(
          'Вход от покой',
          'Step from rest',
          'F(s) = U / s',
          'При t < 0 няма запасена енергия. Едностранно преобразуване при Re(s)>0. R включва съпротивлението на намотката.',
          'Zero stored energy before switching. Unilateral transform for Re(s)>0. R includes winding resistance.',
        ),
        if (rc || rl) ...[
          law('От делителя на импеданси', 'From the impedance divider', rc ? r'V(s) = \frac{U}{s(1+s R C)}' : r'I(s) = \frac{U}{s(R+s L)}'),
          c.st(
            'Времеконстанта',
            'Time constant',
            rc ? 't = R C' : 't = L / R',
            's',
            vals,
            'Полюсът на системата е −1/t. Разложете на прости дроби с полюси 0 и −1/t.',
            'System pole −1/t. Split into simple fractions at 0 and −1/t.',
          ),
          law('Обратна трансформация', 'Inverse transform', rc ? r'u(x) = U (1 - \e{-x/t})' : r'i(x) = (U/R) (1 - \e{-x/t})'),
        ] else ...[
          law('Серийна верига', 'Series loop', r'V(s) = \frac{U}{s(1+s R C+s^2 L C)}'),
          c.st('Затихване', 'Damping', 'α = R / (2 L)', '1/s', vals),
          c.st(
            'Честота на затихващите трептения',
            'Damped frequency',
            r'ω = \sqrt{1/(L C)-α^2}',
            'rad/s',
            vals,
            'Полюси −α ± jω. Само за недозатихващ режим.',
            'Poles −α ± jω. Underdamped regime only.',
          ),
          law('Обратна трансформация', 'Inverse transform', r'u(x) = U (1 - \e{-α x} (cos(ω x) + (α/ω) sin(ω x)))'),
          c.st('Първи максимум при положително U', 'First peak for positive U', 't = π / ω', 's', vals),
        ],
        c.st(
          'Аналитично при x = t',
          'Analytical at x = t',
          rc
              ? r'X = U (1 - \e{-1})'
              : rl
              ? r'X = (U/R) (1 - \e{-1})'
              : r'X = U (1 + \e{-α t})',
          rl ? 'A' : 'V',
          vals,
        ),
        c.st(
          'Числено минус аналитично',
          'Numerical minus analytical',
          'Δ = Y - X',
          rl ? 'A' : 'V',
          vals,
          'Y от времевия решател при същия момент.',
          'Y from the transient solver at the same instant.',
        ),
      ];
    },
    knobs: const ['U.U'],
    probes: [if (rl) const Probe.i('R1') else const Probe.u('C1')],
    n: 2400,
  );
}

/// Series ESR/ESL/C, or a lossy winding shunted by stray capacitance.
/// The short open cable uses the same lumped series topology as the capacitor.
(double, double) impedance(double f, double r, double l, double c, bool parallel) {
  final w = 2 * pi * f, x = w * l - 1 / (w * c);
  if (!parallel) return (sqrt(r * r + x * x), atan2(x, r));
  final d = r * r + sq(w * l), g = r / d, b = w * c - w * l / d;
  return (1 / sqrt(g * g + b * b), -atan2(b, g));
}

SceneDemo _stray(String kind, Tx title) {
  final coil = kind == 'L';
  (double, double) z(Vals v, double f) => impedance(f, v['R'], v['L'], v['C'], coil);
  return SceneDemo(
    [
      p('R', 'серийни загуби', 'series loss', 'Ω', .5, .1, 2),
      p('L', 'индуктивност', 'inductance', 'µH', coil ? 10 : .1, .1, 50, scale: 1e-6, log: true),
      p('C', 'капацитет', 'capacitance', 'nF', coil ? 0.1 : 10, .1, 20, scale: 1e-9, log: true),
      p('f', 'честота', 'frequency', 'MHz', 1, .001, 100, scale: 1e6, log: true),
    ],
    [
      o('f_0', 'собствена честота без загуби', 'lossless resonance', 'Hz', (v) => 1 / (2 * pi * sqrt(v['L'] * v['C']))),
      o('f_r', 'нулева реактивност', 'zero reactance', 'Hz', (v) => coil ? sqrt(1 / (v['L'] * v['C']) - sq(v['R'] / v['L'])) / (2 * pi) : v['f_0']),
      o('Z', 'модул', 'magnitude', 'Ω', (v) => z(v, v['f']).$1),
      o('φ', 'фаза', 'phase', 'rad', (v) => z(v, v['f']).$2),
      if (kind == 'wire') ...[
        o('ℓ', 'дължина при 2/3 c', 'length at 2/3 c', 'm', (v) => 2 / 3 * K.c * sqrt(v['L'] * v['C'])),
        o('n', 'дължини на вълната в кабела', 'wavelengths along the cable', '', (v) => v['f'] * sqrt(v['L'] * v['C'])),
      ],
      o('Z_i', 'идеален модул', 'ideal magnitude', 'Ω', (v) => coil ? 2 * pi * v['f'] * v['L'] : 1 / (2 * pi * v['f'] * v['C'])),
    ],
    (v) => [
      law('Еквивалентна схема', 'Equivalent network', coil ? '1/Z = 1/(R+j ω L) + j ω C' : 'Z = R + j (ω L - 1/(ω C))'),
      st('Без загуби', 'Lossless', r'f_0 = 1 / (2 π \sqrt{L C})'),
      if (coil) st('Нулева реактивна проводимост', 'Zero susceptance', r'f_r = \sqrt{1/(L C) - (R/L)^2} / (2 π)'),
      if (kind == 'wire') ...[
        st('Дължина от общите L и C', 'Length from total L and C', r'ℓ = \frac{2}{3} c \sqrt{L C}'),
        st(
          'Електрическа дължина',
          'Electrical length',
          r'n = f \sqrt{L C}',
          v['n'] < .1
              ? 'Под 1/10 от вълната: съсредоточеният модел е приложим.'
              : 'Над 1/10 от вълната: нужна е разпределена линия, показаната крива вече не важи.',
          v['n'] < .1
              ? 'Below 1/10 of a wavelength: the lumped model applies.'
              : 'Above 1/10 of a wavelength: a distributed line is needed, the curve no longer holds.',
        ),
      ],
      st('Идеален елемент', 'Ideal element', coil ? 'Z_i = 2 π f L' : 'Z_i = 1 / (2 π f C)'),
    ],
    (s) {
      s.mid(coil ? '(R + L) ∥ C' : 'R — L — C', const Offset(200, 24), c: C.yellow);
      final plot = s.plot(const Rect.fromLTWH(56, 60, 294, 166), 3, 8, -3, 8, x: 'lg(f/Hz)', y: 'lg(|Z|/Ω)');
      double freq(double k) => pow(10, k).toDouble();
      plot.fn((k) => log(z(s.v, freq(k)).$1) / ln10, C.teal);
      plot.fn((k) => log(coil ? 2 * pi * freq(k) * s['L'] : 1 / (2 * pi * freq(k) * s['C'])) / ln10, C.orange);
      s.circle(plot.at(log(s['f']) / ln10, log(s['Z']) / ln10), 4, C.yellow, fill: true);
      s.mid(tr('Идеален', 'Ideal'), const Offset(114, 263), c: C.orange);
      s.mid('φ = ${fq(s['φ'] * 180 / pi, '°', 4)}', const Offset(274, 263), c: C.teal);
    },
    title: title,
  );
}

final transforms = [
  Entry(
    'dc.laplace',
    Cat.dcCircuits,
    Level.university,
    const Tx('Преобразуване на Лаплас', 'Laplace transform'),
    const Tx(
      'От стъпало в s-областта до първия максимум или една времеконстанта. Сравнете с преходната симулация.',
      'From a step in the s domain to one time constant or the first peak. Compare with transient simulation.',
    ),
    tags: 'RC RL RLC преходни процеси poles transient',
    formula: 'F(s) = U / s',
    src: ['sadiku'],
    cond: const Tx(
      'Линейни вериги с нулеви начални условия и постоянно стъпало. Само показаните рационални функции.',
      'Linear circuits at rest driven by a step. Only the rational functions shown.',
    ),
    demos: [
      for (final k in ['RC', 'RL', 'RLC']) _laplace(k),
    ],
  ),
  Entry(
    'ac.parasitics',
    Cat.acCircuits,
    Level.university,
    const Tx('Паразитни капацитети и индуктивности', 'Parasitic capacitance and inductance'),
    const Tx(
      'Сравнете модула и фазата на импеданса с идеален елемент. Преместете честотата около собствения резонанс.',
      'Compare impedance magnitude and phase to an ideal element. Sweep across self-resonance.',
    ),
    tags: 'ESR ESL кабел бобина кондензатор coil capacitor cable',
    formula: r'f_0 = 1 / (2 π \sqrt{L C})',
    src: ['sadiku', 'up2:15'],
    cond: const Tx(
      'Съсредоточени параметри. Къс отворен кабел е апроксимиран със серийни R,L и краен C само при дължина много под вълновата.',
      'Lumped elements. An open cable is approximated by series R,L and end capacitance only far below a wavelength.',
    ),
    demos: [
      _stray('C', const Tx('Кондензатор', 'Capacitor')),
      _stray('L', const Tx('Бобина', 'Coil')),
      _stray('wire', const Tx('Къс кабел', 'Short cable')),
    ],
  ),
];
