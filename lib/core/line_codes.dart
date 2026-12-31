/// Линейни кодове: от битове към нива на линията и контролна сума.
library;

/// Нива (−1, 0, 1), равни интервали; [slots] интервала за един бит.
typedef Line = List<double>;

double _s(int b) => b == 1 ? 1 : -1;

Line nrz(List<int> b, {bool polar = true}) => [for (final x in b) polar ? _s(x) : x * 1.0];

/// NRZ-M: преход при 1; NRZ-S: преход при 0. Начално ниво −1.
Line nrzi(List<int> b, {bool mark = true}) {
  var l = -1.0;
  return [for (final x in b) l = (x == 1) == mark ? -l : l];
}

Line rz(List<int> b, {bool polar = true}) => [
  for (final x in b) ...[polar ? _s(x) : x * 1.0, 0.0],
];

/// Конвенция IEEE 802.3: 1 е преход нагоре; Томас – обратното.
Line manchester(List<int> b, {bool ieee = true}) => [
  for (final x in b) ...ieee ? [-_s(x), _s(x)] : [_s(x), -_s(x)],
];

/// Преход в средата винаги; в началото – само при 0.
Line diffManchester(List<int> b) {
  var l = 1.0;
  return [
    for (final x in b)
      ...() {
        final a = x == 0 ? -l : l;
        l = -a;
        return [a, l];
      }(),
  ];
}

Line ami(List<int> b) {
  var l = -1.0;
  return [for (final x in b) x == 1 ? l = -l : 0.0];
}

/// Четири нули → 000V или B00V, за да се редуват нарушенията.
Line hdb3(List<int> b) {
  final o = List.filled(b.length, 0.0);
  var l = -1.0, since = 0;
  for (var i = 0; i < b.length;) {
    if (b[i] == 1) {
      o[i++] = l = -l;
      since++;
    } else if (i + 4 <= b.length && b.sublist(i, i + 4).every((x) => x == 0)) {
      if (since.isEven) o[i] = l = -l;
      o[i + 3] = l;
      since = 0;
      i += 4;
    } else {
      i++;
    }
  }
  return o;
}

/// Осем нули → 000VB0VB.
Line b8zs(List<int> b) {
  final o = List.filled(b.length, 0.0);
  var l = -1.0;
  for (var i = 0; i < b.length;) {
    if (b[i] == 1) {
      o[i++] = l = -l;
    } else if (i + 8 <= b.length && b.sublist(i, i + 8).every((x) => x == 0)) {
      o[i + 3] = l;
      o[i + 4] = -l;
      o[i + 6] = -l;
      o[i + 7] = l;
      i += 8;
    } else {
      i++;
    }
  }
  return o;
}

/// ITU-T G.703: 0 е ниско-високо; 1 е цял период, редувано високо и ниско.
Line cmi(List<int> b) {
  var l = -1.0;
  return [
    for (final x in b)
      ...() {
        if (x == 0) return const [-1.0, 1.0];
        l = -l;
        return [l, l];
      }(),
  ];
}

/// Преход в средата при 1; на границата между две нули.
Line miller(List<int> b) {
  var l = 1.0, p = 1;
  return [
    for (final x in b)
      ...() {
        if (x == 0 && p == 0) l = -l;
        final a = l;
        if (x == 1) l = -l;
        p = x;
        return [a, l];
      }(),
  ];
}

Line mlt3(List<int> b) {
  const c = [0.0, 1.0, 0.0, -1.0];
  var i = 0;
  return [for (final x in b) c[(i += x) % 4]];
}

/// 00 −3, 01 −1, 11 +1, 10 +3; нивата са делени на 3.
Line pam2b1q(List<int> b) => [for (var i = 0; i + 1 < b.length; i += 2) (b[i] == 1 ? 1 : -1) * (b[i + 1] == 1 ? 1 : 3) / 3];

