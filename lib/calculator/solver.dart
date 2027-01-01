import 'dart:math' as math;

import '../core/constants.dart';
import '../core/formula_ast.dart';

/// Кандидат за решение: преобразуваната формула и нейната стойност.
class Root {
  const Root(this.value, [this.formula]);
  final double value;

  /// Дясната страна за неизвестното; null – намерено числено.
  final FNode? formula;
}

/// Решава „result = rhs“ спрямо произволен символ.
///
/// Ако символът се среща веднъж, уравнението се преобразува символно върху
/// същото дърво, от което се рисува формулата. Иначе корените се търсят
/// числено в зададения интервал. И в двата случая всеки корен се проверява
/// чрез заместване в първоначалното уравнение.
class FormulaSolver {
  FormulaSolver(this.result, this.rhs);
  final FSym result;
  final FNode rhs;

  static FNode strip(FNode n) => switch (n) {
    FColor(:final inner) => strip(inner),
    FRow(:final items) when items.length == 1 => strip(items.first),
    _ => n,
  };

  static int count(FNode n, String key) => switch (n) {
    FRow(:final items) => items.fold(0, (s, e) => s + count(e, key)),
    FSym(key: final k) => k == key ? 1 : 0,
    FFrac(:final num, :final den) => count(num, key) + count(den, key),
    FSqrt(:final arg, :final index) => count(arg, key) + (index == null ? 0 : count(index, key)),
    FPow(:final base, :final exp) => count(base, key) + count(exp, key),
    FGroup(:final inner) || FColor(:final inner) || FAccent(:final inner) => count(inner, key),
    FExp(:final arg) => count(arg, key),
    _ => 0,
  };

  /// Символите в реда на поява.
  static Set<String> symbols(FNode n) => switch (n) {
    FRow(:final items) => {for (final e in items) ...symbols(e)},
    FSym(:final key) => {key},
    FFrac(:final num, :final den) => {...symbols(num), ...symbols(den)},
    FSqrt(:final arg, :final index) => {...symbols(arg), if (index != null) ...symbols(index)},
    FPow(:final base, :final exp) => {...symbols(base), ...symbols(exp)},
    FGroup(:final inner) || FColor(:final inner) || FAccent(:final inner) => symbols(inner),
    FExp(:final arg) => symbols(arg),
    _ => const {},
  };

  /// Преобразуваните десни страни; празно – няма символно решение.
  List<FNode> isolate(String key) {
    if (count(rhs, key) != 1) return const [];
    try {
      return _peel(rhs, [result], key);
    } on FormulaError {
      return const [];
    }
  }

  // ── Построяване ──

  static bool _isSum(FNode n) => n is FRow && n.items.skip(1).any((e) => e is FOp && (e.op == '+' || e.op == '-'));
  static bool _leadingMinus(FNode n) => n is FRow && n.items.isNotEmpty && n.items.first is FOp;
  static FNode _factor(FNode n) => _isSum(n) || _leadingMinus(n) ? FGroup('(', n) : n;
  static FNode _mul(List<FNode> f) {
    if (f.isEmpty) return const FNum('1');
    if (f.length == 1) return f.first;
    final out = <FNode>[];
    for (final (i, e) in f.indexed) {
      final x = _factor(e);
      if (i > 0 && (x is FNum || _bare(x) || _bare(f[i - 1]))) out.add(const FOp('·'));
      x is FRow ? out.addAll(x.items) : out.add(x);
    }
    return FRow(out);
  }

  /// Функция с аргумент без скоби: следващият множител не бива да се слее.
  static bool _bare(FNode n) => n is FRow && n.items.any((e) => e is FFunc || e is FOp);
  static FNode _div(List<FNode> a, List<FNode> b) => b.isEmpty ? _mul(a) : FFrac(_mul(a), _mul(b));
  static FNode _wrap(FNode n) => n is FSym || n is FNum || n is FGroup ? n : FGroup('(', n);

