import 'package:flutter_test/flutter_test.dart';
import 'package:physilab/digital/packages.dart';
import 'package:physilab/digital/board.dart';

void main() {
  test('DIP · all teaching pin assignments are distinct and complete', () {
    for (final p in packages.where((p) => p.pins > 0)) {
      final c = p.build();
      final pins = [
        p.supply,
        p.ground,
        ?p.vee,
        ...p.unused,
        // Имената без номер (напр. Z) са показания на модела, не изводи.
        for (final pin in [...c.inputs, ...c.outputs].where((n) => RegExp(r'^\d+-').hasMatch(n))) int.parse(pin.split('-').first),
      ]..sort();
      expect(pins, List.generate(p.pins, (i) => i + 1), reason: p.id);
      // Без достъпен паспорт на TI: изводите са от друг източник (вж. страницата на корпуса).
      if (!const ['74HC160', '74HC189'].contains(p.id)) expect(p.doc, matches(RegExp(r'^(SC[LH]S\d{3}[A-Z]|SDLS\d{3})$')), reason: p.id);
      expect(Module.all.containsKey('ic.${p.id}'), isTrue);
    }
  });
  const gates = {
    '74HC00': 'nand',
    '74HC02': 'nor',
    '74HC04': 'not',
    '74HC08': 'and',
    '74HC10': 'nand',
    '74HC14': 'not',
    '74HC20': 'nand',
    '74HC30': 'nand',
    '74HC32': 'or',
    '74HC86': 'xor',
    '74HCT32': 'or',
    'CD4001': 'nor',
    'CD4011': 'nand',
    'CD4069': 'not',
  };
  for (final p in packages.where((p) => gates.containsKey(p.id))) {
    test('${p.id} · complete channel truth tables and isolation', () {
      final c = p.build();
      for (final g in c.gates) {
        for (var mask = 0; mask < 1 << g.ins.length; mask++) {
          c.apply({for (final s in c.inputs) s: false, for (final (i, n) in g.ins.indexed) n: mask & (1 << i) != 0});
          final expected = switch (gates[p.id]) {
            'nand' => mask != (1 << g.ins.length) - 1,
            'and' => mask == (1 << g.ins.length) - 1,
            'xor' => mask == 1 || mask == 2,
            'or' => mask != 0,
            _ => mask == 0,
          };
          expect(c[g.outs.single], expected, reason: '${g.id} / $mask');
          for (final q in c.gates.where((q) => q != g)) {
            expect(c[q.outs.single], ['nand', 'nor', 'not'].contains(gates[p.id]));
          }
        }
      }
    });
  }
  test('74HC42 · invalid BCD never asserts an output', () {
    final c = packages.singleWhere((p) => p.id == '74HC42').build();
    for (var i = 0; i < 16; i++) {
      c.apply({for (final (j, pin) in c.inputs.indexed) pin: i & (1 << j) != 0});
      expect(c.number(c.outputs), i < 10 ? 1023 - (1 << i) : 1023);
    }
  });
  test('CD4017 · full sequence, carry, inhibit, falling enable, reset', () {
    final c = packages.singleWhere((p) => p.id == 'CD4017').build();
    for (var n = 1; n <= 23; n++) {
      c.apply({'14-CLK': true});
      expect(c.number(c.outputs.take(10).toList()), 1 << (n % 10));
      expect(c['12-CO'], n % 10 < 5);
      c.apply({'14-CLK': false});
    }
    c.apply({'13-INH': true});
    c.apply({'14-CLK': true});
    expect(c['7-Q3'], isTrue);
    c.apply({'13-INH': false});
    expect(c['10-Q4'], isTrue);
    c.apply({'15-RST': true});
    expect(c['3-Q0'], isTrue);
  });
  for (final id in ['74HC74', 'CD4013', '74HC107']) {
    test('$id · clock polarity, asynchronous reset, two independent channels', () {
      final c = packages.singleWhere((p) => p.id == id).build();
      final jk = id == '74HC107', reset = id == 'CD4013';
      for (final g in c.gates) {
        final clk = g.ins[jk ? 2 : 1], r = g.ins[jk ? 3 : 2], q = g.outs.first;
        c.apply({r: reset, if (!jk) g.ins[3]: !reset, clk: jk});
        expect(c[q], isFalse);
        c.apply({r: !reset, g.ins.first: true});
        expect(c[q], isFalse);
        c.apply({clk: !jk});
        expect(c[q], isTrue);
        expect(c[g.outs.last], isFalse);
        if (jk) {
          c.apply({clk: true, g.ins[1]: true});
          c.apply({clk: false});
          expect(c[q], isFalse);
        } else {
          c.apply({g.ins.first: false});
          expect(c[q], isTrue);
        }
        c.apply({r: reset});
        expect(c[q], isFalse);
      }
    });
  }
  test('74HC75 · transparent, hold, complementary outputs, independent enables', () {
    final c = packages.singleWhere((p) => p.id == '74HC75').build();
    final want = [false, false, false, false];
    // Every input combination in a Gray-like and a descending order.
    for (final k in [for (var i = 0; i < 64; i++) i ^ (i >> 1), for (var i = 63; i >= 0; i--) i]) {
      final d = [for (var i = 0; i < 4; i++) k & (1 << i) != 0], e = [k & 16 != 0, k & 32 != 0];
      c.apply({'2-1D0': d[0], '3-1D1': d[1], '6-2D0': d[2], '7-2D1': d[3], '13-1E': e[0], '4-2E': e[1]});
      for (var i = 0; i < 4; i++) {
        if (e[i ~/ 2]) want[i] = d[i];
      }
      expect(
        [
          for (final p in ['16-1Q0', '15-1Q1', '10-2Q0', '9-2Q1']) c[p],
        ],
        want,
        reason: '$k',
      );
      expect(
        [
          for (final p in ['1-/1Q0', '14-/1Q1', '11-/2Q0', '8-/2Q1']) !c[p],
        ],
        want,
        reason: '$k',
      );
    }
  });
  test('Two latch groups update independently', () {
    final c = packages.singleWhere((p) => p.id == 'Latch 2×2').build();
    c.apply({'D0': true, 'D2': true, 'G01': true});
    expect(c.number(c.outputs), 1);
    c.apply({'D0': false, 'G01': false, 'G23': true});
    expect(c.number(c.outputs), 5);
  });
  test('Bus · both floating, one active, agreement or conflict', () {
    final c = sharedBus();
    for (var i = 0; i < 16; i++) {
      c.apply({for (final (j, pin) in c.inputs.indexed) pin: i & (1 << j) != 0});
      final active = <int>{if (i & 2 != 0) i & 1, if (i & 8 != 0) (i >> 2) & 1};
      expect(c['Z'], active.isEmpty);
      expect(c['X'], active.length > 1);
      expect(c['VALID'], active.length == 1);
      if (active.length == 1) expect(c['DATA'], active.single != 0);
    }
  });
}
