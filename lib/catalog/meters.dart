import 'dart:math' show ln2;

import 'kit.dart';

/// Стрелков прибор: скала от 0 до [full], стрелка на [v].
void needle(Pen s, Offset o, double r, double v, double full, String unit, {String? label}) {
  final q = clamp01(v / full);
  Offset at(double k, double m) => o + Offset(-cos(pi * (.15 + .7 * k)), -sin(pi * (.15 + .7 * k))) * m;
  s.rect(Rect.fromLTRB(o.dx - r * 1.15, o.dy - r * 1.2, o.dx + r * 1.15, o.dy + r * .3), const Color(0xFFEFF3F6), fill: true, round: 8);
  s.rect(Rect.fromLTRB(o.dx - r * 1.15, o.dy - r * 1.2, o.dx + r * 1.15, o.dy + r * .3), C.steel, w: 2, round: 8);
  for (var i = 0; i <= 20; i++) {
    s.line(at(i / 20, r * .94), at(i / 20, r * (i % 5 == 0 ? .8 : .87)), const Color(0xFF22303C), i % 5 == 0 ? 1.6 : .9);
    if (i % 5 == 0) s.mid(fmt(full * i / 20, 3), at(i / 20, r * .67), size: r * .115, c: const Color(0xFF22303C));
  }
  s.line(o, at(q, r * .9), const Color(0xFFD8323C), 2.2);
  s.circle(o, r * .06, const Color(0xFF22303C), fill: true);
  s.mid(label ?? unit, o + Offset(r * .55, -r * .02), size: r * .2, c: const Color(0xFF22303C), bold: true);
}

/// Екран на осцилоскоп/анализатор с мрежа [nx]×[ny].
Rect screen(Pen s, Rect r, [int nx = 10, int ny = 8]) {
  s.rect(r.inflate(8), const Color(0xFF26323C), fill: true, round: 8);
  s.rect(r, const Color(0xFF04120E), fill: true);
  for (var i = 0; i <= nx; i++) {
    s.line(Offset(r.left + r.width * i / nx, r.top), Offset(r.left + r.width * i / nx, r.bottom), const Color(0xFF1C4A3C), i * 2 == nx ? 1.4 : .7);
  }
  for (var i = 0; i <= ny; i++) {
    s.line(Offset(r.left, r.top + r.height * i / ny), Offset(r.right, r.top + r.height * i / ny), const Color(0xFF1C4A3C), i * 2 == ny ? 1.4 : .7);
  }
  return r;
}

/// Форма с период 1 и амплитуда 1: 0 синус, 1 правоъгълна, 2 триъгълна, 3 трион.
double shape(int k, double x) {
  final u = x - x.floorToDouble();
  return switch (k) {
    0 => sin(2 * pi * u),
    1 => u < .5 ? 1 : -1,
    2 => u < .25 ? 4 * u : (u < .75 ? 2 - 4 * u : 4 * u - 4),
    _ => 2 * u - 1,
  };
}

const _shapes = [Tx('синус', 'sine'), Tx('правоъгълна', 'square'), Tx('триъгълна', 'triangle'), Tx('трион', 'sawtooth')];

