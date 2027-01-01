part of 'packages.dart';

/// PhysiLab 3.1: още корпуси. Входовете и изходите са „номер-име“;
/// `;` разделя независими секции в един корпус. Име без номер е показание
/// на модела (Z – изходите са изключени), а не извод.
LogicPackage _ic(
  String id,
  String doc,
  String function,
  String ins,
  String outs,
  GateFn f, {
  int mem = 0,
  int pins = 16,
  int? vcc,
  int? gnd,
  int? vee,
  List<int> nc = const [],
}) => LogicPackage(
  id,
  function,
  () {
    final a = [for (final s in ins.split(';')) s.trim().split(RegExp(r'\s+'))], b = [for (final s in outs.split(';')) s.trim().split(RegExp(r'\s+'))];
    // Стъпка между секциите според най-високата от тях.
    final h =
        [
              for (final x in [...a, ...b]) x.length,
            ].reduce((x, y) => x > y ? x : y) *
            1.0 +
        .6;
    return LogicCircuit(
      [for (final x in a) ...x],
      [for (var i = 0; i < a.length; i++) LGate('$i', GateKind.block, a[i], b[i], 1, i * h, fn: f, stateSize: mem)],
      [for (final x in b) ...x],
    );
  },
  doc: doc,
  pins: pins,
  vcc: vcc,
  gnd: gnd,
  vee: vee,
  unused: nc,
);

int _n(List<bool> v, int from, int count) {
  var n = 0;
  for (var i = 0; i < count; i++) {
    if (v[from + i]) n |= 1 << i;
  }
  return n;
}

List<bool> _bits(int n, int count) => [for (var i = 0; i < count; i++) n >> i & 1 == 1];

/// Изходи с трето състояние: при изключване се показва 0 и Z = 1.
List<bool> _tri(bool on, List<bool> v) => [for (final x in v) on && x, !on];

/// Спадащ фронт; началната 0 след включване не е фронт.
bool _fall(bool clk, List<int> s, [int k = 0]) {
  final was = s[k] == 1;
  s[k] = clk ? 1 : 0;
  return was && !clk;
}

/// Сегменти a…g за десетична цифра; [tail] добавя опашките на 6 и 9.
List<bool> segments(int d, {bool tail = true}) {
  const m = [0x3F, 0x06, 0x5B, 0x4F, 0x66, 0x6D, 0x7C, 0x07, 0x7F, 0x67];
  if (d > 9) return List.filled(7, false);
  return _bits(tail && d == 6 ? 0x7D : (tail && d == 9 ? 0x6F : m[d]), 7);
}

const _three = [
  ([1, 2, 13], 12),
  ([3, 4, 5], 6),
  ([9, 10, 11], 8),
];
const _threeC = [
  ([1, 2, 8], 9),
  ([3, 4, 5], 6),
  ([11, 12, 13], 10),
];
const _fourC = [
  ([2, 3, 4, 5], 1),
  ([9, 10, 11, 12], 13),
];
const _buffers = [
  ([3], 2),
  ([5], 4),
  ([7], 6),
  ([9], 10),
  ([11], 12),
  ([14], 15),
];

const _d373 = '3-D0 4-D1 7-D2 8-D3 13-D4 14-D5 17-D6 18-D7', _q373 = '2-Q0 5-Q1 6-Q2 9-Q3 12-Q4 15-Q5 16-Q6 19-Q7';
const _d573 = '2-D0 3-D1 4-D2 5-D3 6-D4 7-D5 8-D6 9-D7', _q573 = '19-Q0 18-Q1 17-Q2 16-Q3 15-Q4 14-Q5 13-Q6 12-Q7';

/// Осем D клетки: [edge] – по фронт, иначе прозрачни; изходи с трето състояние.
List<bool> _octal(List<bool> v, List<int> s, {required bool edge}) {
  if (edge ? risingEdge(v[1], s) : v[1]) s[1] = _n(v, 2, 8);
  return _tri(!v[0], _bits(s[1], 8));
}

/// Синхронен зареждащ се брояч 160/161/163.
GateFn _sync(int mod, {bool syncClear = false}) => (v, s) {
  final up = risingEdge(v[1], s);
  if (!v[0] && (!syncClear || up)) {
    s[1] = 0;
  } else if (up && v[0]) {
    if (!v[8]) {
      s[1] = _n(v, 2, 4);
    } else if (v[6] && v[7]) {
      // 74HC160: фиг. 6 от паспорта на Nexperia описва и шестте
      // недесетични състояния, в които може да попадне чрез /LOAD.
      const decadeNext = [1, 2, 3, 4, 5, 6, 7, 8, 9, 0, 9, 4, 9, 0, 9, 0];
      s[1] = mod == 10 ? decadeNext[s[1]] : (s[1] + 1) % mod;
    }
  }
  return [..._bits(s[1], 4), v[7] && s[1] == mod - 1];
};

