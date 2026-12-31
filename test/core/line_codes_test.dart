import 'package:flutter_test/flutter_test.dart';
import 'package:physilab/core/line_codes.dart';
import 'package:physilab/core/numerics.dart';

List<int> _b(String s) => [for (final c in s.split('')) int.parse(c)];
String _t(Line l) => l.map((x) => x > 0 ? '+' : (x < 0 ? '-' : '0')).join();
int _run(List<int> w) {
  var m = 1, r = 1;
  for (var i = 1; i < w.length; i++) {
    r = w[i] == w[i - 1] ? r + 1 : 1;
    if (r > m) m = r;
  }
  return m;
}

void main() {
  test('Правила на простите кодове', () {
    expect(_t(ami(_b('10110'))), '+0-+0');
    expect(_t(nrzi(_b('10110'))), '++-++');
    expect(_t(nrzi(_b('10110'), mark: false)), '-+++-');
    expect(_t(manchester(_b('10'))), '-++-');
    expect(_t(cmi(_b('0110'))), '-+++---+');
    expect(_t(mlt3(_b('111101'))), '+0-00+');
    expect(_t(miller(_b('10001'))), '+---++---+');
    expect(pam2b1q(_b('10110100')), [1, 1 / 3, -1 / 3, -1]);
  });

  test('HDB3: примери и свойства', () {
    expect(_t(hdb3(_b('10000000011'))), '+000+-00-+-');
    final g = Rng(3);
    for (var n = 0; n < 200; n++) {
      final b = [for (var i = 0; i < 64; i++) g.next() < .25 ? 1 : 0], l = hdb3(b);
      expect(_t(l).contains('0000') && !b.sublist(60).contains(0), isFalse);
      // Нарушенията се редуват по знак.
      double last = -1, v = 0;
      for (final x in l.where((x) => x != 0)) {
        if (x == last) {
          expect(x, isNot(v));
          v = x;
        }
        last = x;
      }
      expect(l.fold(0.0, (a, x) => a + x).abs(), lessThanOrEqualTo(2));
    }
  });

  test('B8ZS', () {
    expect(_t(b8zs(_b('1000000001'))), '+000+-0-+-');
    expect(b8zs(_b('1100000000')).fold(0.0, (a, x) => a + x), 0);
  });

  test('4B5B: без повече от три нули подред', () {
    expect(table4b5b.toSet().length, 16);
    for (final a in table4b5b) {
      for (final b in table4b5b) {
        expect((a * 32 + b).toRadixString(2).padLeft(10, '0').contains('0000'), isFalse);
      }
    }
  });

  test('MMS43: сумата остава от 1 до 4, а тройките са еднозначни', () {
    final dec = <String, int>{};
    for (final MapEntry(key: v, value: r) in mms43.entries) {
      for (final (s, w) in r.split(' ').indexed) {
        final (l, e) = mms43Encode([for (var i = 3; i >= 0; i--) (v >> i) & 1], s + 1);
        expect(_t(l), w);
        expect(e, inInclusiveRange(1, 4));
        expect(dec.putIfAbsent(w, () => v), v);
      }
    }
    expect(dec.length, 26);
    expect(dec.containsKey('000'), isFalse);
  });

  test('8b/10b: разлика, еднозначност и най-дълга редица', () {
    final dec = <String, int>{};
    for (final rd in [-1, 1]) {
      final seen = <String>{};
      for (var v = 0; v < 256; v++) {
        final (w, r) = encode8b10b(v, rd);
        final d = w.fold(0, (a, x) => a + 2 * x - 1);
        expect([0, -2 * rd].contains(d), isTrue, reason: '$v $rd $d');
        expect(r, d == 0 ? rd : -rd);
        expect(seen.add(w.join()), isTrue, reason: '$v');
        expect(dec.putIfAbsent(w.join(), () => v), v);
      }
    }
    // Известни думи: D0.0, D21.5 и D31.7.
    expect(encode8b10b(0, -1).$1.join(), '1001110100');
    expect(encode8b10b(0xb5, -1).$1.join(), '1010101010');
    final g = Rng(9), s = <int>[];
    var rd = -1;
    for (var i = 0; i < 20000; i++) {
      final e = encode8b10b((g.next() * 256).floor(), rd);
      rd = e.$2;
      s.addAll(e.$1);
    }
    expect(_run(s), 5);
  });

  test('64b/66b: разбъркването е обратимо', () {
    final g = Rng(4), st = [for (var i = 0; i < 58; i++) i % 2], b = [for (var i = 0; i < 640; i++) g.next() < .5 ? 1 : 0];
    expect(descramble64(scramble64(b, st), st), b);
  });
}
