import 'dart:math' as math;

import '../catalog/entry.dart';
import '../catalog/registry.dart';
import '../core/constants.dart';
import '../core/format.dart';
import '../core/formula_ast.dart';
import '../core/units.dart';
import 'extra.dart';
import 'solver.dart';
import 'units.dart';

/// Величина от формула. Стойностите в модела са в [unit] (SI; ъгли – в rad).
class CalcQuantity {
  CalcQuantity(this.symbol, this.name, this.unit, this.value, {this.spec, this.physicalMin, this.physicalMax});
  final FSym symbol;
  String get key => symbol.key;
  final Tx name;
  final String unit;

  /// Начална стойност – от работната точка на модела.
  final double value;
  final PSpec? spec;

  /// Физически граници, специфични за дадения модел, в единиците му.
  final double? physicalMin, physicalMax;

  bool get angle => unit == '°';
  bool get integer => spec?.integer ?? false;
  late final units = () {
    final l = unitsFor(unit, difference: symbol.base != 'T' && symbol.base != 't', dimensionless: _ratio);
    // Мащабът на модела може да е извън общите единици (маса на Земята …).
    final p = spec;
    if (p == null) return l;
    // Мащабът на плъзгача е авторитетен за числата, въвеждани със
    // същата единица. Не допускаме неизвестна представка с множител 1.
    if (l.any((u) => u.symbol == p.unit)) {
      return [for (final u in l) u.symbol == p.unit ? Unit(u.symbol, u.name, p.scale, u.offset) : u];
    }
    return [...l, Unit(p.unit, const Tx('единица', 'unit'), p.scale)];
  }();
  bool get _ratio => unit.isEmpty && spec != null && spec!.max * spec!.scale <= 1 && spec!.min >= 0;

  /// Показваната по подразбиране единица.
  late final Unit unit0 = units.firstWhere((u) => u.symbol == (spec?.unit ?? unit), orElse: () => _comfortable(value));

  /// Единица, при която стойността е удобна за четене.
  Unit unitFor(double v) => spec?.unit != null || angle ? unit0 : _comfortable(v);

  Unit _comfortable(double v) {
    final list = units.where((u) => u.offset == 0 && _prefixes.hasMatch(u.symbol) && u.symbol.endsWith(unit)).toList();
    if (v == 0 || !v.isFinite || list.length < 2 || angle) return units.first;
    final ok = list.where((u) => (v / u.factor).abs() >= 1 - 1e-9 && (v / u.factor).abs() < 1000);
    return ok.isEmpty ? units.first : ok.reduce((a, b) => a.factor > b.factor ? a : b);
  }

  static final _prefixes = RegExp(r'^[fpnµmkMGT]?');

  /// Физическа област. Обхватът на плъзгача не е ограничение на закона.
  bool inside(double v) {
    if (!v.isFinite) return false;
    if (physicalMin != null && v < physicalMin! || physicalMax != null && v > physicalMax!) return false;
    if (unit == 'K' && symbol.base == 'T' && v < 0) return false;
    if (unit == '°C' && v < -273.15) return false;
    final s = spec;
    if (s == null) return true;
    if (s.min >= 0 && v < 0) return false;
    if (_ratio && s.max * s.scale == 1 && v > 1 + 1e-12) return false;
    if (s.unit == '%' && s.min >= 0 && s.max <= 100 && v > 100 * s.scale + 1e-9) return false;
    return true;
  }

  /// Дали моделът може да се нарисува с тази стойност.
  bool drawable(double v) {
    if (!v.isFinite) return false;
    final s = spec;
    if (s == null) return true;
    final lo = s.min * s.scale, hi = s.max * s.scale;
    return v >= lo - lo.abs() * 1e-9 - 1e-300 && v <= hi + hi.abs() * 1e-9 + 1e-300;
  }
}

/// Изчислима формула, извлечена от модел в каталога.
class FormulaSpec {
  FormulaSpec._(this.id, this.entry, this.demo, this.demoIndex, this.step, this.result, this.rhs, this.quantities);

  final String id;
  final Entry entry;
  final SceneDemo demo;

  /// Индекс на демонстрацията в записа; −1 – само изчислителен модел.
  final int demoIndex;
  final CalcStep step;
  final CalcQuantity result;
  final FNode rhs;

