import 'tx.dart';

/// Единица: стойност_SI = x·factor + offset.
class Unit {
  const Unit(this.symbol, this.name, this.factor, [this.offset = 0]);
  final String symbol;
  final Tx name;
  final double factor;
  final double offset;
}

class UnitGroup {
  const UnitGroup(this.id, this.name, this.dimension, this.units);
  final String id;
  final Tx name;

  /// Размерност в основни SI единици.
  final String dimension;
  final List<Unit> units;
}

double convertUnit(double x, Unit from, Unit to) =>
    (x * from.factor + from.offset - to.offset) / to.factor;

const unitGroups = <UnitGroup>[
  UnitGroup('length', Tx('Дължина', 'Length'), 'm', [
    Unit('m', Tx('метър', 'metre'), 1),
    Unit('km', Tx('километър', 'kilometre'), 1e3),
    Unit('cm', Tx('сантиметър', 'centimetre'), 1e-2),
    Unit('mm', Tx('милиметър', 'millimetre'), 1e-3),
    Unit('µm', Tx('микрометър', 'micrometre'), 1e-6),
    Unit('nm', Tx('нанометър', 'nanometre'), 1e-9),
    Unit('Å', Tx('ангстрьом', 'ångström'), 1e-10),
    Unit('in', Tx('инч', 'inch'), 0.0254),
    Unit('ft', Tx('фут', 'foot'), 0.3048),
    Unit('yd', Tx('ярд', 'yard'), 0.9144),
    Unit('mi', Tx('миля', 'mile'), 1609.344),
    Unit('nmi', Tx('морска миля', 'nautical mile'), 1852),
    Unit('AU', Tx('астрономическа единица', 'astronomical unit'), 149597870700),
    Unit('ly', Tx('светлинна година', 'light-year'), 9460730472580800),
    Unit('pc', Tx('парсек', 'parsec'), 3.0856775814913673e16),
  ]),
  UnitGroup('mass', Tx('Маса', 'Mass'), 'kg', [
    Unit('kg', Tx('килограм', 'kilogram'), 1),
    Unit('g', Tx('грам', 'gram'), 1e-3),
    Unit('mg', Tx('милиграм', 'milligram'), 1e-6),
    Unit('t', Tx('тон', 'tonne'), 1e3),
    Unit(
      'u',
      Tx('атомна единица за маса', 'atomic mass unit'),
      1.66053906892e-27,
    ),
    Unit('lb', Tx('фунт', 'pound'), 0.45359237),
    Unit('oz', Tx('унция', 'ounce'), 0.028349523125),
  ]),
  UnitGroup('time', Tx('Време', 'Time'), 's', [
    Unit('s', Tx('секунда', 'second'), 1),
    Unit('ms', Tx('милисекунда', 'millisecond'), 1e-3),
    Unit('µs', Tx('микросекунда', 'microsecond'), 1e-6),
    Unit('ns', Tx('наносекунда', 'nanosecond'), 1e-9),
    Unit('min', Tx('минута', 'minute'), 60),
    Unit('h', Tx('час', 'hour'), 3600),
    Unit('d', Tx('денонощие', 'day'), 86400),
    Unit('a', Tx('юлианска година', 'Julian year'), 31557600),
  ]),
  UnitGroup('temp', Tx('Температура', 'Temperature'), 'K', [
    Unit('K', Tx('келвин', 'kelvin'), 1),
    Unit('°C', Tx('градус Целзий', 'degree Celsius'), 1, 273.15),
    Unit(
      '°F',
      Tx('градус Фаренхайт', 'degree Fahrenheit'),
      5 / 9,
      273.15 - 32 * 5 / 9,
    ),
  ]),
  UnitGroup('speed', Tx('Скорост', 'Speed'), 'm·s⁻¹', [
    Unit('m/s', Tx('метър в секунда', 'metre per second'), 1),
    Unit('km/h', Tx('километър в час', 'kilometre per hour'), 1 / 3.6),
    Unit('mph', Tx('миля в час', 'mile per hour'), 0.44704),
    Unit('kn', Tx('възел', 'knot'), 1852 / 3600),
    Unit('c', Tx('скорост на светлината', 'speed of light'), 299792458),
  ]),
  UnitGroup('force', Tx('Сила', 'Force'), 'kg·m·s⁻²', [
    Unit('N', Tx('нютон', 'newton'), 1),
    Unit('kN', Tx('килонютон', 'kilonewton'), 1e3),
    Unit('kgf', Tx('килограм-сила', 'kilogram-force'), 9.80665),
    Unit('dyn', Tx('дина', 'dyne'), 1e-5),
    Unit('lbf', Tx('фунт-сила', 'pound-force'), 4.4482216152605),
  ]),
  UnitGroup('pressure', Tx('Налягане', 'Pressure'), 'kg·m⁻¹·s⁻²', [
    Unit('Pa', Tx('паскал', 'pascal'), 1),
    Unit('kPa', Tx('килопаскал', 'kilopascal'), 1e3),
    Unit('MPa', Tx('мегапаскал', 'megapascal'), 1e6),
    Unit('bar', Tx('бар', 'bar'), 1e5),
    Unit('atm', Tx('физична атмосфера', 'standard atmosphere'), 101325),
    Unit(
      'mmHg',
      Tx('милиметър живачен стълб', 'millimetre of mercury'),
      133.322387415,
    ),
    Unit(
      'psi',
      Tx('фунт на квадратен инч', 'pound per square inch'),
      6894.757293168361,
    ),
  ]),
  UnitGroup('energy', Tx('Енергия', 'Energy'), 'kg·m²·s⁻²', [
    Unit('J', Tx('джаул', 'joule'), 1),
    Unit('kJ', Tx('килоджаул', 'kilojoule'), 1e3),
    Unit('kWh', Tx('киловатчас', 'kilowatt-hour'), 3.6e6),
    Unit(
      'cal',
      Tx('калория (термохимична)', 'calorie (thermochemical)'),
      4.184,
    ),
    Unit('kcal', Tx('килокалория', 'kilocalorie'), 4184),
    Unit('eV', Tx('електронволт', 'electronvolt'), 1.602176634e-19),
    Unit('MeV', Tx('мегаелектронволт', 'megaelectronvolt'), 1.602176634e-13),
  ]),
  UnitGroup('power', Tx('Мощност', 'Power'), 'kg·m²·s⁻³', [
    Unit('W', Tx('ват', 'watt'), 1),
    Unit('kW', Tx('киловат', 'kilowatt'), 1e3),
    Unit('MW', Tx('мегават', 'megawatt'), 1e6),
    Unit('hp', Tx('конска сила (метрична)', 'horsepower (metric)'), 735.49875),
  ]),
  UnitGroup('angle', Tx('Ъгъл', 'Angle'), 'rad', [
    Unit('rad', Tx('радиан', 'radian'), 1),
    Unit('°', Tx('градус', 'degree'), 0.017453292519943295),
    Unit('′', Tx('дъгова минута', 'arcminute'), 0.017453292519943295 / 60),
    Unit('″', Tx('дъгова секунда', 'arcsecond'), 0.017453292519943295 / 3600),
    Unit('rev', Tx('оборот', 'revolution'), 6.283185307179586),
  ]),
  UnitGroup('freq', Tx('Честота', 'Frequency'), 's⁻¹', [
    Unit('Hz', Tx('херц', 'hertz'), 1),
    Unit('kHz', Tx('килохерц', 'kilohertz'), 1e3),
    Unit('MHz', Tx('мегахерц', 'megahertz'), 1e6),
    Unit('GHz', Tx('гигахерц', 'gigahertz'), 1e9),
    Unit('min⁻¹', Tx('обороти в минута', 'revolutions per minute'), 1 / 60),
  ]),
  UnitGroup('area', Tx('Площ', 'Area'), 'm²', [
    Unit('m²', Tx('квадратен метър', 'square metre'), 1),
    Unit('cm²', Tx('квадратен сантиметър', 'square centimetre'), 1e-4),
    Unit('mm²', Tx('квадратен милиметър', 'square millimetre'), 1e-6),
    Unit('ha', Tx('хектар', 'hectare'), 1e4),
    Unit('km²', Tx('квадратен километър', 'square kilometre'), 1e6),
  ]),
  UnitGroup('volume', Tx('Обем', 'Volume'), 'm³', [
    Unit('m³', Tx('кубичен метър', 'cubic metre'), 1),
    Unit('L', Tx('литър', 'litre'), 1e-3),
    Unit('mL', Tx('милилитър', 'millilitre'), 1e-6),
    Unit('gal', Tx('галон (US)', 'gallon (US)'), 0.003785411784),
  ]),
  UnitGroup('charge', Tx('Електричен заряд', 'Electric charge'), 'A·s', [
    Unit('C', Tx('кулон', 'coulomb'), 1),
    Unit('mC', Tx('миликулон', 'millicoulomb'), 1e-3),
    Unit('µC', Tx('микрокулон', 'microcoulomb'), 1e-6),
    Unit('Ah', Tx('амперчас', 'ampere-hour'), 3600),
    Unit('e', Tx('елементарен заряд', 'elementary charge'), 1.602176634e-19),
  ]),
  UnitGroup(
    'bfield',
    Tx('Магнитна индукция', 'Magnetic flux density'),
    'kg·s⁻²·A⁻¹',
    [
      Unit('T', Tx('тесла', 'tesla'), 1),
      Unit('mT', Tx('милитесла', 'millitesla'), 1e-3),
      Unit('µT', Tx('микротесла', 'microtesla'), 1e-6),
      Unit('G', Tx('гаус', 'gauss'), 1e-4),
    ],
  ),
  UnitGroup('data', Tx('Количество информация', 'Information'), 'bit', [
    Unit('bit', Tx('бит', 'bit'), 1),
    Unit('B', Tx('байт', 'byte'), 8),
    Unit('kB', Tx('килобайт', 'kilobyte'), 8e3),
    Unit('KiB', Tx('кибибайт', 'kibibyte'), 8192),
    Unit('MB', Tx('мегабайт', 'megabyte'), 8e6),
    Unit('MiB', Tx('мебибайт', 'mebibyte'), 8388608),
  ]),
];

