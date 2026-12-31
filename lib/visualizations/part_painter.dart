import 'dart:math' as math;

import 'package:flutter/painting.dart';

import '../circuit_solver/devices.dart' show LampModel;
import '../core/numerics.dart';
import '../circuit_solver/sensor_devices.dart';
import '../circuit_solver/junction_devices.dart';
import '../electronics/parts.dart';
import 'palette.dart';
import 'pen.dart' show RenderQuality;

/// Изчертава символа и физическото поведение на компонент в локални
/// координати (1 = една стъпка на мрежата, оста x по направление на изводите).
///
/// Поведението зависи само от [PartState]: ток, напрежение, температура и
/// вътрешно състояние, получени от изчислителното ядро.
class PartPainter {
  /// Условна видима яркост спрямо номиналния ток. Запазваме
  /// динамичния диапазон до границата, без да симулираме лумени.
  static double ledBrightness(double current, double nominal, double limit) {
    if (current <= 0 || nominal <= 0 || limit <= 0) return 0;
    return math.log(1 + 20 * math.min(current, limit) / nominal) / math.log(1 + 20 * limit / nominal);
  }

  PartPainter(this.c, this.s, this.time, this.q, {this.idle = false, this.highlight = false, this.rot = 0});
  final Canvas c;
  final PartState s;

  /// Реално време за визуални пулсации (не участва в изчисленията).
  final double time;
  final RenderQuality q;

  /// Схемата още не е стартирана – само символът.
  final bool idle;
  final bool highlight;

  /// Завъртане на компонента (×90°) – надписите остават изправени.
  final int rot;

  late final Color color = _own(s);
  late final Paint ink = Paint()
    ..color = color
    ..style = PaintingStyle.stroke
    ..strokeWidth = .13
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round;

  static Color _own(PartState s) => displayColor(s.type.id, s.id, s.p);

  void _l(double a, double b, double x, double y) => c.drawLine(Offset(a, b), Offset(x, y), ink);
  void _poly(List<double> p, {bool close = false, bool fill = false}) {
    final path = Path()..moveTo(p[0], p[1]);
    for (var i = 2; i < p.length; i += 2) {
      path.lineTo(p[i], p[i + 1]);
    }
    if (close) path.close();
    c.drawPath(path, fill ? (Paint()..color = color) : ink);
  }

  void _leads(double x) {
    _l(-2, 0, -x, 0);
    _l(x, 0, 2, 0);
  }

  void _glow(Offset o, double r, Color col, double a) {
    if (!q.glow || a <= 0.01) return;
    c.drawCircle(
      o,
      r,
      Paint()
        ..shader = RadialGradient(
          colors: [
            col.withValues(alpha: a.clamp(0, 1)),
            col.withValues(alpha: 0),
          ],
        ).createShader(Rect.fromCircle(center: o, radius: r)),
    );
  }

  void _arrow(Offset a, Offset b, [Color? col, double w = .1]) {
    final d = b - a, n = d.distance;
    if (n < .05) return;
    final u = d / n, p = Offset(-u.dy, u.dx), h = math.min(.35, n * .6);
    final pn = Paint()
      ..color = col ?? color
      ..strokeWidth = w
      ..strokeCap = StrokeCap.round;
    c.drawLine(a, b - u * h * .7, pn);
    final e = b - u * h;
    c.drawPath(
      Path()
        ..moveTo(b.dx, b.dy)
        ..lineTo((e + p * h * .45).dx, (e + p * h * .45).dy)
        ..lineTo((e - p * h * .45).dx, (e - p * h * .45).dy)
        ..close(),
      pn..style = PaintingStyle.fill,
    );
  }

