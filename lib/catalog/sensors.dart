import '../circuit_solver/sensor_devices.dart';
import 'kit.dart';
import 'meters.dart' show needle;

/// Датчик с изходно напрежение и компаратор с праг: включва товар.
Schematic _alarm(El top, El bot, {double u = 5}) => Schematic()
  ..add('U', 'vdc', 1, 7, rot: 1, p: {'U': u})
  ..add('GND1', 'gnd', 1, 14)
  ..add(top.id, top.type, 6, 4, rot: 1, p: top.p)
  ..add(bot.id, bot.type, 6, 10, rot: 1, p: bot.p)
  ..add('RP1', 'pot', 14, 3, rot: 2, p: const {'R': 10000, 'k': .5})
  ..add('GND4', 'gnd', 11, 4)
  ..add('DA1', 'comparator', 19, 6, p: {'Uoh': u, 'Uol': 0, 'Uh': .05})
  ..add('R3', 'resistor', 25, 6, p: const {'R': 220})
  ..add('HL1', 'led', 29, 9, rot: 1)
  ..add('GND2', 'gnd', 29, 12)
  ..wire('1,5 1,1 6,1')
  ..wire('6,1 6,2')
  ..wire('6,6 6,7')
  ..wire('6,7 6,8')
  ..wire('6,12 6,13 1,13')
  ..wire('1,9 1,13')
  ..wire('1,13 1,14')
  ..wire('6,7 16,7')
  ..wire('14,5 16,5')
  ..wire('6,1 16,1 16,3')
  ..wire('12,3 11,3 11,4')
  ..wire('22,6 23,6')
  ..wire('27,6 29,6 29,7')
  ..wire('29,11 29,12');

/// Мост на Уитстън с два активни тензорезистора.
Schematic _bridge(double r0, double d) => Schematic()
  ..add('U', 'vdc', 2, 8, rot: 1, p: const {'U': 5})
  ..add('R1', 'resistor', 9, 4, rot: 1, p: {'R': r0 - d})
  ..add('R2', 'resistor', 9, 12, rot: 1, p: {'R': r0 + d})
  ..add('R3', 'resistor', 19, 4, rot: 1, p: {'R': r0 + d})
  ..add('R4', 'resistor', 19, 12, rot: 1, p: {'R': r0 - d})
  ..add('V1', 'voltmeter', 14, 8)
  ..wire('2,6 2,1 9,1')
  ..wire('9,1 9,2')
  ..wire('9,1 19,1 19,2')
  ..wire('9,6 9,8')
  ..wire('9,8 9,10')
  ..wire('19,6 19,8')
  ..wire('19,8 19,10')
  ..wire('9,8 12,8')
  ..wire('16,8 19,8')
  ..wire('9,14 9,15')
  ..wire('2,10 2,15 9,15')
  ..wire('9,15 19,15 19,14');

/// Фотодиод с преобразувател ток–напрежение.
Schematic _transimpedance(double ee, double rf) => Schematic()
  ..add('PD1', 'photodiode', 5, 8, rot: 1, p: {'Ee': ee})
  ..add('GND1', 'gnd', 5, 11)
  ..add('DA1', 'opamp', 12, 6)
  ..add('RF', 'resistor', 12, 2, p: {'R': rf})
  ..add('V1', 'voltmeter', 19, 8, rot: 3)
  ..add('GND2', 'gnd', 9, 9)
  ..add('GND3', 'gnd', 19, 11)
  ..wire('5,6 5,5 8,5')
  ..wire('8,5 9,5')
  ..wire('8,5 8,2 10,2')
  ..wire('14,2 16,2 16,6')
  ..wire('15,6 16,6')
  ..wire('16,6 19,6')
  ..wire('9,7 9,9')
  ..wire('5,10 5,11')
  ..wire('19,10 19,11');

List<CalcStep> _divSteps(CircuitCtx c, String id, String bg, String en) {
  final rs = c.dcAt(id).u / c.dcAt(id).cur;
  final v = {'R_1': c.p('R1', 'R'), 'R_x': rs, 'U': c.p('U', 'U')};
  return [
    say('Датчик', 'Sensor', null, '$bg: ${fq(rs, 'Ω', 3)}.', '$en: ${fq(rs, 'Ω', 3)}.'),
    c.st('Изход на делителя', 'Divider output', r'U_{V1} = U \frac{R_x}{R_1 + R_x}', 'V', v, null, null, 2e-3),
  ];
}

double _pt(double t) => 100 * (1 + 3.9083e-3 * t - 5.775e-7 * t * t - (t < 0 ? 4.183e-12 * (t - 100) * t * t * t : 0));

