import 'dart:convert';

/// Завършено изчисление: какво е въведено, за да може да се възстанови.
/// Резултатът се пази само за списъка; при отваряне се смята наново.
class Calculation {
  const Calculation(this.spec, this.unknown, this.inputs, this.unit, this.value, this.at, {this.root = 0});
  final String spec, unknown;

  /// Символ → (въведен текст, единица).
  final Map<String, (String, String)> inputs;

  /// Единица и стойност на резултата в нея.
  final String unit;
  final double value;
  final DateTime at;
  final int root;

  Map<String, Object> json() => {
    'spec': spec, 'unknown': unknown, 'unit': unit, 'value': value, 'at': at.toIso8601String(), 'root': root, //
    'in': {
      for (final e in inputs.entries) e.key: [e.value.$1, e.value.$2],
    },
  };

  bool same(Calculation o) => jsonEncode(json()..remove('at')) == jsonEncode(o.json()..remove('at'));

  static Calculation? tryRead(Object? raw) {
    if (raw is! Map) return null;
    final spec = raw['spec'], unknown = raw['unknown'], unit = raw['unit'], value = raw['value'], ins = raw['in'], root = raw['root'];
    final at = raw['at'] is String ? DateTime.tryParse(raw['at'] as String) : null;
    if (spec is! String || unknown is! String || unit is! String || value is! num || !value.isFinite || ins is! Map || at == null) return null;
    final m = <String, (String, String)>{};
    for (final e in ins.entries) {
      final v = e.value;
      if (e.key is! String || v is! List || v.length != 2 || v[0] is! String || v[1] is! String || (v[0] as String).length > 64) return null;
      m[e.key as String] = (v[0] as String, v[1] as String);
    }
    return m.length > 32 ? null : Calculation(spec, unknown, m, unit, value.toDouble(), at, root: root is int && root >= 0 && root < 16 ? root : 0);
  }
}
