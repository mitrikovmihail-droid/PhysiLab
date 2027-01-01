import 'dart:math' as math;

import '../calculator/units.dart';
import '../core/units.dart';
import '../core/formula_ast.dart';
import 'dsl.dart';

/// Сбит запис на изчислима сцена. Формулата е текст и е единственият
/// източник: от нея се смятат величината, стъпката и калкулаторът.
///
/// [params]: редове „ключ|име|name|единица|стойност|мин|макс[|log|int]“.
/// [body]: редове „ключ|име|name|единица|израз[|бележка|note]“ или
/// „#заглавие|title|закон[|бележка|note]“ – общ закон без числа.
/// [x], [y]: ос и величина за графиката; [draw] – рисунка над нея.
SceneDemo sc(
  String params,
  String body, {
  String? x,
  String? y,
  void Function(Pen s)? draw,
  String? title,
  double rate = 1,
  OdeModel? ode,
  bool is3d = false,
  Map<String, double Function(Vals v)> fn = const {},
  Map<String, DomainRule> domains = const {},
}) {
  final ps = [for (final l in _lines(params)) _param(l)];
  final outs = <Out>[], steps = <CalcStep>[];
  for (final l in _lines(body)) {
    final a = l.split('|');
    if (a[0].startsWith('#')) {
      steps.add(law(a[0].substring(1), a[1], a[2].isEmpty ? null : a[2], a.length > 3 ? a[3] : null, a.length > 4 ? a[4] : null));
      continue;
    }
    final sym = a[0], key = _key(sym);
    // „=“: стойността се смята числено от [fn]; формулата се описва с „#“ ред.
    if (a[4] == '=') {
      outs.add(o(key, a[1], a[2], _coherent(a[3]), fn[key]!));
      continue;
    }
    // „|“ в израза е модул и се записва като ¦.
    final expr = a[4].replaceAll('¦', '|'), node = FormulaParser.parse(expr);
    outs.add(o(key, a[1], a[2], _coherent(a[3]), (v) => FormulaEvaluator((k) => v.map[k]).eval(node)));
    steps.add(st(_cap(a[1]), _cap(a[2]), '$sym = $expr', a.length > 5 ? a[5] : null, a.length > 6 ? a[6] : null, 1e-9));
  }
  late final SceneDemo demo;
  final t = title?.split('|');
  return demo = SceneDemo(
    ps,
    outs,
    (_) => steps,
    (s) {
      if (x != null) {
        chart(s, demo, x, y!, draw == null ? const Rect.fromLTWH(62, 34, 306, 222) : const Rect.fromLTWH(62, 176, 306, 92));
      }
      if (draw == null) return;
      if (x == null) return draw(s);
      // Рисунката не навлиза в графиката под нея.
      s.canvas.save();
      s.canvas.clipRect(const Rect.fromLTWH(-200, -200, 800, 363));
      draw(s);
      s.canvas.restore();
    },
    title: t == null ? const Tx('Интерактивна симулация', 'Interactive simulation') : Tx(t[0], t[1]),
    rate: rate,
    ode: ode,
    is3d: is3d,
    domains: domains,
  );
}

Iterable<String> _lines(String s) => s.split('\n').map((l) => l.trim()).where((l) => l.isNotEmpty);
String _cap(String s) => s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);

/// „R_{12}“ и „\v{SNR}“ → ключът на символа.
String _key(String sym) => (FormulaParser.parse(sym) as FSym).key;

/// Стойностите в сцената са в SI. Непозната или несъгласувана единица
/// (mm/s, kJ/mol …) би дала резултат, сгрешен с множител – затова е грешка.
String _coherent(String unit) {
  const ok = {
    'm',
    'kg',
    's',
    'A',
    'K',
    'mol',
    'cd',
    'N',
    'Pa',
    'J',
    'W',
    'C',
    'V',
    'F',
    'Ω',
    'S',
    'Wb',
    'T',
    'H',
    'Hz',
    'Bq',
    'Gy',
    'Sv',
    'rad',
    'sr', //
    'J²', 'bit', 'lm', 'lx', '1', 'VA', 'var', 'Bd', 'Er',
  };
  const whole = {'', '°', '°C', '%', 'dB', 'dBm', 'dBi', 'dBV', 'mag', '″', 'dpt', 'bit/s/Hz', 'Np', 'dBW', 'dBi/K', 'phon', 'sone'};
  final parts = unit.replaceAll(RegExp('[⁰¹²³⁴⁵⁶⁷⁸⁹⁻½()]'), '').split(RegExp('[·/ ]'));
  if (!whole.contains(unit) && !parts.every(ok.contains)) throw ArgumentError('non-SI unit $unit');
  return unit;
}

