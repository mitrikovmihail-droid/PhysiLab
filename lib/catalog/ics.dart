import 'dart:math' show ln2, sqrt2;

import '../circuit_solver/chips.dart';
import 'kit.dart';

/// LM317 с делител R1/R2 и товар RL; [ripple] добавя променлива съставка.
Schematic _lm317({double u = 12, double ripple = 0}) {
  final s = Schematic()
    ..add('U', 'vdc', 1, ripple == 0 ? 7 : 11, rot: 1, p: {'U': u})
    ..add('VR', 'lm317', 8, 3)
    ..add('R1', 'resistor', 14, 5, rot: 1, p: {'R': 240})
    ..add('R2', 'resistor', 14, 11, rot: 1, p: {'R': 720})
    ..add('RL', 'resistor', 20, 9, rot: 1, p: {'R': 50})
    ..wire('12,3 14,3')
    ..wire('14,3 20,3 20,7')
    ..wire('8,6 8,8 14,8')
    ..wire('14,7 14,8')
    ..wire('14,8 14,9')
    ..wire('20,11 20,15 14,15')
    ..wire('14,13 14,15');
  if (ripple == 0) {
    return s
      ..wire('1,5 1,3 4,3')
      ..wire('1,9 1,15 14,15');
  }
  return s
    ..add('U2', 'vac', 1, 6, rot: 1, p: {'U': ripple, 'f': 100})
    ..wire('1,4 1,3 4,3')
    ..wire('1,8 1,9')
    ..wire('1,13 1,15 14,15');
}

/// LM358: канал 1 – неинвертиращ усилвател 1 + R2/R1, канал 2 – повторител.
Schematic _lm358({required double f, required double a}) => Schematic()
  ..add('U', 'vdc', 0, 10, rot: 1, p: {'U': 9})
  ..add('IC', 'lm358', 16, 10)
  ..add('R1', 'resistor', 4, 11, rot: 1, p: {'R': 10000})
  ..add('R2', 'resistor', 19, 3, p: {'R': 20000})
  ..add('U2', 'vac', 8, 11, rot: 1, p: {'U': a, 'f': f})
  ..add('U1', 'vdc', 8, 15, rot: 1, p: {'U': 1.2})
  ..add('RA', 'resistor', 28, 15, rot: 1, p: {'R': 10000})
  ..add('RB', 'resistor', 24, 15, rot: 1, p: {'R': 10000})
  ..wire('0,8 0,1 16,1 16,5')
  ..wire('12,7 10,7')
  ..wire('10,7 10,3 17,3')
  ..wire('10,7 4,7 4,9')
  ..wire('21,3 22,3 22,8')
  ..wire('20,8 22,8')
  ..wire('22,8 28,8 28,13')
  ..wire('12,9 10,9')
  ..wire('10,9 8,9')
  ..wire('12,11 10,11 10,9')
  ..wire('12,13 12,17 22,17 22,12')
  ..wire('20,12 22,12')
  ..wire('22,12 24,12 24,13')
  ..wire('0,12 0,19 4,19')
  ..wire('4,13 4,19')
  ..wire('4,19 8,19')
  ..wire('8,17 8,19')
  ..wire('8,19 16,19')
  ..wire('16,15 16,19')
  ..wire('16,19 24,19')
  ..wire('24,17 24,19')
  ..wire('24,19 28,19 28,17');

