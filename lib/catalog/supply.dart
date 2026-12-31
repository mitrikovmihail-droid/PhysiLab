import 'curves.dart';
import 'kit.dart';

const _src = Tx('Идеален източник с постоянни параметри.', 'Ideal source with constant parameters.');

/// Мост на Грец с товар; [cap] – изглаждащ кондензатор.
Schematic graetz(double u, double load, {double? cap, String diode = 'diode'}) {
  final s = Schematic()
    ..add('U', 'vac', 11, 8, p: {'U': u, 'f': 50})
    ..add('D1', diode, 8, 5, rot: 3)
    ..add('D2', diode, 14, 5, rot: 3)
    ..add('D3', diode, 8, 11, rot: 3)
    ..add('D4', diode, 14, 11, rot: 3)
    ..wire('8,7 8,8')
    ..wire('8,8 8,9')
    ..wire('14,7 14,8')
    ..wire('14,8 14,9')
    ..wire('8,8 9,8')
    ..wire('13,8 14,8')
    ..wire('8,3 8,2 14,2')
    ..wire('14,3 14,2')
    ..wire('8,13 8,14 14,14')
    ..wire('14,13 14,14');
  var x = 14;
  if (cap != null) {
    s
      ..add('C1', 'elcap', 20, 8, rot: 1, p: {'C': cap})
      ..wire('14,2 20,2')
      ..wire('20,2 20,6')
      ..wire('14,14 20,14')
      ..wire('20,14 20,10');
    x = 20;
  }
  return s
    ..add('R1', 'resistor', x + 5, 8, rot: 1, p: {'R': load, 'Rθ': 2})
    ..wire('$x,2 ${x + 5},2 ${x + 5},6')
    ..wire('$x,14 ${x + 5},14 ${x + 5},10');
}