  void _txt(String t, Offset o, double size, [Color? col]) {
    // Текстът се чертае в пикселен мащаб и се умалява, за да е остър.
    final tp = TextPainter(
      text: TextSpan(
        text: t,
        style: TextStyle(fontFamily: 'Manrope', fontFamilyFallback: const ['STIX'], fontSize: 20, fontWeight: FontWeight.w600, color: col ?? color),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    c.save();
    c.translate(o.dx, o.dy);
    c.rotate(-rot * math.pi / 2);
    c.scale(size / 20);
    tp.paint(c, Offset(-tp.width / 2, -tp.height / 2));
    c.restore();
    tp.dispose();
  }

  void paint() {
    if (highlight) {
      final b = s.type.body;
      final x = b.map((e) => e.x.abs()).reduce(math.max) + .3, y = b.map((e) => e.y.abs()).reduce(math.max) + .4;
      c.drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTRB(-x, -y, x, y), const Radius.circular(.5)),
        Paint()..color = color.withValues(alpha: .13 + .05 * math.sin(time * 4)),
      );
    }
    switch (s.type.id) {
      case 'reed':
        _leads(.85);
        _l(-.85, 0, .85, s.s.isNotEmpty && s.s[0] > 0 ? 0 : -.6);
        c.drawRect(const Rect.fromLTRB(-1.3, -.8, 1.3, .8), ink);
        _txt('B', const Offset(-.2, .46), .54);
      case 'gnd':
        _l(0, 0, 0, .4);
        _l(-.7, .4, .7, .4);
        _l(-.45, .65, .45, .65);
        _l(-.2, .9, .2, .9);
      case 'labSupply' || 'smu' || 'eLoad' || 'batteryTester' || 'megohmmeter' || 'decadeBox' || 'eFuse':
        _leads(1.35);
        c.drawRect(const Rect.fromLTRB(-1.35, -.85, 1.35, .85), ink);
        final alarm = !idle && s.s.isNotEmpty && (s.type.id == 'eFuse' ? s.s[1] > 0 : const {'labSupply', 'smu'}.contains(s.type.id) && s.s[0] != 0);
        if (alarm) _glow(Offset.zero, 1.5, C.yellow, .5);
        _txt(s.type.id == 'decadeBox' ? '×10ⁿ' : s.type.prefix, Offset.zero, .72);
        if (s.type.pins[0].name == '+') _txt('+', const Offset(-1.75, -.55), .6);
      case 'vna':
        _l(-3, -1, -2.3, -1);
        _l(2.3, -1, 3, -1);
        _l(0, 1.5, 0, 2);
        c.drawRect(const Rect.fromLTRB(-2.3, -1.7, 2.3, 1.5), ink);
        _txt('1', const Offset(-1.9, -1), .6);
        _txt('2', const Offset(1.9, -1), .6);
        _txt('VNA', const Offset(0, .5), .9);
      case 'diodeQ':
        _diode();
        _txt('Q', const Offset(1.2, -.6), .6);
      case 'npnGP':
        _bjt();
      case 'nmosX':
        _fet();
      case 'opampR':
        _l(0, -3, 0, -.95);
        _l(0, 3, 0, .95);
        _opamp();
      case 'satInductor':
        _coil();
        _poly([-1.4, .95, -.4, .95, .4, .6, 1.4, .6]);
      case 'thermRes' || 'ratedRes':
        _resistor();
        if (s.type.id == 'thermRes') {
          _txt('ϑ', Offset.zero, .75);
        } else if (s.s.length > 2 && s.s[2] > 0) {
          _l(-1, -.9, 1, .9);
          _l(-1, .9, 1, -.9);
        } else {
          _txt('!', Offset.zero, .75);
        }
      case 'relayM':
        final on = s.s.length > 5 && s.s[5] > 0, arc = s.s.length > 5 && s.s[4] != 0;
        _l(-2, -2, -2, -.9);
        _l(-2, .9, -2, 2);
        c.drawRect(const Rect.fromLTRB(-2.5, -.9, -1.5, .9), ink);
        if (on) _glow(const Offset(-2, 0), 1.3, color, .6);
        _l(2, -2, 2, -.9);
        _l(2, 2, 2, .9);
        _l(2, .9, on ? 2 : 1.1, -.9);
        if (arc) _glow(const Offset(1.6, -.8), 1.2, C.orange, .9);
      case 'resistor' || 'rheostat' || 'ntc' || 'ptc' || 'ldr' || 'varistor':
        _resistor();
      case 'pot':
        _heat(1.2, .45);
        _leads(1.2);
        c.drawRect(const Rect.fromLTRB(-1.2, -.45, 1.2, .45), ink);
        final x = -1.1 + 2.2 * (1 - s.p['k']!);
        _l(0, -2, 0, -1.4);
        _l(0, -1.4, x, -1.4);
        _arrow(Offset(x, -1.4), Offset(x, -.5));
      case 'autotransformer':
        _leads(1.6);
        final coil = Path()..moveTo(-1.6, 0);
        for (var k = 0; k < 4; k++) {
          coil.arcToPoint(Offset(-1.6 + (k + 1) * .8, 0), radius: const Radius.circular(.4));
        }
        c.drawPath(coil, ink);
        _l(-1.6, .6, 1.6, .6);
        _l(0, -2, 0, 0);
      case 'capacitor' || 'elcap' || 'supercap' || 'ceramic' || 'varcap':
        _capacitor();
        if (s.type.id == 'varcap') _arrow(const Offset(-1, .9), const Offset(1, -.9));
        if (s.type.id == 'ceramic') _txt('ML', const Offset(-1, -.7), .56);
        if (s.type.id == 'supercap') _l(-.44, -1, -.44, 1);
      case 'inductor' || 'ferrite' || 'choke' || 'emagnet' || 'speaker':
        _coil();
        if (s.type.id == 'choke') _l(-1.5, .7, 1.5, .7);
        if (s.type.id == 'ferrite') c.drawRect(const Rect.fromLTRB(-1.6, -.7, 1.6, .7), ink);
      case 'transformer':
        _transformer();
      case 'diode' || 'schottky' || 'zener' || 'tvs' || 'led' || 'photodiode':
        _diode();
      case 'rgb':
        _rgb();
      case 'varicap':
        _diode();
        _l(.82, -.7, .82, .7);
      case 'laser':
        _diode();
        final b = idle ? 0.0 : clamp01(laserPower(s.p, s.cur) / .08);
        _arrow(const Offset(-.2, -.8), const Offset(1, -1.2), color.withValues(alpha: .3 + .7 * b), .07 + .15 * b);
        if (b > 0) _glow(const Offset(.9, -1.1), 1.2, color, b);
      case 'darlington':
        _bjt();
        _l(-.7, -.55, -.7, .55);
        _arrow(const Offset(-.7, .2), const Offset(-.35, .55));
      case 'npn' || 'pnp':
        _bjt();
      case 'nmos' || 'pmos' || 'njfet' || 'igbt':
        _fet();
      case 'scr' || 'triac' || 'diac':
        _thyristor();
      case 'opto':
        _opto();
      case 'vdc' || 'battery':
        _battery();
      case 'vac' || 'pulse' || 'idc':
        _circleSource();
      case 'solar':
        _solar();
      case 'switch' || 'button' || 'tswitch' || 'pwm':
        _switch();
      case 'spdt':
        final b = s.p['pos']! > .5;
        _l(-2, 0, -.9, 0);
        _l(.9, -1, 2, -1);
        _l(.9, 1, 2, 1);
        _l(-.9, 0, .85, b ? .9 : -.9);
        for (final o in const [Offset(-.9, 0), Offset(.9, -1), Offset(.9, 1)]) {
          c.drawCircle(o, .16, Paint()..color = color);
        }
      case 'fuse' || 'breaker':
        _fuse();
      case 'contactor':
        final closed = s.s.length >= 3 && s.s[2] > .5;
        _l(-4, -2, -4, -1);
        _l(-4, 1, -4, 2);
        c.drawRect(const Rect.fromLTRB(-4.65, -1, -3.35, 1), ink);
        if (closed) _glow(const Offset(-4, 0), 1.2, color, .7);
        for (final x in [0.0, 4.0]) {
          _l(x, -2, x, -1);
          _l(x, 1, x, 2);
          _l(x, 1, closed == (x == 0) ? x : x - 1, -1);
          _txt(x == 0 ? 'NO' : 'NC', Offset(x + .9, 0), .55);
        }
      case 'accumulator':
        _battery();
        final z = s.s.isEmpty ? s.p['z']! : s.s.first;
        c.drawRect(Rect.fromLTWH(-.85, .72, 1.7 * z, .26), Paint()..color = C.green);
      case 'relay':
        _relay();
      case 'lamp':
        _lamp();
      case 'solenoid':
        _coil();
        final shift = (s.s.isEmpty ? 0.0 : s.s[0] / s.p['xmax']!);
        c.drawRect(Rect.fromLTWH(-1.6 + shift, -.22, 2.1, .44), Paint()..color = C.steel);
      case 'piezo':
        _leads(.6);
        for (final x in [-.6, .6]) {
          _l(x, -.95, x, .95);
        }
        c.drawRect(Rect.fromCenter(center: Offset.zero, width: .65 + .12 * math.sin(2 * math.pi * s.p['f']! * s.t), height: 1.55), ink);
      case 'generator':
        _leads(1);
        c.drawCircle(Offset.zero, 1, ink);
        _txt('G', Offset.zero, .8);
        final phi = 2 * math.pi * s.p['f']! * s.t;
        _l(0, 0, .92 * math.cos(phi), .92 * math.sin(phi));
      case 'microphone':
        _leads(.95);
        c.drawCircle(Offset.zero, .95, ink);
        final y = -.85 + .22 * math.sin(2 * math.pi * s.p['f']! * s.t) * s.p['Pa']! / 10;
        _l(-.8, y, .8, y);
        _txt('MIC', Offset.zero, .5);
      case 'brushed':
        _motor();
        _l(-1.15, -.35, -1.15, .35);
        _l(1.15, -.35, 1.15, .35);
      case 'bldc' || 'stepper' || 'servo' || 'induction' || 'synchronous':
        final mark = switch (s.type.id) {
          'bldc' => 'BL',
          'stepper' => 'ST',
          'servo' => 'θ',
          'induction' => 'IM',
          _ => 'SM',
        };
        _leads(1);
        c.drawCircle(Offset.zero, 1, ink);
        _txt(mark, Offset.zero, .6);
        final phase = s.type.id == 'induction' || s.type.id == 'synchronous';
        final theta = idle
            ? 0.0
            : phase
            ? (s.s.length > 2 ? s.s[2] : 2 * math.pi * s.t * s.p['f']! * (1 - (s.p['slip'] ?? 0)) / s.p['pairs']!)
            : s.s.isEmpty
            ? 0.0
            : s.s[0];
        c.drawCircle(Offset(.79 * math.cos(theta), .79 * math.sin(theta)), .14, Paint()..color = color);
      case 'motor':
        _motor();
      case 'vcvs' || 'vccs':
        _poly([2, -1.2, 3, 0, 2, 1.2, 1, 0], close: true);
        _l(2, -2, 2, -1.2);
        _l(2, 1.2, 2, 2);
        for (final y in const [-2.0, 2.0]) {
          _l(-3, y, -2, y);
          c.drawCircle(Offset(-1.85, y), .15, Paint()..color = color);
          _txt(y < 0 ? '+' : '−', Offset(-1.2, y), .8);
        }
        if (s.type.id == 'vcvs') {
          _txt('+', const Offset(2, -.5), .7);
          _txt('−', const Offset(2, .45), .7);
        } else {
          _l(2, .7, 2, -.6);
          _poly([1.7, -.25, 2, -.7, 2.3, -.25]);
        }
      case 'opamp' || 'comparator':
        _opamp();
      case 'logicIO':
        _chip(const Rect.fromLTRB(-3, -4, 3, 4), 'I/O');
      case 'pic16f84a' || 'pic18f452' || 'atmega328p':
        _chip(const Rect.fromLTRB(-3, -3, 3, 3), switch (s.type.id) {
          'pic16f84a' => '16F84A',
          'pic18f452' => '18F452',
          _ => '328P',
        });
      case 'stm32f103c8t6':
        _chip(const Rect.fromLTRB(-3, -3, 3, 3), 'F103');
      case 'ne555':
        _chip(const Rect.fromLTRB(-3, -3, 3, 3), '555');
      case 'lm317':
        _chip(const Rect.fromLTRB(-3, -2, 3, 2), '317');
      case 'lm358':
        _chip(const Rect.fromLTRB(-3, -4, 3, 4), '358');
      case 'lm386':
        _chip(const Rect.fromLTRB(-3, -3, 3, 3), '386');
      case 'ne556':
        _chip(const Rect.fromLTRB(-3, -7, 3, 7), '556');
        for (var i = 0; !idle && i < 2 && s.s.isNotEmpty; i++) {
          if (s.s[i] > .5) _glow(Offset(2.6, i == 0 ? -2 : 6), 1.2, C.green, .8);
        }
      case 'regulator':
        _heatP(const Offset(0, -.2), 1.8);
        _chip(const Rect.fromLTRB(-2, -1.3, 2, 1.1), '${_n(s.p['Un']!)} V');
      case 'rcd':
        final tripped = s.s.isNotEmpty && s.s[0] == 1;
        for (final y in [-2.0, 2.0]) {
          _l(-2, y, -1, y);
          _l(1, y, 2, y);
          _l(-1, y, 1, tripped ? y * .55 : y);
        }
        _txt('RCD', Offset.zero, .8);
      case 'quartz' || 'ceramicRes' || 'saw' || 'gdt' || 'thermalCutoff':
        _leads(1.2);
        c.drawRect(const Rect.fromLTRB(-1.2, -.8, 1.2, .8), ink);
        if (s.s.isNotEmpty && s.s[0] == 1) _glow(Offset.zero, 1, color, .7);
        _txt(s.type.prefix, Offset.zero, .72);
      case 'wattmeter':
        _l(-2, -2, 2, -2);
        _l(-2, 2, 2, 2);
        _txt('I+  →  I−', const Offset(0, -1.3), .62);
        _txt('W', Offset.zero, 1.3);
        _txt('U+    U−', const Offset(0, 1.3), .62);
      case 'ohmmeter' || 'multimeter' || 'signalGen' || 'counter' || 'scope' || 'probe' || 'logic' || 'spectrum':
        _leads(1.25);
        c.drawRect(const Rect.fromLTRB(-1.25, -.85, 1.25, .85), ink);
        _txt(s.type.id == 'probe' ? '10:1' : s.type.prefix, Offset.zero, .68);
      case 'ammeter' || 'voltmeter':
        _leads(1);
        c.drawCircle(Offset.zero, 1, Paint()..color = C.bg2);
        c.drawCircle(Offset.zero, 1, ink);
        _txt(s.type.id == 'ammeter' ? 'A' : 'V', Offset.zero, 1.05);
      default:
        if (s.type.model is SensorModel) {
          _l(-2, -2, -1.4, -1.3);
          _l(-2, 2, -1.4, 1.3);
          _l(1.4, 0, 2, 0);
          c.drawRect(const Rect.fromLTRB(-1.4, -1.3, 1.4, 1.3), ink);
          _txt(sensorSymbol(s.type.id), Offset.zero, .85);
          _txt('+', const Offset(-1, -.9), .48);
          _txt('0', const Offset(-1, .9), .48);
          if (!idle && s.u.abs() > 1e-8) {
            final ratio = clamp01((s.v[2] - s.v[1]) / s.u);
            c.drawRect(Rect.fromLTWH(-.8, .65, 1.8 * ratio, .24), Paint()..color = C.green);
          }
          return;
        }
        _leads(1.2);
        c.drawRect(const Rect.fromLTRB(-1.2, -.6, 1.2, .6), ink);
    }
  }

