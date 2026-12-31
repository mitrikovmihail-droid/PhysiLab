import 'compact.dart';
import 'dsl.dart';

/// PhysiLab 3.1 · предложения 1–18 и 51–57.
final v31Mechanics = <Entry>[
  en(
    'mech.com',
    Cat.mechanics,
    Level.school,
    'Център на масите|Centre of mass',
    'Центърът на масите е средното положение на телата, претеглено с масите им. Вътрешните сили не променят движението му.|The centre of mass is the mass-weighted mean position of the bodies. Internal forces do not change its motion.',
    'Материални точки върху една права, обща маса над нула.|Point masses on one line, total mass above zero.',
    limits: 'Движението на центъра се определя само от външните сили.|Only external forces determine the motion of the centre.',
    src: 'up1:9',
    formula: r'x_c = \frac{m_1 x_1 + m_2 x_2}{m_1 + m_2}',
    tags: 'тежест баланс система център',
    demos: [
      sc(
        '''
        m_1|маса на първото тяло|mass of the first body|kg|3|0.1|10
        m_2|маса на второто тяло|mass of the second body|kg|1|0.1|10
        x_1|положение на първото|position of the first|m|0.5|0|4
        x_2|положение на второто|position of the second|m|3.5|0|4''',
        r'''
        x_c|център на масите|centre of mass|m|\frac{m_1 x_1 + m_2 x_2}{m_1 + m_2}|По-тежкото тяло е по-близо до центъра.|The heavier body lies closer to the centre.
        M|обща маса|total mass|kg|m_1 + m_2''',
        x: 'm_2',
        y: 'x_c',
        draw: (s) {
          double px(double x) => 40 + x * 80;
          final a = px(s['x_1']), b = px(s['x_2']), c = px(s['x_c']);
          final w = .12 * sin(s.t * 1.6);
          Offset at(double x) => Offset(c + (x - c) * cos(w), 78 + (x - c) * sin(w));
          s.line(at(a), at(b), C.line, 3);
          s.ball(at(a), 8 + 3 * sqrt(s['m_1']), C.blue, 'm_1');
          s.ball(at(b), 8 + 3 * sqrt(s['m_2']), C.orange, 'm_2');
          s.poly([Offset(c, 82), Offset(c - 12, 108), Offset(c + 12, 108)], C.teal, close: true, fill: true);
          s.ground(108);
          vals(s, ['x_c', 'M']);
        },
      ),
    ],
  ),
  en(
    'mech.reduced',
    Cat.mechanics,
    Level.university,
    'Редуцирана маса|Reduced mass',
    'Относителното движение на две взаимодействащи си тела е като движение на едно тяло с редуцираната маса.|The relative motion of two interacting bodies is that of one body with the reduced mass.',
    'Две тела, силата действа само между тях.|Two bodies with a force acting only between them.',
    src: 'up1:9 maggiore:4',
    formula: r'μ = \frac{m_1 m_2}{m_1 + m_2}',
    tags: 'двутелна задача относително движение',
    demos: [
      sc(
        '''
        m_1|маса 1|mass 1|kg|2|0.1|10
        m_2|маса 2|mass 2|kg|3|0.1|10
        k|коравина на пружината|spring stiffness|N/m|50|5|200''',
        r'''
        μ|редуцирана маса|reduced mass|kg|\frac{m_1 m_2}{m_1 + m_2}|Винаги е по-малка от всяка от двете маси.|Always smaller than either mass.
        ω|честота на трептене на двойката|oscillation frequency of the pair|rad/s|\sqrt{\frac{k}{μ}}
        T|период|period|s|\frac{2 π}{ω}''',
        x: 'm_2',
        y: 'μ',
        rate: .4,
        draw: (s) {
          final d = 26 * cos(s['ω'] * s.t), m = s['m_1'] + s['m_2'];
          final a = Offset(120 - d * s['m_2'] / m, 80), b = Offset(280 + d * s['m_1'] / m, 80);
          s.spring(a, b, C.dim, 12, 8);
          s.ball(a, 10 + 3 * sqrt(s['m_1']), C.blue, 'm_1');
          s.ball(b, 10 + 3 * sqrt(s['m_2']), C.orange, 'm_2');
          final c = 120 + 160 * s['m_2'] / m;
          s.line(Offset(c, 55), Offset(c, 108), C.teal, 1.5, true);
          vals(s, ['μ', 'T']);
        },
      ),
    ],
  ),
  en(
    'mech.steiner',
    Cat.mechanics,
    Level.university,
    'Теорема на Щайнер|Parallel-axis theorem',
    'Инерционният момент спрямо произволна ос е равен на този спрямо успоредната ос през центъра на масите плюс md².|The moment of inertia about any axis equals that about the parallel axis through the centre of mass plus md².',
    'Успоредни оси, едната минава през центъра на масите.|Parallel axes, one through the centre of mass.',
    src: 'up1:10',
    formula: r'I = I_c + m d^2',
    tags: 'инерционен момент ос щайнер steiner huygens',
    demos: [
      sc(
        '''
        m|маса на пръта|rod mass|kg|2|0.1|10
        l|дължина|length|m|1.2|0.2|2
        d|разстояние между осите|distance between the axes|m|0.4|0|1''',
        r'''
        I_c|момент спрямо центъра на прът|moment about the rod centre|kg·m²|\frac{m l^2}{12}
        I|момент спрямо изместената ос|moment about the shifted axis|kg·m²|I_c + m d^2''',
        x: 'd',
        y: 'I',
        draw: (s) {
          final k = 75.0, a = .9 * s.t, o = const Offset(200, 82), u = Offset(cos(a), sin(a));
          final c = o + u * (s['d'] * k), h = u * (s['l'] * k / 2);
          s.line(c - h, c + h, C.blue, 9);
          s.circle(c, 4, C.orange, fill: true);
          s.circle(o, 5, C.yellow, fill: true);
          s.line(o, c, C.yellow, 1.5, true);
          s.text(tr('ос', 'axis'), o + const Offset(9, -10), c: C.yellow);
          vals(s, ['I', 'I_c']);
        },
      ),
    ],
  ),
  en(
    'mech.physpend',
    Cat.mechanics,
    Level.university,
    'Физично махало|Physical pendulum',
    'Всяко твърдо тяло, окачено извън центъра на масите си, трепти около оста на окачване.|Any rigid body hung away from its centre of mass oscillates about the suspension axis.',
    'Малки отклонения, без триене. I е моментът спрямо оста на окачване.|Small angles, no friction. I is the moment about the suspension axis.',
    limits: 'При 20° точният период е с около 0,8 % по-дълъг.|At 20° the exact period is about 0.8 % longer.',
    src: 'up1:15',
    formula: r'T = 2 π \sqrt{\frac{I}{m g d}}',
    tags: 'махало период твърдо тяло часовник',
    demos: [
      sc(
        '''
        I|инерционен момент спрямо оста|moment of inertia about the axis|kg·m²|0.25|0.01|2
        m|маса|mass|kg|1|0.1|10
        d|разстояние ос – център на масите|axis to centre-of-mass distance|m|0.25|0.05|1
        g|земно ускорение|gravitational acceleration|m/s²|9.81|1.6|25''',
        r'''
        T|период при малки отклонения|small-angle period|s|2 π \sqrt{\frac{I}{m g d}}
        f|честота|frequency|Hz|\frac{1}{T}
        l_r|приведена дължина|equivalent simple-pendulum length|m|\frac{I}{m d}|Математично махало с тази дължина има същия период.|A simple pendulum of this length has the same period.''',
        x: 'd',
        y: 'T',
        draw: (s) {
          const o = Offset(200, 22);
          final a = .25 * cos(2 * pi * s.t / s['T']), k = 90 / s['l_r'].clamp(.3, 3);
          final u = Offset(sin(a), cos(a)), n = Offset(u.dy, -u.dx), dd = (s['d'] * k).clamp(14.0, 95.0);
          final c = o + u * dd;
          s.poly([o - u * 10 - n * 9, o - u * 10 + n * 9, c + n * 26 + u * 18, c - n * 26 + u * 18], C.blue, close: true, fill: true);
          s.circle(o, 4, C.yellow, fill: true);
          s.circle(c, 4, C.orange, fill: true);
          s.line(o, const Offset(200, 140), C.line, 1, true);
          s.text(tr('ЦМ', 'CM'), c + const Offset(8, 0), c: C.orange);
          vals(s, ['T', 'l_r']);
        },
      ),
    ],
  ),
  en(
    'mech.torsion',
    Cat.mechanics,
    Level.university,
    'Торзионно трептене|Torsional oscillation',
    'Усуканата нишка връща тялото с момент, пропорционален на ъгъла, и то трепти хармонично.|A twisted wire pulls the body back with a torque proportional to the angle, so it oscillates harmonically.',
    'Линеен възстановяващ момент −κθ, без затихване.|Linear restoring torque −κθ, no damping.',
    src: 'up1:15',
    formula: r'T = 2 π \sqrt{\frac{I}{κ}}',
    tags: 'усукване нишка кавендиш баланс часовник',
    demos: [
      sc(
        r'''
        I|инерционен момент|moment of inertia|kg·m²|0.02|0.001|0.2|log
        κ|коравина на усукване|torsion constant|N·m/rad|0.05|0.005|0.5|log
        θ_0|начално завъртане|initial twist|°|40|5|90''',
        r'''
        ω|кръгова честота|angular frequency|rad/s|\sqrt{\frac{κ}{I}}
        T|период|period|s|2 π \sqrt{\frac{I}{κ}}
        M_0|най-голям момент|maximum torque|N·m|κ θ_0''',
        x: 'I',
        y: 'T',
        draw: (s) {
          final a = s['θ_0'] * cos(s['ω'] * s.t);
          s.wall(200, 6, 6);
          s.line(const Offset(170, 8), const Offset(230, 8), C.line, 3);
          s.line(const Offset(200, 8), const Offset(200, 100), C.dim, 2);
          s.path(Path()..addOval(const Rect.fromLTWH(140, 92, 120, 34)), C.steel, fill: true);
          s.path(Path()..addOval(const Rect.fromLTWH(140, 92, 120, 34)), C.blue);
          final e = Offset(200 + 60 * cos(a), 109 + 17 * sin(a));
          s.line(const Offset(200, 109), e, C.yellow, 3);
          s.ball(e, 5, C.orange);
          vals(s, ['T', 'M_0']);
        },
      ),
    ],
  ),
  en(
    'mech.ballistic',
    Cat.mechanics,
    Level.school,
    'Балистично махало|Ballistic pendulum',
    'Топче се забива в окачено тяло. От височината на отклонение се намира скоростта преди удара.|A ball sticks in a hanging body. The rise height reveals the speed before the impact.',
    'Напълно нееластичен удар, после механичната енергия се запазва. Учебна установка с топче.|Perfectly inelastic collision, then mechanical energy is conserved. Classroom set-up with a ball.',
    limits: 'Кинетичната енергия не се запазва при самия удар.|Kinetic energy is not conserved in the collision itself.',
    src: 'up1:9 cp:8',
    formula: r'v = \frac{m + M}{m} \sqrt{2 g h}',
    tags: 'удар импулс енергия топче височина',
    demos: [
      sc(
        '''
        m|маса на топчето|ball mass|g|50|10|200
        M|маса на тялото|body mass|kg|1|0.2|5
        v|скорост на топчето|ball speed|m/s|8|0|15
        l|дължина на окачването|suspension length|m|1|0.3|2
        g|земно ускорение|gravitational acceleration|m/s²|9.81|1.6|25''',
        r'''
        V|обща скорост след удара|common speed after impact|m/s|\frac{m v}{m + M}|Импулсът се запазва.|Momentum is conserved.
        h|височина на отклонение|rise height|m|\frac{V^2}{2 g}|След удара се запазва механичната енергия.|Mechanical energy is conserved after the impact.
        Q|енергия, загубена при удара|energy lost in the impact|J|\frac{m v^2}{2} - \frac{(m + M) V^2}{2}''',
        x: 'v',
        y: 'h',
        draw: (s) {
          const o = Offset(230, 8);
          final a0 = acos((1 - s['h'] / s['l']).clamp(-1.0, 1.0)), w = sqrt(s['g'] / s['l']), u = s.t % (1.2 + 2 * pi / w);
          final a = u < 1.2 ? 0.0 : a0 * sin(w * (u - 1.2));
          final c = o + Offset(sin(a), cos(a)) * 110;
          s.line(o, c, C.line, 2);
          s.block(Rect.fromCenter(center: c, width: 46, height: 30), C.steel, 'M');
          if (u < 1.2) s.ball(Offset(20 + (c.dx - 45) * u / 1.2, c.dy), 6, C.orange);
          if (u >= 1.2) s.ball(c - const Offset(14, 0), 6, C.orange);
          s.line(Offset(150, 118), Offset(330, 118), C.line, 1, true);
          vals(s, ['h', 'V', 'Q']);
        },
      ),
    ],
  ),
  en(
    'mech.atwood',
    Cat.mechanics,
    Level.school,
    'Машина на Атууд|Atwood machine',
    'Две тежести на обща нишка през макара се движат с ускорение, по-малко от земното.|Two weights on a common string over a pulley move with less than free-fall acceleration.',
    'Безмасова макара, неразтеглива нишка, без триене.|Massless pulley, inextensible string, no friction.',
    src: 'up1:6',
    formula: r'a = g \frac{m_1 - m_2}{m_1 + m_2}',
    tags: 'макара нишка опън ускорение',
    demos: [
      sc(
        '''
        m_1|маса 1|mass 1|kg|2|0.1|10
        m_2|маса 2|mass 2|kg|1.5|0.1|10
        g|земно ускорение|gravitational acceleration|m/s²|9.81|1.6|25''',
        r'''
        a|ускорение|acceleration|m/s²|g \frac{m_1 - m_2}{m_1 + m_2}|Положително: тежестта m₁ слиза.|Positive: weight m₁ moves down.
        F|опън на нишката|string tension|N|\frac{2 m_1 m_2 g}{m_1 + m_2}''',
        x: 'm_1',
        y: 'a',
        draw: (s) {
          final T = sqrt(2 * 35 / (max(s['a'].abs(), .3) * 12)), u = s.t % (T + .8), y = .5 * s['a'] * 12 * sq(min(u, T));
          const c = Offset(200, 30);
          s.circle(c, 22, C.steel, w: 5);
          s.circle(c, 3, C.yellow, fill: true);
          s.line(const Offset(222, 30), Offset(222, 85 + y), C.dim, 2);
          s.line(const Offset(178, 30), Offset(178, 85 - y), C.dim, 2);
          final a = 12 + 5 * sqrt(s['m_1']), b = 12 + 5 * sqrt(s['m_2']);
          s.block(Rect.fromCenter(center: Offset(222, 85 + y + a / 2), width: a * 1.3, height: a), C.orange, 'm_1');
          s.block(Rect.fromCenter(center: Offset(178, 85 - y + b / 2), width: b * 1.3, height: b), C.blue, 'm_2');
          vals(s, ['a', 'F']);
        },
      ),
    ],
  ),
  en(
    'mech.rolling',
    Cat.mechanics,
    Level.school,
    'Триене при търкаляне|Rolling resistance',
    'Търкалянето среща много по-малко съпротивление от плъзгането, защото се деформира само малка зона на контакта.|Rolling meets far less resistance than sliding because only a small contact zone deforms.',
    'Емпиричен модел за твърдо колело върху хоризонтален път.|Empirical model for a firm wheel on a level road.',
    limits: 'C зависи от гумата, налягането, пътя и скоростта; не е универсална константа.|C depends on the tyre, pressure, road and speed; it is not a universal constant.',
    src: 'cp:5 up1:11',
    formula: r'F_r = C N',
    tags: 'гума колело влак съпротивление',
    demos: [
      sc(
        '''
        m|маса|mass|kg|1200|10|3000
        C|коефициент на търкаляне|rolling coefficient||0.012|0.001|0.05
        μ|коефициент на плъзгане|sliding coefficient||0.7|0.05|1
        g|земно ускорение|gravitational acceleration|m/s²|9.81|1.6|25''',
        r'''
        N|нормална сила|normal force|N|m g
        F_r|сила при търкаляне|rolling force|N|C N
        F_s|сила при плъзгане|sliding force|N|μ N
        n|отношение|ratio||\frac{F_s}{F_r}''',
        x: 'C',
        y: 'F_r',
        draw: (s) {
          s.ground(128);
          final x = 90 + 25 * sin(s.t * .8), a = x / 24;
          s.circle(Offset(x, 104), 24, C.blue, w: 5);
          for (var i = 0; i < 3; i++) {
            s.line(Offset(x, 104), Offset(x + 21 * cos(a + i * 2.1), 104 + 21 * sin(a + i * 2.1)), C.steel, 2);
          }
          s.arrow(Offset(x, 128), Offset(x - 14, 128), C.red, label: 'F_r');
          final b = 280 + 25 * sin(s.t * .8);
          s.block(Rect.fromLTWH(b - 26, 88, 52, 40), C.steel);
          s.arrow(Offset(b - 26, 124), Offset(b - 100, 124), C.red, label: 'F_s');
          vals(s, ['F_r', 'F_s', 'n']);
        },
      ),
    ],
  ),
  en(
    'mech.dalembert',
    Cat.mechanics,
    Level.advanced,
    'Принцип на Даламбер|D’Alembert’s principle',
    'Движението се разглежда като равновесие, ако към силите се добави инерционната −ma. Идеалните връзки не вършат виртуална работа.|Motion is treated as equilibrium when the inertial force −ma is added. Ideal constraints do no virtual work.',
    'Идеални (без триене) връзки и съвместими с тях виртуални премествания.|Ideal (frictionless) constraints and virtual displacements compatible with them.',
    src: 'feyn up1:6',
    formula: r'\text{∑} (F_i - m_i a_i) · δr_i = 0'.replaceAll(r'\text{∑}', '∑'),
    tags: 'виртуална работа инерционна сила връзки',
    demos: [
      sc(
        r'''
        m_1|тяло върху наклона|body on the incline|kg|3|0.1|10
        m_2|висящо тяло|hanging body|kg|2|0.1|10
        α|ъгъл на наклона|incline angle|°|30|0|80
        δs|виртуално преместване|virtual displacement|mm|1|0.1|10
        g|земно ускорение|gravitational acceleration|m/s²|9.81|1.6|25'''
            .replaceAll('δs', r's'),
        r'''
        a|ускорение от принципа|acceleration from the principle|m/s²|\frac{g (m_2 - m_1 \sin α)}{m_1 + m_2}
        A_1|виртуална работа върху m₁|virtual work on m₁|J|(-m_1 g \sin α - m_1 a) s
        A_2|виртуална работа върху m₂|virtual work on m₂|J|(m_2 g - m_2 a) s
        #Сборът е нула|The sum is zero|A_1 + A_2 = 0|Опънът на нишката отпада, защото работата му върху двете тела се съкращава.|The string tension drops out because its work on the two bodies cancels.''',
        x: 'α',
        y: 'a',
        draw: (s) {
          final al = s['α'], p = const Offset(70, 135), t = p + Offset(170, -170 * tan(al)) * min(1, .62 / max(tan(al), .01));
          s.poly([p, Offset(t.dx, 135), t], C.steel, close: true);
          final u = (t - p) / (t - p).distance, n = Offset(u.dy, -u.dx), q = 14 * sin(s.t);
          final c = p + u * ((t - p).distance * .5 + q) + n * 13;
          s.poly([c - u * 16 - n * 12, c + u * 16 - n * 12, c + u * 16 + n * 12, c - u * 16 + n * 12], C.blue, close: true, fill: true);
          s.line(c + u * 16, t + n * 13, C.dim, 2);
          final y = max(t.dy + 26, 40) - q;
          s.line(t + n * 13, Offset(t.dx + 22, t.dy), C.dim, 2);
          s.line(Offset(t.dx + 22, t.dy), Offset(t.dx + 22, y), C.dim, 2);
          s.block(Rect.fromLTWH(t.dx + 8, y, 28, 24), C.orange);
          vals(s, ['a', 'A_1', 'A_2'], at: const Offset(290, 40));
        },
      ),
    ],
  ),
  en(
    'mech.lagrange',
    Cat.mechanics,
    Level.advanced,
    'Лагранжева механика|Lagrangian mechanics',
    'От разликата между кинетичната и потенциалната енергия следват уравненията на движение във всякакви координати. Двойното махало е пример, при който движението става хаотично.|The difference of kinetic and potential energy yields the equations of motion in any coordinates. The double pendulum is an example with chaotic motion.',
    'Консервативна система с идеални връзки, L = T − V. Равни маси и дължини.|Conservative system with ideal constraints, L = T − V. Equal masses and lengths.',
    src: 'feyn strogatz',
    formula: r'\frac{d}{dt} \frac{∂L}{∂q′} = \frac{∂L}{∂q}',
    tags: 'двойно махало хаос действие обобщени координати',
    demos: [
      sc(
        '''
        α|начален ъгъл на горното|initial upper angle|°|100|-170|170
        β|начален ъгъл на долното|initial lower angle|°|20|-170|170
        m|маса на всяко тяло|mass of each body|kg|1|0.1|5
        l|дължина на всяко рамо|length of each arm|m|1|0.3|2
        g|земно ускорение|gravitational acceleration|m/s²|9.81|1.6|25''',
        r'''
        #Лагранжиан|Lagrangian|L = T - V
        V|потенциална енергия в началото|initial potential energy|J|-m g l (2 \cos α + \cos β)|Нулата е на височината на оста. Тялото тръгва от покой.|Zero is at pivot height. The system starts from rest.
        ω|честота на едно рамо|frequency of a single arm|rad/s|\sqrt{\frac{g}{l}}
        #Енергията се запазва|Energy is conserved|T + V = \t{const}''',
        draw: (s) {
          const o = Offset(200, 140);
          final a = s.y[0], b = s.y[1], k = 62.0;
          final p = o + Offset(sin(a), cos(a)) * k, q = p + Offset(sin(b), cos(b)) * k;
          s.line(o, p, C.dim, 3);
          s.line(p, q, C.dim, 3);
          s.circle(o, 4, C.yellow, fill: true);
          s.ball(p, 9, C.blue);
          s.ball(q, 9, C.orange);
          final m = s['m'], l = s['l'], g = s['g'], u = s.y[2], v = s.y[3];
          final T = m * l * l * (u * u + .5 * v * v + u * v * cos(a - b)), V = -m * g * l * (2 * cos(a) + cos(b));
          s.text('T = ${fq(T, 'J', 4)}', const Offset(12, 18), c: C.blue);
          s.text('V = ${fq(V, 'J', 4)}', const Offset(12, 34), c: C.orange);
          s.text('L = T − V = ${fq(T - V, 'J', 4)}', const Offset(12, 50), c: C.yellow);
          s.text('T + V = ${fq(T + V, 'J', 4)}', const Offset(12, 66), c: C.dim);
          s.caption(tr('Малка промяна в началото → съвсем друго движение', 'A tiny initial change → a very different motion'));
        },
        ode: OdeModel((v) => [v['α'], v['β'], 0, 0], (v) {
          final w = v['g'] / v['l'];
          return (t, y) {
            final d = y[0] - y[1], c = cos(d), n = sin(d), u = y[2] * y[2], v = y[3] * y[3], det = 2 - c * c;
            return [
              y[2],
              y[3],
              (-2 * w * sin(y[0]) - v * n - c * (-w * sin(y[1]) + u * n)) / det,
              (2 * (-w * sin(y[1]) + u * n) - c * (-2 * w * sin(y[0]) - v * n)) / det,
            ];
          };
        }, .002),
      ),
    ],
  ),
  en(
    'mech.hamilton',
    Cat.mechanics,
    Level.advanced,
    'Хамилтонова механика|Hamiltonian mechanics',
    'Състоянието е точка (q, p) във фазовото пространство. При махалото затворените криви са люлеене, отворените – въртене.|The state is a point (q, p) in phase space. For a pendulum closed curves are swinging and open ones are rotation.',
    'H = T + V: стандартна консервативна система. Махало без триене.|H = T + V: standard conservative system. Frictionless pendulum.',
    src: 'feyn strogatz',
    formula: r'q′ = \frac{∂H}{∂p},  p′ = -\frac{∂H}{∂q}',
    tags: 'фазово пространство импулс сепаратриса махало',
    demos: [
      sc(
        '''
        q|начален ъгъл|initial angle|°|60|-179|179
        p|начален импулс|initial angular momentum|kg·m²/s|0|-10|10
        m|маса|mass|kg|1|0.2|3
        l|дължина|length|m|1|0.3|2
        g|земно ускорение|gravitational acceleration|m/s²|9.81|1.6|25''',
        r'''
        H|хамилтониан (енергия)|Hamiltonian (energy)|J|\frac{p^2}{2 m l^2} + m g l (1 - \cos q)
        H_s|енергия на сепаратрисата|separatrix energy|J|2 m g l|Под тази енергия махалото се люлее, над нея – върти се.|Below this energy the pendulum swings, above it rotates.''',
        draw: (s) {
          final I = s['m'] * sq(s['l']), v = s['m'] * s['g'] * s['l'], pm = sqrt(2 * I * max(s['H'], 2 * v)) * 1.25;
          final pl = s.plot(const Rect.fromLTWH(56, 30, 330, 230), -180, 180, -pm, pm, x: 'q, °', y: 'p, kg·m²/s');
          for (final k in [.25, .8, 2.0, 3.2]) {
            double f(double q) => sqrt(2 * I * max(k * v - v * (1 - cos(q * pi / 180)), -0.0));
            pl.fn((q) => k * v < v * (1 - cos(q * pi / 180)) ? double.nan : f(q), k == 2 ? C.red.withValues(alpha: .7) : C.grid, w: 1.2);
            pl.fn((q) => k * v < v * (1 - cos(q * pi / 180)) ? double.nan : -f(q), k == 2 ? C.red.withValues(alpha: .7) : C.grid, w: 1.2);
          }
          var q = s.y[0] * 180 / pi;
          q = (q + 180) % 360 - 180;
          pl.dot(q, s.y[1], C.yellow, guides: true);
          const o = Offset(338, 66);
          s.line(o, o + Offset(sin(s.y[0]), cos(s.y[0])) * 28, C.dim, 2);
          s.ball(o + Offset(sin(s.y[0]), cos(s.y[0])) * 28, 6, C.orange);
          s.text(s.val('H'), const Offset(90, 14), c: C.yellow);
          s.text(s.val('H_s'), const Offset(260, 14), c: C.red);
        },
        ode: OdeModel((v) => [v['q'], v['p']], (v) {
          final I = v['m'] * sq(v['l']), k = v['m'] * v['g'] * v['l'];
          return (t, y) => [y[1] / I, -k * sin(y[0])];
        }, .002),
      ),
    ],
  ),
  en(
    'mech.noether',
    Cat.mechanics,
    Level.advanced,
    'Теорема на Ньотер|Noether’s theorem',
    'На всяка непрекъсната симетрия на действието отговаря запазваща се величина: време – енергия, преместване – импулс, завъртане – момент на импулса.|Every continuous symmetry of the action has a conserved quantity: time – energy, translation – momentum, rotation – angular momentum.',
    'Непрекъсната симетрия на действието. Тяло в поле kx²/2 + k(1+ε)y²/2.|Continuous symmetry of the action. A body in the potential kx²/2 + k(1+ε)y²/2.',
    limits: 'При ε = 0 полето е ротационно симетрично и L се запазва; при ε ≠ 0 – не.|For ε = 0 the field is rotationally symmetric and L is conserved; for ε ≠ 0 it is not.',
    src: 'feyn',
    formula: r'\frac{dL}{dt} = 0 ⇔ V(r, φ) = V(r)',
    tags: 'симетрия закон за запазване ньотер noether',
    demos: [
      sc(
        '''
        ε|нарушаване на симетрията|symmetry breaking||0|0|1
        k|коравина на полето|field stiffness|N/m|1|0.2|4
        m|маса|mass|kg|1|0.2|4
        x_0|начално отместване|initial displacement|m|1|0.2|1.5
        u_0|начална скорост|initial speed|m/s|0.6|0|1.5''',
        r'''
        L_0|начален момент на импулса|initial angular momentum|kg·m²/s|m x_0 u_0
        E|енергия (запазва се винаги)|energy (always conserved)|J|\frac{m u_0^2}{2} + \frac{k x_0^2}{2}
        #Въртящ момент|Torque|\frac{dL}{dt} = -k ε x y|Нула само при ротационна симетрия (ε = 0).|Zero only with rotational symmetry (ε = 0).''',
        rate: 1.5,
        draw: (s) {
          const o = Offset(120, 160);
          final e = s['ε'], pts = <Offset>[];
          final w = sqrt(s['k'] / s['m']), w2 = w * sqrt(1 + e);
          for (var i = 0; i <= 200; i++) {
            final t = s.t - i * .06;
            if (t < 0) break;
            pts.add(o + Offset(s['x_0'] * cos(w * t), -s['u_0'] / w2 * sin(w2 * t)) * 70);
          }
          for (final r in [.5, 1.0, 1.5]) {
            s.path(Path()..addOval(Rect.fromCenter(center: o, width: 140 * r, height: 140 * r / sqrt(1 + e))), C.grid);
          }
          s.poly(pts, C.blue);
          s.ball(o + Offset(s.y[0], -s.y[1]) * 70, 7, C.orange);
          final L = s['m'] * (s.y[0] * s.y[3] - s.y[1] * s.y[2]);
          s.text('L = ${fq(z0(L, 1e-6), 'kg·m²/s', 4)}', const Offset(245, 40), c: C.yellow, bold: true);
          s.text(s.val('L_0'), const Offset(245, 58), c: C.dim);
          s.text(s.val('E'), const Offset(245, 76), c: C.dim);
          final m = max(s['L_0'], .2), T = s.t % 12;
          final pl = s.plot(const Rect.fromLTWH(262, 130, 124, 110), 0, 12, -1.3 * m, 1.3 * m, x: 't, s', y: 'L');
          pl.fn((t) {
            final q = s.t - T + t;
            return s['m'] * (s['x_0'] * cos(w * q) * s['u_0'] * cos(w2 * q) + s['u_0'] / w2 * sin(w2 * q) * s['x_0'] * w * sin(w * q));
          }, e == 0 ? C.green : C.red);
          pl.vline(T, C.yellow);
        },
        ode: OdeModel((v) => [v['x_0'], 0, 0, v['u_0']], (v) {
          final a = v['k'] / v['m'], b = a * (1 + v['ε']);
          return (t, y) => [y[2], y[3], -a * y[0], -b * y[1]];
        }, .005),
      ),
    ],
  ),
  en(
    'mech.galilean',
    Cat.mechanics,
    Level.school,
    'Галилееви трансформации|Galilean transformation',
    'Координатите и скоростите в две отправни системи се различават само с движението на едната спрямо другата; времето е общо.|Coordinates and velocities in two frames differ only by the frames’ relative motion; time is common.',
    'Скорости много по-малки от c, успоредни оси, общо начало при t = 0.|Speeds much below c, parallel axes, common origin at t = 0.',
    limits: 'При големи скорости се използват Лоренцовите трансформации.|Use the Lorentz transformation at high speed.',
    src: 'up1:4 up3:5',
    formula: r"x' = x - v t,  t' = t",
    tags: 'отправна система относително движение влак',
    demos: [
      sc(
        '''
        x|координата в неподвижната система|coordinate in the rest frame|m|20|0|40
        u|скорост на тялото|body velocity|m/s|6|-10|10
        v|скорост на подвижната система|speed of the moving frame|m/s|4|-10|10
        t|време|time|s|3|0|5''',
        r'''
        x'|координата в подвижната система|coordinate in the moving frame|m|x - v t
        u'|скорост в подвижната система|velocity in the moving frame|m/s|u - v
        β|скорост спрямо c|speed relative to c||\frac{v}{c}
        #Релативистка поправка|Relativistic correction|u' = \frac{u - v}{1 - \frac{u v}{c^2}}|Поправката е от порядъка на uv/c² и тук е незабележима.|The correction is of order uv/c² and is negligible here.''',
        x: 't',
        y: "x'".replaceAll("'", '′'),
        draw: (s) {
          double q(double x) => 30 + x * 7;
          s.arrow(const Offset(20, 130), const Offset(385, 130), C.blue, label: 'x');
          final o = q(s['v'] * s['t']).clamp(12.0, 330.0);
          s.arrow(Offset(o, 84), Offset(o + 60, 84), C.orange, label: 'x′');
          s.line(Offset(o, 60), Offset(o, 104), C.orange, 2);
          final p = Offset(q(s['x']), 108);
          s.ball(p, 8, C.yellow);
          s.vec(p, s['u'] * 5, 0, C.green, label: 'u');
          s.text(s.val('x′'), const Offset(12, 16), c: C.yellow);
          s.text(s.val('u′'), const Offset(12, 32), c: C.green);
        },
      ),
    ],
  ),
  en(
    'mech.centrifugal',
    Cat.mechanics,
    Level.school,
    'Центробежна сила|Centrifugal force',
    'Във въртяща се отправна система върху неподвижното в нея тяло действа инерционна сила, насочена навън от оста.|In a rotating frame a body at rest in it experiences an inertial force directed away from the axis.',
    'Фиктивна сила: съществува само във въртящата се система.|Fictitious force: it exists only in the rotating frame.',
    limits: 'В неподвижната система тялото просто се нуждае от центростремителна сила.|In the inertial frame the body simply requires a centripetal force.',
    src: 'up1:6',
    formula: r'F = m ω^2 r',
    tags: 'центрофуга инерция въртене въртележка',
    demos: [
      sc(
        '''
        m|маса|mass|kg|2|0.1|10
        ω|ъглова скорост|angular velocity|rad/s|3|0|10
        r|разстояние от оста|distance from the axis|m|0.8|0.1|2
        g|земно ускорение|gravitational acceleration|m/s²|9.81|1.6|25''',
        r'''
        F|центробежна сила|centrifugal force|N|m ω^2 r
        a|ускорение|acceleration|m/s²|ω^2 r
        n|претоварване|load factor (in g)||\frac{a}{g}
        φ|наклон на окачено тяло|tilt of a hanging body|°|\arctan \frac{a}{g}''',
        x: 'ω',
        y: 'F',
        rate: .5,
        draw: (s) {
          const o = Offset(110, 82);
          s.circle(o, 66, C.steel, w: 2);
          final a = s['ω'] * s.t, k = 60 * s['r'] / 2 + 6, u = Offset(cos(a), sin(a));
          s.line(o, o + u * k, C.line, 2);
          s.ball(o + u * k, 8, C.blue);
          final f = min(s['F'] * .6, 40);
          s.arrow(o + u * k, o + u * (k + 10 + f), C.red, label: 'F');
          s.circle(o, 3, C.yellow, fill: true);
          const h = Offset(300, 20);
          s.line(const Offset(260, 20), const Offset(340, 20), C.line, 3);
          final f2 = s['φ'], e = h + Offset(sin(f2), cos(f2)) * 80;
          s.line(h, const Offset(300, 110), C.line, 1, true);
          s.line(h, e, C.dim, 2);
          s.ball(e, 8, C.orange);
          s.text(s.val('φ'), const Offset(300, 128), align: 0, c: C.orange);
          vals(s, ['F', 'n']);
        },
      ),
    ],
  ),
  en(
    'mech.eulerRigid',
    Cat.mechanics,
    Level.advanced,
    'Ойлерови уравнения за твърдо тяло|Euler’s rigid-body equations',
    'Свободното въртене е устойчиво около осите с най-малък и най-голям инерционен момент и неустойчиво около средната.|Free rotation is stable about the axes of smallest and largest moment of inertia and unstable about the middle one.',
    'Главни оси, свързани с тялото; без външен момент.|Principal body axes; no external torque.',
    src: 'feyn strogatz',
    formula: r'I_1 ω_1′ = (I_2 - I_3) ω_2 ω_3',
    tags: 'джанибеков тенис ракета главни оси въртене',
    demos: [
      sc(
        '''
        I_1|главен момент 1|principal moment 1|kg·m²|1|0.5|5
        I_2|главен момент 2|principal moment 2|kg·m²|2|0.5|5
        I_3|главен момент 3|principal moment 3|kg·m²|3|0.5|5
        ω_1|начална ω₁|initial ω₁|rad/s|0.02|0|5
        ω_2|начална ω₂|initial ω₂|rad/s|4|0|5
        ω_3|начална ω₃|initial ω₃|rad/s|0.02|0|5''',
        r'''
        E|кинетична енергия (запазва се)|kinetic energy (conserved)|J|\frac{I_1 ω_1^2 + I_2 ω_2^2 + I_3 ω_3^2}{2}
        L|момент на импулса (запазва се)|angular momentum (conserved)|kg·m²/s|\sqrt{(I_1 ω_1)^2 + (I_2 ω_2)^2 + (I_3 ω_3)^2}
        a_1|начално ускорение ω₁′|initial acceleration ω₁′|rad/s²|\frac{(I_2 - I_3) ω_2 ω_3}{I_1}
        a_2|начално ускорение ω₂′|initial acceleration ω₂′|rad/s²|\frac{(I_3 - I_1) ω_3 ω_1}{I_2}''',
        draw: (s) {
          final w = max(s['ω_1'], max(s['ω_2'], s['ω_3'])) * 1.6 + .1;
          final pl = s.plot(const Rect.fromLTWH(50, 34, 330, 210), 0, 12, -w, w, x: 't, s', y: 'ω, rad/s');
          final l = memo(
            'eulerRigid',
            [
              for (final k in ['I_1', 'I_2', 'I_3', 'ω_1', 'ω_2', 'ω_3']) s[k],
            ],
            () {
              var y = [s['ω_1'], s['ω_2'], s['ω_3']];
              final a = (s['I_2'] - s['I_3']) / s['I_1'], b = (s['I_3'] - s['I_1']) / s['I_2'], c = (s['I_1'] - s['I_2']) / s['I_3'];
              final out = <List<double>>[y];
              for (var i = 0; i < 1200; i++) {
                y = rk4((t, y) => [a * y[1] * y[2], b * y[2] * y[0], c * y[0] * y[1]], 0, y, .01);
                if (i % 4 == 3) out.add(y);
              }
              return out;
            },
          );
          for (final (i, c) in [C.blue, C.yellow, C.orange].indexed) {
            pl.pts([for (final (k, y) in l.indexed) (k * .04, y[i])], c);
            s.text('ω_${i + 1}', Offset(300 + i * 28, 16), c: c, bold: true);
          }
          pl.vline(s.t % 12, C.dim);
          s.caption(tr('Около средната ос тялото периодично се преобръща', 'About the middle axis the body periodically flips'));
        },
      ),
    ],
  ),
  en(
    'mech.lagrangePoints',
    Cat.relativity,
    Level.advanced,
    'Точки на Лагранж|Lagrange points',
    'В системата на две тела с кръгови орбити има пет места, където малко тяло остава неподвижно спрямо тях.|In a system of two bodies on circular orbits there are five places where a small body stays at rest relative to them.',
    'Кръгова ограничена задача за три тела; третото тяло има нищожна маса. Формулите за L1 и L2 са приближение за m ≪ M.|Circular restricted three-body problem; the third mass is negligible. The L1 and L2 formulas are approximations for m ≪ M.',
    limits: 'L1–L3 са неустойчиви. L4 и L5 са устойчиви, когато отношението на масите M/m е над около 24,96.|L1–L3 are unstable. L4 and L5 are stable when the mass ratio M/m exceeds about 24.96.',
    src: 'as up1:13',
    formula: r'r ≈ R \root{3}{\frac{m}{3 M}}',
    tags: 'орбита джеймс уеб троянски астероиди L1 L2',
    demos: [
      sc(
        '''
        M|маса на голямото тяло|mass of the large body|M☉|1|0.1|10
        m|маса на малкото тяло|mass of the small body|M⊕|1|0.1|5000|log
        R|разстояние между тях|distance between them|AU|1|0.1|10''',
        r'''
        r|разстояние до L1 и L2|distance to L1 and L2|m|R \root{3}{\frac{m}{3 M}}|Радиус на Хил около малкото тяло.|Hill radius around the small body.
        k|отношение на масите|mass ratio||\frac{M}{m}
        T|обиколен период|orbital period|s|2 π \sqrt{\frac{R^3}{G (M + m)}}''',
        x: 'm',
        y: 'r',
        draw: (s) {
          const o = Offset(200, 84);
          final a = .25 * s.t, k = 58.0;
          Offset at(double r, double f) => o + Offset(cos(a + f), sin(a + f)) * r;
          s.circle(o, k, C.grid);
          s.ball(o, 11, C.yellow, 'M');
          s.ball(at(k, 0), 6, C.blue, 'm');
          final h = max(k * s['r'] / s['R'], 11).clamp(0, 30).toDouble();
          for (final (n, p) in [('L1', at(k - h, 0)), ('L2', at(k + h, 0)), ('L3', at(k, pi)), ('L4', at(k, -pi / 3)), ('L5', at(k, pi / 3))]) {
            s.circle(p, 3, C.green, fill: true);
            s.text(n, p + const Offset(5, -7), c: C.green, size: 9.5);
          }
          vals(s, ['r']);
          s.text(tr('L1, L2: не в мащаб', 'L1, L2: not to scale'), const Offset(390, 16), align: 1, c: C.dim, size: 9.5);
        },
      ),
    ],
  ),
  en(
    'mech.fatigue',
    Cat.mechanics,
    Level.university,
    'Умора на материала (Баскин)|Material fatigue (Basquin)',
    'При много повторения детайл се чупи при напрежение, далеч под якостта при еднократно натоварване.|After many cycles a part breaks at a stress far below its single-load strength.',
    'Високоцикловa умора, нулево средно напрежение; σ_f и b са от опити с конкретния материал.|High-cycle fatigue, zero mean stress; σ_f and b come from tests of the given material.'
        .replaceAll('цикловa', 'циклова'),
    limits: 'Не се използва за безопасно оразмеряване без данни за детайла, повърхността и средата.|Not for safety-critical sizing without data on the part, surface and environment.',
    src: 'callister:8',
    formula: r'σ_a = σ_f (2 N)^b',
    tags: 'цикли разрушаване вьолер wohler S-N крива',
    demos: [
      sc(
        r'''
        σ_f|коефициент на якост при умора|fatigue strength coefficient|MPa|900|200|2500
        b|показател на умора|fatigue exponent||-0.09|-0.15|-0.05
        N|брой цикли до разрушаване|cycles to failure||100000|1000|10000000|log''',
        r'''
        σ_a|амплитуда на напрежението|stress amplitude|Pa|σ_f (2 N)^b
        k|дял от σ_f|fraction of σ_f||\frac{σ_a}{σ_f}''',
        draw: (s) {
          final pl = s.plot(const Rect.fromLTWH(60, 120, 320, 140), 3, 7, 0, s['σ_f'] / 1e6 * .65, x: 'lg N', y: 'σ_a, MPa');
          pl.fn((x) => s['σ_f'] / 1e6 * pow(2 * pow(10, x), s['b']), C.teal);
          pl.dot(log(s['N']) / ln10, s['σ_a'] / 1e6, C.yellow, guides: true, label: s.q_('σ_a'));
          final d = 16 * sin(s.t * 4);
          s.wall(60, 30, 90);
          s.poly(
            [
              const Offset(60, 52),
              Offset(180, 52 + d * .4),
              Offset(300, 52 + d),
              Offset(300, 66 + d),
              Offset(180, 66 + d * .4),
              const Offset(60, 66),
            ],
            C.steel,
            close: true,
            fill: true,
          );
          s.arrow(Offset(290, 59 + d), Offset(290, 59 + d * 2.4), C.red);
          final c = min(1, (s.t % 8) / 7);
          s.line(const Offset(66, 53), Offset(66 + 3 * c, 53 + 11 * c), C.red, 2.4);
          vals(s, ['σ_a', 'k'], at: const Offset(310, 20));
        },
      ),
    ],
  ),
  en(
    'mech.hollomon',
    Cat.mechanics,
    Level.university,
    'Пластично уякчаване (Холомон)|Strain hardening (Hollomon)',
    'При пластична деформация металът става по-як: истинското напрежение расте като степен на деформацията.|During plastic deformation a metal gets stronger: true stress grows as a power of strain.',
    'Само за равномерната пластична деформация след провлачването, преди шийката.|Only for uniform plastic strain after yielding and before necking.',
    limits: 'Не важи в еластичната област, където е законът на Хук.|Not valid in the elastic region, where Hooke’s law applies.',
    src: 'callister:6',
    formula: r'σ = K ε^n',
    tags: 'метал якост деформация шийка',
    demos: [
      sc(
        r'''
        K|коефициент на якост|strength coefficient|MPa|530|100|2000
        n|показател на уякчаване|hardening exponent||0.26|0.05|0.55
        ε|истинска пластична деформация|true plastic strain||0.1|0.001|0.5''',
        r'''
        σ|истинско напрежение|true stress|Pa|K ε^n
        ε_n|деформация при начало на шийката|strain at necking||n|Условието на Консидер dσ/dε = σ дава ε = n.|Considère’s condition dσ/dε = σ gives ε = n.
        σ_e|инженерно напрежение|engineering stress|Pa|σ \e{-ε}''',
        x: 'ε',
        y: 'σ',
        draw: (s) {
          final e = s['ε'], neck = max(0, e - s['ε_n']) * 40, l = 110 * (1 + e), h = 34 / sqrt(1 + e);
          final x0 = 200 - l / 2, x1 = 200 + l / 2;
          s.poly(
            [
              Offset(x0, 76 - h / 2),
              Offset(200, 76 - h / 2 + neck),
              Offset(x1, 76 - h / 2),
              Offset(x1, 76 + h / 2),
              Offset(200, 76 + h / 2 - neck),
              Offset(x0, 76 + h / 2),
            ],
            C.steel,
            close: true,
            fill: true,
          );
          s.arrow(Offset(x0, 76), Offset(x0 - 45, 76), C.red, label: 'F');
          s.arrow(Offset(x1, 76), Offset(x1 + 45, 76), C.red, label: 'F');
          vals(s, ['σ', 'σ_e']);
          if (e > s['ε_n']) s.text(tr('над границата за равномерна деформация', 'beyond uniform strain'), const Offset(200, 128), align: 0, c: C.red);
        },
      ),
    ],
  ),
  en(
    'fl.darcy',
    Cat.fluids,
    Level.university,
    'Закон на Дарси|Darcy’s law',
    'Дебитът през пореста среда е пропорционален на разликата в наляганията и на проницаемостта.|Flow through a porous medium is proportional to the pressure difference and the permeability.',
    'Бавно ламинарно течение през еднородна наситена среда, хоризонтално.|Slow laminar flow through a uniform saturated medium, horizontal.',
    src: 'white:9',
    formula: r'Q = \frac{k A Δp}{η L}',
    tags: 'филтрация почва пясък филтър подпочвени води',
    demos: [
      sc(
        r'''
        k|проницаемост|permeability|m²|1e-11|1e-14|1e-9|log
        A|сечение|cross-section|m²|0.01|0.0001|1|log
        Δp|разлика в налягането|pressure difference|kPa|20|0|200
        η|вискозитет|viscosity|Pa·s|0.001|0.0002|0.1|log
        L|дължина|length|m|0.5|0.05|5''',
        r'''
        Q|дебит|flow rate|m³/s|\frac{k A Δp}{η L}
        q|скорост на филтрация|Darcy flux|m/s|\frac{Q}{A}|Скоростта в самите пори е по-голяма – дели се на порестостта.|The speed in the pores is larger – divide by the porosity.''',
        x: 'Δp',
        y: 'Q',
        draw: (s) {
          s.rect(const Rect.fromLTWH(70, 48, 260, 70), C.steel);
          for (var i = 0; i < 60; i++) {
            s.circle(Offset(78 + rnd(i) * 244, 54 + rnd(i, 3) * 58), 5 + 4 * rnd(i, 5), C.orange.withValues(alpha: .35), fill: true);
          }
          final v = 10 + 50 * clampLog(s['q'], 1e-7, 1e-2);
          for (var i = 0; i < 24; i++) {
            final x = (rnd(i, 7) * 300 + v * s.t * (s['Δp'] == 0 ? 0 : 1)) % 300;
            s.circle(Offset(50 + x, 54 + rnd(i, 8) * 58 + 4 * sin(x * .2 + i)), 2.2, C.blue, fill: true);
          }
          s.arrow(const Offset(20, 83), const Offset(62, 83), C.blue, label: 'Q');
          vals(s, ['Q', 'q']);
        },
      ),
    ],
  ),
  en(
    'fl.dalembert',
    Cat.fluids,
    Level.university,
    'Парадокс на Даламбер|D’Alembert’s paradox',
    'В идеален флуид налягането отпред и отзад на тялото се уравновесява и съпротивлението е нула. В действителност вискозността откъсва потока.|In an ideal fluid the pressures in front of and behind a body balance and drag is zero. In reality viscosity makes the flow separate.',
    'Стационарно потенциално течение на невискозен несвиваем флуид около цилиндър.|Steady potential flow of an inviscid incompressible fluid past a cylinder.',
    limits:
        'Не описва реално тяло; показва защо е нужен граничният слой.|It does not describe a real body; it shows why the boundary layer is needed.',
    src: 'white:8',
    formula: r'c_p = 1 - 4 \sin^2 θ',
    tags: 'цилиндър налягане съпротивление идеален флуид',
    demos: [
      sc(
        r'''
        v|скорост на потока|free-stream speed|m/s|10|1|50
        ρ|плътност|density|kg/m³|1.2|0.5|1000|log
        θ|ъгъл от предната точка|angle from the front point|°|60|0|180''',
        r'''
        u|скорост по повърхността|surface speed|m/s|2 v \sin θ
        c_p|коефициент на налягане|pressure coefficient||1 - 4 \sin^2 θ
        Δp|разлика спрямо налягането далеч|pressure relative to far field|Pa|\frac{ρ v^2}{2} c_p
        #Съпротивление|Drag|F = -∫ p \cos θ dS = 0|c_p(θ) = c_p(180° − θ): приносите се съкращават.|c_p(θ) = c_p(180° − θ): the contributions cancel.''',
        x: 'θ',
        y: 'c_p',
        draw: (s) {
          const o = Offset(200, 82);
          const r = 28.0;
          for (final y0 in [-42.0, -26.0, -12.0, -3.0, 3.0, 12.0, 26.0, 42.0]) {
            final pts = <Offset>[];
            for (var x = -190.0; x <= 190; x += 5) {
              // ψ = y(1 − r²/(x²+y²)) = y₀
              var a = y0.sign * (x.abs() < r ? sqrt(r * r - x * x) : 0) + y0.sign * 1e-6, b = y0.sign * 130;
              for (var i = 0; i < 40; i++) {
                final m = (a + b) / 2, f = m * (1 - r * r / (x * x + m * m)) - y0;
                f * y0.sign > 0 ? b = m : a = m;
              }
              pts.add(o + Offset(x, -(a + b) / 2));
            }
            s.poly(pts, C.blue.withValues(alpha: .6), w: 1.2);
            final k = (s.t * 14 + rnd(y0.toInt() + 70) * 70) % (pts.length - 1);
            s.circle(Offset.lerp(pts[k.floor()], pts[k.floor() + 1], k - k.floor())!, 2, C.text, fill: true);
          }
          s.circle(o, r, C.steel, fill: true);
          final p = o + Offset(-cos(s['θ']), -sin(s['θ'])) * r;
          s.circle(p, 4, C.yellow, fill: true);
          vals(s, ['c_p', 'Δp']);
        },
      ),
    ],
  ),
  en(
    'fl.euler',
    Cat.fluids,
    Level.advanced,
    'Ойлерови уравнения за идеален флуид|Euler equations of an ideal fluid',
    'Ускорението на всяка частица флуид идва от спада на налягането. В стесняваща се тръба флуидът се ускорява, макар течението да е стационарно.|The acceleration of every fluid element comes from the pressure drop. In a narrowing pipe the fluid accelerates although the flow is steady.',
    'Невискозен несвиваем флуид, без обемни сили; едномерно стационарно течение.|Inviscid incompressible fluid, no body forces; one-dimensional steady flow.',
    src: 'white:4',
    formula: r'\frac{∂u}{∂t} + (u · ∇) u = -\frac{∇p}{ρ}',
    tags: 'конвективно ускорение дюза непрекъснатост',
    demos: [
      sc(
        r'''
        u_1|скорост на входа|inlet speed|m/s|2|0.1|10
        A_1|сечение на входа|inlet area|cm²|40|10|100
        A_2|сечение на изхода|outlet area|cm²|15|5|100
        L|дължина на прехода|transition length|m|0.5|0.1|2
        ρ|плътност|density|kg/m³|1000|1|1500''',
        r'''
        u_2|скорост на изхода|outlet speed|m/s|\frac{u_1 A_1}{A_2}|Уравнение на непрекъснатостта.|Continuity equation.
        Δp|спад на налягането|pressure drop|Pa|\frac{ρ (u_2^2 - u_1^2)}{2}|Интеграл на уравнението по токова линия.|The equation integrated along a streamline.
        a|средно конвективно ускорение|mean convective acceleration|m/s²|\frac{Δp}{ρ L}''',
        x: 'A_2',
        y: 'Δp',
        draw: (s) {
          double h(double x) {
            final k = smooth(130, 270, x);
            return 5 + .5 * lerp(s['A_1'], s['A_2'], k) * 1e4;
          }

          for (final d in [-1.0, 1.0]) {
            s.poly([for (var x = 20.0; x <= 380; x += 6) Offset(x, 84 + d * h(x))], C.line, w: 2.5);
          }
          final q = s['u_1'] * s['A_1'] * 1e4;
          final path = memo('flEuler', [s['u_1'], s['A_1'], s['A_2']], () {
            final l = <double>[20];
            while (l.last < 380 && l.length < 4000) {
              l.add(l.last + max(.25, q / ((h(l.last) - 5) * 2) * .5));
            }
            return l;
          });
          for (var i = 0; i < 40; i++) {
            final k = ((rnd(i) * path.length + s.t * 60) % (path.length - 1)).floor(), x = path[k];
            s.circle(Offset(x, 84 + (rnd(i, 4) * 2 - 1) * (h(x) - 3)), 2, C.blue, fill: true);
          }
          vals(s, ['Δp', 'u_2', 'a']);
        },
      ),
    ],
  ),
  en(
    'fl.faxen',
    Cat.fluids,
    Level.advanced,
    'Закон на Факсен|Faxén’s law',
    'Уточнява закона на Стокс: средната скорост на неравномерния поток върху сферата определя съпротивлението, а близка стена го увеличава.|It refines Stokes’ law: drag depends on the non-uniform flow averaged over the sphere, and a nearby wall increases it.',
    'Бавно вискозно течение (Re ≪ 1). Първият закон: F = 6πηa(⟨u⟩ − v). Поправката до стена е за движение успоредно на нея, a/h < 0,5.|Creeping flow (Re ≪ 1). First law: F = 6πηa(⟨u⟩ − v). The wall correction is for motion parallel to it, a/h < 0.5.',
    limits: 'Кривината на профила и близостта до стена са два различни ефекта и са показани поотделно.|Profile curvature and wall proximity are different effects and are shown separately.',
    src: 'white:7',
    formula: r'F = 6 π η a (u_0 + \frac{a^2}{6} ∇^2 u - v)',
    tags: 'стокс сфера стена съпротивление поазьой',
    demos: [
      sc(
        r'''
        η|вискозитет|viscosity|Pa·s|0.001|0.0005|1|log
        a|радиус на сферата|sphere radius|µm|10|1|50
        u_0|скорост на потока в центъра|flow speed at the centre|mm/s|1|0|5
        v|скорост на сферата|sphere speed|mm/s|0|-5|5
        b|полуширина на канала|channel half-width|µm|100|60|500
        h|разстояние до стената|distance to the wall|µm|120|100|500''',
        r'''
        k|∇²u на параболичния профил|∇²u of the parabolic profile|1/(m·s)|-\frac{2 u_0}{b^2}
        u_s|средна скорост върху сферата|flow speed averaged over the sphere|m/s|u_0 + \frac{a^2}{6} k
        F|съпротивителна сила далеч от стена|drag far from a wall|N|6 π η a (u_s - v)
        λ|увеличение близо до стена|wall enhancement||\frac{1}{1 - \frac{9 a}{16 h} + \frac{a^3}{8 h^3}}
        F_w|сила при неподвижен флуид до стена|drag in still fluid near a wall|N|-6 π η a v λ''',
        x: 'a',
        y: 'F',
        draw: (s) {
          s.line(const Offset(30, 30), const Offset(370, 30), C.line, 3);
          s.line(const Offset(30, 134), const Offset(370, 134), C.line, 3);
          for (var i = -4; i <= 4; i++) {
            final u = s['u_0'] * (1 - sq(i / 4.6));
            s.vec(Offset(60, 82 + i * 11), u * 1e3 * 14 + .1, 0, C.blue, w: 1.5);
          }
          final r = 52 * s['a'] / s['b'];
          s.ball(Offset(240 + 8 * sin(s.t), 82), max(4, r), C.orange);
          vals(s, ['F', 'λ', 'F_w'], at: const Offset(270, 48));
        },
      ),
    ],
  ),
  en(
    'fl.green',
    Cat.fluids,
    Level.advanced,
    'Закон на Грийн за вълните|Green’s law for waves',
    'Когато дълга вълна навлиза в плитка вода, тя се забавя и става по-висока.|When a long wave enters shallow water it slows down and grows taller.',
    'Дълга линейна вълна (λ ≫ h), бавно променяща се дълбочина и постоянна ширина, без разбиване и отражение.|Long linear wave (λ ≫ h), slowly varying depth and constant width, no breaking or reflection.',
    limits: 'Не важи близо до брега, където вълната се разбива.|Not valid near the shore where the wave breaks.',
    src: 'white:10',
    formula: r'A_2 = A_1 (\frac{h_1}{h_2})^{\frac{1}{4}}',
    tags: 'цунами плитководие бряг амплитуда',
    demos: [
      sc(
        r'''
        A_1|начална амплитуда|initial amplitude|m|0.5|0.1|2
        h_1|дълбочина в открито море|open-sea depth|m|4000|500|6000
        h_2|дълбочина близо до брега|depth near the coast|m|20|10|500|log
        g|земно ускорение|gravitational acceleration|m/s²|9.81|9.7|9.9''',
        r'''
        A_2|амплитуда в плитката вода|amplitude in shallow water|m|A_1 (\frac{h_1}{h_2})^{\frac{1}{4}}
        c_1|скорост в открито море|open-sea wave speed|m/s|\sqrt{g h_1}
        c_2|скорост в плитката вода|shallow-water speed|m/s|\sqrt{g h_2}''',
        x: 'h_2',
        y: 'A_2',
        draw: (s) {
          double d(double x) => lerp(70, 8 + 40 * s['h_2'] / s['h_1'], smooth(60, 360, x));
          final up = <Offset>[];
          var phase = 0.0;
          for (var x = 0.0; x <= 400; x += 3) {
            final h = d(x);
            phase += 3 * .12 * sqrt(70 / h);
            up.add(Offset(x, 72 - 6 * s['A_1'].clamp(.4, 1.2) * pow(70 / h, .25) * sin(phase - 2.2 * s.t)));
          }
          s.poly([...up, for (var x = 400.0; x >= 0; x -= 10) Offset(x, 74 + d(x))], C.water.withValues(alpha: .6), close: true, fill: true);
          s.poly(
            [for (var x = 0.0; x <= 400; x += 10) Offset(x, 74 + d(x)), const Offset(400, 150), const Offset(0, 150)],
            C.steel,
            close: true,
            fill: true,
          );
          vals(s, ['A_2']);
          s.text(s.val('c_1'), const Offset(12, 34), c: C.dim);
          s.text(s.val('c_2'), const Offset(388, 34), align: 1, c: C.dim);
        },
      ),
    ],
  ),
  en(
    'fl.jet',
    Cat.fluids,
    Level.school,
    'Импулсен поток и сила на струя|Momentum flux and jet force',
    'Струята действа с сила, равна на промяната на импулса ѝ за секунда. Обръщането на струята удвоява силата.|A jet exerts a force equal to its momentum change per second. Reversing the jet doubles the force.',
    'Свободна струя при атмосферно налягане върху неподвижна преграда, без загуби.|Free jet at atmospheric pressure on a fixed plate, no losses.',
    src: 'white:3',
    formula: r'F = ρ Q v (1 - \cos θ)',
    tags: 'пелтон турбина струя преграда ракета',
    demos: [
      sc(
        r'''
        ρ|плътност|density|kg/m³|1000|1|1500
        A|сечение на струята|jet area|cm²|5|0.5|50
        v|скорост|speed|m/s|15|1|50
        θ|ъгъл на отклонение|deflection angle|°|90|0|180''',
        r'''
        Q|дебит|flow rate|m³/s|A v
        F|сила по посока на струята|force along the jet|N|ρ Q v (1 - \cos θ)
        F_y|напречна сила|lateral force|N|-ρ Q v \sin θ
        P|мощност на струята|jet power|W|\frac{ρ Q v^2}{2}''',
        x: 'θ',
        y: 'F',
        draw: (s) {
          const o = Offset(210, 84);
          s.rect(const Rect.fromLTWH(20, 72, 50, 24), C.steel, fill: true);
          final a = s['θ'], u = Offset(cos(a), -sin(a));
          for (var i = 0; i < 46; i++) {
            final q = (i * 6 + s.t * 90) % 276, j = (rnd(i) - .5) * 12;
            final p = q < 140 ? Offset(70 + q, 84 + j) : o + u * (q - 140) + Offset(-u.dy, u.dx) * j;
            s.circle(p, 2.4, C.blue, fill: true);
          }
          s.path(Path()..addArc(Rect.fromCircle(center: o + Offset(-sin(a / 2) * 0, 0), radius: 13), -a / 2 - .8, 1.6), C.orange, w: 5);
          s.vec(o + const Offset(16, 0), min(90, s['F'] * .25), 0, C.red, label: 'F');
          vals(s, ['F', 'Q', 'P']);
        },
      ),
    ],
  ),
];
