import 'dart:math' as math;

import '../circuit_solver/bench_devices.dart' show LimitedSource;
import '../circuit_solver/devices.dart' show ResistorModel, VSourceModel, sineWave, sineAmp;
import '../circuit_solver/engine.dart';
import '../core/constants.dart';
import '../core/format.dart';
import '../core/linalg.dart';
import '../core/tx.dart';
import 'parts.dart';
import 'schematic.dart';

enum TestKind { resistor, capacitor, inductor, diode, npn, pnp, nmos, pmos, njfet, open, shorted, unknown }

class TestReport {
  const TestReport(this.kind, this.title, [this.values = const [], this.pins = '']);
  final TestKind kind;
  final Tx title;

  /// Измерени величини: означение, стойност, единица.
  final List<(String, double, String)> values;

  /// Разпознати изводи, по реда на компонента.
  final String pins;
  String get text => [
    title.s,
    if (pins.isNotEmpty) '${const Tx('Изводи', 'Terminals').s}: $pins',
    for (final (k, v, u) in values) '$k = ${v.isFinite ? fq(v, u, 3) : '∞'}',
  ].join('\n');
}

/// Тестер за компоненти. Не чете параметрите: включва компонента към
/// изпитвателен източник и заключава само от измерените токове и напрежения.
class ComponentTester {
  ComponentTester(this.part);
  final Part part;
  static const unknown = TestReport(TestKind.unknown, Tx('Компонентът не може да бъде разпознат.', 'The part could not be identified.'));
  static bool supports(PartType t) =>
      const {PartGroup.passive, PartGroup.semiconductor, PartGroup.protection}.contains(t.group) &&
      !t.source &&
      (t.pins.length == 2 || t.pins.length == 3);
  static const testCurrent = 1e-3, compliance = 6.0;

  static TestReport run(Part p) {
    try {
      return switch (p.def.pins.length) {
        2 => ComponentTester(p)._two(),
        3 => ComponentTester(p)._three(),
        _ => const TestReport(
          TestKind.unknown,
          Tx('Поддържат се компоненти с два и три извода.', 'Parts with two or three terminals are supported.'),
        ),
      };
    } on CircuitError {
      return unknown;
    }
  }

  Dev _dut(List<int> nodes) => Dev(part.id, part.def.model, part.p)..n = nodes;
  static Dev _smu(int a, int b, {double? i, double? u, double limit = compliance, double max = .1}) =>
      Dev('SMU$a$b', const LimitedSource(smu: true), {'mode': i == null ? 0 : 1, 'U': u ?? 0, 'I': i ?? 0, 'Ic': max, 'Uc': limit})..n = [a, b];

  /// Напрежение между изводи [a] и [b] при ток [i]; останалите са свободни.
  double _drop(int a, int b, double i, {double limit = compliance}) {
    final n = part.def.pins.length;
    // Възелът b е опорен.
    var k = 0;
    final nodes = [for (var j = 0; j < n; j++) j == b ? -1 : k++];
    CircuitError? error;
    // При свободен извод решението може да е почти неопределено; тогава
    // тестерът повтаря измерването с по-малко входно съпротивление.
    for (final r in n == 2 ? const [1e9] : const [1e9, 1e7, 1e6]) {
      try {
        final e = CircuitEngine([_dut(nodes), _smu(nodes[a], -1, i: i, limit: limit), for (var j = 0; j < n - 1; j++) _leak(j, r)], n);
        return e.solveDc().v[nodes[a] + 1];
      } on CircuitError catch (e) {
        error = e;
      }
    }
    throw error!;
  }

  /// Входно съпротивление на самия тестер: държи свободните изводи определени.
  static Dev _leak(int n, double r) => Dev('Rin$n', const ResistorModel(), {'R': r})..n = [n, -1];

  /// Комплексен импеданс при честота [f].
  Complex _z(double f) {
    final s = solveAc(
      [
        _dut([0, -1]),
        Dev('G', const VSourceModel(sineWave, acAmp: sineAmp), {'U': .1, 'f': f, 'r': 100})..n = [0, -1],
      ],
      2,
      2 * math.pi * f,
    );
    return s.v[1] / s.pins[0][0];
  }

