import 'dart:math' as math;
import 'dart:typed_data';

import '../core/constants.dart';
import '../core/linalg.dart' show Complex;
import 'devices.dart';
import 'engine.dart';
import 'junction_devices.dart';
import 'semiconductors.dart';

/// Част от съставен модел. Възел k ≥ 0 е извод на компонента, а −1, −2 …
/// са вътрешните възли.
class Sub {
  const Sub(this.model, this.n, this.p);
  final DeviceModel model;
  final List<int> n;
  final Map<String, double> p;
}

/// Компонент, съставен от вече проверени модели. Уравненията, състоянията и
/// токовете се събират, така че законите на Кирхоф важат по построение.
abstract class CompositeModel extends DeviceModel {
  const CompositeModel();
  int get inner => 0;
  List<Sub> subs(Dev d);
  List<Dev> _devs(Dev d, {bool states = true}) {
    var b = d.br + inner, q = 0;
    return [
      for (final u in subs(d))
        () {
          final e = Dev(d.id, u.model, u.p)..br = b;
          if (states) {
            e
              ..n = [for (final k in u.n) k >= 0 ? d.n[k] : d.br - 1 - k]
              ..s = Float64List.sublistView(d.s, q, q + u.model.stateSize);
          }
          b += u.model.extra(e);
          q += u.model.stateSize;
          return e;
        }(),
    ];
  }

  @override
  int extra(Dev d) => inner + _devs(d, states: false).fold(0, (s, e) => s + e.model.extra(e));
  @override
  void init(Dev d) {
    for (final e in _devs(d)) {
      e.model.init(e);
    }
  }

  @override
  void stamp(Ctx c, Dev d) {
    for (final e in _devs(d)) {
      e.model.stamp(c, e);
    }
  }

  @override
  void stampAc(AcCtx c, Dev d) {
    for (final e in _devs(d)) {
      e.model.stampAc(c, e);
    }
  }

  @override
  bool transition(Ctx c, Dev d) => _any(d, (e) => e.model.transition(c, e));
  @override
  bool accept(Ctx c, Dev d) => _any(d, (e) => e.model.accept(c, e));
  @override
  bool region(Ctx c, Dev d) => _any(d, (e) => e.model.region(c, e));
  bool _any(Dev d, bool Function(Dev e) f) {
    var r = false;
    for (final e in _devs(d)) {
      if (f(e)) r = true;
    }
    return r;
  }

  @override
  void currents(Ctx c, Dev d, List<double> out) {
    out.fillRange(0, pins, 0);
    for (final (k, e) in _devs(d).indexed) {
      final i = List.filled(e.model.pins, 0.0), map = subs(d)[k].n;
      e.model.currents(c, e, i);
      for (var j = 0; j < i.length; j++) {
        if (map[j] >= 0) out[map[j]] += i[j];
      }
    }
  }

  @override
  List<Complex> acCurrents(AcCtx c, Dev d, List<Complex> x) {
    final out = List.filled(pins, Complex.zero);
    for (final (k, e) in _devs(d).indexed) {
      final i = e.model.acCurrents(c, e, x), map = subs(d)[k].n;
      for (var j = 0; j < i.length; j++) {
        if (map[j] >= 0) out[map[j]] = out[map[j]] + i[j];
      }
    }
    return out;
  }
}

// ───────────────────────── Измервателни източници ─────────────────────────

/// Източник с ограничение. Лабораторно захранване: напрежение U, докато токът
/// е под min(I, P/u); енергия не приема. SMU ([smu]): четири квадранта,
/// режим напрежение или ток със зададен предел на другата величина.
/// s0: 0 – зададената величина се поддържа, ±1 – активно ограничение.
class LimitedSource extends TwoTerminal {
  const LimitedSource({this.smu = false});
  final bool smu;
  static const rOut = 1e-3, _eps = 1e-9;
  @override
  int extra(Dev d) => 1;
  @override
  int get stateSize => 1;
  @override
  bool get nonlinear => true;
  bool amps(Dev d) => smu && d['mode'] > .5;
  double _hi(Dev d, double v) => smu ? d['Ic'] : (v > 0 ? math.min(d['I'], d['P'] / v) : d['I']);
  double _lo(Dev d) => smu ? -d['Ic'] : -1e-6;
  @override
  void stamp(Ctx c, Dev d) {
    final b = d.br, st = d.s[0];
    c.branch(d.n[0], d.n[1], b);
    void volts(double u) {
      c.m(b, d.n[0], 1);
      c.m(b, d.n[1], -1);
      c.m(b, b, -rOut);
      c.rhs(b, u * c.sourceScale);
    }

    void current(double i, [double slope = 0, double v = 0]) {
      // −i_клон = i + slope·(u − v)
      c.m(b, b, 1);
      c.m(b, d.n[0], slope);
      c.m(b, d.n[1], -slope);
      c.rhs(b, slope * v - i * c.sourceScale);
    }

    if (amps(d)) return st == 0 ? current(d['I']) : volts(st * d['Uc']);
    if (st == 0) return volts(d['U']);
    if (st < 0) return current(_lo(d));
    final v = vd(c, d), i = _hi(d, v);
    current(i, i < d.p['I']! && !smu ? -i / v : 0, v);
  }

