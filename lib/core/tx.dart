/// Двуезичен текст. Активният език се държи глобално, защото от него зависи
/// и числовото форматиране (десетична запетая/точка) в чистото Dart ядро.
class Lang {
  static String current = 'bg';
  static bool get bg => current == 'bg';
}

class Tx {
  const Tx(this.bg, this.en);

  /// Еднакъв текст и на двата езика (символи, собствени означения).
  const Tx.same(String s) : bg = s, en = s;

  final String bg;
  final String en;

  String get s => Lang.bg ? bg : en;

  bool matches(String q) =>
      bg.toLowerCase().contains(q) || en.toLowerCase().contains(q);

  @override
  String toString() => s;
}
