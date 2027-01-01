import 'compact.dart';
import 'draw.dart';
import 'kit.dart';

const _data = 'Точните стойности са от документацията на конкретната серия.|Exact values come from the data sheet of the specific series.';

/// PhysiLab 3.1 · предложения 193–236: пасивни и полупроводникови компоненти.
final v31Parts1 = <Entry>[
  en(
    'cp.trimmer',
    Cat.passive,
    Level.school,
    'Тример-потенциометър|Trimmer potentiometer',
    'Малък потенциометър за еднократна настройка с отвертка. Плъзгачът дели съпротивлението на две части.|A small potentiometer for one-time adjustment with a screwdriver. The wiper splits the resistance in two.',
    'Линейна характеристика R(x); мощността е ограничена, контактът на плъзгача има собствено съпротивление.|Linear R(x); power is limited and the wiper contact has its own resistance.',
    limits: _data,
    src: 'aoe:1 sadiku',
    formula: r'U_2 = U \frac{k R R_L}{k (1 - k) R^2 + R R_L}',
    tags: 'многооборотен тример настройка trimpot',
    demos: [
      dc(
        'Фина настройка на напрежение',
        'Fine voltage adjustment',
        () => net(
          '''
          U vdc 2,8,1 a 0 ; U=5
          R1 resistor 7,4 a h ; R=1000
          RP pot 12,8,3 0 w h ; R=1000 k=0.5
          R2 resistor 18,10,1 w 0 ; R=10000''',
          rails: const {'0': 14},
        ),
        knobs: const ['RP.k', 'R1.R', 'R2.R'],
        steps: (c) {
          final r = c.p('RP', 'R'), k = c.dcAt('RP').v[1] == 0 ? 0.0 : c.p('RP', 'k'), rl = c.p('R2', 'R');
          final a = k * r, low = a * rl / (a + rl), u = c.p('U', 'U') * low / (low + r - a + c.p('R1', 'R'));
          return [
            cmp(
              'Напрежение на плъзгача',
              'Wiper voltage',
              r'U_2 = U \frac{R_x}{R_x + (1 - k) R + R_1},  R_x = \frac{k R R_2}{k R + R_2}',
              'V',
              u,
              c.dcAt('R2').u,
              tol: .002,
            ),
            _q(
              'Обхват на настройката (без товар)',
              'Adjustment range (no load)',
              r'U_{max} = U \frac{R}{R + R_1}',
              c.p('U', 'U') * r / (r + c.p('R1', 'R')),
              'V',
            ),
            _q('Промяна за 1 % от хода', 'Change per 1 % of travel', null, .01 * c.p('U', 'U') * r / (r + c.p('R1', 'R')), 'V'),
            _q('Мощност в тримера', 'Trimmer power', r'P = U I', c.dcAt('RP').power.abs(), 'W'),
          ];
        },
      ),
    ],
  ),
  en(
    'cp.film',
    Cat.passive,
    Level.university,
    'Филмов кондензатор|Film capacitor',
    'Диелектрикът е пластмасово фолио. Загубите са малки, а капацитетът почти не зависи от напрежението.|The dielectric is a plastic film. Losses are small and the capacitance hardly depends on voltage.',
    'Синусоидален режим; tanδ и температурният коефициент са постоянни в обхвата.|Sinusoidal conditions; tanδ and temperature coefficient constant over the range.',
    limits: _data,
    src: 'aoe:1',
    formula: r'P = 2 π f C U^2 \tan δ',
    tags: 'полипропилен полиестер MKP MKT загуби',
    demos: [
      sc(
        r'''
        C|капацитет|capacitance|nF|100|1|10000|log
        f|честота|frequency|kHz|10|0.05|1000|log
        U|ефективно напрежение|RMS voltage|V|20|0.1|400|log
        D|тангенс на загубите tanδ|loss tangent tanδ||0.0005|0.0001|0.02|log''',
        r'''
        X|реактивно съпротивление|reactance|Ω|\frac{1}{2 π f C}
        I|ток|current|A|\frac{U}{X}
        r|ESR|ESR|Ω|D X
        P|загубна мощност|power loss|W|U I D|При керамичен X7R tanδ е около 50 пъти по-голям.|Ceramic X7R has a tanδ about 50 times larger.''',
        x: 'f',
        y: 'P',
      ),
      acs(
        'Филтър с филмов кондензатор',
        'Filter with a film capacitor',
        () => loop(
          Ser([
            r('R1', 1000),
            const El('C1', 'ceramic', {'C': 1e-7, 'r': .08, 'Ls': 1e-8}),
          ]),
          type: 'vac',
          p: const {'U': 5, 'f': 1591.5},
        ),
        (c) {
          final x = 1 / (2 * pi * c.p('U', 'f') * c.p('C1', 'C')) - 2 * pi * c.p('U', 'f') * c.p('C1', 'Ls'),
              k = c.p('C1', 'r'),
              z = sqrt(sq(c.p('R1', 'R') + k) + x * x);
          return [
            cmp('Ток', 'Current', r'I = \frac{U}{\sqrt{(R_1 + r)^2 + X^2}}', 'A', c.p('U', 'U') / z, c.ac!.irms('R1'), tol: .001),
            cmp(
              'Напрежение върху C1',
              'Voltage on C1',
              r'U_C = I \sqrt{r^2 + X^2}',
              'V',
              c.p('U', 'U') / z * sqrt(k * k + x * x),
              c.ac!.urms('C1'),
              tol: .001,
            ),
          ];
        },
        knobs: const ['U.f', 'C1.C', 'C1.r'],
      ),
    ],
  ),
  en(
    'cp.mica',
    Cat.passive,
    Level.university,
    'Слюден кондензатор|Mica capacitor',
    'Слюдата е стабилна и има много малки загуби при висока честота. Затова се ползва в трептящи кръгове.|Mica is stable and has very low losses at high frequency. That suits it to resonant circuits.',
    'ESR е постоянен; собствената индуктивност ограничава обхвата.|ESR constant; the self-inductance limits the range.',
    limits: _data,
    src: 'aoe:1 pozar',
    formula: r'Q = \frac{1}{2 π f C R_s}',
    tags: 'сребърна слюда silver mica добротност ВЧ',
    demos: [
      sc(
        r'''
        C|капацитет|capacitance|pF|100|5|5000|log
        f|честота|frequency|MHz|10|0.1|500|log
        R_s|ESR|ESR|Ω|0.05|0.005|1|log
        L_s|собствена индуктивност|self-inductance|nH|5|0.5|20''',
        r'''
        X|капацитивно съпротивление|capacitive reactance|Ω|\frac{1}{2 π f C}
        Q|качествен фактор|quality factor||\frac{X}{R_s}
        f_r|собствен резонанс|self-resonance|Hz|\frac{1}{2 π \sqrt{L_s C}}|Над тази честота елементът се държи като бобина.|Above this frequency the part acts as an inductor.''',
        x: 'f',
        y: 'Q',
      ),
    ],
  ),
  en(
    'cp.tantalum',
    Cat.passive,
    Level.university,
    'Танталов кондензатор|Tantalum capacitor',
    'Голям капацитет в малък обем. Има поляритет и се поврежда от големи токови удари или обратно напрежение.|Large capacitance in a small volume. It is polarised and is damaged by surge currents or reverse voltage.',
    'Само права полярност; напрежението обикновено се избира до половината от номиналното.|Forward polarity only; usually run at no more than half the rated voltage.',
    limits: _data,
    src: 'aoe:1',
    formula: r'I_0 = \frac{U}{R_s}',
    tags: 'електролитен поляритет пусков ток ripple derating',
    demos: [
      tran(
        'Ограничаване на токовия удар',
        'Limiting the inrush current',
        () => net(
          '''
          U vdc 2,8,1 a 0 ; U=5
          S1 tswitch 6,4 a b ; t0=0.0001 on=0
          R1 resistor 12,4 b c ; R=3
          C1 elcap 17,8,1 c 0 ; C=4.7e-5 Umax=16''',
          rails: const {'0': 12},
        ),
        (p) => 1e-4 + 6 * p('R1', 'R') * p('C1', 'C'),
        (c) {
          final (_, ip) = c.range((t) => c.at('R1', t).cur, 0, c.end, 4000);
          final t = c.p('R1', 'R') * c.p('C1', 'C');
          return [
            cmp('Токов удар', 'Inrush current', r'I_0 = \frac{U}{R_1}', 'A', c.p('U', 'U') / c.p('R1', 'R'), ip, tol: .02),
            cmp('Напрежение след τ', 'Voltage after τ', r'u = U (1 - \e{-1})', 'V', c.p('U', 'U') * (1 - exp(-1)), c.at('C1', 1e-4 + t).u, tol: .01),
            say(
              'Запас по напрежение',
              'Voltage margin',
              r'\frac{U_{max}}{U}',
              fmt(c.p('C1', 'Umax') / max(1e-9, c.p('U', 'U')), 3),
              fmt(c.p('C1', 'Umax') / max(1e-9, c.p('U', 'U')), 3),
            ),
          ];
        },
        knobs: const ['R1.R', 'C1.C'],
        probes: const [Probe.u('C1'), Probe.i('R1')],
      ),
      sc(
        r'''
        I_r|пулсационен ток|ripple current|A|0.3|0.01|2|log
        R_s|ESR|ESR|Ω|0.1|0.01|3|log
        θ|топлинно съпротивление|thermal resistance|K/W|150|40|400
        C|капацитет|capacitance|µF|47|1|1000|log
        U|работно напрежение|operating voltage|V|5|1|25''',
        r'''
        P|загуба|loss|W|I_r^2 R_s
        ΔT|нагряване|temperature rise|K|P θ
        I_L|типична граница на тока на утечка|typical leakage-current limit|A|\frac{C U}{100}|Правило 0,01·C·U: C във µF дава µA.|Rule 0.01·C·U: C in µF gives µA.''',
        title: 'Пулсации и нагряване|Ripple and heating',
        x: 'I_r',
        y: 'ΔT',
      ),
    ],
  ),
  en(
    'cp.vacuumcap',
    Cat.passive,
    Level.advanced,
    'Вакуумен кондензатор|Vacuum capacitor',
    'Плочите са във вакуум. Няма диелектрични загуби и пробивното напрежение е голямо.|The plates sit in vacuum. There is no dielectric loss and the breakdown voltage is high.',
    'Плосък модел без краеви ефекти; допустимото поле зависи от обработката на електродите.|Parallel-plate model without edge effects; the permissible field depends on electrode treatment.',
    limits: _data,
    src: 'pozar griff',
    formula: r'C = \frac{ε_0 A}{d}',
    tags: 'ВЧ предавател високо напрежение настройка',
    demos: [
      sc(
        r'''
        A|площ|area|cm²|400|20|5000|log
        d|разстояние|gap|mm|3|0.5|20
        E|допустимо поле|permissible field|MV/m|5|1|20
        f|честота|frequency|MHz|10|0.5|50''',
        r'''
        C|капацитет|capacitance|F|\frac{ε_0 A}{d}
        U_m|допустимо амплитудно напрежение|permissible peak voltage|V|E d
        I|ефективен ток при това напрежение|RMS current at that voltage|A|2 π f C \frac{U_m}{\sqrt{2}}|Токът често е истинската граница: нагряват се изводите.|Current is often the real limit: the terminals heat up.''',
        x: 'd',
        y: 'C',
      ),
    ],
  ),
  en(
    'cp.dualgang',
    Cat.passive,
    Level.university,
    'Сдвоен променлив кондензатор|Dual-gang variable capacitor',
    'Две секции се въртят с една ос. Така два трептящи кръга се настройват едновременно.|Two sections turn on one shaft. This tunes two resonant circuits at once.',
    'Капацитетът расте линейно с ъгъла; секциите са електрически независими.|Capacitance grows linearly with angle; the sections are electrically independent.',
    src: 'aoe haykin',
    formula: r'C(θ) = C_{min} + (C_{max} - C_{min}) \frac{θ}{π}',
    tags: 'суперхетеродин настройка радио две секции',
    demos: [
      sc(
        r'''
        θ|ъгъл на оста|shaft angle|°|60|0|180
        L_1|бобина на входния кръг|input-circuit coil|µH|200|50|500
        L_2|бобина на осцилатора|oscillator coil|µH|100|20|400
        C_a|най-малък капацитет на секция|minimum section capacitance|pF|15|8|40
        C_b|най-голям капацитет на секция|maximum section capacitance|pF|365|100|500
        C_s|добавъчен кондензатор на осцилатора|oscillator padding capacitor|pF|300|100|2000|log''',
        r'''
        C_1|капацитет на всяка секция|capacitance of each section|F|C_a + (C_b - C_a) \frac{θ}{π}
        C_2|действащ капацитет в осцилатора|effective oscillator capacitance|F|\frac{C_1 C_s}{C_1 + C_s}
        f_1|входен кръг|input circuit|Hz|\frac{1}{2 π \sqrt{L_1 C_1}}
        f_2|осцилатор|oscillator|Hz|\frac{1}{2 π \sqrt{L_2 C_2}}
        Δf|разлика|difference|Hz|f_2 - f_1|В суперхетеродина тя трябва да остава близка до междинната честота.|In a superhet it should stay close to the intermediate frequency.''',
        draw: (s) {
          for (final (i, c) in [C.orange, C.teal].indexed) {
            final o = Offset(120 + 160.0 * i, 170), k = i == 0 ? 62.0 : 46.0;
            s.poly([o, for (var a = 0; a <= 20; a++) o + Offset(cos(pi * a / 20), -sin(pi * a / 20)) * k, o], C.steel, w: 2);
            final t = pi - s['θ'];
            s.poly([o, for (var a = 0; a <= 20; a++) o + Offset(cos(t + pi + pi * a / 20), -sin(t + pi + pi * a / 20)) * (k - 6), o], c, w: 3);
            s.circle(o, 6, C.text, fill: true);
            s.mid(fq(i == 0 ? s['C_1'] : s['C_2'], 'F', 3), o + const Offset(0, 84), c: c);
          }
          s.line(const Offset(126, 170), const Offset(274, 170), C.text, 2, true);
          vals(s, ['f_1', 'f_2', 'Δf']);
        },
      ),
    ],
  ),
  en(
    'cp.feedthrough',
    Cat.passive,
    Level.advanced,
    'Проходен кондензатор|Feedthrough capacitor',
    'Проводникът минава през кондензатора и през екрана. Почти няма собствена индуктивност и смущенията се отвеждат към корпуса.|The wire passes through the capacitor and the shield. It has almost no lead inductance, so noise goes to the case.',
    'Източник и товар по 50 Ω; екранът е непрекъснат.|50 Ω source and load; the shield is continuous.',
    src: 'pozar aoe',
    formula: r'L_{dB} = 10 \lg (1 + \frac{Z_0^2}{4 X^2})',
    tags: 'екран филтриране внесено затихване EMI feedthrough',
    demos: [
      sc(
        r'''
        C|капацитет|capacitance|nF|1|0.05|100|log
        L_s|индуктивност на изводите|lead inductance|nH|5|0.01|20|log
        f|честота|frequency|MHz|200|1|3000|log
        Z_0|импеданс на линията|line impedance|Ω|50|10|300''',
        r'''
        X_C|съпротивление на проходния|feedthrough reactance|Ω|\frac{1}{2 π f C}
        A_1|затихване на проходния (dB)|feedthrough attenuation (dB)||10 \lg (1 + \frac{Z_0^2}{4 X_C^2})
        X_L|съпротивление на обикновен с изводи|leaded-part reactance|Ω|2 π f L_s - X_C
        A_2|затихване на обикновения (dB)|leaded-part attenuation (dB)||10 \lg (1 + \frac{Z_0^2}{4 X_L^2})|Изводите развалят филтъра над собствения резонанс.|The leads spoil the filter above self-resonance.''',
        draw: (s) {
          final pl = s.plot(const Rect.fromLTWH(50, 80, 330, 180), 6, 9.5, 0, 80, x: 'lg f', y: 'dB');
          double a(double f, double l) => 10 * log(1 + sq(s['Z_0'] / (2 * (2 * pi * f * l - 1 / (2 * pi * f * s['C']))))) / ln10;
          pl.fn((x) => min(80, a(pow(10, x) * 1.0, 0)), C.green, n: 300);
          pl.fn((x) => min(80, a(pow(10, x) * 1.0, s['L_s'])), C.orange, n: 600);
          pl.vline(log(s['f']) / ln10, C.yellow);
          s.text(tr('проходен', 'feedthrough'), const Offset(390, 14), align: 1, c: C.green);
          s.text(tr('с изводи', 'leaded'), const Offset(390, 32), align: 1, c: C.orange);
          vals(s, ['A_1', 'A_2']);
        },
      ),
    ],
  ),
  en(
    'cp.motorcap',
    Cat.passive,
    Level.university,
    'Двигателен кондензатор|Motor capacitor',
    'Измества фазата на тока в помощната намотка, за да се получи въртящо се поле. Пусковият е голям и работи кратко, работният е включен постоянно.|It shifts the phase of the auxiliary winding current to create a rotating field. The start type is large and brief, the run type stays on.',
    'Неподвижен ротор; намотките са представени с R и L. Работният кондензатор трябва да е за постоянен AC режим.|Rotor at rest; windings modelled as R and L. The run capacitor must be rated for continuous AC.',
    limits: 'Не замества избор по табелката на двигателя. Кондензаторът остава зареден след изключване.|Not a substitute for the motor nameplate. The capacitor stays charged after switch-off.',
    src: 'chapman hyb',
    formula: r'M ∝ I_1 I_2 \sin(φ_2 - φ_1)',
    tags: 'еднофазен двигател пусков работен фазово изместване',
    demos: [
      for (final st in [false, true])
        acs(
          st ? 'Пусков кондензатор' : 'Работен кондензатор',
          st ? 'Start capacitor' : 'Run capacitor',
          () => net(
            '''
            U vac 2,10,1 a 0 ; U=230 f=50
            R1 resistor 9,6,1 a x ; R=20 Rθ=0.2
            L1 inductor 9,13,1 x 0 ; L=0.12
            C1 capacitor 16,4,1 a y ; C=${st ? '6e-5' : '1.2e-5'}
            R2 resistor 16,10,1 y z ; R=35 Rθ=0.2
            L2 inductor 16,15,1 z 0 ; L=0.15''',
            rails: const {'a': 1, '0': 18},
          ),
          (c) {
            final w = 2 * pi * c.p('U', 'f'),
                x1 = w * c.p('L1', 'L'),
                x2 = w * c.p('L2', 'L') - 1 / (w * c.p('C1', 'C')),
                r1 = c.p('R1', 'R'),
                r2 = c.p('R2', 'R'),
                u = c.p('U', 'U');
            final d = (atan2(x1, r1) - atan2(x2, r2)) * 180 / pi, i1 = c.ac!.irms('R1'), i2 = c.ac!.irms('R2');
            return [
              cmp('Главна намотка', 'Main winding', r'I_1 = \frac{U}{\sqrt{R_1^2 + (ω L_1)^2}}', 'A', u / sqrt(r1 * r1 + x1 * x1), i1, tol: .001),
              cmp(
                'Помощна намотка',
                'Auxiliary winding',
                r'I_2 = \frac{U}{\sqrt{R_2^2 + (ω L_2 - \frac{1}{ω C_1})^2}}',
                'A',
                u / sqrt(r2 * r2 + x2 * x2),
                i2,
                tol: .001,
              ),
              say('Фазова разлика', 'Phase difference', r'φ_2 - φ_1', '${fmt(d, 3)}° – най-добре е около 90°.', '${fmt(d, 3)}° – about 90° is best.'),
              say(
                'Относителен пусков момент',
                'Relative starting torque',
                r'I_1 I_2 \sin Δφ',
                '${fmt(i1 * i2 * sin(d * pi / 180), 3)} A²',
                '${fmt(i1 * i2 * sin(d * pi / 180), 3)} A²',
              ),
            ];
          },
          knobs: const ['C1.C', 'R2.R'],
          probes: const [Probe.i('R1'), Probe.i('R2')],
        ),
    ],
  ),
  en(
    'cp.xy',
    Cat.passive,
    Level.university,
    'Защитен кондензатор X/Y|Safety capacitor X/Y',
    'Клас X се свързва между проводниците, клас Y – към защитната земя. Клас Y не бива да дава накъсо, затова капацитетът му е малък.|Class X goes between the lines, class Y to protective earth. Class Y must not fail short, so its capacitance is small.',
    'Токът през Y към земята е ограничен от стандарта за уреда.|Earth current through Y is limited by the appliance standard.',
    limits: 'Виртуална схема. Използват се само сертифицирани елементи; обикновен кондензатор не ги замества.|Virtual circuit. Only certified parts may be used; an ordinary capacitor is no substitute.',
    src: 'aoe:9 iec60479',
    formula: r'I_Y = 2 π f C_Y U',
    tags: 'мрежов филтър ток на утечка заземяване EMI безопасност',
    demos: [
      acs(
        'Ток към земята при прекъснато заземяване',
        'Touch current with a broken earth',
        () => net(
          '''
          U vac 2,9,1 a 0 ; U=230 f=50
          CX capacitor 8,9,1 a 0 ; C=1e-7
          CY capacitor 14,6,1 a pe ; C=2.2e-9
          RB resistor 14,12,1 pe 0 ; R=2000''',
          rails: const {'a': 2, '0': 16},
        ),
        (c) {
          final x = 1 / (2 * pi * c.p('U', 'f') * c.p('CY', 'C'));
          return [
            cmp(
              'Ток през CY и човека RB',
              'Current through CY and the person RB',
              r'I_Y = \frac{U}{\sqrt{R_B^2 + (\frac{1}{ω C_Y})^2}}',
              'A',
              c.p('U', 'U') / sqrt(sq(c.p('RB', 'R')) + x * x),
              c.ac!.irms('RB'),
              tol: .001,
              nbg: 'Под 0,5 mA не се усеща от повечето хора.',
              nen: 'Below 0.5 mA most people feel nothing.',
            ),
            cmp(
              'Ток през CX',
              'Current through CX',
              r'I_X = ω C_X U',
              'A',
              2 * pi * c.p('U', 'f') * c.p('CX', 'C') * c.p('U', 'U'),
              c.ac!.irms('CX'),
              tol: .001,
            ),
          ];
        },
        knobs: const ['CY.C', 'CX.C', 'RB.R'],
        probes: const [Probe.i('RB', scale: 1000), Probe.i('CX', scale: 1000)],
      ),
    ],
  ),
  en(
    'cp.array',
    Cat.passive,
    Level.school,
    'Кондензаторна матрица|Capacitor array',
    'Няколко еднакви кондензатора в общ корпус. Изводите могат да са отделни или с обща точка.|Several equal capacitors in one package. The terminals may be separate or share a common point.',
    'Еднакви секции с малък паразитен капацитет между съседните.|Equal sections with a small parasitic capacitance between neighbours.',
    src: 'aoe:1 up2:8',
    formula: r'C_p = n C,  C_s = \frac{C}{n}',
    tags: 'сборка паралелно последователно обща шина network',
    demos: [
      sc(
        r'''
        n|брой секции|sections||4|2|8|int
        C|капацитет на секция|section capacitance|nF|100|0.1|1000|log
        C_x|паразитен между съседни|parasitic between neighbours|pF|2|0.1|20
        f|честота|frequency|MHz|1|0.01|100|log
        R|съпротивление на съседната верига|neighbour circuit resistance|Ω|50|10|10000|log''',
        r'''
        C_p|всички паралелно|all in parallel|F|n C
        C_s|всички последователно|all in series|F|\frac{C}{n}
        k|преслушване към съседната секция|crosstalk to the neighbour||\frac{2 π f C_x R}{\sqrt{1 + (2 π f C_x R)^2}}''',
        draw: (s) {
          final n = s['n'].round();
          for (var i = 0; i < n; i++) {
            final x = 200 + (i - (n - 1) / 2) * 36, k = .5 + .5 * sin(s.t * 3 - i * .8);
            s.line(Offset(x, 90), Offset(x, 142), C.steel, 2);
            s.line(Offset(x - 11, 142), Offset(x + 11, 142), Color.lerp(C.dim, C.orange, k)!, 4);
            s.line(Offset(x - 11, 154), Offset(x + 11, 154), Color.lerp(C.dim, C.blue, k)!, 4);
            s.line(Offset(x, 154), Offset(x, 206), C.steel, 2);
            s.mid('${i + 1}', Offset(x, 78), size: 11, c: C.dim);
          }
          final w = (n - 1) * 18.0;
          s.line(Offset(200 - w, 206), Offset(200 + w, 206), C.steel, 2);
          s.rect(Rect.fromLTRB(180 - w, 98, 220 + w, 196), C.line, w: 2, round: 5);
          s.mid(tr('обща шина', 'common terminal'), const Offset(200, 224), size: 11, c: C.dim);
          vals(s, ['C_p', 'C_s', 'k']);
        },
      ),
    ],
  ),
  en(
    'cp.varinductor',
    Cat.passive,
    Level.university,
    'Регулируема бобина|Adjustable inductor',
    'Феритна сърцевина се вкарва или изважда. Колкото повече е вътре, толкова по-голяма е индуктивността.|A ferrite core moves in or out. The deeper it sits, the greater the inductance.',
    'Приближение: L се променя линейно с вкараната част. Реалната крива се калибрира.|Approximation: L varies linearly with the inserted part. The real curve is calibrated.',
    src: 'pozar aoe',
    formula: r'L = L_0 (1 + (k - 1) x)',
    tags: 'феритна сърцевина настройка трептящ кръг slug tuned',
    demos: [
      sc(
        r'''
        L_0|индуктивност без сърцевина|inductance without core|µH|2|0.1|100|log
        k|нарастване при цяла сърцевина|increase with full core||4|1.2|30
        x|вкарана част|inserted fraction||0.5|0|1
        C|кондензатор в кръга|tank capacitor|pF|100|10|1000|log''',
        r'''
        L|индуктивност|inductance|H|L_0 (1 + (k - 1) x)
        f|резонансна честота|resonant frequency|Hz|\frac{1}{2 π \sqrt{L C}}''',
        draw: (s) {
          const x0 = 110.0, w = 160.0;
          final r = Rect.fromLTRB(x0 - 90 + 150 * s['x'], 126, x0 + 10 + 150 * s['x'], 146);
          s.rect(r, C.steel, fill: true, round: 3);
          for (var i = 0; i < 12; i++) {
            s.poly([for (var a = 0; a <= 12; a++) Offset(x0 + w * i / 12 + 8 * sin(pi * a / 6), 136 - 26 * cos(pi * a / 6))], C.orange, w: 2);
          }
          final pl = s.plot(const Rect.fromLTWH(60, 184, 310, 76), 0, 1, 0, s['L_0'] * s['k'] * 1e6 * 1.1, x: 'x', y: 'L, µH');
          pl.fn((x) => s['L_0'] * (1 + (s['k'] - 1) * x) * 1e6, C.teal);
          pl.dot(s['x'], s['L'] * 1e6, C.yellow);
          vals(s, ['L', 'f']);
        },
      ),
    ],
  ),
  en(
    'cp.saturable',
    Cat.passive,
    Level.advanced,
    'Насищаща се бобина|Saturable inductor',
    'При голям постоянен ток сърцевината се насища и индуктивността спада. Така токът управлява индуктивността.|A large direct current saturates the core and the inductance falls. So the current controls the inductance.',
    'Плавен модел на насищането без хистерезис.|Smooth saturation model without hysteresis.',
    src: 'mohan hyb',
    formula: r'L_d = \frac{dΨ}{dI}',
    tags: 'насищане диференциална индуктивност подмагнитване DC bias',
    demos: [
      sc(
        r'''
        L_0|индуктивност без ток|zero-bias inductance|mH|10|0.1|1000|log
        L_s|индуктивност при пълно насищане|fully saturated inductance|mH|0.5|0.01|50|log
        I_s|ток на насищане|saturation current|A|1|0.05|50|log
        I|постоянен ток|bias current|A|0.5|0|20''',
        r'''
        Ψ|пълен магнитен поток|flux linkage|Wb|L_s I + (L_0 - L_s) I_s \arctan(\frac{I}{I_s})
        L_d|диференциална индуктивност|differential inductance|H|L_s + \frac{L_0 - L_s}{1 + (\frac{I}{I_s})^2}|Тази стойност „вижда“ малкият променлив сигнал.|This is what a small AC signal sees.''',
        x: 'I',
        y: 'L_d',
      ),
    ],
  ),
  en(
    'cp.magamp',
    Cat.passive,
    Level.advanced,
    'Магнитен усилвател|Magnetic amplifier',
    'Малък постоянен ток решава кога сърцевината се насища. Преди насищане тя поема напрежението, след него го пуска към товара.|A small direct current decides when the core saturates. Before that the core takes the voltage, afterwards it passes to the load.',
    'Идеална правоъгълна сърцевина; активен товар; управлението намалява нужния поток линейно.|Ideal square-loop core; resistive load; the control reduces the required flux linearly.',
    src: 'mohan hyb',
    formula: r'\cos α = 1 - 2 k (1 - c)',
    tags: 'насищащ се реактор управление на мощност подмагнитване',
    demos: [
      sc(
        r'''
        U|ефективно напрежение|RMS voltage|V|50|10|400
        k|част от полувълната, която сърцевината поема|part of the half-wave the core absorbs||0.9|0.1|1
        c|степен на управление|control level||0.5|0|1
        R|товар|load|Ω|50|5|500|log''',
        r'''
        α|ъгъл на насищане|saturation angle|°|\arccos(1 - 2 k (1 - c))
        U_L|ефективно напрежение на товара|RMS load voltage|V|U \sqrt{1 - \frac{α}{π} + \frac{\sin(2 α)}{2 π}}
        P|мощност на товара|load power|W|\frac{U_L^2}{R}|Променя се с много малка управляваща мощност.|It is varied with very little control power.''',
        draw: (s) {
          final pl = s.plot(const Rect.fromLTWH(40, 84, 340, 176), 0, 4 * pi, -1.15, 1.15, x: 'ωt', y: 'u');
          bool on(double x) => x % pi >= s['α'];
          pl.fn((x) => sin(x), C.dim, n: 200);
          pl.fn((x) => on(x) ? sin(x) : 0, C.orange, n: 600);
          final x = s.t * 1.5 % (4 * pi);
          pl.dot(x, on(x) ? sin(x) : 0, C.yellow);
          s.text(
            on(x)
                ? tr('наситена: ток към товара', 'saturated: load conducts')
                : tr('ненаситена: поема напрежението', 'unsaturated: core holds the voltage'),
            const Offset(390, 14),
            align: 1,
            c: on(x) ? C.orange : C.dim,
            size: 11,
          );
          vals(s, ['α', 'U_L', 'P']);
        },
      ),
    ],
  ),
  en(
    'cp.centertap',
    Cat.passive,
    Level.school,
    'Трансформатор със среден извод|Centre-tapped transformer',
    'Средният извод дели вторичната намотка на две. Спрямо него двата края имат равни, но противоположни напрежения.|The centre tap splits the secondary in two. Relative to it the ends have equal but opposite voltages.',
    'Двете половини са симетрични; в схемата са показани като два еднакви трансформатора.|The halves are symmetric; the circuit shows them as two identical transformers.',
    src: 'chapman aoe',
    formula: r'U_{21} = -U_{22} = U_1 \frac{N_2}{N_1}',
    tags: 'двуполупериодно изправяне двуполярно захранване split secondary',
    demos: [
      acs(
        'Две напрежения в противофаза',
        'Two voltages in antiphase',
        () => net(
          '''
          U vac 2,11,1 a 0 ; U=24 f=50
          TR1 transformer 9,6 a 0 x m ; N1=200 N2=100
          TR2 transformer 9,16 a 0 m y ; N1=200 N2=100
          R1 resistor 15,6,1 x m ; R=100
          R2 resistor 15,16,1 m y ; R=100
          GND1 gnd 18,12 m''',
          rails: const {'0': 21},
        ),
        (c) {
          final n = c.p('TR1', 'N2') / c.p('TR1', 'N1'), n2 = c.p('TR2', 'N2') / c.p('TR2', 'N1');
          return [
            cmp('Горна половина', 'Upper half', r'U_{21} = U \frac{N_2}{N_1}', 'V', c.p('U', 'U') * n, c.ac!.urms('R1'), tol: .02),
            cmp('Долна половина', 'Lower half', r'U_{22} = U \frac{N_2}{N_1}', 'V', c.p('U', 'U') * n2, c.ac!.urms('R2'), tol: .02),
            _q('Между двата края', 'Between the ends', r'U_{21} + U_{22}', c.ac!.urms('R1') + c.ac!.urms('R2'), 'V'),
          ];
        },
        knobs: const ['U.U', 'R1.R', 'TR2.N2'],
        probes: const [
          Probe.u('R1'),
          Probe.u('R2', pins: (1, 0), label: 'u(y)'),
        ],
      ),
    ],
  ),
  en(
    'cp.ct',
    Cat.passive,
    Level.university,
    'Токов трансформатор|Current transformer',
    'Голям ток минава през малко навивки, а във вторичната тече точно намален ток. Така се измерва безопасно и изолирано.|A large current flows in few turns and an exactly reduced current flows in the secondary. This allows isolated measurement.',
    'Малък товар (бурден) и малък намагнитващ ток.|Small burden and small magnetising current.',
    limits: 'Вторичната никога не се оставя отворена под ток: напрежението ѝ става опасно високо.|Never leave the secondary open with primary current: its voltage becomes dangerously high.',
    src: 'chapman',
    formula: r'I_2 = I_1 \frac{N_1}{N_2}',
    tags: 'бурден измерване на ток клещи изолация CT',
    demos: [
      acs(
        'Измерване на тока на товара',
        'Measuring the load current',
        () => net(
          '''
          U vac 2,9,1 a 0 ; U=230 f=50
          R1 resistor 7,4 a b ; R=23 Rθ=0.1
          TR1 transformer 13,9 b 0 s g ; N1=10 N2=1000 L1=0.01
          R2 resistor 19,9,1 s g ; R=10
          GND1 gnd 17,14 g''',
          rails: const {'0': 14},
        ),
        (c) {
          final i = c.ac!.irms('R1'), n = c.p('TR1', 'N1') / c.p('TR1', 'N2'), w = 2 * pi * c.p('U', 'f');
          return [
            _q('Първичен ток', 'Primary current', r'I_1', i, 'A'),
            cmp('Вторичен ток', 'Secondary current', r'I_2 = I_1 \frac{N_1}{N_2}', 'A', i * n, c.ac!.irms('R2'), tol: .02),
            _q('Напрежение за уреда', 'Voltage for the meter', r'U_2 = I_2 R_2', c.ac!.urms('R2'), 'V'),
            _q(
              'Ако веригата се отвори (линеен модел)',
              'If the circuit opens (linear model)',
              r'U ≈ I_1 ω L_1 \frac{N_2}{N_1}',
              i * w * c.p('TR1', 'L1') / n,
              'V',
            ),
          ];
        },
        knobs: const ['R1.R', 'R2.R'],
        probes: const [Probe.i('R1'), Probe.i('R2', scale: 100)],
      ),
    ],
  ),
  en(
    'cp.vt',
    Cat.passive,
    Level.university,
    'Измервателен трансформатор за напрежение|Voltage transformer',
    'Намалява високо напрежение в точно отношение, за да го измери обикновен уред.|It lowers a high voltage in an exact ratio so an ordinary meter can read it.',
    'Работи почти на празен ход; вторичната се заземява.|Works almost unloaded; the secondary is earthed.',
    src: 'chapman',
    formula: r'U_2 = U_1 \frac{N_2}{N_1}',
    tags: 'напреженов трансформатор грешка бурден PT VT',
    demos: [
      acs(
        '400 V към 20 V',
        '400 V to 20 V',
        () => net(
          '''
          U vac 2,9,1 a 0 ; U=400 f=50
          TR1 transformer 9,9 a 0 s g ; N1=2000 N2=100 L1=20 r1=20 r2=0.2
          R1 resistor 15,9,1 s g ; R=2000
          GND1 gnd 13,14 g''',
          rails: const {'0': 14},
        ),
        (c) {
          final th = c.p('U', 'U') * c.p('TR1', 'N2') / c.p('TR1', 'N1'), u = c.ac!.urms('R1');
          return [
            cmp('Вторично напрежение', 'Secondary voltage', r'U_2 = U_1 \frac{N_2}{N_1}', 'V', th, u, tol: .01),
            say(
              'Грешка на отношението',
              'Ratio error',
              r'ε = \frac{U_2 - U_{2,id}}{U_{2,id}}',
              '${fmt((u / th - 1) * 100, 3)} %',
              '${fmt((u / th - 1) * 100, 3)} %',
            ),
          ];
        },
        knobs: const ['U.U', 'R1.R', 'TR1.r2'],
        probes: const [Probe.u('R1'), Probe.u('U', scale: .05)],
      ),
    ],
  ),
  en(
    'cp.emifilter',
    Cat.passive,
    Level.advanced,
    'Филтър за електромагнитни смущения|EMI filter',
    'Двойният дросел пропуска работния ток, но спира смущенията, които текат в еднаква посока по двата проводника.|The coupled choke passes the working current but blocks noise flowing the same way in both wires.',
    'Симетрична схема; източник на смущения с малко съпротивление.|Symmetric circuit; low-impedance noise source.',
    src: 'aoe:9 mohan',
    formula: r'L_{CM} = L (1 + k),  L_{DM} = L (1 - k)',
    tags: 'синфазен диференциален дросел Y кондензатор common mode choke EMC',
    demos: [
      for (final dm in [false, true])
        acs(
          dm ? 'Диференциално смущение' : 'Синфазно смущение',
          dm ? 'Differential-mode noise' : 'Common-mode noise',
          () => net('''
            U1 vac 2,7,1 a 0 ; U=1 f=100000
            U2 vac 2,15,${dm ? '1 0 b' : '3 b 0'} ; U=1 f=100000
            TR1 transformer 9,11,1 a x b y ; N1=20 N2=20 L1=0.001 k=0.98 r1=0.05 r2=0.05
            C1 capacitor 16,7,1 x 0 ; C=4.7e-9
            C2 capacitor 16,15,1 y 0 ; C=4.7e-9
            R1 resistor 21,7,1 x 0 ; R=50
            R2 resistor 21,15,1 y 0 ; R=50'''),
          (c) {
            final w = 2 * pi * c.p('U1', 'f'),
                l = c.p('TR1', 'L1') * (dm ? 1 - c.p('TR1', 'k') : 1 + c.p('TR1', 'k')),
                g = 1 / c.p('R1', 'R'),
                b = w * c.p('C1', 'C');
            // Половин схема: L_eff последователно с R || C.
            final den = g * g + b * b, re = g / den, im = -b / den, u = c.p('U1', 'U') * sqrt((re * re + im * im) / (sq(re + .05) + sq(im + w * l)));
            final same = c.p('R1', 'R') == c.p('R2', 'R');
            return [
              _q('Действаща индуктивност', 'Effective inductance', dm ? r'L_{DM} = L (1 - k)' : r'L_{CM} = L (1 + k)', l, 'H'),
              if (same)
                cmp(
                  'Остатъчно смущение',
                  'Residual noise',
                  r'U = U_1 ¦\frac{Z}{Z + j ω L}¦,  Z = \frac{R}{1 + j ω R C}',
                  'V',
                  u,
                  c.ac!.urms('R1'),
                  tol: .01,
                ),
              say(
                'Внесено затихване',
                'Attenuation',
                r'20 \lg \frac{U_1}{U}',
                '${fmt(20 * log(c.p('U1', 'U') / c.ac!.urms('R1')) / ln10, 3)} dB',
                '${fmt(20 * log(c.p('U1', 'U') / c.ac!.urms('R1')) / ln10, 3)} dB',
              ),
            ];
          },
          knobs: const ['TR1.k', 'TR1.L1'],
          probes: const [Probe.u('R1'), Probe.u('U1')],
        ),
    ],
  ),
  en(
    'cp.heater',
    Cat.passive,
    Level.school,
    'Нагревател|Heating element',
    'Нихромовата жица превръща електрическата мощност в топлина и се загрява, докато отдаде толкова, колкото получава.|Nichrome wire turns electric power into heat and warms until it gives off as much as it receives.',
    'Линейна зависимост R(T) и постоянно топлинно съпротивление към въздуха.|Linear R(T) and constant thermal resistance to air.',
    src: 'cp:20 sadiku',
    formula: r'P = \frac{U^2}{R}',
    tags: 'нихром реотан джаулова топлина котлон температура',
    demos: [
      sc(
        r'''
        U|напрежение|voltage|V|230|5|250
        R_0|съпротивление при 20 °C|resistance at 20 °C|Ω|50|2|500|log
        a|температурен коефициент|temperature coefficient|1/K|0.00017|0|0.005
        θ|топлинно съпротивление|thermal resistance|K/W|0.6|0.05|5|log''',
        r'''
        P_0|мощност в първия миг|power at the first instant|W|\frac{U^2}{R_0}
        ΔT|прегряване в установен режим|steady temperature rise|K|\frac{2 P_0 θ}{1 + \sqrt{1 + 4 a P_0 θ}}
        R|съпротивление на горещата жица|hot resistance|Ω|R_0 (1 + a ΔT)
        P|установена мощност|steady power|W|\frac{U^2}{R}''',
        draw: (s) {
          final k = clamp01((s['ΔT'] - 350) / 650), c = Color.lerp(C.steel, const Color(0xFFFF5A1F), k)!;
          for (var i = 0; i < 9; i++) {
            final x = 90 + 28.0 * i;
            s.poly([Offset(x, 150), Offset(x + 7, 110), Offset(x + 21, 190), Offset(x + 28, 150)], c, w: 4);
            if (k > 0) s.glow(Offset(x + 14, 150), 34 * k, const Color(0xFFFF7A2F));
          }
          for (var i = 0; i < 6; i++) {
            final h = (s.t * .5 + i / 6) % 1;
            s.poly(
              [for (var a = 0; a <= 10; a++) Offset(110 + 38.0 * i + 4 * sin(a * .9 + s.t * 3), 100 - 40 * h - 2.0 * a)],
              C.orange.withValues(alpha: (1 - h) * clamp01(s['P'] / 500)),
              w: 2,
            );
          }
          s.mid('T ≈ ${fmt(20 + s['ΔT'], 3)} °C', const Offset(200, 226), size: 14, c: C.orange, bold: true);
          vals(s, ['P_0', 'R', 'P']);
        },
      ),
    ],
  ),
  en(
    'sn.humistor',
    Cat.sensors,
    Level.university,
    'Хумистор|Humistor',
    'Слой, чието съпротивление рязко намалява с влажността. Захранва се с променливо напрежение, за да не се разруши.|A layer whose resistance falls steeply with humidity. It is driven with AC so it does not degrade.',
    'Експоненциално приближение при постоянна температура.|Exponential approximation at constant temperature.',
    limits: _data,
    src: 'fraden',
    formula: r'R = R_{50} \e{-a (φ - 50)}',
    tags: 'резистивен датчик за влажност RH полимер',
    demos: [
      sc(
        r'''
        φ|относителна влажност (в проценти)|relative humidity (percent)||50|20|95
        R_5|съпротивление при 50 %|resistance at 50 %|kΩ|60|5|500|log
        a|стръмност (за процент)|slope (per percent)||0.09|0.03|0.15
        R_1|резистор на делителя|divider resistor|kΩ|60|5|500|log
        U|ефективно напрежение|RMS voltage|V|1|0.5|3''',
        r'''
        R|съпротивление на датчика|sensor resistance|Ω|R_5 \e{-a (φ - 50)}
        U_1|напрежение върху R1|voltage on R1|V|U \frac{R_1}{R_1 + R}|Делителят изправя кривата близо до средата на обхвата.|The divider straightens the curve near mid-range.''',
        x: 'φ',
        y: 'U_1',
      ),
    ],
  ),
  en(
    'cp.ceramicfilter',
    Cat.passive,
    Level.university,
    'Керамичен филтър|Ceramic filter',
    'Пиезокерамиката трепти само около една честота. Затова пропуска тясна лента, например междинната честота на радиоприемник.|Piezo-ceramic vibrates only near one frequency. It passes a narrow band, such as a radio’s intermediate frequency.',
    'Един последователен резонатор; реалните филтри са от няколко свързани.|A single series resonator; real filters couple several.',
    limits: _data,
    src: 'pozar aoe',
    formula: r'f_0 = \frac{1}{2 π \sqrt{L C}},  B = \frac{R}{2 π L}',
    tags: 'междинна честота 455 kHz 10,7 MHz лентов филтър',
    demos: [
      acs(
        'Лентов филтър с резонатор',
        'Resonator band-pass filter',
        () => loop(
          Ser([
            r('R1', 150),
            const El('BQ1', 'ceramicRes', {'C': 2.4467e-11, 'Ls': 5e-3, 'r': 30, 'Cp': 5e-11}),
            r('R2', 150),
          ]),
          type: 'vac',
          p: const {'U': 1, 'f': 455000},
        ),
        (c) {
          final l = c.p('BQ1', 'Ls'), k = c.p('BQ1', 'C'), rs = c.p('R1', 'R') + c.p('R2', 'R') + c.p('BQ1', 'r'), f0 = 1 / (2 * pi * sqrt(l * k));
          double g(double f) => c.uAt('R2', f).abs / c.uAt('U', f).abs;
          final il = -20 * log(2 * g(f0) * c.p('R2', 'R') / c.p('R2', 'R')) / ln10;
          final lo = bisect((f) => g(f) / g(f0) - 1 / sqrt(2), f0 * .7, f0), b = rs / (2 * pi * l);
          return [
            _q('Средна честота', 'Centre frequency', r'f_0 = \frac{1}{2 π \sqrt{L C}}', f0, 'Hz'),
            cmp(
              'Долна граница на лентата',
              'Lower band edge',
              r'f_1 ≈ f_0 - \frac{B}{2},  B = \frac{R_1 + R_2 + r}{2 π L}',
              'Hz',
              f0 - b / 2,
              lo,
              tol: .02,
            ),
            if ((c.p('R1', 'R') - c.p('R2', 'R')).abs() < 1)
              say('Загуба при f₀', 'Insertion loss at f₀', null, '${fmt(il, 3)} dB', '${fmt(il, 3)} dB'),
            _q('Изход при зададената честота', 'Output at the set frequency', null, c.ac!.urms('R2'), 'V'),
          ];
        },
        knobs: const ['U.f'],
        probes: const [Probe.u('R2'), Probe.u('U')],
      ),
    ],
  ),
  en(
    'sd.tunnel',
    Cat.semi,
    Level.advanced,
    'Тунелен диод|Tunnel diode',
    'Електроните тунелират през тънък преход. В част от характеристиката токът намалява, когато напрежението расте.|Electrons tunnel through a thin junction. Over part of the curve the current falls as voltage rises.',
    'Отрицателно е диференциалното съпротивление dU/dI, а не отношението U/I.|The differential resistance dU/dI is negative, not the ratio U/I.',
    limits: _data,
    src: 'sze',
    formula: r'I = I_p \frac{U}{U_p} \e{1 - \frac{U}{U_p}} + I_s \e{\frac{U}{n U_T}}',
    tags: 'Есаки отрицателно диференциално съпротивление СВЧ генератор',
    demos: [
      sc(
        r'''
        U|напрежение|voltage|mV|120|0|550
        I_p|върхов ток|peak current|mA|5|0.5|50|log
        U_p|напрежение на върха|peak voltage|mV|65|40|120
        I_s|ток на насищане|saturation current|nA|1|0.01|10|log''',
        r'''
        I|ток|current|A|I_p \frac{U}{U_p} \e{1 - \frac{U}{U_p}} + I_s \e{\frac{U}{0.03878}}|n U_T = 1,5 · 25,85 mV при 300 K.|n U_T = 1.5 · 25.85 mV at 300 K.
        g|диференциална проводимост|differential conductance|S|\frac{I_p}{U_p} (1 - \frac{U}{U_p}) \e{1 - \frac{U}{U_p}} + \frac{I_s}{0.03878} \e{\frac{U}{0.03878}}|Отрицателна между върха и долината.|Negative between the peak and the valley.''',
        draw: (s) {
          double i(double u) => (s['I_p'] * u / s['U_p'] * exp(1 - u / s['U_p']) + s['I_s'] * exp(u / .03878)) * 1e3;
          final top = s['I_p'] * 1e3 * 1.6, pl = s.plot(const Rect.fromLTWH(56, 70, 320, 190), 0, 550, 0, top, x: 'U, mV', y: 'I, mA');
          double g(double u) => i(u + 1e-5) - i(u - 1e-5);
          (double, double)? last;
          for (var n = 0; n <= 220; n++) {
            final u = n * .0025, y = i(u);
            if (y > top) break;
            if (last != null) pl.pts([last, (u * 1e3, y)], g(u) < 0 ? C.red : C.teal);
            last = (u * 1e3, y);
          }
          if (s['I'] * 1e3 < top) pl.dot(s['U'] * 1e3, s['I'] * 1e3, C.yellow, guides: true);
          s.text(
            s['g'] < 0
                ? tr('отрицателно диф. съпротивление', 'negative differential resistance')
                : tr('положително диф. съпротивление', 'positive differential resistance'),
            const Offset(390, 14),
            align: 1,
            c: s['g'] < 0 ? C.red : C.teal,
            size: 11.5,
          );
          vals(s, ['I', 'g']);
        },
      ),
    ],
  ),
  en(
    'sd.pin',
    Cat.semi,
    Level.advanced,
    'PIN диод|PIN diode',
    'Между P и N има дебел чист слой. При висока честота диодът е резистор, който постоянният ток управлява.|A thick intrinsic layer lies between P and N. At high frequency the diode is a resistor controlled by the bias current.',
    'Честотата е много по-голяма от 1/τ; ВЧ токът е по-малък от заряда в I слоя.|Frequency much greater than 1/τ; the RF current is small compared with the stored charge.',
    limits: _data,
    src: 'pozar sze',
    formula: r'R = \frac{W^2}{2 μ τ I}',
    tags: 'ВЧ ключ атенюатор управляемо съпротивление',
    demos: [
      sc(
        r'''
        I|ток на управление|bias current|mA|10|0.01|100|log
        W|дебелина на I слоя|I-layer thickness|µm|50|5|200
        τ|време на живот|carrier lifetime|µs|1|0.05|10|log
        μ|подвижност|mobility|cm²/(V·s)|610|300|1500
        f|честота|frequency|MHz|500|10|10000|log''',
        r'''
        Q|натрупан заряд|stored charge|C|I τ
        R|ВЧ съпротивление|RF resistance|Ω|\frac{W^2}{2 μ Q}
        A|затихване в 50 Ω линия (dB)|loss in a 50 Ω line (dB)||20 \lg (1 + \frac{R}{100})
        f_m|най-ниска работна честота|lowest usable frequency|Hz|\frac{10}{2 π τ}|Под нея диодът започва да изправя сигнала.|Below it the diode starts to rectify the signal.''',
        x: 'I',
        y: 'R',
      ),
    ],
  ),
  en(
    'sd.apd',
    Cat.semi,
    Level.advanced,
    'Лавинен фотодиод|Avalanche photodiode',
    'Всеки фотоелектрон създава нови двойки в силно поле. Токът се умножава десетки пъти още в диода.|Each photoelectron creates new pairs in a strong field. The current multiplies tens of times inside the diode.',
    'Обратно напрежение под пробивното; M зависи и от температурата.|Reverse voltage below breakdown; M also depends on temperature.',
    limits: _data,
    src: 'agrawal sze',
    formula: r'M = \frac{1}{1 - (\frac{U}{U_B})^n}',
    tags: 'APD усилване шум фактор на излишък LIDAR оптична връзка',
    demos: [
      sc(
        r'''
        U|обратно напрежение|reverse voltage|V|135|10|149
        U_B|пробивно напрежение|breakdown voltage|V|150|150|400
        n|показател|exponent||1.5|1|6
        P|светлинна мощност|optical power|nW|10|0.1|1000|log
        S|чувствителност без умножение|unity-gain responsivity|A/W|0.5|0.1|1
        k|отношение на йонизациите|ionisation ratio||0.02|0.001|1|log''',
        r'''
        M|умножение|multiplication||\frac{1}{1 - (\frac{U}{U_B})^n}
        I|фототок|photocurrent|A|M S P
        F|фактор на излишния шум|excess noise factor||k M + (1 - k) (2 - \frac{1}{M})|Твърде голямо M усилва шума повече от сигнала.|Too large an M amplifies noise more than signal.''',
        x: 'U',
        y: 'M',
      ),
    ],
  ),
  en(
    'sd.currentdiode',
    Cat.semi,
    Level.university,
    'Диод за постоянен ток|Current-limiting diode',
    'Полеви транзистор с гейт, свързан към сорса. Над няколко волта токът почти не зависи от напрежението.|A JFET with gate tied to source. Above a few volts the current hardly depends on voltage.',
    'Напрежението трябва да е между коляното и пробива.|The voltage must lie between the knee and breakdown.',
    src: 'aoe:3 sedra',
    formula: r'I = I_{DSS} (1 + λ U_{DS})',
    tags: 'CLD CRD JFET стабилизатор на ток',
    demos: [
      dc(
        'Постоянен ток през променлив товар',
        'Constant current through a varying load',
        () => net(
          '''
          U vdc 2,9,1 a 0 ; U=15
          VT1 njfet 9,6 a s s ; Idss=5e-3 Up=-2
          R1 resistor 10,12,1 s 0 ; R=500''',
          rails: const {'a': 2, '0': 16},
        ),
        knobs: const ['R1.R', 'U.U', 'VT1.Idss'],
        steps: (c) {
          final v = c.dcAt('VT1').v[0] - c.dcAt('VT1').v[2], i = c.dcAt('R1').cur, ok = v > -c.p('VT1', 'Up');
          return [
            _q('Напрежение върху диода', 'Voltage across the diode', null, v, 'V'),
            if (ok)
              cmp('Ток', 'Current', r'I = I_{DSS} (1 + λ U_{DS})', 'A', c.p('VT1', 'Idss') * (1 + c.p('VT1', 'λ') * v), i, tol: .001)
            else
              say(
                'Под коляното',
                'Below the knee',
                null,
                'Напрежението не стига и токът пада до ${fq(i, 'A', 3)}.',
                'The voltage is too small and the current drops to ${fq(i, 'A', 3)}.',
              ),
          ];
        },
      ),
    ],
  ),
  en(
    'sd.srd',
    Cat.semi,
    Level.advanced,
    'Диод с рязко възстановяване|Step-recovery diode',
    'В права посока диодът събира заряд. При обръщане провежда, докато го изчерпи, и после прекъсва изключително бързо.|Forward current stores charge. After reversal the diode conducts until it is gone, then turns off extremely fast.',
    'Правият ток тече много по-дълго от τ.|Forward current flows much longer than τ.',
    limits: _data,
    src: 'pozar sze',
    formula: r't_s = τ \ln(1 + \frac{I_F}{I_R})',
    tags: 'SRD генератор на гребен къси импулси умножител на честота snap',
    demos: [
      sc(
        r'''
        I_F|прав ток|forward current|mA|20|1|200|log
        I_R|обратен ток|reverse current|mA|50|1|500|log
        τ|време на живот|carrier lifetime|ns|50|5|500|log
        t_r|време на прекъсване|transition time|ps|100|30|500''',
        r'''
        Q|натрупан заряд|stored charge|C|I_F τ
        t_s|време на обратна проводимост|storage time|s|τ \ln(1 + \frac{I_F}{I_R})
        f_m|най-висока полезна честота|highest useful frequency|Hz|\frac{0.35}{t_r}''',
        draw: (s) {
          final ts = s['t_s'] * 1e9,
              w = max(ts * 2, 4.0),
              pl = s.plot(const Rect.fromLTWH(56, 80, 320, 180), -w * .4, w, -s['I_R'] * 1250, s['I_F'] * 1250, x: 't, ns', y: 'I, mA');
          double i(double t) => t < 0 ? s['I_F'] * 1e3 : (t < ts ? -s['I_R'] * 1e3 : -s['I_R'] * 1e3 * exp(-(t - ts) / (s['t_r'] * 1e9 / 2.2)));
          pl.fn(i, C.orange, n: 800);
          final t = -w * .4 + (s.t * .25 % 1) * w * 1.4;
          pl.dot(t, i(t), C.yellow);
          vals(s, ['Q', 't_s', 'f_m']);
        },
      ),
    ],
  ),
  en(
    'sd.shockley4',
    Cat.semi,
    Level.university,
    'Диод на Шокли (четирислоен)|Shockley four-layer diode',
    'Четири слоя P-N-P-N. До прага не провежда, после се отпушва рязко и остава отпушен, докато токът не падне.|Four P-N-P-N layers. It blocks up to a threshold, then switches on sharply and stays on until the current drops.',
    'В схемата е показан еквивалент: тиристор, отпушван от ценеров диод. Не е същото като „уравнението на Шокли“.|The circuit shows an equivalent: an SCR triggered by a Zener. Not the same as the “Shockley equation”.',
    src: 'sze sedra',
    formula: r'U > U_{BO},  I > I_H',
    tags: 'PNPN динистор праг релаксационен генератор breakover',
    demos: [
      tran(
        'Релаксационен генератор',
        'Relaxation oscillator',
        () => net(
          '''
          U vdc 2,10,1 a 0 ; U=60
          R1 resistor 7,5 a c ; R=47000
          C1 capacitor 11,10,1 c 0 ; C=1e-6
          VS1 scr 17,9,1 c k g ; Igt=1e-4 Ih=1e-2 Ron=0.5
          D1 zener 22,6,3 g c ; Uz=30
          R2 resistor 17,15,1 k 0 ; R=20''',
          rails: const {'0': 18},
        ),
        (p) => 3 * p('R1', 'R') * p('C1', 'C'),
        (c) {
          double u(double t) => c.at('C1', t).u;
          final e = c.end;
          final (lo, hi) = c.range(u, e * .3, e, 6000);
          final T = c.period(u, (lo + hi) / 2, e * .05, e, 6000);
          return [
            _q('Напрежение на включване', 'Breakover voltage', r'U_{BO}', hi, 'V'),
            _q('Напрежение, при което изгасва', 'Voltage at turn-off', null, lo, 'V'),
            if (hi < c.p('U', 'U') - 1)
              cmp(
                'Период',
                'Period',
                r'T = R_1 C_1 \ln \frac{U - U_1}{U - U_{BO}}',
                's',
                c.p('R1', 'R') * c.p('C1', 'C') * log((c.p('U', 'U') - lo) / (c.p('U', 'U') - hi)),
                T,
                tol: .03,
              ),
          ];
        },
        n: 6000,
        knobs: const ['R1.R', 'C1.C'],
        probes: const [Probe.u('C1'), Probe.u('R2')],
      ),
    ],
  ),
  en(
    'sd.bridge3',
    Cat.semi,
    Level.university,
    'Трифазен изправителен мост|Three-phase rectifier bridge',
    'Шест диода свързват към товара винаги двете фази с най-голяма разлика. Напрежението пулсира слабо, 6 пъти за период.|Six diodes always connect the two phases with the largest difference. The ripple is small, 6 times per period.',
    'Симетрични фази, активен товар, без индуктивност на мрежата.|Balanced phases, resistive load, no line inductance.',
    src: 'mohan',
    formula: r'U_d = \frac{3 \sqrt{6}}{π} U_f - 2 U_D',
    tags: 'шестпулсен Ларионов изправител алтернатор B6',
    demos: [
      tran(
        'Шест диода',
        'Six diodes',
        () => net(
          '''
          U1 vac 3,6,2 a n ; U=12 f=50 φ=0
          U2 vac 3,11,2 b n ; U=12 f=50 φ=-120
          U3 vac 3,16,2 c n ; U=12 f=50 φ=120
          D1 diode 11,5,3 a p
          D3 diode 15,5,3 b p
          D5 diode 19,5,3 c p
          D4 diode 11,18,3 0 a
          D6 diode 15,18,3 0 b
          D2 diode 19,18,3 0 c
          R1 resistor 24,11,1 p 0 ; R=50 Rθ=1''',
          rails: const {'p': 1, '0': 22},
        ),
        (p) => .06,
        (c) {
          double u(double t) => c.at('R1', t).u;
          final e = c.end;
          final (lo, hi) = c.range(u, .02, e, 3000);
          final vd = 2 * _vd(c.mean(u, .02, .04) / c.p('R1', 'R'));
          return [
            _q('Идеално средно напрежение', 'Ideal mean voltage', r'\frac{3 \sqrt{6}}{π} U_1', 3 * sqrt(6) / pi * c.p('U1', 'U'), 'V'),
            cmp(
              'Средно напрежение',
              'Mean voltage',
              r'U_d = \frac{3 \sqrt{6}}{π} U_1 - 2 U_D',
              'V',
              3 * sqrt(6) / pi * c.p('U1', 'U') - vd,
              c.mean(u, .02, .04, 4000),
              tol: .01,
            ),
            cmp(
              'Честота на пулсациите',
              'Ripple frequency',
              r'f_r = 6 f',
              'Hz',
              6 * c.p('U1', 'f'),
              1 / c.period(u, (lo + hi) / 2, .005, e),
              tol: .01,
            ),
            say(
              'Размах на пулсациите',
              'Ripple',
              r'\frac{ΔU}{U_d}',
              '${fmt((hi - lo) / c.mean(u, .02, .04) * 100, 3)} %',
              '${fmt((hi - lo) / c.mean(u, .02, .04) * 100, 3)} %',
            ),
          ];
        },
        n: 4000,
        knobs: const ['R1.R'],
        probes: const [Probe.u('R1'), Probe.i('D1', scale: 10)],
      ),
    ],
  ),
  en(
    'sd.ujt',
    Cat.semi,
    Level.university,
    'Еднопреходен транзистор (UJT)|Unijunction transistor (UJT)',
    'Емитерът не провежда, докато напрежението му не достигне част η от захранването. После кондензаторът се разрежда рязко.|The emitter blocks until its voltage reaches a fraction η of the supply. Then the capacitor discharges abruptly.',
    'R е достатъчно голям, за да изгасне при долинния ток, и достатъчно малък, за да достигне върховия.|R is large enough to turn off at the valley current and small enough to reach the peak current.',
    limits: _data,
    src: 'sedra sze',
    formula: r'T ≈ R C \ln \frac{1}{1 - η}',
    tags: 'релаксационен генератор 2N2646 отрицателно съпротивление',
    demos: [
      sc(
        r'''
        U|захранване|supply|V|12|5|30
        η|вътрешно отношение|intrinsic standoff ratio||0.65|0.5|0.82
        R|резистор|resistor|kΩ|47|3|1000|log
        C|кондензатор|capacitor|µF|0.1|0.001|10|log
        U_v|долинно напрежение|valley voltage|V|1.5|0.5|2.5''',
        r'''
        U_p|върхово напрежение|peak voltage|V|η U + 0.6
        T|период|period|s|R C \ln \frac{U - U_v}{U - U_p}
        f|честота|frequency|Hz|\frac{1}{T}''',
        draw: (s) => _relax(s, s['U'], s['U_v'], s['U_p']),
      ),
    ],
  ),
  en(
    'sd.put',
    Cat.semi,
    Level.university,
    'Програмируем UJT (PUT)|Programmable UJT (PUT)',
    'Тиристор с гейт при анода. Прагът му се избира с два външни резистора.|A thyristor with an anode-side gate. Two external resistors set its threshold.',
    'Отпушва се, когато анодът надвиши гейта с около 0,6 V; изгасва под тока на задържане.|It turns on when the anode exceeds the gate by about 0.6 V and off below the holding current.',
    limits: _data,
    src: 'sze aoe',
    formula: r'U_p = U \frac{R_1}{R_1 + R_2} + 0.6',
    tags: '2N6027 праг делител дълги времена таймер',
    demos: [
      sc(
        r'''
        U|захранване|supply|V|12|5|30
        R_1|резистор гейт–маса|gate–ground resistor|kΩ|27|1|68|log
        R_2|резистор гейт–плюс|gate–supply resistor|kΩ|15|15|1000|log
        R|времезадаващ резистор|timing resistor|kΩ|100|10|10000|log
        C|кондензатор|capacitor|µF|0.1|0.001|100|log''',
        r'''
        η|програмирано отношение|programmed ratio||\frac{R_1}{R_1 + R_2}
        U_p|праг|threshold|V|U η + 0.6
        T|период (при изгасване на 1 V)|period (turn-off at 1 V)|s|R C \ln \frac{U - 1}{U (1 - η) - 0.6}|Период съществува само за 1 V < U_p < U.|A period exists only for 1 V < U_p < U.''',
        domains: {
          'T': DomainRule(
            const Tx(
              'Няма периодично трептене в този модел: необходимо е 1 V < U_p < U.',
              'No periodic oscillation in this model: 1 V < U_p < U is required.',
            ),
            (v, _) => 1 < v['U'] * v['η'] + .6 && v['U'] * v['η'] + .6 < v['U'],
          ),
        },
        draw: (s) => _relax(s, s['U'], 1, s['U_p']),
      ),
    ],
  ),
  en(
    'sd.sith',
    Cat.semi,
    Level.advanced,
    'Тиристор със статична индукция|Static-induction thyristor',
    'Каналът провежда без сигнал. Отрицателно напрежение на гейта вдига бариера и го запушва.|The channel conducts with no signal. A negative gate voltage raises a barrier and turns it off.',
    'Запушването се описва с постоянен коефициент на усилване по напрежение μ.|Blocking is described by a constant voltage blocking gain μ.',
    limits: _data,
    src: 'mohan sze',
    formula: r'U_{max} = μ ¦U_G¦',
    tags: 'SITh FCT нормално отпушен гейт блокиране',
    demos: [
      sc(
        r'''
        U_G|отрицателно напрежение на гейта (по модул)|negative gate voltage (magnitude)|V|10|0|40
        μ|усилване при запушване|blocking gain||80|10|300
        U_D|напрежение на анода|anode voltage|V|600|10|2000
        Q|натрупан заряд при провеждане|stored charge when on|µC|50|1|500|log
        I_G|импулс на гейта|gate pulse current|A|50|1|500|log''',
        r'''
        U_m|запушвано напрежение|blocked voltage|V|μ U_G
        k|запас|margin||\frac{U_m}{U_D}|Над 1 – запушен, под 1 – провежда.|Above 1 it blocks, below 1 it conducts.
        t_s|време за изчерпване на заряда|charge-removal time|s|\frac{Q}{I_G}''',
        x: 'U_G',
        y: 'U_m',
      ),
    ],
  ),
  en(
    'sd.scs',
    Cat.semi,
    Level.advanced,
    'Кремниев управляем ключ (SCS)|Silicon controlled switch (SCS)',
    'Два свързани транзистора се отпушват взаимно. Импулс на единия гейт включва, отвеждане на тока му изключва.|Two linked transistors keep each other on. A pulse on one gate turns it on, removing its current turns it off.',
    'Двутранзисторен модел PNP+NPN; постоянни β.|Two-transistor PNP+NPN model; constant β.',
    limits: _data,
    src: 'sze sedra',
    formula: r'β_1 β_2 > 1',
    tags: 'четирислоен две управления тетрод тиристор латч latch',
    demos: [
      tran(
        'Включване и изключване с импулс',
        'Turning on and off with pulses',
        () => net(
          '''
          U vdc 2,12,1 v 0 ; U=12
          R1 resistor 17,5,1 v a ; R=1000
          VT1 pnp 16,10,0 g b a ; β=50
          VT2 npn 16,18 b g 0 ; β=100
          R3 resistor 10,20,1 g 0 ; R=10000
          S1 tswitch 6,8,1 v x ; t0=0.001 tw=0.0005
          R2 resistor 6,14,1 x g ; R=22000
          S2 tswitch 24,20,1 g 0 ; t0=0.005 tw=0.0005
          C1 capacitor 28,20,1 g 0 ; C=1e-9
          C2 capacitor 10,8,1 v b ; C=1e-9''',
          rails: const {'v': 1, '0': 24},
        ),
        (p) => 8e-3,
        (c) {
          double i(double t) => c.at('R1', t).cur;
          return [
            _q('Ток преди импулса', 'Current before the pulse', null, i(5e-4).abs() < 1e-7 ? 0 : i(5e-4), 'A'),
            cmp(
              'Ток след включване (импулсът е свършил)',
              'Current after turn-on (pulse over)',
              r'I = \frac{U - U_{on}}{R_1}',
              'A',
              (c.p('U', 'U') - .8) / c.p('R1', 'R'),
              i(4e-3),
              tol: .02,
            ),
            _q('Ток след изключване', 'Current after turn-off', null, i(7e-3).abs() < 1e-7 ? 0 : i(7e-3), 'A'),
          ];
        },
        n: 3000,
        alignKnownEdges: true,
        knobs: const ['R1.R', 'VT1.β'],
        probes: const [
          Probe.i('R1', scale: 1000),
          Probe.u('R3', label: 'u(G)'),
        ],
      ),
    ],
  ),
  en(
    'sd.lascr',
    Cat.semi,
    Level.university,
    'Оптотиристор|Light-activated SCR',
    'Светлината създава ток, който отпушва тиристора. След това той остава отпушен и на тъмно, докато тече ток.|Light creates a current that triggers the thyristor. Then it stays on even in the dark while current flows.',
    'Функционален модел: фотодиод между анода и гейта.|Functional model: a photodiode between anode and gate.',
    limits: _data,
    src: 'sze aoe:12',
    formula: r'S E A > I_{GT}',
    tags: 'LASCR фототиристор светлинно отпушване високо напрежение',
    demos: [
      dc(
        'Отпушване със светлина',
        'Triggering by light',
        () => net(
          '''
          U vdc 2,10,1 v 0 ; U=24
          R1 resistor 8,5 v a ; R=240 Rθ=1
          VS1 scr 14,11,1 a 0 g ; Igt=5e-4 Ih=1e-2
          VD1 photodiode 20,8,3 g a ; Ee=50 A=5e-5''',
          rails: const {'0': 16},
        ),
        knobs: const ['VD1.Ee', 'VS1.Igt', 'R1.R'],
        steps: (c) {
          final ip = c.p('VD1', 'Ee') * c.p('VD1', 'S') * c.p('VD1', 'A'), i = c.dcAt('R1').cur, on = i > .1 * c.p('U', 'U') / c.p('R1', 'R');
          return [
            _q('Фототок', 'Photocurrent', r'I_{ph} = S E A', ip, 'A'),
            _q('Нужен ток за отпушване', 'Required trigger current', r'I_{GT}', c.p('VS1', 'Igt'), 'A'),
            say(on ? 'Отпушен' : 'Запушен', on ? 'On' : 'Off', null, 'Ток на товара ${fq(i, 'A', 3)}.', 'Load current ${fq(i, 'A', 3)}.'),
          ];
        },
      ),
    ],
  ),
  en(
    'sd.phototransistor',
    Cat.semi,
    Level.school,
    'Фототранзистор|Phototransistor',
    'Светлината създава базовия ток, а транзисторът го усилва β пъти.|Light creates the base current and the transistor amplifies it β times.',
    'Активен режим; при силна светлина транзисторът се насища. В схемата фотодиодът е отделен.|Active mode; strong light saturates the transistor. The photodiode is drawn separately.',
    limits: _data,
    src: 'aoe:12 sze',
    formula: r'I_C = (β + 1) I_{ph}',
    tags: 'датчик за светлина оптичен приемник усилване',
    demos: [
      dc(
        'Светлина → ток',
        'Light → current',
        () => net(
          '''
          U vdc 2,10,1 v 0 ; U=5
          VD1 photodiode 8,6,3 b v ; Ee=1 A=1e-6
          VT1 npn 13,9 v b e ; β=200
          R1 resistor 14,14,1 e 0 ; R=4700''',
          rails: const {'v': 2, '0': 18},
        ),
        knobs: const ['VD1.Ee', 'R1.R', 'VT1.β'],
        steps: (c) {
          final ip = c.p('VD1', 'Ee') * c.p('VD1', 'S') * c.p('VD1', 'A'),
              th = (c.p('VT1', 'β') + 1) * ip,
              i = c.dcAt('R1').cur,
              sat = th * c.p('R1', 'R') > c.p('U', 'U') - 1;
          return [
            _q('Фототок', 'Photocurrent', r'I_{ph} = S E A', ip, 'A'),
            if (!sat && ip > 0)
              cmp('Ток на емитера', 'Emitter current', r'I_E = (β + 1) I_{ph}', 'A', th, i, tol: .02)
            else
              say(ip > 0 ? 'Насищане' : 'Тъмно', ip > 0 ? 'Saturation' : 'Dark', null, 'Ток ${fq(i, 'A', 3)}.', 'Current ${fq(i, 'A', 3)}.'),
            _q('Изходно напрежение', 'Output voltage', r'U_o = I_E R_1', c.dcAt('R1').u, 'V'),
          ];
        },
      ),
    ],
  ),
  en(
    'sd.photodarlington',
    Cat.semi,
    Level.university,
    'Фотодарлингтон|Photodarlington',
    'Два транзистора умножават усилването си. Чувствителността е огромна, но реакцията е бавна и падът – по-голям.|Two transistors multiply their gains. Sensitivity is huge, but response is slower and the drop is larger.',
    'Активен режим; падът при насищане е поне около 0,7–0,9 V.|Active mode; the saturation drop is at least about 0.7–0.9 V.',
    limits: _data,
    src: 'aoe:12',
    formula: r'I_E = (β_1 + 1)(β_2 + 1) I_{ph}',
    tags: 'висока чувствителност слаба светлина Darlington',
    demos: [
      dc(
        'Много слаба светлина',
        'Very weak light',
        () => net(
          '''
          U vdc 2,10,1 v 0 ; U=5
          VD1 photodiode 8,6,3 b v ; Ee=0.01 A=1e-6 Is=1e-14
          VT1 darlington 13,9 v b e ; β=150 β2=80
          R1 resistor 14,14,1 e 0 ; R=10000''',
          rails: const {'v': 2, '0': 18},
        ),
        knobs: const ['VD1.Ee', 'R1.R'],
        steps: (c) {
          final ip = c.p('VD1', 'Ee') * c.p('VD1', 'S') * c.p('VD1', 'A'),
              g = (c.p('VT1', 'β') + 1) * (c.p('VT1', 'β2') + 1),
              i = c.dcAt('R1').cur,
              sat = g * ip * c.p('R1', 'R') > c.p('U', 'U') - 1.6;
          return [
            _q('Фототок', 'Photocurrent', r'I_{ph} = S E A', ip, 'A'),
            say('Общо усилване', 'Total gain', r'(β_1 + 1)(β_2 + 1)', fmt(g, 4), fmt(g, 4)),
            if (!sat && ip > 0)
              cmp('Ток на емитера', 'Emitter current', r'I_E = (β_1 + 1)(β_2 + 1) I_{ph}', 'A', g * ip, i, tol: .05)
            else
              say(
                ip > 0 ? 'Насищане' : 'Тъмно',
                ip > 0 ? 'Saturation' : 'Dark',
                null,
                'Ток ${fq(i, 'A', 3)}; остатъчно напрежение ${fq(c.p('U', 'U') - c.dcAt('R1').u, 'V', 3)}.',
                'Current ${fq(i, 'A', 3)}; remaining voltage ${fq(c.p('U', 'U') - c.dcAt('R1').u, 'V', 3)}.',
              ),
          ];
        },
      ),
    ],
  ),
  en(
    'sd.sziklai',
    Cat.semi,
    Level.university,
    'Двойка на Шиклай|Sziklai pair',
    'NPN управлява PNP. Усилването е като при Дарлингтон, но между входа и изхода има само един преход U_BE.|An NPN drives a PNP. The gain is like a Darlington, but only one U_BE lies between input and output.',
    'Активен режим и за двата транзистора.|Both transistors in active mode.',
    src: 'sedra aoe:2',
    formula: r'β ≈ β_1 β_2',
    tags: 'комплементарен Дарлингтон изходно стъпало compound',
    demos: [
      dc(
        'Повторител',
        'Follower',
        () => net(
          '''
          U vdc 2,12,1 v 0 ; U=12
          U2 vdc 7,17,1 i 0 ; U=5
          R1 resistor 11,12 i b ; R=10000
          VT1 npn 17,12 c b o ; β=100
          VT2 pnp 23,8 o c v ; β=50
          R2 resistor 24,17,1 o 0 ; R=100 Rθ=1''',
          rails: const {'v': 3, '0': 21},
        ),
        knobs: const ['U2.U', 'R2.R', 'VT2.β'],
        steps: (c) {
          final b1 = c.p('VT1', 'β'), b2 = c.p('VT2', 'β'), ib = c.dcAt('R1').cur, i = c.dcAt('R2').cur, on = c.p('U2', 'U') > 1;
          return [
            _q('Ток на базата', 'Base current', r'I_B', ib.abs() < 1e-9 ? 0 : ib, 'A'),
            if (on)
              cmp('Ток на товара', 'Load current', r'I = I_B (1 + β_1 + β_1 β_2)', 'A', ib * (1 + b1 + b1 * b2), i, tol: .02)
            else
              say('Запушена', 'Off', null, 'Входът е под 0,6 V.', 'The input is below 0.6 V.'),
            if (on) _q('Разлика вход–изход', 'Input–output difference', r'U_{BE}', c.dcAt('VT1').v[1] - c.dcAt('R2').u, 'V'),
          ];
        },
      ),
    ],
  ),
  en(
    'sd.depletion',
    Cat.semi,
    Level.university,
    'MOSFET с вграден канал|Depletion-mode MOSFET',
    'Каналът съществува и без сигнал, затова транзисторът провежда при U_GS = 0. Отрицателен гейт го запушва.|The channel exists without a signal, so it conducts at U_GS = 0. A negative gate turns it off.',
    'N-канал, U_t < 0; квадратичен модел.|N-channel, U_t < 0; square-law model.',
    src: 'sedra sze',
    formula: r'I_D = \frac{K}{2} (U_{GS} - U_t)^2',
    tags: 'нормално отпушен обеднен режим обогатяване normally-on',
    demos: [
      sc(
        r'''
        U_G|напрежение гейт–сорс|gate–source voltage|V|0|-5|3
        U_t|прагово напрежение|threshold voltage|V|-3|-5|-0.5
        K|крутост|transconductance parameter|mA/V²|4|0.1|1000|log
        U_D|напрежение дрейн–сорс|drain–source voltage|V|10|0|30''',
        r'''
        #В насищане|In saturation|I_D = \frac{K}{2} (U_{GS} - U_t)^2|Валидно при U_DS ≥ U_GS − U_t; иначе каналът е омичен.|Valid for U_DS ≥ U_GS − U_t; otherwise the channel is ohmic.
        I_0|ток при U_GS = 0 (в насищане)|current at U_GS = 0 (saturation)|A|\frac{K U_t^2}{2}
        I|ток на дрейна|drain current|A|=''',
        fn: {'I': (v) => _nm(v, v['U_G'] * 1.0)},
        draw: (s) {
          final pl = s.plot(const Rect.fromLTWH(60, 74, 316, 186), -5, 3, 0, max(1e-6, _nm(s.v, 3)) * 1e3 * 1.05, x: 'U_GS, V', y: 'I_D, mA');
          pl.fn((x) => _nm(s.v, x) * 1e3, C.teal, n: 240);
          pl.vline(0, C.dim);
          pl.dot(s['U_G'], s['I'] * 1e3, C.yellow, guides: true);
          vals(s, ['I_0', 'I']);
          final off = s['U_G'] <= s['U_t'];
          s.text(
            off ? tr('запушен', 'off') : (s['U_G'] <= 0 ? tr('обедняване', 'depletion') : tr('обогатяване', 'enhancement')),
            const Offset(390, 14),
            align: 1,
            c: off ? C.red : C.green,
            bold: true,
          );
        },
      ),
    ],
  ),
  en(
    'sd.ldmos',
    Cat.semi,
    Level.advanced,
    'Мощен латерален MOSFET (LDMOS)|Lateral power MOSFET (LDMOS)',
    'Транзистор за мощни радиопредаватели. Дългият слаболегиран участък издържа високо напрежение при голяма честота.|A transistor for high-power radio transmitters. A long lightly doped region withstands high voltage at high frequency.',
    'Идеален клас B/AB с пълен размах; данните за усилване и охлаждане са от документацията.|Ideal class B/AB at full swing; gain and thermal data come from the data sheet.',
    limits: _data,
    src: 'pozar',
    formula: r'P_o = \frac{(U - U_k)^2}{2 R_L}',
    tags: 'ВЧ усилвател базова станция PAE клас AB',
    demos: [
      sc(
        r'''
        U|захранване|supply|V|28|12|50
        U_k|остатъчно напрежение|knee voltage|V|3|0|8
        R_L|товарно съпротивление на дрейна|drain load resistance|Ω|3|0.5|50|log
        G|усилване по мощност (dB)|power gain (dB)||16|8|22
        θ|топлинно съпротивление до корпуса|junction-to-case resistance|K/W|0.4|0.1|3|log
        T_c|температура на корпуса|case temperature|K|343|293|380''',
        r'''
        P_o|изходна мощност|output power|W|\frac{(U - U_k)^2}{2 R_L}
        P_i|входна мощност|input power|W|\frac{P_o}{10^{\frac{G}{10}}}
        P_0|мощност от захранването (клас B)|supply power (class B)|W|\frac{2 U (U - U_k)}{π R_L}
        η|КПД с отчетена входна мощност|power-added efficiency||\frac{P_o - P_i}{P_0}
        T_j|температура на прехода|junction temperature|K|T_c + θ (P_0 + P_i - P_o)''',
        x: 'R_L',
        y: 'P_o',
      ),
    ],
  ),
  en(
    'sd.cmos',
    Cat.semi,
    Level.university,
    'CMOS двойка|CMOS pair',
    'Два допълващи се транзистора: единият винаги е запушен. Ток тече само при превключване, докато се зарежда товарният капацитет.|Two complementary transistors: one is always off. Current flows only while switching, as the load capacitance charges.',
    'Стръмни фронтове; токът при едновременно отпушване е малък.|Steep edges; the current while both conduct is small.',
    src: 'sedra mano',
    formula: r'P = C U^2 f',
    tags: 'инвертор динамична мощност логически елемент complementary',
    demos: [
      tran(
        'Инвертор с капацитивен товар',
        'Inverter with a capacitive load',
        () => net(
          '''
          U vdc 2,10,1 v 0 ; U=5
          U1 pulse 7,14,1 g 0 ; U=5 f=100000 D=0.5
          VT1 pmos 13,7 o g v ; Ut=1.5 K=0.01
          VT2 nmos 13,14 o g 0 ; Ut=1.5 K=0.01
          C1 capacitor 19,14,1 o 0 ; C=1e-9''',
          rails: const {'v': 3, '0': 18},
        ),
        (p) => 3 / p('U1', 'f'),
        (c) {
          final T = 1 / c.p('U1', 'f'), i = -c.mean((t) => c.at('U', t).cur, T, 3 * T, 6000);
          return [
            cmp(
              'Среден ток от захранването',
              'Mean supply current',
              r'I = C U f',
              'A',
              c.p('C1', 'C') * c.p('U', 'U') * c.p('U1', 'f'),
              i.abs(),
              tol: .05,
            ),
            _q('Мощност при превключване', 'Switching power', r'P = C U^2 f', c.p('C1', 'C') * sq(c.p('U', 'U')) * c.p('U1', 'f'), 'W'),
            _q(
              'Съпротивление на отпушен транзистор',
              'On resistance',
              r'R_{on} = \frac{1}{K (U - U_t)}',
              1 / (c.p('VT2', 'K') * (c.p('U', 'U') - 1.5)),
              'Ω',
            ),
            _q(
              'Време за разреждане (3 RC)',
              'Discharge time (3 RC)',
              r't ≈ 3 R_{on} C',
              3 * c.p('C1', 'C') / (c.p('VT2', 'K') * (c.p('U', 'U') - 1.5)),
              's',
            ),
          ];
        },
        n: 6000,
        knobs: const ['C1.C', 'U1.f'],
        probes: const [Probe.u('U1'), Probe.u('C1'), Probe.i('U', scale: 100)],
      ),
    ],
  ),
  en(
    'sd.mesfet',
    Cat.semi,
    Level.advanced,
    'MESFET|MESFET',
    'Гейтът е метал върху полупроводник (преход на Шотки). Напрежението му стеснява канала.|The gate is metal on semiconductor (a Schottky junction). Its voltage narrows the channel.',
    'GaAs, ε_r = 12,9; равномерно легиран канал; гейтът не бива да се отпушва.|GaAs, ε_r = 12.9; uniformly doped channel; the gate must not be forward biased.',
    limits: _data,
    src: 'sze pozar',
    formula: r'U_P = \frac{e N a^2}{2 ε}',
    tags: 'GaAs Шотки гейт микровълнов транзистор обедняване',
    demos: [
      sc(
        r'''
        N|донорна концентрация|donor concentration|1/cm³|1e17|1e16|1e18|log
        a|дебелина на канала|channel thickness|µm|0.2|0.05|0.5
        U_b|бариерно напрежение|built-in voltage|V|0.75|0.5|0.9
        U_G|напрежение на гейта|gate voltage|V|-1|-8|0.4''',
        r'''
        U_P|напрежение на пълно обедняване|pinch-off voltage|V|\frac{e N a^2}{2 · 12.9 ε_0}
        U_t|прагово напрежение|threshold voltage|V|U_b - U_P
        w|дебелина на обеднения слой|depletion width|m|\sqrt{\frac{2 · 12.9 ε_0 (U_b - U_G)}{e N}}|Когато w достигне a, каналът изчезва.|When w reaches a the channel vanishes.''',
        draw: (s) {
          final k = clamp01(s['w'] / s['a']);
          s.rect(const Rect.fromLTRB(60, 130, 340, 230), C.blue.withValues(alpha: .5), fill: true);
          s.rect(Rect.fromLTRB(140, 130, 260, 130 + 100 * k), C.bg2, fill: true);
          s.rect(const Rect.fromLTRB(140, 118, 260, 130), C.yellow, fill: true);
          s.rect(const Rect.fromLTRB(60, 116, 100, 130), C.steel, fill: true);
          s.rect(const Rect.fromLTRB(300, 116, 340, 130), C.steel, fill: true);
          for (final (n, x) in [('S', 80.0), ('G', 200.0), ('D', 320.0)]) {
            s.mid(n, Offset(x, 104), bold: true);
          }
          if (k < 1) {
            for (var i = 0; i < 14; i++) {
              final x = (s.t * .3 + i / 14) % 1;
              s.circle(Offset(64 + 272 * x, 130 + 100 * k + (96 - 96 * k) * (.1 + .8 * rnd(i, 3)) + 2), 2.4, C.teal, fill: true);
            }
          }
          s.mid(
            k < 1 ? tr('каналът е отворен', 'channel open') : tr('каналът е затворен', 'channel closed'),
            const Offset(200, 250),
            c: k < 1 ? C.green : C.red,
            bold: true,
          );
          vals(s, ['U_P', 'U_t', 'w']);
        },
      ),
    ],
  ),
  en(
    'sd.hemt',
    Cat.semi,
    Level.advanced,
    'HEMT|HEMT',
    'На границата на два полупроводника се образува тънък слой електрони без примеси наблизо. Те се движат много бързо.|At the boundary of two semiconductors a thin electron sheet forms away from impurities. The electrons move very fast.',
    'Насищане на скоростта; обеднени и обогатени варианти се различават по знака на прага.|Velocity saturation; depletion and enhancement types differ in the sign of the threshold.',
    limits: _data,
    src: 'sze pozar',
    formula: r'n_s = \frac{ε (U_G - U_t)}{e d},  f_T = \frac{v}{2 π L}',
    tags: 'двумерен електронен газ 2DEG GaN GaAs хетеропреход',
    demos: [
      sc(
        r'''
        U|напрежение над прага U_G − U_t|voltage above threshold U_G − U_t|V|2|0|5
        d|дебелина на бариерата|barrier thickness|nm|20|5|50
        v|скорост на насищане|saturation velocity|km/s|150|50|250
        L|дължина на гейта|gate length|nm|150|20|1000|log
        W|широчина на гейта|gate width|mm|0.1|0.01|10|log''',
        r'''
        n|електрони на единица площ|electrons per unit area|1/m²|\frac{8.9 ε_0 U}{e d}|ε_r = 8,9 за бариера в GaN технология.|ε_r = 8.9 for a barrier in GaN technology.
        I|ток|current|A|e n v W
        g|крутост|transconductance|S|\frac{8.9 ε_0 v W}{d}
        f_T|гранична честота|cut-off frequency|Hz|\frac{v}{2 π L}''',
        x: 'L',
        y: 'f_T',
      ),
    ],
  ),
  en(
    'sd.tft',
    Cat.semi,
    Level.university,
    'Тънкослоен транзистор (TFT)|Thin-film transistor (TFT)',
    'Всеки пиксел на екрана има транзистор. Той зарежда кондензатор за кратко, а после пази напрежението до следващия кадър.|Each display pixel has a transistor. It charges a capacitor briefly and then holds the voltage until the next frame.',
    'Линеен режим на заряда; постоянен ток на утечка.|Linear charging; constant leakage current.',
    limits: _data,
    src: 'sze',
    formula: r'U(t) = U_0 (1 - \e{-\frac{t}{R C}})',
    tags: 'пиксел LCD активна матрица подвижност утечка',
    demos: [
      sc(
        r'''
        μ|подвижност|mobility|cm²/(V·s)|0.7|0.1|100|log
        k|отношение W/L|W/L ratio||4|1|20
        C_i|капацитет на изолатора|insulator capacitance|µF/m²|150|50|500
        U|напрежение над прага|voltage above threshold|V|15|3|25
        C|капацитет на пиксела|pixel capacitance|pF|0.5|0.05|2
        n|брой редове|rows||1080|240|4320|int
        f|кадри за секунда|frames per second|Hz|60|24|240
        I_L|ток на утечка|leakage current|pA|0.1|0.001|10|log''',
        r'''
        R|съпротивление на канала|channel resistance|Ω|\frac{1}{μ C_i k U}
        t|време за ред|row time|s|\frac{1}{n f}
        q|достигната част от напрежението|fraction of voltage reached||1 - \e{-\frac{t}{R C}}
        ΔU|спад до следващия кадър|droop until next frame|V|\frac{I_L}{C f}''',
        x: 'f',
        y: 'ΔU',
      ),
    ],
  ),
  en(
    'sd.finfet',
    Cat.semi,
    Level.advanced,
    'FinFET|FinFET',
    'Каналът е тънка перка, обхваната от гейта от три страни. Така се управлява по-добре и заема по-малко място.|The channel is a thin fin wrapped by the gate on three sides. It is controlled better and takes less area.',
    'Геометрична оценка: токът е пропорционален на обхванатата ширина.|Geometric estimate: current is proportional to the wrapped width.',
    limits: 'Токът на единица ширина зависи от технологията.|Current per unit width depends on the technology.',
    src: 'sze',
    formula: r'W_{eff} = n (2 H + W)',
    tags: 'тримерен канал перка технология наноелектроника',
    demos: [
      sc(
        r'''
        H|височина на перката|fin height|nm|45|10|80
        W|дебелина на перката|fin thickness|nm|7|4|20
        p|стъпка между перките|fin pitch|nm|30|20|80
        n|брой перки|fins||2|1|6|int
        j|ток на единица ширина|current per unit width|mA/µm|0.8|0.1|2''',
        r'''
        W_e|действаща ширина|effective width|m|n (2 H + W)
        I|ток|current|A|W_e j
        k|предимство пред плосък транзистор|gain over a planar device||\frac{2 H + W}{p}''',
        draw: (s) {
          final n = s['n'].round(), u = 1.6e9, w = s['W'] * u, h = s['H'] * u, p = max(s['p'] * u, w + 6);
          const y = 220.0;
          s.rect(const Rect.fromLTRB(40, y, 360, 246), C.steel, fill: true);
          for (var i = 0; i < n; i++) {
            final x = 200 + (i - (n - 1) / 2) * p;
            s.rect(Rect.fromLTRB(x - w / 2 - 3, y - h - 3, x + w / 2 + 3, y), C.yellow, fill: true);
            s.rect(Rect.fromLTRB(x - w / 2, y - h, x + w / 2, y), C.blue, fill: true);
            s.circle(Offset(x, y - h * ((s.t * .5 + i * .3) % 1)), 2.4, C.teal, fill: true);
          }
          s.text(tr('жълто – гейт, синьо – канал', 'yellow – gate, blue – channel'), const Offset(390, 262), align: 1, size: 11, c: C.dim);
          vals(s, ['W_e', 'I', 'k']);
        },
      ),
    ],
  ),
  en(
    'sn.slot',
    Cat.sensors,
    Level.school,
    'Процепен оптичен ключ|Slotted optical switch',
    'Светодиод свети към фототранзистор през процеп. Предмет в процепа прекъсва лъча и изходът се сменя.|An LED shines at a phototransistor across a slot. An object in the slot breaks the beam and the output changes.',
    'Дискът има равномерни прорези; честотата е под граничната на приемника.|The disc has uniform slots; the frequency is below the receiver’s limit.',
    src: 'fraden aoe:12',
    formula: r'f = N n',
    tags: 'optointerrupter обороти брояч диск с прорези принтер',
    demos: [
      sc(
        r'''
        n|честота на въртене|rotation rate|1/s|0.5|0.1|100|log
        N|брой прорези|slots||12|1|60|int
        I_F|ток през светодиода|LED current|mA|10|1|50
        k|предаване през процепа|slot transfer ratio||0.05|0.01|0.5|log
        R|товарен резистор|load resistor|kΩ|10|0.5|100|log''',
        r'''
        f|честота на импулсите|pulse frequency|Hz|N n
        I_C|ток при отворен процеп|current with open slot|A|k I_F
        U|напрежение, което токът може да създаде|voltage the current can develop|V|I_C R|Над захранването означава сигурно насищане.|Above the supply means firm saturation.
        γ|ъгъл на един импулс|angle per pulse|°|\frac{2 π}{N}''',
        draw: (s) {
          const o = Offset(150, 165);
          final n = s['N'].round(), a = 2 * pi * min(s['n'], 1.0) * s.t;
          for (var i = 0; i < n; i++) {
            final b = a + 2 * pi * i / n, q = pi / n;
            s.poly(
              [
                for (final (r, k) in [(58.0, 0.0), (86.0, 0.0), (86.0, 1.0), (58.0, 1.0)]) o + Offset(cos(b + q * k), sin(b + q * k)) * r,
                o + Offset(cos(b), sin(b)) * 58,
              ],
              C.steel,
              w: 2,
            );
          }
          s.circle(o, 58, C.steel);
          s.circle(o, 5, C.text, fill: true);
          // Лъчът минава през точката отдясно, ако там няма зъб.
          final ph = ((-a) % (2 * pi)) / (2 * pi / n) % 1, open = ph > .5;
          s.rect(const Rect.fromLTRB(216, 118, 246, 140), C.red, w: 2, round: 3);
          s.rect(const Rect.fromLTRB(216, 190, 246, 212), C.blue, w: 2, round: 3);
          s.line(const Offset(224, 140), Offset(224, open ? 190 : 160), C.red, 3);
          s.text(open ? tr('светлина', 'light') : tr('закрит', 'blocked'), const Offset(258, 158), c: open ? C.green : C.dim, bold: true);
          vals(s, ['f', 'I_C', 'γ']);
        },
      ),
    ],
  ),
  en(
    'sd.irled',
    Cat.semi,
    Level.school,
    'Инфрачервен и UV светодиод|Infrared and UV LED',
    'Свети извън видимата област. Цветът на рисунката е условен: окото не вижда това лъчение.|It emits outside the visible range. The colour in the drawing is symbolic: the eye does not see this light.',
    'Един фотон на рекомбинация; външният КПД зависи от конструкцията.|One photon per recombination; external efficiency depends on the design.',
    limits: 'UV лъчението и мощният IR са опасни за очите дори когато изглеждат тъмни.|UV and high-power IR are dangerous to the eyes even when they look dark.',
    src: 'sze up3:9',
    formula: r'E = \frac{h c}{λ}',
    tags: 'дистанционно управление 940 nm 365 nm дезинфекция невидимо',
    demos: [
      sc(
        r'''
        λ|дължина на вълната|wavelength|nm|940|265|1100
        I|ток|current|mA|50|1|1000|log
        η|външна квантова ефективност|external quantum efficiency||0.3|0.01|0.8''',
        r'''
        E|енергия на фотона|photon energy|J|\frac{h c}{λ}
        U|най-малко напрежение (приблизително)|minimum voltage (approximate)|V|\frac{E}{e}
        n|фотони за секунда|photons per second|1/s|η \frac{I}{e}
        P|излъчена мощност|radiated power|W|n E''',
        draw: (s) {
          final l = s['λ'] * 1e9,
              uv = l < 380,
              ir = l > 750,
              c = uv
                  ? C.violet
                  : ir
                  ? C.red
                  : wavelengthColor(l);
          s.poly(const [Offset(60, 120), Offset(60, 180), Offset(100, 150), Offset(60, 120)], C.steel, w: 2.5);
          s.line(const Offset(100, 122), const Offset(100, 178), C.steel, 3);
          for (var i = 0; i < 4; i++) {
            photon(
              s,
              Offset(116, 126 + 16.0 * i),
              Offset(320, 96 + 36.0 * i),
              c.withValues(alpha: .35 + .65 * clampLog(s['P'], 1e-4, .3)),
              lambda: 6 + l / 60,
            );
          }
          s.mid(
            uv
                ? tr('ултравиолетово – невидимо', 'ultraviolet – invisible')
                : ir
                ? tr('инфрачервено – невидимо', 'infrared – invisible')
                : tr('видимо', 'visible'),
            const Offset(200, 236),
            c: c,
            bold: true,
          );
          vals(s, ['E', 'U', 'P']);
        },
      ),
    ],
  ),
];