  /// Резултатът и останалите величини в реда на формулата.
  final List<CalcQuantity> quantities;
  Cat get category => entry.cat;
  String get formula => step.formula!;
  late final solver = FormulaSolver(result.symbol, rhs);
  CalcQuantity quantity(String key) => quantities.firstWhere((q) => q.key == key);

  static final List<FormulaSpec> all = _build();
  static final Map<String, FormulaSpec> byId = {for (final s in all) s.id: s};
  static final Map<String, List<FormulaSpec>> byEntry = () {
    final m = <String, List<FormulaSpec>>{};
    for (final s in all) {
      (m[s.entry.id] ??= []).add(s);
    }
    return m;
  }();
  static List<FormulaSpec> of(String entryId) => byEntry[entryId] ?? const [];

  static List<FormulaSpec> _build() {
    final out = <FormulaSpec>[];
    for (final e in Registry.all) {
      final seen = <String>{};
      final models = [
        for (final (i, d) in e.demos.indexed)
          if (d is SceneDemo) (i, d),
        for (final d in calculatorModels[e.id] ?? const <SceneDemo>[]) (-1, d),
      ];
      for (final (i, d) in models) {
        final v = d.compute(const {});
        final names = <String, (Tx, PSpec?)>{for (final p in d.params) p.key: (p.name, p), for (final o in d.outs) o.key: (o.name, null)};
        final units = d.units;
        for (final s in d.resolved(v)) {
          final key = s.resultKey;
          if (key == null || !names.containsKey(key) || !seen.add(s.formula!)) continue;
          final rhs = splitEquation(FormulaParser.parse(s.formula!))!.$2;
          final symbols = <String, FSym>{};
          _collect(FormulaParser.parse(s.formula!), symbols);
          final keys = FormulaSolver.symbols(rhs);
          if (keys.contains(key)) continue;
          final inputs = keys.where((k) => s.vars.containsKey(k) || !constantSymbols.containsKey(k)).toList();
          // Без описание на величина няма надежден калкулатор.
          if (inputs.isEmpty || inputs.any((k) => !names.containsKey(k) || v.map[k] == null || s.vars[k] != v.map[k])) continue;
          if (inputs.length == 1 && FormulaSolver.count(rhs, inputs.single) > 1 && _constant(rhs, inputs.single)) continue;
          if (s.vars[key] != v.map[key] || !v.map[key]!.isFinite) continue;
          CalcQuantity q(String k) {
            // Ъглите на падане и пречупване се мерят от нормалата в
            // съответната полуплоскост, а не като произволен периодичен ъгъл.
            final fresnel = const {'op.fresneleq', 'op.fresnellens'}.contains(e.id) && const {'α', 'β', 'α_B'}.contains(k);
            return CalcQuantity(
              symbols[k]!,
              names[k]!.$1,
              k == key && s.unit.isNotEmpty ? s.unit : units[k]!,
              v.map[k]!,
              spec: names[k]!.$2,
              physicalMin: fresnel ? 0 : null,
              physicalMax: fresnel ? math.pi / 2 : null,
            );
          }

          final r = q(key);
          var id = '${e.id}/$key';
          for (var n = 2; out.any((x) => x.id == id); n++) {
            id = '${e.id}/$key~$n';
          }
          out.add(FormulaSpec._(id, e, d, i, s, r, rhs, [r, for (final k in inputs) q(k)]));
        }
      }
    }
    return List.unmodifiable(out);
  }

  /// Тъждество като „D = a − a“ не е изчисление.
  static bool _constant(FNode rhs, String key) {
    final y = [
      for (final x in const [.7, 1.3, 2.9]) FormulaEvaluator((_) => x).eval(rhs),
    ];
    return y.every((e) => e == y.first);
  }

  static void _collect(FNode n, Map<String, FSym> m) {
    switch (n) {
      case FSym(:final key):
        m[key] ??= n;
      case FRow(:final items):
        for (final e in items) {
          _collect(e, m);
        }
      case FFrac(:final num, :final den):
        _collect(num, m);
        _collect(den, m);
      case FSqrt(:final arg):
        _collect(arg, m);
      case FPow(:final base, :final exp):
        _collect(base, m);
        _collect(exp, m);
      case FGroup(:final inner) || FColor(:final inner) || FAccent(:final inner):
        _collect(inner, m);
      case FExp(:final arg):
        _collect(arg, m);
      default:
    }
  }

