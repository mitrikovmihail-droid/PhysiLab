import 'devices.dart';
import 'engine.dart';

/// Linear open-circuit voltage E(z)=E0+span*z. Current into + charges.
/// The implicit midpoint integrates the quadratic energy exactly within
/// a step. At the ends an ideal protection circuit limits accepted charge.
class AccumulatorModel extends TwoTerminal {
  const AccumulatorModel();
  @override
  int get stateSize => 2;
  @override
  int extra(Dev d) => 1;
  @override
  void init(Dev d) => d.s[0] = d['z'];
  double _dt(Dev d, Ctx c) => c.dc ? 0 : c.h / d['Q'];
  double _bound(Dev d, Ctx c, bool high) => c.dc ? 0 : ((high ? 1 : 0) - d.s[0]) / _dt(d, c);
  @override
  void stamp(Ctx c, Dev d) {
    final b = d.br;
    c.branch(d.n[0], d.n[1], b);
    if (d.s[1] != 0) {
      c.m(b, b, 1);
      c.rhs(b, _bound(d, c, d.s[1] > 0));
      return;
    }
    c.m(b, d.n[0], 1);
    c.m(b, d.n[1], -1);
    c.m(b, b, -d['r'] - .5 * d['span'] * _dt(d, c));
    c.rhs(b, c.sourceScale * (d['E0'] + d['span'] * d.s[0]));
  }

  @override
  bool region(Ctx c, Dev d) {
    final i = (vd(c, d) - c.sourceScale * (d['E0'] + d['span'] * d.s[0])) / (d['r'] + .5 * d['span'] * _dt(d, c));
    final lo = c.dc && d.s[0] > 0 ? double.negativeInfinity : _bound(d, c, false);
    final hi = c.dc && d.s[0] < 1 ? double.infinity : _bound(d, c, true);
    final mode = i < lo - 1e-10
        ? -1.0
        : i > hi + 1e-10
        ? 1.0
        : 0.0;
    if (d.s[1] == mode) return false;
    d.s[1] = mode;
    return true;
  }

  @override
  double current(Ctx c, Dev d) => c.x[d.br];
  @override
  bool accept(Ctx c, Dev d) {
    if (!c.dc) d.s[0] = (d.s[0] + _dt(d, c) * current(c, d)).clamp(0, 1);
    return false;
  }
}

/// Mechanically linked NO and NC paths. Timers advance only on the
/// predictor; the coil history is accepted after the contact re-solve.
class ContactorModel extends DeviceModel {
  const ContactorModel();
  @override
  int get pins => 6;
  @override
  int extra(Dev d) => 1;
  @override
  int get stateSize => 4;
  int _at(Dev d) => d.s[2] > .5 ? 2 : 4;
  @override
  void stamp(Ctx c, Dev d) {
    const InductorModel().stamp(c, d);
    final j = _at(d);
    c.g(d.n[j], d.n[j + 1], 1 / d['Rc']);
  }

  @override
  void currents(Ctx c, Dev d, List<double> out) {
    out.fillRange(0, 6, 0);
    out[0] = c.x[d.br];
    out[1] = -out[0];
    final j = _at(d);
    out[j] = (c.v(d.n[j]) - c.v(d.n[j + 1])) / d['Rc'];
    out[j + 1] = -out[j];
  }

  @override
  bool transition(Ctx c, Dev d) {
    final i = c.x[d.br].abs(), on = d.s[2] > .5;
    final request = on ? i <= d['Ion'] * d['k'] : i >= d['Ion'];
    d.s[3] = request ? d.s[3] + c.h : 0;
    if (!request || (!c.dc && d.s[3] < d['td'])) return false;
    d.s[2] = on ? 0 : 1;
    d.s[3] = 0;
    return true;
  }

  @override
  bool accept(Ctx c, Dev d) => const InductorModel().accept(c, d);
}
