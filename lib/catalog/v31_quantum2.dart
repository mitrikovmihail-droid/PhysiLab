import 'compact.dart';
import 'draw.dart';
import 'dsl.dart';

/// PhysiLab 3.1 · предложения 623–653: квантова механика, квантова информация и твърдо тяло.
final v31Quantum2 = <Entry>[
  en(
    'qu.variational',
    Cat.quantum,
    Level.advanced,
    'Вариационен принцип|Variational principle',
    'Всяка пробна вълнова функция дава енергия, не по-ниска от истинската. Затова търсим най-ниската и се доближаваме отгоре.|Any trial wave function gives an energy not lower than the true one. So we look for the lowest and approach it from above.',
    'Водороден атом с пробна функция exp(−b·r²).|Hydrogen atom with the trial function exp(−b·r²).',
    limits: 'Гаусовата функция няма правилния връх при ядрото, затова остават 15 % грешка.|A Gaussian lacks the correct cusp at the nucleus, so a 15 % error remains.',
    src: 'griffq:7',
    formula: r'E_0 ≤ ⟨ψ H ψ⟩',
    tags: 'основно състояние пробна функция минимум',
    demos: [
      sc(
        '''
        s|ширина на облака 1/√b|cloud width 1/√b|pm|70|30|250''',
        r'''
        b|параметър|parameter|1/m²|\frac{1}{s^2}
        T|кинетична енергия|kinetic energy|J|\frac{3 ħ^2 b}{2 m_e}
        V|потенциална енергия|potential energy|J|-\frac{e^2}{4 π ε_0} \sqrt{\frac{8 b}{π}}
        E|обща енергия|total energy|J|T + V
        E_m|най-ниската с тази функция|lowest with this function|J|-\frac{4}{3 π} \frac{m_e e^4}{(4 π ε_0)^2 ħ^2}
        E_0|точната|exact|J|-\frac{m_e e^4}{2 (4 π ε_0)^2 ħ^2}''',
        x: 's',
        y: 'E',
        draw: (s) {
          const o = Offset(260, 84);
          final w = s['s'] * 1e12 * .32;
          for (var i = 0; i < 260; i++) {
            final r = w * sqrt(-log(rnd(i) * .99 + .005)) * .9, a = 6.283 * rnd(i, 2) + s.t * .3;
            s.circle(o + Offset(cos(a), sin(a)) * r, 1.3, C.teal, fill: true);
          }
          s.ball(o, 4, C.red);
          vals(s, ['E', 'E_m', 'E_0']);
        },
      ),
    ],
  ),
  en(
    'qu.wkb',
    Cat.quantum,
    Level.advanced,
    'Приближение WKB (полева емисия)|WKB approximation (field emission)',
    'Когато потенциалът се мени плавно, вероятността за преминаване зависи само от „площта“ под бариерата.|When the potential varies smoothly, the tunnelling probability depends only on the “area” under the barrier.',
    'Плавен потенциал, далеч от точките на обръщане; триъгълна бариера от силно поле.|Smooth potential, away from turning points; triangular barrier from a strong field.',
    limits: 'Оценка без предекспоненциален множител и без образен заряд; надеждна само при T ≪ 1.|Estimate without prefactor and image charge; reliable only for T ≪ 1.',
    src: 'griffq:8',
    formula: r'T ≈ \e{-2 ∫ κ dx}',
    tags: 'тунелиране фаулър нордхайм бариера емисия',
    demos: [
      sc(
        '''
        φ|отделителна работа|work function|eV|4.5|1|6
        E|поле|field|GV/m|5|1|15''',
        r'''
        d|ширина на бариерата|barrier width|m|\frac{φ}{e E}
        κ|затихване в началото|decay constant at the start|1/m|\frac{\sqrt{2 m_e φ}}{ħ}
        B|показател 2∫κdx|exponent 2∫κdx||\frac{4 κ d}{3}
        T|вероятност за преминаване|tunnelling probability||\e{-B}''',
        x: 'E',
        y: 'B',
        draw: (s) {
          const x0 = 180.0, y0 = 90.0;
          final h = 13 * s['φ'] / 1.602e-19 * .8, w = min(180.0, s['d'] * 1e9 * 70);
          s.rect(const Rect.fromLTRB(60, y0, x0, 146), C.blue.withValues(alpha: .35), fill: true, round: 0);
          s.poly([const Offset(60, 130), const Offset(x0, 130), Offset(x0, y0 - h), Offset(x0 + w * 1.5, y0 + h * .5)], C.steel, w: 2.5);
          s.poly(
            [
              for (var x = 0.0; x < 200; x += 1.5)
                () {
                  final q = x < w ? 1 - pow(1 - x / w, 1.5) : 1.0;
                  return Offset(x0 + x, y0 - 14 * exp(-min(2.2, s['B'] * .12) * q) * cos(x < w ? s.t * 4 : (x - w) * .3 - s.t * 4));
                }(),
            ],
            C.yellow,
            w: 1.8,
          );
          s.line(const Offset(60, y0), const Offset(380, y0), C.dim, 1, true);
          vals(s, ['T', 'B', 'd']);
        },
      ),
    ],
  ),
  en(
    'qu.helium',
    Cat.quantum,
    Level.university,
    'Атом на хелия|Helium atom',
    'Двата електрона се отблъскват и всеки частично закрива ядрото от другия, все едно зарядът му е по-малък.|The two electrons repel and each partly screens the nucleus from the other, as if its charge were smaller.',
    'Вариационна сметка с общ ефективен заряд Z − 5/16; неподвижно ядро.|Variational calculation with a common effective charge Z − 5/16; fixed nucleus.',
    limits: 'Точната стойност за He е −79,0 eV; тук −77,5 eV, защото корелацията е пренебрегната.|The exact value for He is −79.0 eV; here −77.5 eV because correlation is neglected.',
    src: 'griffq:7',
    formula: r'Z^* = Z - \frac{5}{16}',
    tags: 'екраниране двуелектронен йонизация',
    demos: [
      sc(
        '''
        Z|заряд на ядрото (2 – He, 3 – Li⁺)|nuclear charge (2 – He, 3 – Li⁺)||2|2|8|int''',
        r'''
        E_1|единица Ридберг|Rydberg unit|J|\frac{m_e e^4}{2 (4 π ε_0)^2 ħ^2}
        E_n|без отблъскване|without repulsion|J|-2 Z^2 E_1
        z|ефективен заряд|effective charge||Z - \frac{5}{16}
        E|с отблъскване|with repulsion|J|-2 z^2 E_1
        I|първа йонизация|first ionisation|J|-Z^2 E_1 - E|За He измерената е 24,6 eV.|Measured for He: 24.6 eV.''',
        draw: (s) {
          const o = Offset(200, 160);
          for (var i = 0; i < 500; i++) {
            final r = -log(rnd(i) * rnd(i, 5) + 1e-9) * 36 / s['z'], a = 6.283 * rnd(i, 2);
            s.circle(o + Offset(cos(a), sin(a)) * min(r, 95), 1.2, i.isEven ? C.teal : C.blue, fill: true);
          }
          s.ball(o, 8, C.red, '+${s['Z'].round()}');
          final a = s.t * 1.6;
          s.ball(o + Offset(cos(a), sin(a)) * 60, 5, C.teal, '−');
          s.ball(o - Offset(cos(a), sin(a)) * 60, 5, C.blue, '−');
          vals(s, ['E', 'E_n', 'I', 'z']);
        },
      ),
    ],
  ),
  en(
    'qu.hartreefock',
    Cat.quantum,
    Level.advanced,
    'Метод на Хартри–Фок|Hartree–Fock method',
    'Всеки електрон се движи в средното поле на останалите. Полето зависи от решението, затова се смята на кръгове, докато спре да се променя.|Each electron moves in the average field of the others. The field depends on the solution, so it is computed in rounds until nothing changes.',
    'Един детерминант на Слейтер; затворена обвивка 1s²; четири гаусови функции.|Single Slater determinant; closed shell 1s²; four Gaussian functions.',
    limits: 'Корелацията между електроните липсва. Границата на Хартри–Фок за He е −77,87 eV, точната енергия −79,0 eV.|Electron correlation is missing. The Hartree–Fock limit for He is −77.87 eV, the exact energy −79.0 eV.',
    src: 'griffq:7',
    formula: r'F C = S C ε',
    tags: 'самосъгласувано поле итерации scf слейтер квантова химия',
    demos: [
      sc(
        '''
        Z|заряд на ядрото (2 – He, 3 – Li⁺, 4 – Be²⁺)|nuclear charge (2 – He, 3 – Li⁺, 4 – Be²⁺)||2|2|6|int
        n|брой кръгове|number of rounds||12|1|20|int''',
        r'''
        #Кръг|Round|F_{n + 1} = h + J(C_n)|Решава се уравнението F·C = S·C·ε и от новото C се смята новото поле.|F·C = S·C·ε is solved and the new C gives the new field.
        E|енергия на атома|energy of the atom|J|=
        ε|енергия на орбиталата|orbital energy|J|=
        I|йонизация по Купманс|ionisation (Koopmans)|J|-ε''',
        fn: {'E': (v) => _scf(v['Z'])[v['n'].round()].$1 * 4.3597447222e-18, 'ε': (v) => _scf(v['Z'])[v['n'].round()].$2 * 4.3597447222e-18},
        draw: (s) {
          final l = _scf(s['Z']), e = [for (final v in l) v.$1 * 27.211386], hi = e[0], lo = e.reduce(min), pad = max(.1, (hi - lo) * .15);
          final pl = s.plot(const Rect.fromLTWH(62, 70, 318, 190), 0, 20, lo - pad, hi + pad, x: tr('кръг', 'round'), y: 'E, eV');
          pl.pts([for (var i = 0; i < e.length; i++) (i.toDouble(), e[i])], C.teal);
          for (var i = 0; i < e.length; i++) {
            s.circle(pl.at(i.toDouble(), e[i]), 3, C.teal, fill: true);
          }
          final k = min(s['n'], s.t * 3).floor();
          pl.dot(k.toDouble(), e[k], C.yellow, guides: true);
          s.text(qv(s, 'E'), const Offset(12, 10), c: C.yellow);
          s.text(qv(s, 'ε'), const Offset(200, 10), c: C.teal);
        },
      ),
    ],
  ),
  en(
    'qu.finestructure',
    Cat.quantum,
    Level.advanced,
    'Фина и свръхфина структура|Fine and hyperfine structure',
    'Спинът и относителността разцепват нивата на водорода. Спинът на ядрото добавя още по-малка разлика – радиовълната 21 cm от космоса.|Spin and relativity split the hydrogen levels. The nuclear spin adds an even smaller splitting – the 21 cm radio line from space.',
    'Водородоподобен атом; свръхфината част е за 1s на водорода, първи порядък.|Hydrogen-like atom; the hyperfine part is for hydrogen 1s, first order.',
    src: 'griffq:6 krane:7 codata',
    formula: r'E = -\frac{α^4 m_e c^2 Z^4}{2 n^3} (\frac{1}{j + \frac{1}{2}} - \frac{3}{4 n})',
    tags: 'спин орбитално взаимодействие 21 cm водород астрономия дублет',
    demos: [
      sc(
        '''
        n|главно квантово число|principal quantum number||2|2|6|int
        Z|заряд на ядрото|nuclear charge||1|1|10|int''',
        r'''
        α|константа на фината структура|fine-structure constant||\frac{e^2}{4 π ε_0 ħ c}
        E_1|поправка при j = 1/2|correction for j = 1/2|J|-\frac{α^4 m_e c^2 Z^4}{2 n^3} (1 - \frac{3}{4 n})
        E_3|поправка при j = 3/2|correction for j = 3/2|J|-\frac{α^4 m_e c^2 Z^4}{2 n^3} (\frac{1}{2} - \frac{3}{4 n})
        ΔE|фино разцепване|fine splitting|J|E_3 - E_1
        ν|свръхфина честота на 1s (g_p = 5,5857)|hyperfine frequency of 1s (g_p = 5.5857)|Hz|\frac{4 · 5.585694689 α^4 m_e^2 c^2}{3 m_p h}
        λ|дължина на тази вълна|its wavelength|m|\frac{c}{ν}''',
        draw: (s) {
          const c = [C.steel, C.teal, C.orange];
          s.line(const Offset(40, 110), const Offset(120, 110), c[0], 3);
          s.line(const Offset(170, 118), const Offset(250, 118), c[1], 3);
          s.line(const Offset(170, 150), const Offset(250, 150), c[2], 3);
          s.line(const Offset(120, 110), const Offset(170, 118), C.dim, 1, true);
          s.line(const Offset(120, 110), const Offset(170, 150), C.dim, 1, true);
          s.text('n = ${s['n'].round()}', const Offset(80, 90), align: 0, c: C.dim);
          s.text('j = 3/2', const Offset(210, 98), align: 0, c: c[1]);
          s.text('j = 1/2', const Offset(210, 156), align: 0, c: c[2]);
          s.text(qv(s, 'ΔE'), const Offset(258, 126), c: C.yellow);
          final up = s.t % 4 < 2;
          s.ball(const Offset(80, 226), 12, C.red, 'p');
          s.arrow(const Offset(80, 246), const Offset(80, 206), C.red, w: 2);
          s.ball(const Offset(130, 226), 8, C.blue, '−');
          s.arrow(Offset(130, up ? 246 : 206), Offset(130, up ? 206 : 246), C.blue, w: 2);
          if (!up) photon(s, const Offset(150, 226), Offset(150 + 220 * clamp01((s.t % 4 - 2) / 1.5), 226), C.violet, lambda: 40, amp: 10);
          s.text(s.val('λ'), const Offset(388, 246), align: 1, c: C.violet);
          s.text(s.val('α'), const Offset(12, 10), c: C.dim);
        },
      ),
    ],
  ),
  en(
    'qu.stark',
    Cat.quantum,
    Level.advanced,
    'Ефект на Щарк|Stark effect',
    'Електричното поле измества и разцепва енергийните нива на атомите.|An electric field shifts and splits the energy levels of atoms.',
    'Водород, поле много по-слабо от вътрешноатомното и по-силно от фината структура за n = 2.|Hydrogen; field much weaker than the internal one and stronger than fine structure for n = 2.',
    src: 'griffq:6',
    formula: r'ΔE = 3 e a_0 E',
    tags: 'електрично поле разцепване поляризуемост линеен квадратичен',
    demos: [
      sc(
        '''
        E|електрично поле|electric field|MV/m|10|0|100''',
        r'''
        a_0|радиус на Бор|Bohr radius|m|\frac{4 π ε_0 ħ^2}{m_e e^2}
        ΔE|изместване при n = 2 (в двете посоки)|shift for n = 2 (both ways)|J|3 e a_0 E|Линеен ефект: две от четирите състояния остават на място.|Linear effect: two of the four states do not move.
        α|поляризуемост на основното ниво|ground-state polarisability|C·m²/V|\frac{9}{2} · 4 π ε_0 a_0^3
        E_q|изместване на n = 1|shift of n = 1|J|-\frac{α E^2}{2}|Квадратичен ефект.|Quadratic effect.''',
        x: 'E',
        y: 'ΔE',
        draw: (s) {
          final d = 40 * s['E'] / 1e8;
          s.line(const Offset(170, 84), const Offset(230, 84), C.steel, 3);
          for (final (k, n) in [(-1, 1), (0, 2), (1, 1)]) {
            s.line(const Offset(230, 84), Offset(270, 84 + k * d), C.dim, 1, true);
            for (var i = 0; i < n; i++) {
              s.line(Offset(270 + 44.0 * i, 84 + k * d), Offset(310 + 44.0 * i, 84 + k * d), k == 0 ? C.teal : C.orange, 3);
            }
          }
          s.text('n = 2', const Offset(200, 90), align: 0, c: C.dim);
          vals(s, ['ΔE', 'E_q']);
        },
      ),
    ],
  ),
  en(
    'qu.rabi',
    Cat.quantum,
    Level.advanced,
    'Осцилации на Раби|Rabi oscillations',
    'Под действие на резонансна вълна атомът преминава нагоре и надолу отново и отново. Така се управляват кубитите.|Driven by a resonant wave an atom goes up and down again and again. This is how qubits are controlled.',
    'Двe нива, приближение на въртящата се вълна, без затихване.|Two levels, rotating-wave approximation, no damping.',
    src: 'griffq:11 feyn',
    formula: r'P = \frac{Ω^2}{W^2} \sin^2 \frac{W t}{2}',
    tags: 'две нива резонанс отместване импулс пи ядрен магнитен',
    demos: [
      sc(
        '''
        Ω|честота на Раби|Rabi frequency|Mrad/s|10|0.1|100
        δ|отместване от резонанса|detuning|Mrad/s|5|-50|50
        t|време|time|µs|0.2|0|2''',
        r'''
        W|обобщена честота|generalised frequency|rad/s|\sqrt{Ω^2 + δ^2}
        A|най-голяма вероятност|largest probability||\frac{Ω^2}{W^2}
        P|вероятност за горно ниво|upper-level probability||A (\sin(\frac{W t}{2}))^2
        t_π|импулс, който обръща състоянието|pulse that inverts the state|s|\frac{π}{Ω}|При точен резонанс.|At exact resonance.''',
        x: 't',
        y: 'P',
        draw: (s) {
          final p = s['A'] * sq(sin(s.t * 1.4));
          s.line(const Offset(190, 50), const Offset(290, 50), C.line, 3);
          s.line(const Offset(190, 130), const Offset(290, 130), C.line, 3);
          s.ball(const Offset(240, 41), 9 * sqrt(p) + .5, C.orange);
          s.ball(const Offset(240, 121), 9 * sqrt(1 - p) + .5, C.teal);
          photon(s, const Offset(120, 90), const Offset(230, 90), C.violet);
          vals(s, ['P', 'A', 't_π']);
        },
      ),
    ],
  ),
  en(
    'qu.selection',
    Cat.quantum,
    Level.university,
    'Правила за подбор|Selection rules',
    'Не всички преходи са разрешени: фотонът отнася момент на импулса, затова l трябва да се промени точно с единица.|Not every transition is allowed: the photon carries angular momentum, so l must change by exactly one.',
    'Електрични диполни преходи без спин: Δl = ±1, Δm = 0, ±1.|Electric dipole transitions without spin: Δl = ±1, Δm = 0, ±1.',
    limits: '„Забранените“ преходи все пак стават, но много по-бавно (магнитни и квадруполни).|“Forbidden” transitions still occur but far more slowly (magnetic, quadrupole).',
    src: 'griffq:11 krane:7',
    formula: r"Δl = l' - l,  Δm = m' - m",
    tags: 'диполен преход четност забранен гротриан',
    demos: [
      sc(
        '''
        n_1|начално n|initial n||4|4|7|int
        l_1|начално l|initial l||2|0|3|int
        n_2|крайно n|final n||2|1|3|int
        l_2|крайно l|final l||1|0|2|int
        d|промяна на m|change of m||0|-2|2|int''',
        r'''
        Δl|промяна на l|change of l||l_2 - l_1
        k|разрешен (1 – да, 0 – не)|allowed (1 yes, 0 no)||=
        λ|дължина на вълната|wavelength|m|\frac{1}{1.0967758 · 10^7 (\frac{1}{n_2^2} - \frac{1}{n_1^2})}
        ''',
        fn: {'k': (v) => (v['l_2'] - v['l_1']).abs() == 1 && v['d'].abs() <= 1 && v['l_2'] < v['n_2'] && v['l_1'] < v['n_1'] ? 1 : 0},
        draw: (s) {
          Offset at(num n, num l) => Offset(80 + 76.0 * l, 250 - 210 * (1 - 1 / n / n));
          for (var n = 1; n <= 7; n++) {
            for (var l = 0; l < min(n, 4); l++) {
              s.line(at(n, l) - const Offset(24, 0), at(n, l) + const Offset(24, 0), C.line, 2);
            }
          }
          for (final (i, l) in ['s', 'p', 'd', 'f'].indexed) {
            s.text(l, Offset(80 + 76.0 * i, 262), align: 0, c: C.dim, bold: true);
          }
          final ok = s['k'] == 1, valid = s['l_2'] < s['n_2'], a = at(s['n_1'], s['l_1']), b = at(s['n_2'], s['l_2']);
          if (valid) {
            s.arrow(a, b, ok ? C.green : C.red, w: 2.5);
            final u = s.t % 3 / 1.4;
            if (ok) s.ball(Offset.lerp(a, b, clamp01(u))!, 6, C.yellow);
            if (ok && u > 1) photon(s, b, b + Offset(120 * (u - 1), -30 * (u - 1)), C.violet);
          }
          s.text(
            !valid ? tr('няма такова ниво (l < n)', 'no such level (l < n)') : (ok ? tr('разрешен', 'allowed') : tr('забранен', 'forbidden')),
            const Offset(12, 10),
            c: ok ? C.green : C.red,
            bold: true,
          );
          s.text(s.val('λ'), const Offset(388, 10), align: 1, c: C.violet);
        },
      ),
    ],
  ),
  en(
    'qu.jaynescummings',
    Cat.quantum,
    Level.advanced,
    'Модел на Джейнс–Къмингс|Jaynes–Cummings model',
    'Един атом и една светлинна мода си разменят енергия на цели фотони. При лазерна светлина трептенията замират и после се появяват отново.|One atom and one light mode swap energy in whole photons. With laser light the oscillations die out and then revive.',
    'Резонанс, приближение на въртящата се вълна, без загуби; атомът започва възбуден.|Resonance, rotating-wave approximation, no losses; the atom starts excited.',
    src: 'griffq',
    formula: r'P = \frac{1}{2} (1 + ∑ p_n \cos(2 g t \sqrt{n + 1}))',
    tags: 'резонатор квантова електродинамика съживяване колапс кубит',
    demos: [
      sc(
        '''
        N|среден брой фотони|mean photon number||16|0|40
        χ|сила на връзката|coupling strength|krad/s|100|1|1000|log
        τ|време χt|time χt||5|0|60''',
        r'''
        #Вероятности|Probabilities|p_n = \frac{\e{-N} N^n}{n!}|Кохерентно поле (Поасоново разпределение).|Coherent field (Poisson distribution).
        P|вероятност атомът да е възбуден|probability of an excited atom||=
        Ω|честота при среден брой фотони|frequency at the mean photon number|rad/s|2 χ \sqrt{N + 1}
        t_c|време на замиране|collapse time|s|\frac{\sqrt{2}}{χ}
        t_r|време на съживяване|revival time|s|\frac{2 π \sqrt{N}}{χ}''',
        fn: {'P': (v) => _jc(v['N'], v['τ'])},
        draw: (s) {
          final n = s['N'], pts = memo('jc', [n], () => [for (var i = 0; i <= 900; i++) (i / 15, _jc(n, i / 15))]);
          final pl = s.plot(const Rect.fromLTWH(56, 90, 324, 170), 0, 60, 0, 1.05, x: 'χt', y: 'P');
          pl.pts(pts, C.teal);
          final u = s.t * 2 % 60;
          pl.vline(u, C.dim);
          pl.dot(s['τ'], s['P'], C.yellow);
          final p = _jc(n, u);
          s.line(const Offset(200, 30), const Offset(200, 70), C.steel, 4);
          s.line(const Offset(380, 30), const Offset(380, 70), C.steel, 4);
          photon(s, const Offset(204, 50), const Offset(376, 50), C.violet, amp: 4 + 8 * (1 - p));
          s.ball(const Offset(290, 50), 7, Color.lerp(C.blue, C.orange, p)!);
          s.text(s.val('P'), const Offset(12, 10), c: C.yellow);
          s.text(s.val('t_c'), const Offset(12, 28), c: C.dim);
          s.text(s.val('t_r'), const Offset(12, 46), c: C.dim);
        },
      ),
    ],
  ),
  en(
    'qu.bornoppenheimer',
    Cat.quantum,
    Level.advanced,
    'Приближение на Борн–Опенхаймер|Born–Oppenheimer approximation',
    'Леките електрони следват ядрата мигновено. Затова ядрата трептят в готова енергийна „яма“, създадена от електроните.|Light electrons follow the nuclei instantly. So the nuclei vibrate in a ready-made energy well created by the electrons.',
    'm_e ≪ масата на ядрата, без пресичане на електронни нива; ямата е по Морс.|m_e ≪ nuclear mass, no crossing of electronic levels; Morse-shaped well.',
    src: 'griffq krane:9',
    formula: r'V = D (1 - \e{-a (r - r_0)})^2',
    tags: 'молекула морс потенциал трептене въртене водород',
    demos: [
      sc(
        '''
        D|дълбочина на ямата (H₂)|well depth (H₂)|eV|4.75|1|12
        a|острота на ямата|well sharpness|1/nm|19.4|5|40
        r_0|равновесно разстояние|equilibrium distance|pm|74.1|50|300
        μ|приведена маса|reduced mass|g/mol|0.504|0.4|20
        n|трептящо ниво|vibrational level||0|0|5|int''',
        r'''
        ω|честота на трептене|vibration frequency|rad/s|a \sqrt{\frac{2 D N_A}{μ}}
        E_n|енергия на нивото|level energy|J|ħ ω (n + \frac{1}{2}) - \frac{(ħ ω (n + \frac{1}{2}))^2}{4 D}
        D_0|енергия на разпадане|dissociation energy|J|D - \frac{ħ ω}{2} + \frac{(ħ ω)^2}{16 D}
        B|ротационна константа|rotational constant|J|\frac{ħ^2 N_A}{2 μ r_0^2}
        k|отношение на масите m_e/μ|mass ratio m_e/μ||\frac{m_e N_A}{μ}|Колкото е по-малко, толкова приближението е по-добро.|The smaller, the better the approximation.''',
        domains: {
          'E_n': DomainRule(
            const Tx('Избраното ниво не е свързано състояние на ямата на Морс.', 'The selected level is not a bound state of the Morse well.'),
            (v, _) => v['D'] > 0 && v['ω'] > 0 && v['n'] >= 0 && K.hbar * v['ω'] * (v['n'] + .5) < 2 * v['D'],
          ),
          'D_0': DomainRule(
            const Tx('Ямата няма свързано основно състояние.', 'The well has no bound ground state.'),
            (v, _) => v['D'] > 0 && v['ω'] > 0 && K.hbar * v['ω'] * .5 < 2 * v['D'],
          ),
        },
        draw: (s) {
          final a = s['a'], r0 = s['r_0'], D = s['D'], pl = s.plot(const Rect.fromLTWH(56, 90, 324, 172), .45, 4.5, 0, 1.25, x: 'r / r₀', y: 'E / D');
          pl.fn((x) => min(1.3, sq(1 - exp(-a * r0 * (x - 1)))), C.teal);
          pl.hline(1, C.dim);
          double inv(double e, int q) => 1 - log(1 + q * sqrt(e)) / (a * r0);
          for (var n = 0; n <= 5; n++) {
            final h = K.hbar * s['ω'] * (n + .5);
            if (h >= 2 * D) break;
            final e = (h - h * h / 4 / D) / D;
            if (e >= 1) break;
            s.line(pl.at(inv(e, 1), e), pl.at(min(4.5, inv(e, -1)), e), n == s['n'].round() ? C.yellow : C.line, n == s['n'].round() ? 2.5 : 1);
          }
          if (s['E_n'].isFinite) {
            final e = clamp01(s['E_n'] / D) * .98, x = lerp(inv(e, 1), min(4.5, inv(e, -1)), .5 - .5 * cos(s.t * 6)), d = 26.0 * x;
            for (final q in [-1.0, 1.0]) {
              s.circle(Offset(270 + q * d, 48), 24, C.blue.withValues(alpha: .25), fill: true);
              s.ball(Offset(270 + q * d, 48), 7, C.red);
            }
          }
          s.text(qv(s, 'E_n'), const Offset(12, 10), c: C.yellow);
          s.text(qv(s, 'D_0'), const Offset(12, 28), c: C.dim);
          s.text(qv(s, 'B'), const Offset(12, 46), c: C.dim);
        },
      ),
    ],
  ),
  en(
    'qu.berry',
    Cat.quantum,
    Level.advanced,
    'Фаза на Бери|Berry phase',
    'Ако бавно завъртим магнитното поле и го върнем в началото, спинът „помни“ пътя чрез допълнителна фаза, равна на половината обиколен ъгъл.|If a magnetic field is slowly turned and brought back, the spin remembers the path through an extra phase equal to half the enclosed solid angle.',
    'Затворен бавен (адиабатен) път, спин ½; знакът зависи от посоката и състоянието.|Closed slow (adiabatic) loop, spin ½; the sign depends on direction and state.',
    src: 'griffq:11',
    formula: r'γ = -\frac{1}{2} W',
    tags: 'геометрична фаза адиабатно спин пространствен ъгъл',
    demos: [
      sc(
        '''
        θ|наклон на полето|tilt of the field|°|60|0|180''',
        r'''
        W|обиколен пространствен ъгъл|enclosed solid angle|sr|2 π (1 - \cos θ)
        γ|фаза на Бери|Berry phase|rad|-\frac{W}{2}
        I|интензитет при интерференция|interference intensity||(\cos(\frac{γ}{2}))^2''',
        x: 'θ',
        y: 'γ',
        draw: (s) {
          const o = Offset(250, 88);
          const r = 58.0;
          final th = s['θ'];
          s.circle(o, r, C.line);
          Offset at(double f) => o + Offset(r * sin(th) * cos(f), -r * cos(th) + r * .3 * sin(th) * sin(f));
          s.poly([for (var i = 0; i <= 40; i++) at(i * pi / 20)], C.orange, w: 2.4, close: true);
          final f = s.t * .9 % (2 * pi);
          s.arrow(o, at(f), C.yellow, w: 3, label: 'B');
          vals(s, ['γ', 'W', 'I']);
        },
      ),
    ],
  ),
  en(
    'qu.opticaltheorem',
    Cat.quantum,
    Level.advanced,
    'Оптична теорема|Optical theorem',
    'Колкото частици се разсейват навсякъде, толкова липсват в посока напред – тяхната „сянка“ дава цялото сечение.|As many particles as are scattered everywhere are missing in the forward direction – this “shadow” gives the whole cross-section.',
    'Разсейване от твърда сфера; f(0) е амплитудата напред.|Scattering by a hard sphere; f(0) is the forward amplitude.',
    src: 'griffq:10',
    formula: r'σ = \frac{4 π}{k} \v{Im} f(0)',
    tags: 'разсейване парциални вълни сечение твърда сфера',
    demos: [
      sc(
        '''
        k|вълново число|wavenumber|1/nm|20|0.5|100
        a|радиус на сферата|sphere radius|nm|0.1|0.02|0.2''',
        r'''
        #Парциални вълни|Partial waves|σ = \frac{4 π}{k^2} ∑ (2 l + 1) \sin^2 δ|Фазите δ за твърда сфера: tan δ = j(ka)/y(ka).|Phases δ for a hard sphere: tan δ = j(ka)/y(ka).
        σ|сечение по парциалните вълни|cross-section from partial waves|m²|=
        f|имагинерна част на f(0)|imaginary part of f(0)|m|=
        S|сечение по теоремата|cross-section from the theorem|m²|\frac{4 π f}{k}
        q|спрямо геометричното πa²|relative to geometric πa²||\frac{σ}{π a^2}|От 4 при бавни до 2 при бързи частици.|From 4 for slow to 2 for fast particles.''',
        fn: {'σ': (v) => _hard(v['k'], v['a']).$1, 'f': (v) => _hard(v['k'], v['a']).$2},
        x: 'k',
        y: 'q',
        draw: (s) {
          const o = Offset(200, 84);
          final w = clampLog(2 * pi / s['k'] / s['a'], .5, 6) * 8, v = s.t * 24;
          for (var x = v % w; x < 180; x += w) {
            s.line(Offset(x, 36), Offset(x, 132), C.blue.withValues(alpha: .4), 1.3);
          }
          for (var r = v % w + 14; r < 150; r += w) {
            s.path(Path()..addArc(Rect.fromCircle(center: o, radius: r), -1.2, 2.4), C.orange.withValues(alpha: clamp01(.9 - r / 170)), w: 1.6);
          }
          s.ball(o, 14, C.steel);
          vals(s, ['σ', 'S', 'q']);
        },
      ),
    ],
  ),
  en(
    'qu.densitymatrix',
    Cat.quantum,
    Level.advanced,
    'Матрица на плътността и декохеренция|Density matrix and decoherence',
    'Околната среда бързо „размива“ фазата на кубита. Суперпозицията се превръща в обикновена случайна смес.|The environment quickly blurs the phase of a qubit. The superposition turns into an ordinary random mixture.',
    'Чиста загуба на фаза; времето T₂ ≤ 2T₁.|Pure dephasing; T₂ ≤ 2T₁.',
    src: 'griffq:12',
    formula: r'ρ_{01}(t) = ρ_{01}(0) \e{-\frac{t}{T_2}}',
    tags: 'смесено състояние чистота ентропия кубит кохерентност',
    demos: [
      sc(
        '''
        θ|начален ъгъл на Блох|initial Bloch angle|°|90|0|180
        T_2|време на кохерентност|coherence time|µs|50|0.1|1000|log
        t|време|time|µs|20|0|1000''',
        r'''
        p_0|вероятност за 0|probability of 0||(\cos(\frac{θ}{2}))^2
        r|кохерентност (извън диагонала)|coherence (off-diagonal)||\frac{\sin θ}{2} \e{-\frac{t}{T_2}}
        P|чистота|purity||p_0^2 + (1 - p_0)^2 + 2 r^2|1 – чисто състояние; ½ – пълна смес.|1 – pure state; ½ – complete mixture.
        V|контраст на интерференцията|interference contrast||2 r''',
        draw: (s) {
          final k = exp(-(s.t % 6) * .7), p = s['p_0'], r = sin(s['θ']) / 2 * k;
          for (final (i, j, v) in [(0, 0, p), (1, 1, 1 - p), (0, 1, r), (1, 0, r)]) {
            final q = Rect.fromLTWH(46 + 66.0 * j, 88 + 66.0 * i, 60, 60);
            s.rect(q, i == j ? C.teal.withValues(alpha: v) : C.orange.withValues(alpha: clamp01(v * 1.6)), fill: true, round: 2);
            s.rect(q, C.line, round: 2);
            s.text(fmt(v, 2), q.center - const Offset(0, 8), align: 0);
          }
          const o = Offset(290, 154);
          s.circle(o, 72, C.line);
          s.circle(o, 3, C.dim, fill: true);
          s.arrow(o, o + Offset(144 * r * cos(s.t * 1.5), 144 * r * .35 * sin(s.t * 1.5) - 72 * (2 * p - 1)), C.yellow, w: 3);
          s.text('|0⟩', const Offset(290, 62), align: 0, c: C.dim);
          s.text('|1⟩', const Offset(290, 230), align: 0, c: C.dim);
          s.text(s.val('P'), const Offset(12, 10), c: C.yellow);
          s.text(s.val('r'), const Offset(150, 10), c: C.orange);
          s.text(s.val('V'), const Offset(290, 10), c: C.dim);
        },
      ),
    ],
  ),
  en(
    'qu.cnot',
    Cat.quantum,
    Level.advanced,
    'Заплитане с вентил CNOT|Entanglement with a CNOT gate',
    'CNOT обръща втория кубит само ако първият е 1. Ако първият е в суперпозиция, двата стават заплетени.|CNOT flips the second qubit only if the first is 1. If the first is in a superposition, the two become entangled.',
    'Начално състояние 00; първо завъртане на управляващия кубит, после CNOT. При 90° (като вентил H) се получава двойка на Бел.|Start in 00; first rotate the control qubit, then CNOT. At 90° (like an H gate) a Bell pair results.',
    limits: 'Само CNOT върху 00 не създава заплитане.|CNOT alone on 00 creates no entanglement.',
    src: 'griffq:12',
    formula: r'ψ = \cos \frac{θ}{2} \t{⟨00⟩} + \sin \frac{θ}{2} \t{⟨11⟩}',
    tags: 'двойка на бел адамар квантов компютър корелация',
    demos: [
      sc(
        '''
        θ|завъртане на първия кубит|rotation of the first qubit|°|90|0|180''',
        r'''
        P_0|вероятност за резултат 00|probability of 00||(\cos(\frac{θ}{2}))^2
        P_1|вероятност за резултат 11|probability of 11||(\sin(\frac{θ}{2}))^2
        C|степен на заплитане|degree of entanglement||\sin θ
        X|корелация по оста x|correlation along x||\sin θ|При класическа смес тук би било 0.|For a classical mixture this would be 0.''',
        x: 'θ',
        y: 'C',
        draw: (s) {
          for (final (i, y) in [56.0, 116.0].indexed) {
            s.line(Offset(130, y), Offset(300, y), C.line, 2);
            s.text('|0⟩', Offset(108, y - 8), c: C.dim);
            s.text('q${i + 1}', Offset(84, y - 8), c: C.dim);
          }
          s.rect(const Rect.fromLTWH(160, 40, 32, 32), C.bg2, fill: true);
          s.rect(const Rect.fromLTWH(160, 40, 32, 32), C.orange, w: 2);
          s.text('R', const Offset(176, 48), align: 0, c: C.orange, bold: true);
          s.line(const Offset(240, 56), const Offset(240, 128), C.teal, 2);
          s.circle(const Offset(240, 56), 5, C.teal, fill: true);
          s.circle(const Offset(240, 116), 12, C.teal, w: 2);
          s.line(const Offset(228, 116), const Offset(252, 116), C.teal, 2);
          final one = rnd((s.t * .8).floor(), 5) < s['P_1'], q = one ? '1' : '0';
          for (final y in [56.0, 116.0]) {
            s.ball(Offset(326, y), 13, one ? C.orange : C.blue, q);
          }
          if (s['C'] > .05) s.line(const Offset(326, 72), const Offset(326, 100), C.violet.withValues(alpha: clamp01(s['C'])), 3, true);
          s.text(s.val('P_0'), const Offset(12, 10), c: C.blue);
          s.text(s.val('P_1'), const Offset(12, 134), c: C.orange);
          s.text(s.val('C'), const Offset(388, 10), align: 1, c: C.violet);
        },
      ),
    ],
  ),
  en(
    'qu.teleportation',
    Cat.quantum,
    Level.advanced,
    'Квантова телепортация|Quantum teleportation',
    'Прехвърля се не самата частица, а състоянието ѝ. Освен заплетена двойка са нужни и два обикновени бита по радио или кабел.|Not the particle but its state is transferred. Besides an entangled pair, two ordinary bits by radio or cable are needed.',
    'Идеална двойка на Бел и измерване на Бел; четирите резултата са равновероятни.|Ideal Bell pair and Bell measurement; the four outcomes are equally likely.',
    limits: 'Не е по-бързо от светлината: без двата бита получателят вижда пълна случайност. Оригиналът се унищожава.|Not faster than light: without the two bits the receiver sees pure randomness. The original is destroyed.',
    src: 'griffq:12',
    formula: r'p = \frac{1}{4}',
    tags: 'заплитане класически канал алиса боб клониране',
    demos: [
      sc(
        '''
        θ|състояние на изпращания кубит|state of the qubit to send|°|60|0|180
        m|резултат на Алиса (0–3)|Alice’s result (0–3)||1|0|3|int''',
        r'''
        p|вероятност за 0 в оригинала|probability of 0 in the original||(\cos(\frac{θ}{2}))^2
        b|при Боб преди поправката|at Bob before correction||=
        q|при Боб след поправката|at Bob after correction||=
        s|средно без двата бита|average without the two bits||\frac{p + p + (1 - p) + (1 - p)}{4}|Винаги ½ – затова не може да се предаде съобщение.|Always ½ – so no message can be sent.''',
        fn: {'b': (v) => _tele(v['θ'], v['m'].round(), false), 'q': (v) => _tele(v['θ'], v['m'].round(), true)},
        draw: (s) {
          final u = s.t % 6;
          for (final (x, n) in [(80.0, 'A'), (320.0, 'B')]) {
            s.rect(Rect.fromCenter(center: Offset(x, 150), width: 110, height: 120), C.line, w: 2);
            s.text(n, Offset(x, 214), align: 0, c: C.dim, bold: true);
          }
          s.line(const Offset(100, 176), const Offset(300, 176), C.violet, 2, true);
          s.ball(const Offset(100, 176), 9, C.violet);
          void state(Offset o, double p, Color c) {
            final a = 2 * acos(sqrt(clamp01(p)));
            s.circle(o, 20, c);
            s.arrow(o, o + Offset(sin(a), -cos(a)) * 18, c, w: 3);
          }

          if (u < 2) state(const Offset(70, 126), s['p'], C.yellow);
          if (u >= 2) s.text(tr('измерено', 'measured'), const Offset(80, 118), align: 0, c: C.dim);
          final bits = '${s['m'].round() >> 1}${s['m'].round() & 1}';
          if (u >= 2 && u < 4) s.text(bits, Offset(lerp(120, 280, (u - 2) / 2), 90), align: 0, c: C.orange, bold: true);
          if (u < 2) s.ball(const Offset(300, 176), 9, C.violet);
          if (u >= 2) state(const Offset(320, 140), u < 4 ? s['b'] : s['q'], u < 4 ? C.red : C.green);
          s.text(s.val('p'), const Offset(12, 10), c: C.yellow);
          s.text(s.val('b'), const Offset(140, 10), c: C.red);
          s.text(s.val('q'), const Offset(270, 10), c: C.green);
          s.caption(
            u < 2
                ? tr('Алиса има неизвестно състояние', 'Alice holds an unknown state')
                : (u < 4
                      ? tr('двата бита пътуват с обикновен сигнал', 'two bits travel as an ordinary signal')
                      : tr('Боб поправя и получава състоянието', 'Bob corrects and obtains the state')),
          );
        },
      ),
    ],
  ),
  en(
    'qu.grover',
    Cat.quantum,
    Level.advanced,
    'Алгоритъм на Гроувър|Grover’s algorithm',
    'Квантово търсене в неподреден списък: вместо N проверки са достатъчни около √N.|Quantum search in an unsorted list: about √N checks are enough instead of N.',
    'Идеални вентили; брой верни отговори M е известен.|Ideal gates; the number of solutions M is known.',
    limits: 'Ако продължим след най-добрия брой стъпки, вероятността отново намалява.|Continuing beyond the optimal number of steps lowers the probability again.',
    src: 'griffq:12',
    formula: r'P = \sin^2((2 k + 1) θ)',
    tags: 'квантов компютър търсене усилване амплитуда',
    demos: [
      sc(
        '''
        n|брой кубити|number of qubits||4|2|12|int
        M|брой верни отговори|number of solutions||1|1|3|int
        k|брой стъпки|number of steps||3|0|60|int''',
        r'''
        N|големина на списъка|list size||2^n
        θ|ъгъл на едно завъртане (половин)|half rotation angle|rad|\arcsin(\sqrt{\frac{M}{N}})
        P|вероятност за верен отговор|success probability||(\sin((2 k + 1) θ))^2
        k_m|най-добър брой стъпки (закръгля се)|optimal number of steps (round)||\frac{π}{4 θ} - \frac{1}{2}
        c|средно класически проверки|mean classical checks||\frac{N + 1}{M + 1}''',
        draw: (s) {
          final n = s['N'], m = s['M'].round(), th = s['θ'], K = max(2, (s['k_m'] * 2.2).ceil()), i = (s.t * 1.5).floor() % (K + 1).toInt();
          final a = sin((2 * i + 1) * th) / sqrt(m), b = cos((2 * i + 1) * th) / sqrt(n - m), c = min(n, 32).round();
          s.line(const Offset(20, 110), const Offset(380, 110), C.line);
          for (var j = 0; j < c; j++) {
            final w = 356 / c, v = j >= 5 % c && j < 5 % c + m ? a : b, x = 22 + j * w;
            s.rect(
              Rect.fromLTRB(x, 110 - max(0, v) * 62, x + w * .7, 110 - min(0, v) * 62),
              j >= 5 % c && j < 5 % c + m ? C.orange : C.teal,
              fill: true,
              round: 0,
            );
          }
          final pl = s.plot(const Rect.fromLTWH(56, 170, 324, 94), 0, K.toDouble(), 0, 1.05, x: 'k', y: 'P');
          pl.fn((x) => sq(sin((2 * x + 1) * th)), C.teal);
          pl.vline(i.toDouble(), C.dim);
          if (s['k'] <= K) pl.dot(s['k'], s['P'], C.yellow);
          s.text(s.val('P'), const Offset(12, 10), c: C.yellow);
          s.text(s.val('N'), const Offset(130, 10), c: C.dim);
          s.text(s.val('k_m'), const Offset(240, 10), c: C.orange);
        },
      ),
    ],
  ),
  en(
    'qu.squeezed',
    Cat.quantum,
    Level.advanced,
    'Кохерентни и свити състояния|Coherent and squeezed states',
    'Лазерната светлина има равен шум във всички посоки. Свитата светлина има по-малък шум в едната – за сметка на другата.|Laser light has equal noise in all directions. Squeezed light has less noise in one, at the expense of the other.',
    'Безразмерни квадратури X, P с [X, P] = i, без загуби.|Dimensionless quadratures X, P with [X, P] = i, no losses.',
    limits: 'Загубите развалят свиването; затова в гравитационните детектори се печелят няколко dB.|Losses spoil squeezing; gravitational-wave detectors gain a few dB.',
    src: 'griffq',
    formula: r'ΔX ΔP = \frac{1}{2}',
    tags: 'квантов шум лазер ligo хайзенберг квадратура',
    demos: [
      sc(
        '''
        α|амплитуда|amplitude||3|0|6
        r|степен на свиване|squeezing parameter||0.7|0|1.6''',
        r'''
        X|шум в свитата посока|noise in the squeezed direction||\frac{\e{-r}}{\sqrt{2}}
        P|шум в другата|noise in the other||\frac{\e{r}}{\sqrt{2}}
        u|произведение|product||X P|Винаги ½ – минимумът на Хайзенберг.|Always ½ – the Heisenberg minimum.
        D|намаление на шума|noise reduction|dB|20 \lg(\e{r})
        n|среден брой фотони|mean photon number||α^2 + (\sinh(r))^2''',
        draw: (s) {
          const o = Offset(120, 156);
          final a = -s.t * .8, k = 14.0, c = o + Offset(cos(a), sin(a)) * s['α'] * k * 1.2;
          s.line(const Offset(20, 156), const Offset(220, 156), C.line);
          s.line(const Offset(120, 56), const Offset(120, 256), C.line);
          final u = Offset(cos(a), sin(a)), v = Offset(-u.dy, u.dx);
          final e = [for (var i = 0; i <= 40; i++) c + u * (2 * k * s['X'] * cos(i * pi / 20)) + v * (2 * k * s['P'] * sin(i * pi / 20))];
          s.poly(e, C.teal.withValues(alpha: .4), close: true, fill: true);
          s.poly(e, C.teal, close: true);
          for (var i = 0; i < 170; i++) {
            final f = i * .1 - s.t * .8, z = sqrt(-2 * log(rnd(i, 1) * .99 + .005)) * cos(6.283 * rnd(i, 2));
            final sd = sqrt(sq(s['X'] * cos(f)) + sq(s['P'] * sin(f)));
            s.circle(Offset(240 + i * .85, 156 + (s['α'] * 1.2 * sin(f) + z * sd) * k * .8), 1.6, C.orange, fill: true);
          }
          s.text(s.val('X'), const Offset(12, 10), c: C.teal);
          s.text(s.val('P'), const Offset(130, 10), c: C.teal);
          s.text(s.val('D'), const Offset(260, 10), c: C.yellow);
          s.text(s.val('n'), const Offset(12, 28), c: C.dim);
        },
      ),
    ],
  ),
  en(
    'cm.bloch',
    Cat.advanced,
    Level.advanced,
    'Теорема на Блох и енергийни зони|Bloch’s theorem and energy bands',
    'Електрон в подредена решетка може да има само определени енергии. Между позволените зони има забранени.|An electron in an ordered lattice may only have certain energies. Between the allowed bands there are gaps.',
    'Идеален периодичен потенциал; модел на Крониг–Пени с тънки бариери със сила P.|Perfectly periodic potential; Kronig–Penney model with thin barriers of strength P.',
    limits: 'Забранени зони не са задължителни: при P = 0 няма нито една.|Gaps are not inevitable: for P = 0 there are none.',
    src: 'kittel:7',
    formula: r'\cos(k a) = \cos(q a) + P \frac{\sin(q a)}{q a}',
    tags: 'крониг пени забранена зона решетка периодичен',
    demos: [
      sc(
        '''
        a|период на решетката|lattice period|nm|0.4|0.1|2
        P|сила на бариерите|barrier strength||3|0.1|20''',
        r'''
        ε|мащаб на енергията|energy scale|J|\frac{ħ^2}{2 m_e a^2}
        x|дъно на първата зона (qa)|bottom of the first band (qa)||=
        y|начало на втората зона (qa)|start of the second band (qa)||=
        E_1|дъно на първата зона|bottom of the first band|J|ε x^2
        E_2|връх на първата зона|top of the first band|J|ε π^2
        E_3|начало на втората зона|start of the second band|J|ε y^2
        E_g|забранена зона|energy gap|J|E_3 - E_2''',
        fn: {'x': (v) => _kp(v['P'], 1, 1e-6, pi), 'y': (v) => _kp(v['P'], -1, pi + 1e-6, 2 * pi)},
        draw: (s) {
          final P = s['P'], pl = s.plot(const Rect.fromLTWH(56, 60, 150, 200), 0, 1, 0, 60, x: 'ka / π', y: 'E / ε');
          final pts = memo('kp', [P], () {
            final b = <List<(double, double)>>[];
            var cur = <(double, double)>[];
            for (var i = 1; i < 1600; i++) {
              final x = i * 7.75 / 1600, c = cos(x) + P * sin(x) / x;
              if (c.abs() <= 1) {
                cur.add((acos(c) / pi, x * x));
              } else if (cur.isNotEmpty) {
                b.add(cur);
                cur = [];
              }
            }
            return [...b, if (cur.isNotEmpty) cur];
          });
          for (final (i, b) in pts.indexed) {
            final c = [C.teal, C.blue, C.violet, C.orange][i % 4];
            // Съседни зони при P → 0 се допират.
            pl.pts(b, c);
            s.rect(Rect.fromLTRB(214, pl.at(0, min(60, b.last.$2)).dy, 238, pl.at(0, b.first.$2).dy), c.withValues(alpha: .6), fill: true, round: 0);
          }
          for (var i = 0; i < 6; i++) {
            s.ball(Offset(262 + 24.0 * i, 200), 5, C.red);
          }
          final sh = s.t * 1.5;
          s.poly([for (var x = 0.0; x <= 124; x += 1.5) Offset(260 + x, 150 - 24 * cos(x * .1 - sh) * (.6 + .4 * cos(2 * pi * x / 24)))], C.yellow);
          s.text(qv(s, 'E_g'), const Offset(12, 10), c: C.yellow);
          s.text(qv(s, 'E_1'), const Offset(200, 10), c: C.teal);
          s.text(qv(s, 'E_2'), const Offset(12, 28), c: C.teal);
          s.text(qv(s, 'E_3'), const Offset(200, 28), c: C.blue);
        },
      ),
    ],
  ),
  en(
    'cm.tightbinding',
    Cat.advanced,
    Level.advanced,
    'Модел на силната връзка|Tight-binding model',
    'Електроните прескачат от атом на атом. Колкото по-лесно прескачат, толкова по-широка е енергийната зона.|Electrons hop from atom to atom. The easier the hopping, the wider the energy band.',
    'Едномерна верига, само най-близки съседи, една орбитала; знакът на t е избран така, че дъното е при k = 0.|One-dimensional chain, nearest neighbours only, one orbital; the sign of t puts the bottom at k = 0.',
    src: 'kittel:9',
    formula: r'E(k) = E_0 - 2 t \cos(k a)',
    tags: 'прескачане зона ширина групова скорост верига',
    demos: [
      sc(
        '''
        E_0|енергия на атома|atomic energy|eV|0|-5|5
        t|енергия на прескачане|hopping energy|eV|1|0.05|4
        a|разстояние|spacing|nm|0.3|0.1|1
        q|фаза ka|phase ka|°|60|-180|180''',
        r'''
        E|енергия|energy|J|E_0 - 2 t \cos(q)
        v|групова скорост|group velocity|m/s|\frac{2 t a \sin(q)}{ħ}
        W|ширина на зоната|bandwidth|J|4 t
        k|вълново число|wavenumber|rad/m|\frac{q}{a}''',
        x: 'q',
        y: 'E',
        draw: (s) {
          final q = s['q'];
          for (var i = 0; i < 10; i++) {
            final p = Offset(40 + 36.0 * i, 104), z = cos(q * i - s.t * 2);
            s.ball(p, 5, C.red);
            s.circle(p, 15, (z > 0 ? C.blue : C.orange).withValues(alpha: z.abs() * .6), fill: true);
            if (i < 9) s.line(p + const Offset(8, 0), p + const Offset(28, 0), C.line);
          }
          s.text(qv(s, 'E'), const Offset(12, 14), c: C.yellow);
          s.text(s.val('v'), const Offset(12, 32), c: C.teal);
          s.text(qv(s, 'W'), const Offset(200, 14), c: C.dim);
        },
      ),
    ],
  ),
  en(
    'cm.reciprocal',
    Cat.advanced,
    Level.advanced,
    'Обратна решетка и зона на Брилюен|Reciprocal lattice and Brillouin zone',
    'На всяка кристална решетка съответства „обратна“, в която живеят вълните. Областта около центъра ѝ е първата зона на Брилюен.|Every crystal lattice has a reciprocal one in which waves live. The region around its centre is the first Brillouin zone.',
    'Двумерна решетка, a_i·b_j = 2πδ_ij; първата зона е клетката на Вигнер–Зайц.|Two-dimensional lattice, a_i·b_j = 2πδ_ij; the first zone is the Wigner–Seitz cell.',
    src: 'kittel:2',
    formula: r'b_1 = \frac{2 π}{a_1 \sin γ}',
    tags: 'вигнер зайц дифракция решетка вектори',
    demos: [
      sc(
        '''
        a_1|първи период|first period|nm|0.3|0.1|1
        a_2|втори период|second period|nm|0.3|0.1|1
        γ|ъгъл между тях|angle between them|°|60|40|140''',
        r'''
        S|лице на клетката|cell area|m²|a_1 a_2 \sin γ
        b_1|първи обратен вектор|first reciprocal vector|1/m|\frac{2 π}{a_1 \sin γ}
        b_2|втори обратен вектор|second reciprocal vector|1/m|\frac{2 π}{a_2 \sin γ}
        A|лице на зоната на Брилюен|area of the Brillouin zone|1/m²|\frac{4 π^2}{S}''',
        draw: (s) {
          final g = s['γ'], m = max(s['a_1'], s['a_2']);
          final a1 = Offset(34 * s['a_1'] / m, 0), a2 = Offset(cos(g), -sin(g)) * 34 * s['a_2'] / m;
          final bm = max(s['b_1'], s['b_2']), b1 = Offset(sin(g), cos(g)) * 44 * s['b_1'] / bm, b2 = Offset(0, -1) * 44 * s['b_2'] / bm;
          const l = Rect.fromLTWH(10, 60, 180, 200), r = Rect.fromLTWH(210, 60, 180, 200);
          var cell = [
            r.center + const Offset(-300, -300),
            r.center + const Offset(300, -300),
            r.center + const Offset(300, 300),
            r.center + const Offset(-300, 300),
          ];
          for (var i = -6; i <= 6; i++) {
            for (var j = -6; j <= 6; j++) {
              final p = l.center + a1 * i.toDouble() + a2 * j.toDouble(), v = b1 * i.toDouble() + b2 * j.toDouble(), q = r.center + v;
              if (l.contains(p)) s.ball(p, 4, C.blue);
              if (r.contains(q)) s.circle(q, 3.5, C.orange, fill: true);
              if (i == 0 && j == 0) continue;
              cell = _half(cell, r.center + v / 2, v);
            }
          }
          s.poly(cell, C.yellow.withValues(alpha: .25), close: true, fill: true);
          s.poly(cell, C.yellow, close: true);
          s.arrow(l.center, l.center + a1, C.teal, w: 3);
          s.arrow(l.center, l.center + a2, C.teal, w: 3);
          s.arrow(r.center, r.center + b1, C.red, w: 3);
          s.arrow(r.center, r.center + b2, C.red, w: 3);
          s.text(tr('решетка', 'lattice'), const Offset(100, 38), align: 0, c: C.dim);
          s.text(tr('обратна решетка', 'reciprocal lattice'), const Offset(300, 38), align: 0, c: C.dim);
          s.text(s.val('b_1'), const Offset(12, 10), c: C.red);
          s.text(s.val('A'), const Offset(388, 10), align: 1, c: C.yellow);
        },
      ),
    ],
  ),
  en(
    'cm.fermisurface',
    Cat.advanced,
    Level.advanced,
    'Повърхнина на Ферми|Fermi surface',
    'Границата между заетите и празните състояния. Метал има такава граница; изолатор със запълнена зона – няма.|The border between occupied and empty states. A metal has one; an insulator with a full band has none.',
    'Квадратна решетка със силна връзка, T = 0, два спина.|Square tight-binding lattice, T = 0, two spins.',
    limits: 'Някои изолатори са такива заради отблъскването между електроните, а не заради запълнена зона.|Some insulators are caused by electron repulsion rather than a filled band.',
    src: 'kittel:9',
    formula: r'E = -2 t (\cos(k_x a) + \cos(k_y a))',
    tags: 'метал изолатор запълване зона ферми',
    demos: [
      sc(
        '''
        x|енергия на Ферми спрямо t|Fermi energy relative to t||-1|-4.5|4.5''',
        r'''
        #Брой електрони|Number of electrons|n = \frac{2}{π^2} ∫ \arccos(-\frac{x}{2} - \cos q) dq|Интеграл по първата зона на Брилюен.|Integral over the first Brillouin zone.
        n|електрони на атом|electrons per atom||=
        f|запълване на зоната|band filling||\frac{n}{2}''',
        fn: {'n': (v) => _fill(v['x'])},
        x: 'x',
        y: 'n',
        draw: (s) {
          const o = Offset(250, 86), h = 60.0;
          final x = s['x'];
          for (var i = 0; i < 30; i++) {
            for (var j = 0; j < 30; j++) {
              final a = (i + .5) / 15 - 1, b = (j + .5) / 15 - 1, e = -2 * (cos(a * pi) + cos(b * pi));
              if (e <= x) s.circle(o + Offset(a, b) * h, 1.8, C.blue, fill: true);
            }
          }
          s.rect(Rect.fromCenter(center: o, width: 2 * h, height: 2 * h), C.line, w: 2, round: 0);
          for (final (u, v) in [(1, 1), (1, -1), (-1, 1), (-1, -1)]) {
            final l = [
              for (var i = 0; i <= 200; i++)
                if ((-x / 2 - cos(i * pi / 200)).abs() <= 1) o + Offset(u * i / 200, v * acos(-x / 2 - cos(i * pi / 200)) / pi) * h,
            ];
            if (l.length > 1) s.poly(l, C.yellow, w: 2.5);
          }
          vals(s, ['n', 'f']);
          s.text(x.abs() >= 4 ? tr('изолатор', 'insulator') : tr('метал', 'metal'), const Offset(12, 48), c: x.abs() >= 4 ? C.red : C.green);
        },
      ),
    ],
  ),
  en(
    'cm.effectivemass',
    Cat.advanced,
    Level.university,
    'Ефективна маса|Effective mass',
    'В кристал електронът се ускорява така, сякаш има друга маса. Близо до върха на зоната тя е дори отрицателна – затова говорим за дупки.|In a crystal an electron accelerates as if it had a different mass. Near the top of the band it is even negative – hence the notion of holes.',
    'Едномерна зона E = −2t·cos ka; в три измерения масата е тензор.|One-dimensional band E = −2t·cos ka; in three dimensions the mass is a tensor.',
    src: 'kittel:8',
    formula: r'\frac{1}{m^*} = \frac{1}{ħ^2} \frac{d^2 E}{dk^2}',
    tags: 'дупка кривина зона полупроводник подвижност',
    demos: [
      sc(
        '''
        t|енергия на прескачане|hopping energy|eV|1|0.05|5
        a|период|period|nm|0.5|0.1|1
        q|фаза ka|phase ka|°|30|-180|180
        E|електрично поле|electric field|kV/m|10|0|1000''',
        r'''
        m_0|маса на дъното на зоната|mass at the band bottom|kg|\frac{ħ^2}{2 t a^2}
        k|спрямо масата на свободен електрон|relative to the free electron||\frac{m_0}{m_e}
        w|обратна ефективна маса|inverse effective mass|1/kg|\frac{\cos(q)}{m_0}|Отрицателна над средата на зоната.|Negative above the middle of the band.
        A|ускорение от силата eE|acceleration from the force eE|m/s²|e E w''',
        x: 'q',
        y: 'w',
        draw: (s) {
          final q = s['q'];
          Offset at(double x) => Offset(240 + 34 * x, 96 + 40 * cos(x));
          s.poly([for (var i = -40; i <= 40; i++) at(i * pi / 40)], C.teal);
          final c = cos(q);
          s.poly([for (var i = -10; i <= 10; i++) at(q) + Offset(i * 3.4, (sin(q) * 40 * i * .1) - c * 40 * sq(i * .1) / 2)], C.orange, w: 2.5);
          s.ball(at(q), 6, C.yellow);
          s.vec(at(q) - const Offset(0, 22), 40 * c + .01, 0, c > 0 ? C.green : C.red, w: 3);
          vals(s, ['k', 'w', 'A']);
        },
      ),
    ],
  ),
  en(
    'cm.blochosc',
    Cat.advanced,
    Level.advanced,
    'Блохови осцилации|Bloch oscillations',
    'В идеална решетка постоянното поле не ускорява електрона безкрайно, а го кара да трепти напред-назад.|In a perfect lattice a constant field does not accelerate the electron forever but makes it oscillate back and forth.',
    'Идеална решетка, постоянно поле, без разсейване.|Perfect lattice, constant field, no scattering.',
    limits: 'В обикновен метал електронът се удря много преди един период; наблюдава се в свръхрешетки и студени атоми.|In an ordinary metal the electron scatters long before one period; observed in superlattices and cold atoms.',
    src: 'kittel:8',
    formula: r'ω = \frac{e E a}{ħ}',
    tags: 'свръхрешетка терахерц студени атоми зона',
    demos: [
      sc(
        '''
        E|поле|field|MV/m|1|0.01|20|log
        a|период на решетката|lattice period|nm|10|0.2|50|log
        W|ширина на зоната|bandwidth|meV|40|1|5000|log
        τ|време между ударите|time between collisions|ps|0.5|0.01|100|log''',
        r'''
        ω|честота|frequency|rad/s|\frac{e E a}{ħ}
        T|период|period|s|\frac{2 π}{ω}
        L|размах на движението|extent of the motion|m|\frac{W}{e E}
        k|трептения до удар ωτ (нужно > 1)|oscillations before a collision ωτ (needs > 1)||ω τ''',
        draw: (s) {
          final f = s.t * 1.6, x = 200 - 110 * cos(f), q = (f / pi + 1) % 2 - 1;
          for (var i = 0; i < 12; i++) {
            s.ball(Offset(35 + 30.0 * i, 110), 5, C.red);
          }
          s.ball(Offset(x, 90), 8, C.blue, '−');
          s.arrow(const Offset(330, 60), const Offset(270, 60), C.orange, label: 'E');
          final pl = s.plot(const Rect.fromLTWH(56, 150, 324, 112), -1, 1, -1.2, 1.2, x: 'ka / π', y: 'E(k)');
          pl.fn((z) => -cos(pi * z), C.teal);
          pl.dot(q, -cos(pi * q), C.yellow);
          s.text(s.val('T'), const Offset(12, 10), c: C.yellow);
          s.text(s.val('L'), const Offset(140, 10), c: C.teal);
          s.text(s.val('k'), const Offset(270, 10), c: s['k'] > 1 ? C.green : C.red);
        },
      ),
    ],
  ),
  en(
    'cm.phonons',
    Cat.advanced,
    Level.university,
    'Фонони|Phonons',
    'Трептенията на решетката са вълни. При еднакви атоми има само акустичен клон, а при два вида – и оптичен, в който съседите се движат насрещно.|Lattice vibrations are waves. Identical atoms give only an acoustic branch; two kinds also give an optical one in which neighbours move oppositely.',
    'Едномерна верига, хармонични сили между съседи, период a на двойката.|One-dimensional chain, harmonic nearest-neighbour forces, pair period a.',
    limits: 'При m₁ = m₂ „оптичният“ клон е просто прегънат акустичен на едноатомна верига с период a/2.|For m₁ = m₂ the “optical” branch is just the folded acoustic branch of a monatomic chain with period a/2.',
    src: 'kittel:4',
    formula: r'ω^2 = C (\frac{1}{m_1} + \frac{1}{m_2}) - C \sqrt{S}',
    tags: 'акустичен оптичен клон двуатомна верига звук',
    demos: [
      sc(
        '''
        C|силова константа|force constant|N/m|30|1|200
        m_1|първа атомна маса|first atomic mass|g/mol|23|1|250
        m_2|втора атомна маса|second atomic mass|g/mol|35.5|1|250
        a|период|period|nm|0.56|0.2|1
        q|фаза ka|phase ka|°|60|1|180''',
        r'''
        s|сума на обратните маси|sum of inverse masses|1/kg|N_A (\frac{1}{m_1} + \frac{1}{m_2})
        D|корен в решението|root in the solution|1/kg|\sqrt{s^2 - \frac{4 N_A^2 (\sin(\frac{q}{2}))^2}{m_1 m_2}}
        ω_a|акустичен клон|acoustic branch|rad/s|\sqrt{C (s - D)}
        ω_o|оптичен клон|optical branch|rad/s|\sqrt{C (s + D)}
        v|скорост на звука (дълги вълни)|speed of sound (long waves)|m/s|a \sqrt{\frac{C N_A}{2 (m_1 + m_2)}}''',
        draw: (s) {
          final m = s['m_1'], M = s['m_2'], q = s['q'], wm = sqrt(2 * s['C'] * s['s']);
          final pl = s.plot(const Rect.fromLTWH(56, 156, 324, 108), 0, 1, 0, 1.1, x: 'ka / π', y: 'ω / ω_m');
          double w(double x, int g) =>
              sqrt(max(0, s['C'] * (s['s'] + g * sqrt(max(0, s['s'] * s['s'] - 4 * 6.02214076e23 * 6.02214076e23 * sq(sin(x * pi / 2)) / m / M))))) /
              wm;
          pl.fn((x) => w(x, -1), C.teal);
          pl.fn((x) => w(x, 1), C.orange);
          pl.dot(q / pi, s['ω_a'] / wm, C.teal);
          pl.dot(q / pi, s['ω_o'] / wm, C.orange);
          for (final (y, om, c, n) in [
            (66.0, s['ω_a'], C.teal, tr('акустичен', 'acoustic')),
            (122.0, s['ω_o'], C.orange, tr('оптичен', 'optical')),
          ]) {
            // Отношение на амплитудите от уравнението за движение на първия атом.
            final r = (2 * s['C'] - m / 6.02214076e23 * om * om) / (2 * s['C'] * max(.02, cos(q / 2)).toDouble()),
                k = 9 / max(1, r.abs()),
                v = 1.2 + 2 * om / wm;
            for (var i = 0; i < 14; i++) {
              final z = (i.isEven ? 1 : r) * k * cos(q * i / 2 - v * s.t);
              s.ball(Offset(24 + 27.0 * i + z, y), i.isEven ? 5 : 7, i.isEven ? C.blue : C.red);
            }
            s.text(n, Offset(388, y - 24), align: 1, c: c, size: 10);
          }
          s.text(s.val('ω_a'), const Offset(12, 10), c: C.teal);
          s.text(s.val('ω_o'), const Offset(160, 10), c: C.orange);
        },
      ),
    ],
  ),
  en(
    'cm.landaulevels',
    Cat.advanced,
    Level.advanced,
    'Нива на Ландау|Landau levels',
    'В силно магнитно поле електроните могат да обикалят само с определени енергии – равноотдалечени като стъпала.|In a strong magnetic field electrons may circle only with certain energies, evenly spaced like steps.',
    'Орбитално движение напречно на полето, без спин; движението по полето е отделно.|Orbital motion across the field, no spin; motion along the field is separate.',
    src: 'kittel:9 griffq:4',
    formula: r'E_n = ħ ω_c (n + \frac{1}{2})',
    tags: 'циклотронна честота квантов хол магнитна дължина',
    demos: [
      sc(
        '''
        B|магнитно поле|magnetic field|T|10|0.1|40
        k|ефективна маса спрямо m_e (GaAs: 0,067)|effective mass in m_e (GaAs: 0.067)||0.067|0.01|2|log
        n|номер на нивото|level number||0|0|8|int
        T|температура|temperature|K|4|0.1|300|log''',
        r'''
        ω_c|циклотронна честота|cyclotron frequency|rad/s|\frac{e B}{k m_e}
        E_n|енергия на нивото|level energy|J|ħ ω_c (n + \frac{1}{2})
        l|магнитна дължина|magnetic length|m|\sqrt{\frac{ħ}{e B}}
        N|състояния на ниво и площ|states per level and area|1/m²|\frac{e B}{h}
        z|отношение ħω/kT (нужно ≫ 1)|ratio ħω/kT (needs ≫ 1)||\frac{ħ ω_c}{k_B T}''',
        x: 'B',
        y: 'E_n',
        draw: (s) {
          final d = clamp01(s['B'] / 40) * 90 + 6;
          for (var n = 0; n < 12; n++) {
            final y = 146 - d * (n + .5) * .6;
            if (y < 40) break;
            s.line(Offset(170, y), Offset(230, y), n == s['n'].round() ? C.yellow : C.teal, n == s['n'].round() ? 3.5 : 2);
          }
          final r = min(44.0, 14 * sqrt(2 * s['n'] + 1)), a = s.t * 3;
          const o = Offset(320, 92);
          s.circle(o, r, C.line);
          s.ball(o + Offset(cos(a), sin(a)) * r, 5, C.blue, '−');
          vals(s, ['E_n', 'l', 'N', 'z']);
        },
      ),
    ],
  ),
  en(
    'qu.aharonovbohm',
    Cat.quantum,
    Level.advanced,
    'Ефект на Ахаронов–Бом|Aharonov–Bohm effect',
    'Интерференчните ивици се местят от магнитен поток, до който електронът никога не се докосва – въздейства потенциалът, а не полето.|Interference fringes shift because of a magnetic flux the electron never touches: the potential acts, not the field.',
    'Полето е затворено в соленоида и е нула по двата пътя.|The field is confined to the solenoid and vanishes along both paths.',
    src: 'griffq:11 feyn',
    formula: r'Δφ = \frac{e Φ}{ħ}',
    tags: 'векторен потенциал соленоид фаза поток квант',
    demos: [
      sc(
        '''
        B|поле в соленоида|field inside the solenoid|mT|1|-10|10
        r|радиус на соленоида|solenoid radius|µm|1|0.1|3
        d|разстояние между процепите|slit separation|µm|10|7|50
        λ|дължина на вълната на електрона|electron wavelength|pm|5|1|50
        L|разстояние до екрана|distance to the screen|m|1|0.1|3''',
        r'''
        Φ|магнитен поток|magnetic flux|Wb|π r^2 B
        φ|фазова разлика|phase difference|rad|\frac{e Φ}{ħ}
        w|разстояние между ивиците|fringe spacing|m|\frac{λ L}{d}
        x|изместване на ивиците|fringe shift|m|\frac{φ w}{2 π}|Обвивката на картината не се мести.|The envelope of the pattern does not move.
        n|изместване в брой ивици|shift in fringes||\frac{Φ e}{h}''',
        draw: (s) {
          const a = Offset(30, 150);
          final f = s['φ'];
          s.line(const Offset(130, 60), const Offset(130, 118), C.steel, 4);
          s.line(const Offset(130, 128), const Offset(130, 172), C.steel, 4);
          s.line(const Offset(130, 182), const Offset(130, 240), C.steel, 4);
          s.ball(a, 6, C.blue, '−');
          for (final (y, k) in [(123.0, 0.0), (177.0, 1.0)]) {
            s.poly([a, Offset(130, y), const Offset(300, 150)], C.line, w: 1);
            final u = s.t * .6 % 1,
                p = u < .4 ? Offset.lerp(a, Offset(130, y), u / .4)! : Offset.lerp(Offset(130, y), const Offset(300, 150), (u - .4) / .6)!;
            s.circle(p, 7, k == 0 ? C.teal : C.orange, w: 2);
          }
          s.circle(const Offset(152, 150), 10, C.violet.withValues(alpha: .4 + .5 * clamp01(s['B'].abs() * 100)), fill: true);
          s.text('Φ', const Offset(152, 142), align: 0, bold: true);
          final pts = <Offset>[];
          for (var y = -90.0; y <= 90; y += 1) {
            final i = sq(cos(pi * y / 26 - f / 2)) * exp(-y * y / 2600);
            pts.add(Offset(304 + 70 * i, 150 + y));
            s.line(Offset(296, 150 + y), Offset(302, 150 + y), C.yellow.withValues(alpha: i), 1.5);
          }
          s.poly(pts, C.yellow);
          s.text(s.val('n'), const Offset(12, 10), c: C.yellow);
          s.text(s.val('φ'), const Offset(150, 10), c: C.violet);
          s.text(s.val('x'), const Offset(280, 10), c: C.dim);
        },
      ),
    ],
  ),
  en(
    'cm.dehaas',
    Cat.advanced,
    Level.advanced,
    'Осцилации на де Хаас–ван Алфен|de Haas–van Alphen oscillations',
    'Намагнитеността на чист метал трепти, когато полето расте – равномерно по 1/B. От периода се измерва повърхнината на Ферми.|The magnetisation of a pure metal oscillates as the field grows, evenly in 1/B. The period measures the Fermi surface.',
    'Ниска температура, силно поле (ωτ ≫ 1); тук повърхнината е сфера.|Low temperature, strong field (ωτ ≫ 1); here the Fermi surface is a sphere.',
    src: 'kittel:9',
    formula: r'F = \frac{ħ A}{2 π e}',
    tags: 'онсагер квантови осцилации метал намагнитеност',
    demos: [
      sc(
        '''
        n|концентрация на електроните (Cu: 8,5×10²⁸)|electron density (Cu: 8.5×10²⁸)|1/m³|1e27|1e26|1e29|log
        B|магнитно поле|magnetic field|T|10|1|40
        T|температура|temperature|K|1|0.1|20|log''',
        r'''
        k_F|вълново число на Ферми|Fermi wavenumber|1/m|(3 π^2 n)^{\frac{1}{3}}
        A|най-голямо сечение|extremal cross-section|1/m²|π k_F^2
        F|честота|frequency|T|\frac{ħ A}{2 π e}
        p|период по 1/B|period in 1/B|1/T|\frac{1}{F}
        x|температурен параметър|temperature parameter||\frac{2 π^2 k_B T m_e}{ħ e B}
        R|отслабване от температурата|thermal damping||\frac{x}{\sinh(x)}''',
        draw: (s) {
          final f0 = 260.0, z = 2 * pi * pi * 1.380649e-23 * s['T'] * 9.109e-31 / 1.0546e-34 / 1.602e-19;
          final pl = s.plot(const Rect.fromLTWH(56, 70, 324, 190), .03, .3, -1.1, 1.1, x: '1/B, T⁻¹', y: 'M');
          pl.fn(
            (u) {
              final x = z * u, r = x > 30 ? 0.0 : 2 * x / (exp(x) - exp(-x));
              return r * sin(2 * pi * f0 * u) * .9;
            },
            C.teal,
            n: 900,
          );
          pl.vline(.03 + .27 * sweep(s.t, 8), C.yellow);
          s.text(s.val('F'), const Offset(12, 10), c: C.yellow);
          s.text(s.val('p'), const Offset(150, 10), c: C.teal);
          s.text(s.val('R'), const Offset(290, 10), c: C.orange);
          s.caption(tr('Гъстотата на трептенията е намалена, за да се виждат', 'The oscillations are drawn less dense so that they are visible'));
        },
      ),
    ],
  ),
  en(
    'cm.graphene',
    Cat.advanced,
    Level.advanced,
    'Графен|Graphene',
    'В лист от един слой въглерод електроните се държат като частици без маса: енергията им расте право пропорционално на импулса.|In a single layer of carbon electrons behave like massless particles: their energy grows in direct proportion to momentum.',
    'Близо до точката на Дирак в идеален графен (qa ≪ 1).|Close to the Dirac point in ideal graphene (qa ≪ 1).',
    limits:
        'Далеч от точката на Дирак зоната се изкривява и линейният закон не важи.|Far from the Dirac point the band bends and the linear law fails.',
    src: 'kittel:18',
    formula: r'E = ħ v_F q',
    tags: 'дирак конус въглерод безмасов двумерен',
    demos: [
      sc(
        '''
        t|енергия на прескачане|hopping energy|eV|2.8|2|3.5
        d|разстояние C–C|C–C distance|pm|142|130|160
        q|отдалечаване от точката на Дирак|distance from the Dirac point|1/nm|0.5|-3|3
        B|магнитно поле|magnetic field|T|10|0.1|40''',
        r'''
        v_F|скорост на Ферми|Fermi velocity|m/s|\frac{3 t d}{2 ħ}
        E|енергия (линеен закон)|energy (linear law)|J|ħ v_F ¦q¦
        N|концентрация при това запълване|density at this filling|1/m²|\frac{q^2}{π}
        E_1|първо ниво на Ландау|first Landau level|J|v_F \sqrt{2 e ħ B}|Много по-високо, отколкото при обикновени електрони.|Much higher than for ordinary electrons.''',
        x: 'q',
        y: 'E',
        draw: (s) {
          const o = Offset(150, 88);
          const a = 17.0;
          for (var i = -3; i < 6; i++) {
            for (var j = -3; j < 4; j++) {
              final c = o + Offset(i * a * sqrt(3) + (j.isOdd ? a * sqrt(3) / 2 : 0), j * a * 1.5);
              if (c.dx < 130 || c.dy < 48 || c.dx > 260 || c.dy > 150) continue;
              s.poly([for (var k = 0; k < 6; k++) c + Offset(sin(k * pi / 3), cos(k * pi / 3)) * a], C.steel, close: true, w: 1.6);
            }
          }
          const p = Offset(330, 88);
          for (final g in [-1.0, 1.0]) {
            s.poly(
              [p, p + Offset(-36, -50 * g), p + Offset(36, -50 * g)],
              (g > 0 ? C.orange : C.blue).withValues(alpha: .35),
              close: true,
              fill: true,
            );
            s.poly([for (var i = 0; i <= 30; i++) p + Offset(36 * cos(i * pi / 15), -50 * g + 8 * sin(i * pi / 15))], g > 0 ? C.orange : C.blue);
          }
          final h = 50 * clamp01(s['q'].abs() / 3e9), f = s.t;
          s.ball(p + Offset(36 * h / 50 * cos(f), -h + 8 * h / 50 * sin(f)), 5, C.yellow);
          vals(s, ['E', 'v_F', 'E_1']);
        },
      ),
    ],
  ),
  en(
    'cm.peierls',
    Cat.advanced,
    Level.advanced,
    'Неустойчивост на Пайерлс|Peierls instability',
    'Полузапълнена верига от атоми сама се групира по двойки: електроните печелят повече енергия, отколкото струва разместването.|A half-filled chain of atoms pairs up by itself: the electrons gain more energy than the displacement costs.',
    'Едномерна верига, полузапълнена зона, T = 0; връзките стават t(1 + δ) и t(1 − δ).|One-dimensional chain, half-filled band, T = 0; the bonds become t(1 + δ) and t(1 − δ).',
    src: 'kittel:14',
    formula: r'E_g = 4 t δ',
    tags: 'димеризация полиацетилен метал изолатор верига',
    demos: [
      sc(
        '''
        t|енергия на прескачане|hopping energy|eV|2.5|0.1|5
        δ|степен на групиране|dimerisation||0.1|0.001|0.6
        κ|цена на разместването κ/t|displacement cost κ/t||3|1|8''',
        r'''
        #Енергия на електроните|Electron energy|E_e = -\frac{2 t}{π} ∫ \sqrt{\cos^2 q + δ^2 \sin^2 q} dq|На атом, от 0 до π, за двата спина заедно.|Per atom, from 0 to π, both spins together.
        E_e|електронна енергия на атом|electron energy per atom|J|=
        E_l|еластична енергия на атом|elastic energy per atom|J|\frac{κ t δ^2}{2}
        E_t|обща промяна спрямо равна верига|total change from the uniform chain|J|E_e + E_l + \frac{4 t}{π}
        E_g|забранена зона|energy gap|J|4 t δ''',
        fn: {'E_e': (v) => _ssh(v['t'], v['δ'])},
        x: 'δ',
        y: 'E_t',
        draw: (s) {
          final d = 9 * clamp01(s['δ'] / .3) * smooth(0, 1, sweep(s.t, 2, 3));
          for (var i = 0; i < 12; i++) {
            final x = 36 + 30.0 * i + (i.isEven ? d : -d), n = 36 + 30.0 * (i + 1) + (i.isEven ? -d : d);
            if (i < 11) s.line(Offset(x, 110), Offset(n, 110), i.isEven ? C.orange : C.line, i.isEven ? 2 + d * .4 : 2 - d * .12);
            s.ball(Offset(x, 110), 7, C.blue);
          }
          s.text(qv(s, 'E_t'), const Offset(12, 14), c: s['E_t'] < 0 ? C.green : C.red);
          s.text(qv(s, 'E_g'), const Offset(200, 14), c: C.yellow);
          s.text(
            s['E_t'] < 0 ? tr('групирането е изгодно', 'dimerisation pays off') : tr('групирането е неизгодно', 'dimerisation costs too much'),
            const Offset(12, 34),
            c: C.dim,
          );
        },
      ),
    ],
  ),
  en(
    'cm.miller',
    Cat.advanced,
    Level.university,
    'Индекси на Милър|Miller indices',
    'Три цели числа показват как е наклонена равнина в кристал. Те са обратни на отсечките по осите.|Three integers tell how a plane in a crystal is tilted. They are the reciprocals of the axis intercepts.',
    'Кубична решетка; нула означава равнина, успоредна на оста.|Cubic lattice; zero means the plane is parallel to that axis.',
    src: 'kittel:1 callister:3',
    formula: r'd = \frac{a}{\sqrt{h^2 + k^2 + l^2}}',
    tags: 'кристална равнина hkl междуплоскостно брег дифракция',
    demos: [
      sc(
        '''
        H|индекс h|index h||1|1|3|int
        K|индекс k|index k||1|0|3|int
        L|индекс l|index l||1|0|3|int
        a|страна на клетката (Al)|cell edge (Al)|nm|0.405|0.3|1
        λ|рентгенова вълна (Cu Kα: 0,154)|X-ray wavelength (Cu Kα: 0.154)|nm|0.1|0.05|0.11''',
        r'''
        d|разстояние между равнините|plane spacing|m|\frac{a}{\sqrt{H^2 + K^2 + L^2}}
        θ|ъгъл на Браг (първи порядък)|Bragg angle (first order)|°|\arcsin(\frac{λ}{2 d})
        x|отсечка по първата ос|intercept on the first axis|m|\frac{a}{H}
        φ|наклон на нормалата към третата ос|angle of the normal to the third axis|°|\arccos(\frac{L}{\sqrt{H^2 + K^2 + L^2}})''',
        is3d: true,
        draw: (s) {
          const o = Offset(170, 190), e = [Offset(-52, 40), Offset(104, 12), Offset(0, -108)];
          Offset at(double x, double y, double z) => o + e[0] * x + e[1] * y + e[2] * z;
          for (final (a, b, c) in [(0, 0, 0), (1, 1, 0), (1, 0, 1), (0, 1, 1)]) {
            final p = at(a.toDouble(), b.toDouble(), c.toDouble());
            s.line(p, at(1.0 - a, b.toDouble(), c.toDouble()), C.line, 1.5);
            s.line(p, at(a.toDouble(), 1.0 - b, c.toDouble()), C.line, 1.5);
            s.line(p, at(a.toDouble(), b.toDouble(), 1.0 - c), C.line, 1.5);
          }
          final n = [s['H'], s['K'], s['L']];
          final m = n[0] + n[1] + n[2], lv = 1 + (s.t * .5).floor() % m.round();
          for (var q = 1; q <= m; q++) {
            // Сечения на равнината hx + ky + lz = q с ръбовете на куба.
            final pts = <List<double>>[];
            for (var ax = 0; ax < 3; ax++) {
              final b = (ax + 1) % 3, c = (ax + 2) % 3;
              if (n[ax] == 0) continue;
              for (final (u, v) in [(0, 0), (0, 1), (1, 0), (1, 1)]) {
                final t = (q - n[b] * u - n[c] * v) / n[ax];
                if (t < -1e-9 || t > 1 + 1e-9) continue;
                pts.add([0, 0, 0]..[ax] = t);
                pts.last[b] = u.toDouble();
                pts.last[c] = v.toDouble();
              }
            }
            final p = [for (final v in pts) at(v[0], v[1], v[2])];
            if (p.length < 3) continue;
            final c = p.reduce((a, b) => a + b) / p.length.toDouble();
            p.sort((a, b) => (a - c).direction.compareTo((b - c).direction));
            final col = q == lv ? C.orange : C.teal;
            s.poly(p, col.withValues(alpha: q == lv ? .45 : .12), close: true, fill: true);
            s.poly(p, col, close: true, w: q == lv ? 2 : 1);
          }
          s.text('(${s['H'].round()} ${s['K'].round()} ${s['L'].round()})', const Offset(388, 60), align: 1, c: C.orange, bold: true, size: 18);
          s.text(s.val('d'), const Offset(12, 10), c: C.yellow);
          s.text(s.val('θ'), const Offset(150, 10), c: C.teal);
          s.text(s.val('φ'), const Offset(280, 10), c: C.dim);
        },
      ),
    ],
  ),
  en(
    'cm.pointgroups',
    Cat.advanced,
    Level.university,
    'Точкова симетрия|Point symmetry',
    'Въртения и отражения, след които фигурата изглежда същата. В кристал са възможни само въртения от 1, 2, 3, 4 и 6 порядък.|Rotations and reflections that leave a shape looking the same. In a crystal only 1-, 2-, 3-, 4- and 6-fold rotations are possible.',
    'Ограничението важи за периодични кристали; молекули и квазикристали могат да имат и друга симетрия.|The restriction applies to periodic crystals; molecules and quasicrystals may have other symmetries.',
    src: 'kittel:1',
    formula: r'2 \cos \frac{2 π}{n} = m',
    tags: 'групи въртене отражение инверсия квазикристал молекули',
    demos: [
      sc(
        '''
        n|порядък на въртенето|order of the rotation||6|1|12|int''',
        r'''
        φ|ъгъл на едно въртене|rotation angle|°|\frac{2 π}{n}
        s|следа на въртенето (цяла в кристал)|trace of the rotation (integer in a crystal)||2 \cos(\frac{2 π}{n})
        k|възможно в кристал (1 – да, 0 – не)|possible in a crystal (1 yes, 0 no)||=
        N|операции с огледалата (Cₙᵥ)|operations with mirrors (Cₙᵥ)||2 n''',
        fn: {
          'k': (v) => const [1, 2, 3, 4, 6].contains(v['n'].round()) ? 1 : 0,
        },
        draw: (s) {
          final n = s['n'].round(), u = s.t % 2.4, a = 2 * pi / n * ((s.t / 2.4).floor() + smooth(0, 1, clamp01(u / 1.4)));
          const o = Offset(120, 160);
          for (var i = 0; i < n; i++) {
            final f = i * pi / n + (n.isOdd ? pi / 2 : 0);
            s.line(o + Offset(cos(f), sin(f)) * 88, o - Offset(cos(f), sin(f)) * 88, C.grid, 1, true);
          }
          for (var i = 0; i < n; i++) {
            final f = a + i * 2 * pi / n - pi / 2, d = Offset(cos(f), sin(f)), q = Offset(-d.dy, d.dx);
            final w = min(20.0, 60 * sin(pi / max(2, n)));
            s.poly(
              [o, o + d * 40 + q * w, o + d * 76, o + d * 40 - q * w],
              (i == 0 ? C.orange : C.teal).withValues(alpha: .75),
              close: true,
              fill: true,
            );
          }
          const c = Offset(300, 160);
          final ok = s['k'] == 1;
          for (final (g, col) in [(0.0, C.blue), (2 * pi / n, C.red)]) {
            for (var i = -5; i <= 5; i++) {
              for (var j = -5; j <= 5; j++) {
                final hx = n == 3 || n == 6 || !ok, p = Offset(i * 24 + (hx ? j * 12.0 : 0), j * 24 * (hx ? sqrt(3) / 2 : 1));
                final r = Offset(p.dx * cos(g) - p.dy * sin(g), p.dx * sin(g) + p.dy * cos(g));
                if (r.distance < 76) s.circle(c + r, g == 0 ? 5 : 2.6, col, fill: g != 0, w: 1.4);
              }
            }
          }
          s.text(
            ok ? tr('решетката съвпада със себе си', 'the lattice maps onto itself') : tr('решетката не съвпада', 'the lattice does not match'),
            const Offset(300, 246),
            align: 0,
            c: ok ? C.green : C.red,
            size: 10,
          );
          s.text(s.val('φ'), const Offset(12, 10), c: C.yellow);
          s.text(s.val('s'), const Offset(150, 10), c: C.teal);
          s.text(s.val('N'), const Offset(280, 10), c: C.dim);
        },
      ),
    ],
  ),
];