/// LM386 с товар 8 Ω; [boost] включва кондензатор между изводи 1 и 8.
Schematic _lm386({required bool boost}) {
  final s = Schematic()
    ..add('U', 'vdc', 0, 10, rot: 1, p: {'U': 9})
    ..add('IC', 'lm386', 14, 10)
    ..add('U1', 'vac', 5, 12, rot: 1, p: {'U': boost ? .01 : .1, 'f': 1000})
    ..add('C1', 'capacitor', 22, 10, p: {'C': 220e-6})
    ..add('RL', 'resistor', 26, 14, rot: 1, p: {'R': 8})
    ..add('C3', 'capacitor', 16, 16, rot: 1, p: {'C': 10e-6})
    ..wire('0,8 0,1 16,1 16,6')
    ..wire('5,10 5,8 10,8')
    ..wire('10,12 8,12 8,18')
    ..wire('18,10 20,10')
    ..wire('24,10 26,10 26,12')
    ..wire('0,12 0,18 5,18')
    ..wire('5,14 5,18')
    ..wire('5,18 8,18')
    ..wire('8,18 14,18')
    ..wire('14,14 14,18')
    ..wire('14,18 16,18')
    ..wire('16,18 26,18 26,16');
  if (!boost) return s;
  return s
    ..add('C2', 'capacitor', 10, 3, p: {'C': 10e-6})
    ..wire('12,6 12,5 8,5 8,3')
    ..wire('12,3 14,3 14,6');
}

/// NE556: бавният канал 1 разрешава бързия канал 2 през RESET.
Schematic _ne556() => Schematic()
  ..add('U', 'vdc', -1, 11, rot: 1, p: {'U': 9})
  ..add('IC', 'ne556', 20, 12)
  ..add('R1', 'resistor', 12, 3, rot: 1, p: {'R': 10000})
  ..add('R2', 'resistor', 12, 8, rot: 1, p: {'R': 68000})
  ..add('C1', 'capacitor', 8, 10, p: {'C': 4.7e-6})
  ..add('R3', 'resistor', 4, 3, rot: 1, p: {'R': 10000})
  ..add('R4', 'resistor', 4, 16, rot: 1, p: {'R': 33000})
  ..add('C2', 'capacitor', 8, 20, rot: 1, p: {'C': 1e-6})
  ..add('R5', 'resistor', 30, 10, p: {'R': 1000})
  ..add('LED1', 'led', 32, 14, rot: 1)
  ..add('R6', 'resistor', 28, 18, p: {'R': 1000})
  ..add('LED2', 'led', 30, 20, rot: 1)
  ..wire('-1,9 -1,0 4,0')
  ..wire('4,0 4,1')
  ..wire('4,0 12,0')
  ..wire('12,0 12,1')
  ..wire('12,0 20,0')
  ..wire('20,0 20,4')
  ..wire('20,0 25,0 25,6 24,6')
  ..wire('12,5 12,6')
  ..wire('12,6 16,6')
  ..wire('12,10 14,10')
  ..wire('14,10 16,10')
  ..wire('14,10 14,8 16,8')
  ..wire('10,10 12,10')
  ..wire('6,10 2,10 2,22')
  ..wire('4,5 4,14')
  ..wire('4,14 16,14')
  ..wire('4,18 8,18')
  ..wire('8,18 14,18')
  ..wire('14,18 16,18')
  ..wire('14,18 14,16 16,16')
  ..wire('24,10 26,10')
  ..wire('26,10 28,10')
  ..wire('26,10 26,14 24,14')
  ..wire('32,10 32,12')
  ..wire('24,18 26,18')
  ..wire('-1,13 -1,22 2,22')
  ..wire('2,22 8,22')
  ..wire('8,22 20,22')
  ..wire('20,20 20,22')
  ..wire('20,22 30,22')
  ..wire('30,22 32,22 32,16');

/// Двойната амплитуда на u между изводи [a] и [b] в последния период.
double _pp(CircuitCtx c, String part, double f, [int a = 0, int b = 1]) {
  final (lo, hi) = c.range((t) => c.at(part, t).v[a] - c.at(part, t).v[b], c.end - 1 / f, c.end);
  return hi - lo;
}

