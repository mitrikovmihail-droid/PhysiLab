import 'compact.dart';
import 'draw.dart';
import 'dsl.dart';

/// PhysiLab 3.1 · предложения 30–50 и 54: газове, термодинамика, капилярно налягане.
final v31Heat = <Entry>[
  en(
    'th.vdw',
    Cat.thermo,
    Level.university,
    'Уравнение на Ван дер Ваалс|Van der Waals equation',
    'Уточнява идеалния газ: молекулите заемат обем (b) и се привличат (a).|It refines the ideal gas: molecules occupy volume (b) and attract each other (a).',
    'Приближение за реален газ; a и b са за конкретното вещество (по подразбиране CO₂).|Approximation for a real gas; a and b belong to a given substance (CO₂ by default).',
    limits: 'Под критичната температура вълнообразната част на изотермата не е равновесна – там течност и пара съществуват заедно.|Below the critical temperature the wavy part of the isotherm is not an equilibrium state – liquid and vapour coexist there.',
    src: 'up2:2 cp:11',
    formula: r'(p + \frac{a n^2}{V^2}) (V - n b) = n R T',
    tags: 'реален газ изотерма критична точка',
    demos: [
      sc(
        r'''
        a|константа на привличане|attraction constant|Pa·m⁶/mol²|0.364|0.003|2
        b|собствен обем|excluded volume|m³/mol|4.27e-5|1.5e-5|1.5e-4
        T|температура|temperature|K|310|250|600
        v|моларен обем V/n|molar volume V/n|L/mol|0.3|0.08|2''',
        r'''
        p|налягане|pressure|Pa|\frac{R T}{v - b} - \frac{a}{v^2}
        p_i|налягане на идеален газ|ideal-gas pressure|Pa|\frac{R T}{v}
        T_c|критична температура|critical temperature|K|\frac{8 a}{27 R b}
        p_c|критично налягане|critical pressure|Pa|\frac{a}{27 b^2}''',
        x: 'v',
        y: 'p',
        draw: (s) {
          final r = Rect.fromLTWH(130, 30, 60 + 100 * clamp01((s['v'] - 8e-5) / 1.9e-3), 104);
          gas(s, r, 34, 40 * sqrt(s['T'] / 300), C.teal, size: 4);
          s.line(r.topRight, r.bottomRight, C.orange, 5);
          vals(s, ['p', 'p_i', 'T_c', 'p_c']);
        },
      ),
    ],
  ),
  en(
    'th.dalton',
    Cat.thermo,
    Level.school,
    'Закон на Далтон за парциалните налягания|Dalton’s law of partial pressures',
    'Налягането на газова смес е сборът от наляганията, които всеки газ би имал сам в същия съд.|The pressure of a gas mixture is the sum of the pressures each gas would have alone in the vessel.',
    'Идеални газове без химична реакция.|Ideal gases, no chemical reaction.',
    src: 'cp:13 up2:2',
    formula: r'p = p_1 + p_2',
    tags: 'смес въздух кислород парциално',
    demos: [
      sc(
        r'''
        n_1|количество газ 1|amount of gas 1|mol|0.8|0|5
        n_2|количество газ 2|amount of gas 2|mol|0.2|0.01|5
        V|обем|volume|L|24|1|100
        T|температура|temperature|K|293|100|800''',
        r'''
        p_1|парциално налягане 1|partial pressure 1|Pa|\frac{n_1 R T}{V}
        p_2|парциално налягане 2|partial pressure 2|Pa|\frac{n_2 R T}{V}
        p|общо налягане|total pressure|Pa|p_1 + p_2
        x_2|молна част на газ 2|mole fraction of gas 2||\frac{n_2}{n_1 + n_2}''',
        x: 'n_2',
        y: 'p',
        draw: (s) {
          const r = Rect.fromLTWH(140, 28, 200, 112);
          final v = 40 * sqrt(s['T'] / 293);
          gas(s, r, (s['n_1'] * 22).round().clamp(0, 70), v, C.blue);
          gas(s, r, (s['n_2'] * 22).round().clamp(1, 70), v * .9, C.orange, seed: 20, box: false, size: 3.4);
          vals(s, ['p', 'p_1', 'p_2']);
        },
      ),
    ],
  ),
  en(
    'th.graham',
    Cat.thermo,
    Level.school,
    'Закон на Греъм|Graham’s law',
    'По-леките молекули са по-бързи и излизат през малък отвор по-често.|Lighter molecules are faster and escape through a small hole more often.',
    'Ефузия: отворът е много по-малък от средния свободен път; еднакви налягане и температура.|Effusion: the hole is much smaller than the mean free path; equal pressure and temperature.',
    src: 'up2:2',
    formula: r'\frac{r_1}{r_2} = \sqrt{\frac{M_2}{M_1}}',
    tags: 'ефузия хелий балон изотопи',
    demos: [
      sc(
        r'''
        M_1|моларна маса 1 (He)|molar mass 1 (He)|g/mol|4.0026|2|300
        M_2|моларна маса 2 (N₂)|molar mass 2 (N₂)|g/mol|28.014|2|300
        T|температура|temperature|K|293|100|1000''',
        r'''
        k|отношение на скоростите на изтичане|ratio of effusion rates||\sqrt{\frac{M_2}{M_1}}
        v_1|средна скорост на газ 1|mean speed of gas 1|m/s|\sqrt{\frac{8 R T}{π M_1}}
        v_2|средна скорост на газ 2|mean speed of gas 2|m/s|\sqrt{\frac{8 R T}{π M_2}}''',
        x: 'M_1',
        y: 'k',
        draw: (s) {
          const r = Rect.fromLTWH(110, 28, 120, 112);
          gas(s, r, 22, s['v_1'] * .05, C.blue);
          gas(s, r, 22, s['v_2'] * .05, C.orange, seed: 9, box: false, size: 4);
          s.line(const Offset(230, 78), const Offset(230, 90), C.bg, 4);
          for (final (v, c, z, o) in [(s['v_1'], C.blue, 2.6, 1), (s['v_2'], C.orange, 4.0, 2)]) {
            for (var i = 0; i < 5; i++) {
              final x = (rnd(i, o) * 150 + v * .05 * s.t) % 150;
              s.circle(Offset(232 + x, 84 + (rnd(i, o + 5) - .5) * x * .6), z, c, fill: true);
            }
          }
          vals(s, ['k', 'v_1', 'v_2']);
        },
      ),
    ],
  ),
  en(
    'th.henry',
    Cat.thermo,
    Level.school,
    'Закон на Хенри|Henry’s law',
    'Разтвореният газ е пропорционален на налягането му над течността. Затова напитката пуска мехурчета при отваряне.|The dissolved gas is proportional to its pressure above the liquid, which is why a drink fizzes when opened.',
    'Разреден разтвор, равновесие, постоянна температура; H зависи от газа и температурата.|Dilute solution, equilibrium, constant temperature; H depends on gas and temperature.',
    src: 'cp:13',
    formula: r'c = H p',
    tags: 'разтворимост газирана вода водолаз кесонна',
    demos: [
      sc(
        r'''
        H|константа на Хенри (CO₂, 25 °C)|Henry constant (CO₂, 25 °C)|mol/(m³·Pa)|3.3e-4|1e-6|1e-3|log
        p|налягане на газа|gas pressure|kPa|300|0|1000
        V|обем на течността|liquid volume|L|0.5|0.1|10
        T|температура|temperature|K|298|273|320''',
        r'''
        c|концентрация|concentration|mol/m³|H p
        n|разтворено количество|dissolved amount|mol|c V
        V_g|обем на газа при 100 kPa|gas volume at 100 kPa|m³|\frac{n R T}{100000}''',
        x: 'p',
        y: 'c',
        draw: (s) {
          s.rect(const Rect.fromLTWH(150, 20, 120, 124), C.line, w: 2);
          s.rect(const Rect.fromLTWH(152, 62, 116, 80), C.water.withValues(alpha: .45), fill: true);
          final n = (s['p'] / 1e5 * 6).round();
          for (var i = 0; i < min(n, 50); i++) {
            final f = (rnd(i) + s.t * .1) % 1;
            s.circle(Offset(156 + rnd(i, 1) * 108, 24 + f * 34), 2.2, C.orange, fill: true);
          }
          for (var i = 0; i < min(n * s['H'] / 3.3e-4, 60).round(); i++) {
            s.circle(Offset(158 + rnd(i, 3) * 104, 68 + ((rnd(i, 4) - s.t * .06) % 1) * 70), 2.2, C.orange, fill: true);
          }
          vals(s, ['c', 'n', 'V_g']);
        },
      ),
    ],
  ),
  en(
    'th.raoult',
    Cat.thermo,
    Level.university,
    'Закон на Раул|Raoult’s law',
    'Над идеален разтвор всяко вещество има парно налягане, пропорционално на молната му част в течността.|Above an ideal solution each substance has a vapour pressure proportional to its mole fraction in the liquid.',
    'Идеален разтвор в равновесие с парата, постоянна температура.|Ideal solution in equilibrium with vapour, constant temperature.',
    limits: 'Етанол–вода и други неидеални смеси се отклоняват осезаемо.|Ethanol–water and other non-ideal mixtures deviate noticeably.',
    src: 'cp:13',
    formula: r'p = x p_1 + (1 - x) p_2',
    tags: 'дестилация парно налягане бензен толуен',
    demos: [
      sc(
        r'''
        x|молна част на вещество 1|mole fraction of substance 1||0.5|0|1
        p_a|налягане на чистото 1 (бензен, 25 °C)|vapour pressure of pure 1 (benzene, 25 °C)|kPa|12.7|0.1|100
        p_b|налягане на чистото 2 (толуен, 25 °C)|vapour pressure of pure 2 (toluene, 25 °C)|kPa|3.79|0.1|100''',
        r'''
        p_1|парциално налягане 1|partial pressure 1|Pa|x p_a
        p_2|парциално налягане 2|partial pressure 2|Pa|(1 - x) p_b
        p|общо налягане|total pressure|Pa|p_1 + p_2
        y|молна част на 1 в парата|mole fraction of 1 in the vapour||\frac{p_1}{p}|Парата е по-богата на по-летливото вещество – основа на дестилацията.|The vapour is richer in the more volatile substance – the basis of distillation.''',
        x: 'x',
        y: 'p',
        draw: (s) {
          s.rect(const Rect.fromLTWH(150, 20, 150, 124), C.line, w: 2);
          s.rect(const Rect.fromLTWH(152, 92, 146, 50), C.water.withValues(alpha: .35), fill: true);
          for (var i = 0; i < 60; i++) {
            s.circle(Offset(158 + (i % 12) * 12.2, 98 + (i ~/ 12) * 9.5), 4, rnd(i) < s['x'] ? C.blue : C.orange, fill: true);
          }
          final n = min(36, s['p'] / 600);
          for (var i = 0; i < n; i++) {
            s.circle(
              Offset(156 + ((rnd(i, 3) + s.t * .07 * (rnd(i, 6) - .5)) % 1) * 138, 24 + ((rnd(i, 4) + s.t * .05) % 1) * 62),
              4,
              rnd(i, 7) < s['y'] ? C.blue : C.orange,
              fill: true,
            );
          }
          vals(s, ['p', 'p_1', 'p_2', 'y']);
        },
      ),
    ],
  ),
  en(
    'th.joulethomson',
    Cat.thermo,
    Level.university,
    'Ефект на Джаул–Томсън|Joule–Thomson effect',
    'При преминаване през дросел реален газ обикновено изстива. Над инверсната температура се нагрява.|A real gas passing a throttle usually cools. Above the inversion temperature it warms.',
    'Изоенталпийно дроселиране, ниско налягане; коефициент по Ван дер Ваалс.|Isenthalpic throttling, low pressure; coefficient from the Van der Waals model.',
    limits: 'За големи спадове μ не е постоянен; стойността е ориентировъчна.|For large drops μ is not constant; the value is indicative.',
    src: 'cp:11',
    formula: r'μ = \frac{1}{C_p} (\frac{2 a}{R T} - b)',
    tags: 'втечняване дросел охлаждане инверсна температура',
    demos: [
      sc(
        r'''
        a|константа на привличане (N₂)|attraction constant (N₂)|Pa·m⁶/mol²|0.137|0.003|1
        b|собствен обем (N₂)|excluded volume (N₂)|m³/mol|3.87e-5|1.5e-5|1e-4
        C_p|моларен топлинен капацитет|molar heat capacity|J/(mol·K)|29.1|20|80
        T|температура|temperature|K|300|100|1200
        Δp|спад на налягането|pressure drop|MPa|5|0|20''',
        r'''
        μ|коефициент на Джаул–Томсън|Joule–Thomson coefficient|K/Pa|\frac{1}{C_p} (\frac{2 a}{R T} - b)
        ΔT|промяна на температурата|temperature change|K|-μ Δp
        T_i|инверсна температура|inversion temperature|K|\frac{2 a}{R b}''',
        x: 'T',
        y: 'ΔT',
        draw: (s) {
          s.rect(const Rect.fromLTWH(60, 60, 280, 50), C.line, w: 2);
          s.rect(const Rect.fromLTWH(190, 61, 20, 48), C.steel, fill: true, round: 0);
          for (var i = 0; i < 40; i++) {
            final f = (rnd(i) + s.t * .08) % 1, x = f < .75 ? f / .75 * 126 : 152 + (f - .75) / .25 * 126;
            s.circle(Offset(62 + x, 64 + rnd(i, 2) * 42), 2.6, f < .75 ? C.orange : (s['ΔT'] < 0 ? C.blue : C.red), fill: true);
          }
          s.text(s['ΔT'] < 0 ? tr('изстива', 'cools') : tr('нагрява се', 'warms'), const Offset(276, 118), align: 0, c: s['ΔT'] < 0 ? C.blue : C.red);
          vals(s, ['ΔT', 'T_i']);
        },
      ),
    ],
  ),
  en(
    'th.maxwell',
    Cat.thermo,
    Level.university,
    'Разпределение на Максуел–Болцман|Maxwell–Boltzmann distribution',
    'В газ молекулите имат различни скорости. Разпределението им зависи само от температурата и масата.|Molecules in a gas have different speeds. Their distribution depends only on temperature and mass.',
    'Идеален газ в топлинно равновесие, нерелативистично.|Ideal gas in thermal equilibrium, non-relativistic.',
    src: 'up2:2',
    formula: r'f(v) = 4 π (\frac{M}{2 π R T})^{\frac{3}{2}} v^2 \e{-\frac{M v^2}{2 R T}}',
    tags: 'скорости молекули средноквадратична най-вероятна',
    demos: [
      sc(
        r'''
        M|моларна маса (N₂)|molar mass (N₂)|g/mol|28.014|2|200
        T|температура|temperature|K|300|50|2000
        v|скорост|speed|m/s|500|0|3000''',
        r'''
        v_p|най-вероятна скорост|most probable speed|m/s|\sqrt{\frac{2 R T}{M}}
        v_m|средна скорост|mean speed|m/s|\sqrt{\frac{8 R T}{π M}}
        v_q|средноквадратична скорост|rms speed|m/s|\sqrt{\frac{3 R T}{M}}
        f|плътност на вероятността|probability density|s/m|4 π (\frac{M}{2 π R T})^{\frac{3}{2}} v^2 \e{-\frac{M v^2}{2 R T}}''',
        x: 'v',
        y: 'f',
        draw: (s) {
          gas(s, const Rect.fromLTWH(160, 28, 200, 112), 46, s['v_m'] * .09, C.teal);
          vals(s, ['v_p', 'v_m', 'v_q', 'f']);
        },
      ),
    ],
  ),
  en(
    'th.freepath',
    Cat.thermo,
    Level.university,
    'Среден свободен път|Mean free path',
    'Средното разстояние, което молекулата изминава между два удара. Във вакуум расте до километри.|The average distance a molecule travels between collisions. In vacuum it grows to kilometres.',
    'Модел на твърдите сфери, разреден газ в равновесие.|Hard-sphere model, dilute gas in equilibrium.',
    src: 'up2:2',
    formula: r'λ = \frac{1}{\sqrt{2} π d^2 n}',
    tags: 'удари вакуум молекула диаметър',
    demos: [
      sc(
        r'''
        d|диаметър на молекулата|molecular diameter|nm|0.37|0.2|0.8
        p|налягане|pressure|Pa|101325|1e-6|1e6|log
        T|температура|temperature|K|293|50|1500
        M|моларна маса|molar mass|g/mol|28.96|2|200''',
        r'''
        n|концентрация|number density|1/m³|\frac{p}{k_B T}
        λ|среден свободен път|mean free path|m|\frac{1}{\sqrt{2} π d^2 n}
        v|средна скорост|mean speed|m/s|\sqrt{\frac{8 R T}{π M}}
        f|удари в секунда|collisions per second|1/s|\frac{v}{λ}''',
        x: 'T',
        y: 'λ',
        draw: (s) {
          final k = clampLog(s['p'], 1e-6, 1e6), n = 4 + (60 * k * k).round();
          for (var i = 0; i < n; i++) {
            s.circle(Offset(140 + rnd(i) * 220, 34 + rnd(i, 2) * 100), 4, C.steel, fill: true);
          }
          var o = const Offset(150, 84);
          final l = <Offset>[o], step = lerp(150, 16, k);
          for (var i = 0; i < 12; i++) {
            final a = rnd(i, 4) * 6.28;
            o = Offset((o.dx + cos(a) * step).clamp(142, 358), (o.dy + sin(a) * step).clamp(36, 132));
            l.add(o);
          }
          s.poly(l, C.yellow.withValues(alpha: .5), w: 1.4);
          final q = (s.t * 1.5) % 12;
          s.ball(Offset.lerp(l[q.floor()], l[q.floor() + 1], q % 1)!, 5, C.orange);
          vals(s, ['λ', 'n', 'f']);
        },
      ),
    ],
  ),
  en(
    'th.equipartition',
    Cat.thermo,
    Level.university,
    'Равноразпределение на енергията|Equipartition of energy',
    'Всяка квадратична степен на свобода носи средно ½k_BT. Това определя топлинния капацитет на газа.|Every quadratic degree of freedom carries ½k_BT on average, which sets the heat capacity of a gas.',
    'Класическа система в равновесие, f квадратични степени на свобода.|Classical system in equilibrium with f quadratic degrees of freedom.',
    limits: 'При ниска температура въртенията и трептенията „замръзват“ по квантови причини.|At low temperature rotations and vibrations “freeze out” for quantum reasons.',
    src: 'up2:2',
    formula: r'E = \frac{f}{2} k_B T',
    tags: 'степени на свобода едноатомен двуатомен',
    demos: [
      sc(
        r'''
        f|степени на свобода|degrees of freedom||5|3|7|int
        T|температура|temperature|K|300|10|2000
        n|количество газ|amount of gas|mol|1|0.1|10''',
        r'''
        E|средна енергия на молекула|mean energy per molecule|J|\frac{f k_B T}{2}
        U|вътрешна енергия|internal energy|J|\frac{f n R T}{2}
        C_V|моларен капацитет при V = const|molar heat capacity at constant V|J/(mol·K)|\frac{f R}{2}
        γ|показател на адиабатата|adiabatic index||\frac{f + 2}{f}''',
        x: 'T',
        y: 'E',
        draw: (s) {
          final a = s.t * 2, k = s['f'].round();
          final o = Offset(230 + 14 * sin(s.t), 82), l = 26 + (k > 5 ? 7 * sin(s.t * 6) : 0.0), u = k > 3 ? Offset(cos(a), sin(a)) * l : Offset.zero;
          if (k > 3) k > 5 ? s.spring(o - u, o + u, C.dim, 7, 5) : s.line(o - u, o + u, C.dim, 4);
          s.ball(o + u, 13, C.blue);
          if (k > 3) s.ball(o - u, 13, C.blue);
          s.text(
            k > 5
                ? tr('движение + въртене + трептене', 'motion + rotation + vibration')
                : (k > 3 ? tr('движение + въртене', 'motion + rotation') : tr('само движение', 'motion only')),
            const Offset(230, 132),
            align: 0,
            c: C.dim,
          );
          vals(s, ['E', 'C_V', 'γ']);
        },
      ),
    ],
  ),
  en(
    'th.enthalpy',
    Cat.thermo,
    Level.school,
    'Енталпия|Enthalpy',
    'Енергията на системата заедно с работата, нужна да се „направи място“ при даденото налягане.|The energy of a system together with the work needed to make room for it at the given pressure.',
    'ΔH = Q само при постоянно налягане и без друга работа освен pΔV.|ΔH = Q only at constant pressure and with no work other than pΔV.',
    src: 'cp:15',
    formula: r'H = U + p V',
    tags: 'реакция топлина изобарен',
    demos: [
      sc(
        r'''
        ΔU|промяна на вътрешната енергия|internal energy change|kJ|10|-100|100
        p|налягане|pressure|kPa|101.325|1|1000
        ΔV|промяна на обема|volume change|L|20|-50|50''',
        r'''
        W|работа на системата|work done by the system|J|p ΔV
        ΔH|промяна на енталпията|enthalpy change|J|ΔU + p ΔV|При постоянно налягане е равна на приетата топлина.|At constant pressure it equals the heat received.''',
        x: 'ΔV',
        y: 'ΔH',
        draw: (s) {
          final h = 40 + 32 * (s['ΔV'] / .05) * sweep(s.t, 2.5);
          s.poly(const [Offset(220, 20), Offset(220, 140), Offset(300, 140), Offset(300, 20)], C.line, w: 3);
          gas(s, Rect.fromLTWH(222, 138 - h, 76, h), 22, 36, C.teal, box: false);
          s.rect(Rect.fromLTWH(222, 130 - h, 76, 8), C.orange, fill: true);
          s.arrow(Offset(260, 112 - h), Offset(260, 128 - h), C.red, label: 'p');
          vals(s, ['ΔH', 'W']);
        },
      ),
    ],
  ),
  en(
    'th.gibbs',
    Cat.thermo,
    Level.university,
    'Свободна енергия на Гибс и Хелмхолц|Gibbs and Helmholtz free energy',
    'Показват накъде тръгва процесът сам: при постоянни T и p намалява G, при постоянни T и V намалява F.|They show which way a process runs by itself: G falls at constant T and p, F falls at constant T and V.',
    'ΔG < 0 е критерий при постоянни T и p; ΔF < 0 – при постоянни T и V.|ΔG < 0 is the criterion at constant T and p; ΔF < 0 at constant T and V.',
    src: 'cp:15',
    formula: r'G = H - T S,  F = U - T S',
    tags: 'спонтанен процес равновесие ентропия топене',
    demos: [
      sc(
        r'''
        ΔH|промяна на енталпията (топене на лед)|enthalpy change (melting ice)|kJ/mol|6.01|-100|100
        ΔS|промяна на ентропията|entropy change|J/(mol·K)|22|-200|200
        T|температура|temperature|K|298|100|600''',
        r'''
        ΔG|промяна на енергията на Гибс|Gibbs energy change|J/mol|ΔH - T ΔS|Отрицателна: процесът протича сам.|Negative: the process runs by itself.
        #Равновесие има само при еднакви знаци на ΔH и ΔS|Equilibrium exists only when ΔH and ΔS share a sign|T_e = \frac{ΔH}{ΔS}''',
        x: 'T',
        y: 'ΔG',
        draw: (s) {
          bars(s, [
            ('ΔH', s['ΔH'], C.orange),
            ('−TΔS', -s['T'] * s['ΔS'], C.blue),
            ('ΔG', s['ΔG'], s['ΔG'] < 0 ? C.green : C.red),
          ], r: const Rect.fromLTWH(140, 44, 200, 78));
          s.text(
            s['ΔG'] < 0 ? tr('протича сам', 'spontaneous') : tr('не протича сам', 'not spontaneous'),
            const Offset(390, 16),
            align: 1,
            c: s['ΔG'] < 0 ? C.green : C.red,
            bold: true,
          );
          vals(s, ['ΔG']);
          final te = s['ΔH'] / s['ΔS'];
          s.text(te > 0 && te.isFinite ? 'Tₑ = ${fmt(te, 4)} K' : tr('няма T на равновесие', 'no equilibrium T'), const Offset(12, 40), c: C.yellow);
        },
      ),
      sc(
        r'''
        n|количество газ|amount of gas|mol|1|0.1|10
        T|температура|temperature|K|300|50|1000
        k|отношение на обемите V₂/V₁|volume ratio V₂/V₁||2|0.1|10''',
        r'''
        ΔU|промяна на вътрешната енергия|internal energy change|J|0 n|Изотерма на идеален газ.|Isotherm of an ideal gas.
        ΔS|промяна на ентропията|entropy change|J/K|n R \ln k
        ΔF|промяна на енергията на Хелмхолц|Helmholtz energy change|J|ΔU - T ΔS
        W|най-голяма възможна работа|maximum possible work|J|-ΔF''',
        x: 'k',
        y: 'ΔF',
        title: 'Енергия на Хелмхолц|Helmholtz energy',
      ),
    ],
  ),
  en(
    'th.maxwellrel',
    Cat.thermo,
    Level.advanced,
    'Термодинамични съотношения на Максуел|Maxwell relations',
    'Свързват величини, които трудно се измерват (ентропия), с лесно измерими (налягане, обем, температура).|They link quantities that are hard to measure (entropy) to easily measured ones (pressure, volume, temperature).',
    'Просто равновесно вещество с постоянно количество. Проверка с идеален газ.|Simple equilibrium substance of fixed amount. Checked with an ideal gas.',
    src: 'cp:15',
    formula: r'(\frac{∂S}{∂V})_T = (\frac{∂p}{∂T})_V',
    tags: 'частни производни ентропия',
    demos: [
      sc(
        r'''
        n|количество газ|amount of gas|mol|1|0.1|10
        T|температура|temperature|K|300|100|1000
        V|обем|volume|L|25|1|100
        ΔV|малка промяна на обема|small volume change|L|0.1|0.01|1
        ΔT|малка промяна на температурата|small temperature change|K|1|0.1|10''',
        r'''
        ΔS|промяна на ентропията при T = const|entropy change at constant T|J/K|n R \ln \frac{V + ΔV}{V}
        Δp|промяна на налягането при V = const|pressure change at constant V|Pa|\frac{n R (T + ΔT)}{V} - \frac{n R T}{V}
        A|лявата страна ΔS/ΔV|left side ΔS/ΔV|Pa/K|\frac{ΔS}{ΔV}
        B|дясната страна Δp/ΔT|right side Δp/ΔT|Pa/K|\frac{Δp}{ΔT}|При малко ΔV двете страни съвпадат.|For small ΔV the two sides agree.''',
        x: 'V',
        y: 'A',
        draw: (s) {
          bars(s, [('ΔS/ΔV', s['A'], C.blue), ('Δp/ΔT', s['B'], C.orange)], r: const Rect.fromLTWH(120, 46, 200, 60), f: (v) => fq(v, 'Pa/K', 4));
          s.text(tr('две независими измервания', 'two independent measurements'), const Offset(200, 122), align: 0, c: C.dim);
        },
      ),
    ],
  ),
  en(
    'th.gibbshelmholtz',
    Cat.thermo,
    Level.advanced,
    'Уравнение на Гибс–Хелмхолц|Gibbs–Helmholtz equation',
    'Показва как се променя свободната енергия с температурата. Наклонът на ΔG/T спрямо 1/T е ΔH.|It shows how the free energy varies with temperature. The slope of ΔG/T against 1/T is ΔH.',
    'Постоянно налягане; тук ΔH не зависи от температурата в интервала.|Constant pressure; here ΔH is independent of temperature in the range.',
    src: 'cp:15',
    formula: r'(\frac{∂(ΔG / T)}{∂T})_p = -\frac{ΔH}{T^2}',
    tags: 'равновесна константа реакция температура',
    demos: [
      sc(
        r'''
        ΔH|енталпия на реакцията|reaction enthalpy|kJ/mol|-92.2|-300|300
        g_1|ΔG при T₁|ΔG at T₁|kJ/mol|-32.9|-300|300
        T_1|начална температура|initial temperature|K|298|200|400
        T_2|нова температура|new temperature|K|500|200|1000''',
        r'''
        g_2|ΔG при T₂|ΔG at T₂|J/mol|T_2 (\frac{g_1}{T_1} + ΔH (\frac{1}{T_2} - \frac{1}{T_1}))|По подразбиране: синтез на амоняк.|Default: ammonia synthesis.
        ΔS|ентропия на реакцията|reaction entropy|J/(mol·K)|\frac{ΔH - g_1}{T_1}
        k|ln на равновесната константа при T₂|ln of the equilibrium constant at T₂||-\frac{g_2}{R T_2}''',
        x: 'T_2',
        y: 'g_2',
        draw: (s) => bars(
          s,
          [('ΔG(T₁)', s['g_1'], C.blue), ('ΔG(T₂)', s['g_2'], C.orange)],
          r: const Rect.fromLTWH(110, 44, 210, 60),
          f: (v) => fq(v, 'J/mol', 3),
        ),
      ),
    ],
  ),
  en(
    'th.mayer',
    Cat.thermo,
    Level.school,
    'Съотношение на Майер|Mayer’s relation',
    'При постоянно налягане газът се нуждае от повече топлина, защото върши и работа при разширяването.|At constant pressure a gas needs more heat because it also does work while expanding.',
    'Идеален газ; моларни топлинни капацитети.|Ideal gas; molar heat capacities.',
    src: 'cp:14 up2:3',
    formula: r'C_p - C_V = R',
    tags: 'топлинен капацитет газ изобарен изохорен',
    demos: [
      sc(
        r'''
        C_V|моларен капацитет при V = const|molar heat capacity at constant V|J/(mol·K)|20.8|12|60
        n|количество газ|amount of gas|mol|1|0.1|10
        ΔT|нагряване|temperature rise|K|50|1|500''',
        r'''
        C_p|моларен капацитет при p = const|molar heat capacity at constant p|J/(mol·K)|C_V + R
        Q_V|топлина при V = const|heat at constant V|J|n C_V ΔT
        Q_p|топлина при p = const|heat at constant p|J|n C_p ΔT
        W|извършена работа|work done|J|Q_p - Q_V
        γ|показател на адиабатата|adiabatic index||\frac{C_p}{C_V}''',
        x: 'ΔT',
        y: 'W',
        draw: (s) {
          final f = sweep(s.t, 3);
          for (final (x, m, t) in [(110.0, 0.0, 'V = const'), (250.0, 1.0, 'p = const')]) {
            final h = 52 + m * 30 * f;
            s.poly([Offset(x, 30), Offset(x, 130), Offset(x + 70, 130), Offset(x + 70, 30)], C.line, w: 2);
            gas(s, Rect.fromLTWH(x + 2, 128 - h, 66, h), 14, 30 + 30 * f, Color.lerp(C.blue, C.orange, f)!, box: false, seed: m.toInt() * 9);
            s.rect(Rect.fromLTWH(x + 2, 121 - h, 66, 7), C.orange, fill: true);
            s.text(t, Offset(x + 35, 134), align: 0, c: C.dim);
          }
          vals(s, ['C_p', 'W']);
        },
      ),
    ],
  ),
  en(
    'th.expansion',
    Cat.thermo,
    Level.school,
    'Топлинно разширение и биметална лента|Thermal expansion and bimetal strip',
    'При нагряване телата се разширяват. Лента от два метала се огъва към метала с по-малкото разширение.|Bodies expand when heated. A strip of two metals bends towards the metal that expands less.',
    'Малки температурни промени, постоянни α. Лентата: две еднакво дебели и еднакво еластични ивици.|Small temperature changes, constant α. Strip: two layers of equal thickness and stiffness.',
    src: 'up2:1 cp:13',
    formula: r'Δl = α l ΔT',
    tags: 'релса мост термостат биметал',
    demos: [
      sc(
        r'''
        α|коефициент на линейно разширение (стомана)|linear expansion coefficient (steel)|1/K|1.2e-5|1e-7|1e-4|log
        l|дължина|length|m|10|0.1|1000|log
        ΔT|промяна на температурата|temperature change|K|40|-100|200''',
        r'''
        Δl|удължение|elongation|m|α l ΔT
        l_2|нова дължина|new length|m|l + Δl
        k|относителна промяна на обема|relative volume change||3 α ΔT''',
        x: 'ΔT',
        y: 'Δl',
        title: 'Линейно разширение|Linear expansion',
        draw: (s) {
          final d = 40 * (s['ΔT'] / 200) * (.5 + .5 * sin(s.t));
          s.rect(Rect.fromLTWH(70, 68, 230 + d, 26), Color.lerp(C.blue, C.red, clamp01(.5 + s['ΔT'] / 300))!, fill: true);
          s.line(const Offset(300, 54), const Offset(300, 108), C.yellow, 1.5, true);
          s.text('Δl', Offset(305, 108), c: C.yellow);
          vals(s, ['Δl', 'l_2']);
        },
      ),
      sc(
        r'''
        α_1|разширение на месинга|expansion of brass|1/K|1.9e-5|1e-6|3e-5
        α_2|разширение на инвара|expansion of invar|1/K|1.2e-6|1e-6|3e-5
        h|обща дебелина|total thickness|mm|1|0.2|5
        l|дължина|length|mm|100|20|300
        ΔT|нагряване|temperature rise|K|50|-100|200''',
        r'''
        k|кривина|curvature|1/m|\frac{3 (α_1 - α_2) ΔT}{2 h}|Формула на Тимошенко за равни дебелини и модули.|Timoshenko’s formula for equal thicknesses and moduli.
        δ|отклонение на свободния край|tip deflection|m|\frac{k l^2}{2}''',
        x: 'ΔT',
        y: 'δ',
        title: 'Биметална лента|Bimetal strip',
        draw: (s) {
          final k = s['k'] * s['l'] * (.5 + .5 * sin(s.t)), L = 200.0;
          Offset at(double u, double off) {
            final a = k * u;
            final x = k.abs() < 1e-6 ? u * L : sin(a) / k * L, y = k.abs() < 1e-6 ? 0.0 : (1 - cos(a)) / k * L;
            return Offset(110 + x - sin(a) * off, 60 + y + cos(a) * off);
          }

          s.wall(110, 40, 100);
          for (final (o, c) in [(-4.0, C.orange), (4.0, C.steel)]) {
            s.poly([for (var i = 0; i <= 30; i++) at(i / 30, o)], c, w: 8);
          }
          vals(s, ['δ', 'k']);
        },
      ),
    ],
  ),
  en(
    'th.freeexpansion',
    Cat.thermo,
    Level.university,
    'Свободно разширение|Free expansion',
    'Газ нахлува във вакуум: не върши работа и не приема топлина, но ентропията му расте.|A gas rushes into vacuum: it does no work and takes no heat, yet its entropy rises.',
    'Идеален газ, топлоизолиран съд, вакуум от другата страна.|Ideal gas, insulated vessel, vacuum on the other side.',
    limits: 'Процесът е необратим и неравновесен; само началото и краят са точки върху pV диаграма.|The process is irreversible and non-equilibrium; only its start and end are points on a pV diagram.',
    src: 'cp:15 up2:3',
    formula: r'W = 0,  Q = 0,  ΔS = n R \ln \frac{V_2}{V_1}',
    tags: 'вакуум ентропия необратим джаул',
    demos: [
      sc(
        r'''
        n|количество газ|amount of gas|mol|1|0.1|10
        T|температура|temperature|K|300|100|1000
        V_1|начален обем|initial volume|L|10|1|50
        V_2|краен обем|final volume|L|20|2|100''',
        r'''
        ΔS|нарастване на ентропията|entropy increase|J/K|n R \ln \frac{V_2}{V_1}
        T_2|крайна температура|final temperature|K|T|Идеалният газ не изстива: U зависи само от T.|An ideal gas does not cool: U depends only on T.
        p_1|начално налягане|initial pressure|Pa|\frac{n R T}{V_1}
        p_2|крайно налягане|final pressure|Pa|\frac{n R T}{V_2}
        W_r|изпусната възможна работа|lost work opportunity|J|T ΔS|Толкова работа би дало обратимото изотермно разширение.|A reversible isothermal expansion would deliver this much work.''',
        x: 'V_2',
        y: 'ΔS',
        draw: (s) {
          final u = s.t % 7, k = u < 2 ? 0.0 : clamp01((u - 2) / 1.2), w = 110 + 110 * k;
          s.rect(const Rect.fromLTWH(120, 30, 224, 108), C.line, w: 3);
          if (u < 2) s.line(const Offset(232, 30), const Offset(232, 138), C.orange, 4);
          gas(s, Rect.fromLTWH(122, 32, w, 104), 44, 40, C.teal, box: false);
          vals(s, ['ΔS', 'p_1', 'p_2', 'T_2']);
        },
      ),
    ],
  ),
  en(
    'th.compressibility',
    Cat.thermo,
    Level.university,
    'Коефициент на свиваемост|Compressibility factor',
    'Показва колко реалният газ се отклонява от идеалния: Z = 1 е идеален, под 1 преобладава привличането, над 1 – отблъскването.|It shows how far a real gas is from ideal: Z = 1 is ideal, below 1 attraction dominates, above 1 repulsion does.',
    'Определението е общо; тук Z се смята по Ван дер Ваалс в приведени величини.|The definition is general; here Z follows from Van der Waals in reduced variables.',
    limits: 'За точни пресмятания се използват данни или по-добри уравнения на състоянието.|Use data or better equations of state for accurate work.',
    src: 'cp:11',
    formula: r'Z = \frac{p V}{n R T}',
    tags: 'реален газ приведени величини z фактор',
    demos: [
      sc(
        r'''
        T_r|приведена температура T/T_c|reduced temperature T/T_c||1.2|1.01|5
        v_r|приведен обем V/V_c|reduced volume V/V_c||2|0.5|20''',
        r'''
        Z|коефициент на свиваемост|compressibility factor||\frac{3 v_r}{3 v_r - 1} - \frac{9}{8 v_r T_r}
        p_r|приведено налягане p/p_c|reduced pressure p/p_c||\frac{8 T_r}{3 v_r - 1} - \frac{3}{v_r^2}
        T_B|приведена температура на Бойл|reduced Boyle temperature||\frac{27}{8}|При нея привличането и отблъскването се уравновесяват.|Here attraction and repulsion balance.''',
        x: 'v_r',
        y: 'Z',
        draw: (s) {
          gas(s, Rect.fromLTWH(170, 30, 60 + 5.5 * s['v_r'], 104), 30, 30 * sqrt(s['T_r']), s['Z'] < 1 ? C.blue : C.orange, size: 4.5);
          s.text(
            s['Z'] < 1 ? tr('привличане', 'attraction') : tr('отблъскване', 'repulsion'),
            const Offset(12, 50),
            c: s['Z'] < 1 ? C.blue : C.orange,
          );
          vals(s, ['Z', 'p_r']);
        },
      ),
    ],
  ),
  en(
    'th.hess',
    Cat.thermo,
    Level.school,
    'Закон на Хес|Hess’s law',
    'Топлинният ефект на реакцията не зависи от пътя, а само от началото и края.|The heat of a reaction depends only on the start and end, not on the route.',
    'Енталпията е функция на състоянието; всички стъпки са при едни и същи условия.|Enthalpy is a state function; all steps refer to the same conditions.',
    src: 'cp:15',
    formula: r'ΔH = ΔH_1 + ΔH_2',
    tags: 'химия топлинен ефект горене въглерод',
    demos: [
      sc(
        r'''
        H_1|C + ½O₂ → CO|C + ½O₂ → CO |kJ/mol|-110.5|-500|500
        H_2|CO + ½O₂ → CO₂|CO + ½O₂ → CO₂ |kJ/mol|-283|-500|500
        n|количество въглерод|amount of carbon|mol|1|0.1|100''',
        r'''
        ΔH|C + O₂ → CO₂|C + O₂ → CO₂ (direct)|J/mol|H_1 + H_2
        Q|отделена топлина|heat released|J|-n ΔH''',
        x: 'n',
        y: 'Q',
        draw: (s) {
          final lo = min(0, min(s['H_1'], s['ΔH'])), hi = max(0, max(s['H_1'], s['ΔH'])), d = max(1, hi - lo);
          double y(double h) => 132 - 94 * (h - lo) / d;
          for (final (x, h, n) in [(110.0, 0.0, 'C + O₂'), (200.0, s['H_1'], 'CO + ½O₂'), (290.0, s['ΔH'], 'CO₂')]) {
            s.line(Offset(x, y(h)), Offset(x + 64, y(h)), C.teal, 3);
            s.text(n, Offset(x + 32, y(h) - 16), align: 0, size: 10.5);
          }
          s.arrow(Offset(178, y(0)), Offset(204, y(s['H_1']) - 2), C.blue);
          s.arrow(Offset(268, y(s['H_1'])), Offset(292, y(s['ΔH']) - 2), C.blue);
          s.arrow(Offset(140, y(0) + 3), Offset(288, y(s['ΔH']) - 2), C.orange);
          s.text(s.val('ΔH'), const Offset(388, 14), align: 1, c: C.yellow);
        },
      ),
    ],
  ),
  en(
    'th.kopp',
    Cat.thermo,
    Level.university,
    'Правило на Коп–Нойман|Kopp–Neumann rule',
    'Топлинният капацитет на твърдо съединение е приблизително сборът от приносите на атомите му.|The heat capacity of a solid compound is roughly the sum of the contributions of its atoms.',
    'Емпирично приближение за твърди тела около стайна температура.|Empirical approximation for solids near room temperature.',
    limits: 'Не важи при ниски температури; грешката често е няколко процента и повече.|Fails at low temperature; errors of several per cent and more are common.',
    src: 'cp:14 kittel:5',
    formula: r'C = n_1 C_1 + n_2 C_2',
    tags: 'топлинен капацитет съединение дюлонг пти',
    demos: [
      sc(
        r'''
        n_1|брой атоми 1 (Na)|number of atoms 1 (Na)||1|1|10|int
        c_1|принос на атом 1|contribution of atom 1|J/(mol·K)|28.2|5|35
        n_2|брой атоми 2 (Cl)|number of atoms 2 (Cl)||1|1|10|int
        c_2|принос на атом 2 (в твърдо тяло)|contribution of atom 2 (in a solid)|J/(mol·K)|22.6|5|35
        C_e|измерена стойност|measured value|J/(mol·K)|50.5|5|500''',
        r'''
        C|оценка за съединението|estimate for the compound|J/(mol·K)|n_1 c_1 + n_2 c_2
        D|по Дюлонг–Пти|by Dulong–Petit|J/(mol·K)|3 R (n_1 + n_2)
        δ|отклонение от измерването|deviation from measurement||\frac{C - C_e}{C_e}''',
        x: 'c_1',
        y: 'C',
        draw: (s) => bars(
          s,
          [
            (tr('Коп–Нойман', 'Kopp–Neumann'), s['C'], C.teal),
            (tr('Дюлонг–Пти', 'Dulong–Petit'), s['D'], C.blue),
            (tr('измерено', 'measured'), s['C_e'], C.orange),
          ],
          r: const Rect.fromLTWH(130, 40, 180, 84),
          f: (v) => fq(v, '', 3),
        ),
      ),
    ],
  ),
  en(
    'th.leidenfrost',
    Cat.thermo,
    Level.university,
    'Ефект на Лайденфрост|Leidenfrost effect',
    'Капка върху много гореща плоча се носи върху собствената си пара и се изпарява бавно.|A drop on a very hot plate floats on its own vapour and evaporates slowly.',
    'Качествен опит с опростена оценка на топлинния поток през парния слой. Температурата на Лайденфрост зависи от повърхността и течността.|Qualitative experiment with a simplified estimate of heat flow through the vapour layer. The Leidenfrost temperature depends on surface and liquid.',
    limits: 'Дебелината на слоя е зададена, не изчислена. Границата за вода върху метал е около 200 °C, но се мени силно.|The layer thickness is given, not computed. For water on metal the threshold is about 200 °C but varies widely.',
    src: 'white cp:14',
    formula: r'q = \frac{k (T_p - T_s)}{h}',
    tags: 'капка тиган пара кипене',
    demos: [
      sc(
        r'''
        T_p|температура на плочата|plate temperature|K|573|373|873
        T_L|температура на Лайденфрост (опитна)|Leidenfrost temperature (empirical)|K|473|420|600
        h|дебелина на парния слой|vapour layer thickness|µm|100|20|300
        k|топлопроводност на парата|vapour thermal conductivity|W/(m·K)|0.03|0.02|0.06
        m|маса на капката|drop mass|g|0.05|0.01|0.5''',
        r'''
        q|топлинен поток през слоя|heat flux through the layer|W/m²|\frac{k (T_p - 373)}{h}
        d|диаметър на капката|drop diameter|m|\root{3}{\frac{6 m}{997 π}}
        t|време за изпаряване (оценка)|evaporation time (estimate)|s|\frac{4 m · 2257000}{π d^2 q}|Приема постоянна площ на дъното, затова показва само порядъка.|Assumes a constant bottom area, so it only gives the order of magnitude.''',
        x: 'h',
        y: 't',
        draw: (s) {
          final hot = s['T_p'] > s['T_L'], f = hot ? 6 + 1.5 * sin(s.t * 5) : 0.0;
          s.rect(const Rect.fromLTWH(90, 116, 230, 22), Color.lerp(C.steel, C.red, clamp01((s['T_p'] - 373) / 500))!, fill: true);
          final x = hot ? 200 + 40 * sin(s.t * .7) : 200.0;
          final r = Rect.fromCenter(center: Offset(x, 98 - f), width: hot ? 56 : 90, height: hot ? 36 : 22).translate(0, hot ? 0 : 7);
          s.path(Path()..addOval(r), C.water, fill: true);
          s.path(Path()..addOval(r), C.blue, w: 1.6);
          for (var i = 0; i < (hot ? 6 : 26); i++) {
            final u = (rnd(i) + s.t * (hot ? .3 : .8)) % 1;
            s.circle(Offset(x + (rnd(i, 2) - .5) * 80, 88 - u * 60), 1.5 + 2 * u, C.dim.withValues(alpha: 1 - u), w: 1);
          }
          s.text(
            hot ? tr('носи се върху пара', 'floats on vapour') : tr('кипи при допир – слоят не е стабилен', 'boils on contact – no stable layer'),
            const Offset(390, 14),
            align: 1,
            c: hot ? C.green : C.orange,
          );
          vals(s, ['q', 't']);
        },
      ),
    ],
  ),
  en(
    'th.wall',
    Cat.thermo,
    Level.school,
    'Топлопреминаване през многослойна стена|Heat transfer through a multilayer wall',
    'Топлинните съпротивления на слоевете се събират като резистори. Най-голям спад има в изолацията.|Layer thermal resistances add like resistors. The largest drop occurs across the insulation.',
    'Стационарно едномерно пренасяне, постоянна топлопроводност.|Steady one-dimensional transfer, constant conductivity.',
    src: 'cp:14',
    formula: r'q = \frac{T_1 - T_2}{R_i + \frac{d_1}{k_1} + \frac{d_2}{k_2} + R_e}',
    tags: 'изолация стиропор сграда коефициент U',
    demos: [
      sc(
        r'''
        T_1|вътрешна температура|indoor temperature|K|294|253|323
        T_2|външна температура|outdoor temperature|K|268|233|323
        d_1|тухла: дебелина|brick: thickness|cm|25|1|100
        k_1|тухла: топлопроводност|brick: conductivity|W/(m·K)|0.6|0.02|3
        d_2|изолация: дебелина|insulation: thickness|cm|10|0.1|40
        k_2|изолация: топлопроводност|insulation: conductivity|W/(m·K)|0.035|0.02|3
        A|площ|area|m²|10|1|200''',
        r'''
        R_t|общо топлинно съпротивление|total thermal resistance|m²·K/W|0.13 + \frac{d_1}{k_1} + \frac{d_2}{k_2} + 0.04|0,13 и 0,04 m²·K/W са обичайните повърхностни съпротивления отвътре и отвън.|0.13 and 0.04 m²·K/W are the usual inside and outside surface resistances.
        q|топлинен поток|heat flux|W/m²|\frac{T_1 - T_2}{R_t}
        P|загуби|heat loss|W|q A
        U|коефициент на топлопреминаване|U-value|W/(m²·K)|\frac{1}{R_t}
        T_m|температура между слоевете|temperature between the layers|K|T_1 - q (0.13 + \frac{d_1}{k_1})''',
        x: 'd_2',
        y: 'P',
        draw: (s) {
          final w = s['d_1'] + s['d_2'], a = 150 * s['d_1'] / w, b = 150 - a;
          s.rect(Rect.fromLTWH(140, 26, a, 116), C.orange.withValues(alpha: .35), fill: true, round: 0);
          s.rect(Rect.fromLTWH(140 + a, 26, b, 116), C.yellow.withValues(alpha: .25), fill: true, round: 0);
          final hi = max(s['T_1'], s['T_2']), lo = min(s['T_1'], s['T_2']), d = max(1, hi - lo);
          double y(double t) => 134 - 96 * (t - lo) / d;
          final ti = s['T_1'] - .13 * s['q'], te = s['T_2'] + .04 * s['q'];
          s.poly(
            [
              Offset(80, y(s['T_1'])),
              Offset(124, y(s['T_1'])),
              Offset(140, y(ti)),
              Offset(140 + a, y(s['T_m'])),
              Offset(290, y(te)),
              Offset(304, y(s['T_2'])),
              Offset(350, y(s['T_2'])),
            ],
            C.red,
            w: 2.6,
          );
          for (var i = 0; i < 4; i++) {
            final x = (i * 60 + s.t * 30 * s['q'].sign) % 240;
            s.vec(Offset(90 + x, 60 + i * 20), 14 * s['q'].sign, 0, C.teal, w: 1.6);
          }
          s.text(s.val('P'), const Offset(12, 10), c: C.yellow);
          s.text(s.val('U'), const Offset(388, 10), align: 1, c: C.dim);
        },
      ),
    ],
  ),
  en(
    'fl.laplace',
    Cat.fluids,
    Level.university,
    'Закон на Лаплас–Юнг|Young–Laplace law',
    'Извитата повърхност създава налягане навътре. Колкото по-малка е капката, толкова по-голямо е то.|A curved surface creates an inward pressure. The smaller the drop, the larger it is.',
    'Равновесие, постоянно повърхностно напрежение. R₁ и R₂ са главните радиуси на кривина.|Equilibrium, constant surface tension. R₁ and R₂ are the principal radii of curvature.',
    limits: 'Капката има една повърхност (2σ/r), сапуненият мехур – две (4σ/r).|A drop has one surface (2σ/r), a soap bubble has two (4σ/r).',
    src: 'cp:11',
    formula: r'Δp = σ (\frac{1}{R_1} + \frac{1}{R_2})',
    tags: 'капка мехур капилярно налягане сапун',
    demos: [
      sc(
        r'''
        σ|повърхностно напрежение|surface tension|N/m|0.03|0.01|0.5
        R_1|първи радиус на кривина|first radius of curvature|mm|1|0.01|50|log
        R_2|втори радиус на кривина|second radius of curvature|mm|1|0.01|50|log''',
        r'''
        Δp|налягане през една повърхност|pressure across one surface|Pa|σ (\frac{1}{R_1} + \frac{1}{R_2})
        p_1|капка с радиус R₁|drop of radius R₁|Pa|\frac{2 σ}{R_1}
        p_2|сапунен мехур с радиус R₁|soap bubble of radius R₁|Pa|\frac{4 σ}{R_1}|Ципата има вътрешна и външна повърхност.|The film has an inner and an outer surface.''',
        x: 'R_1',
        y: 'Δp',
        draw: (s) {
          final r = 16 + 40 * clampLog(s['R_1'], 1e-5, 5e-2) * (1 + .02 * sin(s.t * 3));
          s.circle(Offset(150, 84), r, C.water, fill: true);
          s.circle(Offset(150, 84), r, C.blue, w: 2);
          s.circle(Offset(290, 84), r, C.pink, w: 1.6);
          s.circle(Offset(290, 84), r - 4, C.pink, w: 1.6);
          for (var i = 0; i < 8; i++) {
            final u = Offset(cos(i * pi / 4), sin(i * pi / 4));
            for (final x in [150.0, 290.0]) {
              s.arrow(Offset(x, 84) + u * (r + 13), Offset(x, 84) + u * (r + 2), C.red, w: 1.3);
            }
          }
          s.text('2σ/r', const Offset(150, 77), align: 0);
          s.text('4σ/r', const Offset(290, 77), align: 0);
          s.text(s.val('p_1'), const Offset(12, 10), c: C.blue);
          s.text(s.val('p_2'), const Offset(388, 10), align: 1, c: C.pink);
        },
      ),
    ],
  ),
];
