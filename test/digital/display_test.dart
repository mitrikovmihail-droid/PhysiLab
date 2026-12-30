import 'package:flutter_test/flutter_test.dart';
import 'package:physilab/catalog/panels.dart';
import 'package:physilab/digital/display.dart';
import 'package:physilab/digital/board.dart';

void main() {
  test('LED полярност, ток и адресиране', () {
    final s = [0, 0, 0, 0];
    for (var mask = 0; mask <= 127; mask++) {
      for (final ca in [true, false]) {
        Panel.segment.drive(s, [true, ca, for (var i = 0; i < 7; i++) (mask & (1 << i) != 0) != ca]);
        expect(Panel.segment.visible(s), mask);
        expect(Panel.segment.milliamps(mask), closeTo(mask.toRadixString(2).replaceAll('0', '').length * 100 / 11, 1e-10));
      }
    }
    for (var i = 0; i < 16; i++) {
      Panel.matrix.drive(s, [true, for (var r = 0; r < 4; r++) r == i ~/ 4, for (var c = 0; c < 4; c++) c != i % 4]);
      expect(Panel.matrix.visible(s), 1 << i);
    }
  });
  for (final panel in [Panel.lcd, Panel.oled]) {
    test('WR, DC, адрес, захранване ${panel.name}', () {
      final s = [0, 0, 0, 0];
      void tx(int n, {bool data = false, int addr = 0}) {
        for (final edge in [false, true]) {
          panel.drive(s, parallel(n, power: true, write: edge, data: data, address: addr));
        }
      }

      tx(2);
      tx(8, data: true, addr: 1);
      final mask = panel == Panel.lcd ? 127 << 7 : 8 << 4;
      expect(panel.visible(s), mask);
      panel.drive(s, parallel(0, power: true, write: true));
      expect(panel.visible(s), mask);
      tx(1);
      expect(panel.visible(s), 0);
      tx(2);
      expect(panel.visible(s), mask);
      tx(8);
      expect(s.last, 1);
      expect(panel.visible(s), mask);
      if (panel == Panel.lcd) {
        tx(3, addr: 2, data: true);
        expect(s.last, 1);
      }
      tx(0);
      expect(panel.visible(s), 0);
      tx(4, data: true);
      panel.drive(s, parallel(0, power: false));
      expect(s, [0, 0, 0, 0]);
    });
  }
  test('Свободният редактор подава данни по общата опашка', () {
    var b = Board().add('display.oled');
    for (final name in Panel.oled.pins) {
      b = b.connect(1, name, switch (name) {
        'VCC' => '1',
        'WR' => 'CLK',
        'DC' => 'A',
        'D1' => '1',
        _ => '0',
      });
    }
    final circuit = b.compile();
    circuit.apply({'CLK': true});
    expect(circuit['B1.ON'], isTrue);
    circuit.apply({'CLK': false, 'A': true});
    circuit.apply({'CLK': true});
    expect(Panel.oled.visible(circuit.gates.single.state), 2);
  });
}