CalcStep _q(String bg, String en, String? f, double v, String u) => say(bg, en, f, v.isFinite ? fq(v, u, 3) : '–', v.isFinite ? fq(v, u, 3) : '–');

double _vd(double i) => 1.752 * thermalVoltage * log(i / 2.52e-9 + 1) + i * .568;

double _nm(Vals v, double ug) {
  final o = ug - v['U_t'], d = v['U_D'];
  return o <= 0 ? 0 : v['K'] * (d < o ? o * d - d * d / 2 : o * o / 2);
}

/// Релаксационно трептене между [lo] и [hi] при захранване [u].
void _relax(Pen s, double u, double lo, double hi) {
  final pl = s.plot(const Rect.fromLTWH(56, 86, 320, 174), 0, 4, 0, max(u, hi) * 1.08, x: 't / T', y: 'U, V');
  final ok = hi < u && hi > lo, k = ok ? log((u - lo) / (u - hi)) : 1;
  double v(double x) => ok ? u - (u - lo) * exp(-k * (x % 1)) : u * (1 - exp(-3 * x));
  pl.fn(v, C.teal, n: 600);
  pl.hline(u, C.dim);
  pl.hline(hi, C.orange);
  final x = s.t * .4 % 4;
  pl.dot(x, v(x), C.yellow);
  if (ok && x % 1 < .08) s.glow(const Offset(360, 40), 26, C.orange);
  s.text(
    ok ? tr('генерира', 'oscillates') : tr('няма периодично трептене', 'no periodic oscillation'),
    const Offset(390, 14),
    align: 1,
    c: ok ? C.green : C.red,
    bold: true,
  );
  vals(s, ['U_p', 'T']);
}
