part of 'parts.dart';

const _contactR = PSpec('r', Tx('контактно съпротивление', 'contact resistance'), 'Ω', .05, .01, .5);
const _safety = [
  PartType(
    id: 'thermalCutoff',
    prefix: 'TF',
    name: Tx('Термичен предпазител', 'Thermal cutoff'),
    group: PartGroup.protection,
    model: ThermalCutoff(),
    color: 0xFFFF9955,
    params: [
      _contactR,
      PSpec('T', Tx('температура на корпуса', 'body temperature'), '°C', 25, 0, 220),
      PSpec('Tc', Tx('праг на прекъсване', 'cutoff temperature'), '°C', 100, 60, 200),
    ],
  ),
  PartType(
    id: 'gdt',
    prefix: 'GDT',
    name: Tx('Газоразряден защитен елемент', 'Gas discharge tube'),
    group: PartGroup.protection,
    model: GasTube(),
    color: 0xFFC29CF2,
    params: [
      PSpec('Ub', Tx('праг на пробив', 'breakdown threshold'), 'V', 90, 50, 200),
      PSpec('Ih', Tx('ток на задържане', 'holding current'), 'mA', 10, 1, 100, scale: .001),
      PSpec('r', Tx('съпротивление при разряд', 'discharge resistance'), 'Ω', 2, 1, 10),
      PSpec('td', Tx('време за възстановяване', 'recovery time'), 'ms', 1, .1, 10, scale: .001),
    ],
  ),
  PartType(
    id: 'rcd',
    prefix: 'RCD',
    name: Tx('Дефектнотокова защита', 'Residual current device'),
    group: PartGroup.protection,
    model: ResidualTrip(),
    color: 0xFF76D7DE,
    pins: [
      PinDef('A', GP(-2, -2), Tx('първи вход', 'first input')),
      PinDef('a', GP(2, -2), Tx('първи изход', 'first output')),
      PinDef('B', GP(-2, 2), Tx('втори вход', 'second input')),
      PinDef('b', GP(2, 2), Tx('втори изход', 'second output')),
    ],
    islands: [
      [0, 1],
      [2, 3],
    ],
    body: [GP(-2, -2), GP(2, 2)],
    paths: [
      InnerPath(0, [(-2, -2), (2, -2)]),
      InnerPath(2, [(-2, 2), (2, 2)]),
    ],
    params: [
      _contactR,
      PSpec('Id', Tx('диференциален праг', 'residual threshold'), 'mA', 30, 5, 100, scale: .001),
      PSpec('td', Tx('закъснение', 'delay'), 'ms', 20, 5, 50, scale: .001),
    ],
    extras: _residual,
  ),
];
List<Readout> _residual(PartState s) => [Readout(const Tx('разлика на токовете', 'residual current'), 'I_d', (s.i[0] + s.i[2]).abs(), 'A')];
