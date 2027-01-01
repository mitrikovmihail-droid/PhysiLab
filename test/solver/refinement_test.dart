import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:physilab/catalog/entry.dart';
import 'package:physilab/catalog/registry.dart';
import 'package:physilab/electronics/circuit_sim.dart';
import 'package:physilab/features/demo/session.dart';

/// §1: всяка преходна схема от каталога при стъпка h, h/2 и h/4.
/// Законът за тока и балансът на мощността се проверяват във всяка проба.
/// Напреженията се извеждат от потенциали, така че KVL е изпълнен по построение.
void main() {
  final all = [
    for (final e in Registry.all)
      for (final (j, d) in e.demos.indexed)
        if (d is CircuitDemo && d.mode == SimMode.transient) (e, j, d),
  ];
  test('Каталогът съдържа всички преходни схеми', () => expect(all.length, greaterThanOrEqualTo(80)));
  var caps = 0;
  for (final (e, j, d) in all) {
    test('${e.id}/$j · h, h/2, h/4', () {
      final x = CircuitSession(e, d);
      addTearDown(x.dispose);
      final s = x.rt.setup!, sim = x.rt.sim, nodes = sim.topo.nodeCount;
      final runs = [
        for (final m in [1, 2, 4])
          sim.transient(
            TranSetup(s.tStop, steps: s.steps * m, fromDc: s.fromDc, located: s.located, alignKnownEdges: s.alignKnownEdges, substeps: s.substeps),
          ),
      ];
      var top = 0.0;
      for (final q in runs.expand((r) => r)) {
        final sums = List.filled(nodes, 0.0);
        var power = 0.0;
        for (final (i, part) in x.sch.parts.indexed) {
          for (final (k, c) in q.pins[i].indexed) {
            final n = sim.topo.nodeAt[part.pin(k)]!;
            sums[n] += c;
            power += q.v[n] * c;
          }
        }
        for (var n = 1; n < nodes; n++) {
          top = math.max(top, q.v[n].abs());
          expect(sums[n].abs(), lessThan(1e-9), reason: 't=${q.t}');
        }
        expect(power.abs(), lessThan(1e-6), reason: 't=${q.t}');
      }

      double rms(int a, int b) {
        var sum = 0.0;
        for (var i = 0; i <= s.steps; i++) {
          for (var k = 1; k < nodes; k++) {
            sum += math.pow(runs[a][i << a].v[k] - runs[b][i << b].v[k], 2);
          }
        }
        return math.sqrt(sum / ((s.steps + 1) * nodes));
      }

      var steep = false;
      // Най-голямото излизане извън обвивката на по-фината крива в съседство от 8 проби:
      // допуска изместен фронт, но не и друга стойност.
      var band = 0.0;
      // Обхват на всеки възел: превключване на възел с малко напрежение (напр. изход
      // при късо съединение) също е фронт, макар да е под 10 % от захранването.
      final span = [for (var k = 0; k < nodes; k++) runs[2].map((q) => q.v[k]).reduce(math.max) - runs[2].map((q) => q.v[k]).reduce(math.min)];
      for (var i = 1; i <= s.steps; i++) {
        for (var k = 1; k < nodes; k++) {
          if ((runs[2][i << 2].v[k] - runs[2][(i - 1) << 2].v[k]).abs() > math.min(.1 * top, math.max(.5 * span[k], .01 * top))) steep = true;
          var lo = double.infinity, hi = -lo;
          for (var n = math.max(0, i - 8) << 2; n <= math.min(s.steps, i + 8) << 2; n++) {
            lo = math.min(lo, runs[2][n].v[k]);
            hi = math.max(hi, runs[2][n].v[k]);
          }
          final u = runs[1][i << 1].v[k];
          band = math.max(band, math.max(lo - u, u - hi));
        }
      }
      final e1 = rms(0, 1), e2 = rms(1, 2);
      if (!steep) expect(e2, lessThan(math.max(.62 * e1, 1e-6 * top)), reason: 'гладка схема: грешката намалява поне от първи ред');
      expect(math.min(band, e2), lessThan(.01 * top), reason: 'band=$band rms=$e2 top=$top');

      // Историята на кондензаторите: i·h = C·ΔU по BDF2, а в първата стъпка след
      // събитие – по обратния Ойлер. Без изключения.
      for (final p in x.sch.parts.where((p) => p.type == 'capacitor')) {
        final c = p.p['C']!, h = s.tStop / s.steps / 4, r = runs[2];
        final u = [for (final q in r) sim.stateOf(p.id, q).u];
        var split = 0;
        for (var n = 2; n < r.length; n++) {
          final q = sim.stateOf(p.id, r[n]).cur * h / c;
          final miss = math.min((q - u[n] + u[n - 1]).abs(), (q - 1.5 * u[n] + 2 * u[n - 1] - .5 * u[n - 2]).abs());
          if (miss > 1e-8 * top) split++;
        }
        // При локализирани превключвания стъпката със събитие е съставна.
        expect(split, s.located ? lessThan(r.length ~/ 100) : 0, reason: p.id);
        caps++;
      }
    });
  }
  tearDownAll(() => expect(caps, greaterThan(40)));
}