  static String _n(double v) => v == v.roundToDouble() ? '${v.round()}' : v.toStringAsFixed(1);

  // ── Топлина ──

  /// Прегряване над околната температура от топлинния модел (K).
  double get _dT => idle ? 0 : s.power * (s.p['Rθ'] ?? 40);

  void _heat(double hx, double hy) {
    final x = clamp01(_dT / 400);
    if (x < .01) return;
    final col = Color.lerp(const Color(0xFFFF4020), const Color(0xFFFFE08A), x)!;
    _glow(Offset.zero, hx * (1.1 + x * .9), col, .15 + .6 * x);
    c.drawRect(Rect.fromLTRB(-hx, -hy, hx, hy), Paint()..color = col.withValues(alpha: .15 + .7 * x));
    if (x > .12 && q.level > 0) {
      // Конвективни струи: интензивността следва прегряването.
      for (var k = -1; k <= 1; k++) {
        final f = (time * .5 + k * .33) % 1;
        final path = Path()..moveTo(k * .7, -hy - .2 - f * .9);
        for (var j = 1; j <= 8; j++) {
          path.lineTo(k * .7 + .12 * math.sin(j * 1.2 + time * 4), -hy - .2 - f * .9 - j * .07);
        }
        c.drawPath(
          path,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = .07
            ..color = col.withValues(alpha: x * (1 - f)),
        );
      }
    }
  }

