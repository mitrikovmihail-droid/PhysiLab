import 'package:flutter_test/flutter_test.dart';
import 'package:physilab/digital/coding.dart';

void main() {
  test('Хеминг: всяка единична грешка се поправя; разстояние 3', () {
    final words = [for (var d = 0; d < 16; d++) hammingEncode(toBits(d, 4))];
    for (var d = 0; d < 16; d++) {
      expect(hammingSyndrome(words[d]), 0);
      expect(fromBits(hammingDecode(words[d])), d);
      for (var i = 0; i < 7; i++) {
        final w = [...words[d]]..[i] ^= 1;
        expect(hammingSyndrome(w), i + 1);
        expect(fromBits(hammingDecode(w)), d);
      }
      for (var e = 0; e < d; e++) {
        expect([for (var i = 0; i < 7; i++) words[d][i] ^ words[e][i]].fold(0, (a, b) => a + b), greaterThanOrEqualTo(3));
      }
    }
  });
  test('CRC-8 (0x07) на „123456789“ = 0xF4 – публикувана контролна стойност', () {
    final data = [for (final c in '123456789'.codeUnits) ...toBits(c, 8)];
    expect(fromBits(crc(data, [1, 0, 0, 0, 0, 0, 1, 1, 1])), 0xF4);
  });
  test('CRC-16/XMODEM (0x1021) на „123456789“ = 0x31C3', () {
    final data = [for (final c in '123456789'.codeUnits) ...toBits(c, 8)];
    expect(fromBits(crc(data, toBits(0x11021, 17))), 0x31C3);
  });
  test('CRC открива всички единични и двойни грешки в кратка дума', () {
    const p = [1, 0, 0, 1, 1];
    final d = toBits(0xB5, 8), w = [...d, ...crc(d, p)];
    expect(crcOk(w, p), true);
    for (var i = 0; i < w.length; i++) {
      expect(crcOk([...w]..[i] ^= 1, p), false);
      for (var k = 0; k < i; k++) {
        expect(
          crcOk(
            [...w]
              ..[i] ^= 1
              ..[k] ^= 1,
            p,
          ),
          false,
        );
      }
    }
  });
  test('BCH(15,7): всички думи, всички единични и двойни грешки', () {
    for (var d = 0; d < 128; d++) {
      final w = bchEncode(toBits(d, 7));
      expect(bchErrors(w), isEmpty);
      for (var i = 0; i < 15; i++) {
        expect(bchErrors([...w]..[i] ^= 1), [i]);
        for (var k = i + 1; k < 15; k++) {
          expect(
            bchErrors(
              [...w]
                ..[i] ^= 1
                ..[k] ^= 1,
            ),
            [i, k],
          );
        }
      }
    }
  });
}
