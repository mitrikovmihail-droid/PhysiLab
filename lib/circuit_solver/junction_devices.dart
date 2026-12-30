import 'dart:math' as math;
import 'dart:typed_data';

import '../core/constants.dart';
import '../core/linalg.dart';
import 'engine.dart';
import 'semiconductors.dart';

/// Two transport Ebers-Moll devices sharing a collector. The extra unknown
/// is the internal emitter/base voltage, never a prescribed 2*Vbe drop.
class DarlingtonModel extends DeviceModel {
  const DarlingtonModel();
  @override
  int get pins => 3;
  @override
  bool get nonlinear => true;
  @override
  int get stateSize => 4;
  @override
  int extra(Dev d) => 1;
  Dev _q(Dev d, int k) => Dev(d.id, const BjtModel(1), k == 0 ? d.p : {...d.p, 'β': d['β2']})
    ..n = [d.n[0], k == 0 ? d.n[1] : d.br, k == 0 ? d.br : d.n[2]]
    ..s = Float64List.sublistView(d.s, 2 * k, 2 * k + 2);
  @override
  void stamp(Ctx c, Dev d) {
    for (var k = 0; k < 2; k++) {
      final q = _q(d, k);
      q.model.stamp(c, q);
    }
  }

  @override
  void currents(Ctx c, Dev d, List<double> out) {
    final first = _q(d, 0), second = _q(d, 1);
    first.model.currents(c, first, out);
    final next = List.filled(3, 0.0);
    second.model.currents(c, second, next);
    out[0] += next[0];
    out[2] = next[2];
  }
}

/// Three individual series-resistance Shockley junctions. Pin 0 is the anode.
class RgbModel extends DeviceModel {
  const RgbModel();
  @override
  int get pins => 4;
  @override
  bool get nonlinear => true;
  @override
  int get stateSize => 3;
  @override
  int extra(Dev d) => 3;
  Dev _channel(Dev d, int k) =>
      Dev(d.id, const DiodeModel(), {
          'Is': const [9.3e-20, 1.3e-25, 2.1e-27][k],
          'n': 2,
          'Rs': d['Rs'],
        })
        ..n = [d.n[0], d.n[k + 1]]
        ..br = d.br + k
        ..s = Float64List.sublistView(d.s, k, k + 1);
  @override
  void stamp(Ctx c, Dev d) {
    for (var k = 0; k < 3; k++) {
      final a = _channel(d, k);
      a.model.stamp(c, a);
    }
  }

  @override
  void currents(Ctx c, Dev d, List<double> out) {
    out[0] = 0;
    for (var k = 0; k < 3; k++) {
      out[k + 1] = (c.x[d.br + k] - c.v(d.n[0])) / d['Rs'];
      out[0] -= out[k + 1];
    }
  }
}

double laserPower(Map<String, double> p, double i) => p['η']! * K.h * K.c / (p['λ']! * K.e) * math.max(0, i - p['Ith']!);

/// Abrupt/graded junction with a finite forward continuation. Charge is
/// the integral of incremental capacitance, not C(V)*V.
class VaractorModel extends DiodeModel {
  const VaractorModel();
  @override
  int get stateSize => 3;
  static double capacitance(Map<String, double> p, double v) => p['C0']! / math.pow(1 + math.max(0, -v) / p['φ']!, p['m']!);
  static double charge(Map<String, double> p, double v) {
    if (v >= 0) return p['C0']! * v;
    final a = 1 - p['m']!, x = a * math.log(1 - v / p['φ']!);
    return -p['C0']! * p['φ']! * (x.abs() < 1e-6 ? x * (1 + x / 2) : math.exp(x) - 1) / a;
  }

  @override
  void stamp(Ctx c, Dev d) {
    super.stamp(c, d);
    if (c.dc) return;
    final v = d.s[0];
    c.nonlinear(d.br, d.n[1], c.alpha * charge(d.p, v) + c.history(d.s[1], d.s[2]), c.alpha * capacitance(d.p, v), v);
  }

  @override
  bool accept(Ctx c, Dev d) {
    d.s[2] = d.s[1];
    d.s[1] = charge(d.p, c.v(d.br) - c.v(d.n[1]));
    return false;
  }

  @override
  void stampAc(AcCtx c, Dev d) {
    c.y(d.n[0], d.br, Complex(1 / d['Rs']));
    c.y(d.br, d.n[1], Complex(iv(d, -d['Ur']).$2, c.w * capacitance(d.p, -d['Ur'])));
  }

  @override
  List<Complex> acCurrents(AcCtx c, Dev d, List<Complex> x) {
    final i = ((d.n[0] < 0 ? Complex.zero : x[d.n[0]]) - x[d.br]).scale(1 / d['Rs']);
    return [i, -i];
  }
}