  /// Решение спрямо [unknown] при известни стойности [known] в единиците на модела.
  Solution solve(String unknown, Map<String, double> known) {
    final u = quantity(unknown);
    for (final q in quantities) {
      if (q.key == unknown) continue;
      final v = known[q.key];
      if (v == null) return Solution.error(this, unknown, known, CalcError.missing, q);
      if (!q.inside(v)) return Solution.error(this, unknown, known, CalcError.range, q);
      if (q.integer && v != v.roundToDouble()) return Solution.error(this, unknown, known, CalcError.integer, q);
    }
    // Наситените min-функции задават интервал, не списък от изолирани корени.
    Solution interval(String bounds) => Solution.interval(this, unknown, known, u, bounds);
    if (id == 'mc.plc/p' && unknown != 'p' && known['p'] == 1) {
      if (unknown == 't_p' && known['T_s']! > 0) return interval('t_p ≥ T_s');
      if (unknown == 'T_s' && known['t_p']! > 0) return interval('0 < T_s ≤ t_p');
    }
    if (id == 'mc.plc/p' && known['T_s'] == 0) return Solution.error(this, unknown, known, CalcError.range, quantity('T_s'));
    if (id == 'em.vecpot/k' && unknown != 'k') {
      final other = unknown == 'r' ? 'R' : 'r';
      final limit = known[other]!;
      if ((known['k']! - limit).abs() <= limit.abs() * 4e-16) return interval('$unknown ≥ $other');
    }
    if (id == 'an.dualslope/k' && unknown != 'k' && known['k'] == 0) {
      final frequencyOrTime = known[unknown == 'T_1' ? 'f_n' : 'T_1']!;
      if (frequencyOrTime <= 0) return Solution.error(this, unknown, known, CalcError.none, u);
      final samples = [for (var n = 1; n <= 6; n++) Root(n / frequencyOrTime)];
      final finite = samples.where((r) => u.inside(r.value)).toList();
      if (finite.isEmpty) return Solution.error(this, unknown, known, CalcError.none, u);
      return Solution(this, unknown, known, finite);
    }
    final s = u.spec;
    final w = u.value.abs() > 0 ? u.value.abs() * 100 : 1.0;
    final lo = u.physicalMin ?? (s == null ? -w : s.min * s.scale), hi = u.physicalMax ?? (s == null ? w : s.max * s.scale);
    final domain = demo.domains[result.key];
    bool allowed(double v) {
      if (!u.inside(v) || u.angle && s != null && !(v >= lo - 1e-9 && v <= hi + 1e-9)) return false;
      if (domain == null) return true;
      final x = Vals({...known, unknown: v});
      return domain.valid(x, x[result.key]);
    }

    const doubleEpsilon = 2.220446049250313e-16;
    // Пренасяме двете решения на sin в допустимия интервал след цели периоди.
    if (id == 'ps.acsource/u' && const {'φ', 'f', 't'}.contains(unknown) && known['U']! > 0) {
      final amplitude = math.sqrt2 * known['U']!;
      final ratio = known['u']! / amplitude;
      final rate = unknown == 'φ' ? 1.0 : 2 * math.pi * known[unknown == 't' ? 'f' : 't']!;
      final shift = unknown == 'φ' ? 2 * math.pi * known['f']! * known['t']! : known['φ']!;
      if (ratio.abs() <= 1 && rate > 0) {
        final principal = math.asin(ratio);
        final phases = <Root>[];
        for (final phase in [principal, math.pi - principal]) {
          final cycle = 2 * math.pi;
          final x = unknown == 'φ' ? (phase - shift + math.pi) % cycle - math.pi : (phase - shift) % cycle / rate;
          final check = FormulaEvaluator((k) => k == unknown ? x : known[k]).eval(rhs);
          // Умножението и редукцията на фазата губят знаци след много
          // периоди. |du/dφ| ≤ U_m, включително при точно нулево u.
          final phaseRoundoff = 16 * doubleEpsilon * (shift.abs() + (rate * x).abs() + cycle);
          final voltageRoundoff = amplitude * (phaseRoundoff + 8 * doubleEpsilon);
          if (allowed(x) && phaseRoundoff < 1e-3 && (check - known['u']!).abs() <= voltageRoundoff && phases.every((r) => r.value != x)) {
            phases.add(Root(x));
          }
        }
        if (phases.isNotEmpty) return Solution(this, unknown, known, phases);
      }
    }
    // Тънък слой: близо до гасене cos δ е почти ±1; решаваме за
    // квадрата на синуса/косинуса от полуфазата, без загуба при изваждане.
    if (id == 'op.thinfilm/R' && unknown == 'δ') {
      final a = known['r_1']!, b = known['r_2']!, reflectance = known['R']!, ab = a * b;
      if (a.abs() < 1 && b.abs() < 1 && reflectance >= 0 && reflectance < 1 && ab != 0) {
        final sameSign = ab > 0;
        final minNum = math.pow(sameSign ? a - b : a + b, 2).toDouble();
        final minDen = math.pow(sameSign ? 1 - ab : 1 + ab, 2).toDouble();
        final numerator = reflectance * minDen - minNum, divisor = 4 * ab.abs() * (1 - reflectance);
        final y = numerator / divisor;
        final yRoundoff = 16 * doubleEpsilon * (reflectance * minDen + minNum + numerator.abs()) / divisor;
        if (y >= -yRoundoff && y <= 1 + yRoundoff) {
          final halfAngle = math.asin(math.sqrt(y.clamp(0.0, 1.0)));
          final phase = sameSign ? math.pi - 2 * halfAngle : 2 * halfAngle;
          final candidates = [phase, if (phase > 0 && phase < math.pi) 2 * math.pi - phase];
          final verified = <Root>[];
          for (final x in candidates) {
            final back = FormulaEvaluator((k) => k == unknown ? x : known[k]).eval(rhs);
            final c = math.cos(x / 2), sn = math.sin(x / 2);
            final denominator = math.pow((1 + ab) * c, 2) + math.pow((1 - ab) * sn, 2);
            final phaseRoundoff = 16 * doubleEpsilon * (2 * math.pi + x.abs());
            // Производната на отношението и оценка на загубата при
            // представянето на фазата, включително при екстремум.
            final slope = 2 * ab.abs() * (math.sin(x).abs() + phaseRoundoff) * (1 + back.abs()) / denominator;
            final residualBound = 32 * doubleEpsilon * (reflectance.abs() + back.abs()) + slope * phaseRoundoff;
            if (allowed(x) && (back - reflectance).abs() <= residualBound) verified.add(Root(x));
          }
          if (verified.isNotEmpty) return Solution(this, unknown, known, verified);
        }
      }
    }
    // Не губим нулата при изваждане на почти равни квадрати.
    if ((id == 'tc.spectrum/U_ef' && unknown.startsWith('A_') || id == 'ln.standing/Γ' && unknown == 'X') && allowed(0)) {
      final value = FormulaEvaluator((k) => k == unknown ? 0.0 : known[k]).eval(rhs);
      if (value == known[result.key]) return Solution(this, unknown, known, const [Root(0)]);
    }
    List<Root> roots;
    try {
      roots = solver.solve(unknown, known, lo: lo, hi: hi, inside: allowed);
      if (domain != null) {
        final allowedRoots = roots.where((r) => allowed(r.value)).toList();
        if (allowedRoots.isEmpty && roots.isNotEmpty) return Solution.error(this, unknown, known, CalcError.domain, u);
        roots = allowedRoots;
      }
    } on FormulaError {
      roots = const [];
    }
    if (id == 'qu.bornoppenheimer/E_n' && unknown == 'n') {
      // Свързаните нива на Морз са целочислени и са преди върха на параболата.
      final limit = 2 * known['D']! / (K.hbar * known['ω']!);
      roots = [
        for (final r in roots)
          if (r.value >= 0 && (r.value - r.value.round()).abs() < 1e-9 && r.value.round() + .5 < limit) Root(r.value.roundToDouble()),
      ];
    }
    if (entry.id == 'em.laplace' && unknown == 'q' && result.key.startsWith('φ_')) {
      final order = int.parse(result.key.substring(2));
      final positions = <double>[];
      for (final root in roots) {
        for (var i = -order; i <= order; i++) {
          for (final x in [root.value + 2 * i / order, (1 + 2 * i) / order - root.value]) {
            if (x >= 0 && x <= 1 && positions.every((v) => (v - x).abs() > 1e-10)) positions.add(x);
          }
        }
      }
      positions.sort();
      roots = [for (final x in positions) Root(x)];
    }
    if (roots.isEmpty) {
      // 0 = 0·x: всяка стойност удовлетворява равенството.
      final free = unknown != result.key && _anyValue(unknown, known, u);
      final bare = unknown == result.key;
      return Solution.error(this, unknown, known, free ? CalcError.indeterminate : (bare ? CalcError.infinite : CalcError.none), u);
    }
    if (unknown != result.key && _anyValue(unknown, known, u)) {
      return Solution.error(this, unknown, known, CalcError.indeterminate, u);
    }
    return Solution(this, unknown, known, roots);
  }

