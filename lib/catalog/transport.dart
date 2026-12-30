import 'kit.dart';

const _metal = Tx(
  'Еднороден изотропен проводник при DC. Учебни стойности при 20 °C, линейна температурна поправка без саморазгряване.',
  'Uniform isotropic wire at DC. Illustrative values at 20 °C with linear temperature correction and no self-heating.',
);

SceneDemo _wire(String kind) => SceneDemo(
  [
    p('m', 'материал 1 Cu, 2 Al', 'material 1 Cu, 2 Al', '', 1, 1, 2, integer: true),
    p('T', 'температура', 'temperature', '°C', 20, -20, 100),
    p('l', 'дължина', 'length', 'm', 10, 1, 50),
    p('A', 'сечение', 'area', 'mm²', 1, .1, 10, scale: 1e-6, log: true),
    p('U', 'напрежение върху проводника', 'voltage across wire', 'mV', 10, -50, 50, scale: .001),
  ],
  [
    o('ρ_0', 'специфично съпротивление при 20 °C', 'resistivity at 20 °C', 'Ω·m', (v) => v['m'] == 1 ? 1.68e-8 : 2.82e-8),
    o('α', 'температурен коефициент', 'temperature coefficient', '1/K', (v) => v['m'] == 1 ? .00393 : .00403),
    o('ρ', 'специфично съпротивление', 'resistivity', 'Ω·m', (v) => v['ρ_0'] * (1 + v['α'] * (v['T'] - 20))),
    o('σ', 'специфична проводимост', 'conductivity', 'S/m', (v) => 1 / v['ρ']),
    o('R', 'съпротивление', 'resistance', 'Ω', (v) => v['ρ'] * v['l'] / v['A']),
    o('G', 'проводимост', 'conductance', 'S', (v) => 1 / v['R']),
    o('E', 'надлъжно поле', 'longitudinal field', 'V/m', (v) => v['U'] / v['l']),
    o('J', 'плътност на тока', 'current density', 'A/m²', (v) => v['σ'] * v['E']),
    o('I', 'ток', 'current', 'A', (v) => v['U'] / v['R']),
  ],
  (v) => [
    st('Материал при температура T', 'Material at temperature T', 'ρ = ρ_0 (1 + α (T - 20))'),
    st('От материала към проводника', 'From material to wire', 'R = ρ l / A'),
    if (kind != 'resistivity') ...[
      st('Обратна величина на ρ', 'Reciprocal resistivity', 'σ = 1 / ρ'),
      st('Проводимост на целия проводник', 'Whole wire conductance', 'G = 1 / R'),
    ],
    st('Пад на единица дължина', 'Drop per unit length', 'E = U / l'),
    st(
      'Локален закон на Ом',
      'Local Ohm law',
      'J = σ E',
      'При положителна σ векторите на тока и полето са съпосочни.',
      'For positive conductivity, current density and field point the same way.',
    ),
    st(
      'Интеграл през сечението',
      'Cross-section integral',
      'I = J A',
      'При еднородно перпендикулярно поле интегралът на J·dA е произведение.',
      'For a uniform normal field the integral of J·dA reduces to a product.',
    ),
  ],
  (s) {
    final l = s['l'], x = 135 + 4 * l, h = 4 + 6 * sqrt(s['A'] * 1e6), m = s['m'] == 1;
    s.poly([const Offset(185, 124), const Offset(44, 124), const Offset(44, 68), const Offset(75, 68)], C.steel, w: 2);
    s.poly([Offset(x, 68), const Offset(363, 68), const Offset(363, 124), const Offset(210, 124)], C.steel, w: 2);
    s.line(const Offset(185, 110), const Offset(185, 138), C.orange, 3);
    s.line(const Offset(210, 117), const Offset(210, 131), C.orange, 3);
    s.block(Rect.fromLTRB(75, 68 - h, x, 68 + h), m ? C.orange : C.steel, m ? 'Cu' : 'Al');
    final sign = s['E'].sign;
    if (sign != 0) {
      final a = Offset((75 + x) / 2, 30), v = Offset(sign * (18 + 30 * (s['E'].abs() / .05)), 0);
      s.arrow(a - v, a + v, C.yellow, label: 'E');
      for (var i = 0; i < 5; i++) {
        final k = cyc(i / 5 + .45 * s.t * sign, 1);
        s.circle(Offset(75 + k * (x - 75), 68), 2, C.yellow, fill: true);
      }
    }
    s.mid('U = ${fq(s['U'], 'V', 3)}      I = ${fq(s['I'], 'A', 3)}', const Offset(200, 153), c: C.teal);
    final curve = kind == 'localOhm', g = kind == 'conductance';
    final maxY = curve
        ? s['σ'] * .05
        : g
        ? s['A'] / s['ρ']
        : 50 * s['ρ'] / s['A'];
    final plot = s.plot(
      const Rect.fromLTWH(54, 184, 308, 76),
      curve ? -.05 : 1,
      curve ? .05 : 50,
      curve ? -maxY : 0,
      maxY,
      x: curve ? 'E (V/m)' : 'l (m)',
      y: curve
          ? 'J (A/m²)'
          : g
          ? 'G (S)'
          : 'R (Ω)',
    );
    plot.fn(
      (z) => curve
          ? s['σ'] * z
          : g
          ? s['A'] / (s['ρ'] * z)
          : s['ρ'] * z / s['A'],
      C.teal,
    );
    s.circle(
      plot.at(
        curve ? s['E'] : l,
        s[curve
            ? 'J'
            : g
            ? 'G'
            : 'R'],
      ),
      4,
      C.orange,
      fill: true,
    );
  },
);

