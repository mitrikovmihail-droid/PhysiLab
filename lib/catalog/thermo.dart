import 'dsl.dart';

const _ideal = Tx(
  'Идеален газ: молекулите са точкови и не си взаимодействат от разстояние; процесът е равновесен.',
  'Ideal gas: point molecules without long-range interaction; quasi-static process.',
);
const _idealLim = Tx(
  'При високо налягане и близо до втечняване реалните газове се отклоняват.',
  'Real gases deviate at high pressure and near liquefaction.',
);

/// Съд с бутало: височината следва обема, скоростта на молекулите – √T.
void gasBox(Pen s, Rect box, double frac, double temp, {double count = 1, Color? c, bool piston = true, double tRef = 300}) {
  final top = piston ? lerp(box.bottom - 24, box.top + 10, clamp01(frac)) : box.top;
  final hot = clamp01((temp - 200) / 500), col = c ?? Color.lerp(C.blue, C.red, hot)!;
  s.rect(Rect.fromLTRB(box.left, top, box.right, box.bottom), col.withValues(alpha: .14), fill: true);
  s.poly([box.topLeft, box.bottomLeft, box.bottomRight, box.topRight], C.line, w: 2.5);
  final w = box.width - 12, h = box.bottom - top - 12, v = 42 * sqrt(temp / tRef);
  final n = (min(90, 34 * count) * s.q.particles.clamp(.4, 1)).round();
  for (var i = 0; i < n && h > 4; i++) {
    // Отражение от стените чрез триъгълна вълна – затворен вид, без натрупване.
    final a = rnd(i) * 2 * pi, sp = v * (.5 + rnd(i, 5));
    double tri(double x, double l) {
      final m = ((x % (2 * l)) + 2 * l) % (2 * l);
      return m < l ? m : 2 * l - m;
    }

    s.circle(
      Offset(box.left + 6 + tri(rnd(i, 1) * w + cos(a) * sp * s.t, w), top + 6 + tri(rnd(i, 2) * h + sin(a) * sp * s.t, h)),
      2.4,
      col,
      fill: true,
    );
  }
  if (piston) {
    s.block(Rect.fromLTRB(box.left + 1, top - 10, box.right - 1, top), C.steel);
    s.line(Offset(box.center.dx, top - 10), Offset(box.center.dx, box.top - 22), C.steel, 5);
  }
}

double _osc(double t, [double period = 8]) => (1 - cos(2 * pi * t / period)) / 2;

/// Процес с идеален газ в p–V диаграма.
Entry _process(
  String id,
  Tx name,
  Tx desc,
  String formula,
  String tags,
  List<PSpec> ps,
  List<Out> outs,
  List<CalcStep> Function(Vals v) steps,
  double Function(Vals v, double f) vol,
  double Function(Vals v, double f) prs, {
  Tx? cond,
  Level level = Level.school,
  List<String> src = const ['up2:2', 'cp:13'],
}) => Entry(
  id,
  Cat.thermo,
  level,
  name,
  desc,
  formula: formula,
  tags: tags,
  src: src,
  cond: cond ?? _ideal,
  limits: _idealLim,
  demos: [
    SceneDemo(ps, outs, steps, (s) {
      final f = _osc(s.t), V = vol(s.v, f), P = prs(s.v, f), n = s['n'], T = P * V / (n * K.r);
      final vm = max(vol(s.v, 0), vol(s.v, 1)) * 1.15, pm = max(prs(s.v, 0), prs(s.v, 1)) * 1.15;
      gasBox(s, const Rect.fromLTRB(25, 60, 145, 240), V / vm, T);
      s.arrow(const Offset(85, 18), Offset(85, 18 + 20 * P / pm + 4), C.yellow, label: 'p');
      final pl = s.plot(const Rect.fromLTWH(200, 40, 180, 120), 0, vm * 1e3, 0, pm / 1e3, x: 'V, L', y: 'p, kPa');
      // Изотерми за ориентир.
      for (final q in [.7, 1.0, 1.4]) {
        final tt = q * prs(s.v, 0) * vol(s.v, 0);
        pl.fn((v) => v <= 0 ? double.nan : tt / v, C.grid.withValues(alpha: 1), w: 1, from: vm * 30);
      }
      pl.pts([for (var i = 0; i <= 40; i++) (vol(s.v, i / 40) * 1e3, prs(s.v, i / 40) / 1e3)], C.orange, w: 2.4);
      pl.dot(V * 1e3, P / 1e3, C.yellow);
      s.text('V = ${fmt(V * 1e3, 3)} L', const Offset(200, 200), c: C.teal, bold: true);
      s.text('p = ${fmt(P / 1e3, 3)} kPa', const Offset(200, 220), c: C.yellow, bold: true);
      s.text('T = ${fmt(T, 4)} K', const Offset(200, 240), c: C.red, bold: true);
      s.text('n = ${fmt(n, 3)} mol', const Offset(300, 200), c: C.dim);
    }),
  ],
);

PSpec _n([double d = .1]) => p('n', 'количество вещество', 'amount of substance', 'mol', d, .02, 1);
PSpec _t(String k, String bg, String en, [double d = 300, double a = 200, double b = 800]) => p(k, bg, en, 'K', d, a, b);
PSpec _v(String k, String bg, String en, [double d = 2, double a = .5, double b = 10]) => p(k, bg, en, 'L', d, a, b, scale: 1e-3);

