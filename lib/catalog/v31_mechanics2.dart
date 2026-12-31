import 'compact.dart';
import 'draw.dart';
import 'dsl.dart';

/// PhysiLab 3.1 · предложения 574–593: числото π, аналитична механика и електродинамика.
final v31Mechanics2 = <Entry>[
  en(
    'ma.pi',
    Cat.advanced,
    Level.basic,
    'Определение на π|Definition of π',
    'Обиколката на всяка окръжност е един и същ брой пъти по-голяма от диаметъра ѝ. Този брой е π.|The circumference of every circle is the same number of times its diameter. That number is π.',
    'Евклидова равнина; търкаляне без приплъзване.|Euclidean plane; rolling without slipping.',
    src: 'up1:1',
    formula: r'π = \frac{C}{d}',
    tags: 'пи обиколка диаметър окръжност математика',
    demos: [
      sc(
        '''
        d|диаметър|diameter|m|0.5|0.1|2
        n|брой обороти|number of turns||1|0.1|10''',
        r'''
        C|обиколка|circumference|m|π d
        s|изминат път|distance rolled|m|n C
        k|отношение C/d|ratio C/d||\frac{C}{d}|Еднакво за всяка окръжност: 3,14159265…|The same for every circle: 3.14159265…''',
        x: 'd',
        y: 'C',
        draw: (s) {
          final r = 34.0, u = sweep(s.t, 4), x = 60 + 2 * pi * r * u;
          s.ground(130);
          s.line(const Offset(60, 134), Offset(x, 134), C.orange, 4);
          s.circle(Offset(x, 130 - r), r, C.blue, w: 3);
          final a = pi / 2 + 2 * pi * u;
          s.line(Offset(x, 130 - r), Offset(x + r * cos(a), 130 - r + r * sin(a)), C.yellow, 2.5);
          for (var i = 0; i <= 3; i++) {
            s.line(Offset(60 + i * 2 * r, 138), Offset(60 + i * 2 * r, 146), C.dim);
            s.text('${i}d', Offset(60 + i * 2 * r, 146), align: 0, c: C.dim, size: 10);
          }
          vals(s, ['C', 'k']);
        },
      ),
    ],
  ),
  en(
    'ma.montecarlo',
    Cat.advanced,
    Level.school,
    'Оценка на π по Монте Карло|Monte Carlo estimate of π',
    'Хвърляме случайни точки в квадрат. Делът, паднал в четвърт окръжност, умножен по 4, клони към π.|Random points are thrown into a square. The fraction inside a quarter circle, times 4, tends to π.',
    'Равномерни и независими случайни точки.|Uniform and independent random points.',
    limits: 'Оценката е случайна: грешката намалява само като 1/√N. За една точна цифра повече са нужни сто пъти повече точки.|The estimate is random: its error falls only as 1/√N. One more digit needs a hundred times more points.',
    src: 'up1:1',
    formula: r'π ≈ 4 \frac{N_i}{N}',
    tags: 'случайност вероятност симулация пи',
    demos: [
      sc(
        '''
        N|брой точки|number of points||1000|10|20000|log int
        k|номер на опита|trial number||1|1|50|int'''
            .replaceAll('|log int', '|log|int'),
        r'''
        N_i|точки в окръжността|points inside the circle||=
        P|оценка на π|estimate of π||4 \frac{N_i}{N}
        σ|очаквана стандартна грешка|expected standard error||4 \sqrt{\frac{\frac{π}{4} (1 - \frac{π}{4})}{N}}
        δ|истинска грешка|actual error||P - π''',
        fn: {'N_i': (v) => _inside(v['N'].round(), v['k'].round())},
        draw: (s) {
          const r = Rect.fromLTWH(20, 60, 200, 200);
          s.rect(r, C.line, w: 2, round: 0);
          s.path(Path()..addArc(Rect.fromCircle(center: r.bottomLeft, radius: 200), -pi / 2, pi / 2), C.yellow, w: 2);
          final n = min(s['N'], 200 + s.t * 500).round(), rn = _Lcg(s['k'].round());
          var hit = 0;
          final est = <(double, double)>[];
          for (var i = 1; i <= n; i++) {
            final x = rn.next(), y = rn.next(), h = x * x + y * y <= 1;
            if (h) hit++;
            if (i <= 3000) s.circle(Offset(r.left + x * 200, r.bottom - y * 200), 1.2, h ? C.teal : C.orange, fill: true);
            if (i >= 10 && i % max(1, n ~/ 120).toInt() == 0) est.add((log(i) / ln10, 4 * hit / i));
          }
          final pl = s.plot(const Rect.fromLTWH(262, 60, 124, 200), 1, max(1.5, log(s['N']) / ln10), 2.6, 3.7, x: 'lg N', y: 'π');
          pl.hline(pi, C.yellow);
          pl.pts(est, C.teal);
          s.text(s.val('P'), const Offset(12, 10), c: C.yellow, bold: true);
          s.text(s.val('σ'), const Offset(12, 28), c: C.dim);
          s.text(s.val('δ'), const Offset(200, 28), c: C.dim);
        },
      ),
    ],
  ),
  en(
    'ma.piapprox',
    Cat.advanced,
    Level.basic,
    'Точно π срещу 3,14|Exact π versus 3.14',
    'Закръглянето до 3,14 дава малка грешка, но тя расте, когато π участва на степен.|Rounding to 3.14 gives a small error, but it grows when π appears to a power.',
    'Сравнение с π до 15 значещи цифри. Програмата винаги смята с точната стойност.|Compared with π to 15 significant digits. The app always calculates with the exact value.',
    src: 'up1:1',
    formula: r'δ = (\frac{3.14}{π})^k - 1',
    tags: 'закръгляне грешка точност пи',
    demos: [
      sc(
        '''
        k|степен на π във формулата|power of π in the formula||2|1|8|int
        r|радиус за сравнението|radius for the comparison|m|1|0.01|100|log''',
        r'''
        δ|относителна грешка с 3,14|relative error with 3.14||(\frac{3.14}{π})^k - 1
        ε|относителна грешка с 22/7|relative error with 22/7||(\frac{22}{7 π})^k - 1
        S|точно лице на кръга|exact area of the circle|m²|π r^2
        S_3|лице с 3,14|area with 3.14|m²|3.14 r^2''',
        draw: (s) {
          final pl = s.plot(const Rect.fromLTWH(60, 60, 320, 200), .5, 8.5, 0, .5, x: 'k', y: tr('грешка, %', 'error, %'));
          for (var k = 1; k <= 8; k++) {
            final e = (1 - pow(3.14 / pi, k)) * 100, x = pl.at(k.toDouble(), 0).dx;
            s.rect(
              Rect.fromLTRB(x - 12, pl.at(0, e.toDouble()).dy, x, pl.at(0, 0).dy),
              k == s['k'].round() ? C.yellow : C.orange,
              fill: true,
              round: 1,
            );
            s.rect(Rect.fromLTRB(x + 2, pl.at(0, (pow(22 / 7 / pi, k) - 1) * 100.0).dy, x + 14, pl.at(0, 0).dy), C.blue, fill: true, round: 1);
          }
          s.text('3,14: ${fmt(s['δ'] * 100, 4)} %', const Offset(12, 12), c: C.yellow, bold: true);
          s.text('22/7: ${fmt(s['ε'] * 100, 4)} %', const Offset(200, 12), c: C.blue);
        },
      ),
    ],
  ),
  en(
    'mech.buckling',
    Cat.mechanics,
    Level.university,
    'Изкълчване на прът (Ойлер)|Column buckling (Euler)',
    'Тънък прът под натиск внезапно се огъва настрани, много преди материалът да се смачка.|A slender column under compression suddenly bends sideways well before the material crushes.',
    'Стройна идеална колона, еластичен материал, централен товар.|Slender ideal column, elastic material, central load.',
    limits: 'Къси колони се разрушават от натиск; реалните имат начална кривина и по-ниска граница. Не е за оразмеряване.|Short columns fail by crushing; real ones have initial curvature and a lower limit. Not for structural design.',
    src: 'callister',
    formula: r'P_c = \frac{π^2 E I}{(K L)^2}',
    tags: 'колона устойчивост стройност огъване',
    demos: [
      sc(
        '''
        E|модул на еластичност (стомана)|elastic modulus (steel)|GPa|200|1|400
        b|широчина|width|mm|30|5|200
        h|по-малка дебелина|smaller thickness|mm|5|1|100
        L|дължина|length|m|1|0.2|5
        K|закрепване (1 – шарнири, 0,5 – запънат)|end factor (1 pinned, 0.5 fixed)||1|0.5|2
        P|товар|load|N|500|0|10000''',
        r'''
        I|инерционен момент на сечението|second moment of area|m⁴|\frac{b h^3}{12}
        P_c|критична сила|critical load|N|\frac{π^2 E I}{(K L)^2}
        k|товар спрямо критичния|load relative to critical||\frac{P}{P_c}
        σ|напрежение при изкълчване|stress at buckling|Pa|\frac{P_c}{b h}''',
        x: 'L',
        y: 'P_c',
        draw: (s) {
          final k = s['k'], d = k < 1 ? 1.5 * k * sin(s.t * 3) : 34 * clamp01((k - 1) * 3 + .4) * smooth(0, 1, sweep(s.t, 1.6, 2));
          final sh = k < 1 ? 0.0 : d * .3;
          s.poly([for (var i = 0; i <= 40; i++) Offset(220 + d * sin(pi * i / 40), 34 + sh + (104 - sh) * i / 40)], k < 1 ? C.blue : C.red, w: 5);
          s.line(const Offset(190, 140), const Offset(250, 140), C.steel, 4);
          s.arrow(Offset(220, 4 + sh), Offset(220, 30 + sh), C.orange, label: 'P');
          s.text(
            k < 1 ? tr('устойчив', 'stable') : tr('изкълчен', 'buckled'),
            const Offset(388, 14),
            align: 1,
            c: k < 1 ? C.green : C.red,
            bold: true,
          );
          vals(s, ['P_c', 'k']);
        },
      ),
    ],
  ),
  en(
    'mech.action',
    Cat.mechanics,
    Level.advanced,
    'Принцип на стационарното действие|Principle of stationary action',
    'От всички мислими пътища между две точки тялото следва този, за който действието не се променя при малко отклонение.|Of all conceivable paths between two points a body follows the one whose action does not change for a small deviation.',
    'Фиксирани начало и край; S = ∫L dt. Пример: хвърлено нагоре тяло.|Fixed end points; S = ∫L dt. Example: a body thrown upwards.',
    limits: 'Действието е стационарно, не винаги най-малко.|The action is stationary, not always minimal.',
    src: 'feyn',
    formula: r'δS = 0,  S = ∫ L dt',
    tags: 'най-малко действие вариация хамилтон лагранж',
    demos: [
      sc(
        '''
        ε|отклонение от истинския път|deviation from the true path|m|0.5|-2|2
        T|време на полета|flight time|s|1.5|0.5|3
        m|маса|mass|kg|1|0.1|5
        g|земно ускорение|gravitational acceleration|m/s²|9.81|1.6|25''',
        r'''
        S_0|действие по истинския път|action of the true path|J·s|-\frac{m g^2 T^3}{24}
        ΔS|промяна при отклонение ε·sin(πt/T)|change for the deviation ε·sin(πt/T)|J·s|\frac{π^2 m ε^2}{4 T}|Няма член, линеен по ε: точно това значи δS = 0.|There is no term linear in ε: that is what δS = 0 means.
        S|действие|action|J·s|S_0 + ΔS''',
        x: 'ε',
        y: 'S',
        draw: (s) {
          final T = s['T'], g = s['g'], H = g * T * T / 8, k = 100 / (H + 2.2);
          Offset at(double t, double e) => Offset(90 + 260 * t / T, 146 - k * (.5 * g * t * (T - t) + e * sin(pi * t / T)));
          for (final e in [-1.5, -.8, .8, 1.5]) {
            s.poly([for (var i = 0; i <= 40; i++) at(T * i / 40, e)], C.grid, w: 1);
          }
          s.poly([for (var i = 0; i <= 40; i++) at(T * i / 40, 0)], C.green);
          s.poly([for (var i = 0; i <= 40; i++) at(T * i / 40, s['ε'])], C.orange);
          final t = s.t % (T + .5);
          s.ball(at(min(t, T), 0), 5, C.green);
          s.ball(at(min(t, T), s['ε']), 5, C.orange);
          vals(s, ['S', 'S_0', 'ΔS']);
        },
      ),
    ],
  ),
  en(
    'mech.normalmodes',
    Cat.mechanics,
    Level.university,
    'Малки трептения и нормални честоти|Small oscillations and normal modes',
    'Свързани тела трептят сложно, но всяко такова движение е сбор от няколко прости „нормални“ трептения.|Coupled bodies move in a complicated way, but every motion is a sum of a few simple normal modes.',
    'Малки отклонения, без триене: M·q″ + K·q = 0. Две еднакви тела, три пружини.|Small displacements, no friction: M·q″ + K·q = 0. Two equal bodies, three springs.',
    src: 'up1:14 feyn',
    formula: r'\t{det}(K - ω^2 M) = 0'.replaceAll(r'\t{det}', '\\v{det}'),
    tags: 'свързани осцилатори биене собствени стойности пружини',
    demos: [
      sc(
        '''
        k|крайни пружини|outer springs|N/m|20|1|100
        c|свързваща пружина|coupling spring|N/m|3|0|100
        m|маса на всяко тяло|mass of each body|kg|0.5|0.1|5
        x_1|начално отклонение 1|initial displacement 1|cm|5|-8|8
        x_2|начално отклонение 2|initial displacement 2|cm|0|-8|8''',
        r'''
        ω_1|синфазна честота|in-phase frequency|rad/s|\sqrt{\frac{k}{m}}
        ω_2|противофазна честота|out-of-phase frequency|rad/s|\sqrt{\frac{k + 2 c}{m}}
        q_1|дял на синфазното трептене|in-phase amplitude|m|\frac{x_1 + x_2}{2}
        q_2|дял на противофазното|out-of-phase amplitude|m|\frac{x_1 - x_2}{2}''',
        draw: (s) {
          double a(double t) => s['q_1'] * cos(s['ω_1'] * t);
          double b(double t) => s['q_2'] * cos(s['ω_2'] * t);
          final x = 130 + 500 * (a(s.t) + b(s.t)), y = 270 + 500 * (a(s.t) - b(s.t));
          s.wall(20, 44, 116);
          s.wall(380, 44, 116, false);
          s.ground(106);
          s.spring(const Offset(20, 84), Offset(x - 18, 84), C.dim, 9, 7);
          s.spring(Offset(x + 18, 84), Offset(y - 18, 84), C.violet, 9, 7);
          s.spring(Offset(y + 18, 84), const Offset(380, 84), C.dim, 9, 7);
          s.block(Rect.fromCenter(center: Offset(x, 86), width: 36, height: 38), C.blue, '1');
          s.block(Rect.fromCenter(center: Offset(y, 86), width: 36, height: 38), C.orange, '2');
          final t0 = max(0, s.t - 8), pl = s.plot(const Rect.fromLTWH(56, 150, 324, 112), t0, t0 + 8, -.085, .085, x: 't, s', y: 'x, m');
          pl.fn((t) => t > s.t ? double.nan : a(t) + b(t), C.blue);
          pl.fn((t) => t > s.t ? double.nan : a(t) - b(t), C.orange);
          s.text(s.val('ω_1'), const Offset(12, 10), c: C.yellow);
          s.text(s.val('ω_2'), const Offset(200, 10), c: C.violet);
        },
      ),
    ],
  ),
  en(
    'mech.heavytop',
    Cat.mechanics,
    Level.advanced,
    'Тежък пумпал с нутация|Heavy top with nutation',
    'Наклоненият пумпал обикаля (прецесия) и същевременно леко кима (нутация).|A tilted top circles slowly (precession) while also nodding slightly (nutation).',
    'Симетричен пумпал с неподвижна точка, без триене. Формулата за прецесия е за бързо въртене.|Symmetric top with a fixed point, no friction. The precession formula is for fast spin.',
    src: 'feyn up1:10',
    formula: r'Ω ≈ \frac{m g l}{I_3 ω}',
    tags: 'жироскоп прецесия нутация ойлер',
    demos: [
      sc(
        '''
        m|маса|mass|kg|0.5|0.1|2
        l|разстояние до центъра на масите|distance to the centre of mass|cm|6|2|15
        I_1|напречен инерционен момент|transverse moment of inertia|g·m²|2.2|1|10
        I_3|осев инерционен момент|axial moment of inertia|g·m²|1|0.2|5
        ω|скорост на въртене|spin rate|rad/s|120|40|400
        θ_0|начален наклон|initial tilt|°|30|5|80
        g|земно ускорение|gravitational acceleration|m/s²|9.81|1.6|25''',
        r'''
        Ω|средна прецесия (бърз пумпал)|mean precession (fast top)|rad/s|\frac{m g l}{I_3 ω}
        n|честота на нутация (бърз пумпал)|nutation frequency (fast top)|rad/s|\frac{I_3 ω}{I_1}
        ω_c|минимална скорост за изправен пумпал|minimum spin for a sleeping top|rad/s|\frac{2 \sqrt{I_1 m g l}}{I_3}''',
        rate: .25,
        draw: (s) {
          const o = Offset(200, 220);
          final th = s.y[0], ph = s.y[2];
          Offset at(double th, double ph, double r) => o + Offset(r * sin(th) * cos(ph), -r * cos(th) + r * .3 * sin(th) * sin(ph));
          final path = memo(
            'heavytop',
            [
              for (final k in ['m', 'l', 'I_1', 'I_3', 'ω', 'θ_0', 'g']) s[k],
            ],
            () {
              final f = _topOde((k) => s[k]);
              var y = [s['θ_0'], 0.0, 0.0];
              final out = <Offset>[];
              for (var i = 0; i < 3000; i++) {
                y = rk4(f, 0, y, .0005);
                if (i % 4 == 0) out.add(at(y[0], y[2], 150));
              }
              return out;
            },
          );
          s.poly(path, C.teal.withValues(alpha: .6), w: 1.4);
          s.line(o, const Offset(200, 40), C.line, 1, true);
          final tip = at(th, ph, 150), mid = at(th, ph, 90), u = (tip - o) / (tip - o).distance, n = Offset(-u.dy, u.dx);
          s.line(o, tip, C.steel, 4);
          s.poly([for (var i = 0; i <= 30; i++) mid + n * (44 * cos(i * pi / 15)) + u * (13 * sin(i * pi / 15))], C.orange, w: 3, close: true);
          final a = s['ω'] * s.t;
          s.line(mid, mid + n * (44 * cos(a)) + u * (13 * sin(a)), C.yellow, 2);
          s.circle(tip, 4, C.yellow, fill: true);
          vals(s, ['Ω', 'n', 'ω_c']);
        },
        ode: OdeModel((v) => [v['θ_0'], 0, 0], (v) => _topOde((k) => v[k]), .0002),
      ),
    ],
  ),
  en(
    'mech.liouville',
    Cat.mechanics,
    Level.advanced,
    'Теорема на Лиувил|Liouville’s theorem',
    'Облак от начални състояния се разтяга и усуква във фазовото пространство, но обемът му остава същият.|A cloud of initial states stretches and twists in phase space, but its volume stays the same.',
    'Хамилтонова система. При триене (γ > 0) обемът намалява.|Hamiltonian system. With friction (γ > 0) the volume shrinks.',
    src: 'strogatz feyn',
    formula: r'\frac{dρ}{dt} = 0',
    tags: 'фазов обем махало ансамбъл',
    demos: [
      sc(
        '''
        γ|триене|friction|1/s|0|0|0.5
        A_0|начална площ (безразмерна)|initial area (dimensionless)||0.5|0.1|1
        t|време|time|s|5|0|20''',
        r'''
        A|площ на облака|cloud area||A_0 \e{-γ t}|При γ = 0 площта е постоянна, колкото и да се усуква облакът.|At γ = 0 the area is constant however much the cloud twists.''',
        draw: (s) {
          final pl = s.plot(const Rect.fromLTWH(56, 34, 324, 226), -pi, pi, -3, 3, x: 'q', y: 'p');
          final fr = memo('liouville', [s['γ'], s['A_0']], () {
            final r = sqrt(s['A_0'] / pi), g = s['γ'];
            var pts = [
              for (var i = 0; i < 180; i++) [1.2 + r * cos(i * pi / 90), r * sin(i * pi / 90)],
              for (var i = 0; i < 160; i++) [1.2 + r * sqrt(rnd(i)) * cos(6.283 * rnd(i, 2)), r * sqrt(rnd(i)) * sin(6.283 * rnd(i, 2))],
            ];
            final out = <List<List<double>>>[pts];
            for (var k = 0; k < 200; k++) {
              pts = [
                for (final y in pts) rk4((t, y) => [y[1], -sin(y[0]) - g * y[1]], 0, rk4((t, y) => [y[1], -sin(y[0]) - g * y[1]], 0, y, .05), .05),
              ];
              out.add(pts);
            }
            return out;
          });
          final f = fr[((s.t * 1.2) % 20 * 10).floor()];
          double w(double q) => (q + pi) % (2 * pi) - pi;
          for (final p in f.skip(180)) {
            s.circle(pl.at(w(p[0]), p[1].clamp(-3, 3)), 1.4, C.teal, fill: true);
          }
          s.poly([for (final p in f.take(180)) pl.at(p[0].clamp(-pi, pi), p[1].clamp(-3, 3))], C.orange, close: true, w: 1.6);
          s.text(s.val('A'), const Offset(12, 10), c: C.yellow);
        },
      ),
    ],
  ),
  en(
    'mech.poisson',
    Cat.mechanics,
    Level.advanced,
    'Скоби на Поасон|Poisson brackets',
    'Показват как се променя всяка величина с времето. Ако скобата ѝ с H е нула, величината се запазва.|They show how any quantity changes in time. If its bracket with H vanishes, the quantity is conserved.',
    'Каноничен формализъм. Членът ∂f/∂t отпада само когато f не зависи явно от времето.|Canonical formalism. The term ∂f/∂t vanishes only if f has no explicit time dependence.',
    src: 'feyn',
    formula: r'\frac{df}{dt} = [f, H] + \frac{∂f}{∂t}',
    tags: 'канонични координати запазване комутатор',
    demos: [
      sc(
        '''
        q|координата|coordinate|m|0.5|-1|1
        p|импулс|momentum|kg·m/s|1|-3|3
        m|маса|mass|kg|2|0.1|10
        k|коравина|stiffness|N/m|10|0|50''',
        r'''
        H|хамилтониан|Hamiltonian|J|\frac{p^2}{2 m} + \frac{k q^2}{2}
        a|скобата [q, H] = dq/dt|bracket [q, H] = dq/dt|m/s|\frac{p}{m}
        b|скобата [p, H] = dp/dt|bracket [p, H] = dp/dt|N|-k q
        c|скобата [qp, H]|bracket [qp, H]|J|\frac{p^2}{m} - k q^2|= 2(T − V); средната стойност е нула – вириална теорема.|= 2(T − V); its average is zero – the virial theorem.''',
        draw: (s) {
          final w = sqrt(max(s['k'], .01) / s['m']), P = s['m'] * w, R = max(.3, sqrt(sq(s['q']) + sq(s['p'] / P))) * 1.4;
          final pl = s.plot(const Rect.fromLTWH(60, 60, 316, 200), -R, R, -R * P, R * P, x: 'q, m', y: 'p, kg·m/s');
          final r = R / 1.4;
          s.poly([for (var i = 0; i <= 60; i++) pl.at(r * cos(i * pi / 30), r * P * sin(i * pi / 30))], C.blue);
          final f = atan2(s['p'] / P, s['q']) - w * s.t;
          pl.dot(r * cos(f), r * P * sin(f), C.orange);
          final o = pl.at(s['q'], s['p']), e = pl.at(s['q'] + s['a'] * .25 / w, s['p'] + s['b'] * .25 / w);
          s.circle(o, 4, C.yellow, fill: true);
          s.arrow(o, e, C.yellow);
          s.text(s.val('a'), const Offset(12, 10), c: C.yellow);
          s.text(s.val('b'), const Offset(200, 10), c: C.yellow);
          s.text(s.val('H'), const Offset(12, 28), c: C.dim);
          s.text(s.val('c'), const Offset(200, 28), c: C.dim);
        },
      ),
    ],
  ),
  en(
    'mech.adiabatic',
    Cat.mechanics,
    Level.advanced,
    'Адиабатни инварианти|Adiabatic invariants',
    'Ако бавно скъсяваме махалото, енергията и честотата растат, но отношението им остава почти постоянно.|If a pendulum is slowly shortened, its energy and frequency rise, but their ratio stays almost constant.',
    'Хармоничен осцилатор, промяната е бавна спрямо периода.|Harmonic oscillator, changes slow compared with the period.',
    limits: 'При бърза промяна J не се запазва.|For a rapid change J is not conserved.',
    src: 'feyn',
    formula: r'J = \frac{E}{ω} = \t{const}',
    tags: 'бавна промяна махало действие квантуване',
    demos: [
      sc(
        '''
        ω_1|начална честота|initial frequency|rad/s|4|1|10
        ω_2|крайна честота|final frequency|rad/s|8|1|12
        E_1|начална енергия|initial energy|J|1|0.1|10
        τ|време на промяната|duration of change|s|10|0.1|20''',
        r'''
        J|адиабатен инвариант|adiabatic invariant|J·s|\frac{E_1}{ω_1}
        E_2|крайна енергия при бавна промяна|final energy for slow change|J|J ω_2
        A|отношение на амплитудите|amplitude ratio||\sqrt{\frac{ω_1}{ω_2}}
        s|мярка за бавност ω₁τ (нужно ≫ 1)|slowness ω₁τ (needs ≫ 1)||ω_1 τ''',
        draw: (s) {
          final d = memo('adiabatic', [s['ω_1'], s['ω_2'], s['τ']], () {
            final a = s['ω_1'], b = s['ω_2'], T = s['τ'];
            double w(double t) => lerp(a, b, smooth(2, 2 + T, t));
            var y = [1.0, 0.0];
            final x = <(double, double)>[], j = <(double, double)>[];
            for (var i = 0; i < 4800; i++) {
              final t = i * .005;
              if (i % 8 == 0) {
                x.add((t, y[0]));
                j.add((t, (y[1] * y[1] + sq(w(t) * y[0])) / w(t) / a));
              }
              y = rk4((t, y) => [y[1], -sq(w(t)) * y[0]], t, y, .005);
            }
            return (x, j);
          });
          final p1 = s.plot(const Rect.fromLTWH(56, 44, 324, 100), 0, 24, -1.6, 1.6, x: '', y: 'x / x₀'),
              p2 = s.plot(const Rect.fromLTWH(56, 176, 324, 88), 0, 24, 0, 2.2, x: 't, s', y: 'J / J₀');
          p1.pts(d.$1, C.blue);
          p2.pts(d.$2, C.orange);
          p1.vline(s.t * 2 % 24, C.yellow);
          p2.vline(s.t * 2 % 24, C.yellow);
          s.text(s.val('E_2'), const Offset(12, 10), c: C.yellow);
          s.text(
            s['s'] > 15 ? tr('бавна промяна', 'slow change') : tr('бърза промяна', 'fast change'),
            const Offset(388, 10),
            align: 1,
            c: s['s'] > 15 ? C.green : C.red,
          );
        },
      ),
    ],
  ),
  en(
    'mech.beam',
    Cat.mechanics,
    Level.university,
    'Огъване на греда|Beam bending',
    'Провисването расте с куба на дължината, а дебелината помага на трета степен.|Deflection grows with the cube of the length, while thickness helps to the third power.',
    'Ойлер–Бернули: малки деформации, постоянно EI, съсредоточен товар.|Euler–Bernoulli: small deflections, constant EI, point load.',
    limits: 'Само учебно; не е за оразмеряване на конструкции.|Educational only; not for structural design.',
    src: 'callister up1:11',
    formula: r"E I y'''' = q(x)",
    tags: 'провисване конзола мост еластичност',
    demos: [
      sc(
        '''
        F|товар в края|end load|N|100|0|1000
        L|дължина|length|m|1|0.2|4
        b|широчина|width|mm|40|5|200
        h|височина|height|mm|20|5|200
        E|модул на еластичност|elastic modulus|GPa|70|1|400''',
        r'''
        I|инерционен момент|second moment of area|m⁴|\frac{b h^3}{12}
        δ|провисване в края|end deflection|m|\frac{F L^3}{3 E I}
        θ|наклон в края|end slope|rad|\frac{F L^2}{2 E I}
        σ|най-голямо напрежение|largest stress|Pa|\frac{6 F L}{b h^2}|В опората, на горната и долната повърхност.|At the support, on the top and bottom surfaces.''',
        x: 'L',
        y: 'δ',
        title: 'Конзола|Cantilever',
        draw: (s) {
          final k = min(56, 220 * s['δ'] / s['L'] * 3) * (.85 + .15 * sin(s.t * 3)), h = 5 + 60 * s['h'];
          double y(double u) => k * u * u * (3 - u) / 2;
          s.wall(80, 34, 110);
          s.poly(
            [
              for (var i = 0; i <= 30; i++) Offset(80 + 8.0 * i, 60 + y(i / 30) - h / 2),
              for (var i = 30; i >= 0; i--) Offset(80 + 8.0 * i, 60 + y(i / 30) + h / 2),
            ],
            C.steel,
            close: true,
            fill: true,
          );
          s.arrow(Offset(318, 22 + y(1)), Offset(318, 60 + y(1) - h / 2), C.red, label: 'F');
          vals(s, ['δ', 'σ'], at: const Offset(100, 10));
        },
      ),
      sc(
        '''
        F|товар в средата|central load|N|1000|0|10000
        L|разстояние между опорите|span|m|2|0.2|10
        b|широчина|width|mm|50|5|300
        h|височина|height|mm|50|5|300
        E|модул на еластичност|elastic modulus|GPa|11|1|400''',
        r'''
        I|инерционен момент|second moment of area|m⁴|\frac{b h^3}{12}
        δ|провисване в средата|central deflection|m|\frac{F L^3}{48 E I}
        σ|най-голямо напрежение|largest stress|Pa|\frac{3 F L}{2 b h^2}''',
        x: 'h',
        y: 'δ',
        title: 'Греда на две опори|Simply supported beam',
      ),
    ],
  ),
  en(
    'op.scattering',
    Cat.optics,
    Level.university,
    'Разсейване на Релей и Томсън|Rayleigh and Thomson scattering',
    'Малките молекули разсейват синьото много повече от червеното – затова небето е синьо. Свободните електрони разсейват еднакво всички цветове.|Small molecules scatter blue far more than red, which is why the sky is blue. Free electrons scatter all colours equally.',
    'Релей: частици много по-малки от λ. Томсън: свободен нерелативистичен електрон, hν ≪ m_ec².|Rayleigh: particles much smaller than λ. Thomson: free non-relativistic electron, hν ≪ m_ec².',
    src: 'griff:11 up2:16',
    formula: r'σ_R ∝ λ^{-4},  σ_T = \frac{8 π}{3} r_e^2',
    tags: 'синьо небе залез електрон сечение',
    demos: [
      sc(
        '''
        λ|дължина на вълната|wavelength|nm|450|380|750
        a|радиус на частицата|particle radius|nm|20|1|40
        n|показател на пречупване|refractive index||1.5|1.1|2.5''',
        r'''
        k|разсейване спрямо 650 nm|scattering relative to 650 nm||(\frac{650 · 10^{-9}}{λ})^4
        σ_R|сечение на Релей|Rayleigh cross-section|m²|\frac{128 π^5 a^6}{3 λ^4} (\frac{n^2 - 1}{n^2 + 2})^2
        r_e|класически радиус на електрона|classical electron radius|m|\frac{e^2}{4 π ε_0 m_e c^2}
        σ_T|сечение на Томсън|Thomson cross-section|m²|\frac{8 π r_e^2}{3}|Не зависи от дължината на вълната.|Independent of wavelength.''',
        x: 'λ',
        y: 'k',
        draw: (s) {
          final u = clamp01((s['λ'] * 1e9 - 380) / 370),
              c = u < .33
                  ? Color.lerp(C.violet, C.blue, u * 3)!
                  : (u < .66 ? Color.lerp(C.blue, C.green, (u - .33) * 3)! : Color.lerp(C.green, C.red, (u - .66) * 3)!);
          const o = Offset(200, 84);
          photon(s, const Offset(20, 84), const Offset(190, 84), c, lambda: 12 + 10 * u);
          s.ball(o, 5, C.steel);
          for (var i = 0; i < 10; i++) {
            final a = i * pi / 5 + .3, k = (1 + sq(cos(a))) / 2;
            photon(
              s,
              o + Offset(cos(a), sin(a)) * 9,
              o + Offset(cos(a), sin(a)) * (14 + 48 * k),
              c.withValues(alpha: clamp01(.12 + s['k'] / 6)),
              amp: 3,
              lambda: 10,
            );
          }
          vals(s, ['k', 'σ_R', 'σ_T']);
        },
      ),
    ],
  ),
  en(
    'em.lienard',
    Cat.em,
    Level.advanced,
    'Поле на движещ се заряд|Field of a moving charge',
    'Полето „научава“ за движението със закъснение R/c. При бърз заряд силовите линии се сгъстяват напречно на движението.|The field “learns” about the motion with a delay R/c. For a fast charge the field lines crowd perpendicular to the motion.',
    'Равномерно движение във вакуум (следствие от потенциалите на Лиенар–Вихерт).|Uniform motion in vacuum (from the Liénard–Wiechert potentials).',
    limits: 'При ускорение се появява и излъчено поле, което намалява като 1/R.|With acceleration a radiated field falling as 1/R also appears.',
    src: 'griff:10',
    formula: r'E = \frac{q}{4 π ε_0 R^2} \frac{1 - β^2}{(1 - β^2 \sin^2 θ)^{\frac{3}{2}}}',
    tags: 'закъснели потенциали ретардиран лиенар вихерт',
    demos: [
      sc(
        r'''
        q|заряд|charge|nC|1|0.1|10
        β|скорост v/c|speed v/c||0.8|0|0.99
        R|разстояние от сегашното място|distance from the present position|m|1|0.1|10
        θ|ъгъл към движението|angle to the motion|°|90|0|180''',
        r'''
        E_0|поле на неподвижен заряд|field of a charge at rest|V/m|\frac{q}{4 π ε_0 R^2}
        E|поле на движещия се заряд|field of the moving charge|V/m|E_0 \frac{1 - β^2}{(1 - β^2 (\sin θ)^2)^{\frac{3}{2}}}
        k|отношение|ratio||\frac{E}{E_0}
        τ|закъснение на сигнала|signal delay|s|\frac{R (β \cos θ + \sqrt{1 - β^2 (\sin θ)^2})}{c (1 - β^2)}''',
        x: 'θ',
        y: 'k',
        draw: (s) {
          final o = Offset(120 + 160 * sweep(s.t, 3, 0), 84), g = 1 / sqrt(1 - sq(s['β']));
          for (var i = 0; i < 24; i++) {
            final a = i * pi / 12 + .13, d = Offset(cos(a) / g, sin(a)), u = d / d.distance;
            s.line(o + u * 9, o + u * 70, C.teal.withValues(alpha: .7), 1.3);
          }
          s.ball(o, 7, C.red, '+');
          s.arrow(o + const Offset(10, 0), o + Offset(10 + 40 * s['β'], 0), C.orange, label: 'v');
          vals(s, ['E', 'k', 'τ']);
        },
      ),
    ],
  ),
  en(
    'em.synchrotron',
    Cat.em,
    Level.advanced,
    'Синхротронно лъчение|Synchrotron radiation',
    'Бързи електрони в магнитно поле светят в тесен конус напред – от радиовълни до рентгенови лъчи.|Fast electrons in a magnetic field shine in a narrow forward cone – from radio waves to X-rays.',
    'Ултрарелативистични електрони по окръжност, движение перпендикулярно на B.|Ultra-relativistic electrons on a circle, motion perpendicular to B.',
    src: 'griff:11 pdg',
    formula: r'P = \frac{e^4 B^2 γ^2 β^2}{6 π ε_0 m_e^2 c}',
    tags: 'ускорител рентген критична честота галактика',
    demos: [
      sc(
        '''
        E|енергия на електрона|electron energy|GeV|3|0.01|10|log
        B|магнитно поле|magnetic field|T|1.5|0.01|5|log''',
        r'''
        γ|Лоренцов фактор|Lorentz factor||\frac{E}{m_e c^2}
        r|радиус на кривината|bending radius|m|\frac{E}{e B c}
        P|излъчена мощност от един електрон|power radiated by one electron|W|\frac{e^4 B^2 (γ^2 - 1)}{6 π ε_0 m_e^2 c}
        ε|критична енергия на фотона|critical photon energy|J|\frac{3 h c γ^3}{4 π r}
        α|ъгъл на снопа|beam opening angle|rad|\frac{1}{γ}''',
        x: 'E',
        y: 'P',
        draw: (s) {
          const o = Offset(210, 100);
          s.circle(o, 56, C.line);
          final a = -s.t * 1.2, p = o + Offset(cos(a), sin(a)) * 56, u = Offset(sin(a), -cos(a)), n = Offset(-u.dy, u.dx);
          s.poly([p, p + u * 90 + n * 9, p + u * 90 - n * 9], C.yellow.withValues(alpha: .4), close: true, fill: true);
          photon(s, p, p + u * 90, C.violet, lambda: 8, amp: 3);
          s.ball(p, 5, C.blue);
          vals(s, ['P', 'ε', 'γ', 'r']);
        },
      ),
    ],
  ),
  en(
    'op.fresneleq',
    Cat.optics,
    Level.university,
    'Уравнения на Френел|Fresnel equations',
    'Дават каква част от светлината се отразява при всеки ъгъл. При ъгъла на Брюстер отразената светлина е напълно поляризирана.|They give the reflected fraction at every angle. At Brewster’s angle the reflected light is fully polarised.',
    'Гладка граница между прозрачни немагнитни среди.|Smooth boundary between transparent non-magnetic media.',
    limits: 'При n₁ > n₂ и ъгъл над критичния настъпва пълно вътрешно отражение; тогава тук R = 1.|For n₁ > n₂ beyond the critical angle total internal reflection occurs; here R = 1.',
    src: 'griff:9 hecht:4',
    formula: r'r_s = \frac{n_1 \cos α - n_2 \cos β}{n_1 \cos α + n_2 \cos β}',
    tags: 'брюстер поляризация отражение s p',
    demos: [
      sc(
        '''
        n_1|показател на първата среда|index of the first medium||1|1|1.5
        n_2|показател на втората среда|index of the second medium||1.52|1.5|2.5
        α|ъгъл на падане|angle of incidence|°|45|0|89''',
        r'''
        β|ъгъл на пречупване|angle of refraction|°|\arcsin(\frac{n_1 \sin α}{n_2})
        r_s|амплитуда s (напречна)|s amplitude||\frac{n_1 \cos α - n_2 \cos β}{n_1 \cos α + n_2 \cos β}
        r_p|амплитуда p (в равнината)|p amplitude||\frac{n_2 \cos α - n_1 \cos β}{n_2 \cos α + n_1 \cos β}
        R_s|отразена енергия, s|reflected energy, s||r_s^2
        R_p|отразена енергия, p|reflected energy, p||r_p^2
        T_s|преминала енергия, s|transmitted energy, s||\frac{n_2 \cos β}{n_1 \cos α} (1 + r_s)^2|R + T = 1. Множителят отчита скоростта и ширината на снопа.|R + T = 1. The factor accounts for speed and beam width.
        α_B|ъгъл на Брюстер|Brewster angle|°|\arctan \frac{n_2}{n_1}''',
        x: 'α',
        y: 'R_s',
        draw: (s) {
          const o = Offset(200, 84);
          s.rect(const Rect.fromLTWH(60, 84, 280, 62), C.blue.withValues(alpha: .25), fill: true, round: 0);
          s.line(const Offset(200, 20), const Offset(200, 146), C.line, 1, true);
          final a = s['α'], b = s['β'], u = Offset(sin(a), -cos(a)) * 72;
          s.arrow(o + Offset(-u.dx, u.dy), o, C.yellow, w: 3);
          s.arrow(o, o + u, C.orange.withValues(alpha: clamp01(.15 + s['R_s'] * 2)), w: 3);
          s.arrow(o, o + Offset(sin(b), cos(b)) * 60, C.yellow.withValues(alpha: .8), w: 2.4);
          vals(s, ['R_s', 'R_p', 'α_B']);
        },
      ),
    ],
  ),
  en(
    'op.lorentzmodel',
    Cat.optics,
    Level.advanced,
    'Дисперсия в среда (модел на Лоренц)|Dispersion in matter (Lorentz model)',
    'Електроните в средата трептят като пружини. Близо до собствената им честота светлината се забавя и поглъща силно.|Electrons in matter oscillate like springs. Near their natural frequency light is strongly slowed and absorbed.',
    'Един осцилатор, зависимост e^(−iωt), μ_r ≈ 1.|Single oscillator, e^(−iωt) convention, μ_r ≈ 1.',
    src: 'griff:9 hecht:3',
    formula: r'ε = 1 + \frac{ω_p^2}{ω_0^2 - ω^2 - i γ ω}',
    tags: 'показател на пречупване поглъщане аномална резонанс',
    demos: [
      sc(
        r'''
        ω|честота на светлината, 10¹⁵ rad/s|light frequency, 10¹⁵ rad/s||4|1|20
        ω_0|собствена честота, 10¹⁵ rad/s|natural frequency, 10¹⁵ rad/s||10|2|18
        ω_p|плазмена честота, 10¹⁵ rad/s|plasma frequency, 10¹⁵ rad/s||8|1|15
        γ|затихване, 10¹⁵ rad/s|damping, 10¹⁵ rad/s||1|0.1|5''',
        r'''
        D|знаменател|denominator||(ω_0^2 - ω^2)^2 + γ^2 ω^2
        ε_1|реална част на ε|real part of ε||1 + \frac{ω_p^2 (ω_0^2 - ω^2)}{D}
        ε_2|имагинерна част на ε|imaginary part of ε||\frac{ω_p^2 γ ω}{D}
        n|показател на пречупване|refractive index||\sqrt{\frac{\sqrt{ε_1^2 + ε_2^2} + ε_1}{2}}
        κ|показател на поглъщане|extinction coefficient||\frac{ε_2}{2 n}''',
        x: 'ω',
        y: 'n',
        draw: (s) {
          final x = s['ω_0'] * s['ω_0'] - s['ω'] * s['ω'], a = 300 / sqrt(s['D']), f = atan2(s['γ'] * s['ω'], x);
          final d = min(a, 30) * cos(s.t * 3 - f);
          s.circle(const Offset(150, 84), 13, C.red, fill: true);
          s.spring(const Offset(163, 84), Offset(240 + d, 84), C.dim, 8, 7);
          s.ball(Offset(247 + d, 84), 8, C.blue, '−');
          s.vec(const Offset(200, 130), 40 * cos(s.t * 3) + .1, 0, C.yellow, label: 'E');
          vals(s, ['n', 'κ', 'ε_1']);
        },
      ),
    ],
  ),
  en(
    'op.kramerskronig',
    Cat.optics,
    Level.advanced,
    'Съотношения на Крамерс–Крониг|Kramers–Kronig relations',
    'Поглъщането и показателят на пречупване не са независими: ако знаем едното за всички честоти, намираме другото.|Absorption and refraction are not independent: knowing one at all frequencies gives the other.',
    'Линеен причинен отговор; интеграл в смисъл на главна стойност по всички честоти.|Linear causal response; principal-value integral over all frequencies.',
    limits: 'При измерване в краен обхват е нужна екстраполация. Тук тя отпада, защото моделът е известен навсякъде.|Data over a finite range need extrapolation. Here it is unnecessary because the model is known everywhere.',
    src: 'griff:9',
    formula: r"χ_1(ω) = \frac{2}{π} ∫ \frac{ω' χ_2(ω')}{ω'^2 - ω^2} dω'",
    tags: 'причинност дисперсия поглъщане хилберт',
    demos: [
      sc(
        r'''
        ω|честота (спрямо ω₀)|frequency (relative to ω₀)||0.5|0.05|3
        γ|затихване (спрямо ω₀)|damping (relative to ω₀)||0.2|0.1|1
        A|сила на осцилатора|oscillator strength||1|0.1|3''',
        r'''
        #По съотношението|From the relation|χ_1 = \frac{2}{π} ∫ \frac{x χ_2(x)}{x^2 - ω^2} dx|Интегрира се числено само поглъщането χ₂.|Only the absorption χ₂ is integrated numerically.
        K|χ₁, получено само от поглъщането|χ₁ obtained only from absorption||=
        R|χ₁ пряко от модела|χ₁ directly from the model||\frac{A (1 - ω^2)}{(1 - ω^2)^2 + γ^2 ω^2}
        B|поглъщане χ₂|absorption χ₂||\frac{A γ ω}{(1 - ω^2)^2 + γ^2 ω^2}''',
        fn: {'K': (v) => _kk(v['ω'], v['γ'], v['A'])},
        draw: (s) {
          final g = s['γ'], a = s['A'], m = a / g * 1.1;
          final pl = s.plot(const Rect.fromLTWH(56, 40, 324, 220), 0, 3, -m * .6, m, x: 'ω / ω₀', y: 'χ');
          double d(double w) => sq(1 - w * w) + g * g * w * w;
          pl.fn((w) => a * g * w / d(w), C.orange);
          pl.fn((w) => a * (1 - w * w) / d(w), C.teal);
          pl.dot(s['ω'], s['K'], C.yellow, guides: true);
          s.text('χ₂', const Offset(340, 14), c: C.orange, bold: true);
          s.text('χ₁', const Offset(366, 14), c: C.teal, bold: true);
          s.text(s.val('K'), const Offset(12, 10), c: C.yellow);
          s.text(s.val('R'), const Offset(150, 10), c: C.teal);
        },
      ),
    ],
  ),
  en(
    'em.fieldtransform',
    Cat.em,
    Level.advanced,
    'Преобразуване на E и B|Transformation of E and B',
    'Електричното и магнитното поле са две страни на едно и също: чисто магнитно поле изглежда и електрично за движещ се наблюдател.|Electric and magnetic fields are two sides of one thing: a purely magnetic field also looks electric to a moving observer.',
    'Инерциални системи, движение по оста x.|Inertial frames, motion along x.',
    src: 'griff:12',
    formula: r"E_y' = γ (E_y - v B_z)",
    tags: 'лоренц инварианти относителност поле',
    demos: [
      sc(
        '''
        E_x|поле E по движението|E along the motion|kV/m|0|-100|100
        E_y|поле E напречно|transverse E|kV/m|50|-100|100
        B_z|поле B напречно|transverse B|mT|0.2|-1|1
        β|скорост v/c|speed v/c||0.6|-0.95|0.95''',
        r'''
        γ|Лоренцов фактор|Lorentz factor||\frac{1}{\sqrt{1 - β^2}}
        E_n|ново напречно поле E′|new transverse field E′|V/m|γ (E_y - β c B_z)
        B_n|ново поле B′|new field B′|T|γ (B_z - \frac{β E_y}{c})
        I|инвариант E² − c²B²|invariant E² − c²B²|V²/m²|E_y^2 + E_x^2 - c^2 B_z^2
        I_n|същият инвариант в новата система|the same invariant in the new frame|V²/m²|E_n^2 + E_x^2 - c^2 B_n^2|Компонентата по движението не се променя.|The component along the motion is unchanged.''',
        x: 'β',
        y: 'E_n',
        draw: (s) {
          for (final (x, e, b, n) in [(110.0, s['E_y'], s['B_z'], tr('покой', 'rest')), (290.0, s['E_n'], s['B_n'], tr('движение', 'moving'))]) {
            s.circle(Offset(x, 84), 46, C.grid);
            s.vec(Offset(x, 84), (s['E_x'] / 2500).clamp(-44.0, 44.0) + .01, -(e / 2500).clamp(-44.0, 44.0), C.red, label: 'E');
            final k = (b.abs() * 3e4).clamp(0, 14).toDouble();
            s.circle(Offset(x + 34, 118), k + 3, C.blue, w: 2);
            b >= 0 ? s.circle(Offset(x + 34, 118), 2.4, C.blue, fill: true) : s.text('×', Offset(x + 34, 109), align: 0, c: C.blue);
            s.text(n, Offset(x, 134), align: 0, c: C.dim);
          }
          s.text(s.val('E_n'), const Offset(12, 10), c: C.red);
          s.text(s.val('B_n'), const Offset(388, 10), align: 1, c: C.blue);
        },
      ),
    ],
  ),
  en(
    'em.gauge',
    Cat.em,
    Level.advanced,
    'Калибровъчна инвариантност|Gauge invariance',
    'Потенциалите могат да се променят по определен начин, без да се промени нищо измеримо.|The potentials can be changed in a certain way without altering anything measurable.',
    'Гладка функция χ(x, y, t). Пример: еднородно поле B по z и χ = λBxy.|Smooth function χ(x, y, t). Example: uniform B along z and χ = λBxy.',
    src: 'griff:10',
    formula: r"A' = A + ∇χ,  φ' = φ - \frac{∂χ}{∂t}",
    tags: 'кулонова лоренцова калибровка ландау симетрична',
    demos: [
      sc(
        '''
        B|магнитно поле|magnetic field|T|1|-2|2
        λ|избор на калибровка|gauge choice||0|-0.5|0.5
        x|координата x|x coordinate|m|0.5|-1|1
        y|координата y|y coordinate|m|0.3|-1|1''',
        r'''
        A_x|потенциал A_x|potential A_x|Wb/m|B y (λ - 0.5)
        A_y|потенциал A_y|potential A_y|Wb/m|B x (λ + 0.5)
        a|производна ∂A_y/∂x|derivative ∂A_y/∂x|T|B (λ + 0.5)
        b|производна ∂A_x/∂y|derivative ∂A_x/∂y|T|B (λ - 0.5)
        B_n|поле от новите потенциали|field from the new potentials|T|a - b|Винаги е същото B, каквото и λ да изберем.|Always the same B whatever λ we choose.''',
        draw: (s) {
          for (var i = -4; i <= 4; i++) {
            for (var j = -3; j <= 3; j++) {
              final x = i / 4, y = j / 4;
              s.vec(
                Offset(200 + 40.0 * i, 160 - 32.0 * j),
                26 * s['B'] / 2 * y * (s['λ'] - .5) * 2,
                -26 * s['B'] / 2 * x * (s['λ'] + .5) * 2,
                C.teal,
                w: 1.5,
              );
            }
          }
          s.circle(Offset(200 + 160 * s['x'], 160 - 128 * s['y']), 5, C.yellow, w: 2);
          final a = s.t * 1.2 * s['B'];
          s.circle(const Offset(200, 160), 30, C.orange.withValues(alpha: .4));
          s.ball(const Offset(200, 160) + Offset(cos(a), sin(a)) * 30, 5, C.orange);
          s.text(s.val('B_n'), const Offset(12, 10), c: C.yellow, bold: true);
          s.text(s.val('A_x'), const Offset(130, 10), c: C.teal);
          s.text(s.val('A_y'), const Offset(260, 10), c: C.teal);
          s.caption(tr('A се променя, B и движението на заряда – не', 'A changes; B and the charge’s motion do not'));
        },
      ),
    ],
  ),
  en(
    'em.monopole',
    Cat.em,
    Level.advanced,
    'Магнитен монопол (хипотеза)|Magnetic monopole (hypothesis)',
    'Ако съществуваше поне един магнитен заряд, квантовата механика би обяснила защо електричният заряд идва на порции.|If a single magnetic charge existed, quantum mechanics would explain why electric charge comes in portions.',
    'Магнитният заряд е определен чрез потока си Φ (в уебери). Условие на Дирак.|The magnetic charge is defined by its flux Φ (in webers). Dirac condition.',
    limits: 'Хипотеза: монопол досега не е наблюдаван.|Hypothesis: no monopole has been observed so far.',
    src: 'griff:7 pdg',
    formula: r'q Φ = 2 π ħ n',
    tags: 'дирак квантуване на заряда хипотетичен',
    demos: [
      sc(
        '''
        n|цяло число|integer||1|1|5|int
        k|електричен заряд, брой e|electric charge in units of e||1|1|3|int
        r|разстояние|distance|cm|1|0.1|100|log''',
        r'''
        Φ|магнитен поток на монопола|monopole flux|Wb|\frac{2 π ħ n}{k e}
        B|поле на разстояние r|field at distance r|T|\frac{Φ}{4 π r^2}
        η|потокови кванта в свръхпроводник|flux quanta in a superconductor||\frac{2 e Φ}{h}|Преминаване през свръхпроводящ контур би се видяло като скок – така се търсят монополи.|Passing through a superconducting loop would give a step – this is how monopoles are searched for.''',
        x: 'r',
        y: 'B',
        draw: (s) {
          final o = Offset(60 + 280 * sweep(s.t, 5), 84);
          for (var i = 0; i < 12; i++) {
            final u = Offset(cos(i * pi / 6), sin(i * pi / 6));
            s.arrow(o + u * 12, o + u * 38, C.blue.withValues(alpha: .7), w: 1.3);
          }
          s.ball(o, 9, C.violet, 'g');
          s.path(Path()..addOval(const Rect.fromLTWH(192, 36, 18, 96)), C.orange, w: 3);
          s.text(o.dx > 201 ? tr('скок на потока', 'flux step') : tr('преди контура', 'before the loop'), const Offset(388, 14), align: 1, c: C.dim);
          vals(s, ['Φ', 'B']);
        },
      ),
    ],
  ),
];