final transport = [
  for (final (id, title, desc, eq, tags) in const [
    (
      'resistivity',
      Tx('Специфично съпротивление', 'Resistivity'),
      Tx(
        'Сравнете меден и алуминиев проводник. Дължината и сечението променят съпротивлението, температурата променя и ρ.',
        'Compare copper and aluminium. Length and area affect resistance, while temperature also changes resistivity.',
      ),
      'R = ρ l / A',
      'проводник copper aluminium wire',
    ),
    (
      'conductance',
      Tx('Проводимост и специфична проводимост', 'Conductance and conductivity'),
      Tx(
        'G описва целия проводник в сименси. σ е свойство на материала в S/m.',
        'G describes the whole wire in siemens. Conductivity is a material property in S/m.',
      ),
      'G = σ A / l',
      'сименс siemens conductance',
    ),
    (
      'localOhm',
      Tx('Диференциална форма на закона на Ом', 'Local form of Ohm’s law'),
      Tx(
        'Сменете знака на напрежението и проследете връзката между локалното поле и тока през сечението.',
        'Reverse voltage to explore how the field controls the current through a cross-section.',
      ),
      'J = σ E',
      'плътност на тока current density differential',
    ),
  ])
    Entry('em.$id', Cat.em, Level.university, title, desc, formula: eq, tags: tags, cond: _metal, src: ['up2:9'], demos: [_wire(id)]),
  Entry(
    'em.drude',
    Cat.em,
    Level.university,
    const Tx('Модел на Друде', 'Drude model'),
    const Tx(
      'Полето ускорява електроните между разсейванията. Дрейфът им е противоположен на условния ток.',
      'The field accelerates electrons between scattering events. Their drift opposes conventional current.',
    ),
    formula: 'σ = n e^2 τ / m',
    tags: 'проводимост дрейф relaxation drift',
    cond: const Tx(
      'Класическа DC граница с постоянно време на релаксация. Не описва квантова статистика или траектории на отделни електрони.',
      'Classical DC limit with constant relaxation time. No quantum statistics or individual electron trajectories.',
    ),
    src: ['up2:9'],
    demos: [
      SceneDemo(
        [
          p('E', 'поле', 'field', 'V/m', .1, -1, 1),
          p('n', 'концентрация', 'number density', '10²⁸/m³', 8.5, 1, 10, scale: 1e28),
          p('τ', 'време на релаксация', 'relaxation time', 'fs', 25, 1, 100, scale: 1e-15),
        ],
        [
          o('m', 'маса на електрона', 'electron mass', 'kg', (v) => K.me),
          o('σ', 'проводимост', 'conductivity', 'S/m', (v) => v['n'] * sq(K.e) * v['τ'] / K.me),
          o('v', 'дрейфова скорост', 'drift velocity', 'm/s', (v) => -K.e * v['E'] * v['τ'] / K.me),
          o('J', 'плътност на тока', 'current density', 'A/m²', (v) => -v['n'] * K.e * v['v']),
        ],
        (v) => [
          st('Дрейф на електроните', 'Electron drift', 'v = -e E τ / m'),
          st('Специфична проводимост', 'Conductivity', 'σ = n e^2 τ / m'),
          st('Условен ток', 'Conventional current', 'J = σ E'),
        ],
        (s) {
          s.block(const Rect.fromLTWH(34, 72, 332, 58), C.steel);
          final speed = s['v'] * 50;
          for (var j = 0; j < 18; j++) {
            final x = cyc(j / 6 + s.t * speed, 1);
            s.circle(Offset(45 + x * 310, 83.0 + 18 * (j ~/ 6)), 4, C.blue, fill: true);
          }
          if (speed != 0) {
            final dx = Offset(s['E'].sign * 85, 0);
            s.arrow(const Offset(200, 38) - dx, const Offset(200, 38) + dx, C.yellow, label: 'J');
            s.arrow(const Offset(200, 150) + dx, const Offset(200, 150) - dx, C.blue, label: 'v');
          }
          final a = s.plot(const Rect.fromLTWH(45, 188, 325, 72), -1, 1, -s['σ'], s['σ'], x: 'E (V/m)', y: 'J (A/m²)');
          a.fn((e) => s['σ'] * e, C.orange);
          s.circle(a.at(s['E'], s['J']), 4, C.yellow, fill: true);
        },
      ),
    ],
  ),
];
