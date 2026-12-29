import 'dsl.dart';

const _g = K.g;
const _incomp = Tx('Несвиваем флуид в покой или стационарно движение.', 'Incompressible fluid at rest or in steady flow.');
PSpec _rho([double d = 1000]) => p('ρ', 'плътност на флуида', 'fluid density', 'kg/m³', d, .5, 14000, log: true);

void _water(Pen s, Rect r, [Color c = C.blue]) {
  s.rect(r, c.withValues(alpha: .28), fill: true);
  s.poly([for (var i = 0; i <= 40; i++) Offset(r.left + r.width * i / 40, r.top + 1.6 * sin(i * .7 + s.t * 2.4))], c, w: 1.8);
}

final fluids = <Entry>[
  Entry(
    'fl.pascal',
    Cat.fluids,
    Level.basic,
    const Tx('Закон на Паскал', 'Pascal’s law'),
    const Tx(
      'Налягането върху затворен флуид се предава еднакво във всички посоки. Така хидравличната преса умножава силата.',
      'Pressure applied to an enclosed fluid is transmitted equally in all directions. This lets a hydraulic press multiply force.',
    ),
    formula: r'\frac{F_1}{S_1} = \frac{F_2}{S_2}',
    tags: 'хидравлична преса hydraulic press',
    src: ['up1:14'],
    cond: _incomp,
    uses: const Tx('Крикове, спирачки, багери.', 'Jacks, brakes, excavators.'),
    demos: [
      SceneDemo(
        [
          p('F_1', 'сила върху малкото бутало', 'force on the small piston', 'N', 100, 10, 1000),
          p('d_1', 'диаметър на малкото бутало', 'small piston diameter', 'cm', 4, 1, 8, scale: .01),
          p('d_2', 'диаметър на голямото бутало', 'large piston diameter', 'cm', 20, 9, 30, scale: .01),
          p('h_1', 'ход на малкото бутало', 'small piston travel', 'cm', 30, 5, 40, scale: .01),
        ],
        [
          o('S_1', 'площ 1', 'area 1', 'm²', (v) => pi * sq(v['d_1']) / 4),
          o('S_2', 'площ 2', 'area 2', 'm²', (v) => pi * sq(v['d_2']) / 4),
          o('p', 'налягане', 'pressure', 'Pa', (v) => v['F_1'] / v['S_1']),
          o('F_2', 'сила върху голямото бутало', 'force on the large piston', 'N', (v) => v['p'] * v['S_2']),
          o('h_2', 'ход на голямото бутало', 'large piston travel', 'm', (v) => v['h_1'] * v['S_1'] / v['S_2']),
        ],
        (v) => [
          st('Площ на малкото бутало', 'Small piston area', r'S_1 = \frac{π d_1^2}{4}'),
          st('Площ на голямото бутало', 'Large piston area', r'S_2 = \frac{π d_2^2}{4}'),
          st('Налягане във флуида', 'Fluid pressure', r'p = \frac{F_1}{S_1}'),
          st('Сила върху голямото бутало', 'Force on the large piston', r'F_2 = p S_2'),
          st(
            'Ход на голямото бутало',
            'Large piston travel',
            r'h_2 = h_1 \frac{S_1}{S_2}',
            'Печелим в сила, губим в път: работата е същата.',
            'Force is gained, distance is lost: the work is the same.',
          ),
        ],
        (s) {
          final f = (1 - cos(s.t * .9)) / 2,
              w1 = 10 + s['d_1'] * 500,
              w2 = 10 + s['d_2'] * 500,
              y1 = 90 + f * s['h_1'] * 160,
              y2 = 150 - f * s['h_2'] * 160;
          final a0 = 60.0, b0 = 340 - w2;
          s.rect(Rect.fromLTRB(a0, 220, 340, 250), C.blue.withValues(alpha: .3), fill: true);
          s.rect(Rect.fromLTRB(a0, y1, a0 + w1, 221), C.blue.withValues(alpha: .3), fill: true);
          s.rect(Rect.fromLTRB(b0, y2, 340, 221), C.blue.withValues(alpha: .3), fill: true);
          s.poly([Offset(a0, 60), Offset(a0, 250), const Offset(340, 250), const Offset(340, 90)], C.line, w: 2.5);
          s.poly([Offset(a0 + w1, 60), Offset(a0 + w1, 220), Offset(b0, 220), Offset(b0, 90)], C.line, w: 2.5);
          s.block(Rect.fromLTRB(a0 + 1, y1 - 10, a0 + w1 - 1, y1), C.orange);
          s.block(Rect.fromLTRB(b0 + 1, y2 - 12, 339, y2), C.orange);
          s.vec(Offset(a0 + w1 / 2, y1 - 50), 0, 38, C.red, label: null);
          s.text('F₁', Offset(a0 + w1 / 2 + 8, y1 - 44), c: C.red, bold: true);
          s.vec(Offset(b0 + w2 / 2, y2 - 14), 0, -60, C.yellow, label: 'F₂', w: 5);
          for (var i = 0; i < 9; i++) {
            final o0 = Offset(a0 + 14 + i * 30.0, 236), r = 5 + 2 * sin(s.t * 4 + i);
            for (var k = 0; k < 4; k++) {
              s.arrow(o0, o0 + Offset(cos(k * pi / 2), sin(k * pi / 2)) * r * 1.4, C.teal, w: 1);
            }
          }
          s.text(s.val('p'), const Offset(200, 276), align: 0, c: C.teal, bold: true);
          s.text(s.val('F_2'), const Offset(12, 20), c: C.yellow, bold: true, size: 14);
        },
      ),
    ],
  ),
  Entry(
    'fl.archimedes',
    Cat.fluids,
    Level.basic,
    const Tx('Закон на Архимед', 'Archimedes’ principle'),
    const Tx(
      'На потопено тяло действа изтласкваща сила, равна на теглото на изместения флуид.',
      'A submerged body feels an upward force equal to the weight of the displaced fluid.',
    ),
    formula: r'F_A = ρ g V',
    tags: 'плаване потъване buoyancy floating',
    src: ['up1:14'],
    cond: _incomp,
    demos: [
      SceneDemo(
        [
          _rho(),
          p('ρ_b', 'плътност на тялото', 'body density', 'kg/m³', 600, 50, 12000, log: true),
          p('V', 'обем на тялото', 'body volume', 'L', 10, 1, 50, scale: 1e-3),
        ],
        [
          o('G_t', 'тегло', 'weight', 'N', (v) => v['ρ_b'] * _g * v['V']),
          o('F_m', 'сила при пълно потапяне', 'force when fully submerged', 'N', (v) => v['ρ'] * _g * v['V']),
          o('k', 'потопена част', 'submerged fraction', '', (v) => min(1, v['ρ_b'] / v['ρ'])),
          o('F_A', 'изтласкваща сила в равновесие', 'buoyant force at rest', 'N', (v) => v['ρ'] * _g * v['V'] * v['k']),
        ],
        (v) => [
          st('Тегло на тялото', 'Body weight', r'G_t = ρ_b g V'),
          st('Архимедова сила при пълно потапяне', 'Buoyancy when fully submerged', r'F_m = ρ g V'),
          if (v['ρ_b'] < v['ρ'])
            st('Тялото плава: потопена част', 'The body floats: submerged fraction', r'k = \frac{ρ_b}{ρ}')
          else
            law('Тялото потъва', 'The body sinks', r'G_t ≥ F_m'),
          st('Действаща Архимедова сила', 'Acting buoyant force', r'F_A = ρ g V k'),
        ],
        (s) {
          _water(s, const Rect.fromLTRB(60, 110, 340, 260));
          s.poly([const Offset(60, 60), const Offset(60, 260), const Offset(340, 260), const Offset(340, 60)], C.line, w: 2.5);
          final a = 44 + 40 * pow(s['V'] / .05, 1 / 3).toDouble(), float_ = s['ρ_b'] < s['ρ'];
          final yEq = float_ ? 110 + a * s['k'] : 260.0,
              y = lerp(105, yEq, 1 - exp(-cyc(s.t, 8) * .9) * (float_ ? cos(cyc(s.t, 8) * 3) : 1)),
              b = min(y, 260);
          s.block(Rect.fromLTRB(200 - a / 2, b - a, 200 + a / 2, b), C.orange, fmt(s['ρ_b'], 3));
          final k = 60 / max(s['G_t'], s['F_m']), sub = clamp01((b - 110) / a);
          s.vec(Offset(200 - 8, b - a / 2), 0, s['G_t'] * k + 6, C.red, label: 'G');
          if (sub > 0) s.vec(Offset(200 + 8, b - a / 2), 0, -s['F_m'] * sub * k - 6, C.teal, label: 'F_A');
          s.text('F_A = ${fq(s['F_m'] * sub, 'N', 3)}', const Offset(12, 20), c: C.teal, bold: true, size: 13);
          s.text(s.val('G_t', 'G'), const Offset(12, 40), c: C.red, bold: true);
          s.text(float_ ? tr('плава', 'floats') : tr('потъва', 'sinks'), const Offset(388, 20), align: 1, c: C.yellow, bold: true, size: 13);
        },
      ),
    ],
  ),
  Entry(
    'fl.hydrostatic',
    Cat.fluids,
    Level.basic,
    const Tx('Хидростатично налягане', 'Hydrostatic pressure'),
    const Tx(
      'Налягането в течност расте линейно с дълбочината и не зависи от формата на съда.',
      'Pressure in a liquid grows linearly with depth and does not depend on the vessel’s shape.',
    ),
    formula: r'p = p_0 + ρ g h',
    tags: 'дълбочина depth',
    src: ['up1:14'],
    cond: _incomp,
    demos: [
      SceneDemo(
        [
          _rho(),
          p('h', 'дълбочина', 'depth', 'm', 6, 0, 10),
          p('p_0', 'налягане на повърхността', 'surface pressure', 'kPa', 101.325, 0, 200, scale: 1e3),
        ],
        [
          o('p_h', 'налягане на стълба', 'column pressure', 'Pa', (v) => v['ρ'] * _g * v['h']),
          o('p', 'пълно налягане', 'total pressure', 'Pa', (v) => v['p_0'] + v['p_h']),
        ],
        (v) => [
          st('Налягане на течния стълб', 'Pressure of the liquid column', r'p_h = ρ g h'),
          st(
            'Пълно налягане',
            'Total pressure',
            r'p = p_0 + p_h',
            'На едно и също ниво налягането е еднакво във всички свързани съдове.',
            'At the same level the pressure is equal in all connected vessels.',
          ),
        ],
        (s) {
          final y = 80 + s['h'] * 16;
          void vessel(List<Offset> q) {
            s.poly(q, C.blue.withValues(alpha: .28), fill: true, close: true);
            s.poly(q, C.line, w: 2);
          }

          vessel([const Offset(20, 80), const Offset(20, 245), const Offset(80, 245), const Offset(80, 80)]);
          vessel([const Offset(100, 80), const Offset(135, 245), const Offset(175, 245), const Offset(210, 80)]);
          vessel([const Offset(240, 80), const Offset(225, 245), const Offset(280, 245), const Offset(265, 80)]);
          for (final x in [50.0, 155.0, 252.0]) {
            for (var k = 0; k < 6; k++) {
              final a = k * pi / 3 + .3, l = 8 + 14 * clamp01(s['p'] / 3e5);
              s.arrow(Offset(x, y) + Offset(cos(a), sin(a)) * (l + 5), Offset(x, y) + Offset(cos(a), sin(a)) * 5, C.yellow, w: 1.6);
            }
            s.circle(Offset(x, y), 3, C.text, fill: true);
          }
          s.line(Offset(14, y), Offset(285, y), C.dim, 1, true);
          s.dim(const Offset(12, 80), Offset(12, max(y, 81)), 'h');
          final pl = s.plot(const Rect.fromLTWH(310, 80, 75, 165), 0, (s['p_0'] + s['ρ'] * _g * 10) / 1e3 + 1, 10, 0, x: 'p, kPa', y: 'h, m');
          pl.pts([(s['p_0'] / 1e3, 0), ((s['p_0'] + s['ρ'] * _g * 10) / 1e3, 10)], C.teal);
          pl.dot(s['p'] / 1e3, s['h'], C.yellow);
          s.text(s.val('p'), const Offset(200, 28), align: 0, c: C.yellow, bold: true, size: 14);
        },
      ),
    ],
  ),
  Entry(
    'fl.atmosphere',
    Cat.fluids,
    Level.school,
    const Tx('Атмосферно налягане', 'Atmospheric pressure'),
    const Tx(
      'Въздухът тежи и създава налягане, което намалява почти експоненциално с височината.',
      'Air has weight and creates a pressure that falls almost exponentially with height.',
    ),
    formula: r'p = p_0 \e{-\frac{h}{H}}',
    tags: 'барометър торичели barometer altitude',
    src: ['usstd', 'up1:14'],
    cond: const Tx('Изотермна атмосфера.', 'Isothermal atmosphere.'),
    limits: const Tx(
      'Реалната температура се мени с височината; над ~10 km отклонението расте.',
      'The real temperature varies with height; the deviation grows above ~10 km.',
    ),
    demos: [
      SceneDemo(
        [
          p('h', 'надморска височина', 'altitude', 'km', 2, 0, 12, scale: 1e3),
          p('T', 'температура', 'temperature', 'K', 288, 220, 310),
          p('p_0', 'налягане на морското ниво', 'sea-level pressure', 'kPa', 101.325, 95, 105, scale: 1e3),
        ],
        [
          o('H', 'скална височина', 'scale height', 'm', (v) => K.r * v['T'] / (.0289644 * _g)),
          o('p', 'налягане', 'pressure', 'Pa', (v) => v['p_0'] * exp(-v['h'] / v['H'])),
          o('h_Hg', 'живачен стълб', 'mercury column', 'm', (v) => v['p'] / (13595.1 * _g)),
        ],
        (v) => [
          CalcStep(const Tx('Скална височина', 'Scale height'), formula: r'H = \frac{R T}{M g}', vars: const {'M': .0289644}, unit: 'm'),
          st('Барометрична формула', 'Barometric formula', r'p = p_0 \e{-\frac{h}{H}}'),
          CalcStep(
            const Tx('Височина на живачния стълб', 'Mercury column height'),
            formula: r'h_{Hg} = \frac{p}{ρ_{Hg} g}',
            vars: const {'ρ_Hg': 13595.1},
            unit: 'm',
            note: const Tx('На морското ниво – около 760 mm.', 'About 760 mm at sea level.'),
          ),
        ],
        (s) {
          for (var i = 0; i < 150 * s.q.particles.clamp(.4, 1); i++) {
            final h = -log(rnd(i, 1) + 1e-6) * 8.4;
            if (h < 12.5) {
              s.circle(Offset((rnd(i) * 170 + 6 * sin(s.t * 2 + i)) % 170 + 10, 250 - h * 18), 1.8, C.blue.withValues(alpha: .8), fill: true);
            }
          }
          s.poly(
            [const Offset(10, 258), const Offset(60, 200), const Offset(90, 225), const Offset(130, 170), const Offset(180, 258)],
            C.steel.withValues(alpha: .5),
            fill: true,
            close: true,
          );
          final y = 250 - s['h'] / 1e3 * 18;
          s.line(Offset(10, y), Offset(180, y), C.yellow, 1.5, true);
          s.circle(Offset(130, y), 4, C.yellow, fill: true);
          final hg = s['h_Hg'] * 200;
          s.rect(const Rect.fromLTRB(214, 60, 226, 236), C.line, w: 1.5);
          s.rect(const Rect.fromLTRB(200, 225, 250, 250), C.line, w: 1.5);
          s.rect(const Rect.fromLTRB(201, 236, 249, 249), C.steel, fill: true);
          s.rect(Rect.fromLTRB(215, 236 - hg, 225, 237), C.steel, fill: true);
          s.text('${fmt(s['h_Hg'] * 1e3, 3)} mm Hg', const Offset(220, 264), align: 0, size: 10);
          final pl = s.plot(const Rect.fromLTWH(275, 60, 108, 176), 0, 110, 0, 12, x: 'p, kPa', y: 'h, km');
          pl.pts([for (var i = 0; i <= 40; i++) (s['p_0'] / 1e3 * exp(-i * 300 / s['H']), i * .3)], C.teal);
          pl.dot(s['p'] / 1e3, s['h'] / 1e3, C.yellow);
          s.text(s.val('p'), const Offset(200, 24), align: 0, c: C.yellow, bold: true, size: 14);
        },
      ),
    ],
  ),
  Entry(
    'fl.continuity',
    Cat.fluids,
    Level.school,
    const Tx('Уравнение на непрекъснатостта', 'Continuity equation'),
    const Tx(
      'В тясната част на тръбата флуидът се движи по-бързо, защото дебитът е еднакъв навсякъде.',
      'In a narrow section the fluid moves faster because the flow rate is the same everywhere.',
    ),
    formula: r'S_1 v_1 = S_2 v_2',
    tags: 'дебит flow rate',
    src: ['up1:14'],
    cond: _incomp,
    demos: [
      SceneDemo(
        _pipeP,
        _pipeO,
        (v) => [
          st('Площ на широката част', 'Wide area', r'S_1 = \frac{π d_1^2}{4}'),
          st('Дебит', 'Flow rate', r'Q = S_1 v_1'),
          st('Площ на тясната част', 'Narrow area', r'S_2 = \frac{π d_2^2}{4}'),
          st('Скорост в тясната част', 'Speed in the narrow part', r'v_2 = \frac{Q}{S_2}'),
        ],
        (s) => _pipe(s, false),
      ),
    ],
  ),
  Entry(
    'fl.bernoulli',
    Cat.fluids,
    Level.school,
    const Tx('Закон на Бернули', 'Bernoulli’s principle'),
    const Tx(
      'По една токова линия сумата от статичното, динамичното и височинното налягане е постоянна. Където скоростта е по-голяма, налягането е по-малко.',
      'Along a streamline the sum of static, dynamic and elevation pressure is constant. Where the speed is higher, the pressure is lower.',
    ),
    formula: r'p + \frac{ρ v^2}{2} + ρ g h = \t{const}',
    tags: 'вентури venturi pressure',
    src: ['up1:14'],
    cond: const Tx(
      'Идеален несвиваем флуид, стационарно ламинарно течение, хоризонтална тръба.',
      'Ideal incompressible fluid, steady laminar flow, horizontal pipe.',
    ),
    limits: const Tx(
      'Вискозните загуби са пренебрегнати. Отрицателно изчислено налягане би означавало кавитация.',
      'Viscous losses are neglected. A negative computed pressure would mean cavitation.',
    ),
    demos: [
      SceneDemo(
        [..._pipeP, p('p_1', 'налягане в широката част', 'pressure in the wide part', 'kPa', 150, 100, 400, scale: 1e3), _rho()],
        [
          ..._pipeO,
          o('p_2', 'налягане в тясната част', 'pressure in the narrow part', 'Pa', (v) => v['p_1'] + v['ρ'] * (sq(v['v_1']) - sq(v['v_2'])) / 2),
        ],
        (v) => [
          st('Скорост в тясната част', 'Speed in the narrow part', r'v_2 = v_1 (\frac{d_1}{d_2})^2'),
          law('Закон на Бернули', 'Bernoulli’s law', r'p_1 + \frac{ρ v_1^2}{2} = p_2 + \frac{ρ v_2^2}{2}'),
          st(
            'Налягане в тясната част',
            'Pressure in the narrow part',
            r'p_2 = p_1 + \frac{ρ (v_1^2 - v_2^2)}{2}',
            v['p_2'] < 0 ? 'Резултатът е отрицателен – в действителност течността би кавитирала.' : 'По-голямата скорост означава по-ниско налягане.',
            v['p_2'] < 0 ? 'The result is negative – in reality the liquid would cavitate.' : 'Higher speed means lower pressure.',
          ),
        ],
        (s) => _pipe(s, true),
      ),
    ],
  ),
  Entry(
    'fl.torricelli',
    Cat.fluids,
    Level.school,
    const Tx('Закон на Торичели', 'Torricelli’s law'),
    const Tx(
      'Скоростта на изтичане от отвор е равна на скоростта при свободно падане от същата височина.',
      'The outflow speed from a hole equals the free-fall speed from the same height.',
    ),
    formula: r'v = \sqrt{2 g h}',
    tags: 'изтичане резервоар tank outflow',
    src: ['up1:14'],
    cond: const Tx('Малък отвор, идеален флуид, отворен съд.', 'Small hole, ideal fluid, open tank.'),
    limits: const Tx(
      'Реалният дебит е по-малък (коефициент ≈ 0,62 за остър ръб).',
      'The real flow is smaller (coefficient ≈ 0.62 for a sharp edge).',
    ),
    demos: [
      SceneDemo(
        [
          p('H', 'ниво на водата', 'water level', 'm', 3, .5, 4),
          p('k', 'височина на отвора (част от нивото)', 'hole height (fraction of the level)', '', .4, .05, .95),
          p('d', 'диаметър на отвора', 'hole diameter', 'cm', 2, .5, 5, scale: .01),
        ],
        [
          o('h', 'дълбочина на отвора', 'hole depth', 'm', (v) => v['H'] * (1 - v['k'])),
          o('v', 'скорост на изтичане', 'outflow speed', 'm/s', (v) => sqrt(2 * _g * v['h'])),
          o('x', 'далечина на струята', 'jet range', 'm', (v) => 2 * sqrt(v['h'] * v['H'] * v['k'])),
          o('Q', 'идеален дебит', 'ideal flow rate', 'm³/s', (v) => pi * sq(v['d']) / 4 * v['v']),
        ],
        (v) => [
          st('Дълбочина на отвора', 'Hole depth', r'h = H (1 - k)'),
          st('Скорост на изтичане', 'Outflow speed', r'v = \sqrt{2 g h}'),
          st(
            'Далечина на струята',
            'Jet range',
            r'x = 2 \sqrt{h H k}',
            'Най-голяма е, когато отворът е в средата.',
            'It is greatest when the hole is halfway up.',
          ),
          st('Дебит', 'Flow rate', r'Q = \frac{π d^2}{4} v'),
        ],
        (s) {
          final kk = 50.0, top = 250 - s['H'] * kk, y = 250 - s['H'] * s['k'] * kk;
          s.ground(252);
          _water(s, Rect.fromLTRB(20, top, 110, 250));
          s.poly([const Offset(20, 40), const Offset(20, 250), const Offset(110, 250), Offset(110, y + 4)], C.line, w: 3);
          s.line(Offset(110, y - 4), const Offset(110, 40), C.line, 3);
          Offset at(double x) => Offset(110 + x * kk, y + x * x / (4 * s['h']) * kk);
          s.poly([for (var i = 0; i <= 40; i++) at(s['x'] * i / 40)], C.blue, w: 2 + s['d'] * 160);
          for (var i = 0; i < 12; i++) {
            final u = (s.t * s['v'] / max(s['x'], .2) * .5 + i / 12) % 1;
            s.circle(at(s['x'] * u), 1.8, C.text, fill: true);
          }
          s.dim(Offset(8, top), Offset(8, y), 'h');
          s.dim(const Offset(110, 268), Offset(110 + s['x'] * kk, 268), 'x');
          s.vec(Offset(112, y), s['v'] * 8, 0, C.yellow, label: 'v');
          s.text(s.val('v'), const Offset(386, 24), align: 1, c: C.yellow, bold: true, size: 14);
          s.text(s.val('x'), const Offset(386, 46), align: 1, c: C.blue);
        },
      ),
    ],
  ),
  Entry(
    'fl.surface',
    Cat.fluids,
    Level.school,
    const Tx('Повърхностно напрежение и капилярност', 'Surface tension and capillarity'),
    const Tx(
      'Повърхността на течност се държи като опъната ципа. В тънка тръба тя повдига течността.',
      'A liquid surface behaves like a stretched film. In a thin tube it lifts the liquid.',
    ),
    formula: r'h = \frac{2 σ \cos θ}{ρ g r}',
    tags: 'капилярно издигане menisk жюрен jurin drop',
    src: ['white'],
    cond: const Tx(
      'Тънка цилиндрична тръба (r много по-малък от капилярната дължина).',
      'Thin cylindrical tube (r much smaller than the capillary length).',
    ),
    demos: [
      SceneDemo(
        [
          p('γ', 'повърхностно напрежение', 'surface tension', 'N/m', .0728, .02, .5),
          ang('θ', 'ъгъл на мокрене', 'contact angle', 20, 0, 140),
          p('r', 'радиус на тръбата', 'tube radius', 'mm', .5, .1, 2, scale: 1e-3),
          p('ρ', 'плътност на течността', 'liquid density', 'kg/m³', 1000, 600, 14000, log: true),
        ],
        [
          o('h', 'капилярна височина', 'capillary height', 'm', (v) => 2 * v['γ'] * cos(v['θ']) / (v['ρ'] * _g * v['r'])),
          o('Δp', 'налягане в капка с радиус r', 'pressure in a drop of radius r', 'Pa', (v) => 2 * v['γ'] / v['r']),
        ],
        (v) => [
          st(
            'Височина на издигане',
            'Capillary rise',
            r'h = \frac{2 γ \cos θ}{ρ g r}',
            v['h'] < 0 ? 'Течността не мокри стената и се спуска.' : 'По-тънка тръба – по-високо издигане.',
            v['h'] < 0 ? 'The liquid does not wet the wall and is depressed.' : 'Thinner tube – higher rise.',
          ),
          st('Налягане на Лаплас в капка', 'Laplace pressure in a drop', r'Δp = \frac{2 γ}{r}'),
        ],
        (s) {
          const y0 = 190.0;
          _water(s, const Rect.fromLTRB(20, y0, 300, 262));
          for (final (i, f) in [(0, 2.0), (1, 1.0), (2, .5)]) {
            final w = 10 + 9.0 * (3 - i) * f / 1.5,
                x = 60 + i * 90.0,
                h = s['h'] / f,
                H = (h.sign * 150 * (h.abs() * 1e3 / (h.abs() * 1e3 + 60))).clamp(-60.0, 150.0),
                rise = H * smooth(0, 2.5, s.t);
            s.rect(Rect.fromLTRB(x - w / 2, 40, x + w / 2, 240), C.bg, fill: true);
            s.rect(Rect.fromLTRB(x - w / 2, y0 - rise, x + w / 2, 240), C.blue.withValues(alpha: .45), fill: true);
            final cv = cos(s['θ']) * w * .35;
            s.poly([for (var k = 0; k <= 12; k++) Offset(x - w / 2 + w * k / 12, y0 - rise - cv * pow((k - 6) / 6, 2))], C.text, w: 1.6);
            s.line(Offset(x - w / 2, 40), Offset(x - w / 2, 240), C.line, 2);
            s.line(Offset(x + w / 2, 40), Offset(x + w / 2, 240), C.line, 2);
            s.text('h = ${fq(h, 'm', 3)}', Offset(x, 26), align: 0, size: 10, c: f == 1 ? C.yellow : C.dim);
            s.text('r = ${fq(s['r'] * f, 'm', 2)}', Offset(x, 272), align: 0, size: 10, c: C.dim);
          }
          // Капка и сили между молекулите.
          const c = Offset(350, 130);
          s.circle(c, 30, C.blue.withValues(alpha: .35), fill: true);
          s.circle(c, 30 + .8 * sin(s.t * 4), C.teal, w: 2.5);
          for (var i = 0; i < 10; i++) {
            final u = Offset(cos(i * pi / 5), sin(i * pi / 5));
            s.arrow(c + u * 29, c + u * 16, C.yellow, w: 1.3);
          }
          s.text(s.val('Δp'), const Offset(350, 176), align: 0, size: 10, c: C.teal);
          s.caption(tr('височините са нелинейно мащабирани', 'heights are drawn on a non-linear scale'));
        },
      ),
    ],
  ),
  Entry(
    'fl.stokes',
    Cat.fluids,
    Level.university,
    const Tx('Вискозитет и закон на Стокс', 'Viscosity and Stokes’ law'),
    const Tx(
      'Малка сфера във вискозна течност бързо достига постоянна скорост, при която съпротивлението уравновесява тежестта.',
      'A small sphere in a viscous liquid quickly reaches a constant speed at which drag balances its weight.',
    ),
    formula: r'F = 6 π η r v',
    tags: 'вискозитет viscosity terminal velocity гранична скорост',
    src: ['white', 'up1:6'],
    cond: const Tx('Ламинарно обтичане: Re < 1.', 'Laminar flow: Re < 1.'),
    limits: const Tx('При Re > 1 действителното съпротивление е по-голямо от Стоксовото.', 'For Re > 1 the real drag exceeds Stokes’ value.'),
    demos: [
      SceneDemo(
        [
          p('r', 'радиус на сферата', 'sphere radius', 'mm', 1.5, .1, 5, scale: 1e-3),
          p('ρ_b', 'плътност на сферата', 'sphere density', 'kg/m³', 7800, 1300, 11000),
          p('ρ_f', 'плътност на течността', 'liquid density', 'kg/m³', 1260, 700, 1290),
          p('η', 'вискозитет', 'viscosity', 'Pa·s', 1.4, .1, 10, log: true),
        ],
        [
          o('v_t', 'гранична скорост', 'terminal speed', 'm/s', (v) => 2 * sq(v['r']) * _g * (v['ρ_b'] - v['ρ_f']) / (9 * v['η'])),
          o('F', 'съпротивителна сила', 'drag force', 'N', (v) => 6 * pi * v['η'] * v['r'] * v['v_t']),
          o('Re', 'число на Рейнолдс', 'Reynolds number', '', (v) => 2 * v['ρ_f'] * v['v_t'] * v['r'] / v['η']),
          o('τ', 'време за установяване', 'relaxation time', 's', (v) => 2 * v['ρ_b'] * sq(v['r']) / (9 * v['η'])),
        ],
        (v) => [
          st('Гранична скорост', 'Terminal speed', r'v_t = \frac{2 r^2 g (ρ_b - ρ_f)}{9 η}'),
          st('Съпротивление на Стокс', 'Stokes drag', r'F = 6 π η r v_t'),
          st(
            'Проверка на приложимостта',
            'Validity check',
            r'\v{Re} = \frac{2 ρ_f v_t r}{η}',
            v['Re'] < 1 ? 'Re < 1: законът на Стокс е приложим.' : 'Re ≥ 1: формулата на Стокс вече е неточна.',
            v['Re'] < 1 ? 'Re < 1: Stokes’ law applies.' : 'Re ≥ 1: Stokes’ formula is no longer accurate.',
          ),
          st('Време за установяване', 'Relaxation time', r'τ = \frac{2 ρ_b r^2}{9 η}'),
        ],
        (s) {
          _water(s, const Rect.fromLTRB(60, 50, 190, 265), C.orange);
          s.poly([const Offset(60, 30), const Offset(60, 265), const Offset(190, 265), const Offset(190, 30)], C.line, w: 2.5);
          final v = 14 + 60 * clampLog(s['v_t'], 1e-4, 2), y = 60 + (v * s.t) % 190, r = 6 + s['r'] * 2600;
          s.ball(Offset(125, y), r, C.steel);
          s.vec(Offset(125, y), 0, 40, C.red, label: 'G');
          final fa = 40 * s['ρ_f'] / s['ρ_b'];
          s.vec(Offset(125 - r - 4, y), 0, fa - 40, C.teal, label: 'F');
          s.vec(Offset(125 + r + 4, y), 0, -fa - 3, C.blue, label: 'F_A');
          for (final d in [-1.0, 1.0]) {
            s.poly(
              [for (var i = 0; i <= 20; i++) Offset(125 + d * (r + 8 + 6 * sin(pi * i / 20)), y - 26 + i * 2.6)],
              C.blue.withValues(alpha: .6),
              w: 1,
            );
          }
          final pl = s.plot(const Rect.fromLTWH(235, 60, 145, 120), 0, 6, 0, 1.15, x: 't / τ', y: 'v / v_t');
          pl.fn((t) => 1 - exp(-t), C.teal);
          pl.hline(1, C.dim);
          s.text(s.val('v_t'), const Offset(235, 210), c: C.yellow, bold: true, size: 13);
          s.text('Re = ${fmt(s['Re'], 3)}', const Offset(235, 232), c: s['Re'] < 1 ? C.green : C.red, bold: true);
          s.text(s.val('F'), const Offset(235, 252), c: C.teal);
        },
      ),
    ],
  ),
  Entry(
    'fl.poiseuille',
    Cat.fluids,
    Level.university,
    const Tx('Закон на Хаген–Поазьой', 'Hagen–Poiseuille law'),
    const Tx(
      'При ламинарно течение дебитът зависи от четвъртата степен на радиуса. Скоростният профил е парабола.',
      'In laminar flow the flow rate depends on the fourth power of the radius. The velocity profile is a parabola.',
    ),
    formula: r'Q = \frac{π r^4 Δp}{8 η l}',
    tags: 'ламинарен тръба кръвоток pipe laminar blood',
    src: ['white', 'up1:14'],
    cond: const Tx(
      'Напълно развито ламинарно течение на нютонов флуид (Re < 2300).',
      'Fully developed laminar flow of a Newtonian fluid (Re < 2300).',
    ),
    demos: [
      SceneDemo(
        [
          p('r', 'радиус на тръбата', 'pipe radius', 'mm', 2, .5, 5, scale: 1e-3),
          p('l', 'дължина', 'length', 'm', 1, .1, 5),
          p('Δp', 'разлика в наляганията', 'pressure difference', 'Pa', 200, 10, 5000, log: true),
          p('η', 'вискозитет', 'viscosity', 'mPa·s', 1, .3, 100, scale: 1e-3, log: true),
          _rho(),
        ],
        [
          o('Q', 'дебит', 'flow rate', 'm³/s', (v) => pi * pow(v['r'], 4) * v['Δp'] / (8 * v['η'] * v['l'])),
          o('v_max', 'скорост в центъра', 'centre speed', 'm/s', (v) => v['Δp'] * sq(v['r']) / (4 * v['η'] * v['l'])),
          o('Re', 'число на Рейнолдс', 'Reynolds number', '', (v) => v['ρ'] * v['v_max'] * v['r'] / v['η']),
        ],
        (v) => [
          st(
            'Дебит',
            'Flow rate',
            r'Q = \frac{π r^4 Δp}{8 η l}',
            'Двойно по-широка тръба пропуска 16 пъти повече.',
            'A pipe twice as wide carries 16 times more.',
          ),
          st('Скорост в центъра', 'Centre speed', r'v_{max} = \frac{Δp r^2}{4 η l}'),
          st(
            'Проверка на режима',
            'Regime check',
            r'\v{Re} = \frac{ρ v_{max} r}{η}',
            v['Re'] < 2300 ? 'Ламинарен режим – моделът е приложим.' : 'Re ≥ 2300: потокът би станал турбулентен и формулата не важи.',
            v['Re'] < 2300 ? 'Laminar regime – the model applies.' : 'Re ≥ 2300: the flow would become turbulent and the formula fails.',
          ),
        ],
        (s) {
          final h = 40 + s['r'] * 16000;
          s.rect(Rect.fromLTRB(20, 140 - h / 2, 380, 140 + h / 2), C.blue.withValues(alpha: .16), fill: true);
          s.line(Offset(20, 140 - h / 2), Offset(380, 140 - h / 2), C.line, 3);
          s.line(Offset(20, 140 + h / 2), Offset(380, 140 + h / 2), C.line, 3);
          final v = 20 + 90 * clampLog(s['v_max'], 1e-3, 5);
          for (var i = 0; i < 80 * s.q.particles.clamp(.4, 1); i++) {
            final u = rnd(i) * 2 - 1;
            s.circle(Offset(20 + (rnd(i, 1) * 360 + v * (1 - u * u) * s.t) % 360, 140 + u * h * .47), 2, C.teal, fill: true);
          }
          s.poly([for (var i = 0; i <= 30; i++) Offset(60 + 80 * (1 - sq(i / 15 - 1)), 140 - h / 2 + h * i / 30)], C.yellow, w: 2.2);
          for (var i = 1; i < 8; i++) {
            final y = i / 4 - 1;
            s.arrow(Offset(60, 140 + y * h / 2), Offset(60 + 80 * (1 - y * y), 140 + y * h / 2), C.yellow, w: 1.2);
          }
          s.text(s.val('Q'), const Offset(12, 22), c: C.teal, bold: true, size: 13);
          s.text('Re = ${fmt(s['Re'], 3)}', const Offset(388, 22), align: 1, bold: true, c: s['Re'] < 2300 ? C.green : C.red);
          s.text(s.val('v_max'), const Offset(200, 270), align: 0, c: C.yellow);
        },
      ),
    ],
  ),
  Entry(
    'fl.reynolds',
    Cat.fluids,
    Level.university,
    const Tx('Число на Рейнолдс: ламинарен и турбулентен поток', 'Reynolds number: laminar and turbulent flow'),
    const Tx(
      'Отношението на инерционните към вискозните сили определя дали потокът е подреден или хаотичен.',
      'The ratio of inertial to viscous forces decides whether flow is orderly or chaotic.',
    ),
    formula: r'\v{Re} = \frac{ρ v d}{η}',
    tags: 'турбулентност turbulence laminar',
    src: ['white'],
    cond: const Tx('Поток в кръгла тръба.', 'Flow in a circular pipe.'),
    limits: const Tx(
      'Преходът е около Re ≈ 2300–4000 и зависи от смущенията. Турбулентната картина е условна графика.',
      'Transition occurs near Re ≈ 2300–4000 and depends on disturbances. The turbulent picture is a schematic illustration.',
    ),
    demos: [
      SceneDemo(
        [
          _rho(),
          p('v', 'скорост', 'speed', 'm/s', .05, .001, 5, log: true),
          p('d', 'диаметър', 'diameter', 'mm', 20, 2, 200, scale: 1e-3),
          p('η', 'вискозитет', 'viscosity', 'mPa·s', 1, .02, 1000, scale: 1e-3, log: true),
        ],
        [o('Re', 'число на Рейнолдс', 'Reynolds number', '', (v) => v['ρ'] * v['v'] * v['d'] / v['η'])],
        (v) => [
          st('Число на Рейнолдс', 'Reynolds number', r'\v{Re} = \frac{ρ v d}{η}'),
          law(
            v['Re'] < 2300 ? 'Ламинарен поток' : (v['Re'] < 4000 ? 'Преходна област' : 'Турбулентен поток'),
            v['Re'] < 2300 ? 'Laminar flow' : (v['Re'] < 4000 ? 'Transitional flow' : 'Turbulent flow'),
            null,
            v['Re'] < 2300
                ? 'Слоевете се плъзгат един до друг, без да се смесват.'
                : (v['Re'] < 4000 ? 'Потокът е нестабилен.' : 'Появяват се вихри и силно смесване.'),
            v['Re'] < 2300
                ? 'Layers slide past each other without mixing.'
                : (v['Re'] < 4000 ? 'The flow is unstable.' : 'Eddies and strong mixing appear.'),
          ),
        ],
        (s) {
          final re = s['Re'], turb = clamp01((log(re) - log(2300)) / (log(20000) - log(2300)));
          s.rect(const Rect.fromLTRB(20, 70, 380, 190), C.blue.withValues(alpha: .14), fill: true);
          s.line(const Offset(20, 70), const Offset(380, 70), C.line, 3);
          s.line(const Offset(20, 190), const Offset(380, 190), C.line, 3);
          final v = 60.0;
          for (var j = 0; j < 7; j++) {
            final y0 = 82 + j * 16.0;
            s.poly(
              [
                for (var i = 0; i <= 90; i++)
                  () {
                    final x = i * 4.0, a = turb * 13 * clamp01(x / 90);
                    final n = sin(x * .06 - s.t * 3.1 + j * 1.9) + .6 * sin(x * .13 - s.t * 5.3 + j * 3.1) + .4 * sin(x * .27 - s.t * 8.7 + j * 5.3);
                    return Offset(20 + x, (y0 + a * n * .6).clamp(72.0, 188.0));
                  }(),
              ],
              [C.teal, C.orange][j % 2],
              w: 1.6,
            );
          }
          for (var i = 0; i < 24; i++) {
            final x = (rnd(i) * 360 + v * s.t) % 360, a = turb * 13 * clamp01(x / 90), j = i % 7;
            s.circle(
              Offset(20 + x, (82 + j * 16 + a * .6 * (sin(x * .06 - s.t * 3.1 + j * 1.9) + .6 * sin(x * .13 - s.t * 5.3 + j * 3.1))).clamp(74, 186)),
              2.4,
              C.text,
              fill: true,
            );
          }
          final lx = 20 + 360 * clamp01(log(re / 10) / log(1e5));
          for (final (a, b, c) in [(10.0, 2300.0, C.green), (2300.0, 4000.0, C.yellow), (4000.0, 1e6, C.red)]) {
            s.rect(
              Rect.fromLTRB(20 + 360 * log(a / 10) / log(1e5), 225, 20 + 360 * log(b / 10) / log(1e5), 237),
              c.withValues(alpha: .6),
              fill: true,
            );
          }
          s.poly([Offset(lx, 224), Offset(lx - 6, 214), Offset(lx + 6, 214)], C.text, fill: true, close: true);
          s.text(
            'Re = ${fmt(re, 3)}',
            const Offset(200, 30),
            align: 0,
            bold: true,
            size: 16,
            c: re < 2300 ? C.green : (re < 4000 ? C.yellow : C.red),
          );
          s.text(
            re < 2300 ? tr('ламинарен', 'laminar') : (re < 4000 ? tr('преходен', 'transitional') : tr('турбулентен', 'turbulent')),
            const Offset(200, 256),
            align: 0,
            bold: true,
          );
        },
      ),
    ],
  ),
  Entry(
    'fl.drag',
    Cat.fluids,
    Level.school,
    const Tx('Аеродинамично съпротивление', 'Aerodynamic drag'),
    const Tx(
      'Съпротивлението расте с квадрата на скоростта. Падащо тяло достига гранична скорост.',
      'Drag grows with the square of speed. A falling body reaches a terminal velocity.',
    ),
    formula: r'F = \frac{1}{2} C_x ρ S v^2',
    tags: 'парашут гранична скорост terminal velocity drag coefficient',
    src: ['up1:6', 'white'],
    cond: const Tx('Развито турбулентно обтичане (постоянен C_x).', 'Developed turbulent flow (constant C_x).'),
    demos: [
      SceneDemo(
        [
          p('m', 'маса', 'mass', 'kg', 80, 1, 150),
          p('S', 'челна площ', 'frontal area', 'm²', .7, .05, 50, log: true),
          p('C_x', 'коефициент на съпротивление', 'drag coefficient', '', 1, .04, 1.5),
          p('ρ', 'плътност на въздуха', 'air density', 'kg/m³', 1.225, .3, 1.4),
        ],
        [
          o('v_t', 'гранична скорост', 'terminal velocity', 'm/s', (v) => sqrt(2 * v['m'] * _g / (v['C_x'] * v['ρ'] * v['S']))),
          o('F', 'съпротивление при v_t', 'drag at v_t', 'N', (v) => v['C_x'] * v['ρ'] * v['S'] * sq(v['v_t']) / 2),
        ],
        (v) => [
          law('Равновесие при гранична скорост', 'Balance at terminal velocity', r'm g = \frac{1}{2} C_x ρ S v_t^2'),
          st('Гранична скорост', 'Terminal velocity', r'v_t = \sqrt{\frac{2 m g}{C_x ρ S}}'),
          st(
            'Съпротивление',
            'Drag',
            r'F = \frac{C_x ρ S v_t^2}{2}',
            'Равно е на теглото – ускорението става нула.',
            'It equals the weight – the acceleration becomes zero.',
          ),
        ],
        (s) {
          final v = s.y[0], vt = s['v_t'], para = s['S'] > 5;
          for (var i = 0; i < 16; i++) {
            final y = 300 - ((s.y[1] * 6 + i * 40) % 640) * .5;
            s.line(Offset(rnd(i) * 200, y), Offset(rnd(i) * 200, y + 6 + v * .5), C.blue.withValues(alpha: .35), 1.2);
          }
          const c = Offset(105, 160);
          if (para) {
            s.poly(
              [for (var i = 0; i <= 20; i++) c + Offset(-60 * cos(pi * i / 20), -58 - 36 * sin(pi * i / 20))],
              C.orange.withValues(alpha: .7),
              fill: true,
              close: true,
            );
            for (final x in [-58.0, -20.0, 20.0, 58.0]) {
              s.line(c + Offset(x, -58), c, C.dim, 1);
            }
          }
          s.ball(c, 14, C.teal);
          s.vec(c, 0, 52, C.red, label: 'mg');
          s.vec(c.translate(16, 0), 0, -52 * sq(v / vt), C.yellow, label: 'F');
          final pl = s.plot(const Rect.fromLTWH(225, 60, 155, 140), 0, 5 * vt / _g, 0, vt * 1.15, x: 't, s', y: 'v, m/s');
          double tanh_(double x) => 1 - 2 / (exp(2 * x) + 1);
          pl.fn((t) => vt * tanh_(_g * t / vt), C.teal);
          pl.fn((t) => _g * t, C.dim, w: 1);
          pl.hline(vt, C.yellow, 'v_t');
          pl.dot(min(s.t, 5 * vt / _g), v, C.yellow);
          s.text('v = ${fq(v, 'm/s', 3)}', const Offset(225, 228), c: C.teal, bold: true, size: 13);
          s.text(s.val('v_t'), const Offset(225, 250), c: C.yellow, bold: true);
        },
        ode: OdeModel(
          (v) => [0, 0],
          (v) =>
              (t, y) => [_g * (1 - sq(y[0] / v['v_t'])), y[0]],
          .01,
        ),
      ),
    ],
  ),
  Entry(
    'fl.lift',
    Cat.fluids,
    Level.university,
    const Tx('Подемна сила', 'Lift'),
    const Tx(
      'Крилото отклонява въздуха надолу и получава подемна сила. Тя расте с квадрата на скоростта и с ъгъла на атака до срива.',
      'A wing deflects air downward and receives lift. It grows with the square of speed and with the angle of attack until stall.',
    ),
    formula: r'L = \frac{1}{2} C_L ρ S v^2',
    tags: 'крило самолет wing airplane angle of attack',
    src: ['white'],
    cond: const Tx(
      'Тънък профил, малки ъгли: C_L = 2πα (теория на тънкия профил).',
      'Thin aerofoil, small angles: C_L = 2πα (thin-aerofoil theory).',
    ),
    limits: const Tx(
      'Над ~15° настъпва срив; моделът е ограничен до 15°. Крайните ефекти на крилото не са включени.',
      'Stall occurs above ~15°; the model is limited to 15°. Wing-tip effects are not included.',
    ),
    demos: [
      SceneDemo(
        [
          ang('α', 'ъгъл на атака', 'angle of attack', 5, -5, 15),
          p('v', 'скорост', 'speed', 'm/s', 60, 10, 250),
          p('S', 'площ на крилото', 'wing area', 'm²', 16, 1, 120),
          p('ρ', 'плътност на въздуха', 'air density', 'kg/m³', 1.225, .3, 1.3),
        ],
        [
          o('C_L', 'коефициент на подемна сила', 'lift coefficient', '', (v) => 2 * pi * v['α']),
          o('L', 'подемна сила', 'lift', 'N', (v) => v['C_L'] * v['ρ'] * v['S'] * sq(v['v']) / 2),
        ],
        (v) => [
          st(
            'Коефициент (тънък профил)',
            'Coefficient (thin aerofoil)',
            r'C_L = 2 π α',
            'Ъгълът се замества в радиани.',
            'The angle is taken in radians.',
          ),
          st('Подемна сила', 'Lift', r'L = \frac{C_L ρ S v^2}{2}'),
        ],
        (s) {
          final a = s['α'];
          const c = Offset(190, 140);
          Offset air(double x, double up) {
            // Симетричен профил NACA 0012 в местна система.
            final q = x / 160 + .5, t = .6 * (.2969 * sqrt(q) - .126 * q - .3516 * q * q + .2843 * pow(q, 3) - .1015 * pow(q, 4)) * 160 * up;
            return c + Offset(x * cos(a) - t * sin(a) * -1 * -1, x * sin(a) - t * cos(a));
          }

          for (var j = -5; j <= 5; j++) {
            final y0 = 140 + j * 20.0 + (j == 0 ? 10 : 0), sg = y0 < 140 ? -1.0 : 1.0;
            Offset q(double x) {
              final e = exp(-sq((x - 190) / 95)), d = (y0 - 140).abs();
              final dn = 34 * sin(a) * smooth(120, 300, x) * exp(-d / 70);
              return Offset(x, y0 + sg * 13 * e * exp(-d / 45) + dn - 26 * sin(a) * e * exp(-d / 60));
            }

            s.poly([for (var i = 0; i <= 60; i++) q(i * 400 / 60)], C.blue.withValues(alpha: .5), w: 1.2);
            for (var k = 0; k < 3; k++) {
              s.circle(q((s.t * (sg < 0 ? 95 : 78) + k * 134 + j * 23) % 400), 2.2, C.teal, fill: true);
            }
          }
          s.poly(
            [for (var i = 0; i <= 24; i++) air(-80 + 160 * i / 24, 1), for (var i = 24; i >= 0; i--) air(-80 + 160 * i / 24, -1)],
            C.steel,
            fill: true,
            close: true,
          );
          final l = 80 * s['L'] / (s['L'].abs() + 40000);
          s.vec(c.translate(-38, 0), 0, -l, C.yellow, label: 'L', w: 4);
          s.text(s.val('L'), const Offset(12, 22), c: C.yellow, bold: true, size: 14);
          s.text('C_L = ${fmt(s['C_L'], 3)}', const Offset(388, 22), align: 1, c: C.teal, bold: true);
          s.caption(tr('токовите линии са условна илюстрация', 'streamlines are a schematic illustration'));
        },
      ),
    ],
  ),
];

