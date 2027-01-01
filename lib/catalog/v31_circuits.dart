import '../circuit_solver/dc_diagnosis.dart';
import '../circuit_solver/engine.dart' show CircuitError, CircuitFault;
import 'compact.dart';
import 'kit.dart';

const _ss = 'Малък сигнал, активен режим, 300 K.|Small signal, active mode, 300 K.';
const _nopar = 'Паразитните капацитети и ефектът на Ърли не се моделират.|Parasitic capacitances and the Early effect are not modelled.';
const _nogbw = 'Честотната лента, входният ток и отместването на ОУ не се моделират.|Op-amp bandwidth, input current and offset are not modelled.';

/// Пад върху диод при ток [i] по модела на Шокли с последователно съпротивление.
double _vd(double i, {double iS = 2.52e-9, double n = 1.752, double rs = .568}) => i <= 0 ? 0 : n * thermalVoltage * log(i / iS + 1) + i * rs;

/// Ток през резистор [r] и диод при напрежение [u] (решение с деление на две).
double _id(double u, double r) => u <= 0 ? 0 : bisect((i) => i * r + _vd(i) - u, 0, u / r);

/// PhysiLab 3.1 · предложения 142–163: диодни, транзисторни и схеми с ОУ.
final v31Circuits = <Entry>[
  en(
    'an.clipper',
    Cat.analog,
    Level.school,
    'Диоден ограничител|Diode clipper',
    'Диодът се отпушва над избрано ниво и отрязва върха на сигнала. Нивото се задава с опорен източник.|The diode conducts above a chosen level and cuts off the signal peak. A reference source sets the level.',
    'Товарът е много по-голям от R1; прагът зависи от тока през диода.|The load is much larger than R1; the threshold depends on the diode current.',
    src: 'sedra aoe:1',
    formula: r'U_{max} = U_B + U_D',
    tags: 'отрязване лимитер защита на вход limiter',
    uses: 'Защита на входове, оформяне на сигнали.|Input protection, waveform shaping.',
    demos: [
      for (final two in [false, true])
        tran(
          two ? 'Двустранно ограничаване' : 'Едностранно ограничаване',
          two ? 'Two-sided clipping' : 'One-sided clipping',
          () => net(
            '''
            U vac 2,8,1 a 0 ; U=7 f=100
            R1 resistor 7,4 a o ; R=1000
            D1 diode 12,7,1 o p
            U2 vdc 12,12,1 p 0 ; U=3
            ${two ? 'D2 diode 17,7,3 q o\nU3 vdc 17,12,3 0 q ; U=3' : ''}
            RL resistor 22,9,1 o 0 ; R=100000''',
            rails: const {'0': 15},
          ),
          (p) => 2 / p('U', 'f'),
          (c) {
            final um = sqrt(2) * c.p('U', 'U'), ub = c.p('U2', 'U'), i = _id(um - ub, c.p('R1', 'R'));
            final (lo, hi) = c.range((t) => c.at('RL', t).u, 0, c.end, 2000);
            return [
              c.st('Входна амплитуда', 'Input amplitude', r'U_m = \sqrt{2} U', 'V', {'U_m': um}),
              say('Ток през диода на върха', 'Diode current at the peak', r'I_D = \frac{U_m - U_2 - U_D}{R_1}', fq(i, 'A', 3), fq(i, 'A', 3)),
              cmp('Горно ниво', 'Upper level', r'U_{max} = U_2 + U_D', 'V', um > ub ? ub + _vd(i) : um, hi, tol: .01),
              say('Долно ниво от симулацията', 'Lower level from the simulation', null, fq(lo, 'V', 3), fq(lo, 'V', 3)),
            ];
          },
          knobs: ['U2.U', 'U.U', 'R1.R', if (two) 'U3.U'],
          probes: const [Probe.u('U'), Probe.u('RL')],
        ),
    ],
  ),
  en(
    'an.clamper',
    Cat.analog,
    Level.school,
    'Диоден фиксатор на ниво|Diode clamper',
    'Кондензаторът се зарежда до върха на сигнала и после измества целия сигнал. Формата остава същата.|The capacitor charges to the signal peak and then shifts the whole signal. The shape is unchanged.',
    'R_L C е много по-голямо от периода.|R_L C is much larger than the period.',
    src: 'sedra',
    formula: r'U_{min} = -U_D',
    tags: 'възстановяване на постоянната съставка изместване clamp',
    demos: [
      tran(
        'Положително изместване',
        'Positive shift',
        () => net(
          '''
          U vac 2,8,1 a 0 ; U=3.5 f=1000
          R1 resistor 7,4 a b ; R=10
          C1 capacitor 13,4 b o ; C=1e-6
          D1 diode 18,8,3 0 o
          RL resistor 23,8,1 o 0 ; R=100000''',
          rails: const {'0': 12},
        ),
        (p) => 8 / p('U', 'f'),
        (c) {
          final um = sqrt(2) * c.p('U', 'U'), t = c.end - 1 / c.p('U', 'f');
          final (lo, hi) = c.range((t) => c.at('RL', t).u, t, c.end, 1500);
          return [
            c.st('Входна амплитуда', 'Input amplitude', r'U_m = \sqrt{2} U', 'V', {'U_m': um}),
            cmp('Размах на изхода', 'Output swing', r'U_{max} - U_{min} = 2 U_m', 'V', 2 * um, hi - lo, tol: .02),
            say('Най-ниска стойност', 'Lowest value', r'U_{min} ≈ -U_D', fq(lo, 'V', 3), fq(lo, 'V', 3)),
            say('Най-висока стойност', 'Highest value', r'U_{max} ≈ 2 U_m - U_D', fq(hi, 'V', 3), fq(hi, 'V', 3)),
            say(
              'Разряд между върховете',
              'Droop between peaks',
              r'\frac{T}{R_L C_1}',
              'При малко R_L кондензаторът се разрежда и изходът се изкривява: ${fmt(1 / c.p('U', 'f') / c.p('RL', 'R') / c.p('C1', 'C') * 100, 2)} %.',
              'With a small R_L the capacitor discharges and the output distorts: ${fmt(1 / c.p('U', 'f') / c.p('RL', 'R') / c.p('C1', 'C') * 100, 2)} %.',
            ),
          ];
        },
        n: 4000,
        knobs: const ['RL.R', 'C1.C', 'U.U'],
        probes: const [Probe.u('U'), Probe.u('RL')],
      ),
    ],
  ),
  en(
    'an.multiplier',
    Cat.analog,
    Level.university,
    'Умножител на напрежение|Voltage multiplier',
    'Диоди прехвърлят заряда от кондензатор на кондензатор. Всяко стъпало добавя до две амплитуди.|Diodes move charge from capacitor to capacitor. Each stage adds up to two peak voltages.',
    'Кратността важи без товар; товарът и диодите намаляват напрежението.|The multiple holds without load; load and diodes lower the voltage.',
    src: 'sedra aoe:1',
    formula: r'U_o ≈ n (U_m - U_D)',
    tags: 'удвоител утроител Кокрофт Уолтън Вилард doubler',
    uses: 'Високо напрежение с малък ток: йонизатори, рентгенови апарати.|High voltage at small current: ionisers, X-ray machines.',
    demos: [
      for (final n in [2, 3, 4])
        tran(
          const {2: 'Удвоител', 3: 'Утроител', 4: 'Учетворител'}[n]!,
          const {2: 'Doubler', 3: 'Tripler', 4: 'Quadrupler'}[n]!,
          () => _mult(n),
          (p) => 60 / p('U', 'f'),
          (c) {
            final um = sqrt(2) * c.p('U', 'U'), t = c.end - 1 / c.p('U', 'f'), uo = c.mean((t) => c.at('RL', t).u, t, c.end), i = uo / c.p('RL', 'R');
            final (lo, hi) = c.range((t) => c.at('RL', t).u, t, c.end, 800);
            return [
              c.st('Входна амплитуда', 'Input amplitude', r'U_m = \sqrt{2} U', 'V', {'U_m': um}),
              cmp(
                'Изход почти без товар',
                'Output, nearly unloaded',
                '$n (U_m - U_D)',
                'V',
                n * (um - _vd(max(i * 10, 1e-9))),
                uo,
                tol: .06,
                nbg: 'Средният ток през диод е равен на тока на товара.',
                nen: 'The mean current of each diode equals the load current.',
              ),
              say('Ток на товара', 'Load current', r'I = \frac{U_o}{R_L}', fq(i, 'A', 3), fq(i, 'A', 3)),
              say('Пулсации', 'Ripple', null, fq(hi - lo, 'V', 3), fq(hi - lo, 'V', 3)),
            ];
          },
          n: 6000,
          knobs: const ['RL.R', 'U.U'],
          probes: const [Probe.u('U'), Probe.u('RL')],
        ),
    ],
  ),
  en(
    'an.diodelogic',
    Cat.analog,
    Level.school,
    'Диодни превключващи схеми|Diode switching circuits',
    'Два диода и един резистор образуват логическа операция И или ИЛИ. Всяко стъпало губи около 0,6 V.|Two diodes and one resistor make a logical AND or OR. Each stage loses about 0.6 V.',
    'Диодната логика няма усилване: нивата не се възстановяват и схемите не могат да се свързват безкрайно една след друга.|Diode logic has no gain: levels are not restored, so stages cannot be cascaded indefinitely.',
    src: 'aoe:1 sedra',
    formula: r'Y = A + B,  Y = A B',
    tags: 'И ИЛИ диодна логика OR AND приоритет на захранване',
    demos: [
      for (final or in [true, false])
        dc(
          or ? 'ИЛИ' : 'И',
          or ? 'OR' : 'AND',
          () => or
              ? net(
                  '''
                UA vdc 2,10,1 a 0 ; U=5
                UB vdc 7,10,1 b 0 ; U=0
                D1 diode 11,3 a y
                D2 diode 11,7 b y
                R1 resistor 17,10,1 y 0 ; R=10000''',
                  rails: const {'0': 14},
                )
              : net(
                  '''
                UA vdc 2,10,1 a 0 ; U=5
                UB vdc 7,10,1 b 0 ; U=0
                D1 diode 12,3,2 y a
                D2 diode 12,7,2 y b
                R1 resistor 18,4,1 v y ; R=10000
                U vdc 23,8,1 v 0 ; U=5''',
                  rails: const {'0': 14},
                ),
          knobs: const ['UA.U', 'UB.U', 'R1.R'],
          steps: (c) {
            final a = c.p('UA', 'U'), b = c.p('UB', 'U'), y = or ? c.dcAt('R1').u : 5 - c.dcAt('R1').u;
            final src = or ? max(a, b) : 5 - min(a, b);
            final th = or ? src - _vd(_id(src, c.p('R1', 'R'))) : min(5.0, min(a, b) + _vd(_id(src, c.p('R1', 'R'))));
            String l(double v) => v > 3 ? '1' : (v < 1.5 ? '0' : '?');
            return [
              say(
                'Входове',
                'Inputs',
                or ? r'Y = A + B' : r'Y = A B',
                'A = ${l(a)} (${fq(a, 'V', 3)}), B = ${l(b)} (${fq(b, 'V', 3)})',
                'A = ${l(a)} (${fq(a, 'V', 3)}), B = ${l(b)} (${fq(b, 'V', 3)})',
              ),
              cmp(
                'Изход',
                'Output',
                or ? r'U_Y = ¦U¦_{max} - U_D' : r'U_Y = ¦U¦_{min} + U_D',
                'V',
                th,
                y,
                tol: .01,
                nbg: 'Логическо ниво: ${l(y)}.',
                nen: 'Logic level: ${l(y)}.',
              ),
            ];
          },
        ),
    ],
  ),
  en(
    'an.cc',
    Cat.analog,
    Level.university,
    'Усилвател с общ колектор|Common-collector amplifier',
    'Емитерният повторител почти не променя напрежението, но може да даде много по-голям ток.|The emitter follower hardly changes the voltage but can deliver far more current.',
    _ss,
    limits: _nopar,
    src: 'sedra aoe:2',
    formula: r"A = \frac{R'}{r_e + R'}",
    tags: 'емитерен повторител буфер emitter follower',
    demos: [
      tran(
        'Емитерен повторител',
        'Emitter follower',
        () => net(
          '''
          U1 vac 2,10,1 in 0 ; U=0.5 f=1000
          C1 capacitor 5,6 in b ; C=1e-5
          R1 resistor 10,3,1 v b ; R=47000
          R2 resistor 10,10,1 b 0 ; R=68000
          VT1 npn 14,6 v b e ; β=200
          RE resistor 15,11,1 e 0 ; R=1000
          C2 capacitor 19,9 e o ; C=1e-4
          RL resistor 23,11,1 o 0 ; R=1000
          U vdc 28,7,1 v 0 ; U=12''',
          rails: const {'v': -1, '0': 15},
        ),
        (p) => 3 / p('U1', 'f'),
        (c) {
          final ie = c.mean((t) => c.at('RE', t).cur, c.end - 1 / c.p('U1', 'f'), c.end),
              re = thermalVoltage / ie,
              r = 1 / (1 / c.p('RE', 'R') + 1 / c.p('RL', 'R'));
          final x = r / (re + r), b = c.p('VT1', 'β'), rin = 1 / (1 / c.p('R1', 'R') + 1 / c.p('R2', 'R') + 1 / ((b + 1) * (re + r)));
          return [
            say('Динамично съпротивление на емитера', 'Dynamic emitter resistance', r'r_e = \frac{U_T}{I_E}', fq(re, 'Ω', 3), fq(re, 'Ω', 3)),
            cmp(
              'Усилване по напрежение',
              'Voltage gain',
              r"A = \frac{R'}{r_e + R'},  R' = R_E ∥ R_L",
              '',
              x,
              c.acRms('RL', 'U1') / c.p('U1', 'U'),
              tol: .02,
            ),
            say('Входно съпротивление', 'Input resistance', r"R_{in} = R_1 ∥ R_2 ∥ (β + 1)(r_e + R')", fq(rin, 'Ω', 3), fq(rin, 'Ω', 3)),
            say('Усилване по ток', 'Current gain', r'A_i = A \frac{R_{in}}{R_L}', fmt(x * rin / c.p('RL', 'R'), 3), fmt(x * rin / c.p('RL', 'R'), 3)),
          ];
        },
        fromDc: true,
        n: 3000,
        knobs: const ['RL.R', 'RE.R', 'U1.U', 'VT1.β'],
        probes: const [Probe.u('U1'), Probe.u('RL')],
      ),
    ],
  ),
  en(
    'an.cb',
    Cat.analog,
    Level.university,
    'Усилвател с обща база|Common-base amplifier',
    'Сигналът влиза в емитера, а базата е заземена за променливия ток. Входното съпротивление е малко, усилването не обръща фазата.|The signal enters the emitter while the base is AC-grounded. Input resistance is low and the gain does not invert.',
    _ss,
    limits: 'Добрата работа при високи честоти зависи от конкретния транзистор и схема; капацитетите не са в модела.|Good high-frequency behaviour depends on the transistor and layout; capacitances are not modelled.',
    src: 'sedra aoe:2',
    formula: r'A = g_m (R_C ∥ R_L)',
    tags: 'CB нисък вход антенен усилвател common base',
    demos: [
      tran(
        'Обща база',
        'Common base',
        () => net(
          '''
          U1 vac 2,14,1 in 0 ; U=0.002 f=1000
          C1 capacitor 6,11 in e ; C=1e-3
          RE resistor 11,14,1 e 0 ; R=1000
          VT1 npn 10,6 k b e ; β=200
          RC resistor 11,1,1 v k ; R=2200
          R1 resistor 5,1,1 v b ; R=33000
          R2 resistor 5,8,1 b 0 ; R=10000
          CB capacitor 1,8,1 b 0 ; C=1e-3
          C2 capacitor 16,4 k o ; C=1e-4
          RL resistor 21,8,1 o 0 ; R=10000
          U vdc 26,6,1 v 0 ; U=12''',
          rails: const {'v': -3, '0': 18},
        ),
        (p) => 3 / p('U1', 'f'),
        (c) {
          final ic = c.mean((t) => c.at('VT1', t).i[0], c.end - 1 / c.p('U1', 'f'), c.end),
              gm = ic / thermalVoltage,
              r = 1 / (1 / c.p('RC', 'R') + 1 / c.p('RL', 'R'));
          return [
            say('Стръмност', 'Transconductance', r'g_m = \frac{I_C}{U_T}', fq(gm, 'S', 3), fq(gm, 'S', 3)),
            say('Входно съпротивление', 'Input resistance', r'R_{in} ≈ \frac{1}{g_m}', fq(1 / gm, 'Ω', 3), fq(1 / gm, 'Ω', 3)),
            cmp(
              'Усилване',
              'Gain',
              r'A = g_m (R_C ∥ R_L)',
              '',
              gm * r,
              c.acRms('RL', 'U1') / c.acRms('RE', 'U1'),
              tol: .03,
              nbg: 'Положително – без обръщане на фазата.',
              nen: 'Positive – no phase inversion.',
            ),
          ];
        },
        fromDc: true,
        n: 3000,
        knobs: const ['RC.R', 'RL.R', 'U1.U'],
        probes: const [
          Probe.u('U1', scale: 100, label: 'u(U1)·100'),
          Probe.u('RL'),
        ],
      ),
    ],
  ),
  en(
    'an.cascode',
    Cat.analog,
    Level.advanced,
    'Каскоден усилвател|Cascode amplifier',
    'Долният транзистор усилва тока, горният държи напрежението му почти постоянно. Така ефектът на Милър намалява.|The lower transistor amplifies current, the upper one keeps its voltage nearly constant. This reduces the Miller effect.',
    _ss,
    limits: _nopar,
    src: 'sedra aoe:2',
    formula: r'A = -g_m (R_C ∥ R_L)',
    tags: 'cascode Милър широка лента изходен импеданс',
    demos: [
      tran(
        'Каскод с два NPN',
        'Two-NPN cascode',
        () => net(
          '''
          U1 vac 1,17,1 in 0 ; U=0.002 f=1000
          C1 capacitor 5,13 in b ; C=1e-4
          R1 resistor 9,1,1 v g ; R=47000
          R2 resistor 9,9,1 g b ; R=22000
          R3 resistor 9,17,1 b 0 ; R=12000
          CG capacitor 5,8,1 g 0 ; C=1e-4
          VT1 npn 14,13 m b e ; β=200
          VT2 npn 14,6 k g m ; β=200
          RC resistor 15,1,1 v k ; R=3300
          RE resistor 15,18,1 e 0 ; R=1000
          CE capacitor 20,18,1 e 0 ; C=1e-3
          C2 capacitor 19,4 k o ; C=1e-4
          RL resistor 24,10,1 o 0 ; R=20000
          U vdc 29,8,1 v 0 ; U=15''',
          rails: const {'v': -3, '0': 22},
        ),
        (p) => 3 / p('U1', 'f'),
        (c) {
          final a = c.end - 1 / c.p('U1', 'f'),
              ic = c.mean((t) => c.at('VT1', t).i[0], a, c.end),
              gm = ic / thermalVoltage,
              r = 1 / (1 / c.p('RC', 'R') + 1 / c.p('RL', 'R'));
          double ac(double Function(double) f) {
            final m = c.mean(f, a, c.end);
            return c.rmsOf((t) => f(t) - m, a, c.end);
          }

          final um = ac((t) => c.at('VT1', t).v[0]);
          return [
            say('Стръмност', 'Transconductance', r'g_m = \frac{I_C}{U_T}', fq(gm, 'S', 3), fq(gm, 'S', 3)),
            cmp(
              'Общо усилване (модул)',
              'Total gain (magnitude)',
              r'A = g_m (R_C ∥ R_L)',
              '',
              gm * r,
              c.acRms('RL', 'U1') / c.p('U1', 'U'),
              tol: .05,
            ),
            say(
              'Усилване до колектора на VT1',
              'Gain to the collector of VT1',
              r'A_1 ≈ -1',
              '${fmt(um / max(1e-12, c.p('U1', 'U')), 3)} – напрежението там почти не се мени, затова обратната връзка през C_BC е слаба.',
              '${fmt(um / max(1e-12, c.p('U1', 'U')), 3)} – the voltage there barely moves, so feedback through C_BC is weak.',
            ),
          ];
        },
        fromDc: true,
        n: 3000,
        knobs: const ['RC.R', 'RL.R', 'U1.U'],
        probes: const [
          Probe.u('U1', scale: 100, label: 'u(U1)·100'),
          Probe.u('RL'),
        ],
      ),
    ],
  ),
  en(
    'an.bias',
    Cat.analog,
    Level.university,
    'Схеми за работна точка на BJT|BJT biasing circuits',
    'Работната точка трябва да остане на място, когато β и температурата се променят. Делителят с емитерен резистор се справя най-добре.|The operating point must stay put when β and temperature change. A divider with an emitter resistor does this best.',
    'Активен режим; V_BE се взема от модела на транзистора при 300 K.|Active mode; V_BE is taken from the transistor model at 300 K.',
    src: 'sedra aoe:2',
    formula: r'I_C = β \frac{U - U_{BE}}{R_B}',
    tags: 'покой фиксиран базов ток колекторна обратна връзка делител Q-point',
    demos: [
      for (final k in [0, 1, 2])
        dc(
          const ['Фиксиран базов ток', 'Колекторна обратна връзка', 'Делител с емитерен резистор'][k],
          const ['Fixed base current', 'Collector feedback', 'Divider with an emitter resistor'][k],
          () => switch (k) {
            0 => net(
              '''
              U vdc 2,8,1 v 0 ; U=12
              RB resistor 7,5,1 v b ; R=560000
              VT1 npn 11,9 k b 0 ; β=150
              RC resistor 12,4,1 v k ; R=2000''',
              rails: const {'v': 1, '0': 13},
            ),
            1 => net(
              '''
              U vdc 2,8,1 v 0 ; U=12
              RB resistor 8,7 b k ; R=300000
              VT1 npn 11,10 k b 0 ; β=150
              RC resistor 12,4,1 v k ; R=2000''',
              rails: const {'v': 1, '0': 14},
            ),
            _ => net(
              '''
              U vdc 2,8,1 v 0 ; U=12
              R1 resistor 7,5,1 v b ; R=33000
              R2 resistor 7,13,1 b 0 ; R=10000
              VT1 npn 11,9 k b e ; β=150
              RC resistor 12,4,1 v k ; R=2000
              RE resistor 12,14,1 e 0 ; R=700''',
              rails: const {'v': 1, '0': 18},
            ),
          },
          knobs: ['VT1.β', 'RC.R', if (k == 2) 'RE.R' else 'RB.R', 'U.U'],
          steps: (c) {
            final q = c.dcAt('VT1'), be = q.v[1] - q.v[2], b = c.p('VT1', 'β'), rc = c.p('RC', 'R'), u = c.p('U', 'U'), ic = q.i[0];
            double th(double b) => switch (k) {
              0 => b * (u - be) / c.p('RB', 'R'),
              1 => b * (u - be) / (c.p('RB', 'R') + (b + 1) * rc),
              _ => () {
                final a = c.p('R1', 'R'), d = c.p('R2', 'R');
                return b * (u * d / (a + d) - be) / (a * d / (a + d) + (b + 1) * c.p('RE', 'R'));
              }(),
            };
            final sat = q.v[0] - q.v[2] < .25, s = (th(1.1 * b) / th(b) - 1) * 100;
            return [
              if (k == 2)
                say('Напрежение и съпротивление на делителя', 'Divider voltage and resistance', r'U_B = \frac{U R_2}{R_1 + R_2},  R_B = R_1 ∥ R_2'),
              if (sat)
                say(
                  'Насищане',
                  'Saturation',
                  r'I_C ≈ \frac{U}{R_C}',
                  'Токът вече не следва β: ${fq(ic, 'A', 3)}.',
                  'The current no longer follows β: ${fq(ic, 'A', 3)}.',
                )
              else
                cmp(
                  'Колекторен ток',
                  'Collector current',
                  const [
                    r'I_C = β \frac{U - U_{BE}}{R_B}',
                    r'I_C = \frac{β (U - U_{BE})}{R_B + (β + 1) R_C}',
                    r'I_C = \frac{β (U_B - U_{BE})}{R_B + (β + 1) R_E}',
                  ][k],
                  'A',
                  th(b),
                  ic,
                  tol: .01,
                ),
              say('Напрежение колектор–емитер', 'Collector–emitter voltage', null, fq(q.v[0] - q.v[2], 'V', 3), fq(q.v[0] - q.v[2], 'V', 3)),
              say('Ако β нарасне с 10 %', 'If β rises by 10 %', null, 'I_C нараства с ${fmt(s, 2)} %.', 'I_C rises by ${fmt(s, 2)} %.'),
            ];
          },
        ),
    ],
  ),
  en(
    'an.feedback',
    Cat.analog,
    Level.university,
    'Отрицателна обратна връзка в транзисторно стъпало|Negative feedback in a transistor stage',
    'Част от изходния сигнал се връща обратно на входа. Усилването намалява, но става предвидимо и изкривяванията спадат.|Part of the output is returned to the input. Gain falls but becomes predictable, and distortion drops.',
    _ss,
    limits: 'Обратната връзка не винаги стабилизира: при голямо закъснение (фаза) веригата може да се възбуди.|Feedback does not always stabilise: with a large phase delay the loop can oscillate.',
    src: 'sedra aoe:2',
    formula: r'A_f = \frac{A}{1 + A β_f}',
    tags: 'емитерен резистор дълбочина на обратната връзка degeneration',
    demos: [
      tran(
        'Частично шунтиран емитер',
        'Partly bypassed emitter',
        () => net(
          '''
          U1 vac 2,12,1 in 0 ; U=0.01 f=1000
          C1 capacitor 5,8 in b ; C=1e-5
          R1 resistor 9,3,1 v b ; R=47000
          R2 resistor 9,14,1 b 0 ; R=10000
          VT1 npn 13,8 k b e ; β=200
          RC resistor 14,3,1 v k ; R=4700
          RF resistor 14,13,1 e f ; R=100
          RE resistor 14,18,1 f 0 ; R=1000
          CE capacitor 19,18,1 f 0 ; C=1e-3
          C2 capacitor 18,6 k o ; C=1e-5
          RL resistor 23,12,1 o 0 ; R=47000
          U vdc 28,8,1 v 0 ; U=12''',
          rails: const {'v': -1, '0': 22},
        ),
        (p) => 3 / p('U1', 'f'),
        (c) {
          final ic = c.mean((t) => c.at('VT1', t).i[0], c.end - 1 / c.p('U1', 'f'), c.end),
              gm = ic / thermalVoltage,
              r = 1 / (1 / c.p('RC', 'R') + 1 / c.p('RL', 'R'));
          final a = gm * r, bf = c.p('RF', 'R') / r;
          final (lo, hi) = c.range((t) => c.at('RL', t).u, c.end - 1 / c.p('U1', 'f'), c.end, 1500);
          return [
            say('Усилване без обратна връзка', 'Gain without feedback', r"A = g_m R',  R' = R_C ∥ R_L", fmt(a, 3), fmt(a, 3)),
            say('Коефициент на обратната връзка', 'Feedback factor', r"β_f = \frac{R_F}{R'}", fmt(bf, 3), fmt(bf, 3)),
            cmp(
              'Усилване с обратна връзка',
              'Gain with feedback',
              r'A_f = \frac{A}{1 + A β_f}',
              '',
              a / (1 + a * bf),
              c.acRms('RL', 'U1') / max(1e-12, c.p('U1', 'U')),
              tol: .03,
            ),
            say(
              'Несиметрия на изхода',
              'Output asymmetry',
              null,
              '+${fq(hi, 'V', 3)} / ${fq(lo, 'V', 3)}. Намали R_F: усилването расте, но полувълните стават различни.',
              '+${fq(hi, 'V', 3)} / ${fq(lo, 'V', 3)}. Lower R_F: the gain grows but the half-waves differ.',
            ),
          ];
        },
        fromDc: true,
        n: 3000,
        knobs: const ['RF.R', 'U1.U', 'RC.R'],
        probes: const [
          Probe.u('U1', scale: 20, label: 'u(U1)·20'),
          Probe.u('RL'),
        ],
      ),
    ],
  ),
  for (final k in [0, 1, 2]) _fetStage(k),
  en(
    'an.attenuator',
    Cat.analog,
    Level.school,
    'Атенюатор|Attenuator',
    'Мрежа от резистори отслабва сигнала точно определен брой децибели и запазва съгласуването.|A resistor network weakens a signal by an exact number of decibels and keeps the match.',
    'Източник и товар с еднакво съпротивление Z; 20 lg за напрежения важи само при равни импеданси.|Source and load with the same resistance Z; 20 lg of voltages holds only for equal impedances.',
    src: 'pozar aoe',
    formula: r'L = 20 \lg \frac{U_1}{U_2}',
    tags: 'Т-звено П-звено децибели съгласуване pad',
    demos: [
      for (final tee in [true, false])
        dc(
          tee ? 'Т-звено 10 dB' : 'П-звено 10 dB',
          tee ? '10 dB T pad' : '10 dB Π pad',
          () => tee
              ? net(
                  '''
                U vdc 2,8,1 a 0 ; U=10
                RS resistor 6,4 a b ; R=50
                R1 resistor 12,4 b m ; R=25.97
                R2 resistor 18,4 m o ; R=25.97
                R3 resistor 15,8,1 m 0 ; R=35.14
                RL resistor 22,8,1 o 0 ; R=50''',
                  rails: const {'0': 12},
                )
              : net(
                  '''
                U vdc 2,8,1 a 0 ; U=10
                RS resistor 6,4 a b ; R=50
                R1 resistor 10,8,1 b 0 ; R=96.25
                R3 resistor 14,4 b o ; R=71.15
                R2 resistor 18,8,1 o 0 ; R=96.25
                RL resistor 23,8,1 o 0 ; R=50''',
                  rails: const {'0': 12},
                ),
          knobs: const ['R1.R', 'R3.R', 'R2.R', 'RL.R'],
          steps: (c) {
            final u = c.p('U', 'U'), i = c.dcAt('RS').cur, u1 = u - i * c.p('RS', 'R'), u2 = c.dcAt('RL').u;
            final a = c.p('R1', 'R'), b = c.p('R2', 'R'), g = c.p('R3', 'R'), l = c.p('RL', 'R');
            double par(double x, double y) => x * y / (x + y);
            final z = tee ? a + par(g, b + l) : par(a, g + par(b, l));
            return [
              cmp(
                'Входно съпротивление',
                'Input resistance',
                tee ? r'Z = R_1 + R_3 ∥ (R_2 + R_L)' : r'Z = R_1 ∥ (R_3 + R_2 ∥ R_L)',
                'Ω',
                z,
                u1 / i,
                tol: .001,
              ),
              cmp(
                'Отношение на напреженията',
                'Voltage ratio',
                tee ? r'\frac{U_1}{U_2} = \frac{Z}{R_3 ∥ (R_2 + R_L)} \frac{R_2 + R_L}{R_L}' : r'\frac{U_1}{U_2} = 1 + \frac{R_3}{R_2 ∥ R_L}',
                '',
                tee ? z / par(g, b + l) * (b + l) / l : 1 + g / par(b, l),
                u1 / u2,
                tol: .001,
              ),
              say(
                'Затихване',
                'Attenuation',
                r'L = 20 \lg \frac{U_1}{U_2}',
                '${fmt(20 * log(u1 / u2) / ln10, 4)} dB',
                '${fmt(20 * log(u1 / u2) / ln10, 4)} dB',
              ),
              say(
                'Затихване по мощност',
                'Power attenuation',
                r'L = 10 \lg \frac{P_1}{P_2}',
                '${fmt(10 * log(u1 * i / (u2 * u2 / l)) / ln10, 4)} dB',
                '${fmt(10 * log(u1 * i / (u2 * u2 / l)) / ln10, 4)} dB',
              ),
            ];
          },
        ),
      sc(
        r'''
        L|затихване|attenuation|dB|10|0.5|60
        Z|импеданс|impedance|Ω|50|10|600''',
        r'''
        k|отношение на напреженията|voltage ratio||10^{\frac{L}{20}}
        R_1|Т-звено: надлъжни резистори|T pad: series resistors|Ω|Z \frac{k - 1}{k + 1}
        R_2|Т-звено: напречен резистор|T pad: shunt resistor|Ω|Z \frac{2 k}{k^2 - 1}
        R_3|П-звено: напречни резистори|Π pad: shunt resistors|Ω|Z \frac{k + 1}{k - 1}
        R_4|П-звено: надлъжен резистор|Π pad: series resistor|Ω|Z \frac{k^2 - 1}{2 k}
        η|предадена мощност|transmitted power||\frac{1}{k^2}''',
        title: 'Пресмятане на звената|Pad design',
        x: 'L',
        y: 'η',
      ),
    ],
  ),
  en(
    'an.classd',
    Cat.analog,
    Level.advanced,
    'Усилвател клас D|Class D amplifier',
    'Транзисторите само се включват и изключват. Ширината на импулсите следва звука, а LC филтърът го възстановява.|The transistors only switch on and off. Pulse width follows the audio and an LC filter restores it.',
    'Синусоида под честотата на среза на филтъра; носещата е много над нея.|Sine below the filter corner; the carrier is far above it.',
    limits: 'Мъртвото време, комутационните загуби и вградените диоди не се моделират, затова КПД е завишен.|Dead time, switching losses and body diodes are not modelled, so efficiency is overestimated.',
    src: 'aoe:2 mohan',
    formula: r'U_o = U \frac{U_m}{U_t}',
    tags: 'ШИМ мостов усилвател LC филтър PWM audio',
    demos: [
      tran(
        'Полумост с LC филтър',
        'Half bridge with an LC filter',
        () => net('''
          U1 vac 2,12,1 in 0 ; U=2.5 f=1000
          U2 signalGen 6,12,1 tr 0 ; U=5 off=0 f=40000 shape=2 r=1
          DA1 comparator 11,7 tr in g ; Uoh=12 Uol=-12
          VT1 pmos 17,3,0 x g v ; Ut=3 K=8
          VT2 nmos 17,11 x g w ; Ut=3 K=8
          L1 inductor 23,7 x o ; L=1.8e-4 r=0.05
          C1 capacitor 28,11,1 o 0 ; C=1e-6
          RL resistor 33,11,1 o 0 ; R=8 Rθ=0.5
          U3 vdc 38,4,1 v 0 ; U=12
          U4 vdc 38,12,1 0 w ; U=12'''),
        (p) => 1.5 / p('U1', 'f'),
        (c) {
          final a = c.end - 1 / c.p('U1', 'f'),
              po = c.mean((t) => c.at('RL', t).power, a, c.end, 3000),
              ps = -c.mean((t) => c.at('U3', t).power + c.at('U4', t).power, a, c.end, 5000);
          final m = 12 / 5 * c.p('U1', 'U'), w = 2 * pi * c.p('U1', 'f'), l = c.p('L1', 'L'), k = c.p('C1', 'C'), r = c.p('RL', 'R');
          final h = 1 / sqrt(sq(1 - w * w * l * k) + sq(w * l / r));
          return [
            say(
              'Честота на среза на филтъра',
              'Filter corner frequency',
              r'f_c = \frac{1}{2 π \sqrt{L C}}',
              fq(1 / (2 * pi * sqrt(l * k)), 'Hz', 3),
              fq(1 / (2 * pi * sqrt(l * k)), 'Hz', 3),
            ),
            cmp(
              'Ефективно изходно напрежение',
              'RMS output voltage',
              r'U_o = U_3 \frac{U_1}{U_t}',
              'V',
              m * h,
              c.rmsOf((t) => c.at('RL', t).u, a, c.end, 3000),
              tol: .06,
              nbg: 'U_t = 5 V е амплитудата на триона.',
              nen: 'U_t = 5 V is the triangle amplitude.',
            ),
            say('Мощност в товара', 'Load power', r'P = \frac{U_o^2}{R_L}', fq(po, 'W', 3), fq(po, 'W', 3)),
            say(
              'КПД в модела',
              'Model efficiency',
              r'η = \frac{P_o}{P_s}',
              '${fmt(100 * po / max(1e-9, ps), 3)} %. Реалните усилватели достигат около 85–95 %.',
              '${fmt(100 * po / max(1e-9, ps), 3)} %. Real amplifiers reach about 85–95 %.',
            ),
          ];
        },
        n: 9000,
        knobs: const ['U1.U', 'C1.C'],
        probes: const [
          Probe.u('RL'),
          Probe.u('U1', scale: -1, label: '−u(U1)'),
        ],
      ),
    ],
  ),
  en(
    'an.instrumentation',
    Cat.analog,
    Level.university,
    'Инструментален усилвател|Instrumentation amplifier',
    'Три операционни усилвателя усилват само разликата между два сигнала. Усилването се задава с един резистор.|Three op-amps amplify only the difference of two signals. One resistor sets the gain.',
    'Потискането на общия сигнал зависи от съвпадението на резисторите R3–R6.|Common-mode rejection depends on matching R3–R6.',
    limits: _nogbw,
    src: 'sedra aoe:5',
    formula: r'U_o = (1 + \frac{2 R}{R_G}) (U_2 - U_1)',
    tags: 'тензодатчик ЕКГ синфазен сигнал CMRR INA',
    uses: 'Везни, ЕКГ, измерване с мост.|Scales, ECG, bridge measurements.',
    demos: [
      dc(
        'Три усилвателя',
        'Three op-amps',
        () => net('''
          UC vdc 1,20,1 cm 0 ; U=2
          UD vdc 1,12,3 p cm ; U=0.05
          DA1 opamp 8,5 cm n1 a
          DA2 opamp 8,17 p n2 b
          R1 resistor 13,8,1 a n1 ; R=10000
          RG resistor 13,12,1 n1 n2 ; R=1000
          R2 resistor 13,16,1 n2 b ; R=10000
          R3 resistor 18,5 a m ; R=10000
          R4 resistor 24,5 m o ; R=10000
          R5 resistor 18,20 b q ; R=10000
          R6 resistor 22,24,1 q 0 ; R=10000
          DA3 opamp 26,12 q m o
          RL resistor 32,16,1 o 0 ; R=10000'''),
        knobs: const ['UD.U', 'UC.U', 'RG.R', 'R4.R'],
        steps: (c) {
          final ud = c.p('UD', 'U'), g = 1 + 2 * c.p('R1', 'R') / c.p('RG', 'R'), k = c.p('R4', 'R') / c.p('R3', 'R'), uo = c.dcAt('RL').u;
          final a = c.p('UC', 'U') - ud * c.p('R1', 'R') / c.p('RG', 'R'),
              b = a + g * ud,
              th = b / 2 * (1 + k) - a * k,
              sat = th.abs() > 13.4 || a.abs() > 13.4 || b.abs() > 13.4;
          return [
            say('Усилване на разликата', 'Differential gain', r'G = 1 + \frac{2 R_1}{R_G}', fmt(g, 4), fmt(g, 4)),
            if (sat)
              say('Насищане на усилвател', 'An op-amp saturates', null, 'Изход: ${fq(uo, 'V', 3)}.', 'Output: ${fq(uo, 'V', 3)}.')
            else
              cmp(
                'Изход',
                'Output',
                r'U_o = G (U_2 - U_1)',
                'V',
                th,
                uo,
                tol: .001,
                nbg: k == 1 ? 'Общото напрежение UC не се вижда.' : 'R4 ≠ R3: част от общото напрежение преминава.',
                nen: k == 1 ? 'The common voltage UC is rejected.' : 'R4 ≠ R3: part of the common voltage leaks through.',
              ),
          ];
        },
      ),
    ],
  ),
  en(
    'an.vtoi',
    Cat.analog,
    Level.university,
    'Преобразувател напрежение–ток|Voltage-to-current converter',
    'Токът се задава от входното напрежение и един резистор. Товарът не го променя, докато изходът не опре в захранването.|The input voltage and one resistor set the current. The load does not change it until the output hits the supply.',
    'Точно само в работния обхват: U_o = I (R + R_L) трябва да е под напрежението на насищане.|Exact only within compliance: U_o = I (R + R_L) must stay below saturation.',
    limits: _nogbw,
    src: 'sedra aoe:4',
    formula: r'I = \frac{U}{R}',
    tags: 'източник на ток compliance 4-20 mA токова верига',
    demos: [
      dc(
        'Товар в обратната връзка',
        'Load in the feedback path',
        () => net('''
          U1 vdc 2,9,1 a 0 ; U=2
          DA1 opamp 9,6 a m o
          RL resistor 15,8,1 o m ; R=1000
          R1 resistor 15,14,1 m 0 ; R=1000'''),
        knobs: const ['RL.R', 'U1.U', 'R1.R'],
        steps: (c) {
          final u = c.p('U1', 'U'), i = c.dcAt('RL').cur, lim = c.p('DA1', 'Us') - 1.5, need = u / c.p('R1', 'R') * (c.p('R1', 'R') + c.p('RL', 'R'));
          return [
            say(
              'Нужно изходно напрежение',
              'Required output voltage',
              r'U_o = I (R_1 + R_L)',
              '${fq(need, 'V', 3)}; граница: ${fq(lim, 'V', 3)}.',
              '${fq(need, 'V', 3)}; limit: ${fq(lim, 'V', 3)}.',
            ),
            if (need.abs() < lim)
              cmp(
                'Ток през товара',
                'Load current',
                r'I = \frac{U_1}{R_1}',
                'A',
                u / c.p('R1', 'R'),
                i,
                tol: .001,
                nbg: 'Не зависи от R_L.',
                nen: 'Independent of R_L.',
              )
            else
              say(
                'Извън работния обхват',
                'Out of compliance',
                r'I = \frac{U_{sat}}{R_1 + R_L}',
                'Токът вече зависи от товара: ${fq(i, 'A', 3)}.',
                'The current now depends on the load: ${fq(i, 'A', 3)}.',
              ),
          ];
        },
      ),
    ],
  ),
  en(
    'an.logamp',
    Cat.analog,
    Level.advanced,
    'Изчислителни схеми|Computing circuits',
    'Диодът в обратната връзка превръща умножението в събиране: изходът е логаритъм от входа. Обратната схема дава експонента.|A diode in the feedback turns multiplication into addition: the output is the logarithm of the input. The reverse circuit gives the exponential.',
    'Само положителен вход; изходът зависи от температурата чрез U_T и I_S.|Positive input only; the output depends on temperature through U_T and I_S.',
    limits: 'При голям ток пречи последователното съпротивление на диода. Реалните схеми компенсират температурата с втори елемент.|At high current the diode series resistance interferes. Real circuits compensate temperature with a second device.',
    src: 'sedra aoe:4',
    formula: r'U_o = -n U_T \ln \frac{U}{R I_S}',
    tags: 'логаритмичен усилвател антилогаритмичен аналогов компютър log amp',
    demos: [
      dc(
        'Логаритмичен',
        'Logarithmic',
        () => net('''
          U1 vdc 2,9,1 a 0 ; U=1
          R1 resistor 6,5 a m ; R=10000
          D1 diode 13,1 m o
          DA1 opamp 13,6 0 m o
          RL resistor 19,10,1 o 0 ; R=10000'''),
        knobs: const ['U1.U', 'R1.R'],
        steps: (c) {
          final i = c.p('U1', 'U') / c.p('R1', 'R'), uo = c.dcAt('RL').u;
          return [
            say('Ток през диода', 'Diode current', r'I = \frac{U_1}{R_1}', fq(i, 'A', 3), fq(i, 'A', 3)),
            cmp('Изход', 'Output', r'U_o = -n U_T \ln(\frac{I}{I_S} + 1)', 'V', -_vd(i), uo, tol: .002),
            say(
              'Десет пъти по-голям вход',
              'Ten times larger input',
              r'ΔU = -n U_T \ln 10',
              fq(-1.752 * thermalVoltage * ln10, 'V', 3),
              fq(-1.752 * thermalVoltage * ln10, 'V', 3),
            ),
          ];
        },
      ),
      dc(
        'Антилогаритмичен',
        'Antilogarithmic',
        () => net('''
          U1 vdc 2,9,1 a 0 ; U=0.45
          D1 diode 6,5 a m
          R1 resistor 13,1 m o ; R=10000
          DA1 opamp 13,6 0 m o
          RL resistor 19,10,1 o 0 ; R=10000'''),
        knobs: const ['U1.U', 'R1.R'],
        steps: (c) {
          final u = c.p('U1', 'U'),
              i = c.dcAt('D1').cur,
              uo = c.dcAt('RL').u,
              th = -c.p('R1', 'R') * 2.52e-9 * (exp((u - i * .568) / (1.752 * thermalVoltage)) - 1);
          return [
            say('Ток през диода', 'Diode current', r'I = I_S (\e{\frac{U_1}{n U_T}} - 1)', fq(i, 'A', 3), fq(i, 'A', 3)),
            if (uo > -13.4)
              cmp('Изход', 'Output', r'U_o = -R_1 I', 'V', th, uo, tol: .01)
            else
              say(
                'Насищане',
                'Saturation',
                null,
                'Експонентата расте твърде бързо: изходът е ограничен на ${fq(uo, 'V', 3)}.',
                'The exponential grows too fast: the output is limited to ${fq(uo, 'V', 3)}.',
              ),
          ];
        },
      ),
    ],
  ),
  en(
    'an.monostable',
    Cat.analog,
    Level.university,
    'Моностабилен мултивибратор с ОУ|Op-amp monostable multivibrator',
    'Кратък пусков импулс прехвърля изхода в другото състояние. След време, определено от RC, той сам се връща.|A short trigger pulse flips the output. After a time set by RC it returns by itself.',
    'Конкретна топология: положителна обратна връзка R1–R2, диод върху времезадаващия кондензатор; ОУ работи като компаратор с изход ±12 V.|Specific topology: positive feedback R1–R2 and a diode across the timing capacitor; the op-amp works as a comparator with ±12 V output.',
    limits: _nogbw,
    src: 'sedra',
    formula: r'T = R C \ln \frac{1 + \frac{U_D}{U_s}}{1 - β}',
    tags: 'едновибратор чакащ мултивибратор импулс закъснение one-shot',
    demos: [
      tran(
        'Един импулс след пускане',
        'One pulse after a trigger',
        () => net('''
          R3 resistor 12,1 m o ; R=10000
          C1 capacitor 5,8,1 m 0 ; C=1e-7
          D1 diode 1,8,1 m 0
          DA1 comparator 12,6 q m o ; Uoh=12 Uol=-12 init=1
          R1 resistor 18,10,1 o q ; R=10000
          R2 resistor 18,16,1 q 0 ; R=10000
          D2 diode 12,14,2 q x
          R4 resistor 7,18,1 x 0 ; R=10000
          C2 capacitor 4,14 g x ; C=1e-9
          U1 pulse 1,18,1 g 0 ; U=10 f=200 D=0.8 td=0.001'''),
        (p) => .009,
        (c) {
          const us = 12.0;
          final b = c.p('R2', 'R') / (c.p('R1', 'R') + c.p('R2', 'R')), rc = c.p('R3', 'R') * c.p('C1', 'C');
          // Ширина на отрицателния импулс от симулацията.
          final n = c.run!.length - 1;
          double? a, e;
          for (var i = 1; i <= n && e == null; i++) {
            final t = c.end * i / n, u = c.at('R1', t).v[0];
            if (a == null && u < 0 && t > 1e-3) a = t;
            if (a != null && u > 0) e = t;
          }
          final ud = _vd((us + .6) / c.p('R3', 'R')), th = rc * log((1 + ud / us) / (1 - b));
          return [
            say('Положителна обратна връзка', 'Positive feedback', r'β = \frac{R_2}{R_1 + R_2}', fmt(b, 3), fmt(b, 3)),
            say('Времеконстанта', 'Time constant', r'τ = R_3 C_1', fq(rc, 's', 3), fq(rc, 's', 3)),
            if (a != null && e != null)
              cmp('Дължина на импулса', 'Pulse length', r'T = R_3 C_1 \ln \frac{1 + \frac{U_D}{U_s}}{1 - β}', 's', th, e - a, tol: .05)
            else
              say(
                'Импулсът не се побира в показания интервал',
                'The pulse does not fit in the shown interval',
                null,
                'Очаквано: ${fq(th, 's', 3)}.',
                'Expected: ${fq(th, 's', 3)}.',
              ),
          ];
        },
        classifyFault: (sim, error) {
          if (error.fault == CircuitFault.noConvergence && contradictoryComparatorDc(sim.devs, sim.topo.nodeCount, sim.ties, 'DA1')) {
            return CircuitError(CircuitFault.noStableDc, ['DA1']);
          }
          return error;
        },
        fromDc: true,
        n: 6000,
        knobs: const ['R3.R', 'C1.C'],
        probes: const [
          Probe.u('R1', pins: (0, -1), label: 'u(OUT)'),
          Probe.u('C1'),
          Probe.u('U1'),
        ],
      ),
    ],
  ),
  en(
    'an.bistable',
    Cat.analog,
    Level.university,
    'Бистабилен мултивибратор с ОУ|Op-amp bistable multivibrator',
    'Положителната обратна връзка създава две устойчиви състояния. Кратък импулс ги сменя и схемата помни последното.|Positive feedback creates two stable states. A short pulse switches them and the circuit remembers the last one.',
    'Входният импулс трябва да надхвърли прага U_s R1/R2; ОУ работи като компаратор с изход ±12 V.|The input pulse must exceed the threshold U_s R1/R2; the op-amp works as a comparator with ±12 V output.',
    limits: _nogbw,
    src: 'sedra',
    formula: r'U_t = U_s \frac{R_1}{R_2}',
    tags: 'тригер памет хистерезис Шмит flip-flop latch',
    demos: [
      tran(
        'Памет за един бит',
        'One-bit memory',
        () => net('''
          U1 pulse 2,8,1 s x ; U=6 f=100 D=0.1 td=0.001
          U2 pulse 2,14,3 0 x ; U=6 f=100 D=0.1 td=0.005
          R1 resistor 7,5 s q ; R=10000
          DA1 comparator 14,4 q 0 o ; Uoh=12 Uol=-12 init=0
          R2 resistor 14,9 q o ; R=47000
          RL resistor 20,9,1 o 0 ; R=10000'''),
        (p) => .02,
        (c) {
          final th = 12 * c.p('R1', 'R') / c.p('R2', 'R'), a = c.at('RL', .0035).u, b = c.at('RL', .0085).u;
          return [
            say('Праг на превключване', 'Switching threshold', r'U_t = U_s \frac{R_1}{R_2}', '±${fq(th, 'V', 3)}', '±${fq(th, 'V', 3)}'),
            say(
              c.p('U1', 'U') > th ? 'Импулсът е достатъчен' : 'Импулсът е твърде малък',
              c.p('U1', 'U') > th ? 'The pulse is large enough' : 'The pulse is too small',
            ),
            say('След положителния импулс (3,5 ms)', 'After the positive pulse (3.5 ms)', null, fq(a, 'V', 3), fq(a, 'V', 3)),
            say('След отрицателния импулс (8,5 ms)', 'After the negative pulse (8.5 ms)', null, fq(b, 'V', 3), fq(b, 'V', 3)),
          ];
        },
        n: 3000,
        knobs: const ['U1.U', 'U2.U', 'R2.R'],
        probes: const [
          Probe.u('RL'),
          Probe.u('R1', pins: (0, -1), label: 'u(IN)'),
        ],
      ),
    ],
  ),
  en(
    'an.zerocross',
    Cat.analog,
    Level.school,
    'Детектор на преминаване през нулата|Zero-crossing detector',
    'Компараторът сменя изхода си точно когато синусоидата сменя знака. Хистерезисът премахва лъжливите превключвания от шум.|The comparator flips exactly when the sine changes sign. Hysteresis removes false switching caused by noise.',
    'Без отместване и закъснение; входът остава в допустимия обхват на компаратора.|No offset or delay; the input stays within the comparator’s allowed range.',
    limits: 'Учебна схема с ниско напрежение, не за директно свързване към мрежа.|Low-voltage teaching circuit, not for direct mains connection.',
    src: 'aoe:4 sedra',
    formula: r'Δt = \frac{1}{2 f}',
    tags: 'компаратор хистерезис шум правоъгълен сигнал ZCD',
    demos: [
      tran(
        'Синусоида с шум',
        'Sine with noise',
        () => net('''
          U1 vac 2,14,1 b 0 ; U=1 f=100
          U2 vac 2,8,1 a b ; U=0.08 f=5170
          DA1 comparator 9,8 a 0 o ; Uoh=5 Uol=0 Uh=0.3
          R1 resistor 15,12,1 o 0 ; R=1000'''),
        (p) => 3 / p('U1', 'f'),
        (c) {
          var n = 0;
          final m = c.run!.length - 1;
          var old = c.at('R1', c.end / m).u > 2;
          for (var i = 2; i <= m; i++) {
            final h = c.at('R1', c.end * i / m).u > 2;
            if (h != old) n++;
            old = h;
          }
          final h = c.p('DA1', 'Uh'), need = 2 * sqrt(2) * c.p('U2', 'U');
          return [
            say(
              'Очаквани превключвания за три периода (без началото)',
              'Expected transitions in three periods (excluding the start)',
              r'N = 2 · 3 - 1',
            ),
            say('Превключвания в симулацията', 'Transitions in the simulation', null, '$n', '$n'),
            say(
              h > need ? 'Хистерезисът е по-голям от размаха на шума' : 'Хистерезисът е по-малък от размаха на шума',
              h > need ? 'Hysteresis exceeds the noise swing' : 'Hysteresis is below the noise swing',
              r'U_h > 2 U_{noise}',
              '${fq(h, 'V', 3)} срещу ${fq(need, 'V', 3)}. Цената е малко закъснение.',
              '${fq(h, 'V', 3)} versus ${fq(need, 'V', 3)}. The price is a small delay.',
            ),
          ];
        },
        n: 6000,
        knobs: const ['DA1.Uh', 'U2.U', 'U1.U'],
        probes: const [
          Probe.u('U2', pins: (0, -1), label: 'u(IN)'),
          Probe.u('R1'),
        ],
      ),
    ],
  ),
  en(
    'an.tone',
    Cat.analog,
    Level.university,
    'Тонкоректор|Tone control',
    'Два потенциометъра променят поотделно ниските и високите тонове. Средните остават почти същите.|Two potentiometers change bass and treble separately. The mid tones stay almost the same.',
    'Активна схема на Баксандал с един ОУ; в средно положение характеристиката е равна.|Active Baxandall circuit with one op-amp; at mid position the response is flat.',
    limits: _nogbw,
    src: 'aoe:4',
    formula: r'A_b = -\frac{R_2 + R_P}{R_1}',
    tags: 'Баксандал бас високи еквалайзер bass treble Baxandall',
    demos: [
      acs(
        'Коректор на Баксандал',
        'Baxandall control',
        () => net('''
          U1 vac 1,10,1 in 0 ; U=1 f=100
          R1 resistor 6,3 in a ; R=11000
          RP1 pot 12,3,2 b w a ; R=100000 k=0.2
          R2 resistor 18,3 b o ; R=11000
          C1 capacitor 9,8 a w ; C=4.7e-8
          C2 capacitor 15,8 w b ; C=4.7e-8
          R3 resistor 12,13,1 w m ; R=11000
          R4 resistor 6,18 in d ; R=3300
          RP2 pot 12,18 d x e ; R=470000 k=0.5
          R5 resistor 18,18 e o ; R=3300
          C3 capacitor 17,12 x m ; C=2.2e-9
          DA1 opamp 26,11 0 m o
          RL resistor 32,14,1 o 0 ; R=10000'''),
        (c) {
          double g(double f) => 20 * log(c.uAt('RL', f).abs / max(1e-12, c.uAt('U1', f).abs)) / ln10;
          String q(double f) => '${fmt(g(f), 3)} dB';
          final lim = 20 * log((c.p('R2', 'R') + c.p('RP1', 'R')) / c.p('R1', 'R')) / ln10;
          return [
            say('Най-голямо повдигане на ниските', 'Maximum bass boost', r'20 \lg \frac{R_2 + R_P}{R_1}', '±${fmt(lim, 3)} dB', '±${fmt(lim, 3)} dB'),
            say('Ниски: 20 Hz', 'Bass: 20 Hz', null, q(20), q(20)),
            say('Средни: 1 kHz', 'Mid: 1 kHz', null, q(1000), q(1000)),
            say('Високи: 15 kHz', 'Treble: 15 kHz', null, q(15000), q(15000)),
          ];
        },
        knobs: const ['RP1.k', 'RP2.k', 'U1.f'],
        probes: const [Probe.u('U1'), Probe.u('RL')],
      ),
    ],
  ),
  en(
    'an.pga',
    Cat.analog,
    Level.university,
    'Усилвател с програмируемо усилване|Programmable-gain amplifier',
    'MOSFET ключове избират кой резистор участва в обратната връзка. Така микроконтролер може да сменя усилването.|MOSFET switches choose which resistor takes part in the feedback. So a microcontroller can change the gain.',
    'Съпротивлението на отворения канал R_on се добавя към резистора и внася грешка.|The channel resistance R_on adds to the resistor and causes an error.',
    limits: 'Преходните процеси при превключване не са показани.|Switching transients are not shown.',
    src: 'aoe:4 sedra',
    formula: r'A = 1 + \frac{R_F}{R_G + R_{on}}',
    tags: 'PGA превключване на усилване цифрово управление',
    demos: [
      dc(
        'Две стъпки на усилване',
        'Two gain steps',
        () => net('''
          U1 vdc 1,9,1 a 0 ; U=0.1
          DA1 opamp 8,5 a m o
          RF resistor 14,7,1 o m ; R=10000
          R1 resistor 14,14,1 m x ; R=1111
          R2 resistor 22,14,1 m y ; R=101
          VT1 nmos 13,19 x g1 0 ; K=0.5
          VT2 nmos 21,19 y g2 0 ; K=0.5
          U2 vdc 7,22,1 g1 0 ; U=10
          U3 vdc 17,24,1 g2 0 ; U=0
          RL resistor 28,9,1 o 0 ; R=10000'''),
        knobs: const ['U2.U', 'U3.U', 'U1.U', 'VT2.K'],
        steps: (c) {
          double on(String q, String g) {
            final ov = c.p(g, 'U') - c.p(q, 'Ut');
            return ov <= 0 ? double.infinity : 1 / (c.p(q, 'K') * ov);
          }

          final a = on('VT1', 'U2'),
              b = on('VT2', 'U3'),
              g = 1 / (c.p('R1', 'R') + a) + 1 / (c.p('R2', 'R') + b),
              k = 1 + c.p('RF', 'R') * g,
              uo = c.dcAt('RL').u;
          String r(double v) => v.isFinite ? fq(v, 'Ω', 3) : '∞';
          return [
            say(
              'Съпротивление на ключовете',
              'Switch resistance',
              r'R_{on} = \frac{1}{K (U_{GS} - U_t)}',
              'VT1: ${r(a)}; VT2: ${r(b)}',
              'VT1: ${r(a)}; VT2: ${r(b)}',
            ),
            say(
              'Проводимост към маса',
              'Conductance to ground',
              r'G = \frac{1}{R_1 + R_{on1}} + \frac{1}{R_2 + R_{on2}}',
              fq(g, 'S', 3),
              fq(g, 'S', 3),
            ),
            if (k * c.p('U1', 'U') < 13.4)
              cmp('Усилване', 'Gain', r'A = 1 + R_F G', '', k, uo / c.p('U1', 'U'), tol: .01)
            else
              say(
                'Насищане',
                'Saturation',
                null,
                'Нужни са ${fq(k * c.p('U1', 'U'), 'V', 3)}, изходът дава ${fq(uo, 'V', 3)}.',
                'Needed: ${fq(k * c.p('U1', 'U'), 'V', 3)}, the output gives ${fq(uo, 'V', 3)}.',
              ),
          ];
        },
      ),
    ],
  ),
];

