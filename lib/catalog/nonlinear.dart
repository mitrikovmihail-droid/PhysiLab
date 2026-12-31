import 'dsl.dart';

/// Symmetric play operator and piecewise-linear saturation.
/// Return a full cycle after preconditioning at negative saturation.
/// [n] – брой интервали за цикъл, кратен на 4.
List<(double, double)> bh(double hc, double knee, double bs, double peak, [int n = 800]) {
  var x = -peak + hc;
  final cycle = <(double, double)>[];
  for (var i = 0; i <= n; i++) {
    final h = peak * (1 - (i - n / 2).abs() / (n / 4));
    x = x.clamp(h - hc, h + hc);
    cycle.add((h, bs * (x / knee).clamp(-1, 1)));
  }
  return cycle;
}

double loss(List<(double, double)> path) {
  var integral = 0.0;
  for (var i = 1; i < path.length; i++) {
    final (h, b) = path[i];
    final (prev, old) = path[i - 1];
    integral += (h + prev) * (b - old) / 2;
  }
  return integral;
}

/// Galerkin projection of u + a*u³ = cos(θ) on odd cosines.
/// For N≤7 the highest product in the projection has order 28, below 64.
class Balance {
  final List<double> coeff, ref;
  final double residual, rms;
  final int iterations;
  Balance._(this.coeff, this.ref, this.residual, this.rms, this.iterations);
  static Balance solve(double a, int n) {
    final u = List.filled(n, 0.0);
    const m = 64;
    final basis = [
      for (var k = 0; k < n; k++) [for (var j = 0; j < m; j++) cos(2 * pi * j * (2 * k + 1) / m)],
    ];
    var residual = 0.0, iteration = 0;
    for (; iteration <= 150; iteration++) {
      final err = List.filled(n, 0.0);
      for (var j = 0; j < m; j++) {
        var y = 0.0;
        for (var k = 0; k < n; k++) {
          y += u[k] * basis[k][j];
        }
        final r = basis[0][j] - y - a * y * y * y;
        for (var k = 0; k < n; k++) {
          err[k] += 2 * r * basis[k][j] / m;
        }
      }
      residual = err.fold(0.0, (p, e) => max(p, e.abs()));
      if (residual < 1e-11 || iteration == 150) break;
      for (var k = 0; k < n; k++) {
        u[k] += err[k] / (1 + 3 * a);
      }
    }
    // Independent time-domain reference. Bisection works since dF/dy ≥ 1.
    const count = 1024;
    final reference = List.filled(4, 0.0);
    var mse = 0.0;
    for (var j = 0; j < count; j++) {
      final t = 2 * pi * j / count, z = cos(t);
      var lo = -1.0, hi = 1.0;
      for (var i = 0; i < 45; i++) {
        final y = (lo + hi) / 2;
        if (y + a * y * y * y < z) {
          lo = y;
        } else {
          hi = y;
        }
      }
      var fit = 0.0;
      for (var k = 0; k < 4; k++) {
        final c = cos((2 * k + 1) * t);
        reference[k] += 2 * lo * c / count;
        if (k < n) fit += u[k] * c;
      }
      mse += sq(fit - lo) / count;
    }
    return Balance._(u, reference, residual, sqrt(mse), iteration);
  }
}

Balance _balance(Vals v) => memo('hb', [v['a'], v['n']], () => Balance.solve(v['a'], v['n'].round()));

