import 'package:flutter_test/flutter_test.dart';
import 'package:physilab/catalog/field_laws.dart';

/// §37: посоките на екрана (y надолу) при ос z към нас.
void main() {
  // Числена дивергенция и ротация в математически координати (y нагоре).
  (double, double) divCurl(int mode) {
    Offset f(double x, double y) {
      final d = localFieldDirection(mode, Offset(x, -y));
      return Offset(d.dx, -d.dy);
    }

    const h = 1e-3;
    final dx = (f(.3 + h, .7) - f(.3 - h, .7)) / (2 * h), dy = (f(.3, .7 + h) - f(.3, .7 - h)) / (2 * h);
    return (dx.dx + dy.dy, dx.dy - dy.dx);
  }

  test('Радиалното поле има положителна дивергенция и нулева ротация', () {
    final (d, c) = divCurl(0);
    expect(d, closeTo(2, 1e-9));
    expect(c, closeTo(0, 1e-9));
  });
  test('Магнитното поле (ax, −ay) е без дивергенция', () {
    final (d, c) = divCurl(1);
    expect(d, closeTo(0, 1e-9));
    expect(c, closeTo(0, 1e-9));
  });
  for (final mode in [2, 3]) {
    test('Положителната ротация е по правилото на дясната ръка · $mode', () {
      final (d, c) = divCurl(mode);
      expect(d, closeTo(0, 1e-9));
      expect(c, closeTo(2, 1e-9));
      // Вдясно от оста полето сочи нагоре по екрана.
      expect(localFieldDirection(mode, const Offset(1, 0)).dy, -1);
    });
  }
}
