import 'dart:math' show Random;

import 'compact.dart';
import 'draw.dart';
import 'dsl.dart';

/// PhysiLab 3.1 · предложения 594–622: статистическа физика и механика на флуидите.
final v31StatPhys = <Entry>[
  en(
    'st.ensembles',
    Cat.thermo,
    Level.advanced,
    'Статистически ансамбли|Statistical ensembles',
    'Три начина да опишем система: изолирана, в топлинен контакт или обменяща и частици. При много частици дават един и същ резултат.|Three ways to describe a system: isolated, in thermal contact, or also exchanging particles. For many particles they agree.',
    'Микроканоничен: E, V, N; каноничен: T, V, N; голям каноничен: T, V, μ.|Microcanonical: E, V, N; canonical: T, V, N; grand canonical: T, V, μ.',
    limits: 'Равенството важи в термодинамична граница и далеч от фазов преход.|The agreement holds in the thermodynamic limit and away from phase transitions.',
    src: 'feyn',
    formula: r'p_i = \frac{\e{-\frac{E_i}{k_B T}}}{Z}',
    tags: 'микроканоничен каноничен флуктуации разпределение',
    demos: [
      sc(
        '''
        T|температура|temperature|K|300|10|2000
        N|брой атоми|number of atoms||100|1|1e6|log''',
        r'''
        E|средна енергия|mean energy|J|\frac{3}{2} N k_B T
        σ|флуктуация на енергията (каноничен)|energy fluctuation (canonical)|J|k_B T \sqrt{\frac{3 N}{2}}
        k|относителна флуктуация|relative fluctuation||\frac{σ}{E}|Намалява като 1/√N; в микроканоничния ансамбъл е нула.|Falls as 1/√N; in the microcanonical ensemble it is zero.''',
        draw: (s) {
          final n = s['N'].clamp(1, 400).toDouble(),
              w = 1 / sqrt(1.5 * n),
              pl = s.plot(const Rect.fromLTWH(56, 150, 324, 112), 0, 2, 0, 1.15, x: 'E / ⟨E⟩', y: 'p');
          final a = 1.5 * n, e0 = (a - 1) / a;
          pl.fn((x) => x <= 0 ? 0 : (a > 1 ? exp((a - 1) * log(x / e0) - a * (x - e0)) : exp(-x)), C.teal);
          pl.vline(1, C.orange);
          for (final (x, n, c) in [
            (20.0, tr('изолирана', 'isolated'), C.orange),
            (150.0, tr('топлинен контакт', 'thermal contact'), C.teal),
            (280.0, tr('и обмен на частици', 'also particle exchange'), C.violet),
          ]) {
            final r = Rect.fromLTWH(x, 56, 100, 60);
            s.rect(r, c, w: x > 200 ? 1 : 3, round: 3);
            gas(s, r.deflate(4), 14, x < 100 ? 30 : 30 + 10 * sin(s.t * 2 + x), c, seed: x.toInt(), size: 3);
            s.text(n, Offset(x + 50, 118), align: 0, c: C.dim, size: 10);
          }
          s.text(s.val('E'), const Offset(12, 10), c: C.yellow);
          s.text(s.val('k'), const Offset(200, 10), c: C.yellow);
          s.text(w > .5 ? tr('широко', 'broad') : tr('тясно', 'narrow'), const Offset(388, 10), align: 1, c: C.dim);
        },
      ),
    ],
  ),
  en(
    'st.partition',
    Cat.thermo,
    Level.university,
    'Статистическа сума (две нива)|Partition function (two levels)',
    'Статистическата сума показва колко нива са достъпни при дадена температура. От нея се получават енергията, ентропията и топлоемкостта.|The partition function tells how many levels are accessible at a given temperature. Energy, entropy and heat capacity follow from it.',
    'Топлинно равновесие; две нива с изроденост g₀ и g₁.|Thermal equilibrium; two levels with degeneracies g₀ and g₁.',
    src: 'feyn kittel',
    formula: r'Z = g_0 + g_1 \e{-\frac{Δ}{k_B T}}',
    tags: 'шотки топлоемкост болцман нива',
    demos: [
      sc(
        '''
        Δ|разлика между нивата|level spacing|meV|1|0.01|100|log
        T|температура|temperature|K|5|0.5|50
        g_0|изроденост долу|lower degeneracy||1|1|6|int
        g_1|изроденост горе|upper degeneracy||1|1|6|int''',
        r'''
        Z|статистическа сума|partition function||g_0 + g_1 \e{-\frac{Δ}{k_B T}}
        p_1|дял на горното ниво|upper-level population||\frac{g_1 \e{-\frac{Δ}{k_B T}}}{Z}
        U|средна енергия|mean energy|J|p_1 Δ
        C|топлоемкост на частица|heat capacity per particle|J/K|k_B (\frac{Δ}{k_B T})^2 p_1 (1 - p_1)|Върхът на Шотки: при ниска и висока температура клони към нула.|Schottky peak: it vanishes at low and high temperature.''',
        x: 'T',
        y: 'C',
        draw: (s) {
          for (final (y, p, g) in [(132.0, 1 - s['p_1'], s['g_0']), (66.0, s['p_1'], s['g_1'])]) {
            for (var i = 0; i < g; i++) {
              s.line(Offset(180 + 32.0 * i, y), Offset(206 + 32.0 * i, y), C.line, 2);
            }
            final n = (p * 24).round();
            for (var i = 0; i < n; i++) {
              s.ball(Offset(186 + (i % (g * 3)) * 32 / 3, y - 7 - (i ~/ (g * 3)) * 7 - 1.2 * sin(s.t * 4 + i).abs()), 3, C.teal);
            }
          }
          vals(s, ['Z', 'p_1', 'C']);
        },
      ),
    ],
  ),
  en(
    'st.gasheat',
    Cat.thermo,
    Level.university,
    'Топлоемкост на двуатомен газ|Heat capacity of a diatomic gas',
    'При затопляне молекулите започват първо да се въртят, а после и да трептят – топлоемкостта расте на стъпала.|On heating, molecules first start to rotate and then to vibrate – the heat capacity rises in steps.',
    'Идеален газ, твърд ротатор + хармонично трептене. Ротационната сума не отчита ядрения спин.|Ideal gas, rigid rotor + harmonic vibration. The rotational sum ignores nuclear spin.',
    limits: 'За H₂ при ниска температура орто/пара-формите дават друга форма на стъпалото.|For H₂ at low temperature the ortho/para forms change the shape of the step.',
    src: 'feyn up2:2',
    formula: r'C_V = C_t + C_r + C_v',
    tags: 'ротация вибрация степени на свобода n2 h2',
    demos: [
      sc(
        '''
        T|температура|temperature|K|300|5|6000|log
        θ_r|ротационна температура (N₂: 2,88)|rotational temperature (N₂: 2.88)|K|2.88|1|90|log
        θ_v|вибрационна температура (N₂: 3393)|vibrational temperature (N₂: 3393)|K|3393|300|6500''',
        r'''
        C_t|от движението|translation|J/(mol·K)|\frac{3}{2} R
        #Въртене|Rotation|C_r = R (⟨x^2⟩ - ⟨x⟩^2),  x = J (J + 1) \frac{θ_r}{T}|Средните са по всички нива J с изроденост 2J + 1.|Averages over all levels J with degeneracy 2J + 1.
        C_r|от въртенето|rotation|J/(mol·K)|=
        C_v|от трептенето|vibration|J/(mol·K)|R (\frac{\frac{θ_v}{2 T}}{\sinh(\frac{θ_v}{2 T})})^2
        C_V|общо при постоянен обем|total at constant volume|J/(mol·K)|C_t + C_r + C_v''',
        fn: {'C_r': (v) => 8.314462618 * _rot(v['θ_r'] / v['T'])},
        draw: (s) {
          final pl = s.plot(const Rect.fromLTWH(56, 150, 324, 112), .7, 3.8, 0, 4, x: 'lg T', y: 'C_V / R');
          double v(num t) {
            final x = s['θ_v'] / t / 2.0;
            return x > 300 ? 0 : sq(x / sinhx(x));
          }

          pl.fn((x) => 1.5 + _rot(s['θ_r'] / pow(10, x)) + v(pow(10, x)), C.teal);
          pl.dot(log(s['T']) / ln10, s['C_V'] / 8.314462618, C.yellow);
          final a = s.t * (s['C_r'] > 2 ? 2.4 : .15),
              d = 30 + (s['C_v'] > .5 ? 7 * sin(s.t * 9) * s['C_v'] / 8.3 : 0.0),
              u = Offset(cos(a), sin(a) * .8) * d,
              o = Offset(210 + 30 * sin(s.t * .7), 80);
          s.line(o - u, o + u, C.steel, 4);
          s.ball(o - u, 13, C.blue, 'N');
          s.ball(o + u, 13, C.blue, 'N');
          vals(s, ['C_V', 'C_r', 'C_v']);
        },
      ),
    ],
  ),
  en(
    'st.debye',
    Cat.thermo,
    Level.university,
    'Топлоемкост по Дебай|Debye heat capacity',
    'Топлоемкостта на твърдо тяло пада при студ като T³, а при топло достига 3R за мол.|The heat capacity of a solid falls as T³ in the cold and reaches 3R per mole when warm.',
    'Акустични фонони с граница Θ_D; изотропно тяло, един атом в клетка.|Acoustic phonons with cut-off Θ_D; isotropic solid with one atom per cell.',
    limits: 'При метали под няколко келвина се добавя и електронен член γT.|In metals below a few kelvin an electronic term γT is added.',
    src: 'kittel:5',
    formula: r'C_V = 9 R (\frac{T}{Θ})^3 ∫ \frac{x^4 \e{x}}{(\e{x} - 1)^2} dx',
    tags: 'дюлонг пети фонони ниски температури',
    demos: [
      sc(
        '''
        T|температура|temperature|K|100|2|600
        Θ|температура на Дебай (Cu: 343)|Debye temperature (Cu: 343)|K|343|50|2300|log''',
        r'''
        #Интеграл на Дебай|Debye integral|C = 9 R (\frac{T}{Θ})^3 ∫ \frac{x^4 \e{x}}{(\e{x} - 1)^2} dx|От 0 до Θ/T, числено.|From 0 to Θ/T, numerically.
        C|топлоемкост на мол|molar heat capacity|J/(mol·K)|=
        C_3|приближение T³|T³ approximation|J/(mol·K)|\frac{12 π^4 R}{5} (\frac{T}{Θ})^3|Важи само за T < Θ/50.|Valid only for T < Θ/50.
        k|дял от 3R|fraction of 3R||\frac{C}{3 R}''',
        fn: {'C': (v) => _debye(v['Θ'] / v['T'])},
        x: 'T',
        y: 'C',
        draw: (s) {
          final a = 1 + 7 * s['k'];
          for (var i = 0; i < 9; i++) {
            for (var j = 0; j < 4; j++) {
              final o = Offset(170 + 24.0 * i + a * .6 * sin(s.t * 5 - i * .8 + j), 40 + 28.0 * j + a * .6 * cos(s.t * 4.3 - i * .5 - j * .9));
              s.ball(o, 6, Color.lerp(C.blue, C.orange, s['k'])!);
            }
          }
          vals(s, ['C', 'k']);
        },
      ),
    ],
  ),
  en(
    'st.chempot',
    Cat.thermo,
    Level.university,
    'Химичен потенциал|Chemical potential',
    'Показва накъде ще потекат частиците: от по-висок към по-нисък химичен потенциал, докато се изравнят.|It tells which way particles flow: from higher to lower chemical potential until they are equal.',
    'Едноатомен идеален газ, класическа граница nλ³ ≪ 1.|Monatomic ideal gas, classical limit nλ³ ≪ 1.',
    src: 'feyn kittel',
    formula: r'μ = \frac{∂F}{∂N}',
    tags: 'дифузия равновесие частици дължина де бройл',
    demos: [
      sc(
        '''
        n_1|концентрация вляво|density on the left|1/m³|2e25|1e23|1e26|log
        n_2|концентрация вдясно|density on the right|1/m³|5e24|1e23|1e26|log
        T|температура|temperature|K|300|20|2000
        A|молекулна маса|molecular mass|g/mol|40|4|200''',
        r'''
        λ|топлинна дължина на вълната|thermal wavelength|m|\frac{h}{\sqrt{\frac{2 π A k_B T}{N_A}}}
        μ_1|химичен потенциал вляво|chemical potential left|J|k_B T \ln(n_1 λ^3)
        μ_2|химичен потенциал вдясно|chemical potential right|J|k_B T \ln(n_2 λ^3)
        Δμ|разлика|difference|J|μ_1 - μ_2|Знакът дава посоката на потока.|The sign gives the direction of flow.''',
        draw: (s) {
          const a = Rect.fromLTWH(40, 80, 160, 130), b = Rect.fromLTWH(200, 80, 160, 130);
          final u = 1 - exp(-(s.t % 8) * .6), m = (s['n_1'] + s['n_2']) / 2, k = 90 / max(s['n_1'], s['n_2']);
          final l = lerp(s['n_1'], m, u), r = lerp(s['n_2'], m, u);
          gas(s, a, max(1, l * k).round(), 60, C.teal, seed: 1, size: 3);
          gas(s, b, max(1, r * k).round(), 60, C.teal, seed: 2, size: 3);
          s.line(const Offset(200, 80), const Offset(200, 130), C.line, 3);
          s.line(const Offset(200, 160), const Offset(200, 210), C.line, 3);
          if ((s['Δμ'] / 1.38e-23 / s['T']).abs() > .02) {
            final d = 40.0 * s['Δμ'].sign;
            s.arrow(Offset(200 - d, 145), Offset(200 + d, 145), C.orange, w: 3);
          }
          s.text(s.val('μ_1'), const Offset(40, 218), c: C.yellow);
          s.text(s.val('μ_2'), const Offset(360, 218), align: 1, c: C.yellow);
          s.text(s.val('Δμ'), const Offset(12, 10), c: C.orange, bold: true);
          s.text(s.val('λ'), const Offset(388, 10), align: 1, c: C.dim);
        },
      ),
    ],
  ),
  en(
    'st.bec',
    Cat.thermo,
    Level.advanced,
    'Бозе–Айнщайнов кондензат|Bose–Einstein condensate',
    'Под критична температура голяма част от бозоните се събират в едно и също най-ниско състояние.|Below a critical temperature a large fraction of bosons gathers in the same lowest state.',
    'Идеален еднороден тримерен газ без взаимодействие.|Ideal uniform three-dimensional gas without interactions.',
    limits: 'В капан зависимостта е 1 − (T/T_c)³ и взаимодействията леко изместват T_c.|In a harmonic trap the law is 1 − (T/T_c)³ and interactions shift T_c slightly.',
    src: 'kittel feyn',
    formula: r'T_c = \frac{2 π ħ^2}{m k_B} (\frac{n}{2.612})^{\frac{2}{3}}',
    tags: 'студени атоми рубидий хелий свръхфлуид',
    demos: [
      sc(
        '''
        A|атомна маса (⁸⁷Rb: 86,9)|atomic mass (⁸⁷Rb: 86.9)|g/mol|86.9|4|200
        n|концентрация|density|1/m³|1e20|1e18|1e22|log
        T|температура|temperature|µK|0.2|0.001|20|log''',
        r'''
        T_c|критична температура|critical temperature|K|\frac{2 π ħ^2 N_A}{A k_B} (\frac{n}{2.612375})^{\frac{2}{3}}
        x|отношение T/T_c|ratio T/T_c||\frac{T}{T_c}
        f|дял в кондензата|condensate fraction||\frac{1 - x^{\frac{3}{2}} + ¦1 - x^{\frac{3}{2}}¦}{2}''',
        draw: (s) {
          final f = s['f'], pl = s.plot(const Rect.fromLTWH(56, 176, 324, 88), 0, 1.6, 0, 1.1, x: 'T / T_c', y: 'N₀ / N');
          pl.fn((x) => x < 1 ? 1 - pow(x, 1.5).toDouble() : 0, C.teal);
          pl.dot(min(1.6, s['x']), f, C.yellow);
          for (var i = 0; i < 160; i++) {
            final c = i < f * 160,
                r = c ? 9 * sqrt(rnd(i)) : 22 + 46 * sqrt(-log(rnd(i) * .98 + .01)) * .6,
                a = 6.283 * rnd(i, 3) + (c ? 0 : s.t * (.4 + rnd(i, 4)));
            s.circle(Offset(230 + r * cos(a), 92 + r * .85 * sin(a)), 1.8, c ? C.yellow : C.blue, fill: true);
          }
          vals(s, ['T_c', 'x', 'f']);
        },
      ),
    ],
  ),
  en(
    'st.paulilandau',
    Cat.em,
    Level.advanced,
    'Парамагнетизъм на Паули и диамагнетизъм на Ландау|Pauli paramagnetism and Landau diamagnetism',
    'Спиновете на свободните електрони леко усилват полето, а движението им по окръжности го отслабва три пъти по-малко.|The spins of free electrons slightly strengthen the field, while their circular motion weakens it by one third as much.',
    'Изроден газ от свободни електрони, слабо поле, m* = m_e.|Degenerate free electron gas, weak field, m* = m_e.',
    limits:
        'В реални метали йоните добавят диамагнетизъм, а m* променя отношението.|In real metals the ions add diamagnetism and m* changes the ratio.',
    src: 'kittel:11',
    formula: r'χ_L = -\frac{χ_P}{3}',
    tags: 'възприемчивост спин ферми метал',
    demos: [
      sc(
        '''
        n|концентрация на електроните (Na: 2,65×10²⁸)|electron density (Na: 2.65×10²⁸)|1/m³|2.65e28|1e27|2e29|log
        B|магнитно поле|magnetic field|T|1|0|20''',
        r'''
        E_F|енергия на Ферми|Fermi energy|J|\frac{ħ^2}{2 m_e} (3 π^2 n)^{\frac{2}{3}}
        μ_B|магнетон на Бор|Bohr magneton|J/T|\frac{e ħ}{2 m_e}
        χ_P|спинова (Паули)|spin part (Pauli)||\frac{3 μ_0 n μ_B^2}{2 E_F}
        χ_L|орбитална (Ландау)|orbital part (Landau)||-\frac{χ_P}{3}
        χ|обща възприемчивост|total susceptibility||χ_P + χ_L
        M|намагнитеност|magnetisation|A/m|\frac{χ B}{μ_0}''',
        draw: (s) {
          final d = s['B'] * .9;
          for (final (x, up) in [(150.0, true), (215.0, false)]) {
            final top = 130.0 + (up ? d : -d);
            final pts = [for (var i = 0; i <= 30; i++) Offset(x + 25 + (up ? -1 : 1) * 8 * sqrt(i.toDouble()), top + 100 - i * 4.0)];
            s.poly(pts, up ? C.blue : C.orange);
            final f = [
              for (final p in pts)
                if (p.dy >= 110) p,
            ];
            s.poly(
              [Offset(x + 25, f.last.dy), Offset(x + 25, top + 100), ...f],
              (up ? C.blue : C.orange).withValues(alpha: .4),
              close: true,
              fill: true,
            );
            s.arrow(Offset(x + (up ? 0 : 50), up ? 80 : 56), Offset(x + (up ? 0 : 50), up ? 56 : 80), up ? C.blue : C.orange, w: 3);
          }
          s.line(const Offset(110, 110), const Offset(310, 110), C.yellow, 1.5, true);
          s.text('E_F', const Offset(314, 103), c: C.yellow);
          final a = s.t * 2.5;
          s.circle(const Offset(350, 190), 20, C.teal.withValues(alpha: .5));
          s.ball(const Offset(350, 190) + Offset(cos(a), sin(a)) * 20, 5, C.teal);
          s.text(tr('спинове', 'spins'), const Offset(207, 252), align: 0, c: C.dim);
          s.text(tr('орбити', 'orbits'), const Offset(350, 218), align: 0, c: C.dim);
          vals(s, ['χ_P', 'χ_L', 'χ']);
        },
      ),
    ],
  ),
  en(
    'th.clapeyron',
    Cat.thermo,
    Level.university,
    'Уравнение на Клаузиус–Клапейрон|Clausius–Clapeyron equation',
    'Показва как температурата на кипене зависи от налягането: в планината водата кипи по-рано.|It shows how the boiling point depends on pressure: in the mountains water boils earlier.',
    'Парата е идеален газ с обем много по-голям от течността; L е приблизително постоянна.|Vapour is an ideal gas with volume much larger than the liquid; L roughly constant.',
    src: 'up2:3 cp',
    formula: r'\frac{dp}{dT} = \frac{L}{T Δv}',
    tags: 'кипене налягане наситена пара тенджера под налягане',
    demos: [
      sc(
        '''
        L|топлина на изпарение (вода)|heat of vaporisation (water)|kJ/mol|40.66|5|60
        T_1|известна точка на кипене|known boiling point|K|373.15|80|500
        p_1|налягане в нея|pressure at that point|kPa|101.3|1|1000
        T|температура|temperature|K|363.15|200|500''',
        r'''
        p|налягане на наситената пара|saturated vapour pressure|Pa|p_1 \e{\frac{L}{R} (\frac{1}{T_1} - \frac{1}{T})}
        k|наклон dp/dT|slope dp/dT|Pa/K|\frac{L p}{R T^2}
        Δv|обем на мол пара|molar volume of the vapour|m³/mol|\frac{R T}{p}''',
        x: 'T',
        y: 'p',
        draw: (s) {
          const r = Rect.fromLTWH(230, 40, 110, 104);
          s.rect(r, C.steel, w: 3, round: 6);
          s.rect(const Rect.fromLTWH(232, 100, 106, 42), C.water.withValues(alpha: .5), fill: true, round: 3);
          final n = (6 + 14 * clamp01(log(s['p'] / 1e3) / 7)).round();
          gas(s, const Rect.fromLTWH(234, 44, 102, 54), n, 45, C.water, size: 3);
          for (var i = 0; i < 9; i++) {
            final u = (s.t * .7 + rnd(i)) % 1;
            s.circle(Offset(240 + 90 * rnd(i, 2), 138 - 36 * u), 2 + 3 * u, C.text, w: 1);
          }
          vals(s, ['p', 'k', 'Δv']);
        },
      ),
    ],
  ),
  en(
    'th.vdwmaxwell',
    Cat.thermo,
    Level.advanced,
    'Правило на Максуел за равните площи|Maxwell equal-area rule',
    'Под критичната температура кривата на Ван дер Ваалс има „гърбица“, която в действителност е права линия – течност и пара заедно.|Below the critical temperature the van der Waals curve has a hump which in reality is a straight line: liquid and vapour together.',
    'Приведени величини, равновесие между течност и пара.|Reduced variables, liquid–vapour equilibrium.',
    limits: 'Частите извън равновесната права са преохладена пара или прегрята течност – неустойчиви състояния.|Parts beyond the equilibrium line are supercooled vapour or superheated liquid – metastable states.',
    src: 'up2:2',
    formula: r'∫ p dV = p_s (V_g - V_l)',
    tags: 'изотерма фазов преход втечняване ван дер ваалс',
    demos: [
      sc(
        '''
        t|приведена температура T/T_c|reduced temperature T/T_c||0.9|0.6|0.98''',
        r'''
        #Условие|Condition|∫ p dv = p_s (v_g - v_l)|Търси се налягането, при което двете площи са равни.|The pressure at which the two areas are equal is found.
        p_s|налягане на насищане p/p_c|saturation pressure p/p_c||=
        v_l|обем на течността V/V_c|liquid volume V/V_c||=
        v_g|обем на парата V/V_c|vapour volume V/V_c||=
        k|отношение на обемите|volume ratio||\frac{v_g}{v_l}''',
        fn: {'p_s': (v) => _maxwell(v['t']).$1, 'v_l': (v) => _maxwell(v['t']).$2, 'v_g': (v) => _maxwell(v['t']).$3},
        draw: (s) {
          final t = s['t'],
              vm = max(4.0, s['v_g'] * 1.25),
              pl = s.plot(const Rect.fromLTWH(56, 56, 324, 204), .3, vm, 0, 1.6, x: 'V / V_c', y: 'p / p_c');
          double f(double v) => 8 * t / (3 * v - 1) - 3 / v / v;
          pl.area((v) => f(v).clamp(0.0, 1.6), s['v_l'], s['v_g'], C.orange.withValues(alpha: .4), base: s['p_s']);
          pl.fn((v) => v < .36 ? double.nan : f(v), C.teal);
          s.line(pl.at(s['v_l'], s['p_s']), pl.at(s['v_g'], s['p_s']), C.yellow, 2.5);
          final v = lerp(s['v_l'], s['v_g'], sweep(s.t, 5));
          pl.dot(v, s['p_s'], C.red);
          s.text(s.val('p_s'), const Offset(12, 10), c: C.yellow);
          s.text(s.val('v_l'), const Offset(140, 10), c: C.blue);
          s.text(s.val('v_g'), const Offset(270, 10), c: C.violet);
        },
      ),
    ],
  ),
  en(
    'st.ising',
    Cat.thermo,
    Level.advanced,
    'Модел на Изинг|Ising model',
    'Стрелки, които искат да сочат като съседите си. Под критичната температура се подреждат в големи области.|Arrows that want to point like their neighbours. Below the critical temperature they order into large domains.',
    'Двумерна квадратна решетка, само най-близки съседи, без външно поле.|Two-dimensional square lattice, nearest neighbours only, no external field.',
    limits: 'В едномерна верига фазов преход при T > 0 няма. Анимацията е малка решетка 40×40, затова преходът е размит.|A one-dimensional chain has no transition for T > 0. The animation is a small 40×40 lattice, so the transition is smeared.',
    src: 'kittel feyn',
    formula: r'H = -J ∑ s_i s_j',
    tags: 'феромагнетизъм онсагер монте карло метрополис критична',
    demos: [
      sc(
        '''
        τ|температура k_BT/J|temperature k_BT/J||2|0.5|5''',
        r'''
        τ_c|критична температура (Онсагер)|critical temperature (Onsager)||\frac{2}{\ln(1 + \sqrt{2})}
        z|помощна величина|auxiliary quantity||1 - (\sinh(\frac{2}{τ}))^{-4}
        m|намагнитеност (точно решение)|magnetisation (exact)||(\frac{z + ¦z¦}{2})^{\frac{1}{8}}
        m_1|корелация със съсед в 1D верига|neighbour correlation in a 1D chain||\tanh \frac{1}{τ}|В 1D подреждането остава само на близко разстояние.|In 1D the order stays short-ranged.''',
        x: 'τ',
        y: 'm',
        draw: (s) {
          final f = _isingFrames(s['τ']), g = f[(s.t * 8).floor() % f.length];
          for (var i = 0; i < 1600; i++) {
            if (g[i] > 0) s.rect(Rect.fromLTWH(200 + (i % 40) * 3.4, 18 + (i ~/ 40) * 3.4, 3.5, 3.5), C.orange, fill: true, round: 0);
          }
          s.rect(const Rect.fromLTWH(200, 18, 136, 136), C.line, round: 0);
          vals(s, ['τ_c', 'm', 'm_1']);
          s.text(
            s['τ'] < s['τ_c'] ? tr('подредено', 'ordered') : tr('безпорядък', 'disordered'),
            const Offset(12, 62),
            c: s['τ'] < s['τ_c'] ? C.green : C.red,
          );
        },
      ),
    ],
  ),
  en(
    'st.landau',
    Cat.thermo,
    Level.advanced,
    'Теория на Ландау за фазовите преходи|Landau theory of phase transitions',
    'Енергията има една „ямка“ над критичната температура и две под нея. Системата сама избира едната.|The energy has one valley above the critical temperature and two below it. The system picks one of them.',
    'Преход от втори род, b > 0, близо до T_c; средно поле.|Second-order transition, b > 0, near T_c; mean field.',
    limits: 'Много близо до T_c флуктуациите променят показателите.|Very close to T_c fluctuations change the exponents.',
    src: 'kittel',
    formula: r'F = F_0 + a η^2 + b η^4',
    tags: 'параметър на реда нарушаване на симетрия магнит',
    demos: [
      sc(
        '''
        t|температура (T − T_c)/T_c|temperature (T − T_c)/T_c||-0.3|-1|1
        α|коефициент α (a = αt)|coefficient α (a = αt)||1|0.2|3
        b|коефициент b|coefficient b||0.5|0.1|3''',
        r'''
        a|коефициент пред η²|coefficient of η²||α t
        η|параметър на реда|order parameter||\sqrt{\frac{¦a¦ - a}{4 b}}|Нула над T_c; под T_c расте като √(T_c − T).|Zero above T_c; below it grows as √(T_c − T).
        F_m|понижение на енергията|energy lowering||a η^2 + b η^4''',
        draw: (s) {
          final a = s['a'], b = s['b'], h = max(1.4, s['η'] * 1.5), lo = min(-.3, s['F_m'] * 1.3), hi = max(.5, -lo * 1.2);
          final pl = s.plot(const Rect.fromLTWH(56, 60, 324, 200), -h, h, lo, hi, x: 'η', y: 'F − F₀');
          double f(double x) => a * x * x + b * x * x * x * x;
          pl.fn((x) => f(x) > hi ? double.nan : f(x), C.teal);
          final e = s['η'], u = sweep(s.t, 3, 2), x = e * (1 - exp(-4 * u) * cos(9 * u)) + (e == 0 ? h * .5 * exp(-4 * u) * cos(9 * u) : 0);
          s.ball(pl.at(x, f(x)) - const Offset(0, 7), 7, C.orange);
          s.text(s.val('η'), const Offset(12, 10), c: C.yellow);
          s.text(
            s['t'] < 0 ? tr('две ямки: ред', 'two valleys: order') : tr('една ямка: безпорядък', 'one valley: disorder'),
            const Offset(388, 10),
            align: 1,
            c: C.dim,
          );
        },
      ),
    ],
  ),
  en(
    'st.boltzmanneq',
    Cat.thermo,
    Level.advanced,
    'Уравнение на Болцман|Boltzmann equation',
    'Ударите между молекулите бързо превръщат всяко начално разпределение на скоростите в равновесното.|Collisions between molecules quickly turn any initial velocity distribution into the equilibrium one.',
    'Разреден газ, молекулен хаос (независими скорости преди удар). Показано е приближението на релаксацията.|Dilute gas, molecular chaos (independent velocities before collision). The relaxation approximation is shown.',
    src: 'chen feyn',
    formula: r'\frac{∂f}{∂t} + v ∇f = -\frac{f - f_0}{τ}',
    tags: 'н-теорема релаксация кинетична теория удари',
    demos: [
      sc(
        '''
        τ|време между ударите|time between collisions|ns|0.2|0.05|10
        t|изминало време|elapsed time|ns|0.2|0|10
        A|молекулна маса|molecular mass|g/mol|28|2|200
        T|температура|temperature|K|300|10|2000''',
        r'''
        k|остатък от началното отклонение|remaining deviation||\e{-\frac{t}{τ}}
        v_t|топлинна скорост|thermal speed|m/s|\sqrt{\frac{N_A k_B T}{A}}
        D|коефициент на дифузия|diffusion coefficient|m²/s|v_t^2 τ
        l|типичен пробег|typical free path|m|\sqrt{3} v_t τ''',
        draw: (s) {
          final u = s.t % 6, k = exp(-u), pl = s.plot(const Rect.fromLTWH(56, 60, 324, 200), -4, 4, 0, .75, x: 'v / v_t', y: 'f');
          const b = .37;
          double g(double x) => exp(-x * x / 2) / sqrt(2 * pi);
          double i(double x) => (exp(-sq(x - .964) / 2 / b / b * 1.9) + exp(-sq(x + .964) / 2 / b / b * 1.9)) / (2 * b * sqrt(2 * pi / 1.9));
          pl.fn(g, C.grid);
          pl.fn((x) => k * i(x) + (1 - k) * g(x), C.orange);
          s.text('t = ${fmt(u, 2)} τ', const Offset(12, 10), c: C.yellow);
          s.text(s.val('D'), const Offset(150, 10), c: C.teal);
          s.text(s.val('l'), const Offset(300, 10), c: C.teal);
          s.caption(tr('Два потока молекули се смесват до разпределението на Максуел', 'Two molecular streams mix into the Maxwell distribution'));
        },
      ),
    ],
  ),
  en(
    'st.langevin',
    Cat.thermo,
    Level.advanced,
    'Уравнение на Ланжевен|Langevin equation',
    'Прашинка в течност изпитва триене и случайни удари. Двете са свързани: колкото по-силно е триенето, толкова по-силен е и шумът.|A grain in a liquid feels friction and random kicks. The two are linked: the stronger the friction, the stronger the noise.',
    'Бял шум с ⟨ξ(t)ξ(t′)⟩ = 2γk_BT δ(t − t′); равновесие.|White noise with ⟨ξ(t)ξ(t′)⟩ = 2γk_BT δ(t − t′); equilibrium.',
    src: 'up2:3 feyn',
    formula: r"m v' = -γ v + ξ(t)",
    tags: 'броуново движение шум флуктуации дисипация айнщайн',
    demos: [
      sc(
        '''
        r|радиус на частицата|particle radius|µm|0.5|0.05|10|log
        ρ|плътност|density|kg/m³|1050|500|10000
        η|вискозитет|viscosity|mPa·s|1|0.1|100|log
        T|температура|temperature|K|300|250|400
        t|време|time|s|1|0.001|100|log''',
        r'''
        m|маса|mass|kg|\frac{4}{3} π r^3 ρ
        γ|коефициент на триене|friction coefficient|kg/s|6 π η r
        τ|време за забравяне на скоростта|velocity memory time|s|\frac{m}{γ}
        D|коефициент на дифузия|diffusion coefficient|m²/s|\frac{k_B T}{γ}
        x|средно отместване (по една ос)|rms displacement (one axis)|m|\sqrt{2 D (t - τ (1 - \e{-\frac{t}{τ}}))}''',
        draw: (s) {
          final path = memo('langevin', [0], () {
            var p = Offset.zero, v = Offset.zero;
            final out = [p];
            for (var i = 0; i < 1600; i++) {
              double g(int k) => sqrt(-2 * log(rnd(i, k) * .999 + .0005)) * cos(6.283 * rnd(i, k + 7));
              v = v * .82 + Offset(g(1), g(2)) * 2;
              p += v * .5;
              if (p.dx.abs() > 90) p = Offset(p.dx * .97, p.dy);
              if (p.dy.abs() > 75) p = Offset(p.dx, p.dy * .97);
              out.add(p);
            }
            return out;
          });
          const o = Offset(260, 160);
          final n = min(path.length - 1, (s.t * 60).floor()).toInt() + 1;
          s.poly([for (final p in path.take(n)) o + p], C.teal.withValues(alpha: .7), w: 1.2);
          gas(s, const Rect.fromLTWH(140, 60, 240, 200), 60, 70, C.water.withValues(alpha: .5), size: 2, box: false);
          s.ball(o + path[n - 1], 9, C.orange);
          vals(s, ['D', 'τ', 'x']);
        },
      ),
    ],
  ),
  en(
    'st.fokkerplanck',
    Cat.thermo,
    Level.advanced,
    'Уравнение на Фокер–Планк|Fokker–Planck equation',
    'Описва не една прашинка, а целия облак от вероятности: той се отнася, разширява и накрая застива в равновесие.|It describes not one grain but the whole probability cloud: it drifts, spreads and finally settles in equilibrium.',
    'Постоянна дифузия, връщаща сила −κx, силно триене (интерпретация на Ито).|Constant diffusion, restoring force −κx, strong friction (Itô interpretation).',
    src: 'feyn',
    formula: r'\frac{∂p}{∂t} = \frac{∂(k x p)}{∂x} + D \frac{∂^2 p}{∂x^2}',
    tags: 'орнщайн уленбек вероятност оптична пинсета',
    demos: [
      sc(
        '''
        x_0|начално положение|initial position|µm|2|-5|5
        k|скорост на връщане κ/γ|relaxation rate κ/γ|1/s|1|0.1|10
        D|коефициент на дифузия|diffusion coefficient|µm²/s|0.5|0.01|5
        t|време|time|s|0.5|0|10''',
        r'''
        a|среден център|mean|m|x_0 \e{-k t}
        σ|ширина на облака|width of the cloud|m|\sqrt{\frac{D}{k} (1 - \e{-2 k t})}
        σ_s|равновесна ширина|equilibrium width|m|\sqrt{\frac{D}{k}}
        τ|време за релаксация|relaxation time|s|\frac{1}{k}''',
        x: 't',
        y: 'a',
        draw: (s) {
          final k = s['k'],
              ss = s['σ_s'],
              u = sweep(s.t, 4) * 4 / k,
              a = s['x_0'] * exp(-k * u),
              w = max(.03 * ss, ss * sqrt(1 - exp(-2 * k * u))),
              h = max(3.5 * ss, s['x_0'].abs() * 1.3);
          Offset at(double x, double y) => Offset(220 + 160 * x / h, 146 - 100 * y);
          s.poly([for (var i = -40; i <= 40; i++) at(h * i / 40, min(1.1, 1.05 * i * i / 1600))], C.grid);
          final top = min(1.0, ss / w * .6);
          s.poly([for (var i = -120; i <= 120; i++) at(h * i / 120, top * exp(-sq(h * i / 120 - a) / 2 / w / w))], C.orange, w: 2.4);
          s.line(at(-h, 0), at(h, 0), C.line);
          vals(s, ['a', 'σ', 'σ_s']);
        },
      ),
    ],
  ),
  en(
    'st.johnson',
    Cat.dcCircuits,
    Level.university,
    'Топлинен шум на резистор|Thermal noise of a resistor',
    'Всеки резистор „шуми“ заради топлинното движение на електроните – дори когато през него не тече ток.|Every resistor is noisy because of the thermal motion of electrons, even with no current through it.',
    'Топлинно равновесие, hf ≪ k_BT; лентата B е еквивалентна шумова лента.|Thermal equilibrium, hf ≪ k_BT; B is the equivalent noise bandwidth.',
    src: 'sedra aoe:8',
    formula: r'S_V = 4 k_B T R',
    tags: 'джонсън найкуист шум флуктуационно дисипационна теорема',
    demos: [
      sc(
        '''
        R|съпротивление|resistance|kΩ|10|0.001|10000|log
        T|температура|temperature|K|300|1|600
        B|честотна лента|bandwidth|kHz|20|0.001|100000|log''',
        r'''
        V_n|ефективно шумово напрежение|rms noise voltage|V|\sqrt{4 k_B T R B}
        S|плътност на шума (V²/Hz)|noise density (V²/Hz)|V²·s|4 k_B T R
        P|най-голяма отдавана мощност|available noise power|W|k_B T B|Не зависи от съпротивлението.|Independent of the resistance.
        I_n|шумов ток|noise current|A|\frac{V_n}{R}''',
        x: 'R',
        y: 'V_n',
        draw: (s) {
          const r = Rect.fromLTWH(20, 78, 90, 36);
          s.line(const Offset(6, 96), const Offset(20, 96), C.steel, 3);
          s.line(const Offset(110, 96), const Offset(124, 96), C.steel, 3);
          s.rect(r, C.orange, w: 2);
          gas(s, r, 14, 30 + s['T'] * .25, C.blue, size: 3, box: false);
          final a = 6 + 10 * clamp01(log(s['V_n'] * 1e8) / 14) * 3;
          s.poly(
            [
              for (var i = 0; i <= 200; i++)
                Offset(
                  150 + i * 1.15,
                  96 - a * (rnd(i + (s.t * 40).floor()) + rnd(i + (s.t * 40).floor(), 3) + rnd(i + (s.t * 40).floor(), 5) - 1.5),
                ),
            ],
            C.teal,
            w: 1.4,
          );
          vals(s, ['V_n', 'P', 'S']);
        },
      ),
    ],
  ),
  en(
    'fl.potential',
    Cat.fluids,
    Level.university,
    'Потенциално обтичане на цилиндър|Potential flow past a cylinder',
    'Идеален флуид обтича цилиндъра съвършено симетрично – най-бързо отстрани и спряло отпред и отзад.|An ideal fluid flows around a cylinder with perfect symmetry: fastest at the sides, at rest in front and behind.',
    'Невискозен, несвиваем, безвихров флуид.|Inviscid, incompressible, irrotational fluid.',
    limits: 'Няма челно съпротивление (парадокс на Даламбер); реалният флуид се отделя и образува следа.|There is no drag (d’Alembert’s paradox); a real fluid separates and forms a wake.',
    src: 'white:8',
    formula: r'v_θ = -U \sin θ (1 + \frac{a^2}{r^2})',
    tags: 'лапласово безвихрово токови линии даламбер',
    demos: [
      sc(
        '''
        U|скорост на потока|stream speed|m/s|10|0.1|50
        a|радиус на цилиндъра|cylinder radius|m|0.1|0.01|2
        θ|ъгъл на повърхността (0° – отзад)|surface angle (0° is the rear)|°|90|0|180
        ρ|плътност|density|kg/m³|1.2|0.1|1000|log''',
        r'''
        v|скорост по повърхността|surface speed|m/s|2 U \sin θ
        C_p|коефициент на налягане|pressure coefficient||1 - 4 (\sin θ)^2
        Δp|налягане спрямо потока|pressure relative to the stream|Pa|\frac{ρ U^2 C_p}{2}''',
        x: 'θ',
        y: 'C_p',
        draw: (s) => _flow(s, 0, ['v', 'C_p', 'Δp']),
      ),
    ],
  ),
  en(
    'fl.kelvincirc',
    Cat.fluids,
    Level.advanced,
    'Теорема на Келвин за циркулацията|Kelvin’s circulation theorem',
    'В идеален флуид завихрянето „пътува“ заедно с течността и не изчезва. Ако вихърът се стесни, се завърта по-бързо.|In an ideal fluid the swirl travels with the liquid and does not disappear. If the vortex narrows it spins faster.',
    'Невискозен баротропен флуид, консервативни сили; контурът се движи с флуида.|Inviscid barotropic fluid, conservative forces; the contour moves with the fluid.',
    src: 'white:8',
    formula: r'\frac{dΓ}{dt} = 0',
    tags: 'вихър торнадо вана хелмхолц завихреност',
    demos: [
      sc(
        '''
        r_1|начален радиус|initial radius|cm|20|1|100
        v_1|начална скорост|initial speed|m/s|0.5|0.01|10
        r_2|радиус след свиване|radius after contraction|cm|5|1|100''',
        r'''
        Γ|циркулация|circulation|m²/s|2 π r_1 v_1
        v_2|нова скорост|new speed|m/s|\frac{Γ}{2 π r_2}
        k|нарастване на кинетичната енергия|kinetic-energy gain||(\frac{v_2}{v_1})^2''',
        x: 'r_2',
        y: 'v_2',
        draw: (s) {
          const o = Offset(220, 92);
          final u = sweep(s.t, 5, 1), a = s['r_1'], r = lerp(a, s['r_2'], u), k = 54 / max(a, s['r_2']);
          final ph = memo('kc', [s['r_1'], s['r_2']], () => 0) + 1.2 * s.t * (u < 1 ? 1 : 1) * min(6, sq(a / r));
          for (var i = 0; i < 14; i++) {
            final f = ph + i * pi / 7;
            s.ball(o + Offset(cos(f), sin(f)) * r * k, 4, i == 0 ? C.orange : C.teal);
          }
          s.circle(o, r * k, C.line);
          vals(s, ['Γ', 'v_2', 'k']);
        },
      ),
    ],
  ),
  en(
    'fl.magnus',
    Cat.fluids,
    Level.school,
    'Ефект на Магнус|Magnus effect',
    'Въртящо се тяло увлича въздуха и завива встрани. Така се получава „фалцът“ във футбола и тениса.|A spinning body drags the air along and curves sideways. That is the curl in football and tennis.',
    'Идеален двумерен модел: дълъг цилиндър с циркулация Γ = 2πa²ω.|Ideal two-dimensional model: long cylinder with circulation Γ = 2πa²ω.',
    limits: 'За реална топка силата е няколко пъти по-малка и зависи от повърхността и числото на Рейнолдс.|For a real ball the force is several times smaller and depends on the surface and the Reynolds number.',
    src: 'white:8',
    formula: r'\frac{F}{L} = ρ U Γ',
    tags: 'жуковски подемна сила въртяща се топка фалцова',
    demos: [
      sc(
        '''
        ρ|плътност|density|kg/m³|1.2|0.1|1000|log
        U|скорост на потока|stream speed|m/s|15|0.1|50
        a|радиус|radius|cm|10|1|100
        ω|скорост на въртене|spin rate|rad/s|60|-400|400''',
        r'''
        Γ|циркулация|circulation|m²/s|2 π a^2 ω
        f|сила на метър дължина|force per metre|N/m|ρ U Γ
        k|отношение ωa/U|ratio ωa/U||\frac{ω a}{U}''',
        x: 'ω',
        y: 'f',
        draw: (s) => _flow(s, s['k'], ['f', 'Γ', 'k']),
      ),
    ],
  ),
  en(
    'fl.couette',
    Cat.fluids,
    Level.school,
    'Течение на Кует|Couette flow',
    'Между неподвижна и движеща се плоча скоростта на течността расте равномерно – като тесте карти.|Between a fixed and a moving plate the fluid speed grows evenly, like a sliding deck of cards.',
    'Стационарно ламинарно течение без градиент на налягането, без приплъзване.|Steady laminar flow without a pressure gradient, no slip.',
    src: 'white:4',
    formula: r'u = U \frac{y}{h}',
    tags: 'вискозитет срязване смазване плочи',
    demos: [
      sc(
        '''
        U|скорост на горната плоча|speed of the upper plate|m/s|0.5|0|5
        h|разстояние|gap|mm|2|0.1|50
        η|вискозитет|viscosity|Pa·s|0.1|0.001|10|log
        A|площ на плочата|plate area|m²|0.1|0.01|2
        ρ|плътност|density|kg/m³|900|1|2000''',
        r'''
        g|скорост на срязване|shear rate|1/s|\frac{U}{h}
        τ|напрежение на срязване|shear stress|Pa|η g
        F|сила за движението|force needed|N|τ A
        P|мощност|power|W|F U
        R_e|число на Рейнолдс|Reynolds number||\frac{ρ U h}{η}''',
        x: 'h',
        y: 'F',
        draw: (s) {
          s.rect(const Rect.fromLTWH(150, 40, 220, 100), C.water.withValues(alpha: .2), fill: true, round: 0);
          s.line(const Offset(150, 142), const Offset(370, 142), C.steel, 5);
          s.line(const Offset(150, 38), const Offset(370, 38), C.steel, 5);
          final k = clamp01(s['U'] / 1.5) * 60;
          for (var j = 0; j < 6; j++) {
            final y = 134 - j * 18.0, v = k * (j + .4) / 5.4;
            for (var i = 0; i < 5; i++) {
              s.circle(Offset(152 + (i * 44 + v * s.t) % 216, y), 2.4, C.teal, fill: true);
            }
            if (v > 2) s.arrow(Offset(160, y), Offset(160 + v, y), C.orange, w: 1.6);
          }
          s.arrow(const Offset(240, 26), Offset(242 + k, 26), C.red, w: 3);
          vals(s, ['F', 'τ', 'g', 'R_e']);
        },
      ),
    ],
  ),
  en(
    'fl.blasius',
    Cat.fluids,
    Level.university,
    'Граничен слой|Boundary layer',
    'До самата повърхност флуидът е неподвижен. Тънкият слой, в който скоростта нараства, се удебелява надолу по течението.|Right at the surface the fluid is at rest. The thin layer in which the speed rises gets thicker downstream.',
    'Плоска плоча, ламинарно (Re_x < 5·10⁵), без градиент на налягането – решение на Блазиус.|Flat plate, laminar (Re_x < 5·10⁵), no pressure gradient – Blasius solution.',
    src: 'white:7',
    formula: r'δ ≈ \frac{5 x}{\sqrt{Re_x}}'.replaceAll('Re_x', 'R_x'),
    tags: 'блазиус прандтл плоча триене ламинарен',
    demos: [
      sc(
        '''
        U|скорост на потока|stream speed|m/s|5|0.1|20
        x|разстояние от ръба|distance from the edge|m|0.5|0.01|1
        ν|кинематичен вискозитет (въздух)|kinematic viscosity (air)|m²/s|1.5e-5|1e-6|1e-3|log
        ρ|плътност|density|kg/m³|1.2|0.1|1000|log''',
        r'''
        R_x|число на Рейнолдс|Reynolds number||\frac{U x}{ν}
        δ|дебелина на слоя (99 %)|layer thickness (99 %)|m|\frac{5 x}{\sqrt{R_x}}
        c_f|местен коефициент на триене|local friction coefficient||\frac{0.664}{\sqrt{R_x}}
        τ|напрежение в стената|wall stress|Pa|\frac{c_f ρ U^2}{2}''',
        x: 'x',
        y: 'δ',
        draw: (s) {
          s.line(const Offset(60, 140), const Offset(380, 140), C.steel, 4);
          double d(double x) => 62 * sqrt(clamp01((x - 60) / 320));
          s.poly([for (var i = 0; i <= 60; i++) Offset(60 + i * 5.333, 138 - d(60 + i * 5.333))], C.yellow);
          for (var i = 0; i < 90; i++) {
            final y = 137 - 80 * rnd(i, 2), x0 = 20 + (rnd(i) * 360 + s.t * 10) % 360;
            final e = d(x0) < 1 ? 5.0 : (138 - y) / d(x0) * 5, v = _blasiusU(e);
            final x = 20 + (rnd(i) * 360 + s.t * 70 * max(.06, v)) % 360;
            s.line(Offset(x, y), Offset(x + 3 + 9 * v, y), C.teal, 1.4);
          }
          vals(s, ['δ', 'R_x', 'τ']);
          if (s['R_x'] > 5e5) s.text(tr('вече турбулентен', 'already turbulent'), const Offset(388, 14), align: 1, c: C.red);
        },
      ),
    ],
  ),
  en(
    'fl.heleshaw',
    Cat.fluids,
    Level.advanced,
    'Клетка на Хеле-Шоу|Hele-Shaw cell',
    'Вискозна течност между две близки стъкла. Когато по-рядка течност изтласква по-гъста, границата се разклонява на „пръсти“.|A viscous liquid between two close plates. When a thinner fluid pushes a thicker one, the boundary splits into fingers.',
    'Тънък процеп b ≪ размера, ниско число на Рейнолдс.|Thin gap b ≪ size, low Reynolds number.',
    src: 'white strogatz',
    formula: r'v = -\frac{b^2}{12 η} ∇p',
    tags: 'вискозни пръсти сафман тейлър дарси неустойчивост',
    demos: [
      sc(
        '''
        b|процеп|gap|mm|0.5|0.05|3
        η|вискозитет на течността|liquid viscosity|Pa·s|0.1|0.001|10|log
        G|градиент на налягането|pressure gradient|kPa/m|20|0.1|200|log
        γ|повърхностно напрежение|surface tension|mN/m|30|1|80''',
        r'''
        K|проницаемост|permeability|m²|\frac{b^2}{12}
        v|средна скорост|mean velocity|m/s|\frac{K G}{η}
        λ|най-бързо растящ пръст (газ → течност)|fastest growing finger (gas → liquid)|m|π b \sqrt{\frac{γ}{η v}}''',
        x: 'b',
        y: 'v',
        draw: (s) {
          const o = Offset(260, 84);
          final n = (20 / clampLog(s['λ'], .003, .02) / 100).clamp(5, 14).round(), g = 14 + 46 * sweep(s.t, 5);
          s.circle(o, 66, C.violet.withValues(alpha: .35), fill: true);
          s.poly(
            [
              for (var i = 0; i < 240; i++)
                o +
                    Offset(cos(i * pi / 120), sin(i * pi / 120)) *
                        (g * .62 + .38 * g * pow((1 + cos(n * i * pi / 120)) / 2, 1.6) * (.8 + .2 * sin(i * pi / 40))),
            ],
            C.yellow,
            close: true,
            fill: true,
          );
          vals(s, ['v', 'λ']);
        },
      ),
    ],
  ),
  en(
    'fl.surfacewaves',
    Cat.fluids,
    Level.university,
    'Вълни по водната повърхност|Water surface waves',
    'Дългите вълни се движат от тежестта, а съвсем малките – от повърхностното напрежение. Между тях има най-бавна вълна.|Long waves are driven by gravity and tiny ones by surface tension. In between there is a slowest wave.',
    'Малка амплитуда, идеална течност с дълбочина h.|Small amplitude, ideal liquid of depth h.',
    src: 'feyn white',
    formula: r'ω^2 = (g k + \frac{σ k^3}{ρ}) \tanh(k h)',
    tags: 'капилярни гравитационни дисперсия цунами дълбочина',
    demos: [
      sc(
        '''
        λ|дължина на вълната|wavelength|m|0.1|0.002|1000|log
        h|дълбочина|depth|m|1|0.001|5000|log
        σ|повърхностно напрежение|surface tension|mN/m|72.8|0|500
        ρ|плътност|density|kg/m³|1000|500|14000
        g|земно ускорение|gravitational acceleration|m/s²|9.81|1.6|25''',
        r'''
        k|вълново число|wavenumber|rad/m|\frac{2 π}{λ}
        ω|ъглова честота|angular frequency|rad/s|\sqrt{(g k + \frac{σ k^3}{ρ}) \tanh(k h)}
        v|фазова скорост|phase speed|m/s|\frac{ω}{k}
        T|период|period|s|\frac{2 π}{ω}
        λ_m|дължина на най-бавната вълна (дълбоко)|wavelength of the slowest wave (deep)|m|2 π \sqrt{\frac{σ}{ρ g}}''',
        draw: (s) {
          final d = clampLog(s['h'] / s['λ'], .02, 2), y0 = 130.0, bed = y0 + 30 + 90 * d, kx = 2 * pi / 110, w = 2.2;
          double y(double x) => y0 + 14 * cos(kx * x - w * s.t);
          s.poly(
            [for (var x = 0.0; x <= 400; x += 5) Offset(x, y(x)), Offset(400, bed), Offset(0, bed)],
            C.water.withValues(alpha: .35),
            close: true,
            fill: true,
          );
          s.poly([for (var x = 0.0; x <= 400; x += 5) Offset(x, y(x))], C.water, w: 2.5);
          s.ground(bed);
          final kh = max(.15, 2 * pi * d);
          for (var i = 0; i < 5; i++) {
            for (var j = 0; j < 4; j++) {
              final z = (j + .5) / 4,
                  c = Offset(50 + 75.0 * i, y0 + (bed - y0) * z * .95),
                  e = kh > 20 ? exp(-kh * z) : coshx(kh * (1 - z)) / sinhx(kh),
                  f = kh > 20 ? exp(-kh * z) : sinhx(kh * (1 - z)) / sinhx(kh);
              final a = kx * c.dx - w * s.t, ra = 14 * min(1.6, e), rb = 14 * f;
              s.poly([for (var q = 0; q <= 16; q++) c + Offset(ra * cos(q * pi / 8), rb * sin(q * pi / 8))], C.dim);
              s.circle(c + Offset(-ra * sin(a), rb * cos(a)), 2.6, C.orange, fill: true);
            }
          }
          s.text(s.val('v'), const Offset(12, 10), c: C.yellow, bold: true);
          s.text(s.val('T'), const Offset(140, 10), c: C.teal);
          s.text(s.val('λ_m'), const Offset(388, 10), align: 1, c: C.dim);
          s.text(
            s['λ'] < s['λ_m']
                ? tr('капилярна', 'capillary')
                : (s['h'] < s['λ'] / 20 ? tr('плитка вода', 'shallow water') : tr('гравитационна', 'gravity')),
            const Offset(12, 28),
            c: C.green,
          );
        },
      ),
    ],
  ),
  en(
    'fl.rossby',
    Cat.fluids,
    Level.advanced,
    'Вълни на Росби|Rossby waves',
    'Огромни меандри във въздушните и океанските течения, породени от въртенето на Земята. Те определят времето за дни напред.|Huge meanders in air and ocean currents caused by the Earth’s rotation. They shape the weather for days ahead.',
    'Бета-равнина, квазигеострофично движение, малка амплитуда, без среден поток.|Beta plane, quasi-geostrophic motion, small amplitude, no mean flow.',
    src: 'feyn',
    formula: r'ω = -\frac{β k}{k^2 + l^2 + L^{-2}}'.replaceAll('l^2', 'l^2'),
    tags: 'кориолис атмосфера океан планетарни време струйно течение',
    demos: [
      sc(
        '''
        φ|географска ширина|latitude|°|45|5|80
        λ_x|дължина изток–запад|east–west wavelength|Mm|6|0.5|20
        λ_y|дължина север–юг|north–south wavelength|Mm|6|0.5|50
        L|радиус на деформация|deformation radius|km|1000|10|5000|log''',
        r'''
        β|изменение на Кориолисовия параметър|gradient of the Coriolis parameter|1/(m·s)|\frac{2 · 7.2921 · 10^{-5} \cos φ}{6.371 · 10^6}
        k|вълново число по x|wavenumber along x|rad/m|\frac{2 π}{λ_x}
        l|вълново число по y|wavenumber along y|rad/m|\frac{2 π}{λ_y}
        ω|честота|frequency|rad/s|-\frac{β k}{k^2 + l^2 + L^{-2}}
        c_x|фазова скорост (минус = на запад)|phase speed (minus = westward)|m/s|\frac{ω}{k}''',
        x: 'λ_x',
        y: 'c_x',
        draw: (s) {
          final k = 2 * pi / (60 + 90 * clamp01(s['λ_x'] / 2e7) * 1.4), v = 25 * s['c_x'] / 10;
          for (var j = 0; j < 5; j++) {
            s.poly(
              [for (var x = 0.0; x <= 230; x += 4) Offset(150 + x, 44 + j * 21 + 13 * sin(k * (x - v.clamp(-60, 60) * s.t)))],
              [C.blue, C.teal, C.green, C.yellow, C.orange][j],
              w: 2,
            );
          }
          s.text(tr('С', 'N'), const Offset(138, 26), align: 0, c: C.dim);
          s.text(tr('Ю', 'S'), const Offset(138, 134), align: 0, c: C.dim);
          s.arrow(const Offset(260, 22), const Offset(210, 22), C.red, label: tr('запад', 'west'));
          vals(s, ['c_x', 'β', 'ω']);
        },
      ),
    ],
  ),
  en(
    'fl.burgers',
    Cat.fluids,
    Level.advanced,
    'Уравнение на Бюргерс|Burgers’ equation',
    'По-бързите части на вълната настигат по-бавните и фронтът става отвесен. Вискозитетът не позволява да се прекатури.|Faster parts of the wave catch up with slower ones and the front steepens. Viscosity stops it from toppling over.',
    'Едномерен модел; ν > 0. При ν → 0 се образува ударен фронт.|One-dimensional model; ν > 0. As ν → 0 a shock forms.',
    src: 'strogatz white',
    formula: r'\frac{∂u}{∂t} + u \frac{∂u}{∂x} = ν \frac{∂^2 u}{∂x^2}',
    tags: 'ударна вълна нелинейност трафик стръмен фронт',
    demos: [
      sc(
        '''
        u_1|скорост зад фронта|speed behind the front|m/s|2|0.5|10
        u_2|скорост пред фронта|speed ahead of the front|m/s|0|-5|0.4
        ν|вискозитет|viscosity|m²/s|0.1|0.01|2|log
        λ|дължина на началната вълна|initial wavelength|m|10|1|100''',
        r'''
        s|скорост на фронта|front speed|m/s|\frac{u_1 + u_2}{2}
        d|дебелина на фронта|front thickness|m|\frac{4 ν}{u_1 - u_2}
        t_s|време до образуване (синусоида, ν = 0)|time to form (sine wave, ν = 0)|s|\frac{λ}{π (u_1 - u_2)}''',
        draw: (s) {
          final nu = .012 * clampLog(s['ν'], .01, 2) + .004;
          final fr = memo('burgers', [s['ν']], () {
            const n = 200;
            var u = [for (var i = 0; i < n; i++) .5 + .5 * sin(2 * pi * i / n)];
            final out = [u];
            for (var k = 0; k < 1500; k++) {
              const dx = 1 / n, dt = .0008;
              u = [
                for (var i = 0; i < n; i++)
                  u[i] - dt / dx * (sq(u[i]) - sq(u[(i + n - 1) % n])) / 2 + dt * nu / 4 / dx / dx * (u[(i + 1) % n] - 2 * u[i] + u[(i + n - 1) % n]),
              ];
              if (k % 10 == 9) out.add(u);
            }
            return out;
          });
          final pl = s.plot(const Rect.fromLTWH(56, 60, 324, 200), 0, 1, -.1, 1.15, x: 'x / λ', y: 'u');
          pl.fn((x) => .5 + .5 * sin(2 * pi * x), C.grid);
          final f = fr[(sweep(s.t, 5) * (fr.length - 1)).floor()];
          pl.pts([for (var i = 0; i < 200; i++) (i / 200, f[i])], C.orange);
          s.text(s.val('s'), const Offset(12, 10), c: C.yellow);
          s.text(s.val('d'), const Offset(150, 10), c: C.teal);
          s.text(s.val('t_s'), const Offset(280, 10), c: C.dim);
        },
      ),
    ],
  ),
  en(
    'fl.shock',
    Cat.fluids,
    Level.university,
    'Ударна вълна (Ранкин–Юкони)|Shock wave (Rankine–Hugoniot)',
    'При свръхзвуков поток налягането, плътността и температурата скачат на разстояние от стотици нанометри.|In supersonic flow pressure, density and temperature jump within hundreds of nanometres.',
    'Права ударна вълна, идеален газ с постоянно γ, M₁ > 1.|Normal shock, ideal gas with constant γ, M₁ > 1.',
    src: 'white:9',
    formula: r'\frac{p_2}{p_1} = 1 + \frac{2 γ}{γ + 1} (M_1^2 - 1)',
    tags: 'свръхзвуков мах скок уплътнение самолет',
    demos: [
      sc(
        '''
        M_1|число на Мах пред вълната|Mach number ahead||2|1|8
        γ|показател на адиабатата|heat-capacity ratio||1.4|1.1|1.67
        p_1|налягане отпред|pressure ahead|kPa|100|1|500
        T_1|температура отпред|temperature ahead|K|290|100|1000''',
        r'''
        p_2|налягане отзад|pressure behind|Pa|p_1 (1 + \frac{2 γ (M_1^2 - 1)}{γ + 1})
        k|отношение на плътностите|density ratio||\frac{(γ + 1) M_1^2}{(γ - 1) M_1^2 + 2}|Не може да надхвърли (γ + 1)/(γ − 1).|Cannot exceed (γ + 1)/(γ − 1).
        T_2|температура отзад|temperature behind|K|\frac{T_1 p_2}{p_1 k}
        M_2|число на Мах зад вълната|Mach number behind||\sqrt{\frac{(γ - 1) M_1^2 + 2}{2 γ M_1^2 - (γ - 1)}}''',
        x: 'M_1',
        y: 'p_2',
        draw: (s) {
          const x0 = 240.0;
          final k = s['k'], v1 = 60.0;
          for (var i = 0; i < 90; i++) {
            final ta = 110 / v1, tb = 130 * k / v1, u = (s.t + rnd(i) * (ta + tb)) % (ta + tb);
            final x = u < ta ? x0 - 110 + v1 * u : x0 + v1 / k * (u - ta);
            s.circle(Offset(min(x, 372), 38 + 104 * rnd(i, 2)), 2.2, u < ta ? C.blue : C.orange, fill: true);
          }
          s.line(const Offset(x0, 30), const Offset(x0, 148), C.yellow, 3);
          vals(s, ['p_2', 'k', 'T_2', 'M_2']);
        },
      ),
    ],
  ),
  en(
    'fl.kelvinhelmholtz',
    Cat.fluids,
    Level.advanced,
    'Неустойчивост на Келвин–Хелмхолц|Kelvin–Helmholtz instability',
    'Когато два слоя се плъзгат един по друг, границата се нагъва на вълни и се завива – както при вълнистите облаци.|When two layers slide past each other, their boundary ripples and curls up, as in billow clouds.',
    'Линеен стадий; два невискозни слоя с рязка граница, по-тежкият е отдолу.|Linear stage; two inviscid layers with a sharp boundary, heavier one below.',
    limits: 'Навиването е нелинейно; рисунката му е качествена.|The roll-up is non-linear; its drawing is qualitative.',
    src: 'white feyn',
    formula: r'γ^2 = \frac{ρ_1 ρ_2 k^2 U^2}{(ρ_1 + ρ_2)^2} - \frac{g k (ρ_1 - ρ_2) + σ k^3}{ρ_1 + ρ_2}',
    tags: 'срязване облаци вятър вълни вихри',
    demos: [
      sc(
        '''
        U|разлика в скоростите|velocity difference|m/s|10|0|50
        λ|дължина на смущението|perturbation wavelength|m|0.02|0.001|10000|log
        ρ_1|плътност долу|density below|kg/m³|1000|1|2000|log
        ρ_2|плътност горе|density above|kg/m³|1.2|0.1|1000|log
        σ|повърхностно напрежение|surface tension|mN/m|72.8|0|100''',
        r'''
        k|вълново число|wavenumber|rad/m|\frac{2 π}{λ}
        q|квадрат на скоростта на нарастване|squared growth rate|1/s²|\frac{ρ_1 ρ_2 k^2 U^2}{(ρ_1 + ρ_2)^2} - \frac{9.81 k (ρ_1 - ρ_2) + σ k^3}{ρ_1 + ρ_2}|Положителен – неустойчиво; отрицателен – обикновени вълни.|Positive – unstable; negative – ordinary waves.
        Γ|скорост на нарастване|growth rate|1/s|\sqrt{\frac{q + ¦q¦}{2}}''',
        x: 'U',
        y: 'Γ',
        draw: (s) {
          final un = s['q'] > 0, u = un ? sweep(s.t, 5) : .06, R = 26 * u;
          for (var j = -3; j <= 3; j++) {
            s.poly(
              [
                for (var i = 0; i <= 240; i++)
                  () {
                    final x = 140 + i.toDouble(), y = 90 + j * 5.0, c = 140 + 40 + 80.0 * ((i) ~/ 80), d = Offset(x - c, y - 90), r = d.distance;
                    final a = -5.5 * u * exp(-r * r / 2 / sq(14 + R * .3)),
                        p = Offset(c + d.dx * cos(a) - d.dy * sin(a), 90 + d.dx * sin(a) + d.dy * cos(a));
                    return un ? p : p + Offset(0, 4 * sin(2 * pi * (x - 40 * s.t) / 80));
                  }(),
              ],
              j < 0 ? C.orange : (j > 0 ? C.blue : C.yellow),
              w: 1.5,
            );
          }
          s.arrow(const Offset(230, 40), const Offset(290, 40), C.orange);
          s.arrow(const Offset(290, 144), const Offset(230, 144), C.blue);
          vals(s, ['Γ', 'q']);
          s.text(un ? tr('неустойчиво', 'unstable') : tr('устойчиво', 'stable'), const Offset(388, 14), align: 1, c: un ? C.red : C.green);
        },
      ),
    ],
  ),
  en(
    'fl.rayleightaylor',
    Cat.fluids,
    Level.university,
    'Неустойчивост на Релей–Тейлър|Rayleigh–Taylor instability',
    'Ако тежка течност лежи върху лека, най-малкото трептене расте и тежката потъва на „гъби“.|If a heavy liquid lies on a light one, the slightest ripple grows and the heavy one sinks in mushroom shapes.',
    'Линеен стадий, невискозни течности; повърхностното напрежение спира късите вълни.|Linear stage, inviscid liquids; surface tension stops short waves.',
    limits: 'Формата на „гъбите“ в рисунката е качествена.|The mushroom shapes in the drawing are qualitative.',
    src: 'white feyn',
    formula: r'γ^2 = A g k - \frac{σ k^3}{ρ_1 + ρ_2}',
    tags: 'атууд гъба тежка течност свръхнова смесване',
    demos: [
      sc(
        '''
        ρ_1|плътност на горната|density of the upper|kg/m³|1000|1|3000
        ρ_2|плътност на долната|density of the lower|kg/m³|800|1|3000
        λ|дължина на смущението|perturbation wavelength|cm|5|0.1|100|log
        σ|повърхностно напрежение|surface tension|mN/m|30|0|100
        g|земно ускорение|gravitational acceleration|m/s²|9.81|0|25''',
        r'''
        A|число на Атууд|Atwood number||\frac{ρ_1 - ρ_2}{ρ_1 + ρ_2}
        k|вълново число|wavenumber|rad/m|\frac{2 π}{λ}
        q|квадрат на скоростта на нарастване|squared growth rate|1/s²|A g k - \frac{σ k^3}{ρ_1 + ρ_2}
        Γ|скорост на нарастване|growth rate|1/s|\sqrt{\frac{q + ¦q¦}{2}}''',
        x: 'λ',
        y: 'Γ',
        draw: (s) {
          final un = s['q'] > 0, u = un ? sweep(s.t, 5) : .05, r = const Rect.fromLTWH(140, 24, 240, 130);
          s.rect(r, C.blue.withValues(alpha: .3), fill: true, round: 0);
          s.canvas.save();
          s.canvas.clipRect(r);
          s.poly(
            [
              const Offset(140, 20),
              for (var i = 0; i <= 240; i++)
                () {
                  final f = 2 * pi * i / 80, c = cos(f), h = 46 * u * (c > 0 ? pow(c, .55) : -pow(-c, .8)).toDouble();
                  return Offset(140 + i + 16 * u * u * sin(f) * (c > 0 ? 1.4 : -.6), 84 + (un ? h : 4 * c * cos(s.t * 3)));
                }(),
              const Offset(380, 20),
            ],
            C.orange,
            close: true,
            fill: true,
          );
          s.canvas.restore();
          vals(s, ['Γ', 'A']);
          s.text(un ? tr('неустойчиво', 'unstable') : tr('устойчиво', 'stable'), const Offset(12, 50), c: un ? C.red : C.green);
        },
      ),
    ],
  ),
  en(
    'fl.benard',
    Cat.fluids,
    Level.university,
    'Конвекция на Бенар|Bénard convection',
    'Тънък слой, загряван отдолу, е спокоен до определена разлика в температурите, а после сам се подрежда на ролки.|A thin layer heated from below stays still up to a certain temperature difference and then organises itself into rolls.',
    'Приближение на Бусинеск; две твърди хоризонтални стени (Ra_c ≈ 1708).|Boussinesq approximation; two rigid horizontal walls (Ra_c ≈ 1708).',
    limits: 'При други граници прагът е друг: 1101 при една свободна повърхност, 657,5 при две.|Other boundaries give other thresholds: 1101 with one free surface, 657.5 with two.',
    src: 'strogatz white',
    formula: r'R_a = \frac{g β ΔT d^3}{ν α}',
    tags: 'релей ролки клетки самоорганизация нагряване',
    demos: [
      sc(
        '''
        ΔT|разлика в температурите|temperature difference|K|2|0|20
        d|дебелина на слоя|layer thickness|mm|5|1|50
        β|обемно разширение (вода)|thermal expansion (water)|1/K|2.1e-4|1e-5|4e-3|log
        ν|кинематичен вискозитет|kinematic viscosity|mm²/s|1|0.1|1000|log
        α|температуропроводност|thermal diffusivity|mm²/s|0.143|0.05|25|log
        g|земно ускорение|gravitational acceleration|m/s²|9.81|0|25''',
        r'''
        R_a|число на Релей|Rayleigh number||\frac{g β ΔT d^3}{ν α}
        ΔT_c|критична разлика при 1 g|critical difference at 1 g|K|\frac{1708 ν α}{9.80665 β d^3}
        λ|ширина на двойка ролки при прага|width of a roll pair at onset|m|2.016 d
        k|отношение към прага|ratio to the threshold||\frac{R_a}{1708}''',
        x: 'ΔT',
        y: 'R_a',
        draw: (s) {
          const r = Rect.fromLTWH(140, 62, 240, 60);
          s.rect(r, C.water.withValues(alpha: .15), fill: true, round: 0);
          s.line(r.topLeft, r.topRight, C.blue, 5);
          s.line(r.bottomLeft, r.bottomRight, C.red, 5);
          final on = s['k'] > 1, v = on ? min(2.5, .6 + .4 * sqrt(s['k'] - 1)) : 0;
          for (var i = 0; i < 96; i++) {
            final c = i % 4, q = .15 + .8 * rnd(i), a = 6.283 * rnd(i, 2) + (c.isEven ? 1 : -1) * v * s.t;
            final p = Offset(170 + 60.0 * c + 28 * q * cos(a), 92 + 26 * q * sin(a));
            s.circle(p, 2, Color.lerp(C.blue, C.red, clamp01((p.dy - 62) / 60))!, fill: true);
          }
          vals(s, ['R_a', 'k', 'ΔT_c']);
          s.text(
            on ? tr('ролки', 'rolls') : tr('само топлопроводност', 'conduction only'),
            const Offset(388, 14),
            align: 1,
            c: on ? C.orange : C.green,
          );
        },
      ),
    ],
  ),
  en(
    'fl.kolmogorov',
    Cat.fluids,
    Level.advanced,
    'Турбулентност по Колмогоров|Kolmogorov turbulence',
    'Големите вихри се разпадат на по-малки и така енергията слиза надолу, докато вискозитетът я превърне в топлина.|Large eddies break into smaller ones and energy cascades down until viscosity turns it into heat.',
    'Много високо число на Рейнолдс; инерционен интервал η ≪ ℓ ≪ L; K41 без интермитентност.|Very high Reynolds number; inertial range η ≪ ℓ ≪ L; K41 without intermittency.',
    src: 'white:6',
    formula: r'E(k) = 1.5 ε^{\frac{2}{3}} k^{-\frac{5}{3}}',
    tags: 'каскада вихри спектър дисипация минус пет трети',
    demos: [
      sc(
        '''
        u|скорост на големите вихри|large-eddy speed|m/s|1|0.01|20|log
        L|размер на големите вихри|large-eddy size|m|1|0.01|1000|log
        ν|кинематичен вискозитет|kinematic viscosity|m²/s|1.5e-5|1e-7|1e-4|log''',
        r'''
        ε|пренасяна енергия за kg|energy transfer per kg|W/kg|\frac{u^3}{L}
        η|най-малки вихри|smallest eddies|m|(\frac{ν^3}{ε})^{\frac{1}{4}}
        τ|тяхното време|their time scale|s|\sqrt{\frac{ν}{ε}}
        R_e|число на Рейнолдс|Reynolds number||\frac{u L}{ν}
        n|отношение на размерите L/η|scale ratio L/η||\frac{L}{η}''',
        draw: (s) {
          final hi = log(max(20, s['n'])) / ln10,
              pl = s.plot(const Rect.fromLTWH(56, 170, 324, 94), -.5, hi + .5, -5 / 3 * hi - 2, 1, x: 'lg kL', y: 'lg E');
          pl.fn((x) => x < 0 ? 2 * x : -5 / 3 * x - 2.3 * pow(10, (x - hi) * 4 / 3), C.teal);
          pl.vline(hi, C.red);
          void eddy(Offset c, double r, int d, double q) {
            final a = q * s.t * 40 / r;
            s.poly(
              [for (var i = 0; i <= 26; i++) c + Offset(cos(a + i * .4), sin(a + i * .4)) * r * (1 - i / 32)],
              [C.blue, C.teal, C.green, C.orange][d],
              w: 1.5,
            );
          }

          eddy(const Offset(150, 100), 40, 0, 1);
          for (var i = 0; i < 2; i++) {
            eddy(Offset(230, 76 + 48.0 * i), 20, 1, i.isEven ? 1 : -1);
          }
          for (var i = 0; i < 5; i++) {
            eddy(Offset(284, 60 + 20.0 * i), 9, 2, i.isEven ? 1 : -1);
          }
          for (var i = 0; i < 18; i++) {
            eddy(Offset(318 + 12.0 * (i % 3), 60 + 16.0 * (i ~/ 3)), 4, 3, i.isEven ? 1 : -1);
          }
          vals(s, ['η', 'ε', 'R_e']);
        },
      ),
    ],
  ),
];