  void _heatP(Offset o, double r) {
    if (idle) return;
    final x = clamp01(s.power.abs() / 10);
    _glow(o, r * (1 + x), const Color(0xFFFF6030), .6 * x);
  }

  void _resistor() {
    _heat(1.3, .5);
    _leads(1.3);
    c.drawRect(const Rect.fromLTRB(-1.3, -.5, 1.3, .5), ink);
    switch (s.type.id) {
      case 'rheostat':
        final x = -1.2 + 2.4 * s.p['k']!;
        _arrow(Offset(x, -1.25), Offset(x, -.52));
        c.drawRect(Rect.fromLTRB(-1.3, -.5, x, .5), Paint()..color = color.withValues(alpha: .25));
      case 'ntc' || 'ptc':
        _l(-1.3, .95, -.8, .95);
        _l(-.8, .95, 1, -.95);
        _txt(s.type.id == 'ntc' ? '−t°' : '+t°', const Offset(1.45, -1), .7);
        final t = clamp01((s.p['T']! + 40) / 165);
        c.drawRect(
          const Rect.fromLTRB(-1.2, -.4, 1.2, .4),
          Paint()..color = Color.lerp(const Color(0xFF3F8CFF), const Color(0xFFFF4B3A), t)!.withValues(alpha: .45),
        );
      case 'ldr':
        final e = clamp01((math.log(s.p['E']!) / math.ln10 + 1) / 5);
        for (final x in [-.6, .1]) {
          _arrow(Offset(x - .6, -1.7), Offset(x, -.7), const Color(0xFFFFE066).withValues(alpha: .25 + .75 * e));
        }
        _glow(const Offset(0, -.2), 1.8, const Color(0xFFFFE066), e * .5);
      case 'varistor':
        _l(-1.3, .95, -.8, .95);
        _l(-.8, .95, 1, -.95);
        _txt('U', const Offset(1.4, -.95), .65);
        if (!idle && s.cur.abs() > 1e-3) _glow(Offset.zero, 1.8, color, clamp01(.3 + math.log(s.cur.abs() * 1e3) / 12));
    }
  }

  void _capacitor() {
    final el = s.type.id == 'elcap' || s.type.id == 'supercap';
    _leads(.25);
    final u = idle
        ? 0.0
        : s.x.length > 1
        ? s.x[1]
        : s.u;
    final ref = math.max(1.0, el ? s.p['Umax']! * .5 : 12.0);
    final x = clamp01(u.abs() / ref);
    // Поле между плочите ∝ u; посоката е от + към −.
    if (x > .01) {
      c.drawRect(const Rect.fromLTRB(-.22, -.95, .22, .95), Paint()..color = color.withValues(alpha: .15 + .55 * x));
      _glow(Offset.zero, 1.6, color, x * .45);
      final n = (x * 5).ceil();
      for (var k = 0; k < n; k++) {
        final y = -.8 + 1.6 * (k + .5) / n;
        _sign(Offset(-.55, y), u > 0);
        _sign(Offset(.55, y), u < 0);
      }
    }
    final p = Paint()
      ..color = color
      ..strokeWidth = .18
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    c.drawLine(const Offset(-.25, -1), const Offset(-.25, 1), p);
    if (el) {
      c.drawPath(
        Path()
          ..moveTo(.5, -1)
          ..quadraticBezierTo(.05, 0, .5, 1),
        p,
      );
      _txt('+', const Offset(-1, -.7), .8);
    } else {
      c.drawLine(const Offset(.25, -1), const Offset(.25, 1), p);
    }
  }

