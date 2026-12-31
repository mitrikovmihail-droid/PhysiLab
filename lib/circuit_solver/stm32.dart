import 'engine.dart';

/// Fixed teaching program, not a CPU emulator. Both supply domains share a
/// reference. GPIO loads are charged to the same rails as the rest of the board.
class Stm32Pwm extends DeviceModel {
  const Stm32Pwm();
  @override
  int get pins => 6;
  // Enabled, ADC1_DR, TIM2_CCR2, TIM2_CNT, IDR2, PA1, period+1.
  @override
  int get stateSize => 7;
  static int sample(double v, double reference) => (4096 * v / reference).floor().clamp(0, 4095);
  static int counter(double seconds, double f) => (seconds * f * 256 + 1e-8).floor() & 255;

  @override
  bool transition(Ctx c, Dev d) {
    final s = d.s, ground = c.v(d.n[1]), supply = c.v(d.n[0]) - ground;
    final last = s[0], lastPin = s[4], lastPwm = s[5];
    if (supply < 3 - 1e-9 || supply > 3.6 + 1e-9) {
      s.fillRange(0, s.length, 0);
      return last != 0;
    }
    s[0] = 1;
    final period = (c.t * d['f'] + 1e-10).floor() + 1;
    if (period != s[6] || c.dc) {
      s[1] = sample(c.v(d.n[2]) - ground, supply).toDouble();
      s[2] = (s[1].toInt() >> 4).toDouble();
      s[6] = period.toDouble();
    }
    s[3] = counter(c.t, d['f']).toDouble();
    final input = c.v(d.n[3]) - ground;
    if (input >= .7 * supply) s[4] = 1;
    if (input <= .3 * supply) s[4] = 0;
    s[5] = s[4] == 1 && s[3] < s[2] ? 1 : 0;
    return last != s[0] || lastPin != s[4] || lastPwm != s[5];
  }

  int rail(Dev d, int k) => d.s[k == 4 ? 5 : 4] == 1 ? 0 : 1;
  double conductance(Dev d, int k) => k < 4
      ? 1e-7
      : d.s[0] == 1
      ? 1 / 50
      : 1e-10;
  @override
  void stamp(Ctx c, Dev d) {
    for (var k = 2; k < 6; k++) {
      c.g(d.n[k], d.n[k < 4 ? 1 : rail(d, k)], conductance(d, k));
    }
  }

  @override
  void currents(Ctx c, Dev d, List<double> out) {
    for (var k = 2; k < 6; k++) {
      final ref = k < 4 ? 1 : rail(d, k);
      out[k] = conductance(d, k) * (c.v(d.n[k]) - c.v(d.n[ref]));
      out[ref] -= out[k];
    }
  }
}
