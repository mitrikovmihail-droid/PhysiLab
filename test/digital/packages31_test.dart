import 'package:flutter_test/flutter_test.dart';
import 'package:physilab/catalog/v31_ics.dart';
import 'package:physilab/digital/logic.dart';
import 'package:physilab/digital/packages.dart';

/// Корпус, управляван по имената на изводите от паспорта.
class Rig {
  Rig(String id) : c = packages.singleWhere((p) => p.id == id).build();
  final LogicCircuit c;

  void go(String script) => icScript(c.inputs, script).forEach(c.apply);

  bool q(String name) => c[c.outputs.singleWhere((o) => o == name || o.replaceFirst(RegExp(r'^\d+-'), '') == name)];

  /// Число от изброените изходи; първият е младшият бит.
  int n(String names) => [for (final (i, x) in names.split(' ').indexed) q(x) ? 1 << i : 0].fold(0, (a, b) => a + b);

  /// Числа след всяка от стъпките.
  List<int> run(String out, List<String> steps) => [
    for (final s in steps)
      () {
        go(s);
        return n(out);
      }(),
  ];
}

const seven = 'a b c d e f g';
String bus(String p, int from, int to) => [for (var i = from; i <= to; i++) '$p$i'].join(' ');

void main() {
  test('SN74LS47: TI SDLS111 p. 3 full input/control truth table', () {
    final r = Rig('74LS47');
    const on = [0x3f, 0x06, 0x5b, 0x4f, 0x66, 0x6d, 0x7c, 0x07, 0x7f, 0x67, 0x58, 0x4c, 0x62, 0x69, 0x78, 0x00];
    for (var d = 0; d < 16; d++) {
      for (var lt = 0; lt < 2; lt++) {
        for (var rbi = 0; rbi < 2; rbi++) {
          for (var bi = 0; bi < 2; bi++) {
            r.go('A=${d & 1} B=${d >> 1 & 1} C=${d >> 2 & 1} D=${d >> 3 & 1} /LT=$lt /RBI=$rbi /BI=$bi');
            final blank = bi == 0 || (lt == 1 && rbi == 0 && d == 0);
            expect(r.n('/a /b /c /d /e /f /g'), blank ? 127 : (lt == 0 ? 0 : 127 ^ on[d]));
            expect(r.q('RBO'), !blank);
          }
        }
      }
    }
  });

  test('SN74HC189: write and deselected outputs are Z, deselected write does not mutate RAM', () {
    final r = Rig('74HC189')..go('/CS=0 /WE=1 A:3 D:6');
    r.go('/WE=0');
    expect(r.q('Z'), isTrue);
    r.go('/WE=1');
    expect(r.q('Z'), isFalse);
    expect(r.n('/Q1 /Q2 /Q3 /Q4'), 9);
    r.go('/CS=1 /WE=0 D:10');
    expect(r.q('Z'), isTrue);
    r.go('/WE=1 /CS=0');
    expect(r.q('Z'), isFalse);
    expect(r.n('/Q1 /Q2 /Q3 /Q4'), 9);
  });

  test('package family labels separate HC, HCT, LS and standard TTL', () {
    String family(String id) => packages.singleWhere((p) => p.id == id).family;
    expect(family('74HC160'), 'HC');
    expect(family('74HCT32'), 'HCT');
    expect(family('74LS47'), 'LS');
    expect(LogicPackage('74121', 'TTL monostable', packages.first.build).family, 'TTL');
  });

  test('нови прости елементи: пълни таблици и независими канали', () {
    const kinds = {
      '74HC03': ('nand', 2, 4),
      '74HC05': ('not', 1, 6),
      '74HC11': ('and', 3, 3),
      '74HC21': ('and', 4, 2),
      '74HC27': ('nor', 3, 3), //
      '74HC132': ('nand', 2, 4),
      'CD4002': ('nor', 4, 2),
      'CD4012': ('nand', 4, 2),
      'CD4023': ('nand', 3, 3),
      'CD4025': ('nor', 3, 3),
      'CD4049': ('not', 1, 6),
      'CD4050': ('and', 1, 6),
      'CD4070': ('xor', 2, 4),
      'CD4071': ('or', 2, 4),
      'CD4072': ('or', 4, 2),
      'CD4073': ('and', 3, 3),
      'CD4081': ('and', 2, 4),
      'CD4082': ('and', 4, 2),
      'CD4093': ('nand', 2, 4),
    };
    kinds.forEach((id, k) {
      final (kind, ins, count) = k;
      final c = packages.singleWhere((p) => p.id == id).build();
      expect(c.gates.length, count, reason: id);
      for (final g in c.gates) {
        expect(g.ins.length, ins, reason: id);
        for (var m = 0; m < 1 << ins; m++) {
          c.apply({for (final i in c.inputs) i: false, for (final (i, n) in g.ins.indexed) n: m >> i & 1 == 1});
          final ones = m.toRadixString(2).split('').where((e) => e == '1').length;
          final want = switch (kind) {
            'and' => ones == ins,
            'nand' => ones < ins,
            'or' => ones > 0,
            'xor' => ones == 1,
            _ => ones == 0,
          };
          expect(c[g.outs.single], want, reason: '$id ${g.id} $m');
        }
      }
    });
  });

  test('дешифратори за индикатор', () {
    // Сегменти, които светят, записани с букви – независимо от модела.
    const digits = ['abcdef', 'bc', 'abged', 'abgcd', 'fgbc', 'afgcd', 'fgcde', 'abc', 'abcdefg', 'abcfg'];
    String lit(Rig r, String names, bool on) => [
      for (final (i, s) in names.split(' ').indexed)
        if (r.q(s) == on) 'abcdefg'[i],
    ].join();
    String sorted(String s) => (s.split('')..sort()).join();
    void set(Rig r, int d) => r.go('A=${d & 1} B=${d >> 1 & 1} C=${d >> 2 & 1} D=${d >> 3 & 1}');
    final ls = Rig('74LS47')..go('/LT=1 /RBI=1 /BI=1'), cc = Rig('CD4511')..go('/LT=1 /BL=1'), lcd = Rig('CD4543')..go('LD=1');
    for (var d = 0; d < 10; d++) {
      for (final r in [ls, cc, lcd]) {
        set(r, d);
      }
      expect(lit(ls, '/a /b /c /d /e /f /g', false), sorted(digits[d]), reason: '7447 $d');
      expect(lit(cc, seven, true), sorted(digits[d]), reason: '4511 $d');
      final tail = d == 6 ? 'acdefg' : (d == 9 ? 'abcdfg' : sorted(digits[d]));
      expect(lit(lcd, seven, true), tail, reason: '4543 $d');
      lcd.go('PH=1');
      expect(lit(lcd, seven, false), tail, reason: '4543 с обърната фаза $d');
      lcd.go('PH=0');
    }
    for (var d = 10; d < 16; d++) {
      set(cc, d);
      expect(cc.n(seven), 0);
    }
    set(cc, 5);
    cc.go('LE=1');
    set(cc, 8);
    expect(lit(cc, seven, true), sorted(digits[5]));
    cc.go('/BL=0');
    expect(cc.n(seven), 0);
    cc.go('/LT=0');
    expect(cc.n(seven), 127, reason: 'проверката на лампите е с предимство');
    // Гасене на водещи нули.
    set(ls, 0);
    ls.go('/RBI=0');
    expect((lit(ls, '/a /b /c /d /e /f /g', false), ls.q('RBO')), ('', false));
    set(ls, 1);
    expect((lit(ls, '/a /b /c /d /e /f /g', false), ls.q('RBO')), ('bc', true));
  });

  test('избирателни схеми', () {
    final d = Rig('74HC138')..go('E3=1'), e = Rig('74HC139'), f = Rig('CD4028');
    for (var i = 0; i < 16; i++) {
      d.go('A:${i & 7}');
      expect(d.n(bus('/Y', 0, 7)), 255 - (1 << (i & 7)));
      e.go('1A:${i & 3} 2A:${i >> 2}');
      expect((e.n('/1Y0 /1Y1 /1Y2 /1Y3'), e.n('/2Y0 /2Y1 /2Y2 /2Y3')), (15 - (1 << (i & 3)), 15 - (1 << (i >> 2))));
      f.go('A=${i & 1} B=${i >> 1 & 1} C=${i >> 2 & 1} D=${i >> 3 & 1}');
      expect(f.n(bus('Q', 0, 9)), i < 10 ? 1 << i : 0);
    }
    for (final off in ['/E1=1', '/E1=0 /E2=1', '/E2=0 E3=0']) {
      d.go(off);
      expect(d.n(bus('/Y', 0, 7)), 255);
    }
    final m = Rig('74HC151'), w = Rig('74HC153'), x = Rig('CD4051'), y = Rig('CD4052');
    for (var i = 0; i < 8; i++) {
      m.go('I:${1 << i}');
      x.go('X:${1 << i} A=${i & 1} B=${i >> 1 & 1} C=${i >> 2 & 1}');
      expect(x.q('X'), isTrue);
      for (var s = 0; s < 8; s++) {
        m.go('S:$s');
        expect((m.q('Y'), m.q('/Y')), (s == i, s != i));
      }
      w.go('1I:${1 << (i & 3)} 2I:${15 - (1 << (i & 3))} S:${i & 3}');
      expect((w.q('1Y'), w.q('2Y')), (true, false));
      y.go('X:${1 << (i & 3)} Y:${15 - (1 << (i & 3))} A=${i & 1} B=${i >> 1 & 1}');
      expect((y.q('X'), y.q('Y'), y.q('Z')), (true, false, false));
    }
    x.go('INH=1');
    expect((x.q('X'), x.q('Z')), (false, true));
    final t = Rig('CD4053')..go('ay=1 bx=1 cy=1 A=1 C=1');
    expect(t.n('a b c'), 7);
    t.go('A=0 B=1 C=0');
    expect(t.n('a b c'), 0);
    for (final (id, z) in [('74HC157', false), ('74HC257', true)]) {
      final r = Rig(id)..go('1I0=1 2I1=1 3I0=1 4I1=1');
      expect(r.run('1Y 2Y 3Y 4Y', ['S=0', 'S=1', z ? '/OE=1' : '/E=1']), [5, 10, 0], reason: id);
      if (z) expect(r.q('Z'), isTrue);
    }
  });

  test('приоритетни шифратори', () {
    final r = Rig('74HC147'), s = Rig('74HC148');
    for (var m = 0; m < 512; m++) {
      r.go('/I:${511 - m}');
      expect(15 - r.n('/Y0 /Y1 /Y2 /Y3'), m.bitLength, reason: '$m');
      final k = m & 255;
      s.go('/I:${255 - k} /EI=0');
      expect((7 - s.n('/A0 /A1 /A2'), s.q('/GS'), s.q('/EO')), k == 0 ? (0, true, false) : (k.bitLength - 1, false, true));
    }
    s.go('/EI=1');
    expect(s.n('/A0 /A1 /A2 /GS /EO'), 31);
  });

  test('аритметика: сравнение, събиране и АЛУ', () {
    final c = Rig('74HC85'), a = Rig('74HC283'), u = Rig('74HC181');
    const logic = <int Function(int, int)>[_na, _nor, _nab, _zero, _nand, _nb, _xor, _anb, _nao, _xnor, _b, _and, _one, _onb, _or, _a];
    final sums = <int Function(int, int)>[
      (a, b) => a,
      (a, b) => a | b,
      (a, b) => a | 15 - b,
      (a, b) => -1,
      (a, b) => a + (a & 15 - b),
      (a, b) => (a | b) + (a & 15 - b), //
      (a, b) => a - b - 1,
      (a, b) => (a & 15 - b) - 1,
      (a, b) => a + (a & b),
      (a, b) => a + b,
      (a, b) => (a | 15 - b) + (a & b),
      (a, b) => (a & b) - 1,
      (a, b) => a + a,
      (a, b) => (a | b) + a,
      (a, b) => (a | 15 - b) + a,
      (a, b) => a - 1,
    ];
    for (var x = 0; x < 16; x++) {
      for (var y = 0; y < 16; y++) {
        c.go('A:$x B:$y I(A<B)=0 I(A=B)=1 I(A>B)=0');
        expect(c.n('A<B A=B A>B'), x < y ? 1 : (x == y ? 2 : 4));
        if (x == y) {
          expect(c.run('A<B A=B A>B', ['I(A=B)=0 I(A<B)=1', 'I(A<B)=0 I(A>B)=1']), [1, 4]);
        }
        for (final k in [0, 1]) {
          a.go('A:$x B:$y C0=$k');
          expect(a.n('S1 S2 S3 S4 C4'), x + y + k);
        }
        for (var s = 0; s < 16; s++) {
          u.go('A:$x B:$y S:$s M=1 /Cn=1');
          expect(u.n('F0 F1 F2 F3'), logic[s](x, y) & 15, reason: 'логика S=$s A=$x B=$y');
          int? group;
          for (final k in [0, 1]) {
            u.go('M=0 /Cn=${1 - k}');
            final want = sums[s](x, y) + k, f = u.n('F0 F1 F2 F3');
            expect(f, want & 15, reason: 'аритметика S=$s A=$x B=$y C=$k');
            expect(u.q('A=B'), f == 15);
            // Изваждането е събиране на допълнението: заем = няма пренос.
            final carry = want < 0 ? false : (const [3, 6, 7, 11, 15].contains(s) ? true : want > 15);
            expect(u.q('/Cn+4'), !carry, reason: 'пренос S=$s A=$x B=$y C=$k');
            // Груповите сигнали не зависят от входния пренос и го предсказват.
            expect(group ??= u.n('X Y'), u.n('X Y'));
            expect(u.q('/Cn+4'), !u.q('Y') || (!u.q('X') && k == 0));
          }
        }
      }
    }
  });

  test('буфери и трето състояние', () {
    final r = Rig('74HC125')..go('1A=1 2A=1 /2OE=1');
    expect((r.n('1Y 2Y'), r.n('1Z 2Z 3Z 4Z')), (1, 2));
    for (final (id, inv) in [('74HC240', 15), ('74HC244', 0)]) {
      final b = Rig(id);
      for (var i = 0; i < 16; i++) {
        b.go('1A:$i 2A:${15 - i}');
        expect((b.n('1Y1 1Y2 1Y3 1Y4'), b.n('2Y1 2Y2 2Y3 2Y4')), (i ^ inv, 15 - i ^ inv), reason: id);
      }
      b.go('/1OE=1');
      expect((b.n('1Y1 1Y2 1Y3 1Y4'), b.n('1Z 2Z')), (0, 1));
    }
    final t = Rig('74HC245');
    expect(t.run(bus('Y', 1, 8), ['DIR=1 A:201 B:92', 'DIR=0', '/OE=1']), [201, 92, 0]);
    for (final id in ['CD4016', 'CD4066']) {
      expect(Rig(id).run('1B 1Z', ['1A=1', '1C=1', '1A=0', '1C=0']), [2, 1, 0, 2], reason: id);
    }
  });

  test('защелки и регистри: ниво срещу фронт', () {
    final q = bus('Q', 0, 7);
    for (final id in ['74HC373', '74HC573']) {
      final r = Rig(id);
      expect(r.run(q, ['D:85', 'LE=1', 'D:240', 'LE=0', 'D:15', '/OE=1', '/OE=0']), [0, 85, 240, 240, 240, 0, 240], reason: id);
    }
    for (final id in ['74HC374', '74HC574']) {
      final r = Rig(id);
      expect(r.run(q, ['D:85', 'CLK=1', 'D:240', 'CLK=0', 'CLK=1', '/OE=1', 'CLK=0 D:15; CLK^', '/OE=0']), [
        0,
        85,
        85,
        85,
        240,
        0,
        0,
        15,
      ], reason: id);
    }
    expect(Rig('74HC273').run(q, ['/MR=1 D:170 CLK^', 'D:15', 'CLK=1', '/MR=0', '/MR=1']), [170, 170, 15, 0, 0]);
    expect(Rig('74HC174').run(bus('Q', 0, 5), ['/MR=1 D:41 CLK^', 'D:22', 'CLKv', '/MR=0']), [41, 41, 22, 0]);
    expect(Rig('74HC173').run('Q0 Q1 Q2 Q3 Z', ['D:11 CLK^', '/E1=1 D:4 CLK^', '/OE2=1', '/OE2=0 /E1=0 CLK^', 'MR=1']), [11, 11, 16, 4, 0]);
    expect(Rig('74HC259').run(q, ['/LE=1 /MR=1 D=1 A:2', '/LE=0', '/LE=1 A:5', '/LE=0', '/LE=1 A:2 D=0', '/LE=0', '/LE=1 /MR=0']), [
      0,
      4,
      4,
      36,
      36,
      32,
      0,
    ]);
    final rs = Rig('CD4043')..go('EN=1');
    expect(rs.run('Q1 Q2 Q3 Q4 Z', ['S1=1', 'S1=0', 'S2=1 R2=1', 'S2=0', 'R1=1', 'EN=0']), [1, 1, 3, 1, 0, 16]);
    final ram = Rig('74HC189')..go('/WE=1');
    for (var i = 0; i < 16; i++) {
      ram.go('A:$i D:${i * 7 & 15}; /WE=0; /WE=1');
    }
    for (var i = 0; i < 16; i++) {
      ram.go('A:$i D:0');
      expect(15 - ram.n('/Q1 /Q2 /Q3 /Q4'), i * 7 & 15);
    }
    ram.go('/CS=1');
    expect(ram.n('/Q1 /Q2 /Q3 /Q4 Z'), 16);
  });

  test('JK тригери и фронтове', () {
    final a = Rig('74HC73')..go('/1R=1 1CLK=1 1J=1 1K=1');
    expect(a.run('1Q /1Q', ['1CLK=0', '1CLK=1', '1CLK=0', '1K=0 1CLK^', '1CLK^', '/1R=0']), [1, 1, 2, 1, 1, 2]);
    final b = Rig('CD4027')..go('1J=1 1K=1');
    expect(b.run('1Q /1Q', ['1CLK=1', '1CLK=0', '1CLK=1', '1S=1', '1R=1', '1S=0']), [1, 1, 2, 1, 3, 2]);
  });

  test('74HC160: всички преходи след паралелно зареждане на 4 бита', () {
    // Nexperia 74HC160, Rev. 4, стр. 4, фиг. 6.
    const next = [1, 2, 3, 4, 5, 6, 7, 8, 9, 0, 9, 4, 9, 0, 9, 0];
    for (var n = 0; n < 16; n++) {
      final r = Rig('74HC160')..go('/MR=1 /LOAD=0 ENP=1 ENT=1 D:$n CLK^');
      expect(r.n('Q0 Q1 Q2 Q3'), n);
      r.go('/LOAD=1 CLK^');
      expect(r.n('Q0 Q1 Q2 Q3'), next[n], reason: 'начално състояние $n');
      expect(r.q('RCO'), next[n] == 9);
    }
  });

  test('броячи', () {
    for (final (id, mod, clr) in [('74HC160', 10, '/MR'), ('74HC161', 16, '/MR'), ('74HC163', 16, '/SR')]) {
      final r = Rig(id)..go('$clr=1 /LOAD=1 ENP=1 ENT=1');
      for (var i = 1; i <= 2 * mod + 3; i++) {
        r.go('CLK^');
        expect((r.n('Q0 Q1 Q2 Q3'), r.q('RCO')), (i % mod, i % mod == mod - 1), reason: '$id $i');
      }
      expect(r.run('Q0 Q1 Q2 Q3', ['/LOAD=0 D:9', 'CLK^', '/LOAD=1 ENP=0 CLK^', 'ENT=0', '$clr=0']), [
        3,
        9,
        9,
        9,
        id == '74HC163' ? 9 : 0,
      ], reason: id);
      r.go('CLK^');
      expect(r.n('Q0 Q1 Q2 Q3'), 0);
    }
    for (final (id, bits, out) in [
      ('CD4020', 14, [1, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14]),
      ('CD4024', 7, [1, 2, 3, 4, 5, 6, 7]),
      ('CD4040', 12, [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12]),
      ('CD4060', 14, [4, 5, 6, 7, 8, 9, 10, 12, 13, 14]),
    ]) {
      final r = Rig(id), clk = r.c.inputs.first;
      for (var i = 1; i <= (1 << bits) + 5; i++) {
        r.c.apply({clk: true});
        r.c.apply({clk: false});
        if (i % 97 == 0 || i > (1 << bits) - 2) {
          for (final k in out) {
            expect(r.q('Q$k'), (i ~/ (1 << (k - 1))).isOdd, reason: '$id след $i такта, Q$k');
          }
        }
      }
    }
    final two = Rig('74HC393')..go('/1CP^19 /2CP^3');
    expect((two.n('1Q0 1Q1 1Q2 1Q3'), two.n('2Q0 2Q1 2Q2 2Q3')), (3, 3));
    // Q0 → /CPB: броене 0…9.
    final bcd = Rig('74HC390');
    for (var i = 1; i <= 23; i++) {
      bcd.go('/1CPA=1');
      bcd.go('/1CPA=0');
      bcd.go('/1CPB=${bcd.q('1Q0') ? 1 : 0}');
      expect(bcd.n('1Q0 1Q1 1Q2 1Q3'), i % 10);
    }
    for (final (id, mod) in [('CD4518', 10), ('CD4520', 16)]) {
      final r = Rig(id)..go('1EN=1');
      for (var i = 1; i < 20; i++) {
        r.go('1CLK^');
        expect(r.n('1Q1 1Q2 1Q3 1Q4'), i % mod, reason: id);
      }
      expect(r.run('1Q1 1Q2 1Q3 1Q4', ['1R=1', '1R=0 1EN=0', '1CLK^', '1EN=1', '1EN=0']), [0, 1, 1, 1, 2], reason: id);
    }
    final o = Rig('CD4022');
    for (var i = 1; i < 20; i++) {
      o.go('CLK^');
      expect((o.n(bus('Q', 0, 7)), o.q('CO')), (1 << i % 8, i % 8 < 4));
    }
    final seg = Rig('CD4026')..go('DEI=1');
    const want = [0x3F, 0x06, 0x5B, 0x4F, 0x66, 0x6D, 0x7D, 0x07, 0x7F, 0x6F];
    for (var i = 1; i < 20; i++) {
      seg.go('CLK^');
      expect((seg.n(seven), seg.q('CO'), seg.q('UCS')), (want[i % 10], i % 10 < 5, i % 10 != 2));
    }
    seg.go('DEI=0');
    expect((seg.n(seven), seg.q('DEO')), (0, false));
  });

  test('реверсивни броячи', () {
    final a = Rig('74HC190')..go('A=1 B=1 C=1');
    expect(a.run('QA QB QC QD', ['/LOAD=1', 'CLK^', 'CLK^', 'CLK^', 'CLK=1 D/U=1 CLK=0', 'CLK^', '/CTEN=1 CLK^']), [7, 8, 9, 0, 0, 9, 9]);
    a.go('/CTEN=0 CLK=1 D/U=0');
    a.go('CLK=0');
    final n = a.n('QA QB QC QD');
    a.go('/LOAD=0 A=1 B=0 C=0 D=1');
    expect((n, a.n('QA QB QC QD'), a.q('MAX/MIN'), a.q('/RCO')), (0, 9, true, false));
    a.go('CLK=1');
    expect(a.q('/RCO'), isTrue);
    final b = Rig('74HC193')..go('UP=1 DOWN=1 A=0 B=1 C=1 D=1');
    expect(b.run('QA QB QC QD', ['/LOAD=1', 'UPv', 'UPv', 'DOWNv', 'DOWNv', 'CLR=1']), [14, 15, 0, 15, 14, 0]);
    b.go('CLR=0');
    b.go('DOWN=0');
    expect((b.q('/BO'), b.q('/CO')), (false, true));
    final c = Rig('CD4029')..go('U/D=1 J:8 PE=1');
    expect(c.run('Q1 Q2 Q3 Q4', ['PE=0', 'CLK^', 'CLK^', 'U/D=0 CLK^', 'B/D=1 PE=1 J:15', 'PE=0 U/D=1 CLK^', 'U/D=0 CLK^']), [8, 9, 0, 9, 15, 0, 15]);
    c.go('U/D=1');
    expect(c.q('/CO'), isFalse);
    c.go('/CI=1');
    expect(c.q('/CO'), isTrue);
  });

  test('преместващи регистри', () {
    const data = 0xB2; // 10110010
    List<bool> bits(int n) => [for (var i = 7; i >= 0; i--) n >> i & 1 == 1];
    final p = Rig('74HC165')..go('D:$data; /PL=1');
    for (final b in bits(data)) {
      expect(p.q('Q7'), b);
      p.go('CLK^');
    }
    p.go('D:255 /PL=0');
    p.go('/PL=1 SER=0 INH=1 CLK^3');
    expect(p.q('Q7'), isTrue);
    for (final (id, async) in [('CD4014', false), ('CD4021', true)]) {
      final r = Rig(id)..go('P:$data P/S=1');
      expect(r.q('Q8'), async, reason: id);
      r.go('CLK^ P/S=0');
      for (final b in bits(data)) {
        expect(r.q('Q8'), b, reason: id);
        r.go('CLK^');
      }
    }
    final s = Rig('74HC164')..go('/MR=1 B=1'), h = Rig('74HC595')..go('/SRCLR=1'), k = Rig('CD4094')..go('OE=1');
    for (final b in bits(data)) {
      s.go('A=${b ? 1 : 0} CLK^');
      h.go('SER=${b ? 1 : 0} SRCLK^');
      k.go('D=${b ? 1 : 0} CLK^');
    }
    expect(s.n(bus('Q', 0, 7)), data);
    expect(h.run('QA QB QC QD QE QF QG QH', ['', 'RCLK^', '/SRCLR=0', '/OE=1', '/OE=0 RCLK^']), [0, data, data, 0, 0]);
    expect(k.run(bus('Q', 1, 8), ['', 'STR=1', 'STR=0 D=1 CLK^', 'OE=0']), [0, data, data, 0]);
    final q = Rig('CD4094')..go('D=1 CLK^7 CLK=1');
    expect((q.q('QS'), q.q('QS′')), (true, false), reason: 'QS′ чака спадащия фронт');
    q.go('CLK=0');
    expect(q.q('QS′'), isTrue);
    // Общ такт на двата регистъра на 595: паметта изостава с една стъпка.
    final t = Rig('74HC595')..go('/SRCLR=1 SER=1');
    t.go('SRCLK=1 RCLK=1');
    expect(t.n('QA QB'), 0);
    t.go('SRCLK=0 RCLK=0; SRCLK=1 RCLK=1');
    expect(t.n('QA QB'), 1);
    final d = Rig('CD4015')..go('1D=1 1CLK^2; 1D=0 1CLK^');
    expect((d.n('1Q1 1Q2 1Q3 1Q4'), d.n('2Q1 2Q2 2Q3 2Q4')), (6, 0));
    expect(Rig('74HC194').run('Q0 Q1 Q2 Q3', ['/MR=1 S:3 D:6 CLK^', 'S:1 DSR=1 CLK^', 'S:2 DSL=0 CLK^', 'DSL=1 CLK^', 'S:0 CLK^', '/MR=0']), [
      6,
      13,
      6,
      11,
      11,
      0,
    ]);
  });
}

int _na(int a, int b) => ~a;
int _nor(int a, int b) => ~(a | b);
int _nab(int a, int b) => ~a & b;
int _zero(int a, int b) => 0;
int _nand(int a, int b) => ~(a & b);
int _nb(int a, int b) => ~b;
int _xor(int a, int b) => a ^ b;
int _anb(int a, int b) => a & ~b;
int _nao(int a, int b) => ~a | b;
int _xnor(int a, int b) => ~(a ^ b);
int _b(int a, int b) => b;
int _and(int a, int b) => a & b;
int _one(int a, int b) => 15;
int _onb(int a, int b) => a | ~b;
int _or(int a, int b) => a | b;
int _a(int a, int b) => a;
