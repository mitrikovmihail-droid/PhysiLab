import 'compact.dart';
import 'dsl.dart';

/// PhysiLab 3.1 · предложения 654–675: обща относителност, ядро, звезди, нелинейни системи и числени методи.
final v31Numeric = <Entry>[
  en(
    're.perihelion',
    Cat.relativity,
    Level.advanced,
    'Прецесия на перихелия|Perihelion precession',
    'Орбитите не са напълно затворени: елипсата бавно се завърта. За Меркурий Айнщайн обяснява липсващите 43 дъгови секунди на век.|Orbits are not perfectly closed: the ellipse slowly turns. For Mercury Einstein explained the missing 43 arcseconds per century.',
    'Слабо поле, малка маса около голяма. Това е добавката над влиянието на другите планети.|Weak field, light body around a heavy one. This is the part beyond the pull of the other planets.',
    limits: 'В анимацията завъртането е силно преувеличено.|The rotation is strongly exaggerated in the animation.',
    src: 'hartle:9',
    formula: r'Δφ = \frac{6 π G M}{a (1 - ε^2) c^2}',
    tags: 'меркурий айнщайн орбита век',
    demos: [
      sc(
        '''
        M|маса на звездата|mass of the star|M☉|1|0.1|50|log
        a|голяма полуос|semi-major axis|AU|0.3871|0.01|2|log
        ε|ексцентрицитет|eccentricity||0.2056|0|0.9''',
        r'''
        Δφ|завъртане за една обиколка|rotation per orbit|rad|\frac{6 π G M}{a (1 - ε^2) c^2}
        T|период|period|s|2 π \sqrt{\frac{a^3}{G M}}
        n|обиколки за век|orbits per century||\frac{3.15576 · 10^9}{T}
        φ|дъгови секунди за век|arcseconds per century|″|\frac{180 · 3600 n Δφ}{π}''',
        draw: (s) {
          const o = Offset(210, 165);
          final e = s['ε'], k = 92 / (1 + e), dp = .28;
          Offset at(double f) {
            final r = (1 - e * e) / (1 + e * cos(f)), g = f * (1 + dp / 2 / pi);
            return o + Offset(cos(g), -sin(g)) * r * k;
          }

          final f = s.t * 2.2 % (2 * pi * 8);
          s.poly([for (var x = max(0, f - 40); x <= f; x += .06) at(x)], C.teal.withValues(alpha: .7), w: 1.3);
          s.ball(o, 11, C.yellow);
          s.ball(at(f), 5, C.blue);
          s.text(s.val('φ'), const Offset(12, 10), c: C.yellow, bold: true);
          s.text(s.val('Δφ'), const Offset(150, 10), c: C.teal);
          s.text(s.val('T'), const Offset(290, 10), c: C.dim);
        },
      ),
    ],
  ),
  en(
    're.tidal',
    Cat.relativity,
    Level.advanced,
    'Геодезично отклонение (приливни сили)|Geodesic deviation (tidal forces)',
    'Две тела, които падат свободно едно до друго, бавно се сближават или раздалечават. Това е истинската следа от кривината.|Two bodies falling freely side by side slowly approach or separate. This is the true trace of curvature.',
    'Радиално падане към неподвижна маса; същите изрази важат и в метриката на Шварцшилд за собствено време.|Radial fall towards a static mass; the same expressions hold in the Schwarzschild metric for proper time.',
    src: 'hartle:21',
    formula: r"\frac{d^2 ξ}{dτ^2} = \frac{2 G M}{r^3} ξ",
    tags: 'приливи спагетификация черна дупка кривина',
    demos: [
      sc(
        '''
        M|маса|mass|M☉|10|1e-6|1e8|log
        r|разстояние до центъра|distance to the centre|km|1000|30|1e9|log
        L|дължина на тялото|length of the body|m|2|0.1|1000|log''',
        r'''
        a_r|разтегляне по посоката на падане|stretching along the fall|m/s²|\frac{2 G M L}{r^3}
        a_t|свиване напречно|squeezing across|m/s²|-\frac{G M L}{r^3}
        r_s|радиус на Шварцшилд|Schwarzschild radius|m|\frac{2 G M}{c^2}
        k|спрямо земното тегло|relative to Earth gravity||\frac{a_r}{9.80665}''',
        draw: (s) {
          const o = Offset(60, 160);
          s.ball(o, 24, C.bg2);
          s.circle(o, 24, C.orange, w: 2);
          final u = sweep01(s.t, 5), x = 340 - 220 * u, q = 22 * sq(u) * (1 + .3 * clamp01(log(s['k'] + 1) / 10));
          s.poly(
            [for (var i = 0; i <= 40; i++) Offset(x + (22 + q) * cos(i * pi / 20), 160 + (22 - q * .5) * sin(i * pi / 20))],
            C.teal.withValues(alpha: .5),
            close: true,
            fill: true,
          );
          s.arrow(Offset(x + 22 + q, 160), Offset(x + 44 + q * 1.6, 160), C.red);
          s.arrow(Offset(x - 22 - q, 160), Offset(x - 44 - q * 1.6, 160), C.red);
          s.arrow(Offset(x, 110), Offset(x, 132), C.blue);
          s.arrow(Offset(x, 210), Offset(x, 188), C.blue);
          s.text(s.val('a_r'), const Offset(12, 10), c: C.red);
          s.text(s.val('a_t'), const Offset(200, 10), c: C.blue);
          s.text(s.val('k'), const Offset(12, 28), c: C.yellow);
          s.text(s.val('r_s'), const Offset(200, 28), c: C.dim);
          if (s['r'] < s['r_s']) s.text(tr('вътре в хоризонта', 'inside the horizon'), const Offset(12, 46), c: C.orange);
        },
      ),
    ],
  ),
  en(
    're.kerr',
    Cat.relativity,
    Level.advanced,
    'Въртяща се черна дупка (Кер)|Rotating black hole (Kerr)',
    'Въртящата се дупка увлича самото пространство. Около хоризонта има ергосфера, в която нищо не може да стои неподвижно.|A rotating hole drags space itself. Around the horizon lies the ergosphere where nothing can stand still.',
    'Незаредена дупка, безразмерно въртене 0 ≤ s ≤ 1.|Uncharged hole, dimensionless spin 0 ≤ s ≤ 1.',
    limits: 'Ергосферата не е хоризонт: от нея може да се излезе.|The ergosphere is not a horizon: one can leave it.',
    src: 'hartle:15',
    formula: r'r_+ = \frac{G M}{c^2} (1 + \sqrt{1 - s^2})',
    tags: 'ергосфера увличане хоризонт спин isco',
    demos: [
      sc(
        '''
        M|маса|mass|M☉|10|1|1e10|log
        s|въртене (0 – няма, 1 – най-голямо)|spin (0 – none, 1 – maximal)||0.9|0|1''',
        r'''
        r_g|гравитационен радиус|gravitational radius|m|\frac{G M}{c^2}
        r_p|радиус на хоризонта|horizon radius|m|r_g (1 + \sqrt{1 - s^2})
        r_e|ергосфера на екватора|ergosphere at the equator|m|2 r_g
        Ω|въртене на хоризонта|horizon angular velocity|rad/s|\frac{s c}{2 r_p}
        x|помощна величина|auxiliary quantity||1 + \root{3}{1 - s^2} (\root{3}{1 + s} + \root{3}{1 - s})
        y|помощна величина|auxiliary quantity||\sqrt{3 s^2 + x^2}
        r_i|последна устойчива орбита (в посоката)|innermost stable orbit (prograde)|m|r_g (3 + y - \sqrt{(3 - x) (3 + x + 2 y)})''',
        draw: (s) {
          const o = Offset(200, 164);
          const k = 38.0;
          final a = s['s'], rp = 1 + sqrt(1 - a * a);
          final e = [
            for (var i = 0; i <= 80; i++)
              () {
                final th = i * pi / 40, r = 1 + sqrt(max(0, 1 - sq(a * cos(th))));
                return o + Offset(r * sin(th), -r * cos(th)) * k;
              }(),
          ];
          s.poly(e, C.orange.withValues(alpha: .3), close: true, fill: true);
          s.poly(e, C.orange, close: true);
          s.circle(o, rp * k, C.bg, fill: true);
          s.circle(o, rp * k, C.steel, w: 2);
          final f = s.t * (.4 + a * 2);
          for (var i = 0; i < 6; i++) {
            final g = f + i * pi / 3, z = sin(g);
            if (z > -.2) s.circle(o + Offset(cos(g) * rp * k * .97, z * 9), 2.4, C.yellow, fill: true);
          }
          final R = s['r_i'] / s['r_g'] * k;
          s.poly([for (var i = 0; i <= 60; i++) o + Offset(min(R, 185) * cos(i * pi / 30), min(R, 185) * .22 * sin(i * pi / 30))], C.teal, w: 1.4);
          s.line(o - const Offset(0, 96), o + const Offset(0, 96), C.dim, 1, true);
          s.text(s.val('r_p'), const Offset(12, 10), c: C.text);
          s.text(s.val('r_e'), const Offset(140, 10), c: C.orange);
          s.text(s.val('r_i'), const Offset(270, 10), c: C.teal);
          s.text(s.val('Ω'), const Offset(12, 28), c: C.yellow);
        },
      ),
    ],
  ),
  en(
    're.penrose',
    Cat.relativity,
    Level.advanced,
    'Процес на Пенроуз|Penrose process',
    'Ако тяло се раздели в ергосферата и едната част падне с отрицателна енергия, другата излита с повече, отколкото е влязла. Дупката се забавя.|If a body splits in the ergosphere and one part falls in with negative energy, the other leaves with more than came in. The hole slows down.',
    'Мислен опит за дупка на Кер; енергията спрямо безкрайност се запазва.|Thought experiment for a Kerr hole; energy measured at infinity is conserved.',
    limits: 'Не е наблюдаван пряко; показаната граница е теоретична.|Not observed directly; the limits shown are theoretical.',
    src: 'hartle:15',
    formula: r'E_3 = E_1 - E_2,  E_2 < 0',
    tags: 'ергосфера извличане енергия необратима маса',
    demos: [
      sc(
        '''
        M|маса|mass|M☉|10|1|1e10|log
        s|въртене|spin||0.95|0|1''',
        r'''
        m|необратима маса|irreducible mass|kg|M \sqrt{\frac{1 + \sqrt{1 - s^2}}{2}}
        E|най-много извлечима енергия|largest extractable energy|J|(M - m) c^2
        η|дял от масата|fraction of the mass||1 - \sqrt{\frac{1 + \sqrt{1 - s^2}}{2}}|Най-много 29,3 % при s = 1.|At most 29.3 % for s = 1.
        k|печалба при едно разделяне|gain in a single split||\frac{1}{2} (\sqrt{\frac{2}{1 + \sqrt{1 - s^2}}} - 1)|Най-много 20,7 %.|At most 20.7 %.''',
        x: 's',
        y: 'η',
        draw: (s) {
          const o = Offset(250, 84);
          final a = s['s'], rp = 20 * (1 + sqrt(1 - a * a));
          s.poly(
            [for (var i = 0; i <= 40; i++) o + Offset(46 * cos(i * pi / 20), 46 * sin(i * pi / 20))],
            C.orange.withValues(alpha: .3),
            close: true,
            fill: true,
          );
          s.circle(o, rp, C.bg, fill: true);
          s.circle(o, rp, C.steel, w: 2);
          final u = s.t % 5, p = o + const Offset(-32, -26);
          if (u < 2) s.ball(Offset.lerp(const Offset(130, 20), p, u / 2)!, 6, C.teal);
          if (u >= 2) {
            final v = clamp01((u - 2) / 2);
            s.ball(Offset.lerp(p, o + Offset(-rp * .4, -rp * .4), clamp01(v * 2))!, 4, C.red);
            s.ball(Offset.lerp(p, const Offset(380, 36), v)!, 6, C.yellow);
          }
          vals(s, ['η', 'k', 'E']);
        },
      ),
    ],
  ),
  en(
    're.reissner',
    Cat.relativity,
    Level.advanced,
    'Заредена черна дупка|Charged black hole',
    'Зарядът добавя втори, вътрешен хоризонт. При голям заряд двата се сливат, а над границата хоризонт няма.|Charge adds a second, inner horizon. For a large charge the two merge, and beyond the limit there is no horizon.',
    'Метрика на Райснер–Нордстрьом, без въртене; q = заряд спрямо граничния.|Reissner–Nordström metric, no rotation; q = charge relative to the extremal one.',
    limits: 'Реалните дупки са почти незаредени. При q > 1 решението е „гола сингулярност“ и вероятно не се среща.|Real holes are almost neutral. For q > 1 the solution is a naked singularity and probably does not occur.',
    src: 'hartle:15',
    formula: r'r = r_g (1 + \sqrt{1 - q^2})',
    tags: 'райснер нордстрьом хоризонти екстремална',
    demos: [
      sc(
        '''
        M|маса|mass|M☉|10|1|1e10|log
        q|заряд спрямо граничния|charge relative to extremal||0.8|0|1.3''',
        r'''
        r_g|гравитационен радиус|gravitational radius|m|\frac{G M}{c^2}
        Q|заряд|charge|C|q M \sqrt{4 π ε_0 G}
        #Условие|Condition|1 - \frac{2 r_g}{r} + \frac{q^2 r_g^2}{r^2} = 0|Хоризонтите са корените; при q > 1 корени няма.|Horizons are the roots; for q > 1 there are none.
        n|брой хоризонти|number of horizons||=
        r_p|външен хоризонт|outer horizon|m|=
        r_m|вътрешен хоризонт|inner horizon|m|=''',
        fn: {
          'n': (v) => (v['q'] - 1).abs() < 1e-9 ? 1 : (v['q'] > 1 ? 0 : (v['q'] < 1e-9 ? 1 : 2)),
          'r_p': (v) => v['q'] > 1 ? 0 : v['r_g'] * (1 + sqrt(1 - sq(v['q']))),
          'r_m': (v) => v['q'] > 1 ? 0 : v['r_g'] * sq(v['q']) / (1 + sqrt(1 - sq(v['q']))),
        },
        draw: (s) {
          const o = Offset(100, 170);
          final q = s['q'], w = q > 1 ? 0.0 : sqrt(1 - q * q);
          if (q <= 1) {
            s.circle(o, 38 * (1 + w), C.blue.withValues(alpha: .25), fill: true);
            s.circle(o, 38 * (1 + w), C.blue, w: 2.5);
            if (q > 0) s.circle(o, 38 * (1 - w), C.orange, w: 2.5);
          }
          s.glow(o, 10 + 2 * sin(s.t * 4), C.red);
          s.circle(o, 3, C.red, fill: true);
          final pl = s.plot(const Rect.fromLTWH(226, 80, 160, 170), 0, 4, -1, 2, x: 'r / r_g', y: 'f(r)');
          pl.fn((r) {
            if (r < .05) return double.nan;
            final f = 1 - 2 / r + q * q / r / r;
            return f > 2 || f < -1 ? double.nan : f;
          }, C.teal);
          s.text(s.val('n'), const Offset(12, 10), c: C.yellow, bold: true);
          s.text(s.val('r_p'), const Offset(100, 10), c: C.blue);
          s.text(s.val('r_m'), const Offset(250, 10), c: C.orange);
          s.text(
            q > 1 ? tr('няма хоризонт', 'no horizon') : (s['n'] == 1 && q > .5 ? tr('гранична дупка', 'extremal hole') : ''),
            const Offset(12, 28),
            c: C.red,
          );
        },
      ),
    ],
  ),
  en(
    're.penrosediagram',
    Cat.relativity,
    Level.advanced,
    'Диаграма на Пенроуз|Penrose diagram',
    'Цялото безкрайно пространство-време се побира на лист. Светлината винаги върви под 45°, затова веднага се вижда кое на какво може да повлияе.|All of infinite space-time fits on a page. Light always runs at 45°, so one sees at once what can influence what.',
    'Плоско пространство-време (Минковски), сферична симетрия; други решения имат други диаграми.|Flat (Minkowski) space-time, spherical symmetry; other solutions have other diagrams.',
    limits: 'Разстоянията на картината не са физически – вярна е само причинната подредба.|Distances in the picture are not physical – only the causal structure is right.',
    src: 'hartle:7',
    formula: r'T = \arctan(t + r) + \arctan(t - r)',
    tags: 'конформна причинност светлинен конус безкрайност',
    demos: [
      sc(
        '''
        t|време (в избрана единица)|time (in a chosen unit)||0.5|-10|10
        r|разстояние (в светлинни единици)|distance (in light units)||1|0|10''',
        r'''
        T|координата по вертикала|vertical coordinate||\arctan(t + r) + \arctan(t - r)
        X|координата по хоризонтала|horizontal coordinate||\arctan(t + r) - \arctan(t - r)
        z|интервал t² − r²|interval t² − r²||t^2 - r^2|Положителен – времеподобен спрямо началото, отрицателен – пространствоподобен.|Positive – timelike from the origin, negative – spacelike.''',
        draw: (s) {
          const o = Offset(120, 156);
          const k = 32.0;
          Offset at(double t, double r) => o + Offset(atan(t + r) - atan(t - r), -atan(t + r) - atan(t - r)) * k;
          s.poly([o + const Offset(0, -pi * k), o + const Offset(pi * k, 0), o + const Offset(0, pi * k)], C.steel, close: true, w: 2);
          double tn(int i, int n) => tan(pi / 2 * .985 * i / n);
          for (final v in [-3.0, -1.5, -.6, 0.0, .6, 1.5, 3.0]) {
            s.poly([for (var i = 0; i <= 40; i++) at(v, tn(i, 40))], C.blue.withValues(alpha: .5), w: 1);
            if (v > 0) s.poly([for (var i = -40; i <= 40; i++) at(tn(i, 40), v)], C.teal.withValues(alpha: .5), w: 1);
          }
          final p = at(s['t'], s['r']);
          for (final d in [const Offset(1, -1), const Offset(-1, -1)]) {
            // Лъчите спират при r = 0 или при светлинната безкрайност.
            final x = p.dx - o.dx, y = o.dy - p.dy, l = d.dx > 0 ? (pi * k - x - y) / 2 : x;
            s.line(p, p + d * l, C.yellow, 2);
          }
          s.ball(p, 6, C.orange);
          s.text(tr('бъдеща светлинна безкрайност', 'future light infinity'), const Offset(190, 96), c: C.dim, size: 10);
          s.text(tr('минала светлинна безкрайност', 'past light infinity'), const Offset(190, 206), c: C.dim, size: 10);
          s.text(tr('пространствена\nбезкрайност', 'spatial\ninfinity'), const Offset(228, 144), c: C.dim, size: 10);
          final q = at(sweep01(s.t, 4) * 16 - 8, 1);
          s.circle(q, 4, C.green, fill: true);
          s.text(s.val('T'), const Offset(12, 10), c: C.orange);
          s.text(s.val('X'), const Offset(150, 10), c: C.orange);
          s.text(s.val('z'), const Offset(280, 10), c: C.yellow);
        },
      ),
    ],
  ),
  en(
    'nu.shell',
    Cat.nuclear,
    Level.university,
    'Слоест модел на ядрото|Nuclear shell model',
    'Протоните и неутроните запълват слоеве, както електроните в атома. При 2, 8, 20, 28, 50, 82 и 126 слоят е пълен и ядрото е особено устойчиво.|Protons and neutrons fill shells like electrons in an atom. At 2, 8, 20, 28, 50, 82 and 126 a shell is full and the nucleus is especially stable.',
    'Независими нуклони в осцилаторна яма със силно спин-орбитално взаимодействие.|Independent nucleons in an oscillator well with strong spin–orbit coupling.',
    limits: 'При ядра далеч от устойчивите магичните числа могат да се променят; спинът е прогноза за сферични ядра.|Far from stability the magic numbers can change; the spin is a prediction for spherical nuclei.',
    src: 'krane:12',
    formula: r'j = l + \frac{1}{2}',
    tags: 'магични числа нуклон спин орбитално гьоперт майер',
    demos: [
      sc(
        '''
        N|брой протони или неутрони|number of protons or neutrons||17|1|126|int''',
        r'''
        #Запълване|Filling|N = ∑ (2 j + 1)|Всяко ниво с момент j събира 2j + 1 нуклона.|Each level with angular momentum j holds 2j + 1 nucleons.
        a|затворен слой под N|closed shell below N||=
        b|следващо магично число|next magic number||=
        l|l на последния нуклон|l of the last nucleon||=
        j|j на последния нуклон|j of the last nucleon||=
        v|нуклони извън затворения слой|nucleons outside the closed shell||N - a''',
        fn: {
          'a': (v) => _magic.lastWhere((m) => m <= v['N'].round()).toDouble(),
          'b': (v) => _magic.firstWhere((m) => m > v['N'].round(), orElse: () => 184).toDouble(),
          'l': (v) => _shell(v['N'].round()).$2.toDouble(),
          'j': (v) => _shell(v['N'].round()).$3 / 2,
        },
        draw: (s) {
          var left = s['N'].round(), sum = 0;
          final cur = _shell(s['N'].round());
          for (final (i, e) in _levels.indexed) {
            sum += e.$3 + 1;
            final gap = _magic.where((m) => m < sum).length - 1, y = 272 - i * 8.6 - gap * 7;
            s.line(Offset(90, y), Offset(270, y), e == cur ? C.yellow : C.line, e == cur ? 2 : 1);
            for (var k = 0; k <= e.$3 && left > 0; k++, left--) {
              s.circle(Offset(98 + k * 12.0, y - 2), 2.8, e == cur && left == 1 ? C.yellow : C.teal, fill: true);
            }
            s.text('${e.$1}${'spdfghi'[e.$2]}${e.$3}/2', Offset(84, y - 6), align: 1, c: e == cur ? C.yellow : C.dim, size: 9);
            if (_magic.contains(sum)) s.text('$sum', Offset(280, y - 8), c: C.orange, bold: true, size: 12);
          }
          s.text(s.val('l'), const Offset(388, 40), align: 1, c: C.yellow);
          s.text(s.val('j'), const Offset(388, 58), align: 1, c: C.yellow);
          s.text(s.val('v'), const Offset(388, 76), align: 1, c: C.teal);
          s.text(s.val('b'), const Offset(388, 94), align: 1, c: C.orange);
        },
      ),
    ],
  ),
  en(
    'nu.nilsson',
    Cat.nuclear,
    Level.advanced,
    'Деформирани ядра (схема на Нилсон)|Deformed nuclei (Nilsson scheme)',
    'Много ядра не са кълба, а приличат на топка за ръгби. Тогава всяко ниво се разцепва според наклона на орбитата.|Many nuclei are not spheres but look like rugby balls. Each level then splits according to the tilt of the orbit.',
    'Осцилаторен слой N = 2 (8–20 нуклона), осева симетрия, без смесване с други слоеве; κ = 0,08, μ = 0.|Oscillator shell N = 2 (8–20 nucleons), axial symmetry, no mixing with other shells; κ = 0.08, μ = 0.',
    limits: 'Коефициентът κ е напасван по опитни данни; други слоеве имат други κ и μ.|The coefficient κ is fitted to data; other shells have different κ and μ.',
    src: 'krane:11',
    formula: r'H = ħ ω_0 (N + \frac{3}{2} + δ (\frac{N}{3} - n_z) - κ (2 l s))',
    tags: 'деформация елипсоид сплескано продълговато спин',
    demos: [
      sc(
        '''
        δ|деформация (+ продълговато, − сплескано)|deformation (+ prolate, − oblate)||0.3|-0.4|0.5
        κ|спин-орбитален коефициент|spin–orbit coefficient||0.08|0|0.12
        A|масово число|mass number||25|17|40|int
        i|номер на нивото отдолу|level number from the bottom||2|1|6|int''',
        r'''
        w|разстояние между слоевете|shell spacing|J|\frac{41 · 1.602176634 · 10^{-13}}{\root{3}{A}}
        #Нива|Levels|\v{det}(H - E) = 0|Диагонализира се за всяко Ω = 1/2, 3/2, 5/2.|Diagonalised for each Ω = 1/2, 3/2, 5/2.
        x|енергия в единици ħω₀|energy in units of ħω₀||=
        Ω|проекция на момента Ω|projection Ω||=
        E|енергия на нивото|level energy|J|x w''',
        fn: {'x': (v) => _nil(v['δ'], v['κ'])[v['i'].round() - 1].$1, 'Ω': (v) => _nil(v['δ'], v['κ'])[v['i'].round() - 1].$2 / 2},
        draw: (s) {
          final k = s['κ'], pl = s.plot(const Rect.fromLTWH(56, 46, 220, 216), -.4, .5, 2.9, 4.1, x: 'δ', y: 'E / ħω₀');
          final d = memo('nil', [k], () => [for (var i = 0; i <= 45; i++) (-.4 + i * .02, _nil(-.4 + i * .02, k))]);
          for (final (om, n, c) in [(1, 3, C.teal), (3, 2, C.blue), (5, 1, C.orange)]) {
            for (var j = 0; j < n; j++) {
              pl.pts([
                for (final (x, l) in d)
                  (
                    x,
                    [
                      for (final e in l)
                        if (e.$2 == om) e.$1,
                    ][j],
                  ),
              ], c);
            }
          }
          pl.dot(s['δ'], s['x'], C.yellow);
          final e = s['δ'], a = 34 * (1 + 2 * e / 3), b = 34 * (1 - e / 3);
          const o = Offset(334, 130);
          s.poly(
            [for (var i = 0; i <= 40; i++) o + Offset(b * cos(i * pi / 20), a * sin(i * pi / 20))],
            C.red.withValues(alpha: .6),
            close: true,
            fill: true,
          );
          s.line(o - Offset(0, a + 14), o + Offset(0, a + 14), C.dim, 1, true);
          final f = s.t * 3, z = s['Ω'] / 2.5;
          s.ball(o + Offset((b + 8) * cos(f), (a + 8) * sin(f) * sqrt(max(0, 1 - z * z)) * .9), 4, C.yellow);
          for (final (i, (n, c)) in [('Ω = 1/2', C.teal), ('Ω = 3/2', C.blue), ('Ω = 5/2', C.orange)].indexed) {
            s.text(n, Offset(300, 200 + 16.0 * i), c: c, size: 11);
          }
          s.text(qv(s, 'E'), const Offset(12, 10), c: C.yellow);
          s.text(s.val('Ω'), const Offset(200, 10), c: C.yellow);
        },
      ),
    ],
  ),
  en(
    're.starstructure',
    Cat.relativity,
    Level.advanced,
    'Строеж на звезда|Structure of a star',
    'На всяка дълбочина налягането отдолу точно държи тежестта на слоевете отгоре. Затова в центъра е и най-плътно, и най-горещо.|At every depth the pressure below exactly carries the weight above. So the centre is the densest and hottest.',
    'Хидростатично равновесие и политропа p ∝ ρ^(1+1/n), идеален газ без налягане на светлината.|Hydrostatic equilibrium and a polytrope p ∝ ρ^(1+1/n), ideal gas without radiation pressure.',
    limits: 'Пълният модел добавя пренос на енергия и ядрено горене; n = 3 е добра оценка за Слънцето.|A full model adds energy transport and nuclear burning; n = 3 is a good estimate for the Sun.',
    src: 'hartle:12 chen',
    formula: r'\frac{dp}{dr} = -\frac{G m ρ}{r^2}',
    tags: 'слънце лейн емдън политропа център температура',
    demos: [
      sc(
        '''
        M|маса|mass|M☉|1|0.1|50|log
        R|радиус|radius|Mm|695.7|50|10000|log
        n|показател на политропата|polytropic index||3|0.5|4
        μ|средна молекулна маса|mean molecular weight||0.6|0.5|2''',
        r'''
        #Лейн–Емдън|Lane–Emden|\frac{1}{x^2} \frac{d}{dx} (x^2 \frac{dy}{dx}) = -y^n|Решава се числено от центъра до y = 0.|Integrated numerically from the centre to y = 0.
        D|плътност в центъра спрямо средната|central to mean density||=
        ρ|плътност в центъра|central density|kg/m³|\frac{3 M D}{4 π R^3}
        w|коефициент за налягането|pressure coefficient||=
        p|налягане в центъра|central pressure|Pa|\frac{w G M^2}{R^4}
        T|температура в центъра|central temperature|K|\frac{1.66053907 · 10^{-27} μ p}{k_B ρ}''',
        fn: {'D': (v) => _lane(v['n']).$1, 'w': (v) => _lane(v['n']).$2},
        draw: (s) {
          final (_, _, y) = _lane(s['n']);
          const o = Offset(110, 170);
          for (var i = 24; i > 0; i--) {
            final t = clamp01(y[(i / 24 * (y.length - 1)).floor()]);
            s.circle(o, 3.6 * i, Color.lerp(C.red, C.yellow, t)!.withValues(alpha: .25 + .7 * t), fill: true);
          }
          for (var i = 0; i < 8; i++) {
            final a = i * pi / 4, u = Offset(cos(a), sin(a)), k = 48 + 3 * sin(s.t * 3);
            s.arrow(o + u * (k + 24), o + u * k, C.blue, w: 1.6);
            s.arrow(o + u * (k - 24), o + u * k, C.orange, w: 1.6);
          }
          final pl = s.plot(const Rect.fromLTWH(240, 80, 146, 176), 0, 1, 0, 1.05, x: 'r / R', y: '');
          double at(double x) => clamp01(y[(x * (y.length - 1)).round()]);
          pl.fn(at, C.red);
          pl.fn((x) => pow(at(x), s['n']).toDouble(), C.teal);
          s.text(s.val('T'), const Offset(12, 10), c: C.red);
          s.text(s.val('ρ'), const Offset(130, 10), c: C.teal);
          s.text(s.val('p'), const Offset(270, 10), c: C.yellow);
          s.text(tr('T/T₀ (червено), ρ/ρ₀ (зелено)', 'T/T₀ (red), ρ/ρ₀ (green)'), const Offset(388, 56), align: 1, c: C.dim, size: 10);
        },
      ),
    ],
  ),
  en(
    're.jeans',
    Cat.relativity,
    Level.university,
    'Критерий на Джийнс|Jeans criterion',
    'Достатъчно голям и студен газов облак не може да се задържи от налягането си и започва да се свива – така се раждат звездите.|A large and cold enough gas cloud cannot support itself by pressure and starts to collapse – this is how stars are born.',
    'Еднороден изотермен газ.|Uniform isothermal gas.',
    limits: 'Въртенето, турбулентността и магнитното поле могат да спрат или забавят свиването.|Rotation, turbulence and magnetic fields can stop or slow the collapse.',
    src: 'hartle chen',
    formula: r'λ_J = v_s \sqrt{\frac{π}{G ρ}}',
    tags: 'раждане на звезда молекулен облак колапс',
    demos: [
      sc(
        '''
        n|молекули в кубичен метър|molecules per cubic metre|1/m³|1e10|1e7|1e14|log
        T|температура|temperature|K|10|3|200|log
        μ|средна молекулна маса|mean molecular weight||2.33|0.6|3
        M|маса на облака|cloud mass|M☉|10|0.1|10000|log''',
        r'''
        ρ|плътност|density|kg/m³|1.66053907 · 10^{-27} μ n
        v_s|скорост на звука|speed of sound|m/s|\sqrt{\frac{k_B T n}{ρ}}
        λ_J|дължина на Джийнс|Jeans length|m|v_s \sqrt{\frac{π}{G ρ}}
        M_J|маса на Джийнс|Jeans mass|kg|\frac{π ρ λ_J^3}{6}
        k|отношение M/M_J (> 1 – свива се)|ratio M/M_J (> 1 – collapses)||\frac{M}{M_J}
        t_f|време за свободно падане|free-fall time|s|\sqrt{\frac{3 π}{32 G ρ}}''',
        draw: (s) {
          final c = s['k'] > 1, u = c ? sweep01(s.t, 6) : 0.0, r = c ? pow(1 - u, .6).toDouble() * 84 + 6 : 84 + 5 * sin(s.t * 1.5);
          const o = Offset(200, 164);
          for (var i = 0; i < 260; i++) {
            final a = 6.283 * rnd(i) + s.t * .1, q = sqrt(rnd(i, 2));
            s.circle(o + Offset(cos(a), sin(a)) * q * r, 1.5, Color.lerp(C.blue, C.orange, u)!, fill: true);
          }
          if (u > .8) s.glow(o, 26, C.yellow);
          s.text(c ? tr('свива се', 'collapses') : tr('устойчив', 'stable'), const Offset(388, 10), align: 1, c: c ? C.orange : C.green, bold: true);
          s.text('M_J = ${fmt(s['M_J'] / 1.98841e30, 3)} M☉', const Offset(12, 10), c: C.yellow);
          s.text('λ_J = ${fmt(s['λ_J'] / 9.4607e15, 3)} ly', const Offset(12, 28), c: C.teal);
          s.text('t = ${fmt(s['t_f'] / 3.15576e7, 3)} ${tr('год.', 'yr')}', const Offset(12, 46), c: C.dim);
        },
      ),
    ],
  ),
  en(
    're.fluxfreezing',
    Cat.relativity,
    Level.advanced,
    'Замразено магнитно поле в плазма|Magnetic field frozen into plasma',
    'В много добре проводяща плазма силовите линии се движат заедно с нея. Когато звезда се свие, полето ѝ се засилва многократно.|In a highly conducting plasma field lines move with it. When a star shrinks, its field becomes many times stronger.',
    'Идеална магнитна хидродинамика: голямо магнитно число на Рейнолдс.|Ideal magnetohydrodynamics: large magnetic Reynolds number.',
    limits: 'При крайна проводимост полето бавно се „просмуква“ през плазмата.|With finite conductivity the field slowly leaks through the plasma.',
    src: 'chen',
    formula: r'B_2 r_2^2 = B_1 r_1^2',
    tags: 'алфвен пулсар слънце магнитна хидродинамика',
    demos: [
      sc(
        '''
        B_1|начално поле|initial field|mT|10|0.001|1000|log
        r_1|начален радиус|initial radius|km|700000|100|1e7|log
        r_2|краен радиус|final radius|km|10|5|1e6|log
        σ|проводимост|conductivity|S/m|1e6|0.001|1e8|log
        v|скорост на плазмата|plasma speed|km/s|1|0.001|1000|log''',
        r'''
        Φ|магнитен поток (запазва се)|magnetic flux (conserved)|Wb|π r_1^2 B_1
        B_2|крайно поле|final field|T|\frac{Φ}{π r_2^2}
        k|нарастване|amplification||(\frac{r_1}{r_2})^2
        R_m|магнитно число на Рейнолдс (нужно ≫ 1)|magnetic Reynolds number (needs ≫ 1)||μ_0 σ v r_1
        τ|време за разсейване на полето|field diffusion time|s|μ_0 σ r_1^2''',
        draw: (s) {
          const o = Offset(210, 166);
          final u = sweep01(s.t, 5), r = 84 - 54 * u * (s['r_2'] < s['r_1'] ? 1 : -.3);
          s.circle(o, r, C.orange.withValues(alpha: .25 + .3 * u), fill: true);
          s.circle(o, r, C.orange);
          for (var i = -4; i <= 4; i++) {
            final x = i / 4.6, y = sqrt(1 - x * x) * r;
            s.poly(
              [
                Offset(o.dx + i * 21, 72),
                Offset(o.dx + (i * 21 + 2 * x * r) / 3, o.dy - y - 8),
                Offset(o.dx + x * r, o.dy - y),
                Offset(o.dx + x * r, o.dy + y),
                Offset(o.dx + (i * 21 + 2 * x * r) / 3, o.dy + y + 8),
                Offset(o.dx + i * 21, 262),
              ],
              C.blue,
              w: 1.6,
            );
          }
          s.text(s.val('B_2'), const Offset(12, 10), c: C.yellow, bold: true);
          s.text(s.val('k'), const Offset(150, 10), c: C.teal);
          s.text(s.val('R_m'), const Offset(270, 10), c: s['R_m'] > 100 ? C.green : C.red);
          s.text(s.val('τ'), const Offset(12, 28), c: C.dim);
        },
      ),
    ],
  ),
  en(
    're.horizontal',
    Cat.relativity,
    Level.school,
    'Хоризонтални координати и алмукантарат|Horizontal coordinates and almucantar',
    'Мястото на звезда се дава с височина над хоризонта и посока. Всички точки с еднаква височина лежат на кръг – алмукантарат.|A star’s place is given by its height above the horizon and its direction. All points of equal height lie on a circle – an almucantar.',
    'Азимутът се брои от север през изток; часовият ъгъл – от юг на запад.|Azimuth counts from north through east; hour angle from south to west.',
    limits: 'Пречупването в атмосферата не е отчетено; край хоризонта то повдига звездите с около 0,5°.|Atmospheric refraction is not included; near the horizon it lifts stars by about 0.5°.',
    src: 'fraden cp',
    formula: r'\sin h = \sin φ \sin δ + \cos φ \cos δ \cos H',
    tags: 'астрономия височина азимут небесна сфера кулминация',
    demos: [
      sc(
        '''
        φ|географска ширина|latitude|°|42.7|-89|89
        δ|деклинация на звездата|declination|°|20|-90|90
        H|часов ъгъл|hour angle|°|40|-180|180''',
        r'''
        a|височина|altitude|°|\arcsin(\sin φ \sin δ + \cos φ \cos δ \cos H)
        #Азимут|Azimuth|\tan A = \frac{-\cos δ \sin H}{\sin δ \cos φ - \cos δ \sin φ \cos H}|Квадрантът се избира по знаците на двете части.|The quadrant follows from the signs of both parts.
        A|азимут|azimuth|°|=
        h_m|височина при кулминация|altitude at culmination|°|\arcsin(\cos(φ - δ))
        ζ|разстояние до зенита|zenith distance|°|\frac{π}{2} - a''',
        fn: {
          'A': (v) => (atan2(-cos(v['δ']) * sin(v['H']), sin(v['δ']) * cos(v['φ']) - cos(v['δ']) * sin(v['φ']) * cos(v['H'])) + 2 * pi) % (2 * pi),
        },
        draw: (s) {
          const o = Offset(200, 176);
          const r = 92.0;
          // Север е вдясно-назад, изток – напред-вдясно.
          Offset at(double alt, double az) {
            final n = cos(alt) * cos(az), e = cos(alt) * sin(az), z = sin(alt);
            return o + Offset(n * .8 + e * .6, -z * .94 + (e * .8 - n * .6) * .34) * r;
          }

          double alt(double h) => asin((sin(s['φ']) * sin(s['δ']) + cos(s['φ']) * cos(s['δ']) * cos(h)).clamp(-1.0, 1.0));
          double az(double h) => atan2(-cos(s['δ']) * sin(h), sin(s['δ']) * cos(s['φ']) - cos(s['δ']) * sin(s['φ']) * cos(h));
          s.circle(o, r, C.line);
          s.poly([for (var i = 0; i <= 60; i++) at(0, i * pi / 30)], C.green.withValues(alpha: .15), close: true, fill: true);
          s.poly([for (var i = 0; i <= 60; i++) at(0, i * pi / 30)], C.green, close: true);
          s.poly([for (var i = 0; i <= 60; i++) at(s['a'], i * pi / 30)], C.orange, close: true, w: 1.6);
          s.poly([for (var i = 0; i <= 80; i++) at(alt(i * pi / 40), az(i * pi / 40))], C.blue, close: true, w: 1.4);
          s.arrow(o, at(s['φ'], 0), C.dim, label: tr('полюс', 'pole'));
          for (final (n, a) in [(tr('С', 'N'), 0.0), (tr('И', 'E'), pi / 2), (tr('Ю', 'S'), pi), (tr('З', 'W'), 3 * pi / 2)]) {
            s.text(n, at(0, a) - const Offset(0, 8), align: 0, bold: true);
          }
          s.line(o, at(s['a'], s['A']), C.yellow, 1, true);
          s.ball(at(s['a'], s['A']), 6, C.yellow);
          final h = s.t * .4;
          s.circle(at(alt(h), az(h)), 3, C.blue, fill: true);
          s.text(s.val('a'), const Offset(12, 10), c: C.orange, bold: true);
          s.text(s.val('A'), const Offset(130, 10), c: C.yellow);
          s.text(s.val('h_m'), const Offset(260, 10), c: C.blue);
          if (s['a'] < 0) s.text(tr('под хоризонта', 'below the horizon'), const Offset(12, 28), c: C.red);
        },
      ),
    ],
  ),
  en(
    'ad.phaseportrait',
    Cat.advanced,
    Level.university,
    'Фазов портрет|Phase portrait',
    'Всяка точка е състояние – ъгъл и скорост. Сепаратрисата отделя люлеенето от пълното превъртане.|Each point is a state – angle and speed. The separatrix divides swinging from full rotation.',
    'Махало без триене, твърд прът; енергията е спрямо най-ниската точка.|Frictionless pendulum on a rigid rod; energy measured from the lowest point.',
    src: 'strogatz:6',
    formula: r"θ'' = -\frac{g}{l} \sin θ",
    tags: 'сепаратриса неподвижни точки махало нелинейна динамика',
    demos: [
      sc(
        '''
        θ_0|начален ъгъл|initial angle|°|60|-180|180
        ω_0|начална скорост|initial angular speed|rad/s|0|-10|10
        l|дължина|length|m|1|0.1|5
        m|маса|mass|kg|1|0.1|10
        g|земно ускорение|gravitational acceleration|m/s²|9.81|1.6|25''',
        r'''
        E|енергия|energy|J|\frac{m l^2 ω_0^2}{2} + m g l (1 - \cos θ_0)
        E_s|енергия на сепаратрисата|separatrix energy|J|2 m g l
        k|отношение (> 1 – превърта се)|ratio (> 1 – rotates)||\frac{E}{E_s}
        ω_s|най-голяма скорост на сепаратрисата|largest speed on the separatrix|rad/s|2 \sqrt{\frac{g}{l}}''',
        draw: (s) {
          final w0 = s['ω_s'] / 2, pl = s.plot(const Rect.fromLTWH(150, 50, 236, 210), -pi, pi, -3.2, 3.2, x: 'θ', y: 'ω / ω₀');
          for (final e in [.08, .3, .65, 1.0, 1.4, 2.0]) {
            for (final g in [-1.0, 1.0]) {
              pl.fn((x) {
                final v = 4 * e - 2 * (1 - cos(x));
                return v < 0 ? double.nan : g * sqrt(v);
              }, e == 1 ? C.orange : C.grid);
            }
          }
          pl.fn((x) {
            final v = 4 * s['k'] - 2 * (1 - cos(x));
            return v < 0 ? double.nan : sqrt(v).clamp(0.0, 3.2);
          }, C.teal);
          pl.fn((x) {
            final v = 4 * s['k'] - 2 * (1 - cos(x));
            return v < 0 ? double.nan : -sqrt(v).clamp(0.0, 3.2);
          }, C.teal);
          final th = (s.y[0] + pi) % (2 * pi) - pi;
          pl.dot(th, (s.y[1] / w0).clamp(-3.2, 3.2), C.yellow);
          const o = Offset(70, 150);
          s.line(o, o + Offset(sin(s.y[0]), cos(s.y[0])) * 54, C.steel, 3);
          s.ball(o + Offset(sin(s.y[0]), cos(s.y[0])) * 54, 9, C.blue);
          s.circle(o, 3, C.line, fill: true);
          s.text(s.val('E'), const Offset(12, 10), c: C.yellow);
          s.text(s.val('E_s'), const Offset(140, 10), c: C.orange);
          s.text(s['k'] > 1 ? tr('превърта се', 'rotates') : tr('люлее се', 'swings'), const Offset(388, 10), align: 1, c: C.teal);
        },
        ode: OdeModel(
          (v) => [v['θ_0'], v['ω_0']],
          (v) =>
              (t, y) => [y[1], -v['g'] / v['l'] * sin(y[0])],
          .002,
        ),
      ),
    ],
  ),
  en(
    'ad.vanderpol',
    Cat.advanced,
    Level.university,
    'Осцилатор на Ван дер Пол|Van der Pol oscillator',
    'Малките трептения растат, а големите затихват. Каквото и да е началото, системата стига до едно и също трептене – граничен цикъл.|Small oscillations grow and large ones decay. Whatever the start, the system reaches the same oscillation – a limit cycle.',
    'Безразмерно уравнение, μ > 0.|Dimensionless equation, μ > 0.',
    src: 'strogatz:7',
    formula: r"x'' - μ (1 - x^2) x' + x = 0",
    tags: 'граничен цикъл самовъзбуждане сърце генератор',
    demos: [
      sc(
        '''
        μ|нелинейност|non-linearity||1.5|0.1|8
        x_0|начално x|initial x||0.2|-4|4
        v_0|начална скорост|initial speed||0|-4|4''',
        r'''
        #Граничен цикъл|Limit cycle|x'' = μ (1 - x^2) x' - x|Периодът и амплитудата се измерват от численото решение.|Period and amplitude are measured from the numerical solution.
        T|период|period||=
        A|амплитуда|amplitude||=
        T_1|оценка при малко μ|estimate for small μ||2 π (1 + \frac{μ^2}{16})
        T_2|оценка при голямо μ|estimate for large μ||(3 - 2 \ln 2) μ''',
        fn: {'T': (v) => _vdp(v['μ']).$1, 'A': (v) => _vdp(v['μ']).$2},
        rate: 2,
        draw: (s) {
          final mu = s['μ'];
          final path = memo('vdpp', [mu, s['x_0'], s['v_0']], () {
            var y = [s['x_0'], s['v_0']];
            final o = <(double, double)>[(y[0], y[1])];
            for (var i = 0; i < 4000; i++) {
              y = rk4((t, y) => [y[1], mu * (1 - y[0] * y[0]) * y[1] - y[0]], 0, y, .01);
              if (i % 4 == 0) o.add((y[0], y[1]));
            }
            return o;
          });
          final m = max(4.2, 1.6 * mu + 1.5), pl = s.plot(const Rect.fromLTWH(46, 50, 160, 210), -4.2, 4.2, -m, m, x: 'x', y: "x'");
          pl.pts([for (final p in path) (p.$1, p.$2.clamp(-m, m))], C.teal);
          pl.dot(s.y[0].clamp(-4.2, 4.2), s.y[1].clamp(-m, m), C.yellow);
          final p2 = s.plot(const Rect.fromLTWH(244, 50, 142, 210), 0, 40, -4.2, 4.2, x: 't', y: 'x');
          p2.pts([for (var i = 0; i < path.length; i++) (i * .04, path[i].$1)], C.orange);
          s.text(s.val('T'), const Offset(12, 10), c: C.yellow);
          s.text(s.val('A'), const Offset(150, 10), c: C.teal);
        },
        ode: OdeModel(
          (v) => [v['x_0'], v['v_0']],
          (v) =>
              (t, y) => [y[1], v['μ'] * (1 - y[0] * y[0]) * y[1] - y[0]],
          .002,
        ),
      ),
    ],
  ),
  en(
    'ad.fractal',
    Cat.advanced,
    Level.school,
    'Фрактална размерност|Fractal dimension',
    'Някои фигури изглеждат еднакво при всяко увеличение. Размерността им не е цяло число: повече от линия, по-малко от площ.|Some shapes look the same at every magnification. Their dimension is not a whole number: more than a line, less than an area.',
    'Самоподобие: N копия, намалени s пъти.|Self-similarity: N copies, each s times smaller.',
    limits: 'Броенето на клетки в крайна картина дава само приближение.|Box counting on a finite picture gives only an approximation.',
    src: 'strogatz:11',
    formula: r'D = \frac{\ln N}{\ln s}',
    tags: 'кох серпински броене на клетки самоподобие',
    demos: [
      sc(
        '''
        N|брой копия|number of copies||4|2|9|int
        s|намаление|reduction factor||3|2|5|int
        n|стъпка|step||4|0|6|int''',
        r'''
        D|размерност|dimension||\frac{\ln N}{\ln s}
        k|брой части на тази стъпка|pieces at this step||N^n
        L|обща дължина спрямо началната|total length relative to the start||(\frac{N}{s})^n
        #Броене на клетки|Box counting|D ≈ \frac{\lg N_2 - \lg N_1}{\lg s_2 - \lg s_1}|За кривата на Кох от картината, с клетки от 1/8 до 1/128.|For the Koch curve in the picture, boxes from 1/8 to 1/128.
        B|измерена за кривата на Кох|measured for the Koch curve||=''',
        fn: {'B': (_) => _boxes()},
        draw: (s) {
          final n = min(s['n'], (s.t * .8).floor() % (s['n'].round() + 2)).round();
          s.poly([for (final p in _koch(n)) Offset(20 + 220 * p.dx, 170 - 220 * p.dy)], C.teal, w: 1.4);
          final m = min(6, s['n']).round(), g = 1 << m;
          for (var i = 0; i < g; i++) {
            for (var j = 0; j < g; j++) {
              if (i & j == 0) s.rect(Rect.fromLTWH(264 + 120.0 * i / g, 214 - 120.0 * (j + 1) / g, 120 / g, 120 / g), C.orange, fill: true, round: 0);
            }
          }
          s.text(tr('крива на Кох: 4 копия, 3 пъти', 'Koch curve: 4 copies, 3 times'), const Offset(130, 196), align: 0, c: C.dim, size: 10);
          s.text(tr('Серпински: 3 копия, 2 пъти', 'Sierpinski: 3 copies, 2 times'), const Offset(324, 220), align: 0, c: C.dim, size: 10);
          s.text(s.val('D'), const Offset(12, 10), c: C.yellow, bold: true);
          s.text(s.val('L'), const Offset(130, 10), c: C.teal);
          s.text(s.val('B'), const Offset(260, 10), c: C.dim);
        },
      ),
    ],
  ),
  en(
    'ma.clt',
    Cat.advanced,
    Level.university,
    'Централна гранична теорема|Central limit theorem',
    'Сборът на много независими случайни величини почти винаги има формата на камбана – дори когато всяка от тях няма.|The sum of many independent random quantities almost always has a bell shape, even when each of them does not.',
    'Независими еднакво разпределени величини с крайна дисперсия. Пример: зарове.|Independent, identically distributed quantities with finite variance. Example: dice.',
    limits: 'Не важи за разпределения с безкрайна дисперсия (напр. на Коши).|It fails for distributions with infinite variance (e.g. Cauchy).',
    src: 'feyn cp',
    formula: r'σ_n = σ \sqrt{n}',
    tags: 'нормално разпределение гаус зарове сума вероятност',
    demos: [
      sc(
        '''
        n|брой зарове|number of dice||5|1|30|int''',
        r'''
        M|среден сбор|mean sum||\frac{7 n}{2}
        σ|стандартно отклонение|standard deviation||\sqrt{\frac{35 n}{12}}
        #Точна вероятност|Exact probability|p_n(s) = ∑ \frac{p_{n - 1}(s - k)}{6}|За k от 1 до 6.|For k from 1 to 6.
        P|точна вероятност за средния сбор|exact probability of the central sum||=
        G|по нормалното разпределение|from the normal distribution||\frac{1}{σ \sqrt{2 π}}''',
        fn: {'P': (v) => _dice(v['n'].round())[(3.5 * v['n']).floor()]},
        draw: (s) {
          final n = s['n'].round(), p = _dice(n), m = 3.5 * n, sg = s['σ'], pm = p.reduce(max) * 1.15;
          final a = max(n - .5, m - 4 * sg),
              b = min(6 * n + .5, m + 4 * sg),
              pl = s.plot(const Rect.fromLTWH(56, 60, 324, 200), a, b, 0, pm, x: tr('сбор', 'sum'), y: 'p');
          for (var k = n; k <= 6 * n; k++) {
            if (k < a || k > b) continue;
            s.rect(Rect.fromPoints(pl.at(k - .42, 0), pl.at(k + .42, p[k])), C.blue, fill: true, round: 0);
          }
          pl.fn((x) => min(pm, exp(-sq((x - m) / sg) / 2) / sg / sqrt(2 * pi)), C.orange);
          final i = (s.t * 1.2).floor();
          var sum = 0;
          for (var k = 0; k < n; k++) {
            final d = 1 + (rnd(i * 31 + k) * 6).floor().clamp(0, 5);
            sum += d;
            if (k < 10) {
              s.rect(Rect.fromLTWH(150 + 24.0 * k, 10, 20, 20), C.steel, round: 4);
              s.text('$d', Offset(160 + 24.0 * k, 12), align: 0, size: 12);
            }
          }
          if (sum >= a && sum <= b) pl.vline(sum.toDouble(), C.yellow);
          s.text(s.val('M'), const Offset(12, 10), c: C.yellow);
          s.text(s.val('σ'), const Offset(12, 28), c: C.orange);
        },
      ),
    ],
  ),
  en(
    'ma.leastsquares',
    Cat.advanced,
    Level.school,
    'Метод на най-малките квадрати|Least-squares method',
    'През измерените точки се прекарва правата, при която сумата от квадратите на отклоненията е най-малка.|Through the measured points one draws the line for which the sum of squared deviations is smallest.',
    'Грешките са само по y, независими и с еднаква големина; повече от две точки.|Errors only in y, independent and of equal size; more than two points.',
    src: 'cp up1:1',
    formula: r'∑ (y_i - a - b x_i)^2 = \v{min}',
    tags: 'линейна регресия наклон грешка обработка на данни опит',
    demos: [
      sc(
        '''
        b_0|истински наклон|true slope||2|-5|5
        a_0|истинско начало|true intercept||1|-10|10
        s|големина на случайната грешка|size of the random error||1|0.05|5
        n|брой измервания|number of measurements||10|3|50|int
        k|номер на серията|series number||1|1|50|int''',
        r'''
        #Наклон|Slope|b = \frac{∑ (x - m_x) (y - m_y)}{∑ (x - m_x)^2}|m_x и m_y са средните стойности.|m_x and m_y are the mean values.
        b|намерен наклон|fitted slope||=
        a|намерено начало|fitted intercept||=
        #Разсейване|Scatter|s_r^2 = \frac{∑ (y - a - b x)^2}{n - 2}
        s_r|остатъчно разсейване|residual scatter||=
        u|грешка на наклона|standard error of the slope||=
        z|отклонение от истинския в брой грешки|deviation from the true slope in errors||\frac{b - b_0}{u}''',
        fn: {
          for (final (i, k) in ['b', 'a', 's_r', 'u'].indexed) k: (v) => _fit(v)[i],
        },
        draw: (s) {
          final d = _data(s['a_0'], s['b_0'], s['s'], s['n'].round(), s['k'].round()), y = [for (final p in d) p.$2];
          final lo = min(y.reduce(min), s['a_0']) - 1, hi = max(y.reduce(max), s['a_0'] + 10 * s['b_0']) + 1;
          final pl = s.plot(const Rect.fromLTWH(56, 60, 324, 200), 0, 10.4, lo, hi, x: 'x', y: 'y');
          double f(double x) => (s['a'] + s['b'] * x).clamp(lo, hi);
          pl.fn((x) => (s['a_0'] + s['b_0'] * x).clamp(lo, hi), C.grid);
          final n = (s.t * 6).floor() % (d.length + 12);
          for (final (i, p) in d.indexed) {
            if (i > n) break;
            s.line(pl.at(p.$1, p.$2), pl.at(p.$1, f(p.$1)), C.red, 1);
            s.circle(pl.at(p.$1, p.$2), 3.4, C.yellow, fill: true);
          }
          pl.fn(f, C.teal);
          s.text('b = ${fmt(s['b'], 4)} ± ${fmt(s['u'], 2)}', const Offset(12, 10), c: C.teal, bold: true);
          s.text(s.val('a'), const Offset(210, 10), c: C.teal);
          s.text(s.val('z'), const Offset(310, 10), c: C.dim);
        },
      ),
    ],
  ),
  en(
    'ma.interpolation',
    Cat.advanced,
    Level.university,
    'Интерполация|Interpolation',
    'Как да предположим стойност между измерени точки: с отсечки или с гладка крива (кубичен сплайн).|How to estimate a value between measured points: with straight segments or with a smooth curve (cubic spline).',
    'Точките се смятат за точни; сплайнът е „естествен“ (нулева кривина в краищата).|The points are taken as exact; the spline is natural (zero curvature at the ends).',
    limits: 'Извън точките (екстраполация) резултатът не е гарантиран.|Outside the points (extrapolation) the result is not guaranteed.',
    src: 'cp',
    formula: r'y = y_1 + \frac{(x - x_1) (y_2 - y_1)}{x_2 - x_1}',
    tags: 'сплайн таблица гладка крива рунге',
    demos: [
      sc(
        '''
        n|брой точки|number of points||7|3|21|int
        x|търсено място|query position||0.2|-1|1''',
        r'''
        y|истинска стойност 1/(1 + 25x²)|true value 1/(1 + 25x²)||\frac{1}{1 + 25 x^2}
        L|линейна интерполация|linear interpolation||=
        S|кубичен сплайн|cubic spline||=
        δ_L|грешка на линейната|error of the linear||L - y
        δ_S|грешка на сплайна|error of the spline||S - y''',
        fn: {'L': (v) => _interp(v['n'].round(), v['x']).$1, 'S': (v) => _interp(v['n'].round(), v['x']).$2},
        draw: (s) {
          final n = s['n'].round(), pl = s.plot(const Rect.fromLTWH(56, 60, 324, 200), -1, 1, -.15, 1.1, x: 'x', y: 'y');
          pl.fn((x) => 1 / (1 + 25 * x * x), C.dim);
          pl.fn((x) => _interp(n, x).$1, C.orange);
          pl.fn((x) => _interp(n, x).$2, C.teal);
          for (var i = 0; i < n; i++) {
            final x = -1 + 2 * i / (n - 1);
            s.circle(pl.at(x, 1 / (1 + 25 * x * x)), 4, C.yellow, fill: true);
          }
          pl.vline(s['x'], C.yellow);
          final u = -1 + 2 * sweep01(s.t, 5);
          s.ball(pl.at(u, _interp(n, u).$2), 4, C.teal);
          s.text(s.val('L'), const Offset(12, 10), c: C.orange);
          s.text(s.val('S'), const Offset(130, 10), c: C.teal);
          s.text(s.val('y'), const Offset(250, 10), c: C.dim);
        },
      ),
    ],
  ),
  en(
    'ma.roots',
    Cat.advanced,
    Level.university,
    'Числено търсене на корен|Numerical root finding',
    'Делението на половина е сигурно, но бавно. Методът на Нютон удвоява верните цифри на всяка стъпка, ако започнем достатъчно близо.|Bisection is safe but slow. Newton’s method doubles the correct digits at every step if we start close enough.',
    'Нютон: f′ ≠ 0 и добро начало. Половинене: непрекъсната функция с различни знаци в краищата.|Newton: f′ ≠ 0 and a good start. Bisection: continuous function with opposite signs at the ends.',
    src: 'cp',
    formula: r"x_{n + 1} = x_n - \frac{f(x_n)}{f'(x_n)}",
    tags: 'нютон половинене бисекция сходимост уравнение',
    demos: [
      sc(
        '''
        q|уравнение x³ − 2x = q|equation x³ − 2x = q||5|0.5|30
        x_0|начало за Нютон|Newton start||4|1.2|4
        n|брой стъпки|number of steps||4|0|12|int''',
        r'''
        #Стъпка|Step|x_{n + 1} = x_n - \frac{x_n^3 - 2 x_n - q}{3 x_n^2 - 2}
        x_N|след n стъпки по Нютон|after n Newton steps||=
        x_B|след n половинения на [0; 4]|after n bisections of [0; 4]||=
        r|корен (70 половинения)|root (70 bisections)||=
        w|остатъчен интервал при половинене|remaining bisection interval||\frac{4}{2^n}''',
        fn: {'x_N': (v) => _newton(v['q'], v['x_0'], v['n'].round()), 'x_B': (v) => _bis(v['q'], v['n'].round()), 'r': (v) => _bis(v['q'], 70)},
        draw: (s) {
          final q = s['q'],
              hi = max(20.0, min(60, sq(s['x_0']) * s['x_0'] - 2 * s['x_0'] - q + 5)),
              pl = s.plot(const Rect.fromLTWH(56, 60, 324, 200), 0, 4.2, -q - 5, hi, x: 'x', y: 'f(x)');
          double f(double x) => x * x * x - 2 * x - q;
          pl.fn((x) => f(x) > hi ? double.nan : f(x), C.teal);
          final k = (s.t * .8).floor() % (s['n'].round() + 2);
          var x = s['x_0'];
          for (var i = 0; i < k; i++) {
            final z = _newton(q, x, 1);
            s.line(pl.at(x, 0), pl.at(x, min(hi, f(x))), C.dim, 1, true);
            s.line(pl.at(x, min(hi, f(x))), pl.at(z, 0), C.orange, 2);
            x = z;
          }
          s.circle(pl.at(x, 0), 5, C.yellow, fill: true);
          var a = 0.0, b = 4.0;
          for (var i = 0; i < k; i++) {
            final m = (a + b) / 2;
            f(m) > 0 ? b = m : a = m;
          }
          s.line(Offset(pl.at(a, 0).dx, 252), Offset(pl.at(b, 0).dx, 252), C.blue, 5);
          s.text(s.val('x_N'), const Offset(12, 10), c: C.orange);
          s.text(s.val('x_B'), const Offset(140, 10), c: C.blue);
          s.text(s.val('r'), const Offset(270, 10), c: C.green);
        },
      ),
    ],
  ),
  en(
    'ma.quadrature',
    Cat.advanced,
    Level.university,
    'Числено интегриране|Numerical integration',
    'Площта под крива се събира от тесни ленти. Параболите на Симпсън са много по-точни от трапеците при същия брой точки.|The area under a curve is added up from narrow strips. Simpson’s parabolas are far more accurate than trapezoids for the same points.',
    'Гладка функция; за Симпсън броят на интервалите е четен.|Smooth function; Simpson needs an even number of intervals.',
    src: 'cp',
    formula: r'S = \frac{w}{3} (y_0 + 4 y_1 + 2 y_2 + 4 y_3 + y_4)',
    tags: 'трапец симпсън площ интеграл грешка',
    demos: [
      sc(
        '''
        b|горна граница|upper limit||3|0.5|6
        m|двойки интервали|pairs of intervals||2|1|50|int''',
        r'''
        I|точна площ под sin x|exact area under sin x||1 - \cos b
        w|ширина на интервала|interval width||\frac{b}{2 m}
        T|по трапеците|trapezoids||=
        S|по Симпсън|Simpson||=
        δ_T|грешка на трапеците|trapezoid error||T - I|Намалява 4 пъти при двойно повече ленти.|Falls 4 times when the strips are doubled.
        δ_S|грешка на Симпсън|Simpson error||S - I|Намалява 16 пъти.|Falls 16 times.''',
        fn: {
          'T': (v) {
            final n = v['m'].round() * 2, h = v['b'] / n;
            return h * [for (var i = 0; i <= n; i++) sin(i * h) * (i == 0 || i == n ? .5 : 1)].reduce((a, b) => a + b);
          },
          'S': (v) => simpson(sin, 0, v['b'], v['m'].round() * 2),
        },
        draw: (s) {
          final b = s['b'],
              n = s['m'].round() * 2,
              h = b / n,
              pl = s.plot(const Rect.fromLTWH(56, 60, 324, 200), 0, b, -1.1, 1.1, x: 'x', y: 'sin x');
          final simp = s.t % 6 > 3, k = (s.t % 3 / 2 * n).ceil();
          for (var i = 0; i < min(n, k); i++) {
            final a = i * h;
            double g(double x) {
              if (!simp) return lerp(sin(a), sin(a + h), (x - a) / h);
              final c = (i ~/ 2 * 2 + 1) * h, u = (x - c) / h;
              return sin(c) + (sin(c + h) - sin(c - h)) / 2 * u + ((sin(c + h) + sin(c - h)) / 2 - sin(c)) * u * u;
            }

            pl.area(g, a, a + h, (simp ? C.teal : C.orange).withValues(alpha: .4));
            s.line(pl.at(a, 0), pl.at(a, sin(a)), C.dim, 1);
          }
          pl.fn(sin, C.yellow);
          s.text(
            simp ? tr('Симпсън', 'Simpson') : tr('трапеци', 'trapezoids'),
            const Offset(388, 28),
            align: 1,
            c: simp ? C.teal : C.orange,
            bold: true,
          );
          s.text(s.val('δ_T'), const Offset(12, 10), c: C.orange);
          s.text(s.val('δ_S'), const Offset(170, 10), c: C.teal);
          s.text(s.val('I'), const Offset(12, 28), c: C.yellow);
        },
      ),
    ],
  ),
  en(
    'ma.odesolvers',
    Cat.advanced,
    Level.university,
    'Числено решаване на диференциални уравнения|Numerical solution of differential equations',
    'Компютърът върви на малки стъпки по посоката, която уравнението сочи. По-умният метод (Рунге–Кута) гледа четири пъти във всяка стъпка.|A computer moves in small steps in the direction the equation points. The smarter method (Runge–Kutta) looks four times in every step.',
    'Пример x′ = −k·x. Ойлер: грешка от порядък h; RK4: h⁴.|Example x′ = −k·x. Euler: error of order h; RK4: h⁴.',
    limits: 'При твърде голяма стъпка (kh > 2) методът на Ойлер става неустойчив.|For too large a step (kh > 2) Euler’s method becomes unstable.',
    src: 'cp strogatz:2',
    formula: r'x_{n + 1} = x_n + w f(x_n)',
    tags: 'ойлер рунге кута стъпка устойчивост симулация',
    demos: [
      sc(
        '''
        k|скорост на затихване|decay rate|1/s|1|0.1|5
        T|крайно време|final time|s|4|1|10
        n|брой стъпки|number of steps||8|3|100|int''',
        r'''
        w|стъпка|step|s|\frac{T}{n}
        z|произведение kw (Ойлер е устойчив до 2)|product kw (Euler stable up to 2)||k w
        x|точно|exact||\e{-k T}
        x_E|по Ойлер|Euler||(1 - z)^n
        x_R|по Рунге–Кута|Runge–Kutta||(1 - z + \frac{z^2}{2} - \frac{z^3}{6} + \frac{z^4}{24})^n
        δ_E|грешка на Ойлер|Euler error||x_E - x
        δ_R|грешка на Рунге–Кута|Runge–Kutta error||x_R - x''',
        draw: (s) {
          final n = s['n'].round(), z = s['z'], pl = s.plot(const Rect.fromLTWH(56, 60, 324, 200), 0, s['T'], -1.1, 1.15, x: 't, s', y: 'x');
          pl.fn((t) => exp(-s['k'] * t), C.dim);
          final k = min(n, (s.t * 4).floor() % (n + 8)).round();
          var a = 1.0, b = 1.0;
          final e = [(0.0, 1.0)], r = [(0.0, 1.0)];
          for (var i = 1; i <= k; i++) {
            a *= 1 - z;
            b *= 1 - z + z * z / 2 - z * z * z / 6 + z * z * z * z / 24;
            e.add((i * s['w'], a.clamp(-1.1, 1.15)));
            r.add((i * s['w'], b.clamp(-1.1, 1.15)));
          }
          pl.pts(e, C.orange);
          pl.pts(r, C.teal);
          if (n <= 40) {
            for (final (l, c) in [(e, C.orange), (r, C.teal)]) {
              for (final p in l) {
                s.circle(pl.at(p.$1, p.$2), 3, c, fill: true);
              }
            }
          }
          s.text(s.val('δ_E'), const Offset(12, 10), c: C.orange);
          s.text(s.val('δ_R'), const Offset(170, 10), c: C.teal);
          s.text(z > 2 ? tr('Ойлер е неустойчив', 'Euler is unstable') : s.val('z'), const Offset(12, 28), c: z > 2 ? C.red : C.dim);
        },
      ),
    ],
  ),
  en(
    'ma.roundoff',
    Cat.advanced,
    Level.university,
    'Грешки от закръгляване|Round-off errors',
    'Компютърът пази около 16 цифри. Когато извадим две почти равни числа, верните цифри изчезват. Често помага друг запис на формулата.|A computer keeps about 16 digits. Subtracting two nearly equal numbers destroys the correct ones. Rewriting the formula often helps.',
    'Числа с двойна точност (IEEE 754). Пример: (1 − cos x)/x² → ½.|Double-precision numbers (IEEE 754). Example: (1 − cos x)/x² → ½.',
    limits:
        'Машинната точност ε е относителна – тя не е постоянна абсолютна грешка.|Machine epsilon is relative – it is not a constant absolute error.',
    src: 'cp',
    formula: r'1 - \cos x = 2 \sin^2 \frac{x}{2}',
    tags: 'двойна точност epsilon съкращаване плаваща запетая',
    demos: [
      sc(
        '''
        x|аргумент|argument||1e-8|1e-9|1|log''',
        r'''
        ε|машинна точност 2⁻⁵²|machine epsilon 2⁻⁵²||2^{-52}
        a|направо (1 − cos x)/x²|directly (1 − cos x)/x²||=
        b|преобразувано 2sin²(x/2)/x²|rewritten 2sin²(x/2)/x²||=
        #Точна стойност|Exact value|\frac{1}{2} - \frac{x^2}{24} + \frac{x^4}{720}|Ред за малки x.|Series for small x.
        δ|загубена точност|lost accuracy||\frac{a}{b} - 1
        s|0,1 + 0,2 − 0,3 в компютъра|0.1 + 0.2 − 0.3 on a computer||=''',
        fn: {'a': (v) => (1 - cos(v['x'])) / v['x'] / v['x'], 'b': (v) => 2 * sq(sin(v['x'] / 2)) / v['x'] / v['x'], 's': (_) => .1 + .2 - .3},
        draw: (s) {
          final pl = s.plot(const Rect.fromLTWH(56, 60, 324, 200), -9, 0, -.05, 1.05, x: 'lg x', y: '(1 − cos x) / x²');
          pl.fn(
            (l) {
              final x = pow(10, l).toDouble();
              return min(1.05, (1 - cos(x)) / x / x);
            },
            C.orange,
            n: 900,
          );
          pl.fn((l) {
            final x = pow(10, l).toDouble();
            return 2 * sq(sin(x / 2)) / x / x;
          }, C.teal);
          pl.vline(-9 + 9 * sweep01(s.t, 8), C.dim);
          pl.dot(log(s['x']) / ln10, min(1.05, s['a']), C.yellow);
          s.text(s.val('a'), const Offset(12, 10), c: C.orange);
          s.text(s.val('b'), const Offset(150, 10), c: C.teal);
          s.text(s.val('s'), const Offset(12, 28), c: C.dim);
        },
      ),
    ],
  ),
];

