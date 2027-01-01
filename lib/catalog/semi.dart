import '../circuit_solver/junction_devices.dart';
import 'curves.dart';
import 'kit.dart';

const _shc = Tx('Уравнение на Шокли при 300 K (27 °C).', 'Shockley equation at 300 K (27 °C).');
const _shl = Tx(
  'Температурните промени, капацитетът на прехода и времето за възстановяване не се моделират.',
  'Temperature changes, junction capacitance and recovery time are not modelled.',
);
const _ebc = Tx('Модел на Еберс–Мол, 27 °C, постоянен β.', 'Ebers–Moll model, 27 °C, constant β.');
const _ebl = Tx('Ефектът на Ърли, пробивът и нагряването не се моделират.', 'The Early effect, breakdown and heating are not modelled.');
const _fetc = Tx('Модел на Шихман–Ходжис (ниво 1).', 'Shichman–Hodges model (level 1).');
const _fetl = Tx(
  'Капацитетите на гейта, вътрешният диод и пробивът не се моделират.',
  'Gate capacitances, the body diode and breakdown are not modelled.',
);

const ledGreen = {'Is': 5.8e-27, 'λ': 525e-9}, ledBlue = {'Is': 8.6e-28, 'λ': 465e-9};

List<CalcStep> _shockley(Vals v) => v['U_j'] < -10 * v['n'] * v['U_T']
    ? [
        law(
          'Обратна поляризация',
          'Reverse bias',
          r'I ≈ -I_S',
          'През запушения преход тече само нищожен ток.',
          'Only a negligible current flows through the blocked junction.',
        ),
      ]
    : [
        st('Напрежение върху прехода', 'Junction voltage', r'U_j = U - I R_s'),
        st(
          'Ток по Шокли',
          'Shockley current',
          r'I = I_S (\e{\frac{U_j}{n U_T}} - 1)',
          'U_T = kT/e ≈ 25,9 mV при 300 K.',
          'U_T = kT/e ≈ 25.9 mV at 300 K.',
          1e-2,
        ),
        st('Диференциално съпротивление', 'Differential resistance', r'r_d = \frac{n U_T}{I + I_S} + R_s'),
      ];
List<Out> _shOut(String type) => [
  o('I_S', 'ток на насищане', 'saturation current', 'A', (v) => v['Is'], show: false),
  o('R_s', 'серийно съпротивление', 'series resistance', 'Ω', (v) => v['Rs'], show: false),
  o('U_T', 'топлинно напрежение', 'thermal voltage', 'V', (v) => K.kB * 300 / K.e),
  o('U_j', 'напрежение върху прехода', 'junction voltage', 'V', (v) => v['U'] - v['I'] * v['Rs']),
  o('r_d', 'диференциално съпротивление', 'differential resistance', 'Ω', (v) {
    final nvt = v['n'] * v['U_T'];
    return nvt * exp(-v['U_j'] / nvt) / v['Is'] + v['Rs'];
  }),
];

PSpec _ib(double d, double m) => p('I_B', 'базов ток', 'base current', 'µA', d, 0, m, scale: 1e-6);
PSpec _ug(double d, double m) => p('U_GS', 'напрежение гейт–сорс', 'gate–source voltage', 'V', d, 0, m);

List<CalcStep> _bjtSteps(Vals v) => [
  st(
    'Ток през товара',
    'Load current',
    r'I_C = \frac{U_0 - U_{CE}}{R}',
    'Работната точка лежи на товарната права.',
    'The operating point lies on the load line.',
  ),
  if (v['U_CE'] > .4 && v['I_B'] > 0)
    st('Активен режим', 'Active mode', r'I_C = β I_B', null, null, 1e-2)
  else
    law(v['I_B'] > 0 ? 'Насищане' : 'Запушен', v['I_B'] > 0 ? 'Saturation' : 'Cut-off', v['I_B'] > 0 ? r'I_C < β I_B' : r'I_C ≈ 0'),
  st('Мощност в транзистора', 'Transistor power', r'P = U_{CE} I_C'),
];

List<CalcStep> _fetSteps(Vals v) {
  final ov = v['U_ov'], tri = v['U_DS'] < ov;
  return [
    st('Превишение над прага', 'Overdrive', r'U_{ov} = U_{GS} - U_t'),
    if (ov <= 0)
      law('Запушен', 'Cut-off', r'I_D = 0')
    else if (tri)
      st('Линейна област', 'Triode region', r'I_D = K (U_{ov} U_{DS} - \frac{U_{DS}^2}{2})(1 + λ U_{DS})', null, null, 1e-3)
    else
      st('Област на насищане', 'Saturation region', r'I_D = \frac{K}{2} U_{ov}^2 (1 + λ U_{DS})', null, null, 1e-3),
    st('Мощност в транзистора', 'Transistor power', r'P = U_{DS} I_D'),
  ];
}

Schematic _gateScr() => Schematic()
  ..add('UG', 'pulse', 2, 14, rot: 1, p: {'U': 5, 'f': 1, 'D': .02, 'td': .1})
  ..add('R1', 'resistor', 5, 11, p: {'R': 220})
  ..add('VS1', 'scr', 10, 10, rot: 1)
  ..add('HL1', 'lamp', 10, 5, rot: 1, p: {'Un': 12, 'Pn': 5})
  ..add('U', 'vdc', 17, 7, rot: 1, p: {'U': 12})
  ..add('S1', 'tswitch', 17, 13, rot: 1, p: {'t0': .35, 'on': 1})
  ..wire('2,12 2,11 3,11')
  ..wire('7,11 8,11')
  ..wire('17,5 17,2 10,2 10,3')
  ..wire('10,7 10,8')
  ..wire('17,9 17,11')
  ..wire('10,12 10,17')
  ..wire('10,17 17,17 17,15')
  ..wire('2,16 2,17 10,17');

Schematic _dimmer(String type) => Schematic()
  ..add('U', 'vac', 19, 10, rot: 1, p: {'U': 230, 'f': 50})
  ..add('HL1', 'lamp', 12, 4, rot: 1, p: {'Un': 230, 'Pn': 60, 'τ': .1})
  ..add('RP1', 'rheostat', 8, 8, p: {'R': 100000, 'k': .4})
  ..add('VD1', 'diac', 7, 13)
  ..add('C1', 'capacitor', 4, 16, rot: 1, p: {'C': 100e-9})
  ..add('VS1', type, 12, 12, rot: 1, p: {'Ron': .1})
  ..wire('19,8 19,1 12,1 12,2')
  ..wire('12,6 12,8')
  ..wire('12,8 12,10')
  ..wire('12,8 10,8')
  ..wire('6,8 4,8 4,13')
  ..wire('4,13 5,13')
  ..wire('4,13 4,14')
  ..wire('9,13 10,13')
  ..wire('12,14 12,19')
  ..wire('4,18 4,19 12,19')
  ..wire('12,19 19,19 19,12');

