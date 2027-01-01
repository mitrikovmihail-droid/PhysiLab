import 'kit.dart';

const _noIron = Tx('Загубите в желязото и насищането не се моделират.', 'Iron losses and saturation are not modelled.');

/// Напречен разрез на машина: статор с [n] полюса/намотки.
void _stator(Pen s, Offset o, double r) {
  s.circle(o, r + 26, C.steel.withValues(alpha: .35), w: 18);
  s.circle(o, r + 35, C.dim, w: 1.2);
  s.circle(o, r + 16, C.dim, w: 1.2);
}

/// Намотка в прорез: точка – ток към нас, кръстче – навътре; яркостта е |i|.
void _slot(Pen s, Offset o, double i, Color c, [String? label]) {
  s.circle(o, 9, C.bg2, fill: true);
  s.circle(o, 9, c.withValues(alpha: .25 + .6 * i.abs().clamp(0, 1)), fill: true);
  s.circle(o, 9, c, w: 1.4);
  if (i > .03) s.circle(o, 2.6, C.text, fill: true);
  if (i < -.03) {
    s.line(o + const Offset(-4, -4), o + const Offset(4, 4), C.text, 1.6);
    s.line(o + const Offset(-4, 4), o + const Offset(4, -4), C.text, 1.6);
  }
  if (label != null) s.mid(label, o + const Offset(0, 0), size: 8, c: C.dim, aux: true);
}

Offset _pol(Offset o, double r, double a) => o + Offset(r * cos(a), -r * sin(a));

/// Ротор с постоянен магнит.
void _magnet(Pen s, Offset o, double r, double a) {
  final d = Offset(cos(a), -sin(a)), n = Offset(d.dy, -d.dx) * 13;
  s.poly([o + n, o + d * r + n, o + d * r - n, o - n], C.red, fill: true, close: true);
  s.poly([o + n, o - d * r + n, o - d * r - n, o - n], C.blue, fill: true, close: true);
  s.mid('N', o + d * (r * .68), bold: true, size: 13);
  s.mid('S', o - d * (r * .68), bold: true, size: 13);
  s.circle(o, 6, C.steel, fill: true);
}

/// Показва се забавено: най-много [vis] оборота в секунда.
double _slow(double n, [double vis = .25]) => n == 0 ? 0 : n.sign * min(vis, n.abs());

Schematic _motor(Map<String, double> p, {double u = 12, String? pwm}) => loop(
  Ser([
    if (pwm != null) const El('S1', 'pwm', {'f': 2000, 'D': .5}),
    if (pwm == null) const El('S1', 'tswitch', {'t0': .002}),
    El('M1', 'motor', p),
  ]),
  p: {'U': u},
);

List<CalcStep> _motorSteps(CircuitCtx c) {
  double q(String k) => c.p('M1', k);
  final u = c.p('U', 'U'), k = q('kφ'), r = q('Ra'), d = k * k + r * q('b'), w = max(0, (u * k - r * q('M')) / d).toDouble();
  final v = {
    'k': k,
    'R_a': r,
    'M': q('M'),
    'b': q('b'),
    'J': q('J'),
    'ω': w,
    'n': w * 30 / pi,
    'I_p': u / r,
    'τ_m': q('J') * r / d,
    'I': (q('M') + q('b') * w) / k,
  };
  if (u / r * k <= q('M')) {
    return [
      say(
        'Двигателят не тръгва',
        'The motor does not start',
        r'k \frac{U}{R_a} ≤ M',
        'Пусковият момент е по-малък от товарния.',
        'The starting torque is below the load torque.',
      ),
    ];
  }
  return [
    c.st(
      'Най-голям пусков ток',
      'Maximum starting current',
      r'I_p = \frac{U}{R_a}',
      'A',
      v,
      'В началото роторът не се върти и няма обратно ЕДН.',
      'At first the rotor is still and there is no back EMF.',
    ),
    c.st('Електромеханична времеконстанта', 'Electromechanical time constant', r'τ_m = \frac{J R_a}{k^2 + R_a b}', 's', v),
    c.st(
      'Установена ъглова скорост',
      'Steady angular speed',
      r'ω = \frac{U k - R_a M}{k^2 + R_a b}',
      'rad/s',
      v,
      'Обратното ЕДН kω намалява тока, докато моментите се изравнят.',
      'The back EMF kω lowers the current until the torques balance.',
    ),
    c.st('Обороти', 'Speed', r'n = \frac{30 ω}{π}', 'min⁻¹', v),
    c.st('Установен ток', 'Steady current', r'I = \frac{M + b ω}{k}', 'A', v),
  ];
}

