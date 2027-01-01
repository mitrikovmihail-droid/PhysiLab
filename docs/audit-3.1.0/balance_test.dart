import 'dart:io';
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:physilab/catalog/entry.dart';
import 'package:physilab/catalog/registry.dart';
import 'package:physilab/features/demo/session.dart';
import 'package:physilab/calculator/spec.dart';

void main() {
  test('Баланс, възпроизводимост, скали', () async {
    final dir = Directory('docs/audit-3.1.0');
    final b = File('${dir.path}/BALANCE.tsv').openWrite()
      ..writeln(
        'ID\tсъстояния\tмакс_KCL_A\tмакс_баланс_W\tмакс_ток_A\tмакс_мощност_W\tплаващи',
      );
    final l = File('${dir.path}/LOGIC.tsv').openWrite()
      ..writeln('ID\tстимули\tизходни_думи\tповторяемост');
    for (final e in Registry.all) {
      for (final (j, d) in e.demos.indexed) {
        final id = '${e.id}/$j';
        if (d is CircuitDemo) {
          final x = CircuitSession(e, d);
          try {
            final sim = x.rt.sim;
            final frames =
                x.rt.run ??
                [
                  for (final t in [0.0, .001, .017, .127, 1.7])
                    x.rt.snapshotAt(t),
                ];
            double worst = 0, power = 0, ma = 0, mw = 0;
            for (final s in frames) {
              final currents = List<double>.filled(s.v.length, 0);
              double total = 0, abs = 0;
              for (final (i, p) in x.sch.parts.indexed) {
                for (final (a, current) in s.pins[i].indexed) {
                  final node = sim.topo.nodeAt[p.pin(a)]!;
                  currents[node] += current;
                  ma = math.max(ma, current.abs());
                  final w = current * s.v[node];
                  total += w;
                  abs += w.abs();
                }
              }
              for (final c in currents.skip(1)) {
                worst = math.max(worst, c.abs());
              }
              power = math.max(power, total.abs());
              mw = math.max(mw, abs);
            }
            b.writeln(
              [
                id,
                frames.length,
                worst,
                power,
                ma,
                mw,
                sim.ties.length,
              ].join('\t'),
            );
          } finally {
            x.dispose();
          }
        } else if (d is LogicDemo) {
          final c = d.build();
          final patterns = [
            if (d.script.isNotEmpty) ...d.script,
            for (var n = 0; n < 1 << math.min(8, c.inputs.length); n++)
              {
                for (final (i, k) in c.inputs.indexed)
                  k: n & (1 << (i % 8)) != 0,
              },
          ];
          List<String> run() {
            c.reset();
            return [
              for (final p in patterns)
                (() {
                  c.apply(p);
                  return c.outputs
                      .map((key) => c.nets[key]! ? '1' : '0')
                      .join();
                })(),
            ];
          }

          final y = run();
          l.writeln(
            [
              id,
              y.length,
              y.toSet().length,
              y.join(',') == run().join(','),
            ].join('\t'),
          );
        }
      }
    }
    await b.close();
    await l.close();
    final units = File('${dir.path}/UNITS.tsv').openWrite()
      ..writeln('ID\tвеличина\tединица\tмножител\tотместване\tгрешка');
    for (final f in FormulaSpec.all) {
      for (final q in f.quantities) {
        for (final u in q.units) {
          final x = q.value;
          final y = (x - u.offset) / u.factor;
          units.writeln(
            [
              f.id,
              q.key,
              u.symbol,
              u.factor,
              u.offset,
              (y * u.factor + u.offset - x).abs(),
            ].join('\t'),
          );
        }
      }
    }
    await units.close();
  }, timeout: const Timeout(Duration(minutes: 15)));
}
