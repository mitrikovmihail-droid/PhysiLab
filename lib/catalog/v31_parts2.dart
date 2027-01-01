import 'compact.dart';
import 'draw.dart';
import 'kit.dart';

const _tube = 'Идеализиран модел; реалните криви са от документацията на лампата.|Idealised model; real curves come from the tube data sheet.';
const _hv = 'Само виртуална демонстрация: високото напрежение е смъртоносно.|Virtual demonstration only: high voltage is lethal.';
const _data = 'Точните стойности са от документацията на конкретния тип.|Exact values come from the data sheet of the specific type.';

double _child(double a, double d, double u) => u <= 0 ? 0 : 2.3339519385e-6 * a * pow(u, 1.5) / (d * d);
double _p15(double x) => x <= 0 ? 0 : pow(x, 1.5) * 1.0;

/// PhysiLab 3.1 · предложения 237–274: електронни лампи, дисплеи, източници и защити.
final v31Parts2 = <Entry>[
  en(
    'vt.diode',
    Cat.tubes,
    Level.university,
    'Вакуумен диод|Vacuum diode',
    'Нагретият катод изпуска електрони. Към положителен анод те текат, към отрицателен – не.|A hot cathode emits electrons. They flow to a positive anode but not to a negative one.',
    'Плоски електроди; до насищането токът се ограничава от пространствения заряд.|Planar electrodes; below saturation the current is limited by space charge.',
    limits: _tube,
    src: 'spangenberg sze',
    formula: r'I = \frac{4 ε_0}{9} \sqrt{\frac{2 e}{m_e}} \frac{A U^{3/2}}{d^2}',
    tags: 'Чайлд Ленгмюр Ричардсън термоелектронна емисия кенотрон',
    demos: [
      sc(
        r'''
        U|анодно напрежение|anode voltage|V|100|-50|400
        d|разстояние катод–анод|cathode–anode gap|mm|2|0.5|10
        A|площ на катода|cathode area|cm²|2|0.1|20
        T|температура на катода|cathode temperature|K|1050|800|1300
        W|отделителна работа|work function|eV|1.3|1|2.6''',
        r'''
        #Закон на Чайлд–Ленгмюр|Child–Langmuir law|I_c = \frac{4 ε_0}{9} \sqrt{\frac{2 e}{m_e}} \frac{A U^{3/2}}{d^2}|Валиден за положително U до насищането.|Valid for positive U below saturation.
        I_s|граница на емисията (Ричардсън)|emission limit (Richardson)|A|\frac{4 π m_e k_B^2 e}{h^3} A T^2 \e{-\frac{W}{k_B T}}
        I|ток|current|A|=''',
        fn: {'I': (v) => min(_child(v['A'], v['d'], v['U'] * 1.0), 1.20173229e6 * v['A'] * v['T'] * v['T'] * exp(-v['W'] / 1.380649e-23 / v['T']))},
        draw: (s) {
          double i(double u) => min(_child(s['A'], s['d'], u), s['I_s']) * 1e3;
          final top = max(1e-6, i(400)) * 1.15, pl = s.plot(const Rect.fromLTWH(186, 90, 196, 168), -50, 400, 0, top, x: 'U, V', y: 'I, mA');
          pl.fn(i, C.teal, n: 200);
          pl.dot(s['U'], s['I'] * 1e3, C.yellow, guides: true);
          tube(s, clamp01(s['I'] * 1e3 / top));
          vals(s, ['I', 'I_s']);
        },
      ),
    ],
  ),
  en(
    'vt.triode',
    Cat.tubes,
    Level.university,
    'Вакуумен триод|Vacuum triode',
    'Малко отрицателно напрежение на решетката управлява голям ток към анода.|A small negative grid voltage controls a large anode current.',
    'Решетката е отрицателна и не консумира ток; закон 3/2.|The grid is negative and draws no current; 3/2-power law.',
    limits: _tube,
    src: 'spangenberg',
    formula: r'I_a = K (μ U_g + U_a)^{3/2}',
    tags: 'лампов усилвател ECC83 12AX7 решетка усилване',
    demos: [
      sc(
        r'''
        U_g|напрежение на решетката|grid voltage|V|-1.5|-6|0
        U_a|анодно напрежение|anode voltage|V|250|200|400
        μ|коефициент на усилване|amplification factor||100|10|100
        K|первеанс (µA/V^1,5)|perveance (µA/V^1.5)||1.2|0.2|20|log
        R_a|аноден резистор|anode resistor|kΩ|100|10|470|log''',
        r'''
        #Аноден ток|Anode current|I_a = K (μ U_g + U_a)^{3/2}|При отрицателна скоба лампата е запушена.|If the bracket is negative the tube is cut off.
        I|аноден ток|anode current|A|=
        S|стръмност|transconductance|S|=
        k|усилване на стъпалото|stage gain||=''',
        fn: {
          'I': (v) => _tri(v, v['U_a'] * 1.0),
          'S': (v) => _trs(v),
          'k': (v) => _trs(v) == 0 ? 0 : v['μ'] * v['R_a'] / (v['R_a'] + v['μ'] / _trs(v)),
        },
        draw: (s) {
          final top = max(1e-3, s['K'] * 1e-3 * _p15(400)) * .7,
              pl = s.plot(const Rect.fromLTWH(190, 90, 192, 168), 0, 400, 0, top, x: 'U_a, V', y: 'I_a, mA');
          for (var g = 0; g < 6; g++) {
            pl.fn((u) => s['K'] * 1e-3 * _p15(-g * 1.0 * s['μ'] + u), C.dim, n: 160);
          }
          pl.fn((u) => _tri(s.v, u) * 1e3, C.teal, n: 160);
          pl.dot(s['U_a'], s['I'] * 1e3, C.yellow, guides: true);
          tube(s, clamp01(s['I'] * 1e3 / top), grids: [('G', s['I'] > 0 ? C.green : C.red)]);
          vals(s, ['I', 'S', 'k']);
        },
      ),
    ],
  ),
  for (final p in [false, true])
    en(
      p ? 'vt.pentode' : 'vt.tetrode',
      Cat.tubes,
      Level.advanced,
      p ? 'Пентод|Pentode' : 'Тетрод|Tetrode',
      p
          ? 'Трета решетка връща избитите от анода електрони. Токът вече почти не зависи от анодното напрежение.|A third grid returns electrons knocked out of the anode. The current then hardly depends on the anode voltage.'
          : 'Екранираща решетка отделя анода от управляващата. При ниско анодно напрежение избитите електрони отиват към нея и токът спада.|A screen grid shields the control grid from the anode. At low anode voltage, knocked-out electrons go to it and the current dips.',
      'Общият катоден ток се задава от първите две решетки; формата на прегъването е качествена.|The first two grids set the total cathode current; the shape of the knee is qualitative.',
      limits: _tube,
      src: 'spangenberg',
      formula: r'I_k = K (μ_2 U_{g1} + U_{g2})^{3/2}',
      tags: p ? 'супресорна решетка EL84 EF86 насищане' : 'екранна решетка динатронен ефект вторична емисия kink',
      demos: [
        sc(
          r'''
          U_1|напрежение на управляващата решетка|control-grid voltage|V|-7|-20|0
          U_2|напрежение на екранната решетка|screen voltage|V|250|100|300
          U_a|анодно напрежение|anode voltage|V|200|0|400
          μ|усилване до екранната решетка|grid-to-screen factor||19|5|40
          K|первеанс (µA/V^1,5)|perveance (µA/V^1.5)||38|1|200|log''',
          r'''
          #Катоден ток|Cathode current|I_k = K (μ U_1 + U_2)^{3/2}
          I_k|катоден ток|cathode current|A|=
          I_a|аноден ток|anode current|A|=
          I_g|ток на екранната решетка|screen current|A|I_k - I_a|При тетрода той нараства в областта на прегъването.|In a tetrode it rises in the kink region.''',
          fn: {'I_k': (v) => v['K'] * 1e-6 * _p15(v['μ'] * v['U_1'] + v['U_2']), 'I_a': (v) => _multi(v, v['U_a'] * 1.0, p)},
          draw: (s) {
            final top = max(1e-3, s['I_k'] * 1e3) * 1.15,
                pl = s.plot(const Rect.fromLTWH(194, 90, 188, 168), 0, 400, 0, top, x: 'U_a, V', y: 'I, mA');
            pl.fn((u) => _multi(s.v, u, p) * 1e3, C.teal, n: 240);
            pl.fn((u) => (s['I_k'] - _multi(s.v, u, p)) * 1e3, C.violet, n: 240);
            pl.dot(s['U_a'], s['I_a'] * 1e3, C.yellow, guides: true);
            tube(s, clamp01(s['I_a'] * 1e3 / top), grids: [('G1', C.green), ('G2', C.violet), if (p) ('G3', C.dim)]);
            vals(s, ['I_a', 'I_g']);
          },
        ),
      ],
    ),
  en(
    'vt.photocell',
    Cat.tubes,
    Level.university,
    'Вакуумна фотоклетка|Vacuum phototube',
    'Светлината избива електрони от катода. Всички се събират от анода и токът е пропорционален на светлината.|Light knocks electrons out of the cathode. The anode collects them all and the current is proportional to the light.',
    'Анодното напрежение е достатъчно за насищане.|The anode voltage is high enough for saturation.',
    src: 'up3:6 spangenberg',
    formula: r'I = η \frac{P λ e}{h c}',
    tags: 'фотоефект катод квантов добив насищане',
    demos: [
      sc(
        r'''
        P|светлинна мощност|optical power|mW|1|0.001|100|log
        λ|дължина на вълната|wavelength|nm|450|200|900
        W|отделителна работа|work function|eV|1.9|1.2|5
        η|квантов добив|quantum yield||0.1|0.001|0.4|log''',
        r'''
        E|енергия на фотона|photon energy|J|\frac{h c}{λ}
        λ_m|червена граница|threshold wavelength|m|\frac{h c}{W}
        #Ток над прага|Current above threshold|I = η \frac{P λ e}{h c}|При E < W няма ток, колкото и силна да е светлината.|If E < W no current flows, however strong the light.
        I|ток|current|A|=''',
        fn: {
          'I': (v) => v['λ'] > 6.62607015e-34 * 299792458 / v['W'] ? 0 : v['η'] * v['P'] * v['λ'] * 1.602176634e-19 / (6.62607015e-34 * 299792458),
        },
        draw: (s) {
          final on = s['I'] > 0, c = wavelengthColor((s['λ'] * 1e9).clamp(385.0, 740.0));
          s.poly([for (var a = 0; a <= 20; a++) Offset(250, 170) + Offset(cos(pi * (.5 + a / 20)), sin(pi * (.5 + a / 20))) * -70], C.orange, w: 5);
          s.line(const Offset(236, 110), const Offset(236, 230), C.steel, 4);
          for (var i = 0; i < 3; i++) {
            photon(s, Offset(60, 130 + 36.0 * i), Offset(304, 148 + 20.0 * i), c);
          }
          if (on) {
            for (var i = 0; i < 12; i++) {
              final k = (s.t + i / 12) % 1;
              s.circle(Offset(312 - 72 * k, 170 + (rnd(i) - .5) * 70), 2.6, C.teal, fill: true);
            }
          }
          s.mid(
            on ? tr('фотоефект', 'photoemission') : tr('енергията не стига', 'energy too low'),
            const Offset(200, 256),
            c: on ? C.green : C.red,
            bold: true,
          );
          vals(s, ['E', 'λ_m', 'I']);
        },
      ),
    ],
  ),
  en(
    'vt.pmt',
    Cat.tubes,
    Level.university,
    'Фотоумножител|Photomultiplier tube',
    'Един фотоелектрон избива няколко от първия динод, те – още повече от следващия. Така се брои дори един фотон.|One photoelectron knocks several out of the first dynode, they knock out more from the next. Even single photons can be counted.',
    'Всички диноди дават еднакво умножение δ.|All dynodes multiply by the same δ.',
    limits: _hv,
    src: 'krane',
    formula: r'G = δ^N,  δ = a U_d^k',
    tags: 'динод каскада единичен фотон сцинтилатор',
    demos: [
      sc(
        r'''
        U|общо напрежение|total voltage|V|1000|400|2000
        N|брой диноди|dynodes||10|4|14|int
        a|константа при нормировка към 1 V|constant normalised to 1 V||0.2|0.05|0.4
        k|показател|exponent||0.7|0.6|0.8
        q|квантов добив|quantum efficiency||0.25|0.01|0.45
        n|фотони за секунда|photons per second|1/s|1000|1|1e8|log''',
        r'''
        U_d|напрежение на стъпало|voltage per stage|V|\frac{U}{N + 1}
        δ|умножение на един динод|gain per dynode||a U_d^k|U_d е числовата стойност на напрежението във V, т.е. нормировка U_d/(1 V).|U_d is the numerical voltage in V, i.e. normalised as U_d/(1 V).
        G|общо усилване|total gain||δ^N
        I|среден аноден ток|mean anode current|A|q n G e''',
        draw: (s) {
          final n = min(s['N'].round(), 8), d = clamp01((s['δ'] - 1) / 6);
          Offset p(int i) => Offset(70 + 36.0 * i, i.isEven ? 210 : 126);
          for (var i = 1; i <= n; i++) {
            s.line(p(i) + const Offset(-12, 0), p(i) + const Offset(12, 0), C.steel, 5);
          }
          photon(s, const Offset(16, 140), const Offset(62, 206), C.violet);
          final k = (s.t * .35 % 1) * (n + 1), i = min(k.floor(), n - 1).toInt(), f = clamp01(k - i);
          final m = min(40, pow(1 + 5 * d, i * .6).ceil());
          for (var j = 0; j < m; j++) {
            final q = p(i + 1), o = i == 0 ? p(0) : p(i);
            s.circle(Offset.lerp(o, q, f)! + Offset((rnd(j) - .5) * 20, (rnd(j, 2) - .5) * 14), 2.4, C.teal, fill: true);
          }
          vals(s, ['δ', 'G', 'I']);
        },
      ),
    ],
  ),
  en(
    'vt.crt',
    Cat.tubes,
    Level.university,
    'Електроннолъчева тръба|Cathode-ray tube',
    'Електроните се ускоряват, минават между отклоняващи плочи и рисуват точка върху светещ екран.|Electrons are accelerated, pass between deflection plates and draw a spot on a glowing screen.',
    'Малки ъгли, хомогенно поле между плочите, нерелативистка скорост.|Small angles, uniform field between the plates, non-relativistic speed.',
    limits: _hv,
    src: 'up2:11 griff',
    formula: r'y = \frac{U_d l}{2 d U} (L + \frac{l}{2})',
    tags: 'осцилоскоп кинескоп електростатично отклонение фосфор',
    demos: [
      sc(
        r'''
        U|ускоряващо напрежение|accelerating voltage|V|2000|500|10000|log
        U_d|напрежение на плочите|plate voltage|V|40|-200|200
        l|дължина на плочите|plate length|cm|3|1|6
        d|разстояние между плочите|plate gap|cm|1|0.5|3
        L|разстояние до екрана|distance to screen|cm|20|5|40''',
        r'''
        v|скорост на електроните|electron speed|m/s|\sqrt{\frac{2 e U}{m_e}}
        y|отклонение на екрана|deflection on the screen|m|\frac{U_d l}{2 d U} (L + \frac{l}{2})
        k|чувствителност|sensitivity|m/V|\frac{l}{2 d U} (L + \frac{l}{2})''',
        draw: (s) {
          const y0 = 165.0;
          s.line(const Offset(340, 90), const Offset(340, 240), C.green, 4);
          s.line(const Offset(130, y0 - 24), const Offset(180, y0 - 24), C.steel, 4);
          s.line(const Offset(130, y0 + 24), const Offset(180, y0 + 24), C.steel, 4);
          s.rect(const Rect.fromLTRB(36, y0 - 12, 66, y0 + 12), C.steel, w: 2);
          final y = (-s['y'] * 900).clamp(-72.0, 72.0),
              pts = [
                const Offset(66, y0),
                const Offset(130, y0),
                for (var i = 1; i <= 8; i++) Offset(130 + 50.0 * i / 8, y0 + y * .12 * i * i / 64),
                Offset(340, y0 + y),
              ];
          s.poly(pts, C.teal, w: 2);
          s.glow(Offset(340, y0 + y), 16, C.green);
          vals(s, ['v', 'y', 'k']);
        },
      ),
    ],
  ),
  en(
    'vt.xray',
    Cat.tubes,
    Level.university,
    'Рентгенова тръба|X-ray tube',
    'Бързи електрони се удрят в анода. Спирането им дава непрекъснат спектър, а избитите вътрешни електрони – характеристични линии.|Fast electrons hit the anode. Braking gives a continuous spectrum and ejected inner electrons give characteristic lines.',
    'Непрекъснатият спектър е по Крамерс, без филтрация; линията Kα е по Мозли.|Continuous spectrum after Kramers, unfiltered; the Kα line follows Moseley.',
    limits: 'Само качествена виртуална демонстрация. Рентгеновото лъчение е опасно.|Qualitative virtual demonstration only. X-rays are hazardous.',
    src: 'up3:8 krane',
    formula: r'λ_{min} = \frac{h c}{e U}',
    tags: 'спирачно лъчение характеристично Мозли анод волфрам',
    demos: [
      sc(
        r'''
        U|анодно напрежение|anode voltage|kV|80|10|150
        I|ток през тръбата|tube current|mA|10|0.1|500|log
        Z|атомен номер на анода|anode atomic number||74|24|74|int''',
        r'''
        E_m|най-голяма енергия на фотона|maximum photon energy|J|e U
        λ_m|най-къса вълна|shortest wavelength|m|\frac{h c}{e U}
        E_α|линия Kα|Kα line|J|\frac{3}{4} · 13.6057 e (Z - 1)^2
        P|топлина в анода|heat in the anode|W|U I|Над 99 % от енергията става топлина.|More than 99 % of the energy becomes heat.''',
        draw: (s) {
          final u = s['U'] / 1e3,
              ka = s['E_α'] / 1.602176634e-16,
              pl = s.plot(const Rect.fromLTWH(50, 90, 330, 170), 0, 155, 0, 1.15, x: 'E, keV', y: tr('интензитет', 'intensity'));
          double f(double e) => (e < u ? (1 - e / u) * .8 : 0) + (u > ka * 1.15 ? .6 * exp(-sq((e - ka) / .8)) : 0);
          pl.fn(f, C.violet, n: 700);
          pl.vline(u, C.red);
          final e = (s.t * .15 % 1) * u;
          pl.dot(e, f(e), C.yellow);
          vals(s, ['E_m', 'E_α', 'P']);
        },
      ),
    ],
  ),
  en(
    'vt.magnetron',
    Cat.tubes,
    Level.advanced,
    'Магнетрон|Magnetron',
    'Електроните обикалят в кръстосани електрично и магнитно поле. Групират се в „спици“ и отдават енергия на резонаторите.|Electrons circle in crossed electric and magnetic fields. They bunch into “spokes” and feed the resonators.',
    'Условие на Хъл за запушване; генерацията изисква поле над критичното.|Hull cut-off condition; oscillation needs a field above critical.',
    limits: 'Концептуален модел. Реалният магнетрон и захранването му са смъртоносно опасни.|Conceptual model. A real magnetron and its supply are lethal.',
    src: 'pozar',
    formula: r'B_c = \frac{\sqrt{8 m_e U / e}}{b (1 - \frac{a^2}{b^2})}',
    tags: 'микровълнова печка радар кръстосани полета спици',
    demos: [
      sc(
        r'''
        U|анодно напрежение|anode voltage|kV|4|0.5|20|log
        B|магнитно поле|magnetic field|mT|150|10|400
        a|радиус на катода|cathode radius|mm|2|1|3
        b|радиус на анода|anode radius|mm|4.5|4|12''',
        r'''
        B_c|критично поле|critical field|T|\frac{\sqrt{\frac{8 m_e U}{e}}}{b (1 - \frac{a^2}{b^2})}
        k|отношение към критичното|ratio to critical||\frac{B}{B_c}|Под 1 електроните стигат направо до анода.|Below 1 electrons reach the anode directly.
        f_c|циклотронна честота|cyclotron frequency|Hz|\frac{e B}{2 π m_e}''',
        draw: (s) {
          const o = Offset(200, 175);
          final on = s['k'] > 1;
          s.circle(o, 74, C.steel, w: 2);
          for (var i = 0; i < 8; i++) {
            final q = o + Offset(cos(i * pi / 4), sin(i * pi / 4)) * 90;
            s.circle(q, 12, i.isEven == (s.t * 3 % 2 < 1) && on ? C.orange : C.dim, w: 3);
          }
          s.circle(o, 14, C.orange, fill: true);
          for (var i = 0; i < 80; i++) {
            final r = rnd(i, 1), sp = i % 4;
            final a = on ? sp * pi / 2 + s.t * 1.2 - r * .7 + (rnd(i, 2) - .5) * (.9 - .6 * r) : 2 * pi * rnd(i, 2);
            final rr = on ? 18 + 50 * r : 16 + 58 * ((r + s.t) % 1);
            s.circle(o + Offset(cos(a), sin(a)) * rr, 2, C.teal, fill: true);
          }
          s.text(
            on ? tr('въртящ се облак', 'rotating cloud') : tr('ток направо към анода', 'direct anode current'),
            const Offset(390, 14),
            align: 1,
            c: on ? C.green : C.red,
            bold: true,
          );
          vals(s, ['B_c', 'k', 'f_c']);
        },
      ),
    ],
  ),
  en(
    'vt.klystron',
    Cat.tubes,
    Level.advanced,
    'Отражателен клистрон|Reflex klystron',
    'Резонаторът променя скоростта на електроните, отражателят ги връща. Бързите отиват по-далеч и пристигат заедно с бавните – на групи.|A cavity varies the electrons’ speed and a repeller returns them. Fast ones go farther and arrive with slow ones, in bunches.',
    'Хомогенно спиращо поле; връщането е в средата на полупериод (n + ¾).|Uniform retarding field; the return falls at (n + ¾) cycles.',
    limits: _hv,
    src: 'pozar',
    formula: r't = \frac{2 m_e v L}{e (U + U_r)} = \frac{n + 3/4}{f}',
    tags: 'групиране модулация по скорост СВЧ отражател режим',
    demos: [
      sc(
        r'''
        U|напрежение на лъча|beam voltage|V|300|100|1000
        U_r|напрежение на отражателя|repeller voltage|V|150|20|600
        L|разстояние до отражателя|repeller distance|mm|4|1|10
        n|номер на режима|mode number||3|1|7|int''',
        r'''
        v|скорост на електроните|electron speed|m/s|\sqrt{\frac{2 e U}{m_e}}
        t|време за връщане|return time|s|\frac{2 m_e v L}{e (U + U_r)}
        f|честота за този режим|frequency for this mode|Hz|\frac{n + 0.75}{t}''',
        draw: (s) {
          final pl = s.plot(const Rect.fromLTWH(56, 90, 320, 170), 0, 3, 0, 1.4, x: 't / T', y: 'x');
          for (var i = 0; i < 14; i++) {
            final t0 = i / 14, v = 1 + .22 * sin(2 * pi * t0), t = 1.75 * v;
            pl.pts([
              for (var k = 0; k <= 24; k++) (t0 + t * k / 24, 4 * v * v * (k / 24) * (1 - k / 24) * .9),
            ], Color.lerp(C.blue, C.orange, (v - .78) / .44)!);
          }
          s.text(tr('кривите се сгъстяват – група', 'curves converge – a bunch'), const Offset(390, 14), align: 1, c: C.green, size: 11);
          vals(s, ['v', 't', 'f']);
        },
      ),
    ],
  ),
  en(
    'vt.mercuryarc',
    Cat.tubes,
    Level.university,
    'Живачен изправител|Mercury-arc rectifier',
    'Дъга в живачни пари провежда само от анода към живачния катод. Исторически уред за големи токове.|An arc in mercury vapour conducts only from the anode to the mercury cathode. A historic device for large currents.',
    'Двуполупериодна схема, активен товар; падът в дъгата е почти постоянен.|Full-wave circuit, resistive load; the arc drop is nearly constant.',
    limits: 'Живакът е отровен. Само виртуална демонстрация.|Mercury is toxic. Virtual demonstration only.',
    src: 'spangenberg mohan',
    formula: r'U_d ≈ \frac{2 \sqrt{2}}{π} U - U_B',
    tags: 'дъгов разряд трамвай подстанция исторически игнитрон',
    demos: [
      sc(
        r'''
        U|фазово напрежение|phase voltage|V|220|50|1000|log
        U_B|пад в дъгата|arc drop|V|20|12|35
        R|товар|load|Ω|2|0.1|100|log''',
        r'''
        U_d|средно напрежение (приближение)|mean voltage (approximation)|V|\frac{2 \sqrt{2}}{π} U - U_B
        I|среден ток|mean current|A|\frac{U_d}{R}
        P|топлина в дъгата|heat in the arc|W|U_B I
        η|КПД по напрежение|voltage efficiency||\frac{U_d}{U_d + U_B}''',
        draw: (s) {
          const o = Offset(110, 170);
          final a = sin(2 * s.t), l = a > 0;
          s.poly([for (var i = 0; i <= 40; i++) o + Offset(56 * cos(i * pi / 20), 66 * sin(i * pi / 20))], C.line, w: 2);
          s.rect(Rect.fromCenter(center: o + const Offset(0, 54), width: 50, height: 10), C.steel, fill: true, round: 4);
          for (final k in [-1.0, 1.0]) {
            final q = o + Offset(48 * k, -30);
            s.line(q, q + Offset(14 * k, -26), C.steel, 5);
            if (l == (k < 0)) {
              s.poly(
                [for (var i = 0; i <= 10; i++) Offset.lerp(q, o + const Offset(0, 48), i / 10)! + Offset(4 * sin(i * 2 + s.t * 20), 0)],
                C.violet,
                w: 4,
              );
              s.glow(o, 50, C.violet);
            }
          }
          final pl = s.plot(const Rect.fromLTWH(210, 110, 170, 140), 0, 2 * pi, 0, s['U'] * 1.5, x: 'ωt', y: 'u, V');
          pl.fn((x) => max(0, s['U'] * sqrt(2) * sin(x).abs() - s['U_B']), C.orange, n: 240);
          pl.dot(2 * s.t % (2 * pi), max(0, s['U'] * sqrt(2) * a.abs() - s['U_B']), C.yellow);
          vals(s, ['U_d', 'I', 'P']);
        },
      ),
    ],
  ),
  en(
    'vt.gasreg',
    Cat.tubes,
    Level.university,
    'Газоразряден стабилитрон|Gas-discharge regulator tube',
    'След запалване тлеещият разряд държи почти постоянно напрежение, докато токът се мени в определени граници.|Once lit, the glow discharge holds a nearly constant voltage while the current varies within limits.',
    'Захранването трябва да надвишава напрежението на запалване, а токът да е в границите.|The supply must exceed the striking voltage and the current must stay within limits.',
    limits: _hv,
    src: 'spangenberg',
    formula: r'I = \frac{U - U_m}{R} - \frac{U_m}{R_L}',
    tags: '0A2 0B2 тлеещ разряд опорно напрежение запалване',
    demos: [
      sc(
        r'''
        U|захранване|supply|V|250|100|400
        U_s|напрежение на запалване|striking voltage|V|180|155|200
        U_m|напрежение на горене|maintaining voltage|V|150|70|150
        R|баластен резистор|ballast resistor|kΩ|4|1|50|log
        R_L|товар|load|kΩ|15|5|1000|log''',
        r'''
        U_0|напрежение преди запалване|voltage before striking|V|U \frac{R_L}{R + R_L}|Трябва да надмине напрежението на запалване.|It must exceed the striking voltage.
        I_L|ток на товара|load current|A|\frac{U_m}{R_L}
        I|ток през лампата|tube current|A|\frac{U - U_m}{R} - I_L|За 0A2 е добре да е между 5 и 30 mA.|For an 0A2 it should lie between 5 and 30 mA.''',
        draw: (s) {
          final on = s['U_0'] > s['U_s'] && s['I'] > 0;
          tube(s, on ? .8 : 0, gas: on, o: const Offset(90, 180));
          final pl = s.plot(
            const Rect.fromLTWH(196, 100, 186, 156),
            0,
            400,
            0,
            220,
            x: tr('U захр., V', 'supply U, V'),
            y: tr('изход, V', 'output, V'),
          );
          final k = s['R_L'] / (s['R'] + s['R_L']);
          double f(double u) => u * k > s['U_s'] ? s['U_m'] : min(u * k, 215);
          pl.fn(f, C.teal, n: 400);
          pl.dot(s['U'], f(s['U']), C.yellow, guides: true);
          s.text(
            on ? tr('свети и стабилизира', 'lit, regulating') : tr('не е запалена', 'not lit'),
            const Offset(390, 14),
            align: 1,
            c: on ? C.green : C.red,
            bold: true,
          );
          vals(s, ['U_0', 'I_L', 'I']);
        },
      ),
    ],
  ),
  en(
    'vt.magiceye',
    Cat.tubes,
    Level.school,
    'Магическо око|Magic eye tube',
    'Светещ екран с тъмен сектор. Колкото по-силен е сигналът, толкова по-малък е секторът.|A glowing screen with a dark sector. The stronger the signal, the smaller the sector.',
    'Линейно приближение до пълното затваряне.|Linear approximation up to full closure.',
    limits: _data,
    src: 'spangenberg',
    formula: r'γ = γ_0 (1 - \frac{¦U_g¦}{U_z})',
    tags: 'EM34 индикатор за настройка радио зелен сектор',
    demos: [
      sc(
        r'''
        U_g|напрежение на решетката (по модул)|grid voltage (magnitude)|V|4|0|20
        U_z|напрежение за затваряне|closing voltage|V|8|4|20
        γ_0|отворен сектор|open sector|°|100|60|150''',
        r'''
        #Ъгъл на тъмния сектор|Shadow angle|γ = γ_0 (1 - \frac{U_g}{U_z})|След U_z секторът остава затворен.|Beyond U_z it stays closed.
        γ|тъмен сектор|dark sector|°|=''',
        fn: {'γ': (v) => max(0, v['γ_0'] * (1 - v['U_g'] / v['U_z']))},
        draw: (s) {
          const o = Offset(200, 165);
          final g = clamp01(1 - s['U_g'] * (.9 + .1 * sin(3 * s.t)) / s['U_z']) * s['γ_0'];
          s.glow(o, 110, C.green);
          for (var i = 0; i < 180; i++) {
            final a = 2 * pi * i / 180;
            if ((a - pi / 2).abs() < g / 2) continue;
            s.line(o + Offset(cos(a), sin(a)) * 22, o + Offset(cos(a), sin(a)) * 80, C.green, 3.2);
          }
          s.circle(o, 22, C.bg2, fill: true);
          s.circle(o, 80, C.steel, w: 2);
          vals(s, ['γ']);
        },
      ),
    ],
  ),
  en(
    'vt.neon',
    Cat.tubes,
    Level.school,
    'Неонова лампа|Neon lamp',
    'Газът започва да свети при едно напрежение и изгасва при по-ниско. С резистор и кондензатор мига сама.|The gas lights at one voltage and goes out at a lower one. With a resistor and capacitor it flashes by itself.',
    'Напреженията на запалване и горене са различни; около 90 V е само пример и зависи от лампата, светлината и възрастта.|Striking and maintaining voltages differ; about 90 V is only an example and depends on the lamp, light and age.',
    limits: _hv,
    src: 'spangenberg aoe',
    formula: r'T = R C \ln \frac{U - U_2}{U - U_1}',
    tags: 'NE-2 тлеещ разряд запалване релаксационен генератор индикатор',
    demos: [
      sc(
        r'''
        U|захранване|supply|V|150|50|300
        U_1|напрежение на запалване|striking voltage|V|90|65|135
        U_2|напрежение на изгасване|extinction voltage|V|55|45|60
        R|резистор|resistor|MΩ|1|0.1|10|log
        C|кондензатор|capacitor|µF|0.47|0.01|10|log''',
        r'''
        #Период на мигане|Flashing period|T = R C \ln \frac{U - U_2}{U - U_1}|Само ако захранването е над напрежението на запалване.|Only if the supply exceeds the striking voltage.
        T|период (0 – не мига)|period (0 – no flashing)|s|=
        W|енергия на едно проблясване|energy per flash|J|\frac{C (U_1^2 - U_2^2)}{2}''',
        fn: {'T': (v) => v['U'] > v['U_1'] ? v['R'] * v['C'] * log((v['U'] - v['U_2']) / (v['U'] - v['U_1'])) : 0},
        draw: (s) {
          final on = s['T'] > 0, x = s.t * .5 % 4, k = on ? log((s['U'] - s['U_2']) / (s['U'] - s['U_1'])) : 1;
          double v(double x) => on ? s['U'] - (s['U'] - s['U_2']) * exp(-k * (x % 1)) : s['U'] * (1 - exp(-3 * x));
          final pl = s.plot(const Rect.fromLTWH(60, 130, 320, 130), 0, 4, 0, max(s['U'], s['U_1']) * 1.1, x: 't / T', y: 'U, V');
          pl.fn(v, C.teal, n: 600);
          pl.hline(s['U_1'], C.orange);
          pl.hline(s['U_2'], C.dim);
          pl.dot(x, v(x), C.yellow);
          s.circle(const Offset(320, 70), 24, C.line, w: 2);
          s.line(const Offset(312, 56), const Offset(312, 90), C.steel, 3);
          s.line(const Offset(328, 56), const Offset(328, 90), C.steel, 3);
          if (on && x % 1 < .12) s.glow(const Offset(320, 72), 40, C.orange);
          vals(s, ['T', 'W']);
        },
      ),
    ],
  ),
  en(
    'vt.vfd',
    Cat.tubes,
    Level.university,
    'Вакуумен флуоресцентен дисплей (VFD)|Vacuum fluorescent display (VFD)',
    'Електрони от топли жички удрят сегменти с луминофор. Решетката избира цифрата, анодите – сегментите.|Electrons from warm filaments strike phosphor segments. The grid selects the digit, the anodes select segments.',
    'Мултиплексиране: всяка цифра свети 1/N от времето.|Multiplexing: each digit is lit 1/N of the time.',
    limits: _data,
    src: 'aoe:12',
    formula: r'D = \frac{1 - b}{N}',
    tags: 'луминофор зелен дисплей касов апарат решетка мултиплекс',
    demos: [
      sc(
        r'''
        N|брой цифри|digits||4|1|12|int
        f|опресняване|refresh rate|Hz|100|20|500|log
        b|дял за изгасяне между цифрите|blanking fraction||0.1|0|0.5
        I|върхов ток на цифра|peak current per digit|mA|5|0.5|20
        U|анодно напрежение|anode voltage|V|30|12|60''',
        r'''
        D|дял на светене на цифра|digit duty||\frac{1 - b}{N}
        t|време за една цифра|time per digit|s|\frac{1 - b}{N f}
        P|средна мощност на анодите|mean anode power|W|U I (1 - b)''',
        draw: (s) {
          final n = min(s['N'].round(), 6), w = 46.0, x0 = 200 - n * w / 2, a = (s.t * 3).floor() % n;
          s.rect(Rect.fromLTRB(x0 - 14, 104, x0 + n * w + 8, 214), C.line, w: 2, round: 6);
          for (var i = 0; i < n; i++) {
            final r = Rect.fromLTWH(x0 + w * i + 4, 126, 26, 60), on = i == a;
            seg7(s, r, i + 1, on ? const Color(0xFF6CFFD0) : const Color(0xFF2B7F6B), w: 5);
            if (on) s.glow(r.center, 40, const Color(0xFF6CFFD0));
            s.mid('G${i + 1}', Offset(r.center.dx, 204), size: 10, c: on ? C.yellow : C.dim);
          }
          s.mid(tr('забавено, за да се вижда смяната', 'slowed down to show the scan'), const Offset(200, 240), size: 11, c: C.dim);
          vals(s, ['D', 't', 'P']);
        },
      ),
    ],
  ),
  en(
    'vt.nixie',
    Cat.tubes,
    Level.school,
    'Nixie лампа|Nixie tube',
    'Десет катода с форма на цифри в неонов газ. Свети газът около катода, който е свързан към минус.|Ten cathodes shaped like digits in neon gas. The gas glows around the cathode connected to negative.',
    'Анодният резистор ограничава тока; захранването е над напрежението на запалване.|The anode resistor limits the current; the supply exceeds the striking voltage.',
    limits: _hv,
    src: 'spangenberg',
    formula: r'R = \frac{U - U_m}{I}',
    tags: 'цифрова лампа часовник тлеещ разряд катод ИН-14',
    demos: [
      sc(
        r'''
        n|цифра|digit||7|0|9|int
        U|захранване|supply|V|180|170|250
        U_m|напрежение на горене|maintaining voltage|V|140|120|150
        I|нужен ток|required current|mA|2.5|0.5|6''',
        r'''
        R|аноден резистор|anode resistor|Ω|\frac{U - U_m}{I}
        P|мощност в резистора|resistor power|W|(U - U_m) I
        P_L|мощност в лампата|tube power|W|U_m I''',
        draw: (s) {
          const o = Offset(200, 160);
          s.rect(Rect.fromCenter(center: o, width: 96, height: 150), C.line, w: 2, round: 40);
          for (var d = 0; d < 10; d++) {
            if (d != s['n'].round()) s.mid('$d', o, size: 76, c: C.dim.withValues(alpha: .06));
          }
          s.glow(o, 74, const Color(0xFFFF7A2F));
          s.mid('${s['n'].round()}', o, size: 78, c: Color.lerp(const Color(0xFFFF9A4F), const Color(0xFFFF6A1F), .5 + .5 * sin(9 * s.t))!);
          vals(s, ['R', 'P', 'P_L']);
        },
      ),
    ],
  ),
  en(
    'vt.numitron',
    Cat.tubes,
    Level.school,
    'Numitron|Numitron',
    'Цифра от седем нажежени жички. Работи с ниско напрежение, но реагира по-бавно от светодиод.|A digit made of seven glowing filaments. It runs at low voltage but responds more slowly than an LED.',
    'Топлината се отдава главно чрез излъчване; съпротивлението расте с температурата.|Heat leaves mainly by radiation; resistance rises with temperature.',
    limits: _data,
    src: 'up2:9 up3:6',
    formula: r'T = (\frac{U I}{ε σ A})^{1/4}',
    tags: 'нажежаема жичка седемсегментен индикатор инкандесцентен',
    demos: [
      sc(
        r'''
        n|цифра|digit||4|0|9|int
        U|напрежение|voltage|V|4.5|1|5.5
        R|съпротивление на топла жичка|hot filament resistance|Ω|220|50|500
        A|площ на жичката|filament area|mm²|1.2|0.3|5
        ε|излъчвателна способност|emissivity||0.35|0.2|0.6''',
        r'''
        I|ток на сегмент|segment current|A|\frac{U}{R}
        P|мощност на сегмент|segment power|W|\frac{U^2}{R}
        T|температура|temperature|K|\root{4}{\frac{P}{ε σ A}}''',
        draw: (s) {
          final k = clamp01((s['T'] - 750) / 900), c = Color.lerp(const Color(0xFF7A2A10), const Color(0xFFFFD080), k)!;
          final r = Rect.fromCenter(center: const Offset(200, 165), width: 62, height: 124);
          if (k > 0) s.glow(r.center, 100 * k, const Color(0xFFFF9A3F));
          seg7(s, r, s['n'].round(), c, w: 5, off: C.line);
          vals(s, ['I', 'P', 'T']);
        },
      ),
    ],
  ),
  en(
    'vt.dekatron',
    Cat.tubes,
    Level.university,
    'Dekatron|Dekatron',
    'Светещата точка прескача от катод на катод при всеки импулс. Десет импулса правят една обиколка.|The glowing spot jumps from cathode to cathode with each pulse. Ten pulses make one turn.',
    'Два водещи електрода определят посоката.|Two guide electrodes set the direction.',
    limits: _data,
    src: 'spangenberg',
    formula: r'n = N mod 10',
    tags: 'броячна лампа десетичен брояч газов разряд',
    demos: [
      sc(
        r'''
        f|входна честота|input frequency|Hz|2|0.2|20000|log
        k|брой свързани лампи|cascaded tubes||3|1|6|int''',
        r'''
        f_o|честота на преноса|carry frequency|Hz|\frac{f}{10}
        N|най-голямо число|largest count||10^k - 1
        T|време до запълване|time to fill|s|\frac{10^k}{f}''',
        draw: (s) {
          const o = Offset(200, 165);
          final x = s.t * min(s['f'], 6), n = x.floor() % 10, g = ((x % 1) * 3).floor();
          s.circle(o, 80, C.line, w: 2);
          for (var i = 0; i < 30; i++) {
            final a = -pi / 2 + i * pi / 15, on = i == (n * 3 + g) % 30, q = o + Offset(cos(a), sin(a)) * 62;
            s.circle(q, i % 3 == 0 ? 5 : 3, on ? const Color(0xFFFF7A2F) : C.dim.withValues(alpha: .4), fill: true);
            if (on) s.glow(q, 18, const Color(0xFFFF7A2F));
            if (i % 3 == 0) s.mid('${i ~/ 3}', o + Offset(cos(a), sin(a)) * 94, size: 11, c: i ~/ 3 == n ? C.yellow : C.dim);
          }
          s.mid('$n', o, size: 30, c: C.orange, bold: true);
          vals(s, ['f_o', 'N', 'T']);
        },
      ),
    ],
  ),
  en(
    'vt.plasma',
    Cat.tubes,
    Level.university,
    'Плазмен дисплей|Plasma display',
    'Във всяка клетка малък разряд дава ултравиолет, а луминофорът го превръща в цвят. Яркостта се задава с броя импулси.|In each cell a small discharge gives ultraviolet and phosphor turns it into colour. Brightness is set by the number of pulses.',
    'Кадърът се дели на 8 подкадъра с тежести 1, 2, 4 … 128.|The frame is divided into 8 subfields weighted 1, 2, 4 … 128.',
    limits: 'Концептуален модел на адресирането.|Conceptual addressing model.',
    src: 'chen',
    formula: r'L = ∑ b_i 2^i',
    tags: 'PDP подкадри луминофор ксенон газова клетка',
    demos: [
      sc(
        r'''
        n|ниво на яркост|brightness level||170|0|255|int
        f|кадри за секунда|frames per second|Hz|60|24|100
        m|импулси на единица яркост|pulses per brightness unit||4|1|10|int''',
        r'''
        k|дял от пълната яркост|fraction of full brightness||\frac{n}{255}
        N|светлинни импулси за секунда|light pulses per second|1/s|n m f''',
        draw: (s) {
          final n = s['n'].round();
          var x = 40.0;
          final t = s.t * .25 % 1;
          for (var i = 0; i < 8; i++) {
            final w = 10 + 240 * (1 << i) / 255, on = n >> i & 1 == 1;
            s.rect(Rect.fromLTWH(x, 190, w - 2, 34), on ? C.violet : C.bg2, fill: true);
            s.rect(Rect.fromLTWH(x, 190, w - 2, 34), C.line);
            if (w > 14 || i < 4) s.mid('${1 << i}', Offset(x + w / 2, 238), size: 9, c: C.dim);
            x += w;
          }
          final q = 40 + 320 * t;
          s.line(Offset(q, 184), Offset(q, 230), C.yellow, 2);
          final l = Color.lerp(C.bg2, C.orange, n / 255)!;
          s.rect(const Rect.fromLTRB(160, 84, 240, 156), l, fill: true, round: 8);
          s.rect(const Rect.fromLTRB(160, 84, 240, 156), C.steel, w: 2, round: 8);
          s.glow(const Offset(200, 120), 70 * n / 255, C.orange);
          vals(s, ['k', 'N']);
        },
      ),
    ],
  ),
  en(
    'vt.microled',
    Cat.tubes,
    Level.university,
    'Micro-LED дисплей|Micro-LED display',
    'Всеки пиксел е от миниатюрни светодиоди. Яркостта се задава с ток и широчина на импулса.|Each pixel is made of tiny LEDs. Brightness is set by current and pulse width.',
    'При пасивна матрица редовете се сменят и върховият ток расте с броя им.|In a passive matrix rows take turns and the peak current grows with their number.',
    src: 'sze',
    formula: r'I_p = I_{avg} N',
    tags: 'uLED матрица ШИМ пиксел активна пасивна',
    demos: [
      sc(
        r'''
        N|редове в матрицата|matrix rows||16|1|64|int
        I|среден ток на светодиод|mean LED current|µA|5|0.1|100|log
        d|ШИМ запълване|PWM duty||0.5|0.01|1
        a|страна на светодиода|LED side|µm|20|3|100|log''',
        r'''
        I_p|върхов ток при пасивна матрица|peak current, passive matrix|A|\frac{I N}{d}
        j|върхова плътност на тока|peak current density|A/m²|\frac{I_p}{a^2}|При голяма плътност КПД спада.|Efficiency drops at high density.
        I_a|ток при активна матрица|current, active matrix|A|\frac{I}{d}''',
        draw: (s) {
          final row = (s.t * 5).floor() % 8;
          for (var y = 0; y < 8; y++) {
            for (var x = 0; x < 12; x++) {
              final h = sin(x * .55 + s.t) * 2.6 + 3.5, lit = (y - h).abs() < 1.1, c = [C.red, C.green, C.blue][x % 3];
              s.rect(
                Rect.fromLTWH(100 + 17.0 * x, 100 + 17.0 * y, 13, 13),
                lit ? c.withValues(alpha: y == row ? 1 : .35 + .4 * s['d']) : C.bg2,
                fill: true,
                round: 2,
              );
            }
          }
          s.poly([Offset(84, 100 + 17.0 * row + 2), Offset(94, 100 + 17.0 * row + 7), Offset(84, 100 + 17.0 * row + 12)], C.yellow, w: 2);
          vals(s, ['I_p', 'j', 'I_a']);
        },
      ),
    ],
  ),
  en(
    'vt.flipdisc',
    Cat.tubes,
    Level.school,
    'Дисплей с обръщащи се плочки|Flip-disc display',
    'Къс токов импулс обръща магнитна плочка. Тя остава така без ток.|A short current pulse flips a magnetic disc. It stays there with no current.',
    'Две устойчиви положения; енергия се харчи само при промяна.|Two stable positions; energy is used only on change.',
    limits: _data,
    src: 'fraden',
    formula: r'W = \frac{U^2}{R} t',
    tags: 'flip-dot бистабилен табло автобус без захранване',
    demos: [
      sc(
        r'''
        U|напрежение на импулса|pulse voltage|V|24|5|40
        R|съпротивление на бобината|coil resistance|Ω|40|10|200
        t|продължителност|duration|ms|0.5|0.1|5|log
        n|плочки, които се сменят|discs changed||120|1|5000|log
        T|интервал между промените|interval between changes|s|10|0.5|3600|log''',
        r'''
        W|енергия за една плочка|energy per disc|J|\frac{U^2}{R} t
        P|средна мощност|mean power|W|\frac{n W}{T}''',
        draw: (s) {
          for (var y = 0; y < 5; y++) {
            for (var x = 0; x < 9; x++) {
              final p = s.t * .5 - (x + y) * .06, st = p.floor().isEven, k = clamp01((p - p.floor()) * 5), a = cos(pi * k), front = (a >= 0) != st;
              final o = Offset(88 + 28.0 * x, 110 + 28.0 * y), h = 11 * a.abs();
              s.poly([for (var i = 0; i <= 20; i++) o + Offset(11 * cos(i * pi / 10), h * sin(i * pi / 10))], front ? C.yellow : C.dim, w: 3);
              if (h > 3) s.circle(o, h * .8, front ? C.yellow : const Color(0xFF20262E), fill: true);
            }
          }
          vals(s, ['W', 'P']);
        },
      ),
    ],
  ),
  en(
    'ps.fuelcell',
    Cat.supply,
    Level.university,
    'Горивен елемент|Fuel cell',
    'Водород и кислород се свързват във вода и дават ток. Напрежението пада, когато токът расте.|Hydrogen and oxygen combine into water and deliver current. The voltage falls as current rises.',
    'Поляризационна крива: активационни, омични и концентрационни загуби.|Polarisation curve: activation, ohmic and concentration losses.',
    limits: _data,
    src: 'larminie ch:17',
    formula: r'U = E - A \ln \frac{i}{i_0} - i r + B \ln (1 - \frac{i}{i_L})',
    tags: 'PEM водород кислород мембрана поляризационна крива',
    demos: [
      sc(
        r'''
        i|плътност на тока|current density|A/cm²|0.6|0.01|1.4
        A|константа на Тафел|Tafel constant|V|0.06|0.03|0.1
        j|обменен ток|exchange current density|mA/cm²|0.04|0.001|1|log
        r|специфично съпротивление|area resistance|Ω·cm²|0.15|0.02|0.4
        L|граничен ток|limiting current density|A/cm²|1.5|1.45|2.5
        S|площ на клетката|cell area|cm²|100|1|1000|log
        n|брой клетки|cells||40|1|400|log''',
        r'''
        U|напрежение на клетка|cell voltage|V|1.2 - A \ln(\frac{i}{j}) - i r + 0.05 \ln(1 - \frac{i}{L})
        P|мощност на батерията|stack power|W|n U i S
        η|КПД спрямо горната топлина на изгаряне|efficiency (higher heating value)||\frac{U}{1.48}
        m|теоретичен разход при зададения ток|theoretical consumption at requested current|kg/s|\frac{n i S}{2 e N_A} · 0.002016''',
        domains: {
          'U': DomainRule(
            const Tx(
              'Извън областта на генераторния режим: необходимо е 0 < i < L и положително клетъчно напрежение.',
              'Outside generator operation: 0 < i < L and positive cell voltage are required.',
            ),
            (v, u) => v['i'] > 0 && v['i'] < v['L'] && !(u <= 0),
          ),
          'P': DomainRule(
            const Tx('Мощност на генератор няма при тази работна точка.', 'No valid generator power at this operating point.'),
            (v, _) => v['U'].isFinite && v['U'] > 0,
          ),
          'η': DomainRule(
            const Tx('КПД на генератора няма извън генераторния режим.', 'Generator efficiency is undefined outside generator operation.'),
            (v, _) => v['U'].isFinite && v['U'] > 0,
          ),
        },
        x: 'i',
        y: 'U',
      ),
    ],
  ),
  en(
    'ps.teg',
    Cat.supply,
    Level.university,
    'Термоелектричен генератор|Thermoelectric generator',
    'Температурната разлика създава напрежение. Мощността е най-голяма, когато товарът е равен на вътрешното съпротивление.|A temperature difference creates voltage. Power is greatest when the load equals the internal resistance.',
    'Постоянни α, r и K; ΔT е върху самите елементи.|Constant α, r and K; ΔT is across the elements themselves.',
    src: 'kittel',
    formula: r'P = \frac{(α ΔT)^2 R}{(R + r)^2}',
    tags: 'Зеебек отпадна топлина TEG модул съгласуване',
    demos: [
      sc(
        r'''
        α|коефициент на модула|module coefficient|V/K|0.05|0.005|0.1
        T_h|гореща страна|hot side|K|423|350|573
        T_c|студена страна|cold side|K|323|273|345
        r|вътрешно съпротивление|internal resistance|Ω|2|0.2|20|log
        R|товар|load|Ω|2|0.1|100|log
        K|топлопроводимост на модула|module thermal conductance|W/K|0.5|0.1|3''',
        r'''
        U_0|напрежение на празен ход|open-circuit voltage|V|α (T_h - T_c)
        I|ток|current|A|\frac{U_0}{R + r}
        P|полезна мощност|output power|W|I^2 R
        Q|топлина от горещата страна|heat from the hot side|W|α T_h I + K (T_h - T_c) - \frac{I^2 r}{2}
        η|КПД|efficiency||\frac{P}{Q}''',
        x: 'R',
        y: 'P',
      ),
    ],
  ),
  en(
    'ps.vandegraaff',
    Cat.supply,
    Level.university,
    'Генератор на Ван де Грааф|Van de Graaff generator',
    'Движеща се лента носи заряд към голяма сфера. Напрежението расте, докато утечката или искрата го спре.|A moving belt carries charge to a large sphere. The voltage rises until leakage or a spark stops it.',
    'Уединена сфера; постоянно съпротивление на утечка.|Isolated sphere; constant leakage resistance.',
    limits: _hv,
    src: 'up2:8 griff',
    formula: r'U = \frac{Q}{4 π ε_0 r},  I = σ b v',
    tags: 'електростатика лента сфера високо напрежение искра',
    demos: [
      sc(
        r'''
        r|радиус на сферата|sphere radius|cm|15|5|100
        σ|заряд върху лентата|belt charge density|µC/m²|10|1|26
        b|ширина на лентата|belt width|cm|5|1|50
        v|скорост на лентата|belt speed|m/s|5|0.5|30
        R|съпротивление на утечка|leakage resistance|GΩ|100|1|10000|log''',
        r'''
        C|капацитет на сферата|sphere capacitance|F|4 π ε_0 r
        I|ток на лентата|belt current|A|σ b v
        U_m|граница на пробив (3 MV/m)|breakdown limit (3 MV/m)|V|3000000 r
        U_R|граница от утечката|leakage limit|V|I R
        τ|времеконстанта|time constant|s|R C''',
        draw: (s) {
          final lim = min(s['U_m'], s['U_R']), t0 = s['U_R'] > s['U_m'] ? -s['τ'] * log(1 - s['U_m'] / s['U_R']) : 4 * s['τ'], x = s.t * .22 % 1;
          final u = s['U_R'] * (1 - exp(-x * t0 / s['τ'])), k = clamp01(u / lim);
          const o = Offset(120, 116);
          s.circle(o, 40, C.steel, w: 3);
          s.glow(o, 20 + 50 * k, C.violet);
          s.line(const Offset(110, 120), const Offset(110, 236), C.orange, 3);
          s.line(const Offset(130, 120), const Offset(130, 236), C.dim, 3);
          s.circle(const Offset(120, 240), 11, C.steel, w: 3);
          for (var i = 0; i < 6; i++) {
            s.mid('+', Offset(110, 232 - 112 * ((s.t * .6 + i / 6) % 1)), size: 13, c: C.red);
          }
          for (var i = 0; i < 16 * k; i++) {
            s.mid('+', o + Offset(cos(i * pi / 8), sin(i * pi / 8)) * 48, size: 12, c: C.red);
          }
          if (s['U_R'] > s['U_m'] && x > .96) {
            s.poly([for (var i = 0; i <= 8; i++) Offset(162 + 9.0 * i, 116 + 12 * (rnd(i + (s.t * 30).floor()) - .5))], C.violet, w: 3);
          }
          final pl = s.plot(const Rect.fromLTWH(240, 110, 142, 140), 0, 1, 0, lim * 1.15 / 1e3, x: 't / t₁', y: 'U, kV');
          pl.fn((x) => s['U_R'] * (1 - exp(-x * t0 / s['τ'])) / 1e3, C.teal);
          pl.dot(x, u / 1e3, C.yellow);
          vals(s, ['I', 'U_m', 'U_R']);
        },
      ),
    ],
  ),
  for (final i in [false, true])
    en(
      i ? 'ps.vccs' : 'ps.vcvs',
      Cat.supply,
      Level.university,
      i ? 'Управляем източник на ток|Voltage-controlled current source' : 'Управляем източник на напрежение|Voltage-controlled voltage source',
      i
          ? 'Токът на изхода се задава от входното напрежение и не зависи от товара. Така се описва транзистор с g_m.|The output current is set by the input voltage and does not depend on the load. This is how a transistor with g_m is described.'
          : 'Изходното напрежение е k пъти входното и не зависи от товара. Така се описва идеален усилвател.|The output voltage is k times the input and does not depend on the load. This describes an ideal amplifier.',
      'Идеален зависим източник: входът не консумира ток, изходът няма граници.|Ideal dependent source: the input draws no current, the output has no limits.',
      src: 'sadiku:2 spice',
      formula: i ? r'I_o = g U_c' : r'U_o = k U_c',
      tags: i ? 'VCCS G елемент SPICE стръмност транскондуктанс' : 'VCVS E елемент SPICE усилвател буфер',
      demos: [
        dc(
          i ? 'Ток, зададен с напрежение' : 'Напрежение, зададено с напрежение',
          i ? 'Current set by a voltage' : 'Voltage set by a voltage',
          () => net(
            '''
            U vdc 2,9,1 a 0 ; U=2
            E1 ${i ? 'vccs' : 'vcvs'} 10,8 a 0 o 0 ; k=${i ? .005 : 3}
            R1 resistor 17,9,1 o 0 ; R=1000''',
            rails: const {'0': 14},
          ),
          knobs: const ['U.U', 'E1.k', 'R1.R'],
          steps: (c) => [
            i
                ? cmp('Изходен ток', 'Output current', r'I_o = g U_c', 'A', c.p('E1', 'k') * c.p('U', 'U'), c.dcAt('R1').cur, tol: 1e-6)
                : cmp('Изходно напрежение', 'Output voltage', r'U_o = k U_c', 'V', c.p('E1', 'k') * c.p('U', 'U'), c.dcAt('R1').u, tol: 1e-6),
            i
                ? _q('Напрежение върху товара', 'Load voltage', r'U_o = I_o R_1', c.dcAt('R1').u, 'V')
                : _q('Ток на товара', 'Load current', r'I = \frac{U_o}{R_1}', c.dcAt('R1').cur, 'A'),
            _q('Ток на входа', 'Input current', null, 0, 'A'),
          ],
        ),
      ],
    ),
  en(
    'ps.polyfuse',
    Cat.supply,
    Level.university,
    'Самовъзстановяващ се предпазител (PTC)|Resettable fuse (PTC)',
    'При голям ток полимерът се загрява и съпротивлението му скача хиляди пъти. След изключване изстива и пак провежда.|A large current heats the polymer and its resistance jumps thousands of times. After power-off it cools and conducts again.',
    'Между тока на задържане и този на сработване поведението е неопределено; и двата намаляват с температурата.|Between hold and trip current the behaviour is undefined; both fall with temperature.',
    limits: _data,
    src: 'aoe:9',
    formula: r'I_h(T) = I_{20} \sqrt{\frac{T_t - T}{T_t - 293}}',
    tags: 'polyfuse PPTC ток на задържане сработване USB',
    demos: [
      sc(
        r'''
        I_h|ток на задържане при 20 °C|hold current at 20 °C|A|0.5|0.05|10|log
        T_a|температура на околната среда|ambient temperature|K|313|253|353
        T_t|температура на сработване|trip temperature|K|398|380|420
        U|захранване|supply|V|12|3|60
        P_d|мощност в сработило състояние|power when tripped|W|0.8|0.1|5''',
        r'''
        I_1|ток на задържане сега|hold current now|A|I_h \sqrt{\frac{T_t - T_a}{T_t - 293}}
        I_2|ток на сработване (около 2×)|trip current (about 2×)|A|2 I_1
        I_L|остатъчен ток след сработване|residual current after trip|A|\frac{P_d}{U}
        R|съпротивление след сработване|resistance when tripped|Ω|\frac{U^2}{P_d}''',
        x: 'T_a',
        y: 'I_1',
      ),
    ],
  ),
  en(
    'ps.sparkgap',
    Cat.supply,
    Level.university,
    'Искрова междина|Spark gap',
    'Въздухът между два електрода изолира до определено напрежение, после пробива и провежда като къса дъга.|Air between two electrodes insulates up to a certain voltage, then breaks down and conducts as a short arc.',
    'Закон на Пашен за еднородно поле в сух въздух.|Paschen’s law for a uniform field in dry air.',
    limits: _hv,
    src: 'chen',
    formula: r'U_b = \frac{B p d}{\ln(A p d) - \ln(\ln(1 + \frac{1}{γ}))}',
    tags: 'Пашен пробив въздух дъга гръмоотвод',
    demos: [
      sc(
        r'''
        d|разстояние|gap|mm|1|0.05|10|log
        p|налягане|pressure|kPa|101.3|5|300|log
        γ|вторична емисия|secondary emission||0.01|0.001|0.1|log''',
        r'''
        #Въздух|Air|A = 11.25 \t{ 1/(Pa·m)},  B = 273.8 \t{ V/(Pa·m)}
        U_b|пробивно напрежение|breakdown voltage|V|\frac{273.8 p d}{\ln(11.25 p d) - \ln(\ln(1 + \frac{1}{γ}))}
        E|средно поле при пробив|mean field at breakdown|V/m|\frac{U_b}{d}''',
        domains: {
          'U_b': DomainRule(
            const Tx(
              'Липсва положително напрежение на пробив според закона на Пашен: A p d трябва да е над ln(1+1/γ).',
              'There is no positive breakdown voltage in Paschen’s law: A p d must exceed ln(1+1/γ).',
            ),
            (v, _) => v['γ'] > 0 && 11.25 * v['p'] * v['d'] > log(1 + 1 / v['γ']),
          ),
          'E': DomainRule(
            const Tx('Няма поле на пробив извън областта на закона.', 'No breakdown field outside the law’s domain.'),
            (v, _) => v['U_b'].isFinite && v['U_b'] > 0 && v['d'] > 0,
          ),
        },
        x: 'd',
        y: 'U_b',
      ),
    ],
  ),
  en(
    'ps.arrester',
    Cat.supply,
    Level.university,
    'Вентилен отвод|Surge arrester',
    'При работно напрежение почти не провежда. При пренапрежение съпротивлението му рязко пада и токът отива към земята.|At working voltage it hardly conducts. In a surge its resistance drops sharply and the current goes to earth.',
    'Степенна характеристика; енергията на импулса е ограничена.|Power-law characteristic; the pulse energy is limited.',
    limits: 'Само виртуален модел. Изборът за реална мрежа е по стандарт.|Virtual model only. Selection for a real network follows a standard.',
    src: 'mohan aoe:9',
    formula: r'I = I_0 (\frac{U}{U_0})^α',
    tags: 'ZnO металоокисен мълния отводител варистор ОПН',
    demos: [
      sc(
        r'''
        U_0|напрежение при 1 mA|voltage at 1 mA|kV|15|0.3|200|log
        α|показател|exponent||30|5|60
        I_p|ток на мълнията|surge current|kA|10|0.5|100|log
        t|продължителност (еквивалентна)|duration (equivalent)|µs|20|5|200''',
        r'''
        U_p|остатъчно напрежение|residual voltage|V|U_0 (\frac{I_p}{0.001})^{\frac{1}{α}}
        k|защитно отношение|protection ratio||\frac{U_p}{U_0}
        W|погълната енергия|absorbed energy|J|U_p I_p t
        I_w|ток при 70 % от U₀|current at 70 % of U₀|A|0.001 · 0.7^{α}''',
        x: 'α',
        y: 'k',
      ),
    ],
  ),
  en(
    'ps.afci',
    Cat.supply,
    Level.university,
    'Защита от електрическа дъга (AFCI)|Arc-fault protection (AFCI)',
    'Дъгата прекъсва тока около нулата и му придава характерна форма. Защитата брои такива полувълни.|An arc interrupts the current near zero and gives it a typical shape. The device counts such half-cycles.',
    'Опростено правило: 8 полувълни с дъга за 0,5 s. Не е обикновен праг по ток.|Simplified rule: 8 arcing half-cycles in 0.5 s. Not a simple current threshold.',
    limits: 'Реалните устройства разпознават и друг шум; алгоритмите са фирмени.|Real devices also analyse noise; the algorithms are proprietary.',
    src: 'ul1699',
    formula: r'N ≥ 8 \t{ ⇒ изключване}',
    tags: 'дъгова защита пожар серийна дъга AFDD',
    demos: [
      sc(
        r'''
        U_d|напрежение на дъгата|arc voltage|V|60|20|150
        U|ефективно напрежение|RMS voltage|V|230|100|250
        q|част от полувълните с дъга|fraction of half-cycles with arc||0.3|0|1
        f|честота на мрежата|mains frequency|Hz|50|50|60''',
        r'''
        θ|пауза около нулата|dead angle near zero|°|\arcsin(\frac{U_d}{\sqrt{2} U})
        N|полувълни с дъга за 0,5 s|arcing half-cycles in 0.5 s||f q|При 8 или повече – изключване.|At 8 or more it trips.''',
        draw: (s) {
          bool arc(int h) => rnd(h, 5) < s['q'];
          double i(double x) {
            final h = (x / pi).floor(), y = sin(x), k = s['U_d'] / sqrt(2) / s['U'];
            return arc(h) ? (y.abs() < k ? 0 : (y - k * y.sign)) : y;
          }

          final pl = s.plot(const Rect.fromLTWH(40, 96, 340, 150), 0, 10 * pi, -1.15, 1.15, x: 'ωt', y: 'i');
          final x0 = s.t * 2;
          pl.fn((x) => i(x + x0), C.orange, n: 900);
          final trip = s['N'] >= 8;
          s.text(
            trip ? tr('изключва', 'trips') : tr('остава включена', 'stays on'),
            const Offset(390, 14),
            align: 1,
            c: trip ? C.red : C.green,
            bold: true,
          );
          vals(s, ['θ', 'N']);
        },
      ),
    ],
  ),
  en(
    'ps.sidactor',
    Cat.supply,
    Level.university,
    'Защитен тиристор|Thyristor surge suppressor',
    'При пренапрежение се отпушва и свързва линията накъсо. Загрява се по-малко от TVS диод, защото падът му е малък.|In a surge it turns on and shorts the line. It heats less than a TVS diode because its drop is small.',
    'Изгасва само ако захранващият ток е под тока на задържане. Показан е еквивалент с тиристор и ценеров диод.|It turns off only if the supply current is below the holding current. An SCR plus Zener equivalent is shown.',
    limits: _data,
    src: 'aoe:9',
    formula: r'I_{DC} < I_H',
    tags: 'SIDACtor TSPD телефонна линия crowbar',
    demos: [
      tran(
        'Импулс по линията',
        'A surge on the line',
        () => net(
          '''
          U vdc 2,16,1 m 0 ; U=24
          U1 pulse 2,8,1 i m ; U=200 f=50 D=0.02 td=0.001
          R1 resistor 7,4 i a ; R=10
          R2 resistor 12,4 a l ; R=300 Rθ=1
          VS1 scr 17,9,1 l 0 g ; Igt=1e-3 Ih=0.15 Ron=0.1
          D1 zener 22,6,3 g l ; Uz=60
          R3 resistor 26,11,1 l 0 ; R=10000''',
          rails: const {'0': 21},
        ),
        (p) => 4e-3,
        (c) {
          double u(double t) => c.at('R3', t).u;
          final (_, hi) = c.range(u, 0, c.end, 6000);
          return [
            _q('Работно напрежение', 'Working voltage', null, u(5e-4), 'V'),
            _q('Напрежение по време на импулса', 'Voltage during the surge', null, u(1.2e-3), 'V'),
            _q('Най-голямо напрежение', 'Highest voltage', null, hi, 'V'),
            _q('Ток на линията след импулса', 'Line current after the surge', null, c.p('U', 'U') / (c.p('R1', 'R') + c.p('R2', 'R')), 'A'),
            _q('Напрежение след импулса', 'Voltage after the surge', null, u(3.5e-3), 'V'),
          ];
        },
        n: 8000,
        knobs: const ['U1.U', 'VS1.Ih', 'D1.Uz'],
        probes: const [Probe.u('R3'), Probe.i('R2', scale: 100)],
      ),
    ],
  ),
  en(
    'ps.disconnector',
    Cat.supply,
    Level.school,
    'Разединител|Disconnector',
    'Прави видимо прекъсване, за да се работи безопасно. Първо токът се спира с прекъсвач, после се отваря разединителят.|It makes a visible break for safe work. First a breaker stops the current, then the disconnector opens.',
    'Не е предназначен да прекъсва ток на товара.|Not intended to interrupt load current.',
    limits: 'Реалната процедура включва проверка за липса на напрежение и заземяване.|The real procedure includes testing for dead and earthing.',
    src: 'iec60255 chapman',
    formula: r'I = 0 \t{ преди отваряне}',
    tags: 'изолиране видим разрив прекъсвач последователност',
    demos: [
      tran(
        'Правилен ред на изключване',
        'Correct switching order',
        () => net(
          '''
          U vdc 2,8,1 a 0 ; U=48
          S1 tswitch 7,4 a b ; t0=0.02 on=1
          S2 tswitch 13,4 b c ; t0=0.05 on=1
          R1 resistor 18,8,1 c 0 ; R=48 Rθ=0.1''',
          rails: const {'0': 12},
        ),
        (p) => .08,
        (c) {
          final ts = c.p('S2', 't0'), i = c.at('S2', max(0, ts - 5e-4)).cur;
          return [
            _q('Ток през S2 точно преди да се отвори', 'Current in S2 just before it opens', null, i.abs() < 1e-6 ? 0 : i, 'A'),
            say(
              i.abs() < 1e-3 ? 'Правилно: разединителят се отваря без ток' : 'Опасно: S2 се отваря под товар и се получава дъга',
              i.abs() < 1e-3 ? 'Correct: it opens without current' : 'Dangerous: S2 opens under load and draws an arc',
            ),
          ];
        },
        n: 2000,
        knobs: const ['S1.t0', 'S2.t0'],
        probes: const [Probe.i('R1'), Probe.u('S2'), Probe.u('S1')],
      ),
    ],
  ),
  en(
    'ps.recloser',
    Cat.supply,
    Level.university,
    'Автоматично повторно включване|Automatic recloser',
    'Повечето повреди по въздушни линии са временни. Прекъсвачът изключва, изчаква и опитва отново няколко пъти.|Most overhead-line faults are temporary. The breaker opens, waits and tries again several times.',
    'Три опита; след последния остава изключен.|Three attempts; after the last it stays open.',
    limits: 'Времената са примерни, не са настройки за реална мрежа.|The times are examples, not settings for a real network.',
    src: 'iec60255',
    formula: r'I = 0 \t{ след последния опит}',
    tags: 'АПВ временна повреда lockout пауза',
    demos: [
      sc(
        r'''
        t_f|продължителност на повредата|fault duration|s|1.5|0.05|20|log
        t_1|време за изключване|trip time|s|0.1|0.05|0.5
        d_1|първа пауза|first dead time|s|0.5|0.3|3
        d_2|втора пауза|second dead time|s|3|1|10''',
        r'''
        T_2|начало на втория опит|start of second attempt|s|t_1 + d_1
        T_3|начало на третия опит|start of third attempt|s|2 t_1 + d_1 + d_2
        n|успешен опит (0 – остава изключен)|successful attempt (0 – locked out)||=''',
        fn: {
          'n': (v) => v['t_f'] <= v['t_1']
              ? 1
              : v['t_f'] <= v['T_2']
              ? 2
              : v['t_f'] <= v['T_3']
              ? 3
              : 0,
        },
        draw: (s) {
          final a = s['t_1'], t2 = s['T_2'], t3 = s['T_3'], f = s['t_f'], end = (t3 + a) * 1.35 + .5;
          double on(double t) {
            final x = t - .5;
            if (x < 0) return 1;
            for (final q in [0.0, t2, t3]) {
              if (x >= q && f <= q + (q == 0 ? a : 0)) return 1;
              if (x >= q && x < q + a) return 1;
            }
            return 0;
          }

          double fault(double t) => t >= .5 && t < .5 + f ? 1 : 0;
          timeline(s, [
            (tr('повреда', 'fault'), C.red, fault),
            (tr('прекъсвач', 'breaker'), C.green, on),
            (tr('ток', 'current'), C.orange, (t) => on(t) * (fault(t) > 0 ? 1 : .35)),
          ], end);
          vals(s, ['T_2', 'T_3', 'n']);
        },
      ),
    ],
  ),
  en(
    'ps.netprotector',
    Cat.supply,
    Level.advanced,
    'Мрежов протектор|Network protector',
    'Няколко трансформатора захранват обща мрежа. Ако мощността тръгне обратно към един от тях, той се отделя.|Several transformers feed a common network. If power flows back into one of them it is disconnected.',
    'Чисто индуктивна връзка; праг на обратната мощност.|Purely inductive link; reverse-power threshold.',
    limits: 'Опростена логика за една конфигурация.|Simplified logic for one configuration.',
    src: 'iec60255 chapman',
    formula: r'P = \frac{U_1 U_2}{X} \sin δ',
    tags: 'обратна мощност градска мрежа реле насоченост',
    demos: [
      sc(
        r'''
        U_1|напрежение на трансформатора|transformer voltage|V|230|180|250
        U_2|напрежение на мрежата|network voltage|V|230|180|250
        δ|фазова разлика|phase difference|°|3|-10|10
        X|реактивно съпротивление|reactance|mΩ|20|2|200|log
        P_s|праг на обратна мощност|reverse-power threshold|kW|2|0.1|50|log''',
        r'''
        P|мощност на фаза|power per phase|W|\frac{U_1 U_2}{X} \sin(δ)
        Q|реактивна мощност|reactive power|W|\frac{U_1^2 - U_1 U_2 \cos(δ)}{X}|Мери се във var.|Measured in var.
        k|обратна мощност спрямо прага|reverse power relative to threshold||-\frac{P}{P_s}|Над 1 протекторът изключва.|Above 1 the protector trips.''',
        draw: (s) {
          final trip = s['k'] > 1, dir = s['P'] >= 0 ? 1.0 : -1.0;
          s.circle(const Offset(80, 160), 26, C.orange, w: 3);
          s.circle(const Offset(108, 160), 26, C.orange, w: 3);
          s.rect(const Rect.fromLTRB(300, 100, 312, 220), C.blue, fill: true);
          s.line(const Offset(134, 160), const Offset(170, 160), C.steel, 3);
          s.line(const Offset(262, 160), const Offset(300, 160), C.steel, 3);
          contact(s, const Offset(216, 160), !trip, c: trip ? C.red : C.green);
          if (!trip) s.arrow(Offset(216 - 40 * dir, 120), Offset(216 + 40 * dir, 120), dir > 0 ? C.green : C.red, w: 4);
          s.mid(
            trip ? tr('обратна мощност – отделен', 'reverse power – disconnected') : tr('свързан', 'connected'),
            const Offset(200, 246),
            c: trip ? C.red : C.green,
            bold: true,
          );
          vals(s, ['P', 'k']);
        },
      ),
    ],
  ),
  en(
    'ps.dpst',
    Cat.supply,
    Level.school,
    'Двуполюсен ключ (DPST)|Double-pole switch (DPST)',
    'Два контакта се движат заедно и прекъсват двата проводника едновременно.|Two contacts move together and break both wires at once.',
    'Полюсите са механично свързани, но електрически отделни.|The poles are mechanically linked but electrically separate.',
    src: 'aoe:1',
    formula: r'I_1 = I_2',
    tags: 'двуполюсен прекъсвач фаза нула едновременно',
    demos: [
      tran(
        'Прекъсване на двата проводника',
        'Breaking both wires',
        () => net('''
          U vac 2,9,1 a b ; U=24 f=50
          S1.1 tswitch 8,5 a c ; t0=0.03 on=1
          S1.2 tswitch 8,13 b d ; t0=0.03 on=1
          R1 resistor 14,9,1 c d ; R=24 Rθ=1
          GND1 gnd 4,16 b'''),
        (p) => .06,
        (c) => [
          cmp(
            'Ток през двата полюса',
            'Current in both poles',
            r'I_1 = I_2',
            'A',
            c.at('S1.1', .025).cur.abs(),
            c.at('S1.2', .025).cur.abs(),
            tol: .001,
          ),
          _q(
            'Напрежение върху товара след изключване',
            'Load voltage after opening',
            null,
            c.at('R1', .055).u.abs() < 1e-3 ? 0 : c.at('R1', .055).u,
            'V',
          ),
        ],
        knobs: const ['R1.R'],
        probes: const [Probe.i('R1'), Probe.u('U')],
      ),
    ],
  ),
  en(
    'ps.dpdt',
    Cat.supply,
    Level.school,
    'Двуполюсен превключвател (DPDT)|Double-pole changeover switch (DPDT)',
    'Два превключвателя на една ос. С кръстосано свързване обръщат посоката на двигател.|Two changeover contacts on one shaft. Cross-wired, they reverse a motor.',
    'Старите контакти се отварят преди новите да се затворят.|Old contacts open before the new ones close.',
    src: 'aoe:1 chapman',
    formula: r'ω ∝ U_M',
    tags: 'реверс посока на двигател кръстосано break before make',
    demos: [
      tran(
        'Обръщане на двигател',
        'Reversing a motor',
        () => net(
          '''
          U vdc 2,12,1 v 0 ; U=12
          S1.1 tswitch 9,6,1 v a ; t0=0.5 on=1
          S1.2 tswitch 9,18,1 a 0 ; t0=0.51 on=0
          S1.3 tswitch 19,6,1 v b ; t0=0.51 on=0
          S1.4 tswitch 19,18,1 b 0 ; t0=0.5 on=1
          M1 motor 14,12 a b ; La=0.001 M=0.005
          R1 resistor 14,15 a b ; R=100 Rθ=1''',
          rails: const {'v': 2, '0': 22},
        ),
        (p) => 1.2,
        (c) {
          double w(double t) => c.at('M1', t).x.length > 1 ? c.at('M1', t).x[1] : 0;
          double u(double t) => c.at('M1', t).u;
          return [
            _q('Напрежение върху двигателя преди', 'Motor voltage before', null, u(.45), 'V'),
            _q('Напрежение върху двигателя след', 'Motor voltage after', null, u(1.15), 'V'),
            _q('Ток непосредствено след обръщането', 'Current right after reversal', r'I ≈ \frac{U + E}{R_a}', c.at('M1', .514).cur, 'A'),
            if (w(.45) != 0) _q('Ток в установен режим', 'Steady current', null, c.at('M1', 1.15).cur, 'A'),
          ];
        },
        n: 6000,
        knobs: const ['U.U'],
        probes: const [Probe.u('M1'), Probe.i('M1')],
      ),
    ],
  ),
  en(
    'ps.rotary',
    Cat.supply,
    Level.school,
    'Въртящ превключвател|Rotary switch',
    'Един общ контакт се свързва последователно с много положения. Така се избира обхват или режим.|One common contact connects in turn to many positions. This selects a range or mode.',
    'Декаден делител с 5 положения; натоварването на изхода е пренебрежимо.|Decade divider with 5 positions; output loading negligible.',
    src: 'aoe:1',
    formula: r'U_o = \frac{U}{10^n}',
    tags: 'галетен превключвател обхват положения декаден делител',
    demos: [
      sc(
        r'''
        n|положение|position||2|0|4|int
        U|входно напрежение|input voltage|V|100|1|400|log
        R|общо съпротивление на делителя|total divider resistance|MΩ|10|0.1|20|log''',
        r'''
        U_o|изходно напрежение|output voltage|V|\frac{U}{10^n}
        R_n|съпротивление под извода|resistance below the tap|Ω|\frac{R}{10^n}
        I|ток през делителя|divider current|A|\frac{U}{R}''',
        draw: (s) {
          const o = Offset(200, 190);
          final n = s['n'].round();
          for (var i = 0; i < 5; i++) {
            final a = pi + pi * (i + .5) / 5, q = o + Offset(cos(a), sin(a)) * 78;
            s.circle(q, 7, i == n ? C.yellow : C.steel, fill: true);
            s.mid('1:${pow(10, i)}', o + Offset(cos(a), sin(a)) * 106, size: 11, c: i == n ? C.yellow : C.dim);
          }
          final a = pi + pi * (n + .5) / 5;
          s.line(o, o + Offset(cos(a), sin(a)) * 70, C.orange, 5);
          s.circle(o, 10, C.steel, fill: true);
          s.line(o, const Offset(200, 246), C.steel, 3);
          vals(s, ['U_o', 'R_n', 'I']);
        },
      ),
    ],
  ),
  en(
    'ps.slide',
    Cat.supply,
    Level.school,
    'Плъзгащ ключ|Slide switch',
    'Пружиниращ контакт се плъзга между две положения и остава там.|A springy contact slides between two positions and stays there.',
    'Контактът има малко съпротивление и трептене за няколко милисекунди.|The contact has a small resistance and bounces for a few milliseconds.',
    src: 'aoe:1',
    formula: r'ΔU = I R_c',
    tags: 'фиксирано положение контактно съпротивление bounce SPDT',
    demos: [
      dc(
        'Избор между два източника',
        'Choosing between two sources',
        () => net(
          '''
          U1 vdc 2,8,1 a 0 ; U=9
          U2 vdc 7,12,1 b 0 ; U=5
          S1 spdt 12,6,2 o b a ; pos=0
          R1 resistor 17,10,1 o 0 ; R=100 Rθ=1''',
          rails: const {'0': 16},
        ),
        knobs: const ['S1.pos', 'R1.R'],
        steps: (c) {
          final u = c.p('S1', 'pos') > .5 ? c.p('U1', 'U') : c.p('U2', 'U');
          return [
            cmp('Напрежение върху товара', 'Load voltage', r'U_R ≈ U', 'V', u, c.dcAt('R1').u, tol: .01),
            _q('Загуба в контакта при 50 mΩ', 'Contact loss at 50 mΩ', r'P = I^2 R_c', sq(c.dcAt('R1').cur) * .05, 'W'),
          ];
        },
      ),
    ],
  ),
];

CalcStep _q(String bg, String en, String? f, double v, String u) => say(bg, en, f, v.isFinite ? fq(v, u, 3) : '–', v.isFinite ? fq(v, u, 3) : '–');

double _tri(Vals v, double ua) => v['K'] * 1e-6 * _p15(v['μ'] * v['U_g'] + ua);
double _trs(Vals v) {
  final x = v['μ'] * v['U_g'] + v['U_a'];
  return x <= 0 ? 0 : 1.5 * v['K'] * 1e-6 * sqrt(x) * v['μ'];
}

/// Аноден ток на тетрод/пентод: разпределение на катодния ток и динатронно прегъване.
double _multi(Vals v, double ua, bool pentode) {
  final ik = v['K'] * 1e-6 * _p15(v['μ'] * v['U_1'] + v['U_2']);
  final share = .9 * (1 - exp(-ua / 15));
  if (pentode) return ik * share * (1 + (ua - 250) / 4000);
  return ik * share * (1 - .65 * exp(-sq((ua - .3 * v['U_2']) / (.18 * v['U_2']))));
}