  bool _anyValue(String unknown, Map<String, double> known, CalcQuantity u) {
    final lhs = known[result.key];
    if (lhs == null) return false;
    var hits = 0;
    for (final k in const [.37, 1.9, 7.3]) {
      final x = (u.value == 0 ? 1.0 : u.value.abs()) * k;
      double y;
      try {
        y = FormulaEvaluator((s) => s == unknown ? x : known[s]).eval(rhs);
      } on FormulaError {
        return false;
      }
      if ((y - lhs).abs() <= 1e-12 * math.max(y.abs(), lhs.abs())) hits++;
    }
    return hits == 3;
  }
}

enum CalcError { missing, range, integer, infinite, none, indeterminate, domain }

class Solution {
  Solution(this.spec, this.unknown, this.known, this.roots) : error = null, about = null, bounds = null;
  Solution.error(this.spec, this.unknown, this.known, CalcError this.error, this.about) : roots = const [], bounds = null;
  Solution.interval(this.spec, this.unknown, this.known, this.about, this.bounds) : error = CalcError.indeterminate, roots = const [];
  final String? bounds;
  final FormulaSpec spec;
  final String unknown;
  final Map<String, double> known;
  final List<Root> roots;
  final CalcError? error;
  final CalcQuantity? about;
  bool get ok => error == null;