final sensors = <Entry>[
  Entry(
    'sn.temperature',
    Cat.sensors,
    Level.school,
    const Tx('Датчици за температура', 'Temperature sensors'),
    const Tx(
      'Превръщат температурата в съпротивление или напрежение: платинов датчик, термодвойка, термистор.',
      'Turn temperature into resistance or voltage: platinum sensor, thermocouple, thermistor.',
    ),
    formula: r'R = R_0 (1 + A t + B t^2)',
    part: 'temperature',
    tags: 'Pt100 термодвойка термистор Зеебек thermocouple RTD NTC Seebeck',
    src: ['fraden', 'aoe:15'],
    cond: const Tx('Pt100 по IEC 60751 за 0…850 °C.', 'Pt100 according to IEC 60751 for 0…850 °C.'),
    limits: const Tx(
      'Собственото нагряване не се отчита. За термодвойката е използван постоянен коефициент.',
      'Self-heating is neglected. A constant coefficient is used for the thermocouple.',
    ),
    uses: const Tx('Климатици, печки, промишленост.', 'Air conditioners, ovens, industry.'),
    demos: [
      SceneDemo(
        [p('t', 'температура', 'temperature', '°C', 150, 0, 850)],
        [
          o('R', 'съпротивление', 'resistance', 'Ω', (v) => 100 * (1 + 3.9083e-3 * v['t'] - 5.775e-7 * sq(v['t']))),
          o('U', 'напрежение при 1 mA', 'voltage at 1 mA', 'V', (v) => v['R'] * 1e-3),
        ],
        (v) => [
          st('Съпротивление на Pt100', 'Pt100 resistance', r'R = 100 (1 + 0.0039083 t - 0.0000005775 t^2)'),
          st('Напрежение при ток 1 mA', 'Voltage at 1 mA', r'U = 0.001 R'),
        ],
        (s) {
          final g = s.plot(const Rect.fromLTWH(150, 35, 230, 205), 0, 850, 0, 420, x: 't, °C', y: 'R, Ω'), hot = clamp01(s['t'] / 850);
          g.fn(_pt, C.teal, w: 2.4);
          g.fn((t) => 100 + .39083 * t, C.dim, w: 1);
          g.dot(s['t'], s['R'], C.yellow, guides: true, label: fq(s['R'], 'Ω', 4));
          final c = Color.lerp(C.blue, C.red, hot)!;
          s.rect(const Rect.fromLTWH(45, 45, 40, 150), c.withValues(alpha: .25), fill: true, round: 18);
          s.rect(const Rect.fromLTWH(45, 45, 40, 150), C.steel, w: 2, round: 18);
          s.poly([for (var i = 0; i <= 60; i++) Offset(65 + 11 * sin(i * pi / 3), 70 + i * 1.9)], c, w: 2.4);
          s.line(const Offset(57, 195), const Offset(57, 245), C.orange, 2);
          s.line(const Offset(73, 195), const Offset(73, 245), C.orange, 2);
          for (var i = 0; i < 14; i++) {
            final u = (s.t * (.2 + hot) + rnd(i)) % 1;
            s.circle(Offset(30 + rnd(i, 1) * 70 + 4 * sin(s.t * 12 * hot + i), 200 - u * 160), 2, c.withValues(alpha: (1 - u) * .8), fill: true);
          }
          s.mid('Pt100', const Offset(65, 28), bold: true);
        },
        title: const Tx('Платинов датчик Pt100', 'Platinum sensor Pt100'),
      ),
      SceneDemo(
        [
          p('t_1', 'горещ край', 'hot junction', '°C', 400, 0, 1000),
          p('t_0', 'студен край', 'cold junction', '°C', 25, 0, 50),
          p('α', 'коефициент', 'coefficient', 'µV/K', 41, 5, 80, scale: 1e-6),
        ],
        [o('E', 'термоелектродвижещо напрежение', 'thermoelectric voltage', 'V', (v) => v['α'] * (v['t_1'] - v['t_0']))],
        (v) => [
          st(
            'Ефект на Зеебек',
            'Seebeck effect',
            r'E = α (t_1 - t_0)',
            'Измерва се само разликата – студеният край трябва да се знае.',
            'Only the difference is measured – the cold junction must be known.',
          ),
        ],
        (s) {
          final h = clamp01(s['t_1'] / 1000), c = Color.lerp(C.blue, C.red, h)!;
          s.glow(const Offset(60, 130), 30 + 14 * h + 2 * sin(s.t * 9), c, .8);
          s.path(
            Path()
              ..moveTo(60, 130)
              ..cubicTo(130, 60, 200, 60, 260, 100),
            C.green,
            w: 5,
          );
          s.path(
            Path()
              ..moveTo(60, 130)
              ..cubicTo(130, 200, 200, 200, 260, 160),
            C.text,
            w: 5,
          );
          s.ball(const Offset(60, 130), 9, c);
          s.mid(tr('хромел', 'chromel'), const Offset(170, 55), c: C.green);
          s.mid(tr('алумел', 'alumel'), const Offset(170, 205));
          s.mid('${fmt(s['t_1'], 4)} °C', const Offset(60, 85), bold: true, size: 14, c: c);
          s.mid('${fmt(s['t_0'], 3)} °C', const Offset(262, 130), c: C.blue, bold: true);
          needle(s, const Offset(335, 150), 48, s['E'] * 1e3, s['E'].abs() > .05 ? 100 : 50, 'mV');
          s.mid(fq(s['E'], 'V', 3), const Offset(335, 188), c: C.yellow, bold: true, size: 14);
          for (var i = 0; i < 9; i++) {
            final u = (s.t * .25 * (s['E'].abs() * 60 + .02) + i / 9) % 1,
                m =
                    (Path()
                          ..moveTo(60, 130)
                          ..cubicTo(130, 60, 200, 60, 260, 100))
                        .computeMetrics()
                        .first;
            final q = m.getTangentForOffset(m.length * (s['E'] >= 0 ? u : 1 - u))!.position;
            s.circle(q, 2.6, C.bg, fill: true);
          }
          s.caption(tr('Топлият край избутва носителите към студения', 'The hot end pushes carriers towards the cold end'));
        },
        title: const Tx('Термодвойка тип K', 'Type K thermocouple'),
      ),
      dc(
        'Термистор и компаратор',
        'Thermistor and comparator',
        () => _alarm(const El('NTC1', 'ntc', {'R': 10000, 'β': 3950, 'T': 40}), r('R1', 10000)),
        knobs: const ['NTC1.T', 'RP1.k', 'R1.R'],
        steps: (c) => _cmp(c, 'температурата', 'the temperature'),
      ),
      _sensorDemo(SensorKind.temperature),
    ],
  ),
  Entry(
    'sn.humidity',
    Cat.sensors,
    Level.school,
    const Tx('Датчик за влажност', 'Humidity sensor'),
    const Tx(
      'Полимерът между два електрода поглъща водни пари и капацитетът се увеличава.',
      'A polymer between two electrodes absorbs water vapour and the capacitance rises.',
    ),
    formula: r'C = C_0 (1 + k φ)',
    part: 'humidity',
    tags: 'влага капацитивен хигрометър hygrometer capacitive',
    src: ['fraden'],
    cond: const Tx('Линеен модел с дадената чувствителност.', 'Linear model with the given sensitivity.'),
    limits: const Tx('Хистерезисът и влиянието на температурата не се моделират.', 'Hysteresis and temperature effects are not modelled.'),
    uses: const Tx('Метеостанции, климатизация, складове.', 'Weather stations, air conditioning, storage.'),
    demos: [
      SceneDemo(
        [
          p('φ', 'относителна влажност', 'relative humidity', '%', 55, 0, 100, scale: .01),
          p('C_0', 'капацитет при сух въздух', 'dry capacitance', 'pF', 160, 50, 500, scale: 1e-12),
          p('k', 'чувствителност', 'sensitivity', '', .25, .05, .5),
          p('R', 'резистор на осцилатора', 'oscillator resistor', 'kΩ', 100, 10, 1000, scale: 1e3, log: true),
        ],
        [
          o('C', 'капацитет', 'capacitance', 'F', (v) => v['C_0'] * (1 + v['k'] * v['φ'])),
          o('f', 'честота на осцилатора', 'oscillator frequency', 'Hz', (v) => 1 / (2 * log(2) * v['R'] * v['C'])),
        ],
        (v) => [
          st('Капацитет', 'Capacitance', r'C = C_0 (1 + k φ)'),
          st(
            'Честота на осцилатора',
            'Oscillator frequency',
            r'f = \frac{1}{2 \ln2 R C}',
            'Микроконтролерът измерва честотата.',
            'A microcontroller measures the frequency.',
          ),
        ],
        (s) {
          s.rect(const Rect.fromLTWH(45, 175, 200, 14), C.orange, fill: true, round: 3);
          s.rect(const Rect.fromLTWH(45, 115, 200, 60), Color.lerp(const Color(0xFF2B3E57), C.water, s['φ'])!, fill: true);
          for (var i = 0; i < 9; i++) {
            s.rect(Rect.fromLTWH(48.0 + i * 22.4, 103, 15, 12), C.orange, fill: true, round: 2);
          }
          final n = (s['φ'] * 42).round();
          for (var i = 0; i < 42; i++) {
            final inside = i < n, ph = s.t * .5 + rnd(i) * 9;
            final q = inside
                ? Offset(52 + rnd(i, 2) * 186 + 2 * sin(ph * 3), 121 + rnd(i, 3) * 48 + 2 * cos(ph * 2))
                : Offset(40 + (rnd(i, 4) * 210 + ph * 14) % 210, 30 + rnd(i, 5) * 62);
            s.circle(q, 3, C.blue, fill: true);
          }
          s.mid(tr('полимер', 'polymer'), const Offset(145, 205), c: C.dim);
          s.mid('φ = ${fmt(s['φ'] * 100, 3)} %', const Offset(320, 60), c: C.blue, bold: true, size: 16);
          s.mid('C = ${fq(s['C'], 'F', 4)}', const Offset(320, 90), c: C.teal, bold: true, size: 15);
          s.mid('f = ${fq(s['f'], 'Hz', 4)}', const Offset(320, 118), c: C.yellow, bold: true, size: 15);
          final g = s.plot(const Rect.fromLTWH(265, 155, 118, 85), 0, 100, 0, .5, x: 'φ, %', y: 'ΔC/C');
          g.fn((x) => s['k'] * x / 100, C.teal);
          g.dot(s['φ'] * 100, s['k'] * s['φ'], C.yellow);
        },
      ),
      _sensorDemo(SensorKind.humidity),
    ],
  ),
  Entry(
    'sn.pressure',
    Cat.sensors,
    Level.university,
    const Tx('Датчик за налягане', 'Pressure sensor'),
    const Tx(
      'Налягането огъва тънка мембрана. Залепените върху нея резистори се разтягат и мостът дава напрежение.',
      'Pressure bends a thin diaphragm. Resistors on it are strained and the bridge gives a voltage.',
    ),
    formula: r'U_o = U k ε',
    part: 'pressure',
    tags: 'тензорезистор мембрана мост на Уитстън strain gauge bridge diaphragm',
    src: ['fraden', 'aoe:15'],
    cond: const Tx('Малки деформации; кръгла мембрана със закрепен край.', 'Small strains; circular diaphragm with a clamped edge.'),
    limits: const Tx('Влиянието на температурата не се отчита.', 'Temperature effects are neglected.'),
    uses: const Tx('Гуми, барометри, хидравлика, везни.', 'Tyres, barometers, hydraulics, scales.'),
    demos: [
      SceneDemo(
        [
          p('p', 'налягане', 'pressure', 'kPa', 60, 0, 100, scale: 1e3),
          p('a', 'радиус на мембраната', 'diaphragm radius', 'mm', 5, 2, 10, scale: 1e-3),
          p('h', 'дебелина', 'thickness', 'mm', .3, .2, .6, scale: 1e-3),
          p('E', 'модул на Юнг', 'Young’s modulus', 'GPa', 200, 50, 250, scale: 1e9),
          p('k', 'коефициент на датчика', 'gauge factor', '', 2.1, 2, 120, log: true),
          p('U', 'захранване на моста', 'bridge supply', 'V', 5, 1, 10),
        ],
        [
          o('ε', 'деформация в центъра', 'strain at the centre', '', (v) => 3 * v['p'] * sq(v['a']) * (1 - .09) / (8 * v['E'] * sq(v['h']))),
          o('δ', 'относителна промяна на R', 'relative change of R', '', (v) => v['k'] * v['ε']),
          o('U_o', 'изход на моста', 'bridge output', 'V', (v) => v['U'] * v['δ']),
        ],
        (v) => [
          st('Деформация', 'Strain', r'ε = \frac{3 p a^2 (1 - 0.3^2)}{8 E h^2}', 'За коефициент на Поасон 0,3.', 'For Poisson’s ratio 0.3.'),
          st('Промяна на съпротивлението', 'Resistance change', r'δ = k ε'),
          st(
            'Изход на пълен мост',
            'Full-bridge output',
            r'U_o = U δ',
            'Четирите рамена се променят еднакво, но с противоположен знак по двойки.',
            'All four arms change equally, with opposite signs in pairs.',
          ),
        ],
        (s) {
          final d = 34 * s['p'] / 1e5 + 1.2 * sin(s.t * 2) * s['p'] / 1e5;
          double y(double x) => 130 + d * sq(1 - sq(x));
          s.rect(const Rect.fromLTWH(30, 125, 30, 90), C.steel, fill: true);
          s.rect(const Rect.fromLTWH(220, 125, 30, 90), C.steel, fill: true);
          s.poly([for (var i = -20; i <= 20; i++) Offset(140 + 4.0 * i, y(i / 20))], C.text, w: 6);
          s.poly([for (var i = -5; i <= 5; i++) Offset(140 + 4.0 * i, y(i / 20) + 6)], C.orange, w: 4);
          s.poly([for (var i = -19; i <= -14; i++) Offset(140 + 4.0 * i, y(i / 20) - 6)], C.violet, w: 4);
          s.poly([for (var i = 14; i <= 19; i++) Offset(140 + 4.0 * i, y(i / 20) - 6)], C.violet, w: 4);
          for (var i = 0; i < 7; i++) {
            final u = (s.t * .7 + i * .13) % 1;
            s.arrow(Offset(74.0 + i * 22, 40 + 25 * u), Offset(74.0 + i * 22, 40 + 25 * u + 8 + 32 * s['p'] / 1e5), C.blue, w: 2);
          }
          s.mid('p = ${fq(s['p'], 'Pa', 3)}', const Offset(140, 25), c: C.blue, bold: true, size: 14);
          s.mid('ε = ${fq(s['ε'] * 1e6, 'µm/m', 3)}', const Offset(140, 235), c: C.orange, bold: true, size: 13);
          needle(
            s,
            const Offset(330, 130),
            54,
            s['U_o'] * 1e3,
            s['U_o'] < .01
                ? 10
                : s['U_o'] < .1
                ? 100
                : s['U_o'] < 1
                ? 1000
                : 10000,
            'mV',
          );
          s.mid('Uₒ = ${fq(s['U_o'], 'V', 3)}', const Offset(330, 172), c: C.yellow, bold: true, size: 14);
          s.caption(tr('Огъването е увеличено за нагледност', 'The bending is exaggerated for clarity'));
        },
      ),
      dc(
        'Измервателен мост',
        'Measuring bridge',
        () => _bridge(350, 2),
        knobs: const ['R1.R', 'R2.R', 'R3.R', 'R4.R', 'U.U'],
        steps: (c) {
          final v = {
            for (var i = 1; i < 5; i++) 'R_$i': c.p('R$i', 'R'),
            'U': c.p('U', 'U'),
            'U_a': c.p('U', 'U') * c.p('R2', 'R') / (c.p('R1', 'R') + c.p('R2', 'R')),
            'U_b': c.p('U', 'U') * c.p('R4', 'R') / (c.p('R3', 'R') + c.p('R4', 'R')),
          };
          return [
            c.st('Ляв клон', 'Left arm', r'U_a = U \frac{R_2}{R_1 + R_2}', 'V', v),
            c.st('Десен клон', 'Right arm', r'U_b = U \frac{R_4}{R_3 + R_4}', 'V', v),
            c.st(
              'Изход',
              'Output',
              r'U_o = U_a - U_b',
              'V',
              {...v, 'U_o': c.dcAt('V1').u},
              'При ненатоварен датчик мостът е уравновесен и изходът е нула.',
              'With no load the bridge is balanced and the output is zero.',
              2e-3,
            ),
          ];
        },
      ),
      _sensorDemo(SensorKind.pressure),
    ],
  ),
  Entry(
    'sn.magnetic',
    Cat.sensors,
    Level.basic,
    const Tx('Рийд контакт', 'Reed switch'),
    const Tx(
      'Две пружиниращи пластинки в стъклена ампула се привличат, когато се доближи магнит.',
      'Two springy blades in a glass tube attract each other when a magnet comes near.',
    ),
    formula: r'B = \frac{μ_0 m}{2π r^3}',
    part: 'reed',
    tags: 'магнитен датчик хистерезис врата magnetic hysteresis door',
    src: ['fraden', 'up2:12'],
    cond: const Tx('Магнитът се приема за дипол и сочи към датчика.', 'The magnet is treated as a dipole pointing at the sensor.'),
    uses: const Tx('Аларми за врати, велокомпютри, нивомери.', 'Door alarms, bicycle computers, level sensors.'),
    demos: [
      SceneDemo(
        [
          p('m', 'магнитен момент', 'magnetic moment', 'A·m²', .5, .05, 3, log: true),
          p('r_0', 'средно разстояние', 'mean distance', 'mm', 35, 15, 80, scale: 1e-3),
          p('B_1', 'поле за включване', 'operate field', 'mT', 2, .5, 6, scale: 1e-3),
        ],
        [
          o('B', 'поле на това разстояние', 'field at this distance', 'T', (v) => K.mu0 * v['m'] / (2 * pi * pow(v['r_0'], 3))),
          o('B_2', 'поле за изключване', 'release field', 'T', (v) => .5 * v['B_1']),
          o('r_1', 'разстояние за включване', 'operate distance', 'm', (v) => pow(K.mu0 * v['m'] / (2 * pi * v['B_1']), 1 / 3).toDouble()),
        ],
        (v) => [
          st('Поле на магнита', 'Field of the magnet', r'B = \frac{μ_0 m}{2π r_0^3}'),
          st('Разстояние за включване', 'Operate distance', r'r_1 = \root{3}{\frac{μ_0 m}{2π B_1}}'),
          law(
            'Хистерезис',
            'Hysteresis',
            r'B_2 < B_1',
            'Изключва при по-слабо поле, затова контактът не трепти.',
            'It releases at a weaker field, so the contact does not chatter.',
          ),
        ],
        (s) {
          final a = s['r_0'] * .6, r = s['r_0'] + a * cos(s.t * 1.1), dr = -sin(s.t * 1.1), b = K.mu0 * s['m'] / (2 * pi * pow(r, 3));
          // Състоянието с хистерезис следва от посоката на движение.
          final r1 = s['r_1'],
              r2 = pow(K.mu0 * s['m'] / (2 * pi * s['B_2']), 1 / 3).toDouble(),
              lo = s['r_0'] - a,
              on = b >= s['B_1'] || (b > s['B_2'] && dr > 0 && lo <= r1);
          final x = 100 + r * 2000, c = on ? C.green : C.dim;
          s.rect(const Rect.fromLTWH(20, 85, 80, 36), C.water.withValues(alpha: .15), fill: true, round: 18);
          s.rect(const Rect.fromLTWH(20, 85, 80, 36), C.text, w: 1.6, round: 18);
          s.line(const Offset(5, 103), const Offset(24, 103), C.steel, 4);
          s.line(const Offset(24, 103), Offset(70, on ? 103 : 97), C.steel, 4);
          s.line(const Offset(115, 103), const Offset(52, 106), C.steel, 4);
          if (on) s.glow(const Offset(61, 104), 12, C.green);
          s.block(Rect.fromLTWH(x, 88, 25, 30), C.blue, 'S');
          s.block(Rect.fromLTWH(x + 25, 88, 25, 30), C.red, 'N');
          s.dim(Offset(100, 140), Offset(x, 140), fq(r, 'm', 3));
          s.poly(const [Offset(5, 103), Offset(5, 60), Offset(40, 60)], c, w: 2);
          s.poly(const [Offset(115, 103), Offset(115, 60), Offset(80, 60)], c, w: 2);
          s.circle(const Offset(60, 60), 13, on ? C.yellow : C.dim, fill: on, w: 2);
          if (on) s.glow(const Offset(60, 60), 30, C.yellow);
          final top = (K.mu0 * s['m'] / (2 * pi * pow(lo, 3))).clamp(s['B_1'] * 3, s['B_1'] * 8) * 1e3;
          final g = s.plot(const Rect.fromLTWH(60, 175, 310, 70), lo * 1e3, (s['r_0'] + a) * 1e3, 0, top, x: 'r, mm', y: 'B, mT');
          g.fn((q) => K.mu0 * s['m'] / (2 * pi * pow(q / 1e3, 3)) * 1e3, C.blue, w: 2);
          g.hline(s['B_1'] * 1e3, C.green, 'B₁');
          g.hline(s['B_2'] * 1e3, C.orange);
          s.text('B₂', g.at((s['r_0'] + a) * 1e3, s['B_2'] * 1e3) + const Offset(-24, -6), size: 9.5, c: C.orange, align: 1, aux: true);
          if (r2 > 0 && b * 1e3 <= top) g.dot(r * 1e3, b * 1e3, C.yellow);
        },
      ),
      dc(
        'Магнитно управляван контакт',
        'Magnetic switch',
        () => loop(Ser([const El('S1', 'reed'), r('R1', 1000)]), p: const {'U': 5}),
        knobs: const ['S1.x', 'S1.Bon'],
        steps: (c) => [
          c.st(
            'Напрежение на товара',
            'Load voltage',
            'U_L = I R',
            'V',
            {'U_L': c.dcAt('R1').u, 'I': c.dcAt('R1').cur, 'R': c.p('R1', 'R')},
            'При жива симулация контактът отпуска под 60% от прага.',
            'In live mode the contact releases below 60% of the threshold.',
          ),
        ],
      ),
    ],
  ),
  Entry(
    'sn.hall',
    Cat.sensors,
    Level.university,
    const Tx('Датчик на Хол', 'Hall sensor'),
    const Tx(
      'Магнитното поле отклонява токоносителите и между страните на пластинката се появява напрежение.',
      'A magnetic field deflects the carriers and a voltage appears across the plate.',
    ),
    formula: r'U_H = \frac{I B}{n e d}',
    part: 'hall',
    tags: 'ефект на Хол магнитно поле обороти Hall effect rotation',
    src: ['up2:11', 'fraden'],
    cond: const Tx('Един вид токоносители; полето е перпендикулярно.', 'One type of carriers; perpendicular field.'),
    uses: const Tx('Измерване на ток, обороти, положение.', 'Measuring current, speed, position.'),
    demos: [
      SceneDemo(
        [
          p('B', 'магнитно поле', 'magnetic field', 'mT', 80, -200, 200, scale: 1e-3),
          p('I', 'ток', 'current', 'mA', 5, .5, 20, scale: 1e-3),
          p('n', 'концентрация', 'carrier density', '10²² m⁻³', 1, .2, 20, scale: 1e22, log: true),
          p('d', 'дебелина', 'thickness', 'µm', 20, 5, 200, scale: 1e-6, log: true),
        ],
        [
          o('U_H', 'напрежение на Хол', 'Hall voltage', 'V', (v) => v['I'] * v['B'] / (v['n'] * K.e * v['d'])),
          o('S', 'чувствителност', 'sensitivity', 'V/T', (v) => v['I'] / (v['n'] * K.e * v['d'])),
        ],
        (v) => [
          st('Чувствителност', 'Sensitivity', r'S = \frac{I}{n e d}'),
          st('Напрежение на Хол', 'Hall voltage', r'U_H = S B', 'Знакът показва посоката на полето.', 'The sign shows the direction of the field.'),
        ],
        (s) {
          final b = s['B'] / .2;
          s.rect(const Rect.fromLTWH(50, 70, 220, 110), const Color(0xFF223A5C), fill: true, round: 4);
          s.rect(const Rect.fromLTWH(50, 70, 220, 110), C.steel, w: 1.6, round: 4);
          for (var i = 0; i < 6; i++) {
            for (var j = 0; j < 3; j++) {
              final q = Offset(72.0 + i * 36, 88.0 + j * 37), rr = 2 + 6 * b.abs();
              s.circle(q, rr, C.violet.withValues(alpha: .7), w: 1.3);
              if (b > 0) {
                s.circle(q, 1.8, C.violet, fill: true);
              } else if (b < 0) {
                s.line(q + Offset(-rr, -rr) * .65, q + Offset(rr, rr) * .65, C.violet, 1.2);
                s.line(q + Offset(rr, -rr) * .65, q + Offset(-rr, rr) * .65, C.violet, 1.2);
              }
            }
          }
          // Електрони срещу тока (→); при B към нас (z+) силата −v×B е надолу.
          for (var i = 0; i < 30; i++) {
            final u = (s.t * (.05 + s['I'] * 9) + rnd(i)) % 1;
            s.circle(
              Offset(265 - u * 210, (125 + (rnd(i, 1) - .5) * 96 + 28 * b * (1 - exp(-3 * u))).clamp(74, 176).toDouble()),
              2.8,
              C.blue,
              fill: true,
            );
          }
          final k = (b.abs() * 9).round();
          for (var i = 0; i < k; i++) {
            s.mid('+', Offset(62.0 + i * 24, b > 0 ? 62 : 190), c: C.red, bold: true, size: 14);
            s.mid('−', Offset(62.0 + i * 24, b > 0 ? 190 : 62), c: C.blue, bold: true, size: 14);
          }
          s.arrow(const Offset(8, 125), const Offset(46, 125), C.orange, label: 'I');
          s.poly(const [Offset(160, 70), Offset(160, 40), Offset(330, 40), Offset(330, 72)], C.steel, w: 2);
          s.poly(const [Offset(160, 180), Offset(160, 215), Offset(330, 215), Offset(330, 145)], C.steel, w: 2);
          s.circle(const Offset(330, 108), 36, C.text, w: 2);
          s.mid(fq(s['U_H'], 'V', 3), const Offset(330, 108), c: C.yellow, bold: true, size: 15);
          s.caption(b >= 0 ? tr('Полето сочи към нас', 'The field points towards us') : tr('Полето сочи навътре', 'The field points away from us'));
        },
      ),
      SceneDemo(
        [
          p('n', 'обороти', 'speed', 'min⁻¹', 90, 10, 6000, log: true),
          p('z', 'магнити по диска', 'magnets on the disc', '', 4, 1, 12, integer: true),
        ],
        [
          o('f', 'честота на импулсите', 'pulse frequency', 'Hz', (v) => v['n'] * v['z'] / 60),
          o('ω', 'ъглова скорост', 'angular velocity', 'rad/s', (v) => 2 * pi * v['n'] / 60),
        ],
        (v) => [
          st('Импулси в секунда', 'Pulses per second', r'f = \frac{n z}{60}'),
          st('Ъглова скорост', 'Angular velocity', r'ω = \frac{2π n}{60}'),
        ],
        (s) {
          // Анимацията е ограничена до видима скорост.
          final w = min(s['ω'], 6), a = w * s.t, z = s['z'].round();
          const o0 = Offset(120, 130);
          s.circle(o0, 78, const Color(0xFF2A3B4F), fill: true);
          s.circle(o0, 78, C.steel, w: 2);
          for (var i = 0; i < z; i++) {
            final q = a + 2 * pi * i / z;
            s.circle(o0 + Offset(cos(q), sin(q)) * 62, 9, C.red, fill: true);
          }
          s.line(o0, o0 + Offset(cos(a), sin(a)) * 45, C.dim, 2);
          double pul(double q) => cos(q * z) > .72 ? 1 : 0;
          final on = pul(a) == 1;
          s.block(const Rect.fromLTWH(204, 118, 26, 24), on ? C.green : C.steel, 'H');
          if (on) s.glow(const Offset(217, 130), 24, C.green);
          final g = s.plot(const Rect.fromLTWH(250, 90, 135, 80), -3, 0, -.2, 1.3, y: 'u', x: 't');
          g.fn((x) => pul(a + w * x), C.yellow, n: 300, w: 2);
          s.mid('f = ${fq(s['f'], 'Hz', 3)}', const Offset(318, 200), c: C.yellow, bold: true, size: 15);
          if (s['ω'] > 6) s.caption(tr('Въртенето е показано забавено', 'The rotation is shown slowed down'));
        },
        title: const Tx('Измерване на обороти', 'Measuring rotation speed'),
      ),
      _sensorDemo(SensorKind.hall),
    ],
  ),
  Entry(
    'sn.ultrasonic',
    Cat.sensors,
    Level.basic,
    const Tx('Ултразвуков датчик', 'Ultrasonic sensor'),
    const Tx(
      'Изпраща кратък звуков импулс и измерва след колко време се връща ехото.',
      'Sends a short sound pulse and measures how long the echo takes to return.',
    ),
    formula: r'd = \frac{v t}{2}',
    part: 'ultrasonic',
    tags: 'ехо сонар разстояние паркиране echo sonar distance HC-SR04',
    src: ['up1:17', 'fraden'],
    cond: const Tx('Скорост на звука в сух въздух.', 'Speed of sound in dry air.'),
    uses: const Tx('Парктроник, роботи, нивомери.', 'Parking sensors, robots, level meters.'),
    demos: [
      SceneDemo(
        [p('d', 'разстояние', 'distance', 'm', 1.2, .05, 4), p('t_C', 'температура на въздуха', 'air temperature', '°C', 20, -20, 45)],
        [
          o('v', 'скорост на звука', 'speed of sound', 'm/s', (v) => 331.3 * sqrt(1 + v['t_C'] / 273.15)),
          o('t', 'време за отиване и връщане', 'round-trip time', 's', (v) => 2 * v['d'] / v['v']),
          o('d_20', 'отчет, ако приемем 20 °C', 'reading assuming 20 °C', 'm', (v) => 343.2 * v['t'] / 2),
        ],
        (v) => [
          st('Скорост на звука', 'Speed of sound', r'v = 331.3 \sqrt{1 + \frac{t_C}{273.15}}'),
          st('Време за отиване и връщане', 'Round-trip time', r't = \frac{2 d}{v}'),
          st('Разстояние', 'Distance', r'd = \frac{v t}{2}'),
          st('Без поправка за температурата', 'Without temperature correction', r'd_{20} = \frac{343.2 t}{2}'),
        ],
        (s) {
          final x1 = 70 + 70 * s['d'],
              q = s.t * .55 % 1.35,
              back = q > .5,
              u = min(q, 1.0),
              x = back ? x1 - (x1 - 62) * (u - .5) * 2 : 62 + (x1 - 62) * u * 2;
          s.block(const Rect.fromLTWH(18, 70, 28, 100), C.blue);
          s.circle(const Offset(50, 95), 15, C.steel, fill: true);
          s.circle(const Offset(50, 145), 15, C.steel, fill: true);
          s.mid('T', const Offset(50, 95), bold: true);
          s.mid('R', const Offset(50, 145), bold: true);
          s.rect(Rect.fromLTWH(x1, 50, 14, 140), C.orange, fill: true);
          if (q < 1) {
            for (var i = 0; i < 4; i++) {
              final r = back ? (x1 - x) - i * 7 : (x - 62) - i * 7;
              if (r > 3) {
                s.path(
                  Path()..addArc(Rect.fromCircle(center: back ? Offset(x1, 120) : const Offset(62, 95), radius: r), back ? pi - .35 : -.35, .7),
                  (back ? C.yellow : C.teal).withValues(alpha: 1 - i * .22),
                  w: 2.4,
                );
              }
            }
          }
          s.dim(const Offset(62, 210), Offset(x1, 210), fq(s['d'], 'm', 3));
          s.mid('t = ${fq(s['t'] * min(q, 1), 's', 3)}', const Offset(200, 245), c: q >= 1 ? C.green : C.yellow, bold: true, size: 16);
          if (q >= 1) s.glow(const Offset(50, 145), 28, C.green);
        },
      ),
      _sensorDemo(SensorKind.ultrasonic),
    ],
  ),
  Entry(
    'sn.optical',
    Cat.sensors,
    Level.university,
    const Tx('Оптичен датчик с фотодиод', 'Photodiode optical sensor'),
    const Tx(
      'Светлината създава ток във фотодиода, а операционният усилвател го превръща в напрежение.',
      'Light produces a current in the photodiode and an op-amp turns it into a voltage.',
    ),
    formula: r'U_o = I_p R_F',
    part: 'optical',
    tags: 'трансимпедансен усилвател photodiode transimpedance',
    src: ['sedra', 'aoe:8'],
    cond: const Tx(
      'Фотодиод без напрежение върху него; токът е пропорционален на светлината.',
      'Zero-bias photodiode; the current is proportional to the light.',
    ),
    limits: const Tx('Изходът се ограничава от захранването на усилвателя.', 'The output is limited by the amplifier supply.'),
    uses: const Tx('Дистанционни, оптични връзки, медицина.', 'Remote controls, optical links, medicine.'),
    demos: [
      dc(
        'Преобразувател ток–напрежение',
        'Current-to-voltage converter',
        () => _transimpedance(1, 1e6),
        knobs: const ['PD1.Ee', 'RF.R'],
        steps: (c) {
          final i = c.dcAt('RF').cur, u = -c.dcAt('V1').u, v = {'I_p': i, 'R_F': c.p('RF', 'R')};
          return [
            say('Фототок', 'Photocurrent', null, 'Фотодиодът дава ${fq(i, 'A', 3)}.', 'The photodiode gives ${fq(i, 'A', 3)}.'),
            if ((u.abs() - i.abs() * c.p('RF', 'R')).abs() < .01 * u.abs() + 1e-3)
              law(
                'Изходно напрежение',
                'Output voltage',
                r'U_o = I_p R_F',
                '${fq(v['I_p']!.abs(), 'A', 3)} · ${fq(v['R_F']!, 'Ω', 3)} = ${fq(u.abs(), 'V', 3)}',
                '${fq(v['I_p']!.abs(), 'A', 3)} · ${fq(v['R_F']!, 'Ω', 3)} = ${fq(u.abs(), 'V', 3)}',
              )
            else
              say('Насищане', 'Saturation', null, 'Изходът достигна захранването.', 'The output has reached the supply.'),
          ];
        },
      ),
      _sensorDemo(SensorKind.optical),
    ],
  ),
  Entry(
    'sn.light',
    Cat.sensors,
    Level.basic,
    const Tx('Датчик за светлина', 'Light sensor'),
    const Tx(
      'Фоторезисторът намалява съпротивлението си на светло. Компараторът включва лампата, когато се стъмни.',
      'A photoresistor lowers its resistance in light. A comparator switches the lamp on when it gets dark.',
    ),
    formula: r'U_x = U \frac{R_{LDR}}{R_1 + R_{LDR}}',
    part: 'light',
    tags: 'нощна лампа фоторезистор LDR night light dusk',
    src: ['fraden', 'aoe:4'],
    cond: const Tx('Статичен режим.', 'Static conditions.'),
    uses: const Tx('Улично осветление, екрани на телефони.', 'Street lighting, phone screens.'),
    demos: [
      dc(
        'Автоматична нощна лампа',
        'Automatic night lamp',
        () => _alarm(r('R1', 10000), const El('LDR1', 'ldr', {'E': 5})),
        knobs: const ['LDR1.E', 'RP1.k', 'R1.R'],
        steps: (c) => _cmp(c, 'тъмнината', 'the darkness'),
      ),
      dc(
        'Делител с фоторезистор',
        'Photoresistor divider',
        () => _sense(r('R1', 10000), const El('LDR1', 'ldr', {'E': 100})),
        knobs: const ['LDR1.E', 'R1.R'],
        steps: (c) => _divSteps(c, 'LDR1', 'Съпротивление при тази светлина', 'Resistance at this light level'),
      ),
      _sensorDemo(SensorKind.light),
    ],
  ),
  Entry(
    'sn.infrared',
    Cat.sensors,
    Level.school,
    const Tx('Инфрачервен термометър', 'Infrared thermometer'),
    const Tx(
      'Всяко тяло излъчва топлинно. Датчикът измерва излъчването и изчислява температурата без допир.',
      'Every body emits thermal radiation. The sensor measures it and calculates the temperature without contact.',
    ),
    formula: r'q = ε σ (T^4 - T_a^4)',
    part: 'infrared',
    tags: 'безконтактен термометър излъчване emissivity thermopile non-contact',
    src: ['up2:1', 'fraden'],
    cond: const Tx('Сиво тяло, което изпълва цялото зрително поле.', 'A grey body filling the whole field of view.'),
    limits: const Tx('Поглъщането във въздуха не се отчита.', 'Absorption in air is neglected.'),
    uses: const Tx('Медицина, готварство, поддръжка.', 'Medicine, cooking, maintenance.'),
    demos: [
      SceneDemo(
        [
          p('t', 'температура на тялото', 'body temperature', '°C', 37, -20, 300),
          p('t_a', 'температура на датчика', 'sensor temperature', '°C', 22, 0, 45),
          p('ε', 'излъчвателна способност', 'emissivity', '', .95, .1, 1),
          p('ε_s', 'настройка на уреда', 'device setting', '', .95, .3, 1),
        ],
        [
          o('T', 'абсолютна температура', 'absolute temperature', 'K', (v) => v['t'] + 273.15),
          o('T_a', 'температура на датчика', 'sensor temperature', 'K', (v) => v['t_a'] + 273.15, show: false),
          o('q', 'приет поток', 'received flux', 'W/m²', (v) => v['ε'] * K.sigma * (pow(v['T'], 4) - pow(v['T_a'], 4))),
          o('T_m', 'показание', 'reading', 'K', (v) => pow(max(0, v['q'] / (v['ε_s'] * K.sigma) + pow(v['T_a'], 4)), .25).toDouble()),
          o('t_m', 'показание', 'reading', '°C', (v) => v['T_m'] - 273.15),
        ],
        (v) => [
          st('Поток към датчика', 'Flux to the sensor', r'q = ε σ (T^4 - T_a^4)'),
          st(
            'Изчислена температура',
            'Calculated temperature',
            r'T_m = \root{4}{\frac{q}{ε_s σ} + T_a^4}',
            'Грешна настройка на излъчвателната способност дава грешен резултат.',
            'A wrong emissivity setting gives a wrong result.',
          ),
          st('В градуси', 'In degrees', r't_m = T_m - 273.15'),
        ],
        (s) {
          final c = Color.lerp(C.blue, C.red, clamp01((s['t'] + 20) / 200))!;
          s.ball(const Offset(75, 125), 48, c, '${fmt(s['t'], 3)} °C');
          final n = 3 + (clamp01(s['q'].abs() / 1500) * 7).round(), out = s['q'] >= 0;
          for (var i = 0; i < n; i++) {
            final y = 125 + (i - (n - 1) / 2) * 11, u = (s.t * .6 + i * .37) % 1, x = out ? 130 + u * 110 : 240 - u * 110;
            s.poly(wave(x, x + 34, y, 3.5, .5, s.t * 7), c.withValues(alpha: .9), w: 1.8);
          }
          s.rect(const Rect.fromLTWH(280, 85, 100, 50), C.steel, fill: true, round: 10);
          s.poly(const [Offset(325, 130), Offset(365, 130), Offset(378, 215), Offset(345, 215)], C.steel, fill: true, close: true);
          s.rect(const Rect.fromLTWH(268, 97, 14, 28), C.dim, fill: true, round: 3);
          s.rect(const Rect.fromLTWH(292, 92, 76, 34), const Color(0xFFB9CDB4), fill: true, round: 4);
          s.mid('${s['t_m'].toStringAsFixed(1)} °C', const Offset(330, 109), size: 15, c: const Color(0xFF11201A), bold: true);
          final d = s['t_m'] - s['t'];
          s.mid('Δt = ${fmt(d.abs() < .05 ? 0 : d, 3)} °C', const Offset(330, 245), c: d.abs() < 1 ? C.green : C.red, bold: true, size: 14);
        },
      ),
      _sensorDemo(SensorKind.infrared),
    ],
  ),
  Entry(
    'sn.accelerometer',
    Cat.sensors,
    Level.university,
    const Tx('Акселерометър', 'Accelerometer'),
    const Tx(
      'Малка маса върху пружини изостава при ускорение. Отместването променя капацитета между гребени.',
      'A tiny mass on springs lags behind during acceleration. The displacement changes the capacitance between combs.',
    ),
    formula: r'x = \frac{m a}{k}',
    part: 'accelerometer',
    tags: 'MEMS ускорение наклон телефон tilt phone proof mass',
    src: ['fraden', 'up1:5'],
    cond: const Tx('Честоти, много под собствената честота на датчика.', 'Frequencies far below the natural frequency.'),
    uses: const Tx('Телефони, въздушни възглавници, дронове.', 'Phones, airbags, drones.'),
    demos: [
      SceneDemo(
        [
          p('a', 'ускорение', 'acceleration', 'm/s²', 9.81, -40, 40),
          p('f_0', 'собствена честота', 'natural frequency', 'kHz', 3, 1, 10, scale: 1e3),
          p('g_0', 'разстояние между гребените', 'comb gap', 'µm', 2, 1, 5, scale: 1e-6),
          p('C_0', 'капацитет в покой', 'rest capacitance', 'fF', 100, 20, 500, scale: 1e-15),
        ],
        [
          o('ω_0', 'собствена кръгова честота', 'natural angular frequency', 'rad/s', (v) => 2 * pi * v['f_0']),
          o('x', 'отместване', 'displacement', 'm', (v) => v['a'] / sq(v['ω_0'])),
          o('ΔC', 'разлика в капацитетите', 'capacitance difference', 'F', (v) => 2 * v['C_0'] * v['x'] / v['g_0']),
        ],
        (v) => [
          st('Собствена честота', 'Natural frequency', r'ω_0 = 2π f_0'),
          st('Отместване', 'Displacement', r'x = \frac{a}{ω_0^2}', 'Защото k/m = ω₀².', 'Because k/m = ω₀².'),
          st(
            'Разлика в капацитетите',
            'Capacitance difference',
            r'ΔC = \frac{2 C_0 x}{g_0}',
            'За малки отмествания спрямо процепа.',
            'For displacements small compared with the gap.',
          ),
        ],
        (s) {
          final a = s['a'], dx = -26 * a / 40 * (1 - exp(-3 * (s.t % 6)) * cos(9 * (s.t % 6)));
          s.rect(const Rect.fromLTWH(35, 45, 330, 160), C.steel, w: 3, round: 6);
          for (final y in [75.0, 175.0]) {
            s.spring(Offset(38, y), Offset(130 + dx, y), C.dim, 9, 6);
            s.spring(Offset(270 + dx, y), Offset(362, y), C.dim, 9, 6);
          }
          s.block(Rect.fromLTWH(130 + dx, 60, 140, 130), C.teal, 'm');
          for (var i = 0; i < 4; i++) {
            final x = 145.0 + i * 36;
            s.line(Offset(x + dx, 190), Offset(x + dx, 228), C.teal, 5);
            s.line(Offset(x - 9, 250), Offset(x - 9, 212), C.orange, 3);
            s.line(Offset(x + 9, 250), Offset(x + 9, 212), C.violet, 3);
          }
          s.arrow(const Offset(200, 25), Offset(200 + a * 3.4, 25), C.yellow, label: 'a');
          s.mid('x = ${fq(s['x'], 'm', 3)}', const Offset(75, 265), c: C.teal, bold: true, size: 13);
          s.mid('ΔC = ${fq(s['ΔC'], 'F', 3)}', const Offset(320, 265), c: C.yellow, bold: true, size: 13);
          s.caption(tr('Отместването е силно увеличено', 'The displacement is strongly exaggerated'));
        },
      ),
      SceneDemo(
        [ang('α', 'наклон', 'tilt', 30, -80, 80)],
        [
          o('g', 'земно ускорение', 'gravity', 'm/s²', (v) => K.g),
          o('a_x', 'отчет по x', 'x reading', 'm/s²', (v) => v['g'] * sin(v['α'])),
          o('a_z', 'отчет по z', 'z reading', 'm/s²', (v) => v['g'] * cos(v['α'])),
          o('β', 'изчислен наклон', 'calculated tilt', 'rad', (v) => atan2(v['a_x'], v['a_z'])),
        ],
        (v) => [
          st('Проекция по екрана', 'Component along the screen', r'a_x = g \sin α'),
          st('Проекция през екрана', 'Component through the screen', r'a_z = g \cos α'),
          law('Наклон', 'Tilt', r'β = \t{arctg}\frac{a_x}{a_z}', 'β = ${fmt(deg(v['β']), 3)}°', 'β = ${fmt(deg(v['β']), 3)}°'),
        ],
        (s) {
          final a = s['α'] + .02 * sin(s.t * 2);
          const o0 = Offset(200, 135);
          Offset q(double x, double y) => o0 + Offset(x * cos(a) - y * sin(a), x * sin(a) + y * cos(a));
          s.line(const Offset(60, 135), const Offset(340, 135), C.line, 1, true);
          s.poly([q(-95, -9), q(95, -9), q(95, 9), q(-95, 9)], C.steel, fill: true, close: true);
          s.poly([q(-90, -9), q(90, -9), q(90, -5), q(-90, -5)], C.teal, fill: true, close: true);
          s.arrow(o0, o0 + const Offset(0, 100), C.red, label: 'g');
          s.arrow(o0, q(100 * sin(a), 0), C.yellow, label: 'aₓ');
          s.arrow(o0, q(0, 100 * cos(a)), C.blue, label: 'a_z');
          s.angle(o0, 60, 0, a, 'α');
        },
        title: const Tx('Наклон на телефона', 'Phone tilt'),
      ),
      _sensorDemo(SensorKind.accelerometer),
    ],
  ),
  Entry(
    'sn.gyroscope',
    Cat.sensors,
    Level.university,
    const Tx('MEMS жироскоп', 'MEMS gyroscope'),
    const Tx(
      'Маса трепти в една посока. При въртене силата на Кориолис я отклонява встрани и отклонението показва скоростта на въртене.',
      'A mass vibrates in one direction. During rotation the Coriolis force deflects it sideways and the deflection shows the rotation rate.',
    ),
    formula: r'a_C = 2 Ω v',
    part: 'gyroscope',
    tags: 'Кориолис въртене стабилизация Coriolis rotation rate',
    src: ['fraden', 'up1:6'],
    cond: const Tx(
      'Скоростта на въртене е много по-малка от честотата на трептене.',
      'The rotation rate is much lower than the vibration frequency.',
    ),
    uses: const Tx('Телефони, дронове, стабилизация на камери.', 'Phones, drones, camera stabilisation.'),
    demos: [
      SceneDemo(
        [
          p('Ω', 'скорост на въртене', 'rotation rate', '°/s', 100, -500, 500, scale: pi / 180),
          p('x_m', 'амплитуда на трептене', 'drive amplitude', 'µm', 5, 1, 15, scale: 1e-6),
          p('f_d', 'честота на трептене', 'drive frequency', 'kHz', 20, 5, 40, scale: 1e3),
        ],
        [
          o('v_m', 'най-голяма скорост', 'maximum speed', 'm/s', (v) => 2 * pi * v['f_d'] * v['x_m']),
          o('a_C', 'ускорение на Кориолис', 'Coriolis acceleration', 'm/s²', (v) => 2 * v['Ω'] * v['v_m']),
        ],
        (v) => [
          st('Най-голяма скорост', 'Maximum speed', r'v_m = 2π f_d x_m'),
          st(
            'Ускорение на Кориолис',
            'Coriolis acceleration',
            r'a_C = 2 Ω v_m',
            'Без въртене няма странично отклонение.',
            'Without rotation there is no sideways deflection.',
          ),
        ],
        (s) {
          final w = s['Ω'] / (500 * pi / 180), ph = s.t * 4, x = 45 * sin(ph), v = cos(ph), y = -22 * w * v;
          const o0 = Offset(150, 130);
          s.circle(o0, 112, C.line, w: 1.2);
          final a0 = s.t * w * 2;
          s.path(Path()..addArc(Rect.fromCircle(center: o0, radius: 112), a0, 1.1 * (w < 0 ? -1 : 1)), C.violet, w: 4);
          s.rect(Rect.fromCenter(center: o0, width: 170, height: 130), C.steel, w: 3, round: 6);
          s.spring(const Offset(67, 130), Offset(o0.dx + x - 24, o0.dy + y), C.dim, 6, 5);
          s.spring(Offset(o0.dx + x + 24, o0.dy + y), const Offset(233, 130), C.dim, 6, 5);
          s.block(Rect.fromCenter(center: o0 + Offset(x, y), width: 48, height: 48), C.teal);
          // Въртене по екрана обратно на часовника при Ω > 0: a = −2Ω×v.
          if (v.abs() > .1) s.arrow(o0 + Offset(x, y - 32), o0 + Offset(x + 38 * v, y - 32), C.blue, label: 'v');
          if ((w * v).abs() > .05) s.arrow(o0 + Offset(x, y), o0 + Offset(x, y + 60 * w * v), C.yellow, label: 'a_C');
          final g = s.plot(const Rect.fromLTWH(285, 60, 100, 120), 0, 2, -1.1, 1.1, x: 't');
          g.fn((q) => cos(2 * pi * q), C.blue, w: 1.4);
          g.fn((q) => w * cos(2 * pi * q), C.yellow, w: 2.2);
          g.dot(ph / (2 * pi) % 2, w * v, C.yellow);
          s.mid(fq(s['a_C'].abs(), 'm/s²', 3), const Offset(335, 215), c: C.yellow, bold: true, size: 14);
          s.caption(tr('Трептенето и отклонението са забавени и увеличени', 'The vibration and deflection are slowed down and exaggerated'));
        },
      ),
      _sensorDemo(SensorKind.gyroscope),
    ],
  ),
  Entry(
    'sn.motion',
    Cat.sensors,
    Level.school,
    const Tx('Датчик за движение (PIR)', 'Motion sensor (PIR)'),
    const Tx(
      'Леща разделя пространството на зони. Топло тяло, което минава от зона в зона, променя сигнала от два противоположно свързани елемента.',
      'A lens divides the space into zones. A warm body moving between zones changes the signal of two oppositely connected elements.',
    ),
    formula: r'f = \frac{v}{2 d θ}',
    part: 'motion',
    tags: 'пироелектричен Френелова леща аларма pyroelectric Fresnel alarm',
    src: ['fraden'],
    cond: const Tx(
      'Качествен модел: сигналът следва разликата в осветеността на двата елемента.',
      'Qualitative model: the signal follows the difference in exposure of the two elements.',
    ),
    limits: const Tx(
      'Амплитудата е относителна, не е калибрирана към реален датчик.',
      'The amplitude is relative and not calibrated to a real sensor.',
    ),
    uses: const Tx('Осветление, аларми.', 'Lighting, alarms.'),
    demos: [
      SceneDemo(
        [
          p('v', 'скорост на човека', 'walking speed', 'm/s', 1.2, 0, 3),
          p('d', 'разстояние', 'distance', 'm', 4, 1.5, 10),
          ang('θ', 'ъгъл на една зона', 'zone angle', 8, 4, 16),
          p('t', 'температура на тялото', 'body temperature', '°C', 34, 10, 40),
          p('t_a', 'температура на фона', 'background temperature', '°C', 20, 0, 40),
        ],
        [
          o('L', 'ширина на зоната', 'zone width', 'm', (v) => v['d'] * v['θ']),
          o('f', 'честота на сигнала', 'signal frequency', 'Hz', (v) => v['v'] / (2 * v['L'])),
          o('Δq', 'разлика в излъчването', 'radiation difference', 'W/m²', (v) => K.sigma * (pow(v['t'] + 273.15, 4) - pow(v['t_a'] + 273.15, 4))),
        ],
        (v) => [
          st('Ширина на зоната', 'Zone width', r'L = d θ', 'Ъгълът е в радиани.', 'The angle is in radians.'),
          st(
            'Честота на сигнала',
            'Signal frequency',
            r'f = \frac{v}{2 L}',
            'За една положителна и една отрицателна зона.',
            'For one positive and one negative zone.',
          ),
          st(
            'Разлика в излъчването',
            'Radiation difference',
            r'Δq = σ ((t + 273.15)^4 - (t_a + 273.15)^4)',
            'Без разлика в температурите или без движение няма сигнал.',
            'Without a temperature difference or motion there is no signal.',
          ),
        ],
        (s) {
          const o0 = Offset(200, 30);
          final n = 9, sp = 22.0, k = clamp01(s['Δq'].abs() / 90) * (s['Δq'] < 0 ? -1 : 1);
          double xm(double t) => ((s['v'] * t / s['L'] * sp + sp * 1.2) % (n * sp)) - n * sp / 2;
          double sig(double t) => s['v'] == 0 ? 0 : k * sin(pi * (xm(t) + n * sp / 2) / sp);
          for (var i = 0; i < n; i++) {
            final a = (i - n / 2) * sp * 1.6, b = a + sp * 1.6;
            s.poly([o0, o0 + Offset(a, 135), o0 + Offset(b, 135)], (i.isEven ? C.red : C.blue).withValues(alpha: .28), fill: true, close: true);
          }
          s.block(Rect.fromCenter(center: o0, width: 34, height: 18), C.steel, 'PIR');
          final x = 200 + xm(s.t) * 1.6;
          final c = Color.lerp(C.blue, C.red, clamp01((s['t'] - 5) / 32))!;
          s.circle(Offset(x, 118), 8, c, fill: true);
          s.line(Offset(x, 126), Offset(x, 148), c, 6);
          final st0 = s['v'] == 0 ? 0.0 : 7 * sin(s.t * 6);
          s.line(Offset(x, 148), Offset(x + st0, 166), c, 4);
          s.line(Offset(x, 148), Offset(x - st0, 166), c, 4);
          final g = s.plot(const Rect.fromLTWH(40, 185, 270, 62), -4, 0, -1.2, 1.2, x: 't', y: 'u');
          g.fn((q) => sig(max(0, s.t + q)), C.yellow, w: 2, n: 300);
          g.hline(.35, C.dim);
          g.hline(-.35, C.dim);
          var on = false;
          for (var i = 0; i < 30; i++) {
            if (sig(max(0, s.t - i * .05)).abs() > .35) on = true;
          }
          s.circle(const Offset(350, 215), 16, on ? C.yellow : C.dim, fill: on, w: 2);
          if (on) s.glow(const Offset(350, 215), 34, C.yellow);
        },
      ),
      _sensorDemo(SensorKind.motion),
    ],
  ),
  Entry(
    'sn.touch',
    Cat.sensors,
    Level.school,
    const Tx('Датчик за допир', 'Touch sensor'),
    const Tx(
      'Пръстът добавя малък капацитет към електрода. Времето за зареждане се увеличава и микроконтролерът усеща допира.',
      'A finger adds a small capacitance to the electrode. The charging time grows and the microcontroller detects the touch.',
    ),
    formula: r't = R C \ln\frac{U}{U - U_p}',
    part: 'touch',
    tags: 'капацитивен бутон сензорен екран touchscreen capacitive button',
    src: ['fraden', 'aoe:1'],
    cond: const Tx(
      'Зареждане през резистор; пръстът е свързан със земята чрез тялото.',
      'Charging through a resistor; the finger is grounded through the body.',
    ),
    uses: const Tx('Телефони, котлони, бутони.', 'Phones, hobs, buttons.'),
    demos: [
      tran(
        'Зареждане на електрода',
        'Charging the electrode',
        () => loop(
          Ser([
            r('R1', 1e6),
            Par([
              const El('C1', 'capacitor', {'C': 10e-12}),
              Ser([
                const El('S1', 'tswitch', {'t0': 1e-4, 'on': 0}),
                const El('CF', 'capacitor', {'C': 10e-12}),
              ]),
            ]),
          ]),
          type: 'pulse',
          p: const {'U': 5, 'f': 10000, 'D': .5},
        ),
        (q) => 2e-4,
        (c) {
          final u = c.p('U', 'U'),
              a = c.p('C1', 'C'),
              b = c.p('CF', 'C'),
              rr = c.p('R1', 'R'),
              v = {'U': u, 'R': rr, 'C_1': a, 'C_F': b, 't_0': rr * a * log(2), 't_1': rr * (a + b) * log(2)};
          return [
            c.st(
              'Без допир',
              'Without touch',
              r't_0 = R C_1 \ln2',
              's',
              v,
              'Време за достигане на половината напрежение.',
              'Time to reach half the voltage.',
            ),
            c.st('С допир', 'With touch', r't_1 = R (C_1 + C_F) \ln2', 's', v),
            say(
              'Решение',
              'Decision',
              null,
              'Разликата ${fq(v['t_1']! - v['t_0']!, 's', 3)} показва допир.',
              'The difference ${fq(v['t_1']! - v['t_0']!, 's', 3)} indicates a touch.',
            ),
          ];
        },
        knobs: const ['CF.C', 'C1.C', 'R1.R'],
        probes: const [Probe.u('U'), Probe.u('C1')],
        note: const Tx('Ключът S1 изобразява допира с пръст.', 'Switch S1 represents the touch of a finger.'),
      ),
      SceneDemo(
        [
          p('h', 'дебелина на стъклото', 'glass thickness', 'mm', .7, .2, 4, scale: 1e-3),
          p('S', 'площ на допира', 'touch area', 'mm²', 60, 10, 120, scale: 1e-6),
          p('ε_r', 'диелектрична проницаемост', 'relative permittivity', '', 7, 2, 10),
        ],
        [o('C_F', 'капацитет на пръста', 'finger capacitance', 'F', (v) => K.eps0 * v['ε_r'] * v['S'] / v['h'])],
        (v) => [
          st(
            'Капацитет през стъклото',
            'Capacitance through the glass',
            r'C_F = \frac{ε_0 ε_r S}{h}',
            'По-дебелото стъкло намалява чувствителността.',
            'Thicker glass reduces the sensitivity.',
          ),
        ],
        (s) {
          final u = .5 + .5 * sin(s.t * 1.2),
              hh = 12 + s['h'] * 1e4,
              w = 40 + s['S'] * 1e6,
              y = 175 - hh,
              d = 46 * (1 - smooth(.35, .75, u)),
              on = d < 1;
          s.rect(Rect.fromLTWH(40, y, 320, hh), C.water.withValues(alpha: .3), fill: true);
          s.rect(Rect.fromLTWH(40, y, 320, hh), C.water, w: 1.2);
          s.rect(const Rect.fromLTWH(110, 175, 180, 9), C.orange, fill: true, round: 2);
          s.rect(Rect.fromLTWH(200 - w / 2, y - d - 150, w, 150), const Color(0xFFE5B08A), fill: true, round: w * .45);
          if (on) {
            for (var i = 0; i < 7; i++) {
              final x = 200 + (i - 3) * w / 7.5;
              s.line(Offset(x, y), Offset(x, 175), C.yellow, 1.6);
              s.circle(Offset(x, y + hh * ((s.t + i * .3) % 1)), 2.4, C.yellow, fill: true);
            }
            s.glow(const Offset(200, 182), 34, C.yellow, .5);
          }
          s.mid('C_F = ${fq(on ? s['C_F'] : 0, 'F', 3)}', const Offset(200, 225), c: on ? C.green : C.dim, bold: true, size: 17);
          s.mid(on ? tr('допир', 'touch') : tr('няма допир', 'no touch'), const Offset(200, 252), c: on ? C.green : C.dim);
        },
        title: const Tx('Сензорен екран', 'Touchscreen'),
      ),
      _sensorDemo(SensorKind.touch),
    ],
  ),
];

