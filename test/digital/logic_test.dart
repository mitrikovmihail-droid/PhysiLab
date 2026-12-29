import 'package:flutter_test/flutter_test.dart';
import 'package:physilab/catalog/digital.dart';
import 'package:physilab/catalog/entry.dart';
import 'package:physilab/digital/logic.dart';

/// Проверки срещу независимо записани булеви/аритметични функции.
void main() {
  LogicCircuit make(List<Entry> l, String id, [int demo = 0]) => (l.firstWhere((e) => e.id == id).demos[demo] as LogicDemo).build();
  void table(String name, LogicCircuit c, List<bool> Function(List<bool> x) f) => test('таблица: $name', () {
    final t = c.truthTable();
    expect(t.length, 1 << c.inputs.length);
    for (final (i, o) in t) {
      expect(o, f(i), reason: '$name $i');
    }
  });
  int num(Iterable<bool> msbFirst) => msbFirst.fold(0, (n, b) => n * 2 + (b ? 1 : 0));

  table('AND', make(gates, 'gt.and'), (x) => [x[0] && x[1]]);
  table('OR', make(gates, 'gt.or'), (x) => [x[0] || x[1]]);
  table('NOT', make(gates, 'gt.not'), (x) => [!x[0]]);
  table('NAND', make(gates, 'gt.nand'), (x) => [!(x[0] && x[1])]);
  table('NOR', make(gates, 'gt.nor'), (x) => [!(x[0] || x[1])]);
  table('XOR', make(gates, 'gt.xor'), (x) => [x[0] != x[1]]);
  table('XNOR', make(gates, 'gt.xnor'), (x) => [x[0] == x[1]]);
  table('BUF', make(gates, 'gt.buf'), (x) => [x[0]]);
  table('De Morgan 1', make(gates, 'gt.demorgan'), (x) => List.filled(2, !(x[0] && x[1])));
  table('De Morgan 2', make(gates, 'gt.demorgan', 1), (x) => List.filled(2, !(x[0] || x[1])));
  table('AND/OR от NAND', make(gates, 'gt.universal'), (x) => [x[0] && x[1], x[0] || x[1]]);
  table('XOR от NAND', make(gates, 'gt.universal', 1), (x) => [x[0] != x[1]]);
  table('полусуматор', make(combinational, 'cb.halfadder'), (x) => [x[0] != x[1], x[0] && x[1]]);
  table('пълен суматор', make(combinational, 'cb.fulladder'), (x) {
    final n = x.where((e) => e).length;
    return [n.isOdd, n > 1];
  });
  table('MUX 2', make(combinational, 'cb.mux'), (x) => [x[2] ? x[1] : x[0]]);
  table('MUX 4', make(combinational, 'cb.mux', 1), (x) => [x[num(x.sublist(4))]]);
  table('DEMUX', make(combinational, 'cb.demux'), (x) => [for (var k = 0; k < 4; k++) x[0] && k == num(x.sublist(1))]);
  table('декодер', make(combinational, 'cb.decoder'), (x) => [for (var k = 0; k < 4; k++) x[0] && k == num(x.sublist(1))]);
  table('кодер', make(combinational, 'cb.encoder'), (x) {
    final h = x.indexOf(true), n = h < 0 ? 0 : 3 - h;
    return [n > 1, n.isOdd, h >= 0];
  });
  table(
    'компаратор',
    make(combinational, 'cb.comparator'),
    (x) => [
      num([x[0]]) > num([x[1]]),
      x[0] == x[1],
      num([x[0]]) < num([x[1]]),
    ],
  );

  test('3-битов суматор: всички 64 сбора', () {
    final c = make(combinational, 'cb.fulladder', 1);
    for (var a = 0; a < 8; a++) {
      for (var b = 0; b < 8; b++) {
        c.apply({
          for (var i = 0; i < 3; i++) ...{'A$i': a >> i & 1 == 1, 'B$i': b >> i & 1 == 1},
        });
        expect(c.number(['S0', 'S1', 'S2', 'S3']), a + b);
      }
    }
  });
  test('ALU: всички операции и числа', () {
    final c = make(combinational, 'cb.alu');
    for (var op = 0; op < 4; op++) {
      for (var a = 0; a < 8; a++) {
        for (var b = 0; b < 8; b++) {
          c.apply({
            for (var i = 0; i < 3; i++) ...{'A$i': a >> i & 1 == 1, 'B$i': b >> i & 1 == 1},
            'S1': op > 1,
            'S0': op.isOdd,
          });
          final want = switch (op) {
            0 => (a + b) % 8,
            1 => (a - b) % 8,
            2 => a & b,
            _ => a ^ b,
          };
          expect(c.number(['F0', 'F1', 'F2']), want);
          expect(c['Z'], want == 0);
          if (op == 0) expect(c['C'], a + b > 7);
          if (op == 1) expect(c['C'], a >= b);
        }
      }
    }
  });
  for (final (d, bits) in [(0, 3), (1, 3)]) {
    test('брояч ${d == 0 ? 'асинхронен' : 'синхронен'}: 20 такта', () {
      final c = make(sequential, 'sq.counter', d);
      if (d == 1) c.apply({'EN': true});
      for (var n = 1; n <= 20; n++) {
        c.apply({'C': true});
        expect(c.number(['Q0', 'Q1', 'Q2']), n % (1 << bits));
        c.apply({'C': false});
        expect(c.number(['Q0', 'Q1', 'Q2']), n % (1 << bits));
      }
    });
  }
  test('RS тригер помни', () {
    final c = make(sequential, 'sq.rs');
    for (final (r, s, q) in [(false, true, true), (false, false, true), (true, false, false), (false, false, false)]) {
      c.apply({'R': r, 'S': s});
      expect((c['Q'], c['¬Q']), (q, !q));
    }
  });
  test('D тригер реагира само на нарастващ фронт', () {
    final c = make(sequential, 'sq.d');
    c.apply({'D': true});
    expect(c['Q'], false);
    c.apply({'C': true});
    expect(c['Q'], true);
    c.apply({'D': false});
    c.apply({'C': false});
    expect(c['Q'], true);
    c.apply({'C': true});
    expect(c['Q'], false);
  });
  test('JK: характеристично уравнение', () {
    final c = make(sequential, 'sq.jk');
    var q = false;
    for (var k = 0; k < 40; k++) {
      final j = k % 3 == 0, kk = k % 5 < 2;
      c.apply({'J': j, 'K': kk, 'C': false});
      c.apply({'C': true});
      q = j && !q || !kk && q;
      expect(c['Q'], q);
    }
  });
  test('преместващ регистър', () {
    final c = make(sequential, 'sq.register');
    var v = 0;
    for (final d in [1, 0, 1, 1, 0, 1, 0, 0]) {
      c.apply({'D': d == 1, 'C': false});
      c.apply({'C': true});
      v = (v << 1 | d) & 15;
      expect(c.number(['Q0', 'Q1', 'Q2', 'Q3']), v);
    }
  });
  test('памет: запис и четене', () {
    final c = make(sequential, 'sq.memory');
    void at(int a) => c.apply({'A1': a > 1, 'A0': a.isOdd});
    for (var a = 0; a < 4; a++) {
      at(a);
      c.apply({'D1': 3 - a > 1, 'D0': (3 - a).isOdd, 'WE': true, 'C': false});
      c.apply({'C': true});
    }
    c.apply({'WE': false, 'C': false});
    for (var a = 0; a < 4; a++) {
      at(a);
      c.apply({'C': false});
      c.apply({'C': true});
      expect(c.number(['Q0', 'Q1']), 3 - a);
    }
  });
  test('учебен процесор: 1 + … + N и брой команди', () {
    for (var n = 1; n <= 15; n++) {
      var k = 0;
      while (!cpuState(n, k).halt) {
        k++;
      }
      expect(k, 3 * n + 4);
      expect(cpuState(n, k).out, n * (n + 1) ~/ 2);
    }
  });
}