const _syncIn = '1-/MR 2-CLK 3-D0 4-D1 5-D2 6-D3 7-ENP 10-ENT 9-/LOAD', _syncOut = '14-Q0 13-Q1 12-Q2 11-Q3 15-RCO';

/// Асинхронен двоичен делител: брои по спадащ фронт, R = 1 нулира.
GateFn _ripple(int stages, List<int> out) => (v, s) {
  final down = _fall(v[0], s);
  if (v[1]) {
    s[1] = 0;
  } else if (down) {
    s[1] = (s[1] + 1) % (1 << stages);
  }
  return [for (final q in out) s[1] >> (q - 1) & 1 == 1];
};

/// CD4518/CD4520: брои по ↑ на CLK при EN = 1 или по ↓ на EN при CLK = 0.
GateFn _dualUp(int mod) => (v, s) {
  final a = risingEdge(v[0], s), b = _fall(v[1], s, 1);
  if (v[2]) {
    s[2] = 0;
  } else if ((a && v[1]) || (b && !v[0])) {
    s[2] = (s[2] + 1) % mod;
  }
  return _bits(s[2], 4);
};

/// CD4014/CD4021: P/S, CLK, SI, P1…P8 → Q6 Q7 Q8.
GateFn _piso({required bool async}) => (v, s) {
  final up = risingEdge(v[1], s);
  if (v[0] && (async || up)) {
    s[1] = _n(v, 3, 8);
  } else if (up && !v[0]) {
    s[1] = (s[1] << 1 | (v[2] ? 1 : 0)) & 255;
  }
  return [
    for (final i in [5, 6, 7]) s[1] >> i & 1 == 1,
  ];
};

const _pisoIn = '9-P/S 10-CLK 11-SI 7-P1 6-P2 5-P3 4-P4 13-P5 14-P6 15-P7 1-P8', _pisoOut = '2-Q6 12-Q7 3-Q8';

/// 4-битово АЛУ по вътрешната структура (данни с активно високо ниво):
/// x = A + B·S0 + /B·S1, y = A·/B·S2 + A·B·S3, F = x плюс y плюс пренос.
List<bool> _alu(List<bool> v, List<int> s) {
  // v: A0…A3 B0…B3 S0…S3 M /Cn
  final m = v[12];
  var carry = !v[13], all = true, gen = false;
  final f = <bool>[];
  for (var i = 0; i < 4; i++) {
    final a = v[i], b = v[4 + i];
    final x = a || (b && v[8]) || (!b && v[9]), y = (a && !b && v[10]) || (a && b && v[11]);
    f.add(m ? x == y : (x != y) != carry);
    // Групови сигнали за схемата за ускорен пренос: X = /P, Y = /G (активно ниски операнди).
    gen = !x || (!y && gen);
    all = all && !y;
    carry = y || (x && carry);
  }
  return [...f, f.every((e) => e), !carry, !all, !gen];
}

GateFn _mux2(bool Function(List<bool>) on, {bool z = false}) => (v, _) {
  final q = [for (var i = 0; i < 4; i++) v[v[0] ? 3 + 2 * i : 2 + 2 * i]];
  return z ? _tri(on(v), q) : [for (final x in q) on(v) && x];
};

/// Аналогов мултиплексор, проверен с цифров сигнал: избраният канал е свързан.
List<bool> _channels(int code, bool inh, int n) => [for (var i = 0; i < n; i++) !inh && code == i];

