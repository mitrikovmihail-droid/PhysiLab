import 'logic.dart';

part 'packages31.dart';

/// Функционални модели на логически корпуси. Номерата на изводите и
/// таблиците на действие са сверени с посочения документ на Texas Instruments.
/// Logic nets operate on bits. Board power is implicit, not an analogue pin.
class LogicPackage {
  const LogicPackage(this.id, this.function, this.build, {this.doc = '', this.pins = 14, this.vcc, this.gnd, this.vee, this.unused = const []});
  final String id, function;

  /// Номер и редакция на документа на производителя.
  final String doc;
  final int pins;

  /// Захранващи изводи, когато не са последният и средният.
  final int? vcc, gnd;

  /// Отделно отрицателно захранване за аналоговите ключове.
  final int? vee;
  int get supply => vcc ?? pins;
  int get ground => gnd ?? pins ~/ 2;
  final List<int> unused;
  final LogicCircuit Function() build;

  String get power =>
      pins == 0 ? '' : 'V+ $supply · GND $ground${vee == null ? '' : ' · VEE $vee'}${unused.isEmpty ? '' : ' · NC ${unused.join(', ')}'}';
  String get family => id.startsWith('CD')
      ? 'CMOS'
      : id.contains('HCT')
      ? 'HCT'
      : id.startsWith('74LS')
      ? 'LS'
      : id.startsWith('74HC')
      ? 'HC'
      : id.startsWith('74')
      ? 'TTL'
      : '';
}

typedef _Port = (List<int>, int);

LogicPackage _gates(
  String id,
  String doc,
  GateKind kind,
  List<_Port> groups, {
  List<int> unused = const [],
  String? label,
  int pins = 14,
  int? vcc,
  int? gnd,
}) {
  final count = groups.first.$1.length;
  final f = label ?? '${groups.length} × ${kind.name.toUpperCase()}${count == 1 ? '' : count}';
  return LogicPackage(
    id,
    f,
    () {
      final ins = <String>[], outs = <String>[], gates = <LGate>[];
      for (final (index, (input, y)) in groups.indexed) {
        final pins = [for (final (i, n) in input.indexed) '$n-${"ABCDEFGH"[i]}${index + 1}'];
        final out = '$y-Y${index + 1}';
        ins.addAll(pins);
        outs.add(out);
        gates.add(LGate('${index + 1}', kind, pins, [out], 1, index.toDouble()));
      }
      return LogicCircuit(ins, gates, outs);
    },
    doc: doc,
    unused: unused,
    pins: pins,
    vcc: vcc,
    gnd: gnd,
  );
}

const _quad = [
  ([1, 2], 3),
  ([4, 5], 6),
  ([9, 10], 8),
  ([12, 13], 11),
];
const _hex = [
  ([1], 2),
  ([3], 4),
  ([5], 6),
  ([9], 8),
  ([11], 10),
  ([13], 12),
];
const _cmos = [
  ([1, 2], 3),
  ([5, 6], 4),
  ([8, 9], 10),
  ([12, 13], 11),
];

LogicCircuit _block(List<String> ins, List<String> outs, GateFn f, {int memory = 0}) =>
    LogicCircuit(ins, [LGate('core', GateKind.block, ins, outs, 1, 1, fn: f, stateSize: memory)], outs);

LogicCircuit _decoder() => _block(['15-A', '14-B', '13-C', '12-D'], [for (var i = 0; i < 10; i++) '${i < 7 ? i + 1 : i + 2}-/Y$i'], (v, _) {
  var code = 0;
  for (var i = 0; i < 4; i++) {
    if (v[i]) code |= 1 << i;
  }
  return [for (var i = 0; i < 10; i++) code != i];
});

LogicCircuit _decade() => _block(
  ['14-CLK', '13-INH', '15-RST'],
  [
    for (final (i, p) in [3, 2, 4, 7, 10, 1, 5, 6, 9, 11].indexed) '$p-Q$i',
    '12-CO',
  ],
  (v, s) {
    final rise = risingEdge(v[0], s);
    final enableFall = !v[1] && s[1] != 0;
    s[1] = v[1] ? 1 : 0;
    if (v[2]) {
      s[2] = 0;
    } else if ((rise && !v[1]) || (v[0] && enableFall)) {
      s[2] = (s[2] + 1) % 10;
    }
    return [for (var i = 0; i < 10; i++) s[2] == i, s[2] < 5];
  },
  memory: 3,
);

LogicCircuit _dual({bool cmos = false, bool jk = false}) {
  final inputs = jk
      ? [
          ['1-J1', '4-K1', '12-C1', '13-/R1'],
          ['8-J2', '11-K2', '9-C2', '10-/R2'],
        ]
      : cmos
      ? [
          ['5-D1', '3-C1', '4-R1', '6-S1'],
          ['9-D2', '11-C2', '10-R2', '8-S2'],
        ]
      : [
          ['2-D1', '3-C1', '1-/R1', '4-/S1'],
          ['12-D2', '11-C2', '13-/R2', '10-/S2'],
        ];
  final outputs = jk
      ? [
          ['3-Q1', '2-/Q1'],
          ['5-Q2', '6-/Q2'],
        ]
      : cmos
      ? [
          ['1-Q1', '2-/Q1'],
          ['13-Q2', '12-/Q2'],
        ]
      : [
          ['5-Q1', '6-/Q1'],
          ['9-Q2', '8-/Q2'],
        ];
  final gates = <LGate>[];
  for (var i = 0; i < 2; i++) {
    gates.add(
      LGate(
        'FF$i',
        GateKind.block,
        inputs[i],
        outputs[i],
        1,
        5.0 * i,
        stateSize: 2,
        fn: (v, s) {
          final clk = v[jk ? 2 : 1], edge = jk ? (!clk && s[0] == 1) : (clk && s[0] == 0);
          s[0] = clk ? 1 : 0;
          final reset = jk ? !v[3] : v[2] == cmos, set = !jk && v[3] == cmos;
          if (reset && set) {
            s[1] = 0;
            return [true, true];
          }
          if (reset || set) {
            s[1] = set ? 1 : 0;
          } else if (edge) {
            final q = s[1] != 0;
            s[1] = (jk ? ((v[0] && !q) || (!v[1] && q)) : v[0]) ? 1 : 0;
          }
          return [s[1] == 1, s[1] == 0];
        },
      ),
    );
  }
  return LogicCircuit(inputs.expand((e) => e).toList(), gates, outputs.expand((e) => e).toList());
}

