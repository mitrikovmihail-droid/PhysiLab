import 'dart:math' as math;

import '../core/linalg.dart' show Complex;
import 'devices.dart' show thermalVoltage;
import 'engine.dart';

const _vt = thermalVoltage;

/// Ограничаване на стъпката на Нютон върху p-n преход (Nagel, SPICE2).
double pnjlim(double vnew, double vold, double nvt, double vcrit) {
  if (vnew > vcrit && (vnew - vold).abs() > 2 * nvt) {
    if (vold > 0) {
      final arg = 1 + (vnew - vold) / nvt;
      return arg > 0 ? vold + nvt * math.log(arg) : vcrit;
    }
    return nvt * math.log(math.max(vnew / nvt, 1e-9));
  }
  return vnew;
}

double _vcrit(double iS, double nvt) => nvt * math.log(nvt / (math.sqrt2 * iS));

/// Ток и проводимост на p-n преход; над exp(80) – линейно продължение.
(double, double) junction(double v, double iS, double nvt) {
  final x = v / nvt;
  if (x > 80) {
    final e = math.exp(80.0);
    return (iS * (e * (1 + x - 80) - 1), iS * e / nvt);
  }
  if (x < -40) return (-iS, 0);
  final e = math.exp(x);
  return (iS * (e - 1), iS * e / nvt);
}

/// Диод по уравнението на Шокли с последователно съпротивление Rs,
/// по избор ценеров пробив Uz и фототок Iph (фотодиод, слънчева клетка).
/// Изводи: анод, катод. Вътрешен възел: зад Rs. s0 – напрежение на прехода.
class DiodeModel extends TwoTerminal {
  const DiodeModel({this.photo});
  final double Function(Map<String, double> p)? photo;
  @override
  int extra(Dev d) => 1;
  @override
  int get stateSize => 1;
  @override
  bool get nonlinear => true;

  double iph(Dev d) => photo?.call(d.p) ?? 0;

  /// Ток на прехода и производна при напрежение v.
  (double, double) iv(Dev d, double v) {
    final nvt = d['n'] * _vt;
    var (i, g) = junction(v, d['Is'], nvt);
    final uz = d.p['Uz'];
    if (uz != null) {
      // Пробив: експонента, нормирана да даде 5 mA точно при Uz.
      final (ib, gb) = junction(-v - uz, 5e-3, 2 * _vt);
      i -= ib + 5e-3;
      g += gb;
    }
    final rsh = d.p['Rsh'];
    if (rsh != null) {
      i += v / rsh;
      g += 1 / rsh;
    }
    return (i, g);
  }

  @override
  void stamp(Ctx c, Dev d) {
    final j = d.br, k = d.n[1];
    c.g(d.n[0], j, 1 / math.max(d['Rs'], 1e-4));
    final nvt = d['n'] * _vt;
    var v = c.v(j) - c.v(k);
    final uz = d.p['Uz'];
    if (uz != null && v < -uz * 0.5) {
      v = -(pnjlim(-v - uz, -d.s[0] - uz, 2 * _vt, 4 * _vt) + uz);
    } else {
      v = pnjlim(v, d.s[0], nvt, _vcrit(d['Is'], nvt));
    }
    c.limit(c.v(j) - c.v(k), v);
    d.s[0] = v;
    final (i, g) = iv(d, v);
    c.nonlinear(j, k, i - iph(d), g + c.gmin, v);
  }

  @override
  double current(Ctx c, Dev d) => (c.v(d.n[0]) - c.x[d.br]) / math.max(d['Rs'], 1e-4);
}

/// Варистор (MOV): i = I₁·(|u|/U₁)^α·sgn u.
class VaristorModel extends TwoTerminal {
  const VaristorModel();
  @override
  bool get nonlinear => true;
  @override
  int get stateSize => 1;
  static double i(Map<String, double> p, double v) => 1e-3 * math.pow(v.abs() / p['U1']!, p['α']!) * v.sign;
  @override
  void stamp(Ctx c, Dev d) {
    // Стъпката се ограничава, защото α е голямо.
    var v = vd(c, d);
    final lim = d['U1'] * 0.05 + 0.02 * d.s[0].abs();
    if (v.abs() > d['U1'] * 0.8 && (v - d.s[0]).abs() > lim) {
      v = d.s[0] + lim * (v - d.s[0]).sign;
      if (v.abs() < d['U1'] * 0.8) v = d['U1'] * 0.8 * vd(c, d).sign;
    }
    c.limit(vd(c, d), v);
    d.s[0] = v;
    final cur = i(d.p, v);
    final g = v == 0 ? 0.0 : cur / v * d['α'];
    c.nonlinear(d.n[0], d.n[1], cur, g + 1e-12, v);
  }

