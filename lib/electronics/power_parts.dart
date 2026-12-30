part of 'parts.dart';

final _powerParts = [
  PartType(
    id: 'accumulator',
    prefix: 'BAT',
    name: const Tx('Акумулатор', 'Rechargeable battery'),
    group: PartGroup.supply,
    model: const AccumulatorModel(),
    color: 0xFFFFBE46,
    source: true,
    pins: _pol,
    params: const [
      PSpec('Q', Tx('капацитет', 'capacity'), 'Ah', 1, .01, 100, scale: 3600, log: true),
      PSpec('z', Tx('начален заряд', 'initial state of charge'), '%', 70, 0, 100, scale: .01),
      PSpec('r', Tx('вътрешно съпротивление', 'internal resistance'), 'Ω', .1, .01, 2, log: true),
      PSpec('E0', Tx('ЕДН при разряд', 'empty EMF'), 'V', 3, 1, 24),
      PSpec('span', Tx('нарастване на ЕДН', 'EMF swing'), 'V', 1.2, .1, 5),
    ],
    extras: (s) {
      final z = s.s.isEmpty ? s.p['z']! : s.s[0];
      return [
        Readout(const Tx('степен на заряд', 'state of charge'), 'SOC', 100 * z, '%'),
        Readout(const Tx('запасена енергия', 'stored energy'), 'W', s.p['Q']! * z * (s.p['E0']! + s.p['span']! * z / 2), 'J'),
        Readout(const Tx('топлинни загуби', 'heat loss'), 'P_r', s.cur * s.cur * s.p['r']!, 'W'),
      ];
    },
  ),
  const PartType(
    id: 'contactor',
    prefix: 'KM',
    name: Tx('Контактор NO + NC', 'NO + NC contactor'),
    group: PartGroup.supply,
    model: ContactorModel(),
    color: 0xFFABA1ED,
    pins: [
      PinDef('A1', GP(-4, -2), Tx('бобина, начало', 'coil start')),
      PinDef('A2', GP(-4, 2), Tx('бобина, край', 'coil end')),
      PinDef('13', GP(0, -2), Tx('нормално отворен вход', 'NO input')),
      PinDef('14', GP(0, 2), Tx('нормално отворен изход', 'NO output')),
      PinDef('21', GP(4, -2), Tx('нормално затворен вход', 'NC input')),
      PinDef('22', GP(4, 2), Tx('нормално затворен изход', 'NC output')),
    ],
    islands: [
      [0, 1],
      [2, 3],
      [4, 5],
    ],
    body: [GP(-5, -2), GP(5, 2)],
    paths: [
      InnerPath(0, [(-4, -2), (-4, 2)]),
      InnerPath(2, [(0, -2), (0, 2)]),
      InnerPath(4, [(4, -2), (4, 2)]),
    ],
    params: [
      PSpec('L', Tx('индуктивност', 'inductance'), 'H', .3, .01, 1),
      PSpec('r', Tx('намотка', 'coil resistance'), 'Ω', 120, 10, 500),
      PSpec('Ion', Tx('ток на сработване', 'pickup current'), 'mA', 60, 5, 200, scale: .001),
      PSpec('k', Tx('дял за отпускане', 'release fraction'), '%', 50, 10, 90, scale: .01),
      PSpec('td', Tx('закъснение', 'delay'), 'ms', 10, 1, 100, scale: .001),
      PSpec('Rc', Tx('съпротивление на контакт', 'contact resistance'), 'Ω', .02, .005, .1),
    ],
  ),
];
