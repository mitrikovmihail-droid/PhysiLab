import 'dart:math' as math;

import '../core/linalg.dart';
import 'engine.dart';

const thermalVoltage = 1.380649e-23 * 300 / 1.602176634e-19;

Complex _acV(List<Complex> x, int n) => n < 0 ? Complex.zero : x[n];

// ───────────────────────── Линейни елементи ─────────────────────────

/// Резистор и всички елементи, които в даден момент са чисто съпротивление.
class ResistorModel extends TwoTerminal {
  const ResistorModel([this.res = _r]);
  final double Function(Map<String, double> p) res;
  static double _r(Map<String, double> p) => p['R']!;

  double r(Dev d) => math.max(res(d.p), 1e-6);
  @override
  bool exactDcBranch(Dev d) => r(d).isFinite && r(d) <= 1e15;
  @override
  double? exactDcResistance(Dev d) => r(d);
  @override
  bool exactAcBranch(Dev d) => exactDcBranch(d);
  @override
  double? exactAcResistance(Dev d) => r(d);
  @override
  void stamp(Ctx c, Dev d) => c.g(d.n[0], d.n[1], 1 / r(d));
  @override
  double current(Ctx c, Dev d) => vd(c, d) / r(d);
  @override
  void stampAc(AcCtx c, Dev d) => c.y(d.n[0], d.n[1], Complex(1 / r(d)));
  @override
  List<Complex> acCurrents(AcCtx c, Dev d, List<Complex> x) {
    final i = (_acV(x, d.n[0]) - _acV(x, d.n[1])).scale(1 / r(d));
    return [i, -i];
  }
}

/// NTC: β-уравнение R = R₂₅·exp(β(1/T − 1/298,15)).
double ntcResistance(Map<String, double> p) => p['R']! * math.exp(p['β']! * (1 / (p['T']! + 273.15) - 1 / 298.15));

/// PTC (силициев, KTY тип): квадратична апроксимация около 25 °C.
double ptcResistance(Map<String, double> p) {
  final dt = p['T']! - 25;
  return p['R']! * (1 + 7.88e-3 * dt + 1.937e-5 * dt * dt);
}

/// Фоторезистор: степенна зависимост R = R₁₀·(E/10 lx)^(−γ).
double ldrResistance(Map<String, double> p) => p['R']! * math.pow(math.max(p['E']!, 0.01) / 10, -p['γ']!);

/// Потенциометър: изводи край A, плъзгач W, край B.
class PotModel extends DeviceModel {
  const PotModel();
  @override
  int get pins => 3;
  static double _top(Dev d) => math.max(d['R'] * (1 - d['k']), 1e-3);
  static double _bot(Dev d) => math.max(d['R'] * d['k'], 1e-3);
  @override
  void stamp(Ctx c, Dev d) {
    c.g(d.n[0], d.n[1], 1 / _top(d));
    c.g(d.n[1], d.n[2], 1 / _bot(d));
  }

  @override
  void currents(Ctx c, Dev d, List<double> out) {
    out[0] = (c.v(d.n[0]) - c.v(d.n[1])) / _top(d);
    out[2] = (c.v(d.n[2]) - c.v(d.n[1])) / _bot(d);
    out[1] = -out[0] - out[2];
  }

  @override
  void stampAc(AcCtx c, Dev d) {
    c.y(d.n[0], d.n[1], Complex(1 / _top(d)));
    c.y(d.n[1], d.n[2], Complex(1 / _bot(d)));
  }

  @override
  List<Complex> acCurrents(AcCtx c, Dev d, List<Complex> x) {
    final a = (_acV(x, d.n[0]) - _acV(x, d.n[1])).scale(1 / _top(d)), b = (_acV(x, d.n[2]) - _acV(x, d.n[1])).scale(1 / _bot(d));
    return [a, -(a + b), b];
  }
}