Schematic _sense(El top, El bot) => Schematic()
  ..add('U', 'vdc', 2, 7, rot: 1, p: const {'U': 5})
  ..add(top.id, top.type, 9, 4, rot: 1, p: top.p)
  ..add(bot.id, bot.type, 9, 10, rot: 1, p: bot.p)
  ..add('V1', 'voltmeter', 16, 10, rot: 1)
  ..wire('2,5 2,1 9,1 9,2')
  ..wire('9,6 9,7')
  ..wire('9,7 9,8')
  ..wire('9,7 16,7 16,8')
  ..wire('9,12 9,13')
  ..wire('2,9 2,13 9,13')
  ..wire('9,13 16,13 16,12');

List<CalcStep> _cmp(CircuitCtx c, String bg, String en) {
  final a = c.dcAt('DA1').v[0], b = c.dcAt('DA1').v[1], on = c.dcAt('HL1').cur > 1e-4;
  return [
    say('Напрежение от датчика', 'Sensor voltage', null, 'U₊ = ${fq(a, 'V', 3)}', 'U₊ = ${fq(a, 'V', 3)}'),
    say('Праг от потенциометъра', 'Threshold from the potentiometer', null, 'U₋ = ${fq(b, 'V', 3)}', 'U₋ = ${fq(b, 'V', 3)}'),
    say(
      'Решение',
      'Decision',
      r'U_+ > U_- ⇒ \t{1}',
      on ? 'Прагът е надхвърлен – светодиодът свети, защото $bg е достатъчна.' : 'Прагът не е достигнат – светодиодът е изключен.',
      on ? 'The threshold is exceeded – the LED is on because of $en.' : 'The threshold is not reached – the LED is off.',
    ),
  ];
}

