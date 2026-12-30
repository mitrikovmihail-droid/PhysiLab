import '../core/linalg.dart';
import 'engine.dart';

double effectiveC(Map<String, double> p) => p['C'] ?? p['Cmin']! + p['k']! * (p['Cmax']! - p['Cmin']!);

/// Series r, Ls followed by a shunt C, Rp and (for the bead only) L.
/// Unknowns are terminal current, internal voltage and optional coil current.
/// History uses charge so rotating the tuning capacitor conserves charge
/// in an isolated circuit. Changing C can do mechanical work.
class ReactiveModel extends TwoTerminal {
  const ReactiveModel({this.bead = false});
  final bool bead;
  @override
  int get stateSize => 6;
  @override
  int extra(Dev d) => bead ? 3 : 2;
  @override
  void init(Dev d) {
    d.s[0] = d.s[1] = effectiveC(d.p) * (d.p['U0'] ?? 0);
  }

  double _leak(Dev d) => 1 / (d.p['Rp'] ?? double.infinity);
  @override
  void stamp(Ctx c, Dev d) {
    final b = d.br, u = b + 1, l = u + 1;
    final a = c.dc ? 0.0 : c.alpha, esl = d.p['Ls'] ?? 0;
    c.branch(d.n[0], d.n[1], b);
    c.m(b, d.n[0], 1);
    c.m(b, d.n[1], -1);
    c.m(b, b, -d['r'] - esl * a);
    c.m(b, u, -1);
    c.m(u, b, 1);
    c.m(u, u, -_leak(d) - effectiveC(d.p) * a);
    if (!c.dc) {
      c.rhs(b, esl * c.history(d.s[2], d.s[3]));
      c.rhs(u, c.history(d.s[0], d.s[1]));
    }
    if (bead) {
      c.m(u, l, -1);
      c.m(l, u, 1);
      c.m(l, l, -d['L'] * a);
      if (!c.dc) c.rhs(l, d['L'] * c.history(d.s[4], d.s[5]));
    }
  }

  @override
  double current(Ctx c, Dev d) => c.x[d.br];
  @override
  bool accept(Ctx c, Dev d) {
    for (var k = 0; k < 6; k += 2) {
      d.s[k + 1] = d.s[k];
    }
    d.s[0] = effectiveC(d.p) * c.x[d.br + 1];
    d.s[2] = c.x[d.br];
    if (bead) d.s[4] = c.x[d.br + 2];
    return false;
  }

  @override
  void stampAc(AcCtx c, Dev d) {
    final b = d.br, u = b + 1, l = u + 1;
    const one = Complex(1);
    c.branch(d.n[0], d.n[1], b);
    c.m(b, d.n[0], one);
    c.m(b, d.n[1], -one);
    c.m(b, b, -Complex(d['r'], (d.p['Ls'] ?? 0) * c.w));
    c.m(b, u, -one);
    c.m(u, b, one);
    c.m(u, u, -Complex(_leak(d), effectiveC(d.p) * c.w));
    if (bead) {
      c.m(u, l, -one);
      c.m(l, u, one);
      c.m(l, l, Complex(0, -c.w * d['L']));
    }
  }

  @override
  List<Complex> acCurrents(AcCtx c, Dev d, List<Complex> x) => [x[d.br], -x[d.br]];
}

/// Butterworth–Van Dyke one-mode circuit. The shunt electrode charge
/// has its own branch current, retained in the accepted snapshot.
class Resonator extends ReactiveModel {
  const Resonator();
  @override
  int get stateSize => 8;
  @override
  int extra(Dev d) => 3;
  @override
  void stamp(Ctx c, Dev d) {
    super.stamp(c, d);
    final b = d.br + 2;
    c.branch(d.n[0], d.n[1], b);
    c.m(b, b, 1);
    if (!c.dc) {
      final g = d['Cp'] * c.alpha;
      c.m(b, d.n[0], -g);
      c.m(b, d.n[1], g);
      c.rhs(b, c.history(d.s[6], d.s[7]));
    }
  }

  @override
  double current(Ctx c, Dev d) => c.x[d.br] + c.x[d.br + 2];
  @override
  bool accept(Ctx c, Dev d) {
    super.accept(c, d);
    d.s[7] = d.s[6];
    d.s[6] = d['Cp'] * vd(c, d);
    return false;
  }

  @override
  void stampAc(AcCtx c, Dev d) {
    super.stampAc(c, d);
    final b = d.br + 2, y = Complex(0, c.w * d['Cp']);
    c.branch(d.n[0], d.n[1], b);
    c.m(b, b, const Complex(1));
    c.m(b, d.n[0], -y);
    c.m(b, d.n[1], y);
  }

  @override
  List<Complex> acCurrents(AcCtx c, Dev d, List<Complex> x) {
    final i = x[d.br] + x[d.br + 2];
    return [i, -i];
  }
}