double sweep01(double t, double period) => clamp01(t % (period + 1) / period);

const _magic = [0, 2, 8, 20, 28, 50, 82, 126];

/// (номер, l, 2j) по реда на запълване.
const _levels = [
  (1, 0, 1), (1, 1, 3), (1, 1, 1), (1, 2, 5), (2, 0, 1), (1, 2, 3), (1, 3, 7), (2, 1, 3), (1, 3, 5), (2, 1, 1), (1, 4, 9), //
  (1, 4, 7), (2, 2, 5), (2, 2, 3), (3, 0, 1), (1, 5, 11), (1, 5, 9), (2, 3, 7), (2, 3, 5), (3, 1, 3), (3, 1, 1), (1, 6, 13),
];

(int, int, int) _shell(int n) {
  for (final e in _levels) {
    n -= e.$3 + 1;
    if (n <= 0) return e;
  }
  return _levels.last;
}

/// Нива на слоя N = 2 в единици ħω₀: (енергия, 2Ω), подредени.
List<(double, int)> _nil(double d, double k) {
  // Базис |lΛΣ⟩; z² = nz + ½ вътре в слоя.
  double e(double nz, double ls) => 3.5 + d * (2 / 3 - nz) - k * ls;
  final c = sqrt(10) * 2 / (3 * sqrt(5));
  final a = _eig3([
    [e(7 / 6 - .5, 0), d * c, 0],
    [d * c, e(11 / 6 - .5, 0), -k * sqrt(6)],
    [0, -k * sqrt(6), e(1, -1)],
  ]);
  final p = e(1, 1), q = e(0, -2), m = (p + q) / 2, r = sqrt(sq((p - q) / 2) + sq(2 * k));
  return [for (final x in a) (x, 1), (m - r, 3), (m + r, 3), (e(0, 2), 5)]..sort((a, b) => a.$1.compareTo(b.$1));
}

