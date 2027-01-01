import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:physilab/catalog/entry.dart';
import 'package:physilab/catalog/registry.dart';
import 'package:physilab/electronics/circuit_sim.dart';

import 'export.dart' show exportCatalog;

void requireCoverage(Set<String> expected, Iterable<String> actual) {
  final supplied = actual.toSet();
  if (expected.isEmpty || expected.difference(supplied).isNotEmpty || supplied.difference(expected).isNotEmpty) {
    throw StateError('Reference IDs do not match the current exported catalogue.');
  }
}

/// Mandatory independent release check with a fresh identical-model export:
/// REF=/path/to/fresh.json flutter test tool/spice/synchronized_test.dart
/// This does not accept a min/max time window or altered CJO/solver tolerances.
void main() {
  final path = Platform.environment['REF'];
  if (path == null) throw StateError('Set REF to a fresh independent reference generated from the same model.');
  final ref = (jsonDecode(File(path).readAsStringSync()) as Map).cast<String, dynamic>();
  if (ref.isEmpty) throw StateError('Fresh independent reference must not be empty.');
  final dir = Directory.systemTemp.createTempSync('physilab-manifest-');
  try {
    exportCatalog(dir);
    final manifest = jsonDecode(File('${dir.path}/manifest.json').readAsStringSync()) as List;
    final expected = {
      for (final row in manifest)
        if (row['status'] == 'exported' && row['analyticalOnly'] != true) row['id'] as String,
    };
    requireCoverage(expected, ref.keys);
    for (final id in expected) {
      final deck = File('${dir.path}/$id.cir').readAsStringSync();
      final meta = jsonDecode(File('${dir.path}/$id.json').readAsStringSync());
      test('$id reference provenance', () {
        expect(ref[id]['deck'], deck);
        expect(ref[id]['meta'], meta);
      });
    }
  } finally {
    dir.deleteSync(recursive: true);
  }
  const tol = {'dc': 2e-6, 'ac': 2e-4, 'transient': 1e-2};
  const pair = {'pw.bridge_1': (2, 3)};
  for (final MapEntry(key: name, value: r) in ref.entries) {
    test('$name synchronized ${r['mode']}', () {
      expect(r['ngspice_version'], '44.2', reason: 'Fresh reference must come from the verified native preflight.');
      if (r['mode'] == 'transient') {
        expect(r['maxstep_divisor'], greaterThanOrEqualTo(4));
        expect(r['prescribed_edges_checked'], isTrue);
      }
      expect(r['try'], 0, reason: 'Different model or relaxed ngspice settings; repeat with the same model.');
      final sep = name.lastIndexOf('_');
      final d = Registry.byId(name.substring(0, sep))!.demos[int.parse(name.substring(sep + 1))] as CircuitDemo;
      final sim = CircuitSim(d.build());
      expect(d.mode.name, r['mode']);
      final v = r['v'] as List;
      final width = sim.topo.nodeCount - 1;
      if (d.mode == SimMode.transient) {
        expect(v, everyElement(hasLength(width)));
      } else {
        expect(v, hasLength(d.mode == SimMode.ac ? 2 * width : width));
      }
      var worst = 0.0, scale = 1e-6;
      String at = '';
      double num_(Object? v) => (v! as num).toDouble();
      void cmp(String label, double a, double b) {
        expect(a.isFinite && b.isFinite, isTrue, reason: label);
        scale = math.max(scale, b.abs());
        if ((a - b).abs() > worst) {
          worst = (a - b).abs();
          at = '$label: $a vs $b';
        }
      }

      switch (d.mode) {
        case SimMode.dc:
          final s = sim.dc();
          for (var n = 1; n < sim.topo.nodeCount; n++) {
            cmp('node $n', s.v[n], num_(v[n - 1]));
          }
        case SimMode.ac:
          final s = sim.ac();
          for (var n = 1; n < sim.topo.nodeCount; n++) {
            cmp('Re node $n', s.v[n].re, num_(v[2 * n - 2]));
            cmp('Im node $n', s.v[n].im, num_(v[2 * n - 1]));
          }
        case SimMode.transient:
          final setup = d.tran!(d.build());
          final times = [for (final t in r['t'] as List) num_(t)];
          expect(times, [for (var i = 1; i <= 12; i++) (i - .4142) / 12 * setup.tStop]);
          expect(v.length, times.length);
          final run = sim.transientAt(setup, times);
          expect(run.length, times.length);
          final pr = pair[name];
          for (var k = 0; k < times.length; k++) {
            expect(run[k].t, closeTo(times[k], 1e-13));
            for (var n = 1; n < sim.topo.nodeCount; n++) {
              if (pr != null && n == pr.$2) continue;
              final other = pr != null && n == pr.$1 ? pr.$2 : 0;
              final w = num_((v[k] as List)[n - 1]) - (other == 0 ? 0 : num_((v[k] as List)[other - 1]));
              cmp('t=${times[k]} node $n', run[k].v[n] - run[k].v[other], w);
            }
          }
      }
      expect(worst / scale, lessThan(tol[r['mode']]!), reason: at);
    });
  }
}
