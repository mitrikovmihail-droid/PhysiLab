import 'dart:math' as math;

import 'package:flutter/rendering.dart';

import 'palette.dart';

/// Оригинални рисунки на реалния външен вид на компоненти и уреди.
///
/// Рисува се в поле 240×130. Повечето компоненти споделят корпуси
/// (аксиален, диск, TO-92, TO-220, DIP …), затова нов вид се добавя с един ред.
class Looks {
  static bool has(String entry) => _map.containsKey(entry);

  static final Map<String, void Function(_P p)> _map = {
    // ── Пасивни ──
    'cp.resistor': (p) => p.axial(const Color(0xFFD9BE8F), bands: const [Color(0xFF7A4A21), Color(0xFF111111), Color(0xFF7A4A21), Color(0xFFCBA135)]),
    'cp.varresistor': (p) => p.rheostat(),
    'cp.potentiometer': (p) => p.pot(),
    'cp.ntc': (p) => p.disc(const Color(0xFF26323F), '103'),
    'cp.ptc': (p) => p.disc(const Color(0xFFB4552D), 'PTC'),
    'cp.ldr': (p) => p.ldr(),
    'cp.varistor': (p) => p.disc(const Color(0xFF2C65B8), '14D471', r: 38),
    'cp.ceramic': (p) => p.disc(const Color(0xFFC98A3D), '104', r: 26),
    'cp.electrolytic': (p) => p.can(const Color(0xFF1E3A66), '100 µF 25 V'),
    'cp.varcap': (p) => p.airCap(),
    'cp.supercap': (p) => p.can(const Color(0xFF2B2F36), '10 F 2,7 V', wide: true),
    'cp.inductor': (p) => p.toroid(),
    'cp.choke': (p) => p.core(1),
    'cp.transformer': (p) => p.core(2),
    'cp.autotransformer': (p) => p.variac(),
    'cp.ferrite': (p) => p.ferrites(),
    // ── Полупроводникови ──
    'sd.diode': (p) => p.axial(const Color(0xFF20242B), cathode: const Color(0xFFD5DCE4), thick: 1.15),
    'sd.rectifier': (p) => p.bridgeCase(),
    'sd.zener': (p) => p.axial(const Color(0xFFD9713A), cathode: const Color(0xFF15181D), glass: true, short: true),
    'sd.schottky': (p) => p.axial(const Color(0xFF20242B), cathode: const Color(0xFFD5DCE4), text: '1N58'),
    'sd.led': (p) => p.led(C.red),
    'sd.rgb': (p) => p.led(const Color(0xFFE8EEF5), leads: 4),
    'sd.photodiode': (p) => p.led(const Color(0xFF3A3F55)),
    'sd.laser': (p) => p.metalCan(laser: true),
    'sd.varicap': (p) => p.axial(const Color(0xFF9FB4C7), cathode: const Color(0xFF20242B), glass: true, short: true),
    'sd.tvs': (p) => p.axial(const Color(0xFF15181D), cathode: const Color(0xFFD5DCE4), thick: 1.6),
    'sd.npn': (p) => p.to92('NPN'),
    'sd.pnp': (p) => p.to92('PNP'),
    'sd.nmos': (p) => p.to220('G D S'),
    'sd.pmos': (p) => p.to220('G D S'),
    'sd.jfet': (p) => p.to92('JFET'),
    'sd.igbt': (p) => p.to220('G C E'),
    'sd.darlington': (p) => p.to220('B C E'),
    'sd.scr': (p) => p.to220('K A G'),
    'sd.triac': (p) => p.to220('T1 T2 G'),
    'sd.diac': (p) => p.axial(const Color(0xFF3B6FA8), glass: true, short: true),
    'sd.opto': (p) => p.dip(4, 'OPTO'),
    // ── Захранване и ключове ──
    'ps.battery': (p) => p.cell(),
    'ps.accumulator': (p) => p.accumulator(),
    'ps.dcsource': (p) => p.bench('12.0', '0.35'),
    'ps.acsource': (p) => p.socket(),
    'ps.currentsource': (p) => p.bench('3.1', '0.02'),
    'ps.solar': (p) => p.solar(),
    'ps.fuse': (p) => p.fuse(),
    'ps.breaker': (p) => p.breaker(),
    'ps.switch': (p) => p.toggle(2),
    'ps.changeover': (p) => p.toggle(3),
    'ps.button': (p) => p.button(),
    'ps.relay': (p) => p.relay(),
    'ps.contactor': (p) => p.contactor(),
    'pw.linear': (p) => p.to220('I G O'),
    // ── Електромеханични ──
    'me.dcmotor': (p) => p.motor(),
    'me.brushed': (p) => p.motor(brushes: true),
    'me.bldc': (p) => p.outrunner(),
    'me.stepper': (p) => p.stepper(),
    'me.servo': (p) => p.servo(),
    'me.electromagnet': (p) => p.solenoid(false),
    'me.solenoid': (p) => p.solenoid(true),
    'me.speaker': (p) => p.speaker(),
    'me.microphone': (p) => p.mic(),
    'me.piezo': (p) => p.piezo(),
    // ── Аналогови ──
    'an.opamp': (p) => p.dip(8, 'OP AMP'),
    'an.comparator': (p) => p.dip(8, 'COMP'),
    'an.ne555': (p) => p.dip(8, '555'),
    'an.adc': (p) => p.dip(16, 'ADC'),
    'an.dac': (p) => p.dip(16, 'DAC'),
    // ── Сензори ──
    'sn.temperature': (p) => p.to92('TEMP'),
    'sn.humidity': (p) => p.humidity(),
    'sn.pressure': (p) => p.pressure(),
    'sn.magnetic': (p) => p.reed(),
    'sn.hall': (p) => p.to92('HALL'),
    'sn.ultrasonic': (p) => p.ultrasonic(),
    'sn.optical': (p) => p.slot(),
    'sn.light': (p) => p.ldr(),
    'sn.infrared': (p) => p.irReceiver(),
    'sn.accelerometer': (p) => p.mems('X Y Z'),
    'sn.gyroscope': (p) => p.mems('GYRO'),
    'sn.motion': (p) => p.pir(),
    'sn.touch': (p) => p.touch(),
    // ── Уреди ──
    'mt.ammeter': (p) => p.panelMeter('A'),
    'mt.voltmeter': (p) => p.panelMeter('V'),
    'mt.ohmmeter': (p) => p.panelMeter('Ω'),
    'mt.wattmeter': (p) => p.panelMeter('W'),
    'mt.multimeter': (p) => p.dmm(),
    'mt.scope': (p) => p.instrument(0),
    'mt.counter': (p) => p.instrument(1),
    'mt.logic': (p) => p.instrument(2),
    'mt.generator': (p) => p.instrument(3),
    'mt.probe': (p) => p.probe(),
    'mt.spectrum': (p) => p.instrument(4),
  };
}

