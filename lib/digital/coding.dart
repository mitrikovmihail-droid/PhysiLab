/// Кодове за откриване и поправяне на грешки. Битовете са в списъци от 0 и 1,
/// като най-старшият бит (най-високата степен на полинома) е първи.
typedef Bits = List<int>;

Bits toBits(int v, int n) => [for (var i = n - 1; i >= 0; i--) v >> i & 1];
int fromBits(Bits b) => b.fold(0, (a, x) => a * 2 + x);

// ── Хеминг (7, 4): позиции 1…7, контролни битове на 1, 2 и 4 ──

Bits hammingEncode(Bits d) {
  final [a, b, c, e] = d;
  return [a ^ b ^ e, a ^ c ^ e, a, b ^ c ^ e, b, c, e];
}

/// Синдром: номер на сгрешената позиция или 0.
int hammingSyndrome(Bits w) {
  var s = 0;
  for (var i = 0; i < w.length; i++) {
    if (w[i] == 1) s ^= i + 1;
  }
  return s;
}

/// Данните след поправка на най-много една грешка.
Bits hammingDecode(Bits w) {
  final r = [...w], s = hammingSyndrome(w);
  if (s > 0) r[s - 1] ^= 1;
  return [r[2], r[4], r[5], r[6]];
}

// ── CRC: остатък при деление на полиноми по модул 2 ──

/// Междинните състояния на делението; последното съдържа остатъка.
List<Bits> crcSteps(Bits message, Bits poly) {
  final w = [...message],
      l = <Bits>[
        [...message],
      ];
  for (var i = 0; i + poly.length <= w.length; i++) {
    if (w[i] == 0) continue;
    for (var k = 0; k < poly.length; k++) {
      w[i + k] ^= poly[k];
    }
    l.add([...w]);
  }
  return l;
}

/// Контролна сума на [data]: остатъкът от data·xʳ при деление на [poly].
Bits crc(Bits data, Bits poly) {
  final r = poly.length - 1, w = crcSteps([...data, ...List.filled(r, 0)], poly).last;
  return w.sublist(data.length);
}

/// Вярно ли е съобщението заедно с контролната сума?
bool crcOk(Bits word, Bits poly) => crcSteps(word, poly).last.every((b) => b == 0);

// ── BCH (15, 7), поправя две грешки; поле GF(16) с x⁴ + x + 1 ──

final List<int> _exp = () {
  final l = List.filled(30, 0);
  var x = 1;
  for (var i = 0; i < 30; i++) {
    l[i] = x;
    x <<= 1;
    if (x & 16 != 0) x ^= 19;
  }
  return l;
}();
final List<int> _log = () {
  final l = List.filled(16, 0);
  for (var i = 0; i < 15; i++) {
    l[_exp[i]] = i;
  }
  return l;
}();

int gfMul(int a, int b) => a == 0 || b == 0 ? 0 : _exp[_log[a] + _log[b]];
int gfDiv(int a, int b) => a == 0 ? 0 : _exp[(_log[a] - _log[b] + 15) % 15];

/// g(x) = x⁸ + x⁷ + x⁶ + x⁴ + 1
const bchPoly = [1, 1, 1, 0, 1, 0, 0, 0, 1];

Bits bchEncode(Bits d) => [...d, ...crc(d, bchPoly)];

/// Синдром Sⱼ = r(αʲ).
int bchSyndrome(Bits w, int j) {
  var s = 0;
  for (var i = 0; i < 15; i++) {
    if (w[i] == 1) s ^= _exp[(14 - i) * j % 15];
  }
  return s;
}

/// Номера (в списъка) на сгрешените битове; null – повече грешки, отколкото
/// кодът може да поправи.
List<int>? bchErrors(Bits w) {
  final s1 = bchSyndrome(w, 1), s3 = bchSyndrome(w, 3);
  if (s1 == 0) return s3 == 0 ? const [] : null;
  // σ(x) = 1 + s₁x + ((s₃ + s₁³)/s₁)x²
  final b = gfDiv(s3 ^ gfMul(s1, gfMul(s1, s1)), s1);
  final l = [
    for (var i = 0; i < 15; i++)
      () {
        final x = _exp[(15 - (14 - i)) % 15];
        return 1 ^ gfMul(s1, x) ^ gfMul(b, gfMul(x, x)) == 0 ? i : -1;
      }(),
  ]..removeWhere((i) => i < 0);
  return l.length == (b == 0 ? 1 : 2) ? l : null;
}
