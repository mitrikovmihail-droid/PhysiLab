import 'package:flutter_test/flutter_test.dart';
import 'package:physilab/core/fec.dart';
import 'package:physilab/core/numerics.dart';

void main() {
  test('Голей: разстояние 7 и поправка на до три грешки', () {
    for (var d = 1; d < 4096; d++) {
      expect(ones(golayEncode(d)), greaterThanOrEqualTo(7));
    }
    final g = Rng(2);
    for (var n = 0; n < 500; n++) {
      final w = golayEncode((g.next() * 4096).floor());
      var e = 0;
      for (var i = 0; i < 3; i++) {
        e |= 1 << (g.next() * 23).floor();
      }
      expect(golayDecode(w ^ e), w);
    }
  });

  test('Витерби поправя всички двойни грешки', () {
    const b = [1, 0, 1, 1, 0, 0, 1, 0];
    final c = conv75(b);
    expect(c.sublist(0, 6), [1, 1, 1, 0, 0, 0]);
    for (var i = 0; i < c.length; i++) {
      for (var j = 0; j < i; j++) {
        final y = [...c];
        y[i] ^= 1;
        y[j] ^= 1;
        final d = viterbi75(y);
        expect(d.bits, b);
        expect(d.metric, 2);
      }
    }
  });

  test('LDPC: всеки бит е в три проверки, няма цикъл от 4, единичните грешки се поправят', () {
    for (var i = 0; i < 20; i++) {
      expect(gallager.where((c) => c.contains(i)).length, 3);
      final y = List.filled(20, 0);
      y[i] = 1;
      expect(bitFlip(y).last, everyElement(0));
    }
    for (final a in gallager) {
      for (final b in gallager) {
        if (!identical(a, b)) expect(a.where(b.contains).length, lessThanOrEqualTo(1));
      }
    }
  });

  test('Турбо: без шум няма грешки, а при 2 dB итерациите помагат', () {
    expect(turboErrors(256, 1000, 1, 1), [0, 0]);
    var before = 0, one = 0, six = 0;
    for (var s = 1; s <= 20; s++) {
      final e = turboErrors(256, 1.585, 6, s);
      before += e[0];
      one += e[1];
      six += e[6];
    }
    expect(one, lessThan(before / 2));
    expect(six, lessThan(one / 4));
  });

  test('Полярният код запазва общия капацитет', () {
    expect(polarBec(8, .3).fold(0.0, (a, x) => a + 1 - x), closeTo(256 * .7, 1e-9));
  });
}