  @override
  bool region(Ctx c, Dev d) {
    final v = vd(c, d), i = -c.x[d.br], old = d.s[0];
    final (double q, double set, double other, double hi, double lo) = amps(d)
        ? (v, d['I'] * c.sourceScale, i, d['Uc'] * c.sourceScale, -d['Uc'] * c.sourceScale)
        : (i, d['U'] * c.sourceScale, v, _hi(d, v) * c.sourceScale, _lo(d) * c.sourceScale);
    if (old == 0) {
      d.s[0] = q > hi + _eps
          ? 1
          : q < lo - _eps
          ? -1
          : 0;
    } else if ((other - set) * old > _eps) {
      d.s[0] = 0;
    }
    return d.s[0] != old;
  }

  @override
  double current(Ctx c, Dev d) => c.x[d.br];
}

/// Електронен товар: i = I, u/R или P/u, но не повече от u/Rmin (напълно
/// отпушен транзистор). При обратна полярност провежда вграденият диод,
/// представен само със съпротивлението Rmin.
class ElectronicLoad extends TwoTerminal {
  const ElectronicLoad();
  @override
  bool get nonlinear => true;
  (double, double) iv(Ctx c, Dev d, double v) {
    if (v <= 0) return (v / d['Rmin'], 1 / d['Rmin']);
    final (i, g) = switch (d['mode'].round()) {
      0 => (d['I'], 0.0),
      1 => (v / d['R'], 1 / d['R']),
      _ => (d['P'] / v, -d['P'] / (v * v)),
    };
    return i < v / d['Rmin'] ? (i, g) : (v / d['Rmin'], 1 / d['Rmin']);
  }

  @override
  void stamp(Ctx c, Dev d) {
    var v = vd(c, d);
    if (d.p['mode'] == 2 && d.s[0] == 0) {
      // Постоянната мощност има две решения; регулаторът тръгва от високото.
      d.s[0] = 1;
      v = c.limit(v, 1e3);
    }
    final (i, g) = iv(c, d, v);
    c.nonlinear(d.n[0], d.n[1], i, g, v);
  }

  @override
  int get stateSize => 1;
  @override
  double current(Ctx c, Dev d) => iv(c, d, vd(c, d)).$1;
}

/// Тестер за батерии: ток I1, периодично повишаван до I2.
/// s0, s1 – напрежението в края на всяка фаза; Ri = (U1 − U2)/(I2 − I1).
class BatteryTester extends ElectronicLoad {
  const BatteryTester();
  @override
  int get stateSize => 2;
  bool _high(Ctx c, Dev d, [double dt = 0]) {
    final x = (c.t + dt) * d['f'] + 1e-9;
    return !c.dc && x - x.floorToDouble() >= .5;
  }

  @override
  (double, double) iv(Ctx c, Dev d, double v) {
    final i = d[_high(c, d) ? 'I2' : 'I1'];
    return i < v / .01 ? (i, 0) : (v / .01, 100);
  }

  @override
  bool accept(Ctx c, Dev d) {
    d.s[_high(c, d) ? 1 : 0] = vd(c, d);
    return !c.dc && _high(c, d) != _high(c, d, c.h);
  }
}

/// Мегаомметър: изпитвателно напрежение зад ограничаващ резистор U/Iк.
class Megohmmeter extends CompositeModel {
  const Megohmmeter();
  @override
  int get stateSize => 1;
  @override
  List<Sub> subs(Dev d) => [
    Sub(const VSourceModel(dcWave), const [0, 1], {'U': d['U'], 'r': d['U'] / d['Ik']}),
  ];
}

/// Декадна кутия: сумата на превключваемите резистори с отклонение δ,
/// индуктивност на проводниците и паралелен капацитет.
class DecadeBox extends CompositeModel {
  const DecadeBox();
  static const steps = {'k': 1e3, 'h': 1e2, 't': 1e1, 'o': 1.0, 'd': .1};
  static double nominal(Map<String, double> p) => steps.entries.fold(0, (s, e) => s + p[e.key]!.roundToDouble() * e.value);
  static double actual(Map<String, double> p) => nominal(p) * (1 + p['δ']!) + p['Rc']!;