  /// Всички стойности при избрания корен.
  Map<String, double> values([int root = 0]) => {...known, unknown: roots[root].value};

  String get message {
    final n = about!.name.s;
    final bg = Lang.bg;
    if (bounds != null) return bg ? 'Интервал от решения: $bounds.' : 'Solution interval: $bounds.';
    return switch (error!) {
      CalcError.missing => bg ? 'Въведете стойност: $n.' : 'Enter a value: $n.',
      CalcError.range => bg ? 'Недопустима стойност: $n.' : 'Value outside the physical range: $n.',
      CalcError.domain => spec.demo.domains[spec.result.key]!.reason.s,
      CalcError.integer => bg ? 'Нужно е цяло число: $n.' : 'A whole number is required: $n.',
      CalcError.infinite =>
        bg
            ? 'Няма крайна стойност при тези данни (деление на нула или извън областта на модела).'
            : 'No finite value for these data (division by zero or outside the model domain).',
      CalcError.none => bg ? 'Няма физически допустимо решение при тези данни.' : 'No physically valid solution for these data.',
      CalcError.indeterminate =>
        bg
            ? 'Данните не определят еднозначно величината: $n. Всяка стойност удовлетворява формулата.'
            : 'The data do not determine: $n. Any value satisfies the formula.',
    };
  }

  /// Свързани величини от същия модел, които следват от вече известните.
  List<(CalcQuantity, double)> related([int root = 0]) {
    if (!ok) return const [];
    final v = values(root);
    final out = <(CalcQuantity, double)>[];
    final rest = [
      for (final s in FormulaSpec.of(spec.entry.id))
        if (s.demo == spec.demo && !v.containsKey(s.result.key)) s,
    ];
    for (var again = true; again;) {
      again = false;
      for (final s in rest) {
        if (v.containsKey(s.result.key) ||
            !FormulaSolver.symbols(s.rhs).every((k) => v.containsKey(k) || constantSymbols.containsKey(k) && s.quantities.every((q) => q.key != k))) {
          continue;
        }
        final x = FormulaEvaluator((k) => v[k]).eval(s.rhs);
        final domain = s.demo.domains[s.result.key];
        if (!x.isFinite || domain != null && !domain.valid(Vals({...v, s.result.key: x}), x)) continue;
        v[s.result.key] = x;
        out.add((s.result, x));
        again = true;
      }
    }
    return out;
  }

