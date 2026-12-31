import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../core/format.dart';
import '../core/tx.dart';
import '../export/csv.dart';
import 'data_logger.dart';
import 'lab_tools.dart' show exportFile;

/// Сензори, които не изискват разрешение от потребителя.
enum PhoneSensor {
  accelerometer(Tx('Акселерометър', 'Accelerometer'), 'm/s²', 3),
  gyroscope(Tx('Жироскоп', 'Gyroscope'), 'rad/s', 3),
  magnetometer(Tx('Магнитометър', 'Magnetometer'), 'µT', 3),
  light(Tx('Осветеност', 'Illuminance'), 'lx', 1),
  pressure(Tx('Атмосферно налягане', 'Atmospheric pressure'), 'hPa', 1);

  const PhoneSensor(this.title, this.unit, this.axes);
  final Tx title;
  final String unit;
  final int axes;
}

/// Достъп до сензорите през Android; без тях списъкът е празен.
class PhoneSensors {
  static const _list = MethodChannel('com.mitrikov.physilab/sensors');

  static Future<Set<PhoneSensor>> available() async {
    try {
      final l = await _list.invokeListMethod<String>('list') ?? const [];
      return {
        for (final s in PhoneSensor.values)
          if (l.contains(s.name)) s,
      };
    } on Exception {
      return const {};
    }
  }

  /// Време в секунди от първото събитие и стойности по осите.
  static Stream<(double, List<double>)> listen(PhoneSensor s) {
    double? start;
    return EventChannel('com.mitrikov.physilab/sensor/${s.name}').receiveBroadcastStream().expand((e) {
      if (e is! List || e.length != s.axes + 1 || e.any((v) => v is! num || !v.isFinite)) return const [];
      final t = (e[0] as num).toDouble();
      return [
        (t - (start ??= t), [for (final v in e.skip(1)) (v as num).toDouble()]),
      ];
    });
  }
}

class SensorsPage extends StatefulWidget {
  const SensorsPage({super.key});
  @override
  State<SensorsPage> createState() => _SensorsPageState();
}

class _SensorsPageState extends State<SensorsPage> {
  Set<PhoneSensor>? _have;
  PhoneSensor? _on;
  StreamSubscription<(double, List<double>)>? _sub;
  List<double>? _v;
  DataLogger? _log;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    PhoneSensors.available().then((s) => mounted ? setState(() => _have = s) : null);
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  void _start(PhoneSensor s) {
    _sub?.cancel();
    setState(() {
      _on = s;
      _v = null;
      _failed = false;
      _log = DataLogger(s.axes == 1 ? [s.title.s] : const ['x', 'y', 'z'], List.filled(s.axes, s.unit), interval: .1);
    });
    _sub = PhoneSensors.listen(s).listen((e) {
      _log?.offer(e.$1, () => e.$2);
      if (mounted) setState(() => _v = e.$2);
    }, onError: (Object _) => mounted ? setState(() => _failed = true) : null);
  }

  void _stop() {
    _sub?.cancel();
    setState(() => _sub = null);
  }

  @override
  Widget build(BuildContext context) {
    final have = _have, v = _v, on = _on;
    return Scaffold(
      appBar: AppBar(title: Text(const Tx('Сензори на телефона', 'Phone sensors').s)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(14),
          children: [
            if (have == null)
              const Center(child: CircularProgressIndicator())
            else if (have.isEmpty)
              Text(
                const Tx(
                  'Това устройство не предоставя сензори. Останалите опити работят и без тях.',
                  'This device provides no sensors. All other experiments work without them.',
                ).s,
              )
            else
              Wrap(
                spacing: 8,
                children: [
                  for (final s in PhoneSensor.values)
                    ChoiceChip(label: Text(s.title.s), selected: on == s && _sub != null, onSelected: have.contains(s) ? (_) => _start(s) : null),
                ],
              ),
            if (on != null) ...[
              const SizedBox(height: 14),
              if (_failed) Text(const Tx('Сензорът не отговаря.', 'The sensor does not respond.').s),
              if (v != null) ...[
                for (final (i, x) in v.indexed)
                  Text(
                    '${on.axes == 1 ? on.title.s : 'xyz'[i]} = ${fmt(x)} ${on.unit}',
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
                  ),
                if (on.axes == 3) Text('|v| = ${fmt(math.sqrt(v.fold(0.0, (s, e) => s + e * e)))} ${on.unit}'),
                if (on == PhoneSensor.accelerometer && v.any((e) => e != 0))
                  Text(
                    '${const Tx('Наклон спрямо хоризонта при покой', 'Tilt from horizontal at rest').s}: ${fmt(math.acos((v[2] / math.sqrt(v.fold(0.0, (s, e) => s + e * e))).clamp(-1.0, 1.0)) * 180 / math.pi)}°',
                  ),
              ],
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                children: [
                  OutlinedButton(onPressed: _sub == null ? null : _stop, child: Text(const Tx('Спри', 'Stop').s)),
                  OutlinedButton(
                    onPressed: _sub != null || (_log?.rows.isEmpty ?? true)
                        ? null
                        : () => exportFile(context, 'PhysiLab-sensor.csv', 'text/csv', csvBytes(_log!.table())),
                    child: Text('CSV · ${_log?.rows.length ?? 0}'),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 14),
            Text(
              const Tx(
                'Показанията са от телефона, а не от симулация. Точността зависи от устройството; няма калибриране. Не се изискват разрешения и нищо не се изпраща.',
                'The readings come from the phone, not from a simulation. Accuracy depends on the device; there is no calibration. No permissions are needed and nothing is sent.',
              ).s,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}
