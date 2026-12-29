import 'dart:math' as math;

import 'tx.dart';

/// Физични константи по CODATA 2022 (NIST). Изведените величини се смятат
/// от дефиниращите константи, за да няма вътрешни несъответствия.
class K {
  static const c = 299792458.0;
  static const h = 6.62607015e-34;
  static const hbar = h / (2 * math.pi);
  static const e = 1.602176634e-19;
  static const kB = 1.380649e-23;
  static const nA = 6.02214076e23;
  static const gG = 6.67430e-11;
  static const me = 9.1093837139e-31;
  static const mp = 1.67262192595e-27;
  static const mn = 1.67492750056e-27;
  static const u = 1.66053906892e-27;
  static const eps0 = 8.8541878188e-12;
  static const mu0 = 1.25663706127e-6;
  static const r = kB * nA;
  static const g = 9.80665;
  static const sigma =
      2 *
      math.pi *
      math.pi *
      math.pi *
      math.pi *
      math.pi *
      kB *
      kB *
      kB *
      kB /
      (15 * h * h * h * c * c);
  static const wien = 2.897771955e-3;
  static const alpha = 7.2973525643e-3;
  static const rydberg = 10973731.568157;
  static const a0 = 5.29177210544e-11;
  static const ke = 1 / (4 * math.pi * eps0);
  static const muB = e * hbar / (2 * me);
  static const muN = e * hbar / (2 * mp);

  // Астрономични стойности (IAU 2015 номинални, IAU 2012 AU; масите са
  // производни на GM и носят неопределеността на G).
  static const mSun = 1.98841e30;
  static const rSun = 6.957e8;
  static const mEarth = 5.9722e24;
  static const rEarth = 6.371e6;
  static const au = 149597870700.0;
  static const ly = 9460730472580800.0;
  static const pc = 3.0856775814913673e16;
}

/// Константи, достъпни по символ при заместване във формулите.
const constantSymbols = <String, double>{
  'π': math.pi, 'c': K.c, 'h': K.h, 'ħ': K.hbar, 'e': K.e, 'k_B': K.kB, //
  'N_A': K.nA, 'G': K.gG, 'm_e': K.me, 'm_p': K.mp, 'm_n': K.mn,
  'ε_0': K.eps0, 'μ_0': K.mu0, 'R': K.r, 'g': K.g, 'σ': K.sigma,
  'k_e': K.ke, 'μ_B': K.muB, 'a_0': K.a0, 'R_∞': K.rydberg,
};

class ConstantInfo {
  const ConstantInfo(
    this.symbol,
    this.name,
    this.value,
    this.unit,
    this.uncertainty,
    this.note, [
    this.source = 'NIST CODATA 2022',
  ]);
  final String symbol;
  final Tx name;
  final double value;
  final String unit;

  /// Стандартна неопределеност; 0 = точна по дефиниция.
  final double uncertainty;
  final Tx note;
  final String source;
}

const _exact = Tx(
  'Точна по дефиниция в SI (2019).',
  'Exact by SI definition (2019).',
);
const _derivedExact = Tx(
  'Точно изведена от дефиниращите константи.',
  'Derived exactly from the defining constants.',
);
const _meas = Tx('Експериментално определена.', 'Determined experimentally.');