class LookPainter extends CustomPainter {
  const LookPainter(this.entry);
  final String entry;
  @override
  void paint(Canvas canvas, Size size) {
    final k = math.min(size.width / 240, size.height / 130);
    canvas.translate((size.width - 240 * k) / 2, (size.height - 130 * k) / 2);
    canvas.scale(k);
    Looks._map[entry]?.call(_P(canvas));
  }

  @override
  bool shouldRepaint(LookPainter old) => old.entry != entry;
}

const _metal = Color(0xFFC5CFD9), _metalD = Color(0xFF7F8C9A), _black = Color(0xFF20242B), _copper = Color(0xFFD0803A), _pcb = Color(0xFF12684F);

class _P {
  _P(this.c);
  final Canvas c;

  Paint _f(Color k) => Paint()..color = k;
  Paint _s(Color k, double w) => Paint()
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round
    ..strokeWidth = w
    ..color = k;

  /// Запълване с вертикален преход – усещане за обем.
  Paint _vol(Rect r, Color k, {bool horizontal = false}) => Paint()
    ..shader = LinearGradient(
      begin: horizontal ? Alignment.centerLeft : Alignment.topCenter,
      end: horizontal ? Alignment.centerRight : Alignment.bottomCenter,
      colors: [
        Color.lerp(k, const Color(0xFFFFFFFF), .12)!,
        Color.lerp(k, const Color(0xFFFFFFFF), .38)!,
        k,
        Color.lerp(k, const Color(0xFF000000), .45)!,
      ],
      stops: const [0, .22, .55, 1],
    ).createShader(r);

  void line(double a, double b, double x, double y, [Color k = _metal, double w = 3]) => c.drawLine(Offset(a, b), Offset(x, y), _s(k, w));
  void box(Rect r, Color k, {double round = 3, bool horizontal = false}) =>
      c.drawRRect(RRect.fromRectAndRadius(r, Radius.circular(round)), _vol(r, k, horizontal: horizontal));
  void flat(Rect r, Color k, {double round = 3}) => c.drawRRect(RRect.fromRectAndRadius(r, Radius.circular(round)), _f(k));
  void frame(Rect r, Color k, {double round = 3, double w = 1.5}) => c.drawRRect(RRect.fromRectAndRadius(r, Radius.circular(round)), _s(k, w));
  void dot(double x, double y, double r, Color k) => c.drawCircle(Offset(x, y), r, _f(k));
  void ring(double x, double y, double r, Color k, [double w = 1.5]) => c.drawCircle(Offset(x, y), r, _s(k, w));
  void ball(double x, double y, double r, Color k) => c.drawCircle(
    Offset(x, y),
    r,
    Paint()
      ..shader = RadialGradient(
        center: const Alignment(-.4, -.45),
        colors: [Color.lerp(k, const Color(0xFFFFFFFF), .5)!, k, Color.lerp(k, const Color(0xFF000000), .45)!],
        stops: const [0, .5, 1],
      ).createShader(Rect.fromCircle(center: Offset(x, y), radius: r)),
  );
  void poly(List<double> q, Color k) {
    final p = Path()..moveTo(q[0], q[1]);
    for (var i = 2; i < q.length; i += 2) {
      p.lineTo(q[i], q[i + 1]);
    }
    c.drawPath(p..close(), _f(k));
  }