  @override
  double current(Ctx c, Dev d) => i(d.p, vd(c, d));
}

/// Биполярен транзистор по транспортния модел на Еберс–Мол.
/// Изводи: C, B, E. [pol] = +1 за NPN, −1 за PNP.
class BjtModel extends DeviceModel {
  const BjtModel(this.pol);
  final double pol;
  @override
  int get pins => 3;
  @override
  int get stateSize => 2;
  @override
  bool get nonlinear => true;

  static ({double ic, double ib, double gmf, double gmr, double gpi, double gmu}) eval(Map<String, double> p, double vbe, double vbc) {
    final iS = p['Is']!;
    final (f, gf) = junction(vbe, iS, _vt);
    final (r, gr) = junction(vbc, iS, _vt);
    final bf = p['β']!, br = p['βr'] ?? 1;
    return (ic: f - r - r / br, ib: f / bf + r / br, gmf: gf, gmr: gr, gpi: gf / bf, gmu: gr / br);
  }

  @override
  void stamp(Ctx c, Dev d) {
    final nc = d.n[0], nb = d.n[1], ne = d.n[2];
    final vc = _vcrit(d['Is'], _vt);
    final vbe = pnjlim(pol * (c.v(nb) - c.v(ne)), d.s[0], _vt, vc);
    final vbc = pnjlim(pol * (c.v(nb) - c.v(nc)), d.s[1], _vt, vc);
    c.limit(pol * (c.v(nb) - c.v(ne)), vbe);
    c.limit(pol * (c.v(nb) - c.v(nc)), vbc);
    d.s[0] = vbe;
    d.s[1] = vbc;
    final m = eval(d.p, vbe, vbc);
    // B–E и B–C преходи.
    c.g(nb, ne, m.gpi + c.gmin);
    c.g(nb, nc, m.gmu + c.gmin);
    final ibe = m.gpi * vbe, ibc = m.gmu * vbc;
    final (f, _) = junction(vbe, d['Is'], _vt);
    final (r, _) = junction(vbc, d['Is'], _vt);
    c.current(nb, ne, pol * (f / d['β'] - ibe));
    c.current(nb, nc, pol * (r / (d.p['βr'] ?? 1) - ibc));
    // Пренесен ток C→E.
    c.vccs(nc, ne, nb, ne, m.gmf);
    c.vccs(nc, ne, nb, nc, -m.gmr);
    c.current(nc, ne, pol * ((f - r) - m.gmf * vbe + m.gmr * vbc));
  }

  @override
  void currents(Ctx c, Dev d, List<double> out) {
    final m = eval(d.p, pol * (c.v(d.n[1]) - c.v(d.n[2])), pol * (c.v(d.n[1]) - c.v(d.n[0])));
    out[0] = pol * m.ic;
    out[1] = pol * m.ib;
    out[2] = -out[0] - out[1];
  }
}

/// Полеви транзистор, модел ниво 1 (Шихман–Ходжис). Изводи: D, G, S.
/// Vt > 0 – обогатен режим; за JFET се ползва Vt = Up < 0 и K = 2·Idss/Up².
/// Управляващият електрод не консумира постоянен ток.
class FetModel extends DeviceModel {
  const FetModel(this.pol, {this.jfet = false});
  final double pol;
  final bool jfet;
  @override
  int get pins => 3;
  @override
  bool get nonlinear => true;
  @override
  int get stateSize => 2;

  static double kOf(Map<String, double> p, bool jfet) => jfet ? 2 * p['Idss']! / (p['Up']! * p['Up']!) : p['K']!;
  static double vtOf(Map<String, double> p, bool jfet) => jfet ? p['Up']! : p['Ut']!;

  /// Ток и проводимости за uDS ≥ 0.
  static (double, double, double) eval(double k, double vt, double lam, double vgs, double vds) {
    final ov = vgs - vt;
    if (ov <= 0) return (0, 0, 0);
    final m = 1 + lam * vds;
    if (vds < ov) {
      final q = ov * vds - vds * vds / 2;
      return (k * q * m, k * vds * m, k * ((ov - vds) * m + lam * q));
    }
    final q = ov * ov / 2;
    return (k * q * m, k * ov * m, k * q * lam);
  }