final supply = <Entry>[
  Entry(
    'ps.battery',
    Cat.supply,
    Level.basic,
    const Tx('Батерия', 'Battery'),
    const Tx(
      'Химична реакция поддържа напрежение между полюсите. Вътрешното съпротивление намалява напрежението при натоварване.',
      'A chemical reaction maintains a voltage between the terminals. Internal resistance lowers it under load.',
    ),
    part: 'battery',
    formula: r'U = ℰ - I r',
    tags: 'ЕДН вътрешно съпротивление капацитет EMF capacity',
    src: ['up2:10', 'ch:17'],
    cond: const Tx('Постоянно ЕДН и вътрешно съпротивление.', 'Constant EMF and internal resistance.'),
    limits: const Tx('Разреждането променя ЕДН само в симулацията за капацитет.', 'Discharge changes the EMF only in the capacity simulation.'),
    uses: const Tx('Преносими устройства.', 'Portable devices.'),
    demos: [
      dc(
        'Натоварена батерия',
        'Loaded battery',
        () => loop(r('R1', 10), src: 'E', type: 'battery', p: const {'U': 9, 'r': 1.5}),
        knobs: const ['R1.R', 'E.r', 'E.U'],
      ),
      SceneDemo(
        [
          p('Q_0', 'капацитет', 'capacity', 'mA·h', 2500, 100, 10000, scale: 3.6),
          p('ℰ', 'начално ЕДН', 'initial EMF', 'V', 1.5, 1.2, 12),
          p('r', 'вътрешно съпротивление', 'internal resistance', 'Ω', .2, .01, 2, log: true),
          p('R', 'товар', 'load', 'Ω', 10, 1, 500, log: true),
        ],
        [
          o('I', 'ток', 'current', 'A', (v) => v['ℰ'] / (v['R'] + v['r'])),
          o('U', 'напрежение на клемите', 'terminal voltage', 'V', (v) => v['ℰ'] - v['I'] * v['r']),
          o('t', 'време на работа', 'run time', 's', (v) => v['Q_0'] / v['I']),
          o('W', 'обща енергия', 'total energy', 'J', (v) => v['ℰ'] * v['Q_0']),
        ],
        (v) => [
          st('Ток', 'Current', r'I = \frac{ℰ}{R + r}'),
          st('Напрежение на клемите', 'Terminal voltage', r'U = ℰ - I r'),
          st(
            'Време на работа',
            'Run time',
            r't = \frac{Q_0}{I}',
            '${fmt(v['t'] / 3600, 3)} часа при постоянен ток.',
            '${fmt(v['t'] / 3600, 3)} hours at constant current.',
          ),
          st('Обща енергия', 'Total energy', r'W = ℰ Q_0'),
        ],
        (s) {
          final u = cyc(s.t, 10) / 10, left = 1 - u;
          s.rect(const Rect.fromLTWH(40, 60, 90, 170), C.dim, w: 3, round: 8);
          s.rect(const Rect.fromLTWH(68, 48, 34, 12), C.dim, fill: true, round: 3);
          final h = 160 * left,
              col = left > .5
                  ? C.green
                  : left > .2
                  ? C.orange
                  : C.red;
          s.rect(Rect.fromLTWH(45, 225 - h, 80, h), col.withValues(alpha: .75), fill: true, round: 4);
          s.mid('${fmt(left * 100, 2)} %', const Offset(85, 145), bold: true, size: 17);
          s.line(const Offset(85, 48), const Offset(85, 28), C.teal, 2);
          s.poly(const [Offset(85, 28), Offset(330, 28), Offset(330, 110)], C.teal, w: 2);
          s.poly(const [Offset(85, 230), Offset(85, 262), Offset(330, 262), Offset(330, 180)], C.teal, w: 2);
          s.rect(const Rect.fromLTWH(315, 110, 30, 70), C.orange.withValues(alpha: left > 0 ? .5 : .1), fill: true, round: 4);
          s.mid('R', const Offset(330, 145), bold: true);
          if (left > .01) {
            for (var i = 0; i < 10; i++) {
              final q = (i / 10 + s.t * .12) % 1, d = q * 480;
              final o = d < 245
                  ? Offset(85 + d, 28)
                  : d < 480 - 1 && d - 245 < 0
                  ? Offset(330, 28 + d - 245)
                  : Offset(330 - (d - 245).clamp(0, 245), 262);
              s.glow(o, 8, C.yellow, .8);
            }
          }
          s.mid('I = ${fq(s['I'], 'A', 3)}', const Offset(220, 90), c: C.teal, bold: true, size: 15);
          s.mid('U = ${fq(s['U'], 'V', 3)}', const Offset(220, 118), c: C.yellow, bold: true, size: 15);
          s.mid('t = ${fmt(s['t'] / 3600 * u, 3)} / ${fmt(s['t'] / 3600, 3)} h', const Offset(220, 146), c: C.dim, size: 13);
        },
        title: const Tx('Капацитет и време на работа', 'Capacity and run time'),
      ),
    ],
  ),
  Entry(
    'ps.accumulator',
    Cat.supply,
    Level.school,
    const Tx('Акумулатор', 'Rechargeable battery'),
    const Tx(
      'Химичната реакция е обратима: външен източник вкарва заряд обратно. Литиево-йонните клетки се зареждат първо с постоянен ток, после с постоянно напрежение.',
      'The chemical reaction is reversible: an external source pushes charge back. Lithium-ion cells are charged first at constant current, then at constant voltage.',
    ),
    part: 'accumulator',
    formula: r'I = \frac{U - ℰ}{R + r}',
    tags: 'зареждане литиев оловен charging CC CV lithium',
    src: ['ch:17', 'aoe:9'],
    cond: const Tx('ЕДН расте линейно със заряда (опростен модел).', 'EMF rises linearly with charge (simplified model).'),
    limits: const Tx('Температурата и стареенето не се моделират.', 'Temperature and ageing are not modelled.'),
    uses: const Tx('Автомобили, телефони, резервно захранване.', 'Cars, phones, backup supply.'),
    demos: [
      dc(
        'Зареждане',
        'Charging',
        () => loop(
          Ser([
            r('R1', .5),
            const El('E1', 'battery', {'U': 12, 'r': .05}),
          ]),
          p: const {'U': 14.4},
        ),
        knobs: const ['U.U', 'R1.R', 'E1.U'],
        note: const Tx(
          'Токът влиза в плюса на акумулатора – той е консуматор.',
          'Current enters the battery’s positive terminal – it acts as a load.',
        ),
        steps: (c) {
          final v = {'ℰ': c.p('E1', 'U'), 'r': c.p('E1', 'r'), 'I': (c.p('U', 'U') - c.p('E1', 'U')) / (c.p('R1', 'R') + c.p('E1', 'r'))};
          return [
            c.st(
              'Заряден ток',
              'Charging current',
              r'I = \frac{U - ℰ}{R_1 + r}',
              'A',
              v,
              v['I']! < 0 ? 'Отрицателен ток: акумулаторът се разрежда.' : 'Разликата в напреженията определя тока.',
              v['I']! < 0 ? 'Negative current: the battery is discharging.' : 'The voltage difference sets the current.',
            ),
          ];
        },
      ),
      SceneDemo(
        [
          p('Q', 'капацитет', 'capacity', 'mA·h', 3000, 500, 10000, scale: 3.6),
          p('I_c', 'заряден ток', 'charging current', 'A', 1.5, .2, 5),
          p('r', 'вътрешно съпротивление', 'internal resistance', 'Ω', .08, .02, .15),
        ],
        [
          o('s_1', 'заряд в края на етап I', 'charge at the end of stage I', '', (v) => (4.2 - v['I_c'] * v['r'] - 3.4) / .8),
          o('t_1', 'време с постоянен ток', 'constant-current time', 's', (v) => v['s_1'] * v['Q'] / v['I_c']),
          o('τ', 'времеконстанта на етап II', 'stage II time constant', 's', (v) => v['r'] * v['Q'] / .8),
          o('t_2', 'време до 5 % ток', 'time to 5 % current', 's', (v) => v['τ'] * log(20)),
        ],
        (v) => [
          st(
            'Край на първия етап',
            'End of the first stage',
            r's_1 = \frac{4.2 - I_c r - 3.4}{0.8}',
            'Клетката е моделирана с ЕДН от 3,4 V (празна) до 4,2 V (пълна).',
            'The cell is modelled with an EMF from 3.4 V (empty) to 4.2 V (full).',
          ),
          st('Продължителност', 'Duration', r't_1 = \frac{s_1 Q}{I_c}'),
          st('Намаляване на тока', 'Current decay', r'τ = \frac{r Q}{0.8}'),
          st('До 5 % от тока', 'Down to 5 % current', r't_2 = τ \ln 20'),
        ],
        (s) {
          final T = s['t_1'] + s['t_2'], t = cyc(s.t, 12) / 12 * T, h = T / 3600;
          double cur(double t) => t < s['t_1'] ? s['I_c'] : s['I_c'] * exp(-(t - s['t_1']) / s['τ']);
          double soc(double t) => t < s['t_1'] ? s['I_c'] * t / s['Q'] : 1 - (1 - s['s_1']) * exp(-(t - s['t_1']) / s['τ']);
          double u(double t) => 3.4 + .8 * soc(t) + cur(t) * s['r'];
          final a = s.plot(const Rect.fromLTWH(45, 30, 230, 100), 0, h, 3.3, 4.3, x: 't, h', y: 'U, V');
          a.fn((x) => u(x * 3600), C.yellow, w: 2.4);
          a.vline(s['t_1'] / 3600, C.dim);
          a.dot(t / 3600, u(t), C.yellow, label: fq(u(t), 'V', 3));
          final b = s.plot(const Rect.fromLTWH(45, 165, 230, 95), 0, h, 0, s['I_c'] * 1.15, x: 't, h', y: 'I, A');
          b.fn((x) => cur(x * 3600), C.teal, w: 2.4);
          b.vline(s['t_1'] / 3600, C.dim);
          b.dot(t / 3600, cur(t), C.teal, label: fq(cur(t), 'A', 3));
          final q = soc(t).clamp(0.0, 1.0);
          s.rect(const Rect.fromLTWH(305, 60, 66, 160), C.dim, w: 2.5, round: 8);
          s.rect(const Rect.fromLTWH(325, 50, 26, 10), C.dim, fill: true, round: 3);
          s.rect(Rect.fromLTWH(310, 215 - 150 * q, 56, 150 * q), C.green.withValues(alpha: .7), fill: true, round: 4);
          s.mid('${fmt(q * 100, 3)} %', const Offset(338, 140), bold: true, size: 15);
          s.caption(
            t < s['t_1']
                ? tr('Етап I: постоянен ток', 'Stage I: constant current')
                : tr('Етап II: постоянно напрежение, токът намалява', 'Stage II: constant voltage, the current decays'),
          );
        },
        title: const Tx('Зареждане CC–CV', 'CC–CV charging'),
      ),
      tran(
        'Разряд през товар',
        'Discharge into a load',
        () => loop(r('R1', 10), src: 'E', type: 'accumulator'),
        (q) => q('E', 'Q') * 3,
        (c) {
          final d = c.at('E', c.run!.last.t), z = d.s[0];
          return [
            c.st(
              'Крайна ЕДН',
              'Final EMF',
              r'E_f = E_0 + a z',
              'V',
              {'E_f': d.p['E0']! + z * d.p['span']!, 'E_0': d.p['E0']!, 'a': d.p['span']!, 'z': z},
              'Линеен учебен модел с идеална защита при 0 и 100%. Капацитетът в Ah се умножава по 3600 за C.',
              'Linear model with ideal protection at 0 and 100%. Multiply capacity in Ah by 3600 for C.',
            ),
          ];
        },
        knobs: const ['E.z', 'E.Q', 'E.r', 'R1.R'],
        probes: const [Probe.u('E'), Probe.i('E')],
      ),
    ],
  ),
  Entry(
    'ps.dcsource',
    Cat.supply,
    Level.basic,
    const Tx('Източник на постоянно напрежение', 'DC voltage source'),
    const Tx(
      'Идеалният източник поддържа едно и също напрежение независимо от тока.',
      'An ideal source keeps the same voltage regardless of the current.',
    ),
    part: 'vdc',
    formula: r'U = const',
    tags: 'захранване power supply',
    src: ['sadiku', 'aoe:1'],
    cond: _src,
    limits: const Tx(
      'Няма ограничение на тока: истинският блок би се изключил при късо съединение.',
      'No current limit: a real unit would shut down on a short circuit.',
    ),
    uses: const Tx('Лабораторни захранвания, модели.', 'Bench supplies, models.'),
    demos: [
      dc(
        'Един източник, променлив товар',
        'One source, varying load',
        () => loop(
          Par([
            r('R1', 100),
            const Ser([
              El('S1', 'switch', {'on': 1}),
              El('R2', 'resistor', {'R': 47}),
            ]),
          ]),
          p: const {'U': 12},
        ),
        knobs: const ['S1.on', 'U.U', 'R1.R', 'R2.R'],
      ),
    ],
  ),
  Entry(
    'ps.acsource',
    Cat.supply,
    Level.school,
    const Tx('Източник на променливо напрежение', 'AC voltage source'),
    const Tx(
      'Напрежението се изменя синусоидално. Ефективната стойност е тази, която дава същата топлина като постоянно напрежение.',
      'The voltage varies sinusoidally. The RMS value gives the same heat as an equal DC voltage.',
    ),
    part: 'vac',
    formula: r'u = \sqrt{2} U \sin(2π f t + φ)',
    tags: 'ефективна стойност амплитуда честота rms amplitude mains',
    src: ['up2:15', 'sadiku'],
    cond: _src,
    uses: const Tx('Електрическа мрежа, сигнали.', 'Mains, signals.'),
    demos: [
      acs(
        'Мрежово напрежение',
        'Mains voltage',
        () => loop(const El('R1', 'resistor', {'R': 529, 'Rθ': 2}), type: 'vac', p: const {'U': 230, 'f': 50}),
        (c) {
          final v = {'U_m': c.p('U', 'U') * sqrt(2), 'T': 1 / c.p('U', 'f'), 'f': c.p('U', 'f'), 'P': c.ac!.power('R1')};
          return [
            c.st('Амплитуда', 'Amplitude', r'U_m = \sqrt{2} U', 'V', v),
            c.st('Период', 'Period', r'T = \frac{1}{f}', 's', v),
            c.st('Мощност', 'Power', r'P = \frac{U^2}{R_1}', 'W', v),
          ];
        },
        knobs: const ['U.U', 'U.f', 'U.φ', 'R1.R'],
        probes: const [Probe.u('R1')],
      ),
    ],
  ),
  Entry(
    'ps.currentsource',
    Cat.supply,
    Level.university,
    const Tx('Източник на ток', 'Current source'),
    const Tx('Поддържа постоянен ток, а напрежението му се нагажда според товара.', 'Keeps a constant current while its voltage adapts to the load.'),
    part: 'idc',
    formula: r'U = I_J R',
    tags: 'константен ток constant current driver',
    src: ['sadiku', 'aoe:2'],
    cond: _src,
    limits: const Tx('Няма ограничение на напрежението.', 'No compliance limit.'),
    uses: const Tx('Захранване на светодиоди, измерване на съпротивление.', 'LED drivers, resistance measurement.'),
    demos: [
      dc(
        'Два светодиода с еднакъв ток',
        'Two LEDs with equal current',
        () => loop(
          const Ser([
            El('LED1', 'led', {}),
            El('LED2', 'led', {'Is': 8.6e-28, 'λ': 465e-9}),
            El('R1', 'resistor', {'R': 47}),
          ]),
          src: 'J',
          type: 'idc',
          p: const {'I': .02},
        ),
        knobs: const ['J.I', 'R1.R'],
      ),
    ],
  ),
  Entry(
    'ps.solar',
    Cat.supply,
    Level.school,
    const Tx('Слънчева клетка', 'Solar cell'),
    const Tx(
      'Светлината създава ток в p–n преход. При определен товар мощността е най-голяма.',
      'Light creates a current in a p–n junction. At a certain load the power is greatest.',
    ),
    part: 'solar',
    formula: r'I = I_{ph} - I_S (\e{\frac{U_j}{n U_T}} - 1) - \frac{U_j}{R_{sh}}',
    tags: 'соларна фотоволтаик панел photovoltaic MPP',
    src: ['sze', 'up3'],
    cond: const Tx('Едно-диоден модел при 27 °C.', 'Single-diode model at 27 °C.'),
    limits: const Tx('Влиянието на температурата не се отчита.', 'Temperature influence is ignored.'),
    uses: const Tx('Фотоволтаични централи, калкулатори.', 'Photovoltaic plants, calculators.'),
    demos: [
      dc(
        'Клетка с товар',
        'Cell with a load',
        () => loop(r('R1', .18), src: 'PV1', type: 'solar', p: const {}),
        knobs: const ['PV1.G', 'R1.R', 'PV1.Isc'],
        steps: (c) {
          final s = c.dcAt('PV1'),
              v = {
                'G': c.p('PV1', 'G'),
                'I_{sc}': c.p('PV1', 'Isc'),
                'I_sc': c.p('PV1', 'Isc'),
                'I_ph': c.p('PV1', 'Isc') * c.p('PV1', 'G') / 1000,
                'P': -s.power,
              };
          return [
            c.st('Фототок', 'Photocurrent', r'I_{ph} = I_{sc} \frac{G}{1000}', 'A', v),
            c.st('Мощност към товара', 'Power to the load', r'P = U_{R1} I_{R1}', 'W', v),
          ];
        },
      ),
      SceneDemo(
        [
          p('G', 'облъченост', 'irradiance', 'W/m²', 1000, 50, 1200),
          p('I_sc', 'ток на късо съединение', 'short-circuit current', 'A', 3, .5, 10),
          p('R', 'товар', 'load', 'Ω', .2, .02, 5, log: true),
          p('A', 'площ', 'area', 'cm²', 100, 20, 300, scale: 1e-4),
        ],
        [
          o('U', 'напрежение', 'voltage', 'V', (v) {
            var a = 0.0, b = 1.0;
            for (var i = 0; i < 45; i++) {
              final m = (a + b) / 2;
              _sol(v, m) > m / v['R'] ? a = m : b = m;
            }
            return (a + b) / 2;
          }),
          o('I', 'ток', 'current', 'A', (v) => v['U'] / v['R']),
          o('P', 'мощност', 'power', 'W', (v) => v['U'] * v['I']),
          o('η', 'КПД', 'efficiency', '', (v) => v['P'] / (v['G'] * v['A'])),
        ],
        (v) => [
          st('Ток през товара', 'Load current', r'I = \frac{U}{R}'),
          st('Мощност', 'Power', r'P = U I'),
          st('КПД', 'Efficiency', r'η = \frac{P}{G A}'),
        ],
        (s) {
          final m = memo('solar', [s['G'], s['I_sc']], () => [for (var i = 0; i <= 130; i++) (i * .68 / 130, _sol(s.v, i * .68 / 130))]);
          final best = m.reduce((a, b) => a.$1 * a.$2 > b.$1 * b.$2 ? a : b);
          final g = s.plot(const Rect.fromLTWH(45, 95, 330, 160), 0, .68, 0, s['I_sc'] * 1.3, x: 'U, V', y: 'I, A');
          g.pts(m, C.blue, w: 2.6);
          final k = s['I_sc'] * 1.2 / (s['I_sc'] * .6 * 1.3);
          g.pts([for (final e in m) (e.$1, max(0, e.$1 * e.$2) * k)], C.orange, w: 1.8);
          g.fn((x) => x / s['R'], C.dim, w: 1.2);
          g.dot(best.$1, best.$2, C.orange);
          s.mid('MPP ${fq(best.$1 * best.$2, 'W', 3)}', g.at(best.$1, best.$2) - const Offset(40, 14), c: C.orange, size: 10);
          g.dot(s['U'], s['I'], C.yellow, guides: true, label: fq(s['P'], 'W', 3));
          for (var i = 0; i < 9; i++) {
            final q = (s.t * .6 + rnd(i)) % 1, x = 60.0 + i * 34;
            s.line(Offset(x + 20 - 18 * q, 20 + 34 * q), Offset(x + 14 - 18 * q, 31 + 34 * q), C.yellow.withValues(alpha: s['G'] / 1300), 2);
          }
          s.rect(const Rect.fromLTWH(45, 66, 330, 10), const Color(0xFF1E4FA3), fill: true, round: 2);
          s.mid(tr('мощност', 'power'), g.at(.12, best.$1 * best.$2 * k * .32), c: C.orange, size: 10);
        },
        title: const Tx('Характеристика и точка на максимална мощност', 'Characteristic and maximum power point'),
      ),
    ],
  ),
  Entry(
    'ps.fuse',
    Cat.supply,
    Level.basic,
    const Tx('Предпазител', 'Fuse'),
    const Tx(
      'Тънка жичка, която се стопява при прекалено голям ток и прекъсва веригата, преди проводниците да прегреят.',
      'A thin wire that melts when the current is too large and opens the circuit before the wiring overheats.',
    ),
    part: 'fuse',
    formula: r'\t{∫(I² − Iₙ²)dt ≥ I²t}',
    tags: 'стопяем защита късо съединение melting short circuit',
    src: ['sadiku', 'mohan'],
    cond: const Tx('Опростен топлинен модел с интеграл на топене I²t.', 'Simplified thermal model with a melting integral I²t.'),
    limits: const Tx('Електрическата дъга не се моделира.', 'The electric arc is not modelled.'),
    uses: const Tx('Защита на уреди и инсталации.', 'Protecting appliances and wiring.'),
    demos: [
      tran(
        'Изгаряне при претоварване',
        'Blowing on overload',
        () => loop(
          Ser([
            const El('FU1', 'fuse', {'In': 1, 'I2t': 2}),
            Par([
              r('R1', 24),
              const Ser([
                El('S1', 'tswitch', {'t0': .2}),
                El('R2', 'resistor', {'R': 3, 'Rθ': 1}),
              ]),
            ]),
          ]),
          p: const {'U': 12},
        ),
        (q) => 1.0,
        _fuseSteps,
        knobs: const ['R2.R', 'FU1.In', 'FU1.I2t'],
        probes: const [Probe.i('FU1')],
      ),
      dc(
        'Нормален режим',
        'Normal operation',
        () => loop(
          Ser([
            const El('FU1', 'fuse', {'In': 1}),
            r('R1', 24),
          ]),
          p: const {'U': 12},
        ),
        knobs: const ['R1.R', 'FU1.In'],
      ),
    ],
  ),
  Entry(
    'ps.breaker',
    Cat.supply,
    Level.school,
    const Tx('Автоматичен прекъсвач', 'Circuit breaker'),
    const Tx(
      'Биметална пластина реагира бавно на претоварване, а електромагнит – мигновено на късо съединение. След изключване може да се включи отново.',
      'A bimetal strip reacts slowly to overload and an electromagnet instantly to a short circuit. It can be reset after tripping.',
    ),
    part: 'breaker',
    formula: r'I ≥ m I_n',
    tags: 'автомат претоварване късо съединение overload MCB',
    src: ['sadiku'],
    cond: const Tx('Топлинен интеграл и мигновен праг m·Iₙ.', 'Thermal integral and instantaneous threshold m·Iₙ.'),
    limits: const Tx('Не повтаря точно стандартните криви B, C, D.', 'Does not reproduce the standard B, C, D curves exactly.'),
    uses: const Tx('Електрически табла.', 'Distribution boards.'),
    demos: [
      tran(
        'Късо съединение',
        'Short circuit',
        () => loop(
          Ser([
            const El('QF1', 'breaker', {'In': 10, 'm': 5}),
            r('R1', .5),
            Par([
              const El('R2', 'resistor', {'R': 46, 'Rθ': .1}),
              const El('S1', 'tswitch', {'t0': .02}),
            ]),
          ]),
          p: const {'U': 230},
        ),
        (q) => .05,
        (c) => [
          say('Нормален ток', 'Normal current', null, fq(c.at('QF1', .01).cur, 'A', 3), fq(c.at('QF1', .01).cur, 'A', 3)),
          say(
            'Ток на късо съединение',
            'Short-circuit current',
            r'I_k = \frac{U}{R_1}',
            'Би достигнал ${fq(c.p('U', 'U') / c.p('R1', 'R'), 'A', 3)}.',
            'It would reach ${fq(c.p('U', 'U') / c.p('R1', 'R'), 'A', 3)}.',
          ),
          c.st(
            'Праг на мигновено изключване',
            'Instantaneous trip threshold',
            r'I_m = m I_n',
            'A',
            {'m': c.p('QF1', 'm'), 'I_n': c.p('QF1', 'In'), 'I_m': c.p('QF1', 'm') * c.p('QF1', 'In')},
            'Прекъсвачът изключва още при първата стъпка.',
            'The breaker trips at once.',
          ),
        ],
        knobs: const ['QF1.In', 'QF1.m', 'R2.R'],
        probes: const [Probe.i('QF1')],
      ),
      tran(
        'Претоварване',
        'Overload',
        () => loop(
          Ser([
            const El('QF1', 'breaker', {'In': 10, 'm': 5, 'I2t': 2000}),
            const El('R1', 'resistor', {'R': 11.5, 'Rθ': .02}),
          ]),
          p: const {'U': 230},
        ),
        (q) => 12,
        _fuseSteps,
        knobs: const ['R1.R', 'QF1.In', 'QF1.I2t'],
        probes: const [Probe.i('QF1')],
      ),
    ],
  ),
  Entry(
    'ps.switch',
    Cat.supply,
    Level.basic,
    const Tx('Прекъсвач (ключ)', 'Switch'),
    const Tx(
      'Затваря или отваря веригата. През отворен ключ не тече ток, а цялото напрежение е върху контактите му.',
      'Closes or opens the circuit. No current flows through an open switch and the whole voltage appears across its contacts.',
    ),
    part: 'switch',
    formula: r'I = 0',
    tags: 'ключ контакт open closed',
    src: ['up2:9'],
    cond: const Tx('Контактно съпротивление 1 mΩ; отвореният ключ е идеален.', 'Contact resistance 1 mΩ; an open switch is ideal.'),
    uses: const Tx('Осветление, уреди.', 'Lighting, appliances.'),
    demos: [
      dc(
        'Ключ и лампа',
        'Switch and lamp',
        () => loop(
          const Ser([
            El('S1', 'switch', {'on': 1}),
            El('HL1', 'lamp', {'Un': 12, 'Pn': 5}),
          ]),
          p: const {'U': 12},
        ),
        knobs: const ['S1.on', 'U.U'],
      ),
      dc(
        'Два ключа: „И“ и „ИЛИ“',
        'Two switches: AND and OR',
        () => loop(
          const Par([
            Ser([
              El('S1', 'switch', {'on': 1}),
              El('S2', 'switch', {'on': 0}),
              El('HL1', 'lamp', {'Un': 12, 'Pn': 5}),
            ]),
            Ser([
              Par([
                El('S3', 'switch', {'on': 1}),
                El('S4', 'switch', {'on': 0}),
              ]),
              El('HL2', 'lamp', {'Un': 12, 'Pn': 5}),
            ]),
          ]),
          p: const {'U': 12},
        ),
        knobs: const ['S1.on', 'S2.on', 'S3.on', 'S4.on'],
      ),
    ],
  ),
  Entry(
    'ps.changeover',
    Cat.supply,
    Level.school,
    const Tx('Превключвател', 'Changeover switch'),
    const Tx(
      'Свързва общия извод с един от два контакта. С два превключвателя лампа се управлява от две места.',
      'Connects the common terminal to one of two contacts. Two of them control a lamp from two places.',
    ),
    part: 'spdt',
    formula: null,
    tags: 'девиатор стълбищно осветление two-way SPDT staircase',
    src: ['aoe:1'],
    cond: const Tx('Идеални контакти с 1 mΩ.', 'Ideal contacts of 1 mΩ.'),
    uses: const Tx('Стълбищно осветление, избор на източник.', 'Staircase lighting, source selection.'),
    demos: [
      dc(
        'Управление от две места',
        'Control from two places',
        () => Schematic()
          ..add('S1', 'spdt', 5, 4)
          ..add('S2', 'spdt', 13, 4, rot: 2, p: {'pos': 1})
          ..add('HL1', 'lamp', 19, 7, rot: 1, p: {'Un': 12, 'Pn': 5})
          ..add('U', 'vdc', 9, 11, p: {'U': 12})
          ..wire('7,3 11,3')
          ..wire('7,5 11,5')
          ..wire('15,4 19,4 19,5')
          ..wire('19,9 19,11 11,11')
          ..wire('7,11 1,11 1,4 3,4'),
        knobs: const ['S1.pos', 'S2.pos', 'U.U'],
      ),
      dc(
        'Избор на светодиод',
        'Selecting an LED',
        () => Schematic()
          ..add('S1', 'spdt', 5, 5)
          ..add('R1', 'resistor', 11, 3, p: {'R': 330})
          ..add('R2', 'resistor', 11, 7, p: {'R': 330})
          ..add('LED1', 'led', 17, 3)
          ..add('LED2', 'led', 17, 7, p: {'Is': 5.8e-27, 'λ': 525e-9})
          ..add('U', 'vdc', 10, 12, p: {'U': 9})
          ..wire('7,4 8,4 8,3 9,3')
          ..wire('7,6 8,6 8,7 9,7')
          ..wire('13,3 15,3')
          ..wire('13,7 15,7')
          ..wire('19,3 21,3 21,7')
          ..wire('19,7 21,7')
          ..wire('21,7 21,12 12,12')
          ..wire('8,12 1,12 1,5 3,5'),
        knobs: const ['S1.pos', 'U.U', 'R1.R', 'R2.R'],
      ),
    ],
  ),
  Entry(
    'ps.button',
    Cat.supply,
    Level.basic,
    const Tx('Бутон', 'Push button'),
    const Tx('Затваря веригата само докато е натиснат.', 'Closes the circuit only while it is pressed.'),
    part: 'button',
    formula: null,
    tags: 'звънец pull-up doorbell debounce',
    src: ['aoe:1'],
    cond: const Tx('Идеален контакт без трептене.', 'Ideal contact without bounce.'),
    limits: const Tx('Трептенето на контактите е показано отделно като пример.', 'Contact bounce is shown separately as an example.'),
    uses: const Tx('Клавиатури, пускове, звънци.', 'Keyboards, start controls, doorbells.'),
    demos: [
      dc(
        'Бутон с издърпващ резистор',
        'Button with a pull-up resistor',
        () => Schematic()
          ..add('U', 'vdc', 2, 7, rot: 1, p: {'U': 5})
          ..add('R1', 'resistor', 9, 4, rot: 1, p: {'R': 10000})
          ..add('SB1', 'button', 9, 10, rot: 1)
          ..add('V1', 'voltmeter', 16, 10, rot: 1)
          ..wire('2,5 2,1 9,1 9,2')
          ..wire('9,6 9,7')
          ..wire('9,7 9,8')
          ..wire('9,7 16,7 16,8')
          ..wire('9,12 9,13')
          ..wire('2,9 2,13 9,13')
          ..wire('9,13 16,13 16,12'),
        knobs: const ['SB1.on', 'R1.R', 'U.U'],
        note: const Tx('Отпуснат бутон – високо ниво; натиснат – ниско ниво.', 'Released – high level; pressed – low level.'),
      ),
      SceneDemo(
        [
          p('t_b', 'време на трептене', 'bounce time', 'ms', 5, 1, 20, scale: 1e-3),
          p('R', 'резистор', 'resistor', 'kΩ', 10, 1, 100, scale: 1e3),
          p('C', 'кондензатор', 'capacitor', 'µF', 1, .01, 4.7, scale: 1e-6),
        ],
        [o('τ', 'времеконстанта', 'time constant', 's', (v) => v['R'] * v['C'])],
        (v) => [
          st(
            'Времеконстанта на филтъра',
            'Filter time constant',
            r'τ = R C',
            v['τ'] > v['t_b'] ? 'τ е по-голяма от времето на трептене – преходът е чист.' : 'τ е твърде малка и трептенето преминава.',
            v['τ'] > v['t_b'] ? 'τ exceeds the bounce time – the edge is clean.' : 'τ is too small and the bounce gets through.',
          ),
        ],
        (s) {
          final T = max(5 * s['τ'], 3 * s['t_b']);
          final m = memo('bounce', [s['t_b'], s['R'], s['C']], () {
            final raw = <(double, double)>[], f = <(double, double)>[];
            var u = 5.0;
            final edges = [for (var i = 0; i < 9; i++) s['t_b'] * (i + rnd(i) * .7) / 9]..sort();
            for (var i = 0; i <= 600; i++) {
              final t = -.1 * T + 1.1 * T * i / 600;
              final n = edges.where((e) => e <= t).length, low = t >= 0 && n.isOdd || t > s['t_b'];
              final x = low ? 0.0 : 5.0;
              u += (x - u) * (1 - exp(-1.1 * T / 600 / s['τ']));
              raw.add((t * 1e3, x));
              f.add((t * 1e3, u));
            }
            return (raw, f);
          });
          final a = s.plot(const Rect.fromLTWH(45, 35, 335, 90), -.1 * T * 1e3, T * 1e3, 0, 5.5, x: 't, ms', y: 'u, V');
          a.pts(m.$1, C.red, w: 1.6);
          a.hline(2.5, C.dim);
          final b = s.plot(const Rect.fromLTWH(45, 165, 335, 90), -.1 * T * 1e3, T * 1e3, 0, 5.5, x: 't, ms', y: 'u_C, V');
          b.pts(m.$2, C.teal, w: 2.4);
          b.hline(2.5, C.dim);
          final x = -.1 * T * 1e3 + 1.1 * T * 1e3 * (cyc(s.t, 5) / 5);
          a.vline(x, C.yellow);
          b.vline(x, C.yellow);
          s.caption(tr('Горе: контактът трепти. Долу: след RC филтър', 'Top: the contact bounces. Bottom: after an RC filter'));
        },
        title: const Tx('Трептене на контактите', 'Contact bounce'),
      ),
    ],
  ),
  Entry(
    'ps.relay',
    Cat.supply,
    Level.school,
    const Tx('Реле', 'Relay'),
    const Tx(
      'Малък ток през намотката създава магнитно поле, което привлича котвата и превключва отделна силова верига.',
      'A small coil current creates a magnetic field that pulls the armature and switches a separate power circuit.',
    ),
    part: 'relay',
    formula: r'i = \frac{U}{r}(1 - \e{-\frac{r t}{L}})',
    tags: 'намотка контакт котва coil armature isolation',
    src: ['aoe:12', 'sadiku'],
    cond: const Tx('Постоянна индуктивност; прагове на ток с хистерезис.', 'Constant inductance; current thresholds with hysteresis.'),
    limits: const Tx('Механичното закъснение на котвата не се моделира.', 'The mechanical delay of the armature is not modelled.'),
    uses: const Tx('Автомобили, автоматика, управление на мрежови товари.', 'Cars, automation, mains switching.'),
    demos: [
      dc('Управление на лампа', 'Controlling a lamp', () => _relay(const {'on': 1}, 'switch'), knobs: const ['S1.on', 'U1.U', 'U2.U']),
      tran(
        'Задействане във времето',
        'Pull-in over time',
        () => _relay(const {'t0': .002, 'tw': .02}, 'tswitch', diode: true),
        (q) => .04,
        (c) {
          final r = c.p('K1', 'r'), L = c.p('K1', 'L'), i = c.p('K1', 'Ion'), im = c.p('U1', 'U') / r;
          final v = {'τ': L / r, 'L': L, 'r': r, 'I_m': im, 'I_1': i, if (i < im) 't_1': -L / r * log(1 - i / im)};
          return [
            c.st('Времеконстанта на намотката', 'Coil time constant', r'τ = \frac{L}{r}', 's', v),
            c.st('Краен ток', 'Final current', r'I_m = \frac{U_1}{r}', 'A', v),
            if (i < im)
              c.st(
                'Време до задействане',
                'Pull-in time',
                r't_1 = -τ \ln(1 - \frac{I_1}{I_m})',
                's',
                v,
                'Диодът D1 поема тока при изключване.',
                'Diode D1 takes over the current at switch-off.',
              )
            else
              say('Токът не достига за задействане', 'The current is too small to pull in', r'I_m < I_1'),
          ];
        },
        knobs: const ['U1.U', 'K1.L', 'K1.Ion'],
        probes: const [
          Probe.i('K1', scale: 100, label: 'i(K1)·100'),
          Probe.u('HL1', scale: -1),
        ],
      ),
    ],
  ),
  Entry(
    'ps.contactor',
    Cat.supply,
    Level.university,
    const Tx('Контактор', 'Contactor'),
    const Tx(
      'Мощно реле за двигатели и големи товари. Собственият му контакт го задържа включен след отпускане на бутона „Пуск“.',
      'A power relay for motors and heavy loads. Its own contact keeps it on after the Start button is released.',
    ),
    part: 'contactor',
    formula: null,
    tags: 'самозадържане пуск стоп latching start stop',
    src: ['sadiku'],
    cond: const Tx('Самозадържане с реле или отделен контактор с два свързани контакта.', 'A self-holding relay or a separate two-pole contactor.'),
    limits: const Tx('Трифазните контакти и дъгогасенето не се моделират.', 'Three-phase contacts and arc quenching are not modelled.'),
    uses: const Tx('Пускане на електродвигатели.', 'Motor starters.'),
    demos: [
      tran(
        'Самозадържане: пуск и стоп',
        'Self-holding: start and stop',
        _latch,
        (q) => .5,
        (c) => [
          say(
            'Натискане на „Пуск“ (S1)',
            'Pressing Start (S1)',
            null,
            'Намотката получава ток и контактът се затваря.',
            'The coil is energised and the contact closes.',
          ),
          say(
            'Бутонът е отпуснат',
            'The button is released',
            null,
            'Токът продължава през контакта на самия контактор.',
            'The current continues through the contactor’s own contact.',
          ),
          say(
            'Натискане на „Стоп“ (S2)',
            'Pressing Stop (S2)',
            null,
            'Веригата се прекъсва и контакторът отпуска.',
            'The circuit is broken and the contactor drops out.',
          ),
        ],
        knobs: const ['S1.t0', 'S1.tw', 'S2.t0'],
        probes: const [
          Probe.i('K1', scale: -100, label: 'i(K1)·100'),
          Probe.u('HL1'),
        ],
      ),
      tran(
        'Закъснение на два контакта',
        'Two delayed contacts',
        () => Schematic()
          ..add('U', 'pulse', 0, 5, rot: 1, p: {'U': 12, 'f': 5, 'D': .5})
          ..add('K1', 'contactor', 10, 5)
          ..add('E', 'vdc', 20, 5, rot: 1, p: {'U': 5})
          ..add('R1', 'resistor', 10, -1, rot: 1, p: {'R': 100})
          ..add('R2', 'resistor', 14, -1, rot: 1, p: {'R': 200})
          ..wire('0,3 0,1 6,1 6,3')
          ..wire('0,7 0,10 6,10')
          ..wire('6,7 6,10')
          ..wire('6,10 10,10')
          ..wire('10,7 10,10')
          ..wire('10,10 14,10')
          ..wire('14,7 14,10')
          ..wire('14,10 20,10 20,7')
          ..wire('10,1 10,3')
          ..wire('14,1 14,3')
          ..wire('10,-3 10,-5 14,-5')
          ..wire('14,-3 14,-5')
          ..wire('14,-5 20,-5 20,3'),
        (q) => 2 / q('U', 'f'),
        (c) => [
          c.st(
            'Времеконстанта на бобината',
            'Coil time constant',
            r'τ = L / r',
            's',
            {'τ': c.p('K1', 'L') / c.p('K1', 'r'), 'L': c.p('K1', 'L'), 'r': c.p('K1', 'r')},
            'Необходимо е непрекъснато пресичане на прага за зададеното закъснение.',
            'The threshold must remain crossed for the full delay.',
          ),
        ],
        knobs: const ['K1.Ion', 'K1.td', 'U.f'],
        probes: const [Probe.i('R1'), Probe.i('R2')],
      ),
    ],
  ),
];