  void _sign(Offset o, bool plus) {
    final p = Paint()
      ..color = plus ? C.red : C.blue
      ..strokeWidth = .09;
    c.drawLine(o.translate(-.13, 0), o.translate(.13, 0), p);
    if (plus) c.drawLine(o.translate(0, -.13), o.translate(0, .13), p);
  }

  void _coil() {
    final i = idle ? 0.0 : s.cur;
    // Енергията на полето определя видимата сила: W = LI²/2 спрямо 1 mJ…1 J.
    final w = s.p['L']! * i * i / 2;
    final f = i == 0 ? 0.0 : clamp01((math.log(w + 1e-12) / math.ln10 + 7) / 6);
    if (f > .02) {
      _glow(Offset.zero, 2.2, color, f * .45);
      final n = 1 + (f * 2.9).floor();
      for (var k = 1; k <= n; k++) {
        final r = Rect.fromCenter(center: Offset.zero, width: 3.0 + k * .35, height: .9 + k * .55);
        final pn = Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = .06
          ..color = C.blue.withValues(alpha: (.25 + .5 * f) / k.toDouble().clamp(1, 2));
        c.drawOval(r, pn);
        // Стрелки по силовите линии: посоката следва знака на тока.
        final d = i > 0 ? 1.0 : -1.0;
        final y = -r.height / 2;
        c.drawPath(
          Path()
            ..moveTo(-.18 * d, y - .16)
            ..lineTo(.14 * d, y)
            ..lineTo(-.18 * d, y + .16),
          pn,
        );
      }
    }
    _leads(1.4);
    final path = Path()..moveTo(-1.4, 0);
    for (var k = 0; k < 4; k++) {
      path.arcToPoint(Offset(-1.4 + (k + 1) * .7, 0), radius: const Radius.circular(.35));
    }
    c.drawPath(path, ink);
    if (s.type.id == 'emagnet') {
      c.drawRect(const Rect.fromLTRB(-1.3, .15, 1.3, .5), Paint()..color = C.steel);
      if (f > .3) {
        _txt(i > 0 ? 'N' : 'S', const Offset(1.7, .75), .7, C.red);
        _txt(i > 0 ? 'S' : 'N', const Offset(-1.7, .75), .7, C.blue);
      }
    } else if (s.type.id == 'speaker') {
      // Отклонение на мембраната ∝ сила B·l·i.
      final x = idle ? 0.0 : (s.p['Bl']! * i / 10).clamp(-.35, .35);
      c.drawPath(
        Path()
          ..moveTo(-.4, .3 + x)
          ..lineTo(.4, .3 + x)
          ..lineTo(1, 1 + x)
          ..lineTo(-1, 1 + x)
          ..close(),
        ink,
      );
      for (var k = 0; k < 3; k++) {
        final a = clamp01(x.abs() * 3) * (1 - k / 3);
        c.drawArc(
          Rect.fromCircle(center: const Offset(0, .6), radius: .9 + k * .35),
          .8,
          1.54,
          false,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = .07
            ..color = color.withValues(alpha: a),
        );
      }
    }
  }

  void _transformer() {
    final n1 = s.p['N1']!, n2 = s.p['N2']!, l1 = s.p['L1']!;
    // Магнитизиращ ток i₁ + (N₂/N₁)·i₂ → поток в магнитопровода.
    final im = idle ? 0.0 : s.i[0] + s.i[2] * n2 / n1;
    final u = idle ? 0.0 : clamp01((l1 * im).abs() / 0.08) * im.sign;
    final core = Paint()..color = C.steel.withValues(alpha: .55);
    const r = Rect.fromLTRB(-.42, -2, .42, 2);
    c.drawRect(r, core);
    if (u != 0) {
      c.drawRect(r, Paint()..color = C.blue.withValues(alpha: .65 * u.abs()));
      for (final y in [-1.2, 0.0, 1.2]) {
        _arrow(Offset(0, y + .4 * u.sign), Offset(0, y - .4 * u.sign), C.text.withValues(alpha: .2 + .8 * u.abs()), .07);
      }
      _glow(Offset.zero, 2.4, C.blue, u.abs() * .25);
    }
    void coil(double x, double dir) {
      c.drawPath(
        Path()
          ..moveTo(2 * dir, -2)
          ..lineTo(x, -2)
          ..lineTo(x, -1.6),
        ink,
      );
      c.drawPath(
        Path()
          ..moveTo(2 * dir, 2)
          ..lineTo(x, 2)
          ..lineTo(x, 1.6),
        ink,
      );
      final p = Path()..moveTo(x, -1.6);
      for (var k = 0; k < 4; k++) {
        p.arcToPoint(Offset(x, -1.6 + (k + 1) * .8), radius: const Radius.circular(.4), clockwise: dir < 0);
      }
      c.drawPath(p, ink);
      c.drawCircle(Offset(x + .45 * dir, -1.5), .11, Paint()..color = color);
    }

    coil(-1, -1);
    coil(1, 1);
    _txt('${n1.round()}', const Offset(-1.75, 0), .55, C.dim);
    _txt('${n2.round()}', const Offset(1.75, 0), .55, C.dim);
  }

  void _rgb() {
    int value(int j) => idle ? 0 : (255 * ledBrightness(-s.i[j], .02, s.p['Imax']!)).round();
    final mix = Color.fromARGB(255, value(1), value(2), value(3));
    _l(-2, 0, -1, 0);
    _l(-1, -2, -1, 2);
    for (final y in [-2.0, 0.0, 2.0]) {
      _l(-1, y, -.4, y);
      _poly([-.4, y - .4, -.4, y + .4, .4, y], close: true);
      _l(.4, y - .4, .4, y + .4);
      _l(.4, y, 2, y);
    }
    final bright = math.max(value(1), math.max(value(2), value(3))) / 255;
    if (bright > 0) {
      _glow(Offset.zero, 2.4, mix, bright);
      c.drawCircle(const Offset(1, -1), .45, Paint()..color = mix);
    }
  }