  (double, double, double, bool) _op(Dev d, double vd, double vg, double vs) {
    final rev = pol * (vd - vs) < 0;
    final dd = rev ? vs : vd, ss = rev ? vd : vs;
    final (i, gm, gds) = eval(kOf(d.p, jfet), vtOf(d.p, jfet), d.p['λ'] ?? 0, pol * (vg - ss), pol * (dd - ss));
    return (i, gm, gds, rev);
  }

  @override
  void stamp(Ctx c, Dev d) {
    // Ограничена промяна между итерациите – квадратичният модел е стръмен.
    double lim(double v, int k) {
      final o = d.s[k];
      final x = (v - o).abs() > 2 ? o + 2 * (v - o).sign : v;
      d.s[k] = x;
      return c.limit(v, x);
    }

    final vs = c.v(d.n[2]);
    final vgs = lim(c.v(d.n[1]) - vs, 0), vds = lim(c.v(d.n[0]) - vs, 1);
    final (i, gm, gds, rev) = _op(d, vds, vgs, 0);
    final dr = rev ? d.n[2] : d.n[0], so = rev ? d.n[0] : d.n[2];
    c.vccs(dr, so, d.n[1], so, gm);
    c.g(dr, so, gds + 1e-11);
    final vg1 = rev ? vgs - vds : vgs, vd1 = rev ? -vds : vds;
    c.current(dr, so, pol * i - gm * vg1 - gds * vd1);
  }

  @override
  void currents(Ctx c, Dev d, List<double> out) {
    final (i, _, _, rev) = _op(d, c.v(d.n[0]), c.v(d.n[1]), c.v(d.n[2]));
    out[0] = pol * (rev ? -i : i);
    out[1] = 0;
    out[2] = -out[0];
  }
}

/// IGBT: MOSFET канал, последователно с p-n преход на колектора.
/// Изводи: C, G, E; вътрешен възел между прехода и канала.
class IgbtModel extends DeviceModel {
  const IgbtModel();
  @override
  int get pins => 3;
  @override
  int extra(Dev d) => 1;
  @override
  int get stateSize => 3;
  @override
  bool get nonlinear => true;
  static const _is = 1e-12;
  @override
  void stamp(Ctx c, Dev d) {
    final x = d.br;
    final vj = pnjlim(c.v(d.n[0]) - c.v(x), d.s[2], _vt, _vcrit(_is, _vt));
    c.limit(c.v(d.n[0]) - c.v(x), vj);
    d.s[2] = vj;
    final (i, g) = junction(vj, _is, _vt);
    c.nonlinear(d.n[0], x, i, g + 1e-12, vj);
    final vgs = c.v(d.n[1]) - c.v(d.n[2]), vds = c.v(x) - c.v(d.n[2]);
    final (im, gm, gds) = FetModel.eval(d['K'], d['Ut'], 0.01, vgs, math.max(0, vds));
    c.vccs(x, d.n[2], d.n[1], d.n[2], gm);
    c.g(x, d.n[2], gds + 1e-9);
    c.current(x, d.n[2], im - gm * vgs - gds * math.max(0, vds));
  }

  @override
  void currents(Ctx c, Dev d, List<double> out) {
    final (i, _) = junction(c.v(d.n[0]) - c.v(d.br), _is, _vt);
    out[0] = i;
    out[1] = 0;
    out[2] = -i;
  }
}

/// Тиристорна фамилия. Проводимостта е със запомняне (s0): 0 – запушен,
/// ±1 – отпушен в съответната посока.
/// SCR: изводи A, K, G. Триак: MT2, MT1, G. Диак: два извода, пробив Ubo.
class ThyristorModel extends DeviceModel {
  const ThyristorModel({required this.bidirectional, required this.gate});
  final bool bidirectional, gate;
  static const _vf = 0.9, _rg = 200.0;
  @override
  int get pins => gate ? 3 : 2;
  @override
  int get stateSize => 1;

  double _i(Ctx c, Dev d) {
    final v = c.v(d.n[0]) - c.v(d.n[1]);
    return d.s[0] == 0 ? v * 1e-7 : (v - _vf * d.s[0]) / d['Ron'];
  }