List<CalcStep> _dual(CircuitCtx c) {
  final f = c.p('U2', 'f'), a = c.p('U2', 'U') * sqrt2;
  final v = {'R_1': c.p('R1', 'R'), 'R_2': c.p('R2', 'R'), 'f': f, 'U_m': a};
  v['A'] = 1 + v['R_2']! / v['R_1']!;
  v['S'] = 2 * pi * f * a * v['A']!;
  final p1 = _pp(c, 'RA', f), p2 = _pp(c, 'RB', f), pin = _pp(c, 'U2', f);
  return [
    c.st('Усилване на канал 1 при малък сигнал', 'Small-signal gain of channel 1', r'A = 1 + \frac{R_2}{R_1}', '', v),
    say(
      'Измерено отношение на размахите',
      'Measured ratio of swings',
      null,
      'Канал 1: ${fmt(p1 / pin, 4)}. Канал 2 (повторител): ${fmt(p2 / pin, 4)}.',
      'Channel 1: ${fmt(p1 / pin, 4)}. Channel 2 (follower): ${fmt(p2 / pin, 4)}.',
    ),
    c.st(
      'Нужна скорост на канал 1',
      'Slew rate needed by channel 1',
      r'S = 2 π f U_m A',
      'V/s',
      v,
      v['S']! > PoweredAmplifier.slew
          ? 'Над границата 0,3 V/µs: изходът се движи с постоянен наклон.'
          : 'Под границата 0,3 V/µs: формата се запазва, ако няма насищане.',
      v['S']! > PoweredAmplifier.slew
          ? 'Above the 0.3 V/µs limit: the output moves with a constant slope.'
          : 'Below the 0.3 V/µs limit: the shape is preserved unless the output saturates.',
    ),
  ];
}

const _dualProbes = [Probe.u('IC', pins: (2, 1), label: 'u(+)'), Probe.u('RA', label: 'u(1)'), Probe.u('RB', label: 'u(2)')];

CircuitDemo _audio(String bg, String en, bool boost) => tran(
  bg,
  en,
  () => _lm386(boost: boost),
  (q) => 5 / q('U1', 'f'),
  (c) {
    final f = c.p('U1', 'f'), w = 2 * pi * f;
    final v = {'f': f, 'R_L': c.p('RL', 'R'), 'C_1': c.p('C1', 'C')};
    final out = _pp(c, 'RL', f), input = _pp(c, 'U1', f);
    v['U_L'] = c.rmsOf((t) => c.at('RL', t).u, c.end - 1 / f, c.end);
    v['P'] = sq(v['U_L']!) / v['R_L']!;
    v['f_c'] = 1 / (2 * pi * v['R_L']! * v['C_1']!);
    // Комплексен импеданс между изводи 1 и 8: 1350 Ω паралелно на C2.
    final g = boost ? w * c.p('C2', 'C') : 0.0, y = 1 / 1350, d = y * y + g * g;
    final re = 150 + y / d, im = -g / d;
    v['A'] = 30000 / sqrt(re * re + im * im);
    return [
      if (boost)
        say(
          'Усилване с кондензатор между изводи 1 и 8',
          'Gain with a capacitor across pins 1 and 8',
          r'A = \frac{30000}{|150 + (1350 ∥ Z_C)|}',
          'При ${fq(f, 'Hz', 3)}: A = ${fmt(v['A']!, 4)}.',
          'At ${fq(f, 'Hz', 3)}: A = ${fmt(v['A']!, 4)}.',
        )
      else
        c.st('Усилване при свободни изводи 1 и 8', 'Gain with pins 1 and 8 open', r'A = \frac{30000}{150 + 1350}', '', v),
      say(
        'Измерено отношение товар/вход',
        'Measured load/input ratio',
        null,
        '${fmt(out / input, 4)}. Разделителният C1, изходното съпротивление и насищането го намаляват.',
        '${fmt(out / input, 4)}. Coupling capacitor C1, output resistance and saturation reduce it.',
      ),
      c.st('Долна граница от C1 и товара', 'Lower limit from C1 and the load', r'f_c = \frac{1}{2 π R_L C_1}', 'Hz', v),
      c.st('Мощност в товара', 'Load power', r'P = \frac{U_L^2}{R_L}', 'W', v),
    ];
  },
  knobs: ['U1.U', 'U1.f', 'U.U', 'RL.R', if (boost) 'C2.C'],
  probes: const [
    Probe.u('U1', scale: 10, label: '10·u(IN)'),
    Probe.u('IC', pins: (4, 1), label: 'u(OUT)'),
    Probe.u('RL'),
  ],
  n: 4000,
  fromDc: true,
);

