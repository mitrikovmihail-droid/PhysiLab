import 'compact.dart';
import 'draw.dart';
import 'kit.dart';

const _data = 'Точните стойности са от документацията на конкретния тип.|Exact values come from the data sheet of the specific type.';

double _step(double t, double a, double b) => t >= a && t < b ? 1 : 0;

/// PhysiLab 3.1 · предложения 275–325: ключове, датчици, съединители и модули.
final v31Parts3 = <Entry>[
  en(
    'ps.dip',
    Cat.supply,
    Level.school,
    'DIP ключ|DIP switch',
    'Група малки независими ключове в корпус за платка. Задават адрес или настройка като двоично число.|A group of small independent switches in a board package. They set an address or option as a binary number.',
    'Затворен ключ дава логическа 0, резистор към захранването дава 1.|A closed switch gives logic 0, a pull-up resistor gives 1.',
    src: 'mano aoe',
    formula: r'N = ∑ b_i 2^i',
    tags: 'адрес настройка двоичен код pull-up',
    demos: [
      sc(
        r'''
        N|зададено число|set number||165|0|255|int
        U|захранване|supply|V|5|1.8|5.5
        R|издърпващ резистор|pull-up resistor|kΩ|10|1|100|log''',
        r'''
        n|затворени ключове (нули)|closed switches (zeros)||=
        I|ток на един затворен ключ|current per closed switch|A|\frac{U}{R}
        P|обща мощност в резисторите|total resistor power|W|n U I''',
        fn: {'n': (v) => 8.0 - v['N'].round().toRadixString(2).replaceAll('0', '').length},
        draw: (s) {
          s.rect(const Rect.fromLTRB(56, 104, 344, 204), const Color(0xFFB03A3A), fill: true, round: 6);
          for (var i = 0; i < 8; i++) {
            final x = 80 + 34.0 * i, b = s['N'].round() >> (7 - i) & 1;
            s.rect(Rect.fromLTWH(x - 9, 124, 18, 54), const Color(0xFF20262E), fill: true, round: 3);
            s.rect(Rect.fromLTWH(x - 7, b == 1 ? 126 : 152, 14, 24), C.text, fill: true, round: 2);
            s.mid('${1 << (7 - i)}', Offset(x, 114), size: 9);
            s.mid('$b', Offset(x, 222), size: 14, c: b == 1 ? C.green : C.dim, bold: true);
          }
          s.mid('0x${s['N'].round().toRadixString(16).toUpperCase().padLeft(2, '0')}', const Offset(200, 246), size: 14, c: C.yellow);
          vals(s, ['n', 'I', 'P']);
        },
      ),
    ],
  ),
  en(
    'ps.keypad',
    Cat.supply,
    Level.university,
    'Клавиатура 4×4|4×4 keypad',
    'Шестнадесет бутона с осем проводника. Контролерът включва редовете един по един и чете колоните.|Sixteen buttons on eight wires. The controller drives the rows one at a time and reads the columns.',
    'Натискането трае по-дълго от едно сканиране и от трептенето на контакта.|A press lasts longer than one scan and the contact bounce.',
    limits: 'При три бутона в ъгли на правоъгълник се появява „призрачен“ четвърти, ако няма диоди.|Three buttons at rectangle corners create a ghost fourth unless diodes are used.',
    src: 'mano aoe',
    formula: r'T = 4 t_r',
    tags: 'сканиране редове колони призрачен бутон ghosting debounce',
    demos: [
      sc(
        r'''
        k|натиснат бутон (0–15)|pressed key (0–15)||6|0|15|int
        t|време за един ред|time per row|ms|1|0.05|10|log
        n|еднакви четения за потвърждение|equal readings to confirm||5|1|20|int''',
        r'''
        T|цяло сканиране|full scan|s|4 t
        t_d|закъснение на разпознаването|recognition delay|s|n T
        w|спестени проводници спрямо отделни бутони|wires saved versus separate buttons||16 - 8''',
        draw: (s) {
          const l = '123A456B789C*0#D';
          final k = s['k'].round(), row = (s.t * 1.6).floor() % 4, hit = k ~/ 4 == row;
          for (var i = 0; i < 4; i++) {
            final y = 96 + 42.0 * i;
            s.line(Offset(110, y), Offset(290, y), i == row ? C.yellow : C.line, i == row ? 3 : 1.5);
            s.mid('R${i + 1}', Offset(90, y), size: 11, c: i == row ? C.yellow : C.dim);
            final x = 128 + 46.0 * i, on = hit && k % 4 == i;
            s.line(Offset(x, 84), Offset(x, 246), on ? C.green : C.line, on ? 3 : 1.5);
            s.mid('C${i + 1}', Offset(x, 256), size: 11, c: on ? C.green : C.dim);
          }
          for (var i = 0; i < 16; i++) {
            final o = Offset(128 + 46.0 * (i % 4), 96 + 42.0 * (i ~/ 4));
            s.circle(o, 14, i == k ? C.orange : C.bg2, fill: true);
            s.circle(o, 14, C.steel);
            s.mid(l[i], o, size: 13, bold: true);
          }
          vals(s, ['T', 't_d']);
        },
      ),
    ],
  ),
  en(
    'ps.limit',
    Cat.supply,
    Level.school,
    'Краен изключвател|Limit switch',
    'Движеща се част натиска лост и ключът спира двигателя. Включва и изключва при малко различни положения.|A moving part presses a lever and the switch stops the motor. It switches on and off at slightly different positions.',
    'Два прага: точка на задействане и точка на връщане.|Two thresholds: operating point and release point.',
    limits: 'За безопасност се използва NC контакт с принудително отваряне.|For safety a positively opening NC contact is used.',
    src: 'iso13849 fraden',
    formula: r'x_r = x_o - h',
    tags: 'микропревключвател NO NC хистерезис край на хода',
    demos: [
      sc(
        r'''
        x_o|точка на задействане|operating point|mm|6|1|15
        h|хистерезис|differential travel|mm|1.5|0.1|5
        v|скорост на механизма|mechanism speed|mm/s|20|1|500|log
        t|закъснение на спирането|stopping delay|ms|30|1|300|log''',
        r'''
        x_r|точка на връщане|release point|m|x_o - h
        s|път след задействане|travel after operation|m|v t|Толкова запас трябва да има до механичния край.|This much margin is needed before the hard stop.''',
        draw: (s) {
          final p = s.t * .16 % 1,
              x = 20e-3 * (p < .5 ? 2 * p : 2 - 2 * p),
              going = p < .5,
              on = x >= s['x_o'] || (!going && x >= s['x_r'] && s['x_o'] < 20e-3);
          final px = 60 + x * 9000;
          s.rect(Rect.fromLTRB(px - 40, 184, px, 214), C.blue, fill: true, round: 3);
          s.line(const Offset(20, 216), const Offset(380, 216), C.steel, 2);
          for (final (n, q, c) in [('x_o', s['x_o'], C.green), ('x_r', s['x_r'], C.orange)]) {
            s.line(Offset(60 + q * 9000, 160), Offset(60 + q * 9000, 224), c, 1.5, true);
            s.mid(n, Offset(60 + q * 9000, 236), c: c, size: 11);
          }
          contact(s, const Offset(110, 118), on, label: on ? tr('NO затворен', 'NO closed') : tr('NO отворен', 'NO open'));
          contact(s, const Offset(280, 118), !on, c: C.teal, label: on ? tr('NC отворен', 'NC open') : tr('NC затворен', 'NC closed'));
          vals(s, ['x_r', 's']);
        },
      ),
    ],
  ),
  en(
    'ps.mercury',
    Cat.supply,
    Level.school,
    'Живачен ключ|Mercury switch',
    'Капка живак се търкаля в стъклена тръбичка и при наклон свързва два електрода.|A drop of mercury rolls in a glass tube and joins two electrodes when tilted.',
    'Ъгълът на задействане се определя от формата на тръбата.|The operating angle is set by the tube shape.',
    limits: 'Историческа виртуална демонстрация: живакът е отровен. Днес се ползват сачмени и електронни датчици.|Historic virtual demonstration: mercury is toxic. Ball and electronic sensors are used today.',
    src: 'fraden',
    formula: r'θ > θ_0',
    tags: 'наклон тилт ключ термостат tilt switch',
    demos: [
      sc(
        r'''
        θ|наклон|tilt|°|12|-45|45
        θ_0|ъгъл на задействане|operating angle|°|5|1|20
        l|дължина на тръбата|tube length|mm|25|10|60''',
        r'''
        a|ускорение по тръбата|acceleration along the tube|m/s²|9.80665 \sin(θ)
        c|контакт (1 – затворен)|contact (1 – closed)||=''',
        fn: {'c': (v) => v['θ'] > v['θ_0'] ? 1 : 0},
        draw: (s) {
          const o = Offset(200, 160);
          final a = s['θ'], u = Offset(cos(a), sin(a)), n = Offset(-u.dy, u.dx), on = s['c'] > 0;
          s.poly(
            [
              for (final (x, y) in [(-110.0, -22.0), (110.0, -22.0), (110.0, 22.0), (-110.0, 22.0), (-110.0, -22.0)]) o + u * x + n * y,
            ],
            C.line,
            w: 3,
          );
          for (final k in [-9.0, 9.0]) {
            s.line(o + u * 70 + n * k, o + u * 134 + n * k, C.orange, 4);
          }
          final d = o + u * (on ? 84.0 : -84.0) + n * 9;
          for (var i = -3; i <= 3; i++) {
            s.circle(d + u * (5.0 * i), 11 - i.abs() * 1.2, const Color(0xFFC8D2DC), fill: true);
          }
          s.mid(
            on ? tr('веригата е затворена', 'circuit closed') : tr('веригата е отворена', 'circuit open'),
            const Offset(200, 250),
            c: on ? C.green : C.dim,
            bold: true,
          );
          vals(s, ['a', 'c']);
        },
      ),
    ],
  ),
  en(
    'ps.centrifugal',
    Cat.supply,
    Level.university,
    'Центробежен ключ|Centrifugal switch',
    'При въртене тежести се отдалечават от оста. Над определени обороти изключват пусковата намотка на двигателя.|In rotation weights move away from the axis. Above a certain speed they disconnect the motor’s start winding.',
    'Пружина с начално натягане; двата прага се различават заради хистерезиса.|A preloaded spring; the two thresholds differ because of hysteresis.',
    src: 'chapman up1:6',
    formula: r'm ω^2 r = F_0',
    tags: 'пускова намотка обороти тежести еднофазен двигател',
    demos: [
      sc(
        r'''
        m|маса на тежест|weight mass|g|20|2|200|log
        r_1|радиус при покой|radius at rest|mm|20|5|100
        r_2|радиус при отваряне|radius when open|mm|24|6|120
        F|сила на пружината|spring force|N|5|0.5|100|log
        n|обороти|speed|1/s|20|0|60''',
        r'''
        n_1|честота на изключване|opening speed|1/s|\frac{1}{2 π} \sqrt{\frac{F}{m r_1}}
        n_2|честота на повторно включване|reclosing speed|1/s|\frac{1}{2 π} \sqrt{\frac{F}{m r_2}}
        F_c|центробежна сила сега|centrifugal force now|N|4 π^2 n^2 m r_1''',
        draw: (s) {
          const o = Offset(140, 170);
          final open = s['n'] > s['n_1'], a = s.t * min(6, s['n'] * .5), r = open ? 66.0 : 48.0;
          s.circle(o, 84, C.line, w: 2);
          for (final k in [0.0, pi]) {
            final q = o + Offset(cos(a + k), sin(a + k)) * r;
            s.line(o, q, C.dim, 2);
            s.circle(q, 14, C.orange, fill: true);
          }
          s.circle(o, 8, C.steel, fill: true);
          contact(s, const Offset(310, 170), !open, label: open ? tr('изключен', 'open') : tr('включен', 'closed'));
          vals(s, ['n_1', 'n_2', 'F_c']);
        },
      ),
    ],
  ),
  en(
    'ps.pedal',
    Cat.supply,
    Level.school,
    'Крачен ключ|Foot switch',
    'Педалът освобождава ръцете. Единият вид работи, докато е натиснат, другият сменя състоянието при всяко натискане.|A pedal frees the hands. One kind works while pressed, the other toggles with each press.',
    'Моментен (NO или NC) или със задържане – според модела.|Momentary (NO or NC) or latching, depending on the model.',
    src: 'iso13849',
    formula: r'Q_{n+1} = \bar{Q_n}',
    tags: 'педал моментен задържане шевна машина latching',
    demos: [
      sc(
        r'''
        T|интервал между натисканията|interval between presses|s|2|0.5|10
        t|продължителност на натискане|press duration|s|0.4|0.1|0.45
        P|мощност на товара|load power|W|60|1|2000|log''',
        r'''
        W_1|енергия за едно натискане – моментен|energy per press – momentary|J|P t
        W_2|средна енергия за същото време – със задържане|mean energy for the same time – latching|J|\frac{P T}{2}''',
        draw: (s) {
          final T = s['T'], w = s['t'];
          double press(double t) => t % T < w ? 1 : 0;
          timeline(s, [
            (tr('педал', 'pedal'), C.orange, press),
            (tr('моментен', 'momentary'), C.green, press),
            (tr('задържане', 'latching'), C.blue, (t) => (t / T).floor().isEven ? 1 : 0),
          ], 4 * T);
          vals(s, ['W_1', 'W_2']);
        },
      ),
    ],
  ),
  en(
    'ps.knife',
    Cat.supply,
    Level.school,
    'Ножов ключ|Knife switch',
    'Метален нож влиза между две пружиниращи пластини. Състоянието се вижда веднага.|A metal blade enters between two springy plates. Its state is visible at once.',
    'Идеален контакт с малко съпротивление; дъгата не се моделира.|Ideal contact with small resistance; the arc is not modelled.',
    limits: 'Откритите контакти са опасни при високо напрежение; ползва се само в учебни схеми с ниско напрежение.|Exposed contacts are dangerous at high voltage; for low-voltage teaching circuits only.',
    src: 'cp:20',
    formula: r'I = \frac{U}{R}',
    tags: 'учебен рубилник видим контакт',
    demos: [
      dc(
        'Отворен и затворен',
        'Open and closed',
        () => loop(
          Ser([
            const El('S1', 'switch', {'on': 1}),
            r('R1', 24),
          ]),
          p: const {'U': 6},
        ),
        knobs: const ['S1.on', 'R1.R'],
        steps: (c) => [
          c.p('S1', 'on') > .5
              ? cmp('Ток', 'Current', r'I = \frac{U}{R_1}', 'A', c.p('U', 'U') / c.p('R1', 'R'), c.dcAt('R1').cur.abs(), tol: .002)
              : say('Отворен: няма ток, цялото напрежение е върху ключа', 'Open: no current, the full voltage is across the switch'),
        ],
      ),
    ],
  ),
  for (final h in [false, true])
    en(
      h ? 'ps.humidistat' : 'ps.thermostat',
      Cat.supply,
      Level.school,
      h ? 'Хумидостат|Humidistat' : 'Термостат|Thermostat',
      h
          ? 'Включва овлажнителя при сух въздух и го изключва при достатъчна влажност. Двата прага пазят от непрекъснато превключване.|It turns the humidifier on in dry air and off when humid enough. Two thresholds prevent constant switching.'
          : 'Включва нагревателя при студено и го изключва при топло. Двата прага пазят от непрекъснато превключване.|It turns the heater on when cold and off when warm. Two thresholds prevent constant switching.',
      h
          ? 'Влажността се стреми експоненциално към външната или към тази при работещ овлажнител.|Humidity tends exponentially to the outdoor level or to that with the humidifier on.'
          : 'Едно топлинно тяло с времеконстанта τ; за охлаждане логиката е обратна.|One thermal body with time constant τ; for cooling the logic is reversed.',
      src: 'fraden incropera',
      formula: r't = τ \ln \frac{X_m - X_1}{X_m - X_2}',
      tags: h ? 'влажност овлажнител хистерезис RH' : 'температура хистерезис биметал отопление регулиране',
      demos: [
        sc(
          h
              ? r'''
        X_1|долен праг (% RH)|lower threshold (% RH)||45|35|55
        h|хистерезис (% RH)|hysteresis (% RH)||6|1|15
        X_a|без овлажняване (% RH)|without humidifying (% RH)||30|10|34
        X_m|с овлажняване (% RH)|with humidifying (% RH)||85|75|98
        τ|времеконстанта|time constant|min|20|2|200|log'''
              : r'''
        X_1|долен праг (°C)|lower threshold (°C)||20|12|24
        h|хистерезис (°C)|hysteresis (°C)||1|0.2|4
        X_a|навън (°C)|outdoors (°C)||5|-15|11
        X_m|при непрекъснато греене (°C)|with constant heating (°C)||35|29|60
        τ|времеконстанта|time constant|min|60|5|600|log''',
          r'''
        X_2|горен праг|upper threshold||X_1 + h
        t_1|време на работа|on time|s|τ \ln \frac{X_m - X_1}{X_m - X_2}
        t_2|пауза|off time|s|τ \ln \frac{X_2 - X_a}{X_1 - X_a}
        D|дял на работа|duty||\frac{t_1}{t_1 + t_2}''',
          draw: (s) {
            final a = s['t_1'], T = a + s['t_2'];
            double f(double t) {
              final x = t % T;
              return x < a ? s['X_m'] - (s['X_m'] - s['X_1']) * exp(-x / s['τ']) : s['X_a'] + (s['X_2'] - s['X_a']) * exp(-(x - a) / s['τ']);
            }

            final now = (s.t * .14 % 1) * 3 * T, on = now % T < a, m = s['h'];
            final pl = s.plot(const Rect.fromLTWH(56, 92, 320, 168), 0, 3 * T / 60, s['X_1'] - m, s['X_2'] + m, x: 't, min', y: h ? '% RH' : '°C');
            pl.fn((x) => f(x * 60), on ? C.orange : C.blue, n: 400);
            pl.hline(s['X_1'], C.dim);
            pl.hline(s['X_2'], C.dim);
            pl.dot(now / 60, f(now), C.yellow);
            s.text(on ? tr('включен', 'on') : tr('изключен', 'off'), const Offset(390, 14), align: 1, c: on ? C.orange : C.dim, bold: true);
            vals(s, ['t_1', 't_2', 'D']);
          },
        ),
      ],
    ),
  en(
    'ps.timerelay',
    Cat.supply,
    Level.school,
    'Реле за време|Time relay',
    'Включва или изключва със закъснение след сигнала. Двата вида се различават по това кой край се забавя.|It switches on or off with a delay after the signal. The two kinds differ in which edge is delayed.',
    'On-delay се нулира, ако сигналът изчезне по-рано.|On-delay resets if the signal ends early.',
    src: 'iec61131',
    formula: r't_{on} = max(0, t_s - T)',
    tags: 'TON TOF закъснение стълбищно осветление таймер',
    demos: [
      sc(
        r'''
        t|продължителност на сигнала|signal duration|s|4|0.5|10
        T|зададено закъснение|set delay|s|2|0.2|8''',
        r'''
        t_1|изход при закъснение на включване|on-delay output time|s|\frac{t - T + ¦t - T¦}{2}
        t_2|изход при закъснение на изключване|off-delay output time|s|t + T''',
        draw: (s) {
          final a = s['t'], d = s['T'];
          timeline(s, [
            (tr('сигнал', 'signal'), C.orange, (t) => _step(t, 1, 1 + a)),
            ('TON', C.green, (t) => _step(t, 1 + d, 1 + a)),
            ('TOF', C.blue, (t) => _step(t, 1, 1 + a + d)),
          ], a + d + 2.5);
          vals(s, ['t_1', 't_2']);
        },
      ),
    ],
  ),
  en(
    'ps.ssr',
    Cat.supply,
    Level.university,
    'Полупроводниково реле (SSR)|Solid-state relay (SSR)',
    'Превключва без движещи се контакти. За променлив ток вътре има триак или тиристори, за постоянен – MOSFET.|It switches without moving contacts. AC types contain a triac or thyristors, DC types a MOSFET.',
    'Не всяко SSR е „оптрон и триак“. Има ток на утечка и нагряване.|Not every SSR is “an optocoupler and a triac”. There is leakage and heating.',
    limits: 'Триакът в схемата се управлява директно; в реалното реле сигналът минава през оптична изолация.|The triac here is driven directly; a real relay passes the signal through optical isolation.',
    src: 'aoe:12 mohan',
    formula: r'P_{AC} ≈ U_T I,  P_{DC} = I^2 R_{on}',
    tags: 'твърдотелно реле zero-cross триак MOSFET утечка радиатор',
    demos: [
      tran(
        'За променлив ток: триак',
        'For AC: triac',
        () => net(
          '''
          U vac 2,9,1 a 0 ; U=24 f=50
          R1 resistor 8,4 a b ; R=24 Rθ=1
          VS1 triac 14,9,1 b 0 g ; Igt=5e-3 Ih=1e-2
          R2 resistor 11,7,1 b x ; R=390
          S1 tswitch 10,12,1 x g ; t0=0.013 tw=0.03''',
          rails: const {'0': 15},
        ),
        (p) => .08,
        (c) {
          double off = 0;
          for (var i = 0; i <= 4000; i++) {
            final t = c.end * i / 4000;
            if (c.at('R1', t).cur.abs() > .05) off = t;
          }
          return [
            _q('Управлението спира в', 'Control ends at', null, c.p('S1', 't0') + c.p('S1', 'tw'), 's'),
            _q('Токът спира в', 'Current ends at', null, off, 's'),
            say('Триакът изгасва чак при преминаване на тока през нулата', 'The triac turns off only when the current crosses zero'),
          ];
        },
        n: 5000,
        knobs: const ['S1.t0', 'R1.R'],
        probes: const [Probe.i('R1'), Probe.u('U')],
      ),
      dc(
        'За постоянен ток: MOSFET',
        'For DC: MOSFET',
        () => net(
          '''
          U vdc 2,9,1 a 0 ; U=24
          R1 resistor 8,4 a b ; R=12 Rθ=1
          VT1 nmos 14,10 b g 0 ; K=5
          U2 vdc 9,13,1 g 0 ; U=8''',
          rails: const {'0': 17},
        ),
        knobs: const ['U2.U', 'R1.R', 'VT1.K'],
        steps: (c) {
          final i = c.dcAt('R1').cur,
              on = c.p('U2', 'U') > c.p('VT1', 'Ut') + 2,
              r = 1 / (c.p('VT1', 'K') * max(.01, c.p('U2', 'U') - c.p('VT1', 'Ut')));
          return [
            _q('Ток на товара', 'Load current', null, i.abs() < 1e-7 ? 0 : i, 'A'),
            if (on)
              cmp(
                'Загуба в ключа',
                'Loss in the switch',
                r'P = I^2 R_{on},  R_{on} = \frac{1}{K (U_2 - U_t)}',
                'W',
                i * i * r,
                i * (c.dcAt('VT1').v[0] - c.dcAt('VT1').v[2]),
                tol: .05,
              ),
            if (on) _q('За сравнение – триак при същия ток', 'For comparison – a triac at the same current', r'P ≈ 1.1 I', 1.1 * i, 'W'),
          ];
        },
      ),
    ],
  ),
  en(
    'ps.ats',
    Cat.supply,
    Level.university,
    'Автоматично превключване на захранването (ATS)|Automatic transfer switch (ATS)',
    'Следи мрежата. При прекъсване пуска генератора, изчаква го и прехвърля товара. Двата източника никога не са свързани заедно.|It watches the mains. On failure it starts the generator, waits and transfers the load. The two sources are never connected together.',
    'Механична и електрическа блокировка; времената са примерни.|Mechanical and electrical interlock; the times are examples.',
    limits: 'Виртуален модел. Връзка към реална мрежа се прави само от правоспособно лице.|Virtual model. Connection to a real network is for qualified persons only.',
    src: 'iec61131 chapman',
    formula: r'K_1 · K_2 = 0',
    tags: 'АВР генератор резервно захранване блокировка',
    demos: [
      sc(
        r'''
        t_f|прекъсване на мрежата|mains outage|s|30|5|120
        t_1|потвърждаване|confirmation delay|s|2|0.5|10
        t_2|пускане на генератора|generator start|s|6|1|15
        t_3|изчакване след връщане|return delay|s|10|1|60''',
        r'''
        #Блокировка|Interlock|K_1 · K_2 = 0|Двата контактора не могат да са включени едновременно.|The two contactors can never be on together.
        t_0|товарът е без захранване (0,2 s за прехвърляне)|load unpowered (0.2 s transfer)|s|=''',
        fn: {'t_0': (v) => min(v['t_f'] * 1.0, v['t_1'] + v['t_2'] + .2)},
        draw: (s) {
          const a = 5.0;
          final f = s['t_f'], g = a + s['t_1'] + s['t_2'], used = f > s['t_1'] + s['t_2'], b = a + f + (used ? s['t_3'] : 0);
          double k1(double t) => t < a || t >= b + (used ? .2 : 0) ? 1 : 0;
          double k2(double t) => used ? _step(t, g + .2, b) : 0;
          timeline(s, [
            (tr('мрежа', 'mains'), C.orange, (t) => 1 - _step(t, a, a + f)),
            (tr('генератор', 'generator'), C.violet, (t) => _step(t, g, used ? b + 5 : g)),
            ('K1', C.green, k1),
            ('K2', C.blue, k2),
            (tr('товар', 'load'), C.yellow, (t) => max(k1(t) * (1 - _step(t, a, a + f)), k2(t))),
          ], b + 12);
          vals(s, ['t_0']);
        },
      ),
    ],
  ),
  en(
    'ps.starter',
    Cat.supply,
    Level.university,
    'Магнитен пускател|Motor starter',
    'Контактор включва двигателя, а топлинно реле го изключва при продължително претоварване.|A contactor switches the motor and a thermal relay trips on a lasting overload.',
    'Обратнозависима крива: нагряването е пропорционално на I².|Inverse-time curve: heating is proportional to I².',
    src: 'iec60255 chapman',
    formula: r't = τ \ln \frac{I^2}{I^2 - (1.05 I_n)^2}',
    tags: 'контактор топлинно реле претоварване клас 10 самозадържане',
    demos: [
      sc(
        r'''
        I_n|зададен ток|set current|A|10|0.5|100|log
        k|претоварване I/Iₙ|overload I/Iₙ||1.5|1.1|8
        τ|топлинна времеконстанта|thermal time constant|s|180|30|600''',
        r'''
        I|ток на двигателя|motor current|A|k I_n
        t|време до изключване (студен старт)|trip time (cold start)|s|τ \ln \frac{k^2}{k^2 - 1.1025}''',
        x: 'k',
        y: 't',
      ),
    ],
  ),
  en(
    'ps.camtimer',
    Cat.supply,
    Level.school,
    'Програматор с гърбици|Cam timer',
    'Бавен двигател върти диск с гърбици. Всяка гърбица затваря своя контакт в точно определена част от оборота.|A slow motor turns a set of cams. Each cam closes its contact during a fixed part of the turn.',
    'Програмата се повтаря след един пълен оборот.|The programme repeats after one full turn.',
    src: 'iec61131',
    formula: r't = \frac{φ}{2 π} T',
    tags: 'пералня светофар последователност гърбица drum',
    demos: [
      sc(
        r'''
        T|време за един оборот|time per turn|s|60|5|3600|log
        α|ъгъл на първата гърбица|first cam angle|°|120|20|180
        β|начало на втората|start of the second|°|110|60|180''',
        r'''
        t_1|първи контакт – продължителност|first contact – duration|s|\frac{α}{2 π} T
        t_2|втори контакт – начало|second contact – start|s|\frac{β}{2 π} T
        t_p|припокриване|overlap|s|\frac{(α - β + ¦α - β¦) T}{4 π}''',
        draw: (s) {
          final a = s['α'] / 2 / pi, b = s['β'] / 2 / pi;
          double c1(double t) => t % 1 < a ? 1 : 0;
          double c2(double t) => _step(t % 1, b, b + .3);
          final now = timeline(
            s,
            [('S1', C.orange, c1), ('S2', C.green, c2), ('S3', C.blue, (t) => _step(t % 1, .8, .97))],
            2,
            r: const Rect.fromLTWH(186, 96, 196, 156),
            unit: 'T',
          );
          for (final (i, (f, c)) in [(c1, C.orange), (c2, C.green)].indexed) {
            final o = Offset(80, 122 + 84.0 * i);
            s.poly(
              [for (var k = 0; k <= 120; k++) o + Offset(sin(2 * pi * k / 120), -cos(2 * pi * k / 120)) * (f((now - k / 120) % 1) > 0 ? 34 : 24)],
              c,
              w: 3,
            );
            s.circle(o, 4, C.text, fill: true);
            s.poly([o + const Offset(-4, -46), o + const Offset(0, -36), o + const Offset(4, -46)], C.yellow, w: 2);
          }
          vals(s, ['t_1', 't_2', 't_p']);
        },
      ),
    ],
  ),
  en(
    'me.buzzer',
    Cat.electromech,
    Level.school,
    'Активен зумер|Active buzzer',
    'Активният зумер има вграден генератор и звучи при постоянно напрежение. Пасивният се нуждае от променлив сигнал.|An active buzzer has a built-in oscillator and sounds on DC. A passive one needs an alternating signal.',
    'Най-силен е близо до собствения резонанс на мембраната.|Loudest near the diaphragm’s resonance.',
    limits: _data,
    src: 'aoe fraden',
    formula: r'A = \frac{1}{\sqrt{1 + Q^2 (\frac{f}{f_0} - \frac{f_0}{f})^2}}',
    tags: 'пиезо звук сигнал пасивен резонанс beep',
    demos: [
      sc(
        r'''
        f|честота на сигнала към пасивния|drive frequency of the passive one|kHz|2|0.2|10|log
        f_0|резонанс|resonance|kHz|2.7|1|5
        Q|качествен фактор|quality factor||8|2|30''',
        r'''
        A|сила на пасивния спрямо най-голямата|passive level relative to maximum||\frac{1}{\sqrt{1 + Q^2 (\frac{f}{f_0} - \frac{f_0}{f})^2}}
        L|разлика в dB|difference in dB||20 \lg A
        B|лента на силно звучене|bandwidth of loud sound|Hz|\frac{f_0}{Q}''',
        draw: (s) {
          double w(double t, double f, double a) => .5 + .5 * a * sin(2 * pi * f * t / 1e3);
          timeline(
            s,
            [
              (tr('активен: DC', 'active: DC'), C.orange, (t) => t > 1 ? 1 : 0),
              (tr('звук', 'sound'), C.green, (t) => t > 1 ? w(t, s['f_0'], 1) : .5),
              (tr('пасивен: DC', 'passive: DC'), C.orange, (t) => t > 1 ? 1 : 0),
              (tr('звук', 'sound'), C.red, (t) => t > 1 ? w(t, s['f_0'], exp(-(t - 1) * pi * s['f_0'] / s['Q'] / 1e3)) : .5),
              (tr('пасивен: AC', 'passive: AC'), C.blue, (t) => t > 1 ? w(t, s['f'], s['A']) : .5),
            ],
            6,
            unit: 'ms',
          );
          vals(s, ['A', 'L', 'B']);
        },
      ),
    ],
  ),
  en(
    'me.ultrasonicmotor',
    Cat.electromech,
    Level.advanced,
    'Ултразвуков двигател|Ultrasonic motor',
    'Пиезокерамика създава бягаща вълна по статора. Гребените се движат по елипса и бутат ротора чрез триене.|A piezo-ceramic creates a travelling wave on the stator. The crests move in ellipses and push the rotor by friction.',
    'Без приплъзване; тънък пръстен; резонансно възбуждане.|No slip; thin ring; resonant excitation.',
    limits: _data,
    src: 'fraden',
    formula: r'v = ω A \frac{2 π h}{λ}',
    tags: 'пиезо бягаща вълна фокусиране обектив USM триене',
    demos: [
      sc(
        r'''
        f|честота|frequency|kHz|40|20|150
        A|амплитуда на вълната|wave amplitude|µm|1|0.1|5
        h|разстояние до неутралната линия|distance to neutral line|mm|2.5|0.5|6
        n|вълни по обиколката|waves around the ring||9|3|20|int
        r|радиус|radius|mm|25|5|60
        F|притискане|preload|N|100|5|500|log
        μ|триене|friction||0.2|0.05|0.4''',
        r'''
        λ|дължина на вълната|wavelength|m|\frac{2 π r}{n}
        v|скорост на повърхността|surface speed|m/s|2 π f A \frac{2 π h}{λ}
        N|обороти|speed|1/s|\frac{v}{2 π r}
        M|задържащ момент|holding torque|N·m|μ F r|Държи и без захранване.|It holds even unpowered.''',
        draw: (s) {
          double y(double x) => 196 + 9 * sin(x * .07 - s.t * 5);
          s.poly([for (var x = 30.0; x <= 370; x += 3) Offset(x, y(x))], C.orange, w: 5);
          s.line(const Offset(30, 222), const Offset(370, 222), C.steel, 4);
          final o = -s.t * 22 % 26;
          s.rect(const Rect.fromLTRB(30, 160, 370, 186), C.blue.withValues(alpha: .4), fill: true);
          for (var x = 30 + o; x < 370; x += 26) {
            s.line(Offset(x, 160), Offset(x, 186), C.blue, 2);
          }
          s.poly([for (var i = 0; i <= 24; i++) Offset(200 + 14 * cos(i * pi / 12), 130 + 7 * sin(i * pi / 12))], C.dim, w: 1.5);
          s.circle(Offset(200 - 14 * sin(5 * s.t), 130 - 7 * cos(5 * s.t)), 4, C.yellow, fill: true);
          s.text(tr('ротор', 'rotor'), const Offset(34, 142), size: 11, c: C.blue);
          s.text(tr('статор', 'stator'), const Offset(34, 230), size: 11, c: C.orange);
          vals(s, ['v', 'N', 'M']);
        },
      ),
    ],
  ),
  en(
    'me.fan',
    Cat.electromech,
    Level.university,
    'Вентилатор|Fan',
    'Дебитът се определя от пресечната точка на две криви: на вентилатора и на съпротивлението на кутията.|The flow is set by where two curves cross: the fan curve and the enclosure’s resistance.',
    'Приближени криви; Δp ~ Q², законите за подобие при смяна на оборотите.|Approximate curves; Δp ~ Q², affinity laws when speed changes.',
    limits: _data,
    src: 'white incropera',
    formula: r'Δp = p_0 n^2 - k_1 Q^2 = k_2 Q^2,  ΔT = \frac{P}{ρ c_p Q}',
    tags: 'охлаждане дебит работна точка обороти PWM кутия',
    demos: [
      sc(
        r'''
        n|обороти спрямо номиналните|speed relative to nominal||1|0.2|1.2
        p_0|най-голямо налягане|maximum pressure|Pa|40|5|500|log
        Q_0|най-голям дебит|maximum flow|m³/h|90|5|500|log
        Q_s|дебит през кутията при p₀|enclosure flow at p₀|m³/h|80|5|500|log
        P|отвеждана топлина|heat removed|W|100|1|1000|log''',
        r'''
        Q|дебит|flow|m³/s|\frac{n}{\sqrt{\frac{1}{Q_0^2} + \frac{1}{Q_s^2}}}
        p|налягане|pressure|Pa|p_0 (\frac{Q}{Q_s})^2
        ΔT|затопляне на въздуха|air temperature rise|K|\frac{P}{1.2 · 1005 Q}''',
        draw: (s) {
          final k = 3600.0,
              qm = s['Q_0'] * k * 1.25,
              pl = s.plot(const Rect.fromLTWH(56, 90, 320, 170), 0, qm, 0, s['p_0'] * 1.5, x: 'Q, m³/h', y: 'Δp, Pa');
          pl.fn((q) => max(0, s['p_0'] * (sq(s['n']) - sq(q / k / s['Q_0']))), C.blue, n: 240);
          pl.fn((q) => min(s['p_0'] * 1.5, s['p_0'] * sq(q / k / s['Q_s'])), C.orange, n: 240);
          pl.dot(s['Q'] * k, s['p'], C.yellow, guides: true);
          const o = Offset(340, 48);
          for (var i = 0; i < 5; i++) {
            final a = s.t * 6 * s['n'] + i * 2 * pi / 5;
            s.line(o, o + Offset(cos(a), sin(a)) * 28, C.teal, 7);
          }
          vals(s, ['Q', 'p', 'ΔT']);
        },
      ),
    ],
  ),
  en(
    'cp.heatsink',
    Cat.passive,
    Level.school,
    'Радиатор|Heat sink',
    'Голямата повърхност отдава топлината по-лесно. Топлинните съпротивления се събират като електрически.|A large surface gives off heat more easily. Thermal resistances add up like electrical ones.',
    'Установен режим; за кратки импулси е важен и топлинният капацитет.|Steady state; for short pulses heat capacity also matters.',
    src: 'aoe:9 incropera',
    formula: r'T_j = T_a + P (θ_{jc} + θ_{cs} + θ_{sa})',
    tags: 'охлаждане топлинно съпротивление преход паста транзистор',
    demos: [
      sc(
        r'''
        P|мощност|power|W|20|0.1|300|log
        T_a|въздух|air|K|298|253|333
        θ_j|преход–корпус|junction–case|K/W|1.5|0.1|10|log
        θ_c|корпус–радиатор|case–sink|K/W|0.5|0.05|3|log
        θ_s|радиатор–въздух|sink–air|K/W|2|0.1|50|log
        C|топлинен капацитет на радиатора|sink heat capacity|J/K|150|1|5000|log''',
        r'''
        T_j|температура на прехода|junction temperature|K|T_a + P (θ_j + θ_c + θ_s)
        T_c|температура на корпуса|case temperature|K|T_a + P (θ_c + θ_s)
        T_s|температура на радиатора|sink temperature|K|T_a + P θ_s
        τ|време за затопляне (63 %)|warm-up time (63 %)|s|C θ_s''',
        draw: (s) {
          Color heat(double t) => Color.lerp(C.blue, C.red, clamp01((t - 290) / 130))!;
          s.rect(const Rect.fromLTRB(110, 196, 290, 212), heat(s['T_s']), fill: true);
          for (var i = 0; i < 9; i++) {
            s.rect(Rect.fromLTWH(113 + 20.5 * i, 120, 9, 76), heat(s['T_s']), fill: true);
            final h = (s.t * .5 + i / 9) % 1;
            s.poly(
              [for (var a = 0; a <= 8; a++) Offset(118 + 20.5 * i + 3 * sin(a + s.t * 3), 112 - 26 * h - 2.0 * a)],
              C.orange.withValues(alpha: (1 - h) * clamp01((s['T_s'] - s['T_a']) / 60)),
              w: 2,
            );
          }
          s.rect(const Rect.fromLTRB(166, 214, 234, 234), heat(s['T_c']), fill: true);
          s.rect(const Rect.fromLTRB(186, 220, 214, 230), heat(s['T_j']), fill: true);
          s.text('T_j ${fmt(s['T_j'] - 273.15, 3)} °C', const Offset(244, 218), c: s['T_j'] > 423 ? C.red : C.yellow, bold: true, size: 12);
          vals(s, ['T_j', 'T_s', 'τ']);
        },
      ),
    ],
  ),
  en(
    'cp.heatpipe',
    Cat.passive,
    Level.advanced,
    'Топлинна тръба|Heat pipe',
    'Течността се изпарява в горещия край и кондензира в студения. Порест слой я връща обратно без помпа.|Liquid evaporates at the hot end and condenses at the cold one. A porous wick returns it with no pump.',
    'Капилярна граница за вода; издигането на горещия край намалява преноса.|Capillary limit for water; raising the hot end reduces transport.',
    limits: _data,
    src: 'incropera',
    formula: r'\frac{2 σ}{r} = ρ g L \sin φ + \frac{μ L m}{ρ K A}',
    tags: 'изпарение кондензация капилярност охлаждане лаптоп',
    demos: [
      sc(
        r'''
        L|дължина|length|cm|20|5|60
        r|радиус на порите|pore radius|µm|40|10|200
        A|сечение на фитила|wick area|mm²|10|1|100|log
        K|пропускливост на фитила|wick permeability|µm²|60|1|1000|log
        φ|наклон (горещият край горе)|tilt (hot end up)|°|0|-20|15''',
        r'''
        p|капилярно налягане|capillary pressure|Pa|\frac{2 · 0.06}{r}
        h|налягане от височината|height pressure|Pa|960 · 9.80665 L \sin(φ)
        Q|най-голям топлинен поток|maximum heat flow|W|\frac{960 · 2260000 K A (p - h + ¦p - h¦)}{2 · 0.00028 L}|Вода при около 100 °C: σ = 0,06 N/m, μ = 0,28 mPa·s.|Water near 100 °C: σ = 0.06 N/m, μ = 0.28 mPa·s.
        k|равностоен меден прът при ΔT = 5 K (сечения)|equivalent copper at ΔT = 5 K (cross-sections)||\frac{Q L}{400 · 5 A}''',
        draw: (s) {
          final a = -s['φ'], u = Offset(cos(a), sin(a)), n = Offset(-u.dy, u.dx);
          const o = Offset(200, 165);
          s.poly(
            [
              for (final (x, y) in [(-150.0, -20.0), (150.0, -20.0), (150.0, 20.0), (-150.0, 20.0), (-150.0, -20.0)]) o + u * x + n * y,
            ],
            C.orange,
            w: 4,
          );
          for (final y in [-15.0, 15.0]) {
            s.line(o - u * 146 + n * y, o + u * 146 + n * y, C.dim, 5, true);
          }
          s.glow(o - u * -130, 34, C.red);
          s.glow(o - u * 130, 34, C.blue);
          final on = s['Q'] > 0;
          for (var i = 0; i < 12 && on; i++) {
            final k = (s.t * .5 + i / 12) % 1;
            s.circle(o + u * (130 - 260 * k) + n * (10 * (rnd(i) - .5)), 2.5, C.text, fill: true);
            s.circle(o + u * (-130 + 260 * k) + n * (i.isEven ? 15.0 : -15.0), 2.2, C.blue, fill: true);
          }
          s.mid(
            on ? tr('пара ←, течност по фитила →', 'vapour ←, liquid in the wick →') : tr('фитилът не успява – пресъхва', 'the wick fails – dry-out'),
            const Offset(200, 252),
            c: on ? C.green : C.red,
            size: 11.5,
          );
          vals(s, ['p', 'h', 'Q']);
        },
      ),
    ],
  ),
  en(
    'me.peltier',
    Cat.electromech,
    Level.university,
    'Модул на Пелтие|Peltier module',
    'Токът пренася топлина от едната страна към другата. Твърде голям ток нагрява модула повече, отколкото охлажда.|Current carries heat from one side to the other. Too much current heats the module more than it cools.',
    'Стандартен модел с постоянни α, R и K.|Standard model with constant α, R and K.',
    src: 'kittel',
    formula: r'Q_c = α I T_c - \frac{1}{2} I^2 R - K ΔT',
    tags: 'термоелектрично охлаждане TEC хладилник COP',
    demos: [
      sc(
        r'''
        I|ток|current|A|3|0|10
        α|коефициент на модула|module coefficient|V/K|0.05|0.01|0.1
        R|съпротивление|resistance|Ω|2|0.3|10
        K|топлопроводимост|thermal conductance|W/K|0.5|0.1|2
        T_c|студена страна|cold side|K|280|230|300
        T_h|гореща страна|hot side|K|305|300|350''',
        r'''
        Q_c|отведена топлина|heat removed|W|α I T_c - \frac{I^2 R}{2} - K (T_h - T_c)
        P|електрическа мощност|electric power|W|I^2 R + α I (T_h - T_c)
        Q_h|топлина от горещата страна|heat from the hot side|W|Q_c + P|Радиаторът трябва да отведе и двете.|The heat sink must remove both.
        I_m|най-добър ток|optimum current|A|\frac{α T_c}{R}''',
        x: 'I',
        y: 'Q_c',
      ),
    ],
  ),
  en(
    'sn.lvdt',
    Cat.sensors,
    Level.university,
    'Линеен диференциален трансформатор (LVDT)|Linear variable differential transformer (LVDT)',
    'Подвижна сърцевина променя връзката към две намотки. Разликата показва колко, а фазата – накъде е изместена.|A moving core changes coupling to two windings. The difference shows how far and the phase shows which way it moved.',
    'Само в линейния обхват около средата.|Only within the linear range around the centre.',
    src: 'fraden',
    formula: r'U_o = S U_p x',
    tags: 'преместване положение диференциална намотка фаза',
    demos: [
      sc(
        r'''
        x|преместване|displacement|mm|2|-5|5
        U|възбуждане (ефективно)|excitation (RMS)|V|3|0.5|10
        S|чувствителност|sensitivity|1/m|100|10|300
        f|честота|frequency|kHz|2.5|0.5|20''',
        r'''
        U_o|изход (ефективно, със знак за фазата)|output (RMS, sign shows phase)|V|S U x
        U_1|първа вторична намотка|first secondary|V|U (0.6 + \frac{S x}{2})
        U_2|втора вторична намотка|second secondary|V|U (0.6 - \frac{S x}{2})''',
        draw: (s) {
          final dx = s['x'] * 9e3;
          for (final (x, c, k) in [(200.0, C.orange, 26.0), (128.0, C.teal, 26.0), (272.0, C.violet, 26.0)]) {
            for (var i = 0; i < 6; i++) {
              s.poly([for (var a = 0; a <= 10; a++) Offset(x - 26 + 10.0 * i + 4 * sin(a * pi / 5), 116 - k * cos(a * pi / 5))], c, w: 2);
            }
          }
          s.rect(Rect.fromCenter(center: Offset(200 + dx, 116), width: 120, height: 16), C.steel, fill: true, round: 3);
          s.line(Offset(260 + dx, 116), Offset(360, 116), C.steel, 3);
          final m = 1.2 * 1.1, pl = s.plot(const Rect.fromLTWH(50, 164, 330, 96), 0, 3, -m, m, y: tr('пунктир – възбуждане', 'dashed – excitation'));
          pl.fn((t) => .5 * sin(2 * pi * (t - s.t * .3)), C.dim);
          pl.fn((t) => s['S'] * s['x'] * sin(2 * pi * (t - s.t * .3)), C.yellow);
          vals(s, ['U_o', 'U_1', 'U_2']);
        },
      ),
    ],
  ),
  en(
    'sn.encoder',
    Cat.sensors,
    Level.university,
    'Въртящ енкодер|Rotary encoder',
    'Два сигнала A и B са изместени с четвърт период. Кой води показва посоката, а броят импулси – ъгъла.|Two signals A and B are shifted by a quarter period. Which one leads shows direction and the pulse count gives the angle.',
    'При броене по всички фронтове резолюцията е 4 пъти по-голяма.|Counting every edge gives four times the resolution.',
    src: 'fraden',
    formula: r'Δθ = \frac{2 π}{4 N}',
    tags: 'квадратура PPR CPR A B инкрементален посока',
    demos: [
      sc(
        r'''
        N|периоди за оборот (PPR)|cycles per turn (PPR)||24|4|5000|log
        n|обороти (знакът е посока)|speed (sign is direction)|1/s|1|-50|50
        T|време за измерване|gate time|ms|10|1|1000|log''',
        r'''
        q|отчети за оборот (×4)|counts per turn (×4)||4 N
        Δθ|стъпка на ъгъла|angle step|°|\frac{2 π}{q}
        f|честота на канала|channel frequency|Hz|¦n¦ N
        Δn|разделителна способност по скорост|speed resolution|1/s|\frac{1}{q T}''',
        draw: (s) {
          final d = s['n'] < 0 ? -1.0 : 1.0;
          double a(double t) => sin(2 * pi * d * t) > 0 ? 1 : 0;
          double b(double t) => sin(2 * pi * d * t - pi / 2) > 0 ? 1 : 0;
          final now = timeline(s, [('A', C.orange, a), ('B', C.blue, b)], 4, r: const Rect.fromLTWH(180, 110, 200, 110), unit: tr('период', 'cycle'));
          const o = Offset(84, 170);
          for (var i = 0; i < 16; i++) {
            final k = d * now * pi / 8 + i * pi / 8;
            s.poly(
              [
                for (final (r, p) in [(36.0, 0.0), (56.0, 0.0), (56.0, 1.0), (36.0, 1.0), (36.0, 0.0)])
                  o + Offset(cos(k + p * pi / 16), sin(k + p * pi / 16)) * r,
              ],
              C.steel,
              w: 2,
            );
          }
          final c = (d * now * 4).floor();
          s.mid('$c', o, size: 18, c: C.yellow, bold: true);
          s.text(d > 0 ? tr('A изпреварва B', 'A leads B') : tr('B изпреварва A', 'B leads A'), const Offset(390, 14), align: 1, c: C.green);
          vals(s, ['q', 'Δθ', 'f']);
        },
      ),
    ],
  ),
  en(
    'sn.inclinometer',
    Cat.sensors,
    Level.school,
    'Инклинометър|Inclinometer',
    'Измерва ъгъла спрямо посоката на тежестта с акселерометър.|It measures the angle to the direction of gravity with an accelerometer.',
    'Уредът е неподвижен; всяко друго ускорение дава грешка.|The device is still; any other acceleration causes an error.',
    src: 'fraden up1:5',
    formula: r'θ = \arctan \frac{a_x}{a_z}',
    tags: 'наклон нивелир акселерометър tilt',
    demos: [
      sc(
        r'''
        θ|истински наклон|true tilt|°|20|-60|60
        a|смущаващо ускорение по наклона|disturbing acceleration along the slope|m/s²|0.5|-5|5''',
        r'''
        a_x|ос x|x axis|m/s²|9.80665 \sin(θ) + a
        a_z|ос z|z axis|m/s²|9.80665 \cos(θ)
        θ_m|измерен ъгъл|measured angle|°|\arctan \frac{a_x}{a_z}
        ε|грешка|error|°|θ_m - θ''',
        draw: (s) {
          const o = Offset(200, 170);
          final a = -s['θ'], u = Offset(cos(a), sin(a)), n = Offset(-u.dy, u.dx);
          s.line(o - u * 130 + n * 30, o + u * 130 + n * 30, C.steel, 4);
          s.poly(
            [
              for (final (x, y) in [(-46.0, -22.0), (46.0, -22.0), (46.0, 26.0), (-46.0, 26.0), (-46.0, -22.0)]) o + u * x + n * y,
            ],
            C.blue,
            w: 3,
          );
          s.arrow(o, o + const Offset(0, 74), C.orange, label: 'g');
          s.arrow(o, o - u * (s['a_x'] * 7), C.green, label: 'aₓ');
          s.line(o + const Offset(-130, 60), o + const Offset(130, 60), C.dim, 1, true);
          vals(s, ['θ_m', 'ε', 'a_x']);
        },
      ),
    ],
  ),
  en(
    'sn.vibration',
    Cat.sensors,
    Level.university,
    'Датчик за вибрации|Vibration sensor',
    'Едно и също трептене може да се опише с преместване, скорост или ускорение. При висока честота ускорението е най-голямо.|The same vibration can be described by displacement, velocity or acceleration. At high frequency acceleration dominates.',
    'Хармонично трептене в работната лента на датчика.|Harmonic vibration within the sensor bandwidth.',
    src: 'fraden up1:15',
    formula: r'a = ω v = ω^2 x',
    tags: 'акселерометър диагностика лагер mm/s RMS пиезо',
    demos: [
      sc(
        r'''
        f|честота|frequency|Hz|50|1|5000|log
        x|амплитуда на преместването|displacement amplitude|µm|50|0.01|1000|log
        S|чувствителност|sensitivity|mV·s²/m|10|0.1|100|log''',
        r'''
        v|амплитуда на скоростта|velocity amplitude|m/s|2 π f x
        v_e|ефективна скорост|RMS velocity|m/s|\frac{v}{\sqrt{2}}|За машини се оценява в mm/s.|Machines are rated in mm/s.
        a|амплитуда на ускорението|acceleration amplitude|m/s²|4 π^2 f^2 x
        U|амплитуда на сигнала|signal amplitude|V|S a''',
        draw: (s) {
          final p = s.t * 3, y = 16 * sin(p);
          s.rect(Rect.fromLTWH(40, 150 + y, 70, 50), C.blue, fill: true, round: 4);
          s.rect(Rect.fromLTWH(62, 134 + y, 26, 16), C.orange, fill: true, round: 2);
          s.poly(
            [for (var i = 0; i <= 12; i++) Offset(75 + (i == 0 || i == 12 ? 0 : (i.isEven ? 12 : -12)), 200 + y + (44 - y) * i / 12)],
            C.steel,
            w: 2,
          );
          s.line(const Offset(30, 244), const Offset(120, 244), C.steel, 3);
          final pl = s.plot(const Rect.fromLTWH(150, 90, 232, 160), 0, 2, -1.1, 1.1);
          pl.fn((t) => sin(2 * pi * t + p), C.blue);
          pl.fn((t) => cos(2 * pi * t + p), C.green);
          pl.fn((t) => -sin(2 * pi * t + p), C.orange);
          s.text('x', const Offset(340, 60), c: C.blue, bold: true);
          s.text('v', const Offset(356, 60), c: C.green, bold: true);
          s.text('a', const Offset(372, 60), c: C.orange, bold: true);
          vals(s, ['v', 'v_e', 'a']);
        },
      ),
    ],
  ),
  en(
    'sn.flow',
    Cat.sensors,
    Level.school,
    'Дебитомер|Flow meter',
    'Потокът върти турбинка и всеки оборот дава няколко импулса. Честотата показва дебита, броят – обема.|The flow turns a small turbine and each turn gives a few pulses. The frequency shows the flow and the count shows the volume.',
    'Линеен обхват над минималния дебит; константата K се калибрира.|Linear above the minimum flow; the constant K is calibrated.',
    limits: _data,
    src: 'fraden',
    formula: r'Q = \frac{f}{K}',
    tags: 'турбинен импулси водомер K-фактор литри в минута',
    demos: [
      sc(
        r'''
        q|дебит|flow rate|L/min|12|1|60
        K|импулси за литър|pulses per litre|1/L|450|10|5000|log
        t|време|time|s|60|1|3600|log
        d|диаметър на тръбата|pipe diameter|mm|15|5|50''',
        r'''
        f|честота на импулсите|pulse frequency|Hz|K q
        N|брой импулси|pulse count||f t
        V|обем|volume|m³|q t
        v|скорост на водата|water speed|m/s|\frac{4 q}{π d^2}''',
        draw: (s) {
          s.line(const Offset(20, 120), const Offset(380, 120), C.steel, 4);
          s.line(const Offset(20, 220), const Offset(380, 220), C.steel, 4);
          final v = clamp01(s['q'] * 1e3 / 1) * 120 + 20;
          for (var i = 0; i < 26; i++) {
            s.circle(Offset(20 + (rnd(i) * 360 + s.t * v) % 360, 130 + 80 * rnd(i, 2)), 2.6, C.blue, fill: true);
          }
          const o = Offset(200, 170);
          final a = s.t * v * .05;
          for (var i = 0; i < 4; i++) {
            s.line(o, o + Offset(cos(a + i * pi / 2), sin(a + i * pi / 2)) * 40, C.orange, 7);
          }
          final hit = (a % (pi / 2)) < .4;
          s.rect(const Rect.fromLTRB(186, 96, 214, 116), hit ? C.green : C.dim, fill: true, round: 3);
          s.mid(tr('импулс', 'pulse'), const Offset(200, 84), size: 11, c: hit ? C.green : C.dim);
          vals(s, ['f', 'V', 'v']);
        },
      ),
    ],
  ),
  en(
    'sn.strain',
    Cat.sensors,
    Level.university,
    'Тензорезистор|Strain gauge',
    'Тънка фолиева решетка се разтяга заедно с детайла и съпротивлението ѝ леко расте. Мостът прави промяната видима.|A thin foil grid stretches with the part and its resistance rises slightly. A bridge makes the change visible.',
    'Малки деформации; ΔR/R = GF·ε. Температурата се компенсира с втори датчик.|Small strain; ΔR/R = GF·ε. A second gauge compensates temperature.',
    src: 'fraden',
    formula: r'\frac{ΔR}{R} = k ε,  U_m ≈ \frac{U k ε}{4}',
    tags: 'деформация мост на Уитстън GF микрострейн',
    demos: [
      dc(
        'Четвърт мост',
        'Quarter bridge',
        () => net(
          '''
          U vdc 2,10,1 a 0 ; U=5
          R1 resistor 9,6,1 a p ; R=120 Rθ=1
          RT resistor 9,14,1 p 0 ; R=120.24 Rθ=1
          R3 resistor 17,6,1 a n ; R=120 Rθ=1
          R4 resistor 17,14,1 n 0 ; R=120 Rθ=1
          PV1 voltmeter 13,10 p n''',
          rails: const {'a': 2, '0': 18},
        ),
        knobs: const ['RT.R', 'U.U'],
        steps: (c) {
          final d = c.p('RT', 'R') / 120 - 1, u = c.dcAt('PV1').u;
          return [
            say('Деформация при k = 2', 'Strain for k = 2', r'ε = \frac{ΔR}{k R}', '${fmt(d / 2 * 1e6, 3)} · 10⁻⁶', '${fmt(d / 2 * 1e6, 3)} · 10⁻⁶'),
            if (d.abs() < .02)
              cmp(
                'Напрежение на моста',
                'Bridge voltage',
                r'U_m ≈ \frac{U ΔR}{4 R}',
                'V',
                c.p('U', 'U') * d / 4 / (1 + d / 2),
                u,
                tol: .002,
                nbg: 'Сигналът е много малък и се усилва с инструментален усилвател.',
                nen: 'The signal is tiny and needs an instrumentation amplifier.',
              )
            else
              _q('Напрежение на моста', 'Bridge voltage', null, u, 'V'),
          ];
        },
      ),
      sc(
        r'''
        F|сила|force|kN|5|0|50
        A|сечение|cross-section|mm²|100|5|2000|log
        E|модул на Юнг|Young’s modulus|GPa|200|1|400|log
        k|тензочувствителност|gauge factor||2|1.8|4
        U|захранване на моста|bridge supply|V|5|1|12''',
        r'''
        ε|деформация|strain||\frac{F}{A E}
        δ|относителна промяна ΔR/R|relative change ΔR/R||k ε
        U_m|изход на четвърт мост|quarter-bridge output|V|\frac{U δ}{4 + 2 δ}''',
        title: 'От сила до напрежение|From force to voltage',
        x: 'F',
        y: 'U_m',
      ),
    ],
  ),
  en(
    'sn.loadcell',
    Cat.sensors,
    Level.school,
    'Датчик за сила (тензоклетка)|Load cell',
    'Метално тяло с четири тензорезистора. Натоварването го огъва и мостът дава напрежение, пропорционално на силата.|A metal body with four strain gauges. The load bends it and the bridge gives a voltage proportional to the force.',
    'Калибровка с известна маса; измерва се сила, а масата е m = F/g.|Calibrated with a known mass; it measures force and mass is m = F/g.',
    limits: _data,
    src: 'fraden',
    formula: r'U_o = S U \frac{F}{F_n}',
    tags: 'кантар тегло HX711 mV/V везна',
    demos: [
      sc(
        r'''
        m|маса върху кантара|mass on the scale|kg|2|0|50
        M|номинален обхват|rated capacity|kg|50|1|1000|log
        S|чувствителност|sensitivity|mV/V|2|0.5|3
        U|захранване|excitation|V|5|2.5|12
        n|битове на преобразувателя|converter bits||24|10|24|int
        G|усилване|gain||128|1|128|log''',
        r'''
        F|сила|force|N|9.80665 m
        U_o|изходно напрежение|output voltage|V|S U \frac{m}{M}
        Δm|най-малка стъпка (идеално)|smallest step (ideal)|kg|\frac{M}{S G 2^n}|Реалната граница е шумът, а не битовете.|The real limit is noise, not bits.''',
        draw: (s) {
          final b = 22 * clamp01(s['m'] / s['M']);
          s.rect(const Rect.fromLTRB(60, 150, 90, 240), C.steel, fill: true);
          s.poly([for (var i = 0; i <= 20; i++) Offset(90 + 11.0 * i, 170 + b * sq(i / 20))], C.blue, w: 16);
          for (final x in [130.0, 160.0]) {
            s.rect(Rect.fromLTWH(x, 162 + b * sq((x - 90) / 220) - 4, 20, 8), C.orange, fill: true, round: 2);
          }
          final h = 14 + 34 * sqrt(clamp01(s['m'] / s['M']));
          s.rect(Rect.fromLTRB(276, 160 + b - h, 324, 160 + b), C.violet, fill: true, round: 4);
          s.arrow(Offset(300, 190 + b), Offset(300, 210 + b + 24 * clamp01(s['m'] / s['M'])), C.red, label: 'F');
          vals(s, ['F', 'U_o', 'Δm']);
        },
      ),
    ],
  ),
  en(
    'sn.bolometer',
    Cat.sensors,
    Level.advanced,
    'Болометър|Bolometer',
    'Погълнатото лъчение загрява малко тяло и съпротивлението му се променя. Така се мери топлинно лъчение без видима светлина.|Absorbed radiation warms a tiny body and changes its resistance. It measures thermal radiation without visible light.',
    'Малки промени на температурата; поглъщането зависи от дължината на вълната.|Small temperature changes; absorption depends on wavelength.',
    src: 'fraden',
    formula: r'ΔT = \frac{η P}{G \sqrt{1 + (ω τ)^2}}',
    tags: 'инфрачервена камера микроболометър лъчиста мощност',
    demos: [
      sc(
        r'''
        P|попадаща мощност|incident power|nW|50|0.1|10000|log
        η|поглъщане|absorption||0.8|0.1|1
        G|топлопроводимост на опората|support thermal conductance|µW/K|0.1|0.01|100|log
        C|топлинен капацитет|heat capacity|nJ/K|1|0.1|100|log
        f|честота на промените|modulation frequency|Hz|10|0.1|1000|log
        α|температурен коефициент|temperature coefficient|1/K|-0.02|-0.05|0.005
        U|напрежение върху датчика|bias voltage|V|2|0.1|10''',
        r'''
        τ|времеконстанта|time constant|s|\frac{C}{G}
        ΔT|затопляне|warming|K|\frac{η P}{G \sqrt{1 + (2 π f τ)^2}}
        ΔU|промяна на напрежението|voltage change|V|\frac{U α ΔT}{2}|При делител с равен резистор.|With an equal divider resistor.''',
        x: 'f',
        y: 'ΔT',
      ),
    ],
  ),
  en(
    'sn.magnetometer',
    Cat.sensors,
    Level.university,
    'Магнитометър|Magnetometer',
    'Мери полето по три оси. Хоризонталната част показва посоката на север.|It measures the field on three axes. The horizontal part shows where north is.',
    'Уредът е хоризонтален; желязото наблизо добавя постоянно отместване.|The device is level; nearby iron adds a constant offset.',
    limits: 'При наклон е нужна компенсация с акселерометър. Магнитният север се различава от географския.|When tilted it needs accelerometer compensation. Magnetic north differs from true north.',
    src: 'fraden up2:11',
    formula: r'\tan ψ = \frac{-B_y}{B_x}',
    tags: 'компас азимут три оси калибриране hard iron',
    demos: [
      sc(
        r'''
        ψ|истински азимут|true heading|°|40|0|360
        B|поле на Земята|Earth’s field|µT|48|25|65
        I|наклонение|inclination|°|63|0|80
        b_x|отместване от желязо по x|iron offset, x|µT|0|-20|20
        b_y|отместване от желязо по y|iron offset, y|µT|0|-20|20''',
        r'''
        B_h|хоризонтална част|horizontal part|T|B \cos(I)
        B_x|ос x|x axis|T|B_h \cos(ψ) + b_x
        B_y|ос y|y axis|T|-B_h \sin(ψ) + b_y
        #Азимут|Heading|\tan ψ_m = \frac{-B_y}{B_x}|Четвъртината се избира по знаците на B_x и B_y.|The quadrant follows the signs of B_x and B_y.
        ψ_m|показание|reading|°|=''',
        fn: {'ψ_m': (v) => atan2(-v['B_y'], v['B_x']) % (2 * pi)},
        draw: (s) {
          const o = Offset(130, 172);
          s.circle(o, 78, C.steel, w: 2);
          for (final (i, n) in ['N', 'E', 'S', 'W'].indexed) {
            s.mid(n, o + Offset(sin(i * pi / 2), -cos(i * pi / 2)) * 92, c: i == 0 ? C.red : C.dim, bold: true);
          }
          final a = s['ψ_m'], t = s['ψ'];
          s.line(o, o + Offset(sin(t), -cos(t)) * 70, C.dim, 2, true);
          s.arrow(o, o + Offset(sin(a), -cos(a)) * 66, C.yellow, w: 4);
          const q = Offset(310, 172);
          final k = 44 / max(1e-9, s['B_h'] + max(s['b_x'].abs(), s['b_y'].abs()));
          s.line(q - const Offset(60, 0), q + const Offset(60, 0), C.line);
          s.line(q - const Offset(0, 60), q + const Offset(0, 60), C.line);
          s.circle(q + Offset(s['b_x'], -s['b_y']) * k, s['B_h'] * k, C.teal);
          s.circle(q + Offset(s['B_x'], -s['B_y']) * k, 5, C.yellow, fill: true);
          s.text('B_x, B_y', const Offset(282, 238), size: 11, c: C.teal);
          vals(s, ['ψ_m', 'B_x', 'B_y']);
        },
      ),
    ],
  ),
  en(
    'sn.image',
    Cat.sensors,
    Level.university,
    'Датчик за изображение|Image sensor',
    'Милиони фотодиоди събират електрони, докато трае снимката. Броят им дава яркостта на всеки пиксел.|Millions of photodiodes collect electrons during the exposure. Their number gives each pixel’s brightness.',
    'Един пиксел; монохроматична светлина; четене след експозицията.|One pixel; monochromatic light; read-out after exposure.',
    limits: _data,
    src: 'fraden hecht',
    formula: r'S = \frac{n}{\sqrt{n + σ^2}}',
    tags: 'CMOS камера пиксел шум експозиция насищане CCD',
    demos: [
      sc(
        r'''
        E|облъченост|irradiance|mW/m²|10|0.001|10000|log
        λ|дължина на вълната|wavelength|nm|550|400|950
        a|страна на пиксела|pixel size|µm|3|0.8|10
        t|експозиция|exposure|ms|10|0.01|1000|log
        q|квантова ефективност|quantum efficiency||0.6|0.05|0.95
        W|капацитет на пиксела (електрони)|full well (electrons)||10000|1000|100000|log
        σ|шум при четене (електрони)|read noise (electrons)||2|0.5|30|log''',
        r'''
        n_0|събрани без ограничение|collected without limit||\frac{q E a^2 t λ}{h c}
        n|електрони в пиксела|electrons in the pixel||\frac{n_0 + W - ¦n_0 - W¦}{2}
        S|сигнал/шум|signal-to-noise||\frac{n}{\sqrt{n + σ^2}}
        D|динамичен обхват (dB)|dynamic range (dB)||20 \lg \frac{W}{σ}''',
        draw: (s) {
          final f = clamp01(s['n'] / s['W']), rel = 1 / max(1, s['S']);
          for (var i = 0; i < 12; i++) {
            for (var j = 0; j < 9; j++) {
              final sh = .25 + .75 * exp(-(sq((i - 6) / 3.5) + sq((j - 4) / 2.6)));
              final v = clamp01(f * sh + (rnd(i * 9 + j, (s.t * 6).floor()) - .5) * 2.4 * rel * sqrt(max(f * sh, .02)));
              s.rect(Rect.fromLTWH(40 + 15.0 * i, 104 + 15.0 * j, 14, 14), Color.lerp(const Color(0xFF05080C), C.text, v)!, fill: true);
            }
          }
          s.rect(const Rect.fromLTRB(276, 104, 340, 238), C.steel, w: 2);
          s.rect(Rect.fromLTRB(278, 236 - 130 * f, 338, 236), f >= 1 ? C.red : C.teal, fill: true);
          s.mid(
            f >= 1 ? tr('прелял – бяло', 'saturated – white') : '${fmt(100 * f, 3)} %',
            const Offset(308, 252),
            size: 11,
            c: f >= 1 ? C.red : C.dim,
          );
          vals(s, ['n', 'S', 'D']);
        },
      ),
    ],
  ),
  en(
    'sn.proximity',
    Cat.sensors,
    Level.school,
    'Датчик за близост|Proximity sensor',
    'Индуктивният усеща само метал, капацитивният – почти всичко. И двата превключват без допир.|The inductive type senses only metal, the capacitive type nearly anything. Both switch without contact.',
    'Разстоянието зависи от материала; има хистерезис.|The distance depends on the material; there is hysteresis.',
    limits: _data,
    src: 'fraden',
    formula: r's = k s_n',
    tags: 'индуктивен капацитивен безконтактен метал превключване',
    demos: [
      sc(
        r'''
        s_n|номинално разстояние|rated distance|mm|8|1|50|log
        k|множител на материала|material factor||0.4|0.05|1
        x|разстояние до предмета|object distance|mm|3|0|50
        h|хистерезис|hysteresis||0.1|0.02|0.2''',
        r'''
        s_1|включване|switch-on distance|m|k s_n|Индуктивен: стомана 1; алуминий около 0,4; пластмаса 0. Капацитивен: вода 1; пластмаса около 0,3.|Inductive: steel 1; aluminium about 0.4; plastic 0. Capacitive: water 1; plastic about 0.3.
        s_2|изключване|switch-off distance|m|s_1 (1 + h)''',
        draw: (s) {
          const k = 5000.0;
          final on = s['x'] < s['s_1'], x = 110 + min(260.0, s['x'] * k);
          s.rect(const Rect.fromLTRB(30, 130, 110, 200), C.steel, w: 3, round: 6);
          s.circle(const Offset(50, 146), 6, on ? C.yellow : C.dim, fill: true);
          for (var i = 0; i < 4; i++) {
            final r = 14 + s['s_1'] * k * (.35 + .22 * i) + 3 * sin(s.t * 4 - i);
            s.poly(
              [for (var a = -8; a <= 8; a++) Offset(110 + r * cos(a * .11), 165 + r * sin(a * .11))],
              C.blue.withValues(alpha: .8 - .17 * i),
              w: 2,
            );
          }
          s.rect(Rect.fromLTRB(x, 126, x + 18, 204), C.orange, fill: true);
          for (final (d, c) in [(s['s_1'], C.green), (s['s_2'], C.red)]) {
            if (d * k < 270) s.line(Offset(110 + d * k, 112), Offset(110 + d * k, 218), c, 1.5, true);
          }
          s.mid(on ? tr('засечен', 'detected') : tr('няма предмет', 'no object'), const Offset(200, 244), c: on ? C.green : C.dim, bold: true);
          vals(s, ['s_1', 's_2']);
        },
      ),
    ],
  ),
  en(
    'sn.level',
    Cat.sensors,
    Level.school,
    'Датчик за ниво|Level sensor',
    'Височината на течността се мери по различни начини: с налягане на дъното, с ултразвук отгоре или с капацитет.|Liquid height can be measured in different ways: pressure at the bottom, ultrasound from above or capacitance.',
    'Всеки метод има свои условия: плътност, температура на въздуха, вид на течността.|Each method has its conditions: density, air temperature, kind of liquid.',
    src: 'fraden cp:11',
    formula: r'h = \frac{p}{ρ g} = H - \frac{c t}{2}',
    tags: 'хидростатично ултразвук поплавък резервоар капацитивен',
    demos: [
      sc(
        r'''
        h|ниво|level|m|1.2|0|2
        H|височина на датчика|sensor height|m|2.5|2.2|5
        ρ|плътност|density|kg/m³|1000|600|1400
        C_0|капацитет на празната сонда|empty probe capacitance|pF/m|100|20|300
        ε|относителна проницаемост|relative permittivity||80|2|80''',
        r'''
        p|налягане на дъното|bottom pressure|Pa|ρ · 9.80665 h
        t|време на ултразвука|ultrasound time|s|\frac{2 (H - h)}{343}
        C|капацитет на сондата|probe capacitance|F|C_0 (H + (ε - 1) h)''',
        draw: (s) {
          const b = 246.0, k = 58.0;
          s.poly([const Offset(110, 90), const Offset(110, b), const Offset(290, b), const Offset(290, 90)], C.steel, w: 3);
          final y = b - s['h'] * k, top = max(b - s['H'] * k, 84.0);
          s.rect(Rect.fromLTRB(112, y, 288, b - 2), C.blue.withValues(alpha: .45), fill: true);
          s.poly([for (var x = 112.0; x <= 288; x += 4) Offset(x, y + 2 * sin(x * .12 + 3 * s.t))], C.blue, w: 2);
          s.rect(Rect.fromLTRB(186, top - 10, 214, top), C.orange, fill: true, round: 2);
          final q = s.t * .8 % 2, d = q < 1 ? q : 2 - q, yy = top + (y - top) * d;
          for (var i = 0; i < 3; i++) {
            s.poly(
              [for (var a = -5; a <= 5; a++) Offset(200 + a * 5.0, yy - 5.0 * i - a * a * .3 * (q < 1 ? 1 : -1))],
              C.orange.withValues(alpha: 1 - .3 * i),
              w: 2,
            );
          }
          s.circle(const Offset(280, b - 10), 6, C.green, fill: true);
          vals(s, ['p', 't', 'C']);
        },
      ),
    ],
  ),
  en(
    'sn.current',
    Cat.sensors,
    Level.university,
    'Датчик за ток|Current sensor',
    'Шунтът мери пада върху малък резистор. Датчикът на Хол мери магнитното поле и е изолиран.|A shunt measures the drop across a small resistor. A Hall sensor measures the magnetic field and is isolated.',
    'Токовият трансформатор работи само с променлив ток; Хол и шунтът – и с постоянен.|A current transformer works only with AC; Hall and shunt also with DC.',
    limits: _data,
    src: 'fraden aoe:9',
    formula: r'U_s = I R_s,  U_H = U_0 + S I',
    tags: 'шунт Хол ACS712 изолация измерване на ток',
    demos: [
      sc(
        r'''
        I|измерван ток|measured current|A|10|-30|30
        R_s|шунт|shunt|mΩ|1|0.05|100|log
        S|чувствителност на Хол|Hall sensitivity|mV/A|66|10|200
        U_0|изход при нулев ток|zero-current output|V|2.5|1.5|2.6
        u|грешка на нулата|offset error|mV|10|0|50''',
        r'''
        U_s|напрежение на шунта|shunt voltage|V|I R_s
        P_s|загуба в шунта|shunt loss|W|I^2 R_s
        U_H|изход на Хол|Hall output|V|U_0 + S I
        δ|грешка от нулата на Хол|Hall offset error|A|\frac{u}{S}''',
        x: 'I',
        y: 'U_H',
      ),
    ],
  ),
  en(
    'sn.ph',
    Cat.sensors,
    Level.university,
    'Датчик за pH|pH sensor',
    'Стъклен електрод създава напрежение, което зависи от киселинността. При 25 °C то се мени с 59,16 mV за единица pH.|A glass electrode creates a voltage that depends on acidity. At 25 °C it changes by 59.16 mV per pH unit.',
    'Идеален електрод; нула при pH 7; знакът зависи от свързването. Нужна е калибровка с буфери.|Ideal electrode; zero at pH 7; the sign depends on the wiring. Buffer calibration is needed.',
    limits: 'Източникът е с огромно съпротивление – нужен е вход над 10¹² Ω.|The source resistance is huge – an input above 10¹² Ω is needed.',
    src: 'ch:14 fraden',
    formula: r'U = \frac{R T \ln 10}{e N_A} (7 - \v{pH})',
    tags: 'Нернст стъклен електрод киселинност калибриране',
    demos: [
      sc(
        r'''
        p|pH на разтвора|solution pH||4|0|14
        T|температура|temperature|K|298.15|273.15|353.15
        k|ефективност на електрода|electrode efficiency||0.98|0.8|1''',
        r'''
        s|наклон за единица pH|slope per pH unit|V|k \frac{R T \ln 10}{e N_A}
        U|напрежение|voltage|V|s (7 - p)
        c|концентрация на H⁺ (mol/L)|H⁺ concentration (mol/L)||10^{-p}''',
        draw: (s) {
          final c = Color.lerp(
            Color.lerp(C.red, C.yellow, clamp01(s['p'] / 5))!,
            Color.lerp(C.green, C.violet, clamp01((s['p'] - 7) / 6))!,
            clamp01((s['p'] - 5) / 2),
          )!;
          s.poly(const [Offset(70, 120), Offset(70, 246), Offset(190, 246), Offset(190, 120)], C.steel, w: 3);
          s.rect(const Rect.fromLTRB(72, 160, 188, 244), c.withValues(alpha: .5), fill: true);
          s.rect(const Rect.fromLTRB(120, 90, 140, 210), C.text.withValues(alpha: .25), fill: true, round: 6);
          s.circle(const Offset(130, 212), 14, C.text.withValues(alpha: .6), w: 2);
          final n = (s['p'] < 7 ? 22 * clamp01((7 - s['p']) / 6) : 2).round();
          for (var i = 0; i < n; i++) {
            s.mid('H⁺', Offset(82 + 98 * ((rnd(i) + .03 * sin(s.t + i)) % 1), 170 + 66 * rnd(i, 2)), size: 9, c: C.text);
          }
          final pl = s.plot(const Rect.fromLTWH(236, 100, 146, 150), 0, 14, -450, 450, x: 'pH', y: 'U, mV');
          pl.fn((x) => s['s'] * (7 - x) * 1e3, C.teal);
          pl.dot(s['p'], s['U'] * 1e3, C.yellow, guides: true);
          vals(s, ['s', 'U', 'c']);
        },
      ),
    ],
  ),
  en(
    'sn.pulse',
    Cat.sensors,
    Level.school,
    'Биометричен датчик|Biometric sensor',
    'Светлина минава през пръста и отслабва с всеки удар на сърцето. От ритъма на промяната се намира пулсът.|Light passes through a finger and weakens with each heartbeat. The rhythm of the change gives the pulse.',
    'Показан е само принципът на PPG. Отпечатъкът се чете с друг вид датчик – матрица от капацитети.|Only the PPG principle is shown. Fingerprints use another kind of sensor – a matrix of capacitors.',
    limits: 'Не е медицински уред и не разпознава хора.|Not a medical device and it does not identify people.',
    src: 'fraden',
    formula: r'f = \frac{1}{T}',
    tags: 'пулс PPG фотоплетизмография оптичен отпечатък',
    demos: [
      sc(
        r'''
        n|удари в минута|beats per minute||72|40|200
        P_0|среден сигнал|mean signal|µA|2|0.1|20|log
        m|пулсираща част|pulsating part|10⁻³|10|0.5|50|log
        f_s|отчети за секунда|samples per second|Hz|100|10|1000|log''',
        r'''
        T|период|period|s|\frac{60}{n}
        i|размах на полезния сигнал|useful signal swing|A|m P_0
        k|отчети за един удар|samples per beat||f_s T''',
        draw: (s) {
          final T = s['T'], x0 = s.t;
          double w(double t) {
            final x = t / T % 1;
            return exp(-sq((x - .22) / .1)) + .38 * exp(-sq((x - .5) / .12));
          }

          final pl = s.plot(const Rect.fromLTWH(40, 150, 340, 104), 0, 5, -.1, 1.3, x: 't, s');
          pl.fn((t) => w(t + x0), C.red, n: 500);
          final b = w(x0 + 5);
          s.rect(const Rect.fromLTRB(150, 76, 250, 112), const Color(0xFFE8B79A), fill: true, round: 18);
          s.glow(const Offset(200, 94), 16 + 16 * b, C.red);
          s.rect(const Rect.fromLTRB(190, 60, 210, 72), C.green, fill: true, round: 2);
          s.rect(const Rect.fromLTRB(190, 116, 210, 128), C.blue, fill: true, round: 2);
          vals(s, ['T', 'i', 'k']);
        },
      ),
    ],
  ),
  en(
    'cn.terminal',
    Cat.wiring,
    Level.school,
    'Клеморед|Terminal block',
    'Съединява проводници с винт. Добре затегнатият контакт почти не пречи, разхлабеният се нагрява.|It joins wires with a screw. A tight contact hardly matters, a loose one heats up.',
    'Идеалният клеморед е просто общ възел; реалният добавя малко съпротивление.|An ideal terminal block is just a common node; a real one adds a small resistance.',
    src: 'iec60228',
    formula: r'P = I^2 R_c',
    tags: 'клема винтова връзка контактно съпротивление нагряване',
    demos: [
      dc(
        'Разхлабен контакт',
        'A loose contact',
        () => loop(Ser([r('RC', 1), r('R1', 22)]), p: const {'U': 230}),
        knobs: const ['RC.R', 'R1.R'],
        steps: (c) {
          final i = c.p('U', 'U') / (c.p('RC', 'R') + c.p('R1', 'R'));
          return [
            cmp('Ток', 'Current', r'I = \frac{U}{R_C + R_1}', 'A', i, c.dcAt('R1').cur.abs(), tol: .001),
            cmp(
              'Топлина в контакта',
              'Heat in the contact',
              r'P = I^2 R_C',
              'W',
              i * i * c.p('RC', 'R'),
              c.dcAt('RC').power.abs(),
              tol: .001,
              nbg: 'Здрав контакт е около 1 mΩ и отделя хиляди пъти по-малко.',
              nen: 'A sound contact is about 1 mΩ and gives thousands of times less.',
            ),
          ];
        },
      ),
    ],
  ),
  en(
    'cn.usb',
    Cat.wiring,
    Level.university,
    'USB съединител|USB connector',
    'Формата на конектора не определя мощността. При Type-C резистори на линията CC показват колко ток може да се вземе.|The connector shape does not set the power. In Type-C, resistors on the CC line tell how much current may be drawn.',
    'Консуматорът поставя 5,1 kΩ към маса; източникът обявява тока чрез R_p.|The sink puts 5.1 kΩ to ground; the source advertises the current through R_p.',
    limits: 'Над 5 V се преминава само след договаряне по протокола USB PD.|More than 5 V is used only after negotiation over USB PD.',
    src: 'usbc',
    formula: r'U_{CC} = U \frac{R_d}{R_p + R_d}',
    tags: 'Type-C CC PD захранване данни D+ D−',
    demos: [
      dc(
        'Обявяване на тока по CC',
        'Advertising current on CC',
        () => net(
          '''
          U vdc 2,9,1 a 0 ; U=5
          RP resistor 8,6,1 a cc ; R=22000
          RD resistor 8,13,1 cc 0 ; R=5100
          PV1 voltmeter 14,13,1 cc 0''',
          rails: const {'a': 2, '0': 17},
        ),
        knobs: const ['RP.R', 'RD.R'],
        steps: (c) {
          final u = c.dcAt('PV1').u,
              i = u < .2
                  ? tr('няма връзка', 'no connection')
                  : u < .66
                  ? tr('500 / 900 mA (стандартно)', '500 / 900 mA (default)')
                  : u < 1.23
                  ? '1,5 A'
                  : u < 2.18
                  ? '3 A'
                  : tr('не е свързан консуматор', 'no sink attached');
          return [
            cmp(
              'Напрежение на CC',
              'CC voltage',
              r'U_{CC} = U \frac{R_d}{R_p + R_d}',
              'V',
              c.p('U', 'U') * c.p('RD', 'R') / (c.p('RD', 'R') + c.p('RP', 'R')),
              u,
              tol: .001,
            ),
            say('Разрешен ток', 'Allowed current', null, i, i),
            say('R_p към 5 V: 56 kΩ – стандартно, 22 kΩ – 1,5 A, 10 kΩ – 3 A', 'R_p to 5 V: 56 kΩ – default, 22 kΩ – 1.5 A, 10 kΩ – 3 A'),
          ];
        },
      ),
    ],
  ),
  en(
    'cn.dsub',
    Cat.wiring,
    Level.school,
    'D-Sub съединител|D-Sub connector',
    'Семейство съединители с корпус като буквата D. Броят изводи е различен: DE-9, DA-15, DB-25 и други.|A family of connectors with a D-shaped shell. The pin count varies: DE-9, DA-15, DB-25 and more.',
    'Деветизводният е DE-9; буквата показва размера на корпуса.|The nine-pin one is DE-9; the letter gives the shell size.',
    src: 'aoe:14',
    formula: r'U_{TX} = ±(3 … 15) \t{ V}',
    tags: 'DE-9 RS-232 сериен порт VGA изводи',
    demos: [
      sc(
        r'''
        n|избран извод на DE-9|selected DE-9 pin||3|1|9|int
        U|напрежение на линията RS-232|RS-232 line voltage|V|-9|-15|15''',
        r'''
        #Предназначение при RS-232 (компютър)|Role in RS-232 (computer side)||1 DCD, 2 RXD, 3 TXD, 4 DTR, 5 GND, 6 DSR, 7 RTS, 8 CTS, 9 RI|1 DCD, 2 RXD, 3 TXD, 4 DTR, 5 GND, 6 DSR, 7 RTS, 8 CTS, 9 RI
        m|запас до прага от 3 V|margin to the 3 V threshold|V|¦U¦ - 3|Отрицателно напрежение е логическа 1. Под 3 V нивото е неопределено.|Negative voltage is logic 1. Below 3 V the level is undefined.''',
        draw: (s) {
          const f = ['DCD', 'RXD', 'TXD', 'DTR', 'GND', 'DSR', 'RTS', 'CTS', 'RI'];
          s.poly(const [Offset(80, 112), Offset(320, 112), Offset(296, 206), Offset(104, 206), Offset(80, 112)], C.steel, w: 4);
          final n = s['n'].round();
          for (var i = 0; i < 9; i++) {
            final o = i < 5 ? Offset(112 + 44.0 * i, 142) : Offset(134 + 44.0 * (i - 5), 178), on = i + 1 == n;
            if (on) s.glow(o, 22, C.yellow);
            s.circle(o, 8, on ? C.yellow : C.dim, fill: true);
            s.mid('${i + 1}', o + const Offset(0, 16), size: 9.5, c: on ? C.yellow : C.dim);
          }
          s.mid('$n · ${f[n - 1]}', const Offset(200, 236), size: 16, c: C.yellow, bold: true);
          vals(s, ['m']);
          s.text(
            s['m'] < 0 ? tr('неопределено ниво', 'undefined level') : (s['U'] < 0 ? tr('логическа 1', 'logic 1') : tr('логическа 0', 'logic 0')),
            const Offset(390, 14),
            align: 1,
            c: s['m'] < 0 ? C.red : C.green,
          );
        },
      ),
    ],
  ),
  en(
    'cn.trs',
    Cat.wiring,
    Level.school,
    'Аудио жак TS/TRS|TS/TRS audio jack',
    'TS има два контакта, TRS – три. Трите могат да носят стерео или един балансиран сигнал.|TS has two contacts, TRS three. The three can carry stereo or one balanced signal.',
    'При балансирана връзка смущението е еднакво в двата проводника и се изважда.|In a balanced link the noise is equal in both wires and is subtracted.',
    src: 'aoe',
    formula: r'U_o = (s + n) - (-s + n) = 2 s',
    tags: 'jack балансиран стерео 6,3 mm 3,5 mm tip ring sleeve CMRR',
    demos: [
      sc(
        r'''
        s|амплитуда на сигнала|signal amplitude|mV|100|1|1000|log
        n|амплитуда на смущението|noise amplitude|mV|60|0|1000
        C|потискане на синфазно (dB)|common-mode rejection (dB)||60|10|100''',
        r'''
        k_1|сигнал/шум при TS (небалансиран)|SNR with TS (unbalanced)||\frac{s}{n}
        U_o|полезен изход при балансиран|useful balanced output|V|2 s
        r|останало смущение при балансиран|residual balanced noise|V|\frac{n}{10^{\frac{C}{20}}}''',
        draw: (s) {
          for (final (x0, x1, c, n) in [(60.0, 160.0, C.steel, 'S'), (166.0, 200.0, C.orange, 'R'), (206.0, 240.0, C.yellow, 'T')]) {
            s.rect(Rect.fromLTRB(x0, 62, x1, 84), c, fill: true, round: 3);
            s.mid(n, Offset((x0 + x1) / 2, 98), c: c, bold: true, size: 12);
          }
          final m = max(1e-9, s['s'] * 2 + s['n']) * 1.05;
          double a(double t) => s['s'] * sin(2 * pi * t);
          double z(double t) => s['n'] * sin(2 * pi * 7.3 * t + 1);
          final p = s.t * .2;
          final p1 = s.plot(const Rect.fromLTWH(50, 124, 330, 58), 0, 3, -m, m, y: 'TS');
          p1.fn((t) => a(t + p) + z(t + p), C.red, n: 500);
          final p2 = s.plot(const Rect.fromLTWH(50, 204, 330, 58), 0, 3, -m, m, y: tr('TRS балансиран', 'TRS balanced'));
          p2.fn((t) => 2 * a(t + p) + z(t + p) * s['r'] / max(1e-12, s['n']), C.green, n: 500);
          s.text('r = ${fq(s['r'], 'V', 3)}', const Offset(390, 14), align: 1, c: C.green);
          s.text('U_o = ${fq(s['U_o'], 'V', 3)}', const Offset(390, 32), align: 1, c: C.green);
        },
      ),
    ],
  ),
  en(
    'cn.rfcoax',
    Cat.wiring,
    Level.university,
    'Коаксиален ВЧ съединител|Coaxial RF connector',
    'Размерите и диелектрикът му пазят същия вълнов импеданс като кабела: 50 Ω или 75 Ω. Това не е съпротивление, което се мери с омметър.|Its dimensions and dielectric keep the cable’s characteristic impedance: 50 Ω or 75 Ω. This is not a resistance an ohmmeter can measure.',
    'TEM вълна под граничната честота за по-високи типове.|TEM wave below the cut-off of higher modes.',
    src: 'pozar',
    formula: r'Z_0 = \frac{1}{2 π} \sqrt{\frac{μ_0}{ε_0 ε_r}} \ln \frac{D}{d}',
    tags: 'BNC SMA N конектор 50 75 ома отражение',
    demos: [
      sc(
        r'''
        D|вътрешен диаметър на екрана|shield inner diameter|mm|4.1|1|20
        d|диаметър на централния извод|centre pin diameter|mm|1.27|0.3|6
        ε_r|относителна проницаемост|relative permittivity||2.05|1|4
        Z_L|импеданс на другия кабел|impedance of the other cable|Ω|75|25|150''',
        r'''
        Z_0|вълнов импеданс|characteristic impedance|Ω|\frac{1}{2 π} \sqrt{\frac{μ_0}{ε_0 ε_r}} \ln \frac{D}{d}
        Γ|коефициент на отражение|reflection coefficient||\frac{Z_L - Z_0}{Z_L + Z_0}
        p|отразена мощност|reflected power||Γ^2''',
        draw: (s) {
          const o = Offset(110, 170);
          final k = 68 / s['D'];
          s.circle(o, 74, C.steel, w: 10);
          s.circle(o, 66, C.blue.withValues(alpha: .2), fill: true);
          s.circle(o, s['d'] * k, C.orange, fill: true);
          s.line(const Offset(220, 170), const Offset(380, 170), C.steel, 3);
          s.line(const Offset(300, 130), const Offset(300, 210), C.dim, 1.5, true);
          s.mid('Z₀', const Offset(260, 194), c: C.orange);
          s.mid('Z_L', const Offset(342, 194), c: C.teal);
          final x = s.t * .5 % 1, g = s['Γ'].abs();
          double b(double c, double y) => 26 * y * exp(-sq(c / 11));
          s.poly(
            [
              for (var q = 220.0; q <= 380; q += 2)
                Offset(q, 168 - (x < .5 ? b(q - 220 - 160 * x, 1) : (q > 300 ? b(q - 300 - 160 * (x - .5), 1 - g) : b(q - 300 + 160 * (x - .5), g)))),
            ],
            C.yellow,
            w: 2.5,
          );
          vals(s, ['Z_0', 'Γ', 'p']);
        },
      ),
    ],
  ),
  en(
    'cn.pinheader',
    Cat.wiring,
    Level.school,
    'Щифтова рейка|Pin header',
    'Редица изводи със стъпка 2,54 mm. За по-голям ток се използват няколко извода паралелно.|A row of pins at 2.54 mm pitch. For more current several pins are used in parallel.',
    'Идеално токът се дели поравно между изводите.|Ideally the current divides equally between the pins.',
    limits: _data,
    src: 'aoe:1',
    formula: r'ΔU = \frac{2 I R_c}{n}',
    tags: 'пин хедър стъпка Arduino платка паралелни изводи',
    demos: [
      sc(
        r'''
        I|общ ток|total current|A|3|0.01|20|log
        n|изводи за всеки полюс|pins per pole||2|1|10|int
        R_c|съпротивление на контакт|contact resistance|mΩ|20|2|100|log
        U|захранване|supply|V|5|1.8|24''',
        r'''
        i|ток на извод|current per pin|A|\frac{I}{n}|Обикновено до 3 A.|Usually up to 3 A.
        ΔU|общ пад (плюс и минус)|total drop (plus and minus)|V|\frac{2 I R_c}{n}
        P|топлина|heat|W|ΔU I
        l|приблизително място за реда (два полюса)|approximate row allocation (both poles)|m|2 n · 0.00254|Половин стъпка от всеки край; между центровете на първия и последния извод е (2n−1) стъпки.|Half a pitch at each end; first-to-last pin centre distance is (2n−1) pitches.''',
        draw: (s) {
          final n = s['n'].round();
          for (var i = 0; i < 2 * n; i++) {
            final x = 200 + (i - n + .5) * 17, c = i < n ? C.red : C.blue;
            s.rect(Rect.fromLTWH(x - 8, 160, 16, 22), const Color(0xFF20262E), fill: true);
            s.line(Offset(x, 112), Offset(x, 160), C.yellow, 4);
            s.line(Offset(x, 182), Offset(x, 206), C.yellow, 4);
            final k = (s.t * .8 + i * .13) % 1;
            s.circle(Offset(x, i < n ? 206 - 94 * k : 112 + 94 * k), 3, c, fill: true);
          }
          s.mid('+', Offset(200 - n * 8.5, 226), c: C.red, size: 16);
          s.mid('−', Offset(200 + n * 8.5, 226), c: C.blue, size: 16);
          vals(s, ['i', 'ΔU', 'P']);
        },
      ),
    ],
  ),
  en(
    'cn.barrel',
    Cat.wiring,
    Level.school,
    'Захранващ жак|Barrel power connector',
    'Плюсът може да е отвътре или отвън – проверява се означението. Диоден мост прави уреда независим от поляритета.|Plus may be inside or outside – check the symbol. A diode bridge makes a device independent of polarity.',
    'Диаметрите и поляритетът зависят от захранването.|Diameters and polarity depend on the supply.',
    src: 'aoe:9',
    formula: r'U_o = U - 2 U_D',
    tags: 'централен плюс минус поляритет адаптер мост',
    demos: [
      for (final neg in [false, true])
        dc(
          neg ? 'Централен минус' : 'Централен плюс',
          neg ? 'Centre negative' : 'Centre positive',
          () => net(
            '''
            U vdc 3,10,${neg ? 3 : 1} ${neg ? 'b a' : 'a b'} ; U=12
            D1 diode 11,6,3 a p
            D2 diode 16,6,3 b p
            D3 diode 11,14,3 n a
            D4 diode 16,14,3 n b
            R1 resistor 22,10,1 p n ; R=120 Rθ=1''',
            rails: const {'p': 2, 'n': 18},
          ),
          knobs: const ['U.U', 'R1.R'],
          steps: (c) {
            final i = c.dcAt('R1').cur;
            return [
              if (c.p('U', 'U') > 3)
                cmp(
                  'Напрежение на уреда',
                  'Device voltage',
                  r'U_o = U - 2 U_D',
                  'V',
                  c.p('U', 'U') - 2 * (1.752 * thermalVoltage * log(i / 2.52e-9 + 1) + i * .568),
                  c.dcAt('R1').u,
                  tol: .001,
                )
              else
                _q('Напрежение на уреда', 'Device voltage', null, c.dcAt('R1').u, 'V'),
              _q('Загуба в двата диода', 'Loss in the two diodes', r'P = 2 U_D I', (c.p('U', 'U') - c.dcAt('R1').u) * i, 'W'),
              say('Поляритетът на изхода е един и същ и при двете свързвания', 'The output polarity is the same for both connections'),
            ];
          },
        ),
    ],
  ),
  en(
    'cn.modular',
    Cat.wiring,
    Level.school,
    'Модулен съединител (RJ45)|Modular connector (RJ45)',
    'Осем контакта за четири усукани двойки. Точното име на мрежовия конектор е 8P8C, „RJ45“ е разговорно.|Eight contacts for four twisted pairs. The exact name of the network connector is 8P8C; “RJ45” is colloquial.',
    'Двата края се свързват по една и съща схема: T568A или T568B.|Both ends use the same scheme: T568A or T568B.',
    src: 'tia568',
    formula: r'8 = 4 · 2',
    tags: '8P8C Ethernet T568B усукана двойка мрежов кабел',
    demos: [
      sc(
        r'''
        n|избран контакт|selected contact||1|1|8|int
        b|схема (0 – T568A, 1 – T568B)|scheme (0 – T568A, 1 – T568B)||1|0|1|int''',
        r'''
        #Двойките заемат контакти 1–2, 3–6, 4–5 и 7–8|Pairs use contacts 1–2, 3–6, 4–5 and 7–8||Двата проводника на двойка носят противоположен сигнал и смущенията се изваждат.|The two wires of a pair carry opposite signals, so noise subtracts.
        m|контакт на другия проводник от двойката|contact of the other wire in the pair||=''',
        fn: {
          'm': (v) => const [2, 1, 6, 5, 4, 3, 8, 7][v['n'].round() - 1] * 1.0,
        },
        draw: (s) {
          const o = Color(0xFFFF9A3C), g = Color(0xFF3ECF6A), l = Color(0xFF4DA3FF), w = Color(0xFF9A6A3C);
          final b = s['b'] > .5,
              order = b
                  ? [(o, true), (o, false), (g, true), (l, false), (l, true), (g, false), (w, true), (w, false)]
                  : [(g, true), (g, false), (o, true), (l, false), (l, true), (o, false), (w, true), (w, false)];
          final n = s['n'].round(), m = s['m'].round();
          s.rect(const Rect.fromLTRB(96, 84, 304, 232), C.line, w: 3, round: 6);
          for (var i = 0; i < 8; i++) {
            final (c, stripe) = order[i];
            final x = 118 + 23.5 * i, on = i + 1 == n || i + 1 == m;
            s.line(Offset(x, 118), Offset(x, 226), c, on ? 11 : 8);
            if (stripe) s.line(Offset(x, 118), Offset(x, 226), const Color(0xFFF4F6F8), on ? 5 : 4, true);
            s.line(Offset(x, 92), Offset(x, 114), C.yellow, 5);
            s.mid('${i + 1}', Offset(x, 246), c: on ? C.yellow : C.dim, bold: on);
          }
          s.mid(b ? 'T568B' : 'T568A', const Offset(200, 66), size: 15, bold: true);
          vals(s, ['m']);
        },
      ),
    ],
  ),
  en(
    'cn.socket',
    Cat.wiring,
    Level.school,
    'Цокъл за интегрална схема|IC socket',
    'Позволява смяна на чипа без запояване. Самият цокъл не изпълнява логическа функция.|It lets a chip be replaced without soldering. The socket itself performs no logic function.',
    'Всеки контакт добавя малко съпротивление и индуктивност.|Each contact adds a small resistance and inductance.',
    limits: _data,
    src: 'aoe:1',
    formula: r'ΔU = L \frac{ΔI}{Δt}',
    tags: 'DIP цокъл ZIF паразитна индуктивност контакт',
    demos: [
      sc(
        r'''
        R_c|съпротивление на контакта|contact resistance|mΩ|20|2|100|log
        L|индуктивност на извода|lead inductance|nH|10|1|30
        I|ток на захранването|supply current|mA|100|1|2000|log
        ΔI|скок на тока|current step|mA|50|1|1000|log
        Δt|време на скока|step time|ns|5|0.2|100|log''',
        r'''
        U_R|постоянен пад|static drop|V|I R_c
        U_L|пик при превключване|switching spike|V|L \frac{ΔI}{Δt}|Затова блокиращият кондензатор се поставя до самия чип.|That is why the decoupling capacitor sits right at the chip.''',
        x: 'Δt',
        y: 'U_L',
      ),
    ],
  ),
  en(
    'cn.shield',
    Cat.wiring,
    Level.university,
    'Екраниран кабел|Shielded cable',
    'Заземеният екран поема електричното смущение вместо сигналния проводник.|The grounded shield takes the electric interference instead of the signal wire.',
    'Капацитивно смущение при ниска честота; екранът трябва да е свързан към маса.|Capacitive interference at low frequency; the shield must be grounded.',
    limits: 'Срещу магнитно поле помага повече усукването на проводниците.|Against magnetic fields twisting the wires helps more.',
    src: 'pozar aoe:8',
    formula: r'U_n ≈ ω C_{12} R U_1',
    tags: 'оплетка капацитивна връзка заземяване смущения',
    demos: [
      for (final sh in [false, true])
        acs(
          sh ? 'Със заземен екран' : 'Без екран',
          sh ? 'With a grounded shield' : 'Without a shield',
          () => net(
            sh
                ? '''
            U1 vac 2,9,1 a 0 ; U=230 f=50
            C1 capacitor 7,4 a s ; C=1e-11
            RS resistor 11,9,1 s 0 ; R=1
            C2 capacitor 15,4 s b ; C=1e-10
            R1 resistor 20,9,1 b 0 ; R=100000'''
                : '''
            U1 vac 2,9,1 a 0 ; U=230 f=50
            C1 capacitor 9,4 a b ; C=1e-11
            R1 resistor 16,9,1 b 0 ; R=100000''',
            rails: const {'0': 14},
          ),
          (c) {
            final w = 2 * pi * c.p('U1', 'f'), x = w * c.p('C1', 'C') * c.p('R1', 'R'), u = c.p('U1', 'U');
            return [
              if (!sh)
                cmp(
                  'Смущение на входа',
                  'Interference at the input',
                  r'U_n = \frac{ω C_1 R_1 U_1}{\sqrt{1 + (ω C_1 R_1)^2}}',
                  'V',
                  u * x / sqrt(1 + x * x),
                  c.ac!.urms('R1'),
                  tol: .001,
                ),
              if (sh) _q('Напрежение на екрана', 'Shield voltage', r'U_s ≈ ω C_1 R_S U_1', w * c.p('C1', 'C') * c.p('RS', 'R') * u, 'V'),
              if (sh)
                cmp(
                  'Смущение на входа',
                  'Interference at the input',
                  r'U_n ≈ ω C_2 R_1 U_s',
                  'V',
                  w * c.p('C2', 'C') * c.p('R1', 'R') * w * c.p('C1', 'C') * c.p('RS', 'R') * u,
                  c.ac!.urms('R1'),
                  tol: .01,
                ),
            ];
          },
          knobs: ['C1.C', 'R1.R', if (sh) 'RS.R'],
          probes: const [Probe.u('R1')],
        ),
    ],
  ),
  en(
    'cn.ribbon',
    Cat.wiring,
    Level.university,
    'Плосък лентов кабел|Ribbon cable',
    'Много успоредни проводници един до друг. Стръмен сигнал в единия създава смущение в съседния.|Many parallel wires side by side. A fast signal in one induces noise in its neighbour.',
    'Къса линия; капацитивно преслушване; маса между сигналите го намалява.|Short line; capacitive crosstalk; a ground wire between signals reduces it.',
    src: 'pozar aoe:12',
    formula: r'U_n = R C_m \frac{ΔU}{Δt}',
    tags: 'преслушване шлейф паралелни проводници crosstalk маса',
    demos: [
      sc(
        r'''
        L|дължина|length|m|0.5|0.05|5|log
        c|взаимен капацитет на метър|mutual capacitance per metre|pF/m|40|5|80
        R|съпротивление на съседната верига|victim circuit resistance|Ω|50|10|1000|log
        ΔU|скок на сигнала|signal step|V|5|0.5|12
        Δt|време на фронта|edge time|ns|10|1|1000|log
        g|намаление от заземен проводник между тях|reduction from a ground wire between||0.2|0.05|1''',
        r'''
        C_m|взаимен капацитет|mutual capacitance|F|L c
        #Капацитивно преслушване|Capacitive crosstalk|U_n = R C_m \frac{ΔU}{Δt} (1 - \e{-\frac{Δt}{R C_m}})
        U_n|смущение в съседния проводник|noise in the neighbour|V|R C_m \frac{ΔU}{Δt} (1 - \e{-\frac{Δt}{R C_m}})
        U_g|с маса между тях|with ground in between|V|g U_n
        t_d|закъснение по кабела|cable delay|s|\frac{1.5 L}{299792458}''',
        x: 'Δt',
        y: 'U_n',
      ),
    ],
  ),
  en(
    'cp.digipot',
    Cat.passive,
    Level.university,
    'Цифров потенциометър|Digital potentiometer',
    'Верига от еднакви резистори с електронни ключове. Код избира кой извод се свързва към плъзгача.|A chain of equal resistors with electronic switches. A code selects which tap connects to the wiper.',
    'Напрежението на изводите остава в границите на захранването.|Terminal voltages stay within the supply.',
    limits: _data,
    src: 'aoe:3',
    formula: r'R_{WB} = R_{AB} \frac{D}{2^n} + R_W',
    tags: 'SPI I2C стъпки wiper MCP41010 X9C',
    demos: [
      sc(
        r'''
        D|код|code||100|0|255|int
        R|общо съпротивление|end-to-end resistance|kΩ|10|1|100|log
        R_w|съпротивление на ключа|wiper resistance|Ω|75|20|500
        U|напрежение между A и B|voltage between A and B|V|5|0|5''',
        r'''
        R_b|съпротивление до извод B|resistance to terminal B|Ω|R \frac{D}{256} + R_w
        U_w|напрежение на плъзгача (без товар)|wiper voltage (no load)|V|U \frac{D}{256}
        ΔU|една стъпка|one step|V|\frac{U}{256}''',
        draw: (s) {
          final k = (s['D'] / 16).floor();
          for (var i = 0; i < 16; i++) {
            final y = 244 - 10.0 * i;
            s.rect(Rect.fromLTRB(110, y - 7, 126, y - 1), C.orange, w: 1.5);
            final on = i == k;
            s.line(Offset(126, y), Offset(on ? 186 : 160, on ? y : y - 6), on ? C.green : C.dim, on ? 3 : 1.2);
          }
          s.line(const Offset(186, 86), const Offset(186, 246), C.steel, 2);
          s.arrow(const Offset(186, 160), const Offset(262, 160), C.green, label: 'W');
          s.text('A', const Offset(114, 68), bold: true);
          s.text('B', const Offset(114, 250), bold: true);
          s.text('0b${s['D'].round().toRadixString(2).padLeft(8, '0')}', const Offset(390, 236), align: 1, c: C.yellow);
          vals(s, ['R_b', 'U_w', 'ΔU']);
        },
      ),
    ],
  ),
  en(
    'an.tda2050',
    Cat.analog,
    Level.university,
    'TDA2050|TDA2050',
    'Мощен усилвател за тонколони в един корпус. Обявените 32 W са при 8 Ω, ±22 V и изкривявания 10 %.|A loudspeaker power amplifier in one package. The stated 32 W is at 8 Ω, ±22 V and 10 % distortion.',
    'Чистата синусова мощност е по-малка; ограничава се от захранването и охлаждането.|Clean sine power is lower; it is limited by the supply and cooling.',
    limits: 'Запасът до захранването е приблизителен; точните криви са в документацията.|The headroom to the supply is approximate; exact curves are in the data sheet.',
    src: 'tda2050',
    formula: r'P = \frac{(U_s - ΔU)^2}{2 R_L}',
    tags: 'аудио усилвател клас AB THD радиатор 32 W',
    demos: [
      sc(
        r'''
        U_s|захранване ±U|supply ±U|V|22|10|25
        R_L|тонколона|loudspeaker|Ω|8|4|16
        ΔU|запас до захранването|headroom|V|2|1|4
        G|усилване|gain||32|20|100''',
        r'''
        P|чиста синусова мощност|clean sine power|W|\frac{(U_s - ΔU)^2}{2 R_L}
        P_c|при силно отсичане (THD около 10 %)|with clipping (THD about 10 %)|W|1.28 P|При ±22 V и 8 Ω дава около 32 W, както в документацията.|At ±22 V and 8 Ω it gives about 32 W, as in the data sheet.
        P_d|най-голяма топлина|maximum heat|W|\frac{2 U_s^2}{π^2 R_L}
        U_i|входна амплитуда за чист звук|input amplitude for clean sound|V|\frac{U_s - ΔU}{G}''',
        draw: (s) {
          final m = s['U_s'] * 1.15, lim = s['U_s'] - s['ΔU'], pl = s.plot(const Rect.fromLTWH(56, 96, 320, 160), 0, 2, -m, m, x: 't/T', y: 'u, V');
          pl.hline(s['U_s'], C.dim);
          pl.hline(-s['U_s'], C.dim);
          pl.fn((t) => lim * sin(2 * pi * (t + s.t * .2)), C.green);
          pl.fn((t) => (1.45 * lim * sin(2 * pi * (t + s.t * .2))).clamp(-lim, lim), C.red, n: 300);
          s.text(tr('зелено – чисто, червено – отсечено', 'green – clean, red – clipped'), const Offset(390, 14), align: 1, size: 11, c: C.dim);
          vals(s, ['P', 'P_c', 'P_d']);
        },
      ),
    ],
  ),
  en(
    'pw.motordriver',
    Cat.power,
    Level.university,
    'Драйвер за двигател|Motor driver',
    'Мост от четири ключа управлява посоката и скоростта. Двата ключа в едно рамо никога не са включени заедно.|A bridge of four switches controls direction and speed. The two switches in one leg are never on together.',
    'Допълващо ШИМ управление; токът е непрекъснат. Мъртвото време и пусковият процес са извън формулата.|Complementary PWM; continuous current. Dead time and start-up are outside the formula.',
    limits: _data,
    src: 'mohan',
    formula: r'U_M = U (2 D - 1)',
    tags: 'H мост L298 ШИМ посока enable обратни диоди',
    demos: [
      tran(
        'H мост с ШИМ',
        'H-bridge with PWM',
        () => net(
          '''
          U vdc 2,12,1 v 0 ; U=12
          S1 pwm 9,6,1 v a ; f=5000 D=0.75 Ron=0.05
          S2 pwm 9,18,1 a 0 ; f=5000 D=0.75 inv=1 Ron=0.05
          S3 pwm 21,6,1 v b ; f=5000 D=0.75 inv=1 Ron=0.05
          S4 pwm 21,18,1 b 0 ; f=5000 D=0.75 Ron=0.05
          R1 resistor 12,12 a m ; R=6 Rθ=1
          L1 inductor 17,12 m b ; L=0.005''',
          rails: const {'v': 2, '0': 22},
        ),
        (p) => .006,
        (c) {
          double u(double t) => c.at('R1', t).v[0] - c.at('L1', t).v[1];
          final T = 1 / c.p('S1', 'f'), a = c.end - 10 * T, th = c.p('U', 'U') * (2 * c.p('S1', 'D') - 1);
          return [
            cmp(
              'Средно напрежение',
              'Mean voltage',
              r'U_M = U (2 D - 1)',
              'V',
              th * c.p('R1', 'R') / (c.p('R1', 'R') + .1),
              c.mean(u, a, c.end, 8000),
              tol: .03,
            ),
            cmp(
              'Среден ток',
              'Mean current',
              r'I = \frac{U_M}{R}',
              'A',
              th / (c.p('R1', 'R') + .1),
              c.mean((t) => c.at('R1', t).cur, a, c.end, 4000),
              tol: .03,
            ),
            say('Посока', 'Direction', null, th > 0 ? 'напред (D > 50 %)' : 'назад (D < 50 %)', th > 0 ? 'forward (D > 50 %)' : 'reverse (D < 50 %)'),
          ];
        },
        n: 6000,
        knobs: const ['R1.R', 'U.U'],
        probes: const [
          Probe.u('S2', label: 'u(A)'),
          Probe.i('R1', scale: 5),
        ],
      ),
    ],
  ),
  en(
    'an.switchedcap',
    Cat.analog,
    Level.advanced,
    'Активен филтър в корпус|Integrated active filter',
    'При филтрите с превключвани кондензатори тактът замества резисторите и настройва честотата. Има и филтри без такт.|In switched-capacitor filters a clock replaces the resistors and tunes the frequency. Clockless filters also exist.',
    'Сигналът е много под половината тактова честота; отношението f_clk/f_c е от документацията.|The signal is far below half the clock; the ratio f_clk/f_c comes from the data sheet.',
    limits: _data,
    src: 'sedra aoe:6',
    formula: r'R_{eq} = \frac{1}{f_{clk} C}',
    tags: 'switched capacitor MF10 такт настройка алиасинг',
    demos: [
      sc(
        r'''
        f_k|тактова честота|clock frequency|kHz|100|1|2000|log
        C_1|превключван кондензатор|switched capacitor|pF|1|0.1|10|log
        C_2|интегриращ кондензатор|integrating capacitor|pF|16|1|100|log
        N|отношение на серийния филтър|ratio of a standard filter||100|50|100''',
        r'''
        R_e|равностоен резистор|equivalent resistor|Ω|\frac{1}{f_k C_1}
        f_1|гранична честота на звеното|section cut-off frequency|Hz|\frac{f_k C_1}{2 π C_2}|Зависи само от отношение на капацитети и от такта.|It depends only on a capacitor ratio and the clock.
        f_c|граница на серийния филтър|standard filter cut-off|Hz|\frac{f_k}{N}
        f_a|граница за алиасинг|aliasing limit|Hz|\frac{f_k}{2}''',
        draw: (s) {
          final p = s.t % 1, l = p < .5;
          s.line(const Offset(40, 130), const Offset(110, 130), C.steel, 3);
          s.line(const Offset(110, 130), Offset(l ? 150 : 140, l ? 130 : 108), C.orange, 4);
          s.line(const Offset(154, 130), const Offset(236, 130), C.steel, 3);
          s.line(Offset(l ? 246 : 236, l ? 108 : 130), const Offset(280, 130), C.orange, 4);
          s.line(const Offset(280, 130), const Offset(370, 130), C.steel, 3);
          for (final (x, h) in [(195.0, l ? 1 - exp(-8 * p) : exp(-8 * (p - .5))), (330.0, .5)]) {
            s.line(Offset(x, 130), Offset(x, 166), C.steel, 3);
            s.line(Offset(x - 20, 166), Offset(x + 20, 166), C.blue, 5);
            s.line(Offset(x - 20, 178), Offset(x + 20, 178), C.blue, 5);
            s.line(Offset(x, 178), Offset(x, 214), C.steel, 3);
            for (var i = 0; i < (6 * h).round(); i++) {
              s.mid('+', Offset(x - 16 + 6.4 * i, 156), size: 12, c: C.red);
            }
          }
          s.line(const Offset(40, 214), const Offset(370, 214), C.steel, 3);
          s.mid('C₁', const Offset(232, 172), c: C.blue);
          s.mid('C₂', const Offset(366, 172), c: C.blue);
          s.mid(l ? tr('зареждане', 'charging') : tr('прехвърляне', 'transfer'), const Offset(200, 242), c: C.yellow);
          vals(s, ['R_e', 'f_1', 'f_c']);
        },
      ),
    ],
  ),
  en(
    'cp.isolator',
    Cat.semi,
    Level.university,
    'Цифров изолатор|Digital isolator',
    'Пренася нули и единици през изолираща бариера – с малки кондензатори, намотки или светлина. Не пренася енергия.|It carries zeros and ones across an insulating barrier using tiny capacitors, coils or light. It does not transfer power.',
    'Всяка страна има собствено захранване; изолационните граници са от документацията.|Each side has its own supply; isolation ratings come from the data sheet.',
    limits: _data,
    src: 'aoe:12',
    formula: r'I = 2 π f C U',
    tags: 'галванична изолация CMTI закъснение ISO7741 бариера',
    demos: [
      sc(
        r'''
        f_b|скорост на данните (Mbit/s)|data rate (Mbit/s)||10|0.1|150|log
        t_p|закъснение|propagation delay|ns|12|5|100
        t_w|изкривяване на импулса|pulse-width distortion|ns|1|0.1|10
        C|капацитет на бариерата|barrier capacitance|pF|1|0.3|3
        U|мрежово напрежение между страните|mains voltage across the barrier|V|230|10|400''',
        r'''
        T|продължителност на бит|bit time|s|\frac{0.000001}{f_b}
        q|изкривяване спрямо бита|distortion relative to the bit||\frac{t_w}{T}
        I|ток на утечка при 50 Hz|leakage current at 50 Hz|A|100 π C U''',
        draw: (s) {
          final T = s['T'] * 1e9, d = s['t_p'];
          const bits = [1, 0, 1, 1, 0, 1, 0, 0];
          double b(double t) => t < 0 ? 0 : bits[(t / T).floor() % 8] * 1.0;
          timeline(
            s,
            [(tr('вход', 'input'), C.orange, b), (tr('изход', 'output'), C.green, (t) => b(t - d * 1e9))],
            8 * T,
            r: const Rect.fromLTWH(96, 150, 284, 104),
            unit: 'ns',
          );
          s.rect(const Rect.fromLTRB(120, 74, 190, 120), C.orange, w: 2, round: 4);
          s.rect(const Rect.fromLTRB(230, 74, 300, 120), C.green, w: 2, round: 4);
          s.line(const Offset(210, 64), const Offset(210, 132), C.red, 3, true);
          vals(s, ['T', 'q', 'I']);
        },
      ),
    ],
  ),
];

CalcStep _q(String bg, String en, String? f, double v, String u) => say(bg, en, f, v.isFinite ? fq(v, u, 3) : '–', v.isFinite ? fq(v, u, 3) : '–');
