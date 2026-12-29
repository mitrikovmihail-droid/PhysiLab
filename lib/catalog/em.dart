import '../electronics/circuit_sim.dart';
import '../electronics/schematic.dart';
import '../electronics/sp_layout.dart';
import 'dsl.dart';

const _pt = Tx('Точкови заряди във вакуум; покой.', 'Point charges in vacuum; at rest.');

/// Източник отляво, един товар отдясно и уреди – класическа схема за измерване.
Schematic measured(String type, String id, Map<String, double> p, {double u = 12, String srcType = 'vdc'}) => Schematic()
  ..add('U', srcType, 2, 6, rot: 1, p: {'U': u})
  ..add('A1', 'ammeter', 7, 2)
  ..add(id, type, 12, 6, rot: 1, p: p)
  ..add('V1', 'voltmeter', 20, 6, rot: 1)
  ..wire('2,4 2,2 5,2')
  ..wire('9,2 12,2')
  ..wire('12,2 12,4')
  ..wire('12,2 20,2 20,4')
  ..wire('20,8 20,10 12,10')
  ..wire('12,8 12,10')
  ..wire('12,10 2,10 2,8');

void _charge(Pen s, Offset o, double q, [double r = 13]) {
  s.ball(o, r, q >= 0 ? C.red : C.blue, q >= 0 ? '+' : '−');
}

/// Силови линии на система точкови заряди: списък (позиция, заряд).
List<List<Offset>> fieldLines(List<(Offset, double)> qs, {int per = 14}) {
  final out = <List<Offset>>[];
  Offset e(Offset p) {
    var x = 0.0, y = 0.0;
    for (final (o, q) in qs) {
      final d = p - o, r2 = d.distanceSquared + 1e-6, k = q / (r2 * sqrt(r2));
      x += d.dx * k;
      y += d.dy * k;
    }
    return Offset(x, y);
  }

  final pos = [
        for (final a in qs)
          if (a.$2 > 0) a,
      ],
      neg = [
        for (final a in qs)
          if (a.$2 < 0) a,
      ];
  final sp = pos.fold(0.0, (a, b) => a + b.$2), sn = neg.fold(0.0, (a, b) => a - b.$2);
  final src = sp >= sn ? pos : neg, dir = sp >= sn ? 1.0 : -1.0;
  final m = src.fold(0.0, (double a, b) => max(a, b.$2.abs()));
  for (final (o, q) in src) {
    final n = max(4, (per * q.abs() / m).roundToDouble()).round();
    for (var i = 0; i < n; i++) {
      final a = 2 * pi * (i + .5) / n;
      var p = o + Offset(cos(a), sin(a)) * 13;
      final l = [p];
      for (var k = 0; k < 420; k++) {
        final f = e(p), f1 = f.distance;
        if (f1 == 0) break;
        final mid = p + f / f1 * dir * 1.6, g = e(mid), g1 = g.distance;
        if (g1 == 0) break;
        p += g / g1 * dir * 3.2;
        l.add(p);
        if (p.dx < -60 || p.dx > 460 || p.dy < -60 || p.dy > 360) break;
        if (qs.any((z) => z.$1 != o && (z.$1 - p).distance < 12)) break;
      }
      out.add(dir > 0 ? l : l.reversed.toList());
    }
  }
  return out;
}

void drawLines(Pen s, List<List<Offset>> ls, Color c, double t, [double w = 1.1]) {
  for (final l in ls) {
    s.poly(l, c.withValues(alpha: .55), w: w);
    final n = l.length;
    if (n < 12) continue;
    // Стрелка по средата и движещ се маркер по посоката на полето.
    final i = (n * .45).floor(), a = l[i], b = l[i + 2 < n ? i + 2 : n - 1];
    s.arrow(a, a + (b - a) / max((b - a).distance, .01) * 6, c, w: 1.2);
    final j = ((t * 14 + 5) % n).floor();
    s.circle(l[j], 1.8, c, fill: true);
  }
}

/// Магнит с полюси; [flip] обръща полюсите.
void magnet(Pen s, Offset c, double w, double h, [bool flip = false]) {
  s.block(Rect.fromLTWH(c.dx - w / 2, c.dy - h / 2, w / 2, h), flip ? C.blue : C.red, flip ? 'S' : 'N');
  s.block(Rect.fromLTWH(c.dx, c.dy - h / 2, w / 2, h), flip ? C.red : C.blue, flip ? 'N' : 'S');
}

/// Поле „към нас“ (•) или „от нас“ (×) в правоъгълник.
void fieldMarks(Pen s, Rect r, bool out, [double step = 34, Color c = C.dim]) {
  for (var x = r.left + step / 2; x < r.right; x += step) {
    for (var y = r.top + step / 2; y < r.bottom; y += step) {
      final o = Offset(x, y);
      if (out) {
        s.circle(o, 4.5, c, w: .8);
        s.circle(o, 1.3, c, fill: true);
      } else {
        s.line(o.translate(-3, -3), o.translate(3, 3), c, 1);
        s.line(o.translate(-3, 3), o.translate(3, -3), c, 1);
      }
    }
  }
}

/// Поток на магнит (точков дипол) през навивка на разстояние x (отн. единици).
double _dipoleFlux(double x) => 1 / pow(1 + x * x, 1.5).toDouble();

