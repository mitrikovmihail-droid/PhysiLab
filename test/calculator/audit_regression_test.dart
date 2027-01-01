import 'dart:math' as math;
import 'dart:ui' show Canvas, PictureRecorder;

import 'package:flutter_test/flutter_test.dart';
import 'package:physilab/app/app_state.dart';
import 'package:physilab/calculator/spec.dart';
import 'package:physilab/storage/store.dart';
import 'package:physilab/features/demo/session.dart';
import 'package:physilab/visualizations/pen.dart' show RenderQuality;
import 'package:physilab/catalog/entry.dart';
import 'package:physilab/catalog/registry.dart';
import 'package:physilab/core/formula_ast.dart';

void main() {
  test('F01: signed velocity is not scalar speed', () {
    final d = Registry.byId('mech.newton1')!.demos.first as SceneDemo;
    final v = d.compute({'v_0': 2, 'm': 2, 'F': -4});
    expect(v['v'], -2);
    expect(d.outs.singleWhere((o) => o.key == 'v').name.en, contains('velocity'));
  });

  test('F02: both negative drawable bounds are inclusive', () {
    final q = CalcQuantity(
      const FSym('F', null, 'F'),
      const Tx('сила', 'force'),
      'N',
      -3,
      spec: const PSpec('F', Tx('сила', 'force'), 'N', -3, -4, -2),
    );
    expect(q.drawable(-4), isTrue);
    expect(q.drawable(-2), isTrue);
    expect(q.drawable(-4.01), isFalse);
    expect(q.drawable(-1.99), isFalse);
  });

  test('F05: matched balun has unique positive root', () {
    final sp = FormulaSpec.byId['ln.balun/Γ']!;
    final s = sp.solve('R', {'Γ': 0, 'Z_2': 300});
    expect(s.ok, isTrue);
    expect(s.roots, hasLength(1));
    expect(s.roots.single.value, closeTo(300, 1e-8));
  });

  test('F05: heat-pipe horizontal state is a valid zero height pressure root', () {
    final sp = FormulaSpec.byId['cp.heatpipe/Q']!;
    final known = {for (final q in sp.quantities) q.key: q.value}..remove('h');
    final s = sp.solve('h', known);
    expect(s.ok, isTrue);
    expect(s.roots.any((r) => r.value.abs() < 1e-10), isTrue);
  });

  test('F06: Fresnel inverse uses physical refraction angle', () {
    final beta = math.asin(math.sin(math.pi / 4) / 1.52);
    final d = Registry.byId('op.fresneleq')!.demos.first as SceneDemo;
    final v = d.compute({'n_1': 1, 'n_2': 1.52, 'α': math.pi / 4});
    for (final pol in ['r_s', 'r_p']) {
      final sp = FormulaSpec.byId['op.fresneleq/$pol']!;
      final known = {
        for (final q in sp.quantities)
          if (q.key != 'β') q.key: v[q.key],
      };
      final s = sp.solve('β', known);
      expect(s.ok, isTrue, reason: pol);
      expect(s.roots, hasLength(1), reason: pol);
      expect(s.roots.single.value, closeTo(beta, 1e-8), reason: pol);
      expect(sp.solve(pol, {...known, 'β': -beta}).error, CalcError.range);
    }
  });

  test('CC/CV starts from zero charge at immediately voltage-limited input', () {
    final d = Registry.byId('pw.charger')!.demos.first as SceneDemo;
    final v = d.compute({'I_0': 5, 'R': .4, 'U_m': 4, 'τ': 0});
    expect(v['z_1'], 0);
    expect(v['t_1'], 0);
    expect(v['z'], closeTo(0, 1e-14));
    expect(v['i'], closeTo(2.5, 1e-12));
    expect(v['u'], 4);
    expect(d.params.singleWhere((p) => p.key == 'U_m').max, 4.2);
    for (final t in [0.0, 1, 300, 3600, 28800]) {
      final v = d.compute({'I_0': 5, 'R': .4, 'U_m': 4.2, 'τ': t.toDouble()});
      expect(v['z'], inInclusiveRange(0, 1));
      expect(v['i'], inInclusiveRange(0, 5));
    }
  });

  test('scaled calculator inputs use absolute physical values', () {
    final amdahl = FormulaSpec.byId['cb.amdahl/S']!;
    final percent = amdahl.quantity('p');
    expect(percent.unit0.symbol, '%');
    expect(toUnit(percent.value, percent.unit0), closeTo(90, 1e-12));
    expect(fromUnit(90, percent.unit0), closeTo(.9, 1e-12));
    expect(amdahl.solve('S', {'p': fromUnit(90, percent.unit0), 'N': 8}).roots.single.value, closeTo(1 / (.1 + .9 / 8), 1e-9));
    expect(amdahl.solve('S', {'p': 1.01, 'N': 8}).error, CalcError.range);
    final accu = FormulaSpec.of('ps.accumulator').firstWhere((s) => s.quantities.any((q) => q.key == 'Q' && q.spec?.unit == 'mA·h'));
    final capacity = accu.quantity('Q');
    expect(toUnit(capacity.value, capacity.unit0), closeTo(capacity.spec!.def, 1e-10));
    expect(fromUnit(3000, capacity.unit0), closeTo(10800, 1e-9));
  });

  test('servo, stepper, variable capacitor use radians internally', () {
    final servo = FormulaSpec.byId['me.servo/α']!;
    final a = servo.solve('α', {'t_p': .0015}).roots.single.value;
    expect(a, closeTo(math.pi / 4, 1e-12));
    expect(toUnit(a, servo.result.unit0), closeTo(45, 1e-10));
    final stepper = FormulaSpec.byId['me.stepper/α']!;
    expect(toUnit(stepper.solve('α', {'N': 200}).roots.single.value, stepper.result.unit0), closeTo(1.8, 1e-10));
    final varcap = FormulaSpec.byId['cp.varcap/S']!;
    final phi = varcap.quantity('φ');
    expect(fromUnit(100, phi.unit0), closeTo(100 * math.pi / 180, 1e-12));
    expect(varcap.solve('S', {'φ': fromUnit(100, phi.unit0), 'r': .02}).roots.single.value, closeTo(.02 * .02 * 100 * math.pi / 360, 1e-12));
  });

  test('old stored angles migrate once without altering unrelated data', () async {
    final store = MemoryStore();
    await store.write('params/me.servo/0', {'θ_0': 90, 'K': .5});
    await store.write('params/cp.varcap/0', {'φ': 100, 'r': .02});
    await store.write('params/me.stepper/0', {'f': 400});
    await store.write('params/me.servo/1', {'t_p': .0015});
    final app = AppState(store);
    final old = app.savedParams('me.servo/0');
    expect(old['θ_0'], closeTo(math.pi / 2, 1e-12));
    expect(old['K'], .5);
    expect(app.savedParams('cp.varcap/0')['φ'], closeTo(100 * math.pi / 180, 1e-12));
    app.saveParams('me.servo/0', old);
    expect(AppState(store).savedParams('me.servo/0')['θ_0'], closeTo(math.pi / 2, 1e-12));
    expect(AppState(store).savedParams('me.servo/0').keys, unorderedEquals(['θ_0', 'K']));
    expect(AppState(store).savedParams('me.stepper/0'), {'f': 400});
    expect(AppState(store).savedParams('me.servo/1'), {'t_p': .0015});
  });

  test('Smith chart full reflection is 100 percent', () {
    final d = Registry.byId('mt.vna')!.demos[1] as SceneDemo;
    expect(d.compute({'R': 0, 'X': 0, 'Z_0': 50})['P_r'], closeTo(100, 1e-10));
    expect(d.compute({'R': 50, 'X': 0, 'Z_0': 50})['P_r'], 0);
  });

  test('explicit domain exclusions do not return misleading negative engineering values', () {
    SceneDemo scene(String id) => Registry.byId(id)!.demos.first as SceneDemo;
    final gap = scene('ps.sparkgap');
    final gv = gap.compute({'p': 5000, 'd': .00005, 'γ': .01});
    expect(gv['U_b'].isNaN && gv['E'].isNaN, isTrue);
    expect(gv.unavailable.keys, containsAll(['U_b', 'E']));
    expect(gap.resolved(gv).where((q) => !q.lawOnly && q.resultKey == 'U_b'), isEmpty);
    expect(FormulaSpec.byId['ps.sparkgap/U_b']!.solve('U_b', {'p': 5000, 'd': .00005, 'γ': .01}).error, CalcError.domain);
    expect(gap.compute({})['U_b'], greaterThan(0));
    expect(FormulaSpec.byId['ps.sparkgap/U_b']!.solve('p', {'U_b': -1, 'd': .00005, 'γ': .01}).ok, isFalse);
    final put = scene('sd.put'), pv = put.compute({'U': 5, 'R_1': 1000, 'R_2': 1e6});
    expect(pv['T'].isNaN && pv.unavailable.containsKey('T'), isTrue);
    expect(put.compute({})['T'], greaterThan(0));
    final fuel = scene('ps.fuelcell'), fv = fuel.compute({'i': 14000, 'A': .1, 'j': .01, 'r': .00004, 'L': 14500});
    for (final k in ['U', 'P', 'η']) {
      expect(fv[k].isNaN && fv.unavailable.containsKey(k), isTrue, reason: k);
    }
    expect(fuel.compute({})['P'], greaterThan(0));
    final loop = scene('ln.loop'), lv = loop.compute({'f': 30e6, 'D': 1.3});
    expect(lv['R'].isNaN && lv['G'].isNaN, isTrue);
    expect(lv.unavailable.keys, containsAll(['R', 'G']));
    expect(loop.compute({'f': .5e6})['R'], greaterThan(0));
    for (final (id, params) in [
      ('ps.sparkgap', {'p': 5000.0, 'd': .00005, 'γ': .01}),
      ('sd.put', {'U': 5.0, 'R_1': 1000.0, 'R_2': 1e6}),
      ('ps.fuelcell', {'i': 14000.0, 'A': .1, 'j': .01, 'r': .00004, 'L': 14500.0}),
      ('ln.loop', {'f': 30e6, 'D': 1.3}),
    ]) {
      final session = SceneSession(Registry.byId(id)!, scene(id))..importParams(params);
      for (final t in [0.0, .37, 2.9]) {
        session.controller.seek(t);
        final recorder = PictureRecorder();
        session.paint(Canvas(recorder), labels: true, q: const RenderQuality());
        recorder.endRecording().dispose();
      }
      session.dispose();
    }
  });

  test('affine temperature unit offset is retained', () {
    final q = CalcQuantity(
      const FSym('T', null, 'T'),
      const Tx('температура', 'temperature'),
      'K',
      298.15,
      spec: const PSpec('T', Tx('температура', 'temperature'), 'K', 298.15, 0, 1000),
    );
    final c = q.units.firstWhere((u) => u.symbol == '°C');
    expect(toUnit(298.15, c), closeTo(25, 1e-10));
    expect(fromUnit(25, c), closeTo(298.15, 1e-10));
  });

  test('F09: ESP8266 packet time uses bit rate, not carrier frequency', () {
    final demo = Registry.byId('cb.esp8266')!.demos.first as SceneDemo;
    expect(demo.params.singleWhere((p) => p.key == 'R').unit, 'Mbit/s');
    expect(demo.compute({'L': 64, 'R': 1e7})['t'], closeTo(73.6e-6, 1e-12));
  });
}
