import 'kit.dart';

/// The left and right rails are fixed at E1 and E2 above the bottom wire.
Schematic _parallel() => Schematic()
  ..add('E1', 'vdc', 0, 6, rot: 1, p: {'U': 12})
  ..add('E2', 'vdc', 20, 6, rot: 1, p: {'U': 5})
  ..add('R1', 'resistor', 5, 0, p: {'R': 100})
  ..add('R2', 'resistor', 15, 0, p: {'R': 200})
  ..add('R3', 'resistor', 10, 6, rot: 1, p: {'R': 300})
  ..wire('0,4 0,0 3,0')
  ..wire('7,0 10,0')
  ..wire('10,0 13,0')
  ..wire('17,0 20,0 20,4')
  ..wire('10,0 10,4')
  ..wire('0,8 0,12 10,12')
  ..wire('10,8 10,12')
  ..wire('10,12 20,12 20,8');

/// Идеален източник E2 между двата неизвестни възела A (R1, R2) и B (R3).
Schematic _super() => Schematic()
  ..add('E1', 'vdc', 0, 6, rot: 1, p: {'U': 12})
  ..add('R1', 'resistor', 5, 0, p: {'R': 100})
  ..add('R2', 'resistor', 9, 6, rot: 1, p: {'R': 200})
  ..add('E2', 'vdc', 13, 0, rot: 2, p: {'U': 5})
  ..add('R3', 'resistor', 17, 6, rot: 1, p: {'R': 300})
  ..wire('0,4 0,0 3,0')
  ..wire('7,0 9,0')
  ..wire('9,0 11,0')
  ..wire('9,0 9,4')
  ..wire('15,0 17,0 17,4')
  ..wire('0,8 0,12 9,12')
  ..wire('9,8 9,12')
  ..wire('9,12 17,12 17,8');

List<CalcStep> _supernode(CircuitCtx c) {
  final v = {
    'R_1': c.p('R1', 'R'),
    'R_2': c.p('R2', 'R'),
    'R_3': c.p('R3', 'R'),
    'E_1': c.p('E1', 'U'),
    'E_2': c.p('E2', 'U'),
    'V_A': c.dcAt('R2').u,
    'V_B': c.dcAt('R3').u,
    'I_1': c.dcAt('R1').cur,
    'I_2': c.dcAt('R2').cur,
    'I_3': c.dcAt('R3').cur,
  };
  v['G'] = 1 / v['R_1']! + 1 / v['R_2']! + 1 / v['R_3']!;
  v['I_s'] = v['I_1']! - v['I_2']! - v['I_3']!;
  return [
    law(
      'Обща обвивка около A и B',
      'One boundary around A and B',
      r'\frac{V_A-E_1}{R_1} + \frac{V_A}{R_2} + \frac{V_B}{R_3} = 0',
      'Токът през E2 е вътрешен за обвивката и не участва.',
      'The current through E2 is internal to the boundary and drops out.',
    ),
    law('Връзка между потенциалите', 'Voltage constraint', 'V_B = V_A + E_2'),
    c.st('Обща проводимост', 'Total conductance', r'G = \frac{1}{R_1}+\frac{1}{R_2}+\frac{1}{R_3}', 'S', v),
    c.st(
      'Потенциал на A',
      'Potential of A',
      r'V_A = \frac{E_1/R_1 - E_2/R_3}{G}',
      'V',
      v,
      'Две уравнения с две неизвестни. Сравнено с модифицирания възлов анализ.',
      'Two equations with two unknowns, compared with modified nodal analysis.',
    ),
    c.st('Потенциал на B', 'Potential of B', 'V_B = V_A + E_2', 'V', v),
    c.st('Ток през R1', 'Current in R1', 'I_1 = (E_1 - V_A) / R_1', 'A', v),
    c.st('Ток през R2', 'Current in R2', 'I_2 = V_A / R_2', 'A', v),
    c.st('Ток през R3', 'Current in R3', 'I_3 = V_B / R_3', 'A', v),
    c.st('Остатък за супервъзела', 'Supernode residual', 'I_s = I_1 - I_2 - I_3', 'A', v),
  ];
}

