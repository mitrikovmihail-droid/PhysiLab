// Диагностичен вариант на test/solver/spice_test.dart със синхронна интерполация.
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:physilab/catalog/entry.dart';
import 'package:physilab/catalog/registry.dart';
import 'package:physilab/electronics/circuit_sim.dart';

/// Сравнение на изчислителното ядро с ngspice – независим решавател.
/// Еталоните са получени с `tool/spice/export.dart` и `tool/spice/run.py`.
/// Отклонението се отнася към най-голямото напрежение във веригата.
void main() {
  final ref = (jsonDecode(
    File('docs/audit-3.1.0/ng.json').readAsStringSync(),
  ) as Map).cast<String, dynamic>();

  /// Допуск: DC и AC – точност на решението; преходен процес – грешка на
  /// интегрирането в двата решавателя (около фронтове тя е най-голяма).
  const tol = {'dc': 2e-6, 'ac': 2e-4, 'transient': 1e-2};
  // Свободен генератор: малката честотна грешка се натрупва във фазата след
  // десетки периоди. Сравнява се с осемкратно по-малка стъпка, което доказва
  // сходимостта на метода; самата честота се проверява отделно.
  const refine = {'an.oscillator_0': 8};
  // Мост без обща маса: при запушени диоди общият потенциал на изхода е
  // неопределен, има смисъл само напрежението между изводите му.
  const pair = {'pw.bridge_1': (2, 3)};
  final stats = File('docs/audit-3.1.0/SPICE.tsv').openWrite()
    ..writeln('ID\tрежим\tопит\tотклонение\tпраг\tмясто');
  tearDownAll(stats.close);

  for (final MapEntry(key: name, value: r) in ref.entries) {
    test('$name (${r['mode']})', () {
      final i = name.lastIndexOf('_');
      final d =
          Registry.byId(name.substring(0, i))!
                  .demos[int.parse(name.substring(i + 1))]
              as CircuitDemo;
      final sim = CircuitSim(d.build());
      expect(d.mode.name, r['mode']);
      double num_(Object? v) => (v! as num).toDouble();
      final v = r['v'] as List;
      var worst = 0.0, scale = 1e-6;
      var at = '';
      void cmp(String w, double a, double b) {
        scale = math.max(scale, b.abs());
        if ((a - b).abs() > worst) {
          worst = (a - b).abs();
          at = '$w: наше $a, ngspice $b';
        }
      }

      switch (d.mode) {
        case SimMode.dc:
          final s = sim.dc();
          for (var n = 1; n < sim.topo.nodeCount; n++) {
            cmp('възел $n', s.v[n], num_(v[n - 1]));
          }
        case SimMode.ac:
          final s = sim.ac();
          for (var n = 1; n < sim.topo.nodeCount; n++) {
            cmp('Re възел $n', s.v[n].re, num_(v[2 * n - 2]));
            cmp('Im възел $n', s.v[n].im, num_(v[2 * n - 1]));
          }
        case SimMode.transient:
          final setup = d.tran!(d.build());
          final m = refine[name] ?? 1;
          final run = sim.transient(
            TranSetup(
              setup.tStop,
              steps: setup.steps * m,
              fromDc: setup.fromDc,
            ),
          );
          final pr = pair[name];
          final t = r['t'] as List;
          for (var k = 0; k < t.length; k++) {
            final pos = num_(t[k]) / setup.dt * m;
            final x = pos.floor().clamp(0, run.length - 2);
            for (var n = 1; n < sim.topo.nodeCount; n++) {
              if (pr != null && n == pr.$2) continue;
              final ref = pr != null && n == pr.$1 ? pr.$2 : 0;
              final w =
                  num_((v[k] as List)[n - 1]) -
                  (ref == 0 ? 0 : num_((v[k] as List)[ref - 1]));
              double atSample(int j) => run[j].v[n] - run[j].v[ref];
              cmp(
                't=${t[k]} възел $n',
                atSample(x) + (pos - x) * (atSample(x + 1) - atSample(x)),
                w,
              );
            }
          }
      }
      final e = worst / scale;
      stats.writeln(
        [name, r['mode'], r['try'], e, tol[r['mode']], at].join('\t'),
      );
      expect(e, lessThan(tol[r['mode']]!), reason: at);
    });
  }
}
