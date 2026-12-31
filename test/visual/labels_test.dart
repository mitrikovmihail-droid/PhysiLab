import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:physilab/catalog/entry.dart';
import 'package:physilab/catalog/registry.dart';
import 'package:physilab/features/demo/session.dart';
import 'package:physilab/visualizations/circuit_painter.dart';
import 'package:physilab/visualizations/pen.dart';

import '../../tool/sheet.dart';

/// §16: имената на компонентите не се закриват взаимно в нито една схема.
void main() {
  setUpAll(loadFonts);
  for (final size in const [Size(400, 300), Size(360, 240)]) {
    test('Имена без застъпване · ${size.width.round()}×${size.height.round()}', () {
      final bad = <String>[];
      var circuits = 0;
      for (final e in Registry.all) {
        for (final (k, d) in e.demos.indexed) {
          if (d is! CircuitDemo) continue;
          circuits++;
          final x = DemoSession.create(e, d) as CircuitSession;
          final r = CircuitPainter(rt: x.rt, time: () => 0, tick: () => 0, q: const RenderQuality()).nameRects(size).entries.toList();
          for (var i = 0; i < r.length; i++) {
            for (var j = i + 1; j < r.length; j++) {
              final o = r[i].value.intersect(r[j].value);
              // Допуск 1,5 px: полето около буквите, не самите букви.
              if (o.width > 1.5 && o.height > 1.5) {
                bad.add('${e.id}/$k ${r[i].key}×${r[j].key} ${o.width.toStringAsFixed(1)}×${o.height.toStringAsFixed(1)}');
              }
            }
          }
          x.dispose();
        }
      }
      expect(circuits, greaterThan(200));
      expect(bad, isEmpty, reason: bad.join('\n'));
    });
  }
}