/// Кондензатор; състояние: u, u₋₁, ток. Начално напрежение – параметър U0.
class CapacitorModel extends TwoTerminal {
  const CapacitorModel();
  @override
  bool exactDcOpen(Dev d) => d['C'].isFinite && d['C'] >= 0;
  @override
  int get stateSize => 3;
  @override
  void init(Dev d) => d.s[0] = d.s[1] = d.p['U0'] ?? 0;
  // Решаваме тока като неизвестна. При голямо C/h изваждането
  // на два почти равни тока в Нортъновия еквивалент губи точност.
  @override
  int extra(Dev d) => 1;
  @override
  void stamp(Ctx c, Dev d) {
    final b = d.br;
    if (c.dc || d['C'] == 0) {
      c.m(b, b, 1);
      return;
    }
    c.branch(d.n[0], d.n[1], b);
    c.m(b, d.n[0], 1);
    c.m(b, d.n[1], -1);
    c.m(b, b, -1 / (d['C'] * c.alpha));
    c.rhs(b, c.first ? d.s[0] : (4 * d.s[0] - d.s[1]) / 3);
  }

  @override
  double current(Ctx c, Dev d) => c.x[d.br];
  @override
  bool accept(Ctx c, Dev d) {
    d.s[2] = c.x[d.br];
    d.s[1] = d.s[0];
    d.s[0] = vd(c, d);
    return false;
  }

  @override
  void stampAc(AcCtx c, Dev d) {
    c.m(d.br, d.br, const Complex(1));
    c.y(d.n[0], d.n[1], Complex(0, c.w * d['C']));
  }

  @override
  List<Complex> acCurrents(AcCtx c, Dev d, List<Complex> x) {
    final i = (_acV(x, d.n[0]) - _acV(x, d.n[1])) * Complex(0, c.w * d['C']);
    return [i, -i];
  }
}

/// Бобина със собствено активно съпротивление r; неизвестно – токът.
class InductorModel extends TwoTerminal {
  const InductorModel();
  @override
  int extra(Dev d) => 1;
  @override
  int get stateSize => 2;
  @override
  void init(Dev d) => d.s[0] = d.s[1] = d.p['I0'] ?? 0;
  double _r(Dev d) => math.max(d.p['r'] ?? 0, 1e-6);
  @override
  void stamp(Ctx c, Dev d) {
    final b = d.br;
    c.branch(d.n[0], d.n[1], b);
    c.m(b, d.n[0], 1);
    c.m(b, d.n[1], -1);
    c.m(b, b, -_r(d));
    if (!c.dc) {
      c.m(b, b, -d['L'] * c.alpha);
      c.rhs(b, d['L'] * c.history(d.s[0], d.s[1]));
    }
  }

  @override
  double current(Ctx c, Dev d) => c.x[d.br];
  @override
  bool accept(Ctx c, Dev d) {
    d.s[1] = d.s[0];
    d.s[0] = c.x[d.br];
    return false;
  }

  @override
  void stampAc(AcCtx c, Dev d) {
    c.branch(d.n[0], d.n[1], d.br);
    c.m(d.br, d.n[0], const Complex(1));
    c.m(d.br, d.n[1], const Complex(-1));
    c.m(d.br, d.br, -Complex(_r(d), c.w * d['L']));
  }

  @override
  List<Complex> acCurrents(AcCtx c, Dev d, List<Complex> x) => [x[d.br], -x[d.br]];
}

/// Две магнитно свързани намотки: L₁, L₂ = L₁(N₂/N₁)², M = k√(L₁L₂).
/// Изводи: P1, P2, S1, S2 (P1 и S1 са едноименните краища).
class TransformerModel extends DeviceModel {
  const TransformerModel();
  @override
  int get pins => 4;
  @override
  int extra(Dev d) => 2;
  @override
  int get stateSize => 4;

  /// Възлите на двете намотки: P1, P2, S1, S2.
  List<int> nodes(Dev d) => d.n;

  /// Индуктивност на първата намотка и отношение на навивките.
  (double, double) ratio(Dev d) => (d['L1'], d['N2'] / d['N1']);

  (double, double, double) _l(Dev d) {
    final (l1, n) = ratio(d);
    final l2 = l1 * n * n;
    return (l1, l2, d['k'] * math.sqrt(l1 * l2));
  }