  TestReport _two() {
    final f = _drop(0, 1, testCurrent), r = _drop(1, 0, testCurrent), open = compliance * .99;
    if ((f - r).abs() < 1e-6 * compliance) {
      Complex? z, hi;
      var w = 2e3 * math.pi;
      try {
        z = _z(1000);
        hi = _z(1e5);
        // Голям кондензатор се мери при по-ниска честота, под влиянието на ESR.
        while (f > open && w > .001 && z!.im < 0 && -z.im < z.re) {
          w /= 10;
          z = _z(w / (2 * math.pi));
        }
      } on CircuitError {
        z = null; // нелинеен модел: остава измерването с постоянен ток
      }
      if (f > open) {
        // Постоянният ток не минава: кондензатор или прекъсване.
        if (z == null) return unknown;
        if (!z.abs.isFinite || z.abs > 1e11) return const TestReport(TestKind.open, Tx('Прекъсване', 'Open circuit'));
        final y = const Complex(1) / z;
        if (y.im > y.re.abs()) {
          return TestReport(TestKind.capacitor, const Tx('Кондензатор', 'Capacitor'), [
            ('C', y.im / w, 'F'), ('ESR', math.max(0, hi!.re), 'Ω'), if (y.re > 1e-12) ('R_p', 1 / y.re, 'Ω'), //
          ]);
        }
        // Под 5 kΩ токът 1 mA щеше да мине: това е активен компонент.
        if (z.re < 5000) return unknown;
        return TestReport(TestKind.resistor, const Tx('Резистор с голямо съпротивление', 'High-value resistor'), [('R', z.re, 'Ω')]);
      }
      final rdc = f / testCurrent;
      if (z != null && z.im > .02 * z.re.abs() && z.im > 1e-4) {
        return TestReport(TestKind.inductor, const Tx('Бобина', 'Inductor'), [('L', z.im / (2e3 * math.pi), 'H'), ('r', rdc, 'Ω')]);
      }
      if (rdc < 0 || z == null && rdc < .02) return unknown;
      if (rdc < .02) return TestReport(TestKind.shorted, const Tx('Късо съединение', 'Short circuit'), [('R', rdc, 'Ω')]);
      return TestReport(TestKind.resistor, const Tx('Резистор', 'Resistor'), [('R', rdc, 'Ω')]);
    }
    // Различни пряк и обратен ход: преход.
    final forward = f < r ? 0 : 1, u = math.min(f, r), z = _drop(1 - forward, forward, testCurrent, limit: 100);
    final v1 = _drop(forward, 1 - forward, testCurrent), v2 = _drop(forward, 1 - forward, testCurrent * 2);
    return TestReport(TestKind.diode, const Tx('Диод', 'Diode'), [
      ('U_F', u, 'V'), ('r_d', (v2 - v1) / testCurrent, 'Ω'), if (z < 99) ('U_Z', z, 'V'), //
    ], '${part.def.pins[forward].name} = A, ${part.def.pins[1 - forward].name} = K');
  }