/// Собствени стойности на симетрична 3×3 матрица (Якоби).
List<double> _eig3(List<List<double>> m) {
  for (var it = 0; it < 30; it++) {
    for (final (p, q) in [(0, 1), (0, 2), (1, 2)]) {
      if (m[p][q].abs() < 1e-15) continue;
      final f = .5 * atan2(2 * m[p][q], m[q][q] - m[p][p]), c = cos(f), s = sin(f);
      for (var i = 0; i < 3; i++) {
        final a = m[i][p], b = m[i][q];
        m[i][p] = c * a - s * b;
        m[i][q] = s * a + c * b;
      }
      for (var i = 0; i < 3; i++) {
        final a = m[p][i], b = m[q][i];
        m[p][i] = c * a - s * b;
        m[q][i] = s * a + c * b;
      }
    }
  }
  return [m[0][0], m[1][1], m[2][2]]..sort();
}

/// Лейн–Емдън: (ρ₀/ρ̄, коефициент на p₀, профил θ).
(double, double, List<double>) _lane(double n) => memo('lane', [n], () {
  const h = 5e-4;
  List<double> f(double x, List<double> y) => [y[1], x < 1e-9 ? -1 / 3 : -pow(max(0, y[0]), n).toDouble() - 2 * y[1] / x];
  var y = [1.0, 0.0], x = 0.0;
  final p = [1.0];
  while (true) {
    final z = rk4(f, x, y, h);
    if (z[0] <= 0) break;
    y = z;
    x += h;
    p.add(y[0]);
  }
  final x1 = x - y[0] / y[1], d1 = -y[1] * sq(x / x1);
  return (x1 / (3 * d1), 1 / (4 * pi * (n + 1) * d1 * d1), p);
});

