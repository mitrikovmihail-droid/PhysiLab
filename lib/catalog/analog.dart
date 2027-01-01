import 'dart:math' show ln2;

import 'kit.dart';

const _ideal = Tx(
  'Усилване без обратна връзка 10⁵, изходът се ограничава близо до захранването.',
  'Open-loop gain 10⁵, the output is limited near the supply.',
);
const _gbw = Tx('Честотната лента и скоростта на нарастване не се моделират.', 'Bandwidth and slew rate are not modelled.');
const _oaSrc = ['sedra', 'aoe:4'];
const _load = {'R': 10000.0};

/// Инвертиращо включване: [zin] към „−“, [zf] – обратна връзка.
Schematic _inv(
  El zin,
  El zf, {
  String src = 'vdc',
  Map<String, double> u = const {'U': 1},
  El? second,
  Map<String, double> u2 = const {'U': 2},
  bool load = true,
}) {
  final s = Schematic()
    ..add('U1', src, 1, 7, rot: 1, p: u)
    ..add('GND1', 'gnd', 1, 10)
    ..add(zin.id, zin.type, 5, 5, p: zin.p)
    ..add('DA1', 'opamp', 12, 6)
    ..add(zf.id, zf.type, 12, 2, p: zf.p)
    ..wire('1,5 3,5')
    ..wire('1,9 1,10')
    ..wire('7,5 8,5')
    ..wire('8,5 9,5')
    ..wire('8,5 8,2 10,2')
    ..wire('14,2 16,2 16,6')
    ..wire('15,6 16,6')
    ..wire('9,7 9,9')
    ..add('GND2', 'gnd', 9, 9);
  if (second != null) {
    s
      ..add('U2', src, 2, 14, rot: 1, p: u2)
      ..add('GND4', 'gnd', 2, 17)
      ..add(second.id, second.type, 5, 12, p: second.p)
      ..wire('2,16 2,17')
      ..wire('2,12 3,12')
      ..wire('7,12 7,5');
  }
  if (load) {
    s
      ..add('RL', 'resistor', 19, 8, rot: 1, p: _load)
      ..add('GND3', 'gnd', 19, 11)
      ..wire('16,6 19,6')
      ..wire('19,10 19,11');
  }
  return s;
}

/// Неинвертиращо включване; без делител – повторител.
Schematic _non(double? r1, double? r2, {String src = 'vdc', Map<String, double> u = const {'U': 1}, double rl = 10000}) {
  final s = Schematic()
    ..add('U1', src, 2, 9, rot: 1, p: u)
    ..add('GND1', 'gnd', 2, 12)
    ..add('DA1', 'opamp', 12, 6)
    ..add('RL', 'resistor', 19, 8, rot: 1, p: {'R': rl})
    ..add('GND3', 'gnd', 19, 11)
    ..wire('2,7 9,7')
    ..wire('2,11 2,12')
    ..wire('15,6 16,6')
    ..wire('16,6 19,6')
    ..wire('19,10 19,11');
  if (r1 == null) return s..wire('9,5 8,5 8,2 16,2 16,6');
  return s
    ..add('R1', 'resistor', 4, 4, p: {'R': r1})
    ..add('R2', 'resistor', 12, 2, p: {'R': r2!})
    ..add('GND2', 'gnd', 1, 5)
    ..wire('2,4 1,4 1,5')
    ..wire('6,4 8,4')
    ..wire('8,4 8,5 9,5')
    ..wire('8,4 8,2 10,2')
    ..wire('14,2 16,2 16,6');
}

double _uo(CircuitCtx c) => c.dcAt('DA1').v[2];

List<CalcStep> _gain(CircuitCtx c, String f, Map<String, double> v, double ideal) {
  final o = _uo(c), sat = ideal.abs() > c.p('DA1', 'Us') - 1.5;
  return [
    c.st('Изходно напрежение (идеално)', 'Output voltage (ideal)', f, 'V', {...v, 'U_o': ideal}),
    if (sat)
      say(
        'Насищане',
        'Saturation',
        null,
        'Изходът не може да надхвърли захранването и спира на ${fq(o, 'V', 3)}.',
        'The output cannot exceed the supply and stops at ${fq(o, 'V', 3)}.',
      )
    else
      say(
        'Действителен изход',
        'Actual output',
        null,
        '${fq(o, 'V', 6)} – разликата идва от крайното усилване.',
        '${fq(o, 'V', 6)} – the difference comes from the finite gain.',
      ),
  ];
}

Schematic _ce(double bypass) {
  final s = Schematic()
    ..add('U1', 'vac', 2, 10, rot: 1, p: {'U': .003, 'f': 1000})
    ..add('C1', 'capacitor', 4, 8, p: {'C': 10e-6})
    ..add('R1', 'resistor', 8, 5, rot: 1, p: {'R': 47000})
    ..add('R2', 'resistor', 8, 11, rot: 1, p: {'R': 10000})
    ..add('VT1', 'npn', 12, 8, p: {'β': 200})
    ..add('RC', 'resistor', 13, 4, rot: 1, p: {'R': 4700})
    ..add('RE', 'resistor', 13, 12, rot: 1, p: {'R': 1000})
    ..add('C3', 'capacitor', 16, 6, p: {'C': 10e-6})
    ..add('RL', 'resistor', 21, 10, rot: 1, p: {'R': 10000})
    ..add('U', 'vdc', 26, 8, rot: 1, p: {'U': 12})
    ..wire('6,8 8,8')
    ..wire('8,7 8,8')
    ..wire('8,8 8,9')
    ..wire('8,8 10,8')
    ..wire('8,3 8,2 13,2')
    ..wire('13,6 14,6')
    ..wire('18,6 21,6 21,8')
    ..wire('2,12 2,15 8,15')
    ..wire('8,13 8,15')
    ..wire('8,15 13,15')
    ..wire('13,14 13,15')
    ..wire('13,2 26,2 26,6')
    ..wire('21,12 21,15')
    ..wire('26,10 26,15 21,15');
  if (bypass > 0) {
    s
      ..add('C2', 'capacitor', 17, 12, rot: 1, p: {'C': bypass})
      ..wire('13,10 17,10')
      ..wire('17,14 17,15')
      ..wire('13,15 17,15')
      ..wire('17,15 21,15');
  } else {
    s.wire('13,15 21,15');
  }
  return s;
}

List<CalcStep> _ceSteps(CircuitCtx c, bool bypass) {
  final r1 = c.p('R1', 'R'),
      r2 = c.p('R2', 'R'),
      ucc = c.p('U', 'U'),
      rc = c.p('RC', 'R'),
      rl = c.p('RL', 'R'),
      re = c.p('RE', 'R'),
      ic = c.dcAt('VT1').i[0];
  final gm = ic / (K.kB * 300 / K.e), rp = rc * rl / (rc + rl), e = c.end, T = 1 / c.p('U1', 'f');
  final (a, b) = c.range((t) => c.at('RL', t).u, e - T, e);
  final uin = c.p('U1', 'U') * sqrt(2),
      v = {
        'U_cc': ucc,
        'I_C': ic,
        'U_T': K.kB * 300 / K.e,
        'g_m': gm,
        'R_1': r1,
        'R_2': r2,
        'R_C': rc,
        'R_L': rl,
        'R_E': re,
        'R_p': rp,
        'U_B': ucc * r2 / (r1 + r2),
        'A': bypass ? -gm * rp : -gm * rp / (1 + gm * re),
      };
  return [
    c.st('Напрежение на базата (без базовия ток)', 'Base voltage (ignoring base current)', r'U_B = U_{cc} \frac{R_2}{R_1 + R_2}', 'V', v),
    c.st('Стръмност при работния ток', 'Transconductance at the operating current', r'g_m = \frac{I_C}{U_T}', 'S', v),
    c.st('Товар за сигнала', 'Signal load', r'R_p = \frac{R_C R_L}{R_C + R_L}', 'Ω', v),
    bypass
        ? c.st('Усилване', 'Gain', r'A = -g_m R_p', '', v, 'Знакът минус означава обръщане на фазата.', 'The minus sign means phase inversion.')
        : c.st(
            'Усилване с обратна връзка',
            'Gain with feedback',
            r'A = -\frac{g_m R_p}{1 + g_m R_E}',
            '',
            v,
            'Емитерният резистор намалява усилването, но и изкривяванията.',
            'The emitter resistor lowers both the gain and the distortion.',
          ),
    say('Измерено усилване', 'Measured gain', null, fmt((b - a) / 2 / uin, 3), fmt((b - a) / 2 / uin, 3)),
  ];
}

Schematic _push(double bias) {
  final s = Schematic()
    ..add('U3', 'vac', -2, 9, rot: 1, p: {'U': 2, 'f': 1000})
    ..add('GND1', 'gnd', -2, 12)
    ..add('R2', 'resistor', 1, 5, p: {'R': 100})
    ..add('VT1', 'npn', 11, 5)
    ..add('VT2', 'pnp', 13, 11, rot: 2)
    ..add('R1', 'resistor', 16, 8, p: {'R': 50})
    ..add('U1', 'vdc', 21, 5, rot: 1, p: {'U': 9})
    ..add('U2', 'vdc', 21, 11, rot: 1, p: {'U': 9})
    ..add('GND2', 'gnd', 23, 9)
    ..wire('-2,7 -2,5 -1,5')
    ..wire('3,5 4,5')
    ..wire('-2,11 -2,12')
    ..wire('12,3 12,2 21,2 21,3')
    ..wire('12,13 12,14 21,14 21,13')
    ..wire('12,7 12,8')
    ..wire('12,8 12,9')
    ..wire('12,8 14,8')
    ..wire('18,8 21,8')
    ..wire('21,7 21,8')
    ..wire('21,8 21,9')
    ..wire('21,8 23,8 23,9');
  if (bias == 0) {
    return s
      ..wire('4,5 9,5')
      ..wire('4,5 4,16 16,16 16,11 15,11');
  }
  return s
    ..add('U4', 'vdc', 7, 5, rot: 2, p: {'U': bias})
    ..add('U5', 'vdc', 9, 16, p: {'U': bias})
    ..wire('4,5 5,5')
    ..wire('4,5 4,16 7,16')
    ..wire('11,16 16,16 16,11 15,11');
}

