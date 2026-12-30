import 'dart:math' as math;

import 'engine.dart';

/// Examples of normalized, conditioned outputs. Each transducer is followed
/// by an equivalent divider (Thevenin resistance Rout), not a bare MEMS die.
enum SensorKind {
  temperature,
  humidity,
  pressure,
  hall,
  ultrasonic,
  optical,
  light,
  infrared,
  accelerometer,
  gyroscope,
  motion,
  touch;

  double fraction(Map<String, double> p, double t) {
    final x = p['x']!;
    final y = switch (this) {
      temperature => (x + 50) / 500,
      humidity => .1 + .008 * x,
      pressure => .1 + .8 * x / 200000,
      hall => .5 + 4 * x,
      ultrasonic => 2 * x / (331.3 + .606 * p['T']!) / .025,
      optical => .5 * x * 1000,
      light => math.log(1 + x) / math.log(10001),
      infrared => .5 + p['ε']! * (math.pow((x + 273.15) / 300, 4) - math.pow((p['T']! + 273.15) / 300, 4)) * .2,
      accelerometer => .5 + .1 * x / 9.80665,
      gyroscope => .5 + x / (4 * math.pi),
      motion => .5 + .45 * p['contrast']! * math.sin(math.pi * x * t / p['width']!),
      touch => x >= p['threshold']! ? 1.0 : 0.0,
    };
    return y.clamp(0, 1);
  }
}

/// Terminals V+, return, output. Conductance weighting both loads the
/// supply and accounts for output current. No concealed power source.
class SensorModel extends DeviceModel {
  const SensorModel(this.kind);
  final SensorKind kind;
  @override
  int get pins => 3;
  @override
  void stamp(Ctx c, Dev d) {
    final k = kind.fraction(d.p, c.t);
    c.g(d.n[0], d.n[2], k / d['Ro']);
    c.g(d.n[1], d.n[2], (1 - k) / d['Ro']);
  }

  @override
  void currents(Ctx c, Dev d, List<double> out) {
    final k = kind.fraction(d.p, c.t);
    out[0] = k * (c.v(d.n[0]) - c.v(d.n[2])) / d['Ro'];
    out[1] = (1 - k) * (c.v(d.n[1]) - c.v(d.n[2])) / d['Ro'];
    out[2] = -out[0] - out[1];
  }
}

class ReedModel extends TwoTerminal {
  const ReedModel();
  @override
  int get stateSize => 1;
  double _g(Dev d) => d.s[0] > 0 ? 1 / d['Rc'] : 1e-10;
  @override
  void stamp(Ctx c, Dev d) => c.g(d.n[0], d.n[1], _g(d));
  @override
  double current(Ctx c, Dev d) => _g(d) * vd(c, d);
  @override
  bool transition(Ctx c, Dev d) {
    final closed = d.s[0] > 0;
    final next = d['x'].abs() >= d['Bon'] * (closed ? 0.6 : 1.0);
    d.s[0] = next ? 1 : 0;
    return next != closed;
  }
}