/// Период и амплитуда на граничния цикъл.
(double, double) _vdp(double mu) => memo('vdpc', [mu], () {
  var y = [2.0, 0.0], t = 0.0, a = 0.0;
  final h = .002, z = <double>[];
  List<double> f(double t, List<double> y) => [y[1], mu * (1 - y[0] * y[0]) * y[1] - y[0]];
  final settle = 30 + 10 / mu;
  while (z.length < 3) {
    final n = rk4(f, t, y, h);
    if (t > settle) {
      if (y[0] < 0 && n[0] >= 0) z.add(t + h * y[0] / (y[0] - n[0]));
      a = max(a, n[0]);
    }
    y = n;
    t += h;
  }
  return ((z[2] - z[0]) / 2, a);
});

List<Offset> _koch(int n) {
  var p = [Offset.zero, const Offset(1, 0)];
  for (var i = 0; i < n; i++) {
    final o = [p.first];
    for (var k = 1; k < p.length; k++) {
      final a = p[k - 1], d = (p[k] - a) / 3;
      o.addAll([a + d, a + d + Offset(d.dx * .5 - d.dy * sqrt(3) / 2, d.dx * sqrt(3) / 2 + d.dy * .5), a + d * 2, p[k]]);
    }
    p = o;
  }
  return p;
}

