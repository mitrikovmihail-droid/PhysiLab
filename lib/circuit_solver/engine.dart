import 'dart:math' as math;
import 'dart:typed_data';

import '../core/linalg.dart';

/// Модифициран възлов анализ (MNA).
///
/// Неизвестни са потенциалите на възлите (без опорния) и допълнителните
/// величини на елементите – токове през източници и бобини, ъглова скорост на
/// двигател, вътрешни възли. Индекс −1 означава опорния възел (0 V).
///
/// Конвенция: матрицата описва Σ(ток, изтичащ от възела) = 0.
class Ctx {
  Ctx(this.size) : a = List.generate(size, (_) => Float64List(size)), b = Float64List(size), x = Float64List(size);

  final int size;
  final List<Float64List> a;
  final Float64List b;

  /// Текущо приближение на Нютон.
  Float64List x;

  double t = 0;
  double h = 0;

  /// Постояннотоков режим: кондензаторите са прекъснати, бобините – дадени накъсо.
  bool dc = true;

  /// Първа стъпка след прекъсване: неявен Ойлер вместо BDF2.
  bool first = true;

  /// Мащаб на източниците при постепенно включване (source stepping).
  double sourceScale = 1;
  double gmin = 1e-12;

  /// Коефициент пред новата стойност в производната.
  double get alpha => (first ? 1.0 : 1.5) / h;

  /// Приносът на миналите стойности към производната.
  double history(double prev, double prev2) => first ? -prev / h : (-2 * prev + 0.5 * prev2) / h;

  double v(int n) => n < 0 ? 0 : x[n];

  /// Някой елемент е линеаризиран около ограничена, а не около исканата
  /// стойност. Докато това е така, итерацията не може да е сходяща, дори
  /// възловите напрежения да не се променят.
  bool limited = false;

  /// Отбелязва ограничението и връща използваната стойност.
  double limit(double wanted, double used) {
    if ((wanted - used).abs() > 1e-9 + 1e-6 * wanted.abs()) limited = true;
    return used;
  }

  void m(int row, int col, double g) {
    if (row >= 0 && col >= 0) a[row][col] += g;
  }

  /// Добавя известна стойност в дясната страна на ред [row].
  void rhs(int row, double val) {
    if (row >= 0) b[row] += val;
  }

  /// Проводимост между два възела.
  void g(int p, int n, double g) {
    m(p, p, g);
    m(n, n, g);
    m(p, n, -g);
    m(n, p, -g);
  }

  /// Източник на ток, който извежда [i] от p и го вкарва в n (през елемента p→n).
  void current(int p, int n, double i) {
    rhs(p, -i);
    rhs(n, i);
  }

  /// Ток от p към n, управляван от напрежението (cp − cn).
  void vccs(int p, int n, int cp, int cn, double gm) {
    m(p, cp, gm);
    m(p, cn, -gm);
    m(n, cp, -gm);
    m(n, cn, gm);
  }

  /// Клон с неизвестен ток [br], течащ от p към n.
  void branch(int p, int n, int br) {
    m(p, br, 1);
    m(n, br, -1);
  }

  /// Линеаризиран нелинеен двуполюсник: ток i0 и диференциална проводимост g.
  void nonlinear(int p, int n, double i0, double gd, double v0) {
    g(p, n, gd);
    current(p, n, i0 - gd * v0);
  }

  void clear() {
    limited = false;
    for (final r in a) {
      r.fillRange(0, size, 0);
    }
    b.fillRange(0, size, 0);
  }
}

/// Контекст за анализ с комплексни амплитуди (фазори).
class AcCtx {
  AcCtx(this.size, this.w) : a = List.generate(size, (_) => List.filled(size, Complex.zero)), b = List.filled(size, Complex.zero);
  final int size;
  final double w;
  final List<List<Complex>> a;
  final List<Complex> b;

  void m(int r, int c, Complex g) {
    if (r >= 0 && c >= 0) a[r][c] = a[r][c] + g;
  }

  void rhs(int r, Complex v) {
    if (r >= 0) b[r] = b[r] + v;
  }