  void _diode() {
    final id = s.type.id;
    final i = idle ? 0.0 : s.cur;
    final fwd = i > 1e-6;
    _leads(.6);
    if (id == 'led') {
      final b = ledBrightness(i, s.p['Inom']!, s.p['Imax']!);
      final over = i > s.p['Imax']!;
      if (b > 0) {
        // Поток ∝ ток; видимият ореол – по логаритмичния усет на окото.

        _glow(Offset.zero, 1 + 2.4 * b, color, b);
        for (final k in [0.0, .55]) {
          _arrow(Offset(.1 + k, -.8), Offset(.65 + k, -1.6), color.withValues(alpha: .3 + .7 * b), .09);
        }
        if (over) _txt('!', Offset(-.9, -1.2 + .08 * math.sin(time * 14)), 1.1, C.red);
      } else {
        _arrow(const Offset(.1, -.8), const Offset(.65, -1.6), color.withValues(alpha: .3), .07);
      }
      _poly([-.6, -.7, -.6, .7, .6, 0], close: true, fill: b > 0);
    } else {
      // Потенциална бариера: широчината намалява при право напрежение.
      if (!idle) {
        final bar = clamp01((.7 - s.u) / 6);
        if (s.u < .3) {
          c.drawRect(Rect.fromLTRB(.45 - bar * .8, -.75, .6, .75), Paint()..color = C.red.withValues(alpha: .25));
        }
      }
      // Запълването означава проводимост. Ореол има само при излъчване.
      _poly([-.6, -.7, -.6, .7, .6, 0], close: true, fill: fwd);
    }
    switch (id) {
      case 'zener' || 'tvs':
        _poly([.3, -.95, .6, -.7, .6, .7, .9, .95]);
        if (i < -1e-6) _l(.72, -.65, .72, .65);
      case 'schottky':
        _poly([.25, -.45, .25, -.7, .6, -.7, .6, .7, .95, .7, .95, .45]);
      default:
        _l(.6, -.7, .6, .7);
    }
    if (id == 'photodiode') {
      final e = clamp01(s.p['Ee']! / 50);
      for (final x in [-.5, .1]) {
        _arrow(Offset(x - .5, -1.75), Offset(x, -.9), C.yellow.withValues(alpha: .15 + .85 * e));
      }
    }
  }

  void _bjt() {
    final pol = s.type.id == 'pnp' ? -1 : 1;
    final ic = idle ? 0.0 : s.i[0].abs(), ib = idle ? 0.0 : s.i[1].abs();
    c.drawCircle(const Offset(.2, 0), 1.35, Paint()..color = color.withValues(alpha: .10));
    c.drawCircle(const Offset(.2, 0), 1.35, ink..strokeWidth = .09);
    ink.strokeWidth = .13;
    if (ic > 1e-7) _glow(const Offset(.2, 0), 2, color, clamp01(.2 + math.log(1 + ic * 1e3) / 9));
    if (ib > 1e-9) {
      c.drawLine(
        const Offset(-.35, -.7),
        const Offset(-.35, .7),
        Paint()
          ..color = C.yellow.withValues(alpha: clamp01(.3 + math.log(1 + ib * 1e6) / 10))
          ..strokeWidth = .35,
      );
    }
    _l(-2, 0, -.3, 0);
    c.drawLine(
      const Offset(-.3, -.8),
      const Offset(-.3, .8),
      Paint()
        ..color = color
        ..strokeWidth = .2,
    );
    _poly([-.3, -.35, 1, -1, 1, -2]);
    _poly([-.3, .35, 1, 1, 1, 2]);
    pol > 0 ? _arrow(const Offset(.2, .6), const Offset(.85, .93)) : _arrow(const Offset(.7, .85), const Offset(.05, .52));
  }

  void _fet() {
    final id = s.type.id;
    final on = !idle && s.i[0].abs() > 1e-9;
    c.drawCircle(const Offset(.2, 0), 1.35, Paint()..color = color.withValues(alpha: .10));
    c.drawCircle(const Offset(.2, 0), 1.35, ink..strokeWidth = .09);
    ink.strokeWidth = .13;
    if (on) _glow(const Offset(.2, 0), 2, color, clamp01(.2 + math.log(1 + s.i[0].abs() * 1e3) / 9));
    final jf = id == 'njfet';
    // Канал: плътността следва напрежението над прага.
    final vt = id == 'igbt' ? s.p['Ut']! : (jf ? s.p['Up']! : s.p['Ut']!);
    final pol = id == 'pmos' ? -1 : 1;
    final ov = idle ? 0.0 : pol * (s.v[1] - s.v[2]) - vt;
    final ch = clamp01(ov / (jf ? -vt : 3));
    if (ch > 0) {
      c.drawLine(
        const Offset(0, -.85),
        const Offset(0, .85),
        Paint()
          ..color = C.teal.withValues(alpha: .35 + .65 * ch)
          ..strokeWidth = .15 + .3 * ch,
      );
    }
    _l(-2, 0, -.45, 0);
    if (jf) {
      _l(0, -.85, 0, .85);
      _arrow(const Offset(-1, 0), const Offset(-.05, 0));
    } else {
      _l(-.45, -.75, -.45, .75);
      if (id == 'igbt') {
        _l(-.1, -.85, -.1, .85);
      } else {
        for (final y in [-.65, 0.0, .65]) {
          _l(0, y - .22, 0, y + .22);
        }
      }
    }
    if (id == 'igbt') {
      _poly([-.1, -.4, 1, -1, 1, -2]);
      _poly([-.1, .4, 1, 1, 1, 2]);
      _arrow(const Offset(.3, .62), const Offset(.9, .95));
    } else {
      _poly([0, -.65, 1, -.65, 1, -2]);
      _poly([0, .65, 1, .65, 1, 2]);
      if (!jf) {
        _l(0, 0, 1, 0);
        _l(1, 0, 1, .65);
        pol > 0 ? _arrow(const Offset(.75, 0), const Offset(.1, 0)) : _arrow(const Offset(.25, 0), const Offset(.9, 0));
      }
    }
  }

