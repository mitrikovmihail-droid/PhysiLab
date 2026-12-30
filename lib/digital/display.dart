import 'dart:ui';

import 'logic.dart';

/// Positive logic for supply, 5 V high. The common-anode configuration
/// inverts segment drive. A segment or LED has its own 330 Ω resistor.
enum Panel { segment, matrix, lcd, oled }

const glyphs = [0x3f, 0x06, 0x5b, 0x4f, 0x66, 0x6d, 0x7d, 0x07, 0x7f, 0x6f, 0x77, 0x7c, 0x39, 0x5e, 0x79, 0x71];
int bitCount(int n) {
  var result = 0;
  while (n > 0) {
    n &= n - 1;
    result++;
  }
  return result;
}

extension DisplayModel on Panel {
  bool get memory => this == Panel.lcd || this == Panel.oled;
  List<String> get pins => switch (this) {
    Panel.segment => ['VCC', 'CA', 'a', 'b', 'c', 'd', 'e', 'f', 'g'],
    Panel.matrix => ['VCC', 'R0', 'R1', 'R2', 'R3', 'K0', 'K1', 'K2', 'K3'],
    _ => ['VCC', 'WR', 'DC', 'A0', 'A1', 'D0', 'D1', 'D2', 'D3'],
  };
  int get width => this == Panel.lcd ? 2 : 4;

  /// State = previous clock, enabled, framebuffer, invalid-transaction flag.
  /// The LCD framebuffer packs two seven-segment hexadecimal glyphs.
  void drive(List<int> state, List<bool> levels) {
    if (!levels[0]) {
      state.fillRange(0, 4, 0);
      state[0] = levels[1] ? 1 : 0;
      return;
    }
    int word(int start, int count) {
      var n = 0;
      for (var i = 0; i < count; i++) {
        if (levels[start + i]) n |= 1 << i;
      }
      return n;
    }

    if (!memory) {
      state[1] = 1;
      if (this == Panel.segment) {
        state[2] = word(2, 7) ^ (levels[1] ? 127 : 0);
      } else {
        state[2] = 0;
        for (var row = 0; row < 4; row++) {
          if (levels[1 + row]) state[2] |= (15 ^ word(5, 4)) << (4 * row);
        }
      }
      return;
    }
    if (!risingEdge(levels[1], state)) return;
    final address = word(3, 2), data = word(5, 4);
    state[3] = 0;
    if (!levels[2]) {
      switch (data) {
        case 0:
          state[2] = 0;
        case 1:
          state[1] = 0;
        case 2:
          state[1] = 1;
        default:
          state[3] = 1;
      }
    } else if (address >= width) {
      state[3] = 1;
    } else {
      final bits = this == Panel.lcd ? 7 : 4, offset = bits * address;
      final mask = ((1 << bits) - 1) << offset, value = this == Panel.lcd ? glyphs[data] : data;
      state[2] = (state[2] & ~mask) | (value << offset);
    }
  }

  int visible(List<int> state) => state[1] == 1 ? state[2] : 0;
  double milliamps(int bits) => memory ? 0.0 : bitCount(bits) * 3000 / 330;
  LogicCircuit circuit() => LogicCircuit(
    pins,
    [
      LGate(
        'screen',
        GateKind.block,
        pins,
        ['ON'],
        1,
        0,
        stateSize: 4,
        fn: (v, s) {
          drive(s, v);
          return [s[1] == 1];
        },
      ),
    ],
    ['ON'],
  );

  void paint(Canvas canvas, Rect rect, int bits) {
    final ink = Paint(),
        lit = switch (this) {
          Panel.lcd => const Color(0xff183c24),
          Panel.oled => const Color(0xff80eaff),
          _ => const Color(0xffff5d41),
        };
    canvas.save();
    canvas.translate(rect.left, rect.top);
    canvas.scale(rect.width / 160, rect.height / 100);
    canvas.drawRRect(
      RRect.fromRectAndRadius(const Rect.fromLTWH(0, 0, 160, 100), const Radius.circular(9)),
      ink..color = this == Panel.lcd ? const Color(0xff9aba8d) : const Color(0xff09171f),
    );
    void select(int i) {
      ink.color = bits & (1 << i) != 0 ? lit : lit.withValues(alpha: .13);
    }

    if (this == Panel.matrix || this == Panel.oled) {
      for (var i = 0; i < 16; i++) {
        select(i);
        final o = Offset(47 + (i % 4) * 22, 17 + (i ~/ 4) * 22);
        if (this == Panel.oled) {
          canvas.drawRect(Rect.fromCenter(center: o, width: 18, height: 18), ink);
        } else {
          canvas.drawCircle(o, 8, ink);
        }
      }
    } else {
      for (var pos = 0; pos < (this == Panel.lcd ? 2 : 1); pos++) {
        final dx = this == Panel.lcd ? 45.0 + 70 * pos : 80.0;
        for (final (i, (x, y, vertical)) in const [
          (0, 10, false),
          (22, 30, true),
          (22, 70, true),
          (0, 90, false),
          (-22, 70, true),
          (-22, 30, true),
          (0, 50, false),
        ].indexed) {
          select(i + pos * 7);
          canvas.drawRRect(
            RRect.fromRectAndRadius(
              Rect.fromCenter(center: Offset(dx + x, y.toDouble()), width: vertical ? 6 : 38, height: vertical ? 33 : 6),
              const Radius.circular(3),
            ),
            ink,
          );
        }
      }
    }
    canvas.restore();
  }
}