/// Самосъгласувано поле за 1s² с четири гаусови функции; атомни единици (енергия, ε) по кръгове.
List<(double, double)> _scf(double z) => memo('scf', [z], () {
  final k = sq((z - .3125) / 1.6875),
      a = [
        for (final x in [.298073, 1.242567, 5.782948, 38.474970]) x * k,
      ];
  final n = a.length;
  List<List<double>> mat(double Function(double a, double b) f) => [
    for (final x in a) [for (final y in a) f(x, y)],
  ];
  final S = mat((x, y) => pow(pi / (x + y), 1.5).toDouble());
  final h = mat((x, y) => 3 * x * y * pow(pi, 1.5) / pow(x + y, 2.5) - 2 * pi * z / (x + y));
  double q(int p, int r, int c, int d) => 2 * pow(pi, 2.5) / ((a[p] + a[c]) * (a[r] + a[d]) * sqrt(a[p] + a[r] + a[c] + a[d]));
  double quad(List<List<double>> m, List<double> v) {
    var t = 0.0;
    for (var i = 0; i < n; i++) {
      for (var j = 0; j < n; j++) {
        t += m[i][j] * v[i] * v[j];
      }
    }
    return t;
  }

  // Най-ниското решение на F·C = ε·S·C с обратна итерация.
  (List<double>, double) low(List<List<double>> f) {
    final sh = -z * z;
    var v = List.filled(n, 1.0);
    for (var it = 0; it < 80; it++) {
      final m = [
        for (var i = 0; i < n; i++)
          [
            for (var j = 0; j < n; j++) f[i][j] - sh * S[i][j],
            [for (var j = 0; j < n; j++) S[i][j] * v[j]].reduce((a, b) => a + b),
          ],
      ];
      for (var c = 0; c < n; c++) {
        for (var i = 0; i < n; i++) {
          if (i == c) continue;
          final g = m[i][c] / m[c][c];
          for (var j = c; j <= n; j++) {
            m[i][j] -= g * m[c][j];
          }
        }
      }
      v = [for (var i = 0; i < n; i++) m[i][n] / m[i][i]];
      final nn = sqrt(quad(S, v));
      v = [for (final x in v) x / nn];
    }
    return (v, quad(f, v));
  }

  var (c, e) = low(h);
  List<List<double>> fock() => [
    for (var p = 0; p < n; p++)
      [
        for (var r = 0; r < n; r++)
          () {
            var g = h[p][r];
            for (var i = 0; i < n; i++) {
              for (var j = 0; j < n; j++) {
                g += q(p, i, r, j) * c[i] * c[j];
              }
            }
            return g;
          }(),
      ],
  ];
  final out = <(double, double)>[];
  for (var it = 0; it <= 20; it++) {
    final f = fock();
    out.add((quad(h, c) + quad(f, c), it == 0 ? e : quad(f, c)));
    (c, e) = low(f);
  }
  return out;
});