  @override
  void stamp(Ctx c, Dev d) {
    final (l1, l2, m) = _l(d);
    final a = d.br, b = d.br + 1, n = nodes(d);
    c.branch(n[0], n[1], a);
    c.branch(n[2], n[3], b);
    c.m(a, n[0], 1);
    c.m(a, n[1], -1);
    c.m(b, n[2], 1);
    c.m(b, n[3], -1);
    c.m(a, a, -d['r1']);
    c.m(b, b, -d['r2']);
    if (!c.dc) {
      final h1 = c.history(d.s[0], d.s[1]), h2 = c.history(d.s[2], d.s[3]);
      c.m(a, a, -l1 * c.alpha);
      c.m(a, b, -m * c.alpha);
      c.rhs(a, l1 * h1 + m * h2);
      c.m(b, b, -l2 * c.alpha);
      c.m(b, a, -m * c.alpha);
      c.rhs(b, l2 * h2 + m * h1);
    }
  }

  @override
  void currents(Ctx c, Dev d, List<double> out) {
    out[0] = c.x[d.br];
    out[1] = -out[0];
    out[2] = c.x[d.br + 1];
    out[3] = -out[2];
  }

  @override
  bool accept(Ctx c, Dev d) {
    d.s[1] = d.s[0];
    d.s[0] = c.x[d.br];
    d.s[3] = d.s[2];
    d.s[2] = c.x[d.br + 1];
    return false;
  }

  @override
  void stampAc(AcCtx c, Dev d) {
    final (l1, l2, m) = _l(d);
    final a = d.br, b = d.br + 1, n = nodes(d);
    c.branch(n[0], n[1], a);
    c.branch(n[2], n[3], b);
    c.m(a, n[0], const Complex(1));
    c.m(a, n[1], const Complex(-1));
    c.m(b, n[2], const Complex(1));
    c.m(b, n[3], const Complex(-1));
    c.m(a, a, -Complex(d['r1'], c.w * l1));
    c.m(b, b, -Complex(d['r2'], c.w * l2));
    c.m(a, b, -Complex(0, c.w * m));
    c.m(b, a, -Complex(0, c.w * m));
  }

  @override
  List<Complex> acCurrents(AcCtx c, Dev d, List<Complex> x) => [x[d.br], -x[d.br], x[d.br + 1], -x[d.br + 1]];
}

/// Автотрансформатор: обща намотка N1 (изводи A–B) с извод W след N2
/// навивки от B. Последователната част A–W и общата W–B са магнитно свързани.
class AutotransformerModel extends TransformerModel {
  const AutotransformerModel();
  @override
  int get pins => 3;
  static double _n2(Dev d) => math.min(d['N2'], d['N1'] - 1);
  @override
  List<int> nodes(Dev d) => [d.n[0], d.n[1], d.n[1], d.n[2]];
  @override
  (double, double) ratio(Dev d) {
    final n1 = d['N1'], n2 = _n2(d), ns = n1 - n2;
    return (d['L1'] * ns * ns / (n1 * n1), n2 / ns);
  }

  @override
  void currents(Ctx c, Dev d, List<double> out) {
    final a = c.x[d.br], b = c.x[d.br + 1];
    out[0] = a;
    out[1] = b - a;
    out[2] = -b;
  }

  @override
  List<Complex> acCurrents(AcCtx c, Dev d, List<Complex> x) {
    final a = x[d.br], b = x[d.br + 1];
    return [a, b - a, -b];
  }
}

// ───────────────────────── Източници ─────────────────────────

/// Източник на напрежение с вътрешно съпротивление r (0 – идеален).
class VSourceModel extends TwoTerminal {
  const VSourceModel(this.wave, {this.acAmp});

  /// Моментна стойност в зависимост от времето.
  final double Function(Map<String, double> p, double t) wave;
  @override
  bool exactDcBranch(Dev d) => wave == dcWave && (d.p['r'] ?? 0).isFinite && (d.p['r'] ?? 0) >= 0 && (d.p['r'] ?? 0) <= 1e15;
  @override
  double? exactDcResistance(Dev d) => d.p['r'];
  @override
  bool exactAcBranch(Dev d) {
    final r = d.p['r'] ?? 0;
    final sine = wave == sineWave && acAmp == sineAmp && d.p['U']?.isFinite == true && (d.p['φ'] ?? 0).isFinite;
    return r.isFinite && r >= 0 && r <= 1e15 && (wave == dcWave && acAmp == null || sine);
  }