  /// Допустим ток: всеки резистор в кутията е за мощност P.
  static double maxCurrent(Map<String, double> p) {
    for (final e in steps.entries) {
      if (p[e.key]!.round() > 0) return math.sqrt(p['P']! / e.value);
    }
    return 1;
  }

  @override
  int get stateSize => 5;
  @override
  List<Sub> subs(Dev d) => [
    Sub(const InductorModel(), const [0, 1], {'L': d['L'], 'r': actual(d.p)}),
    Sub(const CapacitorModel(), const [0, 1], {'C': d['C']}),
  ];
}

/// Двупортов анализатор: генератор и приемник с изходно съпротивление Z0.
/// dir = 0 – възбужда се порт 1, dir = 1 – порт 2. Изводи: P1, P2, GND.
class NetworkAnalyser extends CompositeModel {
  const NetworkAnalyser();
  @override
  int get pins => 3;
  @override
  int get stateSize => 2;
  @override
  List<Sub> subs(Dev d) => [
    for (final k in [0, 1])
      Sub(const VSourceModel(sineWave, acAmp: sineAmp), [k, 2], {'U': (d['dir'] > .5) == (k == 1) ? d['U'] : 0, 'f': d['f'], 'r': d['Z0']}),
  ];
}

// ───────────────────────── Полупроводници ─────────────────────────

/// Диод с бариерен заряд и дифузионен заряд Q = τt·i. Обратното
/// възстановяване следва от разреждането на Q, а не от зададено време.
class ChargeDiode extends VaractorModel {
  const ChargeDiode();
  double _q(Dev d, double v) => VaractorModel.charge(d.p, v) + d['τt'] * junction(v, d['Is'], d['n'] * thermalVoltage).$1;
  @override
  void stamp(Ctx c, Dev d) {
    super.stamp(c, d);
    if (c.dc) return;
    final v = d.s[0];
    final (i, g) = junction(v, d['Is'], d['n'] * thermalVoltage);
    c.nonlinear(d.br, d.n[1], c.alpha * d['τt'] * i, c.alpha * d['τt'] * g, v);
  }

  @override
  bool accept(Ctx c, Dev d) {
    super.accept(c, d);
    d.s[1] = _q(d, c.v(d.br) - c.v(d.n[1]));
    return false;
  }

  @override
  void stampAc(AcCtx c, Dev d) => throw CircuitError(CircuitFault.unsupportedAc, [d.id]);
}

/// Гумел–Пун (съкратен): ефект на Ърли, силно ниво на инжекция, ток на
/// утечка на емитерния преход, заряди и температура. Изводи C, B, E (NPN).
class GummelPoon extends DeviceModel {
  const GummelPoon();
  static const eg = 1.11, xtb = 1.5, tn = 300.15;
  @override
  int get pins => 3;
  @override
  int get stateSize => 8;
  @override
  bool get nonlinear => true;
  static double vt(Map<String, double> p) => K.kB * p['T']! / K.e;
  static double isAt(Map<String, double> p) {
    final t = p['T']!;
    return p['Is']! * math.pow(t / tn, 3) * math.exp(eg * K.e / K.kB * (1 / tn - 1 / t));
  }

  static ({double ic, double ib, double icc, double gmf, double gmr, double ibe, double gpi, double ibc, double gmu, double f, double gf}) eval(
    Map<String, double> p,
    double vbe,
    double vbc,
  ) {
    final v = vt(p), iS = isAt(p), k = math.pow(p['T']! / tn, xtb).toDouble();
    final (f, gf) = junction(vbe, iS, v);
    final (r, gr) = junction(vbc, iS, v);
    // Утечката следва същата температурна зависимост, намалена ne пъти.
    final leak = p['Ise']! / k * math.pow(iS / p['Is']!, 1 / p['ne']!);
    final (l, gl) = junction(vbe, leak, p['ne']! * v);
    final den = 1 - vbc / p['Ua']!, q1 = 1 / math.max(den, .05), dq1 = den > .05 ? q1 * q1 / p['Ua']! : 0.0;
    final root = math.sqrt(1 + 4 * math.max(0, f) / p['Ikf']!), qb = q1 * (1 + root) / 2;
    final icc = (f - r) / qb;
    final gmf = gf / qb - icc / qb * q1 * (f > 0 ? gf : 0) / (p['Ikf']! * root);
    final gmr = gr / qb + icc * dq1 / q1;
    final bf = p['β']! * k, br = p['βr']! * k;
    final ibe = f / bf + l, ibc = r / br;
    return (ic: icc - ibc, ib: ibe + ibc, icc: icc, gmf: gmf, gmr: gmr, ibe: ibe, gpi: gf / bf + gl, ibc: ibc, gmu: gr / br, f: f, gf: gf);
  }