  void _thyristor() {
    final on = !idle && s.s.isNotEmpty && s.s[0] != 0;
    _leads(.6);
    if (on) _glow(Offset.zero, 1.8, color, .55);
    if (s.type.id == 'scr') {
      _poly([-.6, -.7, -.6, .7, .6, 0], close: true, fill: on);
      _l(.6, -.7, .6, .7);
    } else {
      _poly([-.6, -.05, -.6, -1, .6, -.5], close: true, fill: on && s.s[0] > 0);
      _poly([.6, .05, .6, 1, -.6, .5], close: true, fill: on && s.s[0] < 0);
      _l(.6, -1, .6, 1);
      _l(-.6, -1, -.6, 1);
    }
    if (s.type.id != 'diac') {
      _poly([1, 2, 1, 1, .6, s.type.id == 'scr' ? .3 : .6]);
      final ig = idle ? 0.0 : s.i[2].abs();
      if (ig >= s.p['Igt']!) _glow(const Offset(.8, .8), .9, C.yellow, .8);
    }
  }

  void _opto() {
    c.drawRect(const Rect.fromLTRB(-2.2, -1.7, 2.2, 1.7), Paint()..color = color.withValues(alpha: .08));
    c.drawRect(const Rect.fromLTRB(-2.2, -1.7, 2.2, 1.7), ink);
    _poly([-3, -1, -1.2, -1, -1.2, 1, -3, 1]);
    final i = idle ? 0.0 : math.max(0.0, s.i[0]);
    final x = clamp01(i / .01);
    _poly([-1.65, -.35, -.75, -.35, -1.2, .35], close: true, fill: x > .01);
    _l(-1.65, .35, -.75, .35);
    if (x > .01) {
      _glow(const Offset(-1.2, 0), 1.3, C.red, x);
      for (final y in [-.3, .3]) {
        // Светлината е единствената връзка между двете страни.
        final f = (time * 1.5 + y) % 1;
        c.drawCircle(Offset(-.6 + f * 1.1, y), .09, Paint()..color = C.red.withValues(alpha: x));
        _arrow(Offset(-.5, y), Offset(.35, y), C.red.withValues(alpha: .3 + .7 * x), .06);
      }
    }
    c.drawLine(
      const Offset(.8, -.8),
      const Offset(.8, .8),
      Paint()
        ..color = color
        ..strokeWidth = .2,
    );
    _poly([.8, -.4, 1.4, -1, 3, -1]);
    _poly([.8, .4, 1.4, 1, 3, 1]);
    _arrow(const Offset(.95, .55), const Offset(1.35, .95));
  }

  void _battery() {
    _leads(.3);
    final p = Paint()
      ..color = color
      ..strokeCap = StrokeCap.round;
    c.drawLine(const Offset(-.3, -1), const Offset(-.3, 1), p..strokeWidth = .15);
    c.drawLine(const Offset(.3, -.5), const Offset(.3, .5), p..strokeWidth = .34);
    _txt('+', const Offset(-1, -.65), .95, C.red);
    _txt('−', const Offset(1, -.65), .95, C.blue);
    if (!idle && s.cur < -1e-9) _glow(Offset.zero, 1.5, color, .25);
    if (s.type.id == 'battery') {
      final loss = idle ? 0.0 : clamp01(s.cur * s.cur * s.p['r']! / 5);
      _glow(Offset.zero, 1.8, const Color(0xFFFF6030), loss * .7);
    }
  }

  void _circleSource() {
    _leads(1);
    c.drawCircle(Offset.zero, 1, ink);
    switch (s.type.id) {
      case 'vac':
        final path = Path()..moveTo(-.6, 0);
        for (var k = 1; k <= 20; k++) {
          path.lineTo(-.6 + 1.2 * k / 20, -.4 * math.sin(2 * math.pi * k / 20));
        }
        c.drawPath(path, ink);
        if (!idle) {
          final u = clamp01(s.u.abs() / (s.p['U']! * math.sqrt2 + 1e-9));
          _glow(Offset(-.9 * s.u.sign, 0), 1, C.red, u * .7);
        }
      case 'pulse':
        _poly([-.6, .3, -.3, .3, -.3, -.35, .15, -.35, .15, .3, .6, .3]);
      default:
        _arrow(const Offset(.6, 0), const Offset(-.6, 0));
    }
    if (s.type.id != 'vac') {
      _txt('+', const Offset(-1.45, -.6), .8, C.red);
      _txt('−', const Offset(1.45, -.6), .8, C.blue);
    }
  }

  void _solar() {
    final g = clamp01(s.p['G']! / 1000);
    _leads(1.2);
    c.drawRect(const Rect.fromLTRB(-1.2, -.7, 1.2, .7), Paint()..color = Color.lerp(const Color(0xFF0B2545), const Color(0xFF1E6FD9), g)!);
    c.drawRect(const Rect.fromLTRB(-1.2, -.7, 1.2, .7), ink);
    for (final x in [-.4, .4]) {
      _l(x, -.7, x, .7);
    }
    for (final x in [-.7, 0.0, .7]) {
      _arrow(Offset(x - .4, -1.8), Offset(x, -.85), C.yellow.withValues(alpha: .1 + .9 * g));
    }
    _txt('+', const Offset(-1.6, .55), .8, C.red);
    _txt('−', const Offset(1.6, .55), .8, C.blue);
  }

  void _switch() {
    final closed = s.type.id == 'switch' || s.type.id == 'button' ? s.p['on']! > .5 : (s.s.isEmpty ? s.p['on'] == 1 : s.s[0] > .5);
    _leads(.9);
    final dot = Paint()..color = color;
    c.drawCircle(const Offset(-.9, 0), .16, dot);
    c.drawCircle(const Offset(.9, 0), .16, dot);
    if (s.type.id == 'button') {
      final y = closed ? -.16 : -.65;
      _l(-1, y, 1, y);
      _l(0, y, 0, y - .55);
      _l(-.35, y - .55, .35, y - .55);
    } else {
      closed ? _l(-.9, 0, .9, 0) : _l(-.9, 0, .7, -.95);
    }
    if (s.type.id == 'pwm') _poly([-.7, 1.1, -.35, 1.1, -.35, .6, .1, .6, .1, 1.1, .5, 1.1, .5, .6, .8, .6]);
  }

