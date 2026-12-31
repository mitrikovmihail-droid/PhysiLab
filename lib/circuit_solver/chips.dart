import 'dart:math' as math;

import 'engine.dart';

/// LM317: IN, OUT, ADJ. Плаващ последователен регулатор с опорно
/// напрежение 1,25 V между OUT и ADJ. Отсечково-линеен модел:
///
///     I = clamp((min(U_ADJ + 1,25; U_IN − drop) − U_OUT) / r, 0, limit)
///
/// Токът на извод ADJ идва от входа и тече към външния делител:
/// I_ADJ·clamp((U_IN − U_ADJ)/1 V, 0, 1). s0 – участък на основния клон
/// (0 отсечка, 1 стабилизация, 2 малък запас, 3 токова граница),
/// s1 – участък на I_ADJ (0 нула, 1 линеен, 2 постоянен).
class Adjustable317 extends DeviceModel {
  const Adjustable317();
  @override
  int get pins => 3;
  @override
  int extra(Dev d) => 1;
  @override
  int get stateSize => 2;
  static const resistance = .05, reference = 1.25;
  @override
  void stamp(Ctx c, Dev d) {
    final b = d.br, n = d.n, mode = d.s[0];
    c.branch(n[0], n[1], b);
    if (mode == 0 || mode == 3) {
      c.m(b, b, 1);
      if (mode == 3) c.rhs(b, d['limit']);
    } else {
      c.m(b, b, resistance);
      c.m(b, n[1], 1);
      c.m(b, mode == 1 ? n[2] : n[0], -1);
      c.rhs(b, mode == 1 ? reference : -d['drop']);
    }
    if (d.s[1] == 1) c.g(n[0], n[2], d['Iadj']);
    if (d.s[1] == 2) c.current(n[0], n[2], d['Iadj']);
  }

  @override
  bool region(Ctx c, Dev d) {
    // Преминаваме само в съседен участък. Прекият скок към отсечка
    // водеше до безкрайно редуване отсечка/стабилизация при малък запас.
    final aim = c.v(d.n[2]) + reference, top = c.v(d.n[0]) - d['drop'];
    final current = (math.min(aim, top) - c.v(d.n[1])) / resistance;
    final segment = aim <= top ? 1.0 : 2.0, limit = d['limit'];
    final previous = d.s[0];
    final double mode;
    if (previous == 3) {
      mode = current >= limit - 1e-8 ? 3 : segment;
    } else if (previous == 0) {
      mode = current > 1e-8 ? segment : 0;
    } else if (previous != segment) {
      mode = segment;
    } else {
      mode = current < -1e-8
          ? 0
          : current > limit + 1e-8
          ? 3
          : segment;
    }
    if (previous != mode) {
      d.s[0] = mode;
      return true;
    }
    final u = c.v(d.n[0]) - c.v(d.n[2]), old = d.s[1];
    d.s[1] = switch (old) {
      0 => u > 1e-9 ? 1 : 0,
      2 => u < 1 - 1e-9 ? 1 : 2,
      _ =>
        u < -1e-9
            ? 0
            : u > 1 + 1e-9
            ? 2
            : 1,
    };
    return d.s[1] != old;
  }

  @override
  void currents(Ctx c, Dev d, List<double> out) {
    final adj = switch (d.s[1]) {
      0 => 0.0,
      2 => d['Iadj'],
      _ => d['Iadj'] * (c.v(d.n[0]) - c.v(d.n[2])),
    };
    out[0] = c.x[d.br] + adj;
    out[1] = -c.x[d.br];
    out[2] = -adj;
  }
}