  static Map<String, double> _j(double c) => {'C0': c, 'φ': .75, 'm': .33};
  static double _qbe(Map<String, double> p, double v, double f) => p['τF']! * f + VaractorModel.charge(_j(p['Cje']!), v);
  static double _qbc(Map<String, double> p, double v) => VaractorModel.charge(_j(p['Cjc']!), v);

  @override
  void stamp(Ctx c, Dev d) {
    final nc = d.n[0], nb = d.n[1], ne = d.n[2], p = d.p, v = vt(p);
    final vc = v * math.log(v / (math.sqrt2 * isAt(p)));
    final wbe = c.v(nb) - c.v(ne), wbc = c.v(nb) - c.v(nc);
    final vbe = d.s[0] = c.limit(wbe, pnjlim(wbe, d.s[0], v, vc));
    final vbc = d.s[1] = c.limit(wbc, pnjlim(wbc, d.s[1], v, vc));
    final m = eval(p, vbe, vbc);
    c.nonlinear(nb, ne, m.ibe, m.gpi + c.gmin, vbe);
    c.nonlinear(nb, nc, m.ibc, m.gmu + c.gmin, vbc);
    c.vccs(nc, ne, nb, ne, m.gmf);
    c.vccs(nc, ne, nb, nc, -m.gmr);
    c.current(nc, ne, m.icc - m.gmf * vbe + m.gmr * vbc);
    if (c.dc) return;
    final a = c.alpha;
    c.nonlinear(
      nb,
      ne,
      a * _qbe(p, vbe, m.f) + c.history(d.s[2], d.s[3]),
      a * (p['τF']! * m.gf + VaractorModel.capacitance(_j(p['Cje']!), vbe)),
      vbe,
    );
    c.nonlinear(nb, nc, a * _qbc(p, vbc) + c.history(d.s[4], d.s[5]), a * VaractorModel.capacitance(_j(p['Cjc']!), vbc), vbc);
  }

  @override
  bool accept(Ctx c, Dev d) {
    final vbe = c.v(d.n[1]) - c.v(d.n[2]), vbc = c.v(d.n[1]) - c.v(d.n[0]);
    final qe = _qbe(d.p, vbe, eval(d.p, vbe, vbc).f), qc = _qbc(d.p, vbc);
    // Токовете на презареждане се пазят, преди историята да се премести.
    d.s[6] = c.dc ? 0 : c.alpha * qe + c.history(d.s[2], d.s[3]);
    d.s[7] = c.dc ? 0 : c.alpha * qc + c.history(d.s[4], d.s[5]);
    d.s[3] = d.s[2];
    d.s[5] = d.s[4];
    d.s[2] = qe;
    d.s[4] = qc;
    return false;
  }

  @override
  void currents(Ctx c, Dev d, List<double> out) {
    final m = eval(d.p, c.v(d.n[1]) - c.v(d.n[2]), c.v(d.n[1]) - c.v(d.n[0]));
    out[0] = m.ic - d.s[7];
    out[1] = m.ib + d.s[6] + d.s[7];
    out[2] = -out[0] - out[1];
  }
}

/// Канал с непрекъснат преход от подпрагова област към насищане (интерполация
/// от вида на EKV): i = 2nKφ²[ln²(1+e^{a}) − ln²(1+e^{a−u/2φ})](1+λ|u|),
/// a = (uGS−Ut)/(2nφ). Основата е свързана със сорса. Изводи D, G, S.
class SmoothChannel extends DeviceModel {
  const SmoothChannel();
  @override
  int get pins => 3;
  @override
  int get stateSize => 2;
  @override
  bool get nonlinear => true;
  static (double, double) _soft(double x) => x > 40 ? (x, 1) : (math.log(1 + math.exp(x)), 1 / (1 + math.exp(-x)));

  /// Ток, gm и gds.
  static (double, double, double) eval(Map<String, double> p, double vgs, double vds) {
    final n = p['n']!, k = 2 * n * p['K']! * thermalVoltage * thermalVoltage, a = (vgs - p['Ut']!) / (2 * n * thermalVoltage);
    final (f, df) = _soft(a);
    final (r, dr) = _soft(a - vds / (2 * thermalVoltage));
    final m = 1 + p['λ']! * vds.abs(), q = f * f - r * r;
    return (
      k * q * m,
      k * m * (2 * f * df - 2 * r * dr) / (2 * n * thermalVoltage),
      k * (m * 2 * r * dr / (2 * thermalVoltage) + q * p['λ']! * vds.sign),
    );
  }

