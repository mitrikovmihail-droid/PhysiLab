part of 'parts.dart';

const _pairs = PSpec('pairs', Tx('двойки полюси', 'pole pairs'), '', 2, 1, 6, integer: true);
final _driveParts = [
  for (final (kind, name) in const [
    (DriveKind.bldc, Tx('BLDC с шестстъпков драйвер', 'BLDC with six-step driver')),
    (DriveKind.stepper, Tx('Стъпков двигател с драйвер', 'Stepper with driver')),
    (DriveKind.servo, Tx('Позиционно серво', 'Position servo')),
  ])
    PartType(
      id: kind.name,
      prefix: 'M',
      name: name,
      group: PartGroup.electromech,
      model: BridgeDrive(kind),
      color: 0xFF53C89F,
      pins: _pol,
      params: [
        const PSpec('R', Tx('съпротивление на активния път', 'active path resistance'), 'Ω', 4, 1, 20),
        const PSpec('K', Tx('фазова константа', 'phase constant'), 'V·s/rad', .05, .01, .15),
        const PSpec('J', Tx('инерционен момент', 'rotor inertia'), 'g·cm²', 500, 100, 5000, scale: 1e-7),
        const PSpec('b', Tx('вискозно триене', 'viscous drag'), 'mN·m·s', .2, .1, 2, scale: .001),
        const PSpec('load', Tx('вискозен товар', 'viscous load'), 'mN·m·s', .5, 0, 10, scale: .001),
        if (kind == DriveKind.bldc) ...const [_pairs, PSpec('duty', Tx('знаково управление', 'signed duty'), '%', 70, -100, 100, scale: .01)],
        if (kind == DriveKind.stepper) ...const [
          PSpec('pairs', Tx('периоди на оборот', 'cycles per revolution'), '', 50, 1, 100, integer: true),
          PSpec('rate', Tx('стъпки за секунда', 'step rate'), 'Hz', 20, 1, 100),
          PSpec('reverse', Tx('обратна посока', 'reverse'), '', 0, 0, 1, toggle: true),
        ],
        if (kind == DriveKind.servo) ...const [
          PSpec('target', Tx('команда за ъгъл', 'command angle'), '°', 45, -90, 90, scale: math.pi / 180),
          PSpec('gain', Tx('пропорционален коефициент', 'proportional gain'), '1/rad', 3, 1, 8),
          PSpec('kd', Tx('обратна връзка по скорост', 'velocity feedback'), 's/rad', .1, .01, .2),
        ],
      ],
      extras: (s) => s.s.length < 9
          ? []
          : [
              Readout(const Tx('ъгъл', 'angle'), 'θ', s.s[0] * 180 / math.pi, '°'),
              Readout(const Tx('скорост', 'angular velocity'), 'ω', s.s[1], 'rad/s'),
              Readout(const Tx('момент', 'torque'), 'M', s.s[3], 'N·m'),
              if (kind != DriveKind.servo)
                for (var j = 0; j < (kind == DriveKind.stepper ? 2 : 3); j++)
                  Readout(const Tx('фазов ток', 'phase current'), 'I_${'ABC'[j]}', s.s[j + 4], 'A'),
              if (kind == DriveKind.stepper) Readout(const Tx('подадени стъпки', 'commanded steps'), 'N', s.s[7], ''),
              if (kind == DriveKind.servo) Readout(const Tx('грешка', 'position error'), 'Δθ', (s.p['target']! - s.s[0]) * 180 / math.pi, '°'),
            ],
    ),
  for (final sync in [false, true])
    PartType(
      id: sync ? 'synchronous' : 'induction',
      prefix: 'M',
      name: sync
          ? const Tx('Синхронен двигател, една фаза', 'Synchronous motor, per phase')
          : const Tx('Асинхронен двигател, една фаза', 'Induction motor, per phase'),
      group: PartGroup.electromech,
      model: PhaseMotor(sync),
      color: 0xFF65B9D2,
      pins: const [PinDef('L', GP(-2, 0), Tx('фаза', 'line')), PinDef('N', GP(2, 0), Tx('неутрала', 'neutral'))],
      params: [
        _pairs,
        const PSpec('f', Tx('честота на мрежата', 'line frequency'), 'Hz', 50, 10, 100),
        const PSpec('r', Tx('статорно съпротивление', 'stator resistance'), 'Ω', 2, .5, 20),
        const PSpec('L', Tx('еквивалентна индуктивност', 'equivalent inductance'), 'mH', 30, 5, 200, scale: .001),
        if (sync) ...const [
          PSpec('E', Tx('вътрешна ЕДН, ефективна', 'internal RMS EMF'), 'V', 90, 0, 150),
          PSpec('delta', Tx('товарен ъгъл', 'load angle'), '°', 15, -50, 60, scale: math.pi / 180),
        ] else ...const [
          PSpec('R2', Tx('приведено роторно съпротивление', 'referred rotor resistance'), 'Ω', 1, .1, 10),
          PSpec('slip', Tx('приплъзване', 'slip'), '%', 4, 0, 100, scale: .01),
        ],
      ],
      extras: (s) {
        final ns = 60 * s.p['f']! / s.p['pairs']!;
        return [
          Readout(const Tx('синхронна скорост', 'synchronous speed'), 'n_s', ns, 'min⁻¹'),
          Readout(const Tx('зададена скорост', 'imposed speed'), 'n', ns * (1 - (s.p['slip'] ?? 0)), 'min⁻¹'),
          if (s.s.length > 3) Readout(const Tx('преобразувана мощност на фаза', 'converted power per phase'), 'P', s.s[3], 'W'),
        ];
      },
    ),
];
