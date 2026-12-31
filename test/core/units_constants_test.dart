import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:physilab/core/constants.dart';
import 'package:physilab/core/tx.dart';
import 'package:physilab/core/units.dart';

double conv(double x, String a, String b) {
  for (final g in unitGroups) {
    final m = {for (final u in g.units) u.symbol: u};
    if (m.containsKey(a) && m.containsKey(b)) return convertUnit(x, m[a]!, m[b]!);
  }
  fail('няма единици $a → $b');
}

void main() {
  // 1 atm е точно 760 Torr, но 759,99989 mmHg (конвенционален живачен стълб).
  test('Преобразуване: известни точни стойности', () {
    for (final (x, a, b, y) in [
      (1.0, 'mi', 'km', 1.609344), (12.0, 'in', 'cm', 30.48), (1.0, 'nmi', 'm', 1852.0), (3.0, 'ft', 'yd', 1.0), //
      (72.0, 'km/h', 'm/s', 20.0), (1.0, 'kn', 'km/h', 1.852), (1.0, 'atm', 'mmHg', 101325 / 133.322387415), (1.0, 'bar', 'kPa', 100.0),
      (1.0, 'kWh', 'MeV', 3.6e6 / 1.602176634e-13), (1.0, 'kcal', 'J', 4184.0), (1.0, 'hp', 'W', 735.49875),
      (180.0, '°', 'rad', math.pi), (1.0, 'rev', '°', 360.0), (1.0, '°', '″', 3600.0), (3000.0, 'min⁻¹', 'Hz', 50.0),
      (1.0, 'ha', 'm²', 1e4), (1.0, 'L', 'mL', 1000.0), (2.5, 'Ah', 'C', 9000.0), (1.0, 'kgf', 'N', 9.80665),
      (0.0, '°C', 'K', 273.15), (100.0, '°C', '°F', 212.0), (-40.0, '°F', '°C', -40.0), (0.0, 'K', '°F', -459.67),
      (1.0, 'ly', 'AU', 63241.07708426628), (1.0, 'pc', 'ly', 3.261563777167433), (1.0, 'u', 'kg', 1.66053906892e-27),
    ]) {
      expect(conv(x, a, b), closeTo(y, y.abs() * 1e-9 + 1e-9), reason: '$x $a → $b');
    }
  });

  test('Преобразуването е обратимо за всички двойки', () {
    for (final g in unitGroups) {
      expect(g.units.map((u) => u.symbol).toSet().length, g.units.length, reason: g.id);
      for (final a in g.units) {
        for (final b in g.units) {
          for (final x in [0.0, 1.0, -3.7, 1234.5]) {
            final back = convertUnit(convertUnit(x, a, b), b, a);
            expect(back, closeTo(x, 1e-9 * (x.abs() + (a.offset - b.offset).abs() / a.factor + 1)), reason: '${a.symbol}→${b.symbol}');
          }
        }
      }
    }
  });

  test('Константите: CODATA 2022 и вътрешна съгласуваност', () {
    // Стойности от таблицата CODATA 2022, преписани независимо от кода.
    for (final (a, b) in [
      (K.c, 299792458.0), (K.h, 6.62607015e-34), (K.e, 1.602176634e-19), (K.kB, 1.380649e-23), (K.nA, 6.02214076e23), //
      (K.gG, 6.67430e-11), (K.me, 9.1093837139e-31), (K.mp, 1.67262192595e-27), (K.mn, 1.67492750056e-27),
      (K.eps0, 8.8541878188e-12), (K.mu0, 1.25663706127e-6), (K.r, 8.314462618), (K.sigma, 5.670374419e-8),
      (K.wien, 2.897771955e-3),
      (K.alpha, 7.2973525643e-3),
      (K.rydberg, 10973731.568157),
      (K.a0, 5.29177210544e-11),
      (K.muB, 9.2740100657e-24),
    ]) {
      expect(a, closeTo(b, b * 5e-10));
    }
    expect(1 / math.sqrt(K.eps0 * K.mu0), closeTo(K.c, K.c * 1e-9));
    expect(K.e * K.e / (4 * math.pi * K.eps0 * K.hbar * K.c), closeTo(K.alpha, K.alpha * 1e-8));
    expect(K.alpha * K.alpha * K.me * K.c / (2 * K.h), closeTo(K.rydberg, K.rydberg * 1e-8));
    expect(K.hbar / (K.me * K.c * K.alpha), closeTo(K.a0, K.a0 * 1e-8));
    expect(1e-3 / K.nA, closeTo(K.u, K.u * 2e-9));
  });

  test('Всяка константа има име, единица и източник на двата езика', () {
    expect(physicalConstants.map((c) => c.symbol).toSet().length, physicalConstants.length);
    for (final c in physicalConstants) {
      expect(c.name.bg, isNotEmpty);
      expect(c.name.en, isNot(matches(RegExp('[а-яА-Я]'))));
      expect(c.source, isNotEmpty);
      expect(c.value.isFinite && c.uncertainty >= 0, isTrue);
    }
    expect(Lang.current, 'bg');
  });
}