  @override
  void stamp(Ctx c, Dev d) {
    double lim(double v, int k) {
      final o = d.s[k];
      return d.s[k] = c.limit(v, (v - o).abs() > 2 ? o + 2 * (v - o).sign : v);
    }

    final nd = d.n[0], g = d.n[1], s = d.n[2];
    final vgs = lim(c.v(g) - c.v(s), 0), vds = lim(c.v(nd) - c.v(s), 1);
    final (i, gm, gds) = eval(d.p, vgs, vds);
    c.vccs(nd, s, g, s, gm);
    c.g(nd, s, gds + c.gmin);
    c.current(nd, s, i - gm * vgs - gds * vds);
  }

  @override
  void currents(Ctx c, Dev d, List<double> out) {
    out[0] = eval(d.p, c.v(d.n[1]) - c.v(d.n[2]), c.v(d.n[0]) - c.v(d.n[2])).$1;
    out[1] = 0;
    out[2] = -out[0];
  }
}

/// MOSFET с подпрагов ток, капацитети CGS, CGD и вграден диод сорс–дрейн,
/// чийто бариерен капацитет играе ролята на CDS.
class DetailedMosfet extends CompositeModel {
  const DetailedMosfet();
  @override
  int get pins => 3;
  @override
  int get stateSize => 11;
  @override
  bool get nonlinear => true;
  @override
  List<Sub> subs(Dev d) => [
    Sub(const SmoothChannel(), const [0, 1, 2], d.p),
    Sub(const ChargeDiode(), const [2, 0], {'Is': 1e-12, 'n': 1, 'Rs': .01, 'C0': d['Cds'], 'φ': .75, 'm': .5, 'τt': d['τt']}),
    Sub(const CapacitorModel(), const [1, 2], {'C': d['Cgs']}),
    Sub(const CapacitorModel(), const [1, 0], {'C': d['Cgd']}),
  ];
}

/// Операционен усилвател с крайно усилване A₀, честота на единично усилване
/// GBW, скорост SR, входно и изходно съпротивление, отместване, входен ток и
/// изводи за захранване. Изводи: +, −, OUT, V+, V−.
/// Вътрешна величина x (спрямо средата на захранването):
/// dx/dt = SR·th(2πGBW·u_d/SR) − 2πGBW·x/A₀ − ограничаване.
class RealOpAmp extends DeviceModel {
  const RealOpAmp();
  static const headroom = 1.5, _w = .02;
  @override
  int get pins => 5;
  @override
  int extra(Dev d) => 2;
  @override
  int get stateSize => 3;
  @override
  bool get nonlinear => true;
  static double _limit(double vp, double vn) => math.max(.1, (vp - vn) / 2 - headroom);
  @override
  void stamp(Ctx c, Dev d) {
    final [ip, im, o, vp, vn] = d.n;
    final x = d.br, i = x + 1, w = 2 * math.pi * d['GBW'], sr = d['SR'];
    // Входове.
    c.g(ip, im, 1 / d['Rin']);
    c.current(ip, vn, d['Ib']);
    c.current(im, vn, d['Ib']);
    // Усилващо стъпало.
    final vd = c.v(ip) - c.v(im), th = _tanh(w * (vd + d['Uos']) / sr), gm = w * (1 - th * th);
    c.m(x, ip, -gm);
    c.m(x, im, gm);
    c.rhs(x, sr * th - gm * vd);
    c.m(x, x, w / d['A0']);
    final l = _limit(c.v(vp), c.v(vn)), rail = l > .1 ? .5 : 0.0;
    final want = c.x[x], e = d.s[2] = c.limit(want, _near(want, d.s[2], l));
    for (final s in [1.0, -1.0]) {
      final (q, g) = junction(s * e - l, sr, _w);
      c.m(x, x, g);
      c.m(x, vp, -s * g * rail);
      c.m(x, vn, s * g * rail);
      c.rhs(x, g * e - s * g * rail * (c.v(vp) - c.v(vn)) - s * q - s * sr);
    }
    if (!c.dc) {
      c.m(x, x, c.alpha);
      c.rhs(x, -c.history(d.s[0], d.s[1]));
    }
    // Изход: i е токът, влизащ в извод OUT.
    c.m(o, i, 1);
    c.m(c.x[i] < 0 ? vp : vn, i, -1);
    c.m(i, o, 1);
    c.m(i, vp, -.5);
    c.m(i, vn, -.5);
    c.m(i, x, -1);
    c.m(i, i, -d['Ro']);
    c.current(vp, vn, d['Iq']);
  }

