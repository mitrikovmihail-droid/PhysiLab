part of 'parts.dart';

final _junctions = [
  PartType(
    id: 'darlington',
    prefix: 'QD',
    name: const Tx('Двойка Дарлингтон NPN', 'NPN Darlington pair'),
    group: PartGroup.semiconductor,
    model: const DarlingtonModel(),
    color: 0xFF2ED573,
    params: const [..._bjtP, PSpec('β2', Tx('усилване на втория транзистор', 'second transistor gain'), '', 80, 20, 500, log: true)],
    pins: _bjtPins,
    body: _triBody,
    paths: _tri,
    extras: (s) => [
      ..._bjtX(s),
      if (s.x.isNotEmpty) ...[
        Readout(const Tx('първи преход', 'first junction'), 'U_BE1', s.v[1] - s.x.first, 'V'),
        Readout(const Tx('втори преход', 'second junction'), 'U_BE2', s.x.first - s.v[2], 'V'),
      ],
    ],
  ),
  PartType(
    id: 'rgb',
    prefix: 'RGB',
    name: const Tx('RGB светодиод с общ анод', 'Common-anode RGB LED'),
    group: PartGroup.semiconductor,
    model: const RgbModel(),
    color: 0xFF9ADADD,
    params: const [
      PSpec('Rs', Tx('серийно съпротивление на кристал', 'per-die series resistance'), 'Ω', 4, 1, 25),
      PSpec('Imax', Tx('максимален ток на канал', 'maximum current per channel'), 'mA', 25, 5, 50, scale: .001),
    ],
    pins: const [
      PinDef('A', GP(-2, 0), Tx('общ анод', 'common anode')),
      PinDef('R', GP(2, -2), Tx('червен катод', 'red cathode')),
      PinDef('G', GP(2, 0), Tx('зелен катод', 'green cathode')),
      PinDef('B', GP(2, 2), Tx('син катод', 'blue cathode')),
    ],
    body: _triBody,
    paths: const [
      InnerPath(0, [(-2, 0), (-1, 0)]),
      InnerPath(1, [(-1, 0), (-1, -2), (2, -2)], out: true),
      InnerPath(2, [(-1, 0), (2, 0)], out: true),
      InnerPath(3, [(-1, 0), (-1, 2), (2, 2)], out: true),
    ],
    extras: (s) => [
      for (final k in [1, 2, 3]) ...[
        Readout(const Tx('ток на канал', 'channel current'), 'I_${s.type.pins[k].name}', -s.i[k], 'A'),
        Readout(const Tx('пад на напрежение', 'voltage drop'), 'U_${s.type.pins[k].name}', s.v[0] - s.v[k], 'V'),
      ],
    ],
  ),
  PartType(
    id: 'laser',
    prefix: 'LD',
    name: const Tx('Лазерен диод', 'Laser diode'),
    group: PartGroup.semiconductor,
    model: const DiodeModel(),
    color: 0xFFFF5055,
    pins: _ak,
    params: const [
      PSpec('Is', Tx('ток на насищане', 'saturation current'), 'fA', .0001, .00001, .001, scale: 1e-15, log: true),
      PSpec('n', Tx('коефициент на неидеалност', 'ideality factor'), '', 2, 1.9, 2.1),
      PSpec('Rs', Tx('серийно съпротивление', 'series resistance'), 'Ω', 4, 1, 10),
      PSpec('Ith', Tx('прагов ток', 'threshold current'), 'mA', 20, 10, 50, scale: .001),
      PSpec('η', Tx('диференциален квантов добив', 'differential quantum efficiency'), '', .6, .1, .7),
      PSpec('λ', Tx('дължина на вълната', 'wavelength'), 'nm', 650, 630, 680, scale: 1e-9),
    ],
    extras: (s) => [Readout(const Tx('стимулирана оптична мощност', 'stimulated optical power'), 'P_o', laserPower(s.p, s.cur), 'W')],
  ),
  PartType(
    id: 'varicap',
    prefix: 'VD',
    name: const Tx('Варикап', 'Varactor diode'),
    group: PartGroup.semiconductor,
    model: const VaractorModel(),
    color: 0xFFA6C2F5,
    pins: _ak,
    params: const [
      ..._diodeParams,
      PSpec('C0', Tx('капацитет при нулево напрежение', 'zero-bias capacitance'), 'pF', 47, 5, 500, scale: 1e-12, log: true),
      PSpec('φ', Tx('контактна разлика', 'built-in potential'), 'V', .7, .4, 1),
      PSpec('m', Tx('показател', 'grading coefficient'), '', .5, .3, .85),
      PSpec('Ur', Tx('работна точка само за AC', 'bias for AC analysis only'), 'V', 6, 0, 28),
    ],
    extras: (s) => [
      Readout(
        const Tx('диференциален капацитет', 'differential capacitance'),
        'C',
        VaractorModel.capacitance(s.p, s.x.isNotEmpty ? s.x.first - s.v[1] : -s.p['Ur']!),
        'F',
      ),
    ],
  ),
];