List<CalcStep> _balance(CircuitCtx c) {
  final p = [for (final item in c.sim.sch.parts) c.run == null ? c.dcAt(item.id) : c.at(item.id, c.end * .25)];
  final sum = p.fold(0.0, (a, d) => a + d.power);
  return [
    for (final d in p)
      c.st(
        'Мощност на ${d.id}',
        'Power at ${d.id}',
        'P = U I',
        'W',
        {'U': d.u, 'I': d.cur, 'P': d.u * d.cur},
        '${d.id} • токът влиза в първия извод. Отрицателна мощност означава отдаване.',
        '${d.id} • current enters terminal one. Negative power denotes delivery.',
      ),
    c.st(
      'Остатък по Телеген',
      'Tellegen residual',
      'P_s = ${[for (var i = 0; i < p.length; i++) 'P_${i + 1}'].join(' + ')}',
      'W',
      {'P_s': sum, for (var i = 0; i < p.length; i++) 'P_${i + 1}': p[i].power},
      c.run == null
          ? 'Включени са двата източника и трите товара.'
          : 'При t = ${fq(p.first.t, 's', 4)}. Мощността в C е скорост на изменение на енергията, а не загуба.',
      c.run == null
          ? 'Both sources and all three loads are included.'
          : 'At t = ${fq(p.first.t, 's', 4)}. Power at C is the rate of stored energy change, not loss.',
    ),
  ];
}

List<CalcStep> _solve(CircuitCtx c, String method) {
  if (method == 'tellegen') return _balance(c);
  final a = c.p('R1', 'R'), b = c.p('R2', 'R'), r3 = c.p('R3', 'R'), e = c.p('E1', 'U'), f = c.p('E2', 'U');
  final left = c.dcAt('R1').cur, right = c.dcAt('R2').cur, load = c.dcAt('R3');
  final den = (a + r3) * (b + r3) - r3 * r3;
  final i1 = method == 'mesh' ? (e * (b + r3) - f * r3) / den : left;
  final i2 = method == 'mesh' ? (e * r3 - f * (a + r3)) / den : right;
  final v = {
    'R_1': a,
    'R_2': b,
    'R_3': r3,
    'E_1': e,
    'E_2': f,
    'V': load.u,
    'I_1': i1,
    'I_2': i2,
    'I_3': load.cur,
    'G': 1 / a + 1 / b + 1 / r3,
    'D': den,
    'I_s': i1 - i2 - load.cur,
    'I_m': left,
    'Δ': i1 - left,
  };
  return [
    if (method == 'mesh') ...[
      law('Два контура по часовника', 'Two clockwise meshes', '(R_1 + R_3) I_1 - R_3 I_2 = E_1'),
      law('Втори контур', 'Second mesh', '(R_2 + R_3) I_2 - R_3 I_1 = -E_2'),
      c.st('Детерминанта', 'Determinant', 'D = (R_1 + R_3) (R_2 + R_3) - R_3^2', 'Ω²', v),
      c.st('Ляв контур', 'Left mesh', r'I_1 = \frac{E_1 (R_2+R_3) - E_2 R_3}{D}', 'A', v, null, null, 1e-4),
      c.st('Десен контур', 'Right mesh', r'I_2 = \frac{E_1 R_3 - E_2 (R_1+R_3)}{D}', 'A', v, null, null, 1e-4),
      c.st(
        'Разлика с възловия решател',
        'Difference from nodal solution',
        'Δ = I_1 - I_m',
        'A',
        v,
        'I_m е токът през R1 от решателя с числен шунт 1 pS.',
        'I_m is the solver current through R1 with a 1 pS numerical shunt.',
      ),
      c.st('Общ клон надолу', 'Shared branch downwards', 'I_3 = I_1 - I_2', 'A', v, null, null, 1e-4),
    ] else ...[
      if (method == 'nodal')
        law(
          'Токове от възела',
          'Currents out of the node',
          r'\frac{V-E_1}{R_1} + \frac{V-E_2}{R_2} + \frac{V}{R_3} = 0',
          'Долният проводник е 0 V. За идеален източник между два неизвестни възела вижте втората схема.',
          'The bottom wire is 0 V. For an ideal source between two unknown nodes see the second circuit.',
        ),
      c.st('Обща проводимост', 'Total conductance', r'G = \frac{1}{R_1}+\frac{1}{R_2}+\frac{1}{R_3}', 'S', v),
      c.st(
        'Потенциал на средния възел',
        'Middle node potential',
        r'V = \frac{E_1/R_1 + E_2/R_2}{G}',
        'V',
        v,
        'В третия клон ЕДН е нула. Стойността идва от възловия решател.',
        'The third branch has zero EMF. The result comes from the nodal solver.',
      ),
      c.st('Ток отляво', 'Current from left', 'I_1 = (E_1 - V) / R_1', 'A', v),
      c.st('Ток надясно', 'Current to the right', 'I_2 = (V - E_2) / R_2', 'A', v),
      c.st('Ток надолу', 'Downward current', 'I_3 = V / R_3', 'A', v),
    ],
    c.st('Възлов остатък', 'Node residual', 'I_s = I_1 - I_2 - I_3', 'A', v),
  ];
}