  void text(String s, double x, double y, double size, Color k, {bool bold = true}) {
    final t = TextPainter(
      text: TextSpan(
        text: s,
        style: TextStyle(fontFamily: 'Manrope', fontSize: size, height: 1, fontWeight: bold ? FontWeight.w600 : FontWeight.w400, color: k),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    t.paint(c, Offset(x - t.width / 2, y - t.height / 2));
    t.dispose();
  }

  void wave(double x0, double x1, double y, double a, double n, Color k, [double w = 2]) {
    final p = Path()..moveTo(x0, y);
    for (var i = 1; i <= 60; i++) {
      p.lineTo(x0 + (x1 - x0) * i / 60, y - a * math.sin(2 * math.pi * n * i / 60));
    }
    c.drawPath(p, _s(k, w));
  }

  // ── Корпуси ──

  void axial(Color body, {List<Color> bands = const [], Color? cathode, bool glass = false, bool short = false, double thick = 1, String? text}) {
    line(8, 65, 232, 65);
    final hw = short ? 32.0 : 52.0, hh = (short ? 14.0 : 19.0) * thick;
    final r = Rect.fromCenter(center: const Offset(120, 65), width: hw * 2, height: hh * 2);
    if (glass) {
      box(r, body.withValues(alpha: .75), round: 9);
      flat(Rect.fromCenter(center: const Offset(120, 65), width: 14, height: hh * 1.1), const Color(0xFF2B2F36), round: 1);
      frame(r, const Color(0x66FFFFFF), round: 9);
    } else {
      box(r, body, round: bands.isEmpty ? 3 : 9);
      if (bands.isNotEmpty) {
        // Характерните удебелени краища на въгленослойния резистор.
        box(Rect.fromLTWH(r.left - 3, r.top - 3, 24, r.height + 6), body, round: 9);
        box(Rect.fromLTWH(r.right - 21, r.top - 3, 24, r.height + 6), body, round: 9);
      }
    }
    for (var i = 0; i < bands.length; i++) {
      final x = const [86.0, 106.0, 122.0, 148.0][i];
      c.drawRect(Rect.fromLTWH(x, i == 0 ? r.top - 3 : r.top, 8, i == 0 ? r.height + 6 : r.height), _f(bands[i]));
    }
    if (cathode != null) c.drawRect(Rect.fromLTWH(r.right - 16, r.top, 8, r.height), _f(cathode));
    if (text != null) this.text(text, 112, 65, 12, const Color(0xFFAEB9C5));
  }

  void disc(Color k, String s, {double r = 32}) {
    line(106, 60, 106, 124);
    line(134, 60, 134, 124);
    ball(120, 52, r, k);
    poly([100, 52 + r * .75, 140, 52 + r * .75, 137, 52 + r + 9, 131, 52 + r + 2, 109, 52 + r + 2, 103, 52 + r + 9], k);
    text(s, 120, 52, r * .42, const Color(0xE6FFFFFF));
  }

  void can(Color k, String s, {bool wide = false}) {
    final w = wide ? 74.0 : 54.0;
    line(108, 92, 108, 128);
    line(132, 92, 132, 120);
    final r = Rect.fromLTWH(120 - w / 2, 10, w, 86);
    box(r, k, round: 6, horizontal: true);
    flat(Rect.fromLTWH(r.right - w * .3, 10, w * .22, 86), const Color(0xFFB7C6DA), round: 2);
    for (var i = 0; i < 3; i++) {
      line(r.right - w * .19 - 4, 32 + i * 22, r.right - w * .19 + 4, 32 + i * 22, k, 2.5);
    }
    c.drawOval(Rect.fromLTWH(r.left, 4, w, 13), _f(_metal));
    line(120 - w * .25, 10.5, 120 + w * .25, 10.5, _metalD, 1.2);
    c.save();
    c.translate(r.left + w * .33, 56);
    c.rotate(-math.pi / 2);
    text(s, 0, 0, 10, const Color(0xE6FFFFFF));
    c.restore();
  }

  void to92(String s) {
    for (final (x, b) in [(104.0, 92.0), (120.0, 120.0), (136.0, 148.0)]) {
      c.drawPath(
        Path()
          ..moveTo(x, 76)
          ..lineTo(x, 88)
          ..lineTo(b, 100)
          ..lineTo(b, 126),
        _s(_metal, 3),
      );
    }
    final p = Path()
      ..moveTo(90, 78)
      ..lineTo(90, 32)
      ..arcToPoint(const Offset(150, 32), radius: const Radius.elliptical(30, 18))
      ..lineTo(150, 78)
      ..close();
    c.drawPath(p, _vol(const Rect.fromLTWH(90, 14, 60, 64), _black));
    flat(const Rect.fromLTWH(94, 34, 52, 42), const Color(0xFF2E343D), round: 2);
    text(s, 120, 55, 13, const Color(0xFFC9D3DE));
  }

  void to220(String pins) {
    for (var i = 0; i < 3; i++) {
      line(104 + i * 16, 86, 104 + i * 16, 112, _metal, 4);
      text(pins.split(' ')[i], 104 + i * 16, 122, 10, C.dim);
    }
    box(const Rect.fromLTWH(88, 4, 64, 34), _metal, round: 2);
    dot(120, 19, 8, C.bg);
    ring(120, 19, 8, _metalD);
    box(const Rect.fromLTWH(88, 34, 64, 54), _black, round: 2);
    dot(96, 43, 2.5, const Color(0xFF3C444F));
  }

  void dip(int n, String s) {
    final k = n ~/ 2, w = math.max(64.0, k * 22.0 + 8);
    for (var i = 0; i < k; i++) {
      final x = 120 - (k - 1) * 11 + i * 22.0;
      for (final (a, b) in [(36.0, 18.0), (94.0, 112.0)]) {
        line(x, a, x, b, _metal, 6);
      }
    }
    final r = Rect.fromCenter(center: const Offset(120, 65), width: w, height: 62);
    box(r, _black, round: 3);
    c.drawArc(Rect.fromCircle(center: Offset(r.left, 65), radius: 8), -math.pi / 2, math.pi, true, _f(const Color(0xFF0D1015)));
    dot(r.left + 9, 87, 3, const Color(0xFF566270));
    text(s, 124, 65, 15, const Color(0xFFC9D3DE));
  }

  void metalCan({bool laser = false}) {
    for (final x in [108.0, 120.0, 132.0]) {
      line(x, 84, x, 124);
    }
    box(const Rect.fromLTWH(78, 76, 84, 12), _metal, round: 4);
    box(const Rect.fromLTWH(90, 26, 60, 52), _metal, round: 6, horizontal: true);
    if (laser) {
      flat(const Rect.fromLTWH(108, 24, 24, 6), const Color(0xFF223A55), round: 2);
      line(120, 24, 120, 0, C.red, 3);
      c.drawLine(const Offset(120, 24), const Offset(120, 0), _s(C.red.withValues(alpha: .3), 9));
    }
  }

  void led(Color k, {int leads = 2}) {
    for (var i = 0; i < leads; i++) {
      final x = leads == 2 ? 110 + i * 20.0 : 102 + i * 12.0;
      line(x, 78, x, leads == 2 ? 128 - i * 8 : 116 + (i == 1 ? 11 : 0), _metal, 3);
    }
    final p = Path()
      ..moveTo(94, 76)
      ..lineTo(94, 36)
      ..arcToPoint(const Offset(146, 36), radius: const Radius.circular(26))
      ..lineTo(146, 76)
      ..close();
    c.drawPath(p, _vol(const Rect.fromLTWH(94, 10, 52, 66), k.withValues(alpha: .8), horizontal: true));
    // Рефлекторна чашка и нишка вътре в лещата.
    poly([124, 72, 124, 48, 138, 48, 132, 58, 132, 72], const Color(0x99E8EEF5));
    line(110, 72, 110, 50, const Color(0x99E8EEF5), 4);
    if (leads == 4) {
      dot(127, 47, 3, C.red);
      dot(131, 47, 3, C.green);
      dot(135, 47, 3, C.blue);
    }
    box(const Rect.fromLTWH(88, 74, 64, 9), k, round: 2);
  }

  // ── Пасивни ──

  void rheostat() {
    box(const Rect.fromLTWH(46, 56, 148, 42), const Color(0xFFD8D2C4), round: 8);
    for (var x = 54.0; x < 188; x += 5) {
      line(x, 57, x + 2, 97, _copper, 2.4);
    }
    line(40, 34, 200, 34, _metalD, 6);
    box(const Rect.fromLTWH(108, 22, 30, 26), _black);
    line(123, 48, 123, 58, _metal, 5);
    for (final x in [40.0, 200.0]) {
      line(x, 30, x, 108, _metalD, 6);
      dot(x, 112, 6, _metal);
    }
  }

  void pot() {
    box(const Rect.fromLTWH(110, 4, 20, 46), _metal, horizontal: true);
    line(112, 8, 128, 8, _metalD, 2);
    box(const Rect.fromLTWH(98, 40, 44, 14), _metalD, horizontal: true);
    box(const Rect.fromLTWH(74, 52, 92, 40), const Color(0xFF3E6FB0), round: 8, horizontal: true);
    for (final x in [92.0, 120.0, 148.0]) {
      box(Rect.fromLTWH(x - 6, 90, 12, 32), _metal, round: 4);
      dot(x, 113, 3, C.bg);
    }
  }

  void ldr() {
    line(100, 90, 100, 128);
    line(140, 90, 140, 128);
    ball(120, 54, 42, const Color(0xFFE6D9BE));
    ring(120, 54, 42, const Color(0xFF9A8B6A), 2);
    final p = Path()..moveTo(92, 34);
    for (var i = 0; i < 6; i++) {
      final y = 34 + i * 8.0;
      p
        ..lineTo(i.isEven ? 148 : 92, y)
        ..lineTo(i.isEven ? 148 : 92, y + 8);
    }
    c.drawPath(p, _s(const Color(0xFFB5482A), 3.5));
    dot(100, 82, 4, _metal);
    dot(140, 82, 4, _metal);
  }

  void airCap() {
    box(const Rect.fromLTWH(60, 28, 8, 80), _metal);
    box(const Rect.fromLTWH(172, 28, 8, 80), _metal);
    line(38, 66, 176, 66, _metalD, 7);
    for (var i = 0; i < 9; i++) {
      final x = 78 + i * 11.0;
      c.drawLine(Offset(x, 60), Offset(x, 104), _s(const Color(0xFFD9DEE4), 3));
      if (i < 8) {
        c.drawPath(
          Path()
            ..moveTo(x + 5.5, 20)
            ..lineTo(x + 5.5, 74),
          _s(const Color(0xFF8FA6BE), 3),
        );
      }
    }
  }

  void toroid() {
    line(96, 96, 88, 126, _copper, 4);
    line(144, 96, 152, 126, _copper, 4);
    ring(120, 58, 36, const Color(0xFF3F4A56), 22);
    for (var i = 0; i < 22; i++) {
      final a = math.pi * .62 + i * (2 * math.pi * .88) / 22, s = math.sin(a), k = math.cos(a);
      line(120 + 24 * k, 58 + 24 * s, 120 + 49 * math.cos(a + .07), 58 + 49 * math.sin(a + .07), _copper, 5);
      line(120 + 27 * k, 58 + 27 * s, 120 + 45 * math.cos(a + .06), 58 + 45 * math.sin(a + .06), const Color(0xFFF2B27A), 1.2);
    }
  }

  void core(int coils) {
    box(const Rect.fromLTWH(58, 14, 124, 92), const Color(0xFF66727F), round: 2);
    for (var y = 20.0; y < 104; y += 6) {
      line(60, y, 180, y, const Color(0xFF4B5561), 1);
    }
    for (var i = 0; i < coils; i++) {
      final r = coils == 1 ? const Rect.fromLTWH(84, 30, 72, 60) : Rect.fromLTWH(76 + i * 46.0, 30, 42, 60);
      box(r, i == 0 ? _copper : const Color(0xFFA8432D), round: 5);
      for (var y = r.top + 5; y < r.bottom; y += 5) {
        line(r.left + 2, y, r.right - 2, y, const Color(0x55000000), 1);
      }
      line(r.left + 8, 106, r.left + 8, 126, i == 0 ? C.red : C.yellow, 3);
      line(r.right - 8, 106, r.right - 8, 126, i == 0 ? C.blue : C.green, 3);
    }
  }

  void variac() {
    box(const Rect.fromLTWH(64, 52, 112, 60), const Color(0xFF3B4653), round: 8, horizontal: true);
    c.drawOval(const Rect.fromLTWH(64, 34, 112, 38), _vol(const Rect.fromLTWH(64, 34, 112, 38), const Color(0xFF55616F)));
    box(const Rect.fromLTWH(98, 20, 44, 28), _black, round: 8, horizontal: true);
    line(120, 22, 120, 34, C.yellow, 3);
    text('0–250 V', 120, 90, 13, const Color(0xFFD5DEE7));
  }

  void ferrites() {
    const k = Color(0xFF4A5461);
    ring(56, 60, 24, k, 15);
    box(const Rect.fromLTWH(104, 22, 16, 86), k, round: 7, horizontal: true);
    box(const Rect.fromLTWH(146, 26, 66, 18), k);
    for (final x in [146.0, 172.0, 198.0]) {
      box(Rect.fromLTWH(x, 40, 14, 40), k);
    }
    box(const Rect.fromLTWH(146, 86, 66, 16), k);
  }

  // ── Захранване ──

  void bridgeCase() {
    for (var i = 0; i < 4; i++) {
      line(84 + i * 24, 84, 84 + i * 24, i == 0 ? 126 : 116, _metal, 4);
    }
    box(const Rect.fromLTWH(66, 26, 108, 60), _black);
    text('+   ~   ~   −', 120, 72, 14, const Color(0xFFD5DCE4));
    text('KBL', 120, 46, 14, const Color(0xFF9AA7B5));
  }

  void cell() {
    box(const Rect.fromLTWH(196, 54, 9, 22), _metal, round: 2);
    box(const Rect.fromLTWH(40, 40, 156, 50), const Color(0xFF2A2E35), round: 6);
    box(const Rect.fromLTWH(140, 40, 56, 50), _copper, round: 6);
    text('1,5 V', 92, 65, 17, const Color(0xFFE8EEF5));
    text('+', 180, 64, 22, const Color(0xFF241409));
    text('−', 52, 64, 22, const Color(0xFFE8EEF5));
  }

  void accumulator() {
    box(const Rect.fromLTWH(56, 16, 20, 16), _metalD);
    box(const Rect.fromLTWH(164, 16, 20, 16), _metalD);
    box(const Rect.fromLTWH(40, 30, 160, 84), const Color(0xFF26323F), round: 5);
    box(const Rect.fromLTWH(36, 28, 168, 18), const Color(0xFF33414F), round: 4);
    for (var i = 0; i < 6; i++) {
      dot(58 + i * 25, 37, 5, const Color(0xFF1B242E));
    }
    text('12 V   60 Ah', 120, 80, 17, const Color(0xFFD5DEE7));
    text('+', 66, 60, 18, C.red);
    text('−', 174, 60, 18, C.blue);
  }

  void bench(String u, String i) {
    box(const Rect.fromLTWH(34, 14, 172, 102), const Color(0xFF4A5866), round: 6);
    for (final (y, s, k, t) in [(24.0, u, C.green, 'V'), (56.0, i, C.red, 'A')]) {
      flat(Rect.fromLTWH(46, y, 88, 27), const Color(0xFF0B1118));
      text(s, 82, y + 14, 19, k);
      text(t, 121, y + 14, 14, k);
    }
    for (final y in [36.0, 72.0]) {
      ball(168, y, 13, const Color(0xFF20262E));
      line(168, y, 175, y - 8, C.text, 2);
    }
    for (final (x, k) in [(66.0, C.red), (98.0, C.green), (130.0, C.blue)]) {
      ball(x, 101, 7, k);
      dot(x, 101, 2.5, const Color(0xFF0B1118));
    }
  }

  void socket() {
    box(const Rect.fromLTWH(66, 10, 108, 108), const Color(0xFFE9EDF1), round: 12);
    dot(120, 64, 38, const Color(0xFFC9D1D9));
    ring(120, 64, 38, const Color(0xFF9BA7B3), 2);
    dot(104, 64, 5.5, _black);
    dot(136, 64, 5.5, _black);
    box(const Rect.fromLTWH(114, 24, 12, 7), _metalD);
    box(const Rect.fromLTWH(114, 97, 12, 7), _metalD);
  }

  void solar() {
    poly([62, 14, 200, 14, 178, 100, 40, 100], const Color(0xFF17427C));
    c.save();
    c.transform((Matrix4.identity()..setEntry(0, 1, -22 / 86)).storage);
    for (var i = 0; i <= 6; i++) {
      line(66 + i * 23, 14, 66 + i * 23, 100, const Color(0xFF9FC3EE), 1.4);
    }
    for (var i = 0; i <= 4; i++) {
      line(66, 14 + i * 21.5, 204, 14 + i * 21.5, const Color(0xFF9FC3EE), i.isEven ? 1.6 : .7);
    }
    c.restore();
    c.drawPath(
      Path()
        ..moveTo(62, 14)
        ..lineTo(200, 14)
        ..lineTo(178, 100)
        ..lineTo(40, 100)
        ..close(),
      _s(_metal, 4),
    );
    line(110, 102, 104, 124, _metalD, 6);
  }

  void fuse() {
    final r = Rect.fromCenter(center: const Offset(120, 65), width: 124, height: 36);
    box(r, const Color(0xFFBFD6E6).withValues(alpha: .4), round: 4);
    c.drawPath(
      Path()
        ..moveTo(70, 65)
        ..cubicTo(100, 58, 140, 72, 170, 65),
      _s(_metal, 2),
    );
    box(const Rect.fromLTWH(42, 45, 36, 40), _metal, round: 4);
    box(const Rect.fromLTWH(162, 45, 36, 40), _metal, round: 4);
    text('F 1 A', 60, 65, 9.5, const Color(0xFF39434E));
  }

  void breaker() {
    box(const Rect.fromLTWH(84, 4, 72, 122), const Color(0xFFE9EDF1), round: 4);
    flat(const Rect.fromLTWH(84, 34, 72, 58), const Color(0xFFD3DBE2), round: 0);
    flat(const Rect.fromLTWH(104, 44, 32, 38), const Color(0xFF9BA7B3));
    box(const Rect.fromLTWH(108, 46, 24, 20), const Color(0xFF1F6FB8));
    text('I', 120, 56, 13, C.text);
    text('C16', 120, 24, 14, const Color(0xFF2B3743));
    dot(120, 12, 4.5, _metalD);
    dot(120, 116, 4.5, _metalD);
    line(117, 9.5, 123, 14.5, _black, 1.2);
    line(117, 113.5, 123, 118.5, _black, 1.2);
    text('6000', 120, 102, 9, const Color(0xFF2B3743));
  }

  void toggle(int pins) {
    line(120, 44, 138, 10, _metal, 9);
    dot(139, 9, 6.5, _metal);
    box(const Rect.fromLTWH(104, 36, 32, 18), _metalD, horizontal: true);
    for (var y = 40.0; y < 54; y += 4) {
      line(105, y, 135, y, const Color(0xFF55616D), 1);
    }
    box(const Rect.fromLTWH(82, 52, 76, 44), const Color(0xFF8C2F2A), round: 3);
    for (var i = 0; i < pins; i++) {
      final x = 120 + (i - (pins - 1) / 2) * 26;
      box(Rect.fromLTWH(x - 5, 95, 10, 28), _metal);
      dot(x, 114, 2.6, C.bg);
    }
  }

  void button() {
    for (final x in [76.0, 164.0]) {
      line(x, 96, x, 122, _metal, 5);
    }
    box(const Rect.fromLTWH(66, 56, 108, 42), _black, round: 5);
    box(const Rect.fromLTWH(72, 50, 96, 10), _metal, round: 2);
    box(const Rect.fromLTWH(98, 20, 44, 32), C.red, round: 9, horizontal: true);
  }

  void relay() {
    for (final x in [78.0, 100.0, 140.0, 162.0]) {
      line(x, 98, x, 124, _metal, 5);
    }
    box(const Rect.fromLTWH(60, 14, 120, 86), const Color(0xFF2264B4), round: 4);
    text('5 V DC', 120, 38, 15, C.text);
    text('10 A 250 V~', 120, 60, 12.5, C.text);
    c.drawRect(const Rect.fromLTWH(84, 76, 24, 12), _s(C.text, 1.4));
    line(126, 82, 136, 82, C.text, 1.4);
    line(136, 82, 150, 75, C.text, 1.4);
    line(150, 82, 160, 82, C.text, 1.4);
  }

  void contactor() {
    box(const Rect.fromLTWH(66, 8, 108, 114), const Color(0xFF3A4653), round: 5);
    box(const Rect.fromLTWH(84, 40, 72, 48), const Color(0xFFCBD4DC), round: 4);
    flat(const Rect.fromLTWH(104, 54, 32, 20), const Color(0xFF57636F));
    for (final y in [20.0, 108.0]) {
      for (var i = 0; i < 4; i++) {
        dot(81 + i * 26, y, 7, _metal);
        line(77 + i * 26, y - 3, 85 + i * 26, y + 3, _black, 1.6);
      }
    }
    text('KM1', 120, 47, 9, _black);
  }

  // ── Електромеханични ──

  void motor({bool brushes = false}) {
    line(176, 65, 220, 65, _metal, 9);
    box(const Rect.fromLTWH(164, 48, 14, 34), _metalD);
    box(const Rect.fromLTWH(60, 26, 106, 78), _metal, round: 10);
    box(const Rect.fromLTWH(46, 30, 18, 70), brushes ? const Color(0xFF2B3440) : const Color(0xFFE9EDF1), round: 5);
    for (final y in [48.0, 82.0]) {
      box(Rect.fromLTWH(26, y - 4, 22, 8), _copper);
    }
    if (brushes) {
      // Прозорец към колектора и четките.
      flat(const Rect.fromLTWH(76, 44, 44, 42), const Color(0xFF0D1621), round: 5);
      for (var i = 0; i < 5; i++) {
        flat(Rect.fromLTWH(82, 48 + i * 7.0, 32, 5), _copper, round: 1);
      }
      flat(const Rect.fromLTWH(90, 38, 16, 12), const Color(0xFF39424D), round: 1);
      flat(const Rect.fromLTWH(90, 80, 16, 12), const Color(0xFF39424D), round: 1);
    } else {
      flat(const Rect.fromLTWH(92, 52, 44, 10), const Color(0x44000000), round: 5);
    }
  }

  void outrunner() {
    ball(120, 65, 54, const Color(0xFF7A8794));
    dot(120, 65, 47, const Color(0xFF17202A));
    for (var i = 0; i < 14; i++) {
      final a = i * 2 * math.pi / 14;
      line(
        120 + 43 * math.cos(a - .15),
        65 + 43 * math.sin(a - .15),
        120 + 43 * math.cos(a + .15),
        65 + 43 * math.sin(a + .15),
        i.isEven ? C.red : C.blue,
        6,
      );
    }
    for (var i = 0; i < 12; i++) {
      final a = i * 2 * math.pi / 12;
      line(120 + 15 * math.cos(a), 65 + 15 * math.sin(a), 120 + 33 * math.cos(a), 65 + 33 * math.sin(a), _copper, 8);
      line(120 + 36 * math.cos(a - .12), 65 + 36 * math.sin(a - .12), 120 + 36 * math.cos(a + .12), 65 + 36 * math.sin(a + .12), _metal, 3);
    }
    ball(120, 65, 9, _metal);
  }

  void stepper() {
    box(const Rect.fromLTWH(62, 8, 116, 114), const Color(0xFF242A32), round: 14);
    dot(120, 65, 34, const Color(0xFF39434E));
    ball(120, 65, 12, _metal);
    flat(const Rect.fromLTWH(110, 53, 20, 5), const Color(0xFF6C7884), round: 1);
    for (final (x, y) in [(76.0, 22.0), (164.0, 22.0), (76.0, 108.0), (164.0, 108.0)]) {
      dot(x, y, 5.5, _metal);
      dot(x, y, 2.5, _black);
    }
    for (final (i, k) in [C.red, C.blue, C.green, C.text].indexed) {
      line(178, 82 + i * 7, 218, 88 + i * 9, k, 2.5);
    }
  }

  void servo() {
    box(const Rect.fromLTWH(46, 56, 148, 12), const Color(0xFF1F62AE), round: 2);
    box(const Rect.fromLTWH(66, 40, 108, 78), const Color(0xFF2B78CC), round: 4);
    dot(55, 62, 3.5, C.bg);
    dot(185, 62, 3.5, C.bg);
    box(const Rect.fromLTWH(132, 28, 30, 14), const Color(0xFF2B78CC));
    box(const Rect.fromLTWH(86, 14, 82, 14), const Color(0xFFE9EDF1), round: 7);
    dot(147, 21, 4, _metalD);
    for (final x in [96.0, 108.0, 120.0]) {
      dot(x, 21, 2, C.bg);
    }
    for (final (i, k) in [const Color(0xFF7A4A21), C.red, C.orange].indexed) {
      line(66, 98 + i * 6, 24, 104 + i * 7, k, 3);
    }
  }

  void solenoid(bool plunger) {
    box(Rect.fromLTWH(plunger ? 66 : 40, 52, plunger ? 166 : 160, 24), _metal, round: 4);
    box(const Rect.fromLTWH(54, 26, 10, 78), const Color(0xFF2B3440));
    box(const Rect.fromLTWH(164, 26, 10, 78), const Color(0xFF2B3440));
    for (var x = 68.0; x < 163; x += 7.5) {
      c.drawLine(Offset(x, 34), Offset(x + 3, 96), _s(_copper, 7));
      c.drawLine(Offset(x - 1.5, 38), Offset(x + .5, 90), _s(const Color(0xFFF2B27A), 1.2));
    }
    line(72, 98, 62, 124, _copper, 3);
    line(158, 98, 168, 124, _copper, 3);
  }

  void speaker() {
    box(const Rect.fromLTWH(64, 8, 112, 114), const Color(0xFF39434E), round: 12);
    ring(120, 65, 50, _metalD, 5);
    ball(120, 65, 46, const Color(0xFF232A33));
    for (final r in [38.0, 30.0]) {
      ring(120, 65, r, const Color(0xFF4A5663), 1.6);
    }
    ball(120, 65, 17, const Color(0xFF55616F));
  }

  void mic() {
    line(108, 90, 108, 126);
    line(132, 90, 132, 120);
    box(const Rect.fromLTWH(84, 34, 72, 58), _metal, round: 6, horizontal: true);
    c.drawOval(const Rect.fromLTWH(84, 20, 72, 30), _vol(const Rect.fromLTWH(84, 20, 72, 30), _metalD));
    c.drawOval(const Rect.fromLTWH(94, 24, 52, 21), _f(const Color(0xFF20262E)));
  }

  void piezo() {
    ball(108, 65, 48, const Color(0xFFC79A3B));
    ball(108, 65, 34, const Color(0xFFE4E9EE));
    dot(108, 48, 4, _metalD);
    dot(108, 23, 4, _metalD);
    c.drawPath(
      Path()
        ..moveTo(108, 48)
        ..cubicTo(150, 40, 170, 80, 226, 70),
      _s(C.red, 3),
    );
    c.drawPath(
      Path()
        ..moveTo(108, 23)
        ..cubicTo(150, 10, 180, 60, 226, 56),
      _s(const Color(0xFF39434E), 3),
    );
  }

  // ── Сензори ──

  void board(Rect r, [int pins = 4]) {
    box(r, _pcb, round: 4);
    for (var i = 0; i < pins; i++) {
      final x = r.center.dx + (i - (pins - 1) / 2) * 13;
      line(x, r.bottom - 6, x, r.bottom + 12, C.yellow, 3.4);
    }
  }

  void humidity() {
    for (var i = 0; i < 4; i++) {
      line(100 + i * 13, 96, 100 + i * 13, 124, _metal, 3.4);
    }
    box(const Rect.fromLTWH(80, 6, 80, 92), const Color(0xFF4FA3D9), round: 5);
    for (var y = 0; y < 5; y++) {
      for (var x = 0; x < 4; x++) {
        flat(Rect.fromLTWH(89 + x * 16.5, 16 + y * 15.0, 11, 9), const Color(0xFF1D4F72), round: 2);
      }
    }
  }

  void pressure() {
    for (final x in [96.0, 112.0, 128.0, 144.0]) {
      line(x, 96, x, 122, _metal, 4);
    }
    box(const Rect.fromLTWH(78, 54, 84, 44), const Color(0xFFE9EDF1), round: 4);
    box(const Rect.fromLTWH(108, 8, 24, 48), const Color(0xFFCBD4DC), round: 4, horizontal: true);
    c.drawOval(const Rect.fromLTWH(110, 5, 20, 8), _f(const Color(0xFF1B242E)));
    for (final y in [22.0, 32.0, 42.0]) {
      line(106, y, 134, y, const Color(0xFF9BA7B3), 3);
    }
    text('p', 120, 78, 19, const Color(0xFF39434E));
  }

  void reed() {
    line(8, 65, 232, 65);
    box(Rect.fromCenter(center: const Offset(120, 65), width: 130, height: 34), const Color(0xFF8FD3BF).withValues(alpha: .35), round: 16);
    line(60, 65, 126, 61, _metal, 5);
    line(114, 70, 180, 65, _metal, 5);
    frame(Rect.fromCenter(center: const Offset(120, 65), width: 130, height: 34), const Color(0x88FFFFFF), round: 16);
    box(const Rect.fromLTWH(86, 100, 34, 18), C.red);
    box(const Rect.fromLTWH(120, 100, 34, 18), C.blue);
    text('N', 103, 109, 12, C.text);
    text('S', 137, 109, 12, C.text);
  }

  void ultrasonic() {
    board(const Rect.fromLTWH(30, 18, 180, 84));
    for (final x in [74.0, 166.0]) {
      ball(x, 58, 34, _metal);
      dot(x, 58, 27, const Color(0xFF27303A));
      for (var i = -3; i <= 3; i++) {
        final h = math.sqrt(27 * 27 - i * i * 56.0);
        line(x + i * 7.5, 58 - h, x + i * 7.5, 58 + h, const Color(0xFF5A6673), 1);
        line(x - h, 58 + i * 7.5, x + h, 58 + i * 7.5, const Color(0xFF5A6673), 1);
      }
    }
    text('T', 120, 40, 12, C.text);
    text('R', 120, 70, 12, C.text);
  }

  void slot() {
    for (final x in [84.0, 100.0, 140.0, 156.0]) {
      line(x, 100, x, 124, _metal, 4);
    }
    box(const Rect.fromLTWH(68, 80, 104, 24), _black);
    box(const Rect.fromLTWH(68, 16, 38, 74), _black);
    box(const Rect.fromLTWH(134, 16, 38, 74), _black);
    flat(const Rect.fromLTWH(102, 34, 4, 22), C.red, round: 1);
    flat(const Rect.fromLTWH(134, 34, 4, 22), const Color(0xFF5A6673), round: 1);
    c.drawLine(const Offset(107, 45), const Offset(133, 45), _s(C.red.withValues(alpha: .6), 3));
  }

  void irReceiver() {
    for (final x in [104.0, 120.0, 136.0]) {
      line(x, 86, x, 126, _metal, 3.6);
    }
    box(const Rect.fromLTWH(90, 18, 60, 70), const Color(0xFF242A32));
    ball(120, 48, 23, const Color(0xFF3B2430));
  }

  void mems(String s) {
    board(const Rect.fromLTWH(64, 12, 112, 92), 6);
    box(const Rect.fromLTWH(96, 32, 46, 46), _black, round: 2);
    dot(102, 38, 2, C.dim);
    text(s, 119, 56, 11, const Color(0xFFC9D3DE));
    line(152, 40, 166, 40, C.text, 1.4);
    line(152, 40, 152, 26, C.text, 1.4);
    text('x', 170, 40, 9, C.text);
    text('y', 152, 21, 9, C.text);
  }

  void pir() {
    board(const Rect.fromLTWH(54, 78, 132, 26), 3);
    c.drawArc(const Rect.fromLTWH(70, 14, 100, 132), math.pi, math.pi, true, _vol(const Rect.fromLTWH(70, 14, 100, 66), const Color(0xFFF2F5F8)));
    for (var i = 0; i < 3; i++) {
      final r = 50 - i * 14.0;
      c.drawArc(Rect.fromLTRB(120 - r, 18 + i * 18, 120 + r, 142 - i * 18), math.pi, math.pi, false, _s(const Color(0xFFAAB6C2), 1.2));
    }
    for (final a in [-.9, -.45, 0.0, .45, .9]) {
      line(120, 80, 120 + 50 * math.sin(a), 80 - 64 * math.cos(a), const Color(0xFFAAB6C2), 1);
    }
  }

  void touch() {
    board(const Rect.fromLTWH(64, 8, 112, 98), 3);
    ball(120, 52, 34, const Color(0xFFC9A64B));
    for (final r in [28.0, 20.0, 12.0]) {
      ring(120, 52, r, const Color(0xFF9A7A2A), 1.4);
    }
  }

  // ── Уреди ──

  void panelMeter(String s) {
    box(const Rect.fromLTWH(58, 6, 124, 118), const Color(0xFF20262E), round: 8);
    flat(const Rect.fromLTWH(66, 14, 108, 74), const Color(0xFFF1F4F0), round: 4);
    const o = Offset(120, 84);
    c.drawArc(Rect.fromCircle(center: o, radius: 54), math.pi * 1.22, math.pi * .56, false, _s(_black, 1.6));
    for (var i = 0; i <= 10; i++) {
      final a = math.pi * (1.22 + .056 * i), k = Offset(math.cos(a), math.sin(a));
      c.drawLine(o + k * 54, o + k * (i.isEven ? 62 : 58), _s(_black, 1.4));
    }
    const a = math.pi * 1.6;
    c.drawLine(o, o + Offset(math.cos(a), math.sin(a)) * 56, _s(C.red, 2));
    text(s, 120, 62, 18, _black);
    flat(const Rect.fromLTWH(66, 82, 108, 34), const Color(0xFF2E3742), round: 4);
    dot(120, 98, 7, _metalD);
    line(116, 96, 124, 100, _black, 2);
  }

  void dmm() {
    box(const Rect.fromLTWH(78, 2, 84, 126), C.yellow, round: 12);
    box(const Rect.fromLTWH(84, 8, 72, 114), const Color(0xFF29313B), round: 8);
    flat(const Rect.fromLTWH(91, 15, 58, 28), const Color(0xFFB7C9B4), round: 3);
    text('12.04', 120, 29, 18, _black);
    ball(120, 73, 20, const Color(0xFF3C4753));
    line(120, 73, 132, 60, C.text, 3);
    for (var i = 0; i < 9; i++) {
      final a = math.pi * (.85 + i * .1625);
      dot(120 + 26 * math.cos(a), 73 + 26 * math.sin(a), 1.7, C.dim);
    }
    for (final (x, k) in [(102.0, C.red), (120.0, _black), (138.0, C.red)]) {
      dot(x, 111, 6, k);
      dot(x, 111, 2.5, const Color(0xFF0B1118));
    }
  }

  void instrument(int kind) {
    box(const Rect.fromLTWH(18, 14, 204, 102), const Color(0xFFCBD4DC), round: 7);
    final scr = kind == 1 || kind == 3 ? const Rect.fromLTWH(30, 26, 120, 44) : const Rect.fromLTWH(30, 24, 112, 80);
    flat(scr, const Color(0xFF081019), round: 3);
    c.save();
    c.clipRect(scr);
    if (kind == 0 || kind == 2 || kind == 4) {
      for (var i = 1; i < 8; i++) {
        line(scr.left + i * 14, scr.top, scr.left + i * 14, scr.bottom, C.grid, .8);
      }
      for (var i = 1; i < 6; i++) {
        line(scr.left, scr.top + i * 13.3, scr.right, scr.top + i * 13.3, C.grid, .8);
      }
    }
    switch (kind) {
      case 0:
        wave(scr.left, scr.right, 54, 18, 2.5, C.yellow);
        wave(scr.left, scr.right, 80, 11, 5, C.teal, 1.6);
      case 1:
        text('50.0000 Hz', 90, 48, 18, C.green);
      case 2:
        for (var ch = 0; ch < 5; ch++) {
          final y = 40 + ch * 14.0;
          final p = Path()..moveTo(scr.left, y);
          var hi = false;
          for (var i = 0; i < 16; i++) {
            final n = ((i * (ch + 3) + ch * ch) % (ch + 2)) == 0 ? !hi : hi;
            final x = scr.left + i * 7;
            if (n != hi) {
              p
                ..lineTo(x, hi ? y - 9 : y)
                ..lineTo(x, n ? y - 9 : y);
            }
            hi = n;
          }
          p.lineTo(scr.right, hi ? y - 9 : y);
          c.drawPath(p, _s(const [C.yellow, C.teal, C.pink, C.blue, C.green][ch], 1.6));
        }
      case 3:
        text('1.000 kHz', 78, 39, 14, C.teal);
        wave(40, 140, 58, 7, 3, C.yellow);
      case 4:
        final p = Path()..moveTo(scr.left, 96);
        for (var i = 0; i <= 112; i++) {
          final x = i.toDouble();
          double g(double c0, double a, double w) => a * math.exp(-math.pow((x - c0) / w, 2));
          p.lineTo(scr.left + x, 96 - (3 + 2 * math.sin(i * 2.7) + g(30, 58, 2.6) + g(60, 32, 2.6) + g(90, 18, 2.6)));
        }
        c.drawPath(p, _s(C.yellow, 1.6));
    }
    c.restore();
    final x0 = kind == 1 || kind == 3 ? 162.0 : 154.0;
    for (var i = 0; i < 6; i++) {
      final x = x0 + (i % 3) * 23, y = 34 + (i ~/ 3) * 24.0;
      i < 3 ? ball(x + 5, y, 8, const Color(0xFF4A5866)) : box(Rect.fromLTWH(x - 2, y - 5, 15, 9), const Color(0xFF8D99A5), round: 2);
    }
    for (var i = 0; i < 3; i++) {
      ball(x0 + 5 + i * 23, 98, 7, _metal);
      dot(x0 + 5 + i * 23, 98, 3, const Color(0xFF39434E));
    }
    if (kind == 1 || kind == 3) {
      for (var i = 0; i < 6; i++) {
        box(Rect.fromLTWH(32 + i * 20.0, 82, 15, 10), const Color(0xFF8D99A5), round: 2);
      }
    }
    flat(const Rect.fromLTWH(34, 116, 22, 6), const Color(0xFF55616D), round: 2);
    flat(const Rect.fromLTWH(184, 116, 22, 6), const Color(0xFF55616D), round: 2);
  }

  void probe() {
    c.save();
    c.translate(120, 60);
    c.rotate(-.42);
    line(-108, 0, -86, 0, _metal, 3);
    poly([-88, -4, -60, -11, -60, 11, -88, 4], const Color(0xFF55616D));
    box(const Rect.fromLTWH(-62, -12, 96, 24), const Color(0xFF29313B), round: 6);
    box(const Rect.fromLTWH(-58, -16, 8, 32), const Color(0xFF39434E), round: 3);
    text('×10', -8, 0, 13, C.text);
    box(const Rect.fromLTWH(34, -8, 26, 16), const Color(0xFF39434E), round: 5);
    c.drawPath(
      Path()
        ..moveTo(60, 0)
        ..cubicTo(88, 0, 92, 34, 118, 40),
      _s(const Color(0xFF39434E), 7),
    );
    c.restore();
    c.drawPath(
      Path()
        ..moveTo(62, 74)
        ..quadraticBezierTo(70, 116, 34, 112),
      _s(_black, 3.4),
    );
    poly([34, 107, 12, 110, 12, 116, 34, 118], _metalD);
  }
}
