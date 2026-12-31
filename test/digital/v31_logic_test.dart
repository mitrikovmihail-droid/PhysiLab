import 'package:flutter_test/flutter_test.dart';
import 'package:physilab/catalog/entry.dart';
import 'package:physilab/catalog/registry.dart';
import 'package:physilab/digital/logic.dart';

LogicCircuit _c(String id, [int demo = 0]) => (Registry.all.singleWhere((e) => e.id == id).demos[demo] as LogicDemo).build();
void _clk(LogicCircuit c, [String n = 'C']) => c
  ..apply({n: true})
  ..apply({n: false});

void main() {
  test('еквивалентни записи дават една и съща таблица', () {
    for (final (id, f) in <(String, bool Function(bool, bool, bool))>[
      ('gt.boolean', (a, b, c) => a && (b || c)),
      ('gt.sop', (a, b, c) => a ? b : c),
    ]) {
      final rows = _c(id).truthTable();
      expect(rows.length, 8);
      for (final (i, o) in rows) {
        expect(o, everyElement(f(i[0], i[1], i[2])), reason: '$id $i');
      }
    }
    for (final (i, o) in _c('cb.rom').truthTable()) {
      final a = (i[0] ? 4 : 0) + (i[1] ? 2 : 0) + (i[2] ? 1 : 0);
      expect(o.fold<int>(0, (s, b) => 2 * s + (b ? 1 : 0)), a * a);
    }
  });

  test('броячи до 6: синхронен и с нулиране', () {
    for (final demo in [0, 1]) {
      final c = _c('sq.modn', demo);
      var glitch = 0;
      for (var i = 1; i <= 30; i++) {
        c.apply({'C': true});
        glitch += c.events.where((e) => e.net == 'R' && e.value).length;
        c.apply({'C': false});
        glitch += c.events.where((e) => e.net == 'R' && e.value).length;
        expect(c.number(['Q0', 'Q1', 'Q2']), i % 6, reason: 'схема $demo, такт $i');
        expect(c.oscillates, isFalse);
      }
      expect(glitch, demo == 0 ? 0 : 5, reason: 'нулиращият импулс се вижда веднъж на цикъл');
    }
  });

  test('пръстенов брояч', () {
    final c = _c('sq.ring'), q = ['Q0', 'Q1', 'Q2', 'Q3'];
    _clk(c);
    expect(c.number(q), 0, reason: 'без начално задаване остава нула');
    c
      ..apply({'P': true})
      ..apply({'P': false});
    for (var i = 1; i < 12; i++) {
      _clk(c);
      expect(c.number(q), 1 << i % 4);
    }
  });

  test('автомат: сравнение с търсене на 101 в текста', () {
    final c = _c('sq.fsm');
    const bits = '1010110100101110101000110101011';
    for (var i = 0; i < bits.length; i++) {
      c.apply({'X': bits[i] == '1'});
      _clk(c);
      expect(c['Y'], i >= 2 && bits.substring(i - 2, i + 1) == '101', reason: '$i');
    }
    c.apply({'R': true});
    expect(c.number(['S0', 'S1']), 0);
  });

  test('защелка с разрешение', () {
    final c = _c('sq.gatedrs');
    bool? q = false;
    for (var k = 0; k < 64; k++) {
      final r = k & 1 > 0, s = k & 2 > 0, e = k & 12 == 4;
      if (r && s) continue;
      c.apply({'R': r, 'S': s, 'E': e});
      if (e && s) q = true;
      if (e && r) q = false;
      expect((c['Q'], c['¬Q']), (q, !q!), reason: '$k');
      c.apply({'E': false});
    }
    c.apply({'R': true, 'S': true, 'E': true});
    expect((c['Q'], c['¬Q']), (false, false));
  });

  test('програмируеми клетки', () {
    final p = _c('cb.cpld');
    for (var i = 0; i < 8; i++) {
      final a = i & 1 > 0, b = i & 2 > 0, d = i & 4 > 0, f = b ? a : d;
      p.apply({'A': a, 'B': b, 'C': d, 'M': false});
      expect(p['Y'], f);
      p.apply({'M': true});
      _clk(p, 'CLK');
      expect(p['Y'], f);
    }
    final l = _c('cb.fpga');
    for (var f = 0; f < 16; f++) {
      for (var i = 0; i < 4; i++) {
        l.apply({for (var k = 0; k < 4; k++) 'c$k': f >> k & 1 == 1, 'A': i & 1 > 0, 'B': i & 2 > 0});
        expect(l['Y'], f >> i & 1 == 1);
      }
    }
  });
}
