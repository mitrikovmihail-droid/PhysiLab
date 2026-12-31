import '../core/tx.dart';

/// Записвач на данни: равномерни отчети през [interval] секунди симулирано
/// време. Ако стъпката на симулацията прескочи отчет, той се записва като
/// липсващ и не се измисля стойност.
class DataLogger {
  DataLogger(this.channels, this.units, {required this.interval, this.capacity = 2000}) {
    if (!(interval > 0) || capacity < 1 || channels.length != units.length) throw ArgumentError('logger');
  }
  final List<String> channels, units;
  final double interval;
  final int capacity;
  final List<(double t, List<double?> v)> rows = [];
  double? _start;
  int _next = 0, missing = 0;
  bool get full => rows.length >= capacity;

  /// Времето се брои от първия отчет.
  void offer(double t, List<double> Function() read) {
    if (full) return;
    final s = _start ??= t, k = ((t - s) / interval + 1e-6).floor();
    if (k < _next) return;
    while (_next < k && !full) {
      rows.add((_next * interval, List.filled(channels.length, null)));
      missing++;
      _next++;
    }
    if (full) return;
    // NaN и безкрайност също се отчитат като липсваща стойност.
    final v = read();
    if (v.any((e) => !e.isFinite)) missing++;
    rows.add((_next * interval, [for (final e in v) e.isFinite ? e : null]));
    _next++;
  }

  /// Таблица за CSV; празна клетка означава липсващ отчет.
  List<List<Object?>> table({DateTime? started}) => [
    [const Tx('Време (s)', 'Time (s)').s, for (final (i, c) in channels.indexed) '$c (${units[i]})'],
    for (final (t, v) in rows) [t, ...v],
    [],
    [const Tx('Интервал (s)', 'Interval (s)').s, interval],
    [const Tx('Липсващи отчети', 'Missing samples').s, missing],
    if (started != null) [const Tx('Начало', 'Started').s, started.toIso8601String()],
  ];
}