/// Мащаби извън общите мерни единици.
const _special = {
  'M☉': 1.98841e30,
  'M⊕': 5.9722e24,
  'M_J': 1.89813e27,
  'R⊕': 6.371e6,
  'Mm': 1e6,
  'MK': 1e6,
  'fs': 1e-15,
  'cm³': 1e-6,
  '%': .01,
  '10⁻⁶': 1e-6,
  '10⁻³': 1e-3,
  '10⁻⁵ eV²': 2.566969967e-43,
};

const _prefix = {'f': 1e-15, 'p': 1e-12, 'n': 1e-9, 'µ': 1e-6, 'm': 1e-3, 'c': 1e-2, 'k': 1e3, 'M': 1e6, 'G': 1e9, 'T': 1e12};
const _super = '⁰¹²³⁴⁵⁶⁷⁸⁹';

/// „kV/m“ → („V/m“, 1000): единица и множител към SI.
(String, double) siOf(String unit) {
  final sp = _special[unit];
  if (sp != null) return (siUnitOf(unit) == unit ? '' : siUnitOf(unit), sp);
  if (unit == '°') return ('°', pi / 180);
  try {
    return (_coherent(unit), 1);
  } on ArgumentError {
    final si = siUnitOf(unit);
    for (final u in si == unit ? const <Unit>[] : unitsFor(si)) {
      if (u.symbol == unit) return (_coherent(si), u.factor);
    }
  }
  var k = 1.0, below = false;
  final out = StringBuffer();
  for (final m in RegExp('[/·()]|[^/·()]+').allMatches(unit)) {
    var a = m[0]!;
    if ('/·()'.contains(a)) {
      below = below || a == '/';
      out.write(a);
      continue;
    }
    final e = RegExp(r'^([^⁻⁰¹²³⁴⁵⁶⁷⁸⁹]+)(⁻?)([⁰¹²³⁴⁵⁶⁷⁸⁹]*)$').firstMatch(a)!;
    a = e[1]!;
    final n = (e[3]!.isEmpty ? 1 : int.parse(e[3]!.split('').map((c) => _super.indexOf(c)).join())) * (e[2]!.isEmpty ? 1 : -1) * (below ? -1 : 1);
    double f;
    if (a == 'L') {
      f = 1e-3;
      a = 'm³';
    } else if (const {'1', 'm', 'kg', 'mol', 'cd', 'Pa', 'T'}.contains(a)) {
      f = 1;
    } else if (a == 'g') {
      f = 1e-3;
      a = 'kg';
    } else {
      final si = siUnitOf(a), u = si == a ? null : unitsFor(si).where((u) => u.symbol == a).firstOrNull;
      if (u != null) {
        f = u.factor;
        a = si;
      } else if (_prefix[a[0]] != null && a.length > 1) {
        f = _prefix[a[0]]!;
        a = a.substring(1);
      } else {
        f = 1;
      }
    }
    k *= pow(f, n);
    out.write('$a${e[2]}${e[3]}');
  }
  siAliases[unit] = _coherent('$out');
  return ('$out', k);
}

PSpec _param(String l) {
  final a = l.split('|');
  double n(int i) => double.parse(a[i]);
  return PSpec(
    _key(a[0]),
    Tx(a[1], a[2]),
    a[3],
    n(4),
    n(5),
    n(6), //
    scale: siOf(a[3]).$2,
    log: a.contains('log'),
    integer: a.contains('int'),
  );
}