const table4b5b = [30, 9, 20, 21, 10, 11, 14, 15, 18, 19, 22, 23, 26, 27, 28, 29];

/// MMS43: за всяка четворка – тройките при сума 1, 2, 3 и 4.
const mms43 = {
  0x1: '0-+ 0-+ 0-+ 0-+', 0x7: '-0+ -0+ -0+ -0+', 0x4: '-+0 -+0 -+0 -+0', 0x2: '+-0 +-0 +-0 +-0', //
  0xb: '+0- +0- +0- +0-', 0xe: '0+- 0+- 0+- 0+-', 0x9: '+-+ +-+ +-+ ---', 0x3: '00+ 00+ 00+ --0',
  0xd: '0+0 0+0 0+0 -0-', 0x8: '+00 +00 +00 0--', 0x6: '-++ -++ --+ --+', 0xa: '++- ++- +-- +--',
  0xf: '++0 00- 00- 00-', 0x0: '+0+ 0-0 0-0 0-0', 0x5: '0++ -00 -00 -00', 0xc: '+++ -+- -+- -+-',
};

/// Сигнал и сума (1…4) след последната четворка.
(Line, int) mms43Encode(List<int> b, [int s = 1]) {
  final o = <double>[];
  for (var i = 0; i + 3 < b.length; i += 4) {
    final v = b[i] * 8 + b[i + 1] * 4 + b[i + 2] * 2 + b[i + 3];
    for (final c in mms43[v]!.split(' ')[s - 1].split('')) {
      final x = c == '+' ? 1 : (c == '-' ? -1 : 0);
      o.add(x * 1.0);
      s += x;
    }
  }
  return (o, s);
}

const _d5 = [
  '100111',
  '011101',
  '101101',
  '110001',
  '110101',
  '101001',
  '011001',
  '111000',
  '111001',
  '100101',
  '010101',
  '110100',
  '001101',
  '101100',
  '011100',
  '010111', //
  '011011',
  '100011',
  '010011',
  '110010',
  '001011',
  '101010',
  '011010',
  '111010',
  '110011',
  '100110',
  '010110',
  '110110',
  '001110',
  '101110',
  '011110',
  '101011',
];
const _d3 = ['1011', '1001', '0101', '1100', '1101', '1010', '0110', '1110'];

/// Данни D.x.y при текуща сума [rd] (−1 или +1): десет бита и новата сума.
(List<int>, int) encode8b10b(int v, int rd) {
  List<int> pick(String c, bool alt) => [for (final x in c.split('')) alt && rd > 0 ? 1 - (x == '1' ? 1 : 0) : (x == '1' ? 1 : 0)];
  int sum(List<int> w) => w.fold(0, (a, x) => a + 2 * x - 1);
  final x = v & 31, y = v >> 5;
  final a = pick(_d5[x], sum(pick(_d5[x], false)) != 0 || x == 7);
  if (sum(a) != 0) rd = -rd;
  final a7 = y == 7 && (rd < 0 ? const [17, 18, 20] : const [11, 13, 14]).contains(x);
  final b = pick(a7 ? '0111' : _d3[y], sum(pick(_d3[y], false)) != 0 || y == 3);
  if (sum(b) != 0) rd = -rd;
  return ([...a, ...b], rd);
}

/// Разбъркване x⁵⁸ + x³⁹ + 1; [state] са последните 58 предадени бита.
List<int> scramble64(List<int> bits, List<int> state) {
  final h = [...state];
  return [
    for (final b in bits)
      () {
        final y = b ^ h[h.length - 39] ^ h[h.length - 58];
        h.add(y);
        return y;
      }(),
  ];
}

List<int> descramble64(List<int> bits, List<int> state) {
  final h = [...state];
  return [
    for (final b in bits)
      () {
        final x = b ^ h[h.length - 39] ^ h[h.length - 58];
        h.add(b);
        return x;
      }(),
  ];
}
