part of 'parts.dart';

const _coupler = PartType(
  id: 'logicIO',
  prefix: 'IO',
  name: Tx('АЦП → цифрова схема → ЦАП', 'ADC → logic board → DAC'),
  group: PartGroup.analog,
  model: Coupler(),
  color: 0xFF46D8C6,
  pins: [
    PinDef('VDD', GP(0, -5), Tx('захранване 3…5,5 V', 'supply 3…5.5 V')),
    PinDef('VSS', GP(0, 5), Tx('опора', 'reference')),
    PinDef('AIN', GP(-4, -2), Tx('аналогов вход', 'analogue input')),
    PinDef('CLK', GP(-4, 0), Tx('тактов вход', 'clock input')),
    PinDef('E', GP(-4, 2), Tx('цифров вход E', 'digital input E')),
    PinDef('DAC', GP(4, -3), Tx('аналогов изход', 'analogue output')),
    PinDef('Y', GP(4, -1), Tx('драйвер за бит 3', 'bit 3 driver')),
    PinDef('S+', GP(4, 1), Tx('ключ, управляван от бит 3', 'switch driven by bit 3')),
    PinDef('S−', GP(4, 3), Tx('втори извод на ключа', 'second switch terminal')),
  ],
  islands: [
    [0, 1, 2, 3, 4, 5, 6],
    [7, 8],
  ],
  body: [GP(-4, -5), GP(4, 5)],
  paths: [
    InnerPath(0, [(0, -5), (0, 0)]),
    InnerPath(1, [(0, 0), (0, 5)], out: true),
    InnerPath(2, [(-4, -2), (0, 0)]),
    InnerPath(3, [(-4, 0), (0, 0)]),
    InnerPath(4, [(-4, 2), (0, 0)]),
    InnerPath(5, [(0, 0), (4, -3)], out: true),
    InnerPath(6, [(0, 0), (4, -1)], out: true),
    InnerPath(7, [(4, 1), (2, 1), (2, 2)]),
    InnerPath(8, [(2, 2), (2, 3), (4, 3)], out: true),
  ],
  params: [PSpec('f', Tx('честота на дискретизация', 'sampling rate'), 'Hz', 1000, 10, 10000, log: true)],
  extras: _interfaceReadings,
);

List<Readout> _interfaceReadings(PartState s) => s.s.length < 7
    ? []
    : [
        Readout(const Tx('входен код', 'input code'), 'ADC', s.s[2], ''),
        Readout(const Tx('приет такт', 'sampled clock'), 'CLK', s.s[3], ''),
        Readout(const Tx('цифров вход', 'digital input'), 'E', s.s[4], ''),
        Readout(const Tx('изходен код', 'output code'), 'DAC', s.s[5], ''),
        Readout(const Tx('закъснения', 'gate delays'), 'Δ', s.s[6], ''),
      ];