  @override
  void stamp(Ctx c, Dev d) {
    if (gate) c.g(d.n[2], d.n[1], 1 / _rg);
    if (d.s[0] == 0) {
      c.g(d.n[0], d.n[1], 1e-7);
    } else {
      final g = 1 / d['Ron'];
      c.g(d.n[0], d.n[1], g);
      c.current(d.n[0], d.n[1], -g * _vf * d.s[0]);
    }
  }

  @override
  void currents(Ctx c, Dev d, List<double> out) {
    final i = _i(c, d);
    final ig = gate ? (c.v(d.n[2]) - c.v(d.n[1])) / _rg : 0.0;
    out[0] = i;
    if (gate) out[2] = ig;
    out[1] = -i - ig;
  }

  @override
  bool transition(Ctx c, Dev d) {
    final v = c.v(d.n[0]) - c.v(d.n[1]);
    final old = d.s[0];
    final ig = gate ? (c.v(d.n[2]) - c.v(d.n[1])) / _rg : 0.0;
    final trig = gate ? (bidirectional ? ig.abs() : ig) >= d['Igt'] : v.abs() >= d['Ubo'];
    if (old == 0) {
      if (trig && v.abs() > _vf + 0.1 && (bidirectional || v > 0)) d.s[0] = v.sign;
    } else {
      final forward = _i(c, d) * old;
      // SCR: Ih се определя без ток на гейта (ST AN4608, стр. 2).
      // Учебен модел: активен положителен гейт поддържа проводимостта
      // при положителен аноден ток. Обратният ток гаси и при активен гейт.
      final sustained = gate && !bidirectional && trig;
      if (forward < d['Ih'] && (!sustained || forward <= 0)) d.s[0] = 0;
    }
    return d.s[0] != old;
  }
}

/// Оптрон: светодиод (A, K) и фототранзистор (C, E) с коефициент CTR.
class OptoModel extends DeviceModel {
  const OptoModel();
  @override
  int get pins => 4;
  @override
  int get stateSize => 2;
  @override
  bool get nonlinear => true;
  static const _is = 1e-18, _n = 1.3;

  @override
  void stamp(Ctx c, Dev d) {
    final v = pnjlim(c.v(d.n[0]) - c.v(d.n[1]), d.s[0], _n * _vt, _vcrit(_is, _n * _vt));
    c.limit(c.v(d.n[0]) - c.v(d.n[1]), v);
    d.s[0] = v;
    final (i, g) = junction(v, _is, _n * _vt);
    c.nonlinear(d.n[0], d.n[1], i, g + c.gmin, v);
    // Допирателната от областта на насищане прескача нулата; вместо това се
    // пристъпва към нея геометрично (кривата е вдлъбната и оттам Нютон е монотонен).
    final want = c.v(d.n[2]) - c.v(d.n[3]), old = d.s[1];
    final vce = c.limit(want, want * old < 0 && old.abs() > 1e-6 ? old / 4 : want);
    d.s[1] = vce;
    final th = _tanh(vce / 0.2), ctr = d['CTR'];
    final ic = ctr * i * th, gce = ctr * i * (1 - th * th) / 0.2, gm = ctr * g * th;
    c.vccs(d.n[2], d.n[3], d.n[0], d.n[1], gm);
    c.g(d.n[2], d.n[3], gce + 1e-12);
    c.current(d.n[2], d.n[3], ic - gm * v - gce * vce);
  }

  static double _tanh(double x) => 1 - 2 / (math.exp(math.min(2 * x, 700)) + 1);
  @override
  void currents(Ctx c, Dev d, List<double> out) {
    final (i, _) = junction(c.v(d.n[0]) - c.v(d.n[1]), _is, _n * _vt);
    final ic = d['CTR'] * i * _tanh((c.v(d.n[2]) - c.v(d.n[3])) / 0.2);
    out[0] = i;
    out[1] = -i;
    out[2] = ic;
    out[3] = -ic;
  }
}

