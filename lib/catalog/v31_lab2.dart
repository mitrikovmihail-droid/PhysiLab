import '../digital/logic.dart';
import '../electronics/component_tester.dart';
import '../electronics/steady_state.dart';
import '../laboratory/smith_painter.dart';
import 'compact.dart';
import 'kit.dart';

CalcStep _q(String bg, String en, String? f, double v, String u) => say(bg, en, f, v.isFinite ? fq(v, u, 3) : '–', v.isFinite ? fq(v, u, 3) : '–');

/// PhysiLab 3.1 · предложения 547, 551, 553–555, 565–573, 678: измервания,
/// анализ и платки. Самите инструменти са в менюто на лабораторията.
final v31Lab2 = <Entry>[
  en(
    'mt.tester',
    Cat.meters,
    Level.school,
    'Тестер за компоненти|Component tester',
    'Тестерът пуска малък ток в двете посоки и мери напрежението. По резултата познава резистор, кондензатор, бобина, диод или транзистор.|The tester drives a small current both ways and measures the voltage. From the result it tells a resistor, capacitor, inductor, diode or transistor.',
    'Компонентът се мери отделно, извън схемата, при ток 1 mA и до 6 V.|The part is measured alone, out of circuit, with 1 mA and up to 6 V.',
    limits: 'Тиристори, варистори и други компоненти с праг над 6 V не се разпознават. В лабораторията: изберете компонент и „Измери с тестер“.|Thyristors, varistors and other parts with thresholds above 6 V are not identified. In the lab: select a part and “Measure with the tester”.',
    src: 'aoe:1 sedra:4',
    formula: r'U_F = n U_T \ln(\frac{I}{I_s} + 1) + I R_s',
    tags: 'LCR метър транзистор тестер h21e ESR разпознаване изводи',
    demos: [
      dc(
        'Измерване на диод с 1 mA',
        'Measuring a diode with 1 mA',
        () => net(
          '''
          P1 smu 4,9,1 a 0 ; mode=1 I=0.001 Uc=6
          D1 diode 14,9,1 a 0''',
          rails: const {'a': 4, '0': 14},
        ),
        knobs: const ['P1.I', 'D1.Is', 'D1.n', 'D1.Rs'],
        steps: (c) {
          final p = c.sim.sch.part('D1').p, i = c.p('P1', 'I'), r = ComponentTester.run(c.sim.sch.part('D1'));
          final v = [for (final (k, x, u) in r.values) '$k = ${fq(x, u, 3)}'].join(' · ');
          return [
            if (i > 0 && i < .02)
              cmp(
                'Пад при тока на тестера',
                'Drop at the test current',
                r'U_F = n U_T \ln(\frac{I}{I_s} + 1) + I R_s',
                'V',
                p['n']! * thermalVoltage * log(i / p['Is']! + 1) + i * p['Rs']!,
                c.dcAt('D1').u,
                tol: .005,
              ),
            say('Показание на тестера', 'Tester reading', null, '${r.title.bg} · $v', '${r.title.en} · $v'),
          ];
        },
      ),
    ],
  ),
  en(
    'mt.logger',
    Cat.meters,
    Level.school,
    'Регистратор на данни|Data logger',
    'Записва стойности през равни интервали. Между два отчета сигналът не се вижда, затова интервалът трябва да е много по-малък от времето на промяна.|It stores values at equal intervals. The signal between samples is not seen, so the interval must be much shorter than the time of change.',
    'Равномерни отчети; грешката е за права линия между съседни отчети.|Uniform samples; the error is for a straight line between neighbours.',
    limits: 'Шумът и разрядността на преобразувателя не се моделират. В лабораторията: Меню → Инструменти → Записвач на данни, с износ в CSV.|Noise and converter resolution are not modelled. In the lab: Menu → Tools → Data logger, with CSV export.',
    src: 'aoe:13 haykin',
    formula: r'e ≤ \frac{h^2}{8} \frac{U}{τ^2}',
    tags: 'записвач CSV таблица отчети дискретизация data logger',
    demos: [
      tran(
        'Отчитане на зареждащ се кондензатор',
        'Sampling a charging capacitor',
        () => net(
          '''
          U vdc 4,10,1 a 0 ; U=5
          R resistor 9,4 a c ; R=1000
          C capacitor 15,10,1 c 0 ; C=1e-4''',
          rails: const {'0': 16},
        ),
        (p) => 4 * p('R', 'R') * p('C', 'C'),
        (c) {
          final tau = c.p('R', 'R') * c.p('C', 'C'), h = tau / 4, u = c.p('U', 'U');
          double f(double t) => c.at('C', t).u;
          return [
            _q('Интервал h = τ/4', 'Interval h = τ/4', r'h = \frac{R C}{4}', h, 's'),
            cmp(
              'Грешка на правата в средата на първия интервал',
              'Straight-line error in the middle of the first interval',
              r'e = U (e^{-h/(2τ)} - \frac{1 + e^{-h/τ}}{2})',
              'V',
              u * ((1 + exp(-.25)) / 2 - exp(-.125)),
              f(h / 2) - (f(0) + f(h)) / 2,
              tol: .03,
            ),
            _q('Горна граница', 'Upper bound', r'e ≤ \frac{h^2 U}{8 τ^2}', h * h * u / (8 * tau * tau), 'V'),
            law('Условие за честотата на отчитане', 'Sampling-rate condition', r'f_s > 2 f_{max}'),
          ];
        },
        n: 4000,
        knobs: const ['U.U', 'R.R', 'C.C'],
        probes: const [Probe.u('C')],
      ),
    ],
  ),
  en(
    'mt.thermocam',
    Cat.meters,
    Level.university,
    'Термокамера|Thermal camera',
    'Камерата мери инфрачервено лъчение, а не температура. Лъскавият метал излъчва слабо и отразява околните предмети, затова изглежда по-студен.|The camera measures infrared radiation, not temperature. Shiny metal emits little and reflects its surroundings, so it looks colder.',
    'Сива непрозрачна повърхност, обхват 7,5–13 µm, въздухът не поглъща.|Grey opaque surface, 7.5–13 µm band, no absorption in air.',
    limits: 'Ъгълът на наблюдение, разстоянието и шумът не се отчитат. В лабораторията: Меню → Инструменти → Топлинен изглед показва приблизителни температури T = 25 °C + P·Rθ, не образ от камера.|Viewing angle, distance and noise are ignored. In the lab: Menu → Tools → Thermal view shows approximate temperatures T = 25 °C + P·Rθ, not a camera image.',
    src: 'incropera:12',
    formula: r'S = ε L(T) + (1 - ε) L(T_r)',
    tags: 'инфрачервена температура излъчвателност емисионен коефициент Планк pyrometer thermography',
    demos: [
      sc(
        r'''
        T|температура на повърхността|surface temperature|K|360|280|600
        T_r|отразена температура|reflected temperature|K|295|250|350
        ε|коефициент на излъчване|emissivity||0.3|0.05|1
        ε_s|настройка на камерата|camera setting||0.95|0.1|1''',
        r'''
        L|лъчение на черно тяло в обхвата|black-body radiance in the band|W/m²|=
        S|приет сигнал|received signal|W/m²|=
        T_k|показана температура|displayed temperature|K|=
        D|грешка|error|K|T_k - T|При ε_s = ε грешката е нула.|With ε_s = ε the error is zero.
        #Лъчение в обхвата (за 1 sr)|Band radiance (per sr)|L = ∫ \frac{2 h c^2}{λ^5 (e^{h c / (λ k T)} - 1)} dλ''',
        fn: {
          'L': (v) => Thermography.band(v['T']),
          'S': (v) => Thermography.signal(v['T'], v['ε'], v['T_r']),
          'T_k': (v) => Thermography.shown(v['T'], v['ε'], v['T_r'], v['ε_s']),
        },
        x: 'ε',
        y: 'T_k',
        draw: (s) {
          Color col(double t) => Color.lerp(C.blue, C.orange, ((t - 280) / 160).clamp(0.0, 1.0))!;
          s.rect(const Rect.fromLTWH(24, 50, 96, 104), col(s['T']).withValues(alpha: .55), fill: true, round: 6);
          s.mid(s.val('T'), const Offset(72, 88), bold: true);
          s.mid(s.val('ε'), const Offset(72, 112));
          s.rect(const Rect.fromLTWH(262, 40, 112, 118), C.dim, round: 8);
          s.rect(const Rect.fromLTWH(272, 50, 92, 66), col(s['T_k']).withValues(alpha: .55), fill: true, round: 4);
          s.mid(s.val('T_k'), const Offset(318, 83), bold: true);
          s.mid(s.val('ε_s'), const Offset(318, 138));
          s.arrow(const Offset(124, 82), const Offset(256, 82), C.orange);
          s.mid('ε L(T)', const Offset(190, 70), c: C.orange);
          s.arrow(const Offset(124, 126), const Offset(256, 126), C.blue);
          s.mid('(1−ε) L(T_r)', const Offset(190, 140), c: C.blue);
          s.arrow(const Offset(170, 24), const Offset(124, 52), C.blue);
          s.text(s.val('T_r'), const Offset(176, 22));
        },
      ),
    ],
  ),
  en(
    'mt.vna',
    Cat.meters,
    Level.university,
    'Векторен анализатор на вериги|Vector network analyser',
    'Анализаторът изпраща вълна към веригата и мери каква част се отразява и каква преминава, заедно с фазата.|The analyser sends a wave into the circuit and measures how much is reflected and how much passes, with phase.',
    'Линейна верига, малък сигнал, опорно съпротивление Z₀ на двата порта.|Linear circuit, small signal, reference resistance Z₀ at both ports.',
    limits: 'Идеални портове: кабели, калибриране и шум не се отчитат. В лабораторията изберете анализатора и „S-параметри“ за обхождане по честота.|Ideal ports: cables, calibration and noise are ignored. In the lab select the analyser and “S-parameters” for a frequency sweep.',
    src: 'pozar:4',
    part: 'vna',
    formula: r'S_{11} = \frac{Z - Z_0}{Z + Z_0}',
    tags: 'S-параметри S11 S21 отражение VSWR КСВ диаграма на Смит Smith chart VNA',
    demos: [
      acs(
        'LC филтър между портовете',
        'LC filter between the ports',
        () => net(
          '''
          N1 vna 8,12 a b 0 ; f=1e7
          L1 inductor 18,5 a b ; L=1e-6 r=0
          C1 capacitor 26,10,1 b 0 ; C=2e-10''',
          rails: const {'0': 18},
        ),
        (c) {
          final f = c.p('N1', 'f'), z = c.p('N1', 'Z0'), w = 2 * pi * f, l = c.p('L1', 'L'), k = c.p('C1', 'C');
          final s = SParams.measure(c.sim.sch, 'N1', f);
          // ABCD: A = 1 − ω²LC, B = jωL, C = jωC, D = 1.
          final den = sqrt(sq(2 - w * w * l * k) + sq(w * l / z + w * k * z));
          return [
            cmp(
              'Преминаване',
              'Transmission',
              r'|S_{21}| = \frac{2}{\sqrt{(2 - ω^2 L C)^2 + (ω L/Z_0 + ω C Z_0)^2}}',
              '',
              2 / den,
              s.s21.abs,
              tol: .001,
            ),
            cmp(
              'Отражение без загуби',
              'Lossless reflection',
              r'|S_{11}| = \sqrt{1 - |S_{21}|^2}',
              '',
              sqrt(max(0.0, 1 - sq(2 / den))),
              s.s11.abs,
              tol: .001,
            ),
            _q('S21 в децибели', 'S21 in decibels', r'20 \lg|S_{21}|', SParams.db(s.s21), 'dB'),
          ];
        },
        knobs: const ['N1.f', 'L1.L', 'C1.C'],
        probes: const [Probe.u('C1')],
      ),
      sc(
        r'''
        R|активна част на товара|load resistance|Ω|25|0|500
        X|реактивна част|load reactance|Ω|40|-300|300
        Z_0|опорно съпротивление|reference resistance|Ω|50|25|300''',
        r'''
        Γ_r|реална част на отражението|real part of reflection||\frac{R^2 - Z_0^2 + X^2}{(R + Z_0)^2 + X^2}
        Γ_i|имагинерна част|imaginary part||\frac{2 X Z_0}{(R + Z_0)^2 + X^2}
        Γ|модул на отражението|reflection magnitude||\sqrt{Γ_r^2 + Γ_i^2}
        P_r|отразена мощност|reflected power|%|100 Γ^2|При R = Z₀ и X = 0 няма отражение.|With R = Z₀ and X = 0 nothing is reflected.''',
        title: 'Диаграма на Смит|Smith chart',
        x: 'X',
        y: 'Γ',
        draw: (s) {
          const o = Offset(195, 90), r = 72.0;
          SmithPainter.grid(s.canvas, o, r);
          final g = o + Offset(s['Γ_r'], -s['Γ_i']) * r;
          s.line(o, g, C.yellow, 2.4);
          s.circle(g, 5, C.yellow, fill: true);
          s.text(s.val('Γ'), const Offset(300, 26), c: C.yellow);
          s.text('Z = 0', const Offset(80, 92));
          s.text('Z = ∞', const Offset(278, 92));
        },
      ),
    ],
  ),
  en(
    'mt.optpower',
    Cat.meters,
    Level.school,
    'Измервател на оптична мощност|Optical power meter',
    'Фотодиодът превръща светлината в ток. Уредът дели тока на чувствителността за избраната дължина на вълната.|A photodiode turns light into current. The meter divides the current by its sensitivity at the chosen wavelength.',
    'Линеен режим, цялата светлина попада върху диода, под границата на поглъщане.|Linear regime, all light hits the diode, above the absorption edge energy.',
    limits: 'Квантовата ефективност се приема еднаква за всички дължини на вълната; тъмният ток не се отчита.|The quantum efficiency is taken equal at all wavelengths; dark current is ignored.',
    src: 'saleh',
    formula: r'R = \frac{η e λ}{h c}',
    tags: 'dBm фотодиод чувствителност влакно лазер мощност ват optical',
    demos: [
      sc(
        r'''
        P|оптична мощност|optical power|mW|1|0.001|10
        λ|дължина на вълната|wavelength|nm|1310|850|1650
        λ_s|настройка на уреда|meter setting|nm|1550|850|1650
        η|квантова ефективност|quantum efficiency||0.8|0.1|1''',
        r'''
        R|чувствителност|responsivity|A/W|\frac{η e λ}{h c}
        I|ток на фотодиода|photodiode current|A|R P
        L|ниво спрямо 1 mW|level relative to 1 mW|dBm|10 \lg(1000 P)|Това е dBm.|This is dBm.
        P_m|показана мощност|displayed power|W|\frac{P λ}{λ_s}|Грешна настройка на λ дава грешна мощност.|A wrong λ setting gives a wrong power.
        D|грешка на показанието|reading error|dB|10 \lg(\frac{λ}{λ_s})''',
        x: 'λ',
        y: 'R',
        draw: (s) {
          s.rect(const Rect.fromLTWH(14, 70, 76, 40), C.dim, round: 6);
          s.mid(s.val('λ'), const Offset(52, 56));
          s.arrow(const Offset(92, 90), const Offset(190, 90), C.red, w: 4);
          s.mid(s.val('P'), const Offset(140, 72), c: C.red);
          s.poly(const [Offset(198, 70), Offset(198, 110), Offset(224, 90)], C.teal, close: true);
          s.line(const Offset(226, 70), const Offset(226, 110), C.teal, 2.4);
          s.line(const Offset(226, 90), const Offset(268, 90));
          s.mid(s.val('I'), const Offset(212, 130));
          s.rect(const Rect.fromLTWH(268, 50, 112, 80), C.dim, round: 8);
          s.mid(s.val('P_m'), const Offset(324, 76), bold: true);
          s.mid(s.val('λ_s'), const Offset(324, 106));
        },
      ),
    ],
  ),
  en(
    'ac.multitone',
    Cat.acCircuits,
    Level.university,
    'Няколко честоти едновременно|Several frequencies at once',
    'В линейна верига всяка честота се решава отделно и резултатите се събират. Ефективните стойности се събират по квадрати.|In a linear circuit each frequency is solved on its own and the results add up. RMS values add as squares.',
    'Линейна верига в установен режим; честотите са различни.|Linear circuit in steady state; the frequencies differ.',
    limits: 'При диоди и транзистори наслагването не важи – използва се анализ във времето.|Superposition fails with diodes and transistors; use the time-domain analysis.',
    src: 'sadiku:10',
    formula: r'U = \sqrt{U_0^2 + U_1^2 + U_2^2}',
    tags: 'наслагване суперпозиция хармоници спектър AC анализ RMS superposition',
    demos: [
      tran(
        'Две честоти върху RC филтър',
        'Two frequencies on an RC filter',
        () => net(
          '''
          U1 vac 4,8,1 a m ; U=5 f=50
          U2 vac 4,15,1 m 0 ; U=2 f=400
          R resistor 10,4 a c ; R=1000
          C capacitor 17,11,1 c 0 ; C=1e-6''',
          rails: const {'0': 20},
        ),
        (p) => 5 * max(1 / p('U1', 'f'), p('R', 'R') * p('C', 'C')) + 1 / p('U1', 'f'),
        (c) {
          final q = SteadyState(c.sim.sch), tau = c.p('R', 'R') * c.p('C', 'C');
          double part(String s) => c.p(s, 'U') / sqrt(1 + sq(2 * pi * c.p(s, 'f') * tau));
          final a = part('U1'), b = part('U2');
          final one = (c.p('U1', 'f') - c.p('U2', 'f')).abs() < 1e-6 * c.p('U1', 'f'), t = c.end * .97;
          return [
            _q('Дял на първата честота', 'First-frequency part', r'U_1 = \frac{U}{\sqrt{1 + (2 π f R C)^2}}', a, 'V'),
            _q('Дял на втората честота', 'Second-frequency part', null, b, 'V'),
            if (!one) cmp('Ефективна стойност', 'RMS value', r'U = \sqrt{U_1^2 + U_2^2}', 'V', sqrt(a * a + b * b), q.rms('C'), tol: .001),
            say(
              'Моментна стойност: наслагване и анализ във времето',
              'Instant value: superposition and time-domain analysis',
              null,
              '${fq(q.at('C', t), 'V', 3)} · ${fq(c.at('C', t).u, 'V', 3)}',
              '${fq(q.at('C', t), 'V', 3)} · ${fq(c.at('C', t).u, 'V', 3)}',
            ),
          ];
        },
        n: 6000,
        knobs: const ['U1.U', 'U2.U', 'U2.f', 'R.R', 'C.C'],
        probes: const [Probe.u('C')],
      ),
    ],
  ),
  en(
    'mt.event',
    Cat.meters,
    Level.university,
    'Точен момент на превключване|Exact switching instant',
    'Симулаторът напредва на стъпки. Ако елемент превключи между две стъпки, моментът се търси с деление на интервала, докато се намери достатъчно точно.|A simulator advances in steps. If a device switches between two steps, the instant is found by halving the interval until it is accurate enough.',
    'Прагът се пресича веднъж в рамките на стъпката.|The threshold is crossed once within a step.',
    limits: 'Ако прагът се пресече два пъти в една стъпка, събитието може да се пропусне – стъпката трябва да е по-малка.|If the threshold is crossed twice in one step the event may be missed; the step must be smaller.',
    src: 'spice',
    part: 'gdt',
    formula: r't = R C \ln(\frac{U}{U - U_b})',
    tags: 'събитие нулева точка бисекция стъпка симулация праг event zero crossing',
    demos: [
      tran(
        'Запалване на газоразрядник',
        'Firing of a gas discharge tube',
        () => net(
          '''
          U vdc 4,10,1 a 0 ; U=150
          R resistor 9,4 a c ; R=100000 Rθ=1
          C capacitor 15,10,1 c 0 ; C=1e-7
          F1 gdt 21,10,1 c 0 ; Ub=90''',
          rails: const {'0': 16},
        ),
        (p) => 1.6 * p('R', 'R') * p('C', 'C'),
        (c) {
          final u = c.p('U', 'U'), b = c.p('F1', 'Ub'), tau = c.p('R', 'R') * c.p('C', 'C'), t = u > b ? tau * log(u / (u - b)) : double.infinity;
          if (t > .95 * c.end) return [say('Прагът не се достига в показаното време.', 'The threshold is not reached in the time shown.')];
          double first(bool located) {
            final e = c.sim.transient(TranSetup(c.end, steps: 40, located: located));
            for (final s in e) {
              if (c.sim.stateOf('F1', s).cur.abs() > 1e-4) return s.t;
            }
            return double.nan;
          }

          final rough = first(false), exact = _strike(c, t);
          return [
            cmp('Момент на запалване', 'Firing instant', r't = R C \ln(\frac{U}{U - U_b})', 's', t, exact, tol: .002),
            _q('Първа точка след запалването при 40 стъпки', 'First point after firing with 40 steps', null, rough, 's'),
            _q('Дължина на стъпката', 'Step length', null, c.end / 40, 's'),
          ];
        },
        n: 4000,
        knobs: const ['U.U', 'R.R', 'C.C', 'F1.Ub'],
        probes: const [Probe.u('C')],
      ),
    ],
  ),
  en(
    'dg.xstate',
    Cat.combinational,
    Level.university,
    'Неизвестно състояние X и изключен изход Z|Unknown state X and disabled output Z',
    'X означава „0 или 1, но не знаем кое“. Z означава, че изходът е изключен и не управлява линията.|X means “0 or 1, but we do not know which”. Z means the output is disabled and does not drive the line.',
    'Две изходни нива върху една линия: 0 срещу 1 дава X, а Z отстъпва.|Two drivers on one line: 0 against 1 gives X, and Z yields.',
    limits: 'Проверката е елемент по елемент и е песимистична: в примера Y винаги е A, но при неизвестно S симулаторът показва X. В „Цифрова схема“ включете „Четири нива“.|The evaluation is gate by gate and pessimistic: here Y always equals A, yet with an unknown S the simulator shows X. In “Logic circuit” switch on “Four levels”.',
    src: 'mano',
    formula: r'0 · X = 0,  1 + X = 1,  1 · X = X',
    tags: 'X Z тристабилен висок импеданс конфликт шина неопределено unknown high impedance',
    demos: [
      LogicDemo(
        const Tx('Y = A при всяко S', 'Y = A for any S'),
        () => LogicCircuit(
          ['A', 'S'],
          [
            LGate('n', GateKind.not, ['S'], ['N'], 1, 1.5),
            LGate('p', GateKind.and, ['A', 'S'], ['P'], 2.2, 0),
            LGate('q', GateKind.and, ['A', 'N'], ['Q'], 2.2, 1.5),
            LGate('y', GateKind.or, ['P', 'Q'], ['Y'], 3.4, .8),
          ],
          ['Y'],
        ),
        script: const [
          {'A': false, 'S': false},
          {'A': true, 'S': false},
          {'A': true, 'S': true},
          {'A': false, 'S': true},
        ],
        steps: (c) => [
          law('Логическа функция', 'Logic function', r'Y = A S + A \bar{S} = A'),
          law('Нула решава И', 'Zero decides AND', r'0 · X = 0'),
          law('Единица решава ИЛИ', 'One decides OR', r'1 + X = 1'),
          law('Останалите случаи са неизвестни', 'Other cases are unknown', r'1 · X = X'),
        ],
      ),
    ],
  ),
  en(
    'wr.boards',
    Cat.wiring,
    Level.school,
    'Макетна и печатна платка|Breadboard and printed circuit board',
    'На макетната платка компонентите се вкарват в свързани отвори. На печатната платка връзките са медни писти, чието съпротивление зависи от ширината.|On a breadboard parts plug into connected holes. On a printed board the connections are copper tracks whose resistance depends on their width.',
    'Права писта с постоянна ширина; медта е при 20 °C.|A straight track of constant width; copper at 20 °C.',
    limits: 'Формулата за нагряването е приближение на IPC-2221 за външен слой. Инструментите в лабораторията подреждат и прокарват схемата автоматично, но корпусите са условни и няма гаранция за производство.|The heating formula is the IPC-2221 approximation for an outer layer. The lab tools place and route the circuit automatically, but the footprints are generic and manufacturability is not guaranteed.',
    src: 'ipc2221 aoe:1',
    formula: r'R = \frac{ρ L}{w d}',
    tags: 'PCB писта мед Gerber протоборд breadboard макет запояване ширина ток',
    demos: [
      sc(
        r'''
        I|ток|current|A|1|0.05|10
        w|ширина на пистата|track width|mm|0.5|0.1|10
        d|дебелина на медта|copper thickness|µm|35|18|105
        L|дължина|length|mm|50|5|300
        ρ|специфично съпротивление|resistivity|nΩ·m|17.2|16|25''',
        r'''
        R|съпротивление на пистата|track resistance|Ω|\frac{ρ L}{w d}
        U|пад на напрежението|voltage drop|V|I R
        P|топлинна мощност|heat|W|I^2 R
        D|приблизително загряване|approximate heating|K|=
        #Загряване по IPC-2221 (сечение A в mil²)|IPC-2221 heating (section A in mil²)|I = 0.048 D^{0.44} A^{0.725}''',
        fn: {'D': (v) => pow(v['I'] / (.048 * pow(v['w'] * v['d'] / sq(25.4e-6), .725)), 1 / .44).toDouble()},
        x: 'w',
        y: 'R',
        draw: (s) {
          s.rect(const Rect.fromLTWH(30, 52, 330, 70), const Color(0xFF0E3B2A), fill: true, round: 6);
          final h = 6 + 5 * s['w'] * 1e3;
          s.rect(Rect.fromCenter(center: const Offset(195, 87), width: 270, height: min(h, 56)), C.orange, fill: true, round: 3);
          for (final x in const [60.0, 330.0]) {
            s.circle(Offset(x, 87), 14, C.yellow, fill: true);
            s.circle(Offset(x, 87), 6, C.bg, fill: true);
          }
          s.arrow(const Offset(80, 36), const Offset(160, 36), C.teal);
          s.text(s.val('I'), const Offset(172, 36), c: C.teal);
          s.text(s.val('w'), const Offset(270, 36));
          s.mid('${s.val('R')}    ${s.val('U')}', const Offset(195, 142), bold: true);
        },
      ),
    ],
  ),
];

/// Моментът на запалване: токът през разрядника скача (точна мрежа).
double _strike(CircuitCtx c, double guess) {
  for (var i = 0; i <= 4000; i++) {
    final t = c.end * i / 4000;
    if (c.at('F1', t).cur.abs() > 1e-3) return t;
  }
  return double.nan;
}