/// NE556: общо захранване, два независими тригера с прагови компаратори,
/// делители за CONT (5k/10k), активно ниски RESET и разрядни транзистори.
/// s0, s1 – изходи; s2 – захранването е в работния обхват.
class DualTimer extends DeviceModel {
  const DualTimer();
  @override
  int get pins => 14;
  @override
  int get stateSize => 3;
  // 0, 1 – захранване; после за всеки канал: TR, TH, RST, CV, OUT, DIS.
  @override
  bool transition(Ctx c, Dev d) {
    final g = c.v(d.n[1]), v = c.v(d.n[0]) - g;
    // Хистерезис 0,3 V: собственият товар не бива да люлее захранването.
    final on = v >= (d.s[2] == 1 ? 4.2 : 4.5) - 1e-9 && v <= 16 + 1e-9;
    var changed = on != (d.s[2] == 1);
    d.s[2] = on ? 1 : 0;
    for (var i = 0; i < 2; i++) {
      final k = 2 + i * 6, last = d.s[i], ref = c.v(d.n[k + 3]) - g;
      if (!on || c.v(d.n[k + 2]) - g < .7) {
        d.s[i] = 0;
      } else if (c.v(d.n[k]) - g < ref / 2) {
        d.s[i] = 1;
      } else if (c.v(d.n[k + 1]) - g > ref) {
        d.s[i] = 0;
      }
      changed = changed || last != d.s[i];
    }
    return changed;
  }

  void _paths(Dev d, void Function(int, int, double) add) {
    for (var i = 0; i < 2; i++) {
      final k = 2 + i * 6, hi = d.s[i] != 0, on = d.s[2] != 0;
      add(k + 3, 0, 1 / 5000);
      add(k + 3, 1, 1 / 10000);
      // TR и RST са PNP входове: свободен извод се чете като висок.
      add(k, 0, 1e-7);
      add(k + 1, 1, 1e-7);
      add(k + 2, 0, 1e-7);
      add(k + 4, hi ? 0 : 1, on ? 1 / 30 : 1e-10);
      add(k + 5, 1, on && !hi ? 1 / 15 : 1e-10);
    }
  }

  @override
  void stamp(Ctx c, Dev d) => _paths(d, (a, b, y) => c.g(d.n[a], d.n[b], y));
  @override
  void currents(Ctx c, Dev d, List<double> out) => _paths(d, (a, b, y) {
    final i = y * (c.v(d.n[a]) - c.v(d.n[b]));
    out[a] += i;
    out[b] -= i;
  });
}

/// Усилвател със собствени захранващи изводи. Изходното стъпало взема тока
/// на товара от плюса или го връща към минуса, затова балансът на токовете
/// включва захранването.
///
/// LM358 (audio = false): V+, V−, после +, −, OUT за двата канала.
/// LM386 (audio = true): VS, GND, +IN, −IN, OUT, GAIN 1, GAIN 8, BYPASS.
///
/// Вътрешният изход E следва доминиращия полюс (неявен Ойлер), ограничен от
/// скоростта на нарастване и от захранването; U_OUT = E − r·I, |I| ≤ I_max.
class PoweredAmplifier extends DeviceModel {
  const PoweredAmplifier({required this.audio});
  final bool audio;
  static const stride = 5;
  int get channels => audio ? 1 : 2;
  @override
  int get pins => 8;

  /// Ток на изхода за всеки канал; при LM386 и вътрешният ток на обратната връзка.
  @override
  int extra(Dev d) => 2;

  /// За канал: E от предишната стъпка; участък (0 линеен, ±1 захранване,
  /// ±3 скорост на нарастване, 2 изключен); връщане към маса; токова
  /// граница; последен напуснат край. Накрая – захранването е в обхват.
  @override
  int get stateSize => stride * channels + 1;
  double get _r => audio ? 1 : 50;
  double get _source => audio ? .5 : .03;
  double get _sink => audio ? .5 : .02;