  void _fuse() {
    final blown = s.s.length > 1 && s.s[1] > .5;
    final load = s.s.isEmpty || idle ? 0.0 : clamp01(s.s[0] / s.p['I2t']!);
    _leads(1.2);
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTRB(-1.2, -.45, 1.2, .45), const Radius.circular(.2)), ink);
    if (s.type.id == 'breaker') {
      _l(-1.2, 0, -.6, 0);
      _l(.6, 0, 1.2, 0);
      blown ? _l(-.6, 0, .4, -.9) : _l(-.6, 0, .6, 0);
    } else if (blown) {
      _l(-1.2, 0, -.35, .1);
      _l(.35, -.1, 1.2, 0);
      for (var k = 0; k < 5; k++) {
        c.drawCircle(Offset(.3 * math.cos(k * 1.3), .22 * math.sin(k * 2.1)), .07, Paint()..color = C.orange.withValues(alpha: .6));
      }
    } else {
      c.drawLine(
        const Offset(-1.2, 0),
        const Offset(1.2, 0),
        Paint()
          ..strokeWidth = .1
          ..color = Color.lerp(color, const Color(0xFFFF3B20), load)!,
      );
      _glow(Offset.zero, 1.3, const Color(0xFFFF6A20), load);
    }
  }

  void _relay() {
    final on = s.s.length > 2 && s.s[2] > .5;
    final i = idle ? 0.0 : s.cur.abs();
    _poly([-3, -2, -2, -2, -2, -1]);
    _poly([-3, 2, -2, 2, -2, 1]);
    c.drawRect(const Rect.fromLTRB(-2.6, -1, -1.4, 1), ink);
    _l(-2.6, .6, -1.4, -.6);
    _glow(const Offset(-2, 0), 1.7, C.blue, clamp01(i / s.p['Ion']!) * .8);
    // Механична връзка котва–контакт.
    for (var x = -1.3; x < (on ? 1.2 : .7); x += .3) {
      _l(x, 0, x + .12, 0);
    }
    _poly([3, -2, 3, -1]);
    _poly([1, -2, 1, -1]);
    final dot = Paint()..color = color;
    for (final o in const [Offset(3, -1), Offset(1, -1), Offset(2, 1)]) {
      c.drawCircle(o, .15, dot);
    }
    _l(2, 1, 2, 2);
    on ? _l(2, 1, 3, -1) : _l(2, 1, 1, -1);
  }

  void _lamp() {
    final t = idle || s.s.isEmpty ? LampModel.t0 : s.s[0];
    final p = idle ? 0.0 : LampModel.radiated(s.p, math.max(t, LampModel.t0)) / s.p['Pn']!;
    if (t > 800) {
      final col = blackbody(t);
      final b = clamp01(math.pow(p, .45).toDouble());
      _glow(Offset.zero, 1.2 + 2.6 * b, col, .2 + .8 * b);
      c.drawCircle(Offset.zero, 1, Paint()..color = col.withValues(alpha: .25 + .6 * b));
    }
    _leads(1);
    c.drawCircle(Offset.zero, 1, ink);
    _l(-.7, -.7, .7, .7);
    _l(-.7, .7, .7, -.7);
  }

  void _motor() {
    _leads(1.1);
    c.drawCircle(Offset.zero, 1.1, Paint()..color = C.bg2);
    c.drawCircle(Offset.zero, 1.1, ink);
    final w = idle || s.x.length < 2 ? 0.0 : s.x[1];
    // Видимото въртене е забавено, но пропорционално на действителните обороти.
    final a = s.s.length > 2 && s.s[2] != 0 ? s.s[2] * .1 : time * w * .03;
    c.save();
    c.rotate(a);
    for (var k = 0; k < 3; k++) {
      c.rotate(2 * math.pi / 3);
      c.drawPath(
        Path()
          ..moveTo(0, 0)
          ..quadraticBezierTo(.5, -.35, .95, -.1)
          ..quadraticBezierTo(.55, .15, 0, 0),
        Paint()..color = color.withValues(alpha: .75),
      );
    }
    c.restore();
    _txt('M', const Offset(0, 0), .75, C.text);
    if (w.abs() > 1) _glow(Offset.zero, 1.9, color, clamp01(w.abs() / 400) * .5);
  }

  void _opamp() {
    _poly([-2, -1.9, -2, 1.9, 2, 0], close: true);
    c.drawPath(
      Path()
        ..moveTo(-2, -1.9)
        ..lineTo(-2, 1.9)
        ..lineTo(2, 0)
        ..close(),
      Paint()..color = color.withValues(alpha: .1),
    );
    _l(-3, -1, -2, -1);
    _l(-3, 1, -2, 1);
    _l(2, 0, 3, 0);
    _txt('−', const Offset(-1.55, -1), .9);
    _txt('+', const Offset(-1.55, 1), .9);
    if (!idle) {
      final sat = s.type.id == 'opamp' && s.s.isNotEmpty && s.s[0] != 0;
      if (sat) _glow(Offset.zero, 2.2, C.red, .4);
      if (s.type.id == 'comparator' && s.s[0] > .5) _glow(const Offset(1, 0), 1.8, C.green, .6);
    }
  }

  void _chip(Rect r, String label) {
    c.drawRect(r, Paint()..color = color.withValues(alpha: .1));
    c.drawRect(r, ink);
    for (final p in s.type.pins) {
      final o = Offset(p.at.x.toDouble(), p.at.y.toDouble());
      final e = Offset(o.dx.clamp(r.left, r.right), o.dy.clamp(r.top, r.bottom));
      c.drawLine(o, e, ink);
      final into = e - o;
      _txt(p.name, e + (into.distance == 0 ? Offset.zero : into / into.distance) * (into.dx != 0 ? .9 : .5), .5, C.dim);
    }
    _txt(label, Offset(0, s.type.id == 'ne555' ? .2 : -.5), .9);
    if (s.type.id == 'ne555' && !idle && s.s.isNotEmpty && s.s[0] > .5) _glow(const Offset(2.6, 0), 1.2, C.green, .8);
  }
}