  void y(int p, int n, Complex g) {
    m(p, p, g);
    m(n, n, g);
    m(p, n, -g);
    m(n, p, -g);
  }

  void branch(int p, int n, int br) {
    m(p, br, const Complex(1));
    m(n, br, const Complex(-1));
  }
}

/// Екземпляр на елемент в конкретна верига.
class Dev {
  Dev(this.id, this.model, this.p);
  final String id;
  final DeviceModel model;
  final Map<String, double> p;
  late List<int> n;

  /// Първи индекс на допълнителните неизвестни.
  int br = 0;

  /// Състояние (заряд, температура, задействан контакт …).
  late Float64List s = Float64List(model.stateSize);
  double operator [](String k) => p[k] ?? (throw ArgumentError('$id: missing parameter $k'));
}

/// Математически модел на компонент. Не зависи от графичния интерфейс.
abstract class DeviceModel {
  const DeviceModel();
  int get pins => 2;
  int extra(Dev d) => 0;
  int get stateSize => 0;
  bool get nonlinear => false;

  /// A guaranteed two-terminal conductive branch at DC, independent of
  /// Newton or switching state. Only supported static resistors/voltage sources
  /// opt in; all other model families keep the existing stabilization.
  bool exactDcBranch(Dev d) => false;

  /// A guaranteed ideal open branch at DC, with a nonsingular local stamp.
  /// It may be present but must never connect nodes in the DC reference graph.
  bool exactDcOpen(Dev d) => false;
  double? exactDcResistance(Dev d) => null;

  /// A guaranteed static resistive or independent voltage branch at AC.
  /// Other (including reactive, controlled and nonlinear) devices opt out.
  bool exactAcBranch(Dev d) => false;
  double? exactAcResistance(Dev d) => null;

  /// Начално състояние преди анализ.
  void init(Dev d) {}

  void stamp(Ctx c, Dev d);

  /// Линеен модел за синусоидален режим; null – не се поддържа.
  void stampAc(AcCtx c, Dev d) => throw CircuitError(CircuitFault.unsupportedAc, [d.id]);

  /// Токове, влизащи в елемента през всеки извод.
  void currents(Ctx c, Dev d, List<double> out);

  /// Дискретен преход по пробното решение. Извиква се веднъж
  /// за интервала. Не премества историята на интегратора.
  bool transition(Ctx c, Dev d) => false;

  /// Приема решението: обновява състоянието. Връща true при скок (комутация),
  /// след който интеграторът трябва да започне отначало.
  bool accept(Ctx c, Dev d) => false;

  /// Дискретно преосмисляне на областта на работа вътре в итерациите.
  /// Връща true, ако областта е сменена и решението трябва да се повтори.
  bool region(Ctx c, Dev d) => false;

  List<Complex> acCurrents(AcCtx c, Dev d, List<Complex> x) => throw CircuitError(CircuitFault.unsupportedAc, [d.id]);
}

/// Помощен клас за двуполюсници: дефинира се само токът.
abstract class TwoTerminal extends DeviceModel {
  const TwoTerminal();
  double current(Ctx c, Dev d);
  @override
  void currents(Ctx c, Dev d, List<double> out) {
    final i = current(c, d);
    out[0] = i;
    out[1] = -i;
  }

  double vd(Ctx c, Dev d) => c.v(d.n[0]) - c.v(d.n[1]);
}

enum CircuitFault { empty, noGround, singular, noConvergence, shortCircuit, unsupportedAc, open, badValue, noStableDc, modelDomain }

class CircuitError implements Exception {
  CircuitError(this.fault, [this.parts = const []]);
  final CircuitFault fault;
  final List<String> parts;
  @override
  String toString() => 'CircuitError(${fault.name}, $parts)';
}

/// Моментно решение: потенциали, токове през изводите и състояния.
class Snapshot {
  Snapshot(this.t, this.v, this.pins, this.states, this.x, {this.nodeLeak = 1e-12});
  final double t;

  /// Потенциали по номер на възел; v[0] = 0.
  final List<double> v;