final electromech = <Entry>[
  Entry(
    'me.dcmotor',
    Cat.electromech,
    Level.school,
    const Tx('Двигател за постоянен ток', 'DC motor'),
    const Tx(
      'Токът в магнитно поле създава въртящ момент. При въртене се появява обратно ЕДН, което ограничава тока.',
      'A current in a magnetic field creates torque. Rotation induces a back EMF that limits the current.',
    ),
    part: 'motor',
    formula: r'U = R_a I + k ω',
    tags: 'мотор обратно ЕДН момент back EMF torque',
    src: ['chapman', 'up2:11'],
    cond: const Tx('Постоянни магнити, вискозно триене, постоянен товарен момент.', 'Permanent magnets, viscous friction, constant load torque.'),
    limits: _noIron,
    uses: const Tx('Играчки, автомобили, инструменти.', 'Toys, cars, tools.'),
    demos: [
      tran(
        'Пускане',
        'Starting',
        () => _motor(const {}),
        (q) => .002 + 6 * max(q('M1', 'J') * q('M1', 'Ra') / (sq(q('M1', 'kφ')) + q('M1', 'Ra') * q('M1', 'b')), q('M1', 'La') / q('M1', 'Ra')),
        _motorSteps,
        knobs: const ['U.U', 'M1.M', 'M1.J', 'M1.Ra', 'M1.kφ'],
        probes: const [
          Probe.i('M1'),
          Probe.x('M1', 1, 'rad/s', label: 'ω(M1)'),
        ],
        n: 3000,
      ),
      SceneDemo(
        [
          p('U', 'напрежение', 'voltage', 'V', 12, 3, 24),
          p('k', 'константа', 'constant', 'V·s/rad', .05, .02, .1),
          p('R_a', 'съпротивление', 'resistance', 'Ω', 2, .5, 6),
          p('M', 'товарен момент', 'load torque', 'mN·m', 50, 0, 80, scale: 1e-3),
        ],
        [
          o('I', 'ток', 'current', 'A', (v) => min(v['M'] / v['k'], v['U'] / v['R_a'])),
          o('ω', 'ъглова скорост', 'angular speed', 'rad/s', (v) => (v['U'] - v['R_a'] * v['I']) / v['k']),
          o('P', 'механична мощност', 'mechanical power', 'W', (v) => v['k'] * v['I'] * v['ω']),
          o('η', 'КПД', 'efficiency', '', (v) => v['I'] == 0 ? 0 : v['P'] / (v['U'] * v['I'])),
        ],
        (v) => v['M'] / v['k'] > v['U'] / v['R_a']
            ? [
                law('Роторът е спрян', 'The rotor is stalled', r'k \frac{U}{R_a} < M', 'Моментът не достига.', 'The torque is insufficient.'),
                st('Ток при спрян ротор', 'Stall current', r'I = \frac{U}{R_a}'),
              ]
            : [
                st('Ток за товара', 'Current for the load', r'I = \frac{M}{k}'),
                st('Ъглова скорост', 'Angular speed', r'ω = \frac{U - R_a I}{k}'),
                st('Механична мощност', 'Mechanical power', r'P = k I ω'),
                if (v['I'] > 0) st('КПД', 'Efficiency', r'η = \frac{P}{U I}'),
              ],
        (s) {
          final w0 = s['U'] / s['k'], m0 = s['k'] * s['U'] / s['R_a'];
          final g = s.plot(const Rect.fromLTWH(45, 30, 330, 215), 0, m0 * 1.1 * 1e3, 0, w0 * 1.15, x: 'M, mN·m', y: 'ω, rad/s');
          g.fn((m) => m * 1e-3 > m0 ? 0 : w0 * (1 - m * 1e-3 / m0), C.teal, w: 2.6);
          g.fn((m) => m * 1e-3 > m0 ? 0 : m * 1e-3 * w0 * (1 - m * 1e-3 / m0) / (m0 * w0 / 4) * w0 * .9, C.orange, w: 2);
          g.dot(min(s['M'], m0) * 1e3, s['ω'], C.yellow, guides: true, label: '${fmt(s['ω'] * 30 / pi, 3)} min⁻¹');
          s.mid(tr('скорост', 'speed'), g.at(m0 * 150, w0 * .96), c: C.teal);
          s.mid(tr('мощност', 'power'), g.at(m0 * 500, w0 * .8), c: C.orange);
          final o0 = const Offset(330, 75);
          s.circle(o0, 26, C.dim, w: 2);
          final a = s.t * 2 * pi * _slow(s['ω'] / 2 / pi, .8);
          for (var i = 0; i < 3; i++) {
            s.line(o0, _pol(o0, 24, -a + i * 2 * pi / 3), C.yellow, 3);
          }
        },
        title: const Tx('Механична характеристика', 'Torque–speed characteristic'),
      ),
    ],
  ),
  Entry(
    'me.brushed',
    Cat.electromech,
    Level.school,
    const Tx('Четков двигател и колектор', 'Brushed motor and commutator'),
    const Tx(
      'Колекторът обръща тока в намотката на всеки половин оборот, затова моментът действа винаги в една посока.',
      'The commutator reverses the coil current every half turn, so the torque always acts in one direction.',
    ),
    part: 'brushed',
    formula: r'M = N B S I |\sin θ|',
    tags: 'четки колектор commutator brushes loop',
    src: ['up2:11', 'chapman'],
    cond: const Tx('Една намотка в еднородно поле.', 'One coil in a uniform field.'),
    limits: const Tx('Реалните ротори имат много намотки и почти постоянен момент.', 'Real rotors have many coils and nearly constant torque.'),
    uses: const Tx('Електроинструменти, стартери.', 'Power tools, starters.'),
    demos: [
      SceneDemo(
        [
          p('B', 'магнитна индукция', 'flux density', 'T', .3, .05, 1),
          p('I', 'ток', 'current', 'A', 2, .2, 10),
          p('N', 'навивки', 'turns', '', 50, 1, 200, integer: true),
          p('S', 'площ', 'area', 'cm²', 20, 2, 100, scale: 1e-4),
        ],
        [
          o('M_m', 'най-голям момент', 'peak torque', 'N·m', (v) => v['N'] * v['B'] * v['S'] * v['I']),
          o('M_sr', 'среден момент', 'mean torque', 'N·m', (v) => 2 * v['M_m'] / pi),
        ],
        (v) => [
          st('Най-голям момент', 'Peak torque', r'M_m = N B S I'),
          st(
            'Среден момент с колектор',
            'Mean torque with a commutator',
            r'M_{sr} = \frac{2 M_m}{π}',
            'Без колектор средният момент би бил нула.',
            'Without a commutator the mean torque would be zero.',
          ),
        ],
        (s) {
          const o0 = Offset(150, 110);
          final a = s.t * .9, sg = sin(a) >= 0 ? 1.0 : -1.0;
          s.block(const Rect.fromLTWH(10, 50, 44, 120), C.red, 'N');
          s.block(const Rect.fromLTWH(246, 50, 44, 120), C.blue, 'S');
          for (var i = 0; i < 5; i++) {
            s.arrow(Offset(60, 62.0 + i * 24), Offset(240, 62.0 + i * 24), C.violet.withValues(alpha: .3), w: 1.2);
          }
          // a – ъгъл между нормалата на намотката и полето.
          final d = Offset(-sin(a), -cos(a));
          final p1 = o0 + d * 58, p2 = o0 - d * 58;
          s.line(p1, p2, C.orange, 5);
          _slot(s, p1, -sg, C.orange);
          _slot(s, p2, sg, C.orange);
          final f = 40 * s['I'] / 10 + 14;
          s.vec(p1, 0, sg * f * (1), C.green, label: 'F');
          s.vec(p2, 0, -sg * f, C.green, label: 'F');
          // Колектор
          s.path(Path()..addArc(Rect.fromCircle(center: o0, radius: 15), -a - pi / 2 + .2, pi - .4), C.yellow, w: 6);
          s.path(Path()..addArc(Rect.fromCircle(center: o0, radius: 15), -a + pi / 2 + .2, pi - .4), C.steel, w: 6);
          s.rect(Rect.fromCenter(center: o0 + const Offset(0, -25), width: 12, height: 12), C.dim, fill: true);
          s.rect(Rect.fromCenter(center: o0 + const Offset(0, 25), width: 12, height: 12), C.dim, fill: true);
          final g = s.plot(const Rect.fromLTWH(45, 205, 330, 65), 0, 2, 0, 1.15, x: 'θ/2π', y: 'M');
          g.fn((x) => sin(2 * pi * x).abs(), C.green, w: 2.2);
          g.hline(2 / pi, C.yellow, tr('средно', 'mean'));
          final x = a / 2 / pi % 2;
          g.dot(x, sin(2 * pi * x).abs(), C.green);
          s.mid('M = ${fq(s['M_m'] * sin(a).abs(), 'N·m', 3)}', const Offset(345, 90), c: C.green, bold: true, size: 13);
          s.mid(sg > 0 ? tr('ток →', 'current →') : tr('ток ←', 'current ←'), const Offset(345, 115), c: C.orange);
        },
      ),
      tran(
        'Рамка с колектор',
        'Split-ring commutator',
        () => loop(const El('M1', 'brushed'), p: const {'U': 6}),
        (q) => .25,
        (c) {
          final d = c.at('M1', c.run!.last.t);
          return [
            c.st(
              'Загуби в намотката',
              'Copper loss',
              r'P = I^2 R',
              'W',
              {'I': d.cur, 'R': d.p['Ra']!, 'P': d.cur * d.cur * d.p['Ra']!},
              'Една рамка. При обръщане на тока механичният коефициент е k|cos θ|. Ъгълът е от предишната стъпка.',
              'One loop with current reversal. The coupling uses k|cos θ| at the previous angle.',
            ),
          ];
        },
        knobs: const ['M1.M', 'M1.J', 'M1.Ra'],
        probes: const [Probe.i('M1'), Probe.x('M1', 1, 'rad/s')],
      ),
    ],
  ),
  Entry(
    'me.bldc',
    Cat.electromech,
    Level.university,
    const Tx('Безчетков двигател (BLDC)', 'Brushless DC motor (BLDC)'),
    const Tx(
      'Магнитите са в ротора, а електронен контролер превключва фазите според положението му.',
      'The magnets are on the rotor and an electronic controller switches the phases according to its position.',
    ),
    formula: r'ω = \frac{U - R I}{k}',
    tags: 'дрон контролер Хол комутация drone ESC six-step',
    part: 'bldc',
    src: ['mohan', 'chapman'],
    cond: const Tx(
      'Шестстъпкова комутация, трапецовидно ЕДН, два активни фазови проводника.',
      'Six-step commutation, trapezoidal EMF, two active phases.',
    ),
    limits: const Tx('Комутационните пулсации на момента не се моделират.', 'Commutation torque ripple is not modelled.'),
    uses: const Tx('Дронове, вентилатори, електромобили.', 'Drones, fans, electric vehicles.'),
    demos: [
      SceneDemo(
        [
          p('U', 'напрежение', 'voltage', 'V', 24, 6, 48),
          p('k', 'константа (междуфазна)', 'constant (line-to-line)', 'V·s/rad', .04, .01, .1),
          p('R', 'съпротивление между фазите', 'line-to-line resistance', 'Ω', .4, .05, 1),
          p('M', 'товарен момент', 'load torque', 'N·m', .1, 0, .2),
        ],
        [
          o('I', 'ток', 'current', 'A', (v) => min(v['M'] / v['k'], v['U'] / v['R'])),
          o('ω', 'ъглова скорост', 'angular speed', 'rad/s', (v) => (v['U'] - v['R'] * v['I']) / v['k']),
          o('n', 'обороти', 'speed', 'min⁻¹', (v) => v['ω'] * 30 / pi),
          o('f_e', 'електрическа честота (2 полюса)', 'electrical frequency (2 poles)', 'Hz', (v) => v['ω'] / 2 / pi),
        ],
        (v) => [
          if (v['M'] / v['k'] <= v['U'] / v['R'])
            st('Ток за товара', 'Current for the load', r'I = \frac{M}{k}')
          else
            st('Ротор – спрян', 'Rotor stalled', r'I = \frac{U}{R}'),
          st('Ъглова скорост', 'Angular speed', r'ω = \frac{U - R I}{k}'),
          st('Обороти', 'Speed', r'n = \frac{30 ω}{π}'),
          st(
            'Електрическа честота',
            'Electrical frequency',
            r'f_e = \frac{ω}{2π}',
            'При повече полюсни двойки честотата се умножава по броя им.',
            'With more pole pairs the frequency is multiplied by their number.',
          ),
        ],
        (s) {
          const o0 = Offset(115, 125);
          final a = 2 * pi * s.t * _slow(s['f_e'], .2), sec = (a / (pi / 3)).floor() % 6;
          _stator(s, o0, 62);
          _magnet(s, o0, 58, a);
          const on = [(1, -1, 0), (1, 0, -1), (0, 1, -1), (-1, 1, 0), (-1, 0, 1), (0, -1, 1)];
          final q = on[sec], cs = [q.$1, q.$2, q.$3];
          const col = [C.orange, C.green, C.violet], nm = ['A', 'B', 'C'];
          for (var k = 0; k < 3; k++) {
            // Ос на фаза k: 2πk/3 + 150°. Така полето изпреварва ротора средно с 90°.
            final ax = 2 * pi * k / 3 + 5 * pi / 6;
            _slot(s, _pol(o0, 88, ax + pi / 2), cs[k].toDouble(), col[k]);
            _slot(s, _pol(o0, 88, ax - pi / 2), -cs[k].toDouble(), col[k]);
            s.mid(nm[k], _pol(o0, 109, ax + pi / 2), c: col[k], bold: true);
          }
          final g = s.plot(const Rect.fromLTWH(245, 30, 140, 180), 0, 1, -7.2, 1.3, x: 'θ/2π');
          double trap(double x) {
            final y = (x % 1) * 6;
            return y < .5
                ? 2 * y
                : y < 2.5
                ? 1
                : y < 3.5
                ? 1 - 2 * (y - 2.5)
                : y < 5.5
                ? -1
                : -1 + 2 * (y - 5.5);
          }

          for (var k = 0; k < 3; k++) {
            g.hline(-3.0 * k, C.line);
            g.fn((x) => trap(x - k / 3 + 1 / 12) - 3 * k, col[k], w: 1.4);
            g.pts(
              [
                for (var i = 0; i < 6; i++) ...[
                  (i / 6, [on[i].$1, on[i].$2, on[i].$3][k] * .7 - 3.0 * k),
                  ((i + .999) / 6, [on[i].$1, on[i].$2, on[i].$3][k] * .7 - 3.0 * k),
                ],
              ],
              C.text,
              w: 1.6,
            );
          }
          g.vline(a / 2 / pi % 1, C.yellow);
          s.mid(tr('цветно – ЕДН, бяло – ток', 'coloured – EMF, white – current'), const Offset(315, 235), c: C.dim, size: 10);
          s.mid('n = ${fq(s['n'], 'min⁻¹', 3)}', const Offset(115, 262), c: C.yellow, bold: true, size: 14);
          s.caption(tr('Въртенето е показано забавено', 'Rotation is shown slowed down'));
        },
      ),
      _driver('bldc'),
    ],
  ),
  Entry(
    'me.stepper',
    Cat.electromech,
    Level.school,
    const Tx('Стъпков двигател', 'Stepper motor'),
    const Tx(
      'Всеки импулс завърта ротора на точно определен ъгъл, затова положението се знае без датчик.',
      'Each pulse turns the rotor by an exact angle, so its position is known without a sensor.',
    ),
    formula: r'α = \frac{2π}{2 m N_r}',
    tags: 'стъпка импулс 3D принтер CNC step pulse',
    part: 'stepper',
    src: ['chapman'],
    cond: const Tx('Пълна стъпка, без пропускане на стъпки.', 'Full stepping without missed steps.'),
    limits: const Tx(
      'Резонансът и загубата на момент при висока скорост не се моделират.',
      'Resonance and torque loss at high speed are not modelled.',
    ),
    uses: const Tx('3D принтери, CNC машини, дискове.', '3D printers, CNC machines, drives.'),
    demos: [
      SceneDemo(
        [
          p('N_r', 'зъби на ротора', 'rotor teeth', '', 50, 1, 100, integer: true),
          p('m', 'брой фази', 'phases', '', 2, 2, 3, integer: true),
          p('f', 'честота на импулсите', 'pulse rate', 'Hz', 400, 10, 2000),
        ],
        [
          o('α', 'стъпка', 'step angle', '°', (v) => 2 * pi / (2 * v['m'] * v['N_r'])),
          o('N', 'стъпки за оборот', 'steps per revolution', '', (v) => 2 * v['m'] * v['N_r']),
          o('n', 'обороти', 'speed', 'min⁻¹', (v) => 60 * v['f'] / v['N']),
        ],
        (v) => [
          st('Стъпки за оборот', 'Steps per revolution', r'N = 2 m N_r'),
          st('Ъгъл на стъпката', 'Step angle', r'α = \frac{2π}{N}'),
          st('Обороти', 'Speed', r'n = \frac{60 f}{N}'),
        ],
        (s) {
          const o0 = Offset(120, 130);
          final n = s['m'].round() * 2, q = s.t * .8, k = q.floor(), x = min(1, (q - k) * 5);
          // Опростен ротор с една двойка полюси; преходът е затихващ.
          final a = 2 * pi / n * (k - 1 + x + (q - k > .02 ? .18 * sin((q - k) * 26) * exp(-(q - k) * 7) : 0));
          _stator(s, o0, 62);
          _magnet(s, o0, 56, a);
          for (var i = 0; i < n; i++) {
            final w = 2 * pi * i / n, on = i == k % n, op = i == (k + n ~/ 2) % n;
            final c = on
                    ? C.blue
                    : op
                    ? C.red
                    : C.dim,
                o1 = _pol(o0, 84, w);
            s.circle(o1, 15, c.withValues(alpha: on || op ? .8 : .2), fill: true);
            if (on || op) s.glow(o1, 26, c, .5);
            s.mid(
              on
                  ? 'S'
                  : op
                  ? 'N'
                  : '${i % (n ~/ 2) + 1}',
              o1,
              bold: true,
            );
          }
          final g = s.plot(const Rect.fromLTWH(255, 40, 125, 150), 0, 6, 0, 6.5, x: tr('импулси', 'pulses'), y: 'α', frame: true);
          final b = k % 6;
          g.pts(
            [
              for (var i = 0; i <= b; i++) ...[(i.toDouble(), i.toDouble()), (min(i + 1, i == b ? b + (q - k) : i + 1), i.toDouble())],
            ],
            C.teal,
            w: 2.2,
          );
          s.mid('α = ${fmt(s['α'] * 180 / pi, 3)}°', const Offset(318, 220), c: C.teal, bold: true, size: 15);
          s.mid('n = ${fq(s['n'], 'min⁻¹', 3)}', const Offset(318, 242), c: C.yellow, size: 13);
          s.caption(
            tr(
              'Рисунката е с един полюсен чифт; стъпката α е за зададения брой зъби',
              'Drawn with one pole pair; α is for the chosen number of teeth',
            ),
          );
        },
      ),
      _driver('stepper'),
    ],
  ),
  Entry(
    'me.servo',
    Cat.electromech,
    Level.university,
    const Tx('Сервомотор', 'Servo motor'),
    const Tx(
      'Двигател с датчик и обратна връзка. Контролерът сравнява зададения и действителния ъгъл и намалява разликата.',
      'A motor with a sensor and feedback. The controller compares the target and actual angles and reduces the difference.',
    ),
    formula: r'ω_0 = \sqrt{\frac{K}{J}}',
    tags: 'обратна връзка регулатор PWM робот feedback control robot',
    part: 'servo',
    src: ['chapman', 'feyn'],
    cond: const Tx('Линейна система от втори ред с пропорционално управление.', 'Linear second-order system with proportional control.'),
    limits: const Tx('Ограничението на момента и луфтът не се моделират.', 'Torque limits and backlash are not modelled.'),
    uses: const Tx('Роботи, модели, машини.', 'Robots, models, machinery.'),
    demos: [
      SceneDemo(
        [
          ang('θ_0', 'зададен ъгъл', 'target angle', 90, 10, 180),
          p('K', 'коефициент на регулатора', 'controller gain', 'N·m/rad', .5, .05, 5, log: true),
          p('D', 'затихване', 'damping', 'mN·m·s', 20, 1, 100, scale: 1e-3, log: true),
          p('J', 'инерционен момент', 'moment of inertia', 'g·m²', 1, .1, 5, scale: 1e-6 * 1e3, log: true),
        ],
        [
          o('ω_0', 'собствена честота', 'natural frequency', 'rad/s', (v) => sqrt(v['K'] / v['J'])),
          o('ζ', 'коефициент на затихване', 'damping ratio', '', (v) => v['D'] / (2 * sqrt(v['K'] * v['J']))),
          o('σ', 'пререгулиране', 'overshoot', '', (v) => v['ζ'] < 1 ? exp(-pi * v['ζ'] / sqrt(1 - sq(v['ζ']))) : 0),
        ],
        (v) => [
          st('Собствена честота', 'Natural frequency', r'ω_0 = \sqrt{\frac{K}{J}}'),
          st(
            'Коефициент на затихване',
            'Damping ratio',
            r'ζ = \frac{D}{2 \sqrt{K J}}',
            v['ζ'] < 1 ? 'ζ < 1: ъгълът прескача целта и се колебае.' : 'ζ ≥ 1: целта се достига без колебание.',
            v['ζ'] < 1 ? 'ζ < 1: the angle overshoots and oscillates.' : 'ζ ≥ 1: the target is reached without oscillation.',
          ),
          if (v['ζ'] < 1) st('Пререгулиране', 'Overshoot', r'σ = \e{-\frac{π ζ}{\sqrt{1 - ζ^2}}}'),
        ],
        (s) {
          final z = s['ζ'], w = s['ω_0'], T = (z < 1 ? 5 / (max(z, .06) * w) : 6 * 2 * z / w);
          double y(double t) {
            if (z < 1 - 1e-4) {
              final wd = w * sqrt(1 - z * z);
              return 1 - exp(-z * w * t) * (cos(wd * t) + z * w / wd * sin(wd * t));
            }
            if (z < 1 + 1e-4) return 1 - exp(-w * t) * (1 + w * t);
            final r = w * sqrt(z * z - 1), a = -z * w + r, b = -z * w - r;
            return 1 - (a * exp(b * t) - b * exp(a * t)) / (a - b);
          }

          final t = cyc(s.t, 6) / 5 * T, th = s['θ_0'] * y(min(t, T));
          const o0 = Offset(95, 165);
          s.rect(const Rect.fromLTWH(50, 150, 90, 60), C.blue.withValues(alpha: .35), fill: true, round: 6);
          s.circle(o0, 60, C.line, w: 1);
          final a0 = s['θ_0'], a = th;
          s.line(o0, _pol(o0, 66, a0), C.dim, 1.5, true);
          s.line(o0, _pol(o0, 60, a), C.teal, 9);
          s.circle(o0, 12, C.steel, fill: true);
          s.mid('θ = ${fmt(th * 180 / pi, 3)}°', const Offset(95, 235), c: C.teal, bold: true, size: 15);
          final g = s.plot(const Rect.fromLTWH(210, 45, 170, 185), 0, T, 0, s['θ_0'] * 2 * 180 / pi, x: 't, s', y: 'θ, °');
          g.fn((x) => s['θ_0'] * y(x) * 180 / pi, C.teal, w: 2.2, n: 260);
          g.hline(s['θ_0'] * 180 / pi, C.dim);
          if (t < T) g.dot(t, th * 180 / pi, C.yellow);
        },
      ),
      SceneDemo(
        [p('t_p', 'ширина на импулса', 'pulse width', 'ms', 1.5, 1, 2, scale: 1e-3)],
        [o('α', 'ъгъл', 'angle', '°', (v) => (v['t_p'] - 1e-3) / 1e-3 * pi / 2)],
        (v) => [
          st(
            'Ъгъл според импулса',
            'Angle from the pulse',
            r'α = \frac{π}{2} \frac{t_p - 0.001}{0.001}',
            'Обичайна зависимост за моделни серва: 1 ms → 0°, 2 ms → 90°.',
            'The usual convention for hobby servos: 1 ms → 0°, 2 ms → 90°.',
          ),
        ],
        (s) {
          final g = s.plot(const Rect.fromLTWH(45, 40, 330, 70), 0, 40, 0, 5.8, x: 't, ms', y: 'u, V');
          final w = s['t_p'] * 1e3;
          g.pts(
            [
              for (final k in [0.0, 20.0]) ...[(k, 0.0), (k, 5.0), (k + w, 5.0), (k + w, 0.0)],
              (40, 0),
            ],
            C.yellow,
            w: 2,
          );
          g.vline(cyc(s.t, 4) * 10, C.red);
          const o0 = Offset(200, 235);
          s.circle(o0, 60, C.line, w: 1);
          final a = s['α'];
          s.line(o0, _pol(o0, 62, 0), C.dim, 1.2, true);
          s.line(o0, _pol(o0, 60, a), C.teal, 9);
          s.circle(o0, 12, C.steel, fill: true);
          s.mid('${fmt(s['α'] * 180 / pi, 3)}°', const Offset(300, 205), c: C.teal, bold: true, size: 17);
        },
        title: const Tx('Управление с импулси (период 20 ms)', 'Pulse control (20 ms period)'),
      ),
      _driver('servo'),
    ],
  ),
  Entry(
    'me.electromagnet',
    Cat.electromech,
    Level.school,
    const Tx('Електромагнит', 'Electromagnet'),
    const Tx(
      'Намотка върху желязна сърцевина привлича котва. Силата расте с квадрата на тока и бързо намалява с разстоянието.',
      'A coil on an iron core attracts an armature. The force grows with the square of the current and falls quickly with distance.',
    ),
    part: 'emagnet',
    formula: r'F = \frac{B^2 S}{μ_0}',
    tags: 'котва подемна сила lifting force armature',
    src: ['up2:12', 'chapman'],
    cond: const Tx(
      'П-образна сърцевина с два полюса; съпротивлението на желязото е пренебрегнато.',
      'U-shaped core with two poles; the iron reluctance is neglected.',
    ),
    limits: const Tx('Валидно до насищане – около 1,5–2 T за стомана.', 'Valid up to saturation – about 1.5–2 T for steel.'),
    uses: const Tx('Кранове, релета, ключалки.', 'Cranes, relays, locks.'),
    demos: [
      SceneDemo(
        [
          p('N', 'навивки', 'turns', '', 400, 100, 600, integer: true),
          p('I', 'ток', 'current', 'A', 2, .1, 5),
          p('g', 'въздушна междина', 'air gap', 'mm', 3, 2, 10, scale: 1e-3),
          p('S', 'площ на полюс', 'pole area', 'cm²', 4, 1, 20, scale: 1e-4),
        ],
        [
          o('B', 'индукция в междината', 'gap flux density', 'T', (v) => K.mu0 * v['N'] * v['I'] / (2 * v['g'])),
          o('F', 'сила', 'force', 'N', (v) => sq(v['B']) * v['S'] / K.mu0),
          o('m', 'маса, която удържа', 'mass it can hold', 'kg', (v) => v['F'] / K.g),
          o('g_n', 'земно ускорение', 'standard gravity', 'm/s²', (v) => K.g),
        ],
        (v) => [
          st('Индукция в междината', 'Gap flux density', r'B = \frac{μ_0 N I}{2 g}'),
          st('Сила на двата полюса', 'Force of both poles', r'F = \frac{B^2 S}{μ_0}'),
          st('Удържана маса', 'Mass held', r'm = \frac{F}{g_n}'),
        ],
        (s) {
          final g = 14 + 6 * s['g'] * 1e3, b = min(1, s['B'] / 1);
          final arm = 175 + g;
          s.poly(
            const [
              Offset(100, 175),
              Offset(100, 50),
              Offset(280, 50),
              Offset(280, 175),
              Offset(235, 175),
              Offset(235, 95),
              Offset(145, 95),
              Offset(145, 175),
            ],
            C.steel.withValues(alpha: .55),
            fill: true,
            close: true,
          );
          s.block(Rect.fromLTWH(90, arm, 200, 34), C.steel);
          for (var i = 0; i < 9; i++) {
            final x = 152.0 + i * 9.5;
            s.line(Offset(x, 44), Offset(x + 4, 101), C.orange, 3.4);
          }
          for (var i = 0; i < 4; i++) {
            final o1 = 7.0 * i, c = C.violet.withValues(alpha: .2 + .7 * b);
            s.poly(
              [Offset(107 + o1, arm + 8 + o1 * .7), Offset(107 + o1, 58 + o1), Offset(273 - o1, 58 + o1), Offset(273 - o1, arm + 8 + o1 * .7)],
              c,
              w: 1.6,
              close: true,
            );
          }
          for (var i = 0; i < 6; i++) {
            final q = (i / 6 + s.t * .25) % 1 * 4;
            const l = 117.0, r = 263.0;
            final t = 70.0, d = arm + 12;
            final o1 = q < 1
                ? Offset(l, d + (t - d) * q)
                : q < 2
                ? Offset(l + (r - l) * (q - 1), t)
                : q < 3
                ? Offset(r, t + (d - t) * (q - 2))
                : Offset(r - (r - l) * (q - 3), d);
            s.glow(o1, 9, C.violet, b);
          }
          final f = 16 + 40 * min(1, sqrt(s['F'] / 200));
          s.vec(Offset(125, arm + 17), 0, -f, C.green);
          s.vec(Offset(258, arm + 17), 0, -f, C.green);
          s.dim(Offset(305, 175), Offset(305, arm), 'g');
          s.mid('B = ${fq(s['B'], 'T', 3)}', const Offset(345, 70), c: C.violet, bold: true, size: 13);
          s.mid('F = ${fq(s['F'], 'N', 3)}', const Offset(345, 95), c: C.green, bold: true, size: 13);
          s.mid(fq(s['m'], 'kg', 3), const Offset(190, 225 + 40), c: C.text, size: 13);
        },
      ),
      tran(
        'Включване през ключ',
        'Switching on',
        () => loop(
          const Ser([
            El('S1', 'tswitch', {'t0': .002, 'on': 0}),
            El('YA1', 'emagnet', {'L': .05, 'r': 6}),
          ]),
        ),
        (q) => .002 + 6 * q('YA1', 'L') / q('YA1', 'r'),
        (c) {
          final v = {'L': c.p('YA1', 'L'), 'r': c.p('YA1', 'r'), 'τ': c.p('YA1', 'L') / c.p('YA1', 'r'), 'I_m': c.p('U', 'U') / c.p('YA1', 'r')};
          return [
            c.st('Времеконстанта', 'Time constant', r'τ = \frac{L}{r}', 's', v),
            c.st(
              'Краен ток',
              'Final current',
              r'I_m = \frac{U}{r}',
              'A',
              v,
              'Индуктивността забавя нарастването на тока и силата.',
              'The inductance delays the rise of current and force.',
            ),
          ];
        },
        knobs: const ['U.U', 'YA1.L', 'YA1.r'],
        probes: const [Probe.i('YA1'), Probe.u('YA1')],
      ),
    ],
  ),
  Entry(
    'me.solenoid',
    Cat.electromech,
    Level.school,
    const Tx('Соленоид', 'Solenoid'),
    const Tx(
      'Дълга намотка с почти еднородно поле вътре. Желязно бутало се изтегля към средата и върши работа.',
      'A long coil with an almost uniform inner field. An iron plunger is pulled to the middle and does work.',
    ),
    part: 'solenoid',
    formula: r'B = \frac{μ_0 N I}{\sqrt{l^2 + 4 R^2}}',
    tags: 'електроклапан бутало valve plunger',
    src: ['up2:12'],
    cond: const Tx('Равномерно навита намотка без сърцевина, поле по оста.', 'Uniformly wound air-core coil, field on the axis.'),
    limits: const Tx('Силата върху буталото е показана само качествено.', 'The plunger force is shown only qualitatively.'),
    uses: const Tx('Клапани, ключалки, стартери.', 'Valves, locks, starters.'),
    demos: [
      SceneDemo(
        [
          p('N', 'навивки', 'turns', '', 500, 50, 2000, integer: true),
          p('I', 'ток', 'current', 'A', 1, .1, 5),
          p('l', 'дължина', 'length', 'cm', 10, 3, 20, scale: 1e-2),
          p('R', 'радиус', 'radius', 'cm', 1.5, .5, 5, scale: 1e-2),
        ],
        [
          o('B', 'индукция в центъра', 'flux density at the centre', 'T', (v) => K.mu0 * v['N'] * v['I'] / sqrt(sq(v['l']) + 4 * sq(v['R']))),
          o('B_d', 'за безкраен соленоид', 'for an infinite solenoid', 'T', (v) => K.mu0 * v['N'] * v['I'] / v['l']),
        ],
        (v) => [
          st('Индукция в центъра', 'Flux density at the centre', r'B = \frac{μ_0 N I}{\sqrt{l^2 + 4 R^2}}'),
          st(
            'Приближение за дълга намотка',
            'Long-coil approximation',
            r'B_d = \frac{μ_0 N I}{l}',
            'Разликата намалява, когато l ≫ R.',
            'The difference vanishes when l ≫ R.',
          ),
        ],
        (s) {
          final sc = 180 / .2, l = s['l'] * sc, r = min(40, s['R'] * sc * .8 + 6), x0 = 200 - l / 2, y = 95.0;
          final n = (l / 9).round();
          double b(double x) =>
              K.mu0 *
              s['N'] *
              s['I'] /
              (2 * s['l']) *
              ((x + s['l'] / 2) / sqrt(sq(x + s['l'] / 2) + sq(s['R'])) - (x - s['l'] / 2) / sqrt(sq(x - s['l'] / 2) + sq(s['R'])));
          for (var i = -2; i <= 2; i++) {
            final yy = y + i * r * .36;
            s.line(Offset(x0 - 20, yy + i * 5), Offset(x0, yy), C.violet.withValues(alpha: .6), 1.3);
            s.line(Offset(x0, yy), Offset(x0 + l, yy), C.violet.withValues(alpha: .6), 1.3);
            s.line(Offset(x0 + l, yy), Offset(x0 + l + 20, yy + i * 5), C.violet.withValues(alpha: .6), 1.3);
            s.glow(Offset(x0 + l * ((s.t * .3 + i * .17) % 1), yy), 7, C.violet, .9);
          }
          for (var i = 0; i <= n; i++) {
            final x = x0 + l * i / n;
            s.circle(Offset(x, y - r - 5), 4, C.orange, fill: true);
            s.circle(Offset(x, y + r + 5), 4, C.orange, fill: true);
            s.circle(Offset(x, y - r - 5), 1.4, C.bg, fill: true);
          }
          final g = s.plot(const Rect.fromLTWH(50, 175, 325, 85), -20, 20, 0, s['B_d'] * 1.15e3, x: 'x, cm', y: 'B, mT');
          g.fn((x) => b(x / 100) * 1e3, C.violet, w: 2.4);
          g.hline(s['B_d'] * 1e3, C.dim);
          g.vline(-s['l'] * 50, C.orange);
          g.vline(s['l'] * 50, C.orange);
          g.dot(0, s['B'] * 1e3, C.yellow, label: fq(s['B'], 'T', 3));
        },
      ),
      tran(
        'Ход на пружинно бутало',
        'Spring-return plunger',
        () => loop(const El('L1', 'solenoid'), p: const {'U': 12}),
        (q) => .25,
        (c) {
          final d = c.at('L1', c.run!.last.t);
          return [
            c.st(
              'Магнитна сила',
              'Magnetic force',
              r'F = a I^2 / 2',
              'N',
              {'I': d.cur, 'a': d.p['a']!, 'F': .5 * d.p['a']! * d.cur * d.cur},
              'L = L₀ + ax. При ограничител кинетичната енергия се губи.',
              'L = L₀ + ax. Stops dissipate kinetic energy.',
            ),
          ];
        },
        knobs: const ['L1.a', 'L1.k', 'L1.mass'],
        probes: const [Probe.i('L1')],
      ),
    ],
  ),
  Entry(
    'me.speaker',
    Cat.electromech,
    Level.school,
    const Tx('Високоговорител', 'Loudspeaker'),
    const Tx(
      'Променлив ток през бобина в магнитно поле движи мембраната и създава звук.',
      'An alternating current through a coil in a magnetic field moves the cone and creates sound.',
    ),
    part: 'speaker',
    formula: r'F = B l i',
    tags: 'звук мембрана импеданс cone sound impedance',
    src: ['up2:11', 'aoe:1'],
    cond: const Tx('Мембраната е трептяща система с една степен на свобода.', 'The cone is an oscillator with one degree of freedom.'),
    limits: const Tx('Излъчването и разделянето на мембраната не се моделират.', 'Radiation and cone break-up are not modelled.'),
    uses: const Tx('Аудиотехника, слушалки.', 'Audio equipment, headphones.'),
    demos: [
      SceneDemo(
        [
          p('Bl', 'силов фактор', 'force factor', 'T·m', 7, 1, 20),
          p('I', 'амплитуда на тока', 'current amplitude', 'A', 1, .05, 3),
          p('f', 'честота', 'frequency', 'Hz', 60, 10, 1000, log: true),
          p('m', 'подвижна маса', 'moving mass', 'g', 20, 2, 100, scale: 1e-3),
          p('k', 'коравина', 'stiffness', 'kN/m', 2, .3, 10, scale: 1e3),
          p('b', 'съпротивление', 'damping', 'N·s/m', 3, .5, 10),
        ],
        [
          o('F', 'сила', 'force', 'N', (v) => v['Bl'] * v['I']),
          o('f_0', 'резонансна честота', 'resonant frequency', 'Hz', (v) => sqrt(v['k'] / v['m']) / 2 / pi),
          o('ω', 'кръгова честота', 'angular frequency', 'rad/s', (v) => 2 * pi * v['f']),
          o('x_m', 'амплитуда на мембраната', 'cone amplitude', 'm', (v) => v['F'] / sqrt(sq(v['k'] - v['m'] * sq(v['ω'])) + sq(v['b'] * v['ω']))),
        ],
        (v) => [
          st('Сила върху бобината', 'Force on the coil', r'F = \v{Bl} I'),
          st('Резонансна честота', 'Resonant frequency', r'f_0 = \frac{1}{2π} \sqrt{\frac{k}{m}}'),
          st('Кръгова честота', 'Angular frequency', r'ω = 2π f'),
          st('Амплитуда на движението', 'Motion amplitude', r'x_m = \frac{F}{\sqrt{(k - m ω^2)^2 + (b ω)^2}}'),
        ],
        (s) {
          final ph = atan2(s['b'] * s['ω'], s['k'] - s['m'] * sq(s['ω'])),
              w = 2 * pi * .9,
              i = sin(w * s.t),
              x = sin(w * s.t - ph),
              a = 14 * min(1, s['x_m'] / 4e-3) * x;
          s.block(const Rect.fromLTWH(30, 70, 34, 110), C.steel);
          s.block(const Rect.fromLTWH(64, 70, 46, 24), C.red, 'N');
          s.block(const Rect.fromLTWH(64, 156, 46, 24), C.red, 'N');
          s.block(const Rect.fromLTWH(64, 112, 46, 26), C.blue, 'S');
          final c = Color.lerp(C.blue, C.orange, (i + 1) / 2)!;
          s.rect(Rect.fromLTWH(78 + a, 98, 60, 10), c, fill: true, round: 2);
          s.rect(Rect.fromLTWH(78 + a, 142, 60, 10), c, fill: true, round: 2);
          s.poly([Offset(138 + a, 98), Offset(190 + a, 35)], C.text, w: 3);
          s.poly([Offset(138 + a, 152), Offset(190 + a, 215)], C.text, w: 3);
          s.path(
            Path()
              ..moveTo(138 + a, 98)
              ..quadraticBezierTo(160 + a, 125, 138 + a, 152),
            C.text,
            w: 3,
          );
          s.vec(const Offset(100, 205), 34 * i, 0, C.green);
          s.mid('F', const Offset(100, 222), c: C.green, bold: true);
          for (var q = 0; q < 6; q++) {
            final r = (s.t * 32 + q * 32) % 190;
            s.path(
              Path()..addArc(Rect.fromCircle(center: const Offset(150, 125), radius: 45 + r), -.55, 1.1),
              C.teal.withValues(alpha: (1 - r / 190) * min(1, .15 + s['x_m'] / 2e-3)),
              w: 2,
            );
          }
          final g = s.plot(const Rect.fromLTWH(235, 205, 145, 60), 1, 3, 0, 1.1, x: 'lg f', y: 'x');
          double y(double f) {
            final o = 2 * pi * f;
            return 1 / sqrt(sq(s['k'] - s['m'] * o * o) + sq(s['b'] * o));
          }

          final mx = max(y(s['f_0']), 1 / s['k']);
          g.fn((q) => y(pow(10, q).toDouble()) / mx, C.teal, w: 2);
          g.dot(log(s['f']) / ln10, y(s['f']) / mx, C.yellow);
          s.mid('x_m = ${fq(s['x_m'], 'm', 3)}', const Offset(310, 35), c: C.teal, bold: true, size: 13);
          s.caption(tr('Движението е показано забавено и увеличено', 'Motion is slowed down and magnified'));
        },
      ),
      acs(
        'Импеданс и мощност',
        'Impedance and power',
        () => loop(const El('BA1', 'speaker', {}), type: 'vac', p: const {'U': 8, 'f': 1000}),
        (c) {
          final w = 2 * pi * c.p('U', 'f'),
              x = w * c.p('BA1', 'L'),
              r = c.p('BA1', 'r'),
              v = {
                'X_L': x,
                'r': r,
                'L': c.p('BA1', 'L'),
                'f': c.p('U', 'f'),
                'Z': sqrt(r * r + x * x),
                'I': c.ac!.irms('BA1'),
                'P': c.ac!.power('BA1'),
              };
          return [
            c.st('Индуктивно съпротивление', 'Inductive reactance', r'X_L = 2π f L', 'Ω', v),
            c.st(
              'Импеданс',
              'Impedance',
              r'Z = \sqrt{r^2 + X_L^2}',
              'Ω',
              v,
              'Механичният резонанс не е включен в електрическия модел.',
              'The mechanical resonance is not part of the electrical model.',
            ),
            c.st('Ток', 'Current', r'I = \frac{U}{Z}', 'A', v),
            c.st('Мощност', 'Power', r'P = I^2 r', 'W', v),
          ];
        },
        knobs: const ['U.U', 'U.f', 'BA1.r', 'BA1.L'],
        probes: const [Probe.u('BA1'), Probe.i('BA1')],
      ),
    ],
  ),
  Entry(
    'me.microphone',
    Cat.electromech,
    Level.school,
    const Tx('Микрофон', 'Microphone'),
    const Tx(
      'Превръща звуковото налягане в напрежение: чрез бобина в магнит (динамичен) или променлив капацитет (кондензаторен).',
      'Turns sound pressure into voltage: by a coil in a magnet (dynamic) or a varying capacitance (condenser).',
    ),
    formula: r'u = B l v',
    tags: 'динамичен кондензаторен dynamic condenser',
    part: 'microphone',
    src: ['up2:14', 'fraden'],
    cond: const Tx('Малки трептения на мембраната.', 'Small diaphragm vibrations.'),
    limits: const Tx('Амплитудите са увеличени за нагледност.', 'Amplitudes are magnified for clarity.'),
    uses: const Tx('Телефони, запис, измервания.', 'Phones, recording, measurements.'),
    demos: [
      SceneDemo(
        [
          p('Bl', 'силов фактор', 'force factor', 'T·m', 5, 1, 15),
          p('x_m', 'амплитуда на мембраната', 'diaphragm amplitude', 'µm', .5, .01, 10, scale: 1e-6, log: true),
          p('f', 'честота', 'frequency', 'Hz', 1000, 50, 10000, log: true),
        ],
        [
          o('v_m', 'амплитуда на скоростта', 'velocity amplitude', 'm/s', (v) => 2 * pi * v['f'] * v['x_m']),
          o('U_m', 'амплитуда на напрежението', 'voltage amplitude', 'V', (v) => v['Bl'] * v['v_m']),
        ],
        (v) => [
          st('Скорост на мембраната', 'Diaphragm velocity', r'v_m = 2π f x_m'),
          st('Индуцирано напрежение', 'Induced voltage', r'U_m = \v{Bl} v_m'),
        ],
        (s) => _mic(s, false),
        title: const Tx('Динамичен', 'Dynamic'),
      ),
      SceneDemo(
        [
          p('U_0', 'поляризиращо напрежение', 'bias voltage', 'V', 48, 5, 200),
          p('d', 'разстояние между пластините', 'plate gap', 'µm', 25, 10, 100, scale: 1e-6),
          p('S', 'площ', 'area', 'cm²', 2, .1, 5, scale: 1e-4),
          p('x_m', 'амплитуда на мембраната', 'diaphragm amplitude', 'nm', 20, 1, 1000, scale: 1e-9, log: true),
        ],
        [
          o('C', 'капацитет', 'capacitance', 'F', (v) => K.eps0 * v['S'] / v['d']),
          o('Q', 'заряд', 'charge', 'C', (v) => v['C'] * v['U_0']),
          o('U_m', 'амплитуда на сигнала', 'signal amplitude', 'V', (v) => v['U_0'] * v['x_m'] / v['d']),
        ],
        (v) => [
          st('Капацитет', 'Capacitance', r'C = \frac{ε_0 S}{d}'),
          st(
            'Постоянен заряд',
            'Constant charge',
            r'Q = C U_0',
            'Голям резистор не позволява зарядът да се промени бързо.',
            'A large resistor keeps the charge from changing quickly.',
          ),
          st('Напрежение на сигнала', 'Signal voltage', r'U_m = U_0 \frac{x_m}{d}'),
        ],
        (s) => _mic(s, true),
        title: const Tx('Кондензаторен', 'Condenser'),
      ),
      tran(
        'Микрофон с товар',
        'Loaded microphone',
        () => loop(r('R1', 10000), src: 'M1', type: 'microphone', p: const {}),
        (q) => 3 / q('M1', 'f'),
        (c) => [
          c.st('Амплитуда на празен ход', 'Open-circuit peak', 'E = S p', 'V', {
            'S': c.p('M1', 'S'),
            'p': c.p('M1', 'Pa'),
            'E': c.p('M1', 'S') * c.p('M1', 'Pa'),
          }),
        ],
        knobs: const ['M1.Pa', 'M1.S', 'M1.f', 'R1.R'],
        probes: const [Probe.u('R1')],
      ),
    ],
  ),
  Entry(
    'me.piezo',
    Cat.electromech,
    Level.university,
    const Tx('Пиезоелемент', 'Piezoelectric element'),
    const Tx(
      'Някои кристали се зареждат при натиск и се деформират при подаване на напрежение.',
      'Some crystals become charged under pressure and deform when a voltage is applied.',
    ),
    formula: r'Q = d_{33} F',
    tags: 'пиезоелектричен ефект запалка кварц зумер igniter buzzer quartz',
    part: 'piezo',
    src: ['fraden', 'kittel'],
    cond: const Tx('Линеен пиезоефект по поляризационната ос, отворена верига.', 'Linear piezoelectric effect along the poling axis, open circuit.'),
    limits: const Tx('Хистерезисът и утечката на заряд не се моделират.', 'Hysteresis and charge leakage are not modelled.'),
    uses: const Tx('Запалки, зумери, датчици, ултразвук.', 'Igniters, buzzers, sensors, ultrasound.'),
    demos: [
      SceneDemo(
        [
          p('F', 'сила', 'force', 'N', 50, 1, 1000, log: true),
          p('d_33', 'пиезоконстанта', 'piezoelectric constant', 'pC/N', 400, 2, 600, scale: 1e-12),
          p('ε_r', 'относителна проницаемост', 'relative permittivity', '', 1800, 4, 4000),
          p('S', 'площ', 'area', 'cm²', 1, .1, 10, scale: 1e-4),
          p('h', 'дебелина', 'thickness', 'mm', 2, .1, 20, scale: 1e-3),
        ],
        [
          o('Q', 'заряд', 'charge', 'C', (v) => v['d_33'] * v['F']),
          o('C', 'капацитет', 'capacitance', 'F', (v) => K.eps0 * v['ε_r'] * v['S'] / v['h']),
          o('U', 'напрежение', 'voltage', 'V', (v) => v['Q'] / v['C']),
        ],
        (v) => [
          st('Генериран заряд', 'Generated charge', r'Q = d_{33} F'),
          st('Капацитет на елемента', 'Element capacitance', r'C = \frac{ε_0 ε_r S}{h}'),
          st('Напрежение без товар', 'Open-circuit voltage', r'U = \frac{Q}{C}'),
        ],
        (s) {
          final q = (1 - cos(s.t * 1.8)) / 2, h = 80 - 14 * q;
          s.ground(230, 90, 290);
          final top = 230 - h;
          s.rect(Rect.fromLTWH(120, top, 140, h), C.teal.withValues(alpha: .25), fill: true);
          s.rect(Rect.fromLTWH(120, top - 6, 140, 6), C.yellow, fill: true);
          s.rect(const Rect.fromLTWH(120, 224, 140, 6), C.yellow, fill: true);
          for (var i = 0; i < 4; i++) {
            for (var j = 0; j < 2; j++) {
              final o1 = Offset(140.0 + i * 33, top + h * (.3 + .42 * j)), sh = 5 * q;
              s.circle(o1 + Offset(0, -6 - sh * .3 + sh), 5, C.red, fill: true);
              s.circle(o1 + Offset(0, 8 + sh * .3), 5, C.blue, fill: true);
            }
          }
          s.vec(Offset(190, top - 62), 0, 24 + 26 * q, C.green);
          s.mid('F', Offset(204, top - 60), c: C.green, bold: true, size: 13);
          for (var i = 0; i < 6; i++) {
            s.mid('+', Offset(132.0 + i * 23, top - 14), c: C.red.withValues(alpha: q), bold: true, size: 14);
            s.mid('−', Offset(132.0 + i * 23, 240), c: C.blue.withValues(alpha: q), bold: true, size: 14);
          }
          s.poly([Offset(260, top - 3), const Offset(330, 120), const Offset(330, 150)], C.dim, w: 1.6);
          s.poly(const [Offset(260, 227), Offset(330, 227), Offset(330, 190)], C.dim, w: 1.6);
          s.circle(const Offset(330, 170), 20, C.text);
          s.mid('V', const Offset(330, 170), bold: true, size: 15);
          s.mid(fq(s['U'] * q, 'V', 3), const Offset(330, 100), c: C.yellow, bold: true, size: 15);
        },
        title: const Tx('Прав ефект: натиск → напрежение', 'Direct effect: pressure → voltage'),
      ),
      SceneDemo(
        [
          p('U', 'амплитуда на напрежението', 'voltage amplitude', 'V', 100, 1, 1000),
          p('d_33', 'пиезоконстанта', 'piezoelectric constant', 'pm/V', 400, 2, 600, scale: 1e-12),
          p('n', 'слоеве', 'layers', '', 100, 1, 300, integer: true),
        ],
        [o('Δl', 'удължение', 'elongation', 'm', (v) => v['n'] * v['d_33'] * v['U'])],
        (v) => [
          st(
            'Удължение',
            'Elongation',
            r'Δl = n d_{33} U',
            'Многослойните елементи дават повече микрометри при ниско напрежение.',
            'Multilayer stacks give more micrometres at low voltage.',
          ),
        ],
        (s) {
          final q = sin(s.t * 2.2), n = min(16, s['n'].round()), d = 16 * q;
          s.wall(60, 90, 200);
          final w = 200 + d;
          for (var i = 0; i < n; i++) {
            s.rect(Rect.fromLTWH(60 + w * i / n, 105, w / n - 1, 80), (i.isEven ? C.teal : C.blue).withValues(alpha: .35 + .3 * q.abs()), fill: true);
          }
          s.rect(Rect.fromLTWH(60 + w, 98, 10, 94), C.steel, fill: true);
          s.line(const Offset(260, 60), const Offset(260, 230), C.dim, 1, true);
          s.vec(Offset(275 + d, 145), 40 * q, 0, C.green);
          s.mid('u = ${fq(s['U'] * q, 'V', 3)}', const Offset(150, 60), c: C.yellow, bold: true, size: 14);
          s.mid('Δl = ${fq(s['Δl'] * q, 'm', 3)}', const Offset(150, 235), c: C.green, bold: true, size: 14);
          s.caption(tr('Удължението е силно увеличено', 'The elongation is greatly magnified'));
        },
        title: const Tx('Обратен ефект: напрежение → движение', 'Converse effect: voltage → motion'),
      ),
      tran(
        'Генериран заряд и товар',
        'Generated charge and load',
        () => loop(r('R1', 1e6), src: 'P1', type: 'piezo', p: const {}),
        (q) => 4 / q('P1', 'f'),
        (c) => [
          c.st(
            'Амплитуда на генерирания заряд',
            'Generated charge amplitude',
            'Q = d F',
            'C',
            {'d': c.p('P1', 'd'), 'F': c.p('P1', 'F'), 'Q': c.p('P1', 'd') * c.p('P1', 'F')},
            'Измереният сигнал зависи от капацитета, утечката и товара.',
            'The measured signal depends on capacitance, leakage and load.',
          ),
        ],
        knobs: const ['P1.F', 'P1.f', 'P1.C', 'R1.R'],
        probes: const [Probe.u('R1')],
      ),
    ],
  ),
];

