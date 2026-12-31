import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:physilab/catalog/entry.dart';
import 'package:physilab/catalog/registry.dart';
import 'package:physilab/circuit_solver/engine.dart';
import 'package:physilab/electronics/circuit_sim.dart';
import 'package:physilab/electronics/netlist.dart';
import 'package:physilab/electronics/spice.dart';
import 'package:physilab/electronics/topology.dart';

/// Схеми, които ngspice решава независимо (tool/reference/spice_reference.py).
final cases = {
  'divider': net('''
    U1 battery 0,0 a 0 ; U=9 r=0.5
    R1 resistor 10,0 a b ; R=1000
    R2 resistor 20,0 b 0 ; R=2200
    J1 idc 30,0 b 0 ; I=0.001'''),
  'diodes': net('''
    U1 vdc 0,0 a 0 ; U=12
    R1 resistor 10,0 a b ; R=470
    D1 diode 20,0 b c
    DZ1 zener 30,0 0 c ; Uz=5.1'''),
  'bjt': net('''
    U1 vdc 0,0 v 0 ; U=9
    R1 resistor 10,0 v b ; R=220000
    R2 resistor 20,0 v c ; R=1000
    Q1 npn 30,0 c b e ; β=150
    R3 resistor 40,0 e 0 ; R=100'''),
  'gp': net('''
    U1 vdc 0,0 v 0 ; U=9
    R1 resistor 10,0 v b ; R=220000
    R2 resistor 20,0 v c ; R=1000
    Q1 npnGP 30,0 c b 0'''),
  'mos': net('''
    U1 vdc 0,0 v 0 ; U=12
    R1 resistor 10,0 v g ; R=100000
    R2 resistor 20,0 g 0 ; R=47000
    R3 resistor 30,0 v d ; R=1000
    M1 nmos 40,0 d g 0 ; K=0.02 Ut=2 λ=0.01
    J1 njfet 50,0 v 0 s ; Idss=0.01 Up=-3 λ=0.01
    R4 resistor 60,0 s 0 ; R=1000'''),
  'controlled': net('''
    U1 vdc 0,0 a 0 ; U=2
    E1 vcvs 10,0 a 0 b 0 ; k=3
    G1 vccs 25,0 b 0 c 0 ; k=0.002
    R1 resistor 40,0 b 0 ; R=1000
    R2 resistor 50,0 c 0 ; R=500'''),
};

