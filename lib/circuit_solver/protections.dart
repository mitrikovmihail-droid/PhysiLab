import 'engine.dart';

/// Ambient temperature is an external stimulus, without self-heating.
class ThermalCutoff extends TwoTerminal {
  const ThermalCutoff();
  @override
  int get stateSize => 1;
  double g(Dev d) => d.s[0] == 1 ? 1e-10 : 1 / d['r'];
  @override
  void stamp(Ctx c, Dev d) => c.g(d.n[0], d.n[1], g(d));
  @override
  double current(Ctx c, Dev d) => vd(c, d) * g(d);
  @override
  bool transition(Ctx c, Dev d) {
    if (d.s[0] == 1 || d['T'] < d['Tc']) return false;
    d.s[0] = 1;
    return true;
  }
}

/// Simplified symmetric gas tube. Re-ignition requires the dead time
/// to expire. No plasma kinetics, surge ratings or ageing.
class GasTube extends TwoTerminal {
  const GasTube();
  @override
  int get stateSize => 2;
  double g(Dev d) => d.s[0] == 1 ? 1 / d['r'] : 1e-10;
  @override
  void stamp(Ctx c, Dev d) => c.g(d.n[0], d.n[1], g(d));
  @override
  double current(Ctx c, Dev d) => vd(c, d) * g(d);
  @override
  bool transition(Ctx c, Dev d) {
    if (d.s[0] == 1) {
      if (current(c, d).abs() >= d['Ih']) return false;
      d.s[0] = 0;
      d.s[1] = c.t + d['td'];
      return true;
    }
    if (c.t < d.s[1] || vd(c, d).abs() < d['Ub']) return false;
    d.s[0] = 1;
    return true;
  }
}

/// Two poles, both current arrows pointing from source to load.
/// Only consecutive samples above the residual-current threshold count.
class ResidualTrip extends DeviceModel {
  const ResidualTrip();
  @override
  int get pins => 4;
  @override
  int get stateSize => 2;
  double g(Dev d) => d.s[0] == 1 ? 1e-10 : 1 / d['r'];
  double i(Ctx c, Dev d, int k) => (c.v(d.n[k]) - c.v(d.n[k + 1])) * g(d);
  @override
  void stamp(Ctx c, Dev d) {
    c.g(d.n[0], d.n[1], g(d));
    c.g(d.n[2], d.n[3], g(d));
  }

  @override
  void currents(Ctx c, Dev d, List<double> out) {
    out[0] = i(c, d, 0);
    out[1] = -out[0];
    out[2] = i(c, d, 2);
    out[3] = -out[2];
  }

  @override
  bool transition(Ctx c, Dev d) {
    if (d.s[0] == 1) return false;
    if ((i(c, d, 0) + i(c, d, 2)).abs() < d['Id']) {
      d.s[1] = 0;
      return false;
    }
    d.s[1] += c.dc ? d['td'] : c.h;
    if (d.s[1] + 1e-15 < d['td']) return false;
    d.s[0] = 1;
    return true;
  }
}