  @override
  double? exactAcResistance(Dev d) => d.p['r'];

  /// Комплексна амплитуда за синусоидален режим.
  final Complex Function(Map<String, double> p)? acAmp;
  @override
  int extra(Dev d) => 1;
  @override
  int get stateSize => 1;
  @override
  void stamp(Ctx c, Dev d) {
    c.branch(d.n[0], d.n[1], d.br);
    c.m(d.br, d.n[0], 1);
    c.m(d.br, d.n[1], -1);
    c.m(d.br, d.br, -(d.p['r'] ?? 0));
    c.rhs(d.br, wave(d.p, c.t) * c.sourceScale);
  }

  @override
  double current(Ctx c, Dev d) => c.x[d.br];

  /// Скок на източника (фронт на импулс) рестартира интегратора за стъпката
  /// през фронта и за следващата: при BDF2 след краткия токов импулс
  /// напрежението на кондензатора би продължило по инерция с още 1/3.
  @override
  bool accept(Ctx c, Dev d) {
    if (c.dc) return false;
    final next = wave(d.p, c.t + c.h), now = wave(d.p, c.t), past = wave(d.p, c.t - c.h);
    final amp = (d.p['U'] ?? 1).abs() + 1e-9;
    return math.max((next - now).abs(), (now - past).abs()) > 0.3 * amp;
  }

  @override
  void stampAc(AcCtx c, Dev d) {
    c.branch(d.n[0], d.n[1], d.br);
    c.m(d.br, d.n[0], const Complex(1));
    c.m(d.br, d.n[1], const Complex(-1));
    c.m(d.br, d.br, Complex(-(d.p['r'] ?? 0)));
    c.rhs(d.br, acAmp?.call(d.p) ?? Complex.zero);
  }

  @override
  List<Complex> acCurrents(AcCtx c, Dev d, List<Complex> x) => [x[d.br], -x[d.br]];
}

double dcWave(Map<String, double> p, double t) => p['U']!;

/// Синусоида, зададена с ефективна стойност U, честота f и фаза φ (градуси).
double sineWave(Map<String, double> p, double t) =>
    (p['off'] ?? 0) + p['U']! * math.sqrt2 * math.sin(2 * math.pi * p['f']! * t + (p['φ'] ?? 0) * math.pi / 180);

/// sin(ωt+φ) = Re(−j·e^{j(ωt+φ)}).
Complex sineAmp(Map<String, double> p) => Complex.polar(p['U']! * math.sqrt2, (p['φ'] ?? 0) * math.pi / 180 - math.pi / 2);

/// Правоъгълни импулси 0…U с коефициент на запълване D.
double pulseWave(Map<String, double> p, double t) {
  final x = (t - (p['td'] ?? 0)) * p['f']! + 1e-9;
  if (x < 0) return p['Ulow'] ?? 0;
  return x - x.floorToDouble() < p['D']! ? p['U']! : (p['Ulow'] ?? 0);
}

/// Източник на ток: токът излиза от извод 0 (+).
class ISourceModel extends TwoTerminal {
  const ISourceModel();
  @override
  void stamp(Ctx c, Dev d) => c.current(d.n[0], d.n[1], -d['I'] * c.sourceScale);
  @override
  double current(Ctx c, Dev d) => -d['I'];

  /// Постоянният източник на ток е прекъсване за малкия сигнал.
  @override
  void stampAc(AcCtx c, Dev d) {}
  @override
  List<Complex> acCurrents(AcCtx c, Dev d, List<Complex> x) => const [Complex.zero, Complex.zero];
}

// ───────────────────────── Ключове и защита ─────────────────────────

/// Ключ: on=1 затворен (Ron), 0 – отворен (галванично прекъснат).
class SwitchModel extends TwoTerminal {
  const SwitchModel([this.closed = _on]);
  final bool Function(Map<String, double> p, double t) closed;
  static bool _on(Map<String, double> p, double t) => p['on']! > 0.5;
  @override
  int get stateSize => 1;