/// Операционен усилвател: краен коефициент A и насищане при ±(Us − 1,5 V).
/// Изводи: +, −, OUT. Изходният ток се взема от (неизобразеното) захранване.
/// s0: 0 – линейна област, ±1 – насищане.
class OpAmpModel extends DeviceModel {
  const OpAmpModel();
  @override
  int get pins => 3;
  @override
  int extra(Dev d) => 1;
  @override
  int get stateSize => 1;
  static double sat(Map<String, double> p) => math.max(p['Us']! - 1.5, 0.1);
  @override
  void stamp(Ctx c, Dev d) {
    c.m(d.n[2], d.br, 1);
    c.m(d.br, d.n[2], 1);
    if (d.s[0] == 0) {
      c.m(d.br, d.n[0], -d['A']);
      c.m(d.br, d.n[1], d['A']);
    } else {
      c.rhs(d.br, d.s[0] * sat(d.p) * c.sourceScale);
    }
  }

  /// За синусоидален анализ усилвателят се приема за ненаситен.
  @override
  void stampAc(AcCtx c, Dev d) {
    c.m(d.n[2], d.br, const Complex(1));
    c.m(d.br, d.n[2], const Complex(1));
    c.m(d.br, d.n[0], Complex(-d['A']));
    c.m(d.br, d.n[1], Complex(d['A']));
  }

  @override
  List<Complex> acCurrents(AcCtx c, Dev d, List<Complex> x) => [Complex.zero, Complex.zero, x[d.br]];

  @override
  bool region(Ctx c, Dev d) {
    final lim = sat(d.p), old = d.s[0];
    final ideal = d['A'] * (c.v(d.n[0]) - c.v(d.n[1]));
    if (old == 0) {
      final o = c.v(d.n[2]);
      if (o.abs() > lim * (1 + 1e-9)) d.s[0] = o.sign;
    } else if (ideal * old < lim * (1 - 1e-9)) {
      d.s[0] = 0;
    }
    return d.s[0] != old;
  }

  @override
  void currents(Ctx c, Dev d, List<double> out) {
    out[0] = out[1] = 0;
    out[2] = c.x[d.br];
  }
}

/// Зависим източник. Изводи: C+, C−, O+, O−. [volt] – напрежение k·Uc,
/// иначе ток g·Uc, който излиза от O+ към товара.
class ControlledSource extends DeviceModel {
  const ControlledSource(this.volt);
  final bool volt;
  @override
  int get pins => 4;
  @override
  int extra(Dev d) => volt ? 1 : 0;
  @override
  void stamp(Ctx c, Dev d) {
    final n = d.n;
    if (!volt) return c.vccs(n[3], n[2], n[0], n[1], d['k']);
    c.branch(n[2], n[3], d.br);
    c.m(d.br, n[2], 1);
    c.m(d.br, n[3], -1);
    c.m(d.br, n[0], -d['k']);
    c.m(d.br, n[1], d['k']);
  }

  @override
  void stampAc(AcCtx c, Dev d) {
    final n = d.n, k = Complex(d['k']);
    if (volt) {
      c.branch(n[2], n[3], d.br);
      c.m(d.br, n[2], const Complex(1));
      c.m(d.br, n[3], const Complex(-1));
      c.m(d.br, n[0], -k);
      c.m(d.br, n[1], k);
    } else {
      c.m(n[3], n[0], k);
      c.m(n[3], n[1], -k);
      c.m(n[2], n[0], -k);
      c.m(n[2], n[1], k);
    }
  }

  @override
  List<Complex> acCurrents(AcCtx c, Dev d, List<Complex> x) {
    Complex v(int n) => n < 0 ? Complex.zero : x[n];
    final i = volt ? x[d.br] : (v(d.n[0]) - v(d.n[1])) * Complex(-d['k']);
    return [Complex.zero, Complex.zero, i, -i];
  }

  @override
  void currents(Ctx c, Dev d, List<double> out) {
    out[0] = out[1] = 0;
    out[2] = volt ? c.x[d.br] : -d['k'] * (c.v(d.n[0]) - c.v(d.n[1]));
    out[3] = -out[2];
  }
}

/// Компаратор с хистерезис Uh и краен изход: високо ниво Uoh, ниско Uol.
/// Превключва в края на стъпката, т.е. със закъснение от една стъпка.
class ComparatorModel extends DeviceModel {
  const ComparatorModel();
  @override
  int get pins => 3;
  @override
  int extra(Dev d) => 1;
  @override
  int get stateSize => 1;
  @override
  void init(Dev d) => d.s[0] = d.p['init'] ?? 1;
  @override
  void stamp(Ctx c, Dev d) {
    c.m(d.n[2], d.br, 1);
    c.m(d.br, d.n[2], 1);
    c.rhs(d.br, d.s[0] > 0.5 ? d['Uoh'] : d['Uol']);
  }