LogicCircuit _latch() => _block(['D0', 'D1', 'D2', 'D3', 'G01', 'G23'], ['Q0', 'Q1', 'Q2', 'Q3'], (v, s) {
  for (var i = 0; i < 4; i++) {
    if (v[4 + i ~/ 2]) s[i] = v[i] ? 1 : 0;
  }
  return [for (final x in s) x != 0];
}, memory: 4);

/// CD74HC75: две двойки прозрачни ключалки; E = 1 пропуска, E = 0 пази.
LogicCircuit _bistable() {
  final gates = <LGate>[];
  const groups = [
    (['2-1D0', '3-1D1', '13-1E'], ['16-1Q0', '1-/1Q0', '15-1Q1', '14-/1Q1']),
    (['6-2D0', '7-2D1', '4-2E'], ['10-2Q0', '11-/2Q0', '9-2Q1', '8-/2Q1']),
  ];
  for (final (i, (ins, outs)) in groups.indexed) {
    gates.add(
      LGate(
        'L$i',
        GateKind.block,
        ins,
        outs,
        1,
        5.0 * i,
        stateSize: 2,
        fn: (v, s) {
          for (var k = 0; k < 2 && v[2]; k++) {
            s[k] = v[k] ? 1 : 0;
          }
          return [
            for (final x in s) ...[x != 0, x == 0],
          ];
        },
      ),
    );
  }
  return LogicCircuit([for (final g in groups) ...g.$1], gates, [for (final g in groups) ...g.$2]);
}

final packages = <LogicPackage>[
  _gates('74HC00', 'SCLS181H', GateKind.nand, _quad),
  _gates('74HC02', 'SCLS076G', GateKind.nor, [
    ([2, 3], 1),
    ([5, 6], 4),
    ([8, 9], 10),
    ([11, 12], 13),
  ]),
  _gates('74HC04', 'SCLS078H', GateKind.not, _hex),
  _gates('74HC08', 'SCLS081J', GateKind.and, _quad),
  _gates('74HC10', 'SCLS083E', GateKind.nand, [
    ([1, 2, 13], 12),
    ([3, 4, 5], 6),
    ([9, 10, 11], 8),
  ]),
  _gates('74HC14', 'SCLS085L', GateKind.not, _hex, label: '6 × Schmitt NOT · 0/1'),
  _gates(
    '74HC20',
    'SCLS086G',
    GateKind.nand,
    [
      ([1, 2, 4, 5], 6),
      ([9, 10, 12, 13], 8),
    ],
    unused: [3, 11],
  ),
  _gates(
    '74HC30',
    'SCHS121E',
    GateKind.nand,
    [
      ([1, 2, 3, 4, 5, 6, 11, 12], 8),
    ],
    unused: [9, 10, 13],
  ),
  _gates('74HC32', 'SCLS200F', GateKind.or, _quad),
  const LogicPackage('74HC42', 'BCD → 10 · /Y', _decoder, pins: 16, doc: 'SCHS133C'),
  LogicPackage('74HC74', '2 × D ↑ · /S /R', () => _dual(), doc: 'SCLS094F'),
  _gates('74HC86', 'SCLS100F', GateKind.xor, _quad),
  LogicPackage('74HC107', '2 × JK ↓ · /R', () => _dual(jk: true), doc: 'SCHS139D'),
  _gates('74HCT32', 'SCLS064G', GateKind.or, _quad),
  _gates('CD4001', 'SCHS015C', GateKind.nor, _cmos),
  _gates('CD4011', 'SCHS021D', GateKind.nand, _cmos),
  LogicPackage('CD4013', '2 × D ↑ · S R', () => _dual(cmos: true), doc: 'SCHS023E'),
  _gates('CD4069', 'SCHS054E', GateKind.not, _hex),
  const LogicPackage('CD4017', 'CLK ↑ · 0…9 · CO', _decade, pins: 16, doc: 'SCHS027C'),
  const LogicPackage('74HC75', '2 × 2 D latch · E', _bistable, doc: 'SCHS135F', pins: 16, vcc: 5, gnd: 12),
  const LogicPackage('Latch 2×2', 'G01 · G23', _latch, pins: 0),
  ...packages31,
];

/// Resolve two push-pull tri-state drivers explicitly. DATA is meaningful
/// only when VALID is set. Contention has no fabricated binary level.
LogicCircuit sharedBus() => _block(['A', 'OE1', 'B', 'OE2'], ['DATA', 'VALID', 'Z', 'X'], (v, _) {
  final z = !v[1] && !v[3];
  final x = v[1] && v[3] && v[0] != v[2];
  final valid = !z && !x;
  return [valid && (v[1] ? v[0] : v[2]), valid, z, x];
});