CircuitDemo _sensorDemo(SensorKind k) {
  Schematic build() => Schematic()
    ..add('U', 'vdc', 0, 4, rot: 1, p: {'U': 5})
    ..add('S1', k.name, 8, 4)
    ..add('R1', 'resistor', 14, 7, rot: 1, p: {'R': 10000})
    ..wire('0,2 0,0 6,0 6,2')
    ..wire('0,6 0,10 6,10')
    ..wire('6,6 6,10')
    ..wire('6,10 14,10 14,9')
    ..wire('10,4 14,4 14,5');
  final transfer = switch (k) {
    SensorKind.temperature => 'k = (T[°C]+50)/500',
    SensorKind.humidity => 'k = 0.1 + 0.008 RH[%]',
    SensorKind.pressure => 'k = 0.1 + 0.004 p[kPa]',
    SensorKind.hall => 'k = 0.5 + 4 B[T]',
    SensorKind.ultrasonic => 'k = (2d / (331.3+0.606 T[°C])) / 25 ms',
    SensorKind.optical => 'k = 0.5 P[mW]',
    SensorKind.light => 'k = ln(1+E[lx])/ln(10001)',
    SensorKind.infrared => 'k = 0.5 + 0.2 ε ((T/300 K)⁴ − (Ta/300 K)⁴)',
    SensorKind.accelerometer => 'k = 0.5 + 0.1 a/g',
    SensorKind.gyroscope => 'k = 0.5 + ω/(720 °/s)',
    SensorKind.motion => 'k = 0.5 + 0.45 Δ sin(πvt/w)',
    SensorKind.touch => 'k = 1 (ΔC ≥ Cth), 0 (ΔC < Cth)',
  };
  List<CalcStep> steps(CircuitCtx c) {
    final d = c.run == null ? c.dcAt('S1') : c.at('S1', .25);
    return [
      c.st(
        'Изход с товар',
        'Loaded output',
        r'U_L = k U R / (R + R_o)',
        'V',
        {'U_L': d.v[2] - d.v[1], 'k': k.fraction(d.p, d.t), 'U': c.p('U', 'U'), 'R': c.p('R1', 'R'), 'R_o': d.p['Ro']!},
        '$transfer. Учебен преобразувател с нормализиран изход 0…1. При PIR показанието е за t = 0,25 s.',
        '$transfer. Educational transducer with normalized output limited to 0…1. The PIR reading is at t = 0.25 s.',
      ),
    ];
  }

  const knobs = ['S1.x', 'R1.R', 'U.U'];
  if (k == SensorKind.motion) return tran('Изход при движение', 'Motion output', build, (q) => 2, steps, knobs: knobs, probes: const [Probe.u('R1')]);
  return dc('Преобразувател с товар', 'Loaded transducer', build, knobs: knobs, steps: steps);
}
