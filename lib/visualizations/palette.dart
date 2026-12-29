import 'dart:math' as math;

import 'package:flutter/painting.dart';

import '../electronics/parts.dart' show PartLib;

/// Цветове на „екрана“ на симулатора. Той е тъмен и в двете теми, както
/// екранът на осцилоскоп: светещите следи се четат само на тъмен фон.
class C {
  static const bg = Color(0xFF0B172A);
  static const bg2 = Color(0xFF10213A);
  static const grid = Color(0xFF1B3050);
  static const line = Color(0xFF6F8AA8);
  static const text = Color(0xFFEAF4F8);
  static const dim = Color(0xFF9DB2C7);
  static const teal = Color(0xFF1ABC9C);
  static const blue = Color(0xFF4DA3FF);
  static const violet = Color(0xFFB07CFF);
  static const orange = Color(0xFFFF9F43);
  static const green = Color(0xFF3DDC84);
  static const red = Color(0xFFFF5E6C);
  static const yellow = Color(0xFFFFD93D);
  static const pink = Color(0xFFFF7EB6);
  static const steel = Color(0xFF5E7A99);
  static const water = Color(0xFF2B7FC4);
}

/// Видим цвят за дължина на вълната (апроксимация на Bruton). Извън
/// 380–750 nm се връща виолетово/тъмночервено за условно означаване.
Color wavelengthColor(double nm) {
  double r = 0, g = 0, b = 0;
  if (nm < 380) {
    r = 0.55;
    b = 0.85;
  } else if (nm < 440) {
    r = -(nm - 440) / 60;
    b = 1;
  } else if (nm < 490) {
    g = (nm - 440) / 50;
    b = 1;
  } else if (nm < 510) {
    g = 1;
    b = -(nm - 510) / 20;
  } else if (nm < 580) {
    r = (nm - 510) / 70;
    g = 1;
  } else if (nm < 645) {
    r = 1;
    g = -(nm - 645) / 65;
  } else if (nm <= 780) {
    r = 1;
  } else {
    r = 0.5;
  }
  int c(double v) => (255 * (v <= 0 ? 0 : v)).round().clamp(0, 255);
  return Color.fromARGB(255, c(r), c(g), c(b));
}

/// Цвят на абсолютно черно тяло (Tanner Helland, 1000–40000 K).
Color blackbody(double k) {
  final t = k.clamp(1000, 40000) / 100;
  final r = t <= 66 ? 255.0 : 329.7 * math.pow(t - 60, -0.1332);
  final g = t <= 66 ? 99.47 * math.log(t) - 161.12 : 288.12 * math.pow(t - 60, -0.0755);
  final b = t >= 66 ? 255.0 : (t <= 19 ? 0.0 : 138.52 * math.log(t - 10) - 305.04);
  int c(double v) => v.round().clamp(0, 255);
  return Color.fromARGB(255, c(r), c(g), c(b));
}

/// Цвят на компонент в схема. Еднаквите по вид компоненти получават
/// различен нюанс според номера си (R1, R2, …), за да се вижда смяната на
/// цвета на маркера. Светодиодът е с действителния цвят на излъчването.
Color displayColor(String type, String id, Map<String, double> p) {
  if (type == 'led') return wavelengthColor(p['λ']! * 1e9);
  final base = Color(PartLib.of(type).color);
  final n = int.tryParse(RegExp(r'\d+$').stringMatch(id) ?? '') ?? 1;
  if (n <= 1 || type == 'ammeter' || type == 'voltmeter' || type == 'gnd' || type.contains('switch')) return base;
  final h = HSVColor.fromColor(base);
  final c = h.withHue((h.hue + 67.0 * (n - 1)) % 360).withSaturation(math.max(.45, h.saturation * .9)).toColor();
  // Тъмносините нюанси се изсветляват, за да се четат върху тъмния фон.
  final l = c.computeLuminance();
  return l < .2 ? Color.lerp(c, const Color(0xFFFFFFFF), (.2 - l) * 2)! : c;
}