final nonlinear = [
  Entry(
    'em.hysteresis',
    Cat.em,
    Level.university,
    const Tx('Магнитен хистерезис', 'Magnetic hysteresis'),
    const Tx(
      'Проследете намагнитването при триъгълно поле. Посоката на обход определя различни стойности при едно и също поле.',
      'Follow magnetisation in a triangular field. Opposite sweeps give different inductions at the same field.',
    ),
    tags: 'коерцитивност остатъчна индукция загуби magnetic loop remanence coercivity',
    formula: 'W = 4 B_s H_c',
    src: ['up2:12'],
    cond: const Tx(
      'Учебна симетрична крива с твърдо насищане. Пълен цикъл между ±2(Hₖ+H꜀), без вихрови токове и честотна зависимост.',
      'Symmetric teaching loop with hard saturation. Full cycle between ±2(Hₖ+H꜀), no eddy currents or frequency dependence.',
    ),
    demos: [
      SceneDemo(
        [
          p('H_c', 'коерцитивно поле', 'coercivity', 'A/m', 40, 5, 200),
          p('H_k', 'ширина до насищане', 'field span to saturation', 'A/m', 100, 20, 300),
          p('B_s', 'насищане', 'saturation', 'T', 1.2, .1, 2),
          p('f', 'честота', 'frequency', 'Hz', 50, 1, 400),
        ],
        [
          o('H_m', 'амплитуда', 'peak field', 'A/m', (v) => 2 * (v['H_c'] + v['H_k'])),
          o('B_r', 'остатъчна индукция', 'remanence', 'T', (v) => v['B_s'] * min(1, v['H_c'] / v['H_k'])),
          o('W', 'точна площ', 'exact area', 'J/m³', (v) => 4 * v['B_s'] * v['H_c']),
          o('W_n', 'числен интеграл', 'numerical integral', 'J/m³', (v) => loss(bh(v['H_c'], v['H_k'], v['B_s'], v['H_m']))),
          o('P', 'загуби на единица обем', 'loss per volume', 'W/m³', (v) => v['W'] * v['f']),
        ],
        (v) => [
          law(
            'Магнитна памет',
            'Magnetic memory',
            null,
            'Ограничи предишното x в [H−Hc,H+Hc]. Ограничи B = Bs·x/Hk до ±Bs.',
            'Clip previous x to [H−Hc,H+Hc]. Clip B = Bs·x/Hk to ±Bs.',
          ),
          st(
            'Работа за цикъл',
            'Work per cycle',
            'W = 4 B_s H_c',
            'Интегралът ∮H dB има ширина 2Hc за всеки dB от −Bs до Bs.',
            'The integral ∮H dB has width 2Hc for every dB from −Bs to Bs.',
          ),
          st(
            'Средни загуби',
            'Mean loss',
            'P = f W',
            'W е енергия за един цикъл в 1 m³, P е мощност. Измерените материали имат и вихрови загуби, които растат по-бързо от f.',
            'W is energy per cycle in 1 m³, P is power. Measured materials also have eddy losses, which grow faster than f.',
          ),
        ],
        (s) {
          final h = s['H_m'], b = s['B_s'] * 1.25, curve = bh(s['H_c'], s['H_k'], s['B_s'], h);
          final plot = s.plot(const Rect.fromLTWH(56, 44, 292, 190), -h, h, -b, b, x: 'H (A/m)', y: 'B (T)');
          plot.pts(curve.sublist(0, 401), C.orange);
          plot.pts(curve.sublist(400), C.teal);
          final i = (s.t * 100 % 800).floor();
          final (x, y) = curve[i];
          s.circle(plot.at(x, y), 5, C.yellow, fill: true);
          s.mid('H = ${fq(x, 'A/m', 3)}     B = ${fq(y, 'T', 3)}', const Offset(200, 265), c: C.yellow);
        },
      ),
    ],
  ),
  Entry(
    'ac.harmonicBalance',
    Cat.acCircuits,
    Level.university,
    const Tx('Хармоничен баланс', 'Harmonic balance'),
    const Tx(
      'Източник cos(ωt) с амплитуда 1 V през 1 Ω захранва нелинеен товар i = a·u³. Сравнете честотното решение с 1024 независими времеви проби.',
      'A 1 V peak cosine drives a cubic load i = a·u³ via 1 Ω. Compare the frequency solution with 1024 independent time samples.',
    ),
    formula: 'u + R a u^3 = U',
    tags: 'галеркин спектър нелинеен Galerkin nonlinear spectrum HB',
    src: ['sadiku'],
    cond: const Tx(
      'Без памет. Симетрията дава нулев DC, четни и синусови коефициенти. Показани са знакови пикови амплитуди.',
      'Memoryless. Symmetry gives zero DC, even and sine coefficients. Signed peak amplitudes shown.',
    ),
    demos: [
      SceneDemo(
        [
          p('a', 'кубичен коефициент', 'cubic coefficient', 'A/V³', .4, 0, .8),
          p('n', 'брой нечетни хармоници', 'odd terms', '', 2, 1, 4, integer: true),
        ],
        [
          for (var k = 0; k < 4; k++)
            o('U_${2 * k + 1}', 'хармоник ${2 * k + 1}', 'harmonic ${2 * k + 1}', 'V', (v) => k < v['n'] ? _balance(v).coeff[k] : 0.0),
          o('δ', 'максимален проектиран остатък', 'max projected residual', 'V', (v) => _balance(v).residual),
          o('ε', 'RMS грешка от орязване', 'RMS truncation error', 'V', (v) => _balance(v).rms),
          o('N', 'итерации', 'iterations', '', (v) => _balance(v).iterations.toDouble()),
        ],
        (v) => [
          law(
            'Уравнение на контура',
            'Loop equation',
            'U = u + R a u^3',
            'R = 1 Ω. Разложете u по cos(θ), cos(3θ), …',
            'R = 1 Ω. Expand u in cos(θ), cos(3θ), …',
          ),
          law(
            'Проекция върху всеки хармоник',
            'Project onto each harmonic',
            null,
            'В 64 точки проектираме остатъка U−u−Ra·u³. Добавяме коефициентите му, делени на 1+3a в SI, до 10⁻¹¹ V или 150 итерации.',
            'Project U−u−Ra·u³ at 64 phases. Add its coefficients divided by 1+3a in SI until 10⁻¹¹ V or 150 iterations.',
          ),
          law(
            'Проверка с бисекция',
            'Bisection check',
            null,
            'Във всяка времева проба коренът е в [−1,1] V. Съпоставете грешката на вълната с проектирания остатък.',
            'Each time sample has a root in [−1,1] V. Compare waveform error and projected residual.',
          ),
        ],
        (s) {
          final r = _balance(s.v);
          s.mid('k         HB (V)          ${tr('Бисекция', 'Bisection')} (V)', const Offset(200, 28), c: C.yellow);
          for (var k = 0; k < 4; k++) {
            final y = 65 + 39.0 * k;
            s.mid('${2 * k + 1}', Offset(76, y));
            s.mid(k < r.coeff.length ? localDecimal(r.coeff[k].toStringAsFixed(7)) : '—', Offset(162, y), c: C.teal);
            s.mid(localDecimal(r.ref[k].toStringAsFixed(7)), Offset(292, y), c: C.orange);
          }
          s.mid('DC = 0 V    RMS Δ = ${fq(r.rms, 'V', 3)}', const Offset(200, 232));
          s.mid('N = ${r.iterations}     δ = ${fq(r.residual, 'V', 3)}', const Offset(200, 265), c: r.residual < 1e-11 ? C.green : C.red);
        },
      ),
    ],
  ),
];
