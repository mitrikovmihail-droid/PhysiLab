import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:physilab/circuit_solver/sensor_devices.dart';
import 'package:physilab/digital/board.dart';
import 'package:physilab/digital/coupler.dart';
import 'package:physilab/electronics/circuit_sim.dart';
import 'package:physilab/electronics/parts.dart';
import 'package:physilab/electronics/schematic.dart';

import 'node_balance_test.dart' show residual;

/// Датчик → 4-битов вход → инвертор на старшия бит → DAC, драйвер и ключ с
/// отделен товар. [divider] замества датчика с делител R/фоторезистор.
Schematic chain(String sensor, {Map<String, double>? p, double u = 5}) {
  final s = Schematic()
    ..add('GND', 'gnd', 0, 40)
    ..add('U', 'vdc', 0, 20, rot: 1, p: {'U': u})
    ..add('IO', 'logicIO', 60, 20)
    ..add('RD', 'resistor', 80, 5, p: {'R': 1000})
    ..add('L', 'resistor', 90, 15, p: {'R': 100})
    ..add('B', 'vdc', 100, 33, rot: 1, p: {'U': 9})
    ..wire('0,18 0,0 60,0 60,15')
    ..wire('0,22 0,40')
    ..wire('0,40 60,40')
    ..wire('60,25 60,40')
    ..wire('56,20 50,20 50,40')
    ..wire('56,22 52,22 52,40')
    // DAC → RD → маса.
    ..wire('64,17 70,17 70,5 78,5')
    ..wire('82,5 110,5 110,40 60,40')
    // Ключ: B(+) → L → S+, S− → маса.
    ..wire('64,21 75,21 75,15 88,15')
    ..wire('92,15 100,15 100,31')
    ..wire('100,35 100,40')
    ..wire('64,23 72,23 72,40');
  if (sensor == 'ldr' || sensor == 'reed') {
    s
      ..add('S', sensor, 20, 10, rot: 1, p: p)
      ..add('RS', 'resistor', 20, 25, rot: 1, p: {'R': 10000})
      ..wire('20,8 20,0')
      ..wire('20,12 20,23')
      ..wire('20,27 20,40')
      ..wire('20,18 56,18');
  } else {
    s
      ..add('S', sensor, 30, 18, p: p)
      ..wire('28,16 28,0')
      ..wire('28,20 28,40')
      ..wire('32,18 56,18');
  }
  s.part('IO').routing = Routing(Board().add('gt.not/0').connect(1, 'A', 'D'), ['A', 'B', 'C', 'B1.Y']);
  return s;
}

/// Проверява целия път по независимо пресметнато напрежение на входа.
void check(Schematic s, double input, String what) {
  final sim = CircuitSim(s);
  final snap = sim.dc();
  final io = sim.stateOf('IO', snap);
  expect(io.v[2] - io.v[1], closeTo(input, 1e-3), reason: '$what: AIN');
  final u = io.v[0] - io.v[1];
  final code = (16 * input / u).floor().clamp(0, 15), out = code ^ 8;
  // На самата граница между два кода закръглянето решава; тя се избягва.
  if ((16 * input / u - (16 * input / u).round()).abs() > 5e-3) {
    expect(io.s[2], code, reason: what);
    expect(sim.stateOf('RD', snap).u, closeTo(u * out / 16 * 10 / 11, 1e-6), reason: '$what: DAC');
    expect(sim.stateOf('L', snap).cur.abs(), closeTo(out >= 8 ? 9 / 105 : 0, 1e-6), reason: '$what: товар');
  }
  expect(residual(sim, snap), lessThan(1e-7));
}

void main() {
  // Дял от захранването за най-малък, номинален и най-голям стимул,
  // пресметнат ръчно от публикуваните зависимости.
  final rows = <String, List<(double, double)>>{
    'temperature': [(-50, 0), (25, .15), (150, .4)],
    'humidity': [(0, .1), (50, .5), (100, .9)],
    'pressure': [(0, .1), (1e5, .5), (2.5e5, 1)],
    'hall': [(-.15, 0), (.03, .62), (.15, 1)],
    'ultrasonic': [(.02, .04 / 343.42 / .025), (1, 80 / 343.42), (5, 1)],
    'optical': [(0, 0), (.001, .5), (.003, 1)],
    'light': [(0, 0), (100, log(101) / log(10001)), (20000, 1)],
    'infrared': [
      for (final t in [-40.0, 40.0, 250.0]) (t, (.5 + .2 * .95 * (pow((t + 273.15) / 300, 4) - pow(293.15 / 300, 4))).clamp(0, 1).toDouble()),
    ],
    'accelerometer': [(-60, 0), (9.80665, .6), (60, 1)],
    'gyroscope': [(-500 * pi / 180, 0), (90 * pi / 180, .625), (500 * pi / 180, 1)],
    'touch': [(0, 0), (5e-12, 1), (50e-12, 1)],
  };
  test('Таблицата обхваща всички датчици без движение и рийд контакт', () {
    expect({...rows.keys, 'motion'}, {for (final k in SensorKind.values) k.name});
  });
  for (final e in rows.entries) {
    test('${e.key} → AIN → логика → DAC и товар', () {
      for (final (x, k) in e.value) {
        for (final ro in [100.0, 10000.0]) {
          for (final u in [3.3, 5.0]) {
            // Изход k·U през Ro и вход 10 MΩ на интерфейса.
            check(chain(e.key, p: {'x': x, 'Ro': ro}, u: u), k * u * 1e7 / (1e7 + ro), '${e.key} x=$x Ro=$ro U=$u');
          }
        }
      }
    });
  }
  test('motion → AIN: импулсният изход се следи във времето', () {
    final sim = CircuitSim(chain('motion'));
    final seen = <double>{};
    for (final q in sim.transient(const TranSetup(2, steps: 400))) {
      final io = sim.stateOf('IO', q);
      expect(residual(sim, q), lessThan(1e-7));
      seen.add(io.s[2]);
    }
    expect(seen.length, greaterThan(2));
  });
  test('Фоторезистор и рийд контакт в делител управляват товара', () {
    for (final lux in [.1, 10.0, 100.0, 10000.0]) {
      final r = 15000 * pow(lux / 10, -.7), low = 1 / (1 / 1e4 + 1 / 1e7);
      check(chain('ldr', p: {'E': lux}), 5 * low / (low + r), 'E=$lux');
    }
    for (final (b, on) in [(0.0, false), (.05, true), (-.05, true)]) {
      check(chain('reed', p: {'x': b}), on ? 5 : 0, 'B=$b');
    }
  });
  test('Всички датчици са в палитрата', () => expect(SensorKind.values.every((k) => PartLib.all.containsKey(k.name)), isTrue));
}
