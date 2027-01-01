import 'dart:math' as math;

import 'devices.dart';
import 'engine.dart';

/// Time integration through prescribed source/switch edges. Only one snapshot
/// per requested outer sample is necessary; internal steps remain transient.
/// The constant-step BDF2 formula must not reuse a history of different spacing.
class TimedSteps {
  TimedSteps(this.engine, double stop, {this.located = false, bool alignKnownEdges = true})
    : _edges = alignKnownEdges ? _plan(engine.devs, stop) : const [];

  final CircuitEngine engine;
  final bool located;
  final List<double> _edges;
  int _next = 0;
  double? _previous;

  /// Advance to a monotonically increasing requested time. Internal edge
  /// brackets are consumed in order, never interpolated across a discontinuity.
  void advanceTo(double t) {
    if (!t.isFinite || t < engine.ctx.t - 1e-15) throw ArgumentError.value(t, 't', 'time must increase');
    while (_next < _edges.length && _edges[_next] <= t) {
      _stepTo(_edges[_next++]);
    }
    _stepTo(t);
  }

  void _stepTo(double t) {
    final h = t - engine.ctx.t;
    if (h <= 1e-15) return;
    final previous = _previous;
    if (previous == null || (h - previous).abs() > 1e-7 * math.max(h, previous)) engine.ctx.first = true;
    if (located) {
      engine.stepLocated(h);
    } else {
      engine.step(h);
    }
    _previous = h;
  }

  static List<double> _plan(List<Dev> devices, double stop) {
    final edges = <double>{};
    void bracket(double t, [double eps = 2e-12]) {
      if (t <= 0 || t > stop) return;
      if (t > eps) edges.add(t - eps);
      if (t + eps <= stop) edges.add(t + eps);
    }

    for (final d in devices) {
      final model = d.model, p = d.p;
      final pulse = model is VSourceModel && model.wave == pulseWave;
      final pwm = model is SwitchModel && model.closed == pwmClosed;
      if (pulse || pwm) {
        final f = p['f']!, duty = p['D']!, delay = pulse ? p['td'] ?? 0 : 0.0;
        if (f <= 0 || !f.isFinite || !duty.isFinite) throw CircuitError(CircuitFault.badValue, [d.id]);
        if (duty <= 0) continue;
        if (duty >= 1) {
          if (pulse) bracket(delay);
          continue;
        }
        final period = 1 / f;
        final eps = math.min(2e-12, math.min(duty, 1 - duty) * period / 10);
        final first = math.max(0, ((-delay) / period).floor()), last = ((stop - delay) / period).ceil();
        if (last - first > 100000) throw CircuitError(CircuitFault.badValue, [d.id]);
        for (var n = first; n <= last; n++) {
          bracket(delay + n * period, eps);
          bracket(delay + (n + duty) * period, eps);
        }
      } else if (model is SwitchModel && model.closed == timedClosed) {
        final t = p['t0']!, width = p['tw'] ?? 0;
        final eps = width > 0 ? math.min(2e-12, width / 10) : 2e-12;
        bracket(t, eps);
        if (width > 0) bracket(t + width, eps);
      }
    }
    return edges.toList()..sort();
  }
}
