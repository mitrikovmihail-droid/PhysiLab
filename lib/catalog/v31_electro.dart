import '../core/linalg.dart' show Complex;
import 'compact.dart';
import 'draw.dart';
import 'kit.dart';

/// PhysiLab 3.1 · предложения 112–141: електротехника.
final v31Electro = <Entry>[
  en(
    'dc.branchcurrent',
    Cat.dcCircuits,
    Level.school,
    'Метод на клоновите токове|Branch-current method',
    'Всеки клон получава неизвестен ток. Законите на Кирхоф дават точно толкова независими уравнения, колкото са токовете.|Every branch gets an unknown current. Kirchhoff’s laws give exactly as many independent equations as there are currents.',
    'Линейна верига; посоките на токовете се избират предварително, а знакът минус показва обратна посока.|Linear circuit; current directions are chosen beforehand and a minus sign means the opposite direction.',
    src: 'sadiku up2:10',
    formula: r'I_1 + I_2 = I_3',
    tags: 'кирхоф възли контури система уравнения',
    demos: [
      dc(
        'Два източника и общ товар',
        'Two sources and a shared load',
        () => _two(12, 9),
        knobs: const ['U1.U', 'U2.U', 'R1.R', 'R2.R', 'R3.R'],
        steps: (c) {
          final a = c.p('R1', 'R'), b = c.p('R2', 'R'), g = c.p('R3', 'R'), u = c.p('U1', 'U'), w = c.p('U2', 'U');
          final d = a * b + a * g + b * g, v = {'Δ': d, 'I_1': (u * (b + g) - w * g) / d, 'I_2': (w * (a + g) - u * g) / d};
          v['I_3'] = v['I_1']! + v['I_2']!;
          return [
            say('Възел: сборът на токовете', 'Node: sum of the currents', r'I_1 + I_2 - I_3 = 0'),
            say('Ляв контур', 'Left loop', r'U_1 = I_1 R_1 + I_3 R_3'),
            say('Десен контур', 'Right loop', r'U_2 = I_2 R_2 + I_3 R_3'),
            c.st('Детерминанта на системата', 'Determinant of the system', r'Δ = R_1 R_2 + R_1 R_3 + R_2 R_3', 'Ω²', v),
            c.st('Ток в първия клон', 'Current in branch 1', r'I_1 = \frac{U_1 (R_2 + R_3) - U_2 R_3}{Δ}', 'A', v),
            c.st(
              'Ток във втория клон',
              'Current in branch 2',
              r'I_2 = \frac{U_2 (R_1 + R_3) - U_1 R_3}{Δ}',
              'A',
              v,
              v['I_2']! < 0 ? 'Знакът минус: токът тече обратно на избраната посока и зарежда U2.' : 'Посоката съвпада с избраната.',
              v['I_2']! < 0 ? 'The minus sign: the current flows against the chosen direction and charges U2.' : 'The direction matches the choice.',
            ),
            c.st('Ток през товара', 'Load current', r'I_{R3} = I_1 + I_2', 'A', v),
          ];
        },
      ),
    ],
  ),
  en(
    'dc.capacitors',
    Cat.dcCircuits,
    Level.school,
    'Свързване на кондензатори|Connecting capacitors',
    'Паралелно капацитетите се събират. Последователно зарядът е общ, а най-малкият кондензатор получава най-голямото напрежение.|In parallel capacitances add. In series the charge is shared and the smallest capacitor takes the largest voltage.',
    'Идеални линейни кондензатори, незаредени в началото.|Ideal linear capacitors, initially uncharged.',
    limits: 'В реална последователна верига утечките определят напреженията след дълго време и се добавят изравняващи резистори.|In a real series string leakage sets the long-term voltages, so balancing resistors are added.',
    src: 'up2:8 sadiku',
    formula: r'\frac{1}{C} = \frac{1}{C_1} + \frac{1}{C_2}',
    tags: 'последователно паралелно капацитет заряд батерия от кондензатори',
    demos: [
      tran(
        'Последователно',
        'Series',
        () => loop(
          Ser([
            r('R1', 1000),
            const El('C1', 'capacitor', {'C': 10e-6}),
            const El('C2', 'capacitor', {'C': 20e-6}),
          ]),
          p: const {'U': 12},
        ),
        (p) => 14 * p('R1', 'R') * p('C1', 'C') * p('C2', 'C') / (p('C1', 'C') + p('C2', 'C')),
        (c) {
          final a = c.p('C1', 'C'), b = c.p('C2', 'C'), k = a * b / (a + b);
          final v = {'C': k, 'Q': k * c.p('U', 'U'), 'U_1': c.at('C1', c.end).u, 'U_2': c.at('C2', c.end).u};
          return [
            c.st('Общ капацитет', 'Total capacitance', r'C = \frac{C_1 C_2}{C_1 + C_2}', 'F', v),
            c.st('Общ заряд', 'Shared charge', r'Q = C U', 'C', v),
            c.st('Напрежение върху C1', 'Voltage on C1', r'U_1 = \frac{Q}{C_1}', 'V', v, null, null, 1e-3),
            c.st('Напрежение върху C2', 'Voltage on C2', r'U_2 = \frac{Q}{C_2}', 'V', v, null, null, 1e-3),
          ];
        },
        knobs: const ['C1.C', 'C2.C', 'U.U'],
        probes: const [Probe.u('C1'), Probe.u('C2')],
      ),
      tran(
        'Паралелно',
        'Parallel',
        () => loop(
          Ser([
            r('R1', 1000),
            const Par([
              El('C1', 'capacitor', {'C': 10e-6}),
              El('C2', 'capacitor', {'C': 20e-6}),
            ]),
          ]),
          p: const {'U': 12},
        ),
        (p) => 14 * p('R1', 'R') * (p('C1', 'C') + p('C2', 'C')),
        (c) {
          final u = c.at('C1', c.end).u, v = {'C': c.p('C1', 'C') + c.p('C2', 'C'), 'Q_1': c.p('C1', 'C') * u, 'Q_2': c.p('C2', 'C') * u};
          v['Q'] = v['C']! * c.p('U', 'U');
          return [
            c.st('Общ капацитет', 'Total capacitance', r'C = C_1 + C_2', 'F', v),
            c.st('Заряд в C1', 'Charge in C1', r'Q_1 = C_1 U', 'C', v, null, null, 1e-3),
            c.st('Заряд в C2', 'Charge in C2', r'Q_2 = C_2 U', 'C', v, null, null, 1e-3),
            c.st('Общ заряд', 'Total charge', r'Q = Q_1 + Q_2', 'C', v, null, null, 1e-3),
          ];
        },
        knobs: const ['C1.C', 'C2.C', 'U.U'],
        probes: const [Probe.u('C1'), Probe.i('C1', scale: 1000), Probe.i('C2', scale: 1000)],
      ),
    ],
  ),
  en(
    'dc.inductors',
    Cat.dcCircuits,
    Level.school,
    'Свързване на бобини|Connecting inductors',
    'Последователно индуктивностите се събират. Паралелно се събират обратните им стойности, а токът се дели обратно на индуктивността.|In series inductances add. In parallel their reciprocals add and the current divides inversely to the inductance.',
    'Без взаимна индуктивност между бобините и без насищане.|No mutual inductance between the coils and no saturation.',
    limits: 'При магнитна връзка се добавя ±2M.|Magnetic coupling adds ±2M.',
    src: 'sadiku up2:14',
    formula: r'L = L_1 + L_2',
    tags: 'последователно паралелно индуктивност',
    demos: [
      tran(
        'Последователно',
        'Series',
        () => loop(
          Ser([
            r('R1', 10),
            const El('L1', 'inductor', {'L': 2e-3}),
            const El('L2', 'inductor', {'L': 3e-3}),
          ]),
        ),
        (p) => 6 * (p('L1', 'L') + p('L2', 'L')) / p('R1', 'R'),
        (c) {
          final t = c.end / 12, l = c.p('L1', 'L') + c.p('L2', 'L'), v = {'L': l, 'u_1': c.at('L1', t).u, 'u_2': c.at('L2', t).u};
          v['τ'] = l / (c.p('R1', 'R') + .002);
          return [
            c.st('Обща индуктивност', 'Total inductance', r'L = L_1 + L_2', 'H', v),
            c.st('Времеконстанта', 'Time constant', r'τ = \frac{L}{R_1}', 's', v, null, null, 3e-3),
            c.st(
              'Напреженията се делят като индуктивностите',
              'Voltages divide like the inductances',
              r'u_2 = u_1 \frac{L_2}{L_1}',
              'V',
              v,
              'Отчетено при половин времеконстанта от симулацията.',
              'Read from the simulation at half a time constant.',
              1e-2,
            ),
          ];
        },
        knobs: const ['L1.L', 'L2.L'],
        probes: const [Probe.u('L1'), Probe.u('L2'), Probe.i('R1', scale: 10)],
      ),
      tran(
        'Паралелно',
        'Parallel',
        () => loop(
          Ser([
            r('R1', 10),
            const Par([
              El('L1', 'inductor', {'L': 2e-3}),
              El('L2', 'inductor', {'L': 3e-3}),
            ]),
          ]),
        ),
        (p) => 6 * p('L1', 'L') * p('L2', 'L') / (p('L1', 'L') + p('L2', 'L')) / p('R1', 'R'),
        (c) {
          final a = c.p('L1', 'L'), b = c.p('L2', 'L'), v = {'L': a * b / (a + b), 'i': c.at('R1', c.end).cur, 'i_1': c.at('L1', c.end).cur};
          return [
            c.st('Обща индуктивност', 'Total inductance', r'L = \frac{L_1 L_2}{L_1 + L_2}', 'H', v),
            say('Общият магнитен поток дели тока', 'The common flux divides the current', r'L_1 i_1 = L_2 i_2'),
            c.st('Ток през L1', 'Current through L1', r'i_1 = i \frac{L_2}{L_1 + L_2}', 'A', v, null, null, 1e-2),
          ];
        },
        knobs: const ['L1.L', 'L2.L'],
        probes: const [Probe.i('L1', scale: 10), Probe.i('L2', scale: 10), Probe.u('L1')],
      ),
    ],
  ),
  en(
    'dc.wire',
    Cat.dcCircuits,
    Level.school,
    'Сечение и токоносимост на проводник|Wire cross-section and ampacity',
    'По-тънкият и по-дълъг проводник има по-голямо съпротивление: губи напрежение и се нагрява.|A thinner and longer wire has more resistance: it drops voltage and heats up.',
    'Еднородна кръгла жица, постоянен ток, ρ при работната температура.|Uniform round wire, direct current, ρ at the working temperature.',
    limits: 'Допустимият ток не следва от една формула: зависи от изолацията, начина на полагане, околната температура и приложимия стандарт.|Permissible current does not follow from one formula: it depends on insulation, installation method, ambient temperature and the applicable standard.',
    src: 'up2:9 iec60228',
    formula: r'S = \frac{π d^2}{4}',
    tags: 'кабел пад на напрежение плътност на тока ampacity',
    uses: 'Избор на кабели, удължители, намотки.|Choosing cables, extension leads, windings.',
    demos: [
      sc(
        r'''
        d|диаметър на жилото|core diameter|mm|1.784|0.2|8
        l|дължина на двата проводника общо|total length of both conductors|m|40|1|500|log
        I|ток|current|A|10|0.1|60
        ρ|специфично съпротивление (мед, 20 °C)|resistivity (copper, 20 °C)|Ω·m|1.724e-8|1.5e-8|1.2e-6|log
        U|захранващо напрежение|supply voltage|V|230|5|400''',
        r'''
        S|сечение|cross-section|m²|\frac{π d^2}{4}
        R|съпротивление|resistance|Ω|\frac{ρ l}{S}
        ΔU|пад на напрежение|voltage drop|V|I R
        P|топлинни загуби|heat loss|W|I^2 R
        J|плътност на тока|current density|A/m²|\frac{I}{S}
        k|относителен пад|relative drop||\frac{ΔU}{U}''',
        x: 'd',
        y: 'ΔU',
        draw: (s) {
          final q = clamp01(s['J'] / 2e7), h = 6 + 5 * s['d'] * 1e3;
          final c = Color.lerp(C.orange, C.red, q)!;
          if (q > .3) s.glow(const Offset(150, 90), 70, c.withValues(alpha: .5 * q));
          s.rect(Rect.fromCenter(center: const Offset(150, 90), width: 240, height: h), c, fill: true, round: 3);
          for (var i = 0; i < 7; i++) {
            s.ball(Offset(35 + (i * 34 + s.t * 25) % 230, 90 + (rnd(i) - .5) * h * .6), 3, C.blue);
          }
          s.circle(const Offset(335, 80), h / 2 + 3, C.dim);
          s.circle(const Offset(335, 80), h / 2, c, fill: true);
          s.mid('S = ${fmt(s['S'] * 1e6, 3)} mm²', const Offset(335, 134), size: 12);
          s.mid('J = ${fmt(s['J'] / 1e6, 3)} A/mm²', const Offset(150, 134), size: 12);
          vals(s, ['R', 'ΔU', 'P']);
        },
      ),
    ],
  ),
  en(
    'dc.breakdown',
    Cat.dcCircuits,
    Level.university,
    'Пробивно напрежение на изолатор|Insulator breakdown voltage',
    'При достатъчно силно поле изолаторът внезапно започва да провежда. По-дебелият слой издържа повече.|In a strong enough field an insulator suddenly conducts. A thicker layer withstands more.',
    'Еднородно поле между успоредни плочи; E_b е измерена за същия материал, дебелина и условия.|Uniform field between parallel plates; E_b is measured for the same material, thickness and conditions.',
    limits: 'Пробивът зависи от влажност, налягане, форма, честота и стареене. Острите ръбове го намаляват рязко. Не е оценка за безопасност.|Breakdown depends on humidity, pressure, shape, frequency and ageing. Sharp edges lower it drastically. Not a safety assessment.',
    src: 'up2:8 callister',
    formula: r'U_b ≈ E_b d',
    tags: 'диелектрична якост искра въздух изолация dielectric strength',
    demos: [
      sc(
        r'''
        E_b|диелектрична якост (сух въздух, 1 atm)|dielectric strength (dry air, 1 atm)|MV/m|3|1|200|log
        d|дебелина|thickness|mm|2|0.05|20|log
        U|приложено напрежение|applied voltage|kV|4|0|60
        k|коефициент на запас|safety factor||3|1|10''',
        r'''
        U_b|очаквано пробивно напрежение|expected breakdown voltage|V|E_b d
        E|поле в изолатора|field in the insulator|V/m|\frac{U}{d}
        U_w|работно напрежение със запас|working voltage with margin|V|\frac{U_b}{k}''',
        x: 'd',
        y: 'U_b',
        draw: (s) {
          final hit = s['U'] >= s['U_b'], g = 34 + 60 * clampLog(s['d'], 5e-5, .02);
          final y0 = 88 - g / 2, y1 = 88 + g / 2;
          s.rect(Rect.fromLTRB(90, y0 - 12, 310, y0), C.steel, fill: true);
          s.rect(Rect.fromLTRB(90, y1, 310, y1 + 12), C.steel, fill: true);
          s.rect(Rect.fromLTRB(90, y0, 310, y1), C.blue.withValues(alpha: .15), fill: true);
          if (hit) {
            final j = (s.t * 12).floor();
            final p = [for (var i = 0; i <= 8; i++) Offset(200 + (i % 8 == 0 ? 0 : (rnd(i + 9 * j) - .5) * 40), y0 + g * i / 8)];
            s.glow(Offset(200, 88), 40, C.yellow);
            s.poly(p, C.yellow, w: 2.5);
          } else {
            for (var i = 0; i < 9; i++) {
              s.arrow(
                Offset(106 + i * 23.5, y0 + 2),
                Offset(106 + i * 23.5, y1 - 2),
                C.orange.withValues(alpha: .25 + .7 * clamp01(s['U'] / s['U_b'])),
              );
            }
          }
          vals(s, ['U_b', 'E', 'U_w']);
          s.text(
            hit ? tr('пробив', 'breakdown') : tr('издържа', 'withstands'),
            const Offset(390, 12),
            align: 1,
            c: hit ? C.red : C.green,
            bold: true,
          );
        },
      ),
    ],
  ),
  en(
    'dc.safety',
    Cat.dcCircuits,
    Level.school,
    'Електробезопасност|Electrical safety',
    'При повреда металният корпус може да попадне под напрежение. Защитният проводник отвежда тока и кара защитата да изключи.|A fault can make a metal case live. The protective conductor carries the current away and makes the protection trip.',
    'Виртуален учебен модел: тялото е заменено с един резистор, контактът е постоянен.|Virtual teaching model: the body is replaced by one resistor and the contact is steady.',
    limits: 'Импедансът на тялото зависи от напрежението, влагата, пътя и площта на контакта. Моделът не определя безопасно напрежение или ток. Не повтаряй опита с реална мрежа.|Body impedance depends on voltage, moisture, path and contact area. The model does not define a safe voltage or current. Never repeat this with real mains.',
    src: 'iec60479 up2:10',
    formula: r'I_h = \frac{U_c}{R_h}',
    tags: 'заземяване зануляване токов удар дефектнотокова защита корпус',
    demos: [
      acs(
        'Повреда към корпуса (само модел)',
        'Fault to the case (model only)',
        () => loop(
          Ser([
            r('R1', .5),
            Par([r('R2', 1.5), r('R3', 2000)]),
          ]),
          type: 'vac',
          p: const {'U': 230, 'f': 50},
        ),
        (c) {
          final a = c.p('R1', 'R'), b = c.p('R2', 'R'), h = c.p('R3', 'R'), p = b * h / (b + h);
          final v = {'R_p': p, 'U_c': c.ac!.urms('R3'), 'I_h': c.ac!.irms('R3'), 'I_f': c.ac!.irms('R1'), 'U': c.p('U', 'U'), 'R_1': a};
          return [
            c.st('R2 – защитен проводник, R3 – тяло', 'R2 – protective conductor, R3 – body', r'R_p = \frac{R_2 R_3}{R_2 + R_3}', 'Ω', v),
            c.st(
              'Ток на повредата',
              'Fault current',
              r'I_f = \frac{U}{R_1 + R_p}',
              'A',
              v,
              'Големият ток задейства предпазителя.',
              'The large current operates the fuse.',
              1e-3,
            ),
            c.st('Напрежение на корпуса', 'Case voltage', r'U_c = I_f R_p', 'V', v, null, null, 1e-3),
            c.st(
              'Ток през резистора на тялото',
              'Current in the body resistor',
              r'I_h = \frac{U_c}{R_3}',
              'A',
              v,
              'Прекъснат защитен проводник (голямо R2) оставя корпуса под пълно напрежение, без предпазителят да изключи.',
              'A broken protective conductor (large R2) leaves the case fully live without blowing the fuse.',
              1e-3,
            ),
          ];
        },
        knobs: const ['R2.R', 'R3.R', 'R1.R'],
        probes: const [Probe.u('R3')],
        note: const Tx(
          'Дефектнотоковата защита сравнява токовете в двата проводника и изключва при разлика.',
          'A residual-current device compares both conductor currents and trips on a difference.',
        ),
      ),
    ],
  ),
  en(
    'dc.faults',
    Cat.dcCircuits,
    Level.school,
    'Анализ на повреди|Fault analysis',
    'Прекъснатата верига няма ток, но напрежението застава върху прекъсването. При късо съединение токът се ограничава само от малките вътрешни съпротивления.|An open circuit has no current, yet the voltage appears across the break. In a short circuit only small internal resistances limit the current.',
    'Източник с вътрешно съпротивление; няма безкраен ток.|Source with internal resistance; the current is never infinite.',
    src: 'up2:10 aoe',
    formula: r'I_k = \frac{E}{r + R_w}',
    tags: 'прекъсване късо съединение диагностика мултицет',
    demos: [
      dc(
        'Прекъсване',
        'Open circuit',
        () => loop(
          Ser([
            const El('S1', 'switch', {'on': 0}),
            r('R1', 100),
            r('R2', 50),
          ]),
          type: 'battery',
          p: const {'U': 9, 'r': .5},
        ),
        knobs: const ['S1.on', 'R1.R', 'R2.R'],
        steps: (c) {
          final v = {'U_x': c.dcAt('S1').u, 'U_a': c.dcAt('R1').u, 'I': c.dcAt('R1').cur, 'r': c.p('U', 'r')};
          final open = c.p('S1', 'on') < .5;
          return [
            say(
              open ? 'Токът е нула' : 'Веригата е затворена',
              open ? 'The current is zero' : 'The circuit is closed',
              open ? r'I ≈ 0' : r'I = \frac{E}{R_1 + R_2 + r}',
              'I = ${fq(v['I']!, 'A', 3)}',
              'I = ${fq(v['I']!, 'A', 3)}',
            ),
            say('Върху ключа', 'Across the switch', null, fq(v['U_x']!, 'V', 3), fq(v['U_x']!, 'V', 3)),
            say(
              'Върху здравия резистор R1',
              'Across the healthy resistor R1',
              null,
              '${fq(v['U_a']!, 'V', 3)}. Волтметърът показва цялото напрежение там, където е прекъсването.',
              '${fq(v['U_a']!, 'V', 3)}. The voltmeter shows the whole voltage where the break is.',
            ),
          ];
        },
      ),
      dc(
        'Късо съединение',
        'Short circuit',
        () => loop(
          Ser([
            r('R2', 1),
            Par([
              r('R1', 100),
              const El('S1', 'switch', {'on': 1}),
            ]),
          ]),
          type: 'battery',
          p: const {'U': 9, 'r': .5},
        ),
        knobs: const ['S1.on', 'U.r', 'R1.R'],
        steps: (c) {
          final short = c.p('S1', 'on') > .5, v = {'I': c.dcAt('R2').cur, 'r': c.p('U', 'r'), 'E': c.p('U', 'U')};
          v['P_r'] = sq(v['I']!) * v['r']!;
          return [
            if (short)
              c.st(
                'Ток на късо съединение',
                'Short-circuit current',
                r'I = \frac{E}{r + R_2}',
                'A',
                v,
                'R2 е съпротивлението на проводниците.',
                'R2 is the wire resistance.',
                2e-2,
              ),
            if (!short) c.st('Нормален ток', 'Normal current', r'I = \frac{E}{r + R_2 + R_1}', 'A', v, null, null, 1e-3),
            c.st('Нагряване вътре в батерията', 'Heating inside the battery', r'P_r = I^2 r', 'W', v),
          ];
        },
      ),
    ],
  ),
  en(
    'dc.galvanic',
    Cat.dcCircuits,
    Level.school,
    'Галваничен елемент|Galvanic cell',
    'Два различни метала в електролит създават напрежение. По-активният метал се разтваря и отдава електрони.|Two different metals in an electrolyte create a voltage. The more active metal dissolves and gives up electrons.',
    'Елемент на Даниел Zn–Cu, z = 2; активностите са заменени с концентрации.|Zn–Cu Daniell cell, z = 2; activities are replaced by concentrations.',
    limits: 'Поляризацията и изчерпването не се моделират.|Polarisation and depletion are not modelled.',
    src: 'up2:9 up2:10',
    formula: r'E = E_0 - \frac{R T}{2 N_A e} \ln \frac{c_{Zn}}{c_{Cu}}',
    tags: 'батерия електрод нернст цинк мед даниел химичен източник',
    demos: [
      sc(
        r'''
        E_0|стандартна ЕДН|standard EMF|V|1.1|0.2|3
        a|концентрация на Zn²⁺|Zn²⁺ concentration|mol/L|1|0.001|2|log
        b|концентрация на Cu²⁺|Cu²⁺ concentration|mol/L|1|0.001|2|log
        T|температура|temperature|K|298|273|353
        r|вътрешно съпротивление|internal resistance|Ω|2|0.1|50|log
        R_L|товар|load|Ω|10|0.5|1000|log''',
        r'''
        E|ЕДН по Нернст|EMF from Nernst|V|E_0 - \frac{R T}{2 N_A e} \ln \frac{a}{b}
        I|ток|current|A|\frac{E}{R_L + r}
        U|напрежение на изводите|terminal voltage|V|I R_L''',
        x: 'R_L',
        y: 'U',
        draw: (s) {
          s.rect(const Rect.fromLTRB(70, 60, 190, 156), C.blue.withValues(alpha: .12), fill: true);
          s.rect(const Rect.fromLTRB(210, 60, 330, 156), C.blue.withValues(alpha: .15 + .35 * clampLog(s['b'], 1, 2000)), fill: true);
          s.rect(const Rect.fromLTRB(110, 36, 130, 140), C.steel, fill: true);
          s.rect(const Rect.fromLTRB(270, 36, 290, 140), C.orange, fill: true);
          s.poly(const [Offset(165, 110), Offset(165, 48), Offset(235, 48), Offset(235, 110)], C.dim, w: 9);
          s.poly(const [Offset(120, 36), Offset(120, 16), Offset(280, 16), Offset(280, 36)], C.dim, w: 2);
          final k = clamp01(s['I'] / .3) * .9 + .1;
          for (var i = 0; i < 5; i++) {
            s.ball(Offset(124 + (i * 32 + s.t * 60 * k) % 156, 16), 3, C.teal);
            final q = (s.t * .25 * k + i / 5) % 1;
            s.ball(Offset(108 - q * 30, 70 + 14.0 * i), 3, C.steel);
            s.ball(Offset(322 - q * 30, 70 + 14.0 * i), 3, C.orange);
          }
          s.mid('Zn −', const Offset(90, 26), size: 12);
          s.mid('Cu +', const Offset(312, 26), size: 12);
          s.mid('e⁻ →', const Offset(200, 30), size: 11, c: C.teal);
          vals(s, ['E', 'I', 'U'], at: const Offset(338, 60));
        },
      ),
    ],
  ),
  en(
    'ac.complex',
    Cat.acCircuits,
    Level.university,
    'Комплексни числа и векторна диаграма|Complex numbers and phasors',
    'Импедансът е комплексно число: реалната част е съпротивлението, имагинерната – реактивното съпротивление. Дължината и ъгълът дават големината и дефазирането.|Impedance is a complex number: the real part is resistance, the imaginary part reactance. Its length and angle give magnitude and phase shift.',
    'Една обща честота; всички фазори са или ефективни, или върхови стойности.|One common frequency; all phasors are either RMS or peak values.',
    src: 'sadiku',
    formula: r'Z = R + j X = |Z| ∠ φ'.replaceAll('|', r'¦'),
    tags: 'фазор импеданс модул аргумент ъгъл atan2 векторна диаграма',
    demos: [
      sc(
        r'''
        a|реална част (R)|real part (R)|Ω|30|-60|60
        b|имагинерна част (X)|imaginary part (X)|Ω|40|-60|60
        U|ефективно напрежение|RMS voltage|V|50|1|230
        f|честота|frequency|Hz|50|1|1000|log''',
        r'''
        Z|модул|modulus|Ω|\sqrt{a^2 + b^2}
        #Ъгълът се взема с квадранта, не само с arctan|The angle must respect the quadrant, not just arctan|φ = atan2(b, a)
        φ|фаза на импеданса|impedance phase|°|=
        I|ефективен ток|RMS current|A|\frac{U}{Z}''',
        fn: {'φ': (v) => atan2(v['b'], v['a'])},
        draw: (s) {
          const o = Offset(120, 150);
          s.arrow(const Offset(20, 150), const Offset(228, 150), C.dim);
          s.arrow(const Offset(120, 262), const Offset(120, 38), C.dim);
          s.text('Re', const Offset(218, 156), size: 11);
          s.text('Im', const Offset(126, 34), size: 11);
          final z = Offset(s['a'] * 1.6, -s['b'] * 1.6), ph = s['φ'];
          s.line(o, o + Offset(z.dx, 0), C.orange, 4);
          s.line(o + Offset(z.dx, 0), o + z, C.violet, 4);
          s.arrow(o, o + z, C.yellow, w: 3);
          s.poly([for (var i = 0; i <= 30; i++) o + Offset(cos(ph * i / 30), -sin(ph * i / 30)) * 26], C.green, w: 2);
          vals(s, ['Z', 'φ', 'I']);
          final pl = s.plot(const Rect.fromLTWH(252, 96, 136, 120), 0, 2, -1.1, 1.1, x: 't/T', y: 'u, i');
          pl.fn((t) => sin(2 * pi * t), C.blue);
          pl.fn((t) => .7 * sin(2 * pi * t - ph), C.red);
          pl.vline((s.t * .25) % 2, C.dim);
          s.mid(
            s['b'] > 0 ? tr('токът изостава', 'current lags') : (s['b'] < 0 ? tr('токът изпреварва', 'current leads') : tr('във фаза', 'in phase')),
            const Offset(320, 242),
            size: 12,
            c: C.green,
          );
          if (s['a'] < 0) s.mid(tr('R < 0: активен елемент', 'R < 0: active element'), const Offset(320, 262), size: 11, c: C.red);
        },
      ),
    ],
  ),
  en(
    'ac.admittance',
    Cat.acCircuits,
    Level.university,
    'Адмитанс и сусцептанс|Admittance and susceptance',
    'При паралелни клонове е по-удобно да се събират проводимости. Адмитансът е обратната стойност на импеданса.|For parallel branches it is easier to add conductances. Admittance is the reciprocal of impedance.',
    'Линейни елементи, конвенция exp(jωt): B_C > 0, B_L < 0.|Linear elements, exp(jωt) convention: B_C > 0, B_L < 0.',
    src: 'sadiku',
    formula: r'Y = \frac{1}{Z} = G + j B',
    tags: 'проводимост паралелна верига siemens B G',
    demos: [
      acs(
        'Паралелни R, L и C',
        'Parallel R, L and C',
        () => loop(
          Par([
            r('R1', 200),
            const El('L1', 'inductor', {'L': .5}),
            const El('C1', 'capacitor', {'C': 40e-6}),
          ]),
          type: 'vac',
          p: const {'U': 24, 'f': 50},
        ),
        (c) {
          final w = 2 * pi * c.p('U', 'f'), g = 1 / c.p('R1', 'R'), bc = w * c.p('C1', 'C'), bl = -1 / (w * c.p('L1', 'L'));
          final v = {
            'f': c.p('U', 'f'),
            'ω': w,
            'G': g,
            'B_C': bc,
            'B_L': bl,
            'B': bc + bl,
            'Y': c.ac!.irms('U') / c.p('U', 'U'),
            'U': c.p('U', 'U'),
          };
          v['φ'] = atan(v['B']! / g) * 180 / pi;
          return [
            c.st('Кръгова честота', 'Angular frequency', r'ω = 2 π f', 'rad/s', v),
            c.st('Активна проводимост', 'Conductance', r'G = \frac{1}{R_1}', 'S', v),
            c.st('Сусцептанс на кондензатора', 'Capacitor susceptance', r'B_C = ω C_1', 'S', v),
            c.st('Сусцептанс на бобината', 'Inductor susceptance', r'B_L = -\frac{1}{ω L_1}', 'S', v),
            c.st('Общ сусцептанс', 'Total susceptance', r'B = B_C + B_L', 'S', v),
            if (v['Y']!.isFinite)
              c.st(
                'Модул на адмитанса',
                'Magnitude of admittance',
                r'Y = \sqrt{G^2 + B^2}',
                'S',
                v,
                'Сравнено с I/U от решението на схемата.',
                'Compared with I/U from the circuit solution.',
                1e-3,
              ),
            say(
              v['B']! > 0 ? 'Токът изпреварва напрежението' : 'Токът изостава от напрежението',
              v['B']! > 0 ? 'The current leads the voltage' : 'The current lags the voltage',
              r'φ = \arctan \frac{B}{G}',
              '${fmt(v['φ']!, 3)}°',
              '${fmt(v['φ']!, 3)}°',
            ),
          ];
        },
        knobs: const ['U.f', 'R1.R', 'L1.L', 'C1.C'],
        probes: const [Probe.i('R1', scale: 100), Probe.i('L1', scale: 100), Probe.i('C1', scale: 100)],
      ),
    ],
  ),
  en(
    'ac.skin',
    Cat.acCircuits,
    Level.university,
    'Повърхностен ефект|Skin effect',
    'Променливият ток се изтласква към повърхността на проводника. Работното сечение намалява, а съпротивлението расте с честотата.|Alternating current is pushed toward the wire surface. The useful cross-section shrinks and resistance grows with frequency.',
    'Добър проводник, линеен материал, синусоидален ток, самотен прав кръгъл проводник.|Good conductor, linear material, sinusoidal current, isolated straight round wire.',
    limits: 'Ефектът на близост между съседни проводници не е включен.|The proximity effect of neighbouring wires is not included.',
    src: 'griff pozar',
    formula: r'δ = \sqrt{\frac{2 ρ}{ω μ}}',
    tags: 'скин ефект дълбочина на проникване литцендрат високочестотен',
    uses: 'Литцендрат, посребрени и тръбни проводници, индукционно нагряване.|Litz wire, silver-plated and tubular conductors, induction heating.',
    demos: [
      sc(
        r'''
        f|честота|frequency|Hz|10000|50|1e7|log
        ρ|специфично съпротивление|resistivity|Ω·m|1.724e-8|1.5e-8|1e-6|log
        μ_r|относителна магнитна проницаемост|relative permeability||1|1|1000|log
        d|диаметър на проводника|wire diameter|mm|3|0.1|20|log''',
        r'''
        ω|кръгова честота|angular frequency|rad/s|2 π f
        δ|дълбочина на проникване|skin depth|m|\sqrt{\frac{2 ρ}{ω μ_r μ_0}}|Тук плътността на тока пада e пъти.|Here the current density falls by a factor e.
        #Точно решение с функции на Бесел|Exact solution with Bessel functions|k = \frac{R_{AC}}{R_{DC}}
        k|нарастване на съпротивлението|resistance increase||=''',
        fn: {'k': (v) => _rac(v['d'] / 2 / v['δ'])},
        x: 'f',
        y: 'k',
        draw: (s) {
          const o = Offset(110, 88);
          final x = s['d'] / 2 / s['δ'];
          final prof = memo('skin', [x], () => [for (var i = 0; i <= 24; i++) _jr(x, i / 24)]);
          for (var i = 24; i > 0; i--) {
            s.circle(o, 60 * i / 24, Color.lerp(C.bg2, C.orange, clamp01(prof[i]))!, fill: true);
          }
          s.circle(o, 60, C.steel, w: 2);
          final pl = s.plot(const Rect.fromLTWH(220, 34, 150, 100), 0, 1, 0, 1.05, x: 'r/a', y: tr('J/J пов.', 'J/J surf.'));
          pl.pts([for (var i = 0; i <= 24; i++) (i / 24, prof[i])], C.orange);
          vals(s, ['δ', 'k'], at: const Offset(8, 8));
        },
      ),
    ],
  ),
  en(
    'ac.mixedfreq',
    Cat.acCircuits,
    Level.university,
    'Сигнали със смесени честоти|Mixed-frequency signals',
    'Линейната верига пропуска всяка честота поотделно. Нелинейният елемент създава нови честоти – хармоници, сборове и разлики.|A linear circuit handles every frequency separately. A nonlinear element creates new ones – harmonics, sums and differences.',
    'Наслагването важи само за линейни вериги; отделните ефективни стойности се събират по квадрати.|Superposition holds only for linear circuits; separate RMS values add as squares.',
    src: 'sadiku haykin',
    formula: r'U = \sqrt{U_1^2 + U_2^2}',
    tags: 'спектър хармоници смесване интермодулация суперпозиция',
    demos: [
      for (final non in [false, true])
        tran(
          non ? 'Нелинейна верига с диод' : 'Линейна верига',
          non ? 'Nonlinear circuit with a diode' : 'Linear circuit',
          () => loop(
            Ser([
              const El('U2', 'vac', {'U': 1, 'f': 1300}, true),
              if (non) const El('D1', 'schottky', {}) else r('R1', 100),
              r('R2', 1000),
            ]),
            type: 'vac',
            p: const {'U': 1, 'f': 1000},
          ),
          (p) => .01,
          (c) {
            double amp(double f) {
              double q(double Function(double) g) => 2 * c.mean((t) => c.at('R2', t).u * g(2 * pi * f * t), 0, c.end, 2000);
              final a = q(sin), b = q(cos);
              return sqrt(a * a + b * b);
            }

            final v = {'A_1': amp(1000), 'A_2': amp(1300), 'A_d': amp(300), 'A_s': amp(2300), 'U_1': c.p('U', 'U'), 'U_2': c.p('U2', 'U')};
            String x(String k) => fq(v[k]!, 'V', 3);
            return [
              if (!non) ...[
                if (c.p('U', 'U') > .01)
                  c.st('Амплитуда при 1000 Hz', 'Amplitude at 1000 Hz', r'A_1 = \sqrt{2} U_1 \frac{R_2}{R_1 + R_2}', 'V', v, null, null, 1e-2),
                if (c.p('U2', 'U') > .01)
                  c.st('Амплитуда при 1300 Hz', 'Amplitude at 1300 Hz', r'A_2 = \sqrt{2} U_2 \frac{R_2}{R_1 + R_2}', 'V', v, null, null, 1e-2),
              ] else
                say(
                  'Входни честоти',
                  'Input frequencies',
                  null,
                  '1000 Hz: ${x('A_1')}; 1300 Hz: ${x('A_2')}',
                  '1000 Hz: ${x('A_1')}; 1300 Hz: ${x('A_2')}',
                ),
              say('Разликова честота 300 Hz', 'Difference frequency 300 Hz', r'f_2 - f_1', x('A_d'), x('A_d')),
              say(
                'Сумарна честота 2300 Hz',
                'Sum frequency 2300 Hz',
                r'f_1 + f_2',
                non ? '${x('A_s')}. Новите честоти идват от диода.' : '${x('A_s')}. Линейната верига не създава нови честоти.',
                non ? '${x('A_s')}. The new frequencies come from the diode.' : '${x('A_s')}. A linear circuit creates no new frequencies.',
              ),
            ];
          },
          n: 4000,
          knobs: ['U.U', 'U2.U', 'R2.R', if (!non) 'R1.R'],
          probes: const [Probe.u('R2'), Probe.u('U'), Probe.u('U2')],
        ),
    ],
  ),
  en(
    'ac.bridges',
    Cat.acCircuits,
    Level.university,
    'Мостове за променлив ток|AC bridges',
    'Мостът е уравновесен, когато индикаторът показва нула. За това трябва да съвпаднат едновременно и големината, и фазата.|The bridge balances when the detector reads zero. Both magnitude and phase must match at the same time.',
    'Идеални рамена, синусоидален източник; всеки мост има собствено условие за равновесие.|Ideal arms, sinusoidal source; each bridge has its own balance condition.',
    limits: 'Показани са мостът на Максуел–Вин и мостът на Вин; Шеринг, Хей и Оуен не са включени.|The Maxwell–Wien and Wien bridges are shown; Schering, Hay and Owen are not included.',
    src: 'sadiku',
    formula: r'Z_1 Z_4 = Z_2 Z_3',
    tags: 'максуел вин измерване на индуктивност равновесие индикатор',
    demos: [
      acs(
        'Мост на Максуел–Вин',
        'Maxwell–Wien bridge',
        () => Schematic()
          ..add('U', 'vac', 2, 8, rot: 1, p: {'U': 5, 'f': 1000})
          ..add('L1', 'inductor', 8, 5, rot: 1, p: {'L': .1, 'r': 50})
          ..add('R2', 'resistor', 18, 5, rot: 1, p: {'R': 1000})
          ..add('R3', 'resistor', 8, 11, rot: 1, p: {'R': 1000})
          ..add('R1', 'resistor', 18, 11, rot: 1, p: {'R': 20000})
          ..add('C1', 'capacitor', 22, 11, rot: 1, p: {'C': 1e-7})
          ..add('R5', 'resistor', 13, 8, p: {'R': 10000})
          ..wire('2,6 2,2 8,2')
          ..wire('8,2 8,3')
          ..wire('8,2 18,2 18,3')
          ..wire('8,7 8,8')
          ..wire('8,8 8,9')
          ..wire('8,8 11,8')
          ..wire('15,8 18,8')
          ..wire('18,7 18,8')
          ..wire('18,8 18,9')
          ..wire('18,8 22,8 22,9')
          ..wire('8,13 8,14')
          ..wire('18,13 18,14 8,14')
          ..wire('22,13 22,14 18,14')
          ..wire('8,14 2,14 2,10'),
        (c) {
          final v = {'L_x': c.p('R2', 'R') * c.p('R3', 'R') * c.p('C1', 'C'), 'R_x': c.p('R2', 'R') * c.p('R3', 'R') / c.p('R1', 'R')};
          final u = c.ac!.urms('R5'), ok = u < .002 * c.p('U', 'U');
          return [
            c.st('Индуктивност при равновесие', 'Inductance at balance', r'L_x = R_2 R_3 C_1', 'H', v),
            c.st('Съпротивление на бобината при равновесие', 'Coil resistance at balance', r'R_x = \frac{R_2 R_3}{R_1}', 'Ω', v),
            say(
              ok ? 'Мостът е уравновесен' : 'Мостът не е уравновесен',
              ok ? 'The bridge is balanced' : 'The bridge is not balanced',
              null,
              'Върху индикатора R5: ${fq(u, 'V', 3)}. Условията не зависят от честотата.',
              'Across the detector R5: ${fq(u, 'V', 3)}. The conditions do not depend on frequency.',
            ),
          ];
        },
        knobs: const ['C1.C', 'R1.R', 'L1.L', 'L1.r', 'U.f'],
        probes: const [Probe.u('R5'), Probe.u('L1')],
      ),
      acs(
        'Мост на Вин',
        'Wien bridge',
        () => Schematic()
          ..add('U', 'vac', 2, 10, rot: 1, p: {'U': 5, 'f': 1591.5})
          ..add('R1', 'resistor', 8, 5, rot: 1, p: {'R': 1000})
          ..add('C1', 'capacitor', 8, 9, rot: 1, p: {'C': 1e-7})
          ..add('R2', 'resistor', 8, 15, rot: 1, p: {'R': 1000})
          ..add('C2', 'capacitor', 4, 15, rot: 1, p: {'C': 1e-7})
          ..add('R3', 'resistor', 18, 7, rot: 1, p: {'R': 2000})
          ..add('R4', 'resistor', 18, 15, rot: 1, p: {'R': 1000})
          ..add('R5', 'resistor', 13, 12, p: {'R': 100000})
          ..wire('2,8 2,2 8,2')
          ..wire('8,2 8,3')
          ..wire('8,2 18,2 18,5')
          ..wire('8,11 8,12')
          ..wire('8,12 8,13')
          ..wire('8,12 4,12 4,13')
          ..wire('8,12 11,12')
          ..wire('15,12 18,12')
          ..wire('18,9 18,12')
          ..wire('18,12 18,13')
          ..wire('8,17 8,18')
          ..wire('4,17 4,18')
          ..wire('18,17 18,18 8,18')
          ..wire('8,18 4,18')
          ..wire('4,18 2,18 2,12'),
        (c) {
          final v = {
            'f_0': 1 / (2 * pi * sqrt(c.p('R1', 'R') * c.p('R2', 'R') * c.p('C1', 'C') * c.p('C2', 'C'))),
            'k': c.p('R1', 'R') / c.p('R2', 'R') + c.p('C2', 'C') / c.p('C1', 'C'),
            'm': c.p('R3', 'R') / c.p('R4', 'R'),
          };
          final u = c.ac!.urms('R5');
          return [
            c.st('Честота на равновесие', 'Balance frequency', r'f_0 = \frac{1}{2 π \sqrt{R_1 R_2 C_1 C_2}}', 'Hz', v),
            c.st('Нужно отношение R3/R4', 'Required ratio R3/R4', r'k = \frac{R_1}{R_2} + \frac{C_2}{C_1}', '', v),
            c.st('Отношение в моста', 'Ratio in the bridge', r'm = \frac{R_3}{R_4}', '', v),
            say('Върху индикатора R5', 'Across the detector R5', null, fq(u, 'V', 3), fq(u, 'V', 3)),
          ];
        },
        knobs: const ['U.f', 'R3.R', 'R4.R', 'C1.C'],
        probes: const [Probe.u('R5'), Probe.u('R4')],
      ),
    ],
  ),
  en(
    'ac.mixedres',
    Cat.acCircuits,
    Level.university,
    'Резонанс в смесени RLC схеми|Resonance in mixed RLC circuits',
    'В смесена верига съпротивлението измества резонансната честота. Затова първо се уточнява кое се нарича резонанс.|In a mixed circuit resistance shifts the resonant frequency. So first state which condition is called resonance.',
    'Критерий тук: напрежението и токът на източника са във фаза, Im Z = 0. Максимумът на импеданса е на малко по-различна честота.|Criterion here: source voltage and current in phase, Im Z = 0. The impedance maximum lies at a slightly different frequency.',
    src: 'sadiku',
    formula: r'ω_0 = \sqrt{\frac{1}{L C} - \frac{R^2}{L^2}}',
    tags: 'реална бобина трептящ кръг фазов резонанс',
    demos: [
      for (final par in [true, false])
        acs(
          par ? 'Бобина с R, паралелно на C' : 'Бобина последователно с R ∥ C',
          par ? 'Coil with R, parallel to C' : 'Coil in series with R ∥ C',
          () => par
              ? loop(
                  Par([
                    Ser([
                      const El('L1', 'inductor', {'L': .01}),
                      r('R1', 30),
                    ]),
                    const El('C1', 'capacitor', {'C': 1e-6}),
                  ]),
                  type: 'vac',
                  p: const {'U': 10, 'f': 1519},
                )
              : loop(
                  Ser([
                    const El('L1', 'inductor', {'L': .01}),
                    Par([
                      const El('C1', 'capacitor', {'C': 1e-6}),
                      r('R1', 200),
                    ]),
                  ]),
                  type: 'vac',
                  p: const {'U': 10, 'f': 1378},
                ),
          (c) {
            final l = c.p('L1', 'L'), k = c.p('C1', 'C'), x = c.p('R1', 'R'), f = c.p('U', 'f');
            final y = par ? 1 / (l * k) - sq(x / l) : 1 / (l * k) - sq(1 / (x * k));
            final v = {'f_i': 1 / (2 * pi * sqrt(l * k)), 'f_0': sqrt(max(0, y)) / (2 * pi), 'Z': c.p('U', 'U') / c.ac!.irms('U'), 'f': f};
            // Импедансът на резонанс се сравнява със схемата само когато f ≈ f₀.
            final at = y > 0 && v['Z']!.isFinite && (f / v['f_0']! - 1).abs() < 2e-3;
            return [
              c.st('Идеален резонанс без загуби', 'Ideal lossless resonance', r'f_i = \frac{1}{2 π \sqrt{L_1 C_1}}', 'Hz', v),
              if (y > 0)
                c.st(
                  'Честота с Im Z = 0',
                  'Frequency with Im Z = 0',
                  par
                      ? r'f_0 = \frac{1}{2 π} \sqrt{\frac{1}{L_1 C_1} - \frac{R_1^2}{L_1^2}}'
                      : r'f_0 = \frac{1}{2 π} \sqrt{\frac{1}{L_1 C_1} - \frac{1}{R_1^2 C_1^2}}',
                  'Hz',
                  v,
                )
              else
                say(
                  'Няма резонанс',
                  'No resonance',
                  null,
                  'Загубите са твърде големи: Im Z не става нула.',
                  'Losses are too large: Im Z never becomes zero.',
                ),
              say('Импеданс при зададената честота', 'Impedance at the set frequency', r'Z = \frac{U}{I}', fq(v['Z']!, 'Ω', 4), fq(v['Z']!, 'Ω', 4)),
              if (at)
                c.st(
                  'Импеданс при резонанс',
                  'Impedance at resonance',
                  par ? r'Z = \frac{L_1}{R_1 C_1}' : r'Z = \frac{L_1}{R_1 C_1}',
                  'Ω',
                  v,
                  null,
                  null,
                  2e-2,
                ),
            ];
          },
          knobs: const ['U.f', 'R1.R', 'L1.L', 'C1.C'],
          probes: const [Probe.u('U'), Probe.u('C1'), Probe.i('U', scale: 100)],
        ),
    ],
  ),
  en(
    'ac.harmonics3',
    Cat.acCircuits,
    Level.advanced,
    'Хармоници в трифазна мрежа|Harmonics in a three-phase network',
    'Нелинейните товари създават токове с кратни честоти. Третите хармоници на трите фази съвпадат и се събират в неутралния проводник.|Nonlinear loads draw currents at multiples of the mains frequency. Third harmonics of all phases coincide and add in the neutral.',
    'Симетрични еднофазни нелинейни товари; хармониците, които не са кратни на 3, се гасят.|Symmetrical single-phase nonlinear loads; harmonics not divisible by 3 cancel.',
    src: 'mohan sadiku',
    formula: r'I_N = 3 I_{(3)}',
    tags: 'неутрала трети хармоник импулсни захранвания изкривяване triplen',
    uses: 'Оразмеряване на неутралния проводник в офис сгради.|Sizing the neutral conductor in office buildings.',
    demos: [
      tran(
        'Нелинейни товари в звезда (24 V)',
        'Nonlinear star loads (24 V)',
        () {
          final s = Schematic();
          for (var i = 0; i < 3; i++) {
            final y = 2 + 5 * i;
            s
              ..add(
                'U${i + 1}',
                'vac',
                5,
                y,
                rot: 2,
                p: {
                  'U': 24,
                  'f': 50,
                  'φ': const [0.0, -120.0, 120.0][i],
                },
              )
              ..wire('1,$y 3,$y')
              ..add('D${i + 1}', 'zener', 11, y, p: {'Uz': 15})
              ..add('D${i + 4}', 'zener', 17, y, rot: 2, p: {'Uz': 15})
              ..add('R${i + 1}', 'resistor', 23, y, p: {'R': 100})
              ..wire('7,$y 9,$y')
              ..wire('13,$y 15,$y')
              ..wire('19,$y 21,$y')
              ..wire('25,$y 27,$y');
            if (i < 2) {
              s
                ..wire('1,$y 1,${y + 5}')
                ..wire('27,$y 27,${y + 5}');
            }
          }
          return s
            ..add('PA0', 'ammeter', 14, 16)
            ..wire('1,12 1,16 12,16')
            ..wire('27,12 27,16 16,16');
        },
        (p) => .04,
        (c) {
          double har(String id, int k) {
            double q(double Function(double) g) => 2 * c.mean((t) => c.at(id, t).cur * g(2 * pi * 50 * k * t), .02, .04, 1000);
            final a = q(sin), b = q(cos);
            return sqrt((a * a + b * b) / 2);
          }

          final v = {
            'I_1': har('R1', 1),
            'I_3': har('R1', 3),
            'I_5': har('R1', 5),
            'I_N': c.rmsOf((t) => c.at('PA0', t).cur, .02, .04),
            'n_3': har('PA0', 3),
          };
          v['I_f'] = c.rmsOf((t) => c.at('R1', t).cur, .02, .04);
          String x(String k) => fq(v[k]!, 'A', 3);
          return [
            say('Първи хармоник на фазовия ток', 'Fundamental of the phase current', null, x('I_1'), x('I_1')),
            say('Трети хармоник на фазовия ток', 'Third harmonic of the phase current', null, x('I_3'), x('I_3')),
            if (c.p('R1', 'R') == c.p('R2', 'R') && c.p('R2', 'R') == c.p('R3', 'R'))
              c.st(
                'Третите хармоници в неутралата',
                'Third harmonics in the neutral',
                r'n_3 = 3 I_3',
                'A',
                v,
                'Трите тока са във фаза.',
                'All three are in phase.',
                1e-2,
              ),
            say(
              'Ефективен ток в неутралата спрямо фазата',
              'RMS neutral current versus phase',
              r'\frac{I_N}{I_f}',
              '${x('I_N')} : ${x('I_f')} = ${fmt(v['I_N']! / max(1e-12, v['I_f']!), 3)}',
              '${x('I_N')} : ${x('I_f')} = ${fmt(v['I_N']! / max(1e-12, v['I_f']!), 3)}',
            ),
          ];
        },
        n: 4000,
        knobs: const ['R1.R', 'R2.R', 'R3.R'],
        probes: const [Probe.i('R1', scale: 10), Probe.i('R2', scale: 10), Probe.i('R3', scale: 10), Probe.i('PA0', scale: 10)],
      ),
    ],
  ),
  en(
    'ac.sequence',
    Cat.acCircuits,
    Level.school,
    'Ред на фазите|Phase sequence',
    'Редът, в който фазите достигат максимум, определя посоката на въртене на трифазен двигател. Размяната на две фази я обръща.|The order in which phases peak sets the direction of a three-phase motor. Swapping two phases reverses it.',
    'Симетрична система; индикатор с кондензатор и два еднакви резистора без неутрала.|Symmetrical system; indicator made of a capacitor and two equal resistors without a neutral.',
    limits:
        'Учебна схема при 24 V. Не е инструкция за работа по електрическа мрежа.|A 24 V teaching circuit. Not an instruction for working on mains.',
    src: 'sadiku chapman',
    formula: r'X_C = R',
    tags: 'ABC ACB посока на въртене фазоуказател',
    demos: [
      for (final rev in [false, true])
        acs(
          rev ? 'Ред A–C–B' : 'Ред A–B–C',
          rev ? 'Sequence A–C–B' : 'Sequence A–B–C',
          () {
            final s = Schematic();
            for (var i = 0; i < 3; i++) {
              final y = 2 + 5 * i;
              s
                ..add(
                  'U${i + 1}',
                  'vac',
                  5,
                  y,
                  rot: 2,
                  p: {
                    'U': 24,
                    'f': 50,
                    'φ': [0.0, rev ? 120.0 : -120.0, rev ? -120.0 : 120.0][i],
                  },
                )
                ..wire('1,$y 3,$y')
                ..add(['C1', 'R1', 'R2'][i], i == 0 ? 'capacitor' : 'resistor', 13, y, p: i == 0 ? {'C': 3.183e-6} : {'R': 1000})
                ..wire('7,$y 11,$y')
                ..wire('15,$y 18,$y');
              if (i < 2) {
                s
                  ..wire('1,$y 1,${y + 5}')
                  ..wire('18,$y 18,${y + 5}');
              }
            }
            return s;
          },
          (c) {
            final v = {'f': c.p('U1', 'f'), 'X_C': 1 / (2 * pi * c.p('U1', 'f') * c.p('C1', 'C')), 'U_B': c.ac!.urms('R1'), 'U_C': c.ac!.urms('R2')};
            final b = v['U_B']! > v['U_C']!;
            return [
              c.st('Реактивно съпротивление', 'Reactance', r'X_C = \frac{1}{2 π f C_1}', 'Ω', v),
              say('Напрежение върху R1 (фаза B)', 'Voltage on R1 (phase B)', null, fq(v['U_B']!, 'V', 3), fq(v['U_B']!, 'V', 3)),
              say('Напрежение върху R2 (фаза C)', 'Voltage on R2 (phase C)', null, fq(v['U_C']!, 'V', 3), fq(v['U_C']!, 'V', 3)),
              say(
                'По-силно свети фазата, която следва кондензатора',
                'The brighter phase follows the capacitor phase',
                null,
                b ? 'Ред A–B–C: полето се върти напред.' : 'Ред A–C–B: полето се върти назад.',
                b ? 'Sequence A–B–C: the field rotates forward.' : 'Sequence A–C–B: the field rotates backward.',
              ),
            ];
          },
          knobs: const ['C1.C'],
          probes: const [Probe.u('U1'), Probe.u('U2'), Probe.u('U3')],
        ),
    ],
  ),
  en(
    'ac.transf3',
    Cat.acCircuits,
    Level.university,
    'Трифазен трансформатор|Three-phase transformer',
    'Три намотки на фаза се свързват в звезда или триъгълник. Връзката променя отношението между линейните напрежения.|Phase windings are connected in star or delta. The connection changes the ratio of line voltages.',
    'Симетрични напрежения и товар; тук първичната страна е триъгълник, вторичната – звезда (Dy).|Balanced voltages and load; here the primary is delta and the secondary is star (Dy).',
    limits: 'Групата на свързване внася и дефазиране ±30°; тя се избира по табелката.|The vector group also adds a ±30° phase shift; it is read from the nameplate.',
    src: 'chapman sadiku',
    formula: r'\frac{U_{2L}}{U_{1L}} = \sqrt{3} \frac{N_2}{N_1}',
    tags: 'звезда триъгълник Dy група на свързване разпределителен',
    demos: [
      acs(
        'Триъгълник – звезда',
        'Delta – star',
        () {
          final s = Schematic();
          for (var i = 0; i < 3; i++) {
            final y = 2 + 8 * i;
            s
              ..add(
                'U${i + 1}',
                'vac',
                5,
                y,
                rot: 2,
                p: {
                  'U': 230,
                  'f': 50,
                  'φ': const [0.0, -120.0, 120.0][i],
                },
              )
              ..wire('1,$y 3,$y')
              ..wire('7,$y 14,$y')
              ..add('T${i + 1}', 'transformer', 16, y + 2, p: {'N1': 1000, 'N2': 575, 'L1': 20, 'k': .9999, 'r1': .1, 'r2': .05})
              ..wire('18,$y 23,$y')
              ..add('R${i + 1}', 'resistor', 25, y, p: {'R': 100, 'Rθ': 1})
              ..wire('27,$y 29,$y')
              ..wire('18,${y + 4} 20,${y + 4}');
            if (i < 2) {
              s
                ..wire('1,$y 1,${y + 8}')
                ..wire('20,${y + 4} 20,${y + 12}')
                ..wire('29,$y 29,${y + 8}')
                ..wire('14,${y + 4} 12,${y + 4} 12,${y + 8}');
            }
          }
          return s
            ..wire('14,22 10,22 10,2')
            ..wire('20,22 20,24 29,24 29,18');
        },
        (c) {
          final v = {'U_f': c.p('U1', 'U'), 'U_{1L}': c.ac!.urms('T1'), 'U_2': c.ac!.urms('R1'), 'N_1': c.p('T1', 'N1'), 'N_2': c.p('T1', 'N2')};
          v['U_1L'] = c.ac!.urms('T1');
          v['U_2L'] = v['U_2']! * sqrt(3);
          v['I_2'] = c.ac!.irms('R1');
          return [
            c.st('Линейно напрежение отляво', 'Line voltage on the left', r'U_{1L} = \sqrt{3} U_f', 'V', v, null, null, 1e-3),
            say('При триъгълник намотката е под линейно напрежение', 'In delta the winding sees the line voltage', r'U_1 = U_{1L}'),
            if (c.p('R1', 'R') < 20)
              say(
                'Голям товар: вторичното напрежение пада под ${fmt(v['U_1L']! * v['N_2']! / v['N_1']!, 4)} V',
                'Heavy load: the secondary voltage drops below ${fmt(v['U_1L']! * v['N_2']! / v['N_1']!, 4)} V',
              )
            else
              c.st('Вторично фазово напрежение', 'Secondary phase voltage', r'U_2 = U_{1L} \frac{N_2}{N_1}', 'V', v, null, null, 2e-2),
            c.st('Вторично линейно напрежение', 'Secondary line voltage', r'U_{2L} = \sqrt{3} U_2', 'V', v),
            c.st('Ток във вторичната фаза', 'Secondary phase current', r'I_2 = \frac{U_2}{R_1}', 'A', v),
          ];
        },
        knobs: const ['R1.R', 'R2.R', 'R3.R'],
        probes: const [Probe.u('R1'), Probe.u('R2'), Probe.u('R3'), Probe.u('T1')],
      ),
    ],
  ),
  en(
    'ac.regulation',
    Cat.acCircuits,
    Level.university,
    'Изменение на напрежението на трансформатор|Transformer voltage regulation',
    'Под товар вторичното напрежение се променя заради вътрешния импеданс. При капацитивен товар то дори може да нарасне.|Under load the secondary voltage changes because of internal impedance. With a capacitive load it can even rise.',
    'Заместваща схема, приведена към вторичната страна; токът на празен ход е пренебрегнат.|Equivalent circuit referred to the secondary; no-load current neglected.',
    src: 'chapman',
    formula: r'Reg = \frac{U_{20} - U_2}{U_2}',
    tags: 'празен ход пълен товар cosφ индуктивен капацитивен пад',
    demos: [
      for (final cap in [false, true])
        acs(
          cap ? 'Капацитивен товар' : 'Индуктивен товар',
          cap ? 'Capacitive load' : 'Inductive load',
          () => loop(
            Ser([
              r('R1', .5),
              const El('L1', 'inductor', {'L': 4e-3}),
              r('R2', 20),
              if (cap) const El('C2', 'capacitor', {'C': 2e-4}) else const El('L2', 'inductor', {'L': .05}),
            ]),
            type: 'vac',
            p: const {'U': 230, 'f': 50},
          ),
          (c) {
            final w = 2 * pi * c.p('U', 'f'), i = c.ac!.irms('R2'), x = cap ? -1 / (w * c.p('C2', 'C')) : w * c.p('L2', 'L');
            final v = {'ω': w, 'f': c.p('U', 'f'), 'X_L': x, 'I': i, 'X_k': w * c.p('L1', 'L'), 'U_{20}': c.p('U', 'U')};
            v['Z_L'] = sqrt(sq(c.p('R2', 'R')) + x * x);
            v['U_2'] = i * v['Z_L']!;
            v['U_0'] = c.p('U', 'U');
            v['ε'] = v['U_0']! / v['U_2']! - 1;
            return [
              c.st('Кръгова честота', 'Angular frequency', r'ω = 2 π f', 'rad/s', v),
              c.st('Реактивно съпротивление на товара', 'Load reactance', cap ? r'X_L = -\frac{1}{ω C_2}' : r'X_L = ω L_2', 'Ω', v),
              c.st('Импеданс на товара', 'Load impedance', r'Z_L = \sqrt{R_2^2 + X_L^2}', 'Ω', v),
              c.st('Ток', 'Current', r'I = \frac{U_0}{\sqrt{(R_1 + R_2)^2 + (ω L_1 + X_L)^2}}', 'A', v, null, null, 1e-3),
              c.st('Напрежение под товар', 'Loaded voltage', r'U_2 = I Z_L', 'V', v),
              c.st(
                'Относително изменение',
                'Voltage regulation',
                r'ε = \frac{U_0 - U_2}{U_2}',
                '',
                v,
                v['ε']! < 0 ? 'Отрицателно: напрежението под товар е по-високо.' : 'Положително: напрежението под товар пада.',
                v['ε']! < 0 ? 'Negative: the loaded voltage is higher.' : 'Positive: the voltage drops under load.',
              ),
            ];
          },
          knobs: ['R2.R', cap ? 'C2.C' : 'L2.L', 'R1.R', 'L1.L'],
          probes: [const Probe.u('U'), const Probe.u('R2'), Probe.u(cap ? 'C2' : 'L2')],
        ),
    ],
  ),
  en(
    'mc.condenser',
    Cat.machines,
    Level.university,
    'Синхронен компенсатор|Synchronous condenser',
    'Синхронна машина без механичен товар обменя реактивна мощност с мрежата. Възбуждането решава дали я отдава, или консумира.|A synchronous machine without mechanical load exchanges reactive power with the grid. Excitation decides whether it supplies or absorbs it.',
    'Цилиндричен ротор, товарен ъгъл 0, загубите и насищането са пренебрегнати; стойностите са на фаза, Q е трифазна.|Cylindrical rotor, zero load angle, losses and saturation neglected; per-phase values, three-phase Q.',
    src: 'chapman',
    formula: r'Q = \frac{3 U (E - U)}{X_s}',
    tags: 'реактивна мощност възбуждане V-криви косинус фи компенсация',
    demos: [
      sc(
        r'''
        U|фазово напрежение|phase voltage|V|230|100|1000
        E|ЕДН от възбуждането|excitation EMF|V|300|50|1500
        X_s|синхронен реактанс|synchronous reactance|Ω|5|0.5|50|log
        P|активна мощност на товара|active load power|kW|20|1|200
        Q_L|реактивна мощност на товара|reactive load power|kvar|15|0|200''',
        r'''
        Q|отдадена реактивна мощност|supplied reactive power|var|\frac{3 U (E - U)}{X_s}|Отрицателна при недовъзбуждане.|Negative when under-excited.
        I|ток на машината|machine current|A|\frac{¦E - U¦}{X_s}
        S|пълна мощност от мрежата|apparent grid power|VA|\sqrt{P^2 + (Q_L - Q)^2}
        k|фактор на мощността|power factor||\frac{P}{S}''',
        x: 'E',
        y: 'I',
        draw: (s) {
          const o = Offset(60, 100);
          final m = 130 / max(s['U'], s['E']);
          s.arrow(o, o + Offset(s['U'] * m, 0), C.blue, w: 3);
          s.arrow(o + const Offset(0, 14), o + Offset(s['E'] * m, 14), C.orange, w: 3);
          s.text('U', o + Offset(s['U'] * m + 4, -10), c: C.blue, size: 12);
          s.text('E', o + Offset(s['E'] * m + 4, 8), c: C.orange, size: 12);
          final q = s['Q'] >= 0;
          final a = o + Offset(s['U'] * m, 0), up = q ? -1.0 : 1.0;
          s.arrow(a, a + Offset(0, up * min(46, 8 + s['I'] * 1.2)), C.green, w: 3);
          s.text('I', a + Offset(6, up * 26 - 7), c: C.green, size: 12);
          s.circle(const Offset(300, 90), 34, C.steel, w: 3);
          final w = s.t * 3;
          s.line(const Offset(300, 90) - Offset(cos(w), sin(w)) * 28, const Offset(300, 90) + Offset(cos(w), sin(w)) * 28, C.orange, 8);
          s.mid(
            q ? tr('презавъзбудена: отдава Q', 'over-excited: supplies Q') : tr('недовъзбудена: консумира Q', 'under-excited: absorbs Q'),
            const Offset(270, 146),
            c: q ? C.green : C.violet,
            size: 12,
          );
          vals(s, ['Q', 'k']);
        },
      ),
    ],
  ),
  en(
    'mc.reluctance',
    Cat.machines,
    Level.advanced,
    'Реактивен синхронен двигател|Synchronous reluctance motor',
    'Роторът няма магнити и намотки. Той се завърта така, че магнитният поток да мине по най-лесния път.|The rotor has no magnets or windings. It turns so that the flux takes the easiest path.',
    'Синусоидални намотки, L_d и L_q без насищане, I е върхов ток на фаза, β – ъгъл спрямо оста d.|Sinusoidal windings, unsaturated L_d and L_q, I is the peak phase current, β the angle from the d axis.',
    limits: 'При голям ток насищането намалява разликата L_d − L_q.|At high current saturation reduces L_d − L_q.',
    src: 'chapman mohan',
    formula: r'M = \frac{3}{2} p (L_d - L_q) i_d i_q',
    tags: 'SynRM без магнити реактивен момент магнитна проводимост',
    demos: [
      sc(
        r'''
        L_d|индуктивност по оста d|d-axis inductance|mH|60|5|200
        L_q|индуктивност по оста q|q-axis inductance|mH|12|1|200
        I|върхов ток|peak current|A|10|0|50
        β|ъгъл на тока|current angle|°|45|0|90
        p|двойки полюси|pole pairs||2|1|4|int
        f|честота|frequency|Hz|50|1|200''',
        r'''
        i_d|ток по оста d|d-axis current|A|I \cos β
        i_q|ток по оста q|q-axis current|A|I \sin β
        M|момент|torque|N·m|\frac{3}{2} p (L_d - L_q) i_d i_q|Най-голям при β = 45° (без насищане).|Largest at β = 45° (no saturation).
        ω|скорост на ротора|rotor speed|rad/s|\frac{2 π f}{p}''',
        x: 'β',
        y: 'M',
        draw: (s) {
          const o = Offset(130, 88);
          final w = s.t * .8, a = w + s['β'];
          s.circle(o, 66, C.steel, w: 5);
          for (var i = 0; i < 12; i++) {
            final u = Offset(cos(i * pi / 6), sin(i * pi / 6));
            s.line(o + u * 56, o + u * 66, C.steel, 4);
          }
          final d = Offset(cos(w), -sin(w)), n = Offset(-d.dy, d.dx);
          for (final k in [-1.0, 0.0, 1.0]) {
            final l = k == 0 ? 50.0 : 42.0;
            s.line(o + n * (k * 14) - d * l, o + n * (k * 14) + d * l, C.blue, 9);
          }
          s.arrow(o, o + Offset(cos(a), -sin(a)) * 62, C.orange, w: 3);
          s.text('d', o + d * 74 - const Offset(4, 8), c: C.blue, size: 12);
          s.text('I', o + Offset(cos(a), -sin(a)) * 76 - const Offset(4, 8), c: C.orange, size: 12);
          vals(s, ['M', 'i_d', 'i_q'], at: const Offset(228, 20));
          s.text('n = ${fmt(s['ω'] * 30 / pi, 4)} min⁻¹', const Offset(228, 84), size: 12);
        },
      ),
    ],
  ),
  en(
    'mc.woundrotor',
    Cat.machines,
    Level.university,
    'Асинхронен двигател с навит ротор|Wound-rotor induction motor',
    'През пръстени към ротора се включват резистори. Те намаляват пусковия ток и преместват максималния момент към ниските обороти.|Resistors are connected to the rotor through slip rings. They cut the starting current and move peak torque toward low speed.',
    'Опростена заместваща схема на фаза, приведена към статора; намагнитващият клон е пренебрегнат.|Simplified per-phase equivalent circuit referred to the stator; magnetising branch neglected.',
    src: 'chapman',
    formula: r'M = \frac{3 U^2 R}{s ω_s ((R_1 + \frac{R}{s})^2 + X^2)}',
    tags: 'пръстени пускови съпротивления плъзгане кранов двигател',
    demos: [
      sc(
        r'''
        U|фазово напрежение|phase voltage|V|230|50|400
        R_1|съпротивление на статора|stator resistance|Ω|0.5|0.05|5|log
        R_2|съпротивление на ротора (приведено)|rotor resistance (referred)|Ω|0.4|0.05|5|log
        R_x|външен резистор (приведен)|external resistor (referred)|Ω|1.5|0|10
        X|общ разсейващ реактанс|total leakage reactance|Ω|2|0.2|20|log
        s|плъзгане|slip||1|0.01|1
        ω_s|синхронна скорост|synchronous speed|rad/s|157.08|50|315''',
        r'''
        R|съпротивление в ротора|total rotor resistance|Ω|R_2 + R_x
        I|ток на фаза|phase current|A|\frac{U}{\sqrt{(R_1 + \frac{R}{s})^2 + X^2}}
        M|момент|torque|N·m|\frac{3 I^2 R}{s ω_s}
        s_m|плъзгане при най-голям момент|slip at peak torque||\frac{R}{\sqrt{R_1^2 + X^2}}|Над 1: максимумът е отвъд пускането.|Above 1: the peak lies beyond standstill.
        M_m|най-голям момент|peak torque|N·m|\frac{3 U^2}{2 ω_s (R_1 + \sqrt{R_1^2 + X^2})}|Не зависи от R.|Independent of R.''',
        draw: (s) {
          double m(double sl, double r) => 3 * sq(s['U']) * r / sl / (s['ω_s'] * (sq(s['R_1'] + r / sl) + sq(s['X'])));
          final top = s['M_m'] * 1.12, pl = s.plot(const Rect.fromLTWH(58, 60, 220, 190), 0, 1, 0, top, x: 'n / n₀ = 1 − s', y: 'M, N·m');
          pl.fn((x) => m(max(1 - x, 1e-4), s['R_2']), C.dim);
          pl.fn((x) => m(max(1 - x, 1e-4), s['R']), C.teal);
          pl.dot(1 - s['s'], s['M'], C.yellow, guides: true);
          s.text(tr('без Rₓ', 'without Rₓ'), const Offset(292, 226), c: C.dim, size: 12);
          s.text(tr('с Rₓ', 'with Rₓ'), const Offset(292, 208), c: C.teal, size: 12);
          vals(s, ['I', 'M', 's_m'], at: const Offset(292, 6));
          const o = Offset(336, 120);
          s.circle(o, 40, C.steel, w: 4);
          final w = s.t * 4 * (1 - s['s']);
          for (var i = 0; i < 3; i++) {
            final u = Offset(cos(w + i * 2 * pi / 3), sin(w + i * 2 * pi / 3));
            s.line(o, o + u * 32, C.orange, 4);
          }
          s.circle(o, 7, C.yellow, fill: true);
        },
      ),
    ],
  ),
  en(
    'mc.singlephase',
    Cat.machines,
    Level.university,
    'Еднофазен асинхронен двигател|Single-phase induction motor',
    'Една намотка създава само пулсиращо поле и двигателят не тръгва сам. Втора намотка с кондензатор добавя дефазиран ток и завърта полето.|One winding makes only a pulsating field, so the motor cannot start by itself. A second winding with a capacitor adds a shifted current and rotates the field.',
    'Намотките са заместени с R и L при неподвижен ротор.|The windings are represented by R and L with the rotor at rest.',
    limits: 'Моментът и ускоряването не се симулират. В някои двигатели пусковата намотка се изключва, в други кондензаторът остава.|Torque and acceleration are not simulated. Some motors disconnect the start winding, others keep the capacitor.',
    src: 'chapman',
    formula: r'M ∝ I_1 I_2 \sin α',
    tags: 'пусков кондензатор помощна намотка кондензаторен двигател битов',
    demos: [
      acs(
        'Работна и пускова намотка',
        'Run and start windings',
        () => loop(
          Par([
            Ser([
              const El('L1', 'inductor', {'L': .08}),
              r('R1', 12),
            ]),
            Ser([
              const El('L2', 'inductor', {'L': .06}),
              r('R2', 25),
              const El('C1', 'capacitor', {'C': 60e-6}),
            ]),
          ]),
          type: 'vac',
          p: const {'U': 230, 'f': 50},
        ),
        (c) {
          final w = 2 * pi * c.p('U', 'f'), x1 = w * c.p('L1', 'L'), x2 = w * c.p('L2', 'L') - 1 / (w * c.p('C1', 'C'));
          final v = {
            'ω': w,
            'f': c.p('U', 'f'),
            'X_1': x1,
            'X_2': x2,
            'I_1': c.ac!.irms('L1'),
            'I_2': c.ac!.irms('L2'),
            'U': c.p('U', 'U'),
            'φ_1': atan(x1 / c.p('R1', 'R')) * 180 / pi,
            'φ_2': atan(x2 / c.p('R2', 'R')) * 180 / pi,
          };
          v['α'] = v['φ_1']! - v['φ_2']!;
          String g(String k) => '${fmt(v[k]!, 3)}°';
          return [
            c.st('Кръгова честота', 'Angular frequency', r'ω = 2 π f', 'rad/s', v),
            c.st('Реактанс на работната намотка', 'Run winding reactance', r'X_1 = ω L_1', 'Ω', v),
            c.st('Реактанс на пусковия клон', 'Start branch reactance', r'X_2 = ω L_2 - \frac{1}{ω C_1}', 'Ω', v),
            c.st('Ток в работната намотка', 'Run winding current', r'I_1 = \frac{U}{\sqrt{R_1^2 + X_1^2}}', 'A', v, null, null, 1e-3),
            c.st('Ток в пусковата намотка', 'Start winding current', r'I_2 = \frac{U}{\sqrt{R_2^2 + X_2^2}}', 'A', v, null, null, 1e-3),
            say(
              'Ъгъл между токовете',
              'Angle between the currents',
              r'α = φ_1 - φ_2',
              '${g('α')}. Най-силно въртящо поле се получава при 90°.',
              '${g('α')}. The rotating field is strongest at 90°.',
            ),
          ];
        },
        knobs: const ['C1.C', 'R2.R', 'L2.L', 'L1.L'],
        probes: const [Probe.i('L1'), Probe.i('L2')],
      ),
    ],
  ),
  en(
    'mc.selsyn',
    Cat.machines,
    Level.advanced,
    'Селсин|Selsyn (synchro)',
    'Две малки машини предават ъгъл по проводници. Завърти единия ротор и другият го следва.|Two small machines transmit an angle over wires. Turn one rotor and the other follows.',
    'Предавател и приемник с общо възбуждане; взаимните индуктивности са синусоидални.|Transmitter and receiver with common excitation; mutual inductances are sinusoidal.',
    limits: 'Показана е само индикаторната схема. Трансформаторният и диференциалният режим не са включени.|Only the torque-indicator scheme is shown. Transformer and differential modes are not included.',
    src: 'chapman',
    formula: r'M = M_m \sin(θ_1 - θ_2)',
    tags: 'синхро предаване на ъгъл следяща система индикатор synchro',
    uses: 'Корабни и самолетни указатели, радарни антени.|Ship and aircraft indicators, radar antennas.',
    demos: [
      sc(
        r'''
        θ_1|ъгъл на предавателя|transmitter angle|°|60|-150|150
        θ_2|ъгъл на приемника|receiver angle|°|20|-150|150
        U_m|най-голямо напрежение на фаза|largest phase voltage|V|52|5|120
        M_m|най-голям момент|peak torque|N·m|0.05|0.005|0.5|log''',
        r'''
        U_a|напрежение на намотка 1|winding 1 voltage|V|U_m \cos θ_1
        U_b|напрежение на намотка 2|winding 2 voltage|V|U_m \cos(θ_1 - \frac{2 π}{3})
        U_c|напрежение на намотка 3|winding 3 voltage|V|U_m \cos(θ_1 + \frac{2 π}{3})
        M|изравняващ момент|restoring torque|N·m|M_m \sin(θ_1 - θ_2)|Нула при еднакви ъгли.|Zero when the angles agree.''',
        draw: (s) {
          for (var k = 0; k < 2; k++) {
            final o = Offset(k == 0 ? 100 : 300, 130), th = k == 0 ? s['θ_1'] : s['θ_2'];
            s.circle(o, 58, C.steel, w: 4);
            for (var i = 0; i < 3; i++) {
              final a = i * 2 * pi / 3, u = Offset(cos(a), -sin(a));
              final q = clamp01((s[const ['U_a', 'U_b', 'U_c'][i]] / s['U_m']).abs());
              s.line(o + u * 40, o + u * 56, Color.lerp(C.dim, C.yellow, q)!, 9);
            }
            s.arrow(o, o + Offset(cos(th), -sin(th)) * 40, k == 0 ? C.orange : C.teal, w: 4);
            s.mid(k == 0 ? tr('предавател', 'transmitter') : tr('приемник', 'receiver'), o + const Offset(0, 76), size: 12);
          }
          for (var i = 0; i < 3; i++) {
            s.line(Offset(160, 116 + 14.0 * i), Offset(240, 116 + 14.0 * i), C.dim, 1.5);
          }
          final m = s['M'] / s['M_m'];
          if (m.abs() > .02) {
            final g = m > 0 ? -1.0 : 1.0, a0 = -s['θ_2'];
            final pts = [
              for (var i = 0; i <= 14; i++) const Offset(300, 130) + Offset(cos(a0 + g * i / 14 * m.abs()), sin(a0 + g * i / 14 * m.abs())) * 48,
            ];
            s.poly(pts, C.green, w: 3);
          }
          vals(s, ['M', 'U_a', 'U_b', 'U_c']);
        },
      ),
      sc(
        r'''
        θ_0|ъгъл на предавателя|transmitter angle|°|120|-150|150
        k|най-голям момент|peak torque|N·m|0.05|0.005|0.5|log
        J|инерционен момент|moment of inertia|kg·m²|0.0005|0.0001|0.01|log
        b|затихване|damping|N·m·s|0.002|0.0002|0.02|log''',
        r'''
        ω_0|честота на малките люлеения|small-swing frequency|rad/s|\sqrt{\frac{k}{J}}
        ζ|степен на затихване|damping ratio||\frac{b}{2 \sqrt{k J}}''',
        title: 'Приемникът догонва|The receiver catches up',
        ode: OdeModel(
          (v) => [0, 0],
          (v) =>
              (t, y) => [y[1], (v['k'] * sin(v['θ_0'] - y[0]) - v['b'] * y[1]) / v['J']],
          .002,
        ),
        draw: (s) {
          for (var k = 0; k < 2; k++) {
            final o = Offset(k == 0 ? 110 : 290, 140), th = k == 0 ? s['θ_0'] : s.y[0];
            s.circle(o, 66, C.steel, w: 3);
            for (var i = 0; i < 12; i++) {
              final u = Offset(cos(i * pi / 6), sin(i * pi / 6));
              s.line(o + u * 58, o + u * 64, C.dim);
            }
            s.arrow(o, o + Offset(cos(th), -sin(th)) * 54, k == 0 ? C.orange : C.teal, w: 4);
            s.mid('${fmt(th * 180 / pi, 3)}°', o + const Offset(0, 84), size: 13);
          }
          vals(s, ['ω_0', 'ζ']);
        },
      ),
    ],
  ),
  en(
    'mc.universal',
    Cat.machines,
    Level.university,
    'Универсален колекторен двигател|Universal motor',
    'Котвата и възбуждането са последователни. Когато токът смени посоката си, се сменя и полето, затова моментът остава в една посока.|Armature and field are in series. When the current reverses, so does the field, so the torque keeps its direction.',
    'Линейна магнитна верига, без загуби в желязото; I е ефективна стойност.|Linear magnetic circuit, no iron losses; I is the RMS value.',
    limits: 'При променлив ток се добавят загуби в желязото и по-силно искрене. Без товар оборотите нарастват опасно.|With AC, iron losses and stronger sparking appear. Without load the speed rises dangerously.',
    src: 'chapman mohan',
    formula: r'M = k I^2',
    tags: 'сериен двигател прахосмукачка бормашина AC DC четки',
    demos: [
      sc(
        r'''
        U|ефективно напрежение|RMS voltage|V|230|12|250
        f|честота (0 – постоянен ток)|frequency (0 – direct current)|Hz|50|0|60
        k|константа на машината|machine constant|N·m/A²|0.15|0.01|1|log
        R_a|съпротивление на намотките|winding resistance|Ω|3|0.2|30|log
        L|обща индуктивност|total inductance|mH|60|1|300
        ω|скорост|speed|rad/s|800|0|3000''',
        r'''
        X|реактанс|reactance|Ω|2 π f L
        I|ток|current|A|\frac{U}{\sqrt{(R_a + k ω)^2 + X^2}}
        M|среден момент|mean torque|N·m|k I^2
        P|механична мощност|mechanical power|W|M ω
        η|КПД (само загуби в медта)|efficiency (copper losses only)||\frac{P}{P + I^2 R_a}''',
        draw: (s) {
          double m(double w, double x) => s['k'] * sq(s['U']) / (sq(s['R_a'] + s['k'] * w) + x * x);
          final top = max(m(0, 0), 1e-9) * 1.05, y1 = min(top, s['M'] * 6 + 1e-9);
          final pl = s.plot(const Rect.fromLTWH(56, 60, 190, 180), 0, 3000, 0, y1, x: 'ω, rad/s', y: 'M, N·m');
          pl.fn((w) => m(w, 0), C.orange);
          pl.fn((w) => m(w, s['X']), C.teal);
          pl.dot(s['ω'], s['M'], C.yellow);
          s.text(tr('постоянен ток', 'direct current'), const Offset(150, 70), c: C.orange, size: 11);
          s.text(tr('променлив ток', 'alternating current'), const Offset(150, 86), c: C.teal, size: 11);
          const o = Offset(322, 120);
          final i = s['f'] > 0 ? sin(s.t * 3) : 1.0, w = s.t * (.3 + s['ω'] / 400);
          final f = i > 0 ? C.red : C.blue, g = i > 0 ? C.blue : C.red;
          s.rect(const Rect.fromLTRB(268, 92, 284, 148), Color.lerp(C.bg2, f, i.abs())!, fill: true, round: 3);
          s.rect(const Rect.fromLTRB(360, 92, 376, 148), Color.lerp(C.bg2, g, i.abs())!, fill: true, round: 3);
          s.circle(o, 32, C.steel, w: 3);
          for (var j = 0; j < 6; j++) {
            final a = w + j * pi / 3;
            s.circle(o + Offset(cos(a), sin(a)) * 24, 4, C.orange, fill: true);
          }
          s.mid('i ${i >= 0 ? '→' : '←'}', const Offset(322, 168), c: C.yellow, size: 13);
          s.mid('i² → M ↻', const Offset(322, 188), c: C.green, size: 13);
          vals(s, ['I', 'M', 'P', 'η'], at: const Offset(280, 6));
        },
      ),
    ],
  ),
  en(
    'mc.tacho',
    Cat.machines,
    Level.school,
    'Тахогенератор|Tachogenerator',
    'Малък генератор, чието напрежение показва скоростта на вала. Полярността показва посоката.|A small generator whose voltage indicates shaft speed. The polarity shows the direction.',
    'Постоянни магнити, k_e в V·s/rad; товарът създава пад в намотката.|Permanent magnets, k_e in V·s/rad; the load causes a drop in the winding.',
    src: 'chapman',
    formula: r'E = k_e ω',
    tags: 'измерване на обороти датчик за скорост обратна връзка',
    demos: [
      sc(
        r'''
        n|честота на въртене|rotation frequency|1/s|25|-60|60
        k_e|константа|constant|V·s/rad|0.067|0.005|0.5|log
        R_a|съпротивление на намотката|winding resistance|Ω|50|1|500|log
        R_L|товар|load|Ω|5000|50|100000|log''',
        r'''
        ω|ъглова скорост|angular speed|rad/s|2 π n
        E|ЕДН|EMF|V|k_e ω
        U|напрежение върху товара|voltage at the load|V|E \frac{R_L}{R_L + R_a}|По-голям товар (малко R_L) внася грешка.|A heavier load (small R_L) adds error.
        k_n|константа на оборот в секунда|constant per revolution per second|V·s|2 π k_e''',
        x: 'n',
        y: 'U',
        draw: (s) {
          const o = Offset(110, 92);
          s.circle(o, 42, C.steel, w: 4);
          final w = s.t * s['n'] * .15;
          s.line(o - Offset(cos(w), sin(w)) * 34, o + Offset(cos(w), sin(w)) * 34, C.orange, 10);
          const g = Offset(280, 128);
          s.poly([for (var i = 0; i <= 30; i++) g + Offset(-cos(pi * i / 30), -sin(pi * i / 30)) * 72], C.dim, w: 2);
          for (var i = 0; i <= 6; i++) {
            final u = Offset(-cos(pi * i / 6), -sin(pi * i / 6));
            s.line(g + u * 64, g + u * 72, C.dim, 2);
          }
          final full = 2 * pi * 60 * s['k_e'], a = pi / 2 * (1 + (s['U'] / full).clamp(-1.0, 1.0));
          s.arrow(g, g + Offset(-cos(a), -sin(a)) * 60, C.yellow, w: 3);
          s.mid('V', g + const Offset(0, -28), size: 13);
          s.mid('${fmt(s['n'] * 60, 4)} min⁻¹', const Offset(110, 148), size: 12);
          vals(s, ['U', 'E']);
        },
      ),
    ],
  ),
  en(
    'mc.ladder',
    Cat.machines,
    Level.school,
    'Стълбовидна (ladder) схема|Ladder diagram',
    'Всеки ред е верига от плюса до минуса. Последователните контакти означават И, паралелните – ИЛИ, нормално затвореният – НЕ.|Each rung is a path from plus to minus. Series contacts mean AND, parallel contacts OR, a normally closed contact NOT.',
    'Тук контактите са физически; в програма за PLC същите символи са битове, които се изчисляват при всяко сканиране.|Here the contacts are physical; in a PLC program the same symbols are bits evaluated on every scan.',
    src: 'iec61131',
    formula: r'K = (S_2 + K) \overline{S_1}'.replaceAll(r'\overline{S_1}', r"S_1'"),
    tags: 'самозадържане старт стоп реле LAD контакт бобина',
    uses: 'Пускатели, асансьори, автоматика.|Starters, lifts, automation.',
    demos: [
      tran(
        'Старт – стоп със самозадържане',
        'Start – stop with a latch',
        _latch,
        (p) => .12,
        (c) {
          double u(double t) => c.at('H1', t).u;
          return [
            say('S1 – „Стоп“, нормално затворен', 'S1 – Stop, normally closed'),
            say('S2 – „Старт“, паралелно на контакта на K1', 'S2 – Start, in parallel with the K1 contact', r"K = (S_2 + K) S_1'"),
            say(
              'След отпускане на „Старт“',
              'After releasing Start',
              null,
              'При 70 ms: ${fq(u(.07), 'V', 3)} – релето се задържа само.',
              'At 70 ms: ${fq(u(.07), 'V', 3)} – the relay holds itself.',
            ),
            say(
              'След натискане на „Стоп“',
              'After pressing Stop',
              null,
              'При 118 ms: ${fq(u(.118), 'V', 3)} – веригата е изключена и остава така.',
              'At 118 ms: ${fq(u(.118), 'V', 3)} – the circuit is off and stays off.',
            ),
          ];
        },
        knobs: const ['S2.t0', 'S1.t0'],
        probes: const [Probe.u('H1'), Probe.i('K1', scale: 100), Probe.i('S2', scale: 100)],
      ),
    ],
  ),
  en(
    'mc.interlock',
    Cat.machines,
    Level.school,
    'Блокировка между два контактора|Interlock of two contactors',
    'Нормално затвореният контакт на всеки контактор прекъсва бобината на другия. Така двата не могат да останат включени заедно.|The normally closed contact of each contactor breaks the coil of the other. So both cannot stay on together.',
    'Модел с индуктивност на бобината, праг и закъснение на контактите.|Model with coil inductance, threshold and contact delay.',
    limits: 'При почти едновременни команди закъснението позволява кратко състезание. Затова в реалните реверсивни пускатели има и механична блокировка.|With nearly simultaneous commands the delay allows a brief race. Real reversing starters therefore add a mechanical interlock.',
    src: 'chapman iec61131',
    formula: r"K_1 = S_1 K_2',  K_2 = S_2 K_1'",
    tags: 'реверс посока електрическа блокировка пускател NC контакт',
    demos: [
      tran(
        'Команди към двата контактора',
        'Commands to both contactors',
        _interlock,
        (p) => .2,
        (c) {
          double i(String k, double t) => c.at(k, t).cur;
          String m(String k, double t) => fq(i(k, t).abs() < 1e-6 ? 0 : i(k, t), 'A', 3);
          var both = false;
          for (var k = 0; k <= 400; k++) {
            final t = c.end * k / 400;
            both |= i('K1', t) > c.p('K1', 'Ion') && i('K2', t) > c.p('K2', 'Ion');
          }
          return [
            say('Условие за K1 и K2', 'Condition for K1 and K2', r"K_1 = S_1 K_2',  K_2 = S_2 K_1'"),
            say(
              'При 90 ms са подадени и двете команди',
              'At 90 ms both commands are given',
              null,
              'K1: ${m('K1', .09)}; K2: ${m('K2', .09)}.',
              'K1: ${m('K1', .09)}; K2: ${m('K2', .09)}.',
            ),
            say(
              'При 190 ms първата команда е отпусната',
              'At 190 ms the first command is released',
              null,
              'K1: ${m('K1', .19)}; K2: ${m('K2', .19)}.',
              'K1: ${m('K1', .19)}; K2: ${m('K2', .19)}.',
            ),
            say(
              both ? 'Внимание: и двата тока за кратко са над прага' : 'Двата контактора не са включвани заедно',
              both ? 'Note: both currents briefly exceed the threshold' : 'The two contactors were never on together',
            ),
          ];
        },
        knobs: const ['S2.t0', 'S1.t0'],
        probes: const [Probe.i('K1', scale: 100), Probe.i('K2', scale: 100)],
      ),
    ],
  ),
  en(
    'mc.failsafe',
    Cat.machines,
    Level.university,
    'Схема, безопасна при отказ|Fail-safe circuit',
    'При повреда системата трябва да премине в безопасно състояние. Нормално затворен „Стоп“ открива скъсан проводник, но не и залепнал контакт.|On a fault the system should go to a safe state. A normally closed Stop detects a broken wire but not a welded contact.',
    'Учебна логика: първо се изброяват възможните откази, после се избира защита за всеки.|Teaching logic: first list the possible faults, then choose a protection for each.',
    limits: 'Само NC контакт не гарантира безопасност. Нужни са оценка на риска, резервиране, наблюдение и изпитване по приложимия стандарт. Схемата не е проект за реална машина.|A normally closed contact alone does not guarantee safety. Risk assessment, redundancy, monitoring and testing under the applicable standard are required. This is not a design for a real machine.',
    src: 'iso13849',
    formula: r'P ≈ ((1 - β) p)^2 + β p',
    tags: 'авариен стоп резервиране два канала залепнал контакт обща причина fail-safe',
    demos: [
      tran(
        'Скъсан проводник при 60 ms',
        'Wire breaks at 60 ms',
        () => loop(
          const Ser([
            El('S1', 'tswitch', {'t0': .06, 'on': 1}),
            El('S2', 'switch', {'on': 1}),
            Par([
              El('L1', 'inductor', {'L': .2, 'r': 100}),
              El('H1', 'lamp', {'Un': 12, 'Pn': 1.2}),
              El('D1', 'diode', {}, true),
            ]),
          ]),
          p: const {'U': 12},
        ),
        (p) => .12,
        (c) {
          final a = c.at('L1', .055).cur, b = c.at('L1', c.end).cur;
          return [
            say(
              'S1 – линията до бутона, S2 – бутон „Стоп“ (NC), L1 – бобина на контактора',
              'S1 – line to the button, S2 – Stop button (NC), L1 – contactor coil',
            ),
            say('Ток през бобината преди повредата', 'Coil current before the fault', null, fq(a, 'A', 3), fq(a, 'A', 3)),
            say(
              'След скъсването',
              'After the break',
              null,
              '${fq(b.abs() < 1e-6 ? 0 : b, 'A', 3)}: контакторът пада, сякаш е натиснат „Стоп“.',
              '${fq(b.abs() < 1e-6 ? 0 : b, 'A', 3)}: the contactor drops out as if Stop were pressed.',
            ),
            say(
              'Какво не се открива',
              'What is not detected',
              null,
              'Мостче върху S2 или залепнал главен контакт. За тях трябват втори канал и наблюдение.',
              'A bridge across S2 or a welded main contact. These need a second channel and monitoring.',
            ),
          ];
        },
        knobs: const ['S1.t0', 'S2.on'],
        probes: const [Probe.i('L1', scale: 100), Probe.u('H1')],
      ),
      dc(
        'Два контакта последователно',
        'Two contacts in series',
        () => loop(
          Ser([
            const El('S1', 'switch', {'on': 1}),
            const El('S2', 'switch', {'on': 0}),
            r('R1', 24),
          ]),
          p: const {'U': 24},
        ),
        knobs: const ['S1.on', 'S2.on'],
        steps: (c) {
          final a = c.p('S1', 'on') > .5, b = c.p('S2', 'on') > .5, i = c.dcAt('R1').cur;
          return [
            say('S1 е залепнал: командата за изключване не го отваря', 'S1 is welded: the off command does not open it'),
            say(
              a && b ? 'И двата контакта са затворени: машината работи' : 'Поне един контакт е отворен: машината е спряла',
              a && b ? 'Both contacts are closed: the machine runs' : 'At least one contact is open: the machine has stopped',
              r'I ∝ S_1 S_2',
              fq(i.abs() < 1e-5 ? 0 : i, 'A', 3),
              fq(i.abs() < 1e-5 ? 0 : i, 'A', 3),
            ),
            say('Залепналият контакт трябва да се открие преди следващото пускане', 'The welded contact must be detected before the next start'),
          ];
        },
      ),
      sc(
        r'''
        p|вероятност за отказ на един канал|failure probability of one channel||0.01|0.0001|0.2|log
        β|дял на общите причини|common-cause fraction||0.05|0|0.3''',
        r'''
        P_i|независим отказ на двата|independent failure of both||((1 - β) p)^2
        P_c|обща причина|common cause||β p
        P|опасен отказ при два канала|dangerous failure, two channels||P_i + P_c
        k|колко пъти по-рядко|how many times rarer||\frac{p}{P}''',
        title: 'Защо общата причина е важна|Why common cause matters',
        x: 'β',
        y: 'P',
        draw: (s) {
          bars(s, [
            (tr('един канал', 'one channel'), 1, C.red),
            (tr('два канала', 'two channels'), s['P'] / s['p'], C.green),
            (tr('от тях обща', 'common part'), s['P_c'] / s['p'], C.orange),
          ], r: const Rect.fromLTWH(140, 44, 220, 78));
          vals(s, ['P', 'k']);
        },
      ),
    ],
  ),
  en(
    'mc.plc',
    Cat.machines,
    Level.school,
    'Програмируем логически контролер (PLC)|Programmable logic controller (PLC)',
    'PLC чете всички входове, изпълнява програмата и записва изходите. После започва отначало. Сигнал, по-къс от един цикъл, може да бъде пропуснат.|A PLC reads all inputs, runs the program and writes the outputs. Then it starts over. A signal shorter than one cycle can be missed.',
    'Циклично изпълнение с образ на входовете; без прекъсвания и бързи входове.|Cyclic execution with an input image; no interrupts or fast inputs.',
    src: 'iec61131',
    formula: r'T_{max} = 2 T_s + t_i + t_o',
    tags: 'сканиране цикъл вход изход автоматизация контролер време за реакция',
    demos: [
      sc(
        r'''
        T_s|време за един цикъл|scan time|ms|10|1|100|log
        t_i|закъснение на входния филтър|input filter delay|ms|3|0|20
        t_o|закъснение на изхода|output delay|ms|5|0|20
        t_p|дължина на входния импулс|input pulse width|ms|25|0.5|200|log''',
        r'''
        T_{min}|най-кратка реакция|shortest response|s|T_s + t_i + t_o
        T_{max}|най-дълга реакция|longest response|s|2 T_s + t_i + t_o|Импулсът идва точно след четенето на входовете.|The pulse arrives just after the inputs are read.
        p|вероятност импулсът да бъде видян|probability that the pulse is seen||\frac{\frac{t_p}{T_s} + 1 - ¦\frac{t_p}{T_s} - 1¦}{2}''',
        draw: (s) {
          final n = 6, w = 340 / n, k = (s.t * .6) % n;
          double x(double i) => 34 + w * i;
          for (var i = 0; i < n; i++) {
            s.rect(Rect.fromLTWH(x(i + 0.0), 70, w * .2, 26), C.blue, fill: true);
            s.rect(Rect.fromLTWH(x(i + .2), 70, w * .6, 26), C.violet, fill: true);
            s.rect(Rect.fromLTWH(x(i + .8), 70, w * .2 - 2, 26), C.orange, fill: true);
          }
          final a = 1.35, b = a + s['t_p'] / s['T_s'];
          final seen = b >= 2, on = a.ceilToDouble() + .9, off = b.ceilToDouble() + .9;
          void wave(double y, Color c, double p, double q, bool any) {
            double cl(double v) => min(v, n + 0.0);
            s.poly(
              [
                Offset(x(0), y),
                if (any && p < n) ...[Offset(x(p), y), Offset(x(p), y - 26), Offset(x(cl(q)), y - 26), if (q < n) Offset(x(q), y)],
                if (!any || q < n) Offset(x(n + 0.0), y),
              ],
              c,
              w: 2.5,
            );
          }

          wave(140, C.teal, a, b, true);
          wave(190, C.yellow, on, off, seen);
          s.text(tr('вход', 'input'), const Offset(34, 144), c: C.teal, size: 11);
          s.text(tr('изход', 'output'), const Offset(34, 194), c: C.yellow, size: 11);
          s.line(Offset(x(k), 62), Offset(x(k), 200), C.text, 1.5);
          s.text(tr('входове', 'inputs'), const Offset(40, 222), c: C.blue, size: 12);
          s.text(tr('програма', 'program'), const Offset(150, 222), c: C.violet, size: 12);
          s.text(tr('изходи', 'outputs'), const Offset(270, 222), c: C.orange, size: 12);
          s.mid(
            seen ? tr('импулсът е прочетен', 'the pulse was read') : tr('импулсът е пропуснат', 'the pulse was missed'),
            const Offset(200, 254),
            c: seen ? C.green : C.red,
            bold: true,
            size: 13,
          );
          vals(s, ['T_min', 'T_max', 'p']);
        },
      ),
    ],
  ),
  en(
    'ac.protection',
    Cat.acCircuits,
    Level.university,
    'Защитни релета|Protection relays',
    'Максималнотоковото реле изключва по-бързо при по-голям ток. Така най-близкото до повредата реле сработва първо.|An overcurrent relay trips faster at higher current. So the relay nearest to the fault operates first.',
    'Стандартна инверсна характеристика за I > I_s; валидна до около 20 I_s.|Standard inverse characteristic for I > I_s; valid up to about 20 I_s.',
    limits: 'Кривите са учебен пример. Настройките за реално съоръжение се определят от проектант по данни на производителя.|The curves are a teaching example. Settings for real equipment are chosen by a designer from manufacturer data.',
    src: 'iec60255',
    formula: r't = k \frac{0.14}{M^{0.02} - 1}',
    tags: 'максималнотокова защита селективност времетокова крива IDMT',
    demos: [
      sc(
        r'''
        I_s|ток на заработване|pickup current|A|100|1|1000|log
        M|отношение I/I_s|ratio I/I_s||5|1.1|20|log
        k|времеви множител|time multiplier||0.2|0.05|1
        m|множител на горното реле|multiplier of the upstream relay||0.4|0.05|1''',
        r'''
        I|ток на повредата|fault current|A|M I_s
        t|време на долното реле|downstream relay time|s|k \frac{0.14}{M^{0.02} - 1}
        t_u|време на горното реле|upstream relay time|s|m \frac{0.14}{M^{0.02} - 1}
        Δ|интервал между тях|interval between them|s|t_u - t|Отрицателен: загубена селективност.|Negative: selectivity is lost.''',
        draw: (s) {
          double f(double lm, double k) => log(k * .14 / (pow(exp(lm), .02) - 1)) / ln10;
          final pl = s.plot(const Rect.fromLTWH(58, 56, 220, 190), log(1.1), log(20), -1.5, 2, x: 'ln(I/Iₛ)', y: 'lg(t / s)');
          pl.fn((x) => f(x, s['k']), C.teal);
          pl.fn((x) => f(x, s['m']), C.orange);
          final x = log(s['M']);
          pl.dot(x, f(x, s['k']), C.yellow, guides: true);
          pl.dot(x, f(x, s['m']), C.yellow);
          final c = (s.t * .5) % 6, a = c > min(5, s['t']);
          s.line(const Offset(330, 60), const Offset(330, 240), C.dim, 3);
          for (final (i, y, col) in [(0, 90.0, C.orange), (1, 160.0, C.teal)]) {
            final open = i == 1 && a;
            s.rect(Rect.fromCenter(center: Offset(330, y), width: 26, height: 26), open ? C.bg2 : col, fill: true);
            s.rect(Rect.fromCenter(center: Offset(330, y), width: 26, height: 26), col);
          }
          if (!a) s.glow(const Offset(330, 234), 26, C.red);
          s.mid('⚡', const Offset(330, 234), c: C.yellow, size: 16);
          vals(s, ['t', 't_u', 'Δ'], at: const Offset(292, 4));
        },
      ),
    ],
  ),
];

