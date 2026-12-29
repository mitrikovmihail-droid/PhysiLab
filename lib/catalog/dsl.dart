import 'dart:math' as math;

import '../electronics/parts.dart';
import 'entry.dart';

export 'dart:math' show pi, sin, cos, tan, sqrt, pow, exp, log, atan2, atan, asin, acos;

export '../core/constants.dart' show K;
export '../core/format.dart';

export 'dart:ui' show Offset, Rect, Color, Path;

export '../core/numerics.dart';
export '../core/step.dart';
export '../core/tx.dart';
export '../visualizations/pen.dart';
export '../visualizations/palette.dart';
export 'entry.dart';

/// Кратки конструктори за описанията в каталога.
PSpec p(
  String key,
  String bg,
  String en,
  String unit,
  double def,
  double min,
  double max, {
  double scale = 1,
  bool log = false,
  bool integer = false,
}) => PSpec(key, Tx(bg, en), unit, def, min, max, scale: scale, log: log, integer: integer);

/// Ъгъл: в интерфейса – градуси, в модела – радиани.
PSpec ang(String key, String bg, String en, double def, double min, double max) => PSpec(key, Tx(bg, en), '°', def, min, max, scale: math.pi / 180);

Out o(String key, String bg, String en, String unit, double Function(Vals v) f, {bool show = true}) => Out(key, Tx(bg, en), unit, f, show: show);

/// Стъпка с автоматично заместване и проверка.
CalcStep st(String bg, String en, String f, [String? nbg, String? nen, double tol = 1e-6]) =>
    CalcStep(Tx(bg, en), formula: f, note: nbg == null ? null : Tx(nbg, nen!), tol: tol);

/// Общ закон или извод без числово заместване.
CalcStep law(String bg, String en, String? f, [String? nbg, String? nen]) =>
    CalcStep(Tx(bg, en), formula: f, lawOnly: true, note: nbg == null ? null : Tx(nbg, nen!));

/// Избор на текст според активния език (за надписи в сцените).
String tr(String bg, String en) => Lang.bg ? bg : en;

double sq(double x) => x * x;

/// Подава се на сцени, които се повтарят: време в рамките на цикъл T.
double cyc(double t, double period) => t % period;

/// Минимум и максимум, които винаги връщат double (без смесване int/double).
double min(num a, num b) => math.min(a.toDouble(), b.toDouble());
double max(num a, num b) => math.max(a.toDouble(), b.toDouble());

/// Отстранява числения шум около нулата при показване.
double z0(double x, [double eps = 1e-9]) => x.abs() < eps ? 0 : x;
