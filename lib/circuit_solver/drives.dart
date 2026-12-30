import 'dart:math' as math;

import '../core/linalg.dart';
import 'engine.dart';

enum DriveKind { bldc, stepper, servo }

/// Integrated, lossless bridge. During one sample the phase selection and
/// duty are held fixed. Ideal windings have resistance but no inductance.
/// Pin current is duty times winding current. This allows regeneration.
class BridgeDrive extends TwoTerminal {
  const BridgeDrive(this.kind);
  final DriveKind kind;
  @override
  int extra(Dev d) => 2;
  @override
  int get stateSize => 9;
  static double waveform(double a) => math.sin(a);
  static (int, int) phases(double a) {
    var high = 0, low = 0;
    double value(int j) => waveform(a - j * 2 * math.pi / 3);
    for (var j = 1; j < 3; j++) {
      if (value(j) > value(high)) high = j;
      if (value(j) < value(low)) low = j;
    }
    return (high, low);
  }

  (double, double, int, int) _select(Ctx c, Dev d) {
    final angle = d.s[0], k = d['K'];
    switch (kind) {
      case DriveKind.bldc:
        final a = d['pairs'] * angle;
        final (p, n) = phases(a);
        return (d['duty'], k * (waveform(a - p * 2 * math.pi / 3) - waveform(a - n * 2 * math.pi / 3)), p, n);
      case DriveKind.stepper:
        final step = (c.t * d['rate']).floor() * (d['reverse'] > .5 ? -1 : 1);
        return (1, k * math.sin(step * math.pi / 2 - d['pairs'] * angle), step % 4, step);
      case DriveKind.servo:
        return (((d['target'] - angle) * d['gain'] - d['kd'] * d.s[1]).clamp(-1, 1), k, 0, 0);
    }
  }

  @override
  void stamp(Ctx c, Dev d) {
    final b = d.br, w = b + 1;
    final (u, k, _, _) = _select(c, d);
    c.m(d.n[0], b, u);
    c.m(d.n[1], b, -u);
    c.m(b, d.n[0], u);
    c.m(b, d.n[1], -u);
    c.m(b, b, -d['R']);
    c.m(b, w, -k);
    if (c.dc) {
      c.m(w, w, 1);
      return;
    }
    c.m(w, b, k);
    c.m(w, w, -d['b'] - d['load'] - d['J'] / c.h);
    c.rhs(w, -d['J'] * d.s[1] / c.h);
  }

  @override
  double current(Ctx c, Dev d) => d.s[2] * c.x[d.br];
  @override
  bool accept(Ctx c, Dev d) {
    final (u, k, p, n) = _select(c, d);
    final i = c.x[d.br], w = c.x[d.br + 1];
    d.s[2] = u;
    d.s[3] = k * i;
    d.s.fillRange(4, 9, 0);
    if (kind == DriveKind.bldc) {
      d.s[4 + p] = i;
      d.s[4 + n] = -i;
      d.s[7] = p.toDouble();
      d.s[8] = n.toDouble();
    } else if (kind == DriveKind.stepper) {
      d.s[4 + p % 2] = p >= 2 ? -i : i;
      d.s[7] = n.toDouble();
    }
    if (!c.dc) {
      final next = d.s[0] + c.h * w;
      d.s[0] = kind == DriveKind.servo ? next.clamp(-math.pi / 2, math.pi / 2) : next;
      d.s[1] = d.s[0] == next ? w : 0;
    }
    return false;
  }
}

/// Per-phase stator of a balanced three-phase system. The physical speed
/// or synchronous internal source is imposed, not solved from a shaft load.
class PhaseMotor extends TwoTerminal {
  const PhaseMotor(this.synchronous);
  final bool synchronous;
  @override
  int get stateSize => 4;
  @override
  int extra(Dev d) => 1;
  double _r(Dev d) => d['r'] + (synchronous ? 0 : d['R2'] / d['slip']);
  Complex emf(Dev d) => synchronous ? Complex.polar(math.sqrt2 * d['E'], -math.pi / 2 - d['delta']) : Complex.zero;
  @override
  void stamp(Ctx c, Dev d) {
    final b = d.br;
    if (c.dc || (!synchronous && d['slip'] == 0)) {
      c.m(b, b, 1);
      return;
    }
    c.branch(d.n[0], d.n[1], b);
    c.m(b, d.n[0], 1);
    c.m(b, d.n[1], -1);
    c.m(b, b, -_r(d) - d['L'] * c.alpha);
    c.rhs(b, d['L'] * c.history(d.s[0], d.s[1]) + _induced(c, d));
  }

  double _induced(Ctx c, Dev d) => synchronous ? math.sqrt2 * d['E'] * math.sin(2 * math.pi * d['f'] * c.t - d['delta']) : 0;
  @override
  double current(Ctx c, Dev d) => c.x[d.br];
  @override
  bool accept(Ctx c, Dev d) {
    final i = current(c, d);
    d.s[1] = d.s[0];
    d.s[0] = i;
    if (!c.dc) {
      d.s[2] += 2 * math.pi * d['f'] * (1 - (d.p['slip'] ?? 0)) * c.h / d['pairs'];
      d.s[3] = synchronous
          ? _induced(c, d) * i
          : d['slip'] == 0
          ? 0
          : i * i * d['R2'] * (1 - d['slip']) / d['slip'];
    }
    return false;
  }

  @override
  void stampAc(AcCtx c, Dev d) {
    final b = d.br;
    if (!synchronous && d['slip'] == 0) {
      c.m(b, b, const Complex(1));
      return;
    }
    c.branch(d.n[0], d.n[1], b);
    c.m(b, d.n[0], const Complex(1));
    c.m(b, d.n[1], const Complex(-1));
    c.m(b, b, -Complex(_r(d), c.w * d['L']));
    c.rhs(b, emf(d));
  }

  @override
  List<Complex> acCurrents(AcCtx c, Dev d, List<Complex> x) => [x[d.br], -x[d.br]];
}