  static double _tanh(double x) => x.abs() > 20 ? x.sign : (math.exp(2 * x) - 1) / (math.exp(2 * x) + 1);

  /// Стъпката към ограничението се скъсява, за да не препълни експонентата.
  static double _near(double v, double old, double l) =>
      v.abs() > l + 5 * _w && (v - old).abs() > 2 * _w ? v.sign * math.max(l, math.min(v.abs(), (old * v > 0 ? old.abs() : 0) + 2 * _w)) : v;

  @override
  bool accept(Ctx c, Dev d) {
    d.s[1] = d.s[0];
    d.s[0] = c.x[d.br];
    return false;
  }

  @override
  void currents(Ctx c, Dev d, List<double> out) {
    final r = (c.v(d.n[0]) - c.v(d.n[1])) / d['Rin'], i = c.x[d.br + 1], b = d['Ib'];
    out[0] = r + b;
    out[1] = -r + b;
    out[2] = i;
    out[3] = d['Iq'] - math.min(0, i);
    out[4] = -d['Iq'] - 2 * b - math.max(0, i);
  }

  /// Малък сигнал: ненаситен, около нулев входен сигнал.
  @override
  void stampAc(AcCtx c, Dev d) {
    final [ip, im, o, vp, vn] = d.n;
    final x = d.br, i = x + 1, w = 2 * math.pi * d['GBW'];
    c.y(ip, im, Complex(1 / d['Rin']));
    c.m(x, ip, Complex(-w));
    c.m(x, im, Complex(w));
    c.m(x, x, Complex(w / d['A0'], c.w));
    c.m(o, i, const Complex(1));
    c.m(vn, i, const Complex(-1));
    c.m(i, o, const Complex(1));
    c.m(i, vp, const Complex(-.5));
    c.m(i, vn, const Complex(-.5));
    c.m(i, x, const Complex(-1));
    c.m(i, i, Complex(-d['Ro']));
  }

  @override
  List<Complex> acCurrents(AcCtx c, Dev d, List<Complex> x) {
    Complex v(int n) => n < 0 ? Complex.zero : x[n];
    final r = (v(d.n[0]) - v(d.n[1])).scale(1 / d['Rin']), i = x[d.br + 1];
    return [r, -r, i, Complex.zero, -i];
  }
}

// ───────────────────────── Магнитно насищане и топлина ─────────────────────────

/// Бобина с насищаща се сърцевина: λ(i) = L∞·i + (L₀ − L∞)·Iн·th(i/Iн).
/// Без хистерезис; енергията W = ∫i dλ се връща изцяло.
class SaturableInductor extends TwoTerminal {
  const SaturableInductor();
  @override
  int extra(Dev d) => 1;
  @override
  int get stateSize => 2;
  @override
  bool get nonlinear => true;
  static double flux(Map<String, double> p, double i) => p['L∞']! * i + (p['L']! - p['L∞']!) * p['Isat']! * RealOpAmp._tanh(i / p['Isat']!);
  static double inductance(Map<String, double> p, double i) {
    final t = RealOpAmp._tanh(i / p['Isat']!);
    return p['L∞']! + (p['L']! - p['L∞']!) * (1 - t * t);
  }

  static double energy(Map<String, double> p, double i) {
    final n = p['Isat']!, u = (i / n).abs();
    final lnCosh = u + math.log((1 + math.exp(-2 * u)) / 2);
    return p['L∞']! * i * i / 2 + (p['L']! - p['L∞']!) * n * n * (u * RealOpAmp._tanh(u) - lnCosh);
  }

  @override
  void stamp(Ctx c, Dev d) {
    final b = d.br, i = c.x[b];
    c.branch(d.n[0], d.n[1], b);
    c.m(b, d.n[0], 1);
    c.m(b, d.n[1], -1);
    c.m(b, b, -d['r']);
    if (c.dc) return;
    final l = inductance(d.p, i);
    c.m(b, b, -c.alpha * l);
    c.rhs(b, c.alpha * (flux(d.p, i) - l * i) + c.history(d.s[0], d.s[1]));
  }

  @override
  double current(Ctx c, Dev d) => c.x[d.br];
  @override
  bool accept(Ctx c, Dev d) {
    d.s[1] = d.s[0];
    d.s[0] = flux(d.p, c.x[d.br]);
    return false;
  }
}