  double _g(Dev d, double t) => closed(d.p, t) ? 1 / math.max(d.p['Ron'] ?? 1e-3, 1e-4) : 0;
  @override
  void init(Dev d) => d.s[0] = closed(d.p, 0) ? 1 : 0;
  @override
  void stamp(Ctx c, Dev d) => c.g(d.n[0], d.n[1], _g(d, c.t));
  @override
  double current(Ctx c, Dev d) => vd(c, d) * _g(d, c.t);
  @override
  bool accept(Ctx c, Dev d) {
    d.s[0] = closed(d.p, c.t) ? 1 : 0;
    return !c.dc && closed(d.p, c.t + c.h) != closed(d.p, c.t);
  }

  @override
  void stampAc(AcCtx c, Dev d) => c.y(d.n[0], d.n[1], Complex(_g(d, 0)));
  @override
  List<Complex> acCurrents(AcCtx c, Dev d, List<Complex> x) {
    final i = (_acV(x, d.n[0]) - _acV(x, d.n[1])).scale(_g(d, 0));
    return [i, -i];
  }
}

/// Ключ, управляван с ШИМ: затворен през първата част D от периода.
/// При inv = 1 работи в противофаза.
bool pwmClosed(Map<String, double> p, double t) {
  final x = t * p['f']! + 1e-9;
  final on = x - x.floorToDouble() < p['D']!;
  return (p['inv'] ?? 0) > 0.5 ? !on : on;
}

/// Затваря се в момента t0 (за демонстрации на преходни процеси).
bool timedClosed(Map<String, double> p, double t) {
  final before = (p['on'] ?? 0) > 0.5;
  final w = p['tw'] ?? 0;
  return t + 1e-12 >= p['t0']! && (w == 0 || t + 1e-12 < p['t0']! + w) ? !before : before;
}

/// Превключвател с общ извод: изводи COM, A, B; при pos = 0 е свързан A.
class ChangeoverModel extends DeviceModel {
  const ChangeoverModel();
  static const _g = 1e3;
  static int _to(Dev d) => d['pos'] > 0.5 ? 2 : 1;
  @override
  int get pins => 3;
  @override
  void stamp(Ctx c, Dev d) => c.g(d.n[0], d.n[_to(d)], _g);
  @override
  void currents(Ctx c, Dev d, List<double> out) {
    final k = _to(d);
    out[0] = (c.v(d.n[0]) - c.v(d.n[k])) * _g;
    out[k] = -out[0];
    out[3 - k] = 0;
  }

  @override
  void stampAc(AcCtx c, Dev d) => c.y(d.n[0], d.n[_to(d)], const Complex(_g));
  @override
  List<Complex> acCurrents(AcCtx c, Dev d, List<Complex> x) {
    final k = _to(d), i = (_acV(x, d.n[0]) - _acV(x, d.n[k])).scale(_g);
    return [i, for (var j = 1; j < 3; j++) j == k ? -i : Complex.zero];
  }
}

/// Предпазител: натрупва ∫(I² − Iₙ²)dt; изгаря при достигане на I²t.
/// Състояние: s0 – натрупана стойност, s1 – изгорял.
class FuseModel extends TwoTerminal {
  const FuseModel({this.magnetic = false});

  /// Автоматичен прекъсвач: допълнително мигновено изключване при I > m·Iₙ.
  final bool magnetic;
  @override
  int get stateSize => 2;
  double _g(Dev d) => d.s[1] > 0.5 ? 0 : 1 / d['Rf'];
  @override
  void stamp(Ctx c, Dev d) => c.g(d.n[0], d.n[1], _g(d));
  @override
  double current(Ctx c, Dev d) => vd(c, d) * _g(d);
  @override
  bool transition(Ctx c, Dev d) {
    if (d.s[1] > 0.5) return false;
    final i = current(c, d).abs(), n = d['In'];
    if (!c.dc) {
      d.s[0] = math.max(0, d.s[0] + (i * i - n * n) * c.h);
    }
    // В установен режим всеки ток над номиналния рано или късно изключва.
    final trip = (c.dc && i > n * 1.0000001) || d.s[0] >= d['I2t'] || (magnetic && i >= d['m'] * n);
    if (trip) d.s[1] = 1;
    return trip;
  }
}