Schematic _two(double a, double b) => Schematic()
  ..add('U1', 'vdc', 2, 7, rot: 1, p: {'U': a})
  ..add('R1', 'resistor', 6, 2, p: {'R': 30})
  ..add('R3', 'resistor', 10, 7, rot: 1, p: {'R': 60})
  ..add('R2', 'resistor', 14, 2, rot: 2, p: {'R': 60})
  ..add('U2', 'vdc', 18, 7, rot: 1, p: {'U': b})
  ..wire('2,5 2,2 4,2')
  ..wire('8,2 10,2')
  ..wire('10,2 12,2')
  ..wire('10,2 10,5')
  ..wire('16,2 18,2 18,5')
  ..wire('2,9 2,12 10,12')
  ..wire('10,9 10,12')
  ..wire('10,12 18,12 18,9');

/// Старт (S2) – стоп (S1) със самозадържащ контакт на K1.
Schematic _latch() => Schematic()
  ..add('U', 'vdc', 2, 9, rot: 1, p: {'U': 12})
  ..add('S1', 'tswitch', 6, 4, p: {'t0': .08, 'on': 1, 'tw': .02})
  ..add('S2', 'tswitch', 14, 4, p: {'t0': .02, 'on': 0, 'tw': .02})
  ..add('K1', 'relay', 23, 6)
  ..add('D1', 'diode', 18, 12, rot: 3)
  ..add('H1', 'lamp', 25, 12, rot: 1, p: {'Un': 12, 'Pn': 1.2})
  ..wire('2,7 2,4 4,4')
  ..wire('8,4 10,4')
  ..wire('10,4 12,4')
  ..wire('16,4 18,4')
  ..wire('18,4 20,4')
  ..wire('26,4 26,1 10,1 10,4')
  ..wire('25,8 25,10')
  ..wire('25,10 18,10')
  ..wire('18,10 18,4')
  ..wire('20,8 20,14')
  ..wire('2,11 2,14 18,14')
  ..wire('18,14 20,14')
  ..wire('20,14 25,14');