  // ── Обръщане ──

  List<FNode> _peel(FNode e, List<FNode> t, String key) {
    switch (e) {
      case FColor(:final inner) || FAccent(:final inner):
        return _peel(inner, t, key);
      case FSym():
        return t;
      case FGroup(:final open, :final inner):
        if (open == '|') {
          t = [
            for (final x in t) ...[
              x,
              FRow([const FOp('-'), _factor(x)]),
            ],
          ];
        }
        return _peel(inner, t, key);
      case FFrac(:final num, :final den):
        if (count(num, key) == 1) {
          return _peel(num, [
            for (final x in t) _mul([x, den]),
          ], key);
        }
        return _peel(den, [for (final x in t) FFrac(num, x)], key);
      case FSqrt(:final arg, :final index):
        if (index != null && count(index, key) > 0) throw FormulaError('index');
        return _peel(arg, [for (final x in t) FPow(_wrap(x), index ?? const FNum('2'))], key);
      case FExp(:final arg):
        return _peel(arg, [for (final x in t) _fn('ln', x)], key);
      case FPow(:final base, :final exp):
        if (count(exp, key) > 0) {
          return _peel(exp, [for (final x in t) FFrac(_fn('ln', x), _fn('ln', base))], key);
        }
        if (base is FFunc) throw FormulaError('func power');
        final n = strip(exp);
        final v = n is FNum ? double.parse(n.text) : null;
        final root = [
          for (final x in t)
            v == 2
                ? FSqrt(x)
                : v != null && v == v.roundToDouble() && v > 0
                ? FSqrt(x, n)
                : FPow(_wrap(x), n is FFrac ? FFrac(n.den, n.num) : FFrac(const FNum('1'), exp)),
        ];
        return _peel(base, [
          ...root,
          if (v != null && v % 2 == 0)
            for (final x in root) FRow([const FOp('-'), x]),
        ], key);
      case FRow(:final items):
        return _row(items, t, key);
      default:
        throw FormulaError('not invertible');
    }
  }

  List<FNode> _row(List<FNode> items, List<FNode> t, String key) {
    // Събираеми със знак, в същия ред както ги чете изчислителят.
    final terms = <(int, List<FNode>)>[];
    var sign = 1;
    var cur = <FNode>[];
    for (final it in items) {
      if (it is FOp && (it.op == '+' || it.op == '-')) {
        if (cur.isEmpty) {
          if (it.op == '-') sign = -sign;
          continue;
        }
        terms.add((sign, cur));
        cur = [];
        sign = it.op == '-' ? -1 : 1;
      } else {
        cur.add(it);
      }
    }
    if (cur.isNotEmpty) terms.add((sign, cur));
    final k = terms.indexWhere((x) => count(FRow(x.$2), key) > 0);
    final (s, unknown) = terms[k];
    if (terms.length > 1 || s < 0) {
      t = [
        for (final x in t)
          FRow([
            // s·T − s·Σ останалите
            if (s > 0) ...[if (_leadingMinus(x)) FGroup('(', x) else if (x is FRow) ...x.items else x],
            for (final (i, term) in terms.indexed)
              if (i != k) ...[if (!(s < 0 && i == (k == 0 ? 1 : 0) && term.$1 > 0)) FOp(term.$1 * s > 0 ? '-' : '+'), ...term.$2],
            if (s < 0) ...[const FOp('-'), if (_isSum(x) || _leadingMinus(x)) FGroup('(', x) else if (x is FRow) ...x.items else x],
          ]),
      ];
    }
    if (unknown.length == 1) return _peel(unknown.first, t, key);
    // Множители: числител и знаменател.
    final up = <FNode>[], down = <FNode>[];
    FNode? hit;
    var hitDown = false, divide = false;
    for (var i = 0; i < unknown.length; i++) {
      var n = unknown[i];
      if (n is FOp) {
        if (n.op == '/') {
          divide = true;
        } else if (n.op != '·' && n.op != '×') {
          throw FormulaError('op');
        }
        continue;
      }
      if (n is FFunc || (n is FPow && n.base is FFunc)) n = FRow([n, unknown[++i]]);
      if (count(n, key) > 0) {
        hit = n;
        hitDown = divide;
      } else {
        (divide ? down : up).add(n);
      }
      divide = false;
    }
    final rest = [
      for (final x in t)
        if (up.isEmpty && down.isEmpty) hitDown ? FFrac(const FNum('1'), x) : x else hitDown ? _div(up, [x, ...down]) : _div([x, ...down], up),
    ];
    final h = hit!;
    if (h is FRow && h.items.length == 2 && (h.items.first is FFunc || h.items.first is FPow)) {
      var f = h.items.first, x = rest;
      if (f is FPow) {
        final n = strip(f.exp);
        if (n is! FNum || n.text != '2') throw FormulaError('func power');
        x = [
          for (final r in rest) ...[
            FSqrt(r),
            FRow([const FOp('-'), FSqrt(r)]),
          ],
        ];
        f = f.base;
      }
      return _peel(h.items[1], [for (final r in x) ..._inverse((f as FFunc).name, r)], key);
    }
    return _peel(h, rest, key);
  }