/// Резистор с топлинна обратна връзка: R(T) = R₂₅(1 + α(T − 25)),
/// Cθ·dT/dt = P − (T − Ta)/Rθ. Прегряването θ = T − Ta е неизвестна, решавана
/// заедно с напреженията. С параметър Tmax елементът отказва: прекъсване
/// (fail = 0) или късо съединение (fail = 1); отказът е необратим.
class ThermalResistor extends TwoTerminal {
  const ThermalResistor();
  @override
  int extra(Dev d) => 1;
  @override
  int get stateSize => 3;
  @override
  bool get nonlinear => true;
  static (double, double) resistance(Map<String, double> p, double t) {
    final f = 1 + p['αR']! * (t - 25);
    return f < .05 ? (p['R']! * .05, 0) : (p['R']! * f, p['R']! * p['αR']!);
  }

  static const open = 1e9, short = .01;
  (double, double) _g(Dev d, double t) {
    if (d.s[2] > 0) return (1 / (d['fail'] > .5 ? short : open), 0);
    final (r, dr) = resistance(d.p, t);
    return (1 / r, -dr / (r * r));
  }

  @override
  void stamp(Ctx c, Dev d) {
    final k = d.br, v = vd(c, d), th = c.x[k];
    final (g, dg) = _g(d, d['Ta'] + th);
    c.g(d.n[0], d.n[1], g);
    c.m(d.n[0], k, v * dg);
    c.m(d.n[1], k, -v * dg);
    c.current(d.n[0], d.n[1], -v * dg * th);
    final q = 1 / d['Rθ'] + (c.dc ? 0 : d['Cθ'] * c.alpha);
    c.m(k, k, q - v * v * dg);
    c.m(k, d.n[0], -2 * v * g);
    c.m(k, d.n[1], 2 * v * g);
    c.rhs(k, -v * v * g - v * v * dg * th - (c.dc ? 0 : d['Cθ'] * c.history(d.s[0], d.s[1])));
  }

  @override
  double current(Ctx c, Dev d) => vd(c, d) * _g(d, d['Ta'] + c.x[d.br]).$1;
  @override
  bool transition(Ctx c, Dev d) {
    final max = d.p['Tmax'];
    if (max == null || d.s[2] > 0 || d['Ta'] + c.x[d.br] <= max) return false;
    d.s[2] = 1;
    return true;
  }

  @override
  bool accept(Ctx c, Dev d) {
    d.s[1] = d.s[0];
    d.s[0] = c.x[d.br];
    return false;
  }
}

/// Електронен предпазител: проход Ron, ограничение на тока Iм с понижаване
/// при голям пад (foldback) и топлинна защита с хистерезис.
/// s0 – прегряване на кристала, s1 – изключен от температурата, s2 – участък:
/// 0 – омичен, 1 – намаляващ ток, 2 – остатъчен ток.
class ElectronicFuse extends TwoTerminal {
  const ElectronicFuse();
  static const _off = 1e-9;
  @override
  int get stateSize => 3;

  /// Граници на намаляващия участък по напрежение.
  (double, double) _edges(Dev d) {
    final k = (1 - d['kf']) / d['Uf'];
    return (d['Im'] / (1 / d['Ron'] + d['Im'] * k), k > 0 ? d['Uf'] : double.infinity);
  }

  /// Ток i = g·v + q в текущия участък.
  (double g, double q) _line(Dev d) {
    if (d.s[1] > 0) return (_off, 0);
    return switch (d.s[2].round()) {
      0 => (1 / d['Ron'], 0),
      1 => (-d['Im'] * (1 - d['kf']) / d['Uf'], d['Im']),
      _ => (0, d['Im'] * d['kf']),
    };
  }

  @override
  void stamp(Ctx c, Dev d) {
    final (g, q) = _line(d);
    c.g(d.n[0], d.n[1], g);
    c.current(d.n[0], d.n[1], q);
  }

  /// Намаляващият ток може да има няколко пресечни точки с товара. Винаги се
  /// започва от омичния участък – така изходът се включва, ако може.
  @override
  bool region(Ctx c, Dev d) {
    if (d.s[1] > 0) return false;
    final v = vd(c, d), old = d.s[2];
    final (lo, hi) = _edges(d);
    d.s[2] = switch (old.round()) {
      0 => v > lo * (1 + 1e-9) ? 1 : 0,
      1 =>
        v < lo * (1 - 1e-9)
            ? 0
            : v > hi * (1 + 1e-9)
            ? 2
            : 1,
      _ => v < hi * (1 - 1e-9) ? 0 : 2,
    };
    return d.s[2] != old;
  }