double sinhx(double x) => (exp(x) - exp(-x)) / 2;
double coshx(double x) => (exp(x) + exp(-x)) / 2;

/// Ротационна топлоемкост/R за твърд ротатор, y = θ_r/T.
double _rot(double y) {
  var z = 0.0, a = 0.0, b = 0.0;
  for (var j = 0; j < 4000; j++) {
    final x = j * (j + 1) * y, w = (2 * j + 1) * exp(-x);
    z += w;
    a += w * x;
    b += w * x * x;
    if (x > 45) break;
  }
  return b / z - sq(a / z);
}

double _debye(double u) {
  double f(double x) => x < 1e-4 ? x * x : pow(x, 4) * exp(-x) / sq(1 - exp(-x));
  return 9 * 8.314462618 / (u * u * u) * simpson(f, 0, min(u, 60), 400);
}

/// (p_s, v_l, v_g) по равните площи за приведеното уравнение на Ван дер Ваалс.
(double, double, double) _maxwell(double t) => memo('vdwm', [t], () {
  double p(double v) => 8 * t / (3 * v - 1) - 3 / v / v;
  double d(double v) => -24 * t / sq(3 * v - 1) + 6 / v / v / v;
  final a = bisect(d, .34, 1), b = bisect(d, 1, 40);
  var lo = max(1e-9, p(a)), hi = p(b), vl = 1.0, vg = 1.0;
  for (var i = 0; i < 70; i++) {
    final m = (lo + hi) / 2;
    vl = bisect((v) => p(v) - m, .334, a);
    vg = bisect((v) => p(v) - m, b, 9 * t / m + 1);
    final area = 8 * t / 3 * log((3 * vg - 1) / (3 * vl - 1)) + 3 / vg - 3 / vl - m * (vg - vl);
    area > 0 ? lo = m : hi = m;
  }
  return ((lo + hi) / 2, vl, vg);
});