final ics = <Entry>[
  Entry(
    'an.lm317',
    Cat.power,
    Level.university,
    const Tx('LM317 · регулируем стабилизатор', 'LM317 · adjustable regulator'),
    const Tx(
      'Поддържа 1,25 V между изводи OUT и ADJ. Делителят R1–R2 определя изходното напрежение.',
      'Holds 1.25 V between OUT and ADJ. Divider R1–R2 sets the output voltage.',
    ),
    part: 'lm317',
    formula: r'U_o = 1.25 (1 + \frac{R_2}{R_1}) + I_{ADJ} R_2',
    tags: 'LM317 интегрална схема стабилизатор регулатор voltage regulator dropout ADJ TO-220 захранване',
    src: ['lm317'],
    cond: const Tx(
      'Разлика вход–изход 3…40 V, товар поне 3,5 mA (до 10 mA за най-лошия екземпляр), установена температура.',
      'Input–output difference 3…40 V, load of at least 3.5 mA (up to 10 mA worst case), settled temperature.',
    ),
    limits: const Tx(
      'Изходното съпротивление 50 mΩ, постоянният запас и рязката токова граница са опростявания. Топлинната защита, намаляването на границата при голяма разлика и преходният процес на регулатора не се моделират.',
      'The 50 mΩ output resistance, constant dropout and sharp current limit are simplifications. Thermal shutdown, foldback at large differences and the regulator transient are not modelled.',
    ),
    uses: const Tx('Лабораторни захранвания и зарядни устройства.', 'Bench supplies and chargers.'),
    demos: [
      dc(
        'Изход 5 V',
        '5 V output',
        _lm317,
        knobs: const ['U.U', 'R2.R', 'RL.R', 'VR.drop', 'VR.Iadj'],
        steps: (c) {
          final s = c.dcAt('VR'), regulated = s.s[0] == 1;
          final v = {
            'U_ref': s.v[1] - s.v[2],
            'R_1': c.p('R1', 'R'),
            'R_2': c.p('R2', 'R'),
            'I_ADJ': -s.i[2],
            'U_o': s.v[1],
            'U_i': s.v[0],
            'I_o': -s.i[1],
          };
          v['P'] = (v['U_i']! - v['U_o']!) * v['I_o']!;
          return [
            c.st(
              'Изходно напрежение от измереното U_ref',
              'Output voltage from the measured U_ref',
              r'U_o = U_{ref} (1 + \frac{R_2}{R_1}) + I_{ADJ} R_2',
              'V',
              v,
              regulated
                  ? 'Схемата стабилизира: U_ref е близо до 1,25 V.'
                  : 'Схемата не стабилизира: U_ref е под 1,25 V заради малък запас или токова граница.',
              regulated
                  ? 'The circuit regulates: U_ref is close to 1.25 V.'
                  : 'No regulation: U_ref is below 1.25 V due to dropout or current limit.',
            ),
            c.st(
              'Топлина в LM317',
              'Heat in the LM317',
              r'P = (U_i - U_o) I_o',
              'W',
              v,
              'Мощността през ADJ (под 4 mW) е пренебрегната.',
              'The power through ADJ (below 4 mW) is neglected.',
            ),
          ];
        },
      ),
      tran(
        'Пулсации и малък запас',
        'Ripple and dropout',
        () => _lm317(u: 9, ripple: 1.5),
        (q) => 3 / q('U2', 'f'),
        (c) {
          final (lo, hi) = c.range((t) => c.at('VR', t).v[0], 0, c.end);
          final (a, b) = c.range((t) => c.at('RL', t).u, 0, c.end);
          return [
            say('Вход', 'Input', null, 'От ${fq(lo, 'V', 3)} до ${fq(hi, 'V', 3)}.', 'From ${fq(lo, 'V', 3)} to ${fq(hi, 'V', 3)}.'),
            say('Изход', 'Output', null, 'От ${fq(a, 'V', 3)} до ${fq(b, 'V', 3)}.', 'From ${fq(a, 'V', 3)} to ${fq(b, 'V', 3)}.'),
            say(
              'Условие за стабилизация',
              'Regulation condition',
              r'U_i ≥ U_o + U_{do}',
              'Щом входът падне под границата, изходът повтаря пулсациите.',
              'Once the input falls below the limit, the output follows the ripple.',
            ),
          ];
        },
        knobs: const ['U.U', 'U2.U', 'VR.drop', 'RL.R'],
        probes: const [
          Probe.u('VR', pins: (0, -1), label: 'u(IN)'),
          Probe.u('RL'),
        ],
      ),
    ],
  ),
  Entry(
    'an.lm358',
    Cat.analog,
    Level.university,
    const Tx('LM358 · два операционни усилвателя', 'LM358 · dual operational amplifier'),
    const Tx(
      'Два независими усилвателя с едно захранване. Изходът стига почти до масата, но остава 1,5 V под плюса.',
      'Two independent amplifiers on a single supply. The output reaches almost to ground but stays 1.5 V below the positive rail.',
    ),
    part: 'lm358',
    formula: r'A = 1 + \frac{R_2}{R_1}',
    tags: 'LM358 интегрална схема операционен усилвател op amp повторител follower slew rate насищане GBW DIP-8',
    src: ['lm358', 'sedra'],
    cond: const Tx(
      'Захранване 3…30 V, вход от масата до V+ − 1,5 V, 25 °C. Типични стойности за версията без буква B.',
      'Supply 3…30 V, input from ground to V+ − 1.5 V, 25 °C. Typical values for the non-B version.',
    ),
    limits: const Tx(
      'Един полюс при 7 Hz (0,7 MHz/10⁵), 0,3 V/µs, граници 30 mA и 20 mA. Изходното съпротивление 50 Ω и линейният ток на покой са учебни приближения. Без отместване, шум и преходно изкривяване.',
      'One pole at 7 Hz (0.7 MHz/10⁵), 0.3 V/µs, limits of 30 mA and 20 mA. The 50 Ω output resistance and linear quiescent current are teaching approximations. No offset, noise or crossover distortion.',
    ),
    uses: const Tx('Усилватели за датчици, филтри, компаратори.', 'Sensor amplifiers, filters, comparators.'),
    demos: [
      tran(
        'Усилвател и повторител',
        'Amplifier and follower',
        () => _lm358(f: 1000, a: .3),
        (q) => 4 / q('U2', 'f'),
        _dual,
        knobs: const ['U2.U', 'U1.U', 'R2.R', 'U.U'],
        probes: _dualProbes,
        n: 3000,
        fromDc: true,
      ),
      tran(
        'Ограничена скорост на изхода',
        'Slew-rate limit',
        () => _lm358(f: 40000, a: .6),
        (q) => 4 / q('U2', 'f'),
        _dual,
        knobs: const ['U2.f', 'U2.U', 'R2.R'],
        probes: _dualProbes,
        n: 3000,
        fromDc: true,
      ),
    ],
  ),
  Entry(
    'an.lm386',
    Cat.analog,
    Level.university,
    const Tx('LM386 · аудио усилвател', 'LM386 · audio amplifier'),
    const Tx(
      'Усилва слаб звуков сигнал за малък високоговорител. Изходът сам се установява на половината захранване.',
      'Drives a small loudspeaker from a weak audio signal. The output centres itself at half the supply.',
    ),
    part: 'lm386',
    formula: r'A = \frac{30000}{|150 + (1350 ∥ Z_{1-8})|}',
    tags: 'LM386 интегрална схема аудио усилвател audio amplifier speaker високоговорител мощност gain DIP-8',
    src: ['lm386'],
    cond: const Tx('Захранване 4…12 V, вход до ±0,4 V, 25 °C.', 'Supply 4…12 V, input within ±0.4 V, 25 °C.'),
    limits: const Tx(
      'Вътрешните 15 kΩ, 150 Ω и 1,35 kΩ са от документа. Краят на насищане 0,5 V и изходното съпротивление 1 Ω са избрани така, че мощността да съответства на 325 mW при 6 V и 700 mW при 9 V. Връзка между изводи 1 и 5, изкривявания, шум и нагряване не се моделират.',
      'Internal 15 kΩ, 150 Ω and 1.35 kΩ come from the document. The 0.5 V saturation margin and 1 Ω output resistance are fitted to 325 mW at 6 V and 700 mW at 9 V. Feedback between pins 1 and 5, distortion, noise and heating are not modelled.',
    ),
    uses: const Tx('Радиоприемници, домофони, играчки.', 'Radios, intercoms, toys.'),
    demos: [_audio('Усилване 20', 'Gain of 20', false), _audio('Усилване 200 с C2', 'Gain of 200 with C2', true)],
  ),
  Entry(
    'an.ne556',
    Cat.analog,
    Level.university,
    const Tx('NE556 · два таймера', 'NE556 · dual timer'),
    const Tx(
      'Два таймера 555 в един корпус. Тук бавният включва и изключва бързия през извода RESET.',
      'Two 555 timers in one package. Here the slow one gates the fast one through RESET.',
    ),
    part: 'ne556',
    formula: r'f = \frac{1}{\ln 2 (R_A + 2 R_B) C}',
    tags: 'NE556 интегрална схема таймер 555 генератор astable oscillator сирена импулси reset DIP-14',
    src: ['ne556', 'ne555'],
    cond: const Tx('Захранване 4,5…16 V, свободни или филтрирани изводи CONT.', 'Supply 4.5…16 V, CONT pins open or bypassed.'),
    limits: const Tx(
      'Изходът е ключ с 30 Ω, разрядният транзистор – 15 Ω. Падът от около 1,7 V при високо ниво, закъсненията и токът на компараторите не се моделират.',
      'The output is a 30 Ω switch, the discharge transistor 15 Ω. The high-level drop of about 1.7 V, delays and comparator currents are not modelled.',
    ),
    uses: const Tx('Сирени, мигачи, последователни закъснения.', 'Sirens, flashers, sequential delays.'),
    demos: [
      tran(
        'Прекъсван сигнал',
        'Gated pulses',
        _ne556,
        (q) => 2.6 * ln2 * (q('R1', 'R') + 2 * q('R2', 'R')) * q('C1', 'C'),
        (c) {
          final v = {
            for (final k in ['R1', 'R2', 'R3', 'R4']) '${k[0]}_${k[1]}': c.p(k, 'R'),
            'C_1': c.p('C1', 'C'),
            'C_2': c.p('C2', 'C'),
          };
          v['T_1'] = ln2 * (v['R_1']! + 2 * v['R_2']!) * v['C_1']!;
          v['T_2'] = ln2 * (v['R_3']! + 2 * v['R_4']!) * v['C_2']!;
          v['D_1'] = (v['R_1']! + v['R_2']!) / (v['R_1']! + 2 * v['R_2']!);
          return [
            c.st('Период на бавния канал', 'Period of the slow channel', r'T_1 = \ln 2 (R_1 + 2 R_2) C_1', 's', v),
            c.st('Период на бързия канал', 'Period of the fast channel', r'T_2 = \ln 2 (R_3 + 2 R_4) C_2', 's', v),
            c.st(
              'Дял с разрешен канал 2',
              'Fraction with channel 2 enabled',
              r'D_1 = \frac{R_1 + R_2}{R_1 + 2 R_2}',
              '',
              v,
              'При ниско Q1 извод RESET на канал 2 го спира и разрежда C2.',
              'While Q1 is low, RESET stops channel 2 and discharges C2.',
            ),
          ];
        },
        knobs: const ['R2.R', 'C1.C', 'R4.R', 'C2.C', 'U.U'],
        probes: const [
          Probe.u('IC', pins: (6, 1), label: 'u(Q1)'),
          Probe.u('IC', pins: (12, 1), label: 'u(Q2)'),
          Probe.u('C2'),
        ],
        n: 8000,
      ),
    ],
  ),
];