  /// Токове, влизащи в елемента, по изводи.
  final List<List<double>> pins;
  final List<Float64List> states;

  /// Пълният вектор неизвестни (вкл. вътрешните величини).
  final Float64List x;

  /// Artificial nodal conductance used for this solved snapshot, not a physical load.
  final double nodeLeak;
}

/// Решавател за един списък елементи (netlist).
class CircuitEngine {
  // Диагностичен наблюдател преди преместването на историята на C и L.
  void Function(Ctx, List<Dev>)? beforeAccept;

  CircuitEngine(this.devs, this.nodeCount, [this.ties = const []]) {
    if (devs.isEmpty) throw CircuitError(CircuitFault.empty);
    var k = nodeCount - 1;
    for (final d in devs) {
      d.br = k;
      k += d.model.extra(d);
    }
    ctx = Ctx(k);
    _nonlinear = devs.any((d) => d.model.nonlinear);
    reset();
  }

  final List<Dev> devs;
  final int nodeCount;

  /// Индекси на възли, избрани за местен нулев потенциал в галванично
  /// отделените части (напр. вторичната страна на трансформатор).
  final List<int> ties;
  late final Ctx ctx;
  late final bool _nonlinear;

  void reset() {
    ctx.x.fillRange(0, ctx.size, 0);
    ctx.t = 0;
    ctx.first = true;
    for (final d in devs) {
      d.s.fillRange(0, d.s.length, 0);
      d.model.init(d);
    }
  }

  /// Паразитна проводимост към маса: само срещу числено изродени възли.
  /// 1 pS е с порядъци под реалната утечка на печатна платка.
  static const _leak = 1e-12;

  /// Дял от шунта при началната стъпка: при h → 0 импедансът L/h на бобините
  /// става сравним с шунта и би изкривил делението на напрежението.
  double _leakScale = 1;
  double _solvedLeak = _leak;

  /// High-impedance DC networks with an actual conductive reference path
  /// on every node do not need an artificial parallel resistor. Ideal DC
  /// opens (capacitors) contribute no branch to this graph; floating or
  /// unclassified models retain the existing stabilization.
  double get dcNodeLeak {
    if (!devs.every((d) => d.model.exactDcBranch(d) || d.model.exactDcOpen(d))) return _leak;
    final high = devs.any((d) => (d.model.exactDcResistance(d) ?? 0) >= 1e9);
    if (!high) return _leak;
    final seen = <int>{-1, ...ties};
    bool changed;
    do {
      changed = false;
      for (final d in devs) {
        if (!d.model.exactDcBranch(d)) continue;
        final a = d.n[0], b = d.n[1];
        if (seen.contains(a) && seen.add(b)) changed = true;
        if (seen.contains(b) && seen.add(a)) changed = true;
      }
    } while (changed);
    return [for (var i = 0; i < nodeCount - 1; i++) i].every(seen.contains) ? 0 : _leak;
  }

  void _assemble() {
    ctx.clear();
    for (final d in devs) {
      d.model.stamp(ctx, d);
    }
    for (var i = 0; i < nodeCount - 1; i++) {
      ctx.a[i][i] += _leak * _leakScale;
    }
    for (final t in ties) {
      ctx.a[t][t] += 1;
    }
  }

  /// Изпълнени ли са уравненията A(x)·x = b(x) при текущото приближение.
  bool _balanced() {
    final c = ctx;
    for (var i = 0; i < c.size; i++) {
      final row = c.a[i];
      var sum = -c.b[i], scale = c.b[i].abs();
      for (var j = 0; j < c.size; j++) {
        final t = row[j] * c.x[j];
        sum += t;
        scale += t.abs();
      }
      if (sum.abs() > 1e-13 * scale + 1e-12) return false;
    }
    return true;
  }

