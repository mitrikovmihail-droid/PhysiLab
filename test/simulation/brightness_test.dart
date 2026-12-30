import 'package:flutter_test/flutter_test.dart';
import 'package:physilab/visualizations/part_painter.dart';

void main() {
  test('LED 20/30 mA – обратен ток, растеж, ограничение', () {
    double at(double ma) => PartPainter.ledBrightness(ma / 1000, .020, .030);
    expect(at(-1), 0);
    expect(at(0), 0);
    var last = 0.0;
    for (final i in [.01, 1.0, 10.0, 20.0, 25.0, 30.0]) {
      expect(at(i), greaterThan(last));
      last = at(i);
    }
    expect(at(30), 1);
    expect(at(31), 1);
  });
}
