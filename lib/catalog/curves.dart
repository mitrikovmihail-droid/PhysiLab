import '../circuit_solver/semiconductors.dart' show junction;
import '../electronics/parts.dart';
import 'kit.dart';

/// Ток през двуполюсник при напрежение [u] със същия модел като в схемите.
/// За прост p-n преход използваме скаларно уравнение по напрежението.
double deviceCurrent(String type, Map<String, double> p, double u) {
  // При много малък ток U − Uj се губи при закръгляне. Решаваме
  // монотонното уравнение по Uj и четем тока от самия преход.
  if (type == 'led' || type == 'diode' || type == 'schottky') {
    double current(double v) => junction(v, p['Is']!, p['n']! * thermalVoltage).$1;
    var lo = min(0.0, u), hi = max(0.0, u);
    for (var i = 0; i < 80; i++) {
      final mid = (lo + hi) / 2;
      if (mid + p['Rs']! * current(mid) < u) {
        lo = mid;
      } else {
        hi = mid;
      }
    }
    return current((lo + hi) / 2);
  }
  final s = Schematic()
    ..add('U', 'vdc', 0, 4, rot: 1, p: {'U': u})
    ..add('X', type, 6, 4, rot: 1, p: p)
    ..wire('0,2 6,2')
    ..wire('0,6 6,6');
  final sim = CircuitSim(s);
  return sim.stateOf('X', sim.dc()).cur;
}

/// Изходен ток на транзистор при управление [g] (базов ток за BJT, напрежение
/// на гейта за FET/IGBT) и напрежение [u] между изхода и общия извод.
double outputCurrent(String type, Map<String, double> p, double g, double u) {
  final bjt = type == 'npn' || type == 'pnp', neg = type == 'pnp' || type == 'pmos', k = neg ? -1.0 : 1.0;
  final s = Schematic()
    ..add('G', bjt ? 'idc' : 'vdc', 0, 4, rot: 1, p: {bjt ? 'I' : 'U': g * k})
    ..add('X', type, 5, 2, p: p)
    ..add('U', 'vdc', 12, 2, rot: 1, p: {'U': u * k})
    ..wire('0,2 3,2')
    ..wire('6,0 12,0')
    ..wire('6,4 6,6 12,6 12,4')
    ..wire('0,6 6,6');
  final sim = CircuitSim(s);
  return sim.stateOf('X', sim.dc()).i[0] * k;
}

/// Параметрите на модела от библиотеката с компоненти.
List<PSpec> specsOf(String type, List<String> keys) => [for (final k in keys) PartLib.of(type).params.firstWhere((s) => s.key == k)];

/// Волт-амперна характеристика с работна точка, която потребителят движи.
/// [keys] – параметри на модела; [i0]/[i1] – граници на тока в A.
SceneDemo ivScene(
  String type,
  List<String> keys, {
  required double u,
  required double u0,
  required double u1,
  double i0 = 0,
  required double i1,
  List<CalcStep> Function(Vals v)? steps,
  List<Out> more = const [],
  Color c = C.teal,
  void Function(Pen s, Plot g)? deco,
  double Function(Vals v)? grow,
}) {
  final lo = i0, hi = i1;
  Map<String, double> par(Vals v) => {...PartLib.of(type).defaults, for (final k in keys) k: v[k]};
  final (unit, k) = i1.abs() >= 2 || i0.abs() >= 2
      ? ('A', 1.0)
      : i1 >= 2e-3
      ? ('mA', 1e3)
      : ('µA', 1e6);
  return SceneDemo(
    [p('U', 'напрежение', 'voltage', 'V', u, u0, u1), ...specsOf(type, keys)],
    [o('I', 'ток', 'current', 'A', (v) => deviceCurrent(type, par(v), v['U'])), o('P', 'мощност', 'power', 'W', (v) => v['U'] * v['I']), ...more],
    (v) => [...?steps?.call(v), st('Мощност', 'Power', 'P = U I')],
    (s) {
      // [grow] разширява обхвата, когато параметрите изместват цялата крива.
      final gr = grow == null ? 1.0 : max(1.0, grow(s.v)), i0 = lo * gr, i1 = hi * gr;
      final pts = memo('iv$type', [for (final q in keys) s[q]], () {
        final m = par(s.v), n = 260;
        return [
          for (var i = 0; i <= n; i++)
            () {
              final x = u0 + (u1 - u0) * i / n;
              return (x, (deviceCurrent(type, m, x) * k).clamp(i0 * k * 1.5, i1 * k * 1.5).toDouble());
            }(),
        ];
      });
      final g = s.plot(const Rect.fromLTWH(48, 30, 332, 225), u0, u1, i0 * k, i1 * k, x: 'U, V', y: 'I, $unit');
      deco?.call(s, g);
      g.pts(pts, c, w: 2.6);
      final i = (s['I'] * k).clamp(i0 * k, i1 * k).toDouble();
      g.dot(s['U'], i, C.yellow, guides: true, label: '${fq(s['U'], 'V', 3)}, ${fq(s['I'], 'A', 3)}');
    },
    title: const Tx('Волт-амперна характеристика', 'Current–voltage characteristic'),
  );
}

