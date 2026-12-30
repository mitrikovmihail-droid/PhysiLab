import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:physilab/app/app_state.dart';
import 'package:physilab/storage/store.dart';
import 'package:physilab/catalog/entry.dart';
import 'package:physilab/catalog/registry.dart';
import 'package:physilab/circuit_solver/semiconductors.dart';
import 'package:physilab/electronics/schematic.dart';
import 'package:physilab/laboratory/lab_model.dart';

class Slow implements Store {
  @override
  Object? read(String key) => null;
  @override
  Future<void> write(String key, Object? value) async {
    await Future<void>.delayed(const Duration(milliseconds: 10));
  }
}

void main() {
  Entry entry(String id) => Registry.byId(id)!;
  SceneDemo scene(String id) => entry(id).demos.first as SceneDemo;
  final ref = jsonDecode(File('test/fixtures/reference.json').readAsStringSync()) as Map;
  test('F2: начална скорост нула', () {
    final d = scene('wv.damped');
    expect(d.resolved(d.compute({})).any((s) => s.formula?.contains('sin') ?? false), isTrue);
  });
  test('F3: квадрант на фазата', () {
    final d = scene('wv.forced'), v = d.compute({'b': 2, 'ω': 6});
    expect(v['φ'] * 180 / pi, closeTo(129.806, .001));
    expect(d.resolved(v).any((s) => s.formula?.contains('atan2') ?? false), isTrue);
  });
  test('F4: двупосочен варистор', () {
    for (final a in [30.0, 29.5]) {
      for (final v in [-22.0, 0.0, 22.0]) {
        expect(VaristorModel.i({'U1': 22, 'α': a}, v), closeTo(v.sign * .001, 1e-12));
      }
    }
    expect(entry('cp.varistor').formula, contains('sgn'));
  });
  test('F5: квантоване и насищане', () {
    for (final n in [2, 4, 8]) {
      final maxCode = (1 << n) - 1;
      for (final x in [-1.0, 0.0, 1 - 1e-10, 1.0, 1.01, maxCode * 1.0, maxCode + 1.0]) {
        final v = scene('an.adc').compute({'U_i': x * 5 / (1 << n), 'U_r': 5, 'N': n.toDouble()});
        expect(v['n'], x.floor().clamp(0, maxCode));
      }
    }
    expect(entry('an.adc').formula, contains('clamp'));
  });
  test('F6: MCU', () {
    expect(scene('cb.mcu').compute({'T': 42})['n'], 86);
    expect(entry('cb.mcu').formula, contains('⌊'));
  });
  test('F7: загуба на устойчивост', () {
    final d = scene('ad.lorenz'), v = d.compute({'σ': 10, 'ρ': 28});
    expect(v['ρ_H'], closeTo(24.736842, .00001));
    expect(d.resolved(v).last.note?.en, isNot(contains('– chaotic motion')));
  });
  test('F8: тройно повторение', () {
    expect(ref['cd.parity/1'][0]['out']['P'], closeTo(.028, 1e-12));
  });
  test('F9: валидни входове', () {
    for (final r in ref['fl.surface/0']) {
      expect(r['in']['ρ'], greaterThanOrEqualTo(600));
    }
  });
  for (final type in ['solar', 'idc']) {
    test('F10: $type', () {
      final m = LabModel(), p = m.addPart(type, const GP(0, 0));
      addTearDown(m.dispose);
      m
        ..connect(p.pin(0), p.pin(1))
        ..power(true);
      expect(m.snap!.pins.first.first.abs(), closeTo(type == 'solar' ? 2.99970003 : .01, 1e-7));
      expect(m.issues.first.text.bg, isNot(contains('не тече ток')));
      expect(m.issues.first.text.en, isNot(contains('no current')));
    });
  }
  test('F11: изчаква записа', () async {
    final Object result = AppState(Slow()).saveCircuit('a', {});
    expect(result, isA<Future<String>>());
    await (result as Future<String>);
  });
  test('F15: AC мощност', () => expect(entry('mt.wattmeter').src, contains('up2:15')));
}
