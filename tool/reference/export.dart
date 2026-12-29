import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:physilab/catalog/entry.dart';
import 'package:physilab/catalog/registry.dart';

/// Избира точки (начална + 5 случайни в обхвата на плъзгачите) за всички
/// интерактивни модели. По тях `reference.py` смята независими стойности.
///   OUT=/път/points.json flutter test tool/reference/export.dart
void main() => test('export', () {
  final rnd = math.Random(2026);
  final out = <String, Object>{};
  for (final e in Registry.all) {
    for (var i = 0; i < e.demos.length; i++) {
      final d = e.demos[i];
      if (d is! SceneDemo || d.params.isEmpty) continue;
      double pick(int n) => rnd.nextDouble();
      out['${e.id}/$i'] = {
        'points': [
          {for (final p in d.params) p.key: p.si},
          for (var k = 0; k < 5; k++)
            {
              for (final p in d.params)
                p.key: () {
                  final x = pick(k);
                  var v = p.log ? p.min * math.pow(p.max / p.min, x) : p.min + (p.max - p.min) * x;
                  if (p.integer || p.toggle) v = v.roundToDouble();
                  return double.parse((v * p.scale).toStringAsPrecision(4));
                }(),
            },
        ],
        'outs': {for (final o in d.outs) o.key: o.unit},
      };
    }
  }
  File(Platform.environment['OUT']!).writeAsStringSync(jsonEncode(out));
});