/// Възпроизводим генератор: същият номер на опита дава същите точки.
class _Lcg {
  _Lcg(int seed) : _s = (seed * 48271 + 12345) % 2147483647;
  int _s;
  double next() => (_s = _s * 48271 % 2147483647) / 2147483647;
}

double _inside(int n, int k) => memo('mcpi$k', [n.toDouble()], () {
  final r = _Lcg(k);
  var hit = 0;
  for (var i = 0; i < n; i++) {
    final x = r.next(), y = r.next();
    if (x * x + y * y <= 1) hit++;
  }
  return hit.toDouble();
});

/// θ″ за симетричен тежък пумпал, пуснат с φ′(0) = 0: y = [θ, θ′, φ].
List<double> Function(double, List<double>) _topOde(double Function(String) v) {
  final a = v('I_1'), l3 = v('I_3') * v('ω'), lz = l3 * cos(v('θ_0')), k = v('m') * v('g') * v('l');
  return (t, y) {
    final s = sin(y[0]), c = cos(y[0]), s1 = s.abs() < 1e-6 ? 1e-6 : s, ph = (lz - l3 * c) / (a * s1 * s1);
    return [y[1], (a * ph * ph * s1 * c - l3 * ph * s1 + k * s1) / a, ph];
  };
}

/// Главна стойност: изважда се x²-полюсът, а остатъкът ∫dx/(x²−ω²) = 0 за (0, ∞).
double _kk(double w, double g, double a) => memo('kk', [w, g, a], () {
  double x2(double x) => a * g * x / (sq(1 - x * x) + g * g * x * x);
  final f0 = w * x2(w);
  double f(double x) {
    if ((x - w).abs() < 1e-7) x = w + 1e-5;
    return (x * x2(x) - f0) / (x * x - w * w);
  }

  // x = u/(1−u) пренася (0, ∞) в (0, 1).
  return 2 / pi * simpson((u) => f(u / (1 - u)) / sq(1 - u), 0, 1 - 1e-7, 40000);
});