/// P(възбуден) за кохерентно поле със среден брой фотони [n], време gt = [x].
double _jc(double n, double x) {
  var p = exp(-n), s = 0.0;
  for (var i = 0; i < 140; i++) {
    s += p * cos(2 * x * sqrt(i + 1.0));
    p *= n / (i + 1);
  }
  return (1 + s) / 2;
}

/// Твърда сфера: (σ, Im f(0)) по парциални вълни.
(double, double) _hard(double k, double a) {
  final x = k * a;
  var j0 = sin(x) / x, j1 = sin(x) / x / x - cos(x) / x, y0 = -cos(x) / x, y1 = -cos(x) / x / x - sin(x) / x, s = 0.0, f = 0.0;
  for (var l = 0; l < 60; l++) {
    final d = j0 * j0 / (j0 * j0 + y0 * y0), t = atan(j0 / y0);
    s += (2 * l + 1) * d;
    f += (2 * l + 1) * (1 - cos(2 * t)) / 2;
    if (d < 1e-18) break;
    final j2 = (2 * l + 3) / x * j1 - j0, y2 = (2 * l + 3) / x * y1 - y0;
    j0 = j1;
    j1 = j2;
    y0 = y1;
    y1 = y2;
  }
  return (4 * pi / k / k * s, f / k);
}