  TestReport _three() {
    final names = [for (final p in part.def.pins) p.name];
    String pins(Map<int, String> m) => [for (var k = 0; k < 3; k++) '${names[k]} = ${m[k]}'].join(', ');
    const on = compliance * .9;
    bool conducts(int a, int b) => _drop(a, b, testCurrent) < on;
    for (var b = 0; b < 3; b++) {
      final o = [0, 1, 2]..remove(b);
      final out = o.every((k) => conducts(b, k) && !conducts(k, b)), into = o.every((k) => conducts(k, b) && !conducts(b, k));
      if (!out && !into) continue;
      final s = out ? 1.0 : -1.0;
      // При JFET каналът провежда между другите два извода без управление.
      if (conducts(o[0], o[1]) && conducts(o[1], o[0])) {
        final i = _current({o[0]: 10 * s, o[1]: 0, b: 0}, o[0]).abs();
        final off = [for (var g = .0; g < 12; g += .01) g]
            .firstWhere((g) => _current({o[0]: 10 * s, o[1]: 0, b: -g * s}, o[0]).abs() < i * 1e-4, orElse: () => double.nan);
        return TestReport(TestKind.njfet, const Tx('Полеви транзистор JFET, N-канал', 'N-channel JFET'), [
          ('I_DSS', i, 'A'), ('U_P', -off * s, 'V'), //
        ], pins({b: 'G', o[0]: 'D/S', o[1]: 'D/S'}));
      }
      double gain(int c, int e) => _gain(c, b, e, s);
      final a = gain(o[0], o[1]), z = gain(o[1], o[0]), c = a >= z ? o[0] : o[1], e = a >= z ? o[1] : o[0];
      return TestReport(
        out ? TestKind.npn : TestKind.pnp,
        out ? const Tx('Биполярен транзистор NPN', 'NPN bipolar transistor') : const Tx('Биполярен транзистор PNP', 'PNP bipolar transistor'),
        [
          ('h_FE', math.max(a, z), ''), ('U_BE', _drop(out ? b : e, out ? e : b, testCurrent), 'V'), //
        ],
        pins({b: 'B', c: 'C', e: 'E'}),
      );
    }
    // Изолиран управляващ извод: MOSFET.
    for (var g = 0; g < 3; g++) {
      final o = [0, 1, 2]..remove(g);
      if (o.any((k) => conducts(g, k) || conducts(k, g))) continue;
      for (final s in [1.0, -1.0]) {
        // Вграденият диод показва кой от двата е дрейнът.
        // Гейтът се свързва последователно към двата края: каналът се изключва
        // поне при едното свързване, а диодът провежда и при двете.
        bool body(int a, int b) => [0.0, 1.0].every((u) => _current({a: 1, b: 0, g: u}, a) > 1e-3);
        final ab = body(o[0], o[1]), ba = body(o[1], o[0]);
        final d = (s > 0 ? ab : ba) ? o[1] : o[0], src = d == o[0] ? o[1] : o[0];
        double id(double u) => _current({d: 5 * s, src: 0, g: u * s}, d).abs();
        final open = id(0);
        if (open > 1e-4 && id(-12) < 1e-3 * open) {
          // Провежда без управление и се запушва с обратно напрежение.
          var lo = 0.0, hi = 12.0;
          for (var k = 0; k < 40; k++) {
            final m = (lo + hi) / 2;
            id(-m) > 1e-4 * open ? lo = m : hi = m;
          }
          return TestReport(
            s > 0 ? TestKind.njfet : TestKind.unknown,
            s > 0
                ? const Tx('Полеви транзистор с вграден N-канал (JFET)', 'N-channel depletion-mode FET (JFET)')
                : const Tx('Полеви транзистор с вграден P-канал', 'P-channel depletion-mode FET'),
            [('I_DSS', open, 'A'), ('U_P', -hi * s, 'V')],
            pins({g: 'G', d: 'D/S', src: 'D/S'}),
          );
        }
        if (id(12) < 1e-3 || id(12) < 100 * open) continue;
        var lo = 0.0, hi = 12.0;
        for (var k = 0; k < 40; k++) {
          final m = (lo + hi) / 2;
          id(m) > 2.5e-4 ? hi = m : lo = m;
        }
        return TestReport(
          s > 0 ? TestKind.nmos : TestKind.pmos,
          s > 0 ? const Tx('MOSFET, N-канал', 'N-channel MOSFET') : const Tx('MOSFET, P-канал', 'P-channel MOSFET'),
          [
            ('U_GS(250 µA)', hi * s, 'V'), //
          ],
          pins({g: 'G', d: ab || ba ? 'D' : 'D/S', src: ab || ba ? 'S' : 'D/S'}),
        );
      }
    }
    return unknown;
  }

  /// Ток, влизащ в извод [pin], при зададени потенциали.
  double _current(Map<int, double> u, int pin) {
    final e = CircuitEngine([
      _dut([0, 1, 2]),
      for (final x in u.entries) _smu(x.key, -1, u: x.value, max: 10),
    ], 4);
    return e.solveDc().pins[0][pin];
  }

  double _gain(int c, int b, int e, double s) {
    final x = CircuitEngine([
      _dut([0, 1, 2]),
      _smu(e, -1, u: 0, max: 10),
      _smu(c, -1, u: 5 * s, max: 10),
      _smu(b, -1, i: 1e-5 * s),
    ], 4).solveDc().pins[0];
    return x[c] / x[b];
  }
}

// ───────────────────────── Топлинна камера ─────────────────────────

/// Радиометричен модел на термокамера за 7,5–13 µm.
class Thermography {
  static const from = 7.5e-6, to = 13e-6;

  /// Излъчвателност на абсолютно черно тяло в обхвата, W/(m²·sr); T в келвини.
  static double band(double t) {
    const n = 60, h = (to - from) / n;
    double b(double l) => 2 * K.h * K.c * K.c / math.pow(l, 5) / (math.exp(K.h * K.c / (l * K.kB * t)) - 1);
    var s = b(from) + b(to);
    for (var i = 1; i < n; i++) {
      s += b(from + i * h) * (i.isOdd ? 4 : 2);
    }
    return s * h / 3;
  }

  /// Сигналът от повърхност с коефициент [eps]: собствено и отразено лъчение.
  static double signal(double t, double eps, double reflected) => eps * band(t) + (1 - eps) * band(reflected);

  /// Температурата, която камерата показва при настройка [set].
  static double shown(double t, double eps, double reflected, double set) {
    final own = (signal(t, eps, reflected) - (1 - set) * band(reflected)) / set;
    if (own <= band(100)) return 100;
    var lo = 100.0, hi = 2000.0;
    for (var i = 0; i < 60; i++) {
      final m = (lo + hi) / 2;
      band(m) < own ? lo = m : hi = m;
    }
    return (lo + hi) / 2;
  }
}