final meters = <Entry>[
  Entry(
    'mt.ammeter',
    Cat.meters,
    Level.school,
    const Tx('Амперметър', 'Ammeter'),
    const Tx(
      'Измерва ток и се свързва последователно. Шунт с малко съпротивление отвежда по-голямата част от тока покрай чувствителния механизъм.',
      'Measures current and is connected in series. A low-resistance shunt carries most of the current past the sensitive movement.',
    ),
    part: 'ammeter',
    formula: r'I = I_A (1 + \frac{R_g}{R_s})',
    tags: 'ток шунт галванометър shunt galvanometer current',
    src: ['up2:9', 'aoe:1'],
    cond: const Tx('Линеен механизъм.', 'A linear movement.'),
    limits: const Tx(
      'Никога не се свързва паралелно на източник – това е късо съединение.',
      'Never connect it across a source – that is a short circuit.',
    ),
    uses: const Tx('Измерване на консумация.', 'Measuring consumption.'),
    demos: [
      dc(
        'Включване в последователна верига',
        'Connected in series',
        () => loop(Ser([const El('PA1', 'ammeter'), r('R1', 100)]), p: const {'U': 12}),
        knobs: const ['U.U', 'R1.R'],
      ),
      dc(
        'Разширяване на обхвата с шунт',
        'Extending the range with a shunt',
        () => loop(
          Ser([
            r('R1', 100),
            Par([
              r('RS', .5),
              Ser([r('RG', 50), const El('PA1', 'ammeter')]),
            ]),
          ]),
          p: const {'U': 12},
        ),
        knobs: const ['U.U', 'R1.R', 'RS.R', 'RG.R'],
        steps: (c) {
          final v = {'I_A': c.dcAt('PA1').cur, 'I': c.env['I_R1']!, 'R_g': c.p('RG', 'R'), 'R_s': c.p('RS', 'R'), 'I_s': c.env['I_RS']!};
          return [
            c.st('Ток през механизма', 'Current in the movement', r'I_A = I \frac{R_s}{R_s + R_g}', 'A', v, null, null, 1e-3),
            c.st('Ток през шунта', 'Current in the shunt', r'I_s = I - I_A', 'A', v, null, null, 1e-3),
            c.st(
              'Измерен ток',
              'Measured current',
              r'I = I_A (1 + \frac{R_g}{R_s})',
              'A',
              v,
              'Скалата се преизчислява с този множител.',
              'The scale is multiplied by this factor.',
              1e-3,
            ),
          ];
        },
      ),
    ],
  ),
  Entry(
    'mt.voltmeter',
    Cat.meters,
    Level.school,
    const Tx('Волтметър', 'Voltmeter'),
    const Tx(
      'Измерва напрежение и се свързва паралелно. Има голямо съпротивление, за да не променя веригата.',
      'Measures voltage and is connected in parallel. It has a high resistance so as not to disturb the circuit.',
    ),
    part: 'voltmeter',
    formula: r'U = I_A (R_p + R_g)',
    tags: 'напрежение предсъпротивление входно съпротивление multiplier loading',
    src: ['up2:9', 'aoe:1'],
    cond: const Tx('Линеен механизъм.', 'A linear movement.'),
    uses: const Tx('Проверка на захранвания.', 'Checking supplies.'),
    demos: [
      dc(
        'Предсъпротивление',
        'Series multiplier',
        () => loop(Ser([r('RP', 149950), r('RG', 50), const El('PA1', 'ammeter')]), p: const {'U': 9}),
        knobs: const ['U.U', 'RP.R', 'RG.R'],
        steps: (c) {
          final v = {'I_A': c.dcAt('PA1').cur, 'R_p': c.p('RP', 'R'), 'R_g': c.p('RG', 'R'), 'U': c.p('U', 'U')};
          return [
            c.st('Ток през механизма', 'Current in the movement', r'I_A = \frac{U}{R_p + R_g}', 'A', v),
            c.st('Показание', 'Reading', r'U = I_A (R_p + R_g)', 'V', v),
          ];
        },
      ),
      dc(
        'Грешка от входното съпротивление',
        'Loading error',
        () => loop(
          Ser([
            r('R1', 100000),
            Par([r('R2', 100000), r('RV', 1e6), const El('V1', 'voltmeter')]),
          ]),
          p: const {'U': 10},
        ),
        knobs: const ['U.U', 'R1.R', 'R2.R', 'RV.R'],
        steps: (c) {
          final a = c.p('R1', 'R'), b = c.p('R2', 'R'), rv = c.p('RV', 'R'), u = c.dcAt('V1').u;
          final v = {
            'R_1': a,
            'R_2': b,
            'R_V': rv,
            'U': c.p('U', 'U'),
            'U_0': c.p('U', 'U') * b / (a + b),
            'R_e': b * rv / (b + rv),
            'U_V': u,
            if (c.p('U', 'U') != 0) 'δ': u / (c.p('U', 'U') * b / (a + b)) - 1,
          };
          return [
            c.st('Без волтметър', 'Without the voltmeter', r'U_0 = U \frac{R_2}{R_1 + R_2}', 'V', v),
            c.st('R₂ паралелно на прибора', 'R₂ in parallel with the meter', r'R_e = \frac{R_2 R_V}{R_2 + R_V}', 'Ω', v),
            c.st('Показание', 'Reading', r'U_V = U \frac{R_e}{R_1 + R_e}', 'V', v),
            if (c.p('U', 'U') == 0)
              const CalcStep(
                Tx('При нулево опорно напрежение относителната грешка не е определена.', 'Relative error is undefined at zero reference voltage.'),
              )
            else
              c.st(
                'Относителна грешка',
                'Relative error',
                r'δ = \frac{U_V}{U_0} - 1',
                '',
                v,
                'По-голямо R_V дава по-малка грешка.',
                'A larger R_V gives a smaller error.',
              ),
          ];
        },
      ),
    ],
  ),
  Entry(
    'mt.ohmmeter',
    Cat.meters,
    Level.school,
    const Tx('Омметър', 'Ohmmeter'),
    const Tx(
      'Пропуска известен ток през измервания елемент и изчислява съпротивлението му.',
      'Passes a known current through the tested part and calculates its resistance.',
    ),
    formula: r'R_x = \frac{U}{I} - R_0',
    part: 'ohmmeter',
    tags: 'съпротивление четирипроводно Kelvin four-wire resistance',
    src: ['up2:9', 'aoe:1'],
    cond: const Tx('Измерваният елемент е изключен от захранване.', 'The tested part is disconnected from any supply.'),
    uses: const Tx('Проверка на резистори и проводници.', 'Checking resistors and wires.'),
    demos: [
      dc(
        'Последователен омметър',
        'Series ohmmeter',
        () => loop(Ser([r('R0', 1500), const El('PA1', 'ammeter'), r('RX', 1500)]), p: const {'U': 1.5}),
        knobs: const ['RX.R', 'R0.R'],
        steps: (c) {
          final v = {'I': c.dcAt('PA1').cur, 'I_0': c.p('U', 'U') / c.p('R0', 'R'), 'R_0': c.p('R0', 'R'), 'R_x': c.p('RX', 'R'), 'U': c.p('U', 'U')};
          return [
            c.st(
              'Ток при допрени сонди',
              'Current with shorted probes',
              r'I_0 = \frac{U}{R_0}',
              'A',
              v,
              'Това е нулата на скалата – тя е отдясно.',
              'This is zero on the scale – on the right side.',
            ),
            c.st('Съпротивление', 'Resistance', r'R_x = \frac{U}{I} - R_0', 'Ω', v, null, null, 1e-3),
          ];
        },
      ),
      dc(
        'Четирипроводно измерване',
        'Four-wire measurement',
        () => loop(
          Ser([
            r('RL1', .2),
            Par([r('RX', .05), const El('V1', 'voltmeter')]),
            r('RL2', .2),
          ]),
          src: 'I1',
          type: 'idc',
          p: const {'I': 1},
        ),
        knobs: const ['RX.R', 'RL1.R', 'RL2.R'],
        steps: (c) {
          final i = c.env['I_RX']!, u = c.dcAt('V1').u;
          final v = {
            'U_V': u,
            'I': i,
            'R_x': c.p('RX', 'R'),
            'R_2': c.p('RX', 'R') + c.p('RL1', 'R') + c.p('RL2', 'R'),
            'R_a': c.p('RL1', 'R'),
            'R_b': c.p('RL2', 'R'),
          };
          return [
            c.st(
              'С два проводника',
              'With two wires',
              r'R_2 = R_a + R_x + R_b',
              'Ω',
              v,
              'Съпротивлението на кабелите се добавя към резултата.',
              'The lead resistance is added to the result.',
            ),
            c.st(
              'С четири проводника',
              'With four wires',
              r'R_x = \frac{U_V}{I}',
              'Ω',
              v,
              'През волтметъра почти няма ток, затова кабелите не влияят.',
              'Almost no current flows in the voltmeter, so the leads do not matter.',
              1e-3,
            ),
          ];
        },
      ),
    ],
  ),
  Entry(
    'mt.wattmeter',
    Cat.meters,
    Level.university,
    const Tx('Ватметър', 'Wattmeter'),
    const Tx(
      'Умножава моментните стойности на напрежението и тока и показва средната мощност.',
      'Multiplies the instantaneous voltage and current and shows the average power.',
    ),
    formula: r'P = U I \cos φ',
    part: 'wattmeter',
    tags: 'активна мощност фактор на мощността power factor',
    src: ['up2:15', 'aoe:1'],
    cond: const Tx(
      'Синусоидални сигнали. U и I са ефективни, φ е фазата на напрежението минус фазата на тока.',
      'Sinusoids. U and I are RMS values and φ is the voltage phase minus the current phase.',
    ),
    uses: const Tx('Електромери, измерване на уреди.', 'Energy meters, appliance testing.'),
    demos: [
      acs(
        'Активна мощност в RL верига',
        'Active power in an RL circuit',
        () => loop(
          Ser([
            const El('PA1', 'ammeter'),
            Par([
              Ser([
                r('R1', 40),
                const El('L1', 'inductor', {'L': .1, 'r': 1e-6}),
              ]),
              const El('PV1', 'voltmeter'),
            ]),
          ]),
          type: 'vac',
          p: const {'U': 230, 'f': 50},
        ),
        (c) {
          final x = 2 * pi * c.p('U', 'f') * c.p('L1', 'L'), i = c.ac!.irms('R1'), rr = c.p('R1', 'R');
          final v = {
            'U': c.ac!.urms('PV1'),
            'I': i,
            'f': c.p('U', 'f'),
            'L': c.p('L1', 'L'),
            'R': rr,
            'X_L': x,
            'k': rr / sqrt(sq(rr) + sq(x)),
            'P': i * i * rr,
          };
          return [
            c.st('Реактивно съпротивление', 'Reactance', r'X_L = 2π f L', 'Ω', v),
            c.st('Ток', 'Current', r'I = \frac{U}{\sqrt{R^2 + X_L^2}}', 'A', v, null, null, 1e-3),
            c.st('Фактор на мощността', 'Power factor', r'k = \frac{R}{\sqrt{R^2 + X_L^2}}', '', v, 'k = cos φ', 'k = cos φ'),
            c.st(
              'Показание на ватметъра',
              'Wattmeter reading',
              r'P = U I k',
              'W',
              v,
              'Равно е на топлината в резистора.',
              'It equals the heat in the resistor.',
              1e-3,
            ),
          ];
        },
        knobs: const ['U.U', 'U.f', 'R1.R', 'L1.L'],
        probes: const [Probe.u('U'), Probe.i('R1')],
      ),
      SceneDemo(
        [
          p('U', 'ефективно напрежение', 'RMS voltage', 'V', 230, 1, 400),
          p('I', 'ефективен ток', 'RMS current', 'A', 5, .1, 16),
          ang('φ', 'фазова разлика', 'phase difference', 40, -90, 90),
        ],
        [
          o('S', 'пълна мощност', 'apparent power', 'VA', (v) => v['U'] * v['I']),
          o('P', 'активна мощност', 'active power', 'W', (v) => v['S'] * cos(v['φ'])),
        ],
        (v) => [
          st('Пълна мощност', 'Apparent power', r'S = U I'),
          st('Активна мощност', 'Active power', r'P = S \cos φ', 'Средната стойност на u · i.', 'The mean value of u · i.'),
        ],
        (s) {
          final a = s['φ'],
              g = s.plot(const Rect.fromLTWH(35, 25, 230, 110), 0, 2, -1.1, 1.1, x: 't/T'),
              h = s.plot(const Rect.fromLTWH(35, 160, 230, 100), 0, 2, -1.05, 2.05, x: 't/T', y: 'p');
          final x = s.t * .4 % 2;
          double pw(double t) => 2 * sin(2 * pi * t) * sin(2 * pi * t - a);
          g.fn((t) => sin(2 * pi * t), C.yellow);
          g.fn((t) => .7 * sin(2 * pi * t - a), C.teal);
          g.vline(x, C.dim);
          g.dot(x, sin(2 * pi * x), C.yellow, label: 'u');
          g.dot(x, .7 * sin(2 * pi * x - a), C.teal, label: 'i');
          h.area(pw, 0, 2, C.orange.withValues(alpha: .35));
          h.fn(pw, C.orange);
          h.hline(cos(a), C.green, 'P');
          h.dot(x, pw(x), C.orange);
          needle(s, const Offset(330, 165), 50, s['P'], _nice(s['S']), 'W');
          s.mid(fq(s['P'], 'W', 3), const Offset(330, 205), c: C.green, bold: true, size: 15);
        },
        title: const Tx('Умножение и осредняване', 'Multiplying and averaging'),
      ),
    ],
  ),
  Entry(
    'mt.multimeter',
    Cat.meters,
    Level.basic,
    const Tx('Цифров мултиметър', 'Digital multimeter'),
    const Tx(
      'Обединява волтметър, амперметър и омметър. Аналогово-цифров преобразувател превръща напрежението в число.',
      'Combines a voltmeter, ammeter and ohmmeter. An analogue-to-digital converter turns the voltage into a number.',
    ),
    formula: r'ΔU = \frac{U_m}{2000}',
    part: 'multimeter',
    tags: 'обхват отброявания точност range counts accuracy DMM',
    src: ['aoe:13', 'aoe:L'],
    cond: const Tx('Прибор с 2000 отброявания (3½ разряда).', 'A 2000-count (3½-digit) meter.'),
    limits: const Tx(
      'Показаната грешка е типичен пример, а не паспорт на конкретен уред.',
      'The error shown is a typical example, not the datasheet of a given meter.',
    ),
    uses: const Tx('Ремонт и настройка на електроника.', 'Repair and adjustment of electronics.'),
    demos: [
      SceneDemo(
        [
          p('U', 'измервано напрежение', 'measured voltage', 'V', 4.837, .01, 600, log: true),
          p('δ', 'грешка от показанието', 'error of reading', '%', .5, .05, 2, scale: .01),
          p('m', 'грешка в последния знак', 'error in last digit', '', 2, 1, 5, integer: true),
        ],
        [
          o('U_m', 'избран обхват', 'selected range', 'V', (v) => _range(v['U'])),
          o('q', 'стъпка', 'step', 'V', (v) => v['U_m'] / 2000),
          o('U_p', 'показание', 'reading', 'V', (v) => (v['U'] / v['q']).roundToDouble() * v['q']),
          o('ΔU', 'възможна грешка', 'possible error', 'V', (v) => v['δ'] * v['U_p'] + v['m'] * v['q']),
        ],
        (v) => [
          law(
            'Избор на обхват',
            'Range selection',
            null,
            'Най-малкият обхват, който побира напрежението: ${fq(v['U_m'], 'V', 3)}.',
            'The smallest range that fits the voltage: ${fq(v['U_m'], 'V', 3)}.',
          ),
          st('Стъпка на показанието', 'Display step', r'q = \frac{U_m}{2000}'),
          law('Закръгляне', 'Rounding', r'U_p = q · \t{round}(U/q)', 'Показва ${fq(v['U_p'], 'V', 4)}.', 'Shows ${fq(v['U_p'], 'V', 4)}.'),
          st('Граница на грешката', 'Error limit', r'ΔU = δ U_p + m q'),
        ],
        (s) {
          final um = s['U_m'],
              dec = um < 1
                  ? 1
                  : um < 3
                  ? 3
                  : um < 30
                  ? 2
                  : um < 300
                  ? 1
                  : 0;
          s.rect(const Rect.fromLTWH(30, 15, 165, 255), const Color(0xFFE8A317), fill: true, round: 16);
          s.rect(const Rect.fromLTWH(40, 25, 145, 235), const Color(0xFF26323C), fill: true, round: 10);
          s.rect(const Rect.fromLTWH(50, 38, 125, 58), const Color(0xFFB9CDB4), fill: true, round: 5);
          s.mid((um < 1 ? s['U_p'] * 1e3 : s['U_p']).toStringAsFixed(dec), const Offset(105, 67), size: 32, c: const Color(0xFF11201A), bold: true);
          s.mid(um < 1 ? 'mV' : 'V', const Offset(161, 84), size: 11, c: const Color(0xFF11201A), bold: true);
          const l = ['200m', '2', '20', '200', '600'];
          final k = [.2, 2.0, 20.0, 200.0, 2000.0].indexOf(um);
          s.circle(const Offset(112, 165), 30, const Color(0xFF3E4C58), fill: true);
          for (var i = 0; i < 5; i++) {
            final a = pi + i * pi / 4;
            s.mid(l[i], const Offset(112, 165) + Offset(cos(a), sin(a)) * 44, size: 11, c: i == k ? C.yellow : C.dim, bold: i == k);
          }
          final a = pi + k * pi / 4;
          s.line(const Offset(112, 165), const Offset(112, 165) + Offset(cos(a), sin(a)) * 27, C.text, 5);
          s.circle(const Offset(75, 235), 8, const Color(0xFF11181E), fill: true);
          s.circle(const Offset(150, 235), 8, C.red, fill: true);
          s.mid('COM', const Offset(75, 216), size: 9);
          s.mid('VΩ', const Offset(150, 216), size: 9);
          s.path(
            Path()
              ..moveTo(75, 235)
              ..cubicTo(75, 300, 230, 290, 268, 225),
            const Color(0xFF55606A),
            w: 4,
          );
          s.path(
            Path()
              ..moveTo(150, 235)
              ..cubicTo(155, 285, 240, 170, 268, 92),
            C.red,
            w: 4,
          );
          s.rect(const Rect.fromLTWH(262, 95, 90, 125), const Color(0xFF2B6E4F), fill: true, round: 8);
          s.rect(const Rect.fromLTWH(292, 83, 30, 12), C.steel, fill: true, round: 3);
          s.mid('+', const Offset(307, 115), size: 20, bold: true);
          s.mid('−', const Offset(307, 200), size: 20, bold: true);
          s.mid(fq(s['U'], 'V', 4), const Offset(307, 158), size: 15, bold: true);
          s.circle(const Offset(268, 92), 4, C.red, fill: true);
          s.circle(const Offset(268, 225), 4, C.dim, fill: true);
          s.mid('± ${fq(s['ΔU'], 'V', 2)}', const Offset(307, 252), c: C.orange, bold: true, size: 14);
        },
      ),
    ],
  ),
  Entry(
    'mt.scope',
    Cat.meters,
    Level.school,
    const Tx('Осцилоскоп', 'Oscilloscope'),
    const Tx(
      'Рисува напрежението във времето. От екрана се отчитат амплитуда, период и форма.',
      'Draws voltage against time. Amplitude, period and shape are read from the screen.',
    ),
    formula: r'T = n_x k_t',
    part: 'scope',
    tags: 'деления синхронизация лентa trigger volts/div time/div bandwidth',
    src: ['aoe:O', 'aoe:1'],
    cond: const Tx('Честотната лента е много над честотата на сигнала.', 'The bandwidth is far above the signal frequency.'),
    uses: const Tx('Настройка и ремонт на електроника.', 'Adjusting and repairing electronics.'),
    demos: [
      SceneDemo(
        [
          p('U_m', 'амплитуда', 'amplitude', 'V', 3, .1, 20),
          p('f', 'честота', 'frequency', 'Hz', 1000, 10, 1e5, log: true),
          p('k_u', 'волта на деление', 'volts per division', 'V', 1, .1, 5),
          p('k_t', 'време на деление', 'time per division', 'ms', .2, .001, 20, scale: 1e-3, log: true),
          p('u_t', 'ниво на синхронизация', 'trigger level', 'V', 0, -10, 10),
          p('F', 'форма (0 синус, 1 правоъг., 2 триъг., 3 трион)', 'shape (0 sine, 1 square, 2 triangle, 3 saw)', '', 0, 0, 3, integer: true),
        ],
        [
          o('n_y', 'височина от връх до връх', 'peak-to-peak height', 'дел', (v) => 2 * v['U_m'] / v['k_u']),
          o('n_x', 'дължина на един период', 'length of one period', 'дел', (v) => 1 / v['f'] / v['k_t']),
          o('U_pp', 'размах', 'peak-to-peak voltage', 'V', (v) => v['n_y'] * v['k_u']),
          o('T', 'период', 'period', 's', (v) => v['n_x'] * v['k_t']),
        ],
        (v) => [
          st('Размах', 'Peak-to-peak voltage', r'U_{pp} = n_y k_u', 'n_y е броят деления по височина.', 'n_y is the number of vertical divisions.'),
          st('Период', 'Period', r'T = n_x k_t', 'n_x е броят деления за един период.', 'n_x is the number of divisions per period.'),
          st('Честота', 'Frequency', r'f = \frac{1}{T}'),
        ],
        (s) {
          final r = screen(s, const Rect.fromLTWH(20, 22, 290, 232)), k = s['F'].round(), um = s['U_m'], w = 10 * s['k_t'] * s['f'];
          final lock = s['u_t'].abs() < um, ph0 = lock ? _phase(k, s['u_t'] / um) : s.t * .37 % 1;
          double y(double x) => (r.center.dy - um * shape(k, ph0 + (x - .5) * w) / s['k_u'] * r.height / 8).clamp(r.top, r.bottom).toDouble();
          final n = min(1600, max(300, w * 40)).round();
          final beam = clamp01(s.t % 3 / 1.2);
          s.poly([for (var i = 0; i <= n; i++) Offset(r.left + r.width * i / n, y(i / n))], C.yellow.withValues(alpha: .95), w: 1.8);
          if (beam < 1) s.glow(Offset(r.left + r.width * beam, y(beam)), 11, C.yellow);
          final ty = r.center.dy - s['u_t'] / s['k_u'] * r.height / 8;
          if (ty > r.top && ty < r.bottom) {
            s.line(Offset(r.left, ty), Offset(r.right, ty), C.orange, 1, true);
            s.poly([Offset(r.right + 2, ty), Offset(r.right + 10, ty - 5), Offset(r.right + 10, ty + 5)], C.orange, fill: true, close: true);
          }
          s.mid('${fq(s['k_u'], 'V', 2)}/${tr('дел', 'div')}', const Offset(355, 45), c: C.yellow, bold: true, size: 12);
          s.mid('${fq(s['k_t'], 's', 2)}/${tr('дел', 'div')}', const Offset(355, 75), c: C.teal, bold: true, size: 12);
          s.mid(
            lock ? tr('синхрон', 'triggered') : tr('няма синхрон', 'no trigger'),
            const Offset(355, 105),
            c: lock ? C.green : C.red,
            bold: true,
            size: 11,
          );
          for (var i = 0; i < 2; i++) {
            final o = Offset(355, 155.0 + i * 60),
                a = -2.2 + (i == 0 ? log(s['k_u'] / .1) / log(50) : log(s['k_t'] / 1e-6) / log(20000)) * 4.4 - pi / 2;
            s.circle(o, 20, C.steel, fill: true);
            s.line(o, o + Offset(cos(a), sin(a)) * 18, C.bg, 4);
          }
          s.mid('U', const Offset(355, 184), size: 10, c: C.dim);
          s.mid('t', const Offset(355, 244), size: 10, c: C.dim);
          s.caption(
            lock
                ? tr('Синхронизацията започва всеки ход от едно и също ниво', 'Triggering starts each sweep at the same level')
                : tr('Нивото е извън сигнала – картината бяга', 'The level is outside the signal – the picture drifts'),
          );
        },
      ),
      SceneDemo(
        [
          p('B', 'честотна лента', 'bandwidth', 'MHz', 100, 5, 500, scale: 1e6, log: true),
          p('t_s', 'фронт на сигнала', 'signal rise time', 'ns', 2, .1, 50, scale: 1e-9, log: true),
        ],
        [
          o('t_B', 'фронт на осцилоскопа', 'scope rise time', 's', (v) => .35 / v['B']),
          o('t_m', 'измерен фронт', 'measured rise time', 's', (v) => sqrt(sq(v['t_s']) + sq(v['t_B']))),
        ],
        (v) => [
          st(
            'Собствен фронт',
            'Own rise time',
            r't_B = \frac{0.35}{B}',
            'За лента от първи ред, от 10 % до 90 %.',
            'For a first-order response, from 10 % to 90 %.',
            1e-3,
          ),
          st('Измерен фронт', 'Measured rise time', r't_m = \sqrt{t_s^2 + t_B^2}', 'Приблизително правило.', 'An approximate rule.'),
        ],
        (s) {
          final ts = s['t_s'], tm = s['t_m'], g = s.plot(const Rect.fromLTWH(40, 30, 340, 215), -1.2, 2.4, -.08, 1.15, x: 't/tₘ');
          // Гаусов фронт: време от 10 % до 90 % = 2,563 σ.
          double e(double x, double r) => .5 * erfc(-x * tm * 2.5631 / (r * sqrt(2)));
          g.hline(.1, C.line);
          g.hline(.9, C.line);
          g.fn((x) => e(x, ts), C.teal, w: 2);
          g.fn((x) => e(x, tm), C.yellow, w: 2.4);
          g.dot(-1.2 + 3.6 * (s.t * .3 % 1), e(-1.2 + 3.6 * (s.t * .3 % 1), tm), C.yellow);
          s.mid('${tr('сигнал', 'signal')}: ${fq(ts, 's', 3)}', const Offset(310, 130), c: C.teal, bold: true, size: 12);
          s.mid('${tr('екран', 'screen')}: ${fq(tm, 's', 3)}', const Offset(310, 150), c: C.yellow, bold: true, size: 12);
        },
        title: const Tx('Честотна лента и фронт', 'Bandwidth and rise time'),
      ),
    ],
  ),
  Entry(
    'mt.counter',
    Cat.meters,
    Level.school,
    const Tx('Честотомер', 'Frequency counter'),
    const Tx('Брои периодите на сигнала за точно известно време.', 'Counts the signal periods during an accurately known time.'),
    formula: r'f = \frac{N}{T_g}',
    part: 'counter',
    tags: 'честота врата кварц gate time crystal',
    src: ['aoe:15', 'aoe:L'],
    cond: const Tx('Точен опорен генератор.', 'An accurate reference oscillator.'),
    limits: const Tx('Броят е цяло число, затова винаги има неточност ±1.', 'The count is an integer, so there is always a ±1 uncertainty.'),
    uses: const Tx('Радиотехника, настройка на генератори.', 'Radio engineering, tuning oscillators.'),
    demos: [
      SceneDemo(
        [p('f_x', 'честота на сигнала', 'signal frequency', 'Hz', 12.4, 1, 60), p('T_g', 'време на броене', 'gate time', 's', 1, .2, 4)],
        [
          o('N', 'преброени импулси', 'counted pulses', '', (v) => (v['f_x'] * v['T_g'] + 1e-9).floorToDouble()),
          o('f', 'показание', 'reading', 'Hz', (v) => v['N'] / v['T_g']),
          o('Δf', 'стъпка на показанието', 'resolution', 'Hz', (v) => 1 / v['T_g']),
        ],
        (v) => [
          law('Броене', 'Counting', r'N = \t{⌊}f_x T_g\t{⌋}', 'N = ${v['N'].round()}', 'N = ${v['N'].round()}'),
          st('Честота', 'Frequency', r'f = \frac{N}{T_g}'),
          st(
            'Разделителна способност',
            'Resolution',
            r'Δf = \frac{1}{T_g}',
            'По-дългото броене дава по-точен резултат.',
            'Longer counting gives a more accurate result.',
          ),
        ],
        (s) {
          final tg = s['T_g'],
              x = min(s.t % (tg + 1.5), tg),
              n = (s['f_x'] * x + 1e-9).floor(),
              g = s.plot(const Rect.fromLTWH(30, 30, 350, 60), 0, 5, -.2, 1.3, x: 't, s'),
              h = s.plot(const Rect.fromLTWH(30, 120, 350, 45), 0, 5, -.2, 1.3);
          g.pts(
            [
              for (var i = 0; i < 5 * s['f_x'] + 1; i++) ...[
                (i / s['f_x'], 0.0),
                (i / s['f_x'] + .5 / s['f_x'], 0.0),
                (i / s['f_x'] + .5 / s['f_x'], 1.0),
                ((i + 1) / s['f_x'], 1.0),
              ],
            ],
            C.teal,
            w: 1.4,
          );
          h.pts([(0, 1), (tg, 1), (tg, 0), (5, 0)], C.yellow, w: 2.2);
          g.vline(x, C.yellow);
          s.rect(const Rect.fromLTWH(80, 190, 240, 62), const Color(0xFF10161C), fill: true, round: 8);
          s.rect(const Rect.fromLTWH(80, 190, 240, 62), C.steel, w: 2, round: 8);
          s.mid('N = $n', const Offset(145, 221), size: 20, c: C.teal, bold: true);
          s.mid(x >= tg ? fq(s['f'], 'Hz', 4) : '…', const Offset(255, 221), size: 22, c: C.red, bold: true);
          s.caption(tr('Импулсите се броят само докато вратата е отворена', 'Pulses are counted only while the gate is open'));
        },
      ),
    ],
  ),
  Entry(
    'mt.logic',
    Cat.meters,
    Level.university,
    const Tx('Логически анализатор', 'Logic analyser'),
    const Tx(
      'Записва много цифрови сигнали едновременно и разчита предадените данни.',
      'Records many digital signals at once and decodes the transmitted data.',
    ),
    formula: r'n = \frac{f_s}{f_b}',
    part: 'logic',
    tags: 'UART протокол байт стартов бит sampling decode start bit',
    src: ['aoe:14', 'aoe:L'],
    cond: const Tx('Кадър UART: стартов бит 0, 8 бита данни от младшия, стоп бит 1.', 'UART frame: start bit 0, 8 data bits LSB first, stop bit 1.'),
    uses: const Tx('Отстраняване на грешки във вградени системи.', 'Debugging embedded systems.'),
    demos: [
      SceneDemo(
        [
          p('D', 'предаден байт', 'transmitted byte', '', 75, 0, 255, integer: true),
          p('f_b', 'скорост на предаване', 'baud rate', 'kbit/s', 9.6, 1.2, 115.2, scale: 1e3, log: true),
          p('f_s', 'честота на записа', 'sampling rate', 'kHz', 80, 5, 2000, scale: 1e3, log: true),
        ],
        [
          o('n', 'отчети за един бит', 'samples per bit', '', (v) => v['f_s'] / v['f_b']),
          o('T_f', 'време за един кадър', 'frame time', 's', (v) => 10 / v['f_b']),
        ],
        (v) => [
          st('Отчети за един бит', 'Samples per bit', r'n = \frac{f_s}{f_b}', 'Добре е да са поне 4.', 'At least 4 are recommended.'),
          st('Време за кадър', 'Frame time', r'T_f = \frac{10}{f_b}'),
          law(
            'Разчетен байт',
            'Decoded byte',
            null,
            uartDecode(v['D'].round(), v['n']) == v['D'].round()
                ? '${v['D'].round()} = 0x${v['D'].round().toRadixString(16).toUpperCase()} – вярно.'
                : 'Записът е твърде рядък – данните се разчитат грешно.',
            uartDecode(v['D'].round(), v['n']) == v['D'].round()
                ? '${v['D'].round()} = 0x${v['D'].round().toRadixString(16).toUpperCase()} – correct.'
                : 'The sampling is too slow – the data are decoded wrongly.',
          ),
        ],
        (s) {
          final d = s['D'].round(),
              n = s['n'],
              b = [0, for (var i = 0; i < 8; i++) d >> i & 1, 1],
              g = s.plot(const Rect.fromLTWH(30, 45, 350, 70), -1, 11, -.2, 1.3),
              h = s.plot(const Rect.fromLTWH(30, 150, 350, 70), -1, 11, -.2, 1.3);
          g.pts(
            [
              (-1, 1),
              (0, 1),
              for (var i = 0; i < 10; i++) ...[(i.toDouble(), b[i].toDouble()), (i + 1.0, b[i].toDouble())],
              (11, 1),
            ],
            C.teal,
            w: 2.2,
          );
          double lv(double x) => x < 0 || x >= 10 ? 1 : b[x.floor()].toDouble();
          final x = -1 + 12 * (s.t * .2 % 1), dt = 1 / n;
          final l = <(double, double)>[];
          for (var k = 0, u = -1 + .37 * dt; u < min(x, 11) && k < 4000; k++, u = -1 + (.37 + k) * dt) {
            l
              ..add((u, lv(u)))
              ..add((min(u + dt, x), lv(u)));
            if (n < 30) g.dot(u, lv(u), C.yellow, size: 2.2);
          }
          h.pts(l, C.yellow, w: 2);
          g.vline(x, C.yellow);
          for (var i = 0; i < 10; i++) {
            s.mid(
              i == 0
                  ? 'S'
                  : i == 9
                  ? 'P'
                  : 'D${i - 1}',
              Offset(g.at(i + .5, 0).dx, 132),
              size: 10,
              c: C.dim,
            );
            if (x > i + 1) s.mid('${b[i]}', Offset(g.at(i + .5, 0).dx, 33), size: 11, c: b[i] == 1 ? C.green : C.dim, bold: true);
          }
          final got = uartDecode(d, n);
          if (x > 10) {
            s.mid(
              got == null ? tr('няма кадър', 'no frame') : '0x${got.toRadixString(16).toUpperCase().padLeft(2, '0')} = $got',
              const Offset(200, 252),
              size: 18,
              c: got == d ? C.green : C.red,
              bold: true,
            );
          }
        },
      ),
    ],
  ),
  Entry(
    'mt.generator',
    Cat.meters,
    Level.school,
    const Tx('Генератор на сигнали', 'Signal generator'),
    const Tx(
      'Създава напрежение с избрана форма, честота и амплитуда за изпитване на схеми.',
      'Produces a voltage of chosen shape, frequency and amplitude for testing circuits.',
    ),
    formula: r'U_{ef} = \sqrt{\frac{1}{T} \t{∫} u^2 \t{d}t}',
    part: 'signalGen',
    tags: 'синус правоъгълен триъгълен трион ефективна стойност sine square triangle RMS DDS',
    src: ['aoe:7', 'aoe:1'],
    cond: const Tx('Идеални форми, без изкривяване.', 'Ideal shapes without distortion.'),
    uses: const Tx('Изпитване на усилватели и филтри.', 'Testing amplifiers and filters.'),
    demos: [
      SceneDemo(
        [
          p('F', 'форма (0 синус, 1 правоъг., 2 триъг., 3 трион)', 'shape (0 sine, 1 square, 2 triangle, 3 saw)', '', 0, 0, 3, integer: true),
          p('U_m', 'амплитуда', 'amplitude', 'V', 5, .1, 10),
          p('f', 'честота', 'frequency', 'kHz', 1, .01, 1000, scale: 1e3, log: true),
          p('U_0', 'постоянна съставка', 'DC offset', 'V', 0, -5, 5),
        ],
        [
          o('T', 'период', 'period', 's', (v) => 1 / v['f']),
          o('k', 'коефициент на формата', 'shape factor', '', (v) => [sqrt(2), 1.0, sqrt(3), sqrt(3)][v['F'].round()]),
          o('U_a', 'ефективна променлива част', 'RMS of AC part', 'V', (v) => v['U_m'] / v['k']),
          o('U_ef', 'обща ефективна стойност', 'total RMS value', 'V', (v) => sqrt(sq(v['U_a']) + sq(v['U_0']))),
        ],
        (v) => [
          st('Период', 'Period', r'T = \frac{1}{f}'),
          st(
            'Променлива част',
            'AC part',
            r'U_a = \frac{U_m}{k}',
            'k е √2 за синус, 1 за правоъгълна и √3 за триъгълна форма и трион.',
            'k is √2 for a sine, 1 for a square and √3 for triangle and sawtooth.',
          ),
          st('Обща ефективна стойност', 'Total RMS value', r'U_{ef} = \sqrt{U_a^2 + U_0^2}'),
        ],
        (s) {
          final k = s['F'].round(), g = s.plot(const Rect.fromLTWH(40, 60, 340, 180), 0, 3, -16, 16, x: 't/T', y: 'u, V');
          double u(double x) => s['U_0'] + s['U_m'] * shape(k, x);
          if (k == 1 || k == 3) {
            g.pts(
              [
                for (var i = 0; i < 3; i++)
                  ...(k == 1
                      ? [(i + 0.0, s['U_0'] + s['U_m']), (i + .5, s['U_0'] + s['U_m']), (i + .5, s['U_0'] - s['U_m']), (i + 1.0, s['U_0'] - s['U_m'])]
                      : [(i + 0.0, s['U_0'] - s['U_m']), (i + 1.0, s['U_0'] + s['U_m'])]),
              ],
              C.yellow,
              w: 2.4,
            );
          } else {
            g.fn(u, C.yellow, w: 2.4, n: 300);
          }
          g.hline(s['U_ef'], C.green, 'Uₑ');
          if (s['U_0'] != 0) g.hline(s['U_0'], C.blue, 'U₀');
          final x = s.t * .4 % 3;
          g.dot(x, u(x), C.yellow, size: 5);
          for (var i = 0; i < 4; i++) {
            final r = Rect.fromLTWH(20.0 + i * 92, 14, 86, 24);
            s.rect(r, i == k ? C.teal : C.line, w: i == k ? 2.2 : 1, round: 6);
            s.mid(_shapes[i].s, r.center, size: 11, c: i == k ? C.text : C.dim, bold: i == k);
          }
        },
      ),
    ],
  ),
  Entry(
    'mt.probe',
    Cat.meters,
    Level.university,
    const Tx('Измервателна сонда 10:1', '10:1 measuring probe'),
    const Tx(
      'Намалява сигнала десет пъти и товари схемата по-малко. Малък кондензатор изравнява бързите и бавните сигнали.',
      'Attenuates the signal ten times and loads the circuit less. A small capacitor equalises fast and slow signals.',
    ),
    formula: r'R_1 C_1 = R_2 C_2',
    part: 'probe',
    tags: 'компенсация делител compensation attenuator',
    src: ['aoe:1', 'aoe:O'],
    cond: const Tx('Източник с малко вътрешно съпротивление.', 'A source with low internal resistance.'),
    uses: const Tx('Осцилоскопи.', 'Oscilloscopes.'),
    demos: [
      tran(
        'Настройка на компенсацията',
        'Adjusting the compensation',
        () => loop(
          Ser([
            r('R0', 100),
            Par([
              r('R1', 9e6),
              const El('C1', 'capacitor', {'C': 11.1e-12}),
            ]),
            Par([
              r('R2', 1e6),
              const El('C2', 'capacitor', {'C': 100e-12}),
              const El('V1', 'voltmeter'),
            ]),
          ]),
          type: 'pulse',
          p: const {'U': 10, 'f': 1000, 'D': .5},
        ),
        (q) => 3 / q('U', 'f'),
        (c) {
          final v = {
            'R_1': c.p('R1', 'R'),
            'R_2': c.p('R2', 'R'),
            'C_1': c.p('C1', 'C'),
            'C_2': c.p('C2', 'C'),
            'k_0': c.p('R2', 'R') / (c.p('R1', 'R') + c.p('R2', 'R')),
            'k_f': c.p('C1', 'C') / (c.p('C1', 'C') + c.p('C2', 'C')),
            'C_k': c.p('R2', 'R') * c.p('C2', 'C') / c.p('R1', 'R'),
          };
          final d = v['k_f']! / v['k_0']! - 1;
          return [
            c.st('Делене на бавни сигнали', 'Division of slow signals', r'k_0 = \frac{R_2}{R_1 + R_2}', '', v),
            c.st('Делене на бързи промени', 'Division of fast changes', r'k_f = \frac{C_1}{C_1 + C_2}', '', v),
            c.st('Правилен кондензатор', 'Correct capacitor', r'C_k = \frac{R_2 C_2}{R_1}', 'F', v),
            say(
              'Резултат',
              'Result',
              null,
              d.abs() < .03
                  ? 'Сондата е настроена – фронтът е правоъгълен.'
                  : d > 0
                  ? 'C₁ е голям – има пик след фронта.'
                  : 'C₁ е малък – фронтът е заоблен.',
              d.abs() < .03
                  ? 'The probe is adjusted – the edges are square.'
                  : d > 0
                  ? 'C₁ is too large – there is an overshoot.'
                  : 'C₁ is too small – the edge is rounded.',
            ),
          ];
        },
        knobs: const ['C1.C', 'C2.C', 'U.f', 'U.U'],
        probes: const [
          Probe.u('U', scale: .1, label: 'U/10'),
          Probe.u('V1'),
        ],
        n: 3000,
        fromDc: true,
      ),
    ],
  ),
  Entry(
    'mt.spectrum',
    Cat.meters,
    Level.university,
    const Tx('Спектрален анализатор', 'Spectrum analyser'),
    const Tx(
      'Показва от какви честоти се състои сигналът и колко силна е всяка от тях.',
      'Shows which frequencies a signal contains and how strong each of them is.',
    ),
    formula: r'L = 20 \lg\frac{U}{1 V}',
    part: 'spectrum',
    tags: 'спектър децибел разделителна лента RBW FFT harmonics dBV',
    src: ['aoe:L', 'haykin:2'],
    cond: const Tx('Формата на филтъра е гаусова.', 'The filter shape is Gaussian.'),
    limits: const Tx('Две честоти, по-близки от лентата на филтъра, се сливат.', 'Two frequencies closer than the filter bandwidth merge.'),
    uses: const Tx('Радиовръзки, електромагнитна съвместимост.', 'Radio links, electromagnetic compatibility.'),
    demos: [
      SceneDemo(
        [
          p('U_1', 'амплитуда на първия тон', 'amplitude of tone 1', 'V', 1, .01, 3),
          p('f_1', 'първа честота', 'first frequency', 'kHz', 40, 5, 95, scale: 1e3),
          p('U_2', 'амплитуда на втория тон', 'amplitude of tone 2', 'V', .3, .001, 3, log: true),
          p('f_2', 'втора честота', 'second frequency', 'kHz', 47, 5, 95, scale: 1e3),
          p('B', 'лента на филтъра', 'resolution bandwidth', 'kHz', 2, .3, 15, scale: 1e3, log: true),
        ],
        [
          o('L_1', 'ниво на първия тон', 'level of tone 1', 'dBV', (v) => 20 * log(v['U_1'] / sqrt(2)) / ln10),
          o('L_2', 'ниво на втория тон', 'level of tone 2', 'dBV', (v) => 20 * log(v['U_2'] / sqrt(2)) / ln10),
          o('Δf', 'разлика в честотите', 'frequency difference', 'Hz', (v) => (v['f_1'] - v['f_2']).abs()),
        ],
        (v) => [
          st(
            'Първи тон',
            'First tone',
            r'L_1 = 20 \lg(\frac{U_1}{\sqrt{2}})',
            'Нивото е спрямо ефективна стойност 1 V.',
            'The level is relative to 1 V RMS.',
          ),
          st('Втори тон', 'Second tone', r'L_2 = 20 \lg(\frac{U_2}{\sqrt{2}})'),
          law(
            'Разделяне',
            'Resolution',
            r'Δf > B',
            v['Δf'] > v['B'] ? 'Двата тона се виждат отделно.' : 'Двата тона се сливат – намалете лентата.',
            v['Δf'] > v['B'] ? 'The two tones are seen separately.' : 'The two tones merge – reduce the bandwidth.',
          ),
        ],
        (s) {
          final r = screen(s, const Rect.fromLTWH(48, 22, 325, 210)), b = s['B'] / 1e3;
          double lin(double f, double f0, double u) => u / sqrt(2) * exp(-2 * ln2 * sq((f - f0) / b));
          double lev(double f) =>
              10 *
              log(sq(lin(f, s['f_1'] / 1e3, s['U_1'])) + sq(lin(f, s['f_2'] / 1e3, s['U_2'])) + 1e-7 * (1 + .6 * sin(f * 31) * cos(f * 17))) /
              ln10;
          Offset at(double f) =>
              Offset(r.left + r.width * f / 100, (r.top - lev(f) / 80 * r.height + r.height / 8).clamp(r.top, r.bottom).toDouble());
          final x = s.t * .25 % 1;
          s.poly([for (var i = 0; i <= 700; i++) at(i / 7)], C.yellow, w: 1.8);
          s.line(Offset(r.left + r.width * x, r.top), Offset(r.left + r.width * x, r.bottom), C.teal, 1);
          s.glow(at(x * 100), 9, C.yellow);
          for (var i = 0; i <= 8; i += 2) {
            s.mid('${10 - 10 * i}', Offset(26, r.top + r.height * i / 8), size: 10, c: C.dim);
          }
          for (var i = 0; i <= 10; i += 2) {
            s.mid('${i * 10}', Offset(r.left + r.width * i / 10, 250), size: 10, c: C.dim);
          }
          s.mid('dBV', const Offset(26, 10), size: 10, c: C.dim);
          s.mid('kHz', const Offset(210, 266), size: 10, c: C.dim);
        },
      ),
    ],
  ),
];

