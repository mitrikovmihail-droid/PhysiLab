import 'dart:math' as math;

import 'trig.dart' as trig;

import 'constants.dart';
import 'format.dart';
import 'numerics.dart' show erfc;

/// Синтактично дърво на формула в компактен LaTeX-подобен запис.
///
/// Едно и също дърво се използва за три неща: изобразяване, автоматично
/// заместване с текущите стойности и числено изчисляване. Така показаната
/// формула може да се провери автоматично срещу резултата от ядрото.
sealed class FNode {
  const FNode();
}

class FRow extends FNode {
  const FRow(this.items);
  final List<FNode> items;
}

/// Символ (променлива); [key] е името в речника със стойности, напр. `m_1`.
class FSym extends FNode {
  const FSym(this.base, this.sub, this.key);
  final String base;
  final FNode? sub;
  final String key;
}

class FNum extends FNode {
  const FNum(this.text);
  final String text;
}

class FOp extends FNode {
  const FOp(this.op);
  final String op;
}

/// Прав (некурсивен) текст.
class FText extends FNode {
  const FText(this.text);
  final String text;
}

class FFunc extends FNode {
  const FFunc(this.name);
  final String name;
}

class FFrac extends FNode {
  const FFrac(this.num, this.den);
  final FNode num, den;
}

class FSqrt extends FNode {
  const FSqrt(this.arg, [this.index]);
  final FNode arg;
  final FNode? index;
}

class FPow extends FNode {
  const FPow(this.base, this.exp);
  final FNode base, exp;
}

/// Индекс към израз, който не е обикновен символ: ∑ₖ, F⃗₁₂.
class FSub extends FNode {
  const FSub(this.base, this.sub);
  final FNode base, sub;
}

/// Скоби; `(`, `[` или `|`.
class FGroup extends FNode {
  const FGroup(this.open, this.inner);
  final String open;
  final FNode inner;
}

/// Експонента e^{…}.
class FExp extends FNode {
  const FExp(this.arg);
  final FNode arg;
}

class FColor extends FNode {
  const FColor(this.tag, this.inner);
  final String tag;
  final FNode inner;
}

/// Надредни знаци: вектор (стрелка) или черта.
class FAccent extends FNode {
  const FAccent(this.kind, this.inner);
  final String kind;
  final FNode inner;
}

class FormulaError implements Exception {
  FormulaError(this.message);
  final String message;
  @override
  String toString() => 'FormulaError: $message';
}

const _funcs = {
  'sin', 'cos', 'tan', 'cot', 'arcsin', 'arccos', 'arctan', //
  'sinh', 'cosh', 'tanh', 'ln', 'lg', 'log2', 'erfc', 'sinc',
};
const _ops = '+-−·×/=≈≠<>≤≥,;:→∝±∑∫∮∂∇∞⇒⇔∈!∧∨⊕¬∥⟂∘…';

/// Символи, след които буква образува общо име (Δx, dt се пише с \d).
const _joiners = {'Δ'};

class FormulaParser {
  FormulaParser(this.src);
  final String src;
  int _i = 0;

  static final _cache = <String, FNode>{};

  static FNode parse(String s) {
    final hit = _cache[s];
    if (hit != null) return hit;
    if (_cache.length > 2000) _cache.clear();
    return _cache[s] = FormulaParser(s)._all();
  }

  FNode _all() {
    final r = _row(null);
    if (_i < src.length) throw FormulaError('unexpected "${src[_i]}" in $src');
    return r;
  }

  FNode _row(String? close) {
    final items = <FNode>[];
    while (_i < src.length) {
      final ch = src[_i];
      if (close != null && ch == close) break;
      if (close == null && (ch == '}' || ch == ')' || ch == ']')) break;
      if (ch == ' ') {
        _i++;
        continue;
      }
      if (ch == '^') {
        _i++;
        if (items.isEmpty) throw FormulaError('dangling ^ in $src');
        items.add(FPow(items.removeLast(), _arg()));
        continue;
      }
      if (ch == '_') {
        _i++;
        if (items.isEmpty) throw FormulaError('dangling _ in $src');
        items.add(FSub(items.removeLast(), _i < src.length && src[_i] == '{' ? FText(_raw()) : _arg()));
        continue;
      }
      items.add(_atom());
    }
    return items.length == 1 ? items.first : FRow(items);
  }