/// Четириразряден R–2R цифрово-аналогов преобразувател.
Schematic _r2r() {
  final s = Schematic()
    ..add('R0', 'resistor', 2, 4, p: {'R': 20000})
    ..add('GND0', 'gnd', -1, 5)
    ..wire('0,4 -1,4 -1,5')
    ..add('U', 'vdc', 12, 19, p: {'U': 8})
    ..add('GND9', 'gnd', 16, 20)
    ..wire('10,19 3,19 3,16')
    ..wire('14,19 16,19 16,20')
    ..add('V1', 'voltmeter', 27, 7, rot: 1)
    ..add('GND8', 'gnd', 27, 10)
    ..wire('22,4 27,4 27,5')
    ..wire('27,9 27,10');
  for (var k = 0; k < 4; k++) {
    final x = 4 + 6 * k;
    s
      ..add('R${k + 1}', 'resistor', x, 6, rot: 1, p: {'R': 20000})
      ..add('S${k + 1}', 'spdt', x, 10, rot: 1, p: {'pos': k == 3 || k == 1 ? 1 : 0})
      ..add('GND${k + 1}', 'gnd', x + 1, 13)
      ..wire('${x + 1},12 ${x + 1},13')
      ..wire('${x - 1},12 ${x - 1},16');
    if (k > 0) {
      s
        ..add('R${k + 4}', 'resistor', x - 3, 4, p: {'R': 10000})
        ..wire('${x - 1},4 $x,4')
        ..wire('${x - 6},4 ${x - 5},4')
        ..wire('${x - 7},16 ${x - 1},16');
    }
  }
  return s;
}

/// Астабилен (mono = false) или моностабилен режим на таймер 555.
Schematic _t555(bool mono) {
  final s = Schematic()
    ..add('U', 'vdc', -1, 9, rot: 1, p: {'U': 9})
    ..add('DA1', 'ne555', 13, 8)
    ..add('R1', 'resistor', 5, 4, rot: 1, p: {'R': mono ? 91000 : 10000})
    ..add('R3', 'resistor', 20, 10, rot: 1, p: {'R': 470})
    ..add('LED1', 'led', 20, 14, rot: 1)
    ..wire('-1,7 -1,1 5,1')
    ..wire('5,1 5,2')
    ..wire('5,1 13,1 13,4')
    ..wire('17,8 20,8')
    ..wire('20,16 20,18 13,18')
    ..wire('13,12 13,18')
    ..wire('5,6 9,6');
  if (!mono) {
    return s
      ..add('R2', 'resistor', 5, 8, rot: 1, p: {'R': 47000})
      ..add('C1', 'capacitor', 5, 14, rot: 1, p: {'C': 10e-6})
      ..wire('5,10 5,12')
      ..wire('5,10 9,10')
      ..wire('9,8 9,10')
      ..wire('5,16 5,18')
      ..wire('-1,11 -1,18 5,18')
      ..wire('5,18 13,18');
  }
  return s
    ..add('C1', 'capacitor', 3, 11, rot: 1, p: {'C': 100e-9})
    ..add('U2', 'pulse', 8, 13, rot: 1, p: {'U': 9, 'f': 40, 'D': .96})
    ..wire('5,6 3,6 3,9')
    ..wire('9,6 9,8')
    ..wire('9,10 8,10 8,11')
    ..wire('3,13 3,18')
    ..wire('8,15 8,18')
    ..wire('-1,11 -1,18 3,18')
    ..wire('3,18 8,18')
    ..wire('8,18 13,18');
}

/// АЧХ на филтър в децибели с работна точка.
void _bode(Pen s, double f0, double Function(double f) h, double f) {
  final l0 = (log(f0) / ln10).floorToDouble() - 2;
  final g = s.plot(const Rect.fromLTWH(50, 25, 330, 130), l0, l0 + 5, -60, 25, x: 'lg f', y: 'A, dB');
  double db(double x) => 20 * log(max(1e-6, x)) / ln10;
  g.fn((x) => db(h(pow(10, x).toDouble())), C.teal, w: 2.4, n: 300);
  g.hline(-3, C.dim, '−3 dB');
  g.vline(log(f0) / ln10, C.orange, 'f₀');
  g.dot(log(f) / ln10, db(h(f)), C.yellow, guides: true, label: '${fmt(db(h(f)), 3)} dB');
  final b = s.plot(const Rect.fromLTWH(50, 185, 330, 75), 0, 4, -1.2, 1.2, x: 't/T', y: 'u');
  final a = h(f), m = max(1.0, a);
  b.fn((x) => sin(2 * pi * (x + s.t * .5)) / m, C.dim, w: 1.6);
  b.fn((x) => a * sin(2 * pi * (x + s.t * .5)) / m, C.yellow, w: 2.2);
  s.caption(tr('Сиво – вход, жълто – изход (фазата не е показана)', 'Grey – input, yellow – output (phase not shown)'));
}