/// Три фазови намотки a, b, c върху статора; [t] – електрически ъгъл.
void _threePhase(Pen s, Offset o, double r, double t) {
  const col = [C.orange, C.green, C.violet], nm = ['A', 'B', 'C'];
  for (var k = 0; k < 3; k++) {
    final ax = 2 * pi * k / 3, i = cos(t - ax);
    _slot(s, _pol(o, r, ax + pi / 2), i, col[k]);
    _slot(s, _pol(o, r, ax - pi / 2), -i, col[k]);
    s.mid(nm[k], _pol(o, r + 21, ax + pi / 2), c: col[k], bold: true);
  }
}

final machines = <Entry>[
  Entry(
    'mc.rotfield',
    Cat.machines,
    Level.university,
    const Tx('Въртящо се магнитно поле', 'Rotating magnetic field'),
    const Tx(
      'Три намотки, разположени на 120° и захранени с трифазен ток, създават поле с постоянна големина, което се върти.',
      'Three coils placed 120° apart and fed with three-phase current create a field of constant magnitude that rotates.',
    ),
    formula: r'n_s = \frac{60 f}{p}',
    tags: 'трифазен ток Тесла синхронна скорост three-phase Tesla synchronous speed',
    src: ['chapman'],
    cond: const Tx('Синусоидално разпределено поле, симетрични токове.', 'Sinusoidally distributed field, balanced currents.'),
    uses: const Tx('Всички трифазни машини.', 'All three-phase machines.'),
    demos: [
      SceneDemo(
        [
          p('B_m', 'индукция от една фаза', 'flux density of one phase', 'T', .6, .1, 1),
          p('f', 'честота', 'frequency', 'Hz', 50, 5, 400),
          p('p', 'двойки полюси', 'pole pairs', '', 1, 1, 6, integer: true),
        ],
        [
          o('B', 'индукция на полето', 'field flux density', 'T', (v) => 1.5 * v['B_m']),
          o('n_s', 'синхронна скорост', 'synchronous speed', 'min⁻¹', (v) => 60 * v['f'] / v['p']),
        ],
        (v) => [
          st(
            'Сумарно поле',
            'Resultant field',
            r'B = \frac{3}{2} B_m',
            'Трите пулсиращи полета се сумират векторно до постоянна големина.',
            'The three pulsating fields add as vectors to a constant magnitude.',
          ),
          st('Синхронна скорост', 'Synchronous speed', r'n_s = \frac{60 f}{p}'),
        ],
        (s) {
          const o0 = Offset(125, 135);
          final t = s.t * 1.2;
          _stator(s, o0, 66);
          _threePhase(s, o0, 92, t);
          const col = [C.orange, C.green, C.violet];
          var e = o0;
          for (var k = 0; k < 3; k++) {
            final a = 2 * pi * k / 3, m = 44 * cos(t - a);
            final d = Offset(cos(a), -sin(a)) * m;
            s.arrow(o0, o0 + d, col[k].withValues(alpha: .5), w: 1.6);
            s.arrow(e, e + d, col[k], w: 2);
            e += d;
          }
          s.circle(o0, 66, C.line, w: 1);
          s.arrow(o0, _pol(o0, 66, t), C.yellow, label: 'B', w: 3.4);
          final g = s.plot(const Rect.fromLTWH(265, 60, 115, 110), 0, 1, -1.2, 1.2, x: 't/T', y: 'i');
          for (var k = 0; k < 3; k++) {
            g.fn((x) => cos(2 * pi * x - 2 * pi * k / 3), col[k], w: 1.8);
          }
          g.vline(t / 2 / pi % 1, C.yellow);
          s.mid('n_s = ${fq(s['n_s'], 'min⁻¹', 4)}', const Offset(320, 205), c: C.yellow, bold: true, size: 14);
          s.caption(tr('Схемата е за една двойка полюси; въртенето е забавено', 'Drawn for one pole pair; rotation is slowed down'));
        },
      ),
    ],
  ),
  Entry(
    'mc.induction',
    Cat.machines,
    Level.university,
    const Tx('Асинхронен двигател', 'Induction motor'),
    const Tx(
      'Въртящото се поле индуцира токове в ротора. Роторът винаги изостава – без хлъзгане няма индукция и момент.',
      'The rotating field induces rotor currents. The rotor always lags – without slip there is no induction and no torque.',
    ),
    formula: r's = \frac{n_s - n}{n_s}',
    tags: 'хлъзгане критичен момент кафезен ротор slip squirrel cage',
    part: 'induction',
    src: ['chapman'],
    cond: const Tx(
      'Опростена заместителна схема: пренебрегнати съпротивление на статора и ток на намагнитване.',
      'Simplified equivalent circuit: stator resistance and magnetising current neglected.',
    ),
    limits: _noIron,
    uses: const Tx('Помпи, вентилатори, асансьори, промишленост.', 'Pumps, fans, lifts, industry.'),
    demos: [
      SceneDemo(
        [
          p('U', 'фазово напрежение', 'phase voltage', 'V', 230, 50, 400),
          p('f', 'честота', 'frequency', 'Hz', 50, 25, 60),
          p('p', 'двойки полюси', 'pole pairs', '', 2, 1, 4, integer: true),
          p('R_2', 'съпротивление на ротора', 'rotor resistance', 'Ω', 1.2, .2, 5),
          p('X', 'индуктивно съпротивление', 'leakage reactance', 'Ω', 8, 2, 20),
          p('s', 'хлъзгане', 'slip', '', .05, .005, 1),
        ],
        [
          o('n_s', 'синхронна скорост', 'synchronous speed', 'min⁻¹', (v) => 60 * v['f'] / v['p']),
          o('n', 'скорост на ротора', 'rotor speed', 'min⁻¹', (v) => (1 - v['s']) * v['n_s']),
          o('ω_s', 'синхронна ъглова скорост', 'synchronous angular speed', 'rad/s', (v) => 2 * pi * v['f'] / v['p']),
          o('I_2', 'приведен ток на ротора', 'referred rotor current', 'A', (v) => v['U'] / sqrt(sq(v['R_2'] / v['s']) + sq(v['X']))),
          o('M', 'въртящ момент', 'torque', 'N·m', (v) => 3 * sq(v['I_2']) * v['R_2'] / (v['s'] * v['ω_s'])),
          o('s_k', 'критично хлъзгане', 'breakdown slip', '', (v) => v['R_2'] / v['X']),
          o('M_k', 'критичен момент', 'breakdown torque', 'N·m', (v) => 3 * sq(v['U']) / (2 * v['ω_s'] * v['X'])),
        ],
        (v) => [
          st('Синхронна скорост', 'Synchronous speed', r'n_s = \frac{60 f}{p}'),
          st('Скорост на ротора', 'Rotor speed', r'n = (1 - s) n_s'),
          st('Синхронна ъглова скорост', 'Synchronous angular speed', r'ω_s = \frac{2π f}{p}'),
          st('Ток на ротора', 'Rotor current', r'I_2 = \frac{U}{\sqrt{(\frac{R_2}{s})^2 + X^2}}'),
          st('Въртящ момент', 'Torque', r'M = \frac{3 I_2^2 R_2}{s ω_s}'),
          st(
            'Критично хлъзгане',
            'Breakdown slip',
            r's_k = \frac{R_2}{X}',
            v['s'] > v['s_k'] ? 'Работната точка е в неустойчивата част при постоянен товар.' : 'Работната точка е в устойчивата част.',
            v['s'] > v['s_k'] ? 'The operating point is in the unstable part for a constant load.' : 'The operating point is in the stable part.',
          ),
          st('Критичен момент', 'Breakdown torque', r'M_k = \frac{3 U^2}{2 ω_s X}'),
        ],
        (s) {
          const o0 = Offset(105, 120);
          final t = s.t * 1.4, r = t * (1 - s['s']);
          _stator(s, o0, 56);
          _threePhase(s, o0, 82, t);
          s.circle(o0, 52, C.steel.withValues(alpha: .35), fill: true);
          for (var i = 0; i < 12; i++) {
            final a = r + i * pi / 6, cur = cos(t - a);
            final c = Color.lerp(C.dim, cur > 0 ? C.orange : C.blue, cur.abs() * min(1, .25 + s['I_2'] / 20))!;
            s.circle(_pol(o0, 43, a), 6, c, fill: true);
          }
          s.line(o0, _pol(o0, 34, r), C.text, 3);
          s.arrow(o0, _pol(o0, 66, t), C.yellow, label: 'B', w: 3);
          final g = s.plot(const Rect.fromLTWH(235, 35, 145, 180), 0, s['n_s'], 0, s['M_k'] * 1.15, x: 'n, min⁻¹', y: 'M, N·m');
          double m(double n) {
            final q = max(1e-6, 1 - n / s['n_s']);
            return 3 * sq(s['U']) * s['R_2'] / q / (s['ω_s'] * (sq(s['R_2'] / q) + sq(s['X'])));
          }

          g.fn(m, C.teal, w: 2.4, n: 260);
          g.dot(s['n'], s['M'], C.yellow, guides: true);
          s.mid('M = ${fq(s['M'], 'N·m', 3)}', const Offset(105, 250), c: C.teal, bold: true, size: 14);
          s.mid('n = ${fq(s['n'], 'min⁻¹', 4)}', const Offset(308, 250), c: C.yellow, bold: true, size: 13);
          s.caption(tr('Полето (жълто) изпреварва ротора (бяло)', 'The field (yellow) runs ahead of the rotor (white)'));
        },
      ),
      _phaseMachine('induction'),
    ],
  ),
  Entry(
    'mc.synchronous',
    Cat.machines,
    Level.university,
    const Tx('Синхронна машина', 'Synchronous machine'),
    const Tx(
      'Роторът с магнити или възбуждане се върти точно със скоростта на полето. Товарът само увеличава ъгъла между тях.',
      'The magnetised rotor turns exactly at field speed. The load only increases the angle between them.',
    ),
    formula: r'P = \frac{3 U E}{X_s} \sin δ',
    tags: 'ъгъл на натоварване електроцентрала load angle power plant',
    part: 'synchronous',
    src: ['chapman'],
    cond: const Tx('Неявнополюсна машина, пренебрегнато съпротивление на котвата.', 'Round-rotor machine, armature resistance neglected.'),
    limits: const Tx('Люлеенето на ротора не се моделира.', 'Rotor swinging is not modelled.'),
    uses: const Tx('Генератори в централи, прецизни двигатели.', 'Power plant generators, precision motors.'),
    demos: [
      SceneDemo(
        [
          p('U', 'фазово напрежение', 'phase voltage', 'V', 230, 100, 400),
          p('E', 'ЕДН от възбуждането', 'excitation EMF', 'V', 260, 50, 450),
          p('X_s', 'синхронно съпротивление', 'synchronous reactance', 'Ω', 5, 1, 20),
          p('δ', 'ъгъл на натоварване', 'load angle', '°', 25, 0, 120, scale: pi / 180),
          p('f', 'честота', 'frequency', 'Hz', 50, 25, 60),
          p('p', 'двойки полюси', 'pole pairs', '', 2, 1, 6, integer: true),
        ],
        [
          o('P', 'мощност', 'power', 'W', (v) => 3 * v['U'] * v['E'] / v['X_s'] * sin(v['δ'])),
          o('ω_s', 'синхронна ъглова скорост', 'synchronous angular speed', 'rad/s', (v) => 2 * pi * v['f'] / v['p']),
          o('M', 'въртящ момент', 'torque', 'N·m', (v) => v['P'] / v['ω_s']),
          o('P_m', 'граница на устойчивост', 'stability limit', 'W', (v) => 3 * v['U'] * v['E'] / v['X_s']),
        ],
        (v) => [
          st('Мощност', 'Power', r'P = \frac{3 U E}{X_s} \sin δ'),
          st('Синхронна ъглова скорост', 'Synchronous angular speed', r'ω_s = \frac{2π f}{p}'),
          st('Въртящ момент', 'Torque', r'M = \frac{P}{ω_s}'),
          st(
            'Най-голяма мощност (δ = 90°)',
            'Maximum power (δ = 90°)',
            r'P_m = \frac{3 U E}{X_s}',
            v['δ'] > pi / 2 ? 'δ > 90°: роторът изпада от синхронизъм.' : 'Машината работи устойчиво.',
            v['δ'] > pi / 2 ? 'δ > 90°: the rotor falls out of step.' : 'The machine runs stably.',
          ),
        ],
        (s) {
          const o0 = Offset(105, 120);
          final d = s['δ'], t = s.t * 1.2, r = d > pi / 2 ? t * .7 : t - d;
          _stator(s, o0, 56);
          _threePhase(s, o0, 82, t);
          _magnet(s, o0, 52, r);
          s.arrow(o0, _pol(o0, 66, t), C.yellow, label: 'B', w: 3);
          final g = s.plot(const Rect.fromLTWH(235, 45, 145, 165), 0, 180, 0, s['P_m'] * 1.15e-3, x: 'δ, °', y: 'P, kW');
          g.fn((x) => s['P_m'] * 1e-3 * sin(x * pi / 180), C.teal, w: 2.4);
          g.vline(90, C.red);
          g.dot(s['δ'] * 180 / pi, s['P'] / 1e3, C.yellow, guides: true, label: fq(s['P'], 'W', 3));
          s.mid(
            d > pi / 2 ? tr('Изпадане от синхронизъм', 'Loss of synchronism') : 'M = ${fq(s['M'], 'N·m', 3)}',
            const Offset(150, 252),
            c: d > pi / 2 ? C.red : C.teal,
            bold: true,
            size: 14,
          );
        },
      ),
      _phaseMachine('synchronous'),
    ],
  ),
  Entry(
    'mc.generator',
    Cat.machines,
    Level.school,
    const Tx('Генератор', 'Electric generator'),
    const Tx(
      'Намотка се върти в магнитно поле. Променящият се поток индуцира електродвижещо напрежение.',
      'A coil rotates in a magnetic field. The changing flux induces an electromotive force.',
    ),
    formula: r'e = N B S ω \sin(ω t)',
    tags: 'ЕДН индукция колектор пръстени slip rings induction EMF',
    part: 'generator',
    src: ['up2:13', 'chapman'],
    cond: const Tx(
      'Еднородно поле, без товар в сцените и с резистивен товар в схемата.',
      'Uniform field, open circuit in the scenes and resistive load in the circuit.',
    ),
    limits: const Tx('Реакцията на котвата не се моделира.', 'Armature reaction is not modelled.'),
    uses: const Tx('Електроцентрали, динама, вятърни турбини.', 'Power plants, dynamos, wind turbines.'),
    demos: [
      for (final com in [false, true])
        SceneDemo(
          [
            p('N', 'навивки', 'turns', '', 100, 1, 500, integer: true),
            p('B', 'магнитна индукция', 'flux density', 'T', .5, .05, 1.5),
            p('S', 'площ', 'area', 'cm²', 100, 10, 500, scale: 1e-4),
            p('n', 'обороти', 'speed', 'min⁻¹', 1500, 60, 6000),
          ],
          [
            o('ω', 'ъглова скорост', 'angular speed', 'rad/s', (v) => v['n'] * pi / 30),
            o('E_m', 'амплитуда на ЕДН', 'EMF amplitude', 'V', (v) => v['N'] * v['B'] * v['S'] * v['ω']),
            if (!com) o('E', 'ефективна стойност', 'RMS value', 'V', (v) => v['E_m'] / sqrt(2)),
            if (com) o('E_sr', 'средна стойност', 'mean value', 'V', (v) => 2 * v['E_m'] / pi),
            o('f', 'честота', 'frequency', 'Hz', (v) => v['n'] / 60),
          ],
          (v) => [
            st('Ъглова скорост', 'Angular speed', r'ω = \frac{π n}{30}'),
            st('Амплитуда на ЕДН', 'EMF amplitude', r'E_m = N B S ω'),
            if (!com) st('Ефективна стойност', 'RMS value', r'E = \frac{E_m}{\sqrt{2}}'),
            if (com) st('Средна стойност след колектора', 'Mean value after the commutator', r'E_{sr} = \frac{2 E_m}{π}'),
            st('Честота', 'Frequency', r'f = \frac{n}{60}'),
          ],
          (s) {
            const o0 = Offset(150, 105);
            final a = s.t * 1.1;
            s.block(const Rect.fromLTWH(10, 45, 44, 120), C.red, 'N');
            s.block(const Rect.fromLTWH(246, 45, 44, 120), C.blue, 'S');
            for (var i = 0; i < 5; i++) {
              s.arrow(Offset(60, 57.0 + i * 24), Offset(240, 57.0 + i * 24), C.violet.withValues(alpha: .3), w: 1.2);
            }
            final d = Offset(-sin(a), -cos(a)), e = sin(a);
            s.line(o0 + d * 56, o0 - d * 56, C.orange, 5);
            _slot(s, o0 + d * 56, e, C.orange);
            _slot(s, o0 - d * 56, -e, C.orange);
            s.circle(o0, 12, C.yellow, w: com ? 2 : 4);
            if (com) s.line(o0 + Offset(-d.dy, d.dx) * 14, o0 - Offset(-d.dy, d.dx) * 14, C.bg, 5);
            final g = s.plot(const Rect.fromLTWH(45, 195, 330, 75), 0, 3, com ? 0 : -s['E_m'] * 1.15, s['E_m'] * 1.15, x: 't/T', y: 'e, V');
            double y(double x) => s['E_m'] * (com ? sin(2 * pi * x).abs() : sin(2 * pi * x));
            g.fn(y, C.yellow, w: 2.2, n: 240);
            final x = a / 2 / pi % 3;
            g.dot(x, y(x), C.yellow, label: fq(y(x), 'V', 3));
            s.mid(tr('поток', 'flux'), const Offset(345, 70), c: C.dim);
            s.mid('Φ = ${fq(s['B'] * s['S'] * cos(a), 'Wb', 2)}', const Offset(345, 90), c: C.violet, size: 13);
            s.mid('e = ${fq(y(x), 'V', 3)}', const Offset(345, 115), c: C.yellow, bold: true, size: 13);
          },
          title: com
              ? const Tx('С колектор: пулсиращ прав ток', 'With a commutator: pulsating DC')
              : const Tx('С пръстени: променлив ток', 'With slip rings: AC'),
        ),
      tran(
        'Натоварена въртяща се рамка',
        'Loaded rotating loop',
        () => loop(r('R1', 100), src: 'G1', type: 'generator', p: const {}),
        (q) => 3 / q('G1', 'f'),
        (c) {
          final a = c.p('G1', 'A'), n = c.p('G1', 'N'), b = c.p('G1', 'B'), f = c.p('G1', 'f');
          return [
            c.st(
              'Амплитуда на ЕДН',
              'Peak EMF',
              'E = 2π f N B A',
              'V',
              {'E': 2 * pi * f * n * b * a, 'f': f, 'N': n, 'B': b, 'A': a},
              'Външен двигател поддържа постоянна скорост. Входната мощност покрива товара и медните загуби.',
              'An external drive holds speed constant and supplies load power and copper losses.',
            ),
          ];
        },
        knobs: const ['G1.f', 'G1.B', 'R1.R'],
        probes: const [Probe.u('R1'), Probe.i('R1')],
      ),
    ],
  ),
  Entry(
    'mc.speed',
    Cat.machines,
    Level.university,
    const Tx('Регулиране на скоростта с ШИМ', 'PWM speed control'),
    const Tx(
      'Ключът подава импулси към двигателя. Индуктивността изглажда тока, а инерцията – скоростта.',
      'The switch feeds pulses to the motor. Inductance smooths the current and inertia smooths the speed.',
    ),
    part: 'motor',
    formula: r'ω ≈ \frac{D U k - R_a M}{k^2 + R_a b}',
    tags: 'PWM чопър обратен диод chopper freewheel',
    src: ['mohan', 'chapman'],
    cond: const Tx('Непрекъснат ток през котвата.', 'Continuous armature current.'),
    limits: const Tx('Комутационните загуби не се моделират.', 'Switching losses are not modelled.'),
    uses: const Tx('Електроинструменти, роботи, електромобили.', 'Power tools, robots, electric vehicles.'),
    demos: [
      tran(
        'Двигател с обратен диод',
        'Motor with a freewheel diode',
        () => loop(
          const Ser([
            El('S1', 'pwm', {'f': 2000, 'D': .5}),
            Par([El('M1', 'motor', {}), El('D1', 'schottky', {}, true)]),
          ]),
        ),
        (q) => 6 * q('M1', 'J') * q('M1', 'Ra') / (sq(q('M1', 'kφ')) + q('M1', 'Ra') * q('M1', 'b')),
        (c) {
          double q(String k) => c.p('M1', k);
          final k = q('kφ'),
              r = q('Ra'),
              v = {'D': c.p('S1', 'D'), 'k': k, 'R_a': r, 'M': q('M'), 'b': q('b'), 'U_sr': c.p('S1', 'D') * c.p('U', 'U')};
          v['ω'] = max(0, (v['U_sr']! * k - r * q('M')) / (k * k + r * q('b')));
          final e = c.end, wm = c.mean((t) => c.at('M1', t).x[1], e * .9, e, 400);
          return [
            c.st('Средно напрежение', 'Mean voltage', r'U_{sr} = D U', 'V', v),
            if (v['ω']! > 0)
              c.st(
                'Очаквана скорост',
                'Expected speed',
                r'ω = \frac{U_{sr} k - R_a M}{k^2 + R_a b}',
                'rad/s',
                v,
                'Падът върху диода и ключа е пренебрегнат.',
                'The diode and switch drops are neglected.',
              ),
            say('Скорост от симулацията', 'Speed from the simulation', null, fq(wm, 'rad/s', 3), fq(wm, 'rad/s', 3)),
          ];
        },
        knobs: const ['S1.D', 'M1.M', 'M1.La', 'U.U'],
        probes: const [
          Probe.i('M1'),
          Probe.x('M1', 1, 'rad/s', label: 'ω(M1)'),
        ],
        n: 8000,
      ),
    ],
  ),
];

