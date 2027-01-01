import 'compact.dart';
import 'draw.dart';
import 'dsl.dart';

/// PhysiLab 3.1 · предложения 58–76: вълни, звук и оптика.
final v31Waves = <Entry>[
  en(
    'wv.group',
    Cat.waves,
    Level.university,
    'Фазова и групова скорост|Phase and group velocity',
    'Гребените се движат с фазовата скорост, а обвивката (сигналът) – с груповата. При дисперсия те се различават.|Crests move with the phase velocity while the envelope (the signal) moves with the group velocity. With dispersion they differ.',
    'Тесен спектър в среда с дисперсия; тук две близки честоти.|Narrow spectrum in a dispersive medium; two nearby frequencies here.',
    limits: 'При силно поглъщане груповата скорост губи смисъла на скорост на сигнала.|With strong absorption the group velocity is no longer the signal velocity.',
    src: 'up1:16',
    formula: r'v_f = \frac{ω}{k},  v_g = \frac{dω}{dk}',
    tags: 'дисперсия пакет обвивка',
    demos: [
      sc(
        r'''
        k_1|вълново число 1|wave number 1|rad/m|10|5|10
        k_2|вълново число 2|wave number 2|rad/m|11|10.5|20
        ω_1|кръгова честота 1|angular frequency 1|rad/s|20|5|60
        ω_2|кръгова честота 2|angular frequency 2|rad/s|21|5|60''',
        r'''
        v_f|фазова скорост|phase velocity|m/s|\frac{ω_1 + ω_2}{k_1 + k_2}
        v_g|групова скорост|group velocity|m/s|\frac{ω_2 - ω_1}{k_2 - k_1}''',
        rate: .5,
        draw: (s) {
          final a = <Offset>[], e = <Offset>[], f = <Offset>[];
          for (var i = 0; i <= 380; i += 2) {
            final x = i / 60, env = 2 * cos((s['k_2'] - s['k_1']) / 2 * x - (s['ω_2'] - s['ω_1']) / 2 * s.t);
            final y = sin(s['k_1'] * x - s['ω_1'] * s.t) + sin(s['k_2'] * x - s['ω_2'] * s.t);
            a.add(Offset(10.0 + i, 150 - 36 * y));
            e.add(Offset(10.0 + i, 150 - 36 * env));
            f.add(Offset(10.0 + i, 150 + 36 * env));
          }
          s.poly(e, C.orange.withValues(alpha: .8), w: 1.5);
          s.poly(f, C.orange.withValues(alpha: .8), w: 1.5);
          s.poly(a, C.teal);
          s.arrow(const Offset(60, 252), Offset(60 + 25 * s['v_f'].clamp(-3, 8), 252), C.teal, label: 'v_f');
          s.arrow(const Offset(60, 276), Offset(60 + 25 * s['v_g'].clamp(-3, 8), 276), C.orange, label: 'v_g');
          vals(s, ['v_f', 'v_g']);
        },
      ),
    ],
  ),
  en(
    'wv.impedance',
    Cat.waves,
    Level.university,
    'Акустичен импеданс|Acoustic impedance',
    'На границата между две среди звукът се отразява толкова повече, колкото повече се различават импедансите им.|At a boundary sound is reflected the more strongly, the more the impedances of the two media differ.',
    'Плоска вълна, перпендикулярно падане, без поглъщане.|Plane wave, normal incidence, no absorption.',
    src: 'up1:16',
    formula: r'R = (\frac{Z_2 - Z_1}{Z_2 + Z_1})^2',
    tags: 'ултразвук гел ехография отражение',
    demos: [
      sc(
        r'''
        ρ_1|плътност 1 (вода)|density 1 (water)|kg/m³|998|0.1|9000|log
        c_1|скорост на звука 1|speed of sound 1|m/s|1482|100|6500
        ρ_2|плътност 2 (стомана)|density 2 (steel)|kg/m³|7850|0.1|9000|log
        c_2|скорост на звука 2|speed of sound 2|m/s|5960|100|6500''',
        r'''
        Z_1|импеданс 1|impedance 1|Pa·s/m|ρ_1 c_1
        Z_2|импеданс 2|impedance 2|Pa·s/m|ρ_2 c_2
        R|отразен дял от енергията|reflected energy fraction||(\frac{Z_2 - Z_1}{Z_2 + Z_1})^2
        T|преминал дял|transmitted fraction||\frac{4 Z_1 Z_2}{(Z_1 + Z_2)^2}|R + T = 1: енергията се запазва.|R + T = 1: energy is conserved.''',
        x: 'ρ_2',
        y: 'R',
        draw: (s) {
          s.rect(const Rect.fromLTWH(20, 40, 180, 90), C.water.withValues(alpha: .25), fill: true, round: 0);
          s.rect(const Rect.fromLTWH(200, 40, 180, 90), C.steel.withValues(alpha: .45), fill: true, round: 0);
          final u = s.t % 4;
          double pulse(double x) => exp(-sq(x / 14)) * cos(x * .5);
          final r = (s['Z_2'] - s['Z_1']) / (s['Z_2'] + s['Z_1']), t = 2 * s['Z_2'] / (s['Z_1'] + s['Z_2']);
          s.poly([
            for (var x = 20.0; x <= 380; x += 1.5)
              Offset(
                x,
                85 - 20 * (x < 200 ? pulse(x - 40 - 90 * u) + r * pulse(400 - x - 40 - 90 * u) : min(2, t) * pulse((x - 200) * 1.0 + 160 - 90 * u)),
              ),
          ], C.yellow);
          vals(s, ['R', 'T'], step: 14);
          s.text(s.val('Z_1'), const Offset(110, 134), align: 0, c: C.dim, size: 10);
          s.text(s.val('Z_2'), const Offset(290, 134), align: 0, c: C.dim, size: 10);
        },
      ),
    ],
  ),
  en(
    'wv.helmholtz',
    Cat.waves,
    Level.university,
    'Резонатор на Хелмхолц|Helmholtz resonator',
    'Въздухът в гърлото на бутилка трепти като маса върху „пружината“ на въздуха вътре.|The air in the neck of a bottle vibrates like a mass on the “spring” of the air inside.',
    'Размерите са много по-малки от дължината на вълната; тясно гърло. L′ включва поправка за двата края (1,7r, с фланец).|Dimensions much smaller than the wavelength; narrow neck. L′ includes end corrections (1.7r, flanged).',
    src: 'up1:16',
    formula: r"f = \frac{c}{2 π} \sqrt{\frac{A}{V L'}}",
    tags: 'бутилка бас рефлекс китара',
    demos: [
      sc(
        r'''
        V|обем|volume|L|0.75|0.05|50
        r|радиус на гърлото|neck radius|mm|9|2|60
        L|дължина на гърлото|neck length|mm|80|1|200
        c|скорост на звука|speed of sound|m/s|343|300|1000''',
        r'''
        A|сечение на гърлото|neck area|m²|π r^2
        L_e|ефективна дължина|effective length|m|L + 1.7 r
        f|резонансна честота|resonance frequency|Hz|\frac{c}{2 π} \sqrt{\frac{A}{V L_e}}
        λ|дължина на вълната|wavelength|m|\frac{c}{f}|Трябва да е много по-голяма от съда.|Must be much larger than the vessel.''',
        x: 'V',
        y: 'f',
        draw: (s) {
          final d = 6 * sin(s.t * 7);
          s.poly(
            const [
              Offset(190, 24),
              Offset(190, 62),
              Offset(155, 84),
              Offset(155, 140),
              Offset(245, 140),
              Offset(245, 84),
              Offset(210, 62),
              Offset(210, 24),
            ],
            C.blue,
            w: 3,
          );
          s.rect(Rect.fromLTWH(192, 32 + d, 16, 26), C.orange, fill: true);
          s.spring(const Offset(200, 138), Offset(200, 60 + d), C.dim, 7, 9);
          for (var i = 0; i < 3; i++) {
            final r = (s.t * 20 + i * 16) % 48;
            s.path(
              Path()..addArc(Rect.fromCircle(center: const Offset(200, 20), radius: r), -2.6, 2.1),
              C.teal.withValues(alpha: 1 - r / 48),
              w: 1.5,
            );
          }
          vals(s, ['f', 'λ']);
        },
      ),
    ],
  ),
  en(
    'wv.mach',
    Cat.waves,
    Level.school,
    'Ударна вълна и конус на Мах|Shock wave and Mach cone',
    'Тяло, по-бързо от звука, изпреварва вълните си. Те се събират в конус – той е свръхзвуковият „гръм“.|A body faster than sound outruns its own waves. They pile up into a cone, heard as the sonic boom.',
    'Свръхзвуково движение (v > c) в неподвижна еднородна среда; линейно приближение далеч от тялото.|Supersonic motion (v > c) in a uniform medium at rest; linear approximation away from the body.',
    src: 'up1:17',
    formula: r'\sin α = \frac{c}{v}',
    tags: 'самолет свръхзвуков число на мах',
    demos: [
      sc(
        r'''
        M|число на Мах|Mach number||1.8|1.02|5
        c|скорост на звука|speed of sound|m/s|340|250|400
        h|височина на полета|flight height|km|10|0.1|20''',
        r'''
        v|скорост|speed|m/s|M c
        α|ъгъл на конуса|cone half-angle|°|\arcsin \frac{1}{M}
        x|изоставане на гърма|distance the boom lags behind|m|\frac{h}{\tan α}''',
        x: 'M',
        y: 'α',
        draw: (s) {
          final x0 = 120 + 220 * sweep(s.t, 3), k = 30.0 / s['M'];
          for (var i = 0; i < 12; i++) {
            final d = i * 30.0;
            if (x0 - d < 100) break;
            s.circle(Offset(x0 - d, 84), k * i, C.blue.withValues(alpha: .7));
          }
          final a = s['α'], l = x0 - 110;
          s.line(Offset(x0, 84), Offset(x0 - l, 84 - l * tan(a)), C.red, 2);
          s.line(Offset(x0, 84), Offset(x0 - l, 84 + l * tan(a)), C.red, 2);
          s.ball(Offset(x0, 84), 5, C.orange);
          vals(s, ['α', 'v', 'x']);
        },
      ),
    ],
  ),
  en(
    'wv.soliton',
    Cat.waves,
    Level.advanced,
    'Солитон|Soliton',
    'Самотна вълна, която пази формата си, защото разтеглянето и стръмването ѝ се уравновесяват. По-високата е по-бърза.|A solitary wave keeps its shape because spreading and steepening balance. The taller one is faster.',
    'Уравнение на Кортевег–де Фриз в безразмерен вид u_t + 6u·u_x + u_xxx = 0.|Korteweg–de Vries equation in dimensionless form u_t + 6u·u_x + u_xxx = 0.',
    limits: 'Два солитона минават един през друг и само се отместват; тук е точното двусолитонно решение.|Two solitons pass through each other and only shift; the exact two-soliton solution is shown.',
    src: 'strogatz',
    formula: r'u = \frac{c}{2 \cosh^2(\frac{\sqrt{c}}{2} (x - c t))}',
    tags: 'кдв kdv канал вълна нелинейна',
    demos: [
      sc(
        r'''
        c|скорост (безразмерна)|speed (dimensionless)||1|0.2|4
        x|положение|position||0.5|-10|10
        t|време|time||0|0|5''',
        r'''
        A|височина|height||\frac{c}{2}
        ξ|положение спрямо гребена|position relative to the crest||x - c t
        u|отклонение|displacement||\frac{c}{2 (\cosh(\frac{\sqrt{c}}{2} ξ))^2}
        w|ширина|width||\frac{2}{\sqrt{c}}|По-високият солитон е и по-тесен.|A taller soliton is also narrower.''',
        x: 'x',
        y: 'u',
        draw: (s) {
          // Двусолитонно решение u = 2 (ln τ)″ с k₁ = √c, k₂ = √c / 2.
          final a = sqrt(s['c']), b = a / 2, m = sq((a - b) / (a + b)), t = (s.t * 1.6 % 24 - 12) / (a * a * a);
          double u(double x) {
            final e = exp(a * x - a * a * a * t), f = exp(b * x - b * b * b * t), g = m * e * f, T = 1 + e + f + g;
            final d1 = (a * e + b * f + (a + b) * g) / T, d2 = (a * a * e + b * b * f + sq(a + b) * g) / T;
            return 2 * (d2 - d1 * d1);
          }

          final l = [for (var i = 0; i <= 190; i++) Offset(10 + i * 2.0, 132 - 180 * u((i - 95) / 95 * 24 / a) / (a * a))];
          s.poly([...l, const Offset(390, 146), const Offset(10, 146)], C.water.withValues(alpha: .4), close: true, fill: true);
          s.poly(l, C.blue, w: 2.4);
          vals(s, ['u', 'A']);
        },
      ),
    ],
  ),
  en(
    'wv.energy',
    Cat.waves,
    Level.university,
    'Енергия и мощност на вълната|Energy and power of a wave',
    'Вълната пренася енергия без да пренася вещество. Мощността расте с квадрата на амплитудата и на честотата.|A wave carries energy without carrying matter. The power grows with the square of both amplitude and frequency.',
    'Хармонична вълна по дълга струна, без загуби.|Harmonic wave on a long string, no losses.',
    src: 'up1:16',
    formula: r'P = \frac{1}{2} μ v ω^2 A^2',
    tags: 'струна амплитуда мощност',
    demos: [
      sc(
        r'''
        μ|линейна плътност|linear density|g/m|10|0.5|100
        F|опън|tension|N|100|1|500
        A|амплитуда|amplitude|mm|5|0|50
        f|честота|frequency|Hz|60|1|500''',
        r'''
        v|скорост на вълната|wave speed|m/s|\sqrt{\frac{F}{μ}}
        ω|кръгова честота|angular frequency|rad/s|2 π f
        P|средна мощност|mean power|W|\frac{μ v ω^2 A^2}{2}
        w|енергия на единица дължина|energy per unit length|J/m|\frac{P}{v}''',
        x: 'A',
        y: 'P',
        draw: (s) {
          final a = 32 * sqrt(s['A'] / .05), k = .03 + .05 * s['f'] / 500;
          final l = [for (var x = 20.0; x <= 380; x += 2) Offset(x, 84 - a * sin(k * (x - 20) - 3 * s.t))];
          s.poly(l, C.teal, w: 2.6);
          s.circle(Offset(200, 84 - a * sin(k * 180 - 3 * s.t)), 5, C.orange, fill: true);
          s.arrow(const Offset(300, 138), const Offset(370, 138), C.yellow, label: 'P');
          vals(s, ['P', 'v']);
        },
      ),
    ],
  ),
  en(
    'wv.sabine',
    Cat.waves,
    Level.university,
    'Реверберация (Сабин)|Reverberation (Sabine)',
    'След спиране на звука стаята „звучи“ още малко. Меките повърхности скъсяват това време.|After a sound stops the room keeps ringing briefly. Soft surfaces shorten that time.',
    'Дифузно поле, малко и равномерно поглъщане.|Diffuse field, small and evenly spread absorption.',
    limits: 'При средно поглъщане над около 0,2 формулата надценява времето.|Above an average absorption of about 0.2 the formula overestimates the time.',
    src: 'up1:17',
    formula: r'T_{60} = 0.161 \frac{V}{A}',
    tags: 'зала ехо акустика поглъщане',
    demos: [
      sc(
        r'''
        V|обем на залата|room volume|m³|200|20|20000|log
        S|обща площ на стените|total surface area|m²|210|40|6000
        α|среден коефициент на поглъщане|mean absorption coefficient||0.1|0.01|0.5''',
        r'''
        A|еквивалентна площ на поглъщане|equivalent absorption area|m²|α S
        T_{60}|време за спад с 60 dB|time to decay by 60 dB|s|0.161 \frac{V}{A}''',
        x: 'α',
        y: 'T_60',
        draw: (s) {
          const r = Rect.fromLTWH(140, 24, 220, 116);
          s.rect(r, C.line, w: 3);
          final u = s.t % 5, a = exp(-6.9 * u / max(.3, s['T_60'])).clamp(0.0, 1.0);
          double fold(double x, double l) {
            final m = x % (2 * l);
            return m < l ? m : 2 * l - m;
          }

          for (var i = 0; i < 40; i++) {
            final f = i * pi / 20;
            s.circle(
              Offset(r.left + fold(70 + cos(f) * u * 90, 220), r.top + fold(50 + sin(f) * u * 90, 116)),
              2.4,
              C.teal.withValues(alpha: a),
              fill: true,
            );
          }
          s.ball(const Offset(210, 74), 6, C.orange);
          s.text('${fmt(10 * log(max(a, 1e-6)) / ln10, 2)} dB', const Offset(12, 40), c: C.dim);
          vals(s, ['T_60']);
        },
      ),
    ],
  ),
  en(
    'op.thinfilm',
    Cat.optics,
    Level.university,
    'Тънък слой: интерференция и просветляване|Thin film: interference and antireflection',
    'Вълните от двете повърхности на слоя се усилват или гасят. Четвъртвълнов слой намалява отражението на обективите.|Waves from the two film surfaces reinforce or cancel. A quarter-wave layer reduces reflection from lenses.',
    'Перпендикулярно падане, непоглъщащи среди. n_f ≈ √(n₀n_s) – слой между въздух и стъкло.|Normal incidence, non-absorbing media. n_f ≈ √(n₀n_s) – a layer between air and glass.',
    limits: 'Пълно гасене има само за една дължина на вълната и само когато n_f = √(n₀n_s).|Complete cancellation occurs at one wavelength only, and only when n_f = √(n₀n_s).',
    src: 'up3:3',
    formula: r'd = \frac{λ_0}{4 n_f},  n_f = \sqrt{n_0 n_s}',
    tags: 'антирефлексно покритие очила обектив сапунен мехур',
    demos: [
      sc(
        r'''
        n_0|показател на средата отвън|index of the outer medium||1|1|2
        n_f|показател на слоя (MgF₂)|film index (MgF₂)||1.38|1|2.5
        n_s|показател на стъклото|glass index||1.52|1|2.5
        d|дебелина на слоя|film thickness|nm|99.6|0|600
        λ|дължина на вълната във вакуум|vacuum wavelength|nm|550|380|750''',
        r'''
        r_1|отражение от горната повърхност|upper-surface amplitude||\frac{n_0 - n_f}{n_0 + n_f}
        r_2|отражение от долната повърхност|lower-surface amplitude||\frac{n_f - n_s}{n_f + n_s}
        δ|фазова разлика за двоен ход|round-trip phase|rad|\frac{4 π n_f d}{λ}
        R|отразен дял|reflectance||\frac{(r_1 + r_2)^2 (\cos(\frac{δ}{2}))^2 + (r_1 - r_2)^2 (\sin(\frac{δ}{2}))^2}{(1 + r_1 r_2)^2 (\cos(\frac{δ}{2}))^2 + (1 - r_1 r_2)^2 (\sin(\frac{δ}{2}))^2}|Равностойна формула със сборове от квадрати; запазва точността при гасене.|Equivalent sum-of-squares expression preserves accuracy near cancellation.
        R_0|без покритие|uncoated||(\frac{n_0 - n_s}{n_0 + n_s})^2
        d_4|четвъртвълнова дебелина|quarter-wave thickness|m|\frac{λ}{4 n_f}''',
        x: 'd',
        y: 'R',
        draw: (s) {
          final h = 10 + 50 * s['d'] / 6e-7;
          s.rect(Rect.fromLTWH(120, 78, 240, h), C.violet.withValues(alpha: .35), fill: true, round: 0);
          s.rect(Rect.fromLTWH(120, 78 + h, 240, 142 - 78 - h + 8), C.steel.withValues(alpha: .5), fill: true, round: 0);
          s.arrow(const Offset(150, 24), const Offset(200, 78), C.yellow);
          s.arrow(const Offset(200, 78), const Offset(250, 24), C.orange);
          s.line(const Offset(200, 78), Offset(200 + h * .5, 78 + h), C.yellow, 2);
          s.line(Offset(200 + h * .5, 78 + h), Offset(200 + h, 78), C.orange, 2);
          s.arrow(Offset(200 + h, 78), Offset(250 + h, 24), C.orange);
          vals(s, ['R', 'R_0', 'd_4']);
        },
      ),
    ],
  ),
  en(
    'op.lensmaker',
    Cat.optics,
    Level.university,
    'Уравнение на производителя на лещи|Lensmaker’s equation',
    'Фокусното разстояние зависи от кривините и от показателя на лещата спрямо околната среда. Под вода лещата е по-слаба.|Focal length depends on the curvatures and on the lens index relative to its surroundings. Under water a lens is weaker.',
    'Тънка леща, параксиални лъчи. R > 0, когато центърът на кривината е от страната на преминалата светлина.|Thin lens, paraxial rays. R > 0 when the centre of curvature is on the transmitted side.',
    src: 'up3:2',
    formula: r'\frac{1}{f} = (\frac{n_l}{n_m} - 1) (\frac{1}{R_1} - \frac{1}{R_2})',
    tags: 'фокусно разстояние диоптър кривина очила',
    demos: [
      sc(
        r'''
        n_l|показател на лещата|lens index||1.52|1.3|2
        n_m|показател на средата|surrounding index||1|1|1.7
        R_1|радиус на първата повърхност|radius of the first surface|cm|20|5|100
        R_2|радиус на втората повърхност|radius of the second surface|cm|-20|-100|-5''',
        r'''
        D|оптична сила|optical power|1/m|(\frac{n_l}{n_m} - 1) (\frac{1}{R_1} - \frac{1}{R_2})
        f|фокусно разстояние|focal length|m|\frac{1}{D}''',
        x: 'n_l',
        y: 'D',
        draw: (s) {
          double sag(double r, double y) => 400 * (y * y / 1e5) / (r.abs() * 2);
          final l = [for (var y = -46.0; y <= 46; y += 4) Offset(200 - 3 - sag(s['R_1'], 46) + sag(s['R_1'], y), 84 + y)];
          final r = [for (var y = 46.0; y >= -46; y -= 4) Offset(200 + 3 + sag(s['R_2'], 46) - sag(s['R_2'], y), 84 + y)];
          s.poly([...l, ...r], C.blue.withValues(alpha: .5), close: true, fill: true);
          s.line(const Offset(20, 84), const Offset(390, 84), C.line, 1, true);
          final f = s['f'] * 300;
          for (final y in [-34.0, -17.0, 17.0, 34.0]) {
            s.line(Offset(30, 84 + y), Offset(200, 84 + y), C.yellow, 1.6);
            s.line(Offset(200, 84 + y), Offset(380, 84 + y - y * 180 / f), C.yellow, 1.6);
          }
          if (f > 0 && f < 180) s.circle(Offset(200 + f, 84), 4, C.red, fill: true);
          vals(s, ['f', 'D']);
        },
      ),
    ],
  ),
  en(
    'op.fresnel',
    Cat.optics,
    Level.university,
    'Число на Френел|Fresnel number',
    'Показва дали дифракцията е близка (Френел, F ≳ 1) или далечна (Фраунхофер, F ≪ 1).|It tells whether diffraction is near-field (Fresnel, F ≳ 1) or far-field (Fraunhofer, F ≪ 1).',
    'Отвор с радиус a, плоска вълна, разстояние z ≫ a.|Aperture of radius a, plane wave, distance z ≫ a.',
    src: 'up3:4',
    formula: r'F = \frac{a^2}{λ z}',
    tags: 'дифракция близко поле далечно поле отвор',
    demos: [
      sc(
        r'''
        a|радиус на отвора|aperture radius|mm|1|0.05|10|log
        λ|дължина на вълната|wavelength|nm|550|380|1100
        z|разстояние до екрана|distance to the screen|m|1|0.05|100|log''',
        r'''
        F|число на Френел|Fresnel number||\frac{a^2}{λ z}
        z_1|граница на далечното поле (F = 1)|far-field boundary (F = 1)|m|\frac{a^2}{λ}
        I|интензитет по оста спрямо падащия|on-axis intensity relative to incident||4 (\sin(\frac{π F}{2}))^2|При четно F центърът е тъмен, при нечетно – ярък.|For even F the centre is dark, for odd F it is bright.''',
        x: 'z',
        y: 'I',
        draw: (s) {
          s.rect(const Rect.fromLTWH(60, 20, 8, 44), C.steel, fill: true);
          s.rect(const Rect.fromLTWH(60, 100, 8, 44), C.steel, fill: true);
          for (var i = 0; i < 5; i++) {
            final x = 10 + (i * 12 + s.t * 12) % 48;
            s.line(Offset(x, 40), Offset(x, 124), C.blue, 1.2);
          }
          for (var i = 0; i < 7; i++) {
            final r = 10 + (i * 22 + s.t * 22) % 150;
            s.path(Path()..addArc(Rect.fromCircle(center: const Offset(64, 82), radius: r), -.7, 1.4), C.blue.withValues(alpha: 1 - r / 170), w: 1.2);
          }
          s.circle(const Offset(300, 82), 46, C.yellow.withValues(alpha: .12), fill: true);
          s.circle(const Offset(300, 82), 22, C.yellow.withValues(alpha: (s['I'] / 4).clamp(0.03, 1)), fill: true);
          vals(s, ['F', 'I'], at: const Offset(110, 14));
          s.text(
            s['F'] < .1 ? tr('далечно поле', 'far field') : (s['F'] < 1 ? tr('преход', 'transition') : tr('близко поле', 'near field')),
            const Offset(110, 134),
            c: C.dim,
          );
        },
      ),
    ],
  ),
  en(
    'op.airy',
    Cat.optics,
    Level.university,
    'Петно на Ейри и предел на дифракцията|Airy disk and the diffraction limit',
    'Дори идеална леща изобразява точката като петно. По-големият отвор дава по-малко петно.|Even a perfect lens images a point as a spot. A larger aperture gives a smaller spot.',
    'Кръгъл отвор, далечна зона, без аберации.|Circular aperture, far field, no aberrations.',
    src: 'up3:4',
    formula: r'θ = 1.22 \frac{λ}{D}',
    tags: 'релей разделителна способност телескоп бесел',
    demos: [
      sc(
        r'''
        λ|дължина на вълната|wavelength|nm|550|380|1000
        D|диаметър на отвора|aperture diameter|mm|100|1|10000|log
        f|фокусно разстояние|focal length|m|1|0.01|50|log''',
        r'''
        θ|ъглов радиус на първия тъмен пръстен|angular radius of the first dark ring|rad|1.22 \frac{λ}{D}
        r|радиус на петното във фокуса|spot radius in the focus|m|θ f
        N|светлосила f/D|f-number f/D||\frac{f}{D}''',
        x: 'λ',
        y: 'r',
        draw: (s) {
          const o = Offset(220, 82);
          final j = memo('airy', const [], () => [for (var i = 0; i <= 60; i++) _airy(i * .2)]);
          for (var i = 60; i >= 0; i--) {
            s.circle(o, i * 1.1 + 1, Color.lerp(C.bg, C.yellow, pow(j[i], .35).toDouble())!, fill: true);
          }
          s.circle(o, 3.8317 / .2 * 1.1, C.red.withValues(alpha: .7), w: 1);
          vals(s, ['θ', 'r', 'N']);
        },
      ),
    ],
  ),
  en(
    'op.planckball',
    Cat.optics,
    Level.university,
    'Радиометрия: излъчване на абсолютно черно тяло|Radiometry: black-body emission',
    'Спектралната плътност на излъчване зависи само от температурата. С нагряване максимумът се измества към по-късите вълни.|Spectral exitance depends only on temperature. Heating shifts the maximum to shorter wavelengths.',
    'Абсолютно черно тяло в равновесие. B е спектралната яркост в W/(m²·sr·m), M – излъченият поток на единица площ в W/m².|Black body in equilibrium. B is spectral radiance in W/(m²·sr·m); M is exitance in W/m².',
    limits: 'Радиометричните величини (W) не са същото като фотометричните (lm) – последните отчитат окото.|Radiometric quantities (W) differ from photometric ones (lm), which include the eye’s response.',
    src: 'up3:6 up2',
    formula: r'B = \frac{2 h c^2}{λ^5} \frac{1}{\e{\frac{h c}{λ k_B T}} - 1}',
    tags: 'яркост поток радианс планк лумен ват стерадиан',
    demos: [
      sc(
        r'''
        T|температура|temperature|K|5772|500|12000
        λ|дължина на вълната|wavelength|nm|500|100|3000''',
        r'''
        B|спектрална яркост|spectral radiance|W/(m²·sr·m)|\frac{2 h c^2}{λ^5} \frac{1}{\e{\frac{h c}{λ k_B T}} - 1}
        M|пълно излъчване|total exitance|W/m²|\frac{2 π^5 k_B^4}{15 h^3 c^2} T^4
        L|пълна яркост|total radiance|W/(m²·sr)|\frac{M}{π}|За ламбертов източник потокът е π пъти яркостта.|For a Lambertian source the exitance is π times the radiance.''',
        x: 'λ',
        y: 'B',
        draw: (s) {
          final k = clamp01((s['T'] - 500) / 9000),
              c = Color.lerp(Color.lerp(C.red, C.yellow, min(1, k * 2)), const Color(0xFFCFE4FF), clamp01(k * 2 - 1))!;
          s.glow(const Offset(230, 82), 60, c);
          s.circle(const Offset(230, 82), 30, c, fill: true);
          vals(s, ['B', 'M', 'L']);
        },
      ),
    ],
  ),
  en(
    'op.lambert',
    Cat.optics,
    Level.school,
    'Закон на Ламберт (косинусов)|Lambert’s cosine law',
    'Матова повърхност излъчва най-силно перпендикулярно. Наклонена към светлината площ получава по-малко.|A matt surface emits most strongly along its normal. A tilted surface receives less light.',
    'Идеално дифузна (ламбертова) повърхност; точков източник за осветеността.|Ideally diffuse (Lambertian) surface; point source for the illuminance.',
    src: 'hecht',
    formula: r'I = I_0 \cos θ,  E = \frac{I_0 \cos θ}{r^2}',
    tags: 'осветеност лукс кандела дифузен',
    demos: [
      sc(
        r'''
        I_0|интензитет по нормалата|intensity along the normal|cd|100|1|10000|log
        θ|ъгъл|angle|°|40|0|90
        r|разстояние|distance|m|2|0.2|20''',
        r'''
        I|интензитет под ъгъл θ|intensity at angle θ|cd|I_0 \cos θ
        E|осветеност на наклонена площ|illuminance of a tilted surface|lx|\frac{I_0 \cos θ}{r^2}
        Φ|пълен светлинен поток|total luminous flux|lm|π I_0|За ламбертов източник, който свети в полусфера.|For a Lambertian source emitting into a hemisphere.''',
        x: 'θ',
        y: 'E',
        draw: (s) {
          const o = Offset(200, 134);
          s.line(const Offset(110, 134), const Offset(290, 134), C.steel, 5);
          s.poly([for (var i = -30; i <= 30; i++) o + Offset(sin(i * pi / 60), -cos(i * pi / 60)) * (100 * cos(i * pi / 60))], C.teal);
          final a = s['θ'], u = Offset(sin(a), -cos(a));
          s.arrow(o, o + u * (100 * cos(a) + 1), C.yellow, label: 'I');
          s.line(o, const Offset(200, 24), C.line, 1, true);
          s.angle(o, 26, pi / 2 - a, pi / 2, 'θ');
          vals(s, ['I', 'E', 'Φ']);
        },
      ),
    ],
  ),
  en(
    'op.pressure',
    Cat.optics,
    Level.university,
    'Светлинно налягане|Radiation pressure',
    'Светлината има импулс и натиска. Огледалото получава двойно повече от черната повърхност.|Light carries momentum and pushes. A mirror receives twice as much as a black surface.',
    'Перпендикулярно падане; ρ е отразеният дял, останалото се поглъща.|Normal incidence; ρ is the reflected fraction, the rest is absorbed.',
    src: 'up2:16',
    formula: r'p = (1 + ρ) \frac{I}{c}',
    tags: 'слънчево платно импулс фотон',
    demos: [
      sc(
        r'''
        I|интензитет (слънчев при 1 AU)|intensity (sunlight at 1 AU)|W/m²|1361|1|100000|log
        ρ|отразен дял|reflected fraction||0.9|0|1
        A|площ|area|m²|100|0.01|10000|log
        m|маса на платното|sail mass|kg|5|0.1|1000|log''',
        r'''
        p|налягане|pressure|Pa|(1 + ρ) \frac{I}{c}
        F|сила|force|N|p A
        a|ускорение|acceleration|m/s²|\frac{F}{m}''',
        x: 'ρ',
        y: 'p',
        draw: (s) {
          final x = 230 + 40 * sweep(s.t, 4) * s['F'].clamp(0, .01) / .01;
          for (var i = 0; i < 4; i++) {
            final q = (s.t * 60 + i * 55) % 190, y = 44.0 + i * 26;
            if (30 + q < x) photon(s, Offset(max(20, q), y), Offset(30 + q, y), C.yellow, lambda: 9);
            if (rnd(i, (s.t * .3).floor()) < s['ρ'] && 30 + q < x) {
              photon(s, Offset(x - 5, y + 10), Offset(max(20, x - 5 - q), y + 10), C.orange.withValues(alpha: .6), lambda: 9);
            }
          }
          s.poly([Offset(x, 26), Offset(x + 14, 84), Offset(x, 142)], C.steel, w: 5);
          s.arrow(Offset(x + 20, 84), Offset(x + 70, 84), C.red, label: 'F');
          s.text(s.val('p'), const Offset(12, 10), c: C.yellow);
          s.text(s.val('a'), const Offset(388, 10), align: 1, c: C.dim);
        },
      ),
    ],
  ),
  en(
    'op.cherenkov',
    Cat.optics,
    Level.university,
    'Излъчване на Вавилов–Черенков|Cherenkov radiation',
    'Заредена частица, по-бърза от светлината в средата (но не във вакуум), излъчва синкава светлина в конус.|A charged particle faster than light in the medium (but not in vacuum) emits bluish light in a cone.',
    'βn > 1. Заредена частица в прозрачна среда.|βn > 1. Charged particle in a transparent medium.',
    limits: 'Под прага няма излъчване.|There is no emission below the threshold.',
    src: 'pdg griff',
    formula: r'\cos θ = \frac{1}{n β}',
    tags: 'реактор синьо сияние детектор неутрино',
    demos: [
      sc(
        r'''
        β|скорост v/c|speed v/c||0.95|0.76|0.9999
        n|показател на пречупване (вода)|refractive index (water)||1.333|1.32|2''',
        r'''
        θ|ъгъл на излъчване|emission angle|°|\arccos \frac{1}{n β}
        β_t|прагова скорост|threshold speed||\frac{1}{n}
        γ_t|прагов Лоренцов фактор|threshold Lorentz factor||\frac{1}{\sqrt{1 - β_t^2}}
        N|фотони на метър (400–700 nm)|photons per metre (400–700 nm)|1/m|2 π \frac{1}{137.036} (\sin θ)^2 (\frac{1}{4 · 10^{-7}} - \frac{1}{7 · 10^{-7}})''',
        x: 'β',
        y: 'θ',
        draw: (s) {
          final x0 = 110 + 240 * sweep(s.t, 3), k = 1 / (s['n'] * s['β']);
          s.line(const Offset(100, 84), const Offset(380, 84), C.line, 1, true);
          for (var i = 0; i < 12; i++) {
            final d = i * 24.0;
            if (x0 - d < 100) break;
            s.circle(Offset(x0 - d, 84), d * k, C.blue.withValues(alpha: .55));
          }
          final a = asin(k.clamp(0.0, 1.0)), l = x0 - 100;
          for (final q in [-1.0, 1.0]) {
            s.line(Offset(x0, 84), Offset(x0 - min(l, 58 / tan(a)), 84 + q * min(l * tan(a), 58)), C.blue, 3);
          }
          s.ball(Offset(x0, 84), 5, C.orange);
          vals(s, ['θ', 'N', 'β_t']);
        },
      ),
    ],
  ),
  en(
    'op.raman',
    Cat.optics,
    Level.advanced,
    'Раманово разсейване|Raman scattering',
    'Малка част от светлината се разсейва с променена честота, защото молекулата взема или дава трептяща енергия.|A small part of light is scattered at a shifted frequency because a molecule takes up or gives off vibrational energy.',
    'Стоксова линия ν₀ − ν_v, антистоксова ν₀ + ν_v. Отношението е за топлинно равновесие.|Stokes line ν₀ − ν_v, anti-Stokes ν₀ + ν_v. The ratio assumes thermal equilibrium.',
    src: 'hecht',
    formula: r'ν = ν_0 ± ν_v',
    tags: 'стокс антистокс спектър молекула вълново число',
    demos: [
      sc(
        r'''
        λ_0|дължина на вълната на лазера|laser wavelength|nm|532|350|1100
        k_v|трептене на молекулата (вълново число)|molecular vibration (wavenumber)|1/cm|1000|100|4000
        T|температура|temperature|K|300|50|1000''',
        r'''
        λ_s|стоксова линия|Stokes line|m|\frac{1}{\frac{1}{λ_0} - k_v}
        λ_a|антистоксова линия|anti-Stokes line|m|\frac{1}{\frac{1}{λ_0} + k_v}
        E_v|енергия на трептенето|vibration energy|J|h c k_v
        k|отношение на интензитетите I_a/I_s|intensity ratio I_a/I_s||(\frac{λ_s}{λ_a})^4 \e{-\frac{E_v}{k_B T}}''',
        x: 'k_v',
        y: 'λ_s',
        draw: (s) {
          for (final (y, n) in [(136.0, 'v = 0'), (118.0, 'v = 1')]) {
            s.line(Offset(110, y), Offset(350, y), C.blue, 2);
            s.text(n, Offset(356, y - 7), c: C.blue, size: 10);
          }
          s.line(const Offset(110, 42), const Offset(350, 42), C.line, 1, true);
          for (final (x, a, b, c, n) in [
            (150.0, 136.0, 136.0, C.green, tr('Релей', 'Rayleigh')),
            (230.0, 136.0, 118.0, C.red, tr('Стокс', 'Stokes')),
            (310.0, 118.0, 136.0, C.violet, tr('антистокс', 'anti-Stokes')),
          ]) {
            s.arrow(Offset(x - 10, a), Offset(x - 10, 44), C.green);
            s.arrow(Offset(x + 10, 44), Offset(x + 10, b), c);
            s.text(n, Offset(x, 26), align: 0, c: c, size: 10);
          }
          s.text(s.val('λ_s'), const Offset(12, 8), c: C.red);
          s.text(s.val('λ_a'), const Offset(200, 8), align: 0, c: C.violet);
          s.text(s.val('k'), const Offset(388, 8), align: 1, c: C.dim);
        },
      ),
    ],
  ),
  en(
    'op.michelson',
    Cat.optics,
    Level.university,
    'Интерферометър на Майкелсън|Michelson interferometer',
    'Лъчът се разделя, двата се връщат и интерферират. Преместване с половин дължина на вълната сменя една ивица.|A beam is split, the halves return and interfere. Moving a mirror by half a wavelength shifts one fringe.',
    'Монохроматична светлина, идеален делител 50/50, въздух/вакуум.|Monochromatic light, ideal 50/50 splitter, air/vacuum.',
    src: 'up3:3',
    formula: r'Δd = \frac{m λ}{2}',
    tags: 'ивици огледало измерване ligo',
    demos: [
      sc(
        r'''
        λ|дължина на вълната|wavelength|nm|633|380|1100
        Δd|преместване на огледалото|mirror displacement|µm|1|0|4''',
        r'''
        m|брой преминали ивици|number of fringes passed||\frac{2 Δd}{λ}
        φ|фазова разлика|phase difference|rad|\frac{4 π Δd}{λ}
        I|интензитет спрямо най-големия|intensity relative to maximum||\frac{1 + \cos φ}{2}''',
        x: 'Δd',
        y: 'I',
        draw: (s) {
          const b = Offset(170, 90);
          final mx = 300 + 20 * s['Δd'] / 4e-6;
          s.block(const Rect.fromLTWH(20, 80, 46, 20), C.red, tr('лазер', 'laser'));
          s.line(const Offset(66, 90), Offset(mx, 90), C.red, 2);
          s.line(const Offset(170, 90), const Offset(170, 26), C.red, 2);
          s.line(const Offset(170, 90), const Offset(170, 136), C.red.withValues(alpha: .2 + .8 * s['I']), 3);
          s.line(b + const Offset(-16, 16), b + const Offset(16, -16), C.blue, 4);
          s.line(const Offset(150, 24), const Offset(190, 24), C.steel, 6);
          s.line(Offset(mx, 72), Offset(mx, 108), C.steel, 6);
          s.arrow(Offset(mx + 6, 64), Offset(mx + 30, 64), C.yellow, label: 'Δd');
          for (var r = 24; r > 0; r--) {
            s.circle(const Offset(245, 126), r * .9, Color.lerp(C.bg, C.red, (1 + cos(s['φ'] - r * r * .028)) / 2)!, fill: true);
          }
          s.text(s.val('m'), const Offset(12, 10), c: C.yellow);
          s.text(s.val('I'), const Offset(12, 26), c: C.dim);
        },
      ),
    ],
  ),
  en(
    'op.fabryperot',
    Cat.optics,
    Level.advanced,
    'Интерферометър на Фабри–Перо|Fabry–Pérot interferometer',
    'Между две огледала светлината минава само на резонансните честоти. По-доброто отражение прави линиите по-тесни.|Between two mirrors light passes only at resonant frequencies. Better reflection makes the lines narrower.',
    'Плоскопаралелни огледала без поглъщане; без дисперсия n_g = n.|Plane-parallel mirrors without absorption; without dispersion n_g = n.',
    src: 'hecht',
    formula: r'2 n L \cos θ = m λ,  Δν = \frac{c}{2 n_g L}',
    tags: 'резонатор финес лазер спектър еталон',
    demos: [
      sc(
        r'''
        L|разстояние между огледалата|mirror separation|mm|0.01|0.005|10|log
        n|показател на пречупване|refractive index||1|1|3.5
        R|отражение на огледалата|mirror reflectivity||0.9|0.1|0.999
        λ|дължина на вълната|wavelength|nm|633|400|1600
        θ|ъгъл вътре|inner angle|°|0|0|15''',
        r'''
        Δν|свободен спектрален диапазон|free spectral range|Hz|\frac{c}{2 n L}
        F|финес|finesse||\frac{π \sqrt{R}}{1 - R}
        δν|ширина на линията|line width|Hz|\frac{Δν}{F}
        δ|фаза за двоен ход|round-trip phase|rad|\frac{4 π n L \cos θ}{λ}
        T|пропускане|transmission||\frac{1}{1 + \frac{4 R}{(1 - R)^2} (\sin(\frac{δ}{2}))^2}'''
            .replaceAll('δν', 'w'),
        x: 'θ',
        y: 'T',
        draw: (s) {
          final n = (2 + 12 * s['R']).round();
          s.rect(const Rect.fromLTWH(150, 28, 8, 112), C.steel, fill: true);
          s.rect(const Rect.fromLTWH(250, 28, 8, 112), C.steel, fill: true);
          s.arrow(const Offset(40, 36), const Offset(148, 40), C.yellow);
          var a = 1.0;
          for (var i = 0; i < n; i++) {
            final y = 40 + i * 6.5;
            s.line(Offset(i.isEven ? 158 : 250, y), Offset(i.isEven ? 250 : 158, y + 6.5), C.orange.withValues(alpha: a), 1.8);
            if (i.isEven) s.arrow(Offset(260, y + 6.5), Offset(330, y + 9), C.yellow.withValues(alpha: a * (.2 + .8 * s['T'])));
            a *= sqrt(s['R']) * .95;
          }
          vals(s, ['T', 'F'], at: const Offset(12, 60));
          s.text(s.val('Δν'), const Offset(12, 92), c: C.dim);
        },
      ),
    ],
  ),
  en(
    'op.fresnellens',
    Cat.optics,
    Level.university,
    'Лещи на Френел|Fresnel lenses',
    'Лещата е „нарязана“ на пръстени: запазва се наклонът на повърхността, а излишното стъкло се маха.|The lens is cut into rings: the surface slope stays while the excess glass is removed.',
    'Тънки призматични пръстени, параксиално приближение, успореден сноп.|Thin prismatic rings, paraxial approximation, parallel beam.',
    limits: 'Стъпалата разсейват светлина, затова изображението е по-лошо от това на обикновена леща.|The steps scatter light, so the image is poorer than with an ordinary lens.',
    src: 'hecht',
    formula: r'\tan α = \frac{\sin β}{n - \cos β},  \tan β = \frac{r}{f}',
    tags: 'фар проектор концентратор пръстени',
    demos: [
      sc(
        r'''
        f|фокусно разстояние|focal length|cm|30|5|200
        n|показател на пречупване|refractive index||1.49|1.3|1.8
        r|радиус на пръстена|ring radius|cm|5|0.1|20
        N|брой пръстени|number of rings||20|4|200|int
        R|радиус на лещата|lens radius|cm|10|1|50''',
        r'''
        β|нужно отклонение на лъча|required beam deflection|°|\arctan \frac{r}{f}
        α|наклон на пръстена|ring slope angle|°|\arctan \frac{\sin β}{n - \cos β}|Точно за плоска входна страна.|Exact for a flat entrance face.
        w|ширина на един пръстен|width of one ring|m|\frac{R}{N}
        h|височина на стъпалото|step height|m|w \tan α''',
        x: 'r',
        y: 'α',
        draw: (s) {
          const n = 7;
          final f = 60 + 100 * clampLog(s['f'], .05, 2);
          for (final q in [-1.0, 1.0]) {
            for (var i = 0; i < n; i++) {
              final y0 = 84 + q * i * 8.0, y1 = 84 + q * (i + 1) * 8.0, h = 2.0 + i * 1.5;
              s.poly([Offset(170, y0), Offset(176 + h, y0), Offset(176, y1), Offset(170, y1)], C.blue, close: true, fill: true);
            }
            for (final i in [1.5, 3.5, 5.5]) {
              s.line(Offset(50, 84 + q * i * 8), Offset(176, 84 + q * i * 8), C.yellow, 1.5);
              s.line(Offset(176, 84 + q * i * 8), Offset(176 + f, 84), C.yellow, 1.5);
            }
          }
          s.circle(Offset(176 + f, 84), 4, C.red, fill: true);
          vals(s, ['α', 'β', 'h']);
        },
      ),
    ],
  ),
];

/// Относителен интензитет на дифракция от кръгъл отвор: (2J₁(x)/x)².
double _airy(double x) {
  if (x < 1e-9) return 1;
  var sum = 0.0;
  for (var i = 0; i < 200; i++) {
    final a = pi * (i + .5) / 200;
    sum += cos(a - x * sin(a));
  }
  return sq(2 * sum / 200 / x);
}