  /// LM358 (не „B“): 0,7 MHz при усилване 10⁵; LM386: 300 kHz.
  double get pole => audio ? 300000 : 7;
  static const gain = 1e5, slew = 3e5;
  static const minAudio = 4.0, maxAudio = 12.0, minDual = 3.0, maxDual = 30.0;
  double get _iq => audio ? 1 / 1600 : 1 / 12000;
  double get _lo => audio ? .5 : .005;
  double _hi(double v) => v - (audio ? .5 : 1.5);
  static const _r1 = 150.0, _r18 = 1350.0, _loop = 30000.0, _bias = 1e-7, _half = 1 / 15000;

  double _alpha(Ctx c) => c.dc ? 1 : c.h / (c.h + 1 / (2 * math.pi * pole));

  double _drive(Ctx c, Dev d, int i) {
    final a = _alpha(c), n = d.n;
    final u = audio ? c.v(n[7]) - c.v(n[1]) + _loop * c.x[d.br + 1] : gain * (c.v(n[2 + 3 * i]) - c.v(n[3 + 3 * i]));
    return (1 - a) * d.s[stride * i] + a * u;
  }

  /// Достижимият интервал за E и участъците на двата му края.
  (double, double, double, double) _bounds(Ctx c, Dev d, int i) {
    var hi = _hi(c.v(d.n[0]) - c.v(d.n[1])), lo = math.min(_lo, hi), top = 1.0, bottom = -1.0;
    if (!c.dc && !audio) {
      final e = d.s[stride * i], dv = slew * c.h;
      if (e + dv < hi && e + dv > lo) {
        hi = e + dv;
        top = 3;
      }
      if (e - dv > lo && e - dv < hi) {
        lo = e - dv;
        bottom = -3;
      }
    }
    return (lo, hi, bottom, top);
  }

  @override
  void init(Dev d) {
    for (var i = 0; i < channels; i++) {
      d.s[stride * i + 1] = 2;
    }
  }

  /// Проводимостите, които не зависят от участъка.
  void _paths(void Function(int, int, double) add) {
    add(0, 1, _iq);
    if (audio) {
      add(2, 1, 1 / 50000);
      add(3, 1, 1 / 50000);
      add(5, 6, 1 / _r18);
      add(5, 1, _bias);
      add(6, 1, _bias);
      add(0, 7, _half);
      add(7, 1, _half);
    } else {
      // Входният ток на PNP двойката излиза от извода: около 20 nA при 9 V.
      for (final k in const [2, 3, 5, 6]) {
        add(0, k, 2.2e-9);
      }
    }
  }

  @override
  void stamp(Ctx c, Dev d) {
    final n = d.n, a = _alpha(c);
    _paths((p, q, y) => c.g(n[p], n[q], y));
    for (var i = 0; i < channels; i++) {
      final k = 2 + 3 * i, out = n[4 + 3 * i], b = d.br + i, j = stride * i, mode = d.s[j + 1];
      c.branch(n[d.s[j + 2].toInt()], out, b);
      if (mode == 2 || d.s[j + 3] != 0) {
        c.m(b, b, 1);
        if (mode != 2) c.rhs(b, d.s[j + 3] > 0 ? _source : -_sink);
        continue;
      }
      c.m(b, out, 1);
      c.m(b, b, _r);
      if (mode == 1) {
        c.m(b, n[0], -1);
        c.rhs(b, _hi(0));
        continue;
      }
      c.m(b, n[1], -1);
      if (mode == 0) {
        if (audio) {
          c.m(b, n[1], a);
          c.m(b, n[7], -a);
          c.m(b, d.br + 1, -a * _loop);
        } else {
          c.m(b, n[k], -a * gain);
          c.m(b, n[k + 1], a * gain);
        }
        c.rhs(b, (1 - a) * d.s[j]);
      } else {
        c.rhs(b, mode == -1 ? _lo : d.s[j] + mode.sign * slew * c.h);
      }
    }
    if (audio) {
      // Диференциално стъпало: u₊ − u₋ = 150·i + (U₁ − U₈).
      final q = d.br + 1;
      if (d.s[1] == 2) {
        c.m(q, q, 1);
        return;
      }
      c.m(n[5], q, -1);
      c.m(n[6], q, 1);
      c.m(q, n[2], 1);
      c.m(q, n[3], -1);
      c.m(q, n[5], -1);
      c.m(q, n[6], 1);
      c.m(q, q, -_r1);
    }
  }

