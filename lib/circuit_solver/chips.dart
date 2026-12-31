import 'dart:math' as math;

import 'engine.dart';

/// IN, OUT, ADJ. Piecewise linear pass element. The reference is
/// differential, so a change of ground does not change the result.
class Adjustable317 extends DeviceModel {
  const Adjustable317();
  @override
  int get pins => 3;
  @override
  int extra(Dev d) => 1;
  @override
  int get stateSize => 1;
  static const resistance = .05, reference = 1.25;
  @override
  void stamp(Ctx c, Dev d) {
    final b = d.br, n = d.n, mode = d.s[0];
    c.branch(n[0], n[1], b);
    if (mode == 0 || mode == 3) {
      c.m(b, b, 1);
      if (mode == 3) c.rhs(b, d['limit']);
    } else {
      c.m(b, b, resistance);
      c.m(b, n[1], 1);
      c.m(b, mode == 1 ? n[2] : n[0], -1);
      c.rhs(b, mode == 1 ? reference : -d['drop']);
    }
  }

  @override
  bool region(Ctx c, Dev d) {
    // Continuous characteristic I = clamp((min(aim, top) − OUT)/r, 0, limit).
    // Going through the neighbouring segment instead of straight to cut-off
    // avoids the endless cut-off/regulated alternation at low headroom.
    final aim = c.v(d.n[2]) + reference, top = c.v(d.n[0]) - d['drop'];
    final current = (math.min(aim, top) - c.v(d.n[1])) / resistance;
    final segment = aim <= top ? 1.0 : 2.0;
    final previous = d.s[0];
    final double mode;
    if (previous == 3) {
      mode = current >= d['limit'] - 1e-8 ? 3 : segment;
    } else if (previous == 0) {
      mode = current > 1e-8 ? segment : 0;
    } else if (previous != segment) {
      mode = segment;
    } else {
      mode = current < -1e-8
          ? 0
          : current > d['limit'] + 1e-8
          ? 3
          : segment;
    }
    if (previous == mode) return false;
    d.s[0] = mode;
    return true;
  }

  @override
  void currents(Ctx c, Dev d, List<double> out) {
    out[0] = c.x[d.br];
    out[1] = -out[0];
  }
}

/// NE556: common supply, two independent latches, timing comparators,
/// control voltage dividers, active-low resets and discharge transistors.
class DualTimer extends DeviceModel {
  const DualTimer();
  @override
  int get pins => 14;
  @override
  int get stateSize => 3;
  // 0,1 supply; channels: TR, TH, RST, CV, OUT, DIS.
  @override
  bool transition(Ctx c, Dev d) {
    final g = c.v(d.n[1]), v = c.v(d.n[0]) - g;
    final on = v >= 4.5 - 1e-9 && v <= 16 + 1e-9;
    var changed = on != (d.s[2] == 1);
    d.s[2] = on ? 1 : 0;
    for (var i = 0; i < 2; i++) {
      final k = 2 + i * 6, last = d.s[i], ref = c.v(d.n[k + 3]) - g;
      if (!on || c.v(d.n[k + 2]) - g < .7) {
        d.s[i] = 0;
      } else if (c.v(d.n[k]) - g < ref / 2) {
        d.s[i] = 1;
      } else if (c.v(d.n[k + 1]) - g > ref) {
        d.s[i] = 0;
      }
      changed = changed || last != d.s[i];
    }
    return changed;
  }

  void _paths(Dev d, void Function(int, int, double) add) {
    for (var i = 0; i < 2; i++) {
      final k = 2 + i * 6, hi = d.s[i] != 0, on = d.s[2] != 0;
      add(k + 3, 0, 1 / 5000);
      add(k + 3, 1, 1 / 10000);
      for (var j = k; j < k + 3; j++) {
        add(j, 1, 1e-7);
      }
      add(k + 4, hi ? 0 : 1, on ? 1 / 30 : 1e-10);
      add(k + 5, 1, on && !hi ? 1 / 15 : 1e-10);
    }
  }

  @override
  void stamp(Ctx c, Dev d) => _paths(d, (a, b, y) => c.g(d.n[a], d.n[b], y));
  @override
  void currents(Ctx c, Dev d, List<double> out) => _paths(d, (a, b, y) {
    final i = y * (c.v(d.n[a]) - c.v(d.n[b]));
    out[a] += i;
    out[b] -= i;
  });
}