double _sol(Vals v, double u) => -deviceCurrent('solar', {'G': v['G'], 'Isc': v['I_sc'], 'Is': 1e-9, 'n': 1.1, 'Rs': .01, 'Rsh': 100}, u);

List<CalcStep> _fuseSteps(CircuitCtx c) {
  final id = c.sim.sch.parts.firstWhere((p) => p.type == 'fuse' || p.type == 'breaker').id, n = c.p(id, 'In'), q = c.p(id, 'I2t');
  var im = 0.0, tb = -1.0, ts = 0.0;
  for (var i = 0; i < 2000; i++) {
    final t = c.end * i / 2000, s = c.at(id, t);
    if (s.cur > im + 1e-6) {
      im = s.cur;
      ts = t;
    }
    if (tb < 0 && s.s[1] > .5) tb = t;
  }
  final v = {'I_n': n, 'I_m': im, 'x': im / n, 'q': q, if (im > n) 't_q': q / (im * im - n * n)};
  return [
    c.st('Претоварване', 'Overload factor', r'x = \frac{I_m}{I_n}', '', v),
    if (im > n)
      c.st(
        'Очаквано време до изключване',
        'Expected time to open',
        r't_q = \frac{q}{I_m^2 - I_n^2}',
        's',
        v,
        'q = I²t е интегралът на топене.',
        'q = I²t is the melting integral.',
      )
    else
      say('Токът е в допустимите граници', 'The current is within limits', r'I ≤ I_n'),
    if (tb >= 0)
      say(
        'Прекъсване',
        'Opening',
        null,
        'Веригата е прекъсната ${fq(tb - ts, 's', 3)} след претоварването.',
        'The circuit opened ${fq(tb - ts, 's', 3)} after the overload.',
      )
    else if (im > n)
      say('Още не е изключил', 'Not open yet', null, 'Показаното време е по-кратко от необходимото.', 'The displayed time is shorter than needed.'),
  ];
}