/// Реле: изводи A1, A2 (намотка), COM, NO, NC. Хистерезис на задействане.
class RelayModel extends DeviceModel {
  const RelayModel();
  @override
  int get pins => 5;
  @override
  int extra(Dev d) => 1;
  @override
  int get stateSize => 3;
  @override
  void stamp(Ctx c, Dev d) {
    const InductorModel().stamp(c, d);
    const g = 1 / 0.02;
    c.g(d.n[2], d.s[2] > 0.5 ? d.n[3] : d.n[4], g);
  }

  @override
  void currents(Ctx c, Dev d, List<double> out) {
    out[0] = c.x[d.br];
    out[1] = -out[0];
    final on = d.s[2] > 0.5;
    final i = (c.v(d.n[2]) - c.v(on ? d.n[3] : d.n[4])) / 0.02;
    out[2] = i;
    out[on ? 3 : 4] = -i;
    out[on ? 4 : 3] = 0;
  }

  @override
  bool transition(Ctx c, Dev d) {
    final i = c.x[d.br].abs(), was = d.s[2] > 0.5;
    // Токът на отпускане е физически под тока на задействане.
    final now = was ? i > math.min(d['Ioff'], d['Ion'] * .999) : i >= d['Ion'];
    d.s[2] = now ? 1 : 0;
    return now != was;
  }

  @override
  bool accept(Ctx c, Dev d) => const InductorModel().accept(c, d);
}

// ───────────────────────── Товари ─────────────────────────

/// Лампа с нажежаема жичка. R(T) = Rₙ(T/Tₙ)^1,2, излъчване P = Pₙ(T⁴−T₀⁴)/(Tₙ⁴−T₀⁴).
/// Състояние: s0 – температура на жичката (K).
class LampModel extends TwoTerminal {
  const LampModel();
  static const tn = 2700.0, t0 = 293.15;
  @override
  int get stateSize => 1;
  @override
  bool get nonlinear => true;
  @override
  void init(Dev d) => d.s[0] = t0;

  static double resistance(Map<String, double> p, double t) => p['Un']! * p['Un']! / p['Pn']! * math.pow(t / tn, 1.2);
  static double radiated(Map<String, double> p, double t) => p['Pn']! * (math.pow(t, 4) - math.pow(t0, 4)) / (math.pow(tn, 4) - math.pow(t0, 4));

  /// Равновесна температура при дадено напрежение (монотонно уравнение).
  static double steadyT(Map<String, double> p, double v) {
    var a = t0, b = 6000.0;
    for (var i = 0; i < 60; i++) {
      final m = (a + b) / 2;
      if (v * v / resistance(p, m) > radiated(p, m)) {
        a = m;
      } else {
        b = m;
      }
    }
    return (a + b) / 2;
  }

  // Неявен топлинен баланс при пробното напрежение. През всички
  // итерации на Нютон d.s[0] остава началната температура на стъпката.
  double _temperature(Ctx c, Dev d, double v) {
    if (c.dc) return steadyT(d.p, v);
    final rate = c.h * tn / (4 * d['τ'] * d['Pn']);
    var lo = t0, hi = 6000.0;
    for (var i = 0; i < 42; i++) {
      final t = (lo + hi) / 2;
      if (t - d.s[0] < rate * (v * v / resistance(d.p, t) - radiated(d.p, t))) {
        lo = t;
      } else {
        hi = t;
      }
    }
    return (lo + hi) / 2;
  }

  @override
  void stamp(Ctx c, Dev d) {
    final v = vd(c, d), t = _temperature(c, d, v);
    final g = 1 / resistance(d.p, t);
    // dT/dV от същото монотонно скаларно уравнение.
    final capacity = c.dc ? 0.0 : 4 * d['τ'] * d['Pn'] / (tn * c.h);
    final loss = 4 * d['Pn'] * t * t * t / (math.pow(tn, 4) - math.pow(t0, 4));
    final slope = t >= 6000 - 1e-8 ? 0.0 : 2 * v * g / (capacity + loss + 1.2 * v * v * g / t);
    c.nonlinear(d.n[0], d.n[1], v * g, g * (1 - 1.2 * v * slope / t), v);
  }

