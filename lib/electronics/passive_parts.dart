part of 'parts.dart';

const _esr = PSpec('r', Tx('серийно съпротивление', 'series resistance'), 'Ω', .05, .001, 5, log: true);
const _initial = PSpec('U0', Tx('начално напрежение', 'initial voltage'), 'V', 0, -10, 10);

List<Readout> _storage(PartState s) {
  final c = effectiveC(s.p);
  final u = s.x.length > 1 ? s.x[1] : s.u - s.cur * s.p['r']!;
  return [
    Readout(const Tx('капацитет', 'capacitance'), 'C', c, 'F'),
    Readout(const Tx('напрежение на капацитета', 'internal voltage'), 'U_C', u, 'V'),
    Readout(const Tx('заряд', 'charge'), 'q', c * u, 'C'),
    Readout(const Tx('електрична енергия', 'electric energy'), 'W', c * u * u / 2, 'J'),
    Readout(const Tx('загуби в ESR', 'ESR loss'), 'P_r', s.cur * s.cur * s.p['r']!, 'W'),
    if (s.p.containsKey('Rp')) Readout(const Tx('утечка', 'leakage'), 'I_p', u / s.p['Rp']!, 'A'),
  ];
}

final _reactive = [
  PartType(
    id: 'ceramic',
    prefix: 'C',
    name: const Tx('Керамичен кондензатор', 'Ceramic capacitor'),
    group: PartGroup.passive,
    model: const ReactiveModel(),
    color: 0xFFE6A434,
    paths: _cap,
    params: const [
      PSpec('C', Tx('капацитет', 'capacitance'), 'nF', 100, .01, 1000, scale: 1e-9, log: true),
      _esr,
      PSpec('Ls', Tx('паразитна индуктивност', 'stray inductance'), 'nH', 1, .1, 10, scale: 1e-9, log: true),
      _initial,
    ],
    extras: _storage,
  ),
  PartType(
    id: 'varcap',
    prefix: 'CV',
    name: const Tx('Променлив кондензатор', 'Variable capacitor'),
    group: PartGroup.passive,
    model: const ReactiveModel(),
    color: 0xFF31A8C6,
    paths: _cap,
    params: const [
      PSpec('Cmin', Tx('минимален капацитет', 'minimum capacitance'), 'pF', 10, 1, 50, scale: 1e-12),
      PSpec('Cmax', Tx('максимален капацитет', 'maximum capacitance'), 'pF', 490, 60, 1000, scale: 1e-12),
      PSpec('k', Tx('припокриване', 'overlap'), '%', 50, 0, 100, scale: .01),
      _esr,
      _initial,
    ],
    extras: _storage,
  ),
  PartType(
    id: 'supercap',
    prefix: 'SC',
    name: const Tx('Суперкондензатор', 'Supercapacitor'),
    group: PartGroup.passive,
    model: const ReactiveModel(),
    color: 0xFF00A88D,
    paths: _cap,
    pins: _pol,
    params: const [
      PSpec('C', Tx('капацитет', 'capacitance'), 'F', 1, .1, 100, log: true),
      _esr,
      PSpec('Rp', Tx('съпротивление на утечка', 'leak resistance'), 'kΩ', 100, 1, 1000, scale: 1e3, log: true),
      PSpec('Umax', Tx('допустимо напрежение', 'rated voltage'), 'V', 2.7, 2, 5.5),
      PSpec('U0', Tx('начално напрежение', 'initial voltage'), 'V', 0, 0, 5.5),
    ],
    extras: _storage,
  ),
  PartType(
    id: 'choke',
    prefix: 'L',
    name: const Tx('Дросел', 'Choke'),
    group: PartGroup.passive,
    model: const InductorModel(),
    color: 0xFF996DE3,
    params: const [
      PSpec('L', Tx('индуктивност', 'inductance'), 'mH', 50, .01, 500, scale: 1e-3, log: true),
      _esr,
      PSpec('In', Tx('номинален ток', 'rated current'), 'A', 1, .01, 10, log: true),
    ],
    extras: (s) => [
      Readout(const Tx('магнитна енергия', 'magnetic energy'), 'W', s.p['L']! * s.cur * s.cur / 2, 'J'),
      Readout(const Tx('загуби в намотката', 'copper loss'), 'P_r', s.p['r']! * s.cur * s.cur, 'W'),
    ],
  ),
  PartType(
    id: 'ferrite',
    prefix: 'FB',
    name: const Tx('Феритна мъниста', 'Ferrite bead'),
    group: PartGroup.passive,
    model: const ReactiveModel(bead: true),
    color: 0xFF8A96AE,
    params: const [
      PSpec('L', Tx('индуктивност', 'inductance'), 'µH', 1.6, .1, 10, scale: 1e-6, log: true),
      PSpec('C', Tx('паразитен капацитет', 'stray capacitance'), 'pF', .6, .1, 5, scale: 1e-12),
      PSpec('Rp', Tx('загуби в сърцевината', 'core loss resistance'), 'Ω', 600, 50, 2000),
      _esr,
    ],
    extras: (s) => [Readout(const Tx('загуби в сърцевината', 'core loss'), 'P_p', math.pow(s.u - s.cur * s.p['r']!, 2) / s.p['Rp']!, 'W')],
  ),
];

final _resonators = [
  for (final (id, prefix, name, c, l, r, cp) in const [
    ('quartz', 'XT', Tx('Кварцов резонатор', 'Quartz resonator'), .02, 2000.0, 50.0, 3.0),
    ('ceramicRes', 'CR', Tx('Керамичен резонатор', 'Ceramic resonator'), 20.0, 5.0, 30.0, 100.0),
    ('saw', 'SAW', Tx('SAW филтър · еквивалент', 'SAW filter equivalent'), 100.0, 1.0, 20.0, 0.0),
  ])
    PartType(
      id: id,
      prefix: prefix,
      name: name,
      group: PartGroup.passive,
      model: cp == 0 ? const ReactiveModel() : const Resonator(),
      color: 0xFF92C9FD,
      params: [
        PSpec('C', const Tx('динамичен капацитет', 'motional capacitance'), 'pF', c, c / 2, c * 2, scale: 1e-12),
        PSpec('Ls', const Tx('динамична индуктивност', 'motional inductance'), 'mH', l, l / 2, l * 2, scale: 1e-3),
        PSpec('r', const Tx('серийни загуби', 'series loss'), 'Ω', r, 5, 100),
        if (cp > 0) PSpec('Cp', const Tx('паралелен капацитет', 'shunt capacitance'), 'pF', cp, cp / 2, cp * 2, scale: 1e-12),
      ],
      extras: (s) {
        final c = s.p['C']!, l = s.p['Ls']!, f = 1 / (2 * math.pi * math.sqrt(l * c));
        return [
          Readout(const Tx('сериен резонанс', 'series resonance'), 'f_s', f, 'Hz'),
          if (cp > 0) Readout(const Tx('антирезонанс без загуби', 'lossless antiresonance'), 'f_p', f * math.sqrt(1 + c / s.p['Cp']!), 'Hz'),
          Readout(const Tx('ненатоварена доброта', 'unloaded quality factor'), 'Q', math.sqrt(l / c) / s.p['r']!, ''),
        ];
      },
    ),
];