/// Два контактора, всеки през нормално затворения контакт на другия.
Schematic _interlock() => Schematic()
  ..add('U', 'vdc', 2, 6, rot: 1, p: {'U': 12})
  ..add('K1', 'contactor', 16, 8)
  ..add('K2', 'contactor', 34, 8)
  ..add('S2', 'tswitch', 20, 0, rot: 1, p: {'t0': .06, 'on': 0})
  ..add('S1', 'tswitch', 38, 0, rot: 1, p: {'t0': .01, 'on': 0, 'tw': .1})
  ..add('D1', 'diode', 10, 8, rot: 3)
  ..add('D2', 'diode', 28, 8, rot: 3)
  ..wire('2,4 2,-4 20,-4')
  ..wire('20,-4 38,-4 38,-2')
  ..wire('20,-4 20,-2')
  ..wire('20,2 20,6')
  ..wire('38,2 38,6')
  ..wire('20,10 24,10 24,6 28,6')
  ..wire('28,6 30,6')
  ..wire('38,10 38,13 8,13 8,6 10,6')
  ..wire('10,6 12,6')
  ..wire('10,10 12,10')
  ..wire('28,10 30,10')
  ..wire('12,10 12,16')
  ..wire('30,10 30,16')
  ..wire('2,8 2,16 12,16')
  ..wire('12,16 30,16');

/// J₀(z) и J₁(z)/(z/2) за комплексен аргумент (степенен ред).
(Complex, Complex) _j01(Complex z) {
  final q = z * z * const Complex(-.25);
  var a = const Complex(1), b = const Complex(1), sa = a, sb = b;
  for (var k = 1; k < 80; k++) {
    a = a * q * Complex(1 / (k * k));
    b = b * q * Complex(1 / (k * (k + 1)));
    sa = sa + a;
    sb = sb + b;
  }
  return (sa, sb);
}

/// R_AC/R_DC на кръгъл проводник; [x] = a/δ. Над 12 – асимптотика x/2 + 1/4 + 3/(32x).
double _rac(double x) {
  if (x > 12) return x / 2 + .25 + 3 / (32 * x);
  final (a, b) = _j01(Complex(x, -x));
  return (a / b).re;
}

/// |J(r)|/|J(a)| при r = [u]·a.
double _jr(double x, double u) {
  if (x > 12) return exp(-x * (1 - u)) / sqrt(max(u, .05));
  return _j01(Complex(x * u, -x * u)).$1.abs / _j01(Complex(x, -x)).$1.abs;
}