  @override
  double current(Ctx c, Dev d) {
    final (g, q) = _line(d);
    return g * vd(c, d) + q;
  }

  double _next(Ctx c, Dev d) {
    final end = vd(c, d) * current(c, d) * d['Rθ'];
    return c.dc ? end : end + (d.s[0] - end) * math.exp(-c.h / d['τ']);
  }

  @override
  bool transition(Ctx c, Dev d) {
    final t = d['Ta'] + _next(c, d), off = d.s[1] > 0;
    // В установен режим защитата остава изключена, вместо да трепти.
    final now = off ? c.dc || t > d['Tsd'] - d['Th'] : t > d['Tsd'];
    d.s[1] = now ? 1 : 0;
    return now != off;
  }

  @override
  bool accept(Ctx c, Dev d) {
    d.s[0] = _next(c, d);
    return false;
  }
}

/// Реле с време за сработване и отпускане, отскоци на контакта и дъга.
/// Изводи: A1, A2, COM, NO. Състояние: s0, s1 – ток в намотката; s2 – команда;
/// s3 – време от командата; s4 – дъга (±1); s5 – контактът е затворен;
/// s6 – енергия, отделена в дъгата; s7 – време от разделянето на контактите.
/// Напрежението на дъгата расте с разстоянието: Ua(1 + s7/tg).
class MechanicalRelay extends DeviceModel {
  const MechanicalRelay();
  static const _rc = .02, bounces = 4;
  @override
  int get pins => 4;
  @override
  int extra(Dev d) => 1;
  @override
  int get stateSize => 8;

  /// Напрежението на дъгата в края на стъпката; s7 – време от разделянето до
  /// последната приета проба, [dt] – текущата стъпка преди приемането ѝ.
  static double _arcV(Dev d, double dt) => d['Ua'] * (1 + (d.s[7] + dt) / d['tg']);

  /// k-ият отскок трае tb/2^k; през първите 35 % контактът се допира.
  static bool touching(double t, double td, double tb) {
    var x = t - td, w = tb;
    if (x < -1e-12) return false;
    for (var k = 0; k < bounces && w > 0; k++, w /= 2) {
      if (x < w) return x < .35 * w;
      x -= w;
    }
    return true;
  }

  double _contact(Ctx c, Dev d, double dt) {
    final v = c.v(d.n[2]) - c.v(d.n[3]);
    if (d.s[5] > 0) return v / _rc;
    return d.s[4] == 0 ? 0 : (v - _arcV(d, dt) * d.s[4]) / d['ra'];
  }

  @override
  void stamp(Ctx c, Dev d) {
    const InductorModel().stamp(c, d);
    if (d.s[5] > 0) {
      c.g(d.n[2], d.n[3], 1 / _rc);
    } else if (d.s[4] != 0) {
      c.g(d.n[2], d.n[3], 1 / d['ra']);
      c.current(d.n[2], d.n[3], -_arcV(d, c.dc ? 0 : c.h) * d.s[4] / d['ra']);
    }
  }

  @override
  void currents(Ctx c, Dev d, List<double> out) {
    out[0] = c.x[d.br];
    out[1] = -out[0];
    out[2] = _contact(c, d, 0);
    out[3] = -out[2];
  }

  @override
  bool transition(Ctx c, Dev d) {
    final coil = c.x[d.br].abs(), was = d.s[2] > 0, i = _contact(c, d, c.dc ? 0 : c.h), closed = d.s[5] > 0, arc = d.s[4];
    final on = was ? coil > math.min(d['Ioff'], d['Ion'] * .999) : coil >= d['Ion'];
    d.s[3] = on == was ? d.s[3] + c.h : 0;
    d.s[2] = on ? 1 : 0;
    final now = c.dc ? on : (on ? touching(d.s[3], d['td'], d['tb']) : closed && d.s[3] < d['tr']);
    d.s[5] = now ? 1 : 0;
    if (now) {
      d.s[4] = 0;
    } else if (closed) {
      d.s[4] = !c.dc && i.abs() > d['Ia'] ? i.sign : 0;
    } else if (arc != 0 && i * arc < d['Ia']) {
      d.s[4] = 0;
    }
    return now != closed || d.s[4] != arc;
  }

  @override
  bool accept(Ctx c, Dev d) {
    if (!c.dc && d.s[4] != 0) d.s[6] += (c.v(d.n[2]) - c.v(d.n[3])) * _contact(c, d, c.h) * c.h;
    d.s[7] = d.s[5] > 0 ? 0 : d.s[7] + (c.dc ? 0 : c.h);
    return const InductorModel().accept(c, d);
  }
}