class SiUnitInfo {
  const SiUnitInfo(this.quantity, this.unit, this.name, this.expr);
  final Tx quantity;
  final String unit;
  final Tx name;
  final String expr;
}

/// Основни и именувани производни единици на SI (SI Brochure, 9-то издание).
const siUnits = <SiUnitInfo>[
  SiUnitInfo(Tx('време', 'time'), 's', Tx('секунда', 'second'), 's'),
  SiUnitInfo(Tx('дължина', 'length'), 'm', Tx('метър', 'metre'), 'm'),
  SiUnitInfo(Tx('маса', 'mass'), 'kg', Tx('килограм', 'kilogram'), 'kg'),
  SiUnitInfo(
    Tx('електричен ток', 'electric current'),
    'A',
    Tx('ампер', 'ampere'),
    'A',
  ),
  SiUnitInfo(
    Tx('температура', 'temperature'),
    'K',
    Tx('келвин', 'kelvin'),
    'K',
  ),
  SiUnitInfo(
    Tx('количество вещество', 'amount of substance'),
    'mol',
    Tx('мол', 'mole'),
    'mol',
  ),
  SiUnitInfo(
    Tx('интензитет на светлината', 'luminous intensity'),
    'cd',
    Tx('кандела', 'candela'),
    'cd',
  ),
  SiUnitInfo(Tx('честота', 'frequency'), 'Hz', Tx('херц', 'hertz'), 's⁻¹'),
  SiUnitInfo(Tx('сила', 'force'), 'N', Tx('нютон', 'newton'), 'kg·m·s⁻²'),
  SiUnitInfo(
    Tx('налягане', 'pressure'),
    'Pa',
    Tx('паскал', 'pascal'),
    'N/m² = kg·m⁻¹·s⁻²',
  ),
  SiUnitInfo(
    Tx('енергия', 'energy'),
    'J',
    Tx('джаул', 'joule'),
    'N·m = kg·m²·s⁻²',
  ),
  SiUnitInfo(Tx('мощност', 'power'), 'W', Tx('ват', 'watt'), 'J/s = kg·m²·s⁻³'),
  SiUnitInfo(
    Tx('електричен заряд', 'electric charge'),
    'C',
    Tx('кулон', 'coulomb'),
    'A·s',
  ),
  SiUnitInfo(
    Tx('напрежение', 'voltage'),
    'V',
    Tx('волт', 'volt'),
    'W/A = kg·m²·s⁻³·A⁻¹',
  ),
  SiUnitInfo(
    Tx('капацитет', 'capacitance'),
    'F',
    Tx('фарад', 'farad'),
    'C/V = kg⁻¹·m⁻²·s⁴·A²',
  ),
  SiUnitInfo(
    Tx('съпротивление', 'resistance'),
    'Ω',
    Tx('ом', 'ohm'),
    'V/A = kg·m²·s⁻³·A⁻²',
  ),
  SiUnitInfo(
    Tx('проводимост', 'conductance'),
    'S',
    Tx('сименс', 'siemens'),
    'A/V = kg⁻¹·m⁻²·s³·A²',
  ),
  SiUnitInfo(
    Tx('магнитен поток', 'magnetic flux'),
    'Wb',
    Tx('вебер', 'weber'),
    'V·s = kg·m²·s⁻²·A⁻¹',
  ),
  SiUnitInfo(
    Tx('магнитна индукция', 'magnetic flux density'),
    'T',
    Tx('тесла', 'tesla'),
    'Wb/m² = kg·s⁻²·A⁻¹',
  ),
  SiUnitInfo(
    Tx('индуктивност', 'inductance'),
    'H',
    Tx('хенри', 'henry'),
    'Wb/A = kg·m²·s⁻²·A⁻²',
  ),
  SiUnitInfo(
    Tx('светлинен поток', 'luminous flux'),
    'lm',
    Tx('лумен', 'lumen'),
    'cd·sr',
  ),
  SiUnitInfo(Tx('осветеност', 'illuminance'), 'lx', Tx('лукс', 'lux'), 'lm/m²'),
  SiUnitInfo(
    Tx('активност', 'activity'),
    'Bq',
    Tx('бекерел', 'becquerel'),
    's⁻¹',
  ),
  SiUnitInfo(
    Tx('погълната доза', 'absorbed dose'),
    'Gy',
    Tx('грей', 'gray'),
    'J/kg = m²·s⁻²',
  ),
  SiUnitInfo(
    Tx('еквивалентна доза', 'equivalent dose'),
    'Sv',
    Tx('сиверт', 'sievert'),
    'J/kg = m²·s⁻²',
  ),
  SiUnitInfo(
    Tx('каталитична активност', 'catalytic activity'),
    'kat',
    Tx('катал', 'katal'),
    'mol·s⁻¹',
  ),
];