final em = <Entry>[
  Entry(
    'em.ohm',
    Cat.em,
    Level.basic,
    const Tx('Закон на Ом', 'Ohm’s law'),
    const Tx(
      'Токът през участък от верига е право пропорционален на напрежението и обратно пропорционален на съпротивлението.',
      'The current through a circuit section is proportional to the voltage and inversely proportional to the resistance.',
    ),
    formula: r'I = \frac{U}{R}',
    tags: 'ом ток напрежение съпротивление ohm current voltage resistance',
    src: ['up2:9', 'cp:20'],
    cond: const Tx('Линеен (омов) проводник при постоянна температура.', 'Linear (ohmic) conductor at constant temperature.'),
    limits: const Tx(
      'Не важи за диоди, лампи с нажежаема жичка и други нелинейни елементи.',
      'Does not hold for diodes, filament lamps and other non-linear elements.',
    ),
    demos: [
      CircuitDemo(const Tx('Един резистор', 'Single resistor'), () => loop(r('R1', 100), p: const {'U': 12}), knobs: const ['U.U', 'R1.R']),
      CircuitDemo(
        const Tx('Измерване с амперметър и волтметър', 'Measuring with an ammeter and a voltmeter'),
        () => measured('resistor', 'R1', const {'R': 220}),
        knobs: const ['U.U', 'R1.R'],
      ),
      SceneDemo(
        [p('U', 'напрежение', 'voltage', 'V', 6, 0, 12), p('R', 'съпротивление', 'resistance', 'Ω', 6, 2, 50)],
        [o('I', 'ток', 'current', 'A', (v) => v['U'] / v['R']), o('P', 'мощност', 'power', 'W', (v) => v['U'] * v['I'])],
        (v) => [
          st(
            'Ток',
            'Current',
            r'I = \frac{U}{R}',
            'Наклонът на волт-амперната характеристика е 1/R.',
            'The slope of the current–voltage characteristic is 1/R.',
          ),
          st('Мощност', 'Power', r'P = U I'),
        ],
        (s) {
          // Микроскопична картина: електрони в кристална решетка.
          s.rect(const Rect.fromLTWH(20, 24, 360, 90), C.steel.withValues(alpha: .25), fill: true, round: 8);
          for (var i = 0; i < 12; i++) {
            for (var j = 0; j < 3; j++) {
              s.circle(
                Offset(38 + i * 29.5 + 1.6 * sin(s.t * 9 + i * 3 + j), 44 + j * 25 + 1.6 * cos(s.t * 8 + i + j * 4)),
                6,
                C.orange.withValues(alpha: .7),
                fill: true,
              );
            }
          }
          for (var i = 0; i < 26; i++) {
            final v = 8 + s['I'] * 16, x = 380 - (rnd(i) * 360 + v * s.t) % 360;
            s.circle(Offset(x, 32 + rnd(i, 2) * 74 + 4 * sin(s.t * 6 + i)), 3, C.blue, fill: true);
          }
          s.arrow(const Offset(60, 128), const Offset(140, 128), C.yellow, label: tr('I (техническа посока)', 'I (conventional)'));
          s.arrow(const Offset(380, 128), const Offset(320, 128), C.blue, label: 'e⁻');
          final pl = s.plot(const Rect.fromLTWH(60, 165, 280, 95), 0, 12, 0, 12 / s['R'], x: 'U, V', y: 'I, A');
          pl.fn((u) => u / s['R'], C.teal);
          pl.dot(s['U'], s['I'], C.yellow, guides: true, label: s.q_('I'));
        },
        title: const Tx('Микроскопична картина и характеристика', 'Microscopic view and characteristic'),
      ),
    ],
  ),
  Entry(
    'em.ohm_full',
    Cat.em,
    Level.school,
    const Tx('Закон на Ом за цялата верига', 'Ohm’s law for a complete circuit'),
    const Tx(
      'Реалният източник има вътрешно съпротивление, затова напрежението на изводите му пада при натоварване.',
      'A real source has internal resistance, so its terminal voltage drops under load.',
    ),
    formula: r'I = \frac{ℰ}{R + r}',
    tags: 'вътрешно съпротивление електродвижещо напрежение emf internal resistance обобщена',
    src: ['up2:10'],
    cond: const Tx('Източник с постоянни ЕДН и вътрешно съпротивление.', 'Source with constant EMF and internal resistance.'),
    demos: [
      CircuitDemo(
        const Tx('Батерия с товар', 'Battery with a load'),
        () => loop(r('R1', 5), src: 'E', type: 'battery', p: const {'U': 9, 'r': 1}),
        knobs: const ['E.U', 'E.r', 'R1.R'],
      ),
      SceneDemo(
        [
          p('ℰ', 'електродвижещо напрежение', 'electromotive force', 'V', 9, 1, 24),
          p('r', 'вътрешно съпротивление', 'internal resistance', 'Ω', 1, .1, 5),
          p('R', 'товар', 'load', 'Ω', 5, .1, 50, log: true),
        ],
        [
          o('I', 'ток', 'current', 'A', (v) => v['ℰ'] / (v['R'] + v['r'])),
          o('U', 'напрежение на изводите', 'terminal voltage', 'V', (v) => v['I'] * v['R']),
          o('P', 'мощност в товара', 'load power', 'W', (v) => v['U'] * v['I']),
          o('η', 'КПД', 'efficiency', '', (v) => v['U'] / v['ℰ']),
          o('I_k', 'ток на късо съединение', 'short-circuit current', 'A', (v) => v['ℰ'] / v['r']),
        ],
        (v) => [
          st('Ток във веригата', 'Circuit current', r'I = \frac{ℰ}{R + r}'),
          st('Напрежение на изводите', 'Terminal voltage', r'U = ℰ - I r'),
          st(
            'Мощност в товара',
            'Load power',
            r'P = I^2 R',
            'Максимална е при R = r, но тогава КПД е само 50 %.',
            'It is maximal at R = r, but then the efficiency is only 50 %.',
          ),
          st('Коефициент на полезно действие', 'Efficiency', r'η = \frac{R}{R + r}'),
          st('Ток на късо съединение', 'Short-circuit current', r'I_k = \frac{ℰ}{r}'),
        ],
        (s) {
          final a = s.plot(const Rect.fromLTWH(50, 40, 300, 80), 0, s['I_k'], 0, s['ℰ'], x: 'I, A', y: 'U, V');
          a.fn((i) => s['ℰ'] - i * s['r'], C.teal);
          a.fn((i) => i * s['R'], C.dim, w: 1, to: min(s['I_k'], s['ℰ'] / s['R']));
          a.dot(s['I'], s['U'], C.yellow, guides: true, label: s.q_('U'));
          final m = max(10 * s['r'], s['R'] * 1.2),
              b = s.plot(const Rect.fromLTWH(50, 170, 300, 85), 0, m, 0, sq(s['ℰ']) / (4 * s['r']) * 1.1, x: 'R, Ω', y: 'P, W');
          b.fn((x) => sq(s['ℰ'] / (x + s['r'])) * x, C.orange);
          b.vline(s['r'], C.dim, 'R = r');
          b.dot(s['R'], s['P'], C.yellow, label: s.q_('P'));
        },
        title: const Tx('Външна характеристика и мощност', 'Load line and power'),
      ),
    ],
  ),
  Entry(
    'em.kirchhoff1',
    Cat.em,
    Level.basic,
    const Tx('Първи закон на Кирхоф', 'Kirchhoff’s current law'),
    const Tx(
      'Сумата от токовете, влизащи във възел, е равна на сумата от излизащите. Зарядът не се натрупва и не изчезва.',
      'The sum of currents entering a node equals the sum leaving it. Charge neither accumulates nor disappears.',
    ),
    formula: r'∑ I_{in} = ∑ I_{out}',
    tags: 'възел kcl node ток',
    src: ['up2:10', 'sadiku'],
    cond: const Tx(
      'Квазистационарни токове: размерите на веригата са много по-малки от дължината на вълната.',
      'Quasi-steady currents: the circuit is much smaller than the wavelength.',
    ),
    demos: [
      CircuitDemo(
        const Tx('Три паралелни клона', 'Three parallel branches'),
        () => loop(Par([r('R1', 10), r('R2', 20), r('R3', 30)]), p: const {'U': 12}),
        knobs: const ['U.U', 'R1.R', 'R2.R', 'R3.R'],
      ),
      CircuitDemo(
        const Tx('Два последователни възела', 'Two consecutive nodes'),
        () => loop(
          Ser([
            r('R1', 4),
            Par([
              r('R2', 12),
              Ser([
                r('R3', 2),
                Par([r('R4', 8), r('R5', 8)]),
              ]),
            ]),
          ]),
          p: const {'U': 14},
        ),
        knobs: const ['U.U', 'R2.R', 'R4.R'],
      ),
    ],
  ),
  Entry(
    'em.kirchhoff2',
    Cat.em,
    Level.basic,
    const Tx('Втори закон на Кирхоф', 'Kirchhoff’s voltage law'),
    const Tx('Алгебричната сума на напреженията по всеки затворен контур е нула.', 'The algebraic sum of voltages around any closed loop is zero.'),
    formula: r'∑ U_k = 0',
    tags: 'контур kvl loop напрежение',
    src: ['up2:10', 'sadiku'],
    cond: const Tx('През контура няма изменящ се външен магнитен поток.', 'No changing external magnetic flux through the loop.'),
    demos: [
      CircuitDemo(
        const Tx('Един контур с три резистора', 'One loop with three resistors'),
        () => loop(Ser([r('R1', 2), r('R2', 3), r('R3', 5)]), p: const {'U': 20}),
        knobs: const ['U.U', 'R1.R', 'R2.R', 'R3.R'],
      ),
      CircuitDemo(
        const Tx('Два източника, два контура', 'Two sources, two loops'),
        () => Schematic()
          ..add('U1', 'vdc', 2, 6, rot: 1, p: {'U': 12})
          ..add('R1', 'resistor', 6, 2, p: {'R': 4})
          ..add('R3', 'resistor', 10, 6, rot: 1, p: {'R': 6})
          ..add('R2', 'resistor', 14, 2, p: {'R': 3})
          ..add('U2', 'vdc', 18, 6, rot: 1, p: {'U': 6})
          ..wire('2,4 2,2 4,2')
          ..wire('8,2 10,2')
          ..wire('10,2 12,2')
          ..wire('10,2 10,4')
          ..wire('16,2 18,2 18,4')
          ..wire('2,8 2,10 10,10')
          ..wire('10,8 10,10')
          ..wire('10,10 18,10 18,8'),
        knobs: const ['U1.U', 'U2.U', 'R1.R', 'R2.R', 'R3.R'],
      ),
    ],
  ),
  Entry(
    'em.coulomb',
    Cat.em,
    Level.basic,
    const Tx('Закон на Кулон', 'Coulomb’s law'),
    const Tx(
      'Силата между два точкови заряда е пропорционална на произведението им и обратно пропорционална на квадрата на разстоянието.',
      'The force between two point charges is proportional to their product and inversely proportional to the square of the distance.',
    ),
    formula: r'F = k_e \frac{|q_1 q_2|}{ε_r r^2}',
    tags: 'заряд електростатика electrostatic interaction взаимодействие',
    src: ['up2:5', 'codata'],
    cond: const Tx('Неподвижни точкови заряди в хомогенна среда.', 'Stationary point charges in a uniform medium.'),
    demos: [
      SceneDemo(
        [
          p('q_1', 'заряд 1', 'charge 1', 'µC', 2, -10, 10, scale: 1e-6),
          p('q_2', 'заряд 2', 'charge 2', 'µC', -3, -10, 10, scale: 1e-6),
          p('r', 'разстояние', 'distance', 'cm', 20, 5, 50, scale: .01),
          p('ε_r', 'относителна проницаемост', 'relative permittivity', '', 1, 1, 80, log: true),
        ],
        [
          o('F_0', 'сила във вакуум', 'force in vacuum', 'N', (v) => K.ke * (v['q_1'] * v['q_2']).abs() / sq(v['r'])),
          o('F', 'сила', 'force', 'N', (v) => v['F_0'] / v['ε_r']),
        ],
        (v) => [
          st('Сила във вакуум', 'Force in vacuum', r'F_0 = k_e \frac{|q_1 q_2|}{r^2}'),
          st(
            'Сила в средата',
            'Force in the medium',
            r'F = \frac{F_0}{ε_r}',
            v['q_1'] * v['q_2'] < 0 ? 'Разноименните заряди се привличат.' : 'Едноименните заряди се отблъскват.',
            v['q_1'] * v['q_2'] < 0 ? 'Unlike charges attract.' : 'Like charges repel.',
          ),
        ],
        (s) {
          final d = 60 + s['r'] * 440, a = Offset(200 - d / 2, 120), b = Offset(200 + d / 2, 120);
          final sg = s['q_1'] * s['q_2'] < 0 ? 1.0 : -1.0, f = s['F'] == 0 ? 0.0 : 12 + 40 * clamp01(log(s['F'] / .01) / log(1e5));
          s.line(a, b, C.grid, 1, true);
          s.vec(a, sg * min(f, sg > 0 ? d / 2 - 14 : 60), 0, C.yellow, label: 'F');
          s.vec(b, -sg * min(f, sg > 0 ? d / 2 - 14 : 60), 0, C.yellow, label: 'F');
          final w = 1.5 * sin(s.t * 5);
          _charge(s, a.translate(w * sg * .5, 0), s['q_1'], 10 + s['q_1'].abs() * 1e6);
          _charge(s, b.translate(-w * sg * .5, 0), s['q_2'], 10 + s['q_2'].abs() * 1e6);
          s.dim(Offset(a.dx, 156), Offset(b.dx, 156), 'r = ${fq(s['r'], 'm', 3)}');
          final pl = s.plot(
            const Rect.fromLTWH(70, 190, 260, 72),
            5,
            50,
            0,
            max(s['F'] * sq(s['r'] / .1), s['F'] * 1.15) + 1e-9,
            x: 'r, cm',
            y: 'F, N',
          );
          pl.fn((r) => s['F'] * sq(s['r'] * 100 / r), C.teal);
          pl.dot(s['r'] * 100, s['F'], C.yellow, guides: true);
          s.text(s.val('F'), const Offset(200, 30), align: 0, size: 14, bold: true, c: C.yellow);
        },
      ),
    ],
  ),
  Entry(
    'em.charge',
    Cat.em,
    Level.basic,
    const Tx('Електричен заряд и електричен ток', 'Electric charge and current'),
    const Tx(
      'Зарядът е кратен на елементарния заряд. Токът е зарядът, преминал през сечението за единица време.',
      'Charge is a multiple of the elementary charge. Current is the charge passing a cross-section per unit time.',
    ),
    formula: r'I = \frac{Q}{t}',
    tags: 'заряд електрони дрейф electron drift elementary charge',
    src: ['up2:5', 'up2:9', 'codata'],
    cond: const Tx('Метален проводник с постоянен ток; средна скорост на дрейфа.', 'Metal conductor with steady current; average drift speed.'),
    demos: [
      SceneDemo(
        [
          p('I', 'ток', 'current', 'A', 1, .01, 10, log: true),
          p('t', 'време', 'time', 's', 1, .1, 60),
          p('S', 'сечение', 'cross-section', 'mm²', 1.5, .1, 10, scale: 1e-6),
          p('n', 'концентрация на електрони', 'electron density', '10²⁸/m³', 8.5, 1, 20, scale: 1e28),
        ],
        [
          o('Q', 'пренесен заряд', 'charge carried', 'C', (v) => v['I'] * v['t']),
          o('N', 'брой електрони', 'number of electrons', '', (v) => v['Q'] / K.e),
          o('v_d', 'скорост на дрейфа', 'drift speed', 'm/s', (v) => v['I'] / (v['n'] * K.e * v['S'])),
        ],
        (v) => [
          st('Пренесен заряд', 'Charge carried', r'Q = I t'),
          st(
            'Брой електрони',
            'Number of electrons',
            r'N = \frac{Q}{e}',
            'Зарядът е квантуван: всеки електрон носи e.',
            'Charge is quantised: each electron carries e.',
          ),
          st(
            'Скорост на дрейфа',
            'Drift speed',
            r'v_d = \frac{I}{n e S}',
            'Електроните се придвижват бавно – сигналът се разпространява от електромагнитното поле.',
            'Electrons creep slowly – the signal is carried by the electromagnetic field.',
          ),
        ],
        (s) {
          final h = 40 + 14 * sqrt(s['S'] * 1e6), v = 10 + 26 * clampLog(s['I'], .01, 10);
          s.rect(Rect.fromLTRB(20, 130 - h / 2, 380, 130 + h / 2), C.orange.withValues(alpha: .22), fill: true, round: 6);
          s.rect(Rect.fromLTRB(20, 130 - h / 2, 380, 130 + h / 2), C.orange, round: 6);
          for (var i = 0; i < 44 * s.q.particles.clamp(.4, 1); i++) {
            // Хаотично топлинно движение + бавен дрейф.
            final x = 20 + ((rnd(i) * 360 - v * s.t) % 360 + 360) % 360 + 5 * sin(s.t * 11 + i * 2.1),
                y = 130 + (rnd(i, 3) - .5) * (h - 10) + 4 * cos(s.t * 13 + i);
            s.circle(Offset(x, y), 3.2, C.blue, fill: true);
            s.text('−', Offset(x, y), size: 7, align: 0);
          }
          s.line(Offset(200, 120 - h / 2), Offset(200, 140 + h / 2), C.yellow, 2, true);
          s.arrow(const Offset(240, 222), const Offset(330, 222), C.yellow, label: 'I');
          s.arrow(const Offset(160, 222), const Offset(90, 222), C.blue, label: 'v_d');
          s.text(s.val('N'), const Offset(200, 28), align: 0, bold: true, size: 13);
          s.text('v_d = ${fq(s['v_d'], 'm/s', 3)}', const Offset(200, 48), align: 0, c: C.blue);
          s.caption(tr('движението на електроните е силно ускорено', 'electron motion is greatly sped up'));
        },
      ),
    ],
  ),
  Entry(
    'em.efield',
    Cat.em,
    Level.school,
    const Tx('Електрично поле', 'Electric field'),
    const Tx(
      'Интензитетът на полето е силата върху единица положителен заряд. Полетата на отделните заряди се събират векторно.',
      'Field strength is the force on a unit positive charge. Fields of individual charges add as vectors.',
    ),
    formula: r'E = k_e \frac{|q|}{r^2}',
    tags: 'интензитет силови линии field lines dipole дипол',
    src: ['up2:5'],
    cond: _pt,
    demos: [
      SceneDemo(
        [
          p('q_1', 'заряд 1', 'charge 1', 'nC', 5, -10, 10, scale: 1e-9),
          p('q_2', 'заряд 2', 'charge 2', 'nC', -5, -10, 10, scale: 1e-9),
          p('d', 'разстояние между зарядите', 'charge separation', 'cm', 14, 6, 24, scale: .01),
          p('y', 'височина на точката над средата', 'height of the point above the midpoint', 'cm', 6, 1, 9, scale: .01),
        ],
        [
          o('r', 'разстояние до точката', 'distance to the point', 'm', (v) => sqrt(sq(v['d'] / 2) + sq(v['y']))),
          o('E_1', 'поле на заряд 1', 'field of charge 1', 'V/m', (v) => K.ke * v['q_1'].abs() / sq(v['r'])),
          o('E_2', 'поле на заряд 2', 'field of charge 2', 'V/m', (v) => K.ke * v['q_2'].abs() / sq(v['r'])),
          o('E_x', 'хоризонтална компонента', 'horizontal component', 'V/m', (v) => K.ke * (v['q_1'] - v['q_2']) * v['d'] / 2 / pow(v['r'], 3)),
          o('E_y', 'вертикална компонента', 'vertical component', 'V/m', (v) => K.ke * (v['q_1'] + v['q_2']) * v['y'] / pow(v['r'], 3)),
          o('E', 'резултантно поле', 'resultant field', 'V/m', (v) => sqrt(sq(v['E_x']) + sq(v['E_y']))),
        ],
        (v) => [
          st('Разстояние до точката', 'Distance to the point', r'r = \sqrt{(\frac{d}{2})^2 + y^2}'),
          st('Поле на заряд 1', 'Field of charge 1', r'E_1 = k_e \frac{|q_1|}{r^2}'),
          st('Поле на заряд 2', 'Field of charge 2', r'E_2 = k_e \frac{|q_2|}{r^2}'),
          st('Хоризонтална компонента', 'Horizontal component', r'E_x = \frac{k_e (q_1 - q_2) d}{2 r^3}'),
          st('Вертикална компонента', 'Vertical component', r'E_y = \frac{k_e (q_1 + q_2) y}{r^3}'),
          st('Резултантно поле', 'Resultant field', r'E = \sqrt{E_x^2 + E_y^2}'),
        ],
        (s) {
          final d = s['d'] * 1200, a = Offset(200 - d / 2, 160), b = Offset(200 + d / 2, 160);
          final q1 = s['q_1'] == 0 ? 1e-12 : s['q_1'], q2 = s['q_2'] == 0 ? -1e-12 : s['q_2'];
          drawLines(s, memo('ef', [q1, q2, d], () => fieldLines([(a, q1), (b, q2)])), C.teal, s.t);
          _charge(s, a, q1);
          _charge(s, b, q2);
          final t = Offset(200, 160 - s['y'] * 1200), k = 46 / max(1, max(s['E'], max(s['E_1'], s['E_2'])));
          final u1 = (t - a) / (t - a).distance * (q1 > 0 ? 1.0 : -1.0), u2 = (t - b) / (t - b).distance * (q2 > 0 ? 1.0 : -1.0);
          s.arrow(t, t + u1 * s['E_1'] * k, C.red, w: 1.6, label: 'E₁');
          s.arrow(t, t + u2 * s['E_2'] * k, C.blue, w: 1.6, label: 'E₂');
          s.arrow(t, t + Offset(s['E_x'], -s['E_y']) * k, C.yellow, w: 3, label: 'E');
          s.circle(t, 3.5, C.text, fill: true);
          s.text(s.val('E'), const Offset(12, 20), c: C.yellow, bold: true, size: 13);
        },
      ),
    ],
  ),
  Entry(
    'em.potential',
    Cat.em,
    Level.school,
    const Tx('Електричен потенциал', 'Electric potential'),
    const Tx(
      'Потенциалът е потенциалната енергия на единица заряд. Еквипотенциалните линии са перпендикулярни на силовите.',
      'Potential is the potential energy per unit charge. Equipotential lines are perpendicular to field lines.',
    ),
    formula: r'φ = k_e \frac{q}{r}',
    tags: 'напрежение еквипотенциални equipotential voltage',
    src: ['up2:7'],
    cond: const Tx('Точков заряд във вакуум; φ = 0 в безкрайност.', 'Point charge in vacuum; φ = 0 at infinity.'),
    demos: [
      SceneDemo(
        [
          p('q', 'заряд източник', 'source charge', 'nC', 5, -10, 10, scale: 1e-9),
          p('r_A', 'разстояние до A', 'distance to A', 'cm', 5, 3, 10, scale: .01),
          p('r_B', 'разстояние до B', 'distance to B', 'cm', 12, 6, 18, scale: .01),
          p('q_0', 'пробен заряд', 'test charge', 'nC', 1, -5, 5, scale: 1e-9),
        ],
        [
          o('φ_A', 'потенциал в A', 'potential at A', 'V', (v) => K.ke * v['q'] / v['r_A']),
          o('φ_B', 'потенциал в B', 'potential at B', 'V', (v) => K.ke * v['q'] / v['r_B']),
          o('U', 'напрежение A–B', 'voltage A–B', 'V', (v) => v['φ_A'] - v['φ_B']),
          o('A', 'работа на полето', 'work done by the field', 'J', (v) => v['q_0'] * v['U']),
        ],
        (v) => [
          st('Потенциал в A', 'Potential at A', r'φ_A = k_e \frac{q}{r_A}'),
          st('Потенциал в B', 'Potential at B', r'φ_B = k_e \frac{q}{r_B}'),
          st('Напрежение', 'Voltage', r'U = φ_A - φ_B'),
          st(
            'Работа при преместване A → B',
            'Work for moving A → B',
            r'A = q_0 U',
            'Не зависи от пътя между двете точки.',
            'It does not depend on the path between the points.',
          ),
        ],
        (s) {
          const c = Offset(150, 150);
          const k = 760.0;
          final f0 = s['φ_A'].abs() / 4;
          if (f0 > 0) {
            for (var i = 1; i <= 8; i++) {
              s.circle(c, K.ke * s['q'].abs() / (f0 * i) * k, C.violet.withValues(alpha: .25 + .05 * i), w: 1);
            }
          }
          for (var i = 0; i < 12; i++) {
            final a = i * pi / 6, u = Offset(cos(a), sin(a));
            s['q'] >= 0
                ? s.arrow(c + u * 15, c + u * 120, C.teal.withValues(alpha: .5), w: 1)
                : s.arrow(c + u * 120, c + u * 15, C.teal.withValues(alpha: .5), w: 1);
          }
          _charge(s, c, s['q']);
          final a = c + Offset(cos(-.7), sin(-.7)) * s['r_A'] * k, b = c + Offset(cos(.5), sin(.5)) * s['r_B'] * k;
          final f = smooth(0, 3, cyc(s.t, 4)), m = Offset.lerp(a, b, f)! + Offset(30 * sin(pi * f), 0);
          s.poly([for (var i = 0; i <= 20; i++) Offset.lerp(a, b, i / 20)! + Offset(30 * sin(pi * i / 20), 0)], C.dim, w: 1);
          s.circle(a, 4, C.yellow, fill: true);
          s.text('A', a.translate(-4, -13), bold: true);
          s.circle(b, 4, C.yellow, fill: true);
          s.text('B', b.translate(8, 10), bold: true);
          _charge(s, m, s['q_0'], 7);
          s.text(s.val('φ_A'), const Offset(300, 40), c: C.violet);
          s.text(s.val('φ_B'), const Offset(300, 60), c: C.violet);
          s.text(s.val('U'), const Offset(300, 80), c: C.yellow, bold: true);
          s.text(s.val('A'), const Offset(300, 100), c: C.teal);
        },
      ),
    ],
  ),
  Entry(
    'em.gauss',
    Cat.em,
    Level.university,
    const Tx('Закон на Гаус и електричен поток', 'Gauss’s law and electric flux'),
    const Tx(
      'Потокът на електричното поле през всяка затворена повърхност зависи само от заряда вътре.',
      'The electric flux through any closed surface depends only on the charge inside.',
    ),
    formula: r'Φ_E = ∮ \vec{E}·d\vec{S} = \frac{Q}{ε_0}',
    tags: 'поток flux затворена повърхност',
    src: ['up2:6'],
    cond: const Tx('Вакуум. Сферата е избрана заради симетрията.', 'Vacuum. The sphere is chosen for its symmetry.'),
    demos: [
      SceneDemo(
        [p('Q', 'заряд', 'charge', 'nC', 4, -10, 10, scale: 1e-9), p('r', 'радиус на повърхността', 'surface radius', 'cm', 8, 4, 12, scale: .01)],
        [
          o('Φ', 'електричен поток', 'electric flux', 'V·m', (v) => v['Q'] / K.eps0),
          o('S', 'площ на сферата', 'sphere area', 'm²', (v) => 4 * pi * sq(v['r'])),
          o('E', 'интензитет върху сферата', 'field on the sphere', 'V/m', (v) => v['Q'] / (4 * pi * K.eps0 * sq(v['r']))),
        ],
        (v) => [
          law('Закон на Гаус', 'Gauss’s law', r'∮ \vec{E}·d\vec{S} = \frac{Q}{ε_0}'),
          st(
            'Поток',
            'Flux',
            r'Φ = \frac{Q}{ε_0}',
            'Не зависи от радиуса: през всяка обхващаща повърхност преминават едни и същи линии.',
            'It does not depend on the radius: the same lines cross every enclosing surface.',
          ),
          st('Площ на сферата', 'Sphere area', r'S = 4 π r^2'),
          st('Интензитет', 'Field strength', r'E = \frac{Φ}{S}', 'Получава се законът на Кулон.', 'This gives Coulomb’s law.'),
        ],
        (s) {
          final o0 = const Offset(200, 150), R = s['r'] * 11, n = (4 + s['Q'].abs() * 1e9 * 2).round();
          for (var i = 0; i < n; i++) {
            final z = 1 - 2 * (i + .5) / n, a = i * 2.399963, q = sqrt(1 - z * z), d = [q * cos(a), q * sin(a), z];
            final x = s.p3(d[0] * 2.3, d[1] * 2.3, d[2] * 2.3, o: o0).$1, y = s.p3(d[0] * .25, d[1] * .25, d[2] * .25, o: o0).$1;
            s['Q'] >= 0 ? s.arrow(y, x, C.teal.withValues(alpha: .7), w: 1.2) : s.arrow(x, y, C.teal.withValues(alpha: .7), w: 1.2);
            final h = s.p3(d[0] * R, d[1] * R, d[2] * R, o: o0).$1;
            s.glow(h, 9, C.yellow, .5 + .3 * sin(s.t * 3 - i));
            s.circle(h, 2.4, C.yellow, fill: true);
          }
          s.circle(o0, R * 60, C.violet.withValues(alpha: .13), fill: true);
          s.circle(o0, R * 60, C.violet);
          for (final z in [-.5, 0.0, .5]) {
            s.poly(
              [for (var i = 0; i <= 48; i++) s.p3(R * sqrt(1 - z * z) * cos(i * pi / 24), R * sqrt(1 - z * z) * sin(i * pi / 24), z * R, o: o0).$1],
              C.violet.withValues(alpha: .35),
              w: .8,
            );
          }
          _charge(s, o0, s['Q']);
          s.text(s.val('Φ'), const Offset(12, 20), c: C.yellow, bold: true, size: 13);
          s.text(s.val('E'), const Offset(388, 20), c: C.teal, align: 1);
        },
        is3d: true,
      ),
    ],
  ),
  Entry(
    'em.capacitance',
    Cat.em,
    Level.school,
    const Tx('Електричен капацитет', 'Capacitance'),
    const Tx(
      'Капацитетът показва колко заряд се натрупва при даден потенциал. При плосък кондензатор той зависи от площта, разстоянието и диелектрика.',
      'Capacitance shows how much charge is stored per volt. For a parallel-plate capacitor it depends on area, gap and dielectric.',
    ),
    formula: r'C = ε_0 ε_r \frac{S}{d}',
    tags: 'кондензатор capacitor dielectric диелектрик',
    src: ['up2:8'],
    cond: const Tx(
      'Разстоянието между плочите е много по-малко от размерите им; крайните ефекти са пренебрегнати.',
      'The gap is much smaller than the plates; fringe effects are neglected.',
    ),
    demos: [
      SceneDemo(
        [
          p('S', 'площ на плочите', 'plate area', 'cm²', 100, 10, 200, scale: 1e-4),
          p('d', 'разстояние', 'gap', 'mm', 1, .2, 5, scale: 1e-3),
          p('ε_r', 'относителна проницаемост', 'relative permittivity', '', 4, 1, 20),
          p('U', 'напрежение', 'voltage', 'V', 100, 0, 500),
        ],
        [
          o('C', 'капацитет', 'capacitance', 'F', (v) => K.eps0 * v['ε_r'] * v['S'] / v['d']),
          o('Q', 'заряд', 'charge', 'C', (v) => v['C'] * v['U']),
          o('E', 'интензитет', 'field strength', 'V/m', (v) => v['U'] / v['d']),
          o('W', 'енергия', 'energy', 'J', (v) => v['C'] * sq(v['U']) / 2),
        ],
        (v) => [
          st('Капацитет', 'Capacitance', r'C = \frac{ε_0 ε_r S}{d}'),
          st('Заряд', 'Charge', r'Q = C U'),
          st(
            'Поле между плочите',
            'Field between the plates',
            r'E = \frac{U}{d}',
            'Между плочите има поле, но не тече ток.',
            'There is a field between the plates, but no current flows.',
          ),
          st('Натрупана енергия', 'Stored energy', r'W = \frac{C U^2}{2}'),
        ],
        (s) {
          final w = 100 + s['S'] * 1e4 * .9, g = 22 + s['d'] * 1e3 * 17, x0 = 200 - w / 2, x1 = 200 + w / 2, y0 = 140 - g / 2, y1 = 140 + g / 2;
          s.rect(Rect.fromLTRB(x0 + 4, y0, x1 - 4, y1), C.teal.withValues(alpha: .05 + .02 * s['ε_r']), fill: true);
          s.block(Rect.fromLTRB(x0, y0 - 9, x1, y0), C.steel);
          s.block(Rect.fromLTRB(x0, y1, x1, y1 + 9), C.steel);
          final n = min(26, 2 + s['Q'] * 1e9 * .7 + (s['U'] > 0 ? 2 : 0)).round();
          for (var i = 0; i < n && s['U'] > 0; i++) {
            final x = x0 + w * (i + .5) / n;
            s.text('+', Offset(x, y0 - 16), align: 0, c: C.red, bold: true);
            s.text('−', Offset(x, y1 + 16), align: 0, c: C.blue, bold: true);
            if (i.isEven) s.arrow(Offset(x, y0 + 3), Offset(x, y1 - 3), C.yellow.withValues(alpha: .8), w: 1.2);
          }
          s.line(Offset(200, y0 - 9), const Offset(200, 30), C.line, 2);
          s.line(Offset(200, y1 + 9), const Offset(200, 256), C.line, 2);
          // Диполите на диелектрика се ориентират по полето.
          if (s['ε_r'] > 1.05) {
            for (var i = 0; i < 9; i++) {
              final o0 = Offset(x0 + w * (i + .5) / 9, 140),
                  a = lerp(rnd(i) * 6.28, pi / 2, clamp01(s['U'] / 200)) + .1 * sin(s.t * 4 + i),
                  u = Offset(cos(a), sin(a)) * min(g * .25, 9);
              s.line(o0 - u, o0 + u, C.violet, 4);
              s.circle(o0 + u, 2.5, C.red, fill: true);
              s.circle(o0 - u, 2.5, C.blue, fill: true);
            }
          }
          s.dim(Offset(x1 + 14, y0), Offset(x1 + 14, y1), 'd');
          s.text(s.val('C'), const Offset(12, 20), c: C.teal, bold: true, size: 13);
          s.text(s.val('Q'), const Offset(12, 40), c: C.red);
          s.text(s.val('W'), const Offset(12, 60), c: C.yellow);
        },
      ),
      CircuitDemo(
        const Tx('Зареждане на кондензатор', 'Charging a capacitor'),
        () => loop(
          Ser([
            r('R1', 1000),
            const El('C1', 'capacitor', {'C': 1e-3}),
          ]),
          p: const {'U': 9},
        ),
        mode: SimMode.transient,
        tran: (s) => TranSetup(5 * s.part('R1').p['R']! * s.part('C1').p['C']!),
        probes: const [
          Probe.u('C1'),
          Probe.i('C1', scale: 1000, label: 'i(C1)·10³'),
        ],
        knobs: const ['U.U', 'R1.R', 'C1.C'],
        steps: (c) => [
          c.st(
            'Начален ток',
            'Initial current',
            r'I_0 = \frac{U}{R_1}',
            'A',
            {'I_0': c.at('R1', 0).cur},
            'Незареденият кондензатор се държи като късо съединение.',
            'An uncharged capacitor behaves like a short circuit.',
            1e-3,
          ),
          c.st('Краен заряд', 'Final charge', r'Q = C_1 U', 'C', {'Q': c.p('C1', 'C') * c.p('U', 'U')}),
          c.st(
            'Времеконстанта',
            'Time constant',
            r'τ = R_1 C_1',
            's',
            {'τ': c.p('R1', 'R') * c.p('C1', 'C')},
            'След 5τ токът практически спира: през диелектрика не преминават заряди.',
            'After 5τ the current practically stops: no charge crosses the dielectric.',
          ),
        ],
      ),
    ],
  ),
  Entry(
    'em.joule',
    Cat.em,
    Level.basic,
    const Tx('Закон на Джаул–Ленц', 'Joule heating'),
    const Tx(
      'Отделената в проводник топлина е пропорционална на квадрата на тока, съпротивлението и времето.',
      'Heat released in a conductor is proportional to the square of the current, the resistance and the time.',
    ),
    formula: r'Q = I^2 R t',
    tags: 'топлина heating нагряване',
    src: ['up2:9'],
    cond: const Tx('Цялата електрическа енергия се превръща в топлина.', 'All electrical energy turns into heat.'),
    limits: const Tx(
      'Температурата на резистора е оценка с топлинно съпротивление Rθ.',
      'The resistor temperature is an estimate using a thermal resistance Rθ.',
    ),
    demos: [
      CircuitDemo(
        const Tx('Нагряване на резистори', 'Resistor heating'),
        () => loop(Ser([r('R1', 2), r('R2', 8)]), p: const {'U': 20}),
        knobs: const ['U.U', 'R1.R', 'R2.R'],
      ),
      SceneDemo(
        [
          p('I', 'ток', 'current', 'A', 2, .1, 5),
          p('R', 'съпротивление', 'resistance', 'Ω', 10, 1, 50),
          p('t', 'време', 'time', 's', 60, 1, 600),
          p('m', 'маса на водата', 'water mass', 'kg', .5, .1, 2),
        ],
        [
          o('P', 'мощност', 'power', 'W', (v) => sq(v['I']) * v['R']),
          o('Q', 'топлина', 'heat', 'J', (v) => v['P'] * v['t']),
          o('ΔT', 'повишаване на температурата', 'temperature rise', 'K', (v) => v['Q'] / (4186 * v['m'])),
        ],
        (v) => [
          st('Мощност', 'Power', r'P = I^2 R'),
          st('Количество топлина', 'Heat released', r'Q = I^2 R t'),
          CalcStep(
            const Tx('Затопляне на водата', 'Water heating'),
            formula: r'ΔT = \frac{Q}{c_w m}',
            vars: const {'c_w': 4186},
            unit: 'K',
            note: const Tx('c_w = 4186 J/(kg·K). Формулата важи до кипене.', 'c_w = 4186 J/(kg·K). Valid up to boiling.'),
          ),
        ],
        (s) {
          final f = clamp01(cyc(s.t, 7) / 5), dT = s['ΔT'] * f, hot = clamp01(dT / 80);
          s.rect(const Rect.fromLTWH(110, 90, 130, 150), Color.lerp(C.blue, C.red, hot)!.withValues(alpha: .35), fill: true, round: 6);
          s.poly([const Offset(105, 60), const Offset(105, 245), const Offset(245, 245), const Offset(245, 60)], C.line, w: 2);
          final p = clamp01(s['P'] / 300);
          final coil = [
            const Offset(130, 40),
            const Offset(130, 200),
            for (var i = 0; i < 8; i++) Offset(136 + i * 10.0, i.isEven ? 186 : 214),
            const Offset(220, 200),
            const Offset(220, 40),
          ];
          s.glow(const Offset(175, 200), 70, C.red, p);
          s.poly(coil, Color.lerp(C.steel, C.orange, p)!, w: 4);
          for (var i = 0; i < 18 * p; i++) {
            final u = (s.t * .5 + rnd(i)) % 1;
            s.circle(Offset(135 + rnd(i, 1) * 85 + 4 * sin(s.t * 5 + i), 195 - u * 100), 1.5 + 2 * u, C.text.withValues(alpha: .6), w: 1);
          }
          s.rect(const Rect.fromLTWH(290, 60, 14, 170), C.line, round: 7);
          s.circle(const Offset(297, 240), 13, C.red, fill: true);
          s.rect(Rect.fromLTRB(293, 230 - 160 * clamp01(dT / 100), 301, 236), C.red, fill: true);
          s.text('ΔT = ${fq(dT, 'K', 3)}', const Offset(316, 120), c: C.red, bold: true);
          s.text('Q = ${fq(s['Q'] * f, 'J', 3)}', const Offset(316, 140), c: C.orange);
          s.text('t = ${fq(s['t'] * f, 's', 3)}', const Offset(316, 160), c: C.dim);
        },
        title: const Tx('Електрическо подгряване на вода', 'Electric water heating'),
      ),
    ],
  ),
  Entry(
    'em.power',
    Cat.em,
    Level.basic,
    const Tx('Електрическа мощност и енергия', 'Electric power and energy'),
    const Tx(
      'Мощността е произведение на напрежението и тока; енергията е мощността, умножена по времето.',
      'Power is voltage times current; energy is power multiplied by time.',
    ),
    formula: r'P = U I',
    tags: 'мощност енергия kWh ватчас energy',
    src: ['up2:9'],
    cond: const Tx('Постоянен ток или средни стойности при активен товар.', 'Direct current or average values for a resistive load.'),
    demos: [
      CircuitDemo(
        const Tx('Лампа и мощност', 'Lamp and power'),
        () => loop(const El('H1', 'lamp', {'Un': 12, 'Pn': 21}), p: const {'U': 12}),
        knobs: const ['U.U'],
      ),
      CircuitDemo(
        const Tx('Разпределение на мощността', 'Power sharing'),
        () => loop(
          Ser([
            r('R1', 10),
            Par([r('R2', 20), r('R3', 40)]),
          ]),
          p: const {'U': 24},
        ),
        knobs: const ['U.U', 'R1.R', 'R2.R', 'R3.R'],
      ),
    ],
  ),
  Entry(
    'em.energy',
    Cat.em,
    Level.school,
    const Tx('Енергия на електричното и магнитното поле', 'Energy of electric and magnetic fields'),
    const Tx(
      'Кондензаторът съхранява енергия в електричното поле, а бобината – в магнитното. В LC кръг тя преминава непрекъснато от едното в другото.',
      'A capacitor stores energy in its electric field, an inductor in its magnetic field. In an LC circuit it keeps swinging between them.',
    ),
    formula: r'W = \frac{C U^2}{2} + \frac{L I^2}{2}',
    tags: 'LC трептящ кръг oscillation',
    src: ['up2:8', 'up2:14'],
    cond: const Tx('Идеални C и L; затихването идва само от R.', 'Ideal C and L; damping comes only from R.'),
    demos: [
      CircuitDemo(
        const Tx('Свободни трептения в RLC кръг', 'Free oscillations in an RLC circuit'),
        () => Schematic()
          ..add('C1', 'capacitor', 2, 6, rot: 1, p: {'C': 100e-6, 'U0': 10})
          ..add('R1', 'resistor', 7, 2, p: {'R': 1})
          ..add('L1', 'inductor', 12, 6, rot: 1, p: {'L': .1, 'r': 0})
          ..wire('2,4 2,2 5,2')
          ..wire('9,2 12,2 12,4')
          ..wire('12,8 12,10 2,10 2,8'),
        mode: SimMode.transient,
        tran: (s) => TranSetup(5 * 2 * pi * sqrt(s.part('L1').p['L']! * s.part('C1').p['C']!), steps: 4000, show: 20),
        probes: const [
          Probe.u('C1'),
          Probe.i('L1', scale: 10, label: 'i(L1)·10'),
        ],
        knobs: const ['C1.C', 'C1.U0', 'L1.L', 'R1.R'],
        steps: (c) {
          final cc = c.p('C1', 'C'), l = c.p('L1', 'L'), u = c.p('C1', 'U0'), w0 = 1 / sqrt(l * cc);
          return [
            c.st('Начална енергия', 'Initial energy', r'W_0 = \frac{C U_0^2}{2}', 'J', {'W_0': cc * u * u / 2, 'C': cc, 'U_0': u}),
            c.st('Собствена кръгова честота', 'Natural angular frequency', r'ω_0 = \frac{1}{\sqrt{L C}}', 'rad/s', {'ω_0': w0, 'L': l, 'C': cc}),
            c.st('Период', 'Period', r'T = 2π \sqrt{L C}', 's', {'T': 2 * pi / w0, 'L': l, 'C': cc}),
            c.st(
              'Максимален ток без загуби',
              'Peak current without losses',
              r'I_m = U_0 \sqrt{\frac{C}{L}}',
              'A',
              {'I_m': u * sqrt(cc / l), 'U_0': u, 'L': l, 'C': cc},
              'Когато напрежението е нула, цялата енергия е в магнитното поле.',
              'When the voltage is zero, all the energy is in the magnetic field.',
            ),
          ];
        },
      ),
    ],
  ),
  Entry(
    'em.bfield',
    Cat.em,
    Level.school,
    const Tx('Закон на Био–Савар и поле на проводник', 'Biot–Savart law and the field of a wire'),
    const Tx(
      'Всеки елемент от ток създава магнитно поле. За дълъг прав проводник линиите са окръжности, а индукцията намалява с разстоянието.',
      'Every current element creates a magnetic field. For a long straight wire the lines are circles and the field falls with distance.',
    ),
    formula: r'd\vec{B} = \frac{μ_0}{4π} \frac{I d\vec{l} × \hat{r}}{r^2}',
    tags: 'магнитно поле био савар magnetic field right hand rule',
    src: ['up2:12'],
    cond: const Tx(
      'Стационарен ток във вакуум. Формулата за прав проводник важи за дължина ≫ r.',
      'Steady current in vacuum. The straight-wire formula holds for length ≫ r.',
    ),
    demos: [
      SceneDemo(
        [
          p('I', 'ток', 'current', 'A', 5, -20, 20),
          p('r', 'разстояние', 'distance', 'cm', 4, 1, 10, scale: .01),
          p('l', 'дължина на проводника', 'wire length', 'm', 1, .05, 2),
        ],
        [
          o('B_∞', 'безкраен проводник', 'infinite wire', 'T', (v) => K.mu0 * v['I'].abs() / (2 * pi * v['r'])),
          o('B', 'краен проводник', 'finite wire', 'T', (v) => v['B_∞'] * v['l'] / sqrt(sq(v['l']) + 4 * sq(v['r']))),
        ],
        (v) => [
          law('Закон на Био–Савар', 'Biot–Savart law', r'd\vec{B} = \frac{μ_0}{4π} \frac{I d\vec{l} × \hat{r}}{r^2}'),
          st('Много дълъг проводник', 'Very long wire', r'B_∞ = \frac{μ_0 |I|}{2 π r}'),
          st(
            'Проводник с крайна дължина',
            'Wire of finite length',
            r'B = B_∞ \frac{l}{\sqrt{l^2 + 4 r^2}}',
            'Получава се чрез събиране (интегриране) на приносите dB по цялата дължина.',
            'Obtained by adding (integrating) the contributions dB along the wire.',
          ),
        ],
        (s) {
          final dir = s['I'] >= 0 ? 1.0 : -1.0;
          for (final z in [-1.1, 0.0, 1.1]) {
            for (final r in [.5, 1.0, 1.7]) {
              s.poly(
                [for (var i = 0; i <= 40; i++) s.p3(r * cos(i * pi / 20), r * sin(i * pi / 20), z).$1],
                C.teal.withValues(alpha: .6 / r),
                w: 1.2,
              );
              final a = dir * s.t * .9 / r + z,
                  q = s.p3(r * cos(a), r * sin(a), z).$1,
                  q2 = s.p3(r * cos(a + dir * .12), r * sin(a + dir * .12), z).$1;
              if (s['I'] != 0) s.arrow(q, q + (q2 - q) / max((q2 - q).distance, .1) * 9, C.teal, w: 1.6);
            }
          }
          s.line3([0, 0, -2], [0, 0, 2], C.orange, w: 6);
          if (s['I'] != 0) s.arrow3([0, 0, 1.5 * dir], [0, 0, 2.3 * dir], C.yellow, label: 'I');
          for (var i = 0; i < 8; i++) {
            final z = -2 + ((i / 2 + dir * s.t * .7) % 4 + 4) % 4;
            if (s['I'] != 0) s.circle(s.p3(0, 0, z).$1, 2.6, C.yellow, fill: true);
          }
          final R = .3 + s['r'] * 15, e = s.p3(R, 0, 0).$1;
          s.line(s.p3(0, 0, 0).$1, e, C.dim, 1, true);
          s.circle(e, 4, C.violet, fill: true);
          if (s['I'] != 0) s.arrow3([R, 0, 0], [R, dir * .9, 0], C.violet, label: 'B');
          s.text(s.val('B'), const Offset(12, 20), c: C.violet, bold: true, size: 13);
          s.caption(tr('завъртете с пръст · правило на дясната ръка', 'drag to rotate · right-hand rule'));
        },
        is3d: true,
      ),
    ],
  ),
  Entry(
    'em.ampere_law',
    Cat.em,
    Level.university,
    const Tx('Закон за циркулацията (Ампер) и соленоид', 'Ampère’s circuital law and the solenoid'),
    const Tx(
      'Циркулацията на магнитната индукция по затворен контур е пропорционална на обхванатия ток. Така се получава полето в дълъг соленоид.',
      'The circulation of the magnetic field around a loop is proportional to the enclosed current. This gives the field inside a long solenoid.',
    ),
    formula: r'∮ \vec{B}·d\vec{l} = μ_0 I',
    tags: 'ампер соленоид бобина индуктивност solenoid',
    src: ['up2:12'],
    cond: const Tx('Дълъг соленоид (l ≫ радиуса), стационарен ток.', 'Long solenoid (l ≫ radius), steady current.'),
    demos: [
      SceneDemo(
        [
          p('N', 'брой навивки', 'number of turns', '', 400, 50, 1000, integer: true),
          p('l', 'дължина', 'length', 'cm', 20, 10, 40, scale: .01),
          p('I', 'ток', 'current', 'A', 2, 0, 10),
          p('μ_r', 'относителна проницаемост на ядрото', 'core relative permeability', '', 1, 1, 1000, log: true),
          p('R', 'радиус', 'radius', 'cm', 2, 1, 4, scale: .01),
        ],
        [
          o('B', 'индукция вътре', 'field inside', 'T', (v) => K.mu0 * v['μ_r'] * v['N'] * v['I'] / v['l']),
          o('S', 'сечение', 'cross-section', 'm²', (v) => pi * sq(v['R'])),
          o('L', 'индуктивност', 'inductance', 'H', (v) => K.mu0 * v['μ_r'] * sq(v['N']) * v['S'] / v['l']),
        ],
        (v) => [
          law('Закон за циркулацията', 'Circuital law', r'∮ \vec{B}·d\vec{l} = μ_0 μ_r N I'),
          st('Индукция в соленоида', 'Field in the solenoid', r'B = \frac{μ_0 μ_r N I}{l}'),
          st('Сечение', 'Cross-section', r'S = π R^2'),
          st(
            'Индуктивност',
            'Inductance',
            r'L = \frac{μ_0 μ_r N^2 S}{l}',
            'Не зависи от тока при линейно ядро; реалните феромагнити се насищат около 1–2 T.',
            'Independent of current for a linear core; real ferromagnets saturate near 1–2 T.',
          ),
        ],
        (s) {
          final w = 120 + s['l'] * 350, h = 40 + s['R'] * 1400, x0 = 200 - w / 2, x1 = 200 + w / 2, b = clamp01(log(1 + s['B'] * 2000) / 8);
          if (s['μ_r'] > 1.5) s.block(Rect.fromLTRB(x0 - 10, 140 - h * .3, x1 + 10, 140 + h * .3), C.steel);
          const n = 16;
          for (var i = 0; i < n; i++) {
            final x = x0 + w * (i + .5) / n;
            s.canvas.save();
            s.canvas.restore();
            s.poly([for (var k = 0; k <= 12; k++) Offset(x + 6 * sin(pi * k / 12) - 3, 140 - h / 2 + h * k / 12)], C.orange, w: 3);
            if (s['I'] > 0) {
              final u = (s.t * .8 + i * .13) % 1;
              s.circle(Offset(x + 6 * sin(pi * u) - 3, 140 - h / 2 + h * u), 2.8, C.yellow, fill: true);
            }
          }
          if (s['I'] > 0) {
            for (final y in [-.3, 0.0, .3]) {
              final yy = 140 + y * h * .8;
              s.arrow(Offset(x0 - 25, yy), Offset(x1 + 28, yy), C.teal.withValues(alpha: .4 + .6 * b), w: 1 + 2 * b);
              if (y != 0) {
                final e = 60.0 + (y.abs()) * 90;
                s.poly(
                  [
                    Offset(x1 + 28, yy),
                    Offset(x1 + 50, yy + y.sign * 20),
                    Offset(x1 + 20, 140 + y.sign * (h / 2 + e * .5)),
                    Offset(200, 140 + y.sign * (h / 2 + e * .55)),
                    Offset(x0 - 20, 140 + y.sign * (h / 2 + e * .5)),
                    Offset(x0 - 50, yy + y.sign * 20),
                    Offset(x0 - 25, yy),
                  ],
                  C.teal.withValues(alpha: .35),
                  w: 1,
                );
              }
            }
          }
          s.text(s.val('B'), const Offset(12, 18), c: C.teal, bold: true, size: 13);
          s.text(s.val('L'), const Offset(388, 18), c: C.orange, align: 1, bold: true);
        },
      ),
    ],
  ),
  Entry(
    'em.ampere_force',
    Cat.em,
    Level.school,
    const Tx('Закон на Ампер – сила върху проводник', 'Ampère’s force on a conductor'),
    const Tx(
      'Върху проводник с ток в магнитно поле действа сила, перпендикулярна на тока и на полето.',
      'A current-carrying wire in a magnetic field feels a force perpendicular to both the current and the field.',
    ),
    formula: r'F = B I l \sin α',
    tags: 'сила магнитно поле двигател motor lorentz',
    src: ['up2:11'],
    cond: const Tx('Хомогенно поле, прав проводник.', 'Uniform field, straight wire.'),
    uses: const Tx('Електродвигатели, високоговорители, измервателни уреди.', 'Electric motors, loudspeakers, moving-coil meters.'),
    demos: [
      SceneDemo(
        [
          p('B', 'магнитна индукция', 'magnetic field', 'T', .3, 0, 1),
          p('I', 'ток', 'current', 'A', 5, -10, 10),
          p('l', 'дължина в полето', 'length in the field', 'cm', 10, 2, 20, scale: .01),
          ang('α', 'ъгъл между I и B', 'angle between I and B', 90, 0, 90),
        ],
        [o('F', 'сила', 'force', 'N', (v) => v['B'] * v['I'] * v['l'] * sin(v['α']))],
        (v) => [
          st(
            'Сила на Ампер',
            'Ampère force',
            r'F = B I l \sin α',
            'Посоката се определя с правилото на дясната ръка: F = I l × B. Знакът се сменя с посоката на тока.',
            'The direction follows the right-hand rule: F = I l × B. The sign flips with the current.',
          ),
        ],
        (s) {
          s.block(const Rect.fromLTWH(60, 70, 280, 30), C.red, 'N');
          s.block(const Rect.fromLTWH(60, 220, 280, 30), C.blue, 'S');
          for (var i = 0; i < 9; i++) {
            s.arrow(Offset(80 + i * 30.0, 104), Offset(80 + i * 30.0, 216), C.teal.withValues(alpha: .25 + .6 * s['B']), w: 1.2);
          }
          // Проводникът сочи към нас; силата го отклонява настрани.
          final f = s['F'] / 2, dx = 90 * (f / (1 + f.abs())) * (1 + .05 * sin(s.t * 3)), c = Offset(200 + dx, 160);
          s.line(const Offset(200, 20), c, C.dim, 1.5);
          s.circle(c, 13, C.orange, fill: true);
          s.circle(c, 13, C.text, w: 1.5);
          if (s['I'] > 0) {
            s.circle(c, 3.5, C.bg, fill: true);
          } else if (s['I'] < 0) {
            s.line(c.translate(-6, -6), c.translate(6, 6), C.bg, 3);
            s.line(c.translate(-6, 6), c.translate(6, -6), C.bg, 3);
          }
          s.vec(c.translate(f.sign * 13, 0), s['F'] * 40 + (s['F'] == 0 ? 0 : s['F'].sign * 10), 0, C.yellow, label: 'F');
          s.text('B', const Offset(48, 160), c: C.teal, bold: true, align: 1);
          s.text(s.val('F'), const Offset(200, 275), align: 0, c: C.yellow, bold: true, size: 14);
          s.text(tr('⊙ ток към нас, ⊗ ток от нас', '⊙ current toward us, ⊗ away from us'), const Offset(390, 40), align: 1, c: C.dim, size: 10);
        },
      ),
    ],
  ),
  Entry(
    'em.lorentz',
    Cat.em,
    Level.school,
    const Tx('Сила на Лоренц', 'Lorentz force'),
    const Tx(
      'Върху движещ се заряд действа магнитна сила, перпендикулярна на скоростта. В хомогенно поле частицата описва окръжност.',
      'A moving charge feels a magnetic force perpendicular to its velocity. In a uniform field the particle moves in a circle.',
    ),
    formula: r'\vec{F} = q(\vec{E} + \vec{v} × \vec{B})',
    tags: 'циклотрон масспектрометър cyclotron mass spectrometer',
    src: ['up2:11'],
    cond: const Tx(
      'Нерелативистична частица, хомогенно поле, без загуби от излъчване.',
      'Non-relativistic particle, uniform field, no radiation losses.',
    ),
    demos: [
      SceneDemo(
        [
          p('v', 'скорост', 'speed', 'km/s', 500, 50, 2000, scale: 1e3),
          p('B', 'магнитна индукция', 'magnetic field', 'mT', 100, 20, 500, scale: 1e-3),
          p('A', 'масово число на йона', 'ion mass number', '', 1, 1, 40, integer: true),
          p('Z', 'заряд на йона', 'ion charge', '', 1, -2, 2, integer: true),
        ],
        [
          o('m', 'маса', 'mass', 'kg', (v) => v['A'] * K.u),
          o('q', 'заряд', 'charge', 'C', (v) => (v['Z'] == 0 ? 0 : v['Z']) * K.e),
          o('F', 'сила', 'force', 'N', (v) => v['q'].abs() * v['v'] * v['B']),
          o('r', 'радиус', 'radius', 'm', (v) => v['q'] == 0 ? double.infinity : v['m'] * v['v'] / (v['q'].abs() * v['B'])),
          o('T', 'период', 'period', 's', (v) => v['q'] == 0 ? double.infinity : 2 * pi * v['m'] / (v['q'].abs() * v['B'])),
        ],
        (v) => [
          CalcStep(const Tx('Маса на йона', 'Ion mass'), formula: r'm = A u', vars: const {'u': K.u}),
          st('Заряд', 'Charge', r'q = Z e'),
          st('Сила на Лоренц', 'Lorentz force', r'F = |q| v B'),
          if (v['q'] != 0) ...[
            st(
              'Радиус на орбитата',
              'Orbit radius',
              r'r = \frac{m v}{|q| B}',
              'Магнитната сила е центростремителна.',
              'The magnetic force acts as the centripetal force.',
            ),
            st(
              'Период',
              'Period',
              r'T = \frac{2π m}{|q| B}',
              'Не зависи от скоростта – на това се основава циклотронът.',
              'It does not depend on speed – the principle of the cyclotron.',
            ),
          ] else
            law(
              'Неутрална частица',
              'Neutral particle',
              r'F = 0',
              'Без заряд няма магнитна сила – движението е праволинейно.',
              'With no charge there is no magnetic force – the path is straight.',
            ),
        ],
        (s) {
          // Полето е еднородно в целия обем, затова орбитата е затворена окръжност.
          fieldMarks(s, const Rect.fromLTWH(0, 40, 400, 236), false);
          final neutral = s['q'] == 0, R = 14 + 80 * clampLog(s['r'], .002, 2), sg = s['Z'] >= 0 ? 1.0 : -1.0;
          // × поле: положителен заряд се отклонява наляво спрямо скоростта.
          final v = 60 + 60 * clampLog(s['v'], 5e4, 2e6), d = v * (neutral ? cyc(s.t, 440 / v) : s.t);
          Offset at(double d) => neutral ? Offset(d - 20, 145) : Offset(200 + R * sin(d / R), 145 + sg * R * cos(d / R));

          s.poly([for (var i = 0; i <= 120; i++) at(d - min(d, neutral ? d : 2 * pi * R) * (1 - i / 120))], C.orange, w: 2);
          if (!neutral) {
            s.circle(const Offset(200, 145), 2, C.dim, fill: true);
            s.line(const Offset(200, 145), at(d), C.dim, 1, true);
            s.text('r', const Offset(200, 145) + (at(d) - const Offset(200, 145)) * .5 + const Offset(8, -8), c: C.orange, aux: true);
          }
          final p0 = at(d), p1 = at(d + 1), u = (p1 - p0) / (p1 - p0).distance;
          s.arrow(p0, p0 + u * 38, C.blue, label: 'v');
          if (!neutral) s.arrow(p0, p0 + Offset(u.dy, -u.dx) * sg * 30, C.red, label: 'F');
          s.ball(p0, 9, neutral ? C.dim : (sg > 0 ? C.red : C.blue), neutral ? '0' : (sg > 0 ? '+' : '−'));
          s.text('× B', const Offset(386, 20), align: 1, c: C.teal, bold: true);
          s.text(neutral ? tr('няма отклонение', 'no deflection') : s.val('r'), const Offset(12, 20), c: C.orange, bold: true, size: 13);
          s.caption(tr('радиусът е в логаритмичен мащаб', 'radius is drawn on a logarithmic scale'));
        },
      ),
    ],
  ),
  Entry(
    'em.flux',
    Cat.em,
    Level.school,
    const Tx('Магнитен поток', 'Magnetic flux'),
    const Tx(
      'Магнитният поток зависи от индукцията, площта и ориентацията на рамката. При въртене той се мени синусоидално и индуцира променливо напрежение.',
      'Magnetic flux depends on the field, the area and the orientation of the loop. Rotation makes it sinusoidal and induces an alternating voltage.',
    ),
    formula: r'Φ = B S \cos α',
    tags: 'поток генератор flux generator',
    src: ['up2:13'],
    cond: const Tx('Хомогенно поле, равнинна рамка.', 'Uniform field, flat loop.'),
    demos: [
      SceneDemo(
        [
          p('B', 'магнитна индукция', 'magnetic field', 'T', .2, .01, 1),
          p('S', 'площ', 'area', 'cm²', 100, 10, 400, scale: 1e-4),
          p('N', 'навивки', 'turns', '', 100, 1, 500, integer: true),
          p('f', 'честота на въртене', 'rotation frequency', 'Hz', .25, .05, 1),
        ],
        [
          o('Φ_m', 'максимален поток', 'maximum flux', 'Wb', (v) => v['B'] * v['S']),
          o('ω', 'ъглова скорост', 'angular speed', 'rad/s', (v) => 2 * pi * v['f']),
          o('ℰ_m', 'амплитуда на ЕДН', 'EMF amplitude', 'V', (v) => v['N'] * v['Φ_m'] * v['ω']),
        ],
        (v) => [
          law('Поток през наклонена рамка', 'Flux through a tilted loop', r'Φ = B S \cos α'),
          st('Максимален поток', 'Maximum flux', r'Φ_m = B S'),
          st('Ъглова скорост', 'Angular speed', r'ω = 2 π f'),
          st(
            'Амплитуда на индуцираното ЕДН',
            'Induced EMF amplitude',
            r'ℰ_m = N Φ_m ω',
            'Е(t) = ℰ_m sin ωt: най-голямо е, когато потокът минава през нула.',
            'e(t) = ℰ_m sin ωt: it is greatest when the flux passes through zero.',
          ),
        ],
        (s) {
          final a = s['ω'] * s.t, o0 = const Offset(130, 150), k = .5 + sqrt(s['S']) * 4;
          for (var i = -2; i <= 2; i++) {
            s.arrow(Offset(20, 150 + i * 26), Offset(245, 150 + i * 26), C.teal.withValues(alpha: .5), w: 1.2);
          }
          // Рамка с нормала под ъгъл a спрямо B (по x).
          List<double> q(double u, double v) => [-u * sin(a), u * cos(a), v];
          final cs = [q(-k, -k), q(k, -k), q(k, k), q(-k, k)];
          final pts = [for (final c in cs) s.p3(c[0], c[1], c[2], o: o0, s: 42).$1];
          s.poly(pts, C.orange.withValues(alpha: .15 + .25 * cos(a).abs()), fill: true, close: true);
          s.poly(pts, C.orange, close: true, w: 3);
          s.arrow3([0, 0, 0], [cos(a) * 1.3, sin(a) * 1.3, 0], C.violet, label: 'n', o: o0, s: 42);
          s.line(Offset(130, 40), Offset(130, 262), C.dim, 1, true);
          final T = 1 / s['f'], pl = s.plot(const Rect.fromLTWH(268, 50, 112, 80), 0, 2 * T, -1.1, 1.1, x: 't, s', y: 'Φ/Φ_m');
          pl.fn((t) => cos(s['ω'] * t), C.teal);
          pl.dot(s.t % (2 * T), cos(a), C.yellow);
          final p2 = s.plot(const Rect.fromLTWH(268, 172, 112, 80), 0, 2 * T, -s['ℰ_m'] * 1.1, s['ℰ_m'] * 1.1, x: 't, s', y: 'e, V');
          p2.fn((t) => s['ℰ_m'] * sin(s['ω'] * t), C.orange);
          p2.dot(s.t % (2 * T), s['ℰ_m'] * sin(a), C.yellow);
          s.text('B', const Offset(20, 80), c: C.teal, bold: true);
        },
        is3d: true,
      ),
    ],
  ),
  Entry(
    'em.faraday',
    Cat.em,
    Level.school,
    const Tx('Закон на Фарадей за електромагнитната индукция', 'Faraday’s law of induction'),
    const Tx(
      'Променящ се магнитен поток индуцира електродвижещо напрежение, равно на скоростта на изменението му.',
      'A changing magnetic flux induces an electromotive force equal to its rate of change.',
    ),
    formula: r'ℰ = -N \frac{ΔΦ}{Δt}',
    tags: 'индукция induction emf бобина магнит',
    src: ['up2:13'],
    cond: const Tx('Неподвижна бобина; магнитът е моделиран като точков дипол.', 'Fixed coil; the magnet is modelled as a point dipole.'),
    demos: [
      SceneDemo(
        [
          p('N', 'навивки', 'turns', '', 200, 10, 1000, integer: true),
          p('ΔΦ', 'промяна на потока', 'flux change', 'mWb', 2, .1, 10, scale: 1e-3),
          p('Δt', 'време', 'time', 's', .2, .02, 2, log: true),
        ],
        [o('ℰ', 'средно ЕДН (големина)', 'average EMF (magnitude)', 'V', (v) => v['N'] * v['ΔΦ'] / v['Δt'])],
        (v) => [
          law(
            'Закон на Фарадей',
            'Faraday’s law',
            r'ℰ = -N \frac{dΦ}{dt}',
            'Знакът „минус“ изразява правилото на Ленц.',
            'The minus sign expresses Lenz’s rule.',
          ),
          st(
            'Средна големина на ЕДН',
            'Average EMF magnitude',
            r'ℰ = N \frac{ΔΦ}{Δt}',
            'По-бързо движение – по-голямо напрежение; неподвижен магнит – нула.',
            'Faster motion – larger voltage; a stationary magnet – zero.',
          ),
        ],
        (s) => _induction(s, false),
      ),
    ],
  ),
  Entry(
    'em.lenz',
    Cat.em,
    Level.school,
    const Tx('Правило на Ленц', 'Lenz’s law'),
    const Tx(
      'Индуцираният ток има такава посока, че полето му противодейства на промяната, която го предизвиква.',
      'The induced current flows so that its field opposes the change that causes it.',
    ),
    formula: r'ℰ = -\frac{dΦ}{dt}',
    tags: 'ленц посока индуциран ток opposing',
    src: ['up2:13'],
    cond: const Tx('Затворен проводящ контур.', 'Closed conducting loop.'),
    demos: [
      SceneDemo(
        [
          p('N', 'навивки', 'turns', '', 100, 10, 500, integer: true),
          p('ΔΦ', 'промяна на потока', 'flux change', 'mWb', 1, .1, 5, scale: 1e-3),
          p('Δt', 'време', 'time', 's', .5, .05, 2),
          p('R', 'съпротивление на кръга', 'loop resistance', 'Ω', 5, 1, 50),
        ],
        [
          o('ℰ', 'индуцирано ЕДН', 'induced EMF', 'V', (v) => v['N'] * v['ΔΦ'] / v['Δt']),
          o('I', 'индуциран ток', 'induced current', 'A', (v) => v['ℰ'] / v['R']),
          o('W', 'отделена енергия', 'energy released', 'J', (v) => v['ℰ'] * v['I'] * v['Δt']),
        ],
        (v) => [
          st('Индуцирано ЕДН', 'Induced EMF', r'ℰ = N \frac{ΔΦ}{Δt}'),
          st('Индуциран ток', 'Induced current', r'I = \frac{ℰ}{R}'),
          st(
            'Отделена енергия',
            'Energy released',
            r'W = ℰ I Δt',
            'Тя идва от работата срещу спирачната сила – правилото на Ленц следва от запазването на енергията.',
            'It comes from work against the braking force – Lenz’s law follows from energy conservation.',
          ),
        ],
        (s) => _induction(s, true),
      ),
    ],
  ),
  Entry(
    'em.selfinduction',
    Cat.em,
    Level.school,
    const Tx('Самоиндукция', 'Self-induction'),
    const Tx(
      'Променящият се ток в бобина индуцира в самата нея напрежение, което се противопоставя на промяната. Затова токът не може да скочи мигновено.',
      'A changing current in a coil induces in the coil itself a voltage that opposes the change. The current therefore cannot jump.',
    ),
    formula: r'ℰ = -L \frac{ΔI}{Δt}',
    tags: 'индуктивност бобина RL inductance',
    src: ['up2:14'],
    cond: const Tx('Постоянна индуктивност (без насищане).', 'Constant inductance (no saturation).'),
    demos: [
      CircuitDemo(
        const Tx('Включване на бобина', 'Switching on an inductor'),
        () => loop(
          Ser([
            r('R1', 10),
            const El('L1', 'inductor', {'L': 1, 'r': 0}),
          ]),
          p: const {'U': 10},
        ),
        mode: SimMode.transient,
        tran: (s) => TranSetup(6 * s.part('L1').p['L']! / s.part('R1').p['R']!),
        probes: const [Probe.i('L1'), Probe.u('L1')],
        knobs: const ['U.U', 'R1.R', 'L1.L'],
        steps: (c) {
          final l = c.p('L1', 'L'), rr = c.p('R1', 'R'), tau = l / rr, u = c.p('U', 'U');
          return [
            c.st(
              'Начална скорост на нарастване',
              'Initial rate of rise',
              r'k = \frac{U}{L_1}',
              'A/s',
              {'k': u / l},
              'В първия момент цялото напрежение е върху бобината.',
              'At first the whole voltage is across the coil.',
            ),
            c.st('Времеконстанта', 'Time constant', r'τ = \frac{L_1}{R_1}', 's', {'τ': tau}),
            c.st(
              'Ток след време τ (от симулацията)',
              'Current after τ (from the simulation)',
              r'I_τ = \frac{U}{R_1}(1 - \e{-1})',
              'A',
              {'I_τ': c.at('L1', tau).cur},
              null,
              null,
              2e-3,
            ),
            c.st(
              'Установен ток',
              'Steady current',
              r'I_∞ = \frac{U}{R_1}',
              'A',
              {'I_∞': u / rr},
              'При постоянен ток идеалната бобина е просто проводник.',
              'For steady current an ideal inductor is just a wire.',
            ),
          ];
        },
      ),
    ],
  ),
  Entry(
    'em.mutual',
    Cat.em,
    Level.university,
    const Tx('Взаимна индукция', 'Mutual induction'),
    const Tx(
      'Променлив ток в една бобина индуцира напрежение в съседна. На това се основава трансформаторът.',
      'A changing current in one coil induces a voltage in a neighbouring one. This is the basis of the transformer.',
    ),
    formula: r'U_2 = M \frac{dI_1}{dt}',
    tags: 'трансформатор transformer coupling coefficient',
    src: ['up2:14'],
    cond: const Tx('Линейни бобини с коефициент на връзка k.', 'Linear coils with coupling coefficient k.'),
    demos: [
      SceneDemo(
        [
          p('L_1', 'индуктивност 1', 'inductance 1', 'mH', 50, 1, 200, scale: 1e-3),
          p('L_2', 'индуктивност 2', 'inductance 2', 'mH', 20, 1, 200, scale: 1e-3),
          p('k', 'коефициент на връзка', 'coupling coefficient', '', .8, 0, 1),
          p('I_m', 'амплитуда на тока', 'current amplitude', 'A', 1, .1, 5),
          p('f', 'честота', 'frequency', 'Hz', 50, 10, 400),
        ],
        [
          o('M', 'взаимна индуктивност', 'mutual inductance', 'H', (v) => v['k'] * sqrt(v['L_1'] * v['L_2'])),
          o('ω', 'кръгова честота', 'angular frequency', 'rad/s', (v) => 2 * pi * v['f']),
          o('U_2', 'амплитуда на вторичното напрежение', 'secondary voltage amplitude', 'V', (v) => v['M'] * v['ω'] * v['I_m']),
        ],
        (v) => [
          st('Взаимна индуктивност', 'Mutual inductance', r'M = k \sqrt{L_1 L_2}'),
          st('Кръгова честота', 'Angular frequency', r'ω = 2 π f'),
          st(
            'Амплитуда на индуцираното напрежение',
            'Induced voltage amplitude',
            r'U_2 = M ω I_m',
            'Напрежението изпреварва тока с 90°, защото е пропорционално на dI/dt.',
            'The voltage leads the current by 90° because it is proportional to dI/dt.',
          ),
        ],
        (s) {
          final w = 2 * pi * .3, i = sin(w * s.t), gap = 30 + 90 * (1 - s['k']);
          void coil(double x, Color c, double a) {
            for (var k = 0; k < 7; k++) {
              s.poly(
                [for (var j = 0; j <= 14; j++) Offset(x + 10 * sin(pi * j / 14) + k * 8 - 28, 60 + j * 5.7)],
                Color.lerp(C.steel, c, .4 + .6 * a.abs())!,
                w: 3,
              );
            }
          }

          final xa = 200 - gap / 2 - 40, xb = 200 + gap / 2 + 40;
          for (var j = -2; j <= 2; j++) {
            final e = 26.0 + j.abs() * 16;
            s.poly(
              [
                for (var q = 0; q <= 40; q++)
                  Offset(
                    xa + (gap / 2 + 70 + j.abs() * 14) * cos(q * pi / 20) * (.4 + .6 * s['k']) + 20 * s['k'],
                    100 + (j < 0 ? -1 : 1) * e * sin(q * pi / 20).abs(),
                  ),
              ],
              C.teal.withValues(alpha: .5 * i.abs()),
              w: 1.3,
            );
          }
          coil(xa, C.orange, i);
          coil(xb, C.yellow, cos(w * s.t) * s['k']);
          s.text('L₁', Offset(xa, 156), align: 0, c: C.orange, bold: true);
          s.text('L₂', Offset(xb, 156), align: 0, c: C.yellow, bold: true);
          final pl = s.plot(const Rect.fromLTWH(50, 190, 300, 70), 0, 2, -1.15, 1.15, x: 't/T', y: '');
          pl.fn((x) => sin(2 * pi * x), C.orange);
          pl.fn((x) => s['k'] * cos(2 * pi * x), C.yellow);
          final x = (s.t * .3) % 2;
          pl.dot(x, i, C.orange, label: 'i₁');
          pl.dot(x, s['k'] * cos(w * s.t), C.yellow, label: 'u₂');
          s.text(s.val('M'), const Offset(12, 18), c: C.teal, bold: true);
          s.text(s.val('U_2'), const Offset(388, 18), c: C.yellow, align: 1, bold: true);
        },
      ),
    ],
  ),
  Entry(
    'em.maxwell',
    Cat.em,
    Level.university,
    const Tx('Уравнения на Максуел', 'Maxwell’s equations'),
    const Tx(
      'Четирите уравнения обединяват електричеството, магнетизма и светлината. Променливото електрично поле създава магнитно и обратно.',
      'Four equations unite electricity, magnetism and light. A changing electric field creates a magnetic one and vice versa.',
    ),
    formula: r'∮ \vec{B}·d\vec{l} = μ_0 (I + ε_0 \frac{dΦ_E}{dt})',
    tags: 'ток на отместване displacement current light speed',
    src: ['up2:16'],
    cond: const Tx('Вакуум; интегрална форма.', 'Vacuum; integral form.'),
    demos: [
      SceneDemo(
        [
          p('R', 'радиус на плочите', 'plate radius', 'cm', 5, 1, 10, scale: .01),
          p('d', 'разстояние', 'gap', 'mm', 5, 1, 10, scale: 1e-3),
          p('U_m', 'амплитуда на напрежението', 'voltage amplitude', 'V', 100, 1, 500),
          p('f', 'честота', 'frequency', 'MHz', 1, .1, 10, scale: 1e6),
        ],
        [
          o('S', 'площ на плочите', 'plate area', 'm²', (v) => pi * sq(v['R'])),
          o('Φ_E', 'амплитуда на електричния поток', 'electric flux amplitude', 'V·m', (v) => v['U_m'] / v['d'] * v['S']),
          o('ω', 'кръгова честота', 'angular frequency', 'rad/s', (v) => 2 * pi * v['f']),
          o('I_d', 'ток на отместване', 'displacement current', 'A', (v) => K.eps0 * v['ω'] * v['Φ_E']),
          o('B', 'индукция на ръба', 'field at the edge', 'T', (v) => K.mu0 * v['I_d'] / (2 * pi * v['R'])),
          o('v_0', 'скорост на светлината', 'speed of light', 'm/s', (v) => 1 / sqrt(K.eps0 * K.mu0)),
        ],
        (v) => [
          law(
            '1. Закон на Гаус',
            '1. Gauss’s law',
            r'∮ \vec{E}·d\vec{S} = \frac{Q}{ε_0}',
            'Зарядите са източници на електрично поле.',
            'Charges are the sources of the electric field.',
          ),
          law(
            '2. Няма магнитни заряди',
            '2. No magnetic charges',
            r'∮ \vec{B}·d\vec{S} = 0',
            'Магнитните линии са затворени.',
            'Magnetic field lines are closed.',
          ),
          law('3. Закон на Фарадей', '3. Faraday’s law', r'∮ \vec{E}·d\vec{l} = -\frac{dΦ_B}{dt}'),
          law('4. Закон на Ампер–Максуел', '4. Ampère–Maxwell law', r'∮ \vec{B}·d\vec{l} = μ_0 (I + ε_0 \frac{dΦ_E}{dt})'),
          st('Площ на плочите', 'Plate area', r'S = π R^2'),
          st('Електричен поток', 'Electric flux', r'Φ_E = \frac{U_m}{d} S'),
          st('Кръгова честота', 'Angular frequency', r'ω = 2 π f'),
          st(
            'Ток на отместване',
            'Displacement current',
            r'I_d = ε_0 ω Φ_E',
            'Между плочите няма движещи се заряди, но променливото поле действа като ток.',
            'No charges move between the plates, but the changing field acts like a current.',
          ),
          st('Магнитно поле на ръба', 'Magnetic field at the edge', r'B = \frac{μ_0 I_d}{2 π R}'),
          st('Следствие: скорост на вълните', 'Consequence: wave speed', r'v_0 = \frac{1}{\sqrt{ε_0 μ_0}}'),
        ],
        (s) {
          final a = 2 * pi * .25 * s.t, e = sin(a), b = cos(a), k = .6 + s['R'] * 9, g = .35 + s['d'] * 60;
          for (final z in [g, -g]) {
            final ring = [for (var i = 0; i < 40; i++) s.p3(k * cos(i * pi / 20), k * sin(i * pi / 20), z).$1];
            s.poly(ring, C.steel.withValues(alpha: .5), fill: true, close: true);
            s.poly(ring, C.steel, close: true, w: 2);
            s.line3([0, 0, z], [0, 0, z * 1 + z.sign * 1.4], C.orange, w: 3);
          }
          for (var i = 0; i < 7; i++) {
            final q = i * pi / 3, r = i == 6 ? 0.0 : k * .65;
            final z = (g - .06) * e;
            if (e.abs() > .1) s.arrow3([r * cos(q), r * sin(q), z], [r * cos(q), r * sin(q), -z], C.yellow.withValues(alpha: e.abs()), w: 2);
          }
          for (final r in [k * .55, k, k * 1.4]) {
            s.poly(
              [for (var i = 0; i <= 40; i++) s.p3(r * cos(i * pi / 20), r * sin(i * pi / 20), 0).$1],
              C.teal.withValues(alpha: b.abs() * .9),
              w: 1.6,
            );
            final q = s.t * .5, p1 = s.p3(r * cos(q), r * sin(q), 0).$1, p2 = s.p3(r * cos(q + .15 * b.sign), r * sin(q + .15 * b.sign), 0).$1;
            if (b.abs() > .15) s.arrow(p1, p1 + (p2 - p1) / max((p2 - p1).distance, .1) * 10, C.teal, w: 1.6);
          }
          s.text('E', const Offset(12, 40), c: C.yellow, bold: true, size: 14);
          s.text('B', const Offset(32, 40), c: C.teal, bold: true, size: 14);
          s.text(s.val('I_d'), const Offset(12, 18), c: C.orange, bold: true);
          s.text(s.val('B'), const Offset(388, 18), c: C.teal, align: 1, bold: true);
        },
        is3d: true,
      ),
    ],
  ),
  Entry(
    'em.wave',
    Cat.em,
    Level.school,
    const Tx('Електромагнитни вълни', 'Electromagnetic waves'),
    const Tx(
      'Взаимно перпендикулярни електрично и магнитно поле се разпространяват със скоростта на светлината.',
      'Mutually perpendicular electric and magnetic fields travel at the speed of light.',
    ),
    formula: r'c = λ f',
    tags: 'спектър светлина радио spectrum light radio',
    src: ['up2:16'],
    cond: const Tx('Плоска вълна във вакуум.', 'Plane wave in vacuum.'),
    demos: [
      SceneDemo(
        [
          p('f', 'честота', 'frequency', 'MHz', 100, .1, 1e13, scale: 1e6, log: true),
          p('E_m', 'амплитуда на електричното поле', 'electric field amplitude', 'V/m', 10, .1, 100),
        ],
        [
          o('λ', 'дължина на вълната', 'wavelength', 'm', (v) => K.c / v['f']),
          o('B_m', 'амплитуда на магнитното поле', 'magnetic field amplitude', 'T', (v) => v['E_m'] / K.c),
          o('I_e', 'интензитет', 'intensity', 'W/m²', (v) => sq(v['E_m']) * K.eps0 * K.c / 2),
          o('E_f', 'енергия на фотон', 'photon energy', 'J', (v) => K.h * v['f']),
        ],
        (v) => [
          st('Дължина на вълната', 'Wavelength', r'λ = \frac{c}{f}'),
          st('Магнитно поле', 'Magnetic field', r'B_m = \frac{E_m}{c}'),
          st('Интензитет', 'Intensity', r'I_e = \frac{c ε_0 E_m^2}{2}'),
          st('Енергия на един фотон', 'Energy of one photon', r'E_f = h f'),
        ],
        (s) {
          const L = 4.6;
          final o0 = const Offset(200, 125);
          s.arrow3([-2.6, 0, 0], [2.7, 0, 0], C.dim, label: 'c', o: o0, w: 1.2);
          double ph(double x) => 2 * pi * x / 1.6 - s.t * 2.4;
          final e = <Offset>[], b = <Offset>[];
          for (var i = 0; i <= 80; i++) {
            final x = -L / 2 + L * i / 80, v = sin(ph(x));
            e.add(s.p3(x, 0, v, o: o0).$1);
            b.add(s.p3(x, -v * .85, 0, o: o0).$1);
            if (i % 4 == 0) {
              s.line3([x, 0, 0], [x, 0, v], C.yellow.withValues(alpha: .5), w: 1, o: o0);
              s.line3([x, 0, 0], [x, -v * .85, 0], C.teal.withValues(alpha: .5), w: 1, o: o0);
            }
          }
          s.poly(e, C.yellow, w: 2.2);
          s.poly(b, C.teal, w: 2.2);
          s.text('E', const Offset(14, 20), c: C.yellow, bold: true, size: 14);
          s.text('B', const Offset(34, 20), c: C.teal, bold: true, size: 14);
          s.text(s.val('λ'), const Offset(386, 20), c: C.text, align: 1, bold: true, size: 13);
          // Скала на спектъра (log λ).
          final bands = [
            (3.0, 0.0, tr('радио', 'radio'), C.steel),
            (0.0, -3.0, tr('микро', 'micro'), C.blue),
            (-3.0, -6.13, tr('ИЧ', 'IR'), C.red),
            (-6.13, -6.42, '', C.green),
            (-6.42, -8.0, tr('УВ', 'UV'), C.violet),
            (-8.0, -11.0, tr('рентген', 'X-ray'), C.pink),
            (-11.0, -12.0, 'γ', C.orange),
          ];
          double px(double l) => 20 + (3.5 - l) / 15.5 * 360;
          for (final (a, z, n, c) in bands) {
            s.rect(Rect.fromLTRB(px(a), 240, px(z), 256), c.withValues(alpha: .6), fill: true);
            s.text(n, Offset((px(a) + px(z)) / 2, 266), align: 0, size: 9);
          }
          final x = px(log(s['λ']) / ln10_);
          s.poly([Offset(x, 238), Offset(x - 6, 228), Offset(x + 6, 228)], C.yellow, fill: true, close: true);
        },
        is3d: true,
      ),
    ],
  ),
  Entry(
    'em.acdc',
    Cat.em,
    Level.basic,
    const Tx('Постоянен и променлив ток', 'Direct and alternating current'),
    const Tx(
      'Постоянният ток тече в една посока. Променливият периодично сменя посоката си; ефективната му стойност дава същата мощност, каквато постоянен ток със същата големина.',
      'Direct current flows one way. Alternating current reverses periodically; its RMS value delivers the same power as an equal direct current.',
    ),
    formula: r'U = \frac{U_m}{\sqrt{2}}',
    tags: 'ефективна стойност rms ac dc синусоида',
    src: ['up2:15'],
    cond: const Tx('Синусоидален ток и активен товар.', 'Sinusoidal current and a resistive load.'),
    demos: [
      CircuitDemo(
        const Tx('Променлив ток през резистор', 'Alternating current in a resistor'),
        () => loop(r('R1', 100), type: 'vac', p: const {'U': 230, 'f': 50}),
        mode: SimMode.ac,
        probes: const [
          Probe.u('R1'),
          Probe.i('R1', scale: 50, label: 'i(R1)·50'),
        ],
        knobs: const ['U.U', 'U.f', 'R1.R'],
        steps: (c) => [
          c.st('Амплитуда на напрежението', 'Voltage amplitude', r'U_m = \sqrt{2} U', 'V', {'U_m': c.p('U', 'U') * sqrt2_}),
          c.st('Период', 'Period', r'T = \frac{1}{f}', 's', {'f': c.p('U', 'f'), 'T': 1 / c.p('U', 'f')}),
          c.st('Ефективен ток', 'RMS current', r'I = \frac{U}{R_1}', 'A', {'I': c.ac!.irms('R1')}),
          c.st(
            'Средна мощност',
            'Average power',
            r'P = U I',
            'W',
            {'I': c.ac!.irms('R1'), 'P': c.ac!.power('R1')},
            'Маркерите се движат напред и назад: зарядите трептят около едно място.',
            'The markers move back and forth: charges oscillate about one place.',
          ),
        ],
      ),
      CircuitDemo(
        const Tx('Същата мощност с постоянен ток', 'The same power with direct current'),
        () => loop(r('R1', 100), p: const {'U': 230}),
        knobs: const ['U.U', 'R1.R'],
      ),
    ],
  ),
  Entry(
    'em.resonance',
    Cat.em,
    Level.university,
    const Tx('Електричен резонанс', 'Electrical resonance'),
    const Tx(
      'При резонансната честота индуктивното и капацитивното съпротивление се компенсират и токът е максимален.',
      'At the resonant frequency the inductive and capacitive reactances cancel and the current is greatest.',
    ),
    formula: r'f_0 = \frac{1}{2π\sqrt{LC}}',
    tags: 'резонанс томсън качествен фактор quality factor bandwidth',
    src: ['up2:15', 'sadiku'],
    cond: const Tx('Последователен RLC кръг, установен режим.', 'Series RLC circuit, steady state.'),
    demos: [
      CircuitDemo(
        const Tx('Последователен RLC кръг', 'Series RLC circuit'),
        () => loop(
          Ser([
            r('R1', 10),
            const El('L1', 'inductor', {'L': 1e-2, 'r': 0}),
            const El('C1', 'capacitor', {'C': 1e-6}),
          ]),
          type: 'vac',
          p: const {'U': 5, 'f': 1592},
        ),
        mode: SimMode.ac,
        probes: const [Probe.u('L1'), Probe.u('C1'), Probe.u('R1')],
        knobs: const ['U.f', 'R1.R', 'L1.L', 'C1.C'],
        steps: (c) {
          final f = c.p('U', 'f'),
              w = 2 * pi * f,
              l = c.p('L1', 'L'),
              cc = c.p('C1', 'C'),
              rr = c.p('R1', 'R'),
              xl = w * l,
              xc = 1 / (w * cc),
              z = sqrt(rr * rr + sq(xl - xc)),
              v = {
                'ω': w,
                'f': f,
                'L': l,
                'C': cc,
                'R': rr,
                'X_L': xl,
                'X_C': xc,
                'Z': z,
                'f_0': 1 / (2 * pi * sqrt(l * cc)),
                'Q': sqrt(l / cc) / rr,
                'I': c.ac!.irms('R1'),
                'U_L': c.ac!.urms('L1'),
              };
          return [
            c.st('Резонансна честота', 'Resonant frequency', r'f_0 = \frac{1}{2π\sqrt{L C}}', 'Hz', v),
            c.st('Кръгова честота на източника', 'Source angular frequency', r'ω = 2 π f', 'rad/s', v),
            c.st('Индуктивно съпротивление', 'Inductive reactance', r'X_L = ω L', 'Ω', v),
            c.st('Капацитивно съпротивление', 'Capacitive reactance', r'X_C = \frac{1}{ω C}', 'Ω', v),
            c.st('Импеданс', 'Impedance', r'Z = \sqrt{R^2 + (X_L - X_C)^2}', 'Ω', v),
            c.st('Ток', 'Current', r'I = \frac{U}{Z}', 'A', v),
            c.st('Напрежение върху бобината', 'Voltage across the coil', r'U_L = I X_L', 'V', v),
            c.st(
              'Качествен фактор',
              'Quality factor',
              r'Q = \frac{1}{R} \sqrt{\frac{L}{C}}',
              '',
              v,
              'При резонанс U_L и U_C са Q пъти по-големи от напрежението на източника.',
              'At resonance U_L and U_C are Q times the source voltage.',
            ),
          ];
        },
      ),
      SceneDemo(
        [
          p('R', 'съпротивление', 'resistance', 'Ω', 10, 1, 100),
          p('L', 'индуктивност', 'inductance', 'mH', 10, 1, 100, scale: 1e-3),
          p('C', 'капацитет', 'capacitance', 'µF', 1, .1, 10, scale: 1e-6),
          p('U', 'напрежение', 'voltage', 'V', 5, 1, 20),
        ],
        [
          o('f_0', 'резонансна честота', 'resonant frequency', 'Hz', (v) => 1 / (2 * pi * sqrt(v['L'] * v['C']))),
          o('I_0', 'ток при резонанс', 'current at resonance', 'A', (v) => v['U'] / v['R']),
          o('Q', 'качествен фактор', 'quality factor', '', (v) => sqrt(v['L'] / v['C']) / v['R']),
          o('Δf', 'лента на пропускане', 'bandwidth', 'Hz', (v) => v['f_0'] / v['Q']),
        ],
        (v) => [
          st('Резонансна честота', 'Resonant frequency', r'f_0 = \frac{1}{2π\sqrt{L C}}'),
          st('Ток при резонанс', 'Current at resonance', r'I_0 = \frac{U}{R}'),
          st('Качествен фактор', 'Quality factor', r'Q = \frac{1}{R}\sqrt{\frac{L}{C}}'),
          st(
            'Лента на пропускане',
            'Bandwidth',
            r'Δf = \frac{f_0}{Q}',
            'Между точките, в които токът е 0,707 от максималния.',
            'Between the points where the current is 0.707 of the maximum.',
          ),
        ],
        (s) {
          final f0 = s['f_0'];
          double i(double f) {
            final w = 2 * pi * f;
            return s['U'] / sqrt(sq(s['R']) + sq(w * s['L'] - 1 / (w * s['C'])));
          }

          final pl = s.plot(const Rect.fromLTWH(50, 40, 310, 200), 0, 2.5, 0, s['I_0'] * 1.1, x: 'f / f₀', y: 'I, A');
          pl.fn((x) => x <= 0 ? 0 : i(x * f0), C.teal, n: 300, w: 2.4);
          pl.hline(s['I_0'] / sqrt2_, C.dim, '0,707·I₀');
          pl.vline(1, C.dim, 'f₀');
          final x = 1 + .95 * sin(s.t * .5);
          pl.dot(x, i(x * f0), C.yellow, label: 'f = ${fq(x * f0, 'Hz', 3)}');
          s.text('${s.val('f_0')}    ${s.val('Q')}    ${s.val('Δf')}', const Offset(200, 272), align: 0, bold: true);
        },
        title: const Tx('Резонансна крива', 'Resonance curve'),
      ),
    ],
  ),
];