List<CalcStep> _dimSteps(CircuitCtx c) {
  final e = c.end, T = 1 / c.p('U', 'f'), f = c.p('U', 'f');
  final rms = c.rmsOf((t) => c.at('HL1', t).u, e - T, e);
  var t0 = 0.0;
  for (var i = 0; i < 500; i++) {
    final t = e - T + T / 2 * i / 500;
    if (c.at('HL1', t).cur.abs() > 1e-3) {
      t0 = t - (e - T);
      break;
    }
  }
  final v = {
    'α': t0 * f * 360,
    't_α': t0,
    'f': f,
    'R_1': c.p('RP1', 'R') * c.p('RP1', 'k'),
    'τ': c.p('RP1', 'R') * c.p('RP1', 'k') * c.p('C1', 'C'),
    'U_{ef}': rms,
    'U_ef': rms,
    'x': (rms / c.p('U', 'U')),
  };
  return [
    c.st('Времеконстанта на управлението', 'Control time constant', r'τ = R_1 C_1', 's', v),
    say(
      'Отпушване през диака',
      'Triggering through the diac',
      r'u_C = U_{BO}',
      'Когато кондензаторът достигне напрежението на диака, той се разрежда през гейта.',
      'When the capacitor reaches the diac voltage it discharges through the gate.',
    ),
    if (t0 > 0) c.st('Ъгъл на отпушване', 'Firing angle', r'α = 360 f t_α', '°', v),
    say(
      'Ефективно напрежение върху лампата',
      'RMS lamp voltage',
      null,
      '${fq(rms, 'V', 3)}, т.е. ${fmt(v['x']! * 100, 3)} % от мрежовото. Лампата свети по-слабо, а излишъкът не се губи в резистор.',
      '${fq(rms, 'V', 3)}, i.e. ${fmt(v['x']! * 100, 3)} % of the mains. The lamp dims without wasting the rest in a resistor.',
    ),
  ];
}

Schematic _opto(String u1, Map<String, double> p1) => Schematic()
  ..add('U1', u1, 2, 8, rot: 1, p: p1)
  ..add('R1', 'resistor', 5, 4, p: {'R': 330})
  ..add('OC1', 'opto', 11, 8)
  ..add('R2', 'resistor', 17, 4, p: {'R': 2200})
  ..add('U2', 'vdc', 20, 8, rot: 1, p: {'U': 12})
  ..wire('2,6 2,4 3,4')
  ..wire('7,4 8,4 8,7')
  ..wire('8,9 8,12 2,12 2,10')
  ..wire('14,7 14,4 15,4')
  ..wire('19,4 20,4 20,6')
  ..wire('14,9 14,12 20,12 20,10');