  @override
  bool transition(Ctx c, Dev d) {
    final vd = c.v(d.n[0]) - c.v(d.n[1]), h = (d.p['Uh'] ?? 0) / 2;
    final old = d.s[0];
    if (old > 0.5 ? vd < -h - 1e-12 : vd > h + 1e-12) d.s[0] = old > 0.5 ? 0 : 1;
    return d.s[0] != old;
  }

  @override
  void currents(Ctx c, Dev d, List<double> out) {
    out[0] = out[1] = 0;
    out[2] = c.x[d.br];
  }
}

/// Таймер 555 – функционален модел: делител 1/3–2/3 Ucc, RS тригер и
/// разрядeн ключ. Изводи: VCC, GND, TRIG, THR, OUT, DIS. s0 – изход.
class Timer555Model extends DeviceModel {
  const Timer555Model();
  @override
  int get pins => 6;
  @override
  int get stateSize => 1;
  static const _rOut = 10.0, _rDis = 15.0;
  @override
  void stamp(Ctx c, Dev d) {
    final hi = d.s[0] > 0.5;
    c.g(d.n[0], d.n[1], 1 / 15e3);
    c.g(d.n[4], hi ? d.n[0] : d.n[1], 1 / _rOut);
    if (!hi) c.g(d.n[5], d.n[1], 1 / _rDis);
  }

  @override
  bool transition(Ctx c, Dev d) {
    final g = c.v(d.n[1]), u = c.v(d.n[0]) - g;
    final old = d.s[0];
    if (c.v(d.n[2]) - g < u / 3) {
      d.s[0] = 1;
    } else if (c.v(d.n[3]) - g > 2 * u / 3) {
      d.s[0] = 0;
    }
    return d.s[0] != old;
  }

  @override
  void currents(Ctx c, Dev d, List<double> out) {
    final hi = d.s[0] > 0.5;
    final q = (c.v(d.n[0]) - c.v(d.n[1])) / 15e3;
    final o = (c.v(d.n[4]) - c.v(hi ? d.n[0] : d.n[1])) / _rOut;
    final dis = hi ? 0.0 : (c.v(d.n[5]) - c.v(d.n[1])) / _rDis;
    out[0] = q - (hi ? o : 0);
    out[1] = -q - (hi ? 0 : o) - dis;
    out[2] = out[3] = 0;
    out[4] = o;
    out[5] = dis;
  }
}

/// Линеен стабилизатор (78xx): изводи IN, GND, OUT. Uизх = Un, докато
/// Uвх ≥ Un + Udo; под тази граница Uизх = Uвх − Udo. s0 – област.
class RegulatorModel extends DeviceModel {
  const RegulatorModel();
  @override
  int get pins => 3;
  @override
  int extra(Dev d) => 1;
  @override
  int get stateSize => 1;
  // At a cold start the input has not been solved yet. Imposing Un on
  // a discharged output capacitor would inject C*Un/h on the first Newton
  // iteration. Start open and select dropout or regulation from solved Vin.
  @override
  void init(Dev d) => d.s[0] = 2;

  @override
  void stamp(Ctx c, Dev d) {
    final i = d.br; // ток IN→OUT
    c.branch(d.n[0], d.n[2], i);
    c.g(d.n[0], d.n[1], 1 / 2000); // собствена консумация ≈ mA
    if (d.s[0] == 2) {
      c.m(i, i, 1);
      return;
    }
    c.m(i, d.n[2], 1);
    if (d.s[0] == 0) {
      c.m(i, d.n[1], -1);
      c.rhs(i, d['Un'] * c.sourceScale);
    } else {
      c.m(i, d.n[0], -1);
      c.rhs(i, -d['Udo']);
    }
  }

  @override
  bool region(Ctx c, Dev d) {
    final vin = c.v(d.n[0]) - c.v(d.n[1]);
    final r = vin >= d['Un'] + d['Udo'] ? 0.0 : (vin > d['Udo'] ? 1.0 : 2.0);
    if (r == d.s[0]) return false;
    d.s[0] = r;
    return true;
  }

  @override
  void currents(Ctx c, Dev d, List<double> out) {
    final q = (c.v(d.n[0]) - c.v(d.n[1])) / 2000;
    out[0] = c.x[d.br] + q;
    out[1] = -q;
    out[2] = -c.x[d.br];
  }
}
