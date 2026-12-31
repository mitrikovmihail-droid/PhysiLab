import 'dart:math' as math;

import '../circuit_solver/devices.dart' show sineWave, dcWave, pulseWave, VSourceModel;
import '../circuit_solver/engine.dart';
import '../core/linalg.dart';
import 'circuit_sim.dart';
import 'schematic.dart';

/// Установен режим на линейна верига с източници на различни честоти.
///
/// За всяка честота веригата се решава поотделно и резултатите се събират
/// (принцип на наслагването). Импулсният източник се разлага на хармоници.
/// Нелинеен елемент дава [CircuitFault.unsupportedAc] – за него сборът не
/// важи и се използва времевият анализ.
class SteadyState {
  SteadyState(Schematic sch, {this.harmonics = 25}) : sim = CircuitSim(_quiet(sch)) {
    for (final d in sim.devs) {
      if (d.model.nonlinear) throw CircuitError(CircuitFault.unsupportedAc, [d.id]);
    }
    final lines = <double, List<(int, double, double)>>{};
    void line(double f, int k, double u, double phase) => (lines[f] ??= []).add((k, u, phase));
    for (final (k, p) in sch.parts.indexed) {
      if (p.def.model is! VSourceModel) continue;
      final m = p.def.model as VSourceModel, q = p.p;
      if (m.wave == sineWave) {
        line(q['f']!, k, q['U']!, q['φ'] ?? 0);
      } else if (m.wave == pulseWave) {
        for (var n = 1; n <= harmonics; n++) {
          final a = 2 * (q['U']! - (q['Ulow'] ?? 0)) / (n * math.pi) * math.sin(n * math.pi * q['D']!);
          line(n * q['f']!, k, a / math.sqrt2, 90 - 180 * n * q['D']! - 360 * n * q['f']! * (q['td'] ?? 0));
        }
      } else if (m.wave != dcWave) {
        throw CircuitError(CircuitFault.unsupportedAc, [p.id]);
      }
    }
    // Постоянна съставка: средната стойност на всеки източник.
    final dc = _quiet(sch);
    for (final p in sch.parts) {
      if (p.def.model case final VSourceModel m when m.wave == pulseWave) {
        dc.part(p.id).p['U'] = p.p['D']! * p.p['U']! + (1 - p.p['D']!) * (p.p['Ulow'] ?? 0);
        dc.part(p.id).p['Ulow'] = dc.part(p.id).p['U']!;
      } else if (p.def.model case final VSourceModel m when m.wave == dcWave) {
        dc.part(p.id).p['U'] = p.p['U']!;
      }
    }
    mean = CircuitSim(dc).dc();
    for (final f in lines.keys.toList()..sort()) {
      for (final (k, u, phase) in lines[f]!) {
        _sources[k] = Dev(sim.devs[k].id, const VSourceModel(sineWave, acAmp: _amp), {'U': u, 'φ': phase, 'r': sch.parts[k].p['r'] ?? 0})
          ..n = sim.devs[k].n;
      }
      tones.add((f, solveAc([for (final (k, d) in sim.devs.indexed) _sources[k] ?? d], sim.topo.nodeCount, 2 * math.pi * f, sim.ties)));
      _sources.clear();
    }
  }

  static Complex _amp(Map<String, double> p) => Complex.polar(p['U']! * math.sqrt2, (p['φ']! - 90) * math.pi / 180);
  final _sources = <int, Dev>{};
  final int harmonics;
  final CircuitSim sim;
  late final Snapshot mean;
  final List<(double f, AcSolution s)> tones = [];

  /// Копие, в което всички източници на напрежение са нулирани.
  static Schematic _quiet(Schematic s) {
    final q = s.copy();
    for (final p in q.parts) {
      if (p.def.model is VSourceModel) {
        for (final k in ['U', 'Ulow']) {
          if (p.p.containsKey(k)) p.p[k] = 0;
        }
      }
    }
    return q;
  }

  (int, int) _n(String id, int a, int b) {
    final d = sim.devs[sim.indexOf(id)];
    return (d.n[a] + 1, d.n[b] + 1);
  }

  /// Комплексна амплитуда на напрежението между два извода за всяка честота.
  List<(double, Complex)> spectrum(String id, [int a = 0, int b = 1]) {
    final (p, n) = _n(id, a, b);
    return [for (final (f, s) in tones) (f, s.v[p] - s.v[n])];
  }

  double dcOf(String id, [int a = 0, int b = 1]) {
    final (p, n) = _n(id, a, b);
    return mean.v[p] - mean.v[n];
  }

  double rms(String id, [int a = 0, int b = 1]) => math.sqrt(math.pow(dcOf(id, a, b), 2) + spectrum(id, a, b).fold(0.0, (s, e) => s + e.$2.abs2 / 2));

  double at(String id, double t, [int a = 0, int b = 1]) =>
      dcOf(id, a, b) + spectrum(id, a, b).fold(0.0, (s, e) => s + (e.$2 * Complex.polar(1, 2 * math.pi * e.$1 * t)).re);

  /// Средна мощност: съставки с различна честота не си взаимодействат.
  double power(String id) {
    final k = sim.indexOf(id);
    var p = 0.0;
    for (final (j, n) in sim.devs[k].n.indexed) {
      p += mean.v[n + 1] * mean.pins[k][j];
      for (final (_, s) in tones) {
        p += (s.v[n + 1] * s.pins[k][j].conj).re / 2;
      }
    }
    return p;
  }
}

/// S-параметрите на двупортовата верига, свързана към анализатор [vna].
class SParams {
  const SParams(this.f, this.s11, this.s21, this.s12, this.s22);
  final double f;
  final Complex s11, s21, s12, s22;

  static SParams measure(Schematic sch, String vna, double f) {
    final out = <Complex>[];
    for (final dir in [0.0, 1.0]) {
      final q = sch.copy(), p = q.part(vna).p;
      p['dir'] = dir;
      p['f'] = f;
      // Другите източници са нулирани: измерва се малкият сигнал.
      for (final e in q.parts) {
        if (e.id != vna && e.def.model is VSourceModel && e.p.containsKey('U')) e.p['U'] = 0;
      }
      final sim = CircuitSim(q), s = sim.ac(f), n = sim.devs[sim.indexOf(vna)].n;
      // Вълна b_k спрямо a_j при генератор E зад Z0: b = 2U/E − δ.
      final e = Complex.polar(p['U']! * math.sqrt2, -math.pi / 2);
      for (var k = 0; k < 2; k++) {
        final u = s.v[n[k] + 1] - s.v[n[2] + 1];
        out.add(u.scale(2) / e - Complex(k == dir.toInt() ? 1 : 0));
      }
    }
    return SParams(f, out[0], out[1], out[2], out[3]);
  }

  static List<SParams> sweep(Schematic sch, String vna, double from, double to, [int n = 121]) => [
    for (var i = 0; i < n; i++) measure(sch, vna, from * math.pow(to / from, i / (n - 1))),
  ];

  static double db(Complex s) => 20 * math.log(math.max(s.abs, 1e-12)) / math.ln10;

  /// Входен импеданс, нормиран към Z0.
  static Complex impedance(Complex s) => (const Complex(1) + s) / (const Complex(1) - s);
  static double vswr(Complex s) => s.abs >= 1 ? double.infinity : (1 + s.abs) / (1 - s.abs);
}