  static FNode _fn(String name, FNode x) => FRow([FFunc(name), x is FGroup ? x : (x is FSym || x is FNum ? x : FGroup('(', x))]);

  static List<FNode> _inverse(String f, FNode x) {
    const pi = FSym('π', null, 'π');
    FNode neg(FNode n) => FRow([const FOp('-'), ...(n as FRow).items]);
    FNode plusPi(FNode n, String op) => FRow([pi, FOp(op), ...(n as FRow).items]);
    switch (f) {
      case 'sin':
        final a = _fn('arcsin', x);
        return [a, plusPi(a, '-')];
      case 'cos':
        final a = _fn('arccos', x);
        return [a, neg(a)];
      case 'tan':
        final a = _fn('arctan', x);
        return [a, plusPi(a, '+')];
      case 'arcsin':
        return [_fn('sin', x)];
      case 'arccos':
        return [_fn('cos', x)];
      case 'arctan':
        return [_fn('tan', x)];
      case 'ln':
        return [FExp(x)];
      case 'lg':
        return [FPow(const FNum('10'), x)];
      case 'log2':
        return [FPow(const FNum('2'), x)];
    }
    throw FormulaError('no inverse of $f');
  }

  static const _periodic = {'sin', 'cos', 'tan', 'cot'};

  /// Дали символът е в аргумент на периодична функция (безкрайно много решения).
  static bool periodic(FNode n, String key) {
    bool walk(FNode n) => switch (n) {
      FRow(:final items) => [
        for (final (i, e) in items.indexed)
          walk(e) ||
              i > 0 &&
                  count(e, key) > 0 &&
                  switch (items[i - 1]) {
                    FFunc(:final name) || FPow(base: FFunc(:final name)) => _periodic.contains(name),
                    _ => false,
                  },
      ].any((e) => e),
      FFrac(:final num, :final den) => walk(num) || walk(den),
      FSqrt(:final arg) || FExp(:final arg) => walk(arg),
      FPow(:final base, :final exp) => walk(base) || walk(exp),
      FGroup(:final inner) || FColor(:final inner) || FAccent(:final inner) => walk(inner),
      _ => false,
    };
    return walk(n);
  }

  double _residual(Map<String, double> known, String key, double x) {
    double? at(String k) => k == key ? x : known[k];
    final e = FormulaEvaluator(at);
    return e.eval(rhs) - (at(result.key) ?? constantSymbols[result.key] ?? double.nan);
  }