/// Изходни характеристики на транзистор и товарна права.
SceneDemo outScene(
  String type,
  List<String> keys, {
  required PSpec ctl,
  required List<double> family,
  double uc = 10,
  double rc = 100,
  double imax = .1,
  required List<CalcStep> Function(Vals v) steps,
  List<Out> more = const [],
}) {
  Map<String, double> par(Vals v) => {...PartLib.of(type).defaults, for (final k in keys) k: v[k]};
  final bjt = type == 'npn' || type == 'pnp', ik = bjt || type == 'igbt' ? 'I_C' : 'I_D', uk = bjt || type == 'igbt' ? 'U_CE' : 'U_DS';
  final (unit, k) = imax >= 2 ? ('A', 1.0) : ('mA', 1e3);
  return SceneDemo(
    [
      ctl,
      p('U_0', 'захранване', 'supply', 'V', uc, uc / 5, uc * 1.5),
      p('R', 'товар', 'load', 'Ω', rc, rc / 5, rc * 5, log: true),
      ...specsOf(type, keys),
    ],
    [
      // Работна точка: пресечна точка на характеристиката и товарната права.
      o(uk, 'изходно напрежение', 'output voltage', 'V', (v) {
        var a = 0.0, b = v['U_0'];
        final m = par(v);
        if (type == 'nmos' && v['U_GS'] <= v['Ut']) return b;
        for (var i = 0; i < 40; i++) {
          final x = (a + b) / 2;
          if (outputCurrent(type, m, v[ctl.key], x) < (v['U_0'] - x) / v['R']) {
            a = x;
          } else {
            b = x;
          }
        }
        return (a + b) / 2;
      }),
      o(ik, 'изходен ток', 'output current', 'A', (v) => (v['U_0'] - v[uk]) / v['R']),
      o('P', 'мощност в транзистора', 'transistor power', 'W', (v) => v[uk] * v[ik]),
      ...more,
    ],
    steps,
    (s) {
      final m = par(s.v), umax = uc * 1.5;
      final fam = memo(
        'out$type',
        [for (final q in keys) s[q]],
        () => [
          for (final f in family)
            [for (var i = 0; i <= 90; i++) (umax * sq(i / 90), min(outputCurrent(type, m, f, umax * sq(i / 90)) * k, imax * k * 1.2))],
        ],
      );
      final cur = memo('cur$type', [
        for (final q in keys) s[q],
        s[ctl.key],
      ], () => [for (var i = 0; i <= 90; i++) (umax * sq(i / 90), min(outputCurrent(type, m, s[ctl.key], umax * sq(i / 90)) * k, imax * k * 1.2))]);
      final g = s.plot(
        const Rect.fromLTWH(48, 30, 332, 215),
        0,
        umax,
        0,
        imax * k,
        x: '${uk.replaceFirst('_', '_{')}}, V',
        y: '${ik.replaceFirst('_', '_{')}}, $unit',
      );
      var ly = double.infinity;
      for (var i = 0; i < fam.length; i++) {
        g.pts(fam[i], C.blue.withValues(alpha: .55), w: 1.4);
        final e = fam[i].last.$2;
        final yl = g.at(0, e).dy;
        // Надписите на сбити криви не се рисуват един върху друг.
        if (e < imax * k && (ly - yl).abs() > 11) {
          ly = yl;
          s.text(fq(family[i], bjt ? 'A' : 'V', 3), g.at(umax * .985, e) - const Offset(0, 8), align: 1, size: 9.5, c: C.dim);
        }
      }
      g.fn((x) => (s['U_0'] - x) / s['R'] * k, C.orange, w: 1.6, from: 0, to: s['U_0']);
      g.pts(cur, C.teal, w: 2.8);
      g.dot(s[uk], min(s[ik], imax) * k, C.yellow, guides: true, label: '${fq(s[uk], 'V', 3)}, ${fq(s[ik], 'A', 3)}');
      s.text(tr('товарна права', 'load line'), const Offset(380, 19), align: 1, c: C.orange, size: 11);
      s.caption(tr('Жълтата точка е работната точка на схемата', 'The yellow dot is the operating point'));
    },
    title: const Tx('Изходни характеристики', 'Output characteristics'),
  );
}