void _mic(Pen s, bool cond) {
  final w = 2 * pi * .8, x = sin(w * s.t), v = cos(w * s.t), a = 9 * x;
  for (var q = 0; q < 6; q++) {
    final xx = 20.0 + (s.t * 36 + q * 24) % 120;
    s.line(Offset(xx, 55), Offset(xx, 175), C.teal.withValues(alpha: .5), 2);
  }
  s.path(
    Path()
      ..moveTo(160, 45)
      ..quadraticBezierTo(160 + 2 * a, 115, 160, 185),
    C.text,
    w: 3,
  );
  if (cond) {
    s.rect(const Rect.fromLTWH(190, 45, 8, 140), C.yellow, fill: true);
    for (var i = 0; i < 6; i++) {
      s.mid('+', Offset(206, 57.0 + i * 23), c: C.red, bold: true, size: 13);
      s.mid('−', Offset(146, 57.0 + i * 23), c: C.blue, bold: true, size: 13);
    }
    s.dim(const Offset(160, 200), const Offset(190, 200), 'd');
  } else {
    s.rect(Rect.fromLTWH(160 + a, 92, 44, 8), C.orange, fill: true);
    s.rect(Rect.fromLTWH(160 + a, 130, 44, 8), C.orange, fill: true);
    s.block(const Rect.fromLTWH(182, 60, 46, 26), C.red, 'N');
    s.block(const Rect.fromLTWH(182, 104, 46, 22), C.blue, 'S');
    s.block(const Rect.fromLTWH(182, 144, 46, 26), C.red, 'N');
  }
  final u = cond ? x : v;
  final g = s.plot(const Rect.fromLTWH(255, 60, 125, 110), 0, 2.5, -1.2, 1.2, x: 't', y: 'u');
  g.fn((q) => cond ? sin(w * (s.t - 2.5 + q)) : cos(w * (s.t - 2.5 + q)), C.yellow, w: 2);
  g.dot(2.5, u, C.yellow);
  s.mid('U_m = ${fq(s['U_m'], 'V', 3)}', const Offset(318, 200), c: C.yellow, bold: true, size: 14);
  s.caption(
    cond
        ? tr('Напрежението следва отместването на мембраната', 'The voltage follows the diaphragm displacement')
        : tr('Напрежението следва скоростта на мембраната', 'The voltage follows the diaphragm velocity'),
  );
}