Schematic _mult(int n) {
  final b = StringBuffer('U vac 1,12,1 a 0 ; U=5 f=1000\n');
  final up = ['a', 't1', 't2'], dn = ['0', 'b1', 'b2'];
  for (var k = 1; k <= n; k++) {
    final odd = k.isOdd, i = (k + 1) ~/ 2, x = 5 + 5 * (k - 1);
    // Нечетните кондензатори са в горната верига, четните – в долната.
    b.writeln(odd ? 'C$k capacitor $x,4 ${up[i - 1]} ${up[i]} ; C=1e-6' : 'C$k capacitor $x,16 ${dn[i - 1]} ${dn[i]} ; C=1e-6');
    b.writeln(odd ? 'D$k diode ${x + 3},10,3 ${dn[i - 1]} ${up[i]}' : 'D$k diode ${x + 3},10,1 ${up[i]} ${dn[i]}');
  }
  b.write('RL resistor ${5 * n + 8},20,${n.isOdd ? 1 : 1} ${n.isOdd ? up[(n + 1) ~/ 2] : dn[n ~/ 2]} 0 ; R=10000000');
  return net(b.toString(), rails: const {'0': 24});
}

/// Трите стъпала с MOSFET: 0 – общ сорс, 1 – общ дрейн, 2 – общ гейт.
Entry _fetStage(int k) => en(
  const ['an.cs', 'an.cd', 'an.cg'][k],
  Cat.analog,
  Level.university,
  const [
    'Усилвател с общ сорс|Common-source amplifier',
    'Усилвател с общ дрейн|Common-drain amplifier',
    'Усилвател с общ гейт|Common-gate amplifier',
  ][k],
  const [
    'Напрежението на гейта управлява тока, а той създава усилено напрежение върху R_D. Изходът е обърнат по фаза.|The gate voltage controls the current, which makes an amplified voltage across R_D. The output is inverted.',
    'Сорсовият повторител повтаря напрежението на гейта, без да товари източника.|The source follower copies the gate voltage without loading the source.',
    'Сигналът влиза в сорса, а гейтът е заземен за променливия ток. Входното съпротивление е малко.|The signal enters the source while the gate is AC-grounded. The input resistance is low.',
  ][k],
  const [
    'Малък сигнал, режим на насищане, сорс, заземен за променливия ток.|Small signal, saturation region, source AC-grounded.',
    'Малък сигнал, режим на насищане.|Small signal, saturation region.',
    'Малък сигнал, режим на насищане, гейт, заземен за променливия ток.|Small signal, saturation region, gate AC-grounded.',
  ][k],
  limits: 'Капацитетите и ефектът на подложката не се моделират.|Capacitances and the body effect are not modelled.',
  src: 'sedra',
  formula: const [r'A = -g_m (R_D ∥ r_o ∥ R_L)', r"A = \frac{g_m R'}{1 + g_m R'}", r'A ≈ g_m (R_D ∥ R_L)'][k],
  tags: const ['CS полеви транзистор усилвател стръмност', 'сорсов повторител CD буфер source follower', 'CG нисък входен импеданс common gate'][k],
  demos: [
    tran(
      const ['Общ сорс', 'Сорсов повторител', 'Общ гейт'][k],
      const ['Common source', 'Source follower', 'Common gate'][k],
      () => switch (k) {
        0 => net(
          '''
          U1 vac 2,12,1 in 0 ; U=0.02 f=1000
          C1 capacitor 5,8 in g ; C=1e-6
          R1 resistor 9,3,1 v g ; R=1000000
          R2 resistor 9,14,1 g 0 ; R=470000
          VT1 nmos 13,8 d g s ; K=0.02
          RD resistor 14,3,1 v d ; R=2200
          RS resistor 14,14,1 s 0 ; R=560
          CS capacitor 18,14,1 s 0 ; C=1e-3
          C2 capacitor 19,5 d o ; C=1e-5
          RL resistor 24,12,1 o 0 ; R=22000
          U vdc 29,8,1 v 0 ; U=12''',
          rails: const {'v': -1, '0': 18},
        ),
        1 => net(
          '''
          U1 vac 2,12,1 in 0 ; U=0.5 f=1000
          C1 capacitor 5,8 in g ; C=1e-6
          R1 resistor 9,3,1 v g ; R=1000000
          R2 resistor 9,14,1 g 0 ; R=1500000
          VT1 nmos 13,8 v g s ; K=0.02
          RS resistor 14,14,1 s 0 ; R=1000
          C2 capacitor 19,11 s o ; C=1e-4
          RL resistor 24,14,1 o 0 ; R=1000
          U vdc 29,8,1 v 0 ; U=12''',
          rails: const {'v': -1, '0': 18},
        ),
        _ => net(
          '''
          U1 vac 2,16,1 in 0 ; U=0.02 f=1000
          C1 capacitor 6,13 in s ; C=1e-3
          RS resistor 12,16,1 s 0 ; R=560
          VT1 nmos 11,8 d g s ; K=0.02
          RD resistor 12,3,1 v d ; R=2200
          R1 resistor 6,3,1 v g ; R=1000000
          R2 resistor 6,11,1 g 0 ; R=470000
          CG capacitor 2,10,1 g 0 ; C=1e-6
          C2 capacitor 17,5 d o ; C=1e-5
          RL resistor 22,11,1 o 0 ; R=22000
          U vdc 27,8,1 v 0 ; U=12''',
          rails: const {'v': -1, '0': 20},
        ),
      },
      (p) => 3 / p('U1', 'f'),
      (c) {
        final a = c.end - 1 / c.p('U1', 'f'),
            id = c.mean((t) => c.at('VT1', t).i[0], a, c.end),
            ds = c.mean((t) => c.at('VT1', t).v[0] - c.at('VT1', t).v[2], a, c.end);
        final lam = c.p('VT1', 'λ'),
            gm = sqrt(2 * c.p('VT1', 'K') * max(0, id) * (1 + lam * ds)),
            ro = (1 + lam * ds) / (lam * max(id, 1e-12)),
            rl = c.p('RL', 'R');
        final r = k == 1 ? 1 / (1 / c.p('RS', 'R') + 1 / rl + 1 / ro) : 1 / (1 / c.p('RD', 'R') + 1 / rl + (k == 0 ? 1 / ro : 0));
        final th = k == 1
            ? gm * r / (1 + gm * r)
            : k == 0
            ? gm * r
            : (gm + 1 / ro) / (1 / c.p('RD', 'R') + 1 / rl + 1 / ro);
        return [
          say('Ток на покой', 'Quiescent current', r'I_D = \frac{K}{2} (U_{GS} - U_t)^2', fq(id, 'A', 3), fq(id, 'A', 3)),
          say('Стръмност', 'Transconductance', r'g_m = \sqrt{2 K I_D}', fq(gm, 'S', 3), fq(gm, 'S', 3)),
          if (k == 2) say('Входно съпротивление', 'Input resistance', r'R_{in} ≈ \frac{1}{g_m}', fq(1 / gm, 'Ω', 3), fq(1 / gm, 'Ω', 3)),
          cmp(
            k == 0 ? 'Усилване (модул)' : 'Усилване',
            k == 0 ? 'Gain (magnitude)' : 'Gain',
            const [
              r'A = g_m (R_D ∥ r_o ∥ R_L)',
              r"A = \frac{g_m R'}{1 + g_m R'},  R' = R_S ∥ R_L ∥ r_o",
              r'A = (g_m + \frac{1}{r_o}) (R_D ∥ R_L ∥ r_o)',
            ][k],
            '',
            th,
            c.acRms('RL', 'U1') / max(1e-12, k == 2 ? c.acRms('RS', 'U1') : c.p('U1', 'U')),
            tol: .03,
          ),
        ];
      },
      fromDc: true,
      n: 3000,
      knobs: [if (k != 1) 'RD.R' else 'RS.R', 'RL.R', 'U1.U', 'VT1.K'],
      probes: [
        if (k == 1) const Probe.u('U1') else const Probe.u('U1', scale: 10, label: 'u(U1)·10'),
        const Probe.u('RL'),
      ],
    ),
  ],
);
