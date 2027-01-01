import 'dart:math' show ln2;

import 'compact.dart';
import 'kit.dart';

const _nogbw = 'Честотната лента, входният ток и отместването на ОУ не се моделират.|Op-amp bandwidth, input current and offset are not modelled.';
const _f555 = 'Функционален модел на 555: прагове ⅓ и ⅔ от захранването.|Functional 555 model: thresholds at ⅓ and ⅔ of the supply.';

CalcStep _q(String bg, String en, String? f, double v, String u) => say(bg, en, f, v.isFinite ? fq(v, u, 3) : '–', v.isFinite ? fq(v, u, 3) : '–');

/// PhysiLab 3.1 · предложения 164–192: захранвания, таймери, радио, измерване.
final v31Circuits2 = <Entry>[
  en(
    'pw.load',
    Cat.power,
    Level.university,
    'Консуматор на постоянен ток|Constant-current load',
    'Операционният усилвател държи напрежението върху малък резистор равно на опорното. Така токът е постоянен, а мощността се отделя в транзистора.|The op-amp keeps the voltage across a small resistor equal to the reference. The current is constant and the transistor dissipates the power.',
    'Работи, докато транзисторът не е напълно отпушен.|Works until the transistor is fully on.',
    limits: 'Нагряването и областта на безопасна работа на транзистора не ограничават модела; в реална схема са решаващи.|Heating and the safe operating area do not limit the model; in a real circuit they are decisive.',
    src: 'aoe:9 sedra',
    formula: r'I = \frac{U_{ref}}{R_S}',
    tags: 'електронен товар тест на батерия DC load',
    demos: [
      dc(
        'Електронен товар',
        'Electronic load',
        () => net(
          '''
          U battery 24,8,1 v 0 ; U=12 r=0.1
          DA1 opamp 9,9 r s g
          VT1 nmos 16,9 v g s ; K=4
          RS resistor 17,14,1 s 0 ; R=0.5
          U2 vdc 3,13,1 r 0 ; U=0.5''',
          rails: const {'0': 18},
        ),
        knobs: const ['U2.U', 'U.U', 'RS.R'],
        steps: (c) {
          final i = c.dcAt('RS').cur,
              th = c.p('U2', 'U') / c.p('RS', 'R'),
              ds = c.dcAt('VT1').v[0] - c.dcAt('VT1').v[2],
              ok = (i / th - 1).abs() < .01;
          return [
            if (ok)
              cmp('Ток', 'Current', r'I = \frac{U_2}{R_S}', 'A', th, i, tol: .001)
            else
              say(
                'Извън работния обхват',
                'Out of range',
                null,
                'Източникът не може да даде ${fq(th, 'A', 3)}; токът е ${fq(i, 'A', 3)}.',
                'The source cannot supply ${fq(th, 'A', 3)}; the current is ${fq(i, 'A', 3)}.',
              ),
            _q('Напрежение върху транзистора', 'Transistor voltage', r'U_{DS}', ds, 'V'),
            _q('Мощност в транзистора', 'Transistor power', r'P = U_{DS} I', ds * i, 'W'),
          ];
        },
      ),
    ],
  ),
  en(
    'pw.batterylevel',
    Cat.power,
    Level.school,
    'Индикатор за заряд на батерия|Battery level indicator',
    'Няколко компаратора сравняват напрежението с различни прагове. Всеки светодиод показва едно ниво.|Several comparators check the voltage against different thresholds. Each LED shows one level.',
    'Показва напрежение, а не заряд.|It shows voltage, not charge.',
    limits: 'Напрежението зависи от товара, температурата и химията, затова прагът не е точна оценка на заряда.|Voltage depends on load, temperature and chemistry, so a threshold is not an accurate state-of-charge estimate.',
    src: 'aoe:4',
    formula: r'U_{bat} > U_t \frac{R_1 + R_2}{R_2}',
    tags: 'стълбица компаратори LED индикатор акумулатор 12 V',
    demos: [
      dc(
        'Три нива за 12 V батерия',
        'Three levels for a 12 V battery',
        () => net(
          '''
          U vdc 2,14,1 v 0 ; U=12
          R1 resistor 7,8,1 v x ; R=10000
          R2 resistor 7,20,1 x 0 ; R=10000
          U2 vdc 12,20,1 rf 0 ; U=6.5
          R3 resistor 17,5,1 rf a ; R=250
          R4 resistor 17,11,1 a b ; R=350
          R5 resistor 17,17,1 b c ; R=400
          R6 resistor 17,23,1 c 0 ; R=5500
          DA1 comparator 25,6 x a p ; Uoh=5
          DA2 comparator 25,13 x b q ; Uoh=5
          DA3 comparator 25,20 x c r ; Uoh=5
          R7 resistor 31,6 p k ; R=330
          R8 resistor 31,13 q l ; R=330
          R9 resistor 31,20 r m ; R=330
          LED1 led 36,9,1 k 0 ; λ=520
          LED2 led 36,16,1 l 0 ; λ=590
          LED3 led 36,23,1 m 0 ; λ=630''',
          rails: const {'0': 27},
        ),
        knobs: const ['U.U'],
        steps: (c) {
          final u = c.p('U', 'U'), k = (c.p('R1', 'R') + c.p('R2', 'R')) / c.p('R2', 'R');
          var n = 0;
          for (final l in ['LED1', 'LED2', 'LED3']) {
            if (c.dcAt(l).cur > 1e-3) n++;
          }
          final t = [6.25, 5.9, 5.5].map((v) => v * k).toList();
          return [
            cmp('Напрежение след делителя', 'Voltage after the divider', r'U_x = U \frac{R_2}{R_1 + R_2}', 'V', u / k, c.dcAt('R2').u, tol: .001),
            say('Прагове за батерията', 'Battery thresholds', null, t.map((v) => fq(v, 'V', 3)).join('; '), t.map((v) => fq(v, 'V', 3)).join('; ')),
            say('Светещи диоди', 'LEDs lit', null, '$n от 3', '$n of 3'),
          ];
        },
      ),
    ],
  ),
  en(
    'an.triangle',
    Cat.analog,
    Level.university,
    'Генератор на триъгълно напрежение|Triangle wave generator',
    'Интеграторът прави права линия, а тригерът на Шмит обръща посоката ѝ при достигане на праг.|The integrator draws a straight line and the Schmitt trigger reverses it at each threshold.',
    'ОУ не достигат насищане в интегратора; праговете са ±U_s R1/R2.|The integrator op-amp stays out of saturation; thresholds are ±U_s R1/R2.',
    limits: _nogbw,
    src: 'sedra aoe:7',
    formula: r'f = \frac{R_2}{4 R_1 R_3 C_1}',
    tags: 'интегратор Шмит функционален генератор триъгълен правоъгълен',
    demos: [
      tran(
        'Интегратор и тригер на Шмит',
        'Integrator and Schmitt trigger',
        () => net('''
          DA1 comparator 10,8 p 0 q ; Uoh=12 Uol=-12
          R2 resistor 10,3 p q ; R=20000
          R3 resistor 17,8 q m ; R=10000
          C1 capacitor 24,3 m o ; C=1e-7
          DA2 opamp 24,9 0 m o
          R1 resistor 14,15,2 o p ; R=10000
          RL resistor 30,13,1 o 0 ; R=10000'''),
        (p) => 14 * p('R1', 'R') * p('R3', 'R') * p('C1', 'C') / p('R2', 'R'),
        (c) {
          double f(double t) => c.at('RL', t).u;
          final e = c.end;
          final (lo, hi) = c.range(f, e * .3, e, 3000);
          return [
            cmp('Амплитуда', 'Amplitude', r'U_m = U_s \frac{R_1}{R_2}', 'V', 12 * c.p('R1', 'R') / c.p('R2', 'R'), (hi - lo) / 2, tol: .02),
            cmp(
              'Честота',
              'Frequency',
              r'f = \frac{R_2}{4 R_1 R_3 C_1}',
              'Hz',
              c.p('R2', 'R') / (4 * c.p('R1', 'R') * c.p('R3', 'R') * c.p('C1', 'C')),
              1 / c.period(f, 0, e * .1, e),
              tol: .02,
            ),
          ];
        },
        n: 4000,
        knobs: const ['R3.R', 'C1.C'],
        probes: const [
          Probe.u('RL'),
          Probe.u('R3', pins: (0, -1), label: 'u(DA1)'),
        ],
      ),
    ],
  ),
  en(
    'pw.sepic',
    Cat.power,
    Level.advanced,
    'SEPIC преобразувател|SEPIC converter',
    'Изходът може да е над или под входа, без да се обръща знакът. Кондензаторът по средата прехвърля енергията.|The output can be above or below the input without inverting. The middle capacitor transfers the energy.',
    'Непрекъснат ток през бобините, установен режим; падът върху диода е отчетен.|Continuous inductor current, steady state; the diode drop is included.',
    limits: 'Пусковият процес и загубите в реални елементи ще се различават.|Start-up and losses in real parts will differ.',
    src: 'mohan aoe:9',
    formula: r'\frac{U_o}{U} = \frac{D}{1 - D}',
    tags: 'повишаващ понижаващ DC-DC неинвертиращ',
    demos: [
      tran(
        'SEPIC от 9 V',
        'SEPIC from 9 V',
        () => net(
          '''
          U vdc 2,10,1 v 0 ; U=9
          L1 inductor 6,5 v a ; L=1e-4 r=0.02
          S1 pwm 11,10,1 a 0 ; f=100000 D=0.4
          C1 capacitor 15,5 a b ; C=1e-5
          L2 inductor 19,10,1 b 0 ; L=1e-4 r=0.02
          D1 schottky 23,5 b o
          C2 capacitor 27,10,1 o 0 ; C=2.2e-5
          RL resistor 32,10,1 o 0 ; R=10 Rθ=1''',
          rails: const {'0': 14},
        ),
        (p) => 220 / p('S1', 'f'),
        (c) {
          final d = c.p('S1', 'D'),
              t = 40 / c.p('S1', 'f'),
              uo = c.mean((t) => c.at('RL', t).u, c.end - t, c.end, 2000),
              id = c.mean((t) => c.at('D1', t).cur > .01 ? c.at('D1', t).u : 0, c.end - t, c.end, 4000) / (1 - d);
          return [
            _q('Идеален изход', 'Ideal output', r'U_o = U \frac{D}{1 - D}', c.p('U', 'U') * d / (1 - d), 'V'),
            cmp('С пад върху диода', 'With the diode drop', r'U_o = U \frac{D}{1 - D} - U_D', 'V', c.p('U', 'U') * d / (1 - d) - id, uo, tol: .04),
            _q('Напрежение върху C1', 'Voltage on C1', r'U_{C1} = U', c.mean((t) => c.at('C1', t).u, c.end - t, c.end), 'V'),
          ];
        },
        n: 9000,
        alignKnownEdges: true,
        knobs: const ['S1.D', 'RL.R'],
        probes: const [Probe.u('RL'), Probe.i('L1'), Probe.i('L2')],
      ),
    ],
  ),
  en(
    'pw.chargepump',
    Cat.power,
    Level.university,
    'Зарядна помпа|Charge pump',
    'Кондензатор се зарежда от входа, после се прехвърля към изхода. Така се удвоява или обръща напрежение без бобина.|A capacitor charges from the input and is then moved to the output. This doubles or inverts a voltage without an inductor.',
    'Малък товарен ток; всеки диод отнема своя пад.|Small load current; each diode takes its drop.',
    limits: 'При по-голям товар изходът пада приблизително с I/(f C) и заради съпротивленията.|With a heavier load the output falls by about I/(f C) and because of resistances.',
    src: 'aoe:9',
    formula: r'U_o = 2 (U - U_D) - \frac{I}{f C}',
    tags: 'удвоител инвертор на напрежение ICL7660 flying capacitor',
    demos: [
      for (final inv in [false, true])
        tran(
          inv ? 'Инвертор' : 'Удвоител',
          inv ? 'Inverter' : 'Doubler',
          () => net(
            '''
            U1 pulse 2,8,1 g 0 ; U=5 f=10000 D=0.5
            C1 capacitor 7,5 g x ; C=1e-6
            ${inv ? 'D1 schottky 12,9,1 x 0\nD2 schottky 17,5,2 o x' : 'U2 vdc 11,17,1 v 0 ; U=5\nD1 schottky 11,9,3 v x\nD2 schottky 17,5 x o'}
            C2 capacitor 22,9,1 o 0 ; C=1e-5
            RL resistor 27,9,1 o 0 ; R=5000''',
            rails: {'0': inv ? 13 : 21},
          ),
          (p) => 80 / p('U1', 'f'),
          (c) {
            final t = 10 / c.p('U1', 'f'),
                uo = c.mean((t) => c.at('RL', t).u, c.end - t, c.end, 2000),
                i = uo.abs() / c.p('RL', 'R'),
                drop = i / c.p('U1', 'f') / c.p('C1', 'C');
            // Пад върху диода при върховия ток, оценен от средния.
            double vd(double i) => 1.05 * thermalVoltage * log(i / 1e-6 + 1);
            final u = c.p('U1', 'U'), th = inv ? -(u - 2 * vd(4 * i) - drop) : u + c.p('U2', 'U') - 2 * vd(4 * i) - drop;
            return [
              cmp(
                'Изходно напрежение',
                'Output voltage',
                inv ? r'U_o = -(U - 2 U_D - \frac{I}{f C_1})' : r'U_o = U_1 + U_2 - 2 U_D - \frac{I}{f C_1}',
                'V',
                th,
                uo,
                tol: .05,
              ),
              _q('Ток на товара', 'Load current', r'I = \frac{U_o}{R_L}', uo / c.p('RL', 'R'), 'A'),
              _q('Загуба от прехвърлянето на заряд', 'Loss from charge transfer', r'\frac{I}{f C_1}', drop, 'V'),
            ];
          },
          n: 6000,
          alignKnownEdges: true,
          knobs: const ['RL.R', 'C1.C'],
          probes: const [Probe.u('RL'), Probe.u('U1')],
        ),
    ],
  ),
  en(
    'pw.reverse',
    Cat.power,
    Level.university,
    'Защита от обратна полярност|Reverse-polarity protection',
    'P-MOSFET в плюсовия проводник пропуска тока почти без загуба, но се запушва, ако батерията е обърната.|A P-MOSFET in the positive lead passes current almost without loss but blocks if the battery is reversed.',
    'U_GS трябва да остане под допустимата стойност; вграденият диод е показан отделно като D1.|U_GS must stay below its rating; the body diode is drawn separately as D1.',
    limits: 'Не спира обратен ток от товара към батерията, докато транзисторът е отпушен.|It does not stop reverse current from the load to the battery while the transistor is on.',
    src: 'aoe:9',
    formula: r'ΔU = I R_{on}',
    tags: 'PMOS идеален диод обърната батерия reverse battery',
    demos: [
      for (final rev in [false, true])
        dc(
          rev ? 'Обърната батерия' : 'Правилно свързана батерия',
          rev ? 'Reversed battery' : 'Correct battery polarity',
          () => net(
            '''
            U vdc 2,12,${rev ? 3 : 1} ${rev ? '0 a' : 'a 0'} ; U=12
            VT1 pmos 9,8,3 a g b ; K=5
            D1 diode 9,3 a b
            R1 resistor 9,14,1 g 0 ; R=10000
            RL resistor 16,12,1 b 0 ; R=12 Rθ=1''',
            rails: const {'0': 18},
          ),
          knobs: const ['U.U', 'RL.R', 'VT1.K'],
          steps: (c) {
            final i = c.dcAt('RL').cur, u = c.p('U', 'U'), on = 1 / (c.p('VT1', 'K') * max(1e-9, u - c.p('VT1', 'Ut'))), d = c.dcAt('D1').u;
            return [
              if (rev)
                say(
                  'Товарът е защитен',
                  'The load is protected',
                  null,
                  'Ток през товара: ${fq(i.abs() < 1e-6 ? 0 : i, 'A', 3)}; напрежение върху транзистора ${fq(d, 'V', 3)}.',
                  'Load current: ${fq(i.abs() < 1e-6 ? 0 : i, 'A', 3)}; transistor voltage ${fq(d, 'V', 3)}.',
                )
              else if (u > c.p('VT1', 'Ut') + 1.5) ...[
                _q('Съпротивление на канала', 'Channel resistance', r'R_{on} = \frac{1}{K (U - U_t)}', on, 'Ω'),
                cmp('Пад върху транзистора', 'Transistor drop', r'ΔU = I R_{on}', 'V', i * on, d, tol: .05),
                _q('С обикновен диод падът би бил', 'An ordinary diode would drop', r'U_D', .8, 'V'),
              ] else
                say(
                  'Напрежението е малко',
                  'The voltage is low',
                  null,
                  'Каналът не се отпушва напълно и токът минава през вградения диод: пад ${fq(d, 'V', 3)}.',
                  'The channel is not fully on and current uses the body diode: drop ${fq(d, 'V', 3)}.',
                ),
            ];
          },
        ),
    ],
  ),
  en(
    'pw.joulethief',
    Cat.power,
    Level.university,
    'Joule Thief|Joule Thief',
    'Транзистор и две свързани намотки се самовъзбуждат и повишават напрежението на изтощена батерия, за да светне светодиод.|A transistor and two coupled windings self-oscillate and boost a weak battery enough to light an LED.',
    'Линейна сърцевина със силна връзка; C1 и C2 са паразитните капацитети; честотата зависи от β, R1 и индуктивността.|Linear core with strong coupling; C1 and C2 are the parasitic capacitances; frequency depends on β, R1 and the inductance.',
    limits: 'Насищането на сърцевината не се моделира, а в реална схема често определя честотата. Има минимално входно напрежение.|Core saturation is not modelled, yet it often sets the frequency in practice. There is a minimum input voltage.',
    src: 'aoe:9 mohan',
    formula: r'I_p ≈ β \frac{2 U - U_{BE}}{R_1}',
    tags: 'самовъзбуждащ се повишаващ изтощена батерия бифилярна намотка',
    demos: [
      tran(
        'Светодиод от 1,2 V',
        'LED from 1.2 V',
        () => net(
          '''
          U battery 2,11,1 v 0 ; U=1.2 r=0.1
          TR1 transformer 10,7 v b1 k v ; N1=20 N2=20 L1=1e-4 k=0.98 r1=0.05 r2=0.05
          R1 resistor 10,13 b1 b ; R=1000
          VT1 npn 16,13 k b 0 ; β=150
          LED1 led 22,13,1 k 0
          C1 capacitor 27,13,1 k 0 ; C=1e-9
          C2 capacitor 11,18,1 b 0 ; C=1e-9''',
          rails: const {'0': 21},
        ),
        (p) => 1e-4,
        (c) {
          double u(double t) => c.at('LED1', t).u;
          final e = c.end;
          final (lo, hi) = c.range(u, e * .5, e, 3000);
          final T = c.period(u, 1, e * .3, e), i = c.mean((t) => c.at('LED1', t).cur, e * .4, e, 3000);
          final (_, ip) = c.range((t) => c.at('VT1', t).i[0], e * .4, e, 3000);
          return [
            _q('Напрежение на батерията', 'Battery voltage', null, c.p('U', 'U'), 'V'),
            _q('Най-високо напрежение върху диода', 'Peak voltage at the LED', null, hi, 'V'),
            _q('Честота на самовъзбуждане', 'Self-oscillation frequency', null, 1 / T, 'Hz'),
            _q('Върхов ток на колектора', 'Peak collector current', r'I_p ≈ β I_B', ip, 'A'),
            _q('Среден ток през светодиода', 'Mean LED current', null, i, 'A'),
            if (hi - lo < .3) say('Няма генерация', 'No oscillation', null, 'Напрежението е твърде малко.', 'The voltage is too low.'),
          ];
        },
        n: 6000,
        knobs: const ['U.U', 'R1.R'],
        probes: const [Probe.u('LED1'), Probe.i('VT1', scale: 10), Probe.i('LED1', scale: 10)],
      ),
    ],
  ),
  en(
    'pw.overvoltage',
    Cat.power,
    Level.university,
    'Защита от пренапрежение|Overvoltage protection',
    'Компаратор следи напрежението. Над зададен праг транзисторът изключва товара и го връща, когато напрежението спадне.|A comparator watches the voltage. Above a set threshold a transistor disconnects the load and restores it when the voltage falls.',
    'Виртуален модел при 24 V с праг и хистерезис.|Virtual 24 V model with threshold and hysteresis.',
    limits: 'Не е устройство за мрежа 230 V. Реалната защита изисква сертифициран проект, изолация и елементи за импулси.|Not a 230 V mains device. Real protection needs a certified design, isolation and surge-rated parts.',
    src: 'aoe:9',
    formula: r'U_{max} = U_{ref} \frac{R_1 + R_2}{R_2}',
    tags: 'реле за напрежение праг изключване surge OVP',
    demos: [
      tran(
        'Кратко повишение на напрежението',
        'A brief voltage rise',
        () => net(
          '''
          U vdc 2,16,1 m 0 ; U=24
          U1 pulse 2,8,1 v m ; U=12 f=20 D=0.3 td=0.01
          R1 resistor 8,8,1 v x ; R=50000
          R2 resistor 8,16,1 x 0 ; R=10000
          U2 vdc 13,18,1 r 0 ; U=5
          DA1 comparator 18,12 r x g ; Uoh=10 Uol=0 Uh=0.2
          VT1 nmos 25,12 d g 0 ; K=2
          RL resistor 26,6,1 v d ; R=24 Rθ=1''',
          rails: const {'0': 22, 'v': 2},
        ),
        (p) => .05,
        (c) {
          final lim = c.p('U2', 'U') * (c.p('R1', 'R') + c.p('R2', 'R')) / c.p('R2', 'R'),
              a = c.at('RL', .005).u,
              b = c.at('RL', .018).u,
              e = c.at('RL', .04).u;
          return [
            _q('Праг', 'Threshold', r'U_{max} = U_2 \frac{R_1 + R_2}{R_2}', lim, 'V'),
            _q('Товар при нормално напрежение (5 ms)', 'Load at normal voltage (5 ms)', null, a, 'V'),
            _q('Товар по време на повишението (18 ms)', 'Load during the rise (18 ms)', null, b.abs() < 1e-3 ? 0 : b, 'V'),
            _q('Товар след него (40 ms)', 'Load afterwards (40 ms)', null, e, 'V'),
          ];
        },
        n: 4000,
        knobs: const ['U1.U', 'U2.U', 'R1.R'],
        probes: const [
          Probe.u('R1', pins: (0, -1), label: 'u(IN)'),
          Probe.u('RL'),
        ],
      ),
    ],
  ),
  en(
    'pw.dual',
    Cat.power,
    Level.university,
    'Двуполярно регулируемо захранване|Dual adjustable power supply',
    'Две отделни шини, +U и −U, спрямо обща точка. Това е различно от един източник, който се върти от −14 до +14 V.|Two separate rails, +U and −U, relative to a common point. This differs from one source sweeping from −14 to +14 V.',
    'Две галванично отделни намотки; всеки стабилизатор се нуждае от поне около 2,5 V запас и минимален ток.|Two isolated windings; each regulator needs about 2.5 V headroom and a minimum current.',
    src: 'lm317 aoe:9',
    formula: r'U_o = U_r (1 + \frac{R_2}{R_1}) + I_A R_2',
    tags: 'симетрично захранване LM317 плаващо обща маса ±15 V',
    uses: 'Захранване на операционни усилватели.|Supplying op-amps.',
    demos: [
      dc(
        'Два LM317 с плаващи входове',
        'Two LM317 with floating inputs',
        () => net(
          '''
          U1 vdc 2,10,1 a 0 ; U=20
          DA1 lm317 9,5 a p x
          R1 resistor 15,8,1 p x ; R=240
          R2 resistor 9,12,1 x 0 ; R=2200
          RL1 resistor 21,10,1 p 0 ; R=500
          U2 vdc 2,25,1 b n ; U=20
          DA2 lm317 9,20 b 0 y
          R3 resistor 15,23,1 0 y ; R=240
          R4 resistor 9,27,1 y n ; R=2200
          RL2 resistor 21,25,1 0 n ; R=500''',
          rails: const {'0': 16, 'n': 31},
        ),
        knobs: const ['R2.R', 'R4.R', 'RL1.R'],
        steps: (c) {
          double th(String a, String b) => 1.25 * (1 + c.p(b, 'R') / c.p(a, 'R')) + c.p('DA1', 'Iadj') * c.p(b, 'R');
          final p = c.dcAt('RL1').u, n = -c.dcAt('RL2').u, lim = c.p('U1', 'U') - 2.5;
          return [
            if (th('R1', 'R2') < lim)
              cmp('Положителна шина', 'Positive rail', r'U_+ = 1.25 (1 + \frac{R_2}{R_1}) + I_A R_2', 'V', th('R1', 'R2'), p, tol: .01)
            else
              _q('Положителна шина: няма запас', 'Positive rail: no headroom', null, p, 'V'),
            if (th('R3', 'R4') < lim)
              cmp('Отрицателна шина', 'Negative rail', r'U_- = -(1.25 (1 + \frac{R_4}{R_3}) + I_A R_4)', 'V', -th('R3', 'R4'), n, tol: .01)
            else
              _q('Отрицателна шина: няма запас', 'Negative rail: no headroom', null, n, 'V'),
            _q('Между двете шини', 'Between the rails', r'U_+ - U_-', p - n, 'V'),
          ];
        },
      ),
    ],
  ),
  en(
    'pw.ups',
    Cat.power,
    Level.university,
    'Непрекъсваемо захранване (UPS)|Uninterruptible power supply (UPS)',
    'Когато мрежата изчезне, батерията поема товара. Диодите избират по-високото напрежение без прекъсване.|When the mains fails the battery takes over. Diodes select the higher voltage without a gap.',
    'Модел на постояннотоковата част с диодно превключване.|Model of the DC side with diode changeover.',
    limits: 'Времето за работа следва от енергийния баланс; типовете „офлайн“ и „двойно преобразуване“ се различават по превключването.|Run time follows from the energy balance; offline and double-conversion types differ in how they switch.',
    src: 'mohan aoe:9',
    formula: r't = \frac{η E}{P}',
    tags: 'резервно захранване прекъсване на тока батерия инвертор',
    demos: [
      tran(
        'Прекъсване на мрежата при 30 ms',
        'Mains failure at 30 ms',
        () => net(
          '''
          U1 vdc 2,8,1 a 0 ; U=14
          S1 tswitch 6,4 a b ; t0=0.03 on=1
          D1 schottky 12,4 b o
          U2 battery 8,14,1 c 0 ; U=12 r=0.05
          D2 schottky 12,9 c o
          C1 elcap 17,12,1 o 0 ; C=0.001 U0=13
          RL resistor 22,12,1 o 0 ; R=12 Rθ=1''',
          rails: const {'0': 18},
        ),
        (p) => .08,
        (c) {
          final a = c.at('RL', .025).u, b = c.at('RL', c.end).u;
          final (lo, _) = c.range((t) => c.at('RL', t).u, .03, c.end, 2000);
          return [
            _q('Изход от мрежата', 'Output from mains', null, a, 'V'),
            _q('Изход от батерията', 'Output from battery', null, b, 'V'),
            cmp(
              'Напрежение на батерия',
              'On battery',
              r'U_o = U_2 - I r - U_D',
              'V',
              c.p('U2', 'U') - b / c.p('RL', 'R') * c.p('U2', 'r') - c.at('D2', c.end).u,
              b,
              tol: .01,
            ),
            _q('Най-ниско напрежение при превключването', 'Lowest voltage during changeover', null, lo, 'V'),
          ];
        },
        n: 4000,
        knobs: const ['RL.R', 'C1.C', 'U2.U'],
        probes: const [Probe.u('RL'), Probe.i('D1'), Probe.i('D2')],
      ),
      sc(
        r'''
        U|напрежение на батерията|battery voltage|V|12|6|400
        Q|капацитет|capacity|A·h|7|1|200|log
        k|използваема част|usable fraction||0.7|0.2|1
        η|КПД на инвертора|inverter efficiency||0.85|0.5|0.98
        P|мощност на товара|load power|W|150|5|3000|log''',
        r'''
        E|енергия в батерията|battery energy|J|U Q k
        t|време за работа|run time|s|\frac{η E}{P}|При голям ток реалният капацитет е по-малък (Пойкерт).|At high current the real capacity is lower (Peukert).''',
        title: 'Време за работа|Run time',
        x: 'P',
        y: 't',
      ),
    ],
  ),
  en(
    'pw.charger',
    Cat.power,
    Level.university,
    'Зарядно устройство за батерии|Battery charger',
    'Първо се подава постоянен ток, после напрежението се държи постоянно и токът сам намалява.|First a constant current is applied, then the voltage is held constant and the current tapers off.',
    'Режим CC/CV за опростена литиево-йонна клетка: линейна E(z) и постоянно вътрешно съпротивление.|CC/CV mode for a simplified lithium-ion cell: linear E(z) and constant internal resistance.',
    limits: 'Учебният модел е само за 0 ≤ z ≤ 1 и зададено крайно напрежение до 4,2 V. Не е универсален алгоритъм: другите химии се зареждат различно; реалното зарядно следи температура и време.|The teaching model is limited to 0 ≤ z ≤ 1 and a set voltage up to 4.2 V. Not a universal algorithm: other chemistries charge differently; a real charger monitors temperature and time.',
    src: 'aoe:9',
    formula: r'U = E(z) + I R',
    tags: 'CC CV литиево-йонна TP4056 заряд',
    demos: [
      sc(
        r'''
        Q|капацитет|capacity|A·h|2|0.5|10
        I_0|ток на заряд|charge current|A|1|0.1|5
        R|вътрешно съпротивление|internal resistance|Ω|0.1|0.02|0.4
        U_m|крайно напрежение|end voltage|V|4.2|4|4.2
        τ|изминало време|elapsed time|h|1.5|0|8''',
        r'''
        #ЕДН на клетката при заряд z (от 0 до 1)|Cell EMF at charge z (0 to 1)|E = 3 + 1.2 z
        z_1|заряд в края на етап CC|charge at the end of CC||\frac{U_m - I_0 R - 3 + ¦U_m - I_0 R - 3¦}{2.4}|При отрицателен числител зарядното започва направо в CV.|When the unclamped numerator is negative, charging begins directly in CV.
        t_1|продължителност на етап CC|CC stage duration|s|\frac{Q z_1}{I_0}
        θ|времеконстанта на етап CV|CV stage time constant|s|\frac{Q R}{1.2}
        z|заряд|state of charge||=
        i|ток|current|A|=
        u|напрежение на клетката|cell voltage|V|=''',
        fn: {'z': (v) => _cccv(v, v['τ'] * 1.0).$1, 'i': (v) => _cccv(v, v['τ'] * 1.0).$2, 'u': (v) => _cccv(v, v['τ'] * 1.0).$3},
        draw: (s) {
          final end = max(s['t_1'] + 6 * s['θ'], s['τ']) * 1.05;
          final a = s.plot(const Rect.fromLTWH(56, 60, 300, 90), 0, end / 3600, 2.8, 4.3, x: 'h', y: 'U, V');
          a.fn((t) => _cccv(s.v, t * 3600).$3, C.orange);
          a.dot(s['τ'] / 3600, s['u'], C.yellow, guides: true);
          final b = s.plot(const Rect.fromLTWH(56, 176, 300, 86), 0, end / 3600, 0, s['I_0'] * 1.15, x: 'h', y: 'I, A');
          b.fn((t) => _cccv(s.v, t * 3600).$2, C.teal);
          b.dot(s['τ'] / 3600, s['i'], C.yellow, guides: true);
          vals(s, ['z', 'i', 'u']);
          s.rect(const Rect.fromLTRB(330, 16, 380, 40), C.steel, w: 2);
          s.rect(const Rect.fromLTRB(380, 23, 385, 33), C.steel, fill: true);
          s.rect(Rect.fromLTRB(332, 18, 332 + 46 * clamp01(s['z']), 38), C.green, fill: true);
          s.text(s['τ'] < s['t_1'] ? 'CC' : 'CV', const Offset(310, 20), c: C.yellow, bold: true, size: 13);
        },
      ),
    ],
  ),
  en(
    'pw.leddriver',
    Cat.power,
    Level.university,
    'Драйвер за светодиоди|LED driver',
    'Светодиодите се управляват с ток, а не с напрежение. Обратната връзка поддържа тока, дори когато захранването се мени.|LEDs are driven by current, not voltage. Feedback holds the current even when the supply changes.',
    'Захранването трябва да надвишава сбора от праговите напрежения с няколко десети от волта.|The supply must exceed the sum of forward voltages by a few tenths of a volt.',
    limits: 'Яркостта не е точно пропорционална на тока: при нагряване и голям ток КПД пада.|Brightness is not exactly proportional to current: efficiency drops with heat and high current.',
    src: 'aoe:9',
    formula: r'I = \frac{U_{ref}}{R_S}',
    tags: 'верига LED стабилизиран ток осветление',
    demos: [
      dc(
        'Три светодиода последователно',
        'Three LEDs in series',
        () => net(
          '''
          U vdc 25,12,1 v 0 ; U=9
          LED1 led 17,4,1 v a ; λ=590
          LED2 led 17,9,1 a b ; λ=590
          LED3 led 17,14,1 b d ; λ=590
          VT1 nmos 16,19 d g s ; K=0.2
          DA1 opamp 9,19 r s g
          RS resistor 17,24,1 s 0 ; R=10
          U2 vdc 3,23,1 r 0 ; U=0.2''',
          rails: const {'v': 1, '0': 28},
        ),
        knobs: const ['U.U', 'U2.U', 'RS.R'],
        steps: (c) {
          final i = c.dcAt('RS').cur, th = c.p('U2', 'U') / c.p('RS', 'R'), ul = c.dcAt('LED1').u + c.dcAt('LED2').u + c.dcAt('LED3').u;
          return [
            if ((i / th - 1).abs() < .01)
              cmp('Ток през светодиодите', 'LED current', r'I = \frac{U_2}{R_S}', 'A', th, i, tol: .001)
            else
              say('Захранването не стига', 'The supply is too low', null, 'Токът е само ${fq(i, 'A', 3)}.', 'The current is only ${fq(i, 'A', 3)}.'),
            _q('Напрежение върху трите диода', 'Voltage across the LEDs', null, ul, 'V'),
            say(
              'Дял на полезната мощност',
              'Useful power share',
              r'η = \frac{U_{LED}}{U}',
              '${fmt(100 * ul / c.p('U', 'U'), 3)} %',
              '${fmt(100 * ul / c.p('U', 'U'), 3)} %',
            ),
          ];
        },
      ),
    ],
  ),
  en(
    'an.pll',
    Cat.analog,
    Level.advanced,
    'Фазова автоматична донастройка (PLL)|Phase-locked loop (PLL)',
    'Веригата сравнява фазата на входа с тази на собствен генератор и го донастройва, докато двете съвпаднат.|The loop compares the input phase with its own oscillator and tunes it until they match.',
    'Синусов фазов детектор, ПИ филтър (втори ред, тип 2).|Sine phase detector, PI filter (second order, type 2).',
    limits: 'Обхватът на прихващане и на задържане са различни; тук хващането без изпускане е приблизително 2ζω_n.|Capture and hold ranges differ; here lock without slipping is about 2ζω_n.',
    src: 'haykin proakis',
    formula: r'ω_n^2 = K K_i,  ζ = \frac{K_p}{2} \sqrt{\frac{K}{K_i}}',
    tags: 'синхронизация синтезатор на честота фазов детектор VCO loop filter',
    demos: [
      sc(
        r'''
        f_n|собствена честота на веригата|loop natural frequency|Hz|10|1|100|log
        ζ|степен на затихване|damping ratio||0.7|0.1|2
        Δf|начална разлика в честотите|initial frequency offset|Hz|12|0|150''',
        r'''
        ω_n|собствена кръгова честота|natural angular frequency|rad/s|2 π f_n
        B_n|шумова лента|noise bandwidth|Hz|\frac{ω_n}{2} (ζ + \frac{1}{4 ζ})
        f_L|хващане без изпускане|lock without slipping|Hz|2 ζ f_n
        T|приблизително време за установяване|approximate settling time|s|\frac{4}{ζ ω_n}''',
        draw: (s) {
          final w = s['ω_n'], z = s['ζ'], d = 2 * pi * s['Δf'], end = 40 / w;
          final pts = memo('pll', [w, z, d], () {
            var y = [0.0, 0.0], t = 0.0;
            final o = <(double, double, double)>[(0, 0, d / 2 / pi)];
            List<double> f(double t, List<double> y) => [d - 2 * z * w * sin(y[0]) - y[1], w * w * sin(y[0])];
            const n = 1600;
            for (var i = 0; i < n; i++) {
              y = rk4(f, t, y, end / n);
              t += end / n;
              if (i % 4 == 3) o.add((t, y[0], f(t, y)[0] / 2 / pi));
            }
            return o;
          });
          final m = pts.map((e) => e.$2.abs()).reduce(max) * 57.3, fm = pts.map((e) => e.$3.abs()).reduce(max);
          final lo = pts.map((e) => e.$2).reduce(min) * 57.3;
          final a = s.plot(
            const Rect.fromLTWH(60, 72, 320, 82),
            0,
            end,
            min(-1, lo * 1.1),
            max(1.0, m * 1.1),
            x: 't, s',
            y: tr('фазова грешка, °', 'phase error, °'),
          );
          a.pts([for (final e in pts) (e.$1, e.$2 * 57.3)], C.orange);
          final b = s.plot(const Rect.fromLTWH(60, 184, 320, 82), 0, end, -max(1, fm) * 1.1, max(1, fm) * 1.1, x: 't, s', y: 'Δf, Hz');
          b.pts([for (final e in pts) (e.$1, e.$3)], C.teal);
          final k = ((s.t * .15) % 1 * (pts.length - 1)).floor();
          a.dot(pts[k].$1, pts[k].$2 * 57.3, C.yellow);
          b.dot(pts[k].$1, pts[k].$3, C.yellow);
          final slips = (pts.last.$2 / (2 * pi)).round();
          vals(s, ['B_n', 'f_L', 'T']);
          s.text(
            slips == 0 ? tr('хваната без изпускане', 'locked without slipping') : tr('изпуснати цикли: $slips', 'cycles slipped: $slips'),
            const Offset(390, 12),
            align: 1,
            c: slips == 0 ? C.green : C.red,
          );
        },
      ),
    ],
  ),
  en(
    'an.amreceiver',
    Cat.analog,
    Level.university,
    'Радиоприемник за AM|AM radio receiver',
    'Входният кръг избира станцията, диодът взема обвивката, а RC филтърът оставя само звука.|The input circuit selects the station, the diode takes the envelope and an RC filter leaves only the audio.',
    'Детекторът работи при предавана носеща и дълбочина под 100 %.|The detector works with a transmitted carrier and modulation below 100 %.',
    limits: 'Сигнал без носеща (DSB-SC) изисква синхронно детектиране.|A signal without carrier (DSB-SC) needs synchronous detection.',
    src: 'haykin aoe',
    formula: r'f_0 = \frac{1}{2 π \sqrt{L C}}',
    tags: 'детекторен приемник обвивка трептящ кръг настройка crystal radio',
    demos: [
      tran(
        'Настройка и детекция',
        'Tuning and detection',
        () => net(
          '''
          U1 vac 2,18,1 x 0 ; U=2 f=100000
          U2 vac 2,12,1 y x ; U=0.5 f=98000
          U3 vac 2,6,1 a y ; U=0.5 f=102000
          R1 resistor 7,3 a b ; R=1000
          L1 inductor 12,10,1 b 0 ; L=1e-4
          C1 capacitor 17,10,1 b 0 ; C=2.533e-8
          D1 schottky 21,3 b o
          C2 capacitor 25,10,1 o 0 ; C=2.2e-9
          R2 resistor 30,10,1 o 0 ; R=22000''',
          rails: const {'0': 22},
        ),
        (p) => 1.5e-3,
        (c) {
          double f(double t) => c.at('R2', t).u;
          // Средно за един период на носещата – само звукът.
          double a(double t) => c.mean(f, t - 5e-6, t + 5e-6, 12);
          final f0 = 1 / (2 * pi * sqrt(c.p('L1', 'L') * c.p('C1', 'C'))), q = c.p('R1', 'R') * sqrt(c.p('C1', 'C') / c.p('L1', 'L'));
          final (lo, hi) = c.range(a, 5e-4, 1.45e-3, 300);
          return [
            _q('Настройка на входния кръг', 'Input circuit tuning', r'f_0 = \frac{1}{2 π \sqrt{L_1 C_1}}', f0, 'Hz'),
            _q('Лента на кръга', 'Circuit bandwidth', r'B = \frac{f_0}{Q}', f0 / q, 'Hz'),
            say(
              'Дълбочина на модулация на входа',
              'Input modulation depth',
              r'm = \frac{2 U_2}{U_1}',
              fmt(2 * c.p('U2', 'U') / max(1e-9, c.p('U1', 'U')), 3),
              fmt(2 * c.p('U2', 'U') / max(1e-9, c.p('U1', 'U')), 3),
            ),
            _q('Размах на възстановения звук', 'Recovered audio swing', null, hi - lo, 'V'),
            if ((c.p('C1', 'C') / 2.533e-8 - 1).abs() < 1e-3)
              cmp(
                'Честота на звука',
                'Audio frequency',
                r'f_m = f_3 - f_1',
                'Hz',
                2000,
                1 / c.period(a, (hi + lo) / 2, 3e-4, 1.45e-3, 600),
                tol: .05,
              ),
          ];
        },
        n: 9000,
        substeps: 4,
        knobs: const ['C1.C', 'C2.C', 'R1.R'],
        probes: const [Probe.u('C1'), Probe.u('R2')],
      ),
    ],
  ),
  en(
    'an.fmreceiver',
    Cat.analog,
    Level.university,
    'Радиоприемник за FM|FM radio receiver',
    'Звукът е скрит в честотата, а не в амплитудата. Детекторът превръща отклонението на честотата в напрежение.|The audio hides in the frequency, not the amplitude. The detector turns frequency deviation into voltage.',
    'Дискриминаторът е линеен в обхвата на отклонението; амплитудният детектор сам не е достатъчен.|The discriminator is linear over the deviation; an amplitude detector alone is not enough.',
    src: 'haykin',
    formula: r'u = K_d (f - f_0)',
    tags: 'дискриминатор честотна демодулация девиация ограничител',
    demos: [
      sc(
        r'''
        Δf|девиация|deviation|kHz|75|5|150
        f_m|честота на звука|audio frequency|kHz|3|0.3|15|log
        K_d|чувствителност на детектора|detector sensitivity|V/Hz|0.00001|0.000001|0.0001|log
        ε|разстройка|detuning|kHz|0|-100|100''',
        r'''
        β|индекс на модулация|modulation index||\frac{Δf}{f_m}
        B|лента по Карсън|Carson bandwidth|Hz|2 (Δf + f_m)
        U_m|амплитуда на звука|audio amplitude|V|K_d Δf
        U_0|постоянна съставка от разстройка|DC offset from detuning|V|K_d ε|Използва се за автоматична донастройка (AFC).|Used for automatic frequency control (AFC).''',
        draw: (s) {
          final ph = s.t * .5;
          final a = s.plot(const Rect.fromLTWH(50, 70, 330, 54), 0, 1, -1.2, 1.2, y: 'FM');
          a.fn((x) => sin(2 * pi * 14 * x + 5 * sin(2 * pi * (2 * x - ph)) - 2 * pi * 6 * ph), C.blue, n: 500);
          final b = s.plot(const Rect.fromLTWH(50, 142, 330, 48), 0, 1, -260, 260, y: 'f − f₀, kHz');
          b.fn((x) => (s['Δf'] * cos(2 * pi * (2 * x - ph)) + s['ε']) / 1e3, C.violet);
          final m = max(1e-12, (s['U_m'] + s['U_0'].abs()) * 1.15);
          final c = s.plot(const Rect.fromLTWH(50, 210, 330, 56), 0, 1, -m, m, x: 't', y: 'u, V');
          c.fn((x) => s['U_m'] * cos(2 * pi * (2 * x - ph)) + s['U_0'], C.green);
          c.hline(s['U_0'], C.dim);
          vals(s, ['β', 'B', 'U_m']);
        },
      ),
    ],
  ),
  en(
    'an.notch',
    Cat.analog,
    Level.university,
    'Режекторен филтър|Notch filter',
    'Два Т-образни клона дават сигнали с противоположна фаза. При една честота те се унищожават.|Two T branches give signals of opposite phase. At one frequency they cancel.',
    'Балансирани стойности: R, R, R/2 и C, C, 2C; голям товар и малък източник.|Balanced values: R, R, R/2 and C, C, 2C; high load and low source resistance.',
    limits: 'Дълбочината зависи от точността на елементите.|Depth depends on component matching.',
    src: 'sedra aoe:6',
    formula: r'f_0 = \frac{1}{2 π R C}',
    tags: 'twin-T двойно Т 50 Hz брум потискане band-stop',
    uses: 'Премахване на мрежов шум 50 Hz.|Removing 50 Hz mains hum.',
    demos: [
      acs(
        'Двойно Т за 50 Hz',
        '50 Hz twin-T',
        () => net('''
          U vac 2,10,1 a 0 ; U=1 f=50
          R1 resistor 8,3 a x ; R=31830
          R2 resistor 16,3 x o ; R=31830
          C3 capacitor 12,7,1 x 0 ; C=2e-7
          C1 capacitor 8,14 a y ; C=1e-7
          C2 capacitor 16,14 y o ; C=1e-7
          R3 resistor 12,18,1 y 0 ; R=15915
          RL resistor 22,10,1 o 0 ; R=10000000'''),
        (c) {
          final f0 = 1 / (2 * pi * c.p('R1', 'R') * c.p('C1', 'C'));
          double g(double f) => 20 * log(max(1e-9, c.uAt('RL', f).abs / max(1e-12, c.uAt('U', f).abs))) / ln10;
          String q(double f) => '${fmt(g(f), 3)} dB';
          // Честотата с най-дълбок минимум, намерена по схемата.
          var best = f0;
          for (var i = -300; i <= 300; i++) {
            final f = f0 * exp(i / 600);
            if (g(f) < g(best)) best = f;
          }
          return [
            cmp('Честота на потискане', 'Notch frequency', r'f_0 = \frac{1}{2 π R_1 C_1}', 'Hz', f0, best, tol: .02),
            say('Предаване при f₀', 'Response at f₀', null, q(f0), q(f0)),
            say('При половин честота', 'At half the frequency', null, q(f0 / 2), q(f0 / 2)),
            say('При двойна честота', 'At double the frequency', null, q(f0 * 2), q(f0 * 2)),
          ];
        },
        knobs: const ['U.f', 'R3.R'],
        probes: const [Probe.u('U'), Probe.u('RL')],
      ),
    ],
  ),
  en(
    'an.crystalosc',
    Cat.analog,
    Level.advanced,
    'Кварцов генератор|Crystal oscillator',
    'Кварцът трепти механично на много точна честота. Усилвателят само компенсира загубите му.|Quartz vibrates mechanically at a very precise frequency. The amplifier only makes up for its losses.',
    'Заместваща схема: последователни L, C, R и паралелен капацитет C₀; товарният капацитет измества честотата.|Equivalent circuit: series L, C, R and a parallel capacitance C₀; the load capacitance shifts the frequency.',
    limits: 'Пускането е показано с линеен модел на обвивката; ограничаването на амплитудата се дължи на усилвателя.|Start-up is shown with a linear envelope model; the amplifier limits the final amplitude.',
    src: 'aoe:7 pozar',
    formula: r'f_L = f_s (1 + \frac{C}{2 (C_0 + C_L)})',
    tags: 'кварц Пиърс стабилна честота резонатор часовник ppm Pierce',
    demos: [
      acs(
        'Кварц с товарен капацитет',
        'Crystal with load capacitance',
        () => loop(
          Ser([
            const El('BQ1', 'quartz', {}),
            const El('C1', 'ceramic', {'C': 18e-12, 'Ls': 1e-10}),
            r('R1', 10),
          ]),
          type: 'vac',
          p: const {'U': .1, 'f': 796154},
        ),
        (c) {
          final l = c.p('BQ1', 'Ls'),
              k = c.p('BQ1', 'C'),
              c0 = c.p('BQ1', 'Cp'),
              cl = c.p('C1', 'C'),
              fs = 1 / (2 * pi * sqrt(l * k)),
              fl = fs * (1 + k / (2 * (c0 + cl)));
          double i(double f) => c.uAt('R1', f).abs;
          var best = fs;
          for (var n = 0; n <= 800; n++) {
            final f = fs * (1 + (n / 800) * k / (c0 + cl));
            if (i(f) > i(best)) best = f;
          }
          return [
            say('Последователен резонанс', 'Series resonance', r'f_s = \frac{1}{2 π \sqrt{L C}}', '${fmt(fs, 7)} Hz', '${fmt(fs, 7)} Hz'),
            say(
              'Качествен фактор',
              'Quality factor',
              r'Q = \frac{2 π f_s L}{R}',
              fmt(2 * pi * fs * l / c.p('BQ1', 'r'), 3),
              fmt(2 * pi * fs * l / c.p('BQ1', 'r'), 3),
            ),
            cmp(
              'Изместване от товара',
              'Shift caused by the load',
              r'Δf = \frac{f_s C}{2 (C_0 + C_L)}',
              'Hz',
              fl - fs,
              best - fs,
              tol: .05,
              nbg: 'Точният резонанс е ${fmt(best, 7)} Hz.',
              nen: 'The exact resonance is ${fmt(best, 7)} Hz.',
            ),
          ];
        },
        knobs: const ['U.f', 'C1.C'],
        probes: const [Probe.u('R1'), Probe.u('C1')],
      ),
      sc(
        r'''
        f|честота|frequency|MHz|8|0.1|40|log
        L|индуктивност на кварца|crystal motional inductance|H|0.02|0.001|10|log
        R|загуби на кварца|crystal losses|Ω|40|5|500|log
        R_n|отрицателно съпротивление на усилвателя|amplifier negative resistance|Ω|200|10|2000|log
        k|отношение на крайната към началната амплитуда|final to initial amplitude ratio||1000000|100|1e9|log''',
        r'''
        τ|времеконстанта на нарастване|growth time constant|s|\frac{2 L}{R_n - R}|Отрицателна: трептенето затихва и генераторът не тръгва.|Negative: the oscillation decays and the oscillator does not start.
        t_s|време за пускане|start-up time|s|τ \ln k
        m|запас|margin||\frac{R_n}{R}|Препоръчва се поне 5.|At least 5 is recommended.''',
        title: 'Пускане на генератора|Oscillator start-up',
        draw: (s) {
          final ok = s['R_n'] > s['R'], pl = s.plot(const Rect.fromLTWH(56, 80, 320, 170), 0, 1.5, -1.2, 1.2, x: 't / tₛ', y: 'u');
          double env(double x) => ok ? min(1, exp((x - 1) * 7)) : exp(-3 * x);
          pl.fn((x) => env(x) * sin(2 * pi * 30 * x), C.blue, n: 700);
          pl.fn(env, C.orange);
          pl.vline((s.t * .2) % 1.5, C.dim);
          s.mid(
            ok ? tr('тръгва', 'starts') : tr('не тръгва', 'does not start'),
            const Offset(330, 24),
            c: ok ? C.green : C.red,
            bold: true,
            size: 14,
          );
          vals(s, ['τ', if (ok) 't_s', 'm']);
        },
      ),
    ],
  ),
  en(
    'an.chaser',
    Cat.analog,
    Level.school,
    'Бягаща светлина с 555 и CD4017|LED chaser with 555 and CD4017',
    'Таймерът 555 дава тактове, а броячът CD4017 включва десет изхода един след друг.|The 555 timer gives clock pulses and the CD4017 counter turns on ten outputs one after another.',
    'Само един изход е активен във всеки момент; резисторът задава тока.|Only one output is active at a time; the resistor sets the current.',
    limits: 'Изходът на CD4017 дава малък ток, особено при 5 V. За ярки диоди се добавя транзистор.|A CD4017 output supplies little current, especially at 5 V. Bright LEDs need a transistor.',
    src: 'ne555 aoe:7',
    formula: r'f = \frac{1.44}{(R_1 + 2 R_2) C}',
    tags: 'десетичен брояч ефект светлини Knight Rider',
    demos: [
      sc(
        r'''
        R_1|резистор R1|resistor R1|kΩ|10|1|100|log
        R_2|резистор R2|resistor R2|kΩ|68|1|1000|log
        C|кондензатор|capacitor|µF|1|0.1|100|log
        U|захранване|supply|V|9|5|15
        U_D|напрежение на светодиода|LED voltage|V|2|1.6|3.3
        R|резистор към светодиода|LED resistor|Ω|680|220|4700|log''',
        r'''
        f|честота на стъпките|step frequency|Hz|\frac{1}{\ln 2 (R_1 + 2 R_2) C}
        T|една обиколка|one full round|s|\frac{10}{f}
        I|най-голям възможен ток през диода|largest possible LED current|A|\frac{U - U_D}{R}|Реалният е по-малък заради изхода на CD4017.|The real value is lower because of the CD4017 output.''',
        draw: (s) {
          const o = Offset(200, 150);
          final k = (s.t * min(s['f'], 8)).floor() % 10;
          for (var i = 0; i < 10; i++) {
            final a = -pi / 2 + i * pi / 5, q = o + Offset(cos(a), sin(a)) * 88;
            if (i == k) s.glow(q, 30, C.red);
            s.circle(q, 11, i == k ? C.red : C.bg2, fill: true);
            s.circle(q, 11, C.red);
            s.mid('$i', q + Offset(cos(a), sin(a)) * 24, size: 11, c: i == k ? C.text : C.dim);
          }
          s.rect(Rect.fromCenter(center: o, width: 84, height: 54), C.steel, w: 2, round: 4);
          s.mid('CD4017', o - const Offset(0, 8), size: 13);
          s.mid('Q$k = 1', o + const Offset(0, 12), size: 12, c: C.yellow);
          vals(s, ['f', 'T', 'I']);
        },
      ),
    ],
  ),
  en(
    'an.siren',
    Cat.analog,
    Level.university,
    'Сирена с 555|555 siren',
    'Бавният таймер променя праговете на бързия. Така тонът се качва и слиза.|The slow timer shifts the thresholds of the fast one. So the tone rises and falls.',
    'NE556 = два таймера 555; модулация през входа за управляващо напрежение.|NE556 = two 555 timers; modulation through the control-voltage input.',
    limits: 'За да се вижда на един екран, бавният таймер е ускорен. Реалната сирена сменя тона 1–3 пъти в секунда.|The slow timer is sped up to fit one screen. A real siren changes tone 1–3 times per second.',
    src: 'ne556 ne555',
    formula: r'f = \frac{1}{\ln 2 (R_1 + 2 R_2) C}',
    tags: 'двутонален звук модулация алармa NE556 управляващо напрежение',
    demos: [
      tran(
        'Два тона',
        'Two tones',
        () => net(
          '''
          U vdc 1,16,1 v 0 ; U=9
          DA1 ne556 20,14 v 0 t1 t1 v - q1 d1 t2 t2 v cv q2 d2
          R1 resistor 7,5,1 v d1 ; R=10000
          R2 resistor 7,11,1 d1 t1 ; R=68000
          C1 capacitor 7,18,1 t1 0 ; C=1e-7
          R3 resistor 12,5,1 v d2 ; R=10000
          R4 resistor 12,18,1 d2 t2 ; R=39000
          C2 capacitor 12,25,1 t2 0 ; C=1e-8
          R5 resistor 30,15,1 q1 cv ; R=10000
          R6 resistor 35,24,1 q2 0 ; R=1000''',
          rails: const {'v': 0, '0': 29},
        ),
        (p) => .03,
        (c) {
          double u(double t) => c.at('R6', t).u;
          double q1(double t) => c.at('R5', t).v[0];
          // Най-дългите участъци с постоянно ниво на Q1.
          (double, double)? span(bool hi) {
            var a = .008;
            (double, double)? best;
            for (var i = 1; i <= 3000; i++) {
              final t = .008 + (c.end - .008) * i / 3000;
              if ((q1(t) > 4.5) != hi) {
                a = t;
              } else if (best == null || t - a > best.$2 - best.$1) {
                best = (a, t);
              }
            }
            return best;
          }

          double f(bool hi) {
            final s = span(hi);
            return s == null ? double.nan : 1 / c.period(u, 4, s.$1, s.$2, 3000);
          }

          return [
            _q(
              'Средна честота на тона по формулата (без модулация)',
              'Tone frequency from the formula (no modulation)',
              r'f = \frac{1}{\ln 2 (R_3 + 2 R_4) C_2}',
              1 / (ln2 * (c.p('R3', 'R') + 2 * c.p('R4', 'R')) * c.p('C2', 'C')),
              'Hz',
            ),
            _q('Тон при високо Q1', 'Tone while Q1 is high', null, f(true), 'Hz'),
            _q('Тон при ниско Q1', 'Tone while Q1 is low', null, f(false), 'Hz'),
            _q(
              'Честота на бавния таймер',
              'Slow timer frequency',
              r'f_1 = \frac{1}{\ln 2 (R_1 + 2 R_2) C_1}',
              1 / (ln2 * (c.p('R1', 'R') + 2 * c.p('R2', 'R')) * c.p('C1', 'C')),
              'Hz',
            ),
          ];
        },
        n: 9000,
        located: true,
        knobs: const ['R4.R', 'R5.R'],
        probes: const [
          Probe.u('R6'),
          Probe.u('R5', pins: (0, -1), label: 'u(Q1)'),
          Probe.u('C2'),
        ],
      ),
    ],
  ),
  en(
    'an.toggle555',
    Cat.analog,
    Level.university,
    'Бутон „включи–изключи“ с 555|Push on – push off with a 555',
    'Кондензаторът помни обратното на текущото състояние. Всяко натискане го подава на входа и изходът се обръща.|A capacitor remembers the opposite of the present state. Each press feeds it to the input and the output flips.',
    _f555,
    limits: 'Бутонът трябва да се отпусне преди кондензаторът да се презареди; времеконстантата R3C1 потиска и трептенето на контакта.|The button must be released before the capacitor recharges; the R3C1 time constant also suppresses contact bounce.',
    src: 'ne555',
    formula: r'\frac{U}{3} < U_b < \frac{2 U}{3}',
    tags: 'тригер един бутон памет latch toggle soft power',
    demos: [
      tran(
        'Две натискания',
        'Two presses',
        () => net(
          '''
          U vdc 1,12,1 v 0 ; U=9
          R1 resistor 7,7,1 v b ; R=100000
          R2 resistor 7,17,1 b 0 ; R=100000
          DA1 ne555 15,12 v 0 b b o -
          R3 resistor 22,8 o x ; R=100000
          C1 capacitor 28,16,1 x 0 ; C=1e-6
          S1 tswitch 14,22 b x ; t0=0.3 tw=0.02
          S2 tswitch 14,26 b x ; t0=0.9 tw=0.02
          R4 resistor 22,16,1 o l ; R=470
          LED1 led 22,21,1 l 0''',
          rails: const {'v': 3, '0': 30},
        ),
        (p) => 1.4,
        (c) {
          String q(double t, bool bg) => c.at('LED1', t).cur > 1e-3 ? (bg ? 'свети' : 'on') : (bg ? 'не свети' : 'off');
          return [
            say('В покой входът е в средата', 'At rest the input sits in the middle', r'U_b = U \frac{R_2}{R_1 + R_2}'),
            say('Преди първото натискане', 'Before the first press', null, q(.28, true), q(.28, false)),
            say('След първото натискане', 'After the first press', null, q(.8, true), q(.8, false)),
            say('След второто натискане', 'After the second press', null, q(1.35, true), q(1.35, false)),
            _q('Нужно време между натисканията', 'Time needed between presses', r't ≈ 3 R_3 C_1', 3 * c.p('R3', 'R') * c.p('C1', 'C'), 's'),
          ];
        },
        n: 5000,
        knobs: const ['S2.t0', 'R3.R'],
        probes: const [
          Probe.u('R4', pins: (0, -1), label: 'u(OUT)'),
          Probe.u('C1'),
        ],
      ),
    ],
  ),
  en(
    'an.dimmer555',
    Cat.analog,
    Level.school,
    'Димер за LED с 555|LED dimmer with a 555',
    'Светодиодът се включва и изключва много бързо. Окото вижда средната яркост, която зависи от запълването.|The LED switches on and off very fast. The eye sees the mean brightness, which depends on the duty cycle.',
    _f555,
    src: 'ne555 aoe:7',
    formula: r'D = \frac{R_1 + R_2}{R_1 + R_2 + R_3}',
    tags: 'ШИМ яркост коефициент на запълване PWM duty',
    demos: [
      tran(
        'ШИМ с два диода',
        'PWM with two diodes',
        () => net(
          '''
          U vdc 1,14,1 v 0 ; U=9
          R1 resistor 7,6,1 v d ; R=1000
          D1 schottky 5,12,1 d p
          R2 resistor 5,18,1 p c ; R=33000
          D2 schottky 11,12,3 q d
          R3 resistor 11,18,1 q c ; R=68000
          C1 capacitor 8,25,1 c 0 ; C=1e-8
          DA1 ne555 20,14 v 0 c c o d
          R4 resistor 27,17,1 o l ; R=330
          LED1 led 27,22,1 l 0''',
          rails: const {'v': 2, '0': 29},
        ),
        (p) => 5 * (p('R1', 'R') + p('R2', 'R') + p('R3', 'R')) * p('C1', 'C'),
        (c) {
          final e = c.end,
              T = c.period((t) => c.at('LED1', t).cur, .005, e * .2, e),
              a = c.p('R1', 'R') + c.p('R2', 'R'),
              // При липса на трептене (късо или прекъснато рамо) се усреднява целият запис.
              n = T.isFinite && T > 0
                  ? (e * .7 / T).floor()
                  : 0,
              i = c.mean((t) => c.at('LED1', t).cur, n > 0 ? e - n * T : e * .3, e, 4000);
          final (_, ip) = c.range((t) => c.at('LED1', t).cur, e * .3, e, 2000);
          if (n == 0) {
            return [
              say(
                'Няма трептене',
                'No oscillation',
                null,
                'Таймерът не се превключва при тези стойности.',
                'The timer does not switch with these values.',
              ),
            ];
          }
          return [
            cmp('Коефициент на запълване', 'Duty cycle', r'D = \frac{R_1 + R_2}{R_1 + R_2 + R_3}', '', a / (a + c.p('R3', 'R')), i / ip, tol: .06),
            _q('Честота', 'Frequency', r'f ≈ \frac{1}{\ln 2 (R_1 + R_2 + R_3) C_1}', 1 / T, 'Hz'),
            _q('Среден ток', 'Mean current', r'I = D I_p', i, 'A'),
          ];
        },
        n: 5000,
        knobs: const ['R2.R', 'R3.R'],
        probes: const [Probe.i('LED1', scale: 1000), Probe.u('C1')],
      ),
    ],
  ),
  en(
    'an.lightbarrier',
    Cat.analog,
    Level.school,
    'Светлинна ограда с аларма|Light barrier with an alarm',
    'Лъч осветява датчик. Когато някой го прекъсне, напрежението се променя и компараторът включва алармата.|A beam lights a sensor. When someone breaks it the voltage changes and a comparator starts the alarm.',
    'Прагът трябва да е между нивата „лъч“ и „сянка“; хистерезисът пази от трептене.|The threshold must lie between the “beam” and “shadow” levels; hysteresis prevents chatter.',
    limits:
        'Дневната светлина може да заблуди схемата; реалните бариери модулират лъча.|Daylight can fool the circuit; real barriers modulate the beam.',
    src: 'aoe:12',
    formula: r'U_x = U \frac{R_1}{R_1 + R_{LDR}}',
    tags: 'фоторезистор охрана прекъснат лъч сензор',
    demos: [
      dc(
        'Лъч към фоторезистор',
        'Beam on a photoresistor',
        () => net(
          '''
          U vdc 2,10,1 v 0 ; U=9
          LDR1 ldr 8,6,1 v x ; E=500
          R1 resistor 8,14,1 x 0 ; R=10000
          R2 resistor 13,6,1 v r ; R=10000
          R3 resistor 13,16,1 r 0 ; R=10000
          DA1 comparator 20,10 r x o ; Uoh=9 Uol=0 Uh=0.2 init=0
          R4 resistor 26,13,1 o l ; R=470
          LED1 led 26,18,1 l 0''',
          rails: const {'v': 2, '0': 22},
        ),
        knobs: const ['LDR1.E', 'R3.R', 'R1.R'],
        steps: (c) {
          final r = ldrResistance(c.sim.sch.part('LDR1').p),
              th = c.p('U', 'U') * c.p('R1', 'R') / (c.p('R1', 'R') + r),
              t = c.p('U', 'U') * c.p('R3', 'R') / (c.p('R3', 'R') + c.p('R2', 'R')),
              on = c.dcAt('LED1').cur > 1e-3;
          return [
            _q('Съпротивление на датчика', 'Sensor resistance', null, r, 'Ω'),
            cmp('Напрежение от датчика', 'Sensor voltage', r'U_x = U \frac{R_1}{R_1 + R_{LDR}}', 'V', th, c.dcAt('R1').u, tol: .001),
            _q('Праг', 'Threshold', r'U_r = U \frac{R_3}{R_2 + R_3}', t, 'V'),
            say(
              on ? 'Аларма: лъчът е прекъснат' : 'Спокойно: лъчът достига датчика',
              on ? 'Alarm: the beam is broken' : 'All clear: the beam reaches the sensor',
            ),
          ];
        },
      ),
    ],
  ),
  en(
    'an.currentdetector',
    Cat.analog,
    Level.university,
    'Детектор на ток с 555|Current detector with a 555',
    'Малък резистор превръща тока в напрежение, усилвател го увеличава, а 555 действа като праг.|A small resistor turns current into voltage, an amplifier enlarges it and the 555 acts as a threshold.',
    'Самият 555 не измерва ток; прагът идва от R_S и усилването.|The 555 itself does not measure current; the threshold comes from R_S and the gain.',
    limits: _nogbw,
    src: 'ne555 aoe:9',
    formula: r'I_t = \frac{2 U}{3 R_S A}',
    tags: 'шунт индикатор за консумация праг current sense',
    demos: [
      tran(
        'Включване на товар',
        'Switching on a load',
        () => net(
          '''
          U vdc 1,14,1 v 0 ; U=9
          S1 tswitch 7,6,1 v a ; t0=0.02 tw=0.04
          RL resistor 7,12,1 a s ; R=12 Rθ=1
          RS resistor 7,20,1 s 0 ; R=0.1
          DA1 opamp 14,16 s m o ; Us=12
          R1 resistor 14,22 m o ; R=100000
          R2 resistor 10,26,1 m 0 ; R=1000
          DA2 ne555 24,14 v 0 o o q -
          R3 resistor 30,6,1 v l ; R=470
          LED1 led 30,11,1 l q''',
          rails: const {'v': 2, '0': 30},
        ),
        (p) => .08,
        (c) {
          final i = c.at('RS', .04).cur, a = 1 + c.p('R1', 'R') / c.p('R2', 'R'), it = 2 * c.p('U', 'U') / 3 / c.p('RS', 'R') / a;
          String l(double t, bool bg) => c.at('LED1', t).cur > 1e-3 ? (bg ? 'свети' : 'on') : (bg ? 'не свети' : 'off');
          return [
            cmp('Ток на товара', 'Load current', r'I = \frac{U}{R_L + R_S}', 'A', c.p('U', 'U') / (c.p('RL', 'R') + c.p('RS', 'R')), i, tol: .01),
            say('Усилване', 'Gain', r'A = 1 + \frac{R_1}{R_2}', fmt(a, 3), fmt(a, 3)),
            cmp(
              'Напрежение след усилвателя',
              'Voltage after the amplifier',
              r'U_o = A R_S I',
              'V',
              min(10.5, a * c.p('RS', 'R') * i),
              c.at('DA1', .04).v[2],
              tol: .01,
            ),
            _q('Праг на сработване', 'Trip current', r'I_t = \frac{2 U}{3 R_S A}', it, 'A'),
            say(
              'Индикатор с товар и без товар',
              'Indicator with and without load',
              null,
              '${l(.05, true)} / ${l(.075, true)}',
              '${l(.05, false)} / ${l(.075, false)}',
            ),
          ];
        },
        n: 3000,
        knobs: const ['RL.R', 'R1.R'],
        probes: const [Probe.i('RS', scale: 10), Probe.i('LED1', scale: 1000)],
      ),
    ],
  ),
  en(
    'mt.esr',
    Cat.meters,
    Level.university,
    'Измерване на ESR с осцилоскоп|Measuring ESR with an oscilloscope',
    'При рязка промяна на тока напрежението скача заради вътрешното съпротивление и после се мени плавно заради капацитета.|When the current steps, the voltage jumps because of internal resistance and then ramps because of capacitance.',
    'Скокът се отчита веднага след фронта; ESL и проводниците добавят кратък пик.|The jump is read right after the edge; ESL and leads add a brief spike.',
    src: 'aoe:1',
    formula: r'ESR = \frac{ΔU}{ΔI}',
    tags: 'еквивалентно последователно съпротивление електролитен кондензатор ремонт',
    demos: [
      tran(
        'Импулс на ток през кондензатор',
        'Current pulse through a capacitor',
        () => net(
          '''
          U1 pulse 2,8,1 a 0 ; U=10 f=1000 D=0.5 td=0.0001
          R1 resistor 8,4 a b ; R=20 Rθ=1
          C1 ceramic 14,8,1 b 0 ; C=2.2e-4 r=0.5 Ls=1e-9''',
          rails: const {'0': 12},
        ),
        (p) => 6e-4,
        (c) {
          const t0 = 1e-4;
          double u(double t) => c.at('C1', t).u;
          final du = u(t0 + 3e-6) - u(t0 - 1e-6),
              i = c.at('R1', t0 + 3e-6).cur,
              sl = (u(5e-4) - u(2e-4) - c.p('C1', 'r') * (c.at('R1', 5e-4).cur - c.at('R1', 2e-4).cur)) / 3e-4,
              im = c.mean((t) => c.at('R1', t).cur, 2e-4, 5e-4);
          return [
            _q('Скок на напрежението', 'Voltage jump', null, du, 'V'),
            _q('Скок на тока', 'Current step', null, i, 'A'),
            cmp(
              'ESR',
              'ESR',
              r'ESR = \frac{ΔU}{ΔI}',
              'Ω',
              c.p('C1', 'r'),
              du / i,
              tol: .03,
              nbg: 'Първата стойност е зададената в модела.',
              nen: 'The first value is the one set in the model.',
            ),
            cmp('Капацитет от наклона', 'Capacitance from the slope', r'C = \frac{I Δt}{ΔU - ESR ΔI}', 'F', c.p('C1', 'C'), im / sl, tol: .02),
          ];
        },
        n: 6000,
        knobs: const ['C1.r', 'C1.C', 'R1.R'],
        probes: const [Probe.u('C1'), Probe.i('R1')],
      ),
    ],
  ),
  en(
    'mt.curvetracer',
    Cat.meters,
    Level.university,
    'Характериограф|Curve tracer',
    'Напрежението се променя плавно и за всяка стойност се мери токът. Така се получава характеристиката на елемента.|The voltage is swept and the current is measured at each value. This gives the characteristic of the device.',
    'R1 ограничава тока; кривата е за 300 K.|R1 limits the current; the curve is for 300 K.',
    src: 'aoe:1 sze',
    formula: r'I = f(U)',
    tags: 'волт-амперна характеристика диод транзистор резистор I-V',
    demos: [
      for (final k in [0, 1, 2])
        tran(
          const ['Диод', 'Резистор', 'NPN транзистор'][k],
          const ['Diode', 'Resistor', 'NPN transistor'][k],
          () => net(
            '''
            U1 signalGen 2,9,1 a 0 ; U=${k == 2 ? 5 : 10} off=${k == 2 ? 5 : 0} f=50 shape=2 r=1
            R1 resistor 8,4 a b ; R=470 Rθ=1
            ${k == 0
                ? 'D1 diode 14,9,1 b 0'
                : k == 1
                ? 'R2 resistor 14,9,1 b 0 ; R=1000'
                : 'VT1 npn 14,9 b g 0 ; β=150\nI1 idc 9,12,1 g 0 ; I=5e-5'}''',
            rails: const {'0': 15},
          ),
          (p) => .04,
          (c) {
            final id = const ['D1', 'R2', 'VT1'][k];
            double u(double t) => k == 2 ? c.at(id, t).v[0] - c.at(id, t).v[2] : c.at(id, t).u;
            double i(double t) => c.at(id, t).i[0];
            final pts = [for (var n = 0; n < 5; n++) .02 + .01 * n / 4];
            final rows = pts.map((t) => '${fq(u(t), 'V', 3)} → ${fq(i(t).abs() < 1e-7 ? 0 : i(t), 'A', 3)}').join('; ');
            final (_, top) = c.range(i, 0, c.end, 3000);
            return [
              say('Точки от кривата', 'Points on the curve', null, rows, rows),
              if (k == 0)
                cmp(
                  'Най-голям ток',
                  'Largest current',
                  r'U_1 = I R_1 + U_D(I)',
                  'A',
                  _dio(c.p('U1', 'U') + c.p('U1', 'off'), c.p('R1', 'R') + 1),
                  top,
                  tol: .01,
                ),
              if (k == 1)
                cmp('Съпротивление от наклона', 'Resistance from the slope', r'R = \frac{ΔU}{ΔI}', 'Ω', c.p('R2', 'R'), u(.024) / i(.024), tol: .001),
              if (k == 2)
                cmp(
                  'Ток в активен режим',
                  'Active-mode current',
                  r'I_C = β I_B',
                  'A',
                  c.p('VT1', 'β') * c.p('I1', 'I'),
                  top,
                  tol: .01,
                  nbg: 'При малко U_CE транзисторът е наситен и токът пада.',
                  nen: 'At small U_CE the transistor saturates and the current drops.',
                ),
            ];
          },
          n: 4000,
          knobs: ['U1.U', 'R1.R', if (k == 1) 'R2.R', if (k == 2) 'VT1.β'],
          probes: [
            if (k == 2) const Probe.u('VT1', pins: (0, 2), label: 'u(CE)') else Probe.u(const ['D1', 'R2'][k]),
            Probe.i(const ['D1', 'R2', 'VT1'][k], scale: 1000),
          ],
        ),
    ],
  ),
  en(
    'mt.optotester',
    Cat.meters,
    Level.university,
    'Тестер за оптрони|Optocoupler tester',
    'Светодиодът се захранва с известен ток и се мери токът на фототранзистора. Отношението им е коефициентът на предаване.|The LED gets a known current and the phototransistor current is measured. Their ratio is the transfer ratio.',
    'Измерването е вярно само ако транзисторът не е наситен (достатъчно U_CE).|The measurement is valid only if the transistor is not saturated (enough U_CE).',
    limits: 'CTR зависи от тока, температурата и стареенето; сравнявай при условията от документацията.|CTR depends on current, temperature and ageing; compare at the data-sheet conditions.',
    src: 'aoe:12',
    formula: r'CTR = \frac{I_C}{I_F}',
    tags: 'оптрон PC817 коефициент на предаване по ток проверка',
    demos: [
      dc(
        'Измерване на CTR',
        'CTR measurement',
        () => net(
          '''
          U1 vdc 2,8,1 a 0 ; U=5
          R1 resistor 6,4 a f ; R=680
          VO1 opto 13,8 f 0 k 0 ; CTR=1.2
          R2 resistor 19,4 k v ; R=100
          U2 vdc 24,8,1 v 0 ; U=5''',
          rails: const {'0': 14},
        ),
        knobs: const ['VO1.CTR', 'R2.R', 'R1.R'],
        steps: (c) {
          final f = c.dcAt('R1').cur, i = -c.dcAt('R2').cur, ce = c.p('U2', 'U') - i * c.p('R2', 'R');
          return [
            _q('Ток през светодиода', 'LED current', r'I_F', f, 'A'),
            _q('Ток през транзистора', 'Transistor current', r'I_C', i, 'A'),
            _q('Напрежение колектор–емитер', 'Collector–emitter voltage', r'U_{CE}', ce, 'V'),
            if (ce > .5)
              cmp('Коефициент на предаване', 'Transfer ratio', r'CTR = \frac{I_C}{I_F}', '', c.p('VO1', 'CTR'), i / f, tol: .03)
            else
              say(
                'Насищане: измерването е грешно',
                'Saturation: the reading is wrong',
                null,
                'Отчетено ${fmt(i / f, 3)}. Намали R2 или I_F.',
                'Reads ${fmt(i / f, 3)}. Lower R2 or I_F.',
              ),
          ];
        },
      ),
    ],
  ),
  en(
    'mt.noncontact',
    Cat.meters,
    Level.school,
    'Безконтактен детектор на напрежение|Non-contact voltage detector',
    'Проводникът под напрежение и върхът на детектора образуват малък кондензатор. През него протича нищожен ток, който се усилва.|A live wire and the detector tip form a tiny capacitor. A minute current flows through it and is amplified.',
    'Виртуален модел; капацитетите зависят от разстоянието, геометрията и заземяването.|Virtual model; capacitances depend on distance, geometry and grounding.',
    limits: 'Липсата на сигнал НЕ доказва, че няма опасно напрежение. Екранирани кабели и лошо заземяване заблуждават уреда.|No signal does NOT prove the absence of dangerous voltage. Shielded cables and poor grounding fool the device.',
    src: 'aoe up2:8',
    formula: r'I = 2 π f C_1 U',
    tags: 'фазомер капацитивна връзка индикатор за фаза',
    demos: [
      acs(
        'Капацитивна връзка',
        'Capacitive coupling',
        () => net(
          '''
          U vac 2,8,1 a 0 ; U=230 f=50
          C1 capacitor 7,4 a m ; C=1e-12
          R1 resistor 12,8,1 m 0 ; R=1000000
          C2 capacitor 17,8,1 m 0 ; C=1e-11''',
          rails: const {'0': 12},
        ),
        (c) {
          final w = 2 * pi * c.p('U', 'f'),
              k = c.p('C1', 'C'),
              g = 1 / c.p('R1', 'R'),
              th = w * k * c.p('U', 'U') / sqrt(g * g + sq(w * (k + c.p('C2', 'C'))));
          return [
            _q('Ток през въздуха', 'Current through the air', r'I ≈ 2 π f C_1 U', w * k * c.p('U', 'U'), 'A'),
            cmp(
              'Напрежение на входа',
              'Input voltage',
              r'U_m = \frac{2 π f C_1 U}{\sqrt{\frac{1}{R_1^2} + (2 π f)^2 (C_1 + C_2)^2}}',
              'V',
              th,
              c.ac!.urms('R1'),
              tol: .001,
              nbg: 'Вход с голямо съпротивление усилва и светва индикатор.',
              nen: 'A high-impedance input amplifies it and lights an indicator.',
            ),
          ];
        },
        knobs: const ['C1.C', 'R1.R', 'C2.C'],
        probes: const [Probe.u('R1')],
      ),
    ],
  ),
  en(
    'an.irrigation',
    Cat.analog,
    Level.school,
    'Автоматично поливане|Automatic irrigation',
    'Датчик мери влагата в почвата. Под долния праг помпата се включва, над горния спира.|A sensor measures soil moisture. Below the lower threshold the pump starts, above the upper one it stops.',
    'Влагата намалява и расте с постоянна скорост; двата прага образуват хистерезис.|Moisture falls and rises at constant rates; the two thresholds form a hysteresis.',
    limits: 'Датчикът трябва да се калибрира за почвата; водата се разпространява със закъснение, което моделът не включва.|The sensor must be calibrated for the soil; water spreads with a delay the model omits.',
    src: 'aoe:4',
    formula: r'T = \frac{W_2 - W_1}{a} + \frac{W_2 - W_1}{b - a}',
    tags: 'влага почва помпа реле хистерезис сензор градина',
    demos: [
      sc(
        r'''
        W_1|долен праг|lower threshold|%|30|5|60
        d|хистерезис|hysteresis|%|20|1|35
        a|изсъхване за час|drying per hour|%|2|0.2|10|log
        b|поливане за час|watering per hour|%|40|15|200|log''',
        r'''
        W_2|горен праг (дял)|upper threshold (fraction)||W_1 + d
        t_1|време за изсъхване (часове)|drying time (hours)||\frac{d}{a}
        t_2|време за поливане (часове)|watering time (hours)||\frac{d}{b - a}
        D|дял на работа на помпата|pump duty||\frac{t_2}{t_1 + t_2}
        n|включвания за денонощие|starts per day||\frac{24}{t_1 + t_2}''',
        draw: (s) {
          final T = s['t_1'] + s['t_2'], lo = s['W_1'] * 100, hi = s['W_2'] * 100;
          double w(double h) {
            final x = h % T;
            return x < s['t_1'] ? hi - (hi - lo) * x / s['t_1'] : lo + (hi - lo) * (x - s['t_1']) / s['t_2'];
          }

          final now = (s.t * .12 % 1) * 2.4 * T, m = w(now), on = now % T >= s['t_1'];
          final pl = s.plot(const Rect.fromLTWH(56, 170, 320, 92), 0, 2.4 * T, 0, 100, x: 'h', y: 'W, %');
          pl.fn(w, C.blue, n: 400);
          pl.hline(lo, C.orange);
          pl.hline(hi, C.green);
          pl.dot(now, m, C.yellow);
          s.rect(
            const Rect.fromLTRB(150, 104, 300, 146),
            Color.lerp(const Color(0xFF8A6B45), const Color(0xFF3B2A1A), m / 100)!,
            fill: true,
            round: 3,
          );
          s.line(const Offset(225, 104), const Offset(225, 62), C.green, 3);
          for (final k in [-1.0, 1.0]) {
            s.poly(
              [const Offset(225, 80), Offset(225 + k * 18, 66 + 14 * (1 - m / 100)), Offset(225 + k * 26, 72 + 22 * (1 - m / 100))],
              C.green,
              w: 4,
            );
          }
          if (on) {
            for (var i = 0; i < 9; i++) {
              final q = (s.t * 1.5 + i / 9) % 1;
              s.circle(Offset(165 + 14.0 * i, 40 + q * 60), 2.5, C.blue, fill: true);
            }
          }
          s.text(
            on ? tr('помпата работи', 'pump on') : tr('помпата е спряна', 'pump off'),
            const Offset(390, 14),
            align: 1,
            c: on ? C.blue : C.dim,
            bold: true,
          );
          vals(s, ['W_2', 'D', 'n']);
        },
      ),
    ],
  ),
  en(
    'an.laseraudio',
    Cat.analog,
    Level.university,
    'Пренос на звук с лазер|Audio over a laser beam',
    'Звукът променя яркостта на лъча. Фотодиод превръща светлината обратно в ток, а усилвателят – в напрежение.|Sound changes the beam brightness. A photodiode turns light back into current and an amplifier into voltage.',
    'Лазерът остава над прага през цялото време; разстоянието влияе чрез коефициента на предаване.|The laser stays above threshold all the time; distance enters through the transmission factor.',
    limits: 'Само виртуална връзка. Лазерният лъч е опасен за очите – не насочвай лазер към хора.|Virtual link only. Laser light is dangerous to the eyes – never point a laser at people.',
    src: 'agrawal',
    formula: r'P = η (I - I_t)',
    tags: 'оптична връзка интензитетна модулация фотодиод трансимпедансен',
    demos: [
      sc(
        r'''
        I_0|постоянен ток на лазера|laser bias current|mA|30|10|60
        I_m|амплитуда на звука|audio amplitude|mA|6|0|30
        I_t|прагов ток|threshold current|mA|20|5|40
        η|наклон на лазера|laser slope|W/A|0.6|0.1|1
        k|достигнала част от светлината|fraction of light received||0.05|0.0001|1|log
        S|чувствителност на фотодиода|photodiode responsivity|A/W|0.4|0.1|0.7
        R|трансимпеданс|transimpedance|kΩ|10|1|1000|log''',
        r'''
        P_m|амплитуда на излъчената мощност|emitted power amplitude|W|η I_m
        i_m|амплитуда на фототока|photocurrent amplitude|A|S k P_m
        U_m|изходна амплитуда|output amplitude|V|i_m R
        m|дълбочина на модулация|modulation depth||\frac{I_m}{I_0 - I_t}|Над 1 звукът се изкривява: лазерът угасва.|Above 1 the audio distorts: the laser turns off.''',
        draw: (s) {
          double p(double x) => s['η'] * max(0, s['I_0'] + s['I_m'] * sin(2 * pi * x) - s['I_t']);
          final ph = s.t * .6, top = max(1e-9, s['η'] * max(1e-6, s['I_0'] + s['I_m'] - s['I_t']));
          final q = clamp01(p(ph) / top);
          s.rect(const Rect.fromLTRB(20, 84, 70, 108), C.steel, fill: true, round: 3);
          s.line(const Offset(70, 96), const Offset(312, 96), C.red.withValues(alpha: .1 + .9 * q), 2 + 4 * q);
          s.rect(const Rect.fromLTRB(312, 80, 324, 112), C.blue, fill: true);
          s.glow(const Offset(70, 96), 18 * q + 2, C.red);
          s.mid(tr('лазер', 'laser'), const Offset(45, 122), size: 11);
          s.mid(tr('фотодиод', 'photodiode'), const Offset(330, 126), size: 11);
          final pl = s.plot(const Rect.fromLTWH(56, 160, 320, 100), 0, 2, 0, top * 1e3 * 1.15, x: 't/T', y: 'P, mW');
          pl.fn((x) => p(x + ph - 1) * 1e3, C.red, n: 300);
          vals(s, ['U_m', 'i_m', 'm']);
          final bad = s['m'] > 1 || s['m'] < 0;
          s.text(
            bad ? tr('изкривен звук', 'distorted audio') : tr('чист звук', 'clean audio'),
            const Offset(390, 14),
            align: 1,
            c: bad ? C.red : C.green,
            bold: true,
          );
        },
      ),
    ],
  ),
];

/// (заряд, ток, напрежение) при CC/CV заряд след [t] секунди.
(double, double, double) _cccv(Vals v, double t) {
  final i0 = v['I_0'], r = v['R'], um = v['U_m'], q = v['Q'] * 1.0, z1 = max(0.0, (um - i0 * r - 3) / 1.2), t1 = z1 * q / i0;
  if (t < t1) {
    final z = i0 * t / q;
    return (z, i0, 3 + 1.2 * z + i0 * r);
  }
  final start = min(i0, (um - 3) / r);
  final i = start * exp(-(t - t1) * 1.2 / (q * r));
  return ((um - i * r - 3) / 1.2, i, um);
}

double _dio(double u, double r) => bisect((i) => i * r + 1.752 * thermalVoltage * log(i / 2.52e-9 + 1) + i * .568 - u, 0, u / r);