  /// Аргумент след `_`, `^` или команда: {…} или единичен знак.
  FNode _arg() {
    if (_i >= src.length) throw FormulaError('missing argument in $src');
    if (src[_i] == '{') {
      _i++;
      final r = _row('}');
      _expect('}');
      return r;
    }
    return _atom(single: true);
  }

  void _expect(String c) {
    if (_i >= src.length || src[_i] != c) throw FormulaError('expected $c in $src');
    _i++;
  }

  String _raw() {
    _expect('{');
    final start = _i;
    var depth = 1;
    while (_i < src.length) {
      if (src[_i] == '{') depth++;
      if (src[_i] == '}' && --depth == 0) break;
      _i++;
    }
    final s = src.substring(start, _i);
    _expect('}');
    return s;
  }

  static bool _digit(String c) => c.compareTo('0') >= 0 && c.compareTo('9') <= 0;

  FNode _atom({bool single = false}) {
    final ch = src[_i];
    if (ch == '\\') return _command();
    if (_digit(ch)) {
      final st = _i++;
      while (!single && _i < src.length && (_digit(src[_i]) || src[_i] == '.')) {
        _i++;
      }
      return FNum(src.substring(st, _i));
    }
    if (ch == '(' || ch == '[' || ch == '|') {
      final close = {'(': ')', '[': ']', '|': '|'}[ch]!;
      _i++;
      final r = _row(close);
      _expect(close);
      return FGroup(ch, r);
    }
    if (ch == '{') {
      _i++;
      final r = _row('}');
      _expect('}');
      return r;
    }
    if (_ops.contains(ch)) {
      _i++;
      return FOp(ch == '−' ? '-' : ch);
    }
    // Символ: буква, евентуално предшествана от Δ и последвана от индекс.
    var base = ch;
    _i++;
    if (_joiners.contains(ch) && _i < src.length && RegExp(r'[\p{L}]', unicode: true).hasMatch(src[_i])) {
      base += src[_i++];
    }
    while (_i < src.length && (src[_i] == "'" || src[_i] == '′')) {
      base += '′';
      _i++;
    }
    if (single) return FSym(base, null, base);
    if (_i < src.length && src[_i] == '_') {
      _i++;
      final st = _i;
      FNode sub;
      String raw;
      if (src[_i] == '{') {
        raw = _raw();
        final p = FormulaParser(raw);
        sub = p._subscript();
      } else {
        raw = src[_i];
        sub = _atom(single: true);
        raw = src.substring(st, _i);
        if (sub is FSym) sub = FText(raw);
      }
      return FSym(base, sub, '${base}_$raw');
    }
    return FSym(base, null, base);
  }

  FNode _subscript() => FText(src);

  FNode _command() {
    _i++;
    final st = _i;
    while (_i < src.length && RegExp(r'[a-zA-Z0-9]').hasMatch(src[_i])) {
      _i++;
      if (_funcs.contains(src.substring(st, _i)) && !_funcs.any((f) => f.length > _i - st && src.startsWith(f, st))) {
        break;
      }
    }
    final name = src.substring(st, _i);
    if (_funcs.contains(name)) return FFunc(name);
    switch (name) {
      case 'frac':
        return FFrac(_arg(), _arg());
      case 'sqrt':
        return FSqrt(_arg());
      case 'root':
        final n = _arg();
        return FSqrt(_arg(), n);
      case 't':
        return FText(_raw());
      case 'e':
        return FExp(_arg());
      case 'c':
        final tag = _raw();
        return FColor(tag, _arg());
      case 'vec':
      case 'bar':
      case 'hat':
        return FAccent(name, _arg());
      // Именувана величина с многобуквен символ: \v{SNR}.
      case 'v':
        final raw = _raw();
        final k = raw.indexOf('_');
        return FSym(k < 0 ? raw : raw.substring(0, k), k < 0 ? null : FText(raw.substring(k + 1)), raw);
    }
    throw FormulaError('unknown command \\$name in $src');
  }
}

