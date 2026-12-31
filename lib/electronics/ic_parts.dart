part of 'parts.dart';

/// Интегрални схеми с физическите номера на изводите на корпуса DIP/TO-220
/// по документите на Texas Instruments: SLVS044 (LM317), SLOS068 (LM358),
/// SNAS545 (LM386) и SLFS023 (NE556). Редът на изводите следва модела.
PartType _ic(
  String id,
  String prefix,
  Tx name,
  DeviceModel model,
  List<(String, int, int, int, Tx)> ports, {
  List<PSpec> params = const [],
  Set<int> optional = const {},
  required List<Readout> Function(PartState s) extras,
}) {
  final h = ports.map((p) => p.$3.abs()).reduce(math.max);
  return PartType(
    id: id,
    prefix: prefix,
    name: name,
    group: PartGroup.analog,
    model: model,
    color: 0xFF67CCB1,
    params: params,
    optional: optional,
    pins: [for (final (label, x, y, no, role) in ports) PinDef(label, GP(x, y), Tx('извод $no · ${role.bg}', 'pin $no · ${role.en}'))],
    body: [GP(-4, -h), GP(4, h)],
    paths: [
      for (final (i, p) in ports.indexed) InnerPath(i, [(p.$2.toDouble(), p.$3.toDouble()), (0, 0)]),
    ],
    extras: (s) => s.s.isEmpty ? const [] : extras(s),
  );
}

const _vPlus = Tx('захранване', 'supply'), _gnd = Tx('маса', 'ground');
Tx _ch(String bg, String en, String n) => Tx('$bg · канал $n', '$en · channel $n');

final _integrated = [
  _ic(
    'lm317',
    'VR',
    const Tx('LM317 · регулируем стабилизатор', 'LM317 · adjustable regulator'),
    const Adjustable317(),
    const [
      ('IN', -4, 0, 3, Tx('вход', 'input')),
      ('OUT', 4, 0, 2, Tx('изход, свързан с радиатора', 'output, connected to the tab')),
      ('ADJ', 0, 3, 1, Tx('настройка', 'adjust')),
    ],
    params: const [
      PSpec('drop', Tx('минимална разлика вход–изход', 'dropout voltage'), 'V', 2.5, 1.5, 3),
      PSpec('limit', Tx('граница на тока', 'current limit'), 'A', 1.5, .1, 2.2),
      PSpec('Iadj', Tx('ток на извод ADJ', 'ADJ pin current'), 'µA', 50, 0, 100, scale: 1e-6),
    ],
    extras: (s) => [
      Readout(const Tx('разлика вход–изход', 'input–output difference'), 'ΔU', s.v[0] - s.v[1], 'V'),
      Readout(const Tx('напрежение OUT–ADJ', 'OUT–ADJ voltage'), 'U_ref', s.v[1] - s.v[2], 'V'),
      Readout(const Tx('разсейвана мощност', 'dissipated power'), 'P', s.power, 'W'),
    ],
  ),
  _ic(
    'lm358',
    'IC',
    const Tx('LM358 · два операционни усилвателя', 'LM358 · dual operational amplifier'),
    const PoweredAmplifier(audio: false),
    [
      ('V+', 0, -5, 8, _vPlus),
      ('V−', 0, 5, 4, const Tx('маса или минус', 'ground or negative supply')),
      ('+A', -4, -1, 3, _ch('неинвертиращ вход', 'non-inverting input', '1')),
      ('−A', -4, -3, 2, _ch('инвертиращ вход', 'inverting input', '1')),
      ('A', 4, -2, 1, _ch('изход', 'output', '1')),
      ('+B', -4, 1, 5, _ch('неинвертиращ вход', 'non-inverting input', '2')),
      ('−B', -4, 3, 6, _ch('инвертиращ вход', 'inverting input', '2')),
      ('B', 4, 2, 7, _ch('изход', 'output', '2')),
    ],
    extras: (s) => [
      for (var i = 0; i < 2; i++) ...[
        Readout(_ch('диференциален вход', 'differential input', '${i + 1}'), 'U_d${i + 1}', s.v[2 + 3 * i] - s.v[3 + 3 * i], 'V'),
        Readout(_ch('изходен ток', 'output current', '${i + 1}'), 'I_o${i + 1}', -s.i[4 + 3 * i], 'A'),
      ],
    ],
  ),
  _ic(
    'lm386',
    'IC',
    const Tx('LM386 · аудио усилвател', 'LM386 · audio amplifier'),
    const PoweredAmplifier(audio: true),
    const [
      ('VS', 2, -4, 6, _vPlus),
      ('GND', 0, 4, 4, _gnd),
      ('+', -4, -2, 3, Tx('неинвертиращ вход', 'non-inverting input')),
      ('−', -4, 2, 2, Tx('инвертиращ вход', 'inverting input')),
      ('OUT', 4, 0, 5, Tx('изход', 'output')),
      ('G1', -2, -4, 1, Tx('усилване', 'gain')),
      ('G8', 0, -4, 8, Tx('усилване', 'gain')),
      ('BYP', 2, 4, 7, Tx('филтриране на захранването', 'supply bypass')),
    ],
    optional: const {5, 6, 7},
    extras: (s) => [
      Readout(const Tx('постоянно ниво, извод 7', 'bias level, pin 7'), 'U_7', s.v[7] - s.v[1], 'V'),
      Readout(const Tx('изходен ток', 'output current'), 'I_o', -s.i[4], 'A'),
    ],
  ),
  _ic(
    'ne556',
    'IC',
    const Tx('NE556 · два таймера', 'NE556 · dual timer'),
    const DualTimer(),
    [
      ('V+', 0, -8, 14, _vPlus),
      ('GND', 0, 8, 7, _gnd),
      for (final (n, y, no) in const [
        ('1', -4, [6, 2, 4, 3, 5, 1]),
        ('2', 4, [8, 12, 10, 11, 9, 13]),
      ]) ...[
        ('TR$n', -4, y + 2, no[0], _ch('пусков вход', 'trigger', n)),
        ('TH$n', -4, y, no[1], _ch('прагов вход', 'threshold', n)),
        ('RS$n', 4, y - 2, no[2], _ch('нулиране, активно ниско', 'reset, active low', n)),
        ('CV$n', 4, y, no[3], _ch('управляващо напрежение', 'control voltage', n)),
        ('Q$n', 4, y + 2, no[4], _ch('изход', 'output', n)),
        ('DI$n', -4, y - 2, no[5], _ch('разряден ключ', 'discharge', n)),
      ],
    ],
    optional: const {5, 11},
    extras: (s) => [for (var i = 0; i < 2; i++) Readout(_ch('състояние', 'state', '${i + 1}'), 'Q_${i + 1}', s.s[i], '')],
  ),
];