  bool _newton(int maxIt, [double gain = 0]) {
    final c = ctx;
    final a = List.generate(c.size, (_) => Float64List(0));
    for (var it = 0; it < maxIt; it++) {
      _assemble();
      // Високоомен възел (само запушени диоди) има шум от закръгляне и
      // разликата между две итерации не намалява. Тогава решението се приема,
      // ако удовлетворява всички уравнения до границата на машинната точност.
      final exact = it > 15 && !c.limited && _balanced();
      for (var i = 0; i < c.size; i++) {
        a[i] = c.a[i];
      }
      final sol = Float64List.fromList(c.b);
      // Нормализиране на редовете с голямо L/h само при елиминиране.
      // Проверяваме невязките по оригиналните уравнения в _balanced.
      for (var i = nodeCount - 1; i < c.size; i++) {
        final z = a[i][i].abs();
        if (z <= 1e8) continue;
        for (var j = 0; j < c.size; j++) {
          a[i][j] /= z;
        }
        sol[i] /= z;
      }
      try {
        solveInPlace(a, sol);
      } on SingularMatrix catch (e) {
        // При разбягване матрицата се изражда заради огромни проводимости –
        // това е несходимост, а не липса на единствено решение.
        if (it > 0 && _nonlinear) return false;
        throw CircuitError(CircuitFault.singular, _partsAt(e.column));
      }
      var ok = (it > 0 && !c.limited) || !_nonlinear;
      for (var i = 0; i < c.size; i++) {
        final d = (sol[i] - c.x[i]).abs();
        if (!sol[i].isFinite) return false;
        if (d > 1e-9 + 1e-7 * math.max(sol[i].abs(), c.x[i].abs())) ok = false;
      }
      // Демпфиране: при бавна сходимост на нелинейна верига стъпката е 40 %.
      // Линейната верига се решава точно, затова междинна точка там не е
      // решение и не бива да се приема при редуващи се области на работа.
      // Последната крачка е цяла, иначе остава 60 % от последната поправка.
      final damp = ok ? 1.0 : (gain > 0 ? gain : (_nonlinear && it > 60 ? 0.4 : 1.0));
      for (var i = 0; i < c.size; i++) {
        c.x[i] += damp * (sol[i] - c.x[i]);
      }
      if (exact || !_nonlinear) ok = true;
      // Втори опит: областта (насищане на ОУ) се преглежда и преди сходимостта,
      // иначе ненаситен ОУ гони напрежение от милиони волта.
      if (!ok && gain > 0 && it % 20 == 19) {
        for (final d in devs) {
          d.model.region(c, d);
        }
      }
      if (ok) {
        var changed = false;
        for (final d in devs) {
          if (d.model.region(c, d)) changed = true;
        }
        if (!changed) {
          _solvedLeak = _leak * _leakScale;
          return true;
        }
      }
    }
    return false;
  }

  List<String> _partsAt(int unknown) => [
    for (final d in devs)
      if (d.n.contains(unknown) || (unknown >= d.br && unknown < d.br + d.model.extra(d))) d.id,
  ];

  /// Постояннотокова работна точка. Състоянията с памет (реле, тиристор) се
  /// повтарят до установяване.
  Snapshot solveDc() {
    ctx.dc = true;
    ctx.h = 0;
    final before = _leakScale;
    _leakScale = dcNodeLeak / _leak;
    try {
      for (var pass = 0; pass < 25; pass++) {
        if (!_newton(200) && !_calm()) _continuation();
        var changed = false;
        for (final d in devs) {
          if (d.model.transition(ctx, d)) changed = true;
          if (d.model.accept(ctx, d)) changed = true;
        }
        if (!changed) return snapshot();
      }
      throw CircuitError(CircuitFault.noConvergence);
    } finally {
      _leakScale = before;
    }
  }

  /// Втори опит отначало с четвърт стъпка на Нютон: спира люлеенето между
  /// два режима при голямо усилване в обратната връзка.
  bool _calm() {
    if (!_nonlinear) return false; // линейната верига се решава точно или никак
    ctx.x.fillRange(0, ctx.size, 0);
    return _newton(400, .25);
  }

