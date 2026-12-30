import 'dart:math' as math;

import 'constants.dart';
import 'formula_ast.dart';
import 'tx.dart';

/// Величина, показвана с символ, име, единица и стойност (SI).
class Quantity {
  const Quantity(this.key, this.name, this.unit, this.value);
  final String key;
  final Tx name;
  final String unit;
  final double value;
}

/// Една стъпка от математическото обяснение.
///
/// [formula] е във вида „ляво = дясно“. Числовият ред и резултатът се
/// получават автоматично от [vars] – същите стойности, от които се рисува
/// симулацията. Автоматичен тест изчислява дясната страна и я сравнява с
/// лявата, така че формула и резултат не могат да се разминат.
class CalcStep {
  const CalcStep(
    this.title, {
    this.formula,
    this.vars = const {},
    this.unit = '',
    this.note,
    this.focus = const {},
    this.at,
    this.lawOnly = false,
    this.angles = const {},
    this.tol = 1e-6,
  });

  final Tx title;
  final String? formula;
  final Map<String, double> vars;
  final String unit;
  final Tx? note;

  /// Компоненти (id), които се осветяват заедно със стъпката.
  final Set<String> focus;

  /// Момент на поява спрямо началото на демонстрацията (s); null – по ред.
  final double? at;

  /// Само обща формулировка – без числово заместване.
  final bool lawOnly;

  /// Символи, показвани в градуси (стойността е в радиани).
  final Set<String> angles;

  /// Допустимо относително отклонение при автоматичната проверка.
  final double tol;

  /// Ключът на лявата страна.
  String? get resultKey {
    if (formula == null || lawOnly) return null;
    final eq = splitEquation(FormulaParser.parse(formula!));
    if (eq == null) return null;
    var l = eq.$1;
    while (l is FColor) {
      l = l.inner;
    }
    return l is FSym ? l.key : null;
  }

  double? get result => resultKey == null ? null : vars[resultKey];

  /// Стойност на дясната страна по самата формула.
  double evaluate() {
    final eq = splitEquation(FormulaParser.parse(formula!))!;
    return FormulaEvaluator((k) => vars[k]).eval(eq.$2);
  }

  /// Проверка формула ↔ резултат; null – стъпката няма числова част.
  double? get mismatch {
    final r = result;
    if (r == null) return null;
    final e = evaluate();
    if (!r.isFinite || !e.isFinite) return r == e ? 0 : double.infinity;
    final scale = math.max(r.abs(), 1e-300);
    return (e - r).abs() / scale;
  }

  double? valueOf(String key) => vars[key] ?? constantSymbols[key];

  CalcStep withTime(double t) =>
      CalcStep(title, formula: formula, vars: vars, unit: unit, note: note, focus: focus, at: t, lawOnly: lawOnly, angles: angles, tol: tol);
}
