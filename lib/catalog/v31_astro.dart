import 'compact.dart';
import 'draw.dart';
import 'dsl.dart';

/// PhysiLab 3.1 · предложения 99–111: относителност и астрофизика.
final v31Astro = <Entry>[
  en(
    're.framedrag',
    Cat.relativity,
    Level.advanced,
    'Увличане на отправната система|Frame dragging',
    'Въртяща се маса увлича пространството около себе си. Спътникът Gravity Probe B го измери с жироскопи.|A rotating mass drags space around with it. The Gravity Probe B satellite measured it with gyroscopes.',
    'Слабо поле и бавно въртене (Ленсе–Тиринг). Средна прецесия на жироскоп в полярна орбита.|Weak field and slow rotation (Lense–Thirring). Mean gyroscope precession in a polar orbit.',
    limits: 'Близо до бързо въртяща се черна дупка е нужна метриката на Кер.|Near a fast-spinning black hole the Kerr metric is required.',
    src: 'hartle',
    formula: r'Ω = \frac{G J}{2 c^2 r^3}',
    tags: 'лензе тиринг жироскоп gravity probe керр',
    demos: [
      sc(
        r'''
        J|момент на импулса (Земя)|angular momentum (Earth)|kg·m²/s|5.86e33|1e32|1e36|log
        r|радиус на орбитата|orbit radius|Mm|7.02|6.4|50''',
        r'''
        Ω|прецесия|precession|rad/s|\frac{G J}{2 c^2 r^3}
        φ|за една година, хилядни от секундата|per year, milliarcseconds||Ω · 31557600 · 206264806.2|Gravity Probe B: измерено 37 ± 7, предсказано 39 (за точната орбита и J).|Gravity Probe B: measured 37 ± 7, predicted 39 (for the exact orbit and J).''',
        x: 'r',
        y: 'φ',
        draw: (s) {
          const o = Offset(200, 84);
          for (var i = 0; i < 6; i++) {
            final f = i * pi / 3;
            s.poly(
              [for (var r = 20.0; r < 78; r += 3) o + Offset(cos(f + s.t * .3 * 8000 / (r * r * r)), sin(f + s.t * .3 * 8000 / (r * r * r))) * r],
              C.grid.withValues(alpha: 1),
              w: 1.5,
            );
          }
          s.ball(o, 18, C.blue);
          final a = s.t * .8, p = o + Offset(12 * cos(a), 60 * sin(a));
          s.ball(p, 4, C.orange);
          s.vec(p, 16 * cos(-.05 * s.t), 16 * sin(-.05 * s.t), C.yellow);
          vals(s, ['φ', 'Ω']);
        },
      ),
    ],
  ),
  en(
    're.magnitude',
    Cat.relativity,
    Level.school,
    'Звездни величини и модул на разстоянието|Stellar magnitudes and distance modulus',
    'Видимата величина зависи от разстоянието, абсолютната – не. Пет величини разлика са точно сто пъти по яркост.|Apparent magnitude depends on distance, absolute magnitude does not. Five magnitudes are exactly a factor of one hundred.',
    'Без космологични поправки; A е поглъщането от праха.|No cosmological corrections; A is dust extinction.',
    src: 'maggiore chapman',
    formula: r'm - M = 5 \lg \frac{d}{10 \t{ pc}} + A'.replaceAll(r'10 \t{ pc}', '10'),
    tags: 'яркост абсолютна величина парсек погсън',
    demos: [
      sc(
        r'''
        M|абсолютна величина (Слънце)|absolute magnitude (Sun)|mag|4.83|-10|18
        d|разстояние в парсеци|distance in parsecs||100|1|100000|log
        A|поглъщане от праха|dust extinction|mag|0|0|5''',
        r'''
        m|видима величина|apparent magnitude|mag|M + 5 \lg \frac{d}{10} + A
        μ|модул на разстоянието|distance modulus|mag|5 \lg \frac{d}{10}
        k|яркост спрямо величина 6|brightness relative to magnitude 6||10^{0.4 (6 - m)}|Под 1: не се вижда с просто око.|Below 1: not visible to the naked eye.''',
        x: 'd',
        y: 'm',
        draw: (s) {
          for (var i = 0; i < 60; i++) {
            s.circle(Offset(rnd(i) * 400, 20 + rnd(i, 2) * 130), .8, C.dim, fill: true);
          }
          final b = clamp01((9 - s['m']) / 14);
          s.glow(const Offset(230, 84), 12 + 60 * b, C.yellow, .2 + .8 * b);
          s.circle(const Offset(230, 84), 1 + 8 * b, C.yellow, fill: true);
          vals(s, ['m', 'μ', 'k']);
        },
      ),
    ],
  ),
  en(
    're.distances',
    Cat.relativity,
    Level.advanced,
    'Космологични разстояния|Cosmological distances',
    'В разширяваща се Вселена „разстоянието“ зависи от начина на измерване: по яркост или по ъглов размер.|In an expanding Universe “distance” depends on how it is measured: by brightness or by angular size.',
    'Плоска Вселена с материя и тъмна енергия; фотоните се запазват.|Flat Universe with matter and dark energy; photons are conserved.',
    limits: 'За z > около 1000 трябва да се добави и лъчението.|For z above about 1000 radiation must be added.',
    src: 'planck18 hartle',
    formula: r'D_L = (1 + z)^2 D_A',
    tags: 'червено отместване светимостно ъглово етерингтон',
    demos: [
      SceneDemo(
        [
          p('z', 'Червено отместване', 'Redshift', '', 1, .01, 10, log: true),
          p('H_0', 'Константа на Хъбъл', 'Hubble constant', 'km/(s·Mpc)', 67.4, 50, 90, scale: 1e3 / 3.0856775814913673e22),
          p('Ω_m', 'Дял на материята', 'Matter fraction', '', .315, .05, 1),
        ],
        [
          o('D_C', 'Съпътстващо разстояние', 'Comoving distance', 'm', (v) => _comoving(v['z'], v['H_0'], v['Ω_m'])),
          o('D_L', 'Светимостно разстояние', 'Luminosity distance', 'm', (v) => (1 + v['z']) * v['D_C']),
          o('D_A', 'Ъглово разстояние', 'Angular-diameter distance', 'm', (v) => v['D_C'] / (1 + v['z'])),
          o('k', 'Отношение D_L/D_A', 'Ratio D_L/D_A', '', (v) => v['D_L'] / v['D_A']),
        ],
        (v) => [
          law(
            'Съпътстващо разстояние',
            'Comoving distance',
            r"D_C = \frac{c}{H_0} ∫ \frac{dz'}{\sqrt{Ω_m (1 + z')^3 + 1 - Ω_m}}",
            'Пресмята се числено от 0 до z.',
            'Integrated numerically from 0 to z.',
          ),
          st('Светимостно разстояние', 'Luminosity distance', r'D_L = (1 + z) D_C'),
          st('Ъглово разстояние', 'Angular-diameter distance', r'D_A = \frac{D_C}{1 + z}'),
          st(
            'Отношение',
            'Ratio',
            r'k = \frac{D_L}{D_A}',
            'Винаги (1 + z)² – съотношение на Етерингтон.',
            'Always (1 + z)² – the Etherington relation.',
          ),
        ],
        (s) {
          const gpc = 3.0856775814913673e25;
          final pl = s.plot(const Rect.fromLTWH(56, 34, 324, 226), 0, 10, 0, 30, x: 'z', y: 'D, Gpc');
          final l = memo('cosmoD', [s['H_0'], s['Ω_m']], () => [for (var i = 1; i <= 60; i++) (i / 6, _comoving(i / 6, s['H_0'], s['Ω_m']) / gpc)]);
          pl.pts([for (final (z, d) in l) (z, d * (1 + z))], C.orange);
          pl.pts(l, C.teal);
          pl.pts([for (final (z, d) in l) (z, d / (1 + z))], C.blue);
          pl.vline(s['z'], C.yellow);
          for (final (i, (k, c)) in [('D_L', C.orange), ('D_C', C.teal), ('D_A', C.blue)].indexed) {
            s.text('$k = ${fmt(s[k] / gpc, 3)} Gpc', Offset(12 + i * 128, 10), c: c);
          }
        },
      ),
    ],
  ),
  en(
    're.colour',
    Cat.relativity,
    Level.university,
    'Цветен индекс B−V|Colour index B−V',
    'Разликата между величините в синьо и жълто показва температурата на звездата: по-малка стойност – по-гореща звезда.|The difference between blue and yellow magnitudes reveals the temperature: a smaller value means a hotter star.',
    'Калибровка за звезди близки до черно тяло (Балестерос); поглъщането от праха е извадено.|Calibration for near-black-body stars (Ballesteros); dust reddening removed.',
    limits: 'Емпирична; за много горещи или много студени звезди се ползват таблици.|Empirical; use tables for very hot or very cool stars.',
    src: 'maggiore chapman',
    formula: r'(B - V)_0 = (B - V) - E',
    tags: 'температура звезда зачервяване спектрален клас',
    demos: [
      sc(
        r'''
        B|величина в синьо|blue magnitude|mag|5.48|-2|15
        V|величина в жълто (Слънце)|visual magnitude (Sun)|mag|4.83|-2|15
        E|зачервяване от праха|dust reddening|mag|0|0|1''',
        r'''
        k|истински цветен индекс|intrinsic colour index|mag|B - V - E
        T|температура|temperature|K|4600 (\frac{1}{0.92 k + 1.7} + \frac{1}{0.92 k + 0.62})|Важи за −0,3 < k < 2.|Valid for −0.3 < k < 2.
        λ|максимум на излъчването|emission peak|m|\frac{0.002897771955}{T}''',
        draw: (s) {
          final pl = s.plot(const Rect.fromLTWH(56, 130, 324, 130), -.3, 2, 2000, 16000, x: 'B − V', y: 'T, K');
          double t(double k) => 4600 * (1 / (.92 * k + 1.7) + 1 / (.92 * k + .62));
          pl.fn(t, C.teal);
          final k = s['k'].clamp(-.3, 2).toDouble(), q = clamp01((t(k) - 3000) / 8000);
          pl.dot(k, t(k), C.yellow, guides: true);
          final c = q < .4 ? Color.lerp(C.red, C.yellow, q / .4)! : Color.lerp(C.yellow, C.blue, (q - .4) / .6)!;
          s.glow(const Offset(250, 70), 50, c);
          s.circle(const Offset(250, 70), 24, c, fill: true);
          vals(s, ['T', 'k', 'λ']);
          if (s['k'] < -.3 || s['k'] > 2) s.text(tr('извън обхвата', 'out of range'), const Offset(388, 14), align: 1, c: C.red);
        },
      ),
    ],
  ),
  en(
    're.chandrasekhar',
    Cat.relativity,
    Level.advanced,
    'Граница на Чандрасекар|Chandrasekhar limit',
    'Бяло джудже може да се крепи срещу гравитацията само до около 1,4 слънчеви маси. Над това то се свива или избухва.|A white dwarf can withstand gravity only up to about 1.4 solar masses. Beyond that it collapses or explodes.',
    'Студен напълно изроден електронен газ, μₑ е маса на електрон (2 за C и O).|Cold, fully degenerate electron gas; μₑ is mass per electron (2 for C and O).',
    limits: 'Въртенето, магнитното поле и общата относителност изменят границата с няколко процента.|Rotation, magnetic field and general relativity change the limit by several per cent.',
    src: 'hartle',
    formula: r"M_C ≈ 5.83 \frac{M_s}{μ_e^2}",
    tags: 'бяло джудже свръхнова изроден газ',
    demos: [
      sc(
        r'''
        μ|нуклони на електрон|nucleons per electron||2|1|2.2
        M|маса на звездата|star mass|M☉|0.6|0.1|1.4''',
        r'''
        M_C|гранична маса|limiting mass|kg|3.09797 \frac{(\frac{ħ c}{G})^{\frac{3}{2}}}{(μ · 1.66053907 · 10^{-27})^2}
        k|дял от границата|fraction of the limit||\frac{M}{M_C}
        R|радиус (за нерелативистично приближение)|radius (non-relativistic estimate)|m|4.512213 \frac{ħ^2}{G m_e (μ · 1.66053907 · 10^{-27})^{\frac{5}{3}} M^{\frac{1}{3}}}|По-тежкото бяло джудже е по-малко. Близо до границата радиусът пада още по-бързо.|A heavier white dwarf is smaller. Near the limit the radius drops even faster.''',
        x: 'M',
        y: 'R',
        draw: (s) {
          final k = s['k'], r = k < 1 ? 14 + 34 * (1 - k) : 10 * exp(-(s.t % 3));
          s.glow(const Offset(230, 84), r + 30, k < 1 ? C.blue : C.red);
          s.circle(const Offset(230, 84), r, k < 1 ? const Color(0xFFDCE9FF) : C.orange, fill: true);
          s.text(
            k < 1 ? tr('устойчиво', 'stable') : tr('над границата: колапс', 'beyond the limit: collapse'),
            const Offset(388, 14),
            align: 1,
            c: k < 1 ? C.green : C.red,
          );
          s.text('M_C = ${fmt(s['M_C'] / 1.98841e30, 3)} M☉', const Offset(12, 14), c: C.yellow);
          s.text(s.val('R'), const Offset(12, 30), c: C.dim);
        },
      ),
    ],
  ),
  en(
    're.titius',
    Cat.relativity,
    Level.school,
    'Правило на Тициус–Боде|Titius–Bode rule',
    'Проста редица, която случайно или не напомня разстоянията на планетите. Предсказа мястото на Церера, но се провали при Нептун.|A simple sequence that resembles planetary distances. It predicted Ceres but failed for Neptune.',
    'Историческо емпирично правило, не физичен закон. n = −∞ за Меркурий (0,4 AU).|Historical empirical rule, not a physical law. n = −∞ for Mercury (0.4 AU).',
    limits:
        'За Нептун грешката е около 29 %, за други системи не е доказано.|The error for Neptune is about 29 %; not established for other systems.',
    src: 'as',
    formula: r'a = 0.4 + 0.3 · 2^n',
    tags: 'планети церера редица емпирично',
    demos: [
      sc(
        r'''
        n|номер (0 Венера, 1 Земя, 2 Марс …)|index (0 Venus, 1 Earth, 2 Mars …)||1|0|7|int''',
        r'''
        a|разстояние по правилото в AU|distance by the rule in AU||0.4 + 0.3 · 2^n''',
        draw: (s) {
          const real = [.723, 1.0, 1.524, 2.77, 5.203, 9.537, 19.19, 30.07];
          final names = [
            tr('Венера', 'Venus'),
            tr('Земя', 'Earth'),
            tr('Марс', 'Mars'),
            tr('Церера', 'Ceres'),
            tr('Юпитер', 'Jupiter'),
            tr('Сатурн', 'Saturn'),
            tr('Уран', 'Uranus'),
            tr('Нептун', 'Neptune'),
          ];
          final pl = s.plot(const Rect.fromLTWH(56, 60, 324, 200), -.5, 7.5, -.4, 1.7, x: 'n', y: 'lg a');
          pl.fn((n) => log(.4 + .3 * pow(2, n)) / ln10, C.teal);
          for (final (i, r) in real.indexed) {
            s.circle(pl.at(i.toDouble(), log(r) / ln10), 5, i == s['n'].round() ? C.yellow : C.orange, fill: true);
          }
          final i = s['n'].round();
          s.text(
            '${names[i]}: ${tr('правило', 'rule')} ${fmt(s['a'], 3)} AU, ${tr('измерено', 'measured')} ${fmt(real[i], 3)} AU',
            const Offset(12, 10),
            c: C.yellow,
          );
          s.text('${tr('отклонение', 'deviation')} ${fmt((s['a'] / real[i] - 1) * 100, 2)} %', const Offset(12, 28), c: C.dim);
        },
      ),
    ],
  ),
  en(
    're.saha',
    Cat.relativity,
    Level.advanced,
    'Уравнение на Саха|Saha equation',
    'Показва каква част от атомите са йонизирани при дадена температура – ключ към спектрите на звездите.|It tells what fraction of atoms is ionised at a given temperature – the key to stellar spectra.',
    'Локално термодинамично равновесие, разредена плазма; водород (статистически множител 1).|Local thermodynamic equilibrium, dilute plasma; hydrogen (statistical factor 1).',
    src: 'chen kittel',
    formula: r'\frac{x^2}{1 - x} = \frac{1}{n} (\frac{2 π m_e k_B T}{h^2})^{\frac{3}{2}} \e{-\frac{χ}{k_B T}}',
    tags: 'йонизация звезди водород плазма',
    demos: [
      sc(
        r'''
        T|температура|temperature|K|10000|3000|30000
        n|концентрация на водорода|hydrogen density|1/m³|1e20|1e14|1e26|log
        χ|йонизационна енергия|ionisation energy|eV|13.598|5|25''',
        r'''
        K|дясна страна на уравнението|right side of the equation||\frac{1}{n} (\frac{2 π m_e k_B T}{h^2})^{\frac{3}{2}} \e{-\frac{χ}{k_B T}}
        x|йонизиран дял|ionised fraction||\frac{2 K}{K + \sqrt{K^2 + 4 K}}|Корен на x² + Kx − K = 0, записан устойчиво.|Root of x² + Kx − K = 0 in a numerically stable form.
        n_e|концентрация на електроните|electron density|1/m³|x n''',
        x: 'T',
        y: 'x',
        draw: (s) {
          for (var i = 0; i < 26; i++) {
            final p = Offset(150 + rnd(i) * 220 + 6 * sin(s.t * 2 + i), 30 + rnd(i, 2) * 108 + 6 * cos(s.t * 1.7 + i * 2)), ion = rnd(i, 3) < s['x'];
            s.ball(p, 5, C.red);
            final a = s.t * 5 + i, q = ion ? p + Offset(sin(i * 2.0 + s.t), cos(i * 3.0 + s.t * 1.3)) * 26 : p + Offset(cos(a), sin(a)) * 10;
            if (!ion) s.circle(p, 10, C.grid);
            s.circle(q, 2.2, C.blue, fill: true);
          }
          vals(s, ['x', 'n_e']);
        },
      ),
    ],
  ),
  en(
    're.drake',
    Cat.relativity,
    Level.school,
    'Уравнение на Дрейк|Drake equation',
    'Умножава седем оценки, за да получи броя на откриваемите цивилизации. Резултатът зависи изцяло от предположенията.|It multiplies seven estimates to get the number of detectable civilisations. The result depends entirely on the assumptions.',
    'Вероятностна оценка, не предсказание. Последните множители са неизвестни.|Probabilistic estimate, not a prediction. The last factors are unknown.',
    limits: 'Разумни предположения дават от под 1 до милиони – това е същината на урока.|Reasonable assumptions give anything from below 1 to millions – that is the point of the lesson.',
    src: 'as',
    formula: r'N = R f_p n_e f_l f_i f_c L',
    tags: 'извънземни цивилизации seti вероятност',
    demos: [
      sc(
        r'''
        R|нови звезди на година|new stars per year||2|0.5|10
        f_p|дял със планети|fraction with planets||0.9|0.1|1
        n_e|обитаеми планети на система|habitable planets per system||0.2|0.01|3|log
        f_l|дял с живот|fraction with life||0.1|1e-6|1|log
        f_i|дял с разум|fraction with intelligence||0.01|1e-6|1|log
        f_c|дял със сигнали|fraction sending signals||0.1|0.01|1|log
        L|време на излъчване, години|years of transmission||10000|100|1e9|log''',
        r'''
        N|брой цивилизации|number of civilisations||R f_p n_e f_l f_i f_c L
        P|шанс да има поне още една|chance of at least one||1 - \e{-N}|При Поасоново разпределение.|Assuming a Poisson distribution.''',
        draw: (s) {
          const o = Offset(200, 160);
          for (var i = 0; i < 500; i++) {
            final r = 100 * sqrt(rnd(i)), a = r * .06 + (i.isEven ? 0 : pi) + (rnd(i, 2) - .5) * 1.1 + s.t * .04;
            s.circle(o + Offset(cos(a) * r * 1.5, sin(a) * r * .8), 1, C.dim.withValues(alpha: .6), fill: true);
          }
          s.glow(o, 24, C.yellow);
          final n = min(60, s['N']).floor();
          for (var i = 0; i < n; i++) {
            final r = 30 + 65 * sqrt(rnd(i, 7)), a = rnd(i, 8) * 6.28 + s.t * .04;
            s.circle(o + Offset(cos(a) * r * 1.5, sin(a) * r * .8), 3.4, C.green, fill: true);
          }
          vals(s, ['N', 'P']);
        },
      ),
    ],
  ),
  en(
    're.parallax',
    Cat.relativity,
    Level.school,
    'Астрономически единици и паралакс|Astronomical units and parallax',
    'Близка звезда се измества спрямо далечните, докато Земята обикаля Слънцето. Парсекът се определя именно така.|A nearby star shifts against distant ones as Earth orbits the Sun. The parsec is defined this way.',
    'Малък ъгъл; p е половината годишно изместване.|Small angle; p is half the yearly shift.',
    src: 'as',
    formula: r'd = \frac{1}{p}',
    tags: 'парсек светлинна година астрономическа единица gaia',
    demos: [
      sc(
        r'''
        p|паралакс в ъглови секунди (Проксима)|parallax in arcseconds (Proxima)||0.768|0.001|1|log''',
        r'''
        d|разстояние в парсеци|distance in parsecs||\frac{1}{p}
        d_m|разстояние|distance|m|\frac{149597870700}{\tan(\frac{p π}{648000})}
        d_y|разстояние в светлинни години|distance in light years||\frac{d_m}{9.4607304725808 · 10^{15}}''',
        x: 'p',
        y: 'd',
        draw: (s) {
          const o = Offset(70, 84);
          final a = s.t, e = o + Offset(10 * cos(a), 40 * sin(a)), st = Offset(130 + 90 * (1 - .8 * clampLog(s['p'], .001, 1)), 84);
          s.path(Path()..addOval(Rect.fromCenter(center: o, width: 20, height: 80)), C.line);
          s.ball(o, 7, C.yellow);
          s.ball(e, 4, C.blue);
          s.ball(st, 5, C.orange);
          final k = (st.dy - e.dy) / (st.dx - e.dx), y = st.dy + k * (370 - st.dx);
          s.line(e, Offset(370, y.clamp(20, 148).toDouble()), C.teal, 1.4, true);
          for (var i = 0; i < 9; i++) {
            s.circle(Offset(372 + 10 * rnd(i), 26 + i * 14), 1.5, C.dim, fill: true);
          }
          vals(s, ['d', 'd_y'], at: const Offset(150, 12));
        },
      ),
    ],
  ),
  en(
    're.michelsonmorley',
    Cat.relativity,
    Level.university,
    'Опит на Майкелсън–Морли|Michelson–Morley experiment',
    'Търсели са „етерен вятър“: при завъртане ивиците трябвало да се изместят. Не се изместили – скоростта на светлината е еднаква във всички посоки.|They looked for an “ether wind”: rotating the device should have shifted the fringes. It did not – the speed of light is the same in all directions.',
    'Очакваното изместване е по класическата етерна хипотеза, до ред v²/c².|The expected shift follows the classical ether hypothesis to order v²/c².',
    src: 'up3:5 krane:2',
    formula: r'ΔN = \frac{2 L v^2}{λ c^2}',
    tags: 'етер скорост на светлината интерферометър',
    demos: [
      sc(
        r'''
        L|дължина на рамото|arm length|m|11|1|100
        v|скорост през „етера“|speed through the “ether”|km/s|30|0|300
        λ|дължина на вълната|wavelength|nm|550|400|700
        u|измерена горна граница, ивици|measured upper bound, fringes||0.01|0.001|0.1''',
        r'''
        ΔN|очаквано изместване|expected shift||\frac{2 L v^2}{λ c^2}|При завъртане на 90° рамената си сменят ролите.|After a 90° rotation the arms swap roles.
        k|очаквано / измерено|expected / measured||\frac{ΔN}{u}
        v_m|най-голяма съвместима скорост|largest compatible speed|m/s|c \sqrt{\frac{u λ}{2 L}}''',
        x: 'v',
        y: 'ΔN',
        draw: (s) {
          const o = Offset(130, 86);
          final a = pi / 2 * smooth(0, 1, sweep(s.t, 3)), u = Offset(cos(a), sin(a)), n = Offset(-u.dy, u.dx);
          s.line(o - u * 46, o + u * 60, C.red, 2);
          s.line(o - n * 46, o + n * 46, C.red, 2);
          s.line(o + (u + n) * 11, o - (u + n) * 11, C.blue, 4);
          for (final p in [u * 60.0, n * -46.0]) {
            final q = Offset(-p.dy, p.dx) / p.distance * 11;
            s.line(o + p - q, o + p + q, C.steel, 5);
          }
          for (var i = 0; i < 4; i++) {
            s.arrow(Offset(20, 40 + i * 30), Offset(48, 40 + i * 30), C.violet.withValues(alpha: .5));
          }
          for (final (x, k, t) in [(250.0, s['ΔN'], tr('очаквано', 'expected')), (325.0, 0.0, tr('видяно', 'observed'))]) {
            for (var i = 0; i < 27; i++) {
              s.rect(
                Rect.fromLTWH(x + i * 2, 50, 2.2, 66),
                Color.lerp(C.bg, C.red, (1 + cos(i / 27 * 4 * 2 * pi + 2 * pi * k * a / (pi / 2))) / 2)!,
                fill: true,
                round: 0,
              );
            }
            s.text(t, Offset(x + 27, 122), align: 0, c: C.dim, size: 10);
          }
          s.text(s.val('ΔN'), const Offset(200, 10), align: 0, c: C.yellow);
        },
      ),
    ],
  ),
  en(
    're.vlasov',
    Cat.relativity,
    Level.advanced,
    'Уравнение на Власов|Vlasov equation',
    'Описва плазма без удари: частиците се движат в собственото си средно поле, а плътността във фазовото пространство се запазва.|It describes collisionless plasma: particles move in their own mean field and phase-space density is conserved.',
    'Без удари, самосъгласувано поле. Показана е двупоточната неустойчивост с частици в клетка.|No collisions, self-consistent field. The two-stream instability is shown with a particle-in-cell model.',
    limits: 'Малък брой частици и едно измерение; служи за качествена картина. Нарастването се смята точно от дисперсионното уравнение.|Few particles in one dimension; qualitative picture. The growth rate is computed exactly from the dispersion relation.',
    src: 'chen',
    formula: r'\frac{∂f}{∂t} + v \frac{∂f}{∂x} + \frac{q E}{m} \frac{∂f}{∂v} = 0',
    tags: 'двупоточна неустойчивост фазово пространство плазма pic',
    demos: [
      sc(
        r'''
        n|електронна концентрация|electron density|1/m³|1e16|1e12|1e22|log
        v|скорост на всеки поток|speed of each beam|km/s|1000|100|10000
        K|вълново число k·v/ω_p|wave number k·v/ω_p||0.6|0.1|1.5''',
        r'''
        ω_p|плазмена честота|plasma frequency|rad/s|\sqrt{\frac{n e^2}{ε_0 m_e}}
        D|квадрат на честотата спрямо ω_p²|squared frequency relative to ω_p²||K^2 + 0.5 - \sqrt{0.25 + 2 K^2}|Отрицателен: смущението расте. Границата е K = 1.|Negative: the perturbation grows. The boundary is K = 1.
        λ|дължина на вълната на смущението|perturbation wavelength|m|\frac{2 π v}{K ω_p}''',
        draw: (s) {
          const n = 400, cells = 64;
          final frames = memo('vlasov', [s['K']], () {
            final k = s['K'], L = 2 * pi / k;
            final x = [for (var i = 0; i < n; i++) ((i + .5) / n * L + .01 * L * sin(2 * pi * (i + .5) / n)) % L],
                v = [for (var i = 0; i < n; i++) i.isEven ? 1.0 : -1.0];
            final out = <List<Offset>>[];
            const dt = .1;
            final dx = L / cells;
            for (var step = 0; step < 400; step++) {
              final rho = List<double>.filled(cells, 1.0);
              for (final q in x) {
                final c = q / dx, i = c.floor() % cells, f = c - c.floor();
                rho[i] -= (1 - f) * cells / n;
                rho[(i + 1) % cells] -= f * cells / n;
              }
              final e = List<double>.filled(cells, 0);
              for (var i = 1; i < cells; i++) {
                e[i] = e[i - 1] + .5 * (rho[i] + rho[i - 1]) * dx;
              }
              final m = e.reduce((a, b) => a + b) / cells;
              for (var j = 0; j < n; j++) {
                final c = x[j] / dx, i = c.floor() % cells, f = c - c.floor();
                v[j] -= ((e[i] - m) * (1 - f) + (e[(i + 1) % cells] - m) * f) * dt;
                x[j] = (x[j] + v[j] * dt) % L;
              }
              if (step % 4 == 0) out.add([for (var j = 0; j < n; j++) Offset(x[j] / L, v[j])]);
            }
            return out;
          });
          final pl = s.plot(const Rect.fromLTWH(56, 50, 324, 210), 0, 1, -3, 3, x: 'x / λ', y: 'v / v₀');
          final f = frames[(s.t * 10).floor() % frames.length];
          for (final (i, p) in f.indexed) {
            s.circle(pl.at(p.dx, p.dy.clamp(-3, 3)), 1.3, i.isEven ? C.orange : C.blue, fill: true);
          }
          s.text(s.val('ω_p'), const Offset(12, 10), c: C.dim);
          s.text(
            s['D'] < 0 ? tr('неустойчиво', 'unstable') : tr('устойчиво', 'stable'),
            const Offset(388, 10),
            align: 1,
            c: s['D'] < 0 ? C.red : C.green,
          );
          s.text(s.val('D'), const Offset(12, 26), c: C.yellow);
        },
      ),
    ],
  ),
  en(
    're.aurora',
    Cat.relativity,
    Level.school,
    'Полярни сияния|Aurora',
    'Заредени частици се спускат по магнитните линии към полюсите и карат кислорода и азота да светят.|Charged particles follow magnetic field lines to the poles and make oxygen and nitrogen glow.',
    'Зелена линия 557,7 nm и червена 630 nm на кислорода; магнитно поле на Земята като дипол.|Oxygen green 557.7 nm and red 630 nm lines; Earth’s magnetic field as a dipole.',
    limits: 'Обикновено частиците се ускоряват в магнитосферата, а не влизат направо от слънчевия вятър.|Particles are usually accelerated in the magnetosphere rather than entering directly from the solar wind.',
    src: 'chen chapman',
    formula: r'r_L = \frac{m_e v}{e B},  λ = \frac{h c}{E}',
    tags: 'северно сияние магнитосфера кислород слънчев вятър',
    demos: [
      sc(
        r'''
        E|енергия на електрона|electron energy|keV|5|0.5|30
        B|магнитно поле|magnetic field|µT|50|1|65
        ε|енергия на прехода в кислорода|oxygen transition energy|eV|2.2232|1.5|3.2''',
        r'''
        v|скорост на електрона|electron speed|m/s|c \sqrt{1 - \frac{1}{(1 + \frac{E}{m_e c^2})^2}}
        r_L|радиус на спиралата|spiral radius|m|\frac{m_e v (1 + \frac{E}{m_e c^2})}{e B}
        f|честота на въртене|gyration frequency|Hz|\frac{v}{2 π r_L}
        λ|цвят на светенето|colour of the glow|m|\frac{h c}{ε}''',
        x: 'E',
        y: 'r_L',
        draw: (s) {
          final nm = s['λ'] * 1e9, c = nm > 600 ? C.red : (nm > 490 ? C.green : C.violet);
          s.path(Path()..addArc(Rect.fromCircle(center: const Offset(200, 330), radius: 210), pi, pi), C.blue, w: 3);
          for (var i = 0; i < 46; i++) {
            final x = 110 + i * 4.0, h = 34 + 18 * sin(i * .35 + s.t) + 8 * rnd(i), y = 104 - 8 * sin(i * .2 + s.t * .6);
            s.line(Offset(x, y), Offset(x, y - h), c.withValues(alpha: .28 + .2 * sin(i * .5 + s.t * 2)), 3.4);
          }
          for (var i = 0; i < 3; i++) {
            final u = (s.t * .3 + i / 3) % 1, x = 140 + i * 60.0;
            s.poly([for (var k = 0; k < 26; k++) Offset(x + 6 * sin(k * .9), 10 + (u * 90 - k * 1.6).clamp(0, 90))], C.yellow, w: 1.2);
          }
          vals(s, ['λ', 'r_L']);
        },
      ),
    ],
  ),
];

/// Съпътстващо разстояние по Симпсон за плоска Вселена.
double _comoving(double z, double h, double m) {
  double f(double x) => 1 / sqrt(m * pow(1 + x, 3) + 1 - m);
  const n = 200;
  var sum = f(0) + f(z);
  for (var i = 1; i < n; i++) {
    sum += (i.isOdd ? 4 : 2) * f(z * i / n);
  }
  return 299792458 / h * sum * z / n / 3;
}
