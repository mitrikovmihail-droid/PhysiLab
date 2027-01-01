import 'dsl.dart';

/// Точно решение за x(0)=A, v(0)=0. Връща m и m/s.
/// При силно затихване двата експоненциални множителя са ограничени
/// от единица. Рационализираният бавен корен избягва β−κ≈0.
(double, double) dampedMotion(double a, double w0, double beta, double t) {
  final delta = (w0 - beta) * (w0 + beta);
  final z = sqrt(delta.abs()) * t;
  double c, s;
  if (z < 1e-4) {
    final u = delta * t * t, e = exp(-beta * t);
    c = e * (1 - u / 2 + u * u / 24);
    s = e * t * (1 - u / 6 + u * u / 120);
  } else if (delta > 0) {
    final e = exp(-beta * t);
    c = e * cos(z);
    s = e * sin(z) / sqrt(delta);
  } else {
    final k = sqrt(-delta), slow = exp(-w0 * w0 * t / (beta + k)), fast = exp(-(beta + k) * t);
    c = (slow + fast) / 2;
    s = (slow - fast) / (2 * k);
  }
  return (a * (c + beta * s), -a * w0 * w0 * s);
}

const _lin = Tx('Линеен режим – малки амплитуди.', 'Linear regime – small amplitudes.');

PSpec _amp([double d = 1, double m = 2]) => p('A', 'амплитуда', 'amplitude', 'cm', d, .1, m, scale: .01);

/// Пружинно махало вляво и графика вдясно.
void _springScene(Pen s, double x, double Function(double t) f, double span, double xm, {double Function(double t)? env, String? cap}) {
  final k = 60 / xm;
  s.wall(20, 70, 160);
  s.spring(const Offset(20, 115), Offset(100 + x * k, 115), C.teal, 9, 9);
  s.ground(136, 20, 190);
  s.block(Rect.fromLTWH(100 + x * k, 96, 38, 40), C.orange);
  s.line(const Offset(119, 146), const Offset(119, 80), C.dim, 1, true);
  final pl = s.plot(const Rect.fromLTWH(40, 180, 340, 85), 0, span, -xm * 105, xm * 105, x: 't, s', y: 'x, cm');
  if (env != null) {
    pl.fn((t) => env(t) * 100, C.dim, w: 1);
    pl.fn((t) => -env(t) * 100, C.dim, w: 1);
  }
  pl.fn((t) => f(t) * 100, C.orange, n: 300);
  pl.dot(s.t % span, f(s.t % span) * 100, C.yellow);
  if (cap != null) s.caption(cap);
}