  @override
  bool transition(Ctx c, Dev d) {
    final v = c.v(d.n[0]) - c.v(d.n[1]), on = d.s.last == 1;
    final next = v >= (audio ? minAudio : minDual) - (on ? .3 : 0) - 1e-9 && v <= (audio ? maxAudio : maxDual) + 1e-9;
    if (on == next) return false;
    d.s.fillRange(0, d.s.length, 0);
    d.s.last = next ? 1 : 0;
    for (var i = 0; i < channels; i++) {
      d.s[stride * i + 1] = next ? -1 : 2;
    }
    return true;
  }

  @override
  bool region(Ctx c, Dev d) {
    var changed = false;
    for (var i = 0; i < channels; i++) {
      if (d.s[stride * i + 1] != 2 && _channel(c, d, i)) changed = true;
    }
    return changed;
  }

  /// Една смяна на участък за канала. При отрицателна обратна връзка от
  /// край се минава през линейния участък. Ако линейното решение остане отвъд
  /// същия край, връзката е положителна и следва прескок към другия.
  bool _channel(Ctx c, Dev d, int i) {
    final j = stride * i, u = _drive(c, d, i), mode = d.s[j + 1], from = d.s[j + 4];
    final (lo, hi, bottom, top) = _bounds(c, d, i);
    const tol = 1e-8;
    double next;
    if (mode > 0) {
      next = u < hi - tol ? 0 : top;
    } else if (mode < 0) {
      next = u > lo + tol ? 0 : bottom;
    } else if (u > hi + tol) {
      next = from > 0 ? bottom : top;
    } else if (u < lo - tol) {
      next = from < 0 ? top : bottom;
    } else {
      next = 0;
    }
    if (next != mode) {
      if (next == 0) d.s[j + 4] = mode.sign;
      d.s[j + 1] = next;
      return true;
    }
    final i0 = c.x[d.br + i], limit = d.s[j + 3];
    final amps = (u.clamp(lo, hi) - (c.v(d.n[4 + 3 * i]) - c.v(d.n[1]))) / _r;
    final clip = switch (limit) {
      > 0 => amps >= _source - 1e-9 ? 1.0 : 0.0,
      < 0 => amps <= -_sink + 1e-9 ? -1.0 : 0.0,
      _ =>
        i0 > _source + 1e-9
            ? 1.0
            : i0 < -_sink - 1e-9
            ? -1.0
            : 0.0,
    };
    final sink = i0 < -1e-10 ? 1.0 : 0.0;
    final changed = clip != limit || sink != d.s[j + 2];
    d.s[j + 3] = clip;
    d.s[j + 2] = sink;
    return changed;
  }

  @override
  bool accept(Ctx c, Dev d) {
    for (var i = 0; i < channels; i++) {
      final j = stride * i;
      if (d.s[j + 1] == 2) continue;
      final (lo, hi, _, _) = _bounds(c, d, i);
      d.s[j] = _drive(c, d, i).clamp(lo, hi).toDouble();
      d.s[j + 4] = 0;
    }
    return false;
  }

  @override
  void currents(Ctx c, Dev d, List<double> out) {
    _paths((a, b, y) {
      final i = y * (c.v(d.n[a]) - c.v(d.n[b]));
      out[a] += i;
      out[b] -= i;
    });
    for (var i = 0; i < channels; i++) {
      final x = c.x[d.br + i];
      out[4 + 3 * i] -= x;
      out[d.s[stride * i + 2].toInt()] += x;
    }
    if (audio) {
      out[5] -= c.x[d.br + 1];
      out[6] += c.x[d.br + 1];
    }
  }
}