final analog = <Entry>[
  Entry(
    'an.opamp',
    Cat.analog,
    Level.school,
    const Tx('Операционен усилвател', 'Operational amplifier'),
    const Tx(
      'Усилва разликата между двата входа стотици хиляди пъти. С обратна връзка той поддържа входовете почти равни.',
      'Amplifies the difference of its inputs by hundreds of thousands. With feedback it keeps both inputs almost equal.',
    ),
    part: 'opamp',
    formula: r'U_o = A (U_+ - U_-)',
    tags: 'ОУ повторител обратна връзка follower feedback',
    src: _oaSrc,
    cond: _ideal,
    limits: _gbw,
    uses: const Tx('Усилватели, филтри, датчици.', 'Amplifiers, filters, sensors.'),
    demos: [
      dc(
        'Повторител',
        'Voltage follower',
        () => _non(null, null, u: const {'U': 3}, rl: 1000),
        knobs: const ['U1.U', 'RL.R', 'DA1.Us'],
        steps: (c) => [
          ..._gain(c, r'U_o = U_1', {}, c.p('U1', 'U')),
          say(
            'Входен ток',
            'Input current',
            r'I_+ = 0',
            'Токът за товара идва от усилвателя, а не от източника на сигнала.',
            'The load current comes from the amplifier, not from the signal source.',
          ),
        ],
      ),
      SceneDemo(
        [
          p('U_+', 'неинвертиращ вход', 'non-inverting input', 'µV', 60, -300, 300, scale: 1e-6),
          p('U_-', 'инвертиращ вход', 'inverting input', 'µV', 0, -300, 300, scale: 1e-6),
          p('A', 'усилване', 'gain', '', 1e5, 1e3, 1e6, log: true),
          p('U_s', 'захранване ±', 'supply ±', 'V', 15, 5, 18),
        ],
        [
          o('U_d', 'разлика', 'difference', 'V', (v) => v['U_+'] - v['U_-']),
          o('U_i', 'идеален изход', 'ideal output', 'V', (v) => v['A'] * v['U_d']),
          o('U_o', 'изход', 'output', 'V', (v) => v['U_i'].clamp(-v['U_s'] + 1.5, v['U_s'] - 1.5).toDouble()),
        ],
        (v) => [
          st('Разлика на входовете', 'Input difference', r'U_d = U_+ - U_-'),
          st(
            'Усилена разлика',
            'Amplified difference',
            r'U_i = A U_d',
            v['U_i'].abs() > v['U_s'] - 1.5 ? 'Изходът се ограничава до ${fq(v['U_o'], 'V', 3)}.' : 'Изходът е в линейната област.',
            v['U_i'].abs() > v['U_s'] - 1.5 ? 'The output is limited to ${fq(v['U_o'], 'V', 3)}.' : 'The output is in the linear region.',
          ),
        ],
        (s) {
          final m = s['U_s'] - 1.5, d = max(2.2 * m / s['A'], 2 * s['U_d'].abs() + 1e-9) * 1e6;
          final g = s.plot(const Rect.fromLTWH(50, 25, 320, 225), -d, d, -s['U_s'] * 1.1, s['U_s'] * 1.1, x: 'U_d, µV', y: 'U_o, V');
          g.fn((x) => (x * 1e-6 * s['A']).clamp(-m, m).toDouble(), C.teal, w: 2.6);
          g.hline(m, C.red);
          g.hline(-m, C.red);
          g.dot(s['U_d'] * 1e6, s['U_o'], C.yellow, guides: true, label: fq(s['U_o'], 'V', 3));
        },
        title: const Tx('Предавателна характеристика', 'Transfer characteristic'),
      ),
    ],
  ),
  Entry(
    'an.inverting',
    Cat.analog,
    Level.school,
    const Tx('Инвертиращ усилвател', 'Inverting amplifier'),
    const Tx(
      'Токът през R1 продължава през R2. Изходът е обърнат по знак и усилен.',
      'The current through R1 continues through R2. The output is inverted and amplified.',
    ),
    formula: r'U_o = -\frac{R_2}{R_1} U_1',
    tags: 'виртуална маса virtual ground gain',
    src: _oaSrc,
    cond: _ideal,
    limits: _gbw,
    uses: const Tx('Усилватели, смесители.', 'Amplifiers, mixers.'),
    demos: [
      dc(
        'Постоянно напрежение',
        'DC voltage',
        () => _inv(const El('R1', 'resistor', {'R': 10000}), const El('R2', 'resistor', {'R': 47000})),
        knobs: const ['U1.U', 'R1.R', 'R2.R'],
        steps: (c) => _gain(c, r'U_o = -\frac{R_2}{R_1} U_1', {'U_1': c.p('U1', 'U')}, -c.p('R2', 'R') / c.p('R1', 'R') * c.p('U1', 'U')),
      ),
      tran(
        'Синусоида и насищане',
        'Sine wave and clipping',
        () => _inv(const El('R1', 'resistor', {'R': 10000}), const El('R2', 'resistor', {'R': 47000}), src: 'vac', u: const {'U': 1, 'f': 1000}),
        (q) => 2.5 / q('U1', 'f'),
        (c) {
          final v = {'A': -c.p('R2', 'R') / c.p('R1', 'R'), 'U_m': c.p('U1', 'U') * sqrt(2)};
          v['U_om'] = v['A']!.abs() * v['U_m']!;
          return [
            c.st('Усилване', 'Gain', r'A = -\frac{R_2}{R_1}', '', v),
            c.st('Амплитуда на входа', 'Input amplitude', r'U_m = \sqrt{2} U_1', 'V', v),
            c.st(
              'Очаквана амплитуда на изхода',
              'Expected output amplitude',
              r'U_{om} = |A| U_m',
              'V',
              v,
              v['U_om']! > c.p('DA1', 'Us') - 1.5 ? 'Върховете се отрязват от захранването.' : 'Сигналът не достига насищане.',
              v['U_om']! > c.p('DA1', 'Us') - 1.5 ? 'The peaks are clipped by the supply.' : 'The signal does not saturate.',
            ),
          ];
        },
        knobs: const ['U1.U', 'R2.R', 'R1.R'],
        probes: const [
          Probe.u('U1'),
          Probe.u('RL', label: 'u(OUT)'),
        ],
      ),
    ],
  ),
  Entry(
    'an.noninverting',
    Cat.analog,
    Level.school,
    const Tx('Неинвертиращ усилвател', 'Non-inverting amplifier'),
    const Tx(
      'Част от изхода се връща към входа „−“ през делител. Усилването зависи само от отношението на резисторите.',
      'Part of the output returns to the “−” input through a divider. The gain depends only on the resistor ratio.',
    ),
    formula: r'U_o = (1 + \frac{R_2}{R_1}) U_1',
    tags: 'обратна връзка gain feedback',
    src: _oaSrc,
    cond: _ideal,
    limits: _gbw,
    uses: const Tx('Усилватели за датчици и звук.', 'Sensor and audio amplifiers.'),
    demos: [
      dc(
        'Усилване с делител',
        'Gain with a divider',
        () => _non(10000, 30000),
        knobs: const ['U1.U', 'R1.R', 'R2.R'],
        steps: (c) => _gain(c, r'U_o = (1 + \frac{R_2}{R_1}) U_1', {'U_1': c.p('U1', 'U')}, (1 + c.p('R2', 'R') / c.p('R1', 'R')) * c.p('U1', 'U')),
      ),
    ],
  ),
  Entry(
    'an.summing',
    Cat.analog,
    Level.university,
    const Tx('Сумиращ усилвател', 'Summing amplifier'),
    const Tx(
      'Токовете от няколко входа се събират в една точка и заедно минават през обратната връзка.',
      'The currents of several inputs add at one node and flow together through the feedback.',
    ),
    formula: r'U_o = -R_2 (\frac{U_1}{R_1} + \frac{U_2}{R_3})',
    tags: 'смесител суматор mixer adder',
    src: _oaSrc,
    cond: _ideal,
    limits: _gbw,
    uses: const Tx('Аудио смесители, ЦАП.', 'Audio mixers, DACs.'),
    demos: [
      dc(
        'Два входа',
        'Two inputs',
        () => _inv(
          const El('R1', 'resistor', {'R': 10000}),
          const El('R2', 'resistor', {'R': 20000}),
          second: const El('R3', 'resistor', {'R': 10000}),
        ),
        knobs: const ['U1.U', 'U2.U', 'R1.R', 'R3.R', 'R2.R'],
        steps: (c) => _gain(c, r'U_o = -R_2 (\frac{U_1}{R_1} + \frac{U_2}{R_3})', {
          'U_1': c.p('U1', 'U'),
          'U_2': c.p('U2', 'U'),
        }, -c.p('R2', 'R') * (c.p('U1', 'U') / c.p('R1', 'R') + c.p('U2', 'U') / c.p('R3', 'R'))),
      ),
    ],
  ),
  Entry(
    'an.difference',
    Cat.analog,
    Level.university,
    const Tx('Изваждащ усилвател', 'Difference amplifier'),
    const Tx(
      'Усилва само разликата на две напрежения и потиска общото за двете.',
      'Amplifies only the difference of two voltages and rejects what is common to both.',
    ),
    formula: r'U_o = \frac{R_2}{R_1} (U_2 - U_1)',
    tags: 'диференциален синфазен common mode CMRR',
    src: _oaSrc,
    cond: const Tx('R1 = R3 и R2 = R4.', 'R1 = R3 and R2 = R4.'),
    limits: _gbw,
    uses: const Tx('Измерване на ток, мостови датчици.', 'Current sensing, bridge sensors.'),
    demos: [
      dc(
        'Разлика на две напрежения',
        'Difference of two voltages',
        () => Schematic()
          ..add('U1', 'vdc', -1, 7, rot: 1, p: {'U': 2})
          ..add('GND1', 'gnd', -1, 10)
          ..add('U2', 'vdc', 2, 13, rot: 1, p: {'U': 3})
          ..add('GND4', 'gnd', 2, 16)
          ..add('R1', 'resistor', 5, 5, p: {'R': 10000})
          ..add('R3', 'resistor', 5, 11, p: {'R': 10000})
          ..add('R4', 'resistor', 8, 13, rot: 1, p: {'R': 30000})
          ..add('GND2', 'gnd', 8, 16)
          ..add('DA1', 'opamp', 13, 6)
          ..add('R2', 'resistor', 13, 2, p: {'R': 30000})
          ..add('RL', 'resistor', 20, 8, rot: 1, p: _load)
          ..add('GND3', 'gnd', 20, 11)
          ..wire('-1,5 3,5')
          ..wire('-1,9 -1,10')
          ..wire('2,11 3,11')
          ..wire('2,15 2,16')
          ..wire('7,5 9,5')
          ..wire('9,5 10,5')
          ..wire('9,5 9,2 11,2')
          ..wire('15,2 17,2 17,6')
          ..wire('16,6 17,6')
          ..wire('17,6 20,6')
          ..wire('20,10 20,11')
          ..wire('7,11 8,11')
          ..wire('8,15 8,16')
          ..wire('8,11 8,7 10,7'),
        knobs: const ['U1.U', 'U2.U', 'R4.R', 'R2.R'],
        steps: (c) {
          final r1 = c.p('R1', 'R'),
              r2 = c.p('R2', 'R'),
              r3 = c.p('R3', 'R'),
              r4 = c.p('R4', 'R'),
              v = {'U_1': c.p('U1', 'U'), 'U_2': c.p('U2', 'U')};
          v['U_+'] = v['U_2']! * r4 / (r3 + r4);
          return [
            c.st('Напрежение на входа „+“', 'Voltage at the “+” input', r'U_+ = U_2 \frac{R_4}{R_3 + R_4}', 'V', v),
            ..._gain(c, r'U_o = U_+ (1 + \frac{R_2}{R_1}) - U_1 \frac{R_2}{R_1}', v, v['U_+']! * (1 + r2 / r1) - v['U_1']! * r2 / r1),
          ];
        },
      ),
    ],
  ),
  Entry(
    'an.integrator',
    Cat.analog,
    Level.university,
    const Tx('Интегратор и диференциатор', 'Integrator and differentiator'),
    const Tx(
      'С кондензатор в обратната връзка изходът е интеграл на входа, а с кондензатор на входа – негова производна.',
      'With a capacitor in the feedback the output is the integral of the input; with a capacitor at the input it is the derivative.',
    ),
    formula: r'u_o = -\frac{1}{R C} \t{∫} u_1 \t{dt}',
    tags: 'триъгълен сигнал ramp triangle derivative',
    src: _oaSrc,
    cond: _ideal,
    limits: _gbw,
    uses: const Tx('Генератори на сигнали, регулатори, АЦП.', 'Signal generators, controllers, ADCs.'),
    demos: [
      tran(
        'Интегратор: правоъгълен → триъгълен',
        'Integrator: square → triangle',
        () => _inv(
          const El('R1', 'resistor', {'R': 10000}),
          const El('C1', 'capacitor', {'C': 100e-9}),
          src: 'pulse',
          u: const {'U': 1, 'Ulow': -1, 'f': 250, 'D': .5},
        ),
        (q) => 3 / q('U1', 'f'),
        (c) {
          final v = {'R_1': c.p('R1', 'R'), 'C_1': c.p('C1', 'C'), 'f': c.p('U1', 'f'), 'U_1': c.p('U1', 'U')};
          v['k'] = v['U_1']! / (v['R_1']! * v['C_1']!);
          v['ΔU'] = v['k']! * c.p('U1', 'D') / v['f']!;
          v['D'] = c.p('U1', 'D');
          return [
            c.st(
              'Скорост на изменение на изхода',
              'Output slope',
              r'k = \frac{U_1}{R_1 C_1}',
              'V/s',
              v,
              'Постоянен вход дава линейно изменящ се изход.',
              'A constant input gives a linearly changing output.',
            ),
            c.st('Размах за един полупериод', 'Swing during one half-period', r'ΔU = k \frac{D}{f}', 'V', v),
          ];
        },
        knobs: const ['R1.R', 'C1.C', 'U1.U'],
        probes: const [
          Probe.u('U1'),
          Probe.u('RL', label: 'u(OUT)'),
        ],
      ),
      tran(
        'Диференциатор',
        'Differentiator',
        () => _inv(const El('C1', 'capacitor', {'C': 10e-9}), const El('R1', 'resistor', {'R': 10000}), src: 'vac', u: const {'U': 1, 'f': 1000}),
        (q) => 3 / q('U1', 'f'),
        (c) {
          final v = {
            'R_1': c.p('R1', 'R'),
            'C_1': c.p('C1', 'C'),
            'ω': 2 * pi * c.p('U1', 'f'),
            'f': c.p('U1', 'f'),
            'U_m': c.p('U1', 'U') * sqrt(2),
          };
          v['U_om'] = v['ω']! * v['R_1']! * v['C_1']! * v['U_m']!;
          return [
            c.st('Кръгова честота', 'Angular frequency', r'ω = 2π f', 'rad/s', v),
            c.st('Амплитуда на входа', 'Input amplitude', r'U_m = \sqrt{2} U_1', 'V', v),
            c.st(
              'Амплитуда на изхода',
              'Output amplitude',
              r'U_{om} = ω R_1 C_1 U_m',
              'V',
              v,
              'Изходът е изместен на четвърт период спрямо входа.',
              'The output is shifted by a quarter period.',
            ),
          ];
        },
        knobs: const ['U1.f', 'R1.R', 'C1.C'],
        probes: const [
          Probe.u('U1'),
          Probe.u('RL', label: 'u(OUT)'),
        ],
      ),
    ],
  ),
  Entry(
    'an.comparator',
    Cat.analog,
    Level.school,
    const Tx('Компаратор и тригер на Шмит', 'Comparator and Schmitt trigger'),
    const Tx(
      'Сравнява две напрежения и дава само високо или ниско ниво. Положителна обратна връзка създава два прага и потиска шума.',
      'Compares two voltages and outputs only a high or low level. Positive feedback creates two thresholds and rejects noise.',
    ),
    part: 'comparator',
    formula: r'U_{1,2} = ± U_m \frac{R_2}{R_1 + R_2}',
    tags: 'хистерезис праг hysteresis threshold Schmitt',
    src: _oaSrc,
    cond: const Tx('Идеално превключване между две нива.', 'Ideal switching between two levels.'),
    limits: const Tx('Закъснението е една стъпка на симулацията.', 'The delay is one simulation step.'),
    uses: const Tx('Датчици, термостати, формиране на импулси.', 'Sensors, thermostats, pulse shaping.'),
    demos: [
      tran(
        'Компаратор',
        'Comparator',
        () => Schematic()
          ..add('U1', 'vac', -2, 9, rot: 1, p: {'U': 2, 'f': 100})
          ..add('GND1', 'gnd', -2, 12)
          ..add('U2', 'vdc', 5, 7, rot: 1, p: {'U': 1})
          ..add('GND2', 'gnd', 5, 10)
          ..add('DA1', 'comparator', 12, 4)
          ..add('RL', 'resistor', 18, 6, rot: 1, p: _load)
          ..add('GND3', 'gnd', 18, 9)
          ..wire('-2,7 -2,2 9,2 9,3')
          ..wire('5,5 9,5')
          ..wire('-2,11 -2,12')
          ..wire('5,9 5,10')
          ..wire('15,4 18,4')
          ..wire('18,8 18,9'),
        (q) => 2.5 / q('U1', 'f'),
        (c) => [
          say(
            'Правило',
            'Rule',
            r'U_+ > U_-',
            'Прагът е на входа „+“, сигналът – на „−“: изходът е висок, докато сигналът е под прага.',
            'The threshold is at “+”, the signal at “−”: the output is high while the signal is below the threshold.',
          ),
          c.st('Амплитуда на сигнала', 'Signal amplitude', r'U_m = \sqrt{2} U_1', 'V', {'U_m': sqrt(2) * c.p('U1', 'U')}),
        ],
        knobs: const ['U2.U', 'U1.U'],
        probes: const [
          Probe.u('U1'),
          Probe.u('U2'),
          Probe.u('RL', label: 'u(OUT)'),
        ],
      ),
      tran(
        'Тригер на Шмит',
        'Schmitt trigger',
        () => Schematic()
          ..add('U1', 'vac', 1, 7, rot: 1, p: {'U': 5, 'f': 100})
          ..add('GND1', 'gnd', 1, 10)
          ..add('DA1', 'comparator', 10, 6, p: {'Uoh': 12, 'Uol': -12})
          ..add('R1', 'resistor', 11, 10, p: {'R': 20000})
          ..add('R2', 'resistor', 6, 12, rot: 1, p: {'R': 10000})
          ..add('GND2', 'gnd', 6, 15)
          ..add('RL', 'resistor', 18, 8, rot: 1, p: _load)
          ..add('GND3', 'gnd', 18, 11)
          ..wire('1,5 7,5')
          ..wire('1,9 1,10')
          ..wire('7,7 6,7 6,10')
          ..wire('6,10 9,10')
          ..wire('13,10 15,10 15,6')
          ..wire('13,6 15,6')
          ..wire('15,6 18,6')
          ..wire('18,10 18,11')
          ..wire('6,14 6,15'),
        (q) => 2.5 / q('U1', 'f'),
        (c) {
          final b = c.p('R2', 'R') / (c.p('R1', 'R') + c.p('R2', 'R')), v = {'U_H': c.p('DA1', 'Uoh'), 'U_L': c.p('DA1', 'Uol')};
          v['U_1'] = v['U_H']! * b;
          v['U_2'] = v['U_L']! * b;
          return [
            c.st('Горен праг', 'Upper threshold', r'U_1 = U_H \frac{R_2}{R_1 + R_2}', 'V', v),
            c.st(
              'Долен праг',
              'Lower threshold',
              r'U_2 = U_L \frac{R_2}{R_1 + R_2}',
              'V',
              v,
              'Между праговете изходът помни последното си състояние.',
              'Between the thresholds the output remembers its last state.',
            ),
          ];
        },
        knobs: const ['U1.U', 'R1.R', 'R2.R'],
        probes: const [
          Probe.u('U1'),
          Probe.u('RL', label: 'u(OUT)'),
          Probe.u('R2', label: 'u(+)'),
        ],
      ),
    ],
  ),
  Entry(
    'an.passivefilter',
    Cat.analog,
    Level.school,
    const Tx('Пасивни филтри', 'Passive filters'),
    const Tx(
      'Кондензатори и бобини пропускат едни честоти и отслабват други.',
      'Capacitors and inductors pass some frequencies and attenuate others.',
    ),
    formula: r'f_0 = \frac{1}{2π R C}',
    tags: 'нискочестотен високочестотен лентов low-pass high-pass band-pass Bode',
    src: ['sadiku', 'aoe:1'],
    cond: const Tx('Без товар, идеални елементи.', 'Unloaded, ideal elements.'),
    uses: const Tx('Аудио, радио, захранвания.', 'Audio, radio, power supplies.'),
    demos: [
      for (final hp in [false, true])
        acs(
          hp ? 'Високочестотен RC' : 'Нискочестотен RC',
          hp ? 'RC high-pass' : 'RC low-pass',
          () => loop(
            Ser(
              hp
                  ? [
                      const El('C1', 'capacitor', {'C': 100e-9}),
                      r('R1', 1600),
                    ]
                  : [
                      r('R1', 1600),
                      const El('C1', 'capacitor', {'C': 100e-9}),
                    ],
            ),
            type: 'vac',
            p: const {'U': 5, 'f': 1000},
          ),
          (c) {
            final v = {'R_1': c.p('R1', 'R'), 'C_1': c.p('C1', 'C'), 'f': c.p('U', 'f'), 'U_i': c.p('U', 'U')};
            v['f_0'] = 1 / (2 * pi * v['R_1']! * v['C_1']!);
            v['x'] = v['f']! / v['f_0']!;
            v['K'] = (hp ? v['x']! : 1) / sqrt(1 + sq(v['x']!));
            v['U_o'] = v['K']! * v['U_i']!;
            return [
              c.st('Гранична честота', 'Cut-off frequency', r'f_0 = \frac{1}{2π R_1 C_1}', 'Hz', v),
              c.st('Относителна честота', 'Relative frequency', r'x = \frac{f}{f_0}', '', v),
              c.st('Коефициент на предаване', 'Transfer ratio', hp ? r'K = \frac{x}{\sqrt{1 + x^2}}' : r'K = \frac{1}{\sqrt{1 + x^2}}', '', v),
              c.st(
                'Изходно напрежение',
                'Output voltage',
                r'U_o = K U_i',
                'V',
                v,
                hp ? 'Изходът е върху резистора.' : 'Изходът е върху кондензатора.',
                hp ? 'The output is across the resistor.' : 'The output is across the capacitor.',
              ),
            ];
          },
          knobs: const ['U.f', 'R1.R', 'C1.C'],
          probes: [
            const Probe.u('U'),
            Probe.u(hp ? 'R1' : 'C1', label: 'u(OUT)'),
          ],
        ),
      SceneDemo(
        [
          p('R', 'съпротивление', 'resistance', 'Ω', 100, 5, 1000, log: true),
          p('L', 'индуктивност', 'inductance', 'mH', 10, .1, 100, scale: 1e-3, log: true),
          p('C', 'капацитет', 'capacitance', 'nF', 100, 1, 1000, scale: 1e-9, log: true),
          p('f', 'честота', 'frequency', 'Hz', 4000, 100, 1e5, log: true),
        ],
        [
          o('f_0', 'средна честота', 'centre frequency', 'Hz', (v) => 1 / (2 * pi * sqrt(v['L'] * v['C']))),
          o('Q', 'качествен фактор', 'quality factor', '', (v) => sqrt(v['L'] / v['C']) / v['R']),
          o('Δf', 'широчина на лентата', 'bandwidth', 'Hz', (v) => v['f_0'] / v['Q']),
          o('X', 'реактивно съпротивление', 'reactance', 'Ω', (v) => 2 * pi * v['f'] * v['L'] - 1 / (2 * pi * v['f'] * v['C'])),
          o('K', 'предаване', 'transfer ratio', '', (v) => v['R'] / sqrt(sq(v['R']) + sq(v['X']))),
        ],
        (v) => [
          st('Средна честота', 'Centre frequency', r'f_0 = \frac{1}{2π \sqrt{L C}}'),
          st('Качествен фактор', 'Quality factor', r'Q = \frac{1}{R} \sqrt{\frac{L}{C}}'),
          st('Лента на пропускане', 'Pass band', r'Δf = \frac{f_0}{Q}'),
          st('Реактивно съпротивление', 'Reactance', r'X = 2π f L - \frac{1}{2π f C}'),
          st('Предаване върху R', 'Transfer to R', r'K = \frac{R}{\sqrt{R^2 + X^2}}'),
        ],
        (s) => _bode(s, s['f_0'], (f) => s['R'] / sqrt(sq(s['R']) + sq(2 * pi * f * s['L'] - 1 / (2 * pi * f * s['C']))), s['f']),
        title: const Tx('Лентов RLC филтър: АЧХ', 'RLC band-pass: frequency response'),
      ),
    ],
  ),
  Entry(
    'an.activefilter',
    Cat.analog,
    Level.university,
    const Tx('Активен филтър (Сален–Ки)', 'Active filter (Sallen–Key)'),
    const Tx(
      'С операционен усилвател се получава филтър от втори ред без бобини, който не се влияе от товара.',
      'An op-amp makes a second-order filter without inductors that is not affected by the load.',
    ),
    formula: r'f_0 = \frac{1}{2π \sqrt{R_1 R_2 C_1 C_2}}',
    tags: 'Бътъруърт втори ред Butterworth second order',
    src: ['sedra', 'aoe:6'],
    cond: _ideal,
    limits: _gbw,
    uses: const Tx('Аудио, изглаждане преди АЦП.', 'Audio, anti-aliasing before an ADC.'),
    demos: [
      acs(
        'Нискочестотен филтър',
        'Low-pass filter',
        () => Schematic()
          ..add('U1', 'vac', 1, 9, rot: 1, p: {'U': 1, 'f': 1000})
          ..add('GND1', 'gnd', 1, 12)
          ..add('R1', 'resistor', 5, 7, p: {'R': 10000})
          ..add('R2', 'resistor', 11, 7, p: {'R': 10000})
          ..add('C1', 'capacitor', 14, 2, p: {'C': 22e-9})
          ..add('C2', 'capacitor', 14, 10, rot: 1, p: {'C': 11e-9})
          ..add('GND2', 'gnd', 14, 13)
          ..add('DA1', 'opamp', 18, 6)
          ..add('RL', 'resistor', 25, 8, rot: 1, p: _load)
          ..add('GND3', 'gnd', 25, 11)
          ..wire('1,7 3,7')
          ..wire('1,11 1,12')
          ..wire('7,7 8,7')
          ..wire('8,7 9,7')
          ..wire('8,7 8,2 12,2')
          ..wire('16,2 22,2 22,4')
          ..wire('22,4 22,6')
          ..wire('15,5 15,4 22,4')
          ..wire('13,7 14,7')
          ..wire('14,7 15,7')
          ..wire('14,7 14,8')
          ..wire('14,12 14,13')
          ..wire('21,6 22,6')
          ..wire('22,6 25,6')
          ..wire('25,10 25,11'),
        (c) {
          final v = {
            'R_1': c.p('R1', 'R'),
            'R_2': c.p('R2', 'R'),
            'C_1': c.p('C1', 'C'),
            'C_2': c.p('C2', 'C'),
            'f': c.p('U1', 'f'),
            'U_i': c.p('U1', 'U'),
          };
          final q = sqrt(v['R_1']! * v['R_2']! * v['C_1']! * v['C_2']!);
          v['f_0'] = 1 / (2 * pi * q);
          v['Q'] = q / (v['C_2']! * (v['R_1']! + v['R_2']!));
          v['x'] = v['f']! / v['f_0']!;
          v['K'] = 1 / sqrt(sq(1 - sq(v['x']!)) + sq(v['x']! / v['Q']!));
          v['U_o'] = v['K']! * v['U_i']!;
          return [
            c.st('Собствена честота', 'Natural frequency', r'f_0 = \frac{1}{2π \sqrt{R_1 R_2 C_1 C_2}}', 'Hz', v),
            c.st(
              'Качествен фактор',
              'Quality factor',
              r'Q = \frac{\sqrt{R_1 R_2 C_1 C_2}}{C_2 (R_1 + R_2)}',
              '',
              v,
              'Q = 0,707 дава най-равна характеристика (Бътъруърт).',
              'Q = 0.707 gives the flattest response (Butterworth).',
            ),
            c.st('Относителна честота', 'Relative frequency', r'x = \frac{f}{f_0}', '', v),
            c.st('Коефициент на предаване', 'Transfer ratio', r'K = \frac{1}{\sqrt{(1 - x^2)^2 + (\frac{x}{Q})^2}}', '', v),
            c.st('Изходно напрежение', 'Output voltage', r'U_o = K U_i', 'V', v),
          ];
        },
        knobs: const ['U1.f', 'C1.C', 'C2.C', 'R1.R', 'R2.R'],
        probes: const [
          Probe.u('U1'),
          Probe.u('RL', label: 'u(OUT)'),
        ],
      ),
      SceneDemo(
        [
          p('f_0', 'собствена честота', 'natural frequency', 'Hz', 1000, 10, 1e5, log: true),
          p('Q', 'качествен фактор', 'quality factor', '', .707, .3, 5),
          p('f', 'честота', 'frequency', 'Hz', 3000, 10, 1e5, log: true),
        ],
        [
          o('x', 'относителна честота', 'relative frequency', '', (v) => v['f'] / v['f_0']),
          o('K', 'предаване', 'transfer ratio', '', (v) => 1 / sqrt(sq(1 - sq(v['x'])) + sq(v['x'] / v['Q']))),
          o('G', 'предаване', 'transfer', 'dB', (v) => 20 * log(v['K']) / ln10),
        ],
        (v) => [
          st('Относителна честота', 'Relative frequency', r'x = \frac{f}{f_0}'),
          st('Коефициент на предаване', 'Transfer ratio', r'K = \frac{1}{\sqrt{(1 - x^2)^2 + (\frac{x}{Q})^2}}'),
          st(
            'В децибели',
            'In decibels',
            r'G = 20 \lg K',
            'Над f₀ затихването расте с 40 dB на декада.',
            'Above f₀ the attenuation grows by 40 dB per decade.',
          ),
        ],
        (s) => _bode(s, s['f_0'], (f) => 1 / sqrt(sq(1 - sq(f / s['f_0'])) + sq(f / s['f_0'] / s['Q'])), s['f']),
        title: const Tx('АЧХ', 'Frequency response'),
      ),
    ],
  ),
  Entry(
    'an.oscillator',
    Cat.analog,
    Level.university,
    const Tx('Осцилатори', 'Oscillators'),
    const Tx(
      'Усилвател с положителна обратна връзка сам поддържа трептения с честота, определена от веригата.',
      'An amplifier with positive feedback sustains oscillations at a frequency set by the circuit.',
    ),
    formula: r'f = \frac{1}{2π R C}',
    tags: 'мост на Вин мултивибратор Баркхаузен Wien relaxation Barkhausen',
    src: ['sedra', 'aoe:7'],
    cond: _ideal,
    limits: _gbw,
    uses: const Tx('Генератори, часовници, радио.', 'Generators, clocks, radio.'),
    demos: [
      tran(
        'Осцилатор с мост на Вин',
        'Wien bridge oscillator',
        () => Schematic()
          ..add('R3', 'resistor', 4, 4, p: {'R': 10000})
          ..add('GND2', 'gnd', 1, 5)
          ..add('R4', 'resistor', 13, 2, p: {'R': 21000})
          ..add('DA1', 'opamp', 13, 6, p: {'Us': 12})
          ..add('R1', 'resistor', 12, 10, p: {'R': 10000})
          ..add('C1', 'capacitor', 17, 10, p: {'C': 16e-9})
          ..add('R2', 'resistor', 4, 13, rot: 1, p: {'R': 10000})
          ..add('C2', 'capacitor', 8, 13, rot: 1, p: {'C': 16e-9, 'U0': .2})
          ..add('GND1', 'gnd', 8, 17)
          ..wire('2,4 1,4 1,5')
          ..wire('6,4 9,4')
          ..wire('9,4 9,5 10,5')
          ..wire('9,4 9,2 11,2')
          ..wire('15,2 20,2 20,6')
          ..wire('16,6 20,6')
          ..wire('20,6 20,10 19,10')
          ..wire('14,10 15,10')
          ..wire('10,7 8,7 8,10')
          ..wire('8,10 10,10')
          ..wire('8,10 8,11')
          ..wire('8,10 4,10 4,11')
          ..wire('4,15 4,16 8,16')
          ..wire('8,15 8,16')
          ..wire('8,16 8,17'),
        (q) => 40 * 2 * pi * sqrt(q('R1', 'R') * q('R2', 'R') * q('C1', 'C') * q('C2', 'C')),
        (c) {
          final v = {
            'R_1': c.p('R1', 'R'),
            'R_2': c.p('R2', 'R'),
            'C_1': c.p('C1', 'C'),
            'C_2': c.p('C2', 'C'),
            'A': 1 + c.p('R4', 'R') / c.p('R3', 'R'),
          };
          v['f_0'] = 1 / (2 * pi * sqrt(v['R_1']! * v['R_2']! * v['C_1']! * v['C_2']!));
          v['A_0'] = 1 + v['R_1']! / v['R_2']! + v['C_2']! / v['C_1']!;
          final go = v['A']! > v['A_0']!;
          return [
            c.st('Честота', 'Frequency', r'f_0 = \frac{1}{2π \sqrt{R_1 R_2 C_1 C_2}}', 'Hz', v),
            c.st('Необходимо усилване', 'Required gain', r'A_0 = 1 + \frac{R_1}{R_2} + \frac{C_2}{C_1}', '', v),
            c.st(
              'Усилване',
              'Gain',
              r'A = 1 + \frac{R_4}{R_3}',
              '',
              v,
              go ? 'A > A₀: трептенията нарастват до ограничението на усилвателя.' : 'A < A₀: трептенията затихват.',
              go ? 'A > A₀: oscillations grow until the amplifier limits them.' : 'A < A₀: the oscillations die out.',
            ),
          ];
        },
        knobs: const ['R4.R', 'R1.R', 'C1.C'],
        probes: const [Probe.u('DA1', pins: (2, -1), label: 'u(OUT)')],
        n: 6000,
        // Phase error accumulates over 40 periods. Keep the display grid and refine integration.
        substeps: 6,
      ),
      tran(
        'Релаксационен осцилатор',
        'Relaxation oscillator',
        () => Schematic()
          ..add('C1', 'capacitor', 3, 8, rot: 1, p: {'C': 100e-9})
          ..add('GND1', 'gnd', 3, 11)
          ..add('DA1', 'comparator', 11, 6, p: {'Uoh': 10, 'Uol': -10})
          ..add('R', 'resistor', 11, 2, p: {'R': 10000})
          ..add('R1', 'resistor', 12, 10, p: {'R': 10000})
          ..add('R2', 'resistor', 7, 12, rot: 1, p: {'R': 10000})
          ..add('GND2', 'gnd', 7, 15)
          ..wire('3,6 3,5 6,5')
          ..wire('6,5 8,5')
          ..wire('6,5 6,2 9,2')
          ..wire('13,2 16,2 16,6')
          ..wire('14,6 16,6')
          ..wire('3,10 3,11')
          ..wire('8,7 7,7 7,10')
          ..wire('7,10 10,10')
          ..wire('14,10 16,10 16,6')
          ..wire('7,14 7,15'),
        (q) => 8 * q('R', 'R') * q('C1', 'C'),
        (c) {
          final b = c.p('R2', 'R') / (c.p('R1', 'R') + c.p('R2', 'R')), v = {'R': c.p('R', 'R'), 'C_1': c.p('C1', 'C'), 'β': b};
          v['T'] = 2 * v['R']! * v['C_1']! * log((1 + b) / (1 - b));
          v['f'] = 1 / v['T']!;
          return [
            c.st('Част от изхода на „+“', 'Fraction fed to “+”', r'β = \frac{R_2}{R_1 + R_2}', '', v),
            c.st('Период', 'Period', r'T = 2 R C_1 \ln \frac{1 + β}{1 - β}', 's', v),
            c.st('Честота', 'Frequency', r'f = \frac{1}{T}', 'Hz', v),
          ];
        },
        knobs: const ['R.R', 'C1.C', 'R2.R'],
        probes: const [
          Probe.u('DA1', pins: (2, -1), label: 'u(OUT)'),
          Probe.u('C1'),
        ],
        n: 4000,
      ),
    ],
  ),
  Entry(
    'an.ne555',
    Cat.analog,
    Level.school,
    const Tx('Таймер 555', '555 timer'),
    const Tx(
      'Два компаратора и тригер следят напрежението на кондензатор. Схемата прави импулси или еднократно закъснение.',
      'Two comparators and a flip-flop watch a capacitor voltage. It makes pulses or a one-shot delay.',
    ),
    part: 'ne555',
    formula: r'f = \frac{1}{\ln 2 (R_1 + 2 R_2) C_1}',
    tags: 'мултивибратор мигане astable monostable blinker',
    src: ['ne555', 'aoe:7'],
    cond: const Tx('Прагове ⅓ и ⅔ от захранването; изходно съпротивление 10 Ω.', 'Thresholds ⅓ and ⅔ of the supply; 10 Ω output resistance.'),
    limits: const Tx('Опростен функционален модел на интегралната схема.', 'A simplified functional model of the IC.'),
    uses: const Tx('Мигащи светлини, таймери, ШИМ.', 'Blinkers, timers, PWM.'),
    demos: [
      tran(
        'Мигащ светодиод',
        'Blinking LED',
        () => _t555(false),
        (q) => 3.4 * ln2 * (q('R1', 'R') + 2 * q('R2', 'R')) * q('C1', 'C'),
        (c) {
          final v = {'R_1': c.p('R1', 'R'), 'R_2': c.p('R2', 'R'), 'C_1': c.p('C1', 'C')};
          v['t_1'] = ln2 * (v['R_1']! + v['R_2']!) * v['C_1']!;
          v['t_2'] = ln2 * v['R_2']! * v['C_1']!;
          v['f'] = 1 / (v['t_1']! + v['t_2']!);
          v['D'] = v['t_1']! * v['f']!;
          return [
            c.st(
              'Време на зареждане',
              'Charging time',
              r't_1 = \ln 2 (R_1 + R_2) C_1',
              's',
              v,
              'Първият импулс е по-дълъг – кондензаторът тръгва от нула.',
              'The first pulse is longer – the capacitor starts from zero.',
            ),
            c.st('Време на разреждане', 'Discharging time', r't_2 = \ln 2 R_2 C_1', 's', v),
            c.st('Честота', 'Frequency', r'f = \frac{1}{t_1 + t_2}', 'Hz', v),
            c.st('Запълване', 'Duty cycle', r'D = t_1 f', '', v),
          ];
        },
        knobs: const ['R1.R', 'R2.R', 'C1.C', 'U.U'],
        probes: const [
          Probe.u('C1'),
          Probe.u('DA1', pins: (4, 1), label: 'u(OUT)'),
        ],
        n: 4000,
      ),
      tran(
        'Единичен импулс',
        'One-shot pulse',
        () => _t555(true),
        (q) => 2.6 / q('U2', 'f'),
        (c) {
          final v = {'R_1': c.p('R1', 'R'), 'C_1': c.p('C1', 'C')};
          v['t_i'] = log(3) * v['R_1']! * v['C_1']!;
          return [
            say(
              'Пускане',
              'Trigger',
              r'U_{TR} < \frac{U}{3}',
              'Кратък спад на входа TRIG включва изхода.',
              'A short dip at TRIG switches the output on.',
            ),
            c.st(
              'Продължителност на импулса',
              'Pulse duration',
              r't_i = \ln 3 R_1 C_1',
              's',
              v,
              'Зарежда се до ⅔ от захранването, после изходът пада.',
              'It charges to ⅔ of the supply, then the output falls.',
            ),
          ];
        },
        knobs: const ['R1.R', 'C1.C'],
        probes: const [
          Probe.u('U2', label: 'u(TRIG)'),
          Probe.u('C1'),
          Probe.u('DA1', pins: (4, 1), label: 'u(OUT)'),
        ],
        n: 5000,
      ),
    ],
  ),
  Entry(
    'an.ceamp',
    Cat.analog,
    Level.university,
    const Tx('Усилвател с общ емитер', 'Common-emitter amplifier'),
    const Tx(
      'Малко изменение на базовото напрежение предизвиква голямо изменение на колекторния ток и напрежение.',
      'A small change of base voltage causes a large change of collector current and voltage.',
    ),
    part: 'npn',
    formula: r'A = -g_m (R_C ∥ R_L)',
    tags: 'транзисторен усилвател работна точка bias gain',
    src: ['sedra'],
    cond: const Tx('Малък сигнал, активен режим, 300 K.', 'Small signal, active mode, 300 K.'),
    limits: const Tx('Паразитните капацитети и ефектът на Ърли не се моделират.', 'Parasitic capacitances and the Early effect are not modelled.'),
    uses: const Tx('Аудио и радио усилватели.', 'Audio and radio amplifiers.'),
    demos: [
      for (final b in [true, false])
        tran(
          b ? 'С емитерен кондензатор' : 'Без емитерен кондензатор',
          b ? 'With an emitter capacitor' : 'Without an emitter capacitor',
          () => _ce(b ? 100e-6 : 0),
          (q) => 3 / q('U1', 'f'),
          (c) => _ceSteps(c, b),
          knobs: [b ? 'C2.C' : 'RE.R', 'RC.R', 'RL.R', 'U1.U'],
          probes: const [
            Probe.u('U1', scale: 100, label: 'u(U1)·100'),
            Probe.u('RL', label: 'u(OUT)'),
          ],
          fromDc: true,
          n: 3000,
        ),
    ],
  ),
  Entry(
    'an.pushpull',
    Cat.analog,
    Level.university,
    const Tx('Двутактен усилвател на мощност', 'Push–pull power amplifier'),
    const Tx(
      'NPN транзисторът провежда положителната полувълна, а PNP – отрицателната. Малко начално напрежение премахва изкривяването при нулата.',
      'The NPN transistor conducts the positive half-wave and the PNP the negative one. A small bias removes the distortion near zero.',
    ),
    part: 'pnp',
    formula: r'η_m = \frac{π}{4}',
    tags: 'клас B AB стъпаловидно изкривяване crossover distortion',
    src: ['sedra', 'aoe:2'],
    cond: const Tx('Комплементарни транзистори с еднакви параметри.', 'Complementary transistors with equal parameters.'),
    limits: const Tx('Загряването не променя параметрите.', 'Heating does not change the parameters.'),
    uses: const Tx('Аудио усилватели, драйвери.', 'Audio amplifiers, drivers.'),
    demos: [
      for (final b in [0.0, .62])
        tran(
          b == 0 ? 'Клас B: изкривяване при нулата' : 'Клас AB: с начално напрежение',
          b == 0 ? 'Class B: crossover distortion' : 'Class AB: with bias',
          () => _push(b),
          (q) => 2.5 / q('U3', 'f'),
          (c) {
            final e = c.end,
                T = 1 / c.p('U3', 'f'),
                po = c.mean((t) => c.at('R1', t).power, e - T, e),
                ps = -c.mean((t) => c.at('U1', t).power + c.at('U2', t).power, e - T, e);
            final (lo, hi) = c.range((t) => c.at('R1', t).u, e - T, e);
            return [
              c.st('Входна амплитуда', 'Input amplitude', r'U_m = \sqrt{2} U_3', 'V', {'U_m': sqrt(2) * c.p('U3', 'U')}),
              say('Изходна амплитуда', 'Output amplitude', null, fq(max(hi, -lo), 'V', 3), fq(max(hi, -lo), 'V', 3)),
              c.st(
                'КПД',
                'Efficiency',
                r'η = \frac{P_o}{P_s}',
                '',
                {'P_o': po, 'P_s': ps, 'η': po / ps},
                'P_o – мощност в товара, P_s – от захранването. Границата за клас B е 78,5 %.',
                'P_o – load power, P_s – supply power. The class B limit is 78.5 %.',
              ),
            ];
          },
          knobs: ['U3.U', 'R1.R'],
          probes: const [Probe.u('U3'), Probe.u('R1')],
        ),
    ],
  ),
  Entry(
    'an.mirror',
    Cat.analog,
    Level.university,
    const Tx('Токово огледало', 'Current mirror'),
    const Tx(
      'Два еднакви транзистора с общо напрежение база–емитер имат еднакъв колекторен ток.',
      'Two identical transistors with the same base–emitter voltage carry the same collector current.',
    ),
    part: 'npn',
    formula: r'I_2 = \frac{I_1}{1 + \frac{2}{β}}',
    tags: 'източник на ток current source matched',
    src: ['sedra', 'aoe:2'],
    cond: const Tx('Еднакви транзистори при еднаква температура.', 'Identical transistors at equal temperature.'),
    limits: const Tx('Ефектът на Ърли не се моделира.', 'The Early effect is not modelled.'),
    uses: const Tx('Интегрални схеми, светодиоди.', 'Integrated circuits, LEDs.'),
    demos: [
      dc(
        'Огледало с NPN',
        'NPN mirror',
        () => Schematic()
          ..add('U', 'vdc', 2, 8, rot: 1, p: {'U': 12})
          ..add('R1', 'resistor', 9, 4, rot: 1, p: {'R': 5600})
          ..add('R2', 'resistor', 17, 4, rot: 1, p: {'R': 2200})
          ..add('VT1', 'npn', 8, 10, p: {'β': 100})
          ..add('VT2', 'npn', 16, 10, p: {'β': 100})
          ..wire('2,6 2,2 9,2')
          ..wire('9,2 17,2')
          ..wire('9,6 9,7')
          ..wire('9,7 9,8')
          ..wire('17,6 17,8')
          ..wire('9,7 6,7 6,10')
          ..wire('9,7 13,7 13,10 14,10')
          ..wire('9,12 9,14')
          ..wire('2,10 2,14 9,14')
          ..wire('9,14 17,14 17,12'),
        knobs: const ['R1.R', 'R2.R', 'U.U'],
        steps: (c) {
          final v = {'I_1': c.env['I_R1']!, 'β': c.p('VT1', 'β'), 'I_2': c.env['I_R1']! / (1 + 2 / c.p('VT1', 'β'))}, a = c.env['I_R2']!;
          return [
            say('Опорен ток', 'Reference current', r'I_1 = \frac{U - U_{BE}}{R_1}', fq(v['I_1']!, 'A', 4), fq(v['I_1']!, 'A', 4)),
            if (a > v['I_2']! * .98)
              c.st(
                'Отразен ток',
                'Mirrored current',
                r'I_2 = \frac{I_1}{1 + \frac{2}{β}}',
                'A',
                v,
                'Не зависи от R2, докато VT2 не се насити.',
                'Independent of R2 until VT2 saturates.',
              )
            else
              say(
                'VT2 е наситен',
                'VT2 is saturated',
                null,
                'R2 е твърде голям и токът вече не следва огледалото: ${fq(a, 'A', 3)}.',
                'R2 is too large and the current no longer follows the mirror: ${fq(a, 'A', 3)}.',
              ),
          ];
        },
      ),
    ],
  ),
  Entry(
    'an.diffamp',
    Cat.analog,
    Level.university,
    const Tx('Диференциален усилвател', 'Differential amplifier'),
    const Tx(
      'Общият емитерен ток се разпределя между два транзистора според разликата на входовете.',
      'The common emitter current is shared by two transistors according to the input difference.',
    ),
    part: 'npn',
    formula: r'U_{od} = -g_m R_C (U_1 - U_2)',
    tags: 'диференциална двойка long-tailed pair',
    src: ['sedra', 'aoe:2'],
    cond: const Tx('Еднакви транзистори; малка разлика (< 20 mV) за линейност.', 'Matched transistors; small difference (< 20 mV) for linearity.'),
    limits: const Tx('Ефектът на Ърли не се моделира.', 'The Early effect is not modelled.'),
    uses: const Tx('Вход на операционните усилватели.', 'Input stage of op-amps.'),
    demos: [
      dc(
        'Диференциална двойка',
        'Differential pair',
        () => Schematic()
          ..add('U1', 'vdc', 1, 10, rot: 1, p: {'U': .01})
          ..add('GND1', 'gnd', 1, 13)
          ..add('U2', 'vdc', 11, 15, rot: 1, p: {'U': .005})
          ..add('GND2', 'gnd', 11, 18)
          ..add('VT1', 'npn', 6, 8)
          ..add('VT2', 'npn', 15, 8)
          ..add('R1', 'resistor', 7, 4, rot: 1, p: {'R': 4700})
          ..add('R2', 'resistor', 16, 4, rot: 1, p: {'R': 4700})
          ..add('R3', 'resistor', 16, 14, rot: 1, p: {'R': 5600})
          ..add('U3', 'vdc', 22, 5, rot: 1, p: {'U': 12})
          ..add('U4', 'vdc', 22, 13, rot: 1, p: {'U': 12})
          ..add('GND3', 'gnd', 25, 10)
          ..wire('1,8 4,8')
          ..wire('1,12 1,13')
          ..wire('13,8 11,8 11,13')
          ..wire('11,17 11,18')
          ..wire('7,2 16,2')
          ..wire('16,2 22,2 22,3')
          ..wire('7,10 7,11 16,11')
          ..wire('16,10 16,11')
          ..wire('16,11 16,12')
          ..wire('16,16 16,17 22,17 22,15')
          ..wire('22,7 22,9')
          ..wire('22,9 22,11')
          ..wire('22,9 25,9 25,10'),
        knobs: const ['U1.U', 'U2.U', 'R3.R'],
        steps: (c) {
          final i1 = c.dcAt('VT1').i[0],
              i2 = c.dcAt('VT2').i[0],
              ut = K.kB * 300 / K.e,
              v = {
                'I_C1': i1,
                'I_C2': i2,
                'U_1': c.p('U1', 'U'),
                'U_2': c.p('U2', 'U'),
                'U_T': ut,
                'q': exp((c.p('U1', 'U') - c.p('U2', 'U')) / ut),
                'U_od': i2 * c.p('R2', 'R') - i1 * c.p('R1', 'R'),
              };
          return [
            c.st('Отношение на колекторните токове', 'Collector current ratio', r'q = \e{\frac{U_1 - U_2}{U_T}}', '', v),
            say(
              'Токове от симулацията',
              'Currents from the simulation',
              r'q = \frac{I_{C1}}{I_{C2}}',
              '${fq(i1, 'A', 3)} и ${fq(i2, 'A', 3)}',
              '${fq(i1, 'A', 3)} and ${fq(i2, 'A', 3)}',
            ),
            c.st('Изход между колекторите', 'Output between the collectors', r'U_{od} = I_{C2} R_2 - I_{C1} R_1', 'V', v),
          ];
        },
      ),
    ],
  ),
  Entry(
    'an.detector',
    Cat.analog,
    Level.university,
    const Tx('Амплитуден детектор и прецизен изправител', 'Envelope detector and precision rectifier'),
    const Tx(
      'Диодът зарежда кондензатора до върховете на сигнала, а резисторът го разрежда бавно – остава обвивката.',
      'The diode charges the capacitor to the signal peaks and the resistor discharges it slowly – the envelope remains.',
    ),
    part: 'schottky',
    formula: r'm = \frac{2 U_2}{U_c}',
    tags: 'AM демодулатор пиков детектор envelope peak demodulator',
    src: ['proakis', 'aoe:1'],
    cond: const Tx('Носещата е много по-бърза от обвивката.', 'The carrier is much faster than the envelope.'),
    limits: const Tx('Капацитетът на диода не се моделира.', 'Diode capacitance is not modelled.'),
    uses: const Tx('Радиоприемници, измерване на ниво.', 'Radio receivers, level meters.'),
    demos: [
      tran(
        'Детектор на АМ сигнал',
        'AM envelope detector',
        () => loop(
          const Ser([
            El('D1', 'schottky', {}),
            Par([
              El('C1', 'capacitor', {'C': 10e-9}),
              El('R1', 'resistor', {'R': 15000}),
            ]),
            El('U3', 'vac', {'U': 1, 'f': 19000, 'φ': 90}, true),
            El('U2', 'vac', {'U': 1, 'f': 21000, 'φ': 90}, true),
          ]),
          type: 'vac',
          p: const {'U': 3, 'f': 20000, 'φ': 90},
        ),
        (q) => 2.5e-3,
        (c) {
          final v = {'U_c': c.p('U', 'U'), 'U_2': c.p('U2', 'U'), 'f_c': c.p('U', 'f'), 'f_2': c.p('U2', 'f')};
          v['m'] = 2 * v['U_2']! / v['U_c']!;
          v['f_m'] = v['f_2']! - v['f_c']!;
          v['τ'] = c.p('R1', 'R') * c.p('C1', 'C');
          return [
            say(
              'АМ сигнал',
              'AM signal',
              null,
              'Трите източника са носещата и двете странични честоти.',
              'The three sources are the carrier and the two sidebands.',
            ),
            c.st('Дълбочина на модулация', 'Modulation index', r'm = \frac{2 U_2}{U_c}', '', v),
            c.st('Честота на съобщението', 'Message frequency', r'f_m = f_2 - f_c', 'Hz', v),
            c.st(
              'Времеконстанта',
              'Time constant',
              r'τ = R_1 C_1',
              's',
              v,
              'Ако τ е твърде голяма, изходът не успява да следва обвивката.',
              'If τ is too large the output cannot follow the envelope.',
            ),
          ];
        },
        knobs: const ['R1.R', 'C1.C'],
        probes: const [
          Probe.u('R1', label: 'u(R1)'),
          Probe.i('D1', scale: 1),
        ],
        n: 6000,
      ),
      tran(
        'Прецизен изправител с ОУ',
        'Precision op-amp rectifier',
        () => Schematic()
          ..add('U1', 'vac', 1, 9, rot: 1, p: {'U': .2, 'f': 1000})
          ..add('GND1', 'gnd', 1, 12)
          ..add('DA1', 'opamp', 9, 6)
          ..add('D1', 'diode', 15, 6)
          ..add('RL', 'resistor', 20, 8, rot: 1, p: _load)
          ..add('GND2', 'gnd', 20, 11)
          ..wire('1,7 6,7')
          ..wire('1,11 1,12')
          ..wire('12,6 13,6')
          ..wire('17,6 18,6')
          ..wire('18,6 20,6')
          ..wire('18,6 18,2 5,2 5,5 6,5')
          ..wire('20,10 20,11'),
        (q) => 2.5 / q('U1', 'f'),
        (c) => [
          c.st(
            'Амплитуда на входа',
            'Input amplitude',
            r'U_m = \sqrt{2} U_1',
            'V',
            {'U_m': sqrt(2) * c.p('U1', 'U')},
            'По-малка е от прага на диода, но се изправя точно.',
            'It is below the diode drop, yet it is rectified accurately.',
          ),
          say('Защо работи', 'Why it works', null, 'Усилвателят сам добавя падането върху диода.', 'The amplifier itself adds the diode drop.'),
        ],
        knobs: const ['U1.U', 'RL.R'],
        probes: const [
          Probe.u('U1'),
          Probe.u('RL', label: 'u(OUT)'),
        ],
        n: 3000,
      ),
    ],
  ),
  Entry(
    'an.modulator',
    Cat.analog,
    Level.university,
    const Tx('Модулатор и синхронен демодулатор', 'Modulator and synchronous demodulator'),
    const Tx(
      'Умножаването на два сигнала премества честотите. Второ умножаване със същата носеща връща съобщението.',
      'Multiplying two signals shifts their frequencies. A second multiplication by the same carrier restores the message.',
    ),
    formula: r'\cos α \cos β = \frac{\cos(α - β) + \cos(α + β)}{2}',
    tags: 'умножител смесител mixer multiplier product',
    src: ['proakis', 'haykin'],
    cond: const Tx(
      'Идеален умножител; филтърът напълно премахва високите честоти.',
      'Ideal multiplier; the filter fully removes the high frequencies.',
    ),
    uses: const Tx('Радио, измерване на слаби сигнали.', 'Radio, weak-signal measurement.'),
    demos: [
      SceneDemo(
        [
          p('A', 'амплитуда на съобщението', 'message amplitude', 'V', 1, .2, 2),
          p('f_m', 'честота на съобщението', 'message frequency', 'kHz', 1, .5, 3, scale: 1e3),
          p('f_c', 'носеща честота', 'carrier frequency', 'kHz', 15, 8, 40, scale: 1e3),
          p('φ', 'фазова грешка', 'phase error', '°', 0, 0, 85, scale: pi / 180),
        ],
        [
          o('f_1', 'долна странична', 'lower sideband', 'Hz', (v) => v['f_c'] - v['f_m']),
          o('f_2', 'горна странична', 'upper sideband', 'Hz', (v) => v['f_c'] + v['f_m']),
          o('A_o', 'възстановена амплитуда', 'recovered amplitude', 'V', (v) => v['A'] / 2 * cos(v['φ'])),
        ],
        (v) => [
          st('Долна странична честота', 'Lower side frequency', r'f_1 = f_c - f_m'),
          st('Горна странична честота', 'Upper side frequency', r'f_2 = f_c + f_m'),
          st(
            'Изход след филтъра',
            'Output after the filter',
            r'A_o = \frac{A}{2} \cos φ',
            'При 90° фазова грешка сигналът изчезва.',
            'With a 90° phase error the signal vanishes.',
          ),
        ],
        (s) {
          final a = s['A'], fm = s['f_m'] / 1e3, fc = s['f_c'] / 1e3, ph = s['φ'];
          double m(double t) => a * cos(2 * pi * fm * t);
          double x(double t) => m(t) * cos(2 * pi * fc * t);
          double d(double t) => x(t) * cos(2 * pi * fc * t + ph);
          final sh = s.t * .12;
          for (final (i, f, c, l) in [
            (0, m, C.teal, tr('съобщение', 'message')),
            (1, x, C.orange, tr('след модулатора', 'after the modulator')),
            (2, d, C.violet, tr('след умножаване и филтър', 'after multiplying and filtering')),
          ]) {
            final g = s.plot(Rect.fromLTWH(40, 22.0 + i * 88, 340, 62), 0, 2, -2.1, 2.1, x: i == 2 ? 't, ms' : '', y: 'u, V');
            g.fn((t) => f(t + sh), c.withValues(alpha: i == 2 ? .45 : 1), w: i == 0 ? 2.2 : 1.2, n: 800);
            if (i == 2) g.fn((t) => s['A_o'] * cos(2 * pi * fm * (t + sh)), C.yellow, w: 2.6);
            s.mid(l, Offset(290, 16.0 + i * 88), c: c, size: 10);
          }
        },
      ),
    ],
  ),
  Entry(
    'an.adc',
    Cat.analog,
    Level.university,
    const Tx('Аналогово-цифров преобразувател (АЦП)', 'Analogue-to-digital converter (ADC)'),
    const Tx(
      'Превръща напрежението в двоично число. При последователно приближение се проверява един бит на всяка стъпка.',
      'Turns a voltage into a binary number. Successive approximation tests one bit per step.',
    ),
    formula: r'n = \t{clamp}(\t{⌊}\frac{U_i}{U_r} 2^N\t{⌋},0,2^N-1)',
    tags: 'квантуване разредност SAR quantisation resolution',
    src: ['aoe:13', 'kundert'],
    cond: const Tx(
      'Еднополярен АЦП при Uᵣ > 0. Отсичане надолу и насищане при двата края.',
      'Unipolar ADC for positive reference. Round down and saturate at both limits.',
    ),
    limits: const Tx('Нелинейността и шумът не се моделират.', 'Non-linearity and noise are not modelled.'),
    uses: const Tx('Микроконтролери, звук, измерване.', 'Microcontrollers, audio, measurement.'),
    demos: [
      SceneDemo(
        [
          p('U_i', 'входно напрежение', 'input voltage', 'V', 3.1, 0, 5),
          p('U_r', 'опорно напрежение', 'reference voltage', 'V', 5, 5, 10),
          p('N', 'битове', 'bits', '', 4, 2, 8, integer: true),
        ],
        [
          o('q', 'стъпка', 'step size', 'V', (v) => v['U_r'] / pow(2, v['N'])),
          o('n', 'код', 'code', '', (v) => adcCode(v['U_i'], v['U_r'], v['N'])),
          o('U_n', 'напрежение за кода', 'voltage of the code', 'V', (v) => v['n'] * v['q']),
          o('ΔU', 'грешка от квантуване', 'quantisation error', 'V', (v) => z0(v['U_i'] - v['U_n'], 1e-9)),
        ],
        (v) => [
          st('Стъпка на квантуване', 'Quantisation step', r'q = \frac{U_r}{2^N}'),
          law(
            'Код',
            'Code',
            r'n = \t{clamp}(\t{⌊}\frac{U_i}{q}\t{⌋},0,2^N-1)',
            'n = ${v['n'].round()} = ${v['n'].round().toRadixString(2).padLeft(v['N'].round(), '0')}₂',
            'n = ${v['n'].round()} = ${v['n'].round().toRadixString(2).padLeft(v['N'].round(), '0')}₂',
          ),
          st('Напрежение за този код', 'Voltage of this code', r'U_n = n q'),
          st('Грешка от квантуване', 'Quantisation error', r'ΔU = U_i - U_n'),
        ],
        (s) {
          final n = s['N'].round(), g = s.plot(const Rect.fromLTWH(45, 30, 240, 205), 0, n + .5, 0, s['U_r'], x: tr('стъпка', 'step'), y: 'U, V');
          g.hline(s['U_i'], C.yellow, 'U_i');
          final k = min(n, (cyc(s.t, n + 2.5)).floor());
          var acc = 0.0;
          final bits = <int>[];
          for (var i = 0; i < n; i++) {
            final t = acc + s['U_r'] / pow(2, i + 1), hit = s['U_i'] + 1e-9 >= t;
            if (i <= k) {
              final a = g.at(i.toDouble(), t), b = g.at(i + 1.0, t);
              s.line(a, b, hit ? C.green : C.red, 2.6);
              s.line(g.at(i.toDouble(), acc), a, C.dim, 1.2, true);
              if (i < k) {
                s.mid(hit ? '1' : '0', (a + b) / 2 - const Offset(0, 10), c: hit ? C.green : C.red, bold: true, size: 13);
              }
            }
            if (hit) acc = t;
            if (i < k) bits.add(hit ? 1 : 0);
            if (i < k) s.line(g.at(i + 1.0, t), g.at(i + 1.0, acc), C.dim, 1.2, true);
          }
          s.mid(tr('код', 'code'), const Offset(340, 80), c: C.dim);
          s.mid('${bits.join()}${'·' * (n - bits.length)}', const Offset(340, 105), c: C.teal, bold: true, size: 20);
          if (k == n) s.mid('n = ${s['n'].round()}', const Offset(340, 135), c: C.text, size: 15);
          s.caption(tr('Всяка стъпка удвоява точността', 'Every step doubles the precision'));
        },
        title: const Tx('Последователно приближение', 'Successive approximation'),
      ),
      SceneDemo(
        [p('N', 'битове', 'bits', '', 3, 1, 8, integer: true), p('A', 'амплитуда (от обхвата)', 'amplitude (of range)', '', .95, .1, 1)],
        [
          o('L', 'нива', 'levels', '', (v) => pow(2, v['N']).toDouble()),
          o('SNR', 'сигнал/шум', 'signal-to-noise', 'dB', (v) => 6.02 * v['N'] + 1.76 + 20 * log(v['A']) / ln10),
        ],
        (v) => [
          st('Брой нива', 'Number of levels', r'L = 2^N'),
          st(
            'Отношение сигнал/шум',
            'Signal-to-noise ratio',
            r'\v{SNR} = 6.02 N + 1.76 + 20 \lg A',
            'Приближение, което е добро при повече битове.',
            'An approximation that is good for more bits.',
          ),
        ],
        (s) {
          final l = s['L'], g = s.plot(const Rect.fromLTWH(40, 25, 340, 145), 0, 2, -1.1, 1.1, x: 't/T', y: 'u');
          double x(double t) => s['A'] * sin(2 * pi * t);
          double q(double t) => min(l - 1, ((x(t) + 1) / 2 * l).floorToDouble()) / l * 2 - 1 + 1 / l;
          g.fn(x, C.dim, w: 1.6);
          g.fn(q, C.teal, w: 2, n: 700);
          final e = s.plot(const Rect.fromLTWH(40, 200, 340, 60), 0, 2, -1.4 / l, 1.4 / l, y: 'Δu');
          e.fn((t) => x(t) - q(t), C.red, w: 1.4, n: 700);
          final t = cyc(s.t, 8) / 4;
          g.dot(t, q(t), C.yellow);
          e.dot(t, x(t) - q(t), C.yellow);
        },
        title: const Tx('Квантуване на сигнал', 'Quantising a signal'),
      ),
    ],
  ),
  Entry(
    'an.dac',
    Cat.analog,
    Level.university,
    const Tx('Цифрово-аналогов преобразувател (ЦАП)', 'Digital-to-analogue converter (DAC)'),
    const Tx(
      'Верига R–2R дели опорното напрежение наполовина на всяко стъпало. Всеки включен бит добавя своя дял.',
      'An R–2R ladder halves the reference voltage at each stage. Every bit that is on adds its share.',
    ),
    part: 'spdt',
    formula: r'U_o = U_r \frac{n}{2^N}',
    tags: 'R-2R стълбица ladder bits',
    src: ['aoe:13', 'sedra'],
    cond: const Tx('Точни съотношения на резисторите, изход без товар.', 'Exact resistor ratios, unloaded output.'),
    uses: const Tx('Звукови карти, генератори на сигнали.', 'Sound cards, signal generators.'),
    demos: [
      dc(
        'Четириразряден R–2R',
        'Four-bit R–2R',
        _r2r,
        knobs: const ['S4.pos', 'S3.pos', 'S2.pos', 'S1.pos', 'U.U'],
        steps: (c) {
          final b = [for (var k = 1; k <= 4; k++) c.p('S$k', 'pos') > .5 ? 1.0 : 0.0],
              v = {'b_0': b[0], 'b_1': b[1], 'b_2': b[2], 'b_3': b[3], 'n': b[0] + 2 * b[1] + 4 * b[2] + 8 * b[3]};
          v['U_o'] = c.dcAt('V1').u;
          return [
            c.st(
              'Двоично число',
              'Binary number',
              r'n = 8 b_3 + 4 b_2 + 2 b_1 + b_0',
              '',
              v,
              'S4 е най-старшият бит.',
              'S4 is the most significant bit.',
            ),
            c.st(
              'Изходно напрежение',
              'Output voltage',
              r'U_o = U \frac{n}{16}',
              'V',
              v,
              'Толкова показва и волтметърът.',
              'The voltmeter shows the same.',
              2e-3,
            ),
          ];
        },
      ),
    ],
  ),
];