/// Вероятност за 0 при Боб: резултатите 1 и 3 искат X, 2 и 3 искат Z.
double _tele(double th, int m, bool fix) {
  var a = cos(th / 2), b = sin(th / 2);
  void x() => (a, b) = (b, a);
  if (m & 1 == 1) x();
  if (m & 2 == 2) b = -b;
  if (fix && m & 2 == 2) b = -b;
  if (fix && m & 1 == 1) x();
  return a * a;
}

double _kp(double p, double c, double a, double b) => bisect((x) => cos(x) + p * sin(x) / x - c, a, b);

/// Електрони на атом за E ≤ x·t в квадратна решетка; x = sin² маха корена в краищата.
double _fill(double x) {
  if (x <= -4) return 0;
  if (x >= 4) return 2;
  if (x > 0) return 2 - _fill(-x);
  final m = acos((-x / 2 - 1).clamp(-1.0, 1.0));
  double f(double u) => acos((-x / 2 - cos(m * sq(sin(u)))).clamp(-1.0, 1.0)) * m * sin(2 * u);
  return 2 / pi / pi * simpson(f, 0, pi / 2, 2000);
}

double _ssh(double t, double d) => -2 * t / pi * simpson((q) => sqrt(sq(cos(q)) + sq(d * sin(q))), 0, pi, 20000);

/// Отрязва многоъгълника с полуравнината „по-близо до началото“.
List<Offset> _half(List<Offset> p, Offset m, Offset n) {
  double d(Offset q) => (q - m).dx * n.dx + (q - m).dy * n.dy;
  final out = <Offset>[];
  for (var i = 0; i < p.length; i++) {
    final a = p[i], b = p[(i + 1) % p.length], da = d(a), db = d(b);
    if (da <= 0) out.add(a);
    if (da * db < 0) out.add(Offset.lerp(a, b, da / (da - db))!);
  }
  return out;
}