  /// Параметрите на сцената, ако тя може да покаже точно това състояние.
  Map<String, double>? sceneParams([int root = 0]) {
    if (!ok || spec.demoIndex < 0) return null;
    final v = values(root), p = <String, double>{};
    for (final q in spec.quantities) {
      if (q.spec == null) continue;
      if (!q.drawable(v[q.key]!) || q.integer && v[q.key]! != v[q.key]!.roundToDouble()) return null;
      p[q.key] = v[q.key]!;
    }
    final Vals m;
    try {
      m = spec.demo.compute(p);
    } catch (_) {
      return null;
    }
    for (final q in spec.quantities) {
      final a = m.map[q.key]!, b = v[q.key]!;
      if (!a.isFinite || (a - b).abs() > 1e-6 * math.max(a.abs(), b.abs()) + 1e-300) return null;
    }
    return p;
  }
}

/// Показване на резултатите: брой десетични знаци и научен запис.
class CalcFormat {
  const CalcFormat({this.decimals, this.scientific = false});

  /// null – до шест значещи цифри.
  final int? decimals;
  final bool scientific;

  /// Мантиса и порядък, както се показват.
  (String, int) parts(double v) {
    String trim(String s) => decimals != null || !s.contains('.') ? s : s.replaceFirst(RegExp(r'\.?0+$'), '');
    if (v == 0) return (0.0.toStringAsFixed(decimals ?? 0), 0);
    final d = decimals ?? 5;
    final a = v.abs();
    final plain = !scientific && (decimals == null ? a >= 1e-4 && a < 1e7 : a < 1e9 && double.parse(a.toStringAsFixed(d)) != 0);
    if (plain) {
      final s = decimals != null ? v.toStringAsFixed(d) : trim(v.toStringAsFixed(math.max(0, 5 - (math.log(a) / math.ln10).floor()).clamp(0, 12)));
      return (s, 0);
    }
    final m = v.toStringAsExponential(d).split('e');
    return (trim(m.first), int.parse(m.last));
  }

  String text(double v) {
    if (!v.isFinite) return fmt(v);
    final (m, e) = parts(v);
    final s = localDecimal(m).replaceFirst('-', '−');
    return e == 0 ? s : '$s·10${superscript(e)}';
  }

  String tex(double v) {
    final (m, e) = parts(v);
    return e == 0 ? m : '$m·10^{$e}';
  }

  double shown(double v) {
    final (m, e) = parts(v);
    return double.parse('${m}e$e');
  }

  bool exact(double v) => (shown(v) - v).abs() <= 1e-10 * v.abs();
}

/// Ред от решението: пояснение и формула.
class SolutionLine {
  const SolutionLine(this.title, this.node, this.plain);
  final Tx title;
  final FNode node;

  /// Обикновен текст за копиране и таблица.
  final String plain;
}

double toUnit(double v, Unit u) => (v - u.offset) / u.factor;
double fromUnit(double v, Unit u) => v * u.factor + u.offset;

/// Обикновен текст на формула за копиране.
String plainFormula(FNode n) => switch (n) {
  FRow(:final items) => [
    for (final (i, e) in items.indexed)
      e is FOp && '=≈+-±'.contains(e.op) && i > 0
          ? ' ${e.op == '-' ? '−' : e.op} '
          : e is FFunc
          ? '${i > 0 && items[i - 1] is! FOp ? '·' : ''}${e.name} '
          : '${i > 0 && _joins(items[i - 1]) && _joins(e) ? '·' : ''}${plainFormula(e)}',
  ].join(),
  FSym(:final base, :final sub) => sub is FText ? '$base${sub.text.length > 1 ? '_${sub.text}' : '_${sub.text}'}' : base,
  FNum(:final text) => localDecimal(text),
  FOp(:final op) => op == '-' ? '−' : op,
  FText(:final text) => text,
  FFunc(:final name) => name,
  FFrac(:final num, :final den) => '${_par(num)}/${_par(den)}',
  FSqrt(:final arg, :final index) => index == null ? '√(${plainFormula(arg)})' : 'root${plainFormula(index)}(${plainFormula(arg)})',
  FPow(:final base, :final exp) => '${plainFormula(base)}^${_par(exp)}',
  FSub(:final base) => plainFormula(base),
  FGroup(:final open, :final inner) => open == '|' ? '|${plainFormula(inner)}|' : '(${plainFormula(inner)})',
  FExp(:final arg) => 'e^(${plainFormula(arg)})',
  FColor(:final inner) || FAccent(:final inner) => plainFormula(inner),
};
bool _joins(FNode n) => n is! FOp && n is! FFunc && n is! FText;
String _par(FNode n) => FormulaSolver.strip(n) is FRow ? '(${plainFormula(n)})' : plainFormula(n);