const physicalConstants = <ConstantInfo>[
  ConstantInfo(
    'c',
    Tx('Скорост на светлината във вакуум', 'Speed of light in vacuum'),
    K.c,
    'm/s',
    0,
    _exact,
  ),
  ConstantInfo(
    'G',
    Tx('Гравитационна константа', 'Gravitational constant'),
    K.gG,
    'm³/(kg·s²)',
    1.5e-15,
    _meas,
  ),
  ConstantInfo(
    'h',
    Tx('Константа на Планк', 'Planck constant'),
    K.h,
    'J·s',
    0,
    _exact,
  ),
  ConstantInfo(
    'ħ',
    Tx('Редуцирана константа на Планк', 'Reduced Planck constant'),
    K.hbar,
    'J·s',
    0,
    _derivedExact,
  ),
  ConstantInfo(
    'e',
    Tx('Елементарен заряд', 'Elementary charge'),
    K.e,
    'C',
    0,
    _exact,
  ),
  ConstantInfo(
    'k_B',
    Tx('Константа на Болцман', 'Boltzmann constant'),
    K.kB,
    'J/K',
    0,
    _exact,
  ),
  ConstantInfo(
    'N_A',
    Tx('Константа на Авогадро', 'Avogadro constant'),
    K.nA,
    '1/mol',
    0,
    _exact,
  ),
  ConstantInfo(
    'm_e',
    Tx('Маса на електрона', 'Electron mass'),
    K.me,
    'kg',
    2.8e-40,
    _meas,
  ),
  ConstantInfo(
    'm_p',
    Tx('Маса на протона', 'Proton mass'),
    K.mp,
    'kg',
    5.2e-37,
    _meas,
  ),
  ConstantInfo(
    'm_n',
    Tx('Маса на неутрона', 'Neutron mass'),
    K.mn,
    'kg',
    8.5e-37,
    _meas,
  ),
  ConstantInfo(
    'm_u',
    Tx('Атомна единица за маса', 'Atomic mass constant'),
    K.u,
    'kg',
    5.2e-37,
    _meas,
  ),
  ConstantInfo(
    'ε_0',
    Tx('Електрична константа', 'Vacuum electric permittivity'),
    K.eps0,
    'F/m',
    1.4e-21,
    _meas,
  ),
  ConstantInfo(
    'μ_0',
    Tx('Магнитна константа', 'Vacuum magnetic permeability'),
    K.mu0,
    'N/A²',
    2.0e-16,
    _meas,
  ),
  ConstantInfo(
    'R',
    Tx('Универсална газова константа', 'Molar gas constant'),
    K.r,
    'J/(mol·K)',
    0,
    _derivedExact,
  ),
  ConstantInfo(
    'g_n',
    Tx('Стандартно земно ускорение', 'Standard acceleration of gravity'),
    K.g,
    'm/s²',
    0,
    Tx('Приета конвенционална стойност.', 'Adopted conventional value.'),
  ),
  ConstantInfo(
    'σ',
    Tx('Константа на Стефан–Болцман', 'Stefan–Boltzmann constant'),
    K.sigma,
    'W/(m²·K⁴)',
    0,
    _derivedExact,
  ),
  ConstantInfo(
    'b',
    Tx('Константа на Вин', 'Wien displacement constant'),
    K.wien,
    'm·K',
    0,
    _derivedExact,
  ),
  ConstantInfo(
    'α',
    Tx('Константа на фината структура', 'Fine-structure constant'),
    K.alpha,
    '',
    1.1e-12,
    _meas,
  ),
  ConstantInfo(
    'R_∞',
    Tx('Константа на Ридберг', 'Rydberg constant'),
    K.rydberg,
    '1/m',
    1.2e-5,
    _meas,
  ),
  ConstantInfo(
    'a_0',
    Tx('Радиус на Бор', 'Bohr radius'),
    K.a0,
    'm',
    8.2e-21,
    _meas,
  ),
  ConstantInfo(
    'k_e',
    Tx('Константа на Кулон', 'Coulomb constant'),
    K.ke,
    'N·m²/C²',
    1.4,
    Tx('Изведена от ε₀: 1/(4πε₀).', 'Derived from ε₀: 1/(4πε₀).'),
  ),
  ConstantInfo(
    'μ_B',
    Tx('Магнетон на Бор', 'Bohr magneton'),
    K.muB,
    'J/T',
    2.9e-33,
    Tx('Изведена: eħ/(2mₑ).', 'Derived: eħ/(2mₑ).'),
  ),
  ConstantInfo(
    'F',
    Tx('Константа на Фарадей', 'Faraday constant'),
    K.e * K.nA,
    'C/mol',
    0,
    _derivedExact,
  ),
  ConstantInfo(
    'Φ_0',
    Tx('Квант на магнитния поток', 'Magnetic flux quantum'),
    K.h / (2 * K.e),
    'Wb',
    0,
    _derivedExact,
  ),
  ConstantInfo(
    'G_0',
    Tx('Квант на проводимостта', 'Conductance quantum'),
    2 * K.e * K.e / K.h,
    'S',
    0,
    _derivedExact,
  ),
  ConstantInfo(
    'R_K',
    Tx('Константа на фон Клицинг', 'von Klitzing constant'),
    K.h / (K.e * K.e),
    'Ω',
    0,
    _derivedExact,
  ),
  ConstantInfo(
    'AU',
    Tx('Астрономическа единица', 'Astronomical unit'),
    K.au,
    'm',
    0,
    Tx('Точна по дефиниция (IAU 2012).', 'Exact by definition (IAU 2012).'),
    'IAU 2012 Res. B2',
  ),
  ConstantInfo(
    'ly',
    Tx('Светлинна година', 'Light-year'),
    K.ly,
    'm',
    0,
    Tx('c × юлианска година (365,25 d).', 'c × Julian year (365.25 d).'),
    'IAU',
  ),
  ConstantInfo(
    'M_☉',
    Tx('Маса на Слънцето', 'Solar mass'),
    K.mSun,
    'kg',
    4.5e25,
    Tx('Изведена от номиналното GM☉ и G.', 'Derived from nominal GM☉ and G.'),
    'IAU 2015 Res. B3 + CODATA G',
  ),
  ConstantInfo(
    'M_⊕',
    Tx('Маса на Земята', 'Earth mass'),
    K.mEarth,
    'kg',
    1.3e20,
    Tx('Изведена от номиналното GM⊕ и G.', 'Derived from nominal GM⊕ and G.'),
    'IAU 2015 Res. B3 + CODATA G',
  ),
];
