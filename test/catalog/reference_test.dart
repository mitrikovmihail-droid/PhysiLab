import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:physilab/catalog/entry.dart';
import 'package:physilab/catalog/registry.dart';

// Критерият се проверява и със специално подменени резултати.
bool referenceMatches(double x, double w, double tol) {
  if (!x.isFinite || !w.isFinite) return false;
  if (w == 0) return x == 0;
  return (x - w).abs() / w.abs() < tol;
}

/// Стойностите на моделите се сверяват с независимо пресмятане на Python
/// (`tool/reference/reference.py`): други формули или числен метод и
/// константи от SciPy. За всеки модел – началната точка и 5 случайни.
void main() {
  test('F03: tiny nonzero reference does not accept zero or opposite sign', () {
    const w = 1.7509771055718887e-22;
    expect(referenceMatches(w, w, 1e-3), isTrue);
    expect(referenceMatches(0, w, 1e-3), isFalse);
    expect(referenceMatches(-w, w, 1e-3), isFalse);
  });
  final ref = (jsonDecode(File('test/fixtures/reference.json').readAsStringSync()) as Map).cast<String, List>();

  /// По-груб допуск само там, където константата или методът се различават:
  /// ротацията на Земята, моларната маса на въздуха, масата на среброто.
  const tol = {'ad.atmosphere/0': 1e-4, 'wv.longitudinal/0': 1e-3, 'qu.stern/0': 1e-3, 'ad.superconductivity/0': 1e-3, 'qu.compton/0': 1e-7};
  final report = Platform.environment['REPORT'] != null;

  for (final MapEntry(key: id, value: rows) in ref.entries) {
    test(id, () {
      final i = id.lastIndexOf('/');
      final d = Registry.byId(id.substring(0, i))!.demos[int.parse(id.substring(i + 1))] as SceneDemo;
      expect(rows.expand((r) => (r['out'] as Map).keys), isNotEmpty, reason: id);
      for (final row in rows) {
        final p = (row['in'] as Map).map((k, v) => MapEntry('$k', (v as num).toDouble()));
        for (final spec in d.params) {
          final raw = p[spec.key]! / spec.scale;
          expect(raw, inInclusiveRange(spec.min - 1e-10, spec.max + 1e-10), reason: '$id ${spec.key}');
        }
        final v = d.compute(p);
        for (final MapEntry(:key, :value) in (row['out'] as Map).entries) {
          if (value == null) {
            expect(v[key].isNaN && v.unavailable.containsKey(key), isTrue, reason: '$id $key: expected declared domain exclusion');
            continue;
          }
          final w = (value as num).toDouble(), x = v[key];
          final ok = referenceMatches(x, w, tol[id] ?? 2e-6);
          if (report) {
            if (!ok) stdout.writeln('REF $id $key: наше $x, еталон $w при $p');
          } else {
            expect(ok, isTrue, reason: '$key: наше $x, еталон $w при $p');
          }
        }
      }
    });
  }
}
