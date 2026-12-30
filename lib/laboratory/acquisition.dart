import 'dart:collection';
import 'dart:math';

import '../core/format.dart';
import '../core/tx.dart';
import '../electronics/parts.dart';

/// Real samples only. No display padding or interpolation before the FFT.
class Acquisition {
  static const kinds = {'counter', 'logic', 'wattmeter', 'multimeter', 'scope', 'spectrum'};
  final _data = ListQueue<double>();
  void push(double x) {
    if (_data.length == 4096) _data.removeFirst();
    _data.add(x);
  }

  void capture(PartState s) => push(switch (s.type.id) {
    'wattmeter' => s.cur * (s.v[2] - s.v[3]),
    'multimeter' when s.p['mode'] == 1 => s.cur,
    _ => s.u,
  });

  static List<double> crossings(List<double> v, double threshold) {
    final times = <double>[];
    for (var i = 1; i < v.length; i++) {
      if (v[i - 1] < threshold && v[i] >= threshold) times.add(i - 1 + (threshold - v[i - 1]) / (v[i] - v[i - 1]));
    }
    return times;
  }

  static double? frequency(List<double> v, double level, double dt) {
    final edges = crossings(v, level);
    if (edges.length < 2) return null;
    return (edges.length - 1) / ((edges.last - edges.first) * dt);
  }

  /// Periodic Hann, peak volts for a bin-centred tone away from DC/Nyquist.
  static List<double> spectrum(List<double> v) {
    final n = v.length;
    if (n < 4 || (n & (n - 1)) != 0) throw ArgumentError.value(n);
    final a = List.generate(n, (i) => v[i] * (.5 - .5 * cos(2 * pi * i / n))), b = List.filled(n, 0.0);
    for (int i = 1, j = 0; i < n; i++) {
      var bit = n >> 1;
      while (j & bit != 0) {
        j ^= bit;
        bit >>= 1;
      }
      j ^= bit;
      if (i < j) {
        final t = a[i];
        a[i] = a[j];
        a[j] = t;
      }
    }
    for (var width = 2; width <= n; width *= 2) {
      final half = width ~/ 2;
      for (var k = 0; k < half; k++) {
        final c = cos(2 * pi * k / width), s = sin(2 * pi * k / width);
        for (var i = k; i < n; i += width) {
          final j = i + half, r = a[j] * c + b[j] * s, q = b[j] * c - a[j] * s;
          a[j] = a[i] - r;
          b[j] = b[i] - q;
          a[i] += r;
          b[i] += q;
        }
      }
    }
    return [for (var k = 0; k <= n ~/ 2; k++) sqrt(a[k] * a[k] + b[k] * b[k]) * (k == 0 || k == n ~/ 2 ? 2 : 4) / n];
  }

  static String resistance(PartState s) {
    final r = -s.u / s.cur;
    if (s.cur.abs() < 1e-10 || r < 0 || r > (s.p['range'] ?? 1e7)) return 'OL';
    return 'R = ${fq(r, 'Ω', 4)} · 1 V / 1 kΩ';
  }

  String read(PartState s, double dt) {
    String t(String bg, String en) => Tx(bg, en).s;
    final v = _data.toList(), id = s.type.id;
    if (v.length < 2) return t('Събиране на проби…', 'Sampling…');
    final n = v.length, mean = v.reduce((x, y) => x + y) / n;
    final span = 'N = $n · Δt = ${fq(dt, 's', 3)}';
    if (id == 'wattmeter') return 'I+ → I− · U+ − U− · 10 mΩ / 10 MΩ\np = ${fq(v.last, 'W', 4)} · ⟨p⟩ = ${fq(mean, 'W', 4)}\n$span';
    if (id == 'multimeter') {
      final amps = s.p['mode'] == 1, unit = amps ? 'A' : 'V', rms = sqrt(v.fold(0.0, (p, y) => p + y * y) / n);
      if (v.any((y) => y.abs() > s.p['range']!)) return 'OL';
      final ac = sqrt(v.fold(0.0, (p, y) => p + (y - mean) * (y - mean)) / n);
      return '${amps ? '0.1 Ω' : '10 MΩ'} · DC = ${fq(mean, unit, 4)}\nAC RMS = ${fq(ac, unit, 4)} · RMS = ${fq(rms, unit, 4)}\n$span';
    }
    final slow = t('Възможно припокриване на спектрите над', 'Aliasing possible above');
    if (id == 'spectrum') {
      if (n < 64) return '$n / 64';
      final size = 1 << (n.bitLength - 1), bin = 1 / (size * dt), bins = spectrum(v.sublist(n - size));
      final indices = List.generate(bins.length, (i) => i)..sort((i, j) => bins[j].compareTo(bins[i]));
      return [
        'Hann · N = $size · Δf = ${fq(bin, 'Hz', 4)}',
        for (final k in indices.take(4)) '${fq(k * bin, 'Hz', 4)} → ${fq(bins[k], 'V', 4)} pk',
        '$slow ${fq(.5 / dt, 'Hz', 3)}',
      ].join('\n');
    }
    final level = s.p['level']!, edges = crossings(v, level), f = frequency(v, level, dt);
    final rate = f == null
        ? t('Нужни са два фронта', 'Need two rising edges')
        : f * dt > .125
        ? t('Недостатъчно проби за период', 'Too few samples per cycle')
        : 'f = ${fq(f, 'Hz', 4)}';
    if (id == 'counter') return '$rate\n$span\n$slow ${fq(.5 / dt, 'Hz', 3)}';
    final start = edges.lastWhere((i) => i <= n - 16, orElse: () => -1);
    if (start < 0) return t('Изчакване на нарастващ фронт…', 'Waiting for rising trigger…');
    final seg = v.skip(start.floor()).take(16);
    return '$rate · ↑ ${fq(level, 'V', 3)} · Δt = ${fq(dt, 's', 3)}\n${id == 'logic' ? seg.map((y) => y >= level ? 1 : 0).join() : seg.map((y) => fq(y, 'V', 2)).join('  ')}';
  }
}
