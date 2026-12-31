part of 'parts.dart';

const _ambient = PSpec('T', Tx('температура на средата', 'ambient temperature'), '°C', 20, -20, 50);
const _sensorsData = <SensorKind, (String, String, String, PSpec)>{
  SensorKind.temperature: ('Температурен датчик', 'Temperature sensor', 'T', PSpec('x', Tx('температура', 'temperature'), '°C', 25, -50, 150)),
  SensorKind.humidity: (
    'Датчик за влажност',
    'Humidity sensor',
    'RH',
    PSpec('x', Tx('относителна влажност', 'relative humidity'), '% RH', 50, 0, 100),
  ),
  SensorKind.pressure: (
    'Датчик за налягане',
    'Pressure sensor',
    'P',
    PSpec('x', Tx('абсолютно налягане', 'absolute pressure'), 'kPa', 100, 0, 250, scale: 1000),
  ),
  SensorKind.hall: (
    'Датчик на Хол',
    'Hall sensor',
    'B',
    PSpec('x', Tx('нормална индукция', 'normal flux density'), 'mT', 30, -150, 150, scale: .001),
  ),
  SensorKind.ultrasonic: ('Ултразвуков далекомер', 'Ultrasonic range sensor', 'US', PSpec('x', Tx('разстояние', 'distance'), 'm', 1, .02, 5)),
  SensorKind.optical: (
    'Оптичен датчик',
    'Optical sensor',
    'PD',
    PSpec('x', Tx('падаща оптична мощност', 'incident radiant power'), 'mW', 1, 0, 3, scale: .001),
  ),
  SensorKind.light: ('Датчик за осветеност', 'Illuminance sensor', 'lx', PSpec('x', Tx('осветеност', 'illuminance'), 'lx', 100, 0, 20000)),
  SensorKind.infrared: (
    'Инфрачервен термометър',
    'Infrared thermometer',
    'IR',
    PSpec('x', Tx('температура на обекта', 'object temperature'), '°C', 40, -40, 250),
  ),
  SensorKind.accelerometer: (
    'Акселерометър',
    'Accelerometer',
    'a',
    PSpec('x', Tx('специфична сила по оста', 'axial specific force'), 'm/s²', 9.80665, -60, 60),
  ),
  SensorKind.gyroscope: (
    'Жироскоп',
    'Gyroscope',
    'ω',
    PSpec('x', Tx('ъглова скорост', 'angular velocity'), '°/s', 90, -500, 500, scale: math.pi / 180),
  ),
  SensorKind.motion: ('Датчик за движение', 'PIR motion sensor', 'PIR', PSpec('x', Tx('напречна скорост', 'transverse velocity'), 'm/s', 1, 0, 4)),
  SensorKind.touch: (
    'Капацитивен допир',
    'Capacitive touch sensor',
    'ΔC',
    PSpec('x', Tx('добавен капацитет', 'added capacitance'), 'pF', 5, 0, 50, scale: 1e-12),
  ),
};

String sensorSymbol(String id) => _sensorsData[SensorKind.values.byName(id)]!.$3;

final _sensorParts = [
  for (final MapEntry(key: k, value: v) in _sensorsData.entries)
    PartType(
      id: k.name,
      prefix: 'S',
      name: Tx(v.$1, v.$2),
      group: PartGroup.electromech,
      model: SensorModel(k),
      color: 0xFF55D4C0,
      body: _triBody,
      pins: const [
        PinDef('+', GP(-2, -2), Tx('захранване', 'supply')),
        PinDef('0', GP(-2, 2), Tx('общ', 'return')),
        PinDef('OUT', GP(2, 0), Tx('изход', 'output')),
      ],
      paths: const [
        InnerPath(0, [(-2, -2), (-1.4, -1.3), (0, 0)]),
        InnerPath(1, [(0, 0), (-1.4, 1.3), (-2, 2)], out: true),
        InnerPath(2, [(0, 0), (2, 0)], out: true),
      ],
      params: [
        v.$4,
        const PSpec('Ro', Tx('изходно съпротивление', 'output resistance'), 'Ω', 1000, 100, 10000, log: true),
        if (k == SensorKind.ultrasonic || k == SensorKind.infrared) _ambient,
        if (k == SensorKind.infrared) const PSpec('ε', Tx('излъчвателна способност', 'emissivity'), '', .95, .1, 1),
        if (k == SensorKind.motion) ...const [
          PSpec('contrast', Tx('относителен топлинен контраст', 'relative thermal contrast'), '', .8, -1, 1),
          PSpec('width', Tx('ширина на зона', 'zone width'), 'm', .5, .1, 2),
        ],
        if (k == SensorKind.touch) const PSpec('threshold', Tx('праг', 'threshold'), 'pF', 3, 1, 25, scale: 1e-12),
      ],
      extras: (s) => [
        Readout(const Tx('изход спрямо общия извод', 'output relative to return'), 'U_o', s.v[2] - s.v[1], 'V'),
        Readout(const Tx('дял на празен ход', 'open-circuit fraction'), 'k', k.fraction(s.p, s.t), ''),
        if (k == SensorKind.ultrasonic) Readout(const Tx('двупосочно време', 'round trip'), 'Δt', 2 * s.p['x']! / (331.3 + .606 * s.p['T']!), 's'),
      ],
    ),
  const PartType(
    id: 'reed',
    prefix: 'SB',
    name: Tx('Рийд контакт', 'Reed switch'),
    group: PartGroup.electromech,
    model: ReedModel(),
    color: 0xFF55D4C0,
    params: [
      PSpec('x', Tx('осева магнитна индукция', 'axial flux density'), 'mT', 15, -50, 50, scale: .001),
      PSpec('Bon', Tx('праг на затваряне', 'closing threshold'), 'mT', 10, 1, 40, scale: .001),
      PSpec('Rc', Tx('контактно съпротивление', 'contact resistance'), 'Ω', .1, .01, 1),
    ],
  ),
];