/// Supply, ground, then +, −, OUT for each channel. Quasi-static
/// clipping and a backward-Euler dominant pole. The controlled source
/// draws its load current from the positive rail or returns it to ground.
class PoweredAmplifier extends DeviceModel {
  const PoweredAmplifier({required this.audio});
  final bool audio;
  int get channels => audio ? 1 : 2;
  @override
  int get pins => 2 + 3 * channels;
  @override
  int extra(Dev d) => channels;
  // Per channel: previous internal drive, clipping region, sink, limit.
  @override
  int get stateSize => 4 * channels;
  double get _r => audio ? 1 : 50;
  double get _imax => audio ? .35 : .02;
  double get _g => audio ? 1 / 50000 : 1 / 2e6;
  double _gain(Dev d) => audio ? d['gain'] : 100000;
  double _alpha(Ctx c, Dev d) {
    if (c.dc) return 1;
    final f = audio ? 6e6 / _gain(d) : 10;
    return c.h / (c.h + 1 / (2 * math.pi * f));
  }

  double _drive(Ctx c, Dev d, int i) {
    final k = 2 + 3 * i, a = _alpha(c, d);
    final u = c.v(d.n[0]) - c.v(d.n[1]);
    return (1 - a) * d.s[4 * i] + a * ((audio ? u / 2 : 0) + _gain(d) * (c.v(d.n[k]) - c.v(d.n[k + 1])));
  }

  double get _lo => audio ? .8 : .02;
  double _hi(double v) => v - (audio ? .8 : 1.5);
  @override
  void init(Dev d) {
    for (var i = 0; i < channels; i++) {
      d.s[4 * i + 1] = 2;
    }
  }

  @override
  void stamp(Ctx c, Dev d) {
    final n = d.n, a = _alpha(c, d);
    c.g(n[0], n[1], audio ? 1 / 2000 : 1 / 12000);
    for (var i = 0; i < channels; i++) {
      final k = 2 + 3 * i, b = d.br + i, j = 4 * i, mode = d.s[j + 1];
      c.g(n[k], n[1], _g);
      c.g(n[k + 1], n[1], _g);
      c.branch(n[d.s[j + 2].toInt()], n[k + 2], b);
      if (mode == 2 || d.s[j + 3] != 0) {
        c.m(b, b, 1);
        c.rhs(b, mode == 2 ? 0 : d.s[j + 3] * _imax);
        continue;
      }
      c.m(b, n[k + 2], 1);
      c.m(b, b, _r);
      if (mode == 0) {
        final bias = audio ? a / 2 : 0.0;
        c.m(b, n[0], -bias);
        c.m(b, n[1], bias - 1);
        c.m(b, n[k], -a * _gain(d));
        c.m(b, n[k + 1], a * _gain(d));
        c.rhs(b, (1 - a) * d.s[j]);
      } else {
        c.m(b, mode < 0 ? n[1] : n[0], -1);
        c.rhs(b, mode < 0 ? _lo : _hi(0));
      }
    }
  }

  @override
  bool region(Ctx c, Dev d) {
    final g = c.v(d.n[1]), v = c.v(d.n[0]) - g;
    final enabled = v >= (audio ? 4 : 3) - 1e-9 && v <= (audio ? 12 : 30) + 1e-9;
    var changed = false;
    for (var i = 0; i < channels; i++) {
      final j = 4 * i, u = _drive(c, d, i), previous = d.s[j + 1];
      final next = !enabled
          ? 2.0
          : previous == 2
          ? 0.0
          : u < _lo
          ? -1.0
          : u > _hi(v)
          ? 1.0
          : 0.0;
      final amps = enabled ? (u.clamp(_lo, _hi(v)) - (c.v(d.n[4 + 3 * i]) - g)) / _r : 0.0;
      final limit = next != previous
          ? 0.0
          : amps.abs() > _imax + 1e-9
          ? amps.sign
          : 0.0;
      final sink = amps < -1e-10 ? 1.0 : 0.0;
      if (previous != next || d.s[j + 2] != sink || d.s[j + 3] != limit) changed = true;
      d.s[j + 1] = next;
      d.s[j + 2] = sink;
      d.s[j + 3] = limit;
    }
    return changed;
  }

  @override
  bool accept(Ctx c, Dev d) {
    final v = c.v(d.n[0]) - c.v(d.n[1]);
    for (var i = 0; i < channels; i++) {
      d.s[4 * i] = d.s[4 * i + 1] == 2 ? 0 : _drive(c, d, i).clamp(_lo, _hi(v)).toDouble();
    }
    return false;
  }

  @override
  void currents(Ctx c, Dev d, List<double> out) {
    final g = c.v(d.n[1]);
    out[0] = (c.v(d.n[0]) - g) / (audio ? 2000 : 12000);
    out[1] = -out[0];
    for (var i = 0; i < channels; i++) {
      final k = 2 + 3 * i;
      for (var j = k; j < k + 2; j++) {
        out[j] = (c.v(d.n[j]) - g) * _g;
        out[1] -= out[j];
      }
      out[k + 2] = -c.x[d.br + i];
      out[d.s[4 * i + 2].toInt()] -= out[k + 2];
    }
  }
}