const sqrt2_ = 1.4142135623730951, ln10_ = 2.302585092994046;

/// Магнит, който се приближава и отдалечава от бобина с галванометър.
void _induction(Pen s, bool lenz) {
  final w = 2 * pi / 4, x = 1.5 + 1.3 * cos(w * s.t), v = -1.3 * w * sin(w * s.t); // x – разстояние (отн.)
  final f = _dipoleFlux(x), df = -3 * x * pow(1 + x * x, -2.5).toDouble() * v; // dΦ/dt
  final e = -df;
  const cx = 250.0;
  final mx = cx - 50 - x * 50;
  final i = clamp01(e.abs() / 1.6) * e.sign;
  for (var k = -2; k <= 2; k++) {
    if (k == 0) continue;
    s.poly(
      [for (var j = 0; j <= 30; j++) Offset(mx + 34 + 75 * (1 - cos(pi * j / 30)) - 40 + 0.0, 120 + k * (8 + 20 * sin(pi * j / 30)))],
      C.teal.withValues(alpha: .15 + .5 * f),
      w: 1.2,
    );
  }
  magnet(s, Offset(mx, 120), 80, 28, true);
  if (v.abs() > .15) s.vec(Offset(mx, 90), v.sign * -36 * v.abs() / 2, 0, C.blue, label: 'v');
  for (var k = 0; k < 6; k++) {
    s.poly(
      [for (var j = 0; j <= 24; j++) Offset(cx + k * 11 + 8 * cos(2 * pi * j / 24), 120 + 42 * sin(2 * pi * j / 24))],
      Color.lerp(C.orange, C.yellow, i.abs())!,
      w: 3,
    );
    if (e.abs() > .05) {
      final a = 2 * pi * ((e.sign * s.t * .5 + k * .17) % 1);
      s.circle(Offset(cx + k * 11 + 8 * cos(a), 120 + 42 * sin(a)), 2.6, C.yellow, fill: true);
    }
  }
  if (lenz && e.abs() > .08) {
    // Поле на индуцирания ток: срещу нарастването или в подкрепа на намаляването.
    final grow = df > 0;
    s.vec(const Offset(cx + 28, 120), grow ? -70 * i.abs() - 14 : 70 * i.abs() + 14, 0, C.violet, label: 'B_i', w: 4);
    s.text(
      grow
          ? tr('потокът расте → B_i му противодейства', 'flux grows → B_i opposes it')
          : tr('потокът намалява → B_i го подкрепя', 'flux drops → B_i supports it'),
      const Offset(200, 20),
      align: 0,
      c: C.violet,
      bold: true,
    );
    s.vec(Offset(mx, 150), grow ? -34 * i.abs() - 8 : 34 * i.abs() + 8, 0, C.red, label: 'F');
  } else {
    s.text(
      e.abs() > .08 ? tr('потокът се променя', 'the flux is changing') : tr('потокът не се променя → ℰ = 0', 'the flux is steady → ℰ = 0'),
      const Offset(200, 20),
      align: 0,
      c: C.text,
    );
  }
  // Галванометър.
  s.line(const Offset(cx, 162), const Offset(cx, 200), C.line, 2);
  s.line(const Offset(cx + 55, 162), const Offset(cx + 55, 200), C.line, 2);
  s.circle(const Offset(cx + 27, 215), 26, C.bg2, fill: true);
  s.circle(const Offset(cx + 27, 215), 26, C.steel, w: 2);
  final a = pi / 2 - i * 1.1;
  s.line(const Offset(cx + 27, 228), Offset(cx + 27 + 30 * cos(a), 228 - 30 * sin(a)), C.red, 2);
  s.text('0', const Offset(cx + 27, 196), align: 0, size: 8, c: C.dim);
  final pl = s.plot(const Rect.fromLTWH(40, 200, 170, 60), 0, 8, -1.7, 1.7, x: 't, s', y: 'Φ, ℰ');
  double fx(double t) => _dipoleFlux(1.5 + 1.3 * cos(w * t));
  double ex(double t) {
    final x = 1.5 + 1.3 * cos(w * t);
    return 3 * x * pow(1 + x * x, -2.5).toDouble() * (-1.3 * w * sin(w * t));
  }

  pl.fn(fx, C.teal);
  pl.fn(ex, C.yellow);
  pl.dot(s.t % 8, e, C.yellow);
  s.text(s.val('ℰ'), const Offset(388, 280), align: 1, c: C.yellow, bold: true);
}