double _range(double u) => u < .2
    ? .2
    : u < 2
    ? 2
    : u < 20
    ? 20
    : u < 200
    ? 200
    : 2000;

double _nice(double x) {
  final e = pow(10, (log(x) / ln10).floorToDouble()).toDouble();
  return [1, 2, 5, 10].firstWhere((k) => k * e >= x * .999, orElse: () => 10) * e;
}

/// Фаза, при която формата [k] пресича нагоре ниво [y].
double _phase(int k, double y) => switch (k) {
  0 => asin(y) / (2 * pi),
  1 => 0,
  2 => y / 4,
  _ => (y + 1) / 2,
};

/// Разчитане на UART кадър от [n] отчета за бит (фаза на първия отчет 0.37).
int? uartDecode(int d, double n) {
  int lv(double x) => x < 0 || x >= 9 ? 1 : (x < 1 ? 0 : d >> (x.floor() - 1) & 1);
  double t(int k) => -1 + (.37 + k) / n;
  var k = 0;
  while (t(k) < 10 && lv(t(k)) == 1) {
    k++;
  }
  if (t(k) >= 10) return null;
  var v = 0;
  for (var i = 0; i < 8; i++) {
    final x = k + ((1.5 + i) * n).round();
    v |= lv(t(x)) << i;
  }
  return v;
}