final waves = <Entry>[
  Entry(
    'wv.shm',
    Cat.waves,
    Level.school,
    const Tx('Хармонично трептене', 'Simple harmonic motion'),
    const Tx(
      'Когато връщащата сила е пропорционална на отклонението, тялото трепти синусоидално. Периодът не зависи от амплитудата.',
      'When the restoring force is proportional to displacement, the body oscillates sinusoidally. The period does not depend on amplitude.',
    ),
    formula: r'x = A \cos(ω t)',
    tags: 'период честота амплитуда period frequency amplitude пружина',
    src: ['up1:15'],
    cond: const Tx('Идеална пружина, без триене.', 'Ideal spring, no friction.'),
    demos: [
      SceneDemo(
        [_amp(5, 10), p('m', 'маса', 'mass', 'kg', .5, .05, 5), p('k', 'коефициент на еластичност', 'spring constant', 'N/m', 5, 1, 50)],
        [
          o('ω', 'кръгова честота', 'angular frequency', 'rad/s', (v) => sqrt(v['k'] / v['m'])),
          o('T', 'период', 'period', 's', (v) => 2 * pi / v['ω']),
          o('f', 'честота', 'frequency', 'Hz', (v) => 1 / v['T']),
          o('v_max', 'максимална скорост', 'maximum speed', 'm/s', (v) => v['A'] * v['ω']),
          o('W', 'пълна енергия', 'total energy', 'J', (v) => v['k'] * sq(v['A']) / 2),
        ],
        (v) => [
          st('Кръгова честота', 'Angular frequency', r'ω = \sqrt{\frac{k}{m}}'),
          st('Период', 'Period', r'T = \frac{2π}{ω}'),
          st('Честота', 'Frequency', r'f = \frac{1}{T}'),
          st('Максимална скорост', 'Maximum speed', r'v_{max} = A ω', 'Достига се в равновесното положение.', 'Reached at the equilibrium position.'),
          st('Пълна енергия', 'Total energy', r'W = \frac{k A^2}{2}'),
        ],
        (s) {
          double f(double t) => s['A'] * cos(s['ω'] * t);
          _springScene(s, f(s.t), f, max(3 * s['T'], .5), s['A']);
          // Връзка с въртенето по окръжност.
          const c = Offset(290, 100);
          final a = s['ω'] * s.t;
          s.circle(c, 45, C.grid);
          s.line(c, c + Offset(cos(a), -sin(a)) * 45, C.dim);
          s.circle(c + Offset(cos(a), -sin(a)) * 45, 5, C.violet, fill: true);
          s.line(c + Offset(cos(a), -sin(a)) * 45, c + Offset(cos(a) * 45, 0), C.orange, 1, true);
          s.circle(c + Offset(cos(a) * 45, 0), 5, C.orange, fill: true);
          s.text(s.val('T'), const Offset(12, 20), c: C.yellow, bold: true, size: 13);
          s.text(s.val('f'), const Offset(12, 40), c: C.teal, bold: true);
        },
      ),
    ],
  ),
  Entry(
    'wv.damped',
    Cat.waves,
    Level.university,
    const Tx('Затихващи трептения', 'Damped oscillations'),
    const Tx(
      'Съпротивлението отнема енергия и амплитудата намалява експоненциално. При силно затихване трептене няма.',
      'Friction removes energy and the amplitude decays exponentially. With strong damping there is no oscillation.',
    ),
    formula: r'\t{mẍ + bẋ + kx = 0,  x(0) = A,  v(0) = 0}',
    tags: 'критично затихване амортисьор logarithmic decrement critical',
    src: ['up1:15'],
    cond: const Tx(
      'Съпротивителна сила, пропорционална на скоростта (F = −b v). Начални условия: x = A, v = 0.',
      'Drag proportional to velocity (F = −b v). Initial conditions: x = A, v = 0.',
    ),
    demos: [
      SceneDemo(
        [
          _amp(5, 10),
          p('m', 'маса', 'mass', 'kg', .5, .1, 5),
          p('k', 'коефициент на еластичност', 'spring constant', 'N/m', 5, 1, 50),
          p('b', 'коефициент на съпротивление', 'damping coefficient', 'kg/s', .3, 0, 20),
        ],
        [
          o('β', 'коефициент на затихване', 'damping rate', '1/s', (v) => v['b'] / (2 * v['m'])),
          o('ω_0', 'собствена кръгова честота', 'natural angular frequency', 'rad/s', (v) => sqrt(v['k'] / v['m'])),
          o(
            'ω',
            'честота на затихващите трептения',
            'damped angular frequency',
            'rad/s',
            (v) => v['β'] < v['ω_0'] ? sqrt(sq(v['ω_0']) - sq(v['β'])) : 0,
          ),
          o('b_k', 'критично съпротивление', 'critical damping', 'kg/s', (v) => 2 * sqrt(v['k'] * v['m'])),
        ],
        (v) => [
          st('Коефициент на затихване', 'Damping rate', r'β = \frac{b}{2m}'),
          st('Собствена честота', 'Natural frequency', r'ω_0 = \sqrt{\frac{k}{m}}'),
          if (v['β'] < v['ω_0'])
            law('Слабо затихване', 'Underdamped solution', r'x = A \e{-βt} (\cos(ωt)+\frac{β}{ω}\sin(ωt))')
          else if (v['β'] == v['ω_0'])
            law('Критично затихване', 'Critical damping', r'x = A (1+βt) \e{-βt}')
          else
            law(
              'Силно затихване',
              'Overdamped solution',
              r'x = A \e{-βt} (\cosh(κt)+\frac{β}{κ}\sinh(κt))',
              'κ = √(β² − ω₀²) в s⁻¹',
              'κ = √(β² − ω₀²) in s⁻¹',
            ),
          if (v['β'] < v['ω_0'])
            st('Честота при затихване', 'Damped frequency', r'ω = \sqrt{ω_0^2 - β^2}')
          else
            law(
              'Апериодично движение',
              'Aperiodic motion',
              r'β ≥ ω_0',
              'Тялото се връща в равновесие без трептене.',
              'The body returns to equilibrium without oscillating.',
            ),
          st(
            'Критично съпротивление',
            'Critical damping',
            r'b_k = 2 \sqrt{k m}',
            'При него връщането е най-бързо без прескачане – така работят амортисьорите.',
            'It gives the fastest return without overshoot – as in shock absorbers.',
          ),
        ],
        (s) {
          final T = 2 * pi / s['ω_0'], span = 6 * T;
          double f(double t) => dampedMotion(s['A'], s['ω_0'], s['β'], t).$1;
          final tt = cyc(s.t, span);
          _springScene(s, f(tt), f, span, s['A'], env: s['β'] < s['ω_0'] ? (t) => s['A'] * exp(-s['β'] * t) * s['ω_0'] / s['ω'] : null);
          s.text(s.val('β'), const Offset(220, 60), c: C.yellow, bold: true, size: 13);
          s.text(s.val('ω_0'), const Offset(220, 82), c: C.teal);
          s.text(
            s['β'] < s['ω_0']
                ? tr('трептене със затихване', 'under-damped')
                : s['β'] == s['ω_0']
                ? tr('критично затихване', 'critical damping')
                : tr('силно затихване', 'overdamped'),
            const Offset(220, 104),
            c: C.violet,
            bold: true,
          );
        },
      ),
    ],
  ),
  Entry(
    'wv.forced',
    Cat.waves,
    Level.university,
    const Tx('Принудени трептения и резонанс', 'Forced oscillations and resonance'),
    const Tx(
      'При ω₀ фазовото закъснение е 90°. Максимумът на отклонението при затихване се измества към по-ниска честота.',
      'The phase lag is 90° at ω₀. Damping shifts the displacement peak to a lower frequency.',
    ),
    formula: r'A = \frac{F_0/m}{\sqrt{(ω_0^2-ω^2)^2+4β^2ω^2}}',
    tags: 'резонанс resonance bridge такома',
    src: ['up1:15'],
    cond: const Tx(
      'Линеен установен режим при b > 0. При b = 0 и ω = ω₀ няма крайна установена амплитуда.',
      'Linear steady state for b > 0. At b = 0 and ω = ω₀ there is no finite steady amplitude.',
    ),
    demos: [
      SceneDemo(
        [
          p('F_0', 'амплитуда на силата', 'force amplitude', 'N', .1, .01, .3),
          p('m', 'маса', 'mass', 'kg', .5, .1, 2),
          p('k', 'коефициент на еластичност', 'spring constant', 'N/m', 8, 1, 50),
          p('b', 'коефициент на съпротивление', 'damping coefficient', 'kg/s', .3, .1, 2),
          p('ω', 'кръгова честота на силата', 'driving angular frequency', 'rad/s', 4, .5, 15),
        ],
        [
          o('ω_0', 'собствена честота', 'natural frequency', 'rad/s', (v) => sqrt(v['k'] / v['m'])),
          o('β', 'затихване', 'damping', '1/s', (v) => v['b'] / (2 * v['m'])),
          o('A', 'амплитуда', 'amplitude', 'm', (v) => v['F_0'] / v['m'] / sqrt(sq(sq(v['ω_0']) - sq(v['ω'])) + 4 * sq(v['β'] * v['ω']))),
          o('φ', 'фазово закъснение', 'phase lag', 'rad', (v) => atan2(2 * v['β'] * v['ω'], sq(v['ω_0']) - sq(v['ω']))),
        ],
        (v) => [
          st('Собствена честота', 'Natural frequency', r'ω_0 = \sqrt{\frac{k}{m}}'),
          st('Затихване', 'Damping', r'β = \frac{b}{2 m}'),
          st('Амплитуда', 'Amplitude', r'A = \frac{\frac{F_0}{m}}{\sqrt{(ω_0^2 - ω^2)^2 + 4 β^2 ω^2}}'),
          law(
            'Фазово закъснение',
            'Phase lag',
            r'φ = \t{atan2}(2 β ω, ω_0^2 - ω^2)',
            'При ω = ω₀ отклонението изостава от силата с 90°. Над ω₀ фазата е във II квадрант.',
            'Displacement lags the force by 90° at ω = ω₀. Above ω₀ the lag is in quadrant II.',
          ),
          law(
            'Максимум на отклонението',
            'Peak displacement',
            r'ω_r = \sqrt{\t{max}(0, ω_0^2 - 2 β^2)}',
            'При β ≥ ω₀/√2 максимумът за ω ≥ 0 е при нула.',
            'For β ≥ ω₀/√2 the maximum over ω ≥ 0 is at zero.',
          ),
        ],
        (s) {
          double a(double w) => s['F_0'] / s['m'] / sqrt(sq(sq(s['ω_0']) - sq(w)) + 4 * sq(s['β'] * w));
          final x = s['A'] * cos(s['ω'] * s.t - s['φ']), F = cos(s['ω'] * s.t);
          final wr = sqrt(max(0, sq(s['ω_0']) - 2 * sq(s['β']))), am = a(wr);
          s.wall(20, 60, 120);
          final px = 60 * x / am;
          s.spring(const Offset(20, 90), Offset(100 + px, 90), C.teal, 9, 8);
          s.block(Rect.fromLTWH(100 + px, 73, 34, 36), C.orange);
          s.ground(110, 20, 200);
          s.vec(Offset(117 + px, 58), F * 34, 0, C.red, label: 'F');
          final pl = s.plot(const Rect.fromLTWH(50, 150, 320, 110), 0, max(15.0, s['ω_0'] * 2), 0, am * 108, x: 'ω, rad/s', y: 'A, cm');
          pl.fn((w) => a(w) * 100, C.teal, n: 300, w: 2.3);
          pl.vline(s['ω_0'], C.dim, 'ω₀');
          pl.dot(s['ω'], s['A'] * 100, C.yellow, guides: true, label: fq(s['A'], 'm', 3));
          s.text(s.val('A'), const Offset(386, 22), align: 1, c: C.yellow, bold: true, size: 13);
          s.text('φ = ${fmt(deg(s['φ']), 3)}°', const Offset(386, 44), align: 1, c: C.violet, bold: true);
          final d = (s['ω'] - s['ω_0']).abs() / s['ω_0'];
          if (d < .1) s.text(tr('РЕЗОНАНС', 'RESONANCE'), const Offset(386, 66), align: 1, c: C.red, bold: true, size: 13);
        },
      ),
    ],
  ),
  Entry(
    'wv.params',
    Cat.waves,
    Level.basic,
    const Tx('Параметри на вълната', 'Wave parameters'),
    const Tx(
      'Честотата, периодът, дължината на вълната и скоростта са свързани: за един период вълната изминава една дължина на вълната.',
      'Frequency, period, wavelength and speed are linked: in one period the wave travels one wavelength.',
    ),
    formula: r'v = λ f',
    tags: 'честота период амплитуда дължина на вълната напречна transverse wavelength',
    src: ['up1:16'],
    cond: _lin,
    demos: [
      SceneDemo(
        [_amp(3, 5), p('f', 'честота', 'frequency', 'Hz', .5, .1, 2), p('v', 'скорост на вълната', 'wave speed', 'm/s', .5, .1, 2)],
        [
          o('T', 'период', 'period', 's', (v) => 1 / v['f']),
          o('λ', 'дължина на вълната', 'wavelength', 'm', (v) => v['v'] / v['f']),
          o('k', 'вълново число', 'wavenumber', 'rad/m', (v) => 2 * pi / v['λ']),
          o('ω', 'кръгова честота', 'angular frequency', 'rad/s', (v) => 2 * pi * v['f']),
        ],
        (v) => [
          law('Уравнение на бягаща вълна', 'Travelling wave equation', r'y(x,t) = A \sin(k x - ω t)'),
          st('Период', 'Period', r'T = \frac{1}{f}'),
          st('Дължина на вълната', 'Wavelength', r'λ = \frac{v}{f}'),
          st('Вълново число', 'Wavenumber', r'k = \frac{2π}{λ}'),
          st('Кръгова честота', 'Angular frequency', r'ω = 2 π f'),
        ],
        (s) {
          // 2 m от средата на 360 px.
          const m = 180.0, a = 16.0;
          final A = s['A'] * 100 * a, l = s['λ'] * m;
          final k = s['k'] / m, w = s['ω'];
          s.line(const Offset(20, 140), const Offset(385, 140), C.dim, 1);
          s.poly([for (var i = 0; i <= 260; i++) Offset(20 + i * 360 / 260, 140 - A * sin(k * i * 360 / 260 - w * s.t))], C.teal, w: 2.6);
          for (var i = 0; i <= 24; i++) {
            final x = i * 15.0;
            s.circle(Offset(20 + x, 140 - A * sin(k * x - w * s.t)), i == 8 ? 6 : 3, i == 8 ? C.orange : C.blue, fill: true);
          }
          s.line(Offset(140, 140 - A), Offset(140, 140 + A), C.orange, 1, true);
          s.dim(const Offset(10, 140), Offset(10, 140 - A), 'A');
          // Гребен, който се движи със скорост v.
          final x0 = ((w * s.t / k + l / 4) % l + l) % l;
          if (x0 + l < 360) s.dim(Offset(20 + x0, 134 - A), Offset(20 + x0 + l, 134 - A), 'λ = ${fq(s['λ'], 'm', 3)}');
          s.vec(const Offset(300, 40), 50, 0, C.yellow, label: 'v');
          s.text(s.val('T'), const Offset(20, 262), c: C.orange, bold: true);
          s.text(s.val('λ'), const Offset(140, 262), c: C.teal, bold: true);
          s.caption(tr('частиците трептят на място, придвижва се само вълната', 'particles oscillate in place; only the wave travels'));
        },
        title: const Tx('Напречна вълна', 'Transverse wave'),
      ),
    ],
  ),
  Entry(
    'wv.longitudinal',
    Cat.waves,
    Level.school,
    const Tx('Надлъжни и звукови вълни', 'Longitudinal and sound waves'),
    const Tx(
      'При надлъжните вълни частиците трептят по посока на разпространението – получават се сгъстявания и разреждания. Такъв е звукът.',
      'In longitudinal waves particles oscillate along the direction of travel, producing compressions and rarefactions. Sound is such a wave.',
    ),
    formula: r'v = \sqrt{\frac{γ R T}{M}}',
    tags: 'звук скорост на звука sound speed',
    src: ['up1:17'],
    cond: const Tx('Звук с малка амплитуда в сух въздух (идеален двуатомен газ).', 'Small-amplitude sound in dry air (ideal diatomic gas).'),
    demos: [
      SceneDemo(
        [p('f', 'честота', 'frequency', 'Hz', 440, 20, 20000, log: true), p('T', 'температура', 'temperature', 'K', 293.15, 230, 320)],
        [
          o('v', 'скорост на звука', 'speed of sound', 'm/s', (v) => sqrt(1.4 * K.r * v['T'] / .0289644)),
          o('λ', 'дължина на вълната', 'wavelength', 'm', (v) => v['v'] / v['f']),
        ],
        (v) => [
          CalcStep(
            const Tx('Скорост на звука във въздух', 'Speed of sound in air'),
            formula: r'v = \sqrt{\frac{γ R T}{M}}',
            vars: const {'γ': 1.4, 'M': .0289644},
            unit: 'm/s',
            note: const Tx('γ = 1,4; M = 0,0289644 kg/mol', 'γ = 1.4; M = 0.0289644 kg/mol'),
          ),
          st('Дължина на вълната', 'Wavelength', r'λ = \frac{v}{f}'),
        ],
        (s) {
          final l = 40 + 130 * clamp01(1 - log(s['f'] / 20) / log(1000)), k = 2 * pi / l, w = 2 * pi * .5;
          s.block(Rect.fromLTWH(14 + 5 * sin(-w * s.t), 60, 10, 110), C.orange);
          for (var i = 0; i < 48; i++) {
            for (var j = 0; j < 7; j++) {
              final x0 = 30 + i * 7.6 + (j.isOdd ? 3.8 : 0), x = x0 + l * .09 * sin(k * (x0 - 24) - w * s.t);
              s.circle(Offset(x, 68 + j * 16), i == 20 && j == 3 ? 4 : 1.9, i == 20 && j == 3 ? C.yellow : C.blue, fill: true);
            }
          }
          // Свръхналягането е ∝ −∂ξ/∂x.
          final pl = s.plot(const Rect.fromLTWH(30, 195, 355, 65), 0, 355, -1.1, 1.1, x: 'x', y: 'Δp');
          pl.fn((x) => -cos(k * (x + 6) - w * s.t), C.teal);
          s.text(s.val('v'), const Offset(12, 24), c: C.yellow, bold: true, size: 13);
          s.text(s.val('λ'), const Offset(388, 24), align: 1, c: C.teal, bold: true, size: 13);
          s.caption(tr('показано силно забавено', 'shown greatly slowed'));
        },
      ),
    ],
  ),
  Entry(
    'wv.superposition',
    Cat.waves,
    Level.school,
    const Tx('Суперпозиция и биения', 'Superposition and beats'),
    const Tx(
      'Вълните се наслагват чрез събиране на отклоненията. Две близки честоти дават периодично усилване и отслабване – биения.',
      'Waves combine by adding displacements. Two close frequencies give periodic strengthening and weakening – beats.',
    ),
    formula: r'f_b = |f_1 - f_2|',
    tags: 'биения beats interference наслагване',
    src: ['up1:16', 'up1:17'],
    cond: _lin,
    demos: [
      SceneDemo(
        [
          p('f_1', 'честота 1', 'frequency 1', 'Hz', 10, 2, 20),
          p('f_2', 'честота 2', 'frequency 2', 'Hz', 11, 2, 20),
          p('A_1', 'амплитуда 1', 'amplitude 1', '', 1, 0, 1),
          p('A_2', 'амплитуда 2', 'amplitude 2', '', 1, 0, 1),
        ],
        [
          o('f_b', 'честота на биенията', 'beat frequency', 'Hz', (v) => (v['f_1'] - v['f_2']).abs()),
          o('f_m', 'средна честота', 'mean frequency', 'Hz', (v) => (v['f_1'] + v['f_2']) / 2),
          o('A_max', 'максимална амплитуда', 'maximum amplitude', '', (v) => v['A_1'] + v['A_2']),
          o('A_min', 'минимална амплитуда', 'minimum amplitude', '', (v) => (v['A_1'] - v['A_2']).abs()),
        ],
        (v) => [
          law('Принцип на суперпозицията', 'Superposition principle', r'y = y_1 + y_2'),
          st('Честота на биенията', 'Beat frequency', r'f_b = |f_1 - f_2|'),
          st('Средна честота', 'Mean frequency', r'f_m = \frac{f_1 + f_2}{2}'),
          st('Максимална амплитуда', 'Maximum amplitude', r'A_{max} = A_1 + A_2'),
          st('Минимална амплитуда', 'Minimum amplitude', r'A_{min} = |A_1 - A_2|'),
        ],
        (s) {
          final t0 = s.t * .25;
          double y1(double t) => s['A_1'] * sin(2 * pi * s['f_1'] * t);
          double y2(double t) => s['A_2'] * sin(2 * pi * s['f_2'] * t);
          final a = s.plot(const Rect.fromLTWH(30, 35, 350, 45), 0, 2, -1.1, 1.1, y: 'y₁');
          a.fn((t) => y1(t + t0), C.blue, n: 400, w: 1.3);
          final b = s.plot(const Rect.fromLTWH(30, 105, 350, 45), 0, 2, -1.1, 1.1, y: 'y₂');
          b.fn((t) => y2(t + t0), C.orange, n: 400, w: 1.3);
          final c = s.plot(const Rect.fromLTWH(30, 175, 350, 85), 0, 2, -2.1, 2.1, x: 't, s', y: 'y₁ + y₂');
          double env(double t) => sqrt(sq(s['A_1']) + sq(s['A_2']) + 2 * s['A_1'] * s['A_2'] * cos(2 * pi * (s['f_1'] - s['f_2']) * t));
          c.fn((t) => env(t + t0), C.dim, w: 1);
          c.fn((t) => -env(t + t0), C.dim, w: 1);
          c.fn((t) => y1(t + t0) + y2(t + t0), C.teal, n: 500, w: 1.5);
          s.text(s.val('f_b'), const Offset(386, 16), align: 1, c: C.yellow, bold: true, size: 13);
        },
      ),
    ],
  ),
  Entry(
    'wv.standing',
    Cat.waves,
    Level.school,
    const Tx('Стоящи вълни и хармоници', 'Standing waves and harmonics'),
    const Tx(
      'Наслагването на две срещуположни вълни дава неподвижни възли и върхове. Струна, закрепена в двата края, трепти само на определени честоти.',
      'Two opposite waves add to fixed nodes and antinodes. A string fixed at both ends vibrates only at certain frequencies.',
    ),
    formula: r'f_n = \frac{n v}{2 L}',
    tags: 'струна възел хармоник string node harmonic music',
    src: ['up1:16', 'up1:17'],
    cond: const Tx('Идеална гъвкава струна с неподвижни краища.', 'Ideal flexible string with fixed ends.'),
    demos: [
      SceneDemo(
        [
          p('n', 'номер на хармоника', 'harmonic number', '', 3, 1, 8, integer: true),
          p('L', 'дължина', 'length', 'm', .65, .2, 2),
          p('F', 'опън', 'tension', 'N', 70, 5, 200),
          p('μ', 'линейна плътност', 'linear density', 'g/m', 1, .2, 10, scale: 1e-3),
        ],
        [
          o('v', 'скорост на вълната', 'wave speed', 'm/s', (v) => sqrt(v['F'] / v['μ'])),
          o('λ_n', 'дължина на вълната', 'wavelength', 'm', (v) => 2 * v['L'] / v['n']),
          o('f_1', 'основен тон', 'fundamental', 'Hz', (v) => v['v'] / (2 * v['L'])),
          o('f_n', 'честота на хармоника', 'harmonic frequency', 'Hz', (v) => v['n'] * v['f_1']),
        ],
        (v) => [
          st('Скорост по струната', 'Speed along the string', r'v = \sqrt{\frac{F}{μ}}'),
          st('Дължина на вълната', 'Wavelength', r'λ_n = \frac{2 L}{n}'),
          st('Основен тон', 'Fundamental', r'f_1 = \frac{v}{2 L}'),
          st('Честота на n-тия хармоник', 'Frequency of the n-th harmonic', r'f_n = n f_1'),
        ],
        (s) {
          final n = s['n'].round(), w = 3.2 + n * .5, k = n * pi / 340;
          for (final (y, f, c, l) in [
            (60.0, (double x) => sin(k * x - w * s.t) / 2, C.blue, '→'),
            (110.0, (double x) => sin(k * x + w * s.t) / 2, C.orange, '←'),
          ]) {
            s.poly([for (var i = 0; i <= 170; i++) Offset(30 + i * 2, y - 26 * f(i * 2.0))], c, w: 1.4);
            s.text(l, Offset(18, y), align: 0, c: c, bold: true, size: 14);
          }
          const y0 = 195.0;
          for (final q in [1.0, -1.0]) {
            s.poly([for (var i = 0; i <= 170; i++) Offset(30 + i * 2, y0 - 42 * q * sin(k * i * 2))], C.grid, w: 1);
          }
          s.poly([for (var i = 0; i <= 170; i++) Offset(30 + i * 2, y0 - 42 * sin(k * i * 2) * cos(w * s.t))], C.teal, w: 3);
          for (var i = 0; i <= n; i++) {
            s.circle(Offset(30 + 340 * i / n, y0), 4.5, C.red, fill: true);
          }
          s.text(tr('● възли', '● nodes'), const Offset(30, 256), c: C.red);
          s.text('n = $n   ${s.val('f_n')}', const Offset(200, 20), align: 0, c: C.yellow, bold: true, size: 14);
          s.text(s.val('λ_n'), const Offset(370, 256), align: 1, c: C.teal);
        },
      ),
    ],
  ),
  Entry(
    'wv.reflection',
    Cat.waves,
    Level.school,
    const Tx('Отражение и преминаване на вълни', 'Reflection and transmission of waves'),
    const Tx(
      'На границата между две среди част от вълната се отразява. Ако втората среда е „по-тежка“, отразеният импулс се обръща.',
      'At a boundary part of the wave is reflected. If the second medium is “heavier”, the reflected pulse is inverted.',
    ),
    formula: r'r = \frac{v_2 - v_1}{v_2 + v_1}',
    tags: 'граница импулс pulse boundary impedance',
    src: ['up1:16', 'feyn:I-49'],
    cond: const Tx('Две свързани струни с еднакъв опън.', 'Two joined strings under equal tension.'),
    demos: [
      SceneDemo(
        [
          p('μ_1', 'линейна плътност 1', 'linear density 1', 'g/m', 1, .2, 10, scale: 1e-3),
          p('μ_2', 'линейна плътност 2', 'linear density 2', 'g/m', 4, .2, 100, scale: 1e-3, log: true),
          p('F', 'опън', 'tension', 'N', 10, 1, 50),
        ],
        [
          o('v_1', 'скорост в 1', 'speed in 1', 'm/s', (v) => sqrt(v['F'] / v['μ_1'])),
          o('v_2', 'скорост във 2', 'speed in 2', 'm/s', (v) => sqrt(v['F'] / v['μ_2'])),
          o('r', 'коефициент на отражение', 'reflection coefficient', '', (v) => (v['v_2'] - v['v_1']) / (v['v_2'] + v['v_1'])),
          o('t', 'коефициент на преминаване', 'transmission coefficient', '', (v) => 2 * v['v_2'] / (v['v_1'] + v['v_2'])),
          o('R', 'отразена енергия', 'reflected energy fraction', '', (v) => sq(v['r'])),
        ],
        (v) => [
          st('Скорост в първата струна', 'Speed in the first string', r'v_1 = \sqrt{\frac{F}{μ_1}}'),
          st('Скорост във втората', 'Speed in the second', r'v_2 = \sqrt{\frac{F}{μ_2}}'),
          st(
            'Коефициент на отражение',
            'Reflection coefficient',
            r'r = \frac{v_2 - v_1}{v_2 + v_1}',
            v['r'] < 0 ? 'Отрицателен знак: импулсът се обръща.' : 'Положителен знак: импулсът не се обръща.',
            v['r'] < 0 ? 'Negative sign: the pulse is inverted.' : 'Positive sign: the pulse is not inverted.',
          ),
          st('Коефициент на преминаване', 'Transmission coefficient', r't = \frac{2 v_2}{v_1 + v_2}'),
          st('Отразен дял от енергията', 'Reflected energy fraction', r'R = r^2'),
        ],
        (s) {
          final q = s['v_2'] / s['v_1'], t = cyc(s.t, 6), x0 = 40 + 70 * t; // импулсът стига границата (x = 200) при t = 160/70
          double g(double x) => exp(-sq(x / 15));
          double y(double x) {
            if (x <= 200) return g(x - x0) + s['r'] * g((400 - x) - x0);
            return s['t'] * g((x - 200) / q - (x0 - 200));
          }

          s.poly([for (var i = 0; i <= 100; i++) Offset(i * 2, 150 - 60 * y(i * 2))], C.teal, w: 1.5 + 1.2 * pow(s['μ_1'] / 1e-3, .3));
          s.poly([for (var i = 0; i <= 200; i++) Offset(200 + i * 1.0, 150 - 60 * y(200.0 + i))], C.orange, w: 1.5 + 1.2 * pow(s['μ_2'] / 1e-3, .3));
          s.line(const Offset(200, 60), const Offset(200, 240), C.dim, 1, true);
          s.text('${s.val('r')}   ${s.val('t')}', const Offset(200, 24), align: 0, bold: true, size: 13, c: C.yellow);
          s.text('v₁ = ${fq(s['v_1'], 'm/s', 3)}', const Offset(20, 262), c: C.teal);
          s.text('v₂ = ${fq(s['v_2'], 'm/s', 3)}', const Offset(380, 262), align: 1, c: C.orange);
        },
      ),
    ],
  ),
  Entry(
    'wv.refraction',
    Cat.waves,
    Level.school,
    const Tx('Пречупване на вълни (принцип на Хюйгенс)', 'Refraction of waves (Huygens’ principle)'),
    const Tx(
      'При преминаване в среда с друга скорост фронтът на вълната се завърта, а честотата остава същата.',
      'On entering a medium with a different speed the wavefront turns, while the frequency stays the same.',
    ),
    formula: r'\frac{\sin θ_1}{v_1} = \frac{\sin θ_2}{v_2}',
    tags: 'рефракция хюйгенс huygens wavefront',
    src: ['up3:1'],
    cond: const Tx('Плоски вълни и плоска граница.', 'Plane waves and a flat boundary.'),
    demos: [
      SceneDemo(
        [
          ang('θ_1', 'ъгъл на падане', 'angle of incidence', 40, 0, 80),
          p('v_1', 'скорост в среда 1', 'speed in medium 1', 'm/s', 3, 1, 5),
          p('v_2', 'скорост в среда 2', 'speed in medium 2', 'm/s', 2, 1, 5),
          p('f', 'честота', 'frequency', 'Hz', 2, .5, 5),
        ],
        [
          o('q', 'синус на ъгъла на пречупване', 'sine of the refraction angle', '', (v) => sin(v['θ_1']) * v['v_2'] / v['v_1']),
          o('θ_2', 'ъгъл на пречупване', 'refraction angle', '°', (v) => v['q'] <= 1 ? asin(v['q']) : pi / 2),
          o('λ_1', 'дължина в среда 1', 'wavelength in 1', 'm', (v) => v['v_1'] / v['f']),
          o('λ_2', 'дължина в среда 2', 'wavelength in 2', 'm', (v) => v['v_2'] / v['f']),
        ],
        (v) => [
          st('Синус на пречупения ъгъл', 'Sine of the refracted angle', r'q = \frac{v_2}{v_1} \sin θ_1'),
          if (v['q'] <= 1)
            st('Ъгъл на пречупване', 'Refraction angle', r'θ_2 = \arcsin q')
          else
            law('Пълно отражение', 'Total reflection', r'q > 1', 'Няма пречупена вълна.', 'There is no refracted wave.'),
          st('Дължина на вълната в 1', 'Wavelength in 1', r'λ_1 = \frac{v_1}{f}'),
          st('Дължина на вълната в 2', 'Wavelength in 2', r'λ_2 = \frac{v_2}{f}', 'Честотата не се променя.', 'The frequency does not change.'),
        ],
        (s) {
          s.rect(const Rect.fromLTRB(0, 150, 400, 300), C.blue.withValues(alpha: .14), fill: true);
          s.line(const Offset(0, 150), const Offset(400, 150), C.line, 2);
          const u = 26.0; // px за 1 m
          final a = s['θ_1'], b = s['θ_2'], ph = s.t * .5 * 1.0, tot = s['q'] > 1;
          void fronts(double th, double l, bool up, Color c) {
            // Фронтовете са ⟂ на посоката (sin θ, cos θ); фазата съвпада на границата.
            final d = Offset(sin(th), cos(th)), n = Offset(cos(th), -sin(th));
            s.canvas.save();
            s.canvas.clipRect(up ? const Rect.fromLTRB(0, 0, 400, 150) : const Rect.fromLTRB(0, 150, 400, 300));
            for (var i = -24; i < 24; i++) {
              final q = const Offset(200, 150) + d * ((i + ph % 1) * l * u);
              s.line(q - n * 420, q + n * 420, c.withValues(alpha: .75), 1.6);
            }
            s.canvas.restore();
          }

          fronts(a, s['λ_1'], true, C.teal);
          if (!tot) fronts(b, s['λ_2'], false, C.orange);
          const o0 = Offset(200, 150);
          s.line(const Offset(200, 40), const Offset(200, 260), C.dim, 1, true);
          s.arrow(o0 - Offset(sin(a), cos(a)) * 110, o0, C.yellow, w: 3);
          if (!tot) s.arrow(o0, o0 + Offset(sin(b), cos(b)) * 110, C.yellow, w: 3);
          s.angle(o0, 44, pi / 2, pi / 2 + a, 'θ₁');
          if (!tot) s.angle(o0, 44, -pi / 2, -pi / 2 + b, 'θ₂');
          s.text(
            tot ? tr('пълно отражение', 'total reflection') : 'θ₂ = ${fmt(deg(b), 3)}°',
            const Offset(388, 282),
            align: 1,
            c: C.yellow,
            bold: true,
            size: 13,
          );
        },
      ),
    ],
  ),
  Entry(
    'wv.interference',
    Cat.waves,
    Level.school,
    const Tx('Интерференция на вълни', 'Interference of waves'),
    const Tx(
      'Две кохерентни вълни се усилват, където разликата в пътищата е цяло число дължини на вълната, и се гасят при половин дължина повече.',
      'Two coherent waves reinforce where the path difference is a whole number of wavelengths and cancel at half a wavelength more.',
    ),
    formula: r'Δr = n λ',
    tags: 'кохерентни усилване гасене ripple tank constructive destructive',
    src: ['up3:3', 'up1:16'],
    cond: const Tx('Два синфазни точкови източника с еднаква честота.', 'Two in-phase point sources of equal frequency.'),
    demos: [
      SceneDemo(
        [
          p('d', 'разстояние между източниците', 'source separation', 'cm', 6, 2, 12, scale: .01),
          p('λ', 'дължина на вълната', 'wavelength', 'cm', 2, 1, 5, scale: .01),
          p('x', 'положение на точката x', 'point position x', 'cm', 5, -10, 10, scale: .01),
          p('y', 'положение на точката y', 'point position y', 'cm', 9, 2, 13, scale: .01),
        ],
        [
          o('r_1', 'път 1', 'path 1', 'm', (v) => sqrt(sq(v['x'] + v['d'] / 2) + sq(v['y']))),
          o('r_2', 'път 2', 'path 2', 'm', (v) => sqrt(sq(v['x'] - v['d'] / 2) + sq(v['y']))),
          o('Δr', 'разлика в пътищата', 'path difference', 'm', (v) => (v['r_1'] - v['r_2']).abs()),
          o('n', 'разлика в дължини на вълната', 'difference in wavelengths', '', (v) => v['Δr'] / v['λ']),
          o('k', 'относителна амплитуда', 'relative amplitude', '', (v) => cos(pi * v['n']).abs()),
        ],
        (v) => [
          st('Път от източник 1', 'Path from source 1', r'r_1 = \sqrt{(x + \frac{d}{2})^2 + y^2}'),
          st('Път от източник 2', 'Path from source 2', r'r_2 = \sqrt{(x - \frac{d}{2})^2 + y^2}'),
          st('Разлика в пътищата', 'Path difference', r'Δr = |r_1 - r_2|'),
          st(
            'В дължини на вълната',
            'In wavelengths',
            r'n = \frac{Δr}{λ}',
            'Цяло n – максимум, полуцяло – минимум.',
            'Integer n – maximum, half-integer – minimum.',
          ),
          st('Относителна амплитуда', 'Relative amplitude', r'k = |\cos(π n)|'),
        ],
        (s) {
          const u = 1900.0;
          final a = Offset(200 - s['d'] / 2 * u, 20), b = Offset(200 + s['d'] / 2 * u, 20), l = s['λ'] * u, ph = s.t * .8;
          s.field(const Rect.fromLTRB(0, 0, 400, 300), (x, y) {
            final q = Offset(x, y);
            return signed((sin(2 * pi * ((q - a).distance / l - ph)) + sin(2 * pi * ((q - b).distance / l - ph))) / 2);
          }, step: min(8, l / 4));
          s.ball(a, 6, C.orange);
          s.ball(b, 6, C.orange);
          final q = Offset(200 + s['x'] * u, 20 + s['y'] * u);
          s.line(a, q, C.text, 1);
          s.line(b, q, C.text, 1);
          s.circle(q, 4 + 7 * s['k'], C.yellow, fill: true);
          s.rect(const Rect.fromLTRB(4, 272, 396, 298), C.bg.withValues(alpha: .8), fill: true, round: 5);
          s.text('Δr / λ = ${fmt(s['n'], 3)}', const Offset(14, 285), c: C.yellow, bold: true, size: 13);
          s.text(
            s['k'] > .9
                ? tr('усилване', 'constructive')
                : (s['k'] < .1 ? tr('гасене', 'destructive') : tr('амплитуда ${fmt(s['k'] * 100, 2)} %', 'amplitude ${fmt(s['k'] * 100, 2)} %')),
            const Offset(386, 285),
            align: 1,
            bold: true,
          );
        },
      ),
    ],
  ),
  Entry(
    'wv.diffraction',
    Cat.waves,
    Level.school,
    const Tx('Дифракция на вълни', 'Diffraction of waves'),
    const Tx(
      'Вълната заобикаля препятствия и се разширява след процеп. Ефектът е силен, когато процепът е сравним с дължината на вълната.',
      'A wave bends around obstacles and spreads after a slit. The effect is strong when the slit is comparable to the wavelength.',
    ),
    formula: r'\sin θ = \frac{λ}{a}',
    tags: 'процеп хюйгенс slit huygens',
    src: ['up3:4', 'hecht:10'],
    cond: const Tx('Далечна зона (Фраунхофер); θ е първият минимум.', 'Far field (Fraunhofer); θ is the first minimum.'),
    limits: const Tx(
      'Картината се получава чрез сумиране на вторични вълни от процепа (числен Хюйгенс–Френел).',
      'The picture is obtained by summing secondary waves from the slit (numerical Huygens–Fresnel).',
    ),
    demos: [
      SceneDemo(
        [
          p('a', 'ширина на процепа', 'slit width', 'cm', 4, .5, 10, scale: .01),
          p('λ', 'дължина на вълната', 'wavelength', 'cm', 2, 1, 4, scale: .01),
        ],
        [
          o('q', 'отношение λ/a', 'ratio λ/a', '', (v) => v['λ'] / v['a']),
          o('θ', 'ъгъл на първия минимум', 'first-minimum angle', '°', (v) => v['q'] < 1 ? asin(v['q']) : pi / 2),
        ],
        (v) => [
          st('Отношение на дължината към процепа', 'Wavelength-to-slit ratio', r'q = \frac{λ}{a}'),
          if (v['q'] < 1)
            st('Първи минимум', 'First minimum', r'θ = \arcsin q')
          else
            law(
              'Процепът е по-малък от λ',
              'The slit is narrower than λ',
              r'a < λ',
              'Вълната се разпространява във всички посоки след процепа.',
              'The wave spreads in all directions behind the slit.',
            ),
        ],
        (s) {
          const u = 1500.0;
          final l = s['λ'] * u, a = s['a'] * u, ph = s.t * .8;
          final n = max(3, a / l * 6).round();
          const w = 67, h = 32, g = 6.0;
          // Комплексна амплитуда зад процепа (сума от вторични източници).
          final fld = memo(
            'diff',
            [l, a],
            () => [
              for (var j = 0; j <= h; j++)
                for (var i = 0; i <= w; i++)
                  () {
                    final x = i * g, y = 110 + j * g;
                    var re = 0.0, im = 0.0;
                    for (var k = 0; k < n; k++) {
                      final r = sqrt(sq(x - 200 - a * ((k + .5) / n - .5)) + sq(y - 104)), c = (y - 104) / r / sqrt(r);
                      re += c * cos(2 * pi * r / l);
                      im += c * sin(2 * pi * r / l);
                    }
                    final m = 1 / n * sqrt(60) * min(2.2, a / l + .3);
                    return (re * m, im * m);
                  }(),
            ],
          );
          s.field(const Rect.fromLTRB(0, 0, 400, 100), (x, y) => signed(sin(2 * pi * ((y - 104) / l - ph)) * .8), step: l / 6);
          final cp = cos(2 * pi * ph), sp = sin(2 * pi * ph);
          s.field(const Rect.fromLTRB(0, 110, 400, 300), (x, y) {
            final e = fld[((y - 110) / g).round().clamp(0, h) * (w + 1) + (x / g).round().clamp(0, w)];
            return signed(e.$2 * cp - e.$1 * sp);
          }, step: g);
          s.block(Rect.fromLTRB(0, 100, 200 - a / 2, 108), C.steel);
          s.block(Rect.fromLTRB(200 + a / 2, 100, 400, 108), C.steel);
          if (s['q'] < 1) {
            for (final d in [-1.0, 1.0]) {
              s.line(const Offset(200, 104), const Offset(200, 104) + Offset(d * sin(s['θ']), cos(s['θ'])) * 240, C.yellow, 1.3, true);
            }
          }
          s.rect(const Rect.fromLTRB(4, 272, 396, 298), C.bg.withValues(alpha: .8), fill: true, round: 5);
          s.text('λ / a = ${fmt(s['q'], 3)}', const Offset(14, 285), c: C.yellow, bold: true, size: 13);
          s.text('θ = ${fmt(deg(s['θ']), 3)}°', const Offset(386, 285), align: 1, bold: true, c: C.yellow, size: 13);
        },
      ),
    ],
  ),
  Entry(
    'wv.doppler',
    Cat.waves,
    Level.school,
    const Tx('Ефект на Доплер', 'Doppler effect'),
    const Tx(
      'При приближаване на източника или наблюдателя приеманата честота расте, при отдалечаване – намалява.',
      'The received frequency rises when source and observer approach and drops when they recede.',
    ),
    formula: r"f' = f \frac{v + v_o}{v - v_s}",
    tags: 'сирена радар звук siren radar mach',
    src: ['up1:17'],
    cond: const Tx(
      'Движение по правата между източника и наблюдателя; среда в покой; положителни скорости – приближаване.',
      'Motion along the line joining source and observer; medium at rest; positive speeds mean approach.',
    ),
    limits: const Tx(
      'За източник под скоростта на звука. За светлина важи релативистична формула.',
      'For a source slower than sound. Light needs the relativistic formula.',
    ),
    demos: [
      SceneDemo(
        [
          p('f', 'честота на източника', 'source frequency', 'Hz', 500, 50, 2000),
          p('v_s', 'скорост на източника към наблюдателя', 'source speed toward the observer', 'm/s', 100, -300, 300),
          p('v_o', 'скорост на наблюдателя към източника', 'observer speed toward the source', 'm/s', 0, -100, 100),
          p('v', 'скорост на звука', 'speed of sound', 'm/s', 343, 320, 360),
        ],
        [
          o('f_o', 'приемана честота', 'received frequency', 'Hz', (v) => v['f'] * (v['v'] + v['v_o']) / (v['v'] - v['v_s'])),
          o('λ', 'дължина на вълната пред източника', 'wavelength ahead of the source', 'm', (v) => (v['v'] - v['v_s']) / v['f']),
        ],
        (v) => [
          st('Дължина на вълната пред източника', 'Wavelength ahead of the source', r'λ = \frac{v - v_s}{f}'),
          st(
            'Приемана честота',
            'Received frequency',
            r'f_o = f \frac{v + v_o}{v - v_s}',
            v['f_o'] > v['f'] ? 'По-високият тон означава приближаване.' : 'По-ниският тон означава отдалечаване.',
            v['f_o'] > v['f'] ? 'A higher pitch means approach.' : 'A lower pitch means recession.',
          ),
        ],
        (s) {
          const c = 70.0, T = .45; // px/s и период на фронтовете
          final m = s['v_s'] / s['v'], t = cyc(s.t, 5) + .01, x0 = 180 - m * c * 2.5;
          double xs(double q) => x0 + m * c * q;
          for (var i = 0; i * T <= t + 6; i++) {
            final te = (t / T).floor() * T - i * T;
            if (te < -4) break;
            s.circle(Offset(xs(te), 140), c * (t - te), C.teal.withValues(alpha: .8 * clamp01(1.3 - (t - te) / 4)), w: 1.7);
          }
          s.ball(Offset(xs(t), 140), 9, C.red);
          s.vec(Offset(xs(t), 118), m * 60, 0, C.red, label: 'v_s');
          final ox = 345 - s['v_o'] / s['v'] * c * (t - 2.5);
          s.ball(Offset(ox, 140), 9, C.blue);
          if (s['v_o'] != 0) s.vec(Offset(ox, 118), -s['v_o'] / s['v'] * 60, 0, C.blue, label: 'v_o');
          final r = s['f_o'] / s['f'], a = s.plot(const Rect.fromLTWH(30, 232, 150, 34), 0, 1, -1.1, 1.1, y: tr('излъчено', 'emitted'));
          a.fn((x) => sin(2 * pi * (4 * x - s.t * 2)), C.red);
          final b = s.plot(const Rect.fromLTWH(225, 232, 150, 34), 0, 1, -1.1, 1.1, y: tr('прието', 'received'));
          b.fn((x) => sin(2 * pi * r * (4 * x - s.t * 2)), C.blue, n: 260);
          s.text(s.val('f_o'), const Offset(200, 22), align: 0, c: C.yellow, bold: true, size: 14);
        },
      ),
    ],
  ),
  Entry(
    'wv.pipe',
    Cat.waves,
    Level.school,
    const Tx('Акустичен резонанс в тръба', 'Acoustic resonance in a pipe'),
    const Tx(
      'Въздушният стълб трепти силно само на честоти, при които в тръбата се образува стояща вълна.',
      'An air column vibrates strongly only at frequencies that form a standing wave in the pipe.',
    ),
    formula: r'f_n = \frac{n v}{2 L}',
    tags: 'орган флейта кларинет organ flute clarinet open closed',
    src: ['up1:17'],
    cond: const Tx('Тънка тръба; крайната поправка е пренебрегната.', 'Narrow pipe; end correction neglected.'),
    demos: [
      SceneDemo(
        [
          p('L', 'дължина на тръбата', 'pipe length', 'm', .5, .1, 3),
          p('n', 'номер на модата', 'mode number', '', 2, 1, 5, integer: true),
          p('v', 'скорост на звука', 'speed of sound', 'm/s', 343, 320, 360),
        ],
        [
          o('f_o', 'отворена в двата края', 'open at both ends', 'Hz', (v) => v['n'] * v['v'] / (2 * v['L'])),
          o('f_z', 'затворена в единия край', 'closed at one end', 'Hz', (v) => (2 * v['n'] - 1) * v['v'] / (4 * v['L'])),
        ],
        (v) => [
          st('Отворена тръба', 'Open pipe', r'f_o = \frac{n v}{2 L}', 'Всички хармоници са възможни.', 'All harmonics are possible.'),
          st('Затворена тръба', 'Closed pipe', r'f_z = \frac{(2 n - 1) v}{4 L}', 'Само нечетните хармоници.', 'Only odd harmonics.'),
        ],
        (s) {
          final n = s['n'].round(), c = cos(s.t * 4);
          void tube(double y, bool closed, String key) {
            final k = closed ? (2 * n - 1) * pi / 2 / 320 : n * pi / 320;
            s.rect(Rect.fromLTRB(40, y, 360, y + 60), C.bg2, fill: true);
            for (var i = 0; i < 64; i++) {
              for (var j = 0; j < 4; j++) {
                final x = i * 5.0 + 2.5 + (j.isOdd ? 2 : 0), d = cos(k * x) * c * 7;
                s.circle(Offset(40 + x + d, y + 9 + j * 14), 1.5, C.blue, fill: true);
              }
            }
            for (final q in [1.0, -1.0]) {
              s.poly(
                [for (var i = 0; i <= 160; i++) Offset(40 + i * 2, y + 30 - 24 * q * cos(k * i * 2))],
                C.yellow.withValues(alpha: q * c > 0 ? 1 : .35),
                w: 1.6,
              );
            }
            s.line(Offset(40, y), Offset(360, y), C.line, 4);
            s.line(Offset(40, y + 60), Offset(360, y + 60), C.line, 4);
            if (closed) s.line(Offset(360, y), Offset(360, y + 60), C.line, 4);
            s.text(
              '${closed ? tr('затворена', 'closed') : tr('отворена', 'open')}: f = ${fq(s[key], 'Hz', 4)}',
              Offset(200, y - 14),
              align: 0,
              c: C.teal,
              bold: true,
            );
          }

          tube(60, false, 'f_o');
          tube(180, true, 'f_z');
          s.caption(tr('жълтата линия е отместването на въздуха', 'the yellow line is the air displacement'));
        },
      ),
    ],
  ),
  Entry(
    'wv.spl',
    Cat.waves,
    Level.school,
    const Tx('Ниво на звуково налягане', 'Sound pressure level'),
    const Tx(
      'Ухото възприема звука приблизително логаритмично, затова нивото се измерва в децибели. При удвояване на разстоянието от точков източник то пада с 6 dB.',
      'The ear perceives sound roughly logarithmically, so the level is measured in decibels. Doubling the distance from a point source lowers it by 6 dB.',
    ),
    formula: r'L_p = 20 \lg \frac{p}{p_0}',
    tags: 'децибел шум decibel loudness интензитет',
    src: ['up1:17', 'kundert'],
    cond: const Tx('Точков източник в свободно поле; p₀ = 20 µPa; ρc = 413 Pa·s/m.', 'Point source in free field; p₀ = 20 µPa; ρc = 413 Pa·s/m.'),
    demos: [
      SceneDemo(
        [p('P', 'акустична мощност', 'acoustic power', 'W', .01, 1e-6, 10, log: true), p('r', 'разстояние', 'distance', 'm', 2, .5, 100, log: true)],
        [
          o('I', 'интензитет', 'intensity', 'W/m²', (v) => v['P'] / (4 * pi * sq(v['r']))),
          o('p', 'звуково налягане', 'sound pressure', 'Pa', (v) => sqrt(v['I'] * 413)),
          o('L_p', 'ниво', 'level', 'dB', (v) => 20 * log(v['p'] / 20e-6) / log(10)),
        ],
        (v) => [
          st('Интензитет', 'Intensity', r'I = \frac{P}{4 π r^2}'),
          CalcStep(
            const Tx('Ефективно звуково налягане', 'RMS sound pressure'),
            formula: r'p = \sqrt{I Z}',
            vars: const {'Z': 413},
            unit: 'Pa',
            note: const Tx('Z = ρc ≈ 413 Pa·s/m при 20 °C', 'Z = ρc ≈ 413 Pa·s/m at 20 °C'),
          ),
          CalcStep(
            const Tx('Ниво на звуковото налягане', 'Sound pressure level'),
            formula: r'L_p = 20 \lg(\frac{p}{p_0})',
            vars: const {'p_0': 20e-6},
            unit: 'dB',
          ),
        ],
        (s) {
          const c = Offset(60, 130);
          for (var i = 0; i < 9; i++) {
            final r = (i * 26 + s.t * 40) % 234;
            s.canvas.drawArc(
              Rect.fromCircle(center: c, radius: r),
              -.6,
              1.2,
              false,
              Paint()
                ..color = C.teal.withValues(alpha: .9 * (1 - r / 240))
                ..style = PaintingStyle.stroke
                ..strokeWidth = 2,
            );
          }
          s.block(const Rect.fromLTRB(34, 105, 56, 155), C.orange);
          final x = 90 + 145 * clamp01(log(s['r'] / .5) / log(200));
          s.ball(Offset(x, 130), 10, C.blue);
          s.dim(Offset(60, 175), Offset(x, 175), 'r = ${fq(s['r'], 'm', 3)}');
          final l = s['L_p'];
          s.rect(const Rect.fromLTRB(320, 40, 344, 250), C.bg2, fill: true, round: 6);
          s.rect(Rect.fromLTRB(320, 250 - 210 * clamp01(l / 140), 344, 250), l > 120 ? C.red : (l > 85 ? C.orange : C.green), fill: true, round: 6);
          for (final (d, n) in [(20, tr('шепот', 'whisper')), (60, tr('разговор', 'talk')), (85, tr('риск', 'risk')), (120, tr('болка', 'pain'))]) {
            s.line(Offset(316, 250 - 210 * d / 140), Offset(348, 250 - 210 * d / 140), C.dim, 1);
            s.text('$n $d', Offset(312, 250 - 210 * d / 140), align: 1, size: 9.5, c: C.dim);
          }
          s.text(s.val('L_p'), const Offset(12, 24), c: C.yellow, bold: true, size: 15);
          s.text(s.val('I'), const Offset(12, 48), c: C.teal);
        },
      ),
    ],
  ),
];