  /// Хомотопия: източниците се увеличават плавно от 0 до 100 %.
  void _continuation() {
    ctx.x.fillRange(0, ctx.size, 0);
    var s = 0.0, step = 0.05;
    var good = Float64List.fromList(ctx.x);
    while (s < 1) {
      final next = math.min(1.0, s + step);
      ctx.sourceScale = next;
      if (_newton(150)) {
        s = next;
        good = Float64List.fromList(ctx.x);
        step *= 1.6;
      } else {
        ctx.x.setAll(0, good);
        step /= 4;
        if (step < 1e-6) {
          ctx.sourceScale = 1;
          throw CircuitError(CircuitFault.noConvergence);
        }
      }
    }
    ctx.sourceScale = 1;
  }

  /// Началната много малка стъпка (t = 0+), със 100 пъти по-малък шунт.
  void start(double h) {
    final from = _save();
    _leakScale = 1e-2;
    try {
      step(h);
      return;
    } on CircuitError catch (e) {
      if (e.fault != CircuitFault.noConvergence) rethrow;
      _restore(from);
    } finally {
      _leakScale = 1;
    }
    step(h);
  }

  /// Една стъпка от времевия анализ.
  void step(double h) => _step(h, 0);

  static const _maxDepth = 8;

  /// При несходимост стъпката се дели на четири по-малки (до [_maxDepth] нива).
  void _step(double h, int depth) {
    ctx.dc = false;
    ctx.h = h;
    ctx.t += h;
    // Паметта на ограничителите в елементите се връща заедно с възлите:
    // иначе новият опит тръгва от вече разбягалата се точка.
    final save = Float64List.fromList(ctx.x), mem = [for (final d in devs) Float64List.fromList(d.s)];
    void back() {
      ctx.x.setAll(0, save);
      for (final (i, d) in devs.indexed) {
        d.s.setAll(0, mem[i]);
      }
    }

    if (!_newton(120)) {
      back();
      ctx.first = true;
      if (!_newton(200)) {
        // Преди деленето: същата стъпка отначало със силно демпфиране.
        back();
        final calm = _nonlinear && _newton(400, .25);
        if (!calm) {
          if (depth >= _maxDepth) throw CircuitError(CircuitFault.noConvergence);
          ctx.t -= h;
          back();
          for (var i = 0; i < 4; i++) {
            ctx.first = true;
            _step(h / 4, depth + 1);
          }
          ctx.first = true;
          return;
        }
      }
    }
    // Пробата определя събитията на тази времева мрежа. Фиксираме
    // контактите до следващата проба (напр. защита не се възстановява
    // от собствения си нулев ток). Ойлер през скока, със старата история.
    var jump = false;
    for (final d in devs) {
      if (d.model.transition(ctx, d)) jump = true;
    }
    if (jump) {
      _jumped = true;
      ctx.first = true;
      if (!_newton(200) && !(_nonlinear && _newton(400, .25))) throw CircuitError(CircuitFault.noConvergence);
    }
    beforeAccept?.call(ctx, devs);
    // C, L, температура и механика се приемат само от крайното решение.
    for (final d in devs) {
      if (d.model.accept(ctx, d)) jump = true;
    }
    ctx.first = jump;
  }

  /// Стъпка с локализиране на превключванията: ако елемент смени състоянието
  /// си, решението се връща назад и моментът се стеснява чрез деление до
  /// [tol] от стъпката. Преди и след събитието интеграторът тръгва отначало.
  void stepLocated(double h, {double tol = 1e-4, int limit = 8}) {
    var left = h;
    for (var k = 0; k < limit && left > h * 1e-9; k++) {
      final from = _save();
      if (!_probe(left)) return;
      var lo = 0.0, hi = left;
      while (hi - lo > tol * h) {
        _restore(from);
        final mid = (lo + hi) / 2;
        _probe(mid, 8) ? hi = mid : lo = mid;
      }
      _restore(from);
      if (lo > 0) _probe(lo, 8);
      ctx.first = true;
      if (_probe(hi - lo)) events.add(ctx.t);
      ctx.first = true;
      left -= hi;
    }
    if (left > h * 1e-9) step(left);
    ctx.first = true;
  }

  /// Моменти на намерените превключвания.
  final List<double> events = [];
  bool _jumped = false;

