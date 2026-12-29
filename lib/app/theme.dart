import 'package:material_ui/material_ui.dart';

const navy = Color(0xFF0B172A);
const teal = Color(0xFF1ABC9C);

/// Допълнителни цветове извън ColorScheme.
class Lab extends ThemeExtension<Lab> {
  const Lab({required this.panel, required this.panel2, required this.stroke, required this.dim});
  final Color panel, panel2, stroke, dim;
  static Lab of(BuildContext c) => Theme.of(c).extension<Lab>()!;
  @override
  Lab copyWith() => this;
  @override
  Lab lerp(Lab? o, double t) => o == null
      ? this
      : Lab(
          panel: Color.lerp(panel, o.panel, t)!,
          panel2: Color.lerp(panel2, o.panel2, t)!,
          stroke: Color.lerp(stroke, o.stroke, t)!,
          dim: Color.lerp(dim, o.dim, t)!,
        );
}

ThemeData buildTheme(bool dark) {
  final scheme = dark
      ? const ColorScheme.dark(
          primary: teal,
          onPrimary: Color(0xFF04211B),
          secondary: Color(0xFF4DA3FF),
          tertiary: Color(0xFFFF9F43), //
          secondaryContainer: Color(0xFF14564F),
          onSecondaryContainer: Color(0xFFEAF4F8),
          outline: Color(0xFF3A5878),
          outlineVariant: Color(0xFF24405F),
          surface: navy,
          onSurface: Color(0xFFEAF4F8),
          error: Color(0xFFFF5E6C),
        )
      : const ColorScheme.light(
          primary: Color(0xFF0B7F69),
          onPrimary: Colors.white,
          secondary: Color(0xFF1C62B9),
          tertiary: Color(0xFFB65A00), //
          secondaryContainer: Color(0xFFBFE8DE),
          onSecondaryContainer: Color(0xFF10233A),
          outline: Color(0xFF8CA0B5),
          outlineVariant: Color(0xFFCBD8E4),
          surface: Color(0xFFF2F6FA),
          onSurface: Color(0xFF10233A),
          error: Color(0xFFC62F3E),
        );
  final lab = dark
      ? const Lab(panel: Color(0xFF12233C), panel2: Color(0xFF183050), stroke: Color(0xFF24405F), dim: Color(0xFF9DB2C7))
      : const Lab(panel: Colors.white, panel2: Color(0xFFE6EEF5), stroke: Color(0xFFCBD8E4), dim: Color(0xFF4C6480));
  final base = ThemeData(colorScheme: scheme, fontFamily: 'Manrope', fontFamilyFallback: const ['STIX', 'STIXMath']);
  return base.copyWith(
    scaffoldBackgroundColor: scheme.surface,
    extensions: [lab],
    appBarTheme: AppBarThemeData(
      backgroundColor: scheme.surface,
      foregroundColor: scheme.onSurface,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: TextStyle(fontFamily: 'Manrope', fontSize: 18, fontWeight: FontWeight.w800, color: scheme.onSurface, height: 1.15),
    ),
    dividerTheme: DividerThemeData(color: lab.stroke, space: 1, thickness: 1),
    sliderTheme: const SliderThemeData(trackHeight: 3, overlayShape: RoundSliderOverlayShape(overlayRadius: 18)),
  );
}