final thermo = <Entry>[
  Entry(
    'th.zeroth',
    Cat.thermo,
    Level.school,
    const Tx('Нулев закон на термодинамиката', 'Zeroth law of thermodynamics'),
    const Tx(
      'Ако две тела са в топлинно равновесие с трето, те са в равновесие и помежду си. Това прави възможно измерването на температура.',
      'If two bodies are each in thermal equilibrium with a third, they are in equilibrium with each other. This makes temperature measurable.',
    ),
    formula: r'T_A = T_C, T_B = T_C ⇒ T_A = T_B',
    tags: 'равновесие температура термометър equilibrium',
    src: ['up2:1'],
    cond: const Tx('Изолирана система от две тела; без фазови преходи.', 'Isolated system of two bodies; no phase changes.'),
    demos: [
      SceneDemo(
        [
          p('m_1', 'маса 1', 'mass 1', 'kg', 1, .1, 5),
          p('m_2', 'маса 2', 'mass 2', 'kg', 2, .1, 5),
          p('T_1', 'температура 1', 'temperature 1', 'K', 360, 250, 400),
          p('T_2', 'температура 2', 'temperature 2', 'K', 280, 250, 400),
          p('c_1', 'специфичен топлинен капацитет 1', 'specific heat 1', 'J/(kg·K)', 900, 100, 4186),
          p('c_2', 'специфичен топлинен капацитет 2', 'specific heat 2', 'J/(kg·K)', 385, 100, 4186),
        ],
        [
          o(
            'T',
            'равновесна температура',
            'equilibrium temperature',
            'K',
            (v) => (v['m_1'] * v['c_1'] * v['T_1'] + v['m_2'] * v['c_2'] * v['T_2']) / (v['m_1'] * v['c_1'] + v['m_2'] * v['c_2']),
          ),
          o('Q', 'обменена топлина', 'heat exchanged', 'J', (v) => v['m_1'] * v['c_1'] * (v['T_1'] - v['T'])),
        ],
        (v) => [
          law('Топлинен баланс', 'Heat balance', r'm_1 c_1 (T_1 - T) = m_2 c_2 (T - T_2)'),
          st('Равновесна температура', 'Equilibrium temperature', r'T = \frac{m_1 c_1 T_1 + m_2 c_2 T_2}{m_1 c_1 + m_2 c_2}'),
          st(
            'Обменена топлина',
            'Heat exchanged',
            r'Q = m_1 c_1 (T_1 - T)',
            'Знакът показва посоката: положителен – от тяло 1 към тяло 2.',
            'The sign shows direction: positive – from body 1 to body 2.',
          ),
        ],
        (s) {
          final k = exp(-cyc(s.t, 9) / 1.6), a = s['T'] + (s['T_1'] - s['T']) * k, b = s['T'] + (s['T_2'] - s['T']) * k;
          Color hc(double t) => Color.lerp(C.blue, C.red, clamp01((t - 250) / 150))!;
          s.block(const Rect.fromLTRB(60, 60, 180, 160), hc(a), 'A: ${fmt(a, 4)} K');
          s.block(const Rect.fromLTRB(184, 60, 304, 160), hc(b), 'B: ${fmt(b, 4)} K');
          final d = (a - b) / 80;
          for (var i = 0; i < 4; i++) {
            final u = (s.t * .7 + i / 4) % 1;
            if (d.abs() > .02) {
              s.vec(Offset(182 + d.sign * (u * 60 - 30), 75 + i * 23), d.sign * (8 + 16 * d.abs()), 0, C.yellow.withValues(alpha: 1 - u));
            }
          }
          final pl = s.plot(const Rect.fromLTWH(60, 195, 280, 68), 0, 9, min(s['T_1'], s['T_2']) - 5, max(s['T_1'], s['T_2']) + 5, x: 't', y: 'T, K');
          pl.fn((t) => s['T'] + (s['T_1'] - s['T']) * exp(-t / 1.6), C.red);
          pl.fn((t) => s['T'] + (s['T_2'] - s['T']) * exp(-t / 1.6), C.blue);
          pl.hline(s['T'], C.dim, 'T');
          s.text(s.val('T'), const Offset(200, 24), align: 0, bold: true, size: 14);
        },
      ),
    ],
  ),
  Entry(
    'th.first',
    Cat.thermo,
    Level.school,
    const Tx('Първи закон на термодинамиката', 'First law of thermodynamics'),
    const Tx(
      'Подадената топлина се разпределя между промяната на вътрешната енергия и извършената работа. Енергията се запазва.',
      'Heat supplied is shared between the change in internal energy and the work done. Energy is conserved.',
    ),
    formula: r'Q = ΔU + A',
    tags: 'вътрешна енергия работа internal energy work',
    src: ['up2:3'],
    cond: _ideal,
    demos: [
      SceneDemo(
        [
          _n(),
          _t('T_1', 'начална температура', 'initial temperature'),
          p('ΔT', 'нагряване', 'temperature rise', 'K', 150, 10, 400),
          p('i', 'степени на свобода', 'degrees of freedom', '', 5, 3, 6, integer: true),
        ],
        [
          o('A', 'работа на газа', 'work done by the gas', 'J', (v) => v['n'] * K.r * v['ΔT']),
          o('ΔU', 'промяна на вътрешната енергия', 'internal energy change', 'J', (v) => v['i'] / 2 * v['n'] * K.r * v['ΔT']),
          o('Q', 'подадена топлина', 'heat supplied', 'J', (v) => v['A'] + v['ΔU']),
        ],
        (v) => [
          law('Първи закон', 'First law', r'Q = ΔU + A', 'Показано е нагряване при постоянно налягане.', 'Heating at constant pressure is shown.'),
          st('Работа на газа', 'Work done by the gas', r'A = n R ΔT'),
          st(
            'Вътрешна енергия',
            'Internal energy',
            r'ΔU = \frac{i}{2} n R ΔT',
            'i = 3 за едноатомен, 5 за двуатомен газ.',
            'i = 3 for a monatomic, 5 for a diatomic gas.',
          ),
          st('Подадена топлина', 'Heat supplied', r'Q = ΔU + A'),
        ],
        (s) {
          final f = smooth(0, 5, cyc(s.t, 7)), T = s['T_1'] + s['ΔT'] * f;
          gasBox(s, const Rect.fromLTRB(40, 60, 160, 225), .85 * T / (s['T_1'] + 400), T);
          for (var i = 0; i < 5; i++) {
            final h = 16 + 6 * sin(s.t * 9 + i * 2);
            s.poly(
              [Offset(56 + i * 22.0, 262), Offset(60 + i * 22.0, 262 - h), Offset(66 + i * 22.0, 262)],
              f < 1 ? C.orange : C.grid,
              fill: true,
              close: true,
            );
          }
          final m = 180 / s['Q'];
          double y = 90;
          for (final (k, c) in [('Q', C.orange), ('ΔU', C.red), ('A', C.teal)]) {
            s.rect(Rect.fromLTWH(200, y, max(1, s[k] * m * f), 20), c, fill: true, round: 4);
            s.text('$k = ${fq(s[k] * f, 'J', 3)}', Offset(202, y - 10), c: c, bold: true);
            y += 50;
          }
        },
      ),
    ],
  ),
  Entry(
    'th.second',
    Cat.thermo,
    Level.university,
    const Tx('Втори закон на термодинамиката и ентропия', 'Second law of thermodynamics and entropy'),
    const Tx(
      'Топлината преминава самопроизволно само от горещо към студено; общата ентропия на изолирана система не намалява.',
      'Heat flows spontaneously only from hot to cold; the total entropy of an isolated system never decreases.',
    ),
    formula: r'ΔS ≥ 0',
    tags: 'ентропия необратимост entropy irreversible',
    src: ['up2:4'],
    cond: const Tx('Големи резервоари с постоянни температури.', 'Large reservoirs at constant temperatures.'),
    demos: [
      SceneDemo(
        [
          p('Q', 'пренесена топлина', 'heat transferred', 'J', 1000, 10, 5000),
          p('T_h', 'горещ резервоар', 'hot reservoir', 'K', 500, 350, 1000),
          p('T_c', 'студен резервоар', 'cold reservoir', 'K', 300, 200, 340),
        ],
        [
          o('S_h', 'промяна на ентропията на горещия', 'entropy change of the hot body', 'J/K', (v) => -v['Q'] / v['T_h']),
          o('S_c', 'промяна на ентропията на студения', 'entropy change of the cold body', 'J/K', (v) => v['Q'] / v['T_c']),
          o('ΔS', 'обща промяна', 'total change', 'J/K', (v) => v['S_h'] + v['S_c']),
        ],
        (v) => [
          st('Горещият резервоар губи ентропия', 'The hot reservoir loses entropy', r'S_h = -\frac{Q}{T_h}'),
          st('Студеният получава повече', 'The cold one gains more', r'S_c = \frac{Q}{T_c}'),
          st(
            'Общата ентропия расте',
            'Total entropy grows',
            r'ΔS = S_h + S_c',
            'Обратният самопроизволен процес би дал ΔS < 0 и не се наблюдава.',
            'The reverse spontaneous process would give ΔS < 0 and is never observed.',
          ),
        ],
        (s) {
          s.block(const Rect.fromLTRB(20, 60, 110, 170), C.red, '${fmt(s['T_h'], 3)} K');
          s.block(const Rect.fromLTRB(290, 60, 380, 170), C.blue, '${fmt(s['T_c'], 3)} K');
          s.rect(const Rect.fromLTRB(110, 100, 290, 130), C.grid, fill: true);
          for (var i = 0; i < 9; i++) {
            final u = (s.t * .3 + i / 9) % 1;
            s.circle(Offset(112 + u * 176, 106 + rnd(i) * 18), 4, Color.lerp(C.red, C.blue, u)!, fill: true);
          }
          s.text('Q →', const Offset(200, 86), align: 0, c: C.yellow, bold: true);
          final f = clamp01(cyc(s.t, 8) / 6), k = 130 / (s['S_c'] + 1e-9);
          for (final (y, key, c, l) in [(200.0, 'S_h', C.red, 'ΔS_h'), (224.0, 'S_c', C.blue, 'ΔS_c'), (248.0, 'ΔS', C.yellow, 'ΔS')]) {
            final v = s[key] * f;
            s.line(const Offset(200, 190), const Offset(200, 262), C.dim, 1);
            s.rect(Rect.fromLTRB(min(200, 200 + v * k), y - 8, max(200, 200 + v * k), y + 8), c, fill: true);
            s.text('$l = ${fq(v, 'J/K', 3)}', v < 0 ? Offset(212, y) : Offset(190, y), align: v < 0 ? -1 : 1, c: c);
          }
          s.caption(tr('изравняване на температурите – необратим процес', 'temperature equalisation – an irreversible process'));
        },
      ),
      SceneDemo(
        [p('N', 'брой молекули', 'number of molecules', '', 20, 2, 60, integer: true)],
        [
          o('W_2', 'двоичен логаритъм от броя микросъстояния', 'binary log of the number of microstates', '', (v) => v['N']),
          o('p', 'вероятност всички да са вляво', 'probability of all being on the left', '', (v) => pow(.5, v['N']).toDouble()),
          o('ΔS', 'нарастване на ентропията', 'entropy increase', 'J/K', (v) => v['N'] * K.kB * log(2)),
        ],
        (v) => [
          law('Ентропия и микросъстояния (Болцман)', 'Entropy and microstates (Boltzmann)', r'S = k_B \ln W'),
          st(
            'Вероятност всички молекули да са вляво',
            'Probability of all molecules on the left',
            r'p = \frac{1}{2^N}',
            'За реален газ N ≈ 10²³ – практически нула.',
            'For a real gas N ≈ 10²³ – practically zero.',
          ),
          st('Нарастване при разширяване в двоен обем', 'Increase on doubling the volume', r'ΔS = N k_B \ln(2)'),
        ],
        (s) {
          final t = cyc(s.t, 12), open = t > 2;
          s.rect(const Rect.fromLTRB(40, 50, 360, 210), C.line, w: 2.5);
          var left = 0;
          final n = s['N'].round();
          for (var i = 0; i < n; i++) {
            final w = open ? 312.0 : 152.0, a = rnd(i) * 6.28, sp = 60 + 50 * rnd(i, 4), tt = open ? t - 2 : t;
            double tri(double x, double l) {
              final m = ((x % (2 * l)) + 2 * l) % (2 * l);
              return m < l ? m : 2 * l - m;
            }

            final x1 = tri(rnd(i, 1) * 152 + cos(a) * sp * min(t, 2), 152);
            final up = ((rnd(i, 1) * 152 + cos(a) * sp * min(t, 2)) % 304 + 304) % 304 > 152 ? -1 : 1;
            final x = open ? tri(x1 + up * cos(a) * sp * tt, w) : x1, y = tri(rnd(i, 2) * 152 + sin(a) * sp * t, 152);
            if (x < 156) left++;
            s.circle(Offset(44 + x, 54 + y), 4, i.isEven ? C.teal : C.orange, fill: true);
          }
          if (!open) s.line(const Offset(200, 50), const Offset(200, 210), C.red, 4);
          s.text('$left', const Offset(120, 230), align: 0, size: 16, bold: true, c: C.teal);
          s.text('${n - left}', const Offset(280, 230), align: 0, size: 16, bold: true, c: C.teal);
          s.text(s.val('p'), const Offset(200, 260), align: 0, c: C.yellow);
          s.text(open ? tr('преградата е махната', 'partition removed') : tr('преграда', 'partition'), const Offset(200, 30), align: 0, c: C.dim);
        },
        title: const Tx('Статистически смисъл', 'Statistical meaning'),
      ),
    ],
  ),
  Entry(
    'th.third',
    Cat.thermo,
    Level.university,
    const Tx('Трети закон на термодинамиката', 'Third law of thermodynamics'),
    const Tx(
      'Ентропията на съвършен кристал клони към нула при T → 0 K. Абсолютната нула не може да се достигне с краен брой стъпки.',
      'The entropy of a perfect crystal tends to zero as T → 0 K. Absolute zero cannot be reached in a finite number of steps.',
    ),
    formula: r'S → 0, T → 0',
    tags: 'абсолютна нула нернст nernst absolute zero debye',
    src: ['up2:4', 'kittel:5'],
    cond: const Tx('Кристал при T ≪ θ_D: закон на Дебай C = aT³.', 'Crystal at T ≪ θ_D: Debye law C = aT³.'),
    limits: const Tx('Електронният принос в металите не е включен.', 'The electronic contribution in metals is not included.'),
    demos: [
      SceneDemo(
        [p('T', 'температура', 'temperature', 'K', 10, .1, 30), p('θ_D', 'температура на Дебай', 'Debye temperature', 'K', 343, 100, 2000)],
        [
          o('a', 'коефициент', 'coefficient', 'J/(mol·K⁴)', (v) => 12 * pow(pi, 4) / 5 * K.r / pow(v['θ_D'], 3)),
          o('C_m', 'моларен топлинен капацитет', 'molar heat capacity', 'J/(mol·K)', (v) => v['a'] * pow(v['T'], 3)),
          o('S', 'моларна ентропия', 'molar entropy', 'J/(mol·K)', (v) => v['C_m'] / 3),
        ],
        (v) => [
          st('Коефициент на Дебай', 'Debye coefficient', r'a = \frac{12 π^4}{5} \frac{R}{θ_D^3}'),
          st('Топлинен капацитет', 'Heat capacity', r'C_m = a T^3'),
          st('Ентропия', 'Entropy', r'S = \frac{C_m}{3}', 'S = ∫C dT/T. При T → 0 и двете величини изчезват.', 'S = ∫C dT/T. Both vanish as T → 0.'),
        ],
        (s) {
          final amp = 1 + 5 * sqrt(s['T'] / 30);
          for (var i = 0; i < 5; i++) {
            for (var j = 0; j < 5; j++) {
              final q = i * 5 + j;
              s.ball(
                Offset(50 + i * 30 + amp * sin(s.t * 9 + q * 1.7), 80 + j * 30 + amp * cos(s.t * 8 + q * 2.3)),
                8,
                Color.lerp(C.blue, C.orange, s['T'] / 30)!,
              );
            }
          }
          final pl = s.plot(const Rect.fromLTWH(230, 60, 150, 140), 0, 30, 0, s['a'] * 27000, x: 'T, K', y: 'C, S  J/(mol·K)');
          pl.fn((t) => s['a'] * pow(t, 3), C.orange);
          pl.fn((t) => s['a'] * pow(t, 3) / 3, C.teal);
          pl.dot(s['T'], s['C_m'], C.orange, label: 'C');
          pl.dot(s['T'], s['S'], C.teal, label: 'S');
          s.text(s.val('S'), const Offset(200, 250), align: 0, c: C.teal, bold: true, size: 14);
        },
      ),
    ],
  ),
  _process(
    'th.boyle',
    const Tx('Закон на Бойл–Мариот (изотермен процес)', 'Boyle’s law (isothermal process)'),
    const Tx(
      'При постоянна температура налягането на газа е обратно пропорционално на обема му.',
      'At constant temperature the pressure of a gas is inversely proportional to its volume.',
    ),
    r'p_1 V_1 = p_2 V_2',
    'бойл мариот изотерма isotherm',
    [_n(), _t('T', 'температура', 'temperature'), _v('V_1', 'начален обем', 'initial volume'), _v('V_2', 'краен обем', 'final volume', 5)],
    [
      o('p_1', 'начално налягане', 'initial pressure', 'Pa', (v) => v['n'] * K.r * v['T'] / v['V_1']),
      o('p_2', 'крайно налягане', 'final pressure', 'Pa', (v) => v['p_1'] * v['V_1'] / v['V_2']),
      o('A', 'работа на газа', 'work done by the gas', 'J', (v) => v['n'] * K.r * v['T'] * log(v['V_2'] / v['V_1'])),
    ],
    (v) => [
      st('Начално налягане', 'Initial pressure', r'p_1 = \frac{n R T}{V_1}'),
      st('Крайно налягане', 'Final pressure', r'p_2 = \frac{p_1 V_1}{V_2}'),
      st(
        'Работа на газа',
        'Work done by the gas',
        r'A = n R T \ln(\frac{V_2}{V_1})',
        'ΔU = 0, затова цялата топлина се превръща в работа.',
        'ΔU = 0, so all the heat turns into work.',
      ),
    ],
    (v, f) => lerp(v['V_1'], v['V_2'], f),
    (v, f) => v['p_1'] * v['V_1'] / lerp(v['V_1'], v['V_2'], f),
    level: Level.basic,
  ),
  _process(
    'th.charles',
    const Tx('Закон на Шарл (изобарен процес)', 'Charles’s law (isobaric process)'),
    const Tx(
      'При постоянно налягане обемът на газа е пропорционален на абсолютната температура.',
      'At constant pressure the volume of a gas is proportional to its absolute temperature.',
    ),
    r'\frac{V_1}{T_1} = \frac{V_2}{T_2}',
    'шарл изобара isobar gay-lussac',
    [
      _n(),
      p('p', 'налягане', 'pressure', 'kPa', 100, 20, 500, scale: 1e3),
      _t('T_1', 'начална температура', 'initial temperature'),
      _t('T_2', 'крайна температура', 'final temperature', 600),
    ],
    [
      o('V_1', 'начален обем', 'initial volume', 'm³', (v) => v['n'] * K.r * v['T_1'] / v['p']),
      o('V_2', 'краен обем', 'final volume', 'm³', (v) => v['V_1'] * v['T_2'] / v['T_1']),
      o('A', 'работа на газа', 'work done by the gas', 'J', (v) => v['p'] * (v['V_2'] - v['V_1'])),
    ],
    (v) => [
      st('Начален обем', 'Initial volume', r'V_1 = \frac{n R T_1}{p}'),
      st('Краен обем', 'Final volume', r'V_2 = V_1 \frac{T_2}{T_1}'),
      st(
        'Работа на газа',
        'Work done by the gas',
        r'A = p (V_2 - V_1)',
        'В българските учебници законите за изобарен и изохорен процес често се приписват с разменени имена.',
        'Textbooks differ in which of the two laws carries Charles’s or Gay-Lussac’s name.',
      ),
    ],
    (v, f) => lerp(v['V_1'], v['V_2'], f),
    (v, f) => v['p'],
    level: Level.basic,
  ),
  _process(
    'th.gaylussac',
    const Tx('Закон на Гей-Люсак (изохорен процес)', 'Gay-Lussac’s law (isochoric process)'),
    const Tx(
      'При постоянен обем налягането е пропорционално на абсолютната температура. Работа не се извършва.',
      'At constant volume the pressure is proportional to the absolute temperature. No work is done.',
    ),
    r'\frac{p_1}{T_1} = \frac{p_2}{T_2}',
    'гей люсак изохора isochor pressure law',
    [
      _n(),
      _v('V', 'обем', 'volume', 3),
      _t('T_1', 'начална температура', 'initial temperature'),
      _t('T_2', 'крайна температура', 'final temperature', 600),
      p('i', 'степени на свобода', 'degrees of freedom', '', 5, 3, 6, integer: true),
    ],
    [
      o('p_1', 'начално налягане', 'initial pressure', 'Pa', (v) => v['n'] * K.r * v['T_1'] / v['V']),
      o('p_2', 'крайно налягане', 'final pressure', 'Pa', (v) => v['p_1'] * v['T_2'] / v['T_1']),
      o('Q', 'подадена топлина', 'heat supplied', 'J', (v) => v['i'] / 2 * v['n'] * K.r * (v['T_2'] - v['T_1'])),
    ],
    (v) => [
      st('Начално налягане', 'Initial pressure', r'p_1 = \frac{n R T_1}{V}'),
      st('Крайно налягане', 'Final pressure', r'p_2 = p_1 \frac{T_2}{T_1}'),
      st(
        'Подадена топлина',
        'Heat supplied',
        r'Q = \frac{i}{2} n R (T_2 - T_1)',
        'A = 0: цялата топлина променя вътрешната енергия.',
        'A = 0: all the heat changes the internal energy.',
      ),
    ],
    (v, f) => v['V'],
    (v, f) => lerp(v['p_1'], v['p_2'], f),
    level: Level.basic,
  ),
  _process(
    'th.adiabatic',
    const Tx('Адиабатен процес', 'Adiabatic process'),
    const Tx(
      'Без топлообмен газът се нагрява при свиване и се охлажда при разширяване.',
      'Without heat exchange a gas heats up when compressed and cools when it expands.',
    ),
    r'p V^γ = \t{const}',
    'поасон дизел poisson diesel compression',
    [
      _n(),
      _t('T_1', 'начална температура', 'initial temperature'),
      _v('V_1', 'начален обем', 'initial volume', 5),
      _v('V_2', 'краен обем', 'final volume', 1),
      p('i', 'степени на свобода', 'degrees of freedom', '', 5, 3, 6, integer: true),
    ],
    [
      o('γ', 'показател на адиабатата', 'adiabatic index', '', (v) => (v['i'] + 2) / v['i']),
      o('p_1', 'начално налягане', 'initial pressure', 'Pa', (v) => v['n'] * K.r * v['T_1'] / v['V_1']),
      o('p_2', 'крайно налягане', 'final pressure', 'Pa', (v) => v['p_1'] * pow(v['V_1'] / v['V_2'], v['γ'])),
      o('T_2', 'крайна температура', 'final temperature', 'K', (v) => v['T_1'] * pow(v['V_1'] / v['V_2'], v['γ'] - 1)),
      o('A', 'работа на газа', 'work done by the gas', 'J', (v) => (v['p_1'] * v['V_1'] - v['p_2'] * v['V_2']) / (v['γ'] - 1)),
    ],
    (v) => [
      st('Показател на адиабатата', 'Adiabatic index', r'γ = \frac{i + 2}{i}'),
      st('Начално налягане', 'Initial pressure', r'p_1 = \frac{n R T_1}{V_1}'),
      st('Крайно налягане', 'Final pressure', r'p_2 = p_1 (\frac{V_1}{V_2})^γ'),
      st('Крайна температура', 'Final temperature', r'T_2 = T_1 (\frac{V_1}{V_2})^{γ - 1}'),
      st('Работа на газа', 'Work done by the gas', r'A = \frac{p_1 V_1 - p_2 V_2}{γ - 1}', 'Q = 0, затова A = −ΔU.', 'Q = 0, therefore A = −ΔU.'),
    ],
    (v, f) => lerp(v['V_1'], v['V_2'], f),
    (v, f) => v['p_1'] * pow(v['V_1'] / lerp(v['V_1'], v['V_2'], f), v['γ']),
    src: const ['up2:3'],
  ),
  Entry(
    'th.avogadro',
    Cat.thermo,
    Level.basic,
    const Tx('Закон на Авогадро', 'Avogadro’s law'),
    const Tx(
      'Еднакви обеми газове при еднакви налягане и температура съдържат еднакъв брой молекули.',
      'Equal volumes of gases at the same pressure and temperature contain the same number of molecules.',
    ),
    formula: r'N = n N_A',
    tags: 'мол моларен обем mole molar volume',
    src: ['up2:2', 'codata'],
    cond: _ideal,
    demos: [
      SceneDemo(
        [
          p('T', 'температура', 'temperature', 'K', 273.15, 200, 500),
          p('p', 'налягане', 'pressure', 'kPa', 101.325, 20, 300, scale: 1e3),
          p('V', 'обем на съда', 'vessel volume', 'L', 22.4, 5, 50, scale: 1e-3),
        ],
        [
          o('V_m', 'моларен обем', 'molar volume', 'm³/mol', (v) => K.r * v['T'] / v['p']),
          o('n', 'количество вещество', 'amount of substance', 'mol', (v) => v['V'] / v['V_m']),
          o('N', 'брой молекули', 'number of molecules', '', (v) => v['n'] * K.nA),
        ],
        (v) => [
          st('Моларен обем', 'Molar volume', r'V_m = \frac{R T}{p}', 'Един и същ е за всички идеални газове.', 'It is the same for all ideal gases.'),
          st('Количество вещество', 'Amount of substance', r'n = \frac{V}{V_m}'),
          st('Брой молекули', 'Number of molecules', r'N = n N_A'),
        ],
        (s) {
          for (final (i, nm, c, m) in [(0, 'H₂', C.blue, 2.016), (1, 'O₂', C.red, 31.998), (2, 'CO₂', C.orange, 44.01)]) {
            gasBox(
              s,
              Rect.fromLTWH(20 + i * 128, 60, 108, 130),
              1,
              s['T'] * 20 / m.clamp(5, 60),
              piston: false,
              c: c,
              count: clamp01(s['n'] / 2) + .15,
            );
            s.text(nm, Offset(74 + i * 128, 44), align: 0, bold: true, size: 14, c: c);
            s.text('m = ${fmt(s['n'] * m, 3)} g', Offset(74 + i * 128, 208), align: 0, c: C.dim);
          }
          s.text('${s.val('n')}   N = ${fmt(s['N'], 4)}', const Offset(200, 245), align: 0, bold: true, size: 13, c: C.yellow);
          s.caption(tr('еднакъв брой молекули, различна маса', 'same number of molecules, different mass'));
        },
      ),
    ],
  ),
  Entry(
    'th.ideal',
    Cat.thermo,
    Level.school,
    const Tx('Уравнение на състоянието на идеалния газ', 'Ideal gas law'),
    const Tx(
      'Свързва налягането, обема, температурата и количеството газ и обединява всички газови закони.',
      'Links pressure, volume, temperature and amount of gas and unites all the gas laws.',
    ),
    formula: r'p V = n R T',
    tags: 'клапейрон менделеев газ clapeyron equation of state',
    src: ['up2:2'],
    cond: _ideal,
    limits: _idealLim,
    demos: [
      SceneDemo(
        [_n(.1), _t('T', 'температура', 'temperature'), _v('V', 'обем', 'volume', 3), p('M', 'моларна маса', 'molar mass', 'g/mol', 28.97, 2, 132)],
        [
          o('p', 'налягане', 'pressure', 'Pa', (v) => v['n'] * K.r * v['T'] / v['V']),
          o('E_k', 'средна кинетична енергия на молекула', 'mean kinetic energy of a molecule', 'J', (v) => 1.5 * K.kB * v['T']),
          o('v_s', 'средноквадратична скорост', 'rms speed', 'm/s', (v) => sqrt(3 * K.r * v['T'] / (v['M'] * 1e-3))),
        ],
        (v) => [
          st('Налягане', 'Pressure', r'p = \frac{n R T}{V}'),
          st(
            'Средна кинетична енергия',
            'Mean kinetic energy',
            r'E_k = \frac{3}{2} k_B T',
            'Температурата е мярка за движението на молекулите.',
            'Temperature measures molecular motion.',
          ),
          st(
            'Средноквадратична скорост',
            'RMS speed',
            r'v_s = \sqrt{\frac{3 R T}{0.001 M}}',
            'M е в g/mol, затова се умножава по 0,001.',
            'M is in g/mol, hence the factor 0.001.',
          ),
        ],
        (s) {
          gasBox(s, const Rect.fromLTRB(30, 60, 170, 240), s['V'] / .0105, s['T'], count: s['n'] * 6 + .2);
          final p1 = clamp01(s['p'] / 1e6);
          s.circle(const Offset(290, 110), 58, C.bg2, fill: true);
          s.circle(const Offset(290, 110), 58, C.steel, w: 3);
          for (var i = 0; i <= 10; i++) {
            final a = pi * 1.25 - i * pi * .15;
            s.line(const Offset(290, 110) + Offset(cos(a), -sin(a)) * 48, const Offset(290, 110) + Offset(cos(a), -sin(a)) * 54, C.dim, 1.5);
          }
          final a = pi * 1.25 - p1 * pi * 1.5 + .02 * sin(s.t * 20);
          s.line(const Offset(290, 110), const Offset(290, 110) + Offset(cos(a), -sin(a)) * 44, C.red, 3);
          s.text(s.q_('p'), const Offset(290, 142), align: 0, bold: true);
          s.text('v_s = ${fq(s['v_s'], 'm/s', 3)}', const Offset(290, 200), align: 0, c: C.teal);
          s.text('T = ${fmt(s['T'], 4)} K', const Offset(290, 220), align: 0, c: C.red);
        },
      ),
    ],
  ),
  Entry(
    'th.conduction',
    Cat.thermo,
    Level.school,
    const Tx('Топлопроводност (закон на Фурие)', 'Thermal conduction (Fourier’s law)'),
    const Tx(
      'Топлинният поток през стена е пропорционален на площта и температурната разлика и обратно пропорционален на дебелината.',
      'Heat flow through a wall is proportional to area and temperature difference and inversely proportional to thickness.',
    ),
    formula: r'Φ = λ S \frac{ΔT}{d}',
    tags: 'изолация стена insulation fourier',
    src: ['up2:1'],
    cond: const Tx('Установен едномерен поток, постоянна топлопроводност.', 'Steady one-dimensional flow, constant conductivity.'),
    demos: [
      SceneDemo(
        [
          p('λ', 'топлопроводност', 'thermal conductivity', 'W/(m·K)', .8, .02, 400, log: true),
          p('S', 'площ', 'area', 'm²', 10, 1, 50),
          p('d', 'дебелина', 'thickness', 'cm', 25, 1, 50, scale: .01),
          p('T_1', 'вътрешна температура', 'inside temperature', '°C', 22, 0, 100),
          p('T_2', 'външна температура', 'outside temperature', '°C', -5, -30, 30),
        ],
        [
          o('ΔT', 'температурна разлика', 'temperature difference', 'K', (v) => v['T_1'] - v['T_2']),
          o('R_t', 'топлинно съпротивление', 'thermal resistance', 'K/W', (v) => v['d'] / (v['λ'] * v['S'])),
          o('Φ', 'топлинен поток', 'heat flow', 'W', (v) => v['ΔT'] / v['R_t']),
        ],
        (v) => [
          st('Температурна разлика', 'Temperature difference', r'ΔT = T_1 - T_2'),
          st(
            'Топлинно съпротивление',
            'Thermal resistance',
            r'R_t = \frac{d}{λ S}',
            'Аналогия със закона на Ом: ΔT ↔ U, Φ ↔ I.',
            'Analogy with Ohm’s law: ΔT ↔ U, Φ ↔ I.',
          ),
          st('Топлинен поток', 'Heat flow', r'Φ = \frac{ΔT}{R_t}'),
        ],
        (s) {
          final w = 40 + s['d'] * 320, x0 = 200 - w / 2, x1 = 200 + w / 2;
          Color hc(double t) => Color.lerp(C.blue, C.red, clamp01((t + 30) / 90))!;
          for (var i = 0; i < 24; i++) {
            s.rect(
              Rect.fromLTWH(x0 + w * i / 24, 50, w / 24 + .6, 150),
              hc(lerp(s['T_1'], s['T_2'], (i + .5) / 24)).withValues(alpha: .75),
              fill: true,
            );
          }
          s.rect(Rect.fromLTRB(0, 50, x0, 200), hc(s['T_1']).withValues(alpha: .25), fill: true);
          s.rect(Rect.fromLTRB(x1, 50, 400, 200), hc(s['T_2']).withValues(alpha: .25), fill: true);
          final v = clampLog(s['Φ'].abs(), 1, 1e5);
          if (s['Φ'] != 0) {
            for (var i = 0; i < 5; i++) {
              final u = (s.t * (.1 + v * .5) + i * .2) % 1, x = s['Φ'] > 0 ? 40 + u * 320 : 360 - u * 320;
              s.vec(Offset(x, 70 + i * 28), s['Φ'].sign * (10 + 24 * v), 0, C.yellow.withValues(alpha: .9 * sin(pi * u)));
            }
          }
          s.text('${fmt(s['T_1'], 3)} °C', Offset(x0 / 2, 36), align: 0, c: C.red, bold: true);
          s.text('${fmt(s['T_2'], 3)} °C', Offset((x1 + 400) / 2, 36), align: 0, c: C.blue, bold: true);
          final pl = s.plot(Rect.fromLTRB(x0, 215, x1, 262), 0, 1, min(s['T_1'], s['T_2']) - 1, max(s['T_1'], s['T_2']) + 1, x: 'x', y: 'T');
          pl.fn((x) => lerp(s['T_1'], s['T_2'], x), C.yellow);
          s.text(s.val('Φ'), const Offset(14, 280), c: C.yellow, bold: true, size: 13);
        },
      ),
    ],
  ),
  Entry(
    'th.convection',
    Cat.thermo,
    Level.school,
    const Tx('Конвекция', 'Convection'),
    const Tx(
      'Топлината се пренася от движещ се флуид. Законът на Нютон за охлаждане дава потока от повърхност към флуида.',
      'Heat is carried by a moving fluid. Newton’s law of cooling gives the flow from a surface to the fluid.',
    ),
    formula: r'Φ = α S (T_s - T_f)',
    tags: 'охлаждане нютон newton cooling',
    src: ['up2:1'],
    cond: const Tx(
      'Постоянен коефициент на топлоотдаване; температурата в тялото е еднородна.',
      'Constant heat-transfer coefficient; uniform body temperature.',
    ),
    limits: const Tx(
      'Коефициентът h зависи от скоростта и геометрията и обикновено се определя експериментално.',
      'The coefficient h depends on speed and geometry and is usually found experimentally.',
    ),
    demos: [
      SceneDemo(
        [
          p('h', 'коефициент на топлоотдаване', 'heat-transfer coefficient', 'W/(m²·K)', 10, 2, 500, log: true),
          p('S', 'площ', 'area', 'm²', .03, .005, .2),
          p('T_0', 'начална температура', 'initial temperature', '°C', 90, 30, 100),
          p('T_f', 'температура на флуида', 'fluid temperature', '°C', 20, 0, 28),
          p('m', 'маса на водата', 'water mass', 'kg', .25, .05, 2),
          p('t', 'време', 'time', 's', 600, 10, 3600),
        ],
        [
          o('Φ', 'начален топлинен поток', 'initial heat flow', 'W', (v) => v['h'] * v['S'] * (v['T_0'] - v['T_f'])),
          o('τ', 'времеконстанта', 'time constant', 's', (v) => 4186 * v['m'] / (v['h'] * v['S'])),
          o('T', 'температура след време t', 'temperature after time t', '°C', (v) => v['T_f'] + (v['T_0'] - v['T_f']) * exp(-v['t'] / v['τ'])),
        ],
        (v) => [
          st('Начален поток', 'Initial heat flow', r'Φ = h S (T_0 - T_f)'),
          CalcStep(const Tx('Времеконстанта', 'Time constant'), formula: r'τ = \frac{c_w m}{h S}', vars: const {'c_w': 4186}, unit: 's'),
          st(
            'Температура след време t',
            'Temperature after time t',
            r'T = T_f + (T_0 - T_f) \e{-\frac{t}{τ}}',
            'Охлаждането е бързо в началото и се забавя.',
            'Cooling is fast at first and then slows.',
          ),
        ],
        (s) {
          final f = cyc(s.t, 8) / 8,
              tt = f * s['t'] * 2,
              T = s['T_f'] + (s['T_0'] - s['T_f']) * exp(-tt / s['τ']),
              hot = clamp01((T - s['T_f']) / 80);
          s.block(const Rect.fromLTRB(60, 150, 140, 230), Color.lerp(C.blue, C.red, hot)!, '${fmt(T, 3)} °C');
          for (var i = 0; i < 6; i++) {
            final u = (s.t * (.2 + .5 * hot) + i / 6) % 1, x = 66 + i * 14.0;
            s.poly(
              [for (var k = 0; k < 14; k++) Offset(x + 7 * sin(k * .6 + s.t * 3 + i), 146 - u * 60 - k * 3)],
              C.orange.withValues(alpha: hot * (1 - u)),
              w: 1.6,
            );
          }
          for (var i = 0; i < 8; i++) {
            final u = (s.t * .25 + i / 8) % 1, a = u * 2 * pi;
            s.circle(Offset(100 + 72 * cos(a), 150 - 90 * sin(a)), 2.6, C.blue, fill: true);
          }
          final pl = s.plot(const Rect.fromLTWH(215, 60, 165, 150), 0, 2 * s['t'], 0, 100, x: 't, s', y: 'T, °C');
          pl.fn((t) => s['T_f'] + (s['T_0'] - s['T_f']) * exp(-t / s['τ']), C.red);
          pl.hline(s['T_f'], C.blue, 'T_f');
          pl.dot(tt, T, C.yellow);
          s.text(s.val('Φ'), const Offset(14, 20), c: C.yellow, bold: true, size: 13);
        },
      ),
    ],
  ),
  Entry(
    'th.radiation',
    Cat.thermo,
    Level.school,
    const Tx('Топлинно излъчване (Стефан–Болцман, Вин)', 'Thermal radiation (Stefan–Boltzmann, Wien)'),
    const Tx(
      'Всяко тяло излъчва; мощността расте с четвъртата степен на температурата, а максимумът се измества към късите вълни.',
      'Every body radiates; the power grows as the fourth power of temperature and the peak shifts to shorter wavelengths.',
    ),
    formula: r'P = ε σ S T^4',
    tags: 'черно тяло blackbody wien stefan',
    src: ['up3:6', 'codata'],
    cond: const Tx('Сиво тяло с постоянна излъчвателна способност.', 'Grey body with constant emissivity.'),
    demos: [
      SceneDemo(
        [
          p('T', 'температура', 'temperature', 'K', 3000, 300, 10000, log: true),
          p('S', 'площ', 'area', 'cm²', 1, .1, 100, scale: 1e-4, log: true),
          p('ε', 'излъчвателна способност', 'emissivity', '', .9, .05, 1),
        ],
        [
          o('P', 'излъчена мощност', 'radiated power', 'W', (v) => v['ε'] * K.sigma * v['S'] * pow(v['T'], 4)),
          o('λ_m', 'дължина на вълната на максимума', 'peak wavelength', 'm', (v) => K.wien / v['T']),
        ],
        (v) => [
          st('Закон на Стефан–Болцман', 'Stefan–Boltzmann law', r'P = ε σ S T^4'),
          CalcStep(
            const Tx('Закон на Вин', 'Wien’s law'),
            formula: r'λ_m = \frac{b}{T}',
            vars: const {'b': K.wien},
            unit: 'm',
            note: const Tx('b = 2,898·10⁻³ m·K', 'b = 2.898·10⁻³ m·K'),
          ),
        ],
        (s) {
          final c = blackbody(s['T']);
          s.glow(const Offset(80, 130), 85, c, clamp01(s['T'] / 2500));
          s.ball(const Offset(80, 130), 34, c);
          for (var i = 0; i < 8; i++) {
            final a = i * pi / 4, u = Offset(cos(a), sin(a));
            s.poly(
              [for (var k = 0; k <= 24; k++) const Offset(80, 130) + u * (40 + k * 1.6) + Offset(-u.dy, u.dx) * 3 * sin(k * .9 - s.t * 9)],
              c.withValues(alpha: .8),
              w: 1.3,
            );
          }
          final xm = max(2.0, s['λ_m'] * 1e6 * 3.5),
              pl = s.plot(const Rect.fromLTWH(190, 45, 190, 170), 0, xm, 0, 1.1, x: 'λ, µm', y: tr('B (отн.)', 'B (rel.)'));
          double b(double l) => l <= 0 ? 0 : 1 / (pow(l, 5) * (exp(min(700, K.h * K.c / (l * K.kB * s['T']))) - 1));
          final m = b(s['λ_m']);
          for (var i = 0; i < 40; i++) {
            final l = 380 + i * 10.0;
            if (l / 1000 < xm) {
              s.line(pl.at(l / 1000, 0), pl.at(l / 1000, min(1.0, b(l * 1e-9) / m)), wavelengthColor(l).withValues(alpha: .6), 200 / xm * .01 + .6);
            }
          }
          pl.fn((x) => b(x * 1e-6) / m, C.yellow, n: 220);
          pl.vline(s['λ_m'] * 1e6, C.dim, 'λ_m');
          s.text(s.val('P'), const Offset(14, 262), c: C.yellow, bold: true, size: 13);
          s.text(s.val('λ_m'), const Offset(386, 262), align: 1, c: C.teal, bold: true, size: 13);
        },
      ),
    ],
  ),
  Entry(
    'th.heat',
    Cat.thermo,
    Level.basic,
    const Tx('Топлинен капацитет и фазови преходи', 'Heat capacity and phase transitions'),
    const Tx(
      'При нагряване температурата расте, но по време на топене и кипене тя остава постоянна – енергията отива за промяна на строежа.',
      'Heating raises the temperature, but during melting and boiling it stays constant – the energy goes into changing the structure.',
    ),
    formula: r'Q = c m ΔT',
    tags: 'топене кипене изпарение лед вода пара latent heat melting boiling',
    src: ['up2:1'],
    cond: const Tx(
      'Вода при нормално атмосферно налягане; табличните стойности са усреднени.',
      'Water at normal atmospheric pressure; averaged tabulated values.',
    ),
    demos: [
      SceneDemo(
        [
          p('m', 'маса на леда', 'ice mass', 'kg', .5, .1, 2),
          p('T_0', 'начална температура', 'initial temperature', '°C', -20, -40, 0),
          p('P', 'мощност на нагревателя', 'heater power', 'kW', 2, .2, 5, scale: 1e3),
        ],
        [
          o('Q_1', 'затопляне на леда', 'warming the ice', 'J', (v) => 2100 * v['m'] * (0 - v['T_0'])),
          o('Q_2', 'топене', 'melting', 'J', (v) => 334e3 * v['m']),
          o('Q_3', 'затопляне на водата', 'warming the water', 'J', (v) => 4186 * v['m'] * 100),
          o('Q_4', 'изпаряване', 'vaporisation', 'J', (v) => 2256e3 * v['m']),
          o('Q', 'обща топлина', 'total heat', 'J', (v) => v['Q_1'] + v['Q_2'] + v['Q_3'] + v['Q_4']),
          o('t', 'време', 'time', 's', (v) => v['Q'] / v['P']),
        ],
        (v) {
          CalcStep c(String a, String b, String f, Map<String, double> q) => CalcStep(Tx(a, b), formula: f, vars: q, unit: 'J');
          return [
            c('Затопляне на леда до 0 °C', 'Warming the ice to 0 °C', r'Q_1 = c_l m (0 - T_0)', const {'c_l': 2100}),
            c('Топене при 0 °C', 'Melting at 0 °C', r'Q_2 = L_t m', const {'L_t': 334e3}),
            c('Затопляне на водата до 100 °C', 'Warming the water to 100 °C', r'Q_3 = c_w m·100', const {'c_w': 4186}),
            c('Изпаряване при 100 °C', 'Vaporisation at 100 °C', r'Q_4 = L_i m', const {'L_i': 2256e3}),
            st('Обща топлина', 'Total heat', r'Q = Q_1 + Q_2 + Q_3 + Q_4'),
            st(
              'Необходимо време',
              'Time needed',
              r't = \frac{Q}{P}',
              'Изпаряването изисква най-много енергия.',
              'Vaporisation takes the most energy.',
            ),
          ];
        },
        (s) {
          final q = cyc(s.t, 16) / 15 * s['Q'], a = s['Q_1'], b = a + s['Q_2'], c = b + s['Q_3'];
          double T(double q) => q < a ? s['T_0'] * (1 - q / max(a, 1e-9)) : (q < b ? 0 : (q < c ? (q - b) / s['Q_3'] * 100 : 100));
          final qq = min(q, s['Q']), ice = 1 - clamp01((qq - a) / s['Q_2']), steam = clamp01((qq - c) / s['Q_4']), lvl = 90 * (1 - steam);
          s.poly([const Offset(40, 90), const Offset(40, 220), const Offset(150, 220), const Offset(150, 90)], C.line, w: 2.5);
          s.rect(Rect.fromLTRB(42, 218 - lvl, 148, 218), C.blue.withValues(alpha: .5 * (1 - ice) + .1), fill: true);
          for (var i = 0; i < 6; i++) {
            final z = 30 * sqrt(ice);
            if (ice > .02) {
              s.block(Rect.fromCenter(center: Offset(62 + (i % 3) * 33, 200 - (i ~/ 3) * 36 + (1 - ice) * -8), width: z, height: z), C.blue);
            }
          }
          if (qq > c) {
            for (var i = 0; i < 16; i++) {
              final u = (s.t * .6 + rnd(i)) % 1;
              s.circle(Offset(50 + rnd(i, 1) * 90, 200 - u * 150), 2 + 5 * u, C.text.withValues(alpha: .6 * (1 - u)), w: 1);
            }
          }
          for (var i = 0; i < 5; i++) {
            s.poly(
              [Offset(54 + i * 20.0, 250), Offset(59 + i * 20.0, 232 + 4 * sin(s.t * 10 + i)), Offset(64 + i * 20.0, 250)],
              C.orange,
              fill: true,
              close: true,
            );
          }
          final pl = s.plot(const Rect.fromLTWH(200, 55, 180, 160), 0, s['Q'] / 1e3, -40, 120, x: 'Q, kJ', y: 'T, °C');
          pl.pts([(0, s['T_0']), (a / 1e3, 0), (b / 1e3, 0), (c / 1e3, 100), (s['Q'] / 1e3, 100)], C.orange, w: 2.4);
          pl.dot(qq / 1e3, T(qq), C.yellow, label: '${fmt(z0(T(qq)), 3)} °C');
          s.text(
            qq < a ? tr('лед', 'ice') : (qq < b ? tr('топене', 'melting') : (qq < c ? tr('вода', 'water') : tr('кипене', 'boiling'))),
            const Offset(95, 70),
            align: 0,
            bold: true,
            c: C.yellow,
            size: 13,
          );
          s.text(s.val('Q'), const Offset(200, 250), c: C.orange, bold: true);
          s.text(s.val('t'), const Offset(200, 268), c: C.dim);
        },
      ),
    ],
  ),
  Entry(
    'th.carnot',
    Cat.thermo,
    Level.university,
    const Tx('Топлинни машини и цикъл на Карно', 'Heat engines and the Carnot cycle'),
    const Tx(
      'Топлинната машина превръща част от топлината в работа. Най-големият възможен КПД зависи само от двете температури.',
      'A heat engine turns part of the heat into work. The highest possible efficiency depends only on the two temperatures.',
    ),
    formula: r'η = 1 - \frac{T_c}{T_h}',
    tags: 'кпд двигател carnot efficiency engine',
    src: ['up2:4'],
    cond: const Tx(
      'Обратим цикъл с идеален едноатомен газ: две изотерми и две адиабати.',
      'Reversible cycle with a monatomic ideal gas: two isotherms and two adiabats.',
    ),
    limits: const Tx('Реалните машини имат по-нисък КПД поради необратимост.', 'Real engines are less efficient because of irreversibility.'),
    demos: [
      SceneDemo(
        [
          p('T_h', 'температура на нагревателя', 'hot temperature', 'K', 600, 400, 1200),
          p('T_c', 'температура на охладителя', 'cold temperature', 'K', 300, 200, 390),
          p('n', 'количество газ', 'amount of gas', 'mol', 1, .1, 3),
          p('k', 'изотермно разширение V₂/V₁', 'isothermal expansion V₂/V₁', '', 2, 1.2, 4),
        ],
        [
          o('η', 'КПД на Карно', 'Carnot efficiency', '', (v) => 1 - v['T_c'] / v['T_h']),
          o('Q_h', 'приета топлина', 'heat absorbed', 'J', (v) => v['n'] * K.r * v['T_h'] * log(v['k'])),
          o('A', 'полезна работа', 'useful work', 'J', (v) => v['η'] * v['Q_h']),
          o('Q_c', 'отдадена топлина', 'heat rejected', 'J', (v) => v['Q_h'] - v['A']),
        ],
        (v) => [
          st('Максимален КПД', 'Maximum efficiency', r'η = 1 - \frac{T_c}{T_h}'),
          st('Приета топлина (изотерма T_h)', 'Heat absorbed (isotherm T_h)', r'Q_h = n R T_h \ln k'),
          st(
            'Полезна работа',
            'Useful work',
            r'A = η Q_h',
            'Равна е на площта на цикъла в p–V диаграмата.',
            'It equals the area of the cycle in the p–V diagram.',
          ),
          st('Отдадена топлина', 'Heat rejected', r'Q_c = Q_h - A'),
        ],
        (s) {
          // V в относителни единици: V1 = 1, едноатомен газ (γ = 5/3).
          final th = s['T_h'], tc = s['T_c'], k = s['k'], r = pow(th / tc, 1.5).toDouble(), v2 = k, v3 = k * r, v4 = r;
          (double, double, double) at(double f) {
            final q = (f * 4) % 4, i = q.floor(), u = q - i;
            switch (i) {
              case 0:
                final v = pow(v2, u).toDouble();
                return (v, th / v, th);
              case 1:
                final v = v2 * pow(v3 / v2, u);
                final t = th * pow(v2 / v, 2 / 3);
                return (v, t / v, t);
              case 2:
                final v = v3 * pow(v4 / v3, u);
                return (v, tc / v, tc);
              default:
                final v = v4 * pow(1 / v4, u);
                final t = tc * pow(v4 / v, 2 / 3);
                return (v, t / v, t);
            }
          }

          final f = s.t / 12 % 1, ph = (f * 4).floor();
          final (v, pr, t) = at(f);
          final pl = s.plot(const Rect.fromLTWH(190, 45, 190, 160), 0, v3 * 1.08, 0, th * 1.08, x: 'V', y: 'p');
          pl.pts(
            [
              for (var i = 0; i <= 120; i++)
                () {
                  final a = at(i / 120.0001);
                  return (a.$1, a.$2);
                }(),
            ],
            C.orange.withValues(alpha: .3),
            fill: true,
            close: true,
          );
          for (var q = 0; q < 4; q++) {
            pl.pts(
              [
                for (var i = 0; i <= 30; i++)
                  () {
                    final a = at((q + i / 30.001) / 4);
                    return (a.$1, a.$2);
                  }(),
              ],
              [C.red, C.teal, C.blue, C.violet][q],
              w: 2.4,
            );
          }
          pl.dot(v, pr, C.yellow);
          gasBox(s, const Rect.fromLTRB(45, 70, 145, 200), sqrt(v / v3), t);
          s.block(
            const Rect.fromLTRB(35, 206, 155, 228),
            ph == 0 ? C.red : (ph == 2 ? C.blue : C.grid),
            ph == 0 ? 'T_h' : (ph == 2 ? 'T_c' : tr('изолация', 'insulation')),
          );
          if (ph == 0) s.vec(const Offset(95, 250), 0, -18, C.red, label: null);
          if (ph == 2) s.vec(const Offset(95, 232), 0, 18, C.blue, label: null);
          s.text(
            [
              tr('1–2: изотермно разширение', '1–2: isothermal expansion'),
              tr('2–3: адиабатно разширение', '2–3: adiabatic expansion'),
              tr('3–4: изотермно свиване', '3–4: isothermal compression'),
              tr('4–1: адиабатно свиване', '4–1: adiabatic compression'),
            ][ph],
            const Offset(200, 20),
            align: 0,
            bold: true,
            c: [C.red, C.teal, C.blue, C.violet][ph],
          );
          s.text('η = ${fmt(s['η'] * 100, 3)} %   ${s.val('A')}', const Offset(285, 235), align: 0, bold: true, c: C.yellow);
          s.text('${s.val('Q_h')}   ${s.val('Q_c')}', const Offset(285, 255), align: 0, c: C.dim);
        },
      ),
    ],
  ),
  Entry(
    'th.refrigerator',
    Cat.thermo,
    Level.university,
    const Tx('Хладилна машина и термопомпа', 'Refrigerator and heat pump'),
    const Tx(
      'С вложена работа топлина се пренася от студено към топло място. Отношението на полезната топлина към работата е над 1.',
      'With work supplied, heat is moved from a cold place to a warm one. The ratio of useful heat to work exceeds 1.',
    ),
    formula: r'COP = \frac{T_c}{T_h - T_c}',
    tags: 'хладилник климатик cop heat pump',
    src: ['up2:4'],
    cond: const Tx('Обратим цикъл на Карно; ν отчита реалните загуби.', 'Reversible Carnot cycle; ν accounts for real losses.'),
    demos: [
      SceneDemo(
        [
          p('T_c', 'студена страна', 'cold side', 'K', 275, 230, 290),
          p('T_h', 'топла страна', 'warm side', 'K', 305, 295, 340),
          p('P', 'електрическа мощност', 'electrical power', 'W', 150, 50, 3000),
          p('ν', 'дял от идеалния COP', 'fraction of the ideal COP', '', .45, .2, 1),
        ],
        [
          o('ε_c', 'идеален хладилен коефициент', 'ideal cooling COP', '', (v) => v['T_c'] / (v['T_h'] - v['T_c'])),
          o('ε_r', 'реален хладилен коефициент', 'real cooling COP', '', (v) => v['ν'] * v['ε_c']),
          o('Q_c', 'отнета топлина за секунда', 'heat removed per second', 'W', (v) => v['ε_r'] * v['P']),
          o('Q_h', 'отдадена топлина за секунда', 'heat released per second', 'W', (v) => v['Q_c'] + v['P']),
        ],
        (v) => [
          st('Идеален коефициент', 'Ideal coefficient', r'ε_c = \frac{T_c}{T_h - T_c}'),
          st('Реален коефициент', 'Real coefficient', r'ε_r = ν ε_c'),
          st('Охлаждаща мощност', 'Cooling power', r'Q_c = ε_r P'),
          st(
            'Отдадена топлина',
            'Heat released',
            r'Q_h = Q_c + P',
            'Топлата страна получава и отнетата топлина, и работата.',
            'The warm side receives both the removed heat and the work.',
          ),
        ],
        (s) {
          s.block(const Rect.fromLTRB(20, 60, 120, 230), C.blue, '${fmt(s['T_c'], 3)} K');
          s.block(const Rect.fromLTRB(280, 60, 380, 230), C.red, '${fmt(s['T_h'], 3)} K');
          final path = [const Offset(100, 80), const Offset(300, 80), const Offset(300, 210), const Offset(100, 210)];
          s.poly(path, C.steel, close: true, w: 6);
          Offset at(double u) {
            final q = (u % 1) * 660;
            if (q < 200) return Offset(100 + q, 80);
            if (q < 330) return Offset(300, 80 + q - 200);
            if (q < 530) return Offset(300 - (q - 330), 210);
            return Offset(100, 210 - (q - 530));
          }

          for (var i = 0; i < 22; i++) {
            final u = s.t * .06 + i / 22, x = at(u);
            s.circle(
              x,
              3.2,
              x.dx > 299 || (x.dy < 90 && x.dx > 200) ? C.red : (x.dx < 101 || (x.dy > 200 && x.dx < 200) ? C.blue : C.violet),
              fill: true,
            );
          }
          s.circle(const Offset(200, 80), 20, C.bg2, fill: true);
          s.circle(const Offset(200, 80), 20, C.yellow, w: 2.5);
          final a = s.t * 6;
          s.line(const Offset(200, 80), const Offset(200, 80) + Offset(cos(a), sin(a)) * 15, C.yellow, 3);
          s.poly([const Offset(188, 200), const Offset(212, 220), const Offset(212, 200), const Offset(188, 220)], C.teal, close: true, w: 2.5);
          s.text(tr('компресор', 'compressor'), const Offset(200, 112), align: 0, c: C.dim, size: 10);
          s.text(tr('дросел', 'expansion valve'), const Offset(200, 234), align: 0, c: C.dim, size: 10);
          s.vec(const Offset(200, 20), 0, 34, C.yellow, label: null);
          s.text(s.val('P'), const Offset(212, 28), c: C.yellow, bold: true);
          s.text(s.val('Q_c'), const Offset(20, 255), c: C.blue, bold: true);
          s.text(s.val('Q_h'), const Offset(380, 255), align: 1, c: C.red, bold: true);
          s.text('COP = ${fmt(s['ε_r'], 3)}', const Offset(200, 275), align: 0, c: C.teal, bold: true, size: 13);
        },
      ),
    ],
  ),
  Entry(
    'th.diffusion',
    Cat.thermo,
    Level.university,
    const Tx('Дифузия', 'Diffusion'),
    const Tx(
      'Частиците се разпространяват от места с висока към места с ниска концентрация заради хаотичното си движение.',
      'Particles spread from high to low concentration because of their random motion.',
    ),
    formula: r'J = -D \frac{dc}{dx}',
    tags: 'фик fick концентрация',
    src: ['kittel', 'callister'],
    cond: const Tx('Едномерна дифузия от точков източник, постоянен D.', 'One-dimensional diffusion from a point source, constant D.'),
    demos: [
      SceneDemo(
        [
          p('D', 'коефициент на дифузия', 'diffusion coefficient', '10⁻⁹ m²/s', 1, .1, 10, scale: 1e-9),
          p('t', 'време', 'time', 's', 1000, 10, 10000, log: true),
        ],
        [
          o('σ_x', 'средноквадратично отместване', 'rms displacement', 'm', (v) => sqrt(2 * v['D'] * v['t'])),
          o('t_1', 'време за 1 cm', 'time to spread 1 cm', 's', (v) => 1e-4 / (2 * v['D'])),
        ],
        (v) => [
          law('Първи закон на Фик', 'Fick’s first law', r'J = -D \frac{dc}{dx}'),
          law('Решение за точков източник', 'Point-source solution', r'c(x,t) = \frac{N}{\sqrt{4πDt}} \e{-\frac{x^2}{4Dt}}'),
          st(
            'Средноквадратично отместване',
            'RMS displacement',
            r'σ_x = \sqrt{2 D t}',
            'Расте като корен от времето – затова дифузията е бавна на големи разстояния.',
            'It grows as the square root of time – so diffusion is slow over long distances.',
          ),
          CalcStep(const Tx('Време за 1 cm', 'Time for 1 cm'), formula: r't_1 = \frac{x^2}{2 D}', vars: const {'x': .01}, unit: 's'),
        ],
        (s) {
          final f = max(.01, cyc(s.t, 9) / 8), sg = s['σ_x'] * sqrt(min(f, 1)), k = 60 / s['σ_x'];
          for (var i = 0; i < 160 * s.q.particles.clamp(.4, 1); i++) {
            // Разпределение на Гаус чрез Бокс–Мюлер с фиксирани случайни числа.
            final g = sqrt(-2 * log(rnd(i, 1) + 1e-9)), a = 2 * pi * rnd(i, 2), j = 2.0 * sin(s.t * 7 + i);
            s.circle(Offset(200 + g * cos(a) * sg * k + j, 90 + g * sin(a) * min(sg * k, 24) + 2 * cos(s.t * 6 + i)), 2, C.teal, fill: true);
          }
          final pl = s.plot(const Rect.fromLTWH(40, 165, 320, 90), -200 / k * 1e3 * .8, 200 / k * 1e3 * .8, 0, 4, x: 'x, mm', y: 'c');
          pl.fn((x) => s['σ_x'] / sg * exp(-sq(x * 1e-3) / (2 * sg * sg)), C.teal, n: 200);
          s.text('t = ${fq(s['t'] * min(f, 1), 's', 3)}   σ_x = ${fq(sg, 'm', 3)}', const Offset(200, 24), align: 0, bold: true, c: C.yellow);
        },
      ),
    ],
  ),
  Entry(
    'th.brownian',
    Cat.thermo,
    Level.university,
    const Tx('Брауново движение', 'Brownian motion'),
    const Tx(
      'Малка частица се движи хаотично от ударите на молекулите. Средният квадрат на отместването расте пропорционално на времето.',
      'A small particle moves randomly because of molecular impacts. Its mean squared displacement grows in proportion to time.',
    ),
    formula: r'D = \frac{k_B T}{6 π η r}',
    tags: 'айнщайн случайно блуждаене einstein random walk',
    src: ['feyn:I-41', 'white'],
    cond: const Tx('Сферична частица във вискозен флуид (закон на Стокс).', 'Spherical particle in a viscous fluid (Stokes’ law).'),
    demos: [
      SceneDemo(
        [
          p('T', 'температура', 'temperature', 'K', 293, 273, 373),
          p('r', 'радиус на частицата', 'particle radius', 'µm', .5, .05, 5, scale: 1e-6, log: true),
          p('η', 'вискозитет', 'viscosity', 'mPa·s', 1, .2, 10, scale: 1e-3),
          p('t', 'време', 'time', 's', 10, 1, 60),
        ],
        [
          o('D', 'коефициент на дифузия', 'diffusion coefficient', 'm²/s', (v) => K.kB * v['T'] / (6 * pi * v['η'] * v['r'])),
          o('s', 'средноквадратично отместване (2D)', 'rms displacement (2D)', 'm', (v) => sqrt(4 * v['D'] * v['t'])),
        ],
        (v) => [
          st('Формула на Стокс–Айнщайн', 'Stokes–Einstein relation', r'D = \frac{k_B T}{6 π η r}'),
          st(
            'Отместване в равнината',
            'Displacement in the plane',
            r's = \sqrt{4 D t}',
            'По това отместване Перен потвърждава съществуването на молекулите.',
            'Perrin used this displacement to confirm the existence of molecules.',
          ),
        ],
        (s) {
          final n = min(900, s.t * 60).floor();
          final path = memo('brown', const [], () {
            final r = Rng(5);
            final l = [Offset.zero];
            for (var i = 0; i < 900; i++) {
              l.add(l.last + Offset(r.gauss(), r.gauss()));
            }
            return l;
          });
          const px = 5.2;
          // 1 стъпка = t/900 s; мащабът се избира по очакваното отместване.
          Offset q(int i) => const Offset(190, 150) + path[i] * px * .62;
          s.poly([for (var i = max(0, n - 700).round(); i <= n; i++) q(i)], C.orange.withValues(alpha: .7), w: 1);
          for (var i = 0; i < 60 * s.q.particles.clamp(.4, 1); i++) {
            s.circle(
              Offset((rnd(i) * 400 + 50 * sin(s.t * 3 + i * 1.3)) % 400, (rnd(i, 1) * 300 + 50 * cos(s.t * 2.7 + i * 2.1)) % 300),
              1.6,
              C.blue.withValues(alpha: .7),
              fill: true,
            );
          }
          s.ball(q(n), 11, C.orange);
          s.circle(const Offset(190, 150), 42.4 * px * .62, C.dim, w: 1);
          const bar = 42.4 * px * .62;
          s.dim(const Offset(190, 150), const Offset(190 + bar, 150), fq(s['s'], 'm', 3));
          s.text(s.val('D'), const Offset(12, 20), c: C.teal, bold: true, size: 13);
          s.text('t = ${fq(s['t'] * n / 900, 's', 3)}', const Offset(388, 20), align: 1, c: C.dim);
        },
      ),
    ],
  ),
];