CircuitDemo _driver(String type) => tran(
  'Задвижване с вграден мост',
  'Drive with integrated bridge',
  () => loop(El('M1', type), p: const {'U': 6}),
  (q) => .5,
  (c) {
    final d = c.at('M1', c.run!.last.t), w = d.s[1], b = d.p['load']!;
    return [
      c.st(
        'Мощност във вискозния товар',
        'Viscous load power',
        'P = b ω^2',
        'W',
        {'P': b * w * w, 'b': b, 'ω': w},
        'Двата извода са на DC шината. Идеален мост, резистивни намотки и зададена команда. Скоростта и ъгълът се изчисляват по момента.',
        'The two pins are the DC bus. Ideal bridge, resistive windings and a command setting. Speed and angle follow from torque.',
      ),
    ];
  },
  knobs: [
    if (type == 'bldc') 'M1.duty' else if (type == 'servo') 'M1.target' else ...['M1.rate', 'M1.reverse'],
    'M1.load',
    'M1.J',
  ],
  n: 3000,
  probes: const [Probe.i('M1'), Probe.x('M1', 1, 'rad/s')],
);

CircuitDemo _phaseMachine(String type) => tran(
  'Фаза на симетрична трифазна машина',
  'One phase of a balanced three-phase machine',
  () => loop(El('M1', type), type: 'vac', p: const {'U': 100, 'f': 50}),
  (q) => 12 / q('U', 'f'),
  (c) {
    final p = c.sim.sch.part('M1').p, f = c.p('U', 'f'), pairs = p['pairs']!, n = 60 * f / pairs;
    final start = c.end - 1 / f;
    final p1 = c.mean((t) => c.at('M1', t).s[3], start, c.end);
    final speed = 2 * pi * f / pairs * (1 - (p['slip'] ?? 0));
    return [
      c.st(
        'Синхронна скорост',
        'Synchronous speed',
        'n = 60 f / p',
        'min⁻¹',
        {'n': n, 'f': f, 'p': pairs},
        'Задайте еднаква честота на машината и източника с нулева фаза. Скоростта се задава кинематично. Стартът и загубата на синхронизъм са извън модела.',
        'Match machine frequency to the zero-phase source. Speed is imposed. Startup and loss of synchronism are outside this model.',
      ),
      if ((p['f']! - f).abs() < 1e-8 && speed > 0)
        c.st('Среден момент за последния период', 'Last-cycle mean torque', r'M = 3 P / ω', 'N·m', {'M': 3 * p1 / speed, 'P': p1, 'ω': speed}),
    ];
  },
  knobs: [
    if (type == 'induction') 'M1.slip' else ...['M1.delta', 'M1.E'],
    'M1.pairs',
    'U.U',
  ],
  n: 3000,
  probes: const [Probe.i('M1'), Probe.u('M1')],
);