/// Решението стъпка по стъпка. [units] са избраните от потребителя единици.
List<SolutionLine> explain(Solution s, Map<String, Unit> units, CalcFormat f, {int root = 0}) {
  final spec = s.spec, u = spec.quantity(s.unknown), r = s.roots[root], v = s.values(root);
  final out = <SolutionLine>[];
  void add(Tx t, FNode n) => out.add(SolutionLine(t, n, plainFormula(n)));
  FNode eq(FNode a, FNode b, [bool exact = true]) => FRow([
    a,
    FOp(exact ? '=' : '≈'),
    ...(b is FRow ? b.items : [b]),
  ]);
  FNode number(double x, String unit) =>
      FRow([FormulaParser.parse(f.tex(x)), if (unit.isNotEmpty) FText(unit == '°' || unit == '%' ? unit : ' $unit')]);
  String si(CalcQuantity q) => q.angle ? 'rad' : q.unit;

  add(const Tx('Формула', 'Formula'), eq(spec.result.symbol, spec.rhs));
  if (s.unknown != spec.result.key && r.formula != null) {
    add(Tx('Изразяваме ${plainFormula(u.symbol)}', 'Solve for ${plainFormula(u.symbol)}'), eq(u.symbol, r.formula!));
  }
  for (final q in spec.quantities) {
    final unit = units[q.key] ?? q.unit0;
    if (q.key == s.unknown || unit.symbol == si(q)) continue;
    final a = toUnit(v[q.key]!, unit);
    add(
      const Tx('Единици на модела', 'Model units'),
      FRow([
        q.symbol,
        FOp(f.exact(a) ? '=' : '≈'),
        ...(number(a, unit.symbol) as FRow).items,
        FOp(f.exact(v[q.key]!) ? '=' : '≈'),
        ...(number(v[q.key]!, si(q)) as FRow).items,
      ]),
    );
  }
  FNode put(FNode n) => _Substitute((k) => k == s.unknown && r.formula == null ? null : v[k], f).apply(n);
  if (r.formula != null) {
    add(const Tx('Заместване', 'Substitution'), eq(u.symbol, put(r.formula!)));
  } else {
    add(const Tx('Заместване', 'Substitution'), eq(put(spec.result.symbol), put(spec.rhs)));
    add(
      const Tx('Числено решение (с проверка чрез заместване)', 'Numerical root (verified by substitution)'),
      eq(u.symbol, number(r.value, si(u)), f.exact(r.value)),
    );
  }
  final unit = units[u.key] ?? u.unit0;
  if (r.formula != null && unit.symbol != si(u)) {
    add(const Tx('Изчисление', 'Calculation'), eq(u.symbol, number(r.value, si(u)), f.exact(r.value)));
  }
  final x = toUnit(r.value, unit);
  add(const Tx('Отговор', 'Answer'), eq(u.symbol, number(x, unit.symbol), f.exact(x)));
  return out;
}

/// Заместване с формата на калкулатора (вместо фиксиран брой цифри).
class _Substitute extends FormulaSubstitution {
  _Substitute(super.lookup, this.f);
  final CalcFormat f;
  @override
  FNode apply(FNode n) {
    if (n is! FSym) return super.apply(n);
    final v = lookup(n.key) ?? (n.key == 'π' ? null : constantSymbols[n.key]);
    if (v == null) return n;
    final x = FormulaParser.parse(f.tex(v));
    return v < 0 || (f.parts(v).$2 != 0) ? FGroup('(', x) : x;
  }
}
