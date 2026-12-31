import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:physilab/catalog/kit.dart';
import 'package:physilab/electronics/parts.dart';
import 'package:physilab/laboratory/acquisition.dart';
import 'package:physilab/laboratory/lab_model.dart';

import '../solver/node_balance_test.dart' show residual;

void main() {
  test('Hann и интерполация на фронтовете, независимо зададени тонове', () {
    final y = List.generate(1024, (i) => .7 + 3 * sin(2 * pi * 32 * i / 1024) + .4 * cos(2 * pi * 48 * i / 1024));
    final a = Acquisition.spectrum(y);
    expect(a[0], closeTo(.7, 1e-10));
    expect(a[32], closeTo(3, 1e-9));
    expect(a[48], closeTo(.4, 1e-10));
    expect(Acquisition.frequency(List.generate(2048, (i) => math.sin(2 * pi * 10.1 * i / 2048)), 0, 1 / 2048), closeTo(10.1, .0001));
    expect(Acquisition.frequency([1, 1, 1], .5, .1), isNull);
  });
  test('Форма, фаза и изходен импеданс', () {
    final p = PartLib.of('signalGen').defaults;
    expect(signalGeneratorWave(p, .0025), closeTo(4.5, 1e-12));
    p['shape'] = 1;
    expect(signalGeneratorWave(p, .0075), .5);
    p['shape'] = 2;
    expect(signalGeneratorWave(p, .005), 4.5);
    p['φ'] = 180;
    expect(signalGeneratorWave(p, 0), 4.5);
    final lab = LabModel(
      initial: loop(r('R', 50), type: 'signalGen', p: p),
    )..power(true);
    addTearDown(lab.dispose);
    expect(lab.fault, isNull);
    expect(lab.live!.sim.stateOf('R', lab.snap!).u, closeTo(2.25, .0001));
  });
  test('Ω на пасивен товар, забрана при втори източник', () {
    for (final k in ['ohmmeter', 'multimeter']) {
      final lab = LabModel(
        initial: loop(r('R', 2000), type: k, p: k == 'multimeter' ? {'mode': 2} : {}),
      )..power(true);
      addTearDown(lab.dispose);
      expect(lab.fault, isNull);
      final st = lab.live!.sim.stateOf('U', lab.snap!);
      expect(-st.u / st.cur, closeTo(2000, 1e-4));
      expect(lab.instrument(st), k == 'ohmmeter' ? contains('kΩ') : 'OL');
      final bad = LabModel(initial: loop(El('X', k, k == 'multimeter' ? {'mode': 2} : {})));
      addTearDown(bad.dispose);
      expect(bad.issues.any((i) => i.level == IssueLevel.error), isTrue);
    }
  });
  test('Реален сигнал и показания в лабораторията', () {
    for (final k in ['counter', 'scope', 'logic', 'probe', 'spectrum', 'multimeter']) {
      final lab = LabModel(
        initial: loop(El('X', k, {}), type: 'signalGen', p: {}),
      )..power(true);
      addTearDown(lab.dispose);
      for (var i = 0; i < 580; i++) {
        lab.advance(1 / 60, budgetMs: 1e9);
      }
      expect(lab.fault, isNull, reason: k);
      expect(residual(lab.live!.sim, lab.snap!), lessThan(1e-7));
      final st = lab.live!.sim.stateOf('X', lab.snap!);
      if (k == 'probe') {
        expect(st.type.extras!(st).first.value, closeTo(st.u / 10, 1e-12));
      } else {
        final info = lab.instrument(st)!;
        expect(
          info,
          contains(switch (k) {
            'counter' => '100',
            'spectrum' => 'Hann',
            'multimeter' => 'RMS',
            _ => '↑',
          }),
          reason: info,
        );
      }
    }
  });
  test('Подписана мощност и товар на намотките', () {
    final s = Schematic()
      ..add('W', 'wattmeter', 6, 2)
      ..add('U', 'vdc', 0, 4, rot: 1, p: {'U': 10})
      ..add('R', 'resistor', 12, 4, rot: 1, p: {'R': 100})
      ..wire('0,2 0,0 2,0')
      ..wire('8,0 12,0 12,2')
      ..wire('0,6 0,8 8,8')
      ..wire('2,0 4,0')
      ..wire('8,8 12,8 12,6')
      ..wire('4,4 2,4 2,0')
      ..wire('8,4 8,8');
    final m = LabModel(initial: s)..power(true);
    addTearDown(m.dispose);
    expect(m.fault, isNull);
    final st = m.live!.sim.stateOf('W', m.snap!);
    expect(st.type.extras!(st).first.value, closeTo(100 / 100.01, 1e-8));
    expect(residual(m.live!.sim, m.snap!), lessThan(1e-7));
  });
}