final networkMethods = [
  for (final (id, title, desc, formula, tags) in const [
    (
      'millman',
      Tx('Теорема на Милман', 'Millman’s theorem'),
      Tx(
        'Общият потенциал е средно от ЕДН с тегла проводимостите. Положителният полюс е отгоре.',
        'The common potential is an average of source voltages weighted by conductance. Positive terminals are at the top.',
      ),
      r'V = \frac{∑ E_i / R_i}{∑ 1 / R_i}',
      'паралелни генератори parallel sources',
    ),
    (
      'tellegen',
      Tx('Теорема на Телеген', 'Tellegen’s theorem'),
      Tx(
        'При съвместими клонови напрежения и токове, удовлетворяващи KVL и KCL, моментните мощности се компенсират.',
        'For compatible branch voltages and currents obeying KVL and KCL, instantaneous powers sum to zero.',
      ),
      '∑ U_i I_i = 0',
      'баланс на мощност power balance',
    ),
    (
      'nodal',
      Tx('Метод на възловите потенциали', 'Node voltage method'),
      Tx(
        'Изберете опорен възел, изразете токовете чрез напрежения и решете KCL. Проверете спрямо модифицирания възлов анализ на симулатора.',
        'Choose a reference node, express currents through voltages and solve KCL. Compare against modified nodal analysis in the simulator.',
      ),
      '∑ I_i = 0',
      'възлов метод супервъзел nodal analysis supernode',
    ),
    (
      'mesh',
      Tx('Метод на контурните токове', 'Mesh current method'),
      Tx(
        'Два контура споделят резистор. Решаваме система с две неизвестни и сравняваме с модифицирания възлов анализ.',
        'Two meshes share a resistor. Solve a two-variable system and compare to modified nodal analysis.',
      ),
      '∑ U_i = 0',
      'контурен метод mesh analysis KVL',
    ),
  ])
    Entry(
      'dc.$id',
      Cat.dcCircuits,
      Level.university,
      title,
      desc,
      formula: formula,
      tags: tags,
      cond: const Tx(
        'Съсредоточени елементи, положителни съпротивления. Долният проводник е опорен.',
        'Lumped elements and positive resistances. The bottom wire is the reference.',
      ),
      src: ['sadiku'],
      demos: [
        dc(
          'Два източника и общ товар',
          'Two sources and a common load',
          _parallel,
          knobs: const ['E1.U', 'E2.U', 'R1.R', 'R2.R', 'R3.R'],
          steps: (c) => _solve(c, id),
        ),
        if (id == 'nodal')
          dc(
            'Супервъзел: източник между два възела',
            'Supernode: a source between two nodes',
            _super,
            knobs: const ['E1.U', 'E2.U', 'R1.R', 'R2.R', 'R3.R'],
            steps: _supernode,
          ),
        if (id == 'tellegen')
          tran(
            'Моментен баланс при заряд',
            'Instantaneous balance during charging',
            () => loop(Ser([r('R1', 1000), const El('C1', 'capacitor')])),
            (q) => 4 * q('R1', 'R') * q('C1', 'C'),
            _balance,
            knobs: const ['U.U', 'R1.R', 'C1.C'],
            probes: const [Probe.u('C1'), Probe.i('C1')],
          ),
      ],
    ),
];