final semi = <Entry>[
  Entry(
    'sd.diode',
    Cat.semi,
    Level.basic,
    const Tx('Диод', 'Diode'),
    const Tx(
      'Пропуска ток само в едната посока. При права поляризация токът расте експоненциално с напрежението.',
      'Passes current in one direction only. Under forward bias the current grows exponentially with voltage.',
    ),
    part: 'diode',
    formula: r'I = I_S (\e{\frac{U}{n U_T}} - 1)',
    tags: 'p-n преход шокли junction shockley',
    src: ['sze', 'aoe:1', 'sedra'],
    cond: _shc,
    limits: _shl,
    uses: const Tx('Изправяне, защита, логически схеми.', 'Rectification, protection, logic.'),
    demos: [
      dc(
        'Права и обратна посока',
        'Forward and reverse',
        () => loop(
          Par([
            Ser([const El('D1', 'diode', {}), r('R1', 470)]),
            Ser([const El('D2', 'diode', {}, true), r('R2', 470)]),
          ]),
          p: const {'U': 9},
        ),
        knobs: const ['U.U', 'R1.R', 'R2.R'],
      ),
      ivScene('diode', const ['Is', 'n', 'Rs'], u: .65, u0: -1, u1: 1, i0: -5e-3, i1: .05, steps: _shockley, more: _shOut('diode')),
    ],
  ),
  Entry(
    'sd.rectifier',
    Cat.semi,
    Level.school,
    const Tx('Изправителен диод', 'Rectifier diode'),
    const Tx(
      'Мощен диод за мрежова честота. Пропуска само положителните полувълни.',
      'A power diode for mains frequency. It passes only the positive half-waves.',
    ),
    part: 'diode',
    formula: r'U_{sr} = \frac{U_m}{π}',
    tags: 'еднополупериоден half-wave rectifier 1N4007',
    src: ['mohan', 'aoe:9'],
    cond: _shc,
    limits: _shl,
    uses: const Tx('Захранващи блокове, зарядни устройства.', 'Power supplies, chargers.'),
    demos: [
      tran(
        'Еднополупериодно изправяне',
        'Half-wave rectification',
        () => loop(Ser([const El('D1', 'diode', {}), r('R1', 100)]), type: 'vac', p: const {'U': 24, 'f': 50}),
        (q) => 3 / q('U', 'f'),
        (c) {
          final e = c.end, um = c.p('U', 'U') * sqrt(2), av = c.mean((t) => c.at('R1', t).u, 0, e, 3000);
          return [
            c.st('Амплитуда на входа', 'Input amplitude', r'U_m = \sqrt{2} U', 'V', {'U_m': um}),
            c.st('Средна стойност за идеален диод', 'Average for an ideal diode', r'U_{sr} = \frac{U_m}{π}', 'V', {'U_m': um, 'U_sr': um / pi}),
            say(
              'Действителна средна стойност',
              'Actual average',
              null,
              '${fq(av, 'V', 3)} – по-малка заради пада върху диода.',
              '${fq(av, 'V', 3)} – lower because of the diode drop.',
            ),
          ];
        },
        knobs: const ['U.U', 'R1.R', 'U.f'],
        probes: const [Probe.u('U'), Probe.u('R1')],
      ),
    ],
  ),
  Entry(
    'sd.zener',
    Cat.semi,
    Level.school,
    const Tx('Ценеров диод', 'Zener diode'),
    const Tx(
      'При обратно включване поддържа почти постоянно напрежение след пробива. Така се получава прост стабилизатор.',
      'Reverse-biased, it holds an almost constant voltage after breakdown. This gives a simple regulator.',
    ),
    part: 'zener',
    formula: r'R_1 = \frac{U - U_Z}{I_Z + I_R}',
    tags: 'стабилитрон пробив стабилизатор zener regulator breakdown',
    src: ['aoe:1', 'sedra'],
    cond: const Tx('Експоненциален модел на пробива, 27 °C.', 'Exponential breakdown model, 27 °C.'),
    limits: _shl,
    uses: const Tx('Опорно напрежение, защита.', 'Voltage reference, protection.'),
    demos: [
      dc(
        'Параметричен стабилизатор',
        'Zener regulator',
        () => loop(
          Ser([
            r('R1', 220),
            Par([
              const El('DZ1', 'zener', {'Uz': 5.1}, true),
              r('R2', 1000),
            ]),
          ]),
          p: const {'U': 12},
        ),
        knobs: const ['U.U', 'R1.R', 'R2.R', 'DZ1.Uz'],
      ),
      ivScene('zener', const ['Uz', 'Is', 'Rs'], u: -5.2, u0: -10, u1: 1, i0: -.05, i1: .05, c: C.orange),
    ],
  ),
  Entry(
    'sd.schottky',
    Cat.semi,
    Level.university,
    const Tx('Диод на Шотки', 'Schottky diode'),
    const Tx(
      'Преход метал–полупроводник с малък прав пад (0,2–0,4 V) и бързо превключване.',
      'A metal–semiconductor junction with a low forward drop (0.2–0.4 V) and fast switching.',
    ),
    part: 'schottky',
    formula: r'P = U_F I',
    tags: 'малък пад бърз fast low drop',
    src: ['sze', 'aoe:1'],
    cond: _shc,
    limits: const Tx(
      'По-големият обратен ток не зависи от температурата в модела.',
      'The larger reverse current does not vary with temperature in the model.',
    ),
    uses: const Tx('Импулсни захранвания, защита от обратен поляритет.', 'Switching supplies, reverse-polarity protection.'),
    demos: [
      dc(
        'Шотки срещу обикновен диод',
        'Schottky versus ordinary diode',
        () => loop(
          Par([
            Ser([const El('D1', 'schottky', {}), r('R1', 10)]),
            Ser([const El('D2', 'diode', {}), r('R2', 10)]),
          ]),
          p: const {'U': 5},
        ),
        knobs: const ['U.U', 'R1.R', 'R2.R'],
        note: const Tx('Сравнете пада и загубите върху D1 и D2.', 'Compare the drops and losses of D1 and D2.'),
      ),
      ivScene('schottky', const ['Is', 'n', 'Rs'], u: .3, u0: -1, u1: .8, i0: -.05, i1: 1, steps: _shockley, more: _shOut('schottky')),
    ],
  ),
  Entry(
    'sd.led',
    Cat.semi,
    Level.basic,
    const Tx('Светодиод', 'LED'),
    const Tx(
      'Електрон и дупка се рекомбинират и излъчват фотон. Цветът зависи от ширината на забранената зона. Нужен е ограничаващ резистор.',
      'An electron and a hole recombine and emit a photon. The colour depends on the band gap. A limiting resistor is required.',
    ),
    part: 'led',
    formula: r'R = \frac{U - U_{LED}}{I}',
    tags: 'светлина резистор light emitting',
    src: ['aoe:12', 'sze'],
    cond: _shc,
    limits: const Tx('Яркостта е пропорционална на тока; нагряването се пренебрегва.', 'Brightness is proportional to current; heating is ignored.'),
    uses: const Tx('Индикация, осветление.', 'Indicators, lighting.'),
    demos: [
      dc(
        'Светодиод с резистор',
        'LED with a resistor',
        () => loop(Ser([r('R1', 330), const El('LED1', 'led', {})]), p: const {'U': 9}),
        knobs: const ['U.U', 'R1.R', 'LED1.λ'],
        steps: (c) => [
          c.st(
            'Необходим резистор за 20 mA',
            'Resistor needed for 20 mA',
            r'R_x = \frac{U - U_{LED1}}{0.02}',
            'Ω',
            {'R_x': (c.p('U', 'U') - c.env['U_LED1']!) / .02},
            'За пада е взета сегашната стойност.',
            'The present drop is used.',
          ),
        ],
      ),
      ivScene('led', const ['Is', 'n', 'Rs'], u: 1.9, u0: 0, u1: 3.5, i1: .04, steps: _shockley, more: _shOut('led'), c: C.red),
      SceneDemo(
        [
          p('λ', 'дължина на вълната', 'wavelength', 'nm', 525, 400, 680, scale: 1e-9),
          p('I', 'ток', 'current', 'mA', 20, 1, 30, scale: 1e-3),
          p('η', 'квантов добив', 'quantum efficiency', '', .4, .05, .8),
        ],
        [
          o('E_g', 'енергия на фотона', 'photon energy', 'J', (v) => K.h * K.c / v['λ']),
          o('U_g', 'минимално напрежение', 'minimum voltage', 'V', (v) => v['E_g'] / K.e),
          o('N', 'фотони в секунда', 'photons per second', '1/s', (v) => v['η'] * v['I'] / K.e),
          o('P', 'излъчена мощност', 'emitted power', 'W', (v) => v['N'] * v['E_g']),
        ],
        (v) => [
          st('Енергия на фотона', 'Photon energy', r'E_g = \frac{h c}{λ}'),
          st('Съответно напрежение', 'Corresponding voltage', r'U_g = \frac{E_g}{e}'),
          st('Фотони в секунда', 'Photons per second', r'N = \frac{η I}{e}'),
          st('Излъчена мощност', 'Emitted power', r'P = N E_g'),
        ],
        (s) {
          final col = wavelengthColor(s['λ'] * 1e9), gap = 55 + s['U_g'] * 18;
          final yc = 150 - gap / 2, yv = 150 + gap / 2;
          s.rect(Rect.fromLTRB(30, yc - 34, 290, yc), C.blue.withValues(alpha: .22), fill: true);
          s.rect(Rect.fromLTRB(30, yv, 290, yv + 34), C.orange.withValues(alpha: .22), fill: true);
          s.line(Offset(30, yc), Offset(290, yc), C.blue, 2);
          s.line(Offset(30, yv), Offset(290, yv), C.orange, 2);
          s.text(tr('зона на проводимост', 'conduction band'), Offset(35, yc - 46), align: -1, size: 11, c: C.blue);
          s.text(tr('валентна зона', 'valence band'), Offset(35, yv + 46), align: -1, size: 11, c: C.orange);
          final n = max(2, s.q.particles > 0 ? 3 + s['I'] * 250 : 2).round();
          for (var i = 0; i < n; i++) {
            final u = (s.t * .45 + i / n) % 1, x = 160 + 60 * (rnd(i) - .5);
            if (u < .4) {
              final q = u / .4;
              s.ball(Offset(290 - (290 - x) * q, yc - 10), 5, C.blue, '−');
              s.ball(Offset(30 + (x - 30) * q, yv + 10), 5, C.orange, '+');
            } else {
              final q = (u - .4) / .6;
              if (q < .15) s.line(Offset(x, yc), Offset(x, yv), col, 2);
              if (i / n < s['η'] || i == 0) {
                final o = Offset(x + 210 * q, 150 - 40 * (rnd(i + 9) - .5) * 4 * q);
                s.poly([for (var k = -14; k <= 14; k++) o + Offset(k.toDouble(), 5 * sin(k * 2.6 * 500 / (s['λ'] * 1e9) * .55))], col, w: 1.8);
                s.glow(o, 14, col, .5);
              }
            }
          }
          s.dim(Offset(312, yc), Offset(312, yv), 'E_g');
          s.glow(const Offset(360, 60), 30, col, .3 + s['I'] * 22);
          s.circle(const Offset(360, 60), 11, col, fill: true);
          s.mid(fq(s['U_g'], 'eV', 3), const Offset(345, 215), c: C.yellow, bold: true, size: 14);
          s.caption(tr('Всеки фотон отнася енергия, равна на ширината на зоната', 'Each photon carries away the band-gap energy'));
        },
        title: const Tx('Рекомбинация и фотони', 'Recombination and photons'),
      ),
    ],
  ),
  Entry(
    'sd.rgb',
    Cat.semi,
    Level.school,
    const Tx('RGB светодиод', 'RGB LED'),
    const Tx(
      'Три кристала в един корпус. Чрез токовете им се смесват цветовете.',
      'Three chips in one package. Their currents set the mixed colour.',
    ),
    part: 'rgb',
    formula: r'R_i = \frac{U - U_{Fi}}{I_i}',
    tags: 'цвят смесване color mixing additive',
    src: ['aoe:12'],
    cond: _shc,
    limits: const Tx('Цветът на екрана е приближение.', 'The on-screen colour is an approximation.'),
    uses: const Tx('Дисплеи, декоративно осветление.', 'Displays, decorative lighting.'),
    demos: [
      dc(
        'Общ анод, три резистора',
        'Common anode, three resistors',
        () => loop(
          Par([
            Ser([r('R1', 150), const El('LED1', 'led', {})]),
            Ser([r('R2', 100), const El('LED2', 'led', ledGreen)]),
            Ser([r('R3', 100), const El('LED3', 'led', ledBlue)]),
          ]),
          p: const {'U': 5},
        ),
        knobs: const ['R1.R', 'R2.R', 'R3.R', 'U.U'],
      ),
      SceneDemo(
        [
          p('D_R', 'запълване – червено', 'duty – red', '', .8, 0, 1),
          p('D_G', 'запълване – зелено', 'duty – green', '', .5, 0, 1),
          p('D_B', 'запълване – синьо', 'duty – blue', '', .3, 0, 1),
          p('I_m', 'ток на кристал', 'current per chip', 'mA', 20, 5, 30, scale: 1e-3),
        ],
        [o('I', 'общ среден ток', 'total average current', 'A', (v) => v['I_m'] * (v['D_R'] + v['D_G'] + v['D_B']))],
        (v) => [
          st(
            'Общ среден ток',
            'Total average current',
            r'I = I_m (D_R + D_G + D_B)',
            'Средната яркост на всеки цвят е пропорционална на запълването.',
            'The average brightness of each colour is proportional to the duty cycle.',
          ),
        ],
        (s) {
          Color mix(double r, double g, double b) =>
              Color.fromARGB(255, (255 * pow(r, 1 / 2.2)).round(), (255 * pow(g, 1 / 2.2)).round(), (255 * pow(b, 1 / 2.2)).round());
          final a = [
            (const Offset(110, 95), 'D_R', mix(s['D_R'], 0, 0)),
            (const Offset(150, 160), 'D_G', mix(0, s['D_G'], 0)),
            (const Offset(70, 160), 'D_B', mix(0, 0, s['D_B'])),
          ];
          for (final (o, k, c) in a) {
            s.glow(o, 62, c, .85);
            s.mid(k, o, bold: true, size: 13);
          }
          final m = mix(s['D_R'], s['D_G'], s['D_B']);
          s.glow(const Offset(110, 140), 40, m, 1);
          s.rect(const Rect.fromLTWH(20, 225, 180, 34), m, fill: true, round: 8);
          s.rect(const Rect.fromLTWH(20, 225, 180, 34), C.line, round: 8);
          for (final (i, k, c) in [(0, 'D_R', C.red), (1, 'D_G', C.green), (2, 'D_B', C.blue)]) {
            final y = 70.0 + i * 70;
            s.line(Offset(225, y), Offset(385, y), C.grid);
            final pts = <Offset>[];
            for (var x = 0.0; x <= 160; x += 1) {
              final ph = (x / 53 + s.t * .5) % 1;
              pts.add(Offset(225 + x, y - (ph < s[k] ? 34 : 0)));
            }
            s.poly(pts, c, w: 2);
            s.text(k, Offset(380, y + 12), align: 1, c: c, size: 11);
          }
        },
        title: const Tx('Смесване с ШИМ', 'Mixing with PWM'),
      ),
      dc(
        'Един корпус с общ анод',
        'Single common-anode package',
        () => Schematic()
          ..add('U', 'vdc', 0, 4, rot: 1, p: {'U': 5})
          ..add('D1', 'rgb', 6, 0)
          ..add('R1', 'resistor', 13, -4, p: {'R': 150})
          ..add('R2', 'resistor', 13, 0, p: {'R': 220})
          ..add('R3', 'resistor', 13, 4, p: {'R': 330})
          ..wire('0,2 0,0 4,0')
          ..wire('8,-2 9,-2 9,-4 11,-4')
          ..wire('8,0 11,0')
          ..wire('8,2 9,2 9,4 11,4')
          ..wire('15,-4 18,-4 18,0')
          ..wire('15,0 18,0')
          ..wire('18,0 18,4')
          ..wire('15,4 18,4')
          ..wire('18,4 18,8 0,8 0,6'),
        knobs: const ['R1.R', 'R2.R', 'R3.R'],
        steps: (c) {
          final d = c.dcAt('D1');
          return [
            c.st('Ток на анода', 'Anode current', 'I_a = I_r + I_g + I_b', 'A', {'I_a': d.i[0], 'I_r': -d.i[1], 'I_g': -d.i[2], 'I_b': -d.i[3]}),
          ];
        },
      ),
    ],
  ),
  Entry(
    'sd.photodiode',
    Cat.semi,
    Level.university,
    const Tx('Фотодиод', 'Photodiode'),
    const Tx(
      'Погълнатите фотони създават двойки електрон–дупка и ток, пропорционален на светлината.',
      'Absorbed photons create electron–hole pairs and a current proportional to the light.',
    ),
    part: 'photodiode',
    formula: r'I_{ph} = S E_e A',
    tags: 'светлина детектор light detector responsivity',
    src: ['sze', 'fraden', 'aoe:12'],
    cond: const Tx('Линеен фототок; Шокли за тъмната характеристика.', 'Linear photocurrent; Shockley dark characteristic.'),
    limits: const Tx('Бързодействието и шумът не се моделират.', 'Speed and noise are not modelled.'),
    uses: const Tx('Приемници, дистанционни управления, измерване.', 'Receivers, remote controls, measurement.'),
    demos: [
      dc(
        'Обратно включен фотодиод',
        'Reverse-biased photodiode',
        () => loop(Ser([const El('PD1', 'photodiode', {}, true), r('R1', 100000)]), p: const {'U': 9}),
        knobs: const ['PD1.Ee', 'R1.R', 'U.U'],
      ),
      ivScene(
        'photodiode',
        const ['Ee', 'S', 'A'],
        u: -1,
        u0: -2,
        u1: .7,
        i0: -2e-4,
        i1: 1e-4,
        grow: (v) => v['Ee'] * v['S'] * v['A'] * 1.25 / 2e-4,
        more: [o('I_ph', 'фототок', 'photocurrent', 'A', (v) => v['Ee'] * v['S'] * v['A'])],
        steps: (v) => [
          law(
            'Обща характеристика',
            'Overall characteristic',
            r'I = I_D - I_{ph}',
            'Светлината измества цялата характеристика надолу.',
            'Light shifts the whole curve downwards.',
          ),
        ],
      ),
    ],
  ),
  Entry(
    'sd.laser',
    Cat.semi,
    Level.university,
    const Tx('Лазерен диод', 'Laser diode'),
    const Tx(
      'Над праговия ток стимулираното излъчване надделява и мощността расте линейно.',
      'Above the threshold current stimulated emission dominates and the power rises linearly.',
    ),
    part: 'laser',
    formula: r'P = η_d \frac{h c}{λ e}(I - I_{th})',
    tags: 'лазер стимулирано излъчване threshold stimulated emission',
    src: ['agrawal', 'sze'],
    cond: const Tx('Линеен режим над прага, постоянна температура.', 'Linear regime above threshold, constant temperature.'),
    limits: const Tx('Под прага мощността (спонтанно излъчване) е показана като нула.', 'Below threshold the (spontaneous) power is shown as zero.'),
    uses: const Tx('Оптични комуникации, четци, показалки.', 'Optical links, readers, pointers.'),
    demos: [
      SceneDemo(
        [
          p('I', 'ток', 'current', 'mA', 40, 0, 100, scale: 1e-3),
          p('I_th', 'прагов ток', 'threshold current', 'mA', 20, 5, 50, scale: 1e-3),
          p('η', 'диференциален добив', 'slope quantum efficiency', '', .6, .1, .9),
          p('λ', 'дължина на вълната', 'wavelength', 'nm', 650, 400, 680, scale: 1e-9),
        ],
        [
          o('S', 'наклон', 'slope', 'W/A', (v) => v['η'] * K.h * K.c / (v['λ'] * K.e)),
          o('P', 'светлинна мощност', 'optical power', 'W', (v) => max(0, v['S'] * (v['I'] - v['I_th']))),
        ],
        (v) => [
          st('Наклон на характеристиката', 'Slope efficiency', r'S = \frac{η h c}{λ e}'),
          if (v['I'] > v['I_th'])
            st('Светлинна мощност', 'Optical power', r'P = S (I - I_{th})')
          else
            law(
              'Под прага няма лазерно излъчване',
              'No lasing below threshold',
              r'I < I_{th}',
              'Усилването е по-малко от загубите в резонатора.',
              'The gain is smaller than the cavity losses.',
            ),
        ],
        (s) {
          final col = wavelengthColor(s['λ'] * 1e9), on = s['I'] > s['I_th'];
          final g = s.plot(const Rect.fromLTWH(45, 160, 335, 100), 0, 100, 0, .1 * s['S'] * 1e3, x: 'I, mA', y: 'P, mW');
          g.fn((x) => max(0, s['S'] * (x * 1e-3 - s['I_th']) * 1e3), col, w: 2.6, n: 300);
          g.vline(s['I_th'] * 1e3, C.dim, 'I_{th}');
          g.dot(s['I'] * 1e3, s['P'] * 1e3, C.yellow, guides: true, label: fq(s['P'], 'W', 3));
          s.rect(const Rect.fromLTWH(60, 50, 150, 60), const Color(0xFF24364F), fill: true, round: 4);
          s.rect(const Rect.fromLTWH(60, 74, 150, 12), col.withValues(alpha: on ? .75 : .15 + s['I'] / s['I_th'] * .2), fill: true);
          s.line(const Offset(60, 46), const Offset(60, 114), C.text, 3);
          s.line(const Offset(210, 46), const Offset(210, 114), C.dim, 3);
          s.mid(tr('резонатор', 'cavity'), const Offset(135, 126), size: 11, c: C.dim);
          final n = on ? 3 + ((s['I'] - s['I_th']) * 160).round() : 2;
          for (var i = 0; i < n; i++) {
            final u = (s.t * .5 + i / n) % 1;
            if (on) {
              final o = Offset(80 + 300 * u, 80);
              s.poly([for (var k = -16; k <= 16; k++) o + Offset(k.toDouble(), 6 * sin((o.dx + k) * .55 - s.t * 8))], col, w: 1.8);
            } else {
              final a = rnd(i + (s.t * .5 + i / n).floor() * 7) * 2 * pi, o = Offset(135 + 60 * u * cos(a), 80 + 60 * u * sin(a));
              s.poly(
                [for (var k = -8; k <= 8; k++) o + Offset(k * cos(a) - 3 * sin(k * .8) * sin(a), k * sin(a) + 3 * sin(k * .8) * cos(a))],
                col.withValues(alpha: .6),
                w: 1.2,
              );
            }
          }
          if (on) s.line(const Offset(212, 80), const Offset(392, 80), col.withValues(alpha: .35), 10);
          s.caption(
            on
                ? tr('Стимулирано излъчване: еднакви фотони във фаза', 'Stimulated emission: identical photons in phase')
                : tr('Спонтанно излъчване: случайни посоки и фази', 'Spontaneous emission: random directions and phases'),
          );
        },
      ),
      dc(
        'Виртуален излъчвател с ограничител',
        'Virtual emitter with limiter',
        () => loop(Ser([r('R1', 82), const El('D1', 'laser')]), p: const {'U': 5}),
        knobs: const ['R1.R', 'D1.Ith', 'D1.η', 'D1.λ'],
        steps: (c) {
          final d = c.dcAt('D1'), delta = max(0.0, d.cur - d.p['Ith']!);
          return [
            c.st(
              'Стимулирана мощност',
              'Stimulated power',
              r'P_o = η h c I_d / (λ e)',
              'W',
              {'P_o': laserPower(d.p, d.cur), 'η': d.p['η']!, 'h': K.h, 'c': K.c, 'e': K.e, 'λ': d.p['λ']!, 'I_d': delta},
              'I_d е токът над прага или нула. Използвайте само виртуално. Реален лъч може да увреди очите.',
              'I_d is current above threshold or zero. Virtual use only. A real beam may injure eyes.',
            ),
          ];
        },
      ),
    ],
  ),
  Entry(
    'sd.varicap',
    Cat.semi,
    Level.university,
    const Tx('Варикап', 'Varactor diode'),
    const Tx(
      'Обратното напрежение разширява обеднената зона и намалява капацитета. Така честотата се управлява с напрежение.',
      'Reverse voltage widens the depletion layer and reduces the capacitance, so a frequency can be controlled by voltage.',
    ),
    part: 'varicap',
    formula: r'C = \frac{C_0}{(1 + U_R/φ)^m}',
    tags: 'варактор настройка VCO tuning depletion',
    src: ['sze', 'aoe'],
    cond: const Tx('Обратна поляризация.', 'Reverse bias.'),
    limits: const Tx(
      'Сцената пренебрегва серийното съпротивление. Схемата го включва.',
      'The scene ignores series resistance. The circuit includes it.',
    ),
    uses: const Tx('Радионастройка, генератори, FM модулатори.', 'Radio tuning, oscillators, FM modulators.'),
    demos: [
      SceneDemo(
        [
          p('U_R', 'обратно напрежение', 'reverse voltage', 'V', 6, 0, 28),
          p('C_0', 'капацитет при 0 V', 'capacitance at 0 V', 'pF', 47, 5, 500, scale: 1e-12, log: true),
          p('φ', 'контактна разлика', 'built-in potential', 'V', .7, .4, 1),
          p('m', 'показател', 'grading exponent', '', .5, .33, 1.5),
          p('L', 'индуктивност на кръга', 'tank inductance', 'nH', 100, 10, 1000, scale: 1e-9, log: true),
        ],
        [
          o('C', 'капацитет', 'capacitance', 'F', (v) => v['C_0'] / pow(1 + v['U_R'] / v['φ'], v['m'])),
          o('f_0', 'резонансна честота', 'resonant frequency', 'Hz', (v) => 1 / (2 * pi * sqrt(v['L'] * v['C']))),
        ],
        (v) => [
          st('Капацитет на прехода', 'Junction capacitance', r'C = \frac{C_0}{(1 + \frac{U_R}{φ})^m}'),
          st('Честота на трептящия кръг', 'Tank frequency', r'f_0 = \frac{1}{2π\sqrt{L C}}'),
        ],
        (s) {
          final w = 12 + 60 * (1 - s['C'] / s['C_0']);
          s.rect(const Rect.fromLTWH(30, 45, 170, 80), C.orange.withValues(alpha: .3), fill: true);
          s.rect(const Rect.fromLTWH(115, 45, 85, 80), C.blue.withValues(alpha: .35), fill: true);
          s.rect(Rect.fromCenter(center: const Offset(115, 85), width: w * 2, height: 80), C.bg.withValues(alpha: .85), fill: true);
          for (var i = 0; i < 5; i++) {
            for (var x = 115 - w + 6; x < 111; x += 11) {
              s.mid('−', Offset(x, 53.0 + i * 16), size: 10, c: C.blue);
            }
            for (var x = 121.0; x < 115 + w - 3; x += 11) {
              s.mid('+', Offset(x, 53.0 + i * 16), size: 10, c: C.red);
            }
          }
          s.mid('p', const Offset(38, 135), c: C.orange, bold: true);
          s.mid('n', const Offset(192, 135), c: C.blue, bold: true);
          s.mid(tr('обеднена зона', 'depletion layer'), const Offset(115, 33), size: 11, c: C.dim);
          final g = s.plot(const Rect.fromLTWH(45, 165, 335, 95), 0, 28, 0, s['C_0'] * 1.05e12, x: 'U_R, V', y: 'C, pF');
          g.fn((x) => s['C_0'] / pow(1 + x / s['φ'], s['m']) * 1e12, C.teal, w: 2.4);
          g.dot(s['U_R'], s['C'] * 1e12, C.yellow, guides: true, label: fq(s['C'], 'F', 3));
          s.mid('f_0 = ${fq(s['f_0'], 'Hz', 4)}', const Offset(300, 50), c: C.yellow, bold: true, size: 15);
          s.poly([for (var i = 0; i <= 140; i++) Offset(230.0 + i, 95 + 18 * sin(i * .09 * pow(s['C_0'] / s['C'], .5) - s.t * 4))], C.yellow, w: 1.8);
        },
      ),
      acs(
        'Малък сигнал при обратно напрежение',
        'Reverse-biased small signal',
        () => loop(Ser([r('R1', 1000), const El('D1', 'varicap')]), type: 'vac', p: const {'U': .01, 'f': 100000}),
        (c) {
          final p = c.sim.sch.part('D1').p;
          return [
            c.st(
              'Капацитет при избраната работна точка',
              'Capacitance at selected bias',
              r'C = C_0 / (1 + U_r / φ)^m',
              'F',
              {'C': VaractorModel.capacitance(p, -p['Ur']!), 'C_0': p['C0']!, 'φ': p['φ']!, 'U_r': p['Ur']!, 'm': p['m']!},
              'В AC задаваме поляризацията отделно. В преходен режим се интегрира зарядът от действителното напрежение.',
              'AC bias is specified separately. Transients track junction charge at the solved voltage.',
            ),
          ];
        },
        knobs: const ['D1.Ur', 'D1.C0', 'U.f'],
        probes: const [Probe.u('D1'), Probe.i('D1')],
      ),
    ],
  ),
  Entry(
    'sd.tvs',
    Cat.semi,
    Level.university,
    const Tx('TVS диод', 'TVS diode'),
    const Tx(
      'Ограничава кратки пренапрежения за пикосекунди и пази чувствителните входове.',
      'Clamps short overvoltages within picoseconds and protects sensitive inputs.',
    ),
    part: 'tvs',
    formula: r'U_{cl} ≈ U_{BR} + I r_d',
    tags: 'защита пренапрежение ESD surge protection clamp',
    src: ['aoe:9', 'sze'],
    cond: const Tx('Експоненциален модел на пробива.', 'Exponential breakdown model.'),
    limits: const Tx('Допустимата импулсна енергия не се следи.', 'The pulse energy rating is not tracked.'),
    uses: const Tx('USB и автомобилна електроника.', 'USB and automotive electronics.'),
    demos: [
      tran(
        'Защита на вход',
        'Input protection',
        () => loop(
          Ser([
            r('R1', 10),
            Par([
              const El('TVS1', 'tvs', {'Uz': 15}, true),
              r('R2', 1000),
            ]),
          ]),
          type: 'pulse',
          p: const {'U': 60, 'f': 1000, 'D': .3, 'td': 2e-4},
        ),
        (q) => 3 / q('U', 'f'),
        (c) {
          final (_, hi) = c.range((t) => c.at('R2', t).u, 0, c.end);
          return [
            say('Импулс на входа', 'Input pulse', null, 'Амплитуда ${fq(c.p('U', 'U'), 'V', 3)}.', 'Amplitude ${fq(c.p('U', 'U'), 'V', 3)}.'),
            say(
              'Ограничено напрежение',
              'Clamped voltage',
              r'U_{cl} ≈ U_{BR} + I r_d',
              'Товарът получава най-много ${fq(hi, 'V', 3)}.',
              'The load sees at most ${fq(hi, 'V', 3)}.',
            ),
          ];
        },
        knobs: const ['U.U', 'TVS1.Uz', 'R1.R'],
        probes: const [Probe.u('U'), Probe.u('R2')],
      ),
      ivScene('tvs', const ['Uz', 'Rs'], u: -15.3, u0: -20, u1: 2, i0: -5, i1: 5, c: C.orange),
    ],
  ),
  Entry(
    'sd.npn',
    Cat.semi,
    Level.school,
    const Tx('NPN транзистор', 'NPN transistor'),
    const Tx(
      'Малък базов ток управлява много по-голям колекторен ток. Работи като усилвател или ключ.',
      'A small base current controls a much larger collector current. It works as an amplifier or a switch.',
    ),
    part: 'npn',
    formula: r'I_C = β I_B',
    tags: 'биполярен BJT усилване ключ amplifier switch',
    src: ['aoe:2', 'sedra'],
    cond: _ebc,
    limits: _ebl,
    uses: const Tx('Усилватели, ключове, драйвери.', 'Amplifiers, switches, drivers.'),
    demos: [
      dc(
        'Транзисторът като ключ',
        'Transistor as a switch',
        () => stage(low: const El('UB', 'vdc', {'U': 5}), rb: r('R1', 4700), load: [r('R2', 330), const El('LED1', 'led', {})]),
        knobs: const ['UB.U', 'R1.R', 'R2.R', 'Q1.β'],
      ),
      dc(
        'Активен режим',
        'Active mode',
        () => stage(u: 12, up: r('R1', 47000), low: r('R2', 10000), load: [r('R3', 4700)], re: r('R4', 1000)),
        knobs: const ['R1.R', 'R3.R', 'R4.R', 'Q1.β'],
      ),
      outScene('npn', const ['β'], ctl: _ib(200, 1000), family: const [1e-4, 2e-4, 4e-4, 6e-4, 8e-4], imax: .15, rc: 100, steps: _bjtSteps),
    ],
  ),
  Entry(
    'sd.pnp',
    Cat.semi,
    Level.school,
    const Tx('PNP транзистор', 'PNP transistor'),
    const Tx(
      'Огледален на NPN: отпушва се, когато базата е по-отрицателна от емитера. Удобен е за ключ към плюса.',
      'The mirror image of NPN: it turns on when the base is more negative than the emitter. Handy as a high-side switch.',
    ),
    part: 'pnp',
    formula: r'I_C = β I_B',
    tags: 'биполярен BJT high side switch',
    src: ['aoe:2', 'sedra'],
    cond: _ebc,
    limits: _ebl,
    uses: const Tx('Ключове към захранването, крайни стъпала.', 'High-side switches, output stages.'),
    demos: [
      dc(
        'Ключ към плюса',
        'High-side switch',
        () => highSide('pnp', const {}, [r('R2', 470), const El('LED1', 'led', {})], r1: r('R1', 10000)),
        knobs: const ['S1.on', 'R1.R', 'R2.R', 'Q1.β'],
      ),
    ],
  ),
  Entry(
    'sd.nmos',
    Cat.semi,
    Level.school,
    const Tx('N-канален MOSFET', 'N-channel MOSFET'),
    const Tx(
      'Напрежението на гейта създава проводящ канал. В гейта не тече постоянен ток, затова управлението е почти без загуби.',
      'The gate voltage creates a conducting channel. No DC flows into the gate, so control is almost lossless.',
    ),
    part: 'nmos',
    formula: r'I_D = \frac{K}{2}(U_{GS} - U_t)^2',
    tags: 'полеви транзистор канал field effect gate threshold',
    src: ['sedra', 'aoe:3', 'spice'],
    cond: _fetc,
    limits: _fetl,
    uses: const Tx('Мощни ключове, преобразуватели, процесори.', 'Power switches, converters, processors.'),
    demos: [
      dc(
        'Ключ за лампа',
        'Lamp switch',
        () => stage(
          u: 12,
          low: const El('UG', 'vdc', {'U': 5}),
          q: 'nmos',
          qp: const {'K': 2},
          load: const [
            El('HL1', 'lamp', {'Un': 12, 'Pn': 5}),
          ],
        ),
        knobs: const ['UG.U', 'U.U', 'Q1.Ut', 'Q1.K'],
      ),
      outScene(
        'nmos',
        const ['Ut', 'K', 'λ'],
        ctl: _ug(4, 10),
        family: const [3, 3.5, 4, 4.5, 5],
        uc: 12,
        rc: 25,
        imax: .8,
        more: [
          o('U_ov', 'превишение над прага', 'overdrive', 'V', (v) => v['U_GS'] - v['Ut']),
          o('U_t', 'прагово напрежение', 'threshold voltage', 'V', (v) => v['Ut'], show: false),
        ],
        steps: _fetSteps,
      ),
    ],
  ),
  Entry(
    'sd.pmos',
    Cat.semi,
    Level.university,
    const Tx('P-канален MOSFET', 'P-channel MOSFET'),
    const Tx(
      'Отпушва се, когато гейтът е по-отрицателен от сорса. Включва товари към плюса на захранването.',
      'It turns on when the gate is more negative than the source. It switches loads to the positive supply.',
    ),
    part: 'pmos',
    formula: r'U_{SG} > |U_t|',
    tags: 'полеви high side gate',
    src: ['sedra', 'aoe:3'],
    cond: _fetc,
    limits: _fetl,
    uses: const Tx('Управление на захранване, защита от обратен поляритет.', 'Power gating, reverse-polarity protection.'),
    demos: [
      dc(
        'Ключ към плюса',
        'High-side switch',
        () => highSide(
          'pmos',
          const {'K': 2},
          const [
            El('HL1', 'lamp', {'Un': 12, 'Pn': 5}),
          ],
          r1: r('R1', 1000),
          pull: r('R2', 100000),
        ),
        knobs: const ['S1.on', 'U.U', 'R1.R', 'R2.R'],
      ),
    ],
  ),
  Entry(
    'sd.jfet',
    Cat.semi,
    Level.university,
    const Tx('JFET', 'JFET'),
    const Tx(
      'Каналът провежда при нулево напрежение на гейта и се стеснява при отрицателно. Лесно се получава източник на ток.',
      'The channel conducts at zero gate voltage and narrows when it is negative. It easily makes a current source.',
    ),
    part: 'njfet',
    formula: r'I_D = I_{DSS}(1 - \frac{U_{GS}}{U_P})^2',
    tags: 'полеви отсечка pinch-off current source',
    src: ['aoe:3', 'sedra'],
    cond: _fetc,
    limits: const Tx('Гейтът се приема за изолиран (без прав ток).', 'The gate is treated as insulated (no forward current).'),
    uses: const Tx('Входни стъпала с малък шум, източници на ток.', 'Low-noise inputs, current sources.'),
    demos: [
      dc(
        'Източник на ток',
        'Current source',
        () => stage(u: 15, low: const El('R2', 'resistor', {'R': 1e6}), q: 'njfet', load: [r('R1', 1000)], re: r('R3', 470)),
        knobs: const ['R1.R', 'R3.R', 'Q1.Idss', 'Q1.Up'],
        note: const Tx(
          'Променете R1: токът почти не се променя, докато транзисторът е в насищане.',
          'Change R1: the current hardly changes while the transistor is saturated.',
        ),
      ),
    ],
  ),
  Entry(
    'sd.igbt',
    Cat.semi,
    Level.university,
    const Tx('IGBT', 'IGBT'),
    const Tx(
      'Съчетава управление с напрежение като MOSFET и малък пад при голям ток като биполярен транзистор.',
      'Combines MOSFET-like voltage control with the low drop at high current of a bipolar transistor.',
    ),
    part: 'igbt',
    formula: r'P = U_{CE} I_C',
    tags: 'силова електроника инвертор power electronics inverter',
    src: ['mohan', 'sze'],
    cond: const Tx('Опростен модел: MOSFET канал и последователен p–n преход.', 'Simplified model: MOSFET channel with a series p–n junction.'),
    limits: const Tx('Опашката на тока при изключване не се моделира.', 'The turn-off current tail is not modelled.'),
    uses: const Tx('Инвертори, електромобили, заваръчни апарати.', 'Inverters, electric vehicles, welders.'),
    demos: [
      dc(
        'Включване на мощен товар',
        'Switching a heavy load',
        () => stage(
          u: 300,
          low: const El('UG', 'vdc', {'U': 15}),
          q: 'igbt',
          load: const [
            El('R1', 'resistor', {'R': 15, 'Rθ': .1}),
          ],
        ),
        knobs: const ['UG.U', 'U.U', 'R1.R', 'Q1.K'],
        steps: (c) {
          final s = c.dcAt('Q1'), v = {'U_CE': s.v[0] - s.v[2], 'I_C': s.i[0], 'P_Q': (s.v[0] - s.v[2]) * s.i[0], 'P_R': c.env['P_R1']!};
          return [
            c.st('Загуби в транзистора', 'Transistor loss', r'P_Q = U_{CE} I_C', 'W', v),
            c.st('Мощност в товара', 'Load power', r'P_R = U_{R1} I_{R1}', 'W', v),
          ];
        },
      ),
      outScene(
        'igbt',
        const ['Ut', 'K'],
        ctl: _ug(9, 15),
        family: const [7, 8, 9, 10, 11],
        uc: 20,
        rc: 1,
        imax: 25,
        steps: (v) => [
          st('Ток през товара', 'Load current', r'I_C = \frac{U_0 - U_{CE}}{R}'),
          st('Загуби', 'Losses', r'P = U_{CE} I_C'),
          if (v['U_GS'] <= v['Ut']) law('Запушен', 'Cut-off', r'U_{GE} < U_t'),
        ],
      ),
    ],
  ),
  Entry(
    'sd.darlington',
    Cat.semi,
    Level.university,
    const Tx('Транзистор Дарлингтон', 'Darlington transistor'),
    const Tx(
      'Емитерният ток на първия транзистор е базов за втория, затова усилванията се умножават.',
      'The emitter current of the first transistor feeds the base of the second, so the gains multiply.',
    ),
    part: 'darlington',
    formula: r'β = β_1 β_2 + β_1 + β_2',
    tags: 'съставен транзистор composite gain',
    src: ['aoe:2', 'sedra'],
    cond: _ebc,
    limits: _ebl,
    uses: const Tx('Управление на релета и мотори с малък ток.', 'Driving relays and motors from a tiny current.'),
    demos: [
      dc(
        'Управление на лампа с микроампери',
        'Driving a lamp with microamps',
        _darlington,
        knobs: const ['R1.R', 'UB.U', 'Q1.β', 'Q2.β'],
        steps: (c) {
          final a = c.dcAt('Q1'),
              b = c.dcAt('Q2'),
              v = {
                'β_1': c.p('Q1', 'β'),
                'β_2': c.p('Q2', 'β'),
                'β': c.p('Q1', 'β') * c.p('Q2', 'β') + c.p('Q1', 'β') + c.p('Q2', 'β'),
                'I_B': a.i[1],
                'I_o': a.i[0] + b.i[0],
              };
          return [
            c.st('Общо усилване', 'Total gain', r'β = β_1 β_2 + β_1 + β_2', '', v),
            say(
              'Базов ток',
              'Base current',
              null,
              'Нужни са само ${fq(v['I_B']!, 'A', 3)}, за да текат ${fq(v['I_o']!, 'A', 3)}.',
              'Only ${fq(v['I_B']!, 'A', 3)} are needed for ${fq(v['I_o']!, 'A', 3)}.',
            ),
          ];
        },
      ),
      dc(
        'Съставен транзистор с резистивен товар',
        'Composite transistor with resistive load',
        () => stage(q: 'darlington', up: r('R1', 470000), load: [r('R2', 220)]),
        knobs: const ['R1.R', 'R2.R', 'Q1.β', 'Q1.β2'],
        steps: (c) {
          final d = c.dcAt('Q1');
          return [
            c.st('Два прехода база–емитер', 'Two base-emitter junctions', r'U_b = U_a + U_d', 'V', {
              'U_b': d.v[1] - d.v[2],
              'U_a': d.v[1] - d.x[0],
              'U_d': d.x[0] - d.v[2],
            }),
          ];
        },
      ),
    ],
  ),
  Entry(
    'sd.scr',
    Cat.semi,
    Level.university,
    const Tx('Тиристор', 'Thyristor (SCR)'),
    const Tx(
      'Кратък импулс на управляващия електрод го отпушва. Остава отпушен, докато токът не падне под тока на задържане.',
      'A short gate pulse turns it on. It stays on until the current drops below the holding current.',
    ),
    part: 'scr',
    formula: r'I_A > I_H',
    tags: 'управляем изправител latch holding current',
    src: ['mohan', 'aoe'],
    cond: const Tx('Частично линеен модел със запомняне на състоянието.', 'Piecewise-linear model with state memory.'),
    limits: const Tx('Отпушване от du/dt и времето за възстановяване не се моделират.', 'du/dt triggering and recovery time are not modelled.'),
    uses: const Tx('Регулатори на мощност, защити.', 'Power control, protection.'),
    demos: [
      tran(
        'Отпушване с импулс и задържане',
        'Pulse triggering and latching',
        _gateScr,
        (q) => .5,
        (c) => [
          say(
            'Импулс към гейта',
            'Gate pulse',
            r'I_G ≥ I_{GT}',
            'В момента ${fq(c.p('UG', 'td'), 's', 3)} тиристорът се отпушва.',
            'At ${fq(c.p('UG', 'td'), 's', 3)} the thyristor turns on.',
          ),
          say('Импулсът свършва, лампата продължава да свети', 'The pulse ends but the lamp stays on', r'I_A > I_H'),
          say(
            'Прекъсване на анодния ток',
            'Interrupting the anode current',
            r'I_A < I_H',
            'Едва отварянето на S1 изключва тиристора.',
            'Only opening S1 turns the thyristor off.',
          ),
        ],
        knobs: const ['UG.U', 'UG.td', 'S1.t0', 'R1.R'],
        probes: const [Probe.u('UG'), Probe.u('HL1')],
      ),
    ],
  ),
  Entry(
    'sd.triac',
    Cat.semi,
    Level.university,
    const Tx('Триак', 'Triac'),
    const Tx(
      'Провежда и в двете посоки. Чрез забавяне на отпушването се регулира мощността на променливотоков товар.',
      'Conducts in both directions. Delaying the triggering controls the power of an AC load.',
    ),
    part: 'triac',
    formula: r'U_{ef} = U \sqrt{1 - \frac{α}{180°} + \frac{\sin 2α}{2π}}',
    tags: 'симистор димер фазово регулиране dimmer phase control',
    src: ['mohan', 'aoe'],
    cond: const Tx('Частично линеен модел; активен товар.', 'Piecewise-linear model; resistive load.'),
    limits: const Tx('Мрежовите смущения не се моделират.', 'Mains interference is not modelled.'),
    uses: const Tx('Димери, регулатори на обороти.', 'Dimmers, speed controllers.'),
    demos: [
      tran(
        'Димер за лампа',
        'Lamp dimmer',
        () => _dimmer('triac'),
        (q) => 4 / q('U', 'f'),
        _dimSteps,
        knobs: const ['RP1.k', 'C1.C'],
        probes: const [Probe.u('U'), Probe.u('HL1')],
        n: 6000,
      ),
    ],
  ),
  Entry(
    'sd.diac',
    Cat.semi,
    Level.university,
    const Tx('Диак', 'Diac'),
    const Tx(
      'Двупосочен елемент, който се отпушва рязко при около 32 V. Осигурява отчетлив импулс за триака.',
      'A two-way device that breaks over sharply at about 32 V. It gives the triac a crisp trigger pulse.',
    ),
    part: 'diac',
    formula: r'|U| > U_{BO}',
    tags: 'пробив breakover trigger relaxation',
    src: ['aoe', 'mohan'],
    cond: const Tx('Частично линеен модел с памет.', 'Piecewise-linear model with memory.'),
    uses: const Tx('Димери, релаксационни генератори.', 'Dimmers, relaxation oscillators.'),
    demos: [
      tran(
        'Релаксационен генератор',
        'Relaxation oscillator',
        () => loop(
          Ser([
            r('R1', 150000),
            Par([
              const El('C1', 'capacitor', {'C': 100e-9}),
              Ser([const El('VD1', 'diac', {}), r('R2', 100)]),
            ]),
          ]),
          p: const {'U': 60},
        ),
        (q) => 6 * q('R1', 'R') * q('C1', 'C'),
        (c) {
          final (_, hi) = c.range((t) => c.at('C1', t).u, 0, c.end);
          return [
            c.st('Времеконстанта', 'Time constant', r'τ = R_1 C_1', 's', {'τ': c.p('R1', 'R') * c.p('C1', 'C')}),
            say(
              'Отпушване',
              'Breakover',
              r'u_C = U_{BO}',
              'Кондензаторът се зарежда до ${fq(hi, 'V', 3)}, диакът се отпушва и го разрежда през R2.',
              'The capacitor charges to ${fq(hi, 'V', 3)}, the diac fires and discharges it through R2.',
            ),
          ];
        },
        knobs: const ['R1.R', 'C1.C', 'VD1.Ubo', 'U.U'],
        probes: const [Probe.u('C1'), Probe.u('R2')],
        n: 8000,
      ),
    ],
  ),
  Entry(
    'sd.opto',
    Cat.semi,
    Level.university,
    const Tx('Оптрон', 'Optocoupler'),
    const Tx(
      'Светодиод осветява фототранзистор в общ корпус. Сигналът преминава чрез светлина, без електрическа връзка.',
      'An LED illuminates a phototransistor in one package. The signal passes as light, without an electrical connection.',
    ),
    part: 'opto',
    formula: r'I_C = CTR · I_F',
    tags: 'галванично разделяне isolation CTR',
    src: ['aoe:12'],
    cond: const Tx('Постоянен коефициент CTR.', 'Constant CTR.'),
    limits: const Tx('Забавянето и стареенето не се моделират.', 'Delay and ageing are not modelled.'),
    uses: const Tx('Галванично разделяне, импулсни захранвания.', 'Isolation, switching supplies.'),
    demos: [
      dc(
        'Предаване през светлинна бариера',
        'Passing through a light barrier',
        () => _opto('vdc', const {'U': 5}),
        knobs: const ['U1.U', 'R1.R', 'R2.R', 'OC1.CTR'],
        steps: (c) {
          final s = c.dcAt('OC1'), v = {'I_F': s.i[0], 'I_C': s.i[2], 'CTR': c.p('OC1', 'CTR'), 'U_CE': s.v[2] - s.v[3]};
          return [
            say('Ток през светодиода', 'LED current', r'I_F', fq(v['I_F']!, 'A', 3), fq(v['I_F']!, 'A', 3)),
            if (v['U_CE']! > .5 && v['I_F']! > 1e-6)
              c.st('Ток през фототранзистора', 'Phototransistor current', r'I_C = \v{CTR} I_F', 'A', v, null, null, 1e-2)
            else
              say(
                'Фототранзисторът е наситен',
                'The phototransistor is saturated',
                r'I_C < \v{CTR} I_F',
                'Токът ${fq(v['I_C']!, 'A', 3)} се ограничава от R2.',
                'The current ${fq(v['I_C']!, 'A', 3)} is limited by R2.',
              ),
          ];
        },
      ),
      tran(
        'Цифров сигнал през оптрон',
        'Digital signal through an optocoupler',
        () => _opto('pulse', const {'U': 5, 'f': 1000, 'D': .5}),
        (q) => 3 / q('U1', 'f'),
        (c) => [
          say(
            'Изходът е инвертиран',
            'The output is inverted',
            null,
            'Когато светодиодът свети, транзисторът дърпа изхода към маса.',
            'When the LED is on, the transistor pulls the output to ground.',
          ),
        ],
        knobs: const ['U1.f', 'R1.R', 'R2.R'],
        probes: const [
          Probe.u('U1'),
          Probe.u('OC1', pins: (2, 3), label: 'u(CE)'),
        ],
      ),
    ],
  ),
];

Schematic _darlington() => Schematic()
  ..add('U', 'vdc', 23, 4, rot: 1, p: {'U': 12})
  ..add('UB', 'vdc', 2, 8, rot: 1, p: {'U': 5})
  ..add('R1', 'resistor', 6, 4, p: {'R': 470000})
  ..add('Q1', 'npn', 11, 4, p: {'β': 150})
  ..add('Q2', 'npn', 16, 8, p: {'β': 80})
  ..add('HL1', 'lamp', 17, -1, rot: 1, p: {'Un': 12, 'Pn': 5})
  ..wire('2,6 2,4 4,4')
  ..wire('8,4 9,4')
  ..wire('12,6 12,8 14,8')
  ..wire('12,2 12,1 17,1')
  ..wire('17,1 17,6')
  ..wire('17,-3 17,-4 23,-4 23,2')
  ..wire('17,10 17,12')
  ..wire('2,10 2,12 17,12')
  ..wire('17,12 23,12 23,6');
