import 'dart:math' as math;
import 'dart:ui' show Offset, Color;

import '../core/numerics.dart' as num_;
import '../electronics/parts.dart';
import '../visualizations/palette.dart';
import 'entry.dart';

export 'dart:math' show ln10, pi, sin, cos, tan, sqrt, pow, exp, log, atan2, atan, asin, acos;

export '../core/constants.dart' show K;
export '../core/format.dart';

export 'dart:ui' show Offset, Rect, Size, Color, Path, Paint, PaintingStyle;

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

final _memo = <String, (List<double>, Object?)>{};

/// Запомня тежка подготовка (силови линии, решетки) за текущите параметри.
T memo<T>(String id, List<double> key, T Function() f) {
  final m = _memo[id];
  if (m != null && m.$1.length == key.length) {
    var same = true;
    for (var i = 0; i < key.length; i++) {
      if (m.$1[i] != key[i]) same = false;
    }
    if (same) return m.$2 as T;
  }
  final v = f();
  _memo[id] = (key, v);
  return v;
}

/// Синусоидална крива между две точки – за вълни и сигнали.
List<Offset> wave(double x0, double x1, double y, double amp, double k, double phase, [int n = 160]) => [
  for (var i = 0; i <= n; i++)
    () {
      final x = x0 + (x1 - x0) * i / n;
      return Offset(x, y - amp * math.sin(k * (x - x0) - phase));
    }(),
];

/// Псевдослучайни, но повторяеми числа за частици.
double rnd(int i, [int salt = 0]) {
  final x = math.sin(i * 127.1 + salt * 311.7 + 11.3) * 43758.5453;
  return x - x.floorToDouble();
}

/// Логаритмична нормировка 0…1 за вектори с огромен обхват.
double clampLog(double x, double lo, double hi) => num_.clamp01(math.log(max(x, lo) / lo) / math.log(hi / lo));

/// Цвят за знакопроменливо поле −1…1.
Color signed(double v, [Color pos = C.teal, Color neg = C.blue]) => (v > 0 ? pos : neg).withValues(alpha: math.min(.9, v.abs() * .8));