/// Графика на величина от модела спрямо негов параметър: самият модел се
/// смята в 320 точки, затова кривата и работната точка не могат да се разминат.
void chart(Pen s, SceneDemo d, String xk, String yk, Rect r, {Color c = C.teal, List<(String, Color)> more = const []}) {
  final px = d.params.firstWhere((p) => p.key == xk);
  final unit = d.units[yk]!;
  final base = {for (final p in d.params) p.key: s[p.key]};
  final x0 = px.min, x1 = px.max;
  final data = memo('${identityHashCode(d)}/$xk/$yk/${more.length}', [for (final p in d.params) p.key == xk ? 0 : base[p.key]!], () {
    final l = <(double, List<double>)>[];
    for (var i = 0; i <= 320; i++) {
      final x = px.integer ? null : x0 + (x1 - x0) * i / 320;
      if (px.integer && x0 + i > x1) break;
      final v = d.compute({...base, xk: (x ?? x0 + i) * px.scale});
      l.add((x ?? x0 + i, [v[yk], for (final m in more) v[m.$1]]));
    }
    return l;
  });
  final all = [
    for (final e in data)
      for (final y in e.$2)
        if (y.isFinite) y,
  ]..sort();
  if (all.isEmpty) return;
  // Полюсите не бива да смачкат останалата крива.
  var lo = all.first, hi = all.last;
  final a = all[(all.length * .06).floor()], b = all[(all.length * .94).floor()], w = b - a;
  if (w > 0 && hi > b + 6 * w) hi = b + w;
  if (w > 0 && lo < a - 6 * w) lo = a - w;
  final cur = s[yk];
  if (cur.isFinite) {
    lo = math.min(lo, cur);
    hi = math.max(hi, cur);
  }
  if (lo > 0 && lo < hi * .6) lo = 0;
  if (hi < 0 && hi > lo * .6) hi = 0;
  final pad = (hi - lo) == 0 ? math.max(hi.abs() * .2, 1e-30) : (hi - lo) * .08;
  if (lo != 0) lo -= pad;
  if (hi != 0) hi += pad;
  if (lo == hi) hi = lo + 1;
  // Мащаб на оста с подходяща представка.
  final list = unit == '°' ? unitsFor('°') : unitsFor(unit).where((u) => u.offset == 0 && u.symbol.endsWith(unit)).toList();
  final m = math.max(lo.abs(), hi.abs());
  var f = list.first.factor, name = unit == '°' ? '°' : unit;
  if (unit != '°' && unit.isNotEmpty && RegExp(r'^[A-ZΩ][a-zA-Z/·²]*$|^m$|^s$|^bit/s$').hasMatch(unit)) {
    for (final u in list) {
      if (RegExp('^[fpnµmkMGT]?${RegExp.escape(unit)}\$').hasMatch(u.symbol) && m / u.factor >= 1 && m / u.factor < m / f ||
          m / f < 1 && u.factor < f) {
        if (m / u.factor >= 1) {
          f = u.factor;
          name = u.symbol;
        }
      }
    }
  }
  final exp10 = m / f >= 1e5 || m / f < 1e-3 ? (math.log(m / f) / math.ln10).floor() : 0;
  f *= math.pow(10, exp10);
  final mult = exp10 == 0 ? '' : '10${superscript(exp10)} ';
  final pl = s.plot(
    r,
    x0,
    x1,
    lo / f,
    hi / f,
    x: '${_plain(xk)}, ${px.unit.isEmpty ? '–' : px.unit}',
    y: '${_plain(yk)}, ${'$mult$name'.trim().isEmpty ? '–' : '$mult$name'.trim()}',
  );
  for (final (i, col) in [c, for (final e in more) e.$2].indexed) {
    pl.pts([for (final e in data) (e.$1, e.$2[i] / f)], col);
  }
  final at = s[xk] / px.scale;
  if (cur.isFinite) pl.dot(at, cur / f, C.yellow, guides: true, label: s.q_(yk));
}

/// Стойност за надпис; енергиите от атомен мащаб се показват в eV.
String qv(Pen s, String k) {
  final v = s[k];
  return s.units[k] == 'J' && v != 0 && v.abs() < 1e-9 ? '$k = ${fq(v / 1.602176634e-19, 'eV', 3)}' : s.val(k);
}

/// Надпис със стойностите на величини от модела.
void vals(Pen s, List<String> keys, {Offset at = const Offset(12, 16), double step = 16}) {
  for (final (i, k) in keys.indexed) {
    s.text(qv(s, k), at + Offset(0, step * i), c: i == 0 ? C.yellow : C.dim, size: 11);
  }
}

/// „λ_{max}“ → надпис на рисунката.
String _plain(String k) => k;

/// Запис с кратки двуезични текстове „bg|en“.
Entry en(
  String id,
  Cat cat,
  Level level,
  String name,
  String desc,
  String cond, {
  required List<Demo> demos,
  required String src,
  String? limits,
  String? formula,
  String? uses,
  String tags = '',
  String? part,
}) {
  Tx two(String s) {
    final i = s.indexOf('|');
    return Tx(s.substring(0, i).trim(), s.substring(i + 1).trim());
  }

  return Entry(
    id,
    cat,
    level,
    two(name),
    two(desc),
    part: part,
    cond: two(cond),
    limits: limits == null ? null : two(limits),
    uses: uses == null ? null : two(uses),
    src: src.split(' '),
    formula: formula,
    tags: tags,
    demos: demos,
  );
}
