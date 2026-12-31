import 'tx.dart';

/// Основите, които приложението показва.
const radixBases = [2, 8, 10, 16];

/// Чете осембитово число, въведено като текст в основа [base]. Знакът минус
/// означава допълнителен код: −1 → 255, −128 → 128. Връща стойността или
/// причината за отказа – никога мълчаливо отрязана стойност.
(int?, Tx?) parseByte(String text, int base) {
  var s = text.trim().replaceAll('−', '-').replaceAll(RegExp(r'[\s_]'), '').toUpperCase();
  final negative = s.startsWith('-');
  if (negative) s = s.substring(1);
  if (s.isEmpty) return (null, const Tx('Въведете поне една цифра.', 'Enter at least one digit.'));
  const digits = '0123456789ABCDEF';
  final limit = negative ? 128 : 255;
  var n = 0, over = false;
  for (final c in s.split('')) {
    final d = digits.indexOf(c);
    if (d < 0 || d >= base) {
      final last = digits[base - 1];
      return (null, Tx('„$c“ не е цифра в основа $base (0…$last).', '“$c” is not a digit in base $base (0…$last).'));
    }
    n = n * base + d;
    if (n > limit) {
      over = true;
      n = limit;
    }
  }
  if (over) {
    return (
      null,
      negative
          ? const Tx('Под −128: не се побира в 8 бита със знак.', 'Below −128: does not fit in 8 signed bits.')
          : const Tx('Над 255: не се побира в 8 бита.', 'Above 255: does not fit in 8 bits.'),
    );
  }
  return (negative ? (256 - n) % 256 : n, null);
}