  /// Всички корени в [lo, hi]; [inside] проверява физическата област.
  List<Root> solve(String key, Map<String, double> known, {required double lo, required double hi, bool Function(double v)? inside}) {
    if (key == result.key) {
      final v = FormulaEvaluator((k) => known[k]).eval(rhs);
      return v.isFinite ? [Root(v, rhs)] : const [];
    }
    double lhs() => (known[result.key] ?? double.nan).abs();
    bool valid(double x) {
      if (!x.isFinite || !(inside?.call(x) ?? true)) return false;
      final r = _residual(known, key, x);
      return r.isFinite && r.abs() <= 1e-7 * math.max(lhs(), r == 0 ? 0 : _scale(known, key, x));
    }

    final out = <Root>[];
    final merge = 1e-7 * math.max(lo.abs(), hi.abs());
    bool isNew(double v) => out.every((r) => (r.value - v).abs() > math.max(1e-7 * v.abs(), key == result.key || count(rhs, key) == 1 ? 0 : merge));
    for (final f in isolate(key)) {
      final v = FormulaEvaluator((k) => known[k]).eval(f);
      final x = v == 0 ? 0.0 : v;
      if (valid(x) && isNew(x)) out.add(Root(x, f));
    }
    if (out.isNotEmpty || isolate(key).isNotEmpty) return out;

    // Числено търсене: линейна и логаритмична мрежа, после разполовяване.
    final span = math.max(lo.abs(), hi.abs());
    final grid = <double>{for (var i = 0; i <= 600; i++) lo + (hi - lo) * i / 600};
    for (var i = -240; i <= 240; i++) {
      final v = span * math.pow(10, i / 24).toDouble();
      grid.addAll([v, -v]);
    }
    grid.add(0); // Нулата може да е физически допустим корен.
    final xs = grid.where((x) => inside?.call(x) ?? true).toList()..sort();
    double? a, fa, before, fBefore;
    for (final x in xs) {
      final f = _residual(known, key, x);
      // Двоен корен: допиране до нулата без смяна на знака (напр. максимум).
      if (before != null &&
          a != null &&
          f.isFinite &&
          f.sign == fa!.sign &&
          fa.sign == fBefore!.sign &&
          fa.abs() < f.abs() &&
          fa.abs() <= fBefore.abs()) {
        var l = before, r = x;
        const g = 0.6180339887498949;
        for (var i = 0; i < 90; i++) {
          final p = r - g * (r - l), q = l + g * (r - l);
          _residual(known, key, p).abs() < _residual(known, key, q).abs() ? r = q : l = p;
        }
        final v = (l + r) / 2, res = _residual(known, key, v).abs();
        // При нулево ляво число (например |Γ|=0) остатъкът се
        // сравнява с локалния мащаб на уравнението, не с 10^-300.
        final scale = math.max(lhs(), _scale(known, key, v));
        if (res <= 1e-12 * scale && valid(v) && isNew(v)) out.add(Root(v));
      }
      before = a;
      fBefore = fa;
      if (!f.isFinite) {
        a = null;
        continue;
      }
      if (f == 0) {
        if (valid(x) && isNew(x)) out.add(Root(x));
        a = null;
        continue;
      }
      if (a != null && f.sign != fa!.sign) {
        var l = a, r = x;
        for (var i = 0; i < 200 && (r - l).abs() > 1e-16 * (l.abs() + r.abs()); i++) {
          final m = (l + r) / 2, fm = _residual(known, key, m);
          if (fm == 0) {
            l = r = m;
          } else if (fm.sign == fa.sign) {
            l = m;
          } else {
            r = m;
          }
        }
        final v = (l + r) / 2;
        if (valid(v) && isNew(v)) out.add(Root(v));
      }
      a = x;
      fa = f;
      if (out.length >= 6) break;
    }
    return out;
  }

  /// Мащаб на уравнението около корена, за относителната проверка.
  double _scale(Map<String, double> known, String key, double x) {
    double at(double y) {
      final r = _residual(known, key, y);
      return r.isFinite ? r.abs() : 0;
    }

    return math.max(at(x * 1.01), at(x * .99));
  }
}
