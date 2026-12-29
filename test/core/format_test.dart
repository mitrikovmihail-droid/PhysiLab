import 'package:flutter_test/flutter_test.dart';
import 'package:physilab/core/constants.dart';
import 'package:physilab/core/format.dart';
import 'package:physilab/core/tx.dart';

void main() {
  setUp(() => Lang.current = 'bg');
  tearDown(() => Lang.current = 'bg');

  test('големи и малки числа не препълват целочислената степен', () {
    expect(fmt(K.nA), '6,022×10²³');
    expect(fmt(K.h), '6,626×10⁻³⁴');
    expect(fmt(K.mSun, 3), startsWith('1,99×10³⁰'));
    expect(shown(6.02214076e23), closeTo(6.022e23, 1e18));
  });

  test('закръгляне, знаци и език', () {
    expect(fmt(0), '0');
    expect(fmt(-1.5), '−1,5');
    expect(fmt(9.9999, 3), '10');
    expect(fmt(999999.9, 4), '1×10⁶');
    expect(fmt(double.infinity), '∞');
    expect(fmt(double.nan), '—');
    Lang.current = 'en';
    expect(fmt(1234.5, 5), '1234.5');
  });

  test('представки на SI', () {
    expect(fq(0.0012, 'A'), '1,2 mA');
    expect(fq(4700, 'Ω'), '4,7 kΩ');
    expect(fq(3e8, 'Hz', 2), '300 MHz');
    expect(fq(0, 'V'), '0 V');
  });
}