final packages31 = <LogicPackage>[
  _gates('74HC03', 'SCHS126D', GateKind.nand, _quad, label: '4 × NAND2 · open drain'),
  _gates('74HC05', 'SCLS080F', GateKind.not, _hex, label: '6 × NOT · open drain'),
  _gates('74HC11', 'SCHS273F', GateKind.and, _three),
  _gates(
    '74HC21',
    'SCHS131D',
    GateKind.and,
    const [
      ([1, 2, 4, 5], 6),
      ([9, 10, 12, 13], 8),
    ],
    unused: [3, 11],
  ),
  _gates('74HC27', 'SCHS132D', GateKind.nor, _three),
  _ic('74LS47', 'SDLS111', 'BCD → 7 seg · /a…/g · OC', '7-A 1-B 2-C 6-D 3-/LT 5-/RBI 4-/BI', '13-/a 12-/b 11-/c 10-/d 9-/e 15-/f 14-/g RBO', (v, _) {
    const odd = {10: 0x58, 11: 0x4C, 12: 0x62, 13: 0x69, 14: 0x78, 15: 0};
    final n = _n(v, 0, 4), zero = n == 0 && !v[5] && v[4];
    if (!v[6] || (zero && v[6])) return [...List.filled(7, true), false];
    if (!v[4]) return [...List.filled(7, false), true];
    return [for (final x in n > 9 ? _bits(odd[n]!, 7) : segments(n, tail: false)) !x, true];
  }),
  _ic(
    '74HC73',
    'SCHS134G',
    '2 × JK ↓ · /R',
    '14-1J 3-1K 1-1CLK 2-/1R ; 7-2J 10-2K 5-2CLK 6-/2R',
    '12-1Q 13-/1Q ; 9-2Q 8-/2Q',
    (v, s) {
      final e = _fall(v[2], s), q = s[1] == 1;
      if (!v[3]) {
        s[1] = 0;
      } else if (e) {
        s[1] = (v[0] && !q) || (!v[1] && q) ? 1 : 0;
      }
      return [s[1] == 1, s[1] == 0];
    },
    mem: 2,
    pins: 14,
    vcc: 4,
    gnd: 11,
  ),
  _ic('74HC85', 'SCHS136F', '4-bit A ⋛ B', '10-A0 12-A1 13-A2 15-A3 9-B0 11-B1 14-B2 1-B3 2-I(A<B) 3-I(A=B) 4-I(A>B)', '7-A<B 6-A=B 5-A>B', (v, _) {
    final a = _n(v, 0, 4), b = _n(v, 4, 4);
    if (a != b) return [a < b, false, a > b];
    return [!v[10] && !v[9], v[9], !v[8] && !v[9]];
  }),
  _ic(
    '74HC125',
    'SCHS143D',
    '4 × buffer · /OE · Z',
    '1-/1OE 2-1A ; 4-/2OE 5-2A ; 10-/3OE 9-3A ; 13-/4OE 12-4A',
    '3-1Y 1Z ; 6-2Y 2Z ; 8-3Y 3Z ; 11-4Y 4Z',
    (v, _) => _tri(!v[0], [v[1]]),
    pins: 14,
  ),
  _gates('74HC132', 'SCHS145F', GateKind.nand, _quad, label: '4 × Schmitt NAND2 · 0/1'),
  _ic(
    '74HC138',
    'SCHS147J',
    '3 → 8 · /Y',
    '1-A0 2-A1 3-A2 4-/E1 5-/E2 6-E3',
    '15-/Y0 14-/Y1 13-/Y2 12-/Y3 11-/Y4 10-/Y5 9-/Y6 7-/Y7',
    (v, _) => [for (final x in _channels(_n(v, 0, 3), v[3] || v[4] || !v[5], 8)) !x],
  ),
  _ic(
    '74HC139',
    'SCHS148D',
    '2 × (2 → 4) · /Y',
    '2-1A0 3-1A1 1-/1E ; 14-2A0 13-2A1 15-/2E',
    '4-/1Y0 5-/1Y1 6-/1Y2 7-/1Y3 ; 12-/2Y0 11-/2Y1 10-/2Y2 9-/2Y3',
    (v, _) => [for (final x in _channels(_n(v, 0, 2), v[2], 4)) !x],
  ),
  _ic('74HC147', 'SCHS149G', '10 → 4 priority · /BCD', '11-/I1 12-/I2 13-/I3 1-/I4 2-/I5 3-/I6 4-/I7 5-/I8 10-/I9', '9-/Y0 7-/Y1 6-/Y2 14-/Y3', (
    v,
    _,
  ) {
    final n = v.lastIndexWhere((e) => !e) + 1;
    return [for (final x in _bits(n, 4)) !x];
  }, nc: const [15]),
  _ic('74HC148', 'SCLS109H', '8 → 3 priority', '10-/I0 11-/I1 12-/I2 13-/I3 1-/I4 2-/I5 3-/I6 4-/I7 5-/EI', '9-/A0 7-/A1 6-/A2 14-/GS 15-/EO', (
    v,
    _,
  ) {
    final n = v.sublist(0, 8).lastIndexWhere((e) => !e);
    if (v[8]) return List.filled(5, true);
    return n < 0 ? [true, true, true, true, false] : [for (final x in _bits(n, 3)) !x, false, true];
  }),
  _ic('74HC151', 'SCHS150D', '8 : 1 mux', '4-I0 3-I1 2-I2 1-I3 15-I4 14-I5 13-I6 12-I7 11-S0 10-S1 9-S2 7-/E', '5-Y 6-/Y', (v, _) {
    final y = !v[11] && v[_n(v, 8, 3)];
    return [y, !y];
  }),
  _ic('74HC153', 'SCHS151C', '2 × 4 : 1 mux', '14-S0 2-S1 1-/1E 6-1I0 5-1I1 4-1I2 3-1I3 15-/2E 10-2I0 11-2I1 12-2I2 13-2I3', '7-1Y 9-2Y', (v, _) {
    final n = _n(v, 0, 2);
    return [!v[2] && v[3 + n], !v[7] && v[8 + n]];
  }),
  _ic(
    '74HC157',
    'SCHS153C',
    '4 × 2 : 1 mux',
    '1-S 15-/E 2-1I0 3-1I1 5-2I0 6-2I1 11-3I0 10-3I1 14-4I0 13-4I1',
    '4-1Y 7-2Y 9-3Y 12-4Y',
    _mux2((v) => !v[1]),
  ),
  _ic('74HC160', '', 'decade ↑ · async /MR', _syncIn, _syncOut, _sync(10), mem: 2),
  _ic('74HC161', 'SCHS154D', '4-bit ↑ · async /MR', _syncIn, _syncOut, _sync(16), mem: 2),
  _ic('74HC163', 'SCHS154D', '4-bit ↑ · sync /SR', _syncIn.replaceFirst('/MR', '/SR'), _syncOut, _sync(16, syncClear: true), mem: 2),
  _ic(
    '74HC164',
    'SCHS155E',
    '8-bit SIPO',
    '1-A 2-B 8-CLK 9-/MR',
    '3-Q0 4-Q1 5-Q2 6-Q3 10-Q4 11-Q5 12-Q6 13-Q7',
    (v, s) {
      final e = risingEdge(v[2], s);
      if (!v[3]) {
        s[1] = 0;
      } else if (e) {
        s[1] = (s[1] << 1 | (v[0] && v[1] ? 1 : 0)) & 255;
      }
      return _bits(s[1], 8);
    },
    mem: 2,
    pins: 14,
  ),
  _ic('74HC165', 'SCHS156D', '8-bit PISO', '1-/PL 2-CLK 15-INH 10-SER 11-D0 12-D1 13-D2 14-D3 3-D4 4-D5 5-D6 6-D7', '9-Q7 7-/Q7', (v, s) {
    final e = risingEdge(v[1] || v[2], s);
    if (!v[0]) {
      s[1] = _n(v, 4, 8);
    } else if (e) {
      s[1] = (s[1] << 1 | (v[3] ? 1 : 0)) & 255;
    }
    return [s[1] > 127, s[1] < 128];
  }, mem: 2),
  _ic('74HC173', 'SCHS158F', '4 × D ↑ · /E · Z', '7-CLK 15-MR 9-/E1 10-/E2 1-/OE1 2-/OE2 14-D0 13-D1 12-D2 11-D3', '3-Q0 4-Q1 5-Q2 6-Q3 Z', (v, s) {
    final e = risingEdge(v[0], s);
    if (v[1]) {
      s[1] = 0;
    } else if (e && !v[2] && !v[3]) {
      s[1] = _n(v, 6, 4);
    }
    return _tri(!v[4] && !v[5], _bits(s[1], 4));
  }, mem: 2),
  _ic('74HC174', 'SCHS159C', '6 × D ↑ · /MR', '9-CLK 1-/MR 3-D0 4-D1 6-D2 11-D3 13-D4 14-D5', '2-Q0 5-Q1 7-Q2 10-Q3 12-Q4 15-Q5', (v, s) {
    if (risingEdge(v[0], s)) s[1] = _n(v, 2, 6);
    if (!v[1]) s[1] = 0;
    return _bits(s[1], 6);
  }, mem: 2),
  _ic(
    '74HC181',
    'SDLS136',
    '4-bit ALU',
    '2-A0 23-A1 21-A2 19-A3 1-B0 22-B1 20-B2 18-B3 6-S0 5-S1 4-S2 3-S3 8-M 7-/Cn',
    '9-F0 10-F1 11-F2 13-F3 14-A=B 16-/Cn+4 15-X 17-Y',
    _alu,
    pins: 24,
  ),
  _ic('74HC189', '', 'RAM 16 × 4 · /Q · Z', '1-A0 15-A1 14-A2 13-A3 2-/CS 3-/WE 4-D1 6-D2 10-D3 12-D4', '5-/Q1 7-/Q2 9-/Q3 11-/Q4 Z', (v, s) {
    final a = _n(v, 0, 4);
    if (!v[4] && !v[5]) s[a] = _n(v, 6, 4);
    return _tri(!v[4] && v[5], [for (final x in _bits(s[a], 4)) !x]);
  }, mem: 16),
  _ic('74HC190', 'SCHS275E', 'decade ↑↓ · async load', '14-CLK 5-D/U 4-/CTEN 11-/LOAD 15-A 1-B 10-C 9-D', '3-QA 2-QB 6-QC 7-QD 12-MAX/MIN 13-/RCO', (
    v,
    s,
  ) {
    final e = risingEdge(v[0], s);
    if (!v[3]) {
      s[1] = _n(v, 4, 4);
    } else if (e && !v[2]) {
      s[1] = v[1] ? (s[1] == 0 ? 9 : s[1] - 1) : (s[1] >= 9 ? 0 : s[1] + 1);
    }
    final m = v[1] ? s[1] == 0 : s[1] == 9;
    return [..._bits(s[1], 4), m, !(m && !v[2] && !v[0])];
  }, mem: 2),
  _ic('74HC193', 'SCHS163F', '4-bit ↑↓ · 2 CLK', '5-UP 4-DOWN 14-CLR 11-/LOAD 15-A 1-B 10-C 9-D', '3-QA 2-QB 6-QC 7-QD 12-/CO 13-/BO', (v, s) {
    final u = risingEdge(v[0], s), d = risingEdge(v[1], s, 1);
    if (v[2]) {
      s[2] = 0;
    } else if (!v[3]) {
      s[2] = _n(v, 4, 4);
    } else {
      if (u && v[1]) s[2] = (s[2] + 1) & 15;
      if (d && v[0]) s[2] = (s[2] - 1) & 15;
    }
    return [..._bits(s[2], 4), v[0] || s[2] != 15, v[1] || s[2] != 0];
  }, mem: 3),
  _ic('74HC194', 'SCHS164G', '4-bit ⇄ shift', '11-CLK 1-/MR 9-S0 10-S1 2-DSR 7-DSL 3-D0 4-D1 5-D2 6-D3', '15-Q0 14-Q1 13-Q2 12-Q3', (v, s) {
    final e = risingEdge(v[0], s);
    if (!v[1]) {
      s[1] = 0;
    } else if (e) {
      s[1] = switch (_n(v, 2, 2)) {
        1 => (s[1] << 1 | (v[4] ? 1 : 0)) & 15,
        2 => s[1] >> 1 | (v[5] ? 8 : 0),
        3 => _n(v, 6, 4),
        _ => s[1],
      };
    }
    return _bits(s[1], 4);
  }, mem: 2),
  for (final (id, inv) in [('74HC240', true), ('74HC244', false)])
    _ic(
      id,
      'SCHS167G',
      '2 × 4 ${inv ? 'inverter' : 'buffer'} · /OE · Z',
      '1-/1OE 2-1A1 4-1A2 6-1A3 8-1A4 ; 19-/2OE 11-2A1 13-2A2 15-2A3 17-2A4',
      '18-1Y1 16-1Y2 14-1Y3 12-1Y4 1Z ; 9-2Y1 7-2Y2 5-2Y3 3-2Y4 2Z',
      (v, _) => _tri(!v[0], [for (final x in v.skip(1)) x != inv]),
      pins: 20,
    ),
  _ic(
    '74HC245',
    'SCHS119B',
    '8 × ⇄ · DIR · /OE · Z',
    '1-DIR 19-/OE 2-A1 3-A2 4-A3 5-A4 6-A5 7-A6 8-A7 9-A8 18-B1 17-B2 16-B3 15-B4 14-B5 13-B6 12-B7 11-B8',
    'Y1 Y2 Y3 Y4 Y5 Y6 Y7 Y8 A→B B→A',
    (v, _) => [for (var i = 0; i < 8; i++) !v[1] && v[(v[0] ? 2 : 10) + i], !v[1] && v[0], !v[1] && !v[0]],
    pins: 20,
  ),
  _ic(
    '74HC257',
    'SCHS171D',
    '4 × 2 : 1 mux · Z',
    '1-S 15-/OE 2-1I0 3-1I1 5-2I0 6-2I1 11-3I0 10-3I1 14-4I0 13-4I1',
    '4-1Y 7-2Y 9-3Y 12-4Y Z',
    _mux2((v) => !v[1], z: true),
  ),
  _ic('74HC259', 'SCHS173D', '8-bit addressable latch', '1-A0 2-A1 3-A2 13-D 14-/LE 15-/MR', '4-Q0 5-Q1 6-Q2 7-Q3 9-Q4 10-Q5 11-Q6 12-Q7', (v, s) {
    final bit = 1 << _n(v, 0, 3);
    if (!v[5]) s[0] = 0;
    if (!v[4]) s[0] = v[3] ? s[0] | bit : s[0] & ~bit;
    return _bits(s[0], 8);
  }, mem: 1),
  _ic(
    '74HC273',
    'SCHS174D',
    '8 × D ↑ · /MR',
    '11-CLK 1-/MR $_d373',
    _q373,
    (v, s) {
      if (risingEdge(v[0], s)) s[1] = _n(v, 2, 8);
      if (!v[1]) s[1] = 0;
      return _bits(s[1], 8);
    },
    mem: 2,
    pins: 20,
  ),
  _ic(
    '74HC283',
    'SCHS176E',
    '4-bit adder',
    '5-A1 3-A2 14-A3 12-A4 6-B1 2-B2 15-B3 11-B4 7-C0',
    '4-S1 1-S2 13-S3 10-S4 9-C4',
    (v, _) => _bits(_n(v, 0, 4) + _n(v, 4, 4) + (v[8] ? 1 : 0), 5),
  ),
  _ic('74HC373', 'SCLS452C', '8 × D latch · Z', '1-/OE 11-LE $_d373', '$_q373 Z', (v, s) => _octal(v, s, edge: false), mem: 2, pins: 20),
  _ic('74HC374', 'SCHS183E', '8 × D ↑ · Z', '1-/OE 11-CLK $_d373', '$_q373 Z', (v, s) => _octal(v, s, edge: true), mem: 2, pins: 20),
  _ic(
    '74HC390',
    'SCHS185E',
    '2 × (÷2 · ÷5)',
    '1-/1CPA 4-/1CPB 2-1MR ; 15-/2CPA 12-/2CPB 14-2MR',
    '3-1Q0 5-1Q1 6-1Q2 7-1Q3 ; 13-2Q0 11-2Q1 10-2Q2 9-2Q3',
    (v, s) {
      final a = _fall(v[0], s), b = _fall(v[1], s, 1);
      if (v[2]) {
        s[2] = s[3] = 0;
      } else {
        if (a) s[2] ^= 1;
        if (b) s[3] = (s[3] + 1) % 5;
      }
      return [s[2] == 1, ..._bits(s[3], 3)];
    },
    mem: 4,
  ),
  _ic(
    '74HC393',
    'SCHS186F',
    '2 × 4-bit ripple ↓',
    '1-/1CP 2-1MR ; 13-/2CP 12-2MR',
    '3-1Q0 4-1Q1 5-1Q2 6-1Q3 ; 11-2Q0 10-2Q1 9-2Q2 8-2Q3',
    _ripple(4, [1, 2, 3, 4]),
    mem: 2,
    pins: 14,
  ),
  _ic('74HC573', 'SCLS454C', '8 × D latch · Z', '1-/OE 11-LE $_d573', '$_q573 Z', (v, s) => _octal(v, s, edge: false), mem: 2, pins: 20),
  _ic('74HC574', 'SCHS183E', '8 × D ↑ · Z', '1-/OE 11-CLK $_d573', '$_q573 Z', (v, s) => _octal(v, s, edge: true), mem: 2, pins: 20),
  _ic(
    '74HC595',
    'SCHS353A',
    '8-bit shift + store · Z',
    '14-SER 11-SRCLK 10-/SRCLR 12-RCLK 13-/OE',
    '15-QA 1-QB 2-QC 3-QD 4-QE 5-QF 6-QG 7-QH Z 9-QH′',
    (v, s) {
      final sh = risingEdge(v[1], s), st = risingEdge(v[3], s, 1), old = s[2];
      if (!v[2]) {
        s[2] = 0;
      } else if (sh) {
        s[2] = (s[2] << 1 | (v[0] ? 1 : 0)) & 255;
      }
      if (st) s[3] = old;
      return [..._tri(!v[4], _bits(s[3], 8)), s[2] > 127];
    },
    mem: 4,
  ),
  _gates('CD4002', 'SCHS015C', GateKind.nor, _fourC, unused: [6, 8]),
  _gates('CD4012', 'SCHS021D', GateKind.nand, _fourC, unused: [6, 8]),
  _ic('CD4014', 'SCHS024C', '8-bit PISO · sync load', _pisoIn, _pisoOut, _piso(async: false), mem: 2),
  _ic('CD4015', 'SCHS025D', '2 × 4-bit SIPO', '7-1D 9-1CLK 6-1R ; 15-2D 1-2CLK 14-2R', '5-1Q1 4-1Q2 3-1Q3 10-1Q4 ; 13-2Q1 12-2Q2 11-2Q3 2-2Q4', (
    v,
    s,
  ) {
    final e = risingEdge(v[1], s);
    if (v[2]) {
      s[1] = 0;
    } else if (e) {
      s[1] = (s[1] << 1 | (v[0] ? 1 : 0)) & 15;
    }
    return _bits(s[1], 4);
  }, mem: 2),
  for (final (id, doc) in [('CD4016', 'SCHS026E'), ('CD4066', 'SCHS051J')])
    _ic(
      id,
      doc,
      '4 × analog switch',
      '1-1A 13-1C ; 4-2A 5-2C ; 8-3A 6-3C ; 11-4A 12-4C',
      '2-1B 1Z ; 3-2B 2Z ; 9-3B 3Z ; 10-4B 4Z',
      (v, _) => _tri(v[1], [v[0]]),
      pins: 14,
    ),
  _ic(
    'CD4020',
    'SCHS030D',
    '14-bit ripple ↓',
    '10-/CLK 11-R',
    '9-Q1 7-Q4 5-Q5 4-Q6 6-Q7 13-Q8 12-Q9 14-Q10 15-Q11 1-Q12 2-Q13 3-Q14',
    _ripple(14, [1, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14]),
    mem: 2,
  ),
  _ic('CD4021', 'SCHS024C', '8-bit PISO · async load', _pisoIn, _pisoOut, _piso(async: true), mem: 2),
  _ic(
    'CD4022',
    'SCHS027C',
    '÷8 · 0…7 · CO',
    '14-CLK 13-INH 15-R',
    '2-Q0 1-Q1 3-Q2 7-Q3 11-Q4 4-Q5 5-Q6 10-Q7 12-CO',
    (v, s) {
      final e = risingEdge(v[0] && !v[1], s);
      if (v[2]) {
        s[1] = 0;
      } else if (e) {
        s[1] = (s[1] + 1) % 8;
      }
      return [..._channels(s[1], false, 8), s[1] < 4];
    },
    mem: 2,
    nc: const [6, 9],
  ),
  _gates('CD4023', 'SCHS021D', GateKind.nand, _threeC),
  _ic(
    'CD4024',
    'SCHS030D',
    '7-bit ripple ↓',
    '1-/CLK 2-R',
    '12-Q1 11-Q2 9-Q3 6-Q4 5-Q5 4-Q6 3-Q7',
    _ripple(7, [1, 2, 3, 4, 5, 6, 7]),
    mem: 2,
    pins: 14,
    nc: const [8, 10, 13],
  ),
  _gates('CD4025', 'SCHS015C', GateKind.nor, _threeC),
  _ic('CD4026', 'SCHS031B', 'decade → 7 seg', '1-CLK 2-INH 15-R 3-DEI', '10-a 12-b 13-c 9-d 11-e 6-f 7-g 4-DEO 5-CO 14-UCS', (v, s) {
    final e = risingEdge(v[0] && !v[1], s);
    if (v[2]) {
      s[1] = 0;
    } else if (e) {
      s[1] = (s[1] + 1) % 10;
    }
    return [for (final x in segments(s[1])) v[3] && x, v[3], s[1] < 5, s[1] != 2];
  }, mem: 2),
  _ic('CD4027', 'SCHS032D', '2 × JK ↑ · R S', '6-1J 5-1K 3-1CLK 4-1R 7-1S ; 10-2J 11-2K 13-2CLK 12-2R 9-2S', '1-1Q 2-/1Q ; 15-2Q 14-/2Q', (v, s) {
    final e = risingEdge(v[2], s), q = s[1] == 1;
    if (v[3] && v[4]) {
      s[1] = 0;
      return [true, true];
    }
    if (v[3] || v[4]) {
      s[1] = v[4] ? 1 : 0;
    } else if (e) {
      s[1] = (v[0] && !q) || (!v[1] && q) ? 1 : 0;
    }
    return [s[1] == 1, s[1] == 0];
  }, mem: 2),
  _ic(
    'CD4028',
    'SCHS033C',
    'BCD → 10',
    '10-A 13-B 12-C 11-D',
    '3-Q0 14-Q1 2-Q2 15-Q3 1-Q4 6-Q5 7-Q6 4-Q7 9-Q8 5-Q9',
    (v, _) => _channels(_n(v, 0, 4), false, 10),
  ),
  _ic('CD4029', 'SCHS034C', '↑↓ · BCD / binary', '15-CLK 1-PE 5-/CI 9-B/D 10-U/D 4-J1 12-J2 13-J3 3-J4', '6-Q1 11-Q2 14-Q3 2-Q4 7-/CO', (v, s) {
    final e = risingEdge(v[0], s), top = v[3] ? 15 : 9;
    if (v[1]) {
      s[1] = _n(v, 5, 4);
    } else if (e && !v[2]) {
      s[1] = v[4] ? (s[1] >= top ? 0 : s[1] + 1) : (s[1] == 0 ? top : s[1] - 1);
    }
    return [..._bits(s[1], 4), !(!v[2] && s[1] == (v[4] ? top : 0))];
  }, mem: 2),
  _ic(
    'CD4040',
    'SCHS030D',
    '12-bit ripple ↓',
    '10-/CLK 11-R',
    '9-Q1 7-Q2 6-Q3 5-Q4 3-Q5 2-Q6 4-Q7 13-Q8 12-Q9 14-Q10 15-Q11 1-Q12',
    _ripple(12, [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12]),
    mem: 2,
  ),
  _ic(
    'CD4043',
    'SCHS041D',
    '4 × RS · EN · Z',
    '4-S1 3-R1 6-S2 7-R2 12-S3 11-R3 14-S4 15-R4 5-EN',
    '2-Q1 9-Q2 10-Q3 1-Q4 Z',
    (v, s) {
      for (var i = 0; i < 4; i++) {
        if (v[2 * i]) {
          s[i] = 1;
        } else if (v[2 * i + 1]) {
          s[i] = 0;
        }
      }
      return _tri(v[8], [for (final x in s) x == 1]);
    },
    mem: 4,
    nc: const [13],
  ),
  _gates('CD4049', 'SCHS046L', GateKind.not, _buffers, pins: 16, vcc: 1, gnd: 8, unused: [13, 16]),
  _gates('CD4050', 'SCHS046L', GateKind.buf, _buffers, pins: 16, vcc: 1, gnd: 8, unused: [13, 16]),
  _ic(
    'CD4051',
    'SCHS047O',
    '8-ch analog mux',
    '11-A 10-B 9-C 6-INH 13-X0 14-X1 15-X2 12-X3 1-X4 5-X5 2-X6 4-X7',
    '3-X Z',
    (v, _) => _tri(!v[3], [v[4 + _n(v, 0, 3)]]),
    vee: 7,
  ),
  _ic('CD4052', 'SCHS047O', '2 × 4-ch analog mux', '10-A 9-B 6-INH 12-X0 14-X1 15-X2 11-X3 1-Y0 5-Y1 2-Y2 4-Y3', '13-X 3-Y Z', (v, _) {
    final n = _n(v, 0, 2);
    return _tri(!v[2], [v[3 + n], v[7 + n]]);
  }, vee: 7),
  _ic(
    'CD4053',
    'SCHS047O',
    '3 × 2-ch analog mux',
    '11-A 10-B 9-C 6-INH 12-ax 13-ay 2-bx 1-by 5-cx 3-cy',
    '14-a 15-b 4-c Z',
    (v, _) => _tri(!v[3], [for (var i = 0; i < 3; i++) v[4 + 2 * i + (v[i] ? 1 : 0)]]),
    vee: 7,
  ),
  _ic('CD4060', 'SCHS049C', '14-bit ripple + osc', '11-φI 12-R', '7-Q4 5-Q5 4-Q6 6-Q7 14-Q8 13-Q9 15-Q10 1-Q12 2-Q13 3-Q14 10-/φO 9-φO', (v, s) {
    final q = _ripple(14, [4, 5, 6, 7, 8, 9, 10, 12, 13, 14])(v, s), n = !v[0] || v[1];
    return [...q, n, !n];
  }, mem: 2),
  _gates('CD4070', 'SCHS055E', GateKind.xor, _cmos),
  _gates('CD4071', 'SCHS056D', GateKind.or, _cmos),
  _gates('CD4072', 'SCHS056D', GateKind.or, _fourC, unused: [6, 8]),
  _gates('CD4073', 'SCHS057C', GateKind.and, _threeC),
  _gates('CD4081', 'SCHS057C', GateKind.and, _cmos),
  _gates('CD4082', 'SCHS057C', GateKind.and, _fourC, unused: [6, 8]),
  _gates('CD4093', 'SCHS115D', GateKind.nand, _cmos, label: '4 × Schmitt NAND2 · 0/1'),
  _ic('CD4094', 'SCHS063B', '8-bit shift + store · Z', '2-D 3-CLK 1-STR 15-OE', '4-Q1 5-Q2 6-Q3 7-Q4 14-Q5 13-Q6 12-Q7 11-Q8 Z 9-QS 10-QS′', (v, s) {
    final clk = v[1], up = risingEdge(clk, s), down = _fall(clk, s, 1);
    if (up) s[2] = (s[2] << 1 | (v[0] ? 1 : 0)) & 255;
    if (v[2]) s[3] = s[2];
    if (down) s[4] = s[2] >> 7;
    return [..._tri(v[3], _bits(s[3], 8)), s[2] > 127, s[4] == 1];
  }, mem: 5),
  _ic('CD4511', 'SCHS072B', 'BCD → 7 seg · latch', '7-A 1-B 2-C 6-D 3-/LT 4-/BL 5-LE', '13-a 12-b 11-c 10-d 9-e 15-f 14-g', (v, s) {
    if (!v[6]) s[0] = _n(v, 0, 4);
    if (!v[4]) return List.filled(7, true);
    return v[5] ? segments(s[0], tail: false) : List.filled(7, false);
  }, mem: 1),
  _ic(
    'CD4518',
    'SCHS076D',
    '2 × decade ↑',
    '1-1CLK 2-1EN 7-1R ; 9-2CLK 10-2EN 15-2R',
    '3-1Q1 4-1Q2 5-1Q3 6-1Q4 ; 11-2Q1 12-2Q2 13-2Q3 14-2Q4',
    _dualUp(10),
    mem: 3,
  ),
  _ic(
    'CD4520',
    'SCHS076D',
    '2 × 4-bit ↑',
    '1-1CLK 2-1EN 7-1R ; 9-2CLK 10-2EN 15-2R',
    '3-1Q1 4-1Q2 5-1Q3 6-1Q4 ; 11-2Q1 12-2Q2 13-2Q3 14-2Q4',
    _dualUp(16),
    mem: 3,
  ),
  _ic('CD4543', 'SCHS086D', 'BCD → 7 seg · LCD', '5-A 3-B 2-C 4-D 1-LD 7-BL 6-PH', '9-a 10-b 11-c 12-d 13-e 15-f 14-g', (v, s) {
    if (v[4]) s[0] = _n(v, 0, 4);
    return [for (final x in segments(s[0])) (x && !v[5]) != v[6]];
  }, mem: 1),
];