/// Разделя „ляво = дясно“ по първото равенство на най-външно ниво.
(FNode, FNode)? splitEquation(FNode n) {
  if (n is! FRow) return null;
  final i = n.items.indexWhere((e) => e is FOp && (e.op == '=' || e.op == '≈'));
  if (i <= 0) return null;
  FNode pack(List<FNode> l) => l.length == 1 ? l.first : FRow(l);
  return (pack(n.items.sublist(0, i)), pack(n.items.sublist(i + 1)));
}

typedef Lookup = double? Function(String key);

/// Числено изчисляване на израз. Съпоставянето (без знак) обвързва по-силно
/// от „·“ и „/“, както е прието в изписаната математика.
class FormulaEvaluator {
  FormulaEvaluator(this.lookup);
  final Lookup lookup;

  double eval(FNode n) => switch (n) {
    FRow(:final items) => _sum(items),
    FNum(:final text) => double.parse(text),
    FSym(:final key) => lookup(key) ?? constantSymbols[key] ?? (throw FormulaError('no value for "$key"')),
    FFrac(:final num, :final den) => eval(num) / eval(den),
    FSqrt(:final arg, :final index) => index == null ? math.sqrt(eval(arg)) : math.pow(eval(arg), 1 / eval(index)).toDouble(),
    FPow(:final base, :final exp) => math.pow(eval(base), eval(exp)).toDouble(),
    FGroup(:final open, :final inner) => open == '|' ? eval(inner).abs() : eval(inner),
    FExp(:final arg) => math.exp(eval(arg)),
    FColor(:final inner) => eval(inner),
    FAccent(:final inner) => eval(inner),
    _ => throw FormulaError('not evaluable: $n'),
  };

  double _sum(List<FNode> items) {
    var total = 0.0;
    var sign = 1.0;
    var term = <FNode>[];
    void flush() {
      if (term.isNotEmpty) total += sign * _product(term);
      term = [];
    }

    for (final it in items) {
      if (it is FOp && (it.op == '+' || it.op == '-')) {
        if (term.isEmpty && it.op == '-') {
          sign = -sign;
          continue;
        }
        flush();
        sign = it.op == '-' ? -1 : 1;
      } else {
        term.add(it);
      }
    }
    flush();
    return total;
  }

  double _product(List<FNode> t) {
    var acc = 1.0;
    var divide = false;
    var i = 0;
    while (i < t.length) {
      final n = t[i];
      if (n is FOp) {
        if (n.op == '/') {
          divide = true;
        } else if (n.op != '·' && n.op != '×') {
          throw FormulaError('operator ${n.op} not evaluable');
        }
        i++;
        continue;
      }
      double f;
      var fn = n is FPow && n.base is FFunc ? n.base : n;
      if (fn is FFunc) {
        if (i + 1 >= t.length) throw FormulaError('function without argument');
        f = _apply(fn.name, eval(t[i + 1]));
        if (n is FPow) f = math.pow(f, eval(n.exp)).toDouble();
        i++;
      } else {
        f = eval(n);
      }
      acc = divide ? acc / f : acc * f;
      divide = false;
      i++;
    }
    return acc;
  }

