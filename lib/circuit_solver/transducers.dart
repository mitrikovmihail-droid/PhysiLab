import 'dart:math' as math;

import 'devices.dart';
import 'engine.dart';

double microphoneWave(Map<String, double> p, double t) => p['Pa']! * p['S']! * math.sin(2 * math.pi * p['f']! * t);
double generatorWave(Map<String, double> p, double t) {
  final w = 2 * math.pi * p['f']!;
  return p['N']! * p['B']! * p['A']! * w * math.sin(w * t);
}

/// Prescribed applied force. Free terminal charge is C*u - d*F,
/// with a finite insulation resistance across the piezo plates.
class PiezoModel extends TwoTerminal {
  const PiezoModel();
  @override
  int get stateSize => 2;
  @override
  int extra(Dev d) => 1;
  double _q(Ctx c, Dev d) => d['d'] * d['F'] * math.sin(2 * math.pi * d['f'] * c.t);
  @override
  void stamp(Ctx c, Dev d) {
    final b = d.br, g = 1 / d['Rp'] + (c.dc ? 0 : c.alpha * d['C']);
    c.branch(d.n[0], d.n[1], b);
    c.m(b, b, 1);
    c.m(b, d.n[0], -g);
    c.m(b, d.n[1], g);
    if (!c.dc) c.rhs(b, c.history(d.s[0], d.s[1]) - c.alpha * _q(c, d));
  }

  @override
  double current(Ctx c, Dev d) => c.x[d.br];
  @override
  bool accept(Ctx c, Dev d) {
    d.s[1] = d.s[0];
    d.s[0] = vd(c, d) * d['C'] - _q(c, d);
    return false;
  }
}

/// Solenoid with L(x)=L0 + a*x and co-energy force a*i²/2.
/// Backward Euler for flux and mechanics. Eliminate velocity and position
/// locally and stamp the tangent of flux(i). Stops absorb impact energy.
class SolenoidModel extends TwoTerminal {
  const SolenoidModel();
  @override
  int extra(Dev d) => 1;
  @override
  int get stateSize => 3;
  @override
  bool get nonlinear => true;
  (double, double) _position(Ctx c, Dev d, double i) {
    final k = d['k'], a = d['a'];
    final h = c.h;
    final denom = c.dc ? k : d['mass'] + d['b'] * h + k * h * h;
    final factor = (c.dc ? 1 : h * h) / denom;
    final base = c.dc ? 0 : (d['mass'] * (d.s[0] + h * d.s[1]) + h * d['b'] * d.s[0]) / denom;
    final raw = base + .5 * factor * a * i * i;
    return (raw.clamp(0, d['xmax']), raw > 0 && raw < d['xmax'] ? factor * a * i : 0);
  }

  @override
  void stamp(Ctx c, Dev d) {
    final b = d.br, i = c.x[b];
    c.branch(d.n[0], d.n[1], b);
    c.m(b, d.n[0], 1);
    c.m(b, d.n[1], -1);
    c.m(b, b, -d['r']);
    if (c.dc) return;
    final (x, dx) = _position(c, d, i);
    final l = d['L'] + x * d['a'], dl = dx * d['a'];
    c.m(b, b, -(l + i * dl) / c.h);
    c.rhs(b, (-d.s[2] - i * i * dl) / c.h);
  }

  @override
  double current(Ctx c, Dev d) => c.x[d.br];
  @override
  bool accept(Ctx c, Dev d) {
    final i = current(c, d), x = _position(c, d, i).$1;
    d.s[1] = c.dc || x == 0 || x == d['xmax'] ? 0 : (x - d.s[0]) / c.h;
    d.s[0] = x;
    d.s[2] = (d['L'] + x * d['a']) * i;
    return false;
  }
}

/// One rotating loop with a split-ring commutator. Both back EMF and
/// electromagnetic torque use the same coefficient for a whole time step.
class BrushedModel extends MotorModel {
  const BrushedModel();
  @override
  double coupling(Dev d) => d['kφ'] * math.cos(d.s[2]).abs();
}