Schematic _relay(Map<String, double> s1, String type, {bool diode = false}) {
  final s = Schematic()
    ..add('U1', 'vdc', 2, 9, rot: 1, p: {'U': 12})
    ..add('S1', type, 6, 4, p: s1)
    ..add('K1', 'relay', 14, 9)
    ..add('HL1', 'lamp', 21, 4, p: {'Un': 24, 'Pn': 20})
    ..add('U2', 'vdc', 25, 9, rot: 1, p: {'U': 24})
    ..wire('2,7 2,4 4,4')
    ..wire('17,7 17,4 19,4')
    ..wire('23,4 25,4 25,7')
    ..wire('16,11 16,14 25,14 25,11');
  if (diode) {
    s
      ..add('D1', 'diode', 9, 9, rot: 3)
      ..wire('8,4 9,4')
      ..wire('9,4 9,7')
      ..wire('9,4 11,4 11,7')
      ..wire('9,11 9,14')
      ..wire('11,11 11,14 9,14')
      ..wire('9,14 2,14 2,11');
  } else {
    s
      ..wire('8,4 11,4 11,7')
      ..wire('11,11 11,14 2,14 2,11');
  }
  return s;
}

/// Пуск/стоп: S1 паралелно на нормално отворения контакт на K1, S2 – последователно.
Schematic _latch() => Schematic()
  ..add('U', 'vdc', 2, 10, rot: 1, p: {'U': 12})
  ..add('S2', 'tswitch', 6, 3, p: {'t0': .35, 'on': 1})
  ..add('S1', 'tswitch', 13, 3, p: {'t0': .05, 'tw': .06})
  ..add('K1', 'relay', 13, 10, rot: 2)
  ..add('HL1', 'lamp', 21, 10, rot: 1, p: {'Un': 12, 'Pn': 5})
  ..wire('2,8 2,3 4,3')
  ..wire('8,3 9,3')
  ..wire('9,3 11,3')
  ..wire('9,3 9,5 7,5 7,14 10,14 10,12')
  ..wire('15,3 16,3')
  ..wire('16,3 16,6')
  ..wire('16,6 16,8')
  ..wire('16,6 11,6 11,8')
  ..wire('16,3 21,3 21,8')
  ..wire('16,12 16,17')
  ..wire('21,12 21,17 16,17')
  ..wire('16,17 2,17 2,12');