  static double _apply(String f, double x) => switch (f) {
    'sin' => trig.sin(x),
    'cos' => trig.cos(x),
    'tan' => math.tan(x),
    'cot' => 1 / math.tan(x),
    'arcsin' => math.asin(x),
    'arccos' => math.acos(x),
    'arctan' => math.atan(x),
    'sinh' => (math.exp(x) - math.exp(-x)) / 2,
    'cosh' => (math.exp(x) + math.exp(-x)) / 2,
    'tanh' => 1 - 2 / (math.exp(2 * x) + 1),
    'ln' => math.log(x),
    'lg' => math.log(x) / math.ln10,
    'log2' => math.log(x) / math.ln2,
    'erfc' => erfc(x),
    'sinc' => x == 0 ? 1 : math.sin(x) / x,
    _ => throw FormulaError('function $f not evaluable'),
  };
}

/// Замества символите с числа и вмъква знаци за умножение, където без тях
/// записът би станал двусмислен (3·2 вместо 32).
class FormulaSubstitution {
  FormulaSubstitution(this.lookup, {this.isAngle, this.sig = 4});
  final Lookup lookup;

  /// Връща true за ъгли, които се показват в градуси.
  final bool Function(String key)? isAngle;
  final int sig;

  /// Дали някоя от показаните стойности е закръглена.
  bool rounded = false;

  FNode apply(FNode n) => switch (n) {
    FRow(:final items) => _row(items),
    FSym() => _sym(n),
    FFrac(:final num, :final den) => FFrac(apply(num), apply(den)),
    FSqrt(:final arg, :final index) => FSqrt(apply(arg), index),
    FPow(:final base, :final exp) => FPow(_paren(apply(base), base), apply(exp)),
    FGroup(:final open, :final inner) => _group(open, inner),
    FExp(:final arg) => FExp(apply(arg)),
    FColor(:final tag, :final inner) => FColor(tag, apply(inner)),
    FAccent(:final inner) => apply(inner),
    _ => n,
  };

  FNode _group(String open, FNode inner) => FGroup(open, apply(inner));

  FNode _paren(FNode sub, FNode original) => sub is FRow && original is! FGroup ? FGroup('(', sub) : sub;

  FNode _sym(FSym s) {
    var v = lookup(s.key);
    if (v == null) {
      if (s.key == 'π') return s;
      v = constantSymbols[s.key];
      if (v == null) return s;
    }
    if (isAngle?.call(s.key) ?? false) {
      final d = v * 180 / math.pi;
      if (!exactShown(d, sig)) rounded = true;
      final n = FormulaParser.parse('${fmtTex(d, sig)}\\t{°}');
      return d < 0 ? FGroup('(', n) : n;
    }
    if (!exactShown(v, sig)) rounded = true;
    final n = FormulaParser.parse(fmtTex(v, sig));
    return v < 0 ? FGroup('(', n) : n;
  }

  static FNode _strip(FNode n) => n is FColor ? _strip(n.inner) : n;

  static bool _startsNumeric(FNode n) {
    n = _strip(n);
    return switch (n) {
      FNum() => true,
      FRow(:final items) => items.isNotEmpty && _startsNumeric(items.first),
      FPow(:final base) => _startsNumeric(base),
      FFrac() => true,
      _ => false,
    };
  }

  static bool _endsFactor(FNode n) {
    n = _strip(n);
    return n is! FOp && n is! FFunc && !(n is FPow && n.base is FFunc);
  }

  FNode _row(List<FNode> items) {
    final out = <FNode>[];
    var changedPrev = false;
    for (final it in items) {
      final a = apply(it);
      final changed = !identical(a, it) && _strip(it) is! FGroup;
      if (out.isNotEmpty && _endsFactor(out.last) && _endsFactor(a) && _strip(a) is! FText) {
        final numeric = _startsNumeric(a) || (changed || changedPrev);
        if (numeric) out.add(const FOp('·'));
      } else if (_strip(a) is FFunc && out.isNotEmpty && _endsFactor(out.last)) {
        out.add(const FOp('·'));
      }
      out.add(a);
      changedPrev = changed || _strip(it) is FNum || _strip(it) is FGroup;
    }
    return FRow(out);
  }
}