double _boxes() => memo('kochbox', const [], () {
  final p = _koch(8), xs = <double>[], ys = <double>[];
  for (var k = 3; k <= 7; k++) {
    final g = 1 << k, set = <int>{};
    for (final q in p) {
      set.add((q.dx * g + 1e-9).floor() * 4096 + (q.dy * g + 1e-9).floor());
    }
    xs.add(k * log(2));
    ys.add(log(set.length));
  }
  return _slope(xs, ys);
});

double _slope(List<double> x, List<double> y) {
  final n = x.length, mx = x.reduce((a, b) => a + b) / n, my = y.reduce((a, b) => a + b) / n;
  var a = 0.0, b = 0.0;
  for (var i = 0; i < n; i++) {
    a += (x[i] - mx) * (y[i] - my);
    b += sq(x[i] - mx);
  }
  return a / b;
}

List<double> _dice(int n) => memo('dice', [n.toDouble()], () {
  var p = [1.0];
  for (var i = 0; i < n; i++) {
    final q = List.filled(p.length + 6, 0.0);
    for (var j = 0; j < p.length; j++) {
      for (var k = 1; k <= 6; k++) {
        q[j + k] += p[j] / 6;
      }
    }
    p = q;
  }
  return p;
});

/// Възпроизводима серия от измервания с нормална грешка.
List<(double, double)> _data(double a, double b, double s, int n, int k) {
  var r = (k * 48271 + 12345) % 2147483647;
  double u() => (r = r * 48271 % 2147483647) / 2147483647;
  return [
    for (var i = 0; i < n; i++)
      () {
        final x = 10 * (i + 1) / n, g = sqrt(-2 * log(u())) * cos(2 * pi * u());
        return (x, a + b * x + s * g);
      }(),
  ];
}