void main() {
  test('числа с наставки', () {
    for (final (s, v) in [
      ('4.7k', 4700.0),
      ('100n', 1e-7),
      ('1MEG', 1e6),
      ('3m', 3e-3),
      ('2.2uF', 2.2e-6),
      ('1e-3', 1e-3),
      ('-5V', -5.0),
      ('10kOhm', 1e4),
    ]) {
      expect(spiceNumber(s), closeTo(v, v.abs() * 1e-12), reason: s);
    }
    expect(spiceNumber('abc'), isNull);
    expect(spiceNumber('2k2'), isNull);
  });

  final out = Platform.environment['SPICE_OUT'];
  if (out != null) {
    test('запис за ngspice', () => File(out).writeAsStringSync(jsonEncode({for (final e in cases.entries) e.key: toSpice(e.value).text})));
    return;
  }
  final ref = jsonDecode(File('test/fixtures/spice_reference.json').readAsStringSync()) as Map<String, dynamic>;
  for (final e in cases.entries) {
    test('${e.key}: ngspice решава изнесения списък със същите потенциали', () {
      final r = ref[e.key] as Map<String, dynamic>, x = toSpice(e.value);
      expect(x.warnings, isEmpty);
      expect(x.text, r['text']);
      final v = CircuitSim(e.value).dc().v;
      (r['v'] as Map).forEach((n, u) => expect(v[int.parse(n as String)], closeTo((u as num).toDouble(), 1e-3 + 1e-3 * u.abs()), reason: 'възел $n'));
    });
  }

  test('кръгов запис: всички готови схеми от каталога, които се изнасят без предупреждение', () {
    var n = 0, skipped = 0;
    for (final e in Registry.all) {
      for (final d in e.demos.whereType<CircuitDemo>()) {
        final s = d.build(), x = toSpice(s, title: e.id);
        if (x.warnings.isNotEmpty) {
          skipped++;
          continue;
        }
        final back = fromSpice(x.text);
        final a = CircuitSim(s), b = CircuitSim(back.schematic), ta = Topology(s), tb = Topology(back.schematic);
        void same(Snapshot p, Snapshot q, String what) {
          for (final part in s.parts.where((p) => p.type != 'gnd')) {
            final other = back.schematic.parts.where((o) => o.id == part.id || o.id.substring(1) == part.id).firstOrNull;
            if (other == null || other.def.pins.length != part.def.pins.length) continue;
            // Елемент със собствено съпротивление става два елемента.
            if (x.text.contains('${other.id}_r ')) continue;
            for (var k = 0; k < part.def.pins.length; k++) {
              final u = p.v[ta.nodeAt[part.pin(k)]!], w = q.v[tb.nodeAt[other.pin(k)]!];
              expect(w, closeTo(u, 1e-3 + 2e-3 * u.abs()), reason: '${e.id} $what ${part.id}.$k\n${x.text}');
            }
          }
        }

        final Snapshot da;
        try {
          da = a.dc();
        } on CircuitError {
          continue;
        }
        same(da, b.dc(), 'DC');
        n++;
      }
    }
    expect(n, greaterThan(100), reason: 'пропуснати $skipped');
  });

  test('преходен процес след внасяне', () {
    final s = net('''
      U1 pulse 0,0 a 0 ; U=5 f=1000 D=0.4
      R1 resistor 10,0 a b ; R=1000
      C1 capacitor 20,0 b 0 ; C=1e-7
      L1 inductor 30,0 b c ; L=0.01 r=5
      R2 resistor 40,0 c 0 ; R=500''');
    final q = fromSpice(toSpice(s).text).schematic;
    final a = CircuitSim(s), b = CircuitSim(q);
    final x = a.transient(const TranSetup(2e-3, steps: 2000)), y = b.transient(const TranSetup(2e-3, steps: 2000));
    var worst = 0.0;
    for (var i = 0; i < x.length; i++) {
      worst = max(worst, (a.stateOf('C1', x[i]).u - b.stateOf('C1', y[i]).u).abs());
    }
    expect(worst, lessThan(.01));
  });

  test('грешките сочат реда и причината', () {
    void bad(String s, int line, String word) =>
        expect(() => fromSpice(s), throwsA(isA<SpiceError>().having((e) => e.line, 'ред', line).having((e) => e.text.en, 'причина', contains(word))));
    bad('t\nR1 a 0 1k\nX1 a 0 amp\n', 3, 'not supported');
    bad('t\nD1 a 0 DX\n', 2, 'missing');
    bad('t\nR1 a 0 abc\n', 2, 'not a number');
    bad('t\nR1 a 0 1k\nR1 a 0 2k\n', 3, 'repeated');
    bad('t\nR1 a b 1k\n', 0, 'ground');
    bad('t\n.include x.lib\n', 2, 'not supported');
    bad('t\nV1 a 0 PWL(0 0 1 1)\n', 2, 'PWL');
  });

  test('внасяне на ръчно написан файл с коментари, продължения и .tran', () {
    final r = fromSpice('''Усилвател
* коментар
VCC vcc 0 12 ; захранване
V1 in 0 SIN(0 10m 1k)
C1 in b 1u
R1 vcc b 100k
R2 b 0
+ 22k
RC vcc out 4.7k \$ колектор
RE e 0 1k
Q1 out b e BC
.model BC NPN(IS=1e-14 BF=200 VAF=100 RB=10)
.tran 1u 5m
.end
R9 ignored 0 1''');
    expect(r.schematic.parts.length, 9); // осем елемента и маса
    expect(r.warnings.map((w) => w.en).join('\n'), allOf(contains('.tran'), contains('RB')));
    final s = CircuitSim(r.schematic).dc(), i = CircuitSim(r.schematic).stateOf('RE', s).u;
    expect(i, closeTo(1.3, .3));
  });
}
