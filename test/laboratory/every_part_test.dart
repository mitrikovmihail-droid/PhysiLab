import 'dart:convert';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:physilab/circuit_solver/engine.dart';
import 'package:physilab/electronics/circuit_sim.dart';
import 'package:physilab/electronics/parts.dart';
import 'package:physilab/electronics/schematic.dart';
import 'package:physilab/laboratory/lab_model.dart';

/// Изпитвана схема: всеки извод е свързан през отделен резистор към 5 V, 2 V
/// или маса. Далечните резистори изключват случайно докосване при завъртане.
Schematic bench(String type, int rot) {
  final s = Schematic()
    ..add('GND', 'gnd', 2000, 3001)
    ..add('V5', 'vdc', 2000, 2003, rot: 1, p: {'U': 5})
    ..add('V2', 'vdc', 2300, 2011, rot: 1, p: {'U': 2})
    ..add('X', type, 0, 0, rot: rot)
    ..wire('2000,2005 2000,3001')
    ..wire('2300,2013 2000,3001');
  final x = s.part('X');
  for (var k = 0; k < x.def.pins.length; k++) {
    final p = x.pin(k), at = GP(700 + 37 * k, 1009 + 53 * k);
    s
      ..add('Z$k', 'resistor', at.x, at.y, p: {'R': k < 2 ? 100 : 1000.0 * (k + 1)})
      ..wire('${p.x},${p.y} ${at.x - 2},${at.y}')
      ..wire('${at.x + 2},${at.y} ${const ['2000,2001', '2000,3001', '2300,2009'][k % 3]}');
  }
  return s;
}

/// Моментни стойности на изпитвания елемент в покой и в преходен процес.
List<PartState> probe(Schematic s, String type) {
  final sim = CircuitSim(s), i = sim.indexOf('X');
  final out = <PartState>[];
  void check(Snapshot q) {
    final sums = List.filled(sim.topo.nodeCount, 0.0);
    var power = 0.0, scale = 1e-9;
    for (final (k, p) in s.parts.indexed) {
      for (final (j, c) in q.pins[k].indexed) {
        final node = sim.topo.nodeAt[p.pin(j)]!;
        expect(c.isFinite && q.v[node].isFinite, isTrue, reason: '$type ${p.id}');
        sums[node] += c;
        power += c * q.v[node];
        scale = max(scale, c.abs());
      }
    }
    // Скритото захранване на идеалния ОУ и компаратора се затваря през масата.
    for (final r in sums.skip(1)) {
      expect(r.abs(), lessThan(1e-7 + 1e-6 * scale), reason: '$type: възел');
    }
    if (!const {'opamp', 'comparator'}.contains(type)) {
      expect(sums[0].abs(), lessThan(1e-6 + 1e-6 * scale), reason: '$type: маса');
    }
    // Телеген: сумата на всички мощности е нула при всяка дадена проба.
    expect(power.abs(), lessThan(1e-5 + 1e-5 * scale), reason: '$type: мощност');
    out.add(sim.state(i, q));
  }

  check(sim.dc());
  for (final q in sim.transient(const TranSetup(2e-3, steps: 40))) {
    check(q);
  }
  return out;
}

void main() {
  test('Палитрата съдържа целия обявен списък', () => expect(PartLib.all.length, greaterThanOrEqualTo(111)));
  for (final type in PartLib.all.keys.where((t) => t != 'gnd')) {
    test('$type · решение, баланс, завъртане, запис и възстановяване', () {
      final base = probe(bench(type, 0), type);
      void same(List<PartState> other, String what) {
        expect(other.length, base.length);
        for (var t = 0; t < base.length; t++) {
          for (var k = 0; k < base[t].v.length; k++) {
            expect(other[t].v[k], closeTo(base[t].v[k], 1e-6 + 1e-6 * base[t].v[k].abs()), reason: '$type $what: U$k');
            expect(other[t].i[k], closeTo(base[t].i[k], 1e-7 + 1e-5 * base[t].i[k].abs()), reason: '$type $what: I$k');
          }
        }
      }

      for (var r = 1; r < 4; r++) {
        same(probe(bench(type, r), type), '${90 * r}°');
      }
      final s = bench(type, 1), text = jsonEncode(s.toJson());
      final again = Schematic.fromJson(jsonDecode(text) as Map<String, dynamic>);
      expect(jsonEncode(again.toJson()), text);
      same(probe(again, type), 'запис');

      final m = LabModel();
      final a = m.addPart(type, const GP(4, 4)), b = m.addPart('resistor', const GP(4, 4));
      m
        ..connect(a.pin(0), b.pin(0))
        ..select(a.id)
        ..rotate();
      final json = jsonEncode(m.toJson());
      final back = LabModel()..restore(jsonDecode(json) as Map<String, dynamic>);
      expect(jsonEncode(back.toJson()), json);
      m
        ..undo()
        ..undo()
        ..redo()
        ..redo();
      expect(jsonEncode(m.toJson()['sch']), jsonEncode((jsonDecode(json) as Map)['sch']));
      m.dispose();
      back.dispose();
    });
  }
}