final _pipeP = [
  p('d_1', 'диаметър на широката част', 'wide diameter', 'cm', 10, 5, 20, scale: .01),
  p('d_2', 'диаметър на тясната част', 'narrow diameter', 'cm', 6, 2, 20, scale: .01),
  p('v_1', 'скорост в широката част', 'speed in the wide part', 'm/s', 2, .1, 5),
];
final _pipeO = [
  o('S_1', 'широко сечение', 'wide cross-section', 'm²', (v) => pi * sq(v['d_1']) / 4),
  o('S_2', 'тясно сечение', 'narrow cross-section', 'm²', (v) => pi * sq(v['d_2']) / 4),
  o('Q', 'дебит', 'flow rate', 'm³/s', (v) => v['S_1'] * v['v_1']),
  o('v_2', 'скорост в тясната част', 'speed in the narrow part', 'm/s', (v) => v['Q'] / v['S_2']),
];

void _pipe(Pen s, bool pressure) {
  final h1 = s['d_1'] * 450, h2 = s['d_2'] * 450, v2 = s['v_2'];
  const y = 175.0;
  double h(double x) =>
      x < 130 ? h1 : (x < 180 ? lerp(h1, h2, smooth(130, 180, x)) : (x < 270 ? h2 : (x < 320 ? lerp(h2, h1, smooth(270, 320, x)) : h1)));
  final top = [for (var i = 0; i <= 80; i++) Offset(i * 5.0, y - h(i * 5.0) / 2)],
      bot = [for (var i = 80; i >= 0; i--) Offset(i * 5.0, y + h(i * 5.0) / 2)];
  s.poly([...top, ...bot], C.blue.withValues(alpha: .22), fill: true, close: true);
  s.poly(top, C.line, w: 2.5);
  s.poly(bot, C.line, w: 2.5);
  // Частиците се движат така, че h²(x)·dx/dt = const (кръгло сечение).
  final tbl = memo('pipe$pressure', [h1, h2], () {
    final l = [0.0];
    for (var i = 1; i <= 400; i++) {
      l.add(l.last + sq(h(i - .5) / h1));
    }
    return l;
  });
  final sp = 26 * s['v_1'] / (1 + s['v_1'] * .25);
  for (var i = 0; i < 70 * s.q.particles.clamp(.4, 1); i++) {
    final q = (rnd(i) * tbl.last + sp * s.t) % tbl.last;
    var a = 0, b = 400;
    while (b - a > 1) {
      final m = (a + b) ~/ 2;
      tbl[m] <= q ? a = m : b = m;
    }
    final x = a + (q - tbl[a]) / (tbl[b] - tbl[a]);
    s.circle(Offset(x, y + (rnd(i, 1) - .5) * .86 * h(x)), 2.2, C.teal, fill: true);
  }
  final k = 50 / max(s['v_1'], v2);
  s.vec(const Offset(40, y), s['v_1'] * k + 6, 0, C.yellow, label: 'v₁');
  s.vec(const Offset(200, y), v2 * k + 6, 0, C.yellow, label: 'v₂');
  s.text('v₂ = ${fq(v2, 'm/s', 3)}', const Offset(12, 20), c: C.yellow, bold: true, size: 13);
  s.text(s.val('Q'), const Offset(388, 20), align: 1, c: C.teal, bold: true);
  if (pressure) {
    final m = max(s['p_1'], s['p_2'].abs());
    for (final (x, key, w) in [(70.0, 'p_1', h1), (225.0, 'p_2', h2)]) {
      final l = 45 * clamp01(s[key] / m), t = y - w / 2;
      s.rect(Rect.fromLTRB(x - 6, 45, x + 6, t), C.bg, fill: true);
      s.rect(Rect.fromLTRB(x - 5, t - l - 6, x + 5, t), C.blue.withValues(alpha: .6), fill: true);
      s.line(Offset(x - 6, 45), Offset(x - 6, t), C.line, 1.5);
      s.line(Offset(x + 6, 45), Offset(x + 6, t), C.line, 1.5);
      s.text('${s.val(key)}${s[key] < 0 ? ' (!)' : ''}', Offset(x + 12, 60), c: s[key] < 0 ? C.red : C.blue, bold: true);
    }
  }
}