/// Метрополис върху решетка 40×40; кадрите са еднакви при еднаква температура.
List<List<int>> _isingFrames(double t) => memo('ising', [t], () {
  final r = Random(7), g = [for (var i = 0; i < 1600; i++) r.nextBool() ? 1 : -1], out = <List<int>>[];
  final w = [for (var e = 0; e <= 8; e++) exp(-e / t)];
  for (var k = 0; k < 160; k++) {
    for (var n = 0; n < 3200; n++) {
      final i = r.nextInt(1600), x = i % 40, y = i ~/ 40;
      final e = 2 * g[i] * (g[y * 40 + (x + 1) % 40] + g[y * 40 + (x + 39) % 40] + g[(y + 1) % 40 * 40 + x] + g[(y + 39) % 40 * 40 + x]);
      if (e <= 0 || r.nextDouble() < w[e]) g[i] = -g[i];
    }
    out.add([...g]);
  }
  return out;
});

double _blasiusU(double e) => e > 6 ? 1 : clamp01(tanhx(.332 * e + .0035 * e * e * e));
double tanhx(double x) => x > 20 ? 1 : (exp(2 * x) - 1) / (exp(2 * x) + 1);

/// Потенциално обтичане на цилиндър; [k] = ωa/U задава циркулацията (Γ = 2πa²ω).
void _flow(Pen s, double k, List<String> keys) {
  const o = Offset(230, 86), a = 24.0;
  k = k.clamp(-1.6, 1.6);
  s.canvas.save();
  s.canvas.clipRect(const Rect.fromLTWH(90, 24, 290, 126));
  for (var j = -8; j <= 8; j++) {
    var p = Offset(-142, j * 8.0 + 1);
    final l = <Offset>[o + p];
    for (var i = 0; i < 170 && p.dx < 152; i++) {
      Offset v(Offset p) {
        final r2 = max(p.distanceSquared, a * a * .98), r4 = r2 * r2;
        // Въртене по часовниковата стрелка на екрана дава сила нагоре.
        return Offset(1 - a * a * (p.dx * p.dx - p.dy * p.dy) / r4 - k * a * p.dy / r2, -2 * a * a * p.dx * p.dy / r4 + k * a * p.dx / r2);
      }

      final m = v(p + v(p));
      p += m * 2;
      l.add(o + p);
    }
    s.poly(l, C.teal.withValues(alpha: .55), w: 1.2);
    final q = ((s.t * 22 + 40 * rnd(j + 9)) % l.length).floor();
    s.circle(l[q], 2, C.yellow, fill: true);
  }
  s.canvas.restore();
  s.circle(o, a, C.steel, fill: true);
  if (k != 0) {
    final f = s.t * 3 * k;
    s.line(o, o + Offset(cos(f), sin(f)) * a, C.orange, 3);
    s.arrow(o, o - Offset(0, 40 * k), C.red, w: 3, label: 'F');
  }
  vals(s, keys);
}
