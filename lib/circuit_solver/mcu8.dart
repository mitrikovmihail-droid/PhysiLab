import 'engine.dart';

enum Mcu8 {
  pic16('pic16f84a', 'PIC16F84A', 256, 32768, 100),
  pic18('pic18f452', 'PIC18F452', 1024, 16384, 500),
  avr('atmega328p', 'ATmega328P', 256, 16384, 500);

  const Mcu8(this.id, this.name, this.ticks, this.divisor, this.hz);
  final String id, name;
  final int ticks, divisor, hz;
}

/// Explicitly limited teaching routines, no instruction decoding.
/// Six terminals: supply, return, sensor/logic input, enable, LED, mirror.
class Teaching8 extends DeviceModel {
  const Teaching8(this.chip);
  final Mcu8 chip;
  @override
  int get pins => 6;
  // powered, captured ADC or RA2 bit, high counts, phase, enable, LED,
  // sample number, timer register, compare register.
  @override
  int get stateSize => 9;

  double _bit(double input, double v, double prev) => input >= .7 * v
      ? 1
      : input <= .3 * v
      ? 0
      : prev;

  @override
  bool transition(Ctx c, Dev d) {
    final g = c.v(d.n[1]), v = c.v(d.n[0]) - g, s = d.s;
    final was = s[0], enable = s[4], led = s[5];
    if (v < 4.5 - 1e-9 || v > 5.5 + 1e-9) {
      s.fillRange(0, s.length, 0);
      return was != 0;
    }
    s[0] = 1;
    final frequency = d['f'], steps = chip.ticks;
    final tick = (c.t * frequency * steps + 1e-8).floor(), phase = tick % steps;
    final period = 1 + tick ~/ steps;
    final a = c.v(d.n[2]) - g;
    s[3] = phase.toDouble();
    s[4] = _bit(c.v(d.n[3]) - g, v, enable);
    s[7] = (chip == Mcu8.pic18 ? phase ~/ 4 : phase).toDouble();
    if (chip == Mcu8.pic16) {
      s[1] = _bit(a, v, s[1]);
      // GPIO from TMR0 bit 7, with optional inversion. No ADC or PWM peripheral.
      s[5] = s[4] == 1 && ((phase >= 128) != (s[1] == 1)) ? 1 : 0;
    } else {
      if (c.dc || s[6] != period) {
        final code = (1024 * a / v).floor().clamp(0, 1023);
        s[6] = period.toDouble();
        s[1] = code.toDouble();
        if (chip == Mcu8.pic18) {
          s[8] = s[2] = code.toDouble();
        } else {
          // Fast PWM mode 3, non-inverting. Disconnect OC0A for true zero.
          s[8] = (code >> 2).toDouble();
          s[2] = code == 0 ? 0 : s[8] + 1;
        }
      }
      s[5] = s[4] == 1 && phase < s[2] ? 1 : 0;
    }
    return was != 1 || enable != s[4] || led != s[5];
  }

  void _ports(Dev d, void Function(int, int, double) branch) {
    branch(2, 1, 1e-7);
    branch(3, 1, 1e-7);
    final y = d.s[0] == 1 ? 1 / 50 : 1e-10;
    branch(4, d.s[5] == 1 ? 0 : 1, y);
    branch(5, d.s[4] == 1 ? 0 : 1, y);
  }

  @override
  void stamp(Ctx c, Dev d) => _ports(d, (k, r, y) => c.g(d.n[k], d.n[r], y));
  @override
  void currents(Ctx c, Dev d, List<double> out) => _ports(d, (k, r, y) {
    out[k] = y * (c.v(d.n[k]) - c.v(d.n[r]));
    out[r] -= out[k];
  });
}