  @override
  double current(Ctx c, Dev d) => vd(c, d) / resistance(d.p, d.s[0]);
  @override
  bool accept(Ctx c, Dev d) {
    d.s[0] = _temperature(c, d, vd(c, d));
    return false;
  }
}

/// Постояннотоков двигател с постоянни магнити.
/// u = R·i + L·di/dt + k·ω;  J·dω/dt = k·i − b·ω − M_товар.
/// Неизвестни: ток и ъглова скорост ω.
/// Състояние: s0,s1 – ток; s2 – ъгъл; s3 – спрян ротор; s4,s6 – ω; s5 – посока.
class MotorModel extends TwoTerminal {
  const MotorModel();
  double coupling(Dev d) => d['kφ'];
  @override
  int extra(Dev d) => 2;
  @override
  int get stateSize => 7;
  @override
  bool get nonlinear => true;
  @override
  void init(Dev d) => d.s[3] = 1;
  @override
  void stamp(Ctx c, Dev d) {
    final i = d.br, w = d.br + 1, k = coupling(d);
    c.branch(d.n[0], d.n[1], i);
    c.m(i, d.n[0], 1);
    c.m(i, d.n[1], -1);
    c.m(i, i, -d['Ra']);
    c.m(i, w, -k);
    if (!c.dc) {
      c.m(i, i, -d['La'] * c.alpha);
      c.rhs(i, d['La'] * c.history(d.s[0], d.s[1]));
    }
    if (d.s[3] > 0.5) {
      c.m(w, w, 1); // ω = 0
      return;
    }
    // Товарният момент се противопоставя на въртенето.
    final dir = d.s[5] >= 0 ? 1.0 : -1.0;
    c.m(w, i, k);
    c.m(w, w, -d['b']);
    c.rhs(w, d['M'] * dir);
    if (!c.dc) {
      c.m(w, w, -d['J'] * c.alpha);
      c.rhs(w, d['J'] * c.history(d.s[4], d.s[6]));
    }
  }

  @override
  bool region(Ctx c, Dev d) {
    if (d.s[3] > 0.5) {
      // Моментът, нужен да се задържи ω = 0, включва и инерцията: иначе при
      // смяна на посоката нито „спрян“, нито „въртящ се“ е вярно решение.
      final torque = coupling(d) * c.x[d.br] - (c.dc ? 0 : d['J'] * c.history(d.s[4], d.s[6]));
      if (torque.abs() > d['M'] * (1 + 1e-9) && torque.abs() > 1e-15) {
        d.s[3] = 0;
        d.s[5] = torque.sign;
        return true;
      }
      return false;
    }
    if (c.x[d.br + 1] * d.s[5] < -1e-9) {
      d.s[3] = 1; // моментът не стига – роторът спира
      return true;
    }
    return false;
  }

  @override
  double current(Ctx c, Dev d) => c.x[d.br];
  @override
  bool accept(Ctx c, Dev d) {
    d.s[1] = d.s[0];
    d.s[0] = c.x[d.br];
    d.s[6] = d.s[4];
    d.s[4] = c.x[d.br + 1];
    if (!c.dc) d.s[2] += d.s[4] * c.h;
    return false;
  }
}

/// Идеален амперметър (0 V) – неизвестен ток.
class AmmeterModel extends TwoTerminal {
  const AmmeterModel();
  @override
  int extra(Dev d) => 1;
  @override
  void stamp(Ctx c, Dev d) {
    c.branch(d.n[0], d.n[1], d.br);
    c.m(d.br, d.n[0], 1);
    c.m(d.br, d.n[1], -1);
    c.m(d.br, d.br, -1e-6);
  }

  @override
  double current(Ctx c, Dev d) => c.x[d.br];
  @override
  void stampAc(AcCtx c, Dev d) {
    c.branch(d.n[0], d.n[1], d.br);
    c.m(d.br, d.n[0], const Complex(1));
    c.m(d.br, d.n[1], const Complex(-1));
    c.m(d.br, d.br, const Complex(-1e-6));
  }

  @override
  List<Complex> acCurrents(AcCtx c, Dev d, List<Complex> x) => [x[d.br], -x[d.br]];
}
