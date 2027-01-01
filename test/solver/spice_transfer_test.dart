import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:physilab/catalog/entry.dart';
import 'package:physilab/catalog/registry.dart';
import 'package:physilab/electronics/circuit_sim.dart';

import '../../tool/spice/export.dart' show exportCatalog;
import '../../tool/spice/synchronized_test.dart' show requireCoverage;

// Node 0 is the common reference. Preserve every other node, including both
// bridge terminals, in native wrdata order. Do not apply comparison tolerances.
Map<String, Object> _sample(String id) {
  final split = id.lastIndexOf('_');
  final d = Registry.byId(id.substring(0, split))!.demos[int.parse(id.substring(split + 1))] as CircuitDemo;
  final schema = d.build();
  final sim = CircuitSim(schema);
  final mode = d.mode.name;
  switch (d.mode) {
    case SimMode.dc:
      return {'mode': mode, 'v': sim.dc().v.sublist(1)};
    case SimMode.ac:
      final v = sim.ac().v;
      final values = <double>[];
      for (var i = 1; i < sim.topo.nodeCount; i++) {
        values.addAll([v[i].re, v[i].im]);
      }
      return {'mode': mode, 'v': values};
    case SimMode.transient:
      final setup = d.tran!(schema);
      final times = [for (var i = 1; i <= 12; i++) (i - .4142) / 12 * setup.tStop];
      final run = sim.transientAt(setup, times);
      if (run.length != times.length) throw StateError('Missing samples');
      for (final (i, s) in run.indexed) {
        if (!s.t.isFinite || (s.t - times[i]).abs() > 1e-13) throw StateError('Time mismatch');
      }
      return {
        'mode': mode,
        't': times,
        'v': [for (final s in run) s.v.sublist(1)],
      };
  }
}

void main() {
  test('Wien bridge retains phase after 38 periods at the exact last sample', () {
    // Native ngspice 44.2, run 53125528095 decks, dt/16. Scale is the 10.5 V clipping level.
    final result = _sample('an.oscillator_0');
    expect((result['t'] as List).last, closeTo(.03882438844369134, 1e-15));
    expect(((result['v'] as List).last as List)[1], closeTo(-1.8011211531558164, .01 * 10.5));
  });

  test('Reject partial reference even if every supplied case matches', () {
    expect(() => requireCoverage({'a_0', 'b_0'}, ['b_0']), throwsStateError);
    expect(() => requireCoverage({'a_0'}, ['a_0', 'b_0']), throwsStateError);
  });

  test('Generated catalogue SPICE transfer v1', () {
    final dir = Directory.systemTemp.createTempSync('physilab-transfer-');
    addTearDown(() => dir.deleteSync(recursive: true));
    exportCatalog(dir);
    expect(() => exportCatalog(dir), throwsStateError);
    String read(String file) => File('${dir.path}/$file').readAsStringSync();
    final manifest = jsonDecode(read('manifest.json')) as List;
    final cases = <String, Object>{};
    final failed = <String>[];
    for (final row in manifest) {
      if (row['status'] != 'exported') continue;
      final id = row['id'] as String;
      final item = <String, Object?>{'deck': read('$id.cir'), 'meta': jsonDecode(read('$id.json'))};
      cases[id] = item;
      try {
        final app = _sample(id);
        jsonEncode(app);
        item['app'] = app;
      } catch (_) {
        failed.add(id);
        item['error'] = 'Simulation or sampling failed';
      }
    }
    final jsonBytes = utf8.encode(jsonEncode({'schema': 1, 'manifest': manifest, 'cases': cases}));
    final gzipBytes = gzip.encode(jsonBytes);
    final data = base64Encode(gzipBytes);
    expect(data.length, lessThanOrEqualTo(2000000));
    const size = 3000;
    final n = (data.length + size - 1) ~/ size;
    stdout.writeln('PHYSILAB_SPICE_V1_BEGIN $n ${gzipBytes.length} ${jsonBytes.length}');
    for (var i = 0; i < n; i++) {
      final chunk = data.substring(i * size, math.min(data.length, (i + 1) * size));
      stdout.writeln('PHYSILAB_SPICE_V1_DATA ${i + 1}/$n $chunk');
    }
    stdout.writeln('PHYSILAB_SPICE_V1_END $n');
    expect(failed, isEmpty);
    expect(manifest.length, Registry.all.expand((e) => e.demos).whereType<CircuitDemo>().length);
    expect(cases, isNotEmpty);
  }, timeout: const Timeout(Duration(minutes: 10)));
}