List<double> _fit(Vals v) {
  final d = _data(v['a_0'], v['b_0'], v['s'], v['n'].round(), v['k'].round()), n = d.length;
  final x = [for (final p in d) p.$1], y = [for (final p in d) p.$2], mx = x.reduce((a, b) => a + b) / n, my = y.reduce((a, b) => a + b) / n;
  final b = _slope(x, y), a = my - b * mx;
  var r = 0.0, xx = 0.0;
  for (var i = 0; i < n; i++) {
    r += sq(y[i] - a - b * x[i]);
    xx += sq(x[i] - mx);
  }
  final sr = sqrt(r / (n - 2));
  return [b, a, sr, sr / sqrt(xx)];
}

/// (линейна, естествен кубичен сплайн) за 1/(1+25x²) в n равни точки.
(double, double) _interp(int n, double x) {
  final h = 2 / (n - 1);
  final (y, m) = memo('spline', [n.toDouble()], () {
    final y = [for (var i = 0; i < n; i++) 1 / (1 + 25 * sq(-1 + i * h))];
    final c = List.filled(n, 0.0), d = List.filled(n, 0.0), m = List.filled(n, 0.0);
    for (var i = 1; i < n - 1; i++) {
      final w = 4 - c[i - 1];
      c[i] = 1 / w;
      d[i] = (6 * (y[i + 1] - 2 * y[i] + y[i - 1]) / h / h - d[i - 1]) / w;
    }
    for (var i = n - 2; i > 0; i--) {
      m[i] = d[i] - c[i] * m[i + 1];
    }
    return (y, m);
  });
  final i = ((x + 1) / h).floor().clamp(0, n - 2), b = (x + 1) / h - i, a = 1 - b;
  final l = a * y[i] + b * y[i + 1];
  return (l, l + ((a * a * a - a) * m[i] + (b * b * b - b) * m[i + 1]) * h * h / 6);
}

double _newton(double q, double x, int n) {
  for (var i = 0; i < n; i++) {
    x -= (x * x * x - 2 * x - q) / (3 * x * x - 2);
  }
  return x;
}

double _bis(double q, int n) {
  var a = 0.0, b = 4.0;
  for (var i = 0; i < n; i++) {
    final m = (a + b) / 2;
    m * m * m - 2 * m - q > 0 ? b = m : a = m;
  }
  return (a + b) / 2;
}