  /// Осем подстъпки след нулиране на историята, за да не остане грешката на Ойлер.
  bool _probe(double h, [int n = 1]) {
    _jumped = false;
    if (n > 1) ctx.first = true;
    for (var i = 0; i < n; i++) {
      step(h / n);
    }
    return _jumped;
  }

  (double, bool, Float64List, List<Float64List>) _save() =>
      (ctx.t, ctx.first, Float64List.fromList(ctx.x), [for (final d in devs) Float64List.fromList(d.s)]);
  void _restore((double, bool, Float64List, List<Float64List>) q) {
    ctx.t = q.$1;
    ctx.first = q.$2;
    ctx.x.setAll(0, q.$3);
    for (final (i, d) in devs.indexed) {
      d.s.setAll(0, q.$4[i]);
    }
  }

  Snapshot snapshot() {
    final pins = [for (final d in devs) List<double>.filled(d.model.pins, 0)];
    for (var i = 0; i < devs.length; i++) {
      devs[i].model.currents(ctx, devs[i], pins[i]);
    }
    return Snapshot(
      ctx.t,
      [0, for (var i = 0; i < nodeCount - 1; i++) ctx.x[i]],
      pins,
      [for (final d in devs) Float64List.fromList(d.s)],
      Float64List.fromList(ctx.x),
      nodeLeak: _solvedLeak,
    );
  }
}

/// Решение в комплексни амплитуди (върхови стойности).
class AcSolution {
  AcSolution(this.w, this.v, this.pins, {this.nodeLeak = 1e-12});
  final double w;
  final List<Complex> v;
  final List<List<Complex>> pins;
  final double nodeLeak;

  /// Моментни стойности x(t) = Re(X·e^{jωt}).
  Snapshot at(double t) {
    final r = Complex.polar(1, w * t);
    double inst(Complex z) => (z * r).re;
    return Snapshot(
      t,
      [for (final z in v) inst(z)],
      [
        for (final p in pins) [for (final z in p) inst(z)],
      ],
      const [],
      Float64List(0),
      nodeLeak: nodeLeak,
    );
  }
}

/// For high-impedance static AC networks, every node must be connected
/// to reference by a guaranteed conductive or ideal voltage branch.
/// Floating, reactive and unclassified cases retain the original shunt.
double _acNodeLeak(List<Dev> devs, int nodeCount, double w, List<int> ties) {
  const leak = 1e-12;
  if (!(w.isFinite && w > 0) || !devs.every((d) => d.model.exactAcBranch(d))) return leak;
  if (!devs.any((d) => (d.model.exactAcResistance(d) ?? 0) >= 1e9)) return leak;
  final seen = <int>{-1, ...ties};
  bool changed;
  do {
    changed = false;
    for (final d in devs) {
      final a = d.n[0], b = d.n[1];
      if (seen.contains(a) && seen.add(b)) changed = true;
      if (seen.contains(b) && seen.add(a)) changed = true;
    }
  } while (changed);
  return [for (var i = 0; i < nodeCount - 1; i++) i].every(seen.contains) ? 0 : leak;
}

AcSolution solveAc(List<Dev> devs, int nodeCount, double w, [List<int> ties = const []]) {
  var k = nodeCount - 1;
  for (final d in devs) {
    d.br = k;
    k += d.model.extra(d);
  }
  final c = AcCtx(k, w);
  for (final d in devs) {
    d.model.stampAc(c, d);
  }
  final nodeLeak = _acNodeLeak(devs, nodeCount, w, ties);
  if (nodeLeak != 0) {
    for (var i = 0; i < nodeCount - 1; i++) {
      c.m(i, i, Complex(nodeLeak));
    }
  }
  for (final t in ties) {
    c.m(t, t, const Complex(1));
  }
  final List<Complex> x;
  try {
    x = solveComplex(c.a, List.of(c.b));
  } on SingularMatrix {
    throw CircuitError(CircuitFault.singular);
  }
  return AcSolution(w, [Complex.zero, ...x.take(nodeCount - 1)], [for (final d in devs) d.model.acCurrents(c, d, x)], nodeLeak: nodeLeak);
}