/// Режимът и предупрежденията. Знакът „!“ в началото се показва и като
/// забележка в лабораторията.
Tx? _chipMode(PartState s) {
  if (s.s.isEmpty) return null;
  final v = s.v;
  bool wired(int k) => s.i[k].abs() > 1e-10;
  switch (s.type.id) {
    case 'lm317':
      if (v[0] - v[1] > 40) return const Tx('! IN−OUT над 40 V', '! IN−OUT above 40 V');
      if (s.s[0] == 1 && -s.i[1] < 3.5e-3) return const Tx('! Товар под 3,5 mA', '! Load below 3.5 mA');
      return const [
        Tx('отсечка', 'cut off'),
        Tx('стабилизация', 'regulating'),
        Tx('малък запас вход–изход', 'dropout'),
        Tx('токова граница', 'current limit'),
      ][s.s[0].toInt()];
    case 'ne556':
      if (s.s[2] == 0 || v[0] - v[1] < 4.5 - 1e-9) return const Tx('! Изисква 4,5…16 V', '! Requires 4.5…16 V');
      return Tx('Q1 = ${s.s[0].toInt()} · Q2 = ${s.s[1].toInt()}', 'Q1 = ${s.s[0].toInt()} | Q2 = ${s.s[1].toInt()}');
    case 'lm358':
      if (s.s.last == 0 || v[0] - v[1] < 3 - 1e-9) return const Tx('! Изисква 3…30 V', '! Requires 3…30 V');
      for (var k = 2; k < 8; k += 3) {
        if (!wired(k) && !wired(k + 1)) continue;
        if (math.min(v[k], v[k + 1]) > v[0] - 1.5 + 1e-3) return const Tx('! Вход над V+ − 1,5 V', '! Input above V+ − 1.5 V');
        if (math.min(v[k], v[k + 1]) < v[1] - .3) return const Tx('! Вход под V− − 0,3 V', '! Input below V− − 0.3 V');
      }
    case 'lm386':
      if (s.s.last == 0 || v[0] - v[1] < 4 - 1e-9) return const Tx('! Изисква 4…12 V', '! Requires 4…12 V');
      if (math.max((v[2] - v[1]).abs(), (v[3] - v[1]).abs()) > .4) return const Tx('! Вход извън ±0,4 V', '! Input beyond ±0.4 V');
  }
  Tx? state;
  for (var i = 0; i + 1 < s.s.length; i += PoweredAmplifier.stride) {
    if (s.s[i + 3] != 0) return const Tx('токова граница', 'current limit');
    if (s.s[i + 1].abs() == 1) state = const Tx('насищане', 'saturated');
    if (s.s[i + 1].abs() == 3) state ??= const Tx('граница на скоростта', 'slew limited');
  }
  return state ?? const Tx('линеен режим', 'linear');
}
