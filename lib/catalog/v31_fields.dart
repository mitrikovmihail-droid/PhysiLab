import 'compact.dart';
import 'draw.dart';
import 'dsl.dart';

/// PhysiLab 3.1 · предложения 19–29: полета и магнетизъм.
final v31Fields = <Entry>[
  en(
    'em.laplace',
    Cat.em,
    Level.university,
    'Уравнение на Лаплас|Laplace’s equation',
    'В област без заряди потенциалът във всяка точка е средната стойност на потенциала около нея.|In a charge-free region the potential at each point is the average of the potential around it.',
    'Електростатика, област без свободни заряди, зададени потенциали по границата.|Electrostatics, charge-free region, potentials given on the boundary.',
    src: 'griff:3',
    formula: r'∇^2 φ = 0',
    tags: 'потенциал граница релаксация поле',
    demos: [
      sc(
        r'''
        U|потенциал на горната стена|top wall potential|V|100|-200|200
        q|положение по x (дял от страната)|x position (fraction of the side)||0.5|0|1
        h|положение по y (дял от страната)|y position (fraction of the side)||0.5|0|0.95''',
        r'''
        φ_1|първи член на реда|first term of the series|V|\frac{4 U}{π} \sin(π q) \frac{\sinh(π h)}{\sinh(π)}
        φ_3|трети член|third term|V|\frac{4 U}{3 π} \sin(3 π q) \frac{\sinh(3 π h)}{\sinh(3 π)}
        φ_5|пети член|fifth term|V|\frac{4 U}{5 π} \sin(5 π q) \frac{\sinh(5 π h)}{\sinh(5 π)}
        φ|потенциал (три члена)|potential (three terms)|V|φ_1 + φ_3 + φ_5|В центъра точната стойност е U/4: средното от четирите стени.|At the centre the exact value is U/4: the mean of the four walls.''',
        draw: (s) {
          const n = 24;
          final g = memo('laplace', const [], () {
            final f = [for (var i = 0; i <= n; i++) List<double>.filled(n + 1, i == n ? 1 : 0)];
            for (var k = 0; k < 900; k++) {
              for (var i = 1; i < n; i++) {
                for (var j = 1; j < n; j++) {
                  f[i][j] = (f[i - 1][j] + f[i + 1][j] + f[i][j - 1] + f[i][j + 1]) / 4;
                }
              }
            }
            return f;
          });
          const r = Rect.fromLTWH(110, 46, 216, 216);
          for (var i = 0; i < n; i++) {
            for (var j = 0; j < n; j++) {
              final v = (g[i][j] + g[i + 1][j] + g[i][j + 1] + g[i + 1][j + 1]) / 4 * s['U'] / 200;
              s.rect(
                Rect.fromLTWH(r.left + j * 9, r.bottom - (i + 1) * 9, 9.3, 9.3),
                Color.lerp(C.bg2, v >= 0 ? C.orange : C.blue, min(1, v.abs() * 1.8))!,
                fill: true,
                round: 0,
              );
            }
          }
          s.rect(r, C.line, w: 2);
          s.line(r.topLeft, r.topRight, C.red, 4);
          s.text('U = ${s.q_('U')}', const Offset(218, 28), align: 0, c: C.red);
          s.text('0 V', const Offset(104, 150), align: 1, c: C.dim);
          final p = Offset(r.left + r.width * s['q'], r.bottom - r.height * s['h']);
          s.circle(p, 5, C.yellow, w: 2.5);
          s.text(s.val('φ'), const Offset(12, 14), c: C.yellow, bold: true);
        },
      ),
    ],
  ),
  en(
    'em.dipole',
    Cat.em,
    Level.university,
    'Електричен дипол|Electric dipole',
    'Два равни разноименни заряда на малко разстояние. Полето ги завърта по посока на силовите линии.|Two equal opposite charges a small distance apart. A field turns them along the field lines.',
    'Еднородно външно поле; полето на самия дипол е за r ≫ d.|Uniform external field; the dipole’s own field is for r ≫ d.',
    src: 'griff:3 up2:5',
    formula: r'p = q d,  τ = p E \sin θ',
    tags: 'диполен момент въртящ момент вода молекула',
    demos: [
      sc(
        r'''
        q|заряд|charge|nC|2|0.1|10
        d|разстояние между зарядите|charge separation|mm|5|1|20
        E|външно поле|external field|kV/m|50|0|500
        θ|ъгъл към полето|angle to the field|°|50|0|180
        r|разстояние по оста|distance along the axis|cm|10|5|50''',
        r'''
        p|диполен момент|dipole moment|C·m|q d
        τ|въртящ момент|torque|N·m|p E \sin θ
        W|енергия в полето|energy in the field|J|-p E \cos θ|Най-малка, когато диполът сочи по полето.|Lowest when the dipole points along the field.
        E_p|поле на дипола по оста|dipole field on the axis|V/m|\frac{2 p}{4 π ε_0 r^3}''',
        x: 'θ',
        y: 'τ',
        draw: (s) {
          for (var i = 0; i < 5; i++) {
            s.arrow(Offset(90, 40 + i * 22.0), Offset(330, 40 + i * 22), C.grid);
          }
          const o = Offset(210, 84);
          final a = s['θ'] * cos(s.t * 1.8), u = Offset(cos(a), -sin(a)) * 34;
          s.line(o - u, o + u, C.dim, 4);
          s.ball(o + u, 11, C.red, '+');
          s.ball(o - u, 11, C.blue, '−');
          s.text('E', const Offset(336, 32), c: C.teal, bold: true);
          vals(s, ['τ', 'W']);
        },
      ),
    ],
  ),
  en(
    'em.dielectric',
    Cat.em,
    Level.university,
    'Поляризация и диелектрици|Polarisation and dielectrics',
    'Полето разтегля молекулите на диелектрика. Свързаните заряди по повърхностите отслабват полето вътре.|The field stretches the molecules of a dielectric. Bound surface charges weaken the field inside.',
    'Линеен, изотропен, еднороден диелектрик между плоски електроди.|Linear, isotropic, uniform dielectric between plane electrodes.',
    limits: 'При силно поле настъпва пробив, който моделът не описва.|Breakdown at strong fields is not modelled.',
    src: 'griff:4 up2:8',
    formula: r'D = ε_0 E + P',
    tags: 'диелектрична проницаемост свързан заряд кондензатор',
    demos: [
      sc(
        r'''
        U|напрежение|voltage|V|100|0|500
        d|разстояние между електродите|electrode gap|mm|1|0.1|10
        ε_r|относителна проницаемост|relative permittivity||4|1|20
        A|площ|area|cm²|50|1|500''',
        r'''
        E|поле в диелектрика|field in the dielectric|V/m|\frac{U}{d}
        P|поляризация|polarisation|C/m²|ε_0 (ε_r - 1) E|Равна на плътността на свързания заряд по повърхността.|Equals the bound surface charge density.
        D|електрична индукция|electric displacement|C/m²|ε_0 E + P|Равна на плътността на свободния заряд по електродите.|Equals the free charge density on the electrodes.
        C|капацитет|capacitance|F|\frac{ε_0 ε_r A}{d}''',
        x: 'ε_r',
        y: 'P',
        draw: (s) {
          s.rect(const Rect.fromLTWH(120, 34, 160, 7), C.red, fill: true);
          s.rect(const Rect.fromLTWH(120, 122, 160, 7), C.blue, fill: true);
          s.rect(const Rect.fromLTWH(126, 45, 148, 73), C.teal.withValues(alpha: .18), fill: true);
          final k = clamp01(log(1 + s['P'] * 1e6) / 3) * (.9 + .1 * sin(s.t * 2));
          for (var i = 0; i < 7; i++) {
            for (var j = 0; j < 3; j++) {
              final o = Offset(140 + i * 20, 59 + j * 23), h = 7.5 * k;
              s.path(Path()..addOval(Rect.fromCenter(center: o, width: 11, height: 11 + h)), C.dim, w: 1);
              s.circle(o - Offset(0, h), 2.4, C.blue, fill: true);
              s.circle(o + Offset(0, h), 2.4, C.red, fill: true);
            }
          }
          vals(s, ['P', 'D', 'C'], at: const Offset(290, 50));
        },
      ),
    ],
  ),
  en(
    'em.mmoment',
    Cat.em,
    Level.school,
    'Магнитен диполен момент|Magnetic dipole moment',
    'Рамка с ток се държи като малък магнит. Полето се стреми да насочи момента ѝ по силовите линии.|A current loop behaves like a small magnet. A field tends to align its moment with the field lines.',
    'Плоска рамка в еднородно поле, постоянен ток.|Plane coil in a uniform field, constant current.',
    src: 'up2:11 griff:6',
    formula: r'm = N I A,  τ = m B \sin θ',
    tags: 'рамка двигател галванометър момент',
    demos: [
      sc(
        r'''
        N|брой навивки|number of turns||50|1|500|int
        I|ток|current|A|0.5|0|5
        A|площ|area|cm²|20|1|200
        B|индукция|flux density|mT|100|0|1000
        θ|ъгъл между m и B|angle between m and B|°|60|0|180''',
        r'''
        m|магнитен момент|magnetic moment|A·m²|N I A
        τ|въртящ момент|torque|N·m|m B \sin θ
        W|енергия|energy|J|-m B \cos θ''',
        x: 'I',
        y: 'τ',
        draw: (s) {
          for (var i = 0; i < 5; i++) {
            s.arrow(Offset(90, 40 + i * 22.0), Offset(330, 40 + i * 22), C.grid);
          }
          const o = Offset(210, 84);
          final a = s['θ'] * cos(s.t * 1.8), u = Offset(cos(a), -sin(a)), n = Offset(-u.dy, u.dx);
          final e = [for (var i = 0; i <= 40; i++) o + n * (36 * cos(i * pi / 20)) + u * (9 * sin(i * pi / 20))];
          s.poly(e, C.orange, w: 3);
          for (var i = 0; i < 6; i++) {
            final k = ((i / 6 + s.t * .15) % 1) * 40.0;
            if (s['I'] > 0) s.circle(Offset.lerp(e[k.floor()], e[(k.floor() + 1).clamp(0, 40)], k % 1)!, 3, C.yellow, fill: true);
          }
          s.arrow(o, o + u * 52, C.red, label: 'm');
          s.text('B', const Offset(336, 32), c: C.teal, bold: true);
          vals(s, ['m', 'τ']);
        },
      ),
    ],
  ),
  en(
    'em.vecpot',
    Cat.em,
    Level.advanced,
    'Векторен потенциал|Vector potential',
    'Магнитното поле се извежда от помощно поле A. Извън дългия соленоид B е нула, но A не е.|The magnetic field derives from an auxiliary field A. Outside a long solenoid B is zero, but A is not.',
    'Безкраен соленоид, магнитостатика. A е определен с точност до градиент (калибровка ∇·A = 0).|Infinite solenoid, magnetostatics. A is defined up to a gradient (gauge ∇·A = 0).',
    src: 'griff:5',
    formula: r'B = ∇ × A',
    tags: 'калибровка соленоид ааронов бом',
    demos: [
      sc(
        r'''
        B|индукция в соленоида|flux density in the solenoid|mT|100|0|1000
        R|радиус на соленоида|solenoid radius|cm|2|0.5|5
        r|разстояние от оста|distance from the axis|cm|3|0.1|10''',
        r'''
        k|по-малкото от r и R|the smaller of r and R|m|\frac{r + R - ¦r - R¦}{2}
        A|векторен потенциал|vector potential|Wb/m|\frac{B k^2}{2 r}|Вътре расте пропорционално на r, вън намалява като 1/r.|Grows as r inside and falls as 1/r outside.
        Φ|поток през окръжност с радиус r|flux through a circle of radius r|Wb|2 π r A|Циркулацията на A е равна на магнитния поток.|The circulation of A equals the magnetic flux.''',
        x: 'r',
        y: 'A',
        draw: (s) {
          const o = Offset(210, 84);
          final R = 700 * s['R'];
          s.circle(o, R, C.blue.withValues(alpha: .25), fill: true);
          s.circle(o, R, C.orange, w: 3);
          for (final r in [16.0, 34.0, 52.0, 70.0]) {
            final a = r < R ? r / R : R / r;
            for (var i = 0; i < 8; i++) {
              final f = i * pi / 4 + .3 * s.t * a, p = o + Offset(cos(f), sin(f)) * r;
              s.vec(p, sin(f) * 16 * a, -cos(f) * 16 * a, C.teal, w: 1.5);
            }
          }
          s.circle(o, 3, C.blue, fill: true);
          s.text('B', o + const Offset(6, 2), c: C.blue);
          vals(s, ['A', 'Φ']);
        },
      ),
    ],
  ),
  en(
    'em.hopkinson',
    Cat.em,
    Level.university,
    'Закон на Хопкинсън (магнитна верига)|Hopkinson’s law (magnetic circuit)',
    'Магнитният поток е магнитодвижещото напрежение, разделено на магнитното съпротивление. Въздушната междина обикновено доминира.|Magnetic flux is the magnetomotive force divided by the reluctance. An air gap usually dominates.',
    'Линеен магнитопровод (без насищане), без разсейване на потока.|Linear core (no saturation), no flux leakage.',
    src: 'up2:12 griff:6',
    formula: r'N I = Φ (R_m + R_g)',
    tags: 'магнитно съпротивление сърцевина междина релуктанс',
    demos: [
      sc(
        r'''
        N|брой навивки|number of turns||200|1|2000|int
        I|ток|current|A|1|0|10
        l|дължина на желязото|core length|cm|30|5|100
        A|сечение|cross-section|cm²|4|0.5|50
        μ_r|относителна проницаемост|relative permeability||2000|1|10000|log
        g|въздушна междина|air gap|mm|0.5|0|5''',
        r'''
        R_m|съпротивление на желязото|core reluctance|A/Wb|\frac{l}{μ_0 μ_r A}
        R_g|съпротивление на междината|gap reluctance|A/Wb|\frac{g}{μ_0 A}
        Φ|магнитен поток|magnetic flux|Wb|\frac{N I}{R_m + R_g}
        B|индукция|flux density|T|\frac{Φ}{A}|Над 1,5–2 T желязото се насища и моделът не важи.|Iron saturates above 1.5–2 T and the model fails.
        L|индуктивност|inductance|H|\frac{N^2}{R_m + R_g}''',
        x: 'g',
        y: 'B',
        draw: (s) {
          const a = Rect.fromLTWH(130, 34, 150, 100);
          s.rect(a.deflate(9), C.steel, w: 18, round: 4);
          final h = 2 + 3000 * s['g'];
          s.rect(Rect.fromLTWH(260, 84 - h / 2, 22, h), C.bg, fill: true, round: 0);
          for (var i = 0; i < 7; i++) {
            s.line(Offset(126, 56 + i * 9), Offset(152, 60 + i * 9), C.orange, 3);
          }
          final n = (min(s['B'], 2) * 14).round();
          for (var i = 0; i < n; i++) {
            final p = ((i / n + s.t * .1) % 1) * 460,
                q = p < 132
                    ? Offset(139 + p, 43)
                    : p < 230
                    ? Offset(271, 43 + min(p - 132, 82))
                    : p < 362
                    ? Offset(271 - (p - 230), 125)
                    : Offset(139, 125 - min(p - 362, 82));
            s.circle(q, 2.4, C.teal, fill: true);
          }
          vals(s, ['B', 'Φ', 'L']);
          if (s['B'] > 1.6) s.text(tr('насищане!', 'saturation!'), const Offset(205, 78), align: 0, c: C.red, bold: true);
        },
      ),
    ],
  ),
  en(
    'em.magnetics',
    Cat.em,
    Level.school,
    'Диамагнетици, парамагнетици, феромагнетици|Diamagnets, paramagnets, ferromagnets',
    'Диамагнетикът слабо се отблъсква от полето, парамагнетикът слабо се привлича, а феромагнетикът се намагнитва силно и помни.|A diamagnet is weakly repelled by a field, a paramagnet weakly attracted, and a ferromagnet is strongly magnetised and remembers.',
    'Линейна зависимост M = χH само за дия- и парамагнетици. χ и μ_r на феромагнетик не са константи.|M = χH is linear only for dia- and paramagnets. χ and μ_r of a ferromagnet are not constants.',
    src: 'griff:6 up2:12',
    formula: r'M = χ H,  μ_r = 1 + χ',
    tags: 'бисмут алуминий желязо възприемчивост домени',
    demos: [
      sc(
        r'''
        χ|магнитна възприемчивост|magnetic susceptibility|10⁻⁶|20|-200|400
        H|интензитет на полето|field strength|kA/m|100|1|1000''',
        r'''
        μ_r|относителна проницаемост|relative permeability||1 + χ
        M|намагнитеност|magnetisation|A/m|χ H
        B|индукция|flux density|T|μ_0 (H + M)
        p|магнитно налягане|magnetic pressure|Pa|\frac{μ_0 χ H^2}{2}|Знакът показва привличане (+) или отблъскване (−).|The sign shows attraction (+) or repulsion (−).''',
        x: 'χ',
        y: 'M',
        draw: (s) {
          s.block(const Rect.fromLTWH(60, 60, 60, 44), C.red, 'N');
          final d = s['χ'].sign * clamp01(s['χ'].abs() * 5000) * 26 * sweep(s.t, 2);
          final r = Rect.fromLTWH(200 - d, 58, 70, 48);
          s.rect(r, C.steel.withValues(alpha: .4), fill: true);
          s.rect(r, C.line);
          for (var i = 0; i < 12; i++) {
            final a = lerp(rnd(i) * 2 * pi, s['χ'] >= 0 ? 0 : pi, .75 * sweep(s.t, 1)), o = r.topLeft + Offset(10 + (i % 4) * 17, 9 + (i ~/ 4) * 15);
            s.vec(o - Offset(cos(a), sin(a)) * 5, 10 * cos(a), 10 * sin(a), C.teal, w: 1.4);
          }
          s.text(s['χ'] >= 0 ? tr('парамагнетик', 'paramagnet') : tr('диамагнетик', 'diamagnet'), const Offset(235, 118), align: 0, c: C.text);
          vals(s, ['M', 'μ_r']);
        },
      ),
    ],
  ),
  en(
    'em.curie',
    Cat.em,
    Level.university,
    'Закон на Кюри и Кюри–Вайс|Curie and Curie–Weiss laws',
    'Топлината разбърква магнитните моменти, затова възприемчивостта на парамагнетика намалява с температурата.|Heat scrambles the magnetic moments, so a paramagnet’s susceptibility falls with temperature.',
    'Слабо поле, парамагнитна област. За Кюри–Вайс – T > θ.|Weak field, paramagnetic region. For Curie–Weiss, T > θ.',
    limits: 'При T ≤ θ материалът се подрежда спонтанно и формулата не важи.|For T ≤ θ the material orders spontaneously and the formula fails.',
    src: 'kittel:11',
    formula: r'χ = \frac{C}{T - θ}',
    tags: 'температура феромагнетик точка на кюри',
    demos: [
      sc(
        r'''
        C|константа на Кюри|Curie constant|K|1.5|0.1|5
        T|температура|temperature|K|300|5|1000''',
        r'''
        χ|възприемчивост|susceptibility||\frac{C}{T}
        μ_r|относителна проницаемост|relative permeability||1 + χ''',
        x: 'T',
        y: 'χ',
        title: 'Закон на Кюри|Curie law',
        draw: (s) {
          final o = clamp01(1.2 - s['T'] / 500);
          for (var i = 0; i < 40; i++) {
            final a = (rnd(i) - .5) * 2 * pi * (1 - o * .8) + (1 - o) * .8 * sin(s.t * (3 + 4 * rnd(i, 2)) + i),
                c = Offset(115 + (i % 10) * 24, 44 + (i ~/ 10) * 26);
            final u = Offset(sin(a), -cos(a)) * 9;
            s.arrow(c - u, c + u, C.teal, w: 1.6);
          }
          vals(s, ['χ']);
        },
      ),
      sc(
        r'''
        C|константа на Кюри|Curie constant|K|2.2|0.1|5
        θ|температура на Вайс|Weiss temperature|K|1043|1|1400
        ΔT|превишение над θ|excess above θ|K|100|1|1000''',
        r'''
        T|температура|temperature|K|θ + ΔT
        χ|възприемчивост|susceptibility||\frac{C}{T - θ}|При приближаване към θ расте неограничено.|Grows without bound as θ is approached.
        χ_0|по закона на Кюри|by the Curie law||\frac{C}{T}''',
        x: 'ΔT',
        y: 'χ',
        title: 'Закон на Кюри–Вайс|Curie–Weiss law',
      ),
    ],
  ),
  en(
    'em.electrolysis',
    Cat.em,
    Level.school,
    'Електролиза (закони на Фарадей)|Electrolysis (Faraday’s laws)',
    'Отделеното вещество е пропорционално на преминалия заряд и на моларната маса, разделена на валентността.|The deposited substance is proportional to the charge passed and to the molar mass over the valence.',
    'Една електродна реакция; η е добивът по ток.|A single electrode reaction; η is the current efficiency.',
    src: 'up2:9 cp:20',
    formula: r'm = \frac{η Q M}{z F}',
    tags: 'помедняване галваника мед валентност електрод',
    demos: [
      sc(
        r'''
        I|ток|current|A|2|0|20
        t|време|time|min|30|0|600
        M|моларна маса (Cu)|molar mass (Cu)|g/mol|63.546|1|250
        z|брой електрони на йон|electrons per ion||2|1|4|int
        η|добив по ток|current efficiency|%|100|10|100''',
        r'''
        Q|преминал заряд|charge passed|C|I t
        F|константа на Фарадей|Faraday constant|C/mol|N_A e
        n|количество вещество|amount of substance|mol|\frac{η Q}{z F}
        m|отделена маса|deposited mass|kg|n M''',
        x: 't',
        y: 'm',
        draw: (s) {
          s.rect(const Rect.fromLTWH(110, 60, 190, 84), C.line, w: 3);
          s.rect(const Rect.fromLTWH(112, 76, 186, 66), C.water.withValues(alpha: .4), fill: true);
          final g = clamp01(s['m'] * 20) * 12;
          s.rect(const Rect.fromLTWH(150, 44, 12, 84), C.orange, fill: true);
          s.rect(Rect.fromLTWH(248 - g / 2, 76, 12 + g, 52), C.orange, fill: true);
          s.rect(const Rect.fromLTWH(248, 44, 12, 84), C.steel, fill: true);
          s.poly(const [Offset(156, 44), Offset(156, 24), Offset(192, 24)], C.dim, w: 2);
          s.poly(const [Offset(254, 44), Offset(254, 24), Offset(214, 24)], C.dim, w: 2);
          s.line(const Offset(192, 14), const Offset(192, 34), C.red, 3);
          s.line(const Offset(214, 18), const Offset(214, 30), C.blue, 5);
          s.text('+', const Offset(180, 8), c: C.red, bold: true);
          s.text('−', const Offset(222, 8), c: C.blue, bold: true);
          if (s['I'] > 0) {
            for (var i = 0; i < 12; i++) {
              final x = (rnd(i) + s.t * (.05 + .02 * sqrt(s['I']))) % 1;
              s.ball(Offset(166 + x * 78, 84 + rnd(i, 2) * 46), 3.5, C.orange);
            }
          }
          vals(s, ['m', 'Q', 'n']);
        },
      ),
    ],
  ),
  en(
    'em.larmor',
    Cat.em,
    Level.advanced,
    'Формула на Лармор|Larmor formula',
    'Всеки заряд, който се движи с ускорение, излъчва електромагнитни вълни – най-силно напречно на ускорението.|Every accelerating charge radiates electromagnetic waves, most strongly perpendicular to the acceleration.',
    'Нерелативистично движение (v ≪ c), вакуум.|Non-relativistic motion (v ≪ c), vacuum.',
    src: 'griff:11',
    formula: r'P = \frac{q^2 a^2}{6 π ε_0 c^3}',
    tags: 'излъчване ускорение антена синхротрон',
    demos: [
      sc(
        r'''
        q|заряд|charge|nC|1|0.1|10
        a|ускорение|acceleration|m/s²|1e18|1e14|1e20|log
        θ|ъгъл към ускорението|angle to the acceleration|°|90|0|180
        r|разстояние|distance|m|1|0.1|10''',
        r'''
        P|излъчена мощност|radiated power|W|\frac{q^2 a^2}{6 π ε_0 c^3}
        S|интензитет под ъгъл θ|intensity at angle θ|W/m²|\frac{3 P}{8 π r^2} \sin^2 θ''',
        x: 'θ',
        y: 'S',
        draw: (s) {
          const o = Offset(200, 84);
          s.poly(
            [for (var i = 0; i <= 90; i++) o + Offset(sin(i * pi / 45), -cos(i * pi / 45)) * (70 * sq(sin(i * pi / 45)))],
            C.teal,
            w: 2,
            close: true,
          );
          for (var i = 0; i < 3; i++) {
            final r = (s.t * 30 + i * 25) % 75;
            s.circle(o, r, C.blue.withValues(alpha: .5 * (1 - r / 75)));
          }
          s.ball(o + Offset(0, 10 * sin(s.t * 5)), 6, C.red);
          s.arrow(o + const Offset(0, -20), o + const Offset(0, -60), C.orange, label: 'a');
          final u = Offset(sin(s['θ']), -cos(s['θ']));
          s.line(o, o + u * 74, C.yellow, 1.5, true);
          vals(s, ['P', 'S']);
        },
      ),
    ],
  ),
];
