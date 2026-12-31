import '../core/fec.dart';
import 'compact.dart';
import 'kit.dart';
import 'v31_linecodes.dart' show bitsOf;

const _barker = {
  2: [1, -1],
  3: [1, 1, -1],
  4: [1, 1, -1, 1],
  5: [1, 1, 1, -1, 1],
  7: [1, 1, 1, -1, -1, 1, -1],
  11: [1, 1, 1, -1, -1, -1, 1, -1, -1, 1, -1],
  13: [1, 1, 1, 1, 1, -1, -1, 1, 1, -1, 1, -1, 1],
};
List<int> _bk(Vals v) => _barker.values.elementAt(v['k'].round());
int _corr(List<int> b, int s) => [for (var i = 0; i + s.abs() < b.length; i++) b[i] * b[i + s.abs()]].fold(0, (a, x) => a + x);

List<int> _flipAt(List<int> b, List<double> at) {
  final o = [...b];
  for (final e in at) {
    if (e.round() > 0 && e.round() <= o.length) o[e.round() - 1] ^= 1;
  }
  return o;
}

/// Клетки с битове; [mark] ги огражда.
void _row(Pen s, List<int> b, Offset o, {double w = 17, Color c = C.teal, bool Function(int)? mark, String? name}) {
  for (final (i, x) in b.indexed) {
    final r = Rect.fromLTWH(o.dx + i * w, o.dy, w - 2, 20);
    s.rect(r, x == 1 ? c : C.line, fill: x == 1, round: 3);
    if (w >= 13) s.mid('$x', r.center, c: x == 1 ? C.bg : C.dim, bold: true, size: 11);
    if (mark != null && mark(i)) s.rect(r.inflate(1.5), C.red, w: 2.2, round: 4);
  }
  if (name != null) s.text(name, o + const Offset(-6, 3), align: 1, c: c, size: 11);
}

List<List<int>> _grid(Vals v) {
  final d = bitsOf(v['D'], 16);
  final g = [for (var i = 0; i < 4; i++) d.sublist(4 * i, 4 * i + 4)];
  for (final r in g) {
    r.add(r.reduce((a, b) => a ^ b));
  }
  g.add([for (var c = 0; c < 5; c++) g.fold(0, (a, r) => a ^ r[c])]);
  for (final k in ['e_1', 'e_2', 'e_3', 'e_4']) {
    final e = v[k].round() - 1;
    if (e >= 0) g[e ~/ 5][e % 5] ^= 1;
  }
  return g;
}

int _golayErr(Vals v) {
  final e = <int>{};
  for (var i = v['s'].round(); e.length < v['t'].round(); i += 7) {
    e.add(i % 23);
  }
  return e.fold(0, (a, i) => a | 1 << i);
}

double _choose(num n, num k) {
  var c = 1.0;
  for (var i = 0; i < k; i++) {
    c = c * (n - i) / (i + 1);
  }
  return c.roundToDouble();
}

List<int> _msg(Vals v) => bitsOf(v['D'], 8);
List<int> _conv(Vals v) => _flipAt(conv75(_msg(v)), [v['e_1'], v['e_2'], v['e_3']]);

Entry _cd(String id, Level l, String name, String descr, String cond, String src, String formula, List<Demo> d, {String? limits, String tags = ''}) =>
    en(
      'cd.$id',
      Cat.coding,
      l,
      name,
      descr,
      cond,
      limits: limits,
      src: src,
      formula: formula,
      tags: 'корекция на грешки error correction $tags',
      demos: d,
    );

final v31Coding = <Entry>[
  _cd(
    'parity2d',
    Level.university,
    'Двумерна проверка по четност|Two-dimensional parity',
    'Битовете се подреждат в таблица с контролен бит за всеки ред и колона. Единична грешка се намира там, където се пресичат сгрешените.|Bits are placed in a table with a check bit for each row and column. A single error lies where the failing row and column cross.',
    'Четен паритет, 4 × 4 бита данни.|Even parity, 4 × 4 data bits.',
    'proakis',
    r'R = \frac{k^2}{(k + 1)^2}',
    [
      sc(
        '''
      D|данни като число|data as a number||42405|0|65535|int
      e_1|1. сгрешен бит (0 – няма)|flipped bit 1 (0 – none)||8|0|25|int
      e_2|2. сгрешен бит|flipped bit 2||0|0|25|int
      e_3|3. сгрешен бит|flipped bit 3||0|0|25|int
      e_4|4. сгрешен бит|flipped bit 4||0|0|25|int''',
        r'''
      r|сгрешени редове|failing rows||=
      c|сгрешени колони|failing columns||=
      R|скорост на кода|code rate||\frac{16}{25}''',
        fn: {'r': (v) => parity2d(_grid(v)).$1.fold(0.0, (a, x) => a + x), 'c': (v) => parity2d(_grid(v)).$2.fold(0.0, (a, x) => a + x)},
        draw: (s) {
          final g = _grid(s.v);
          final (r, c) = parity2d(g);
          for (var i = 0; i < 5; i++) {
            for (var j = 0; j < 5; j++) {
              final q = Rect.fromLTWH(110.0 + j * 34, 66.0 + i * 34, 30, 30), hit = r[i] == 1 && c[j] == 1;
              s.rect(q, i == 4 || j == 4 ? C.violet : C.blue, w: 1.6, round: 5);
              s.mid('${g[i][j]}', q.center, bold: true, size: 14);
              if (hit) s.circle(q.center, 13 + 2 * sin(5 * s.t), C.red, w: 2.4);
            }
            s.text(r[i] == 1 ? '×' : '✓', Offset(288, 72.0 + i * 34), c: r[i] == 1 ? C.red : C.green, bold: true);
            s.mid(c[i] == 1 ? '×' : '✓', Offset(125.0 + i * 34, 248), c: c[i] == 1 ? C.red : C.green, bold: true);
          }
          final a = r.fold(0, (a, x) => a + x), b = c.fold(0, (a, x) => a + x);
          s.text(
            a == 0 && b == 0
                ? tr('няма открита грешка', 'no error found')
                : (a == 1 && b == 1 ? tr('поправим бит', 'bit to correct') : tr('открита, непоправима', 'found, not correctable')),
            const Offset(388, 14),
            align: 1,
            bold: true,
            c: a + b == 0 ? C.green : (a == 1 && b == 1 ? C.yellow : C.red),
          );
          vals(s, ['r', 'c']);
        },
      ),
    ],
    limits: 'Четири грешки във върховете на правоъгълник (например 1, 2, 6 и 7) остават скрити. Три от тях се „поправят“ погрешно.|Four errors at the corners of a rectangle (such as 1, 2, 6 and 7) stay hidden. Three of them are corrected wrongly.',
    tags: 'четност редове колони',
  ),
  _cd(
    'golay',
    Level.advanced,
    'Код на Голей|Golay code',
    'Към 12 бита се добавят 11 проверочни. Поправят се всички комбинации до три грешки, без нито едно излишно съчетание.|Eleven check bits are added to 12. All patterns of up to three errors are corrected, with no combination left unused.',
    'Двоичен код (23, 12) с разстояние 7.|Binary (23, 12) code with distance 7.',
    'proakis',
    r'1 + 23 + 253 + 1771 = 2^{11}',
    [
      sc(
        '''
      D|данни (12 бита)|data (12 bits)||2741|0|4095|int
      t|брой грешки|number of errors||3|0|6|int
      s|място на грешките|position of errors||4|0|22|int''',
        r'''
      N|поправими комбинации|correctable patterns||1 + 23 + 253 + 1771
      S|различни проверки|different check values||2^{11}
      e|грешни битове след поправка|wrong bits after correction||=''',
        fn: {'e': (v) => ones(golayDecode(golayEncode(v['D'].round()) ^ _golayErr(v)) ^ golayEncode(v['D'].round())) * 1.0},
        draw: (s) {
          final w = golayEncode(s['D'].round()), e = _golayErr(s.v), r = w ^ e, d = golayDecode(r);
          bool on(int x, int i) => (x >> (22 - i)) & 1 == 1;
          for (final (i, (n, x, m)) in [
            (tr('код', 'code'), w, 0),
            (tr('приет', 'received'), r, e),
            (tr('поправен', 'corrected'), d, d ^ w),
          ].indexed) {
            _row(s, bitsOf(x * 1.0, 23), Offset(72, 90.0 + 52 * i), w: 13.6, c: [C.blue, C.orange, C.green][i], name: n, mark: (k) => on(m, k));
          }
          s.line(const Offset(234.2, 82), const Offset(234.2, 224), C.dim, 1, true);
          s.mid(tr('данни', 'data'), const Offset(153, 240), c: C.dim);
          s.mid(tr('проверка', 'check'), const Offset(310, 240), c: C.dim);
          vals(s, ['e']);
        },
      ),
    ],
    limits: 'При четири и повече грешки декодерът избира друга дума. Разширеният код (24, 12) открива и четири.|With four or more errors the decoder picks another word. The extended (24, 12) code also detects four.',
    tags: 'Golay съвършен код Voyager',
  ),
  _cd(
    'reedmuller',
    Level.advanced,
    'Кодове на Рийд–Мюлер|Reed–Muller codes',
    'Семейство кодове, при което двете числа r и m определят дължината, данните и разстоянието.|A family of codes where the two numbers r and m set the length, the data bits and the distance.',
    'Двоичен код RM(r, m), 0 ≤ r ≤ m.|Binary RM(r, m) code, 0 ≤ r ≤ m.',
    'proakis',
    r'n = 2^m,  d = 2^{m - r}',
    [
      sc(
        '''
      m|параметър m|parameter m||5|2|10|int
      r|ред r (до m)|order r (up to m)||1|0|10|int''',
        r'''
      n|дължина|length||2^m
      k|битове данни|data bits||=
      d|най-малко разстояние|minimum distance||=
      t|поправими грешки|correctable errors||=
      R|скорост на кода|code rate||\frac{k}{n}''',
        fn: {
          'k': (v) => [for (var i = 0; i <= min(v['r'], v['m']); i++) _choose(v['m'], i)].fold(0.0, (a, x) => a + x),
          'd': (v) => pow(2, v['m'] - min(v['r'], v['m'])) * 1.0,
          't': (v) => max(0, ((pow(2, v['m'] - min(v['r'], v['m'])) - 1) / 2).floor()) * 1.0,
        },
        draw: (s) {
          final m = s['m'].round();
          for (var i = 0; i <= m; i++) {
            final on = i <= s['r'], n = _choose(m, i), x = 52 + 316.0 * (i + .5) / (m + 1), h = 130 * log(1 + n) / log(1 + _choose(m, m ~/ 2));
            s.rect(Rect.fromLTWH(x - 11, 232 - h, 22, h), on ? C.teal : C.line, fill: on, round: 3);
            s.mid('${n.round()}', Offset(x, 224 - h), size: 11, c: on ? C.teal : C.dim);
            s.mid('$i', Offset(x, 244), size: 11, c: C.dim);
          }
          s.text(tr('степен →', 'degree →'), const Offset(384, 258), align: 1, c: C.dim);
          vals(s, ['n', 'k', 'd']);
        },
      ),
    ],
    limits: 'Стойност r > m се чете като r = m.|A value r > m is read as r = m.',
    tags: 'Reed Muller Mariner',
  ),
  _cd(
    'reedsolomon',
    Level.advanced,
    'Код на Рийд–Соломон|Reed–Solomon code',
    'Работи с цели символи, а не с отделни битове. Няма значение колко бита в един символ са сгрешени.|It works on whole symbols, not single bits. It does not matter how many bits of a symbol are wrong.',
    'Символи от m бита и най-голяма дължина 2ᵐ − 1.|Symbols of m bits and maximum length 2ᵐ − 1.',
    'proakis',
    r't = \t{⌊}\frac{n - k}{2}\t{⌋}',
    [
      sc(
        '''
      m|битове в символ|bits per symbol||8|3|10|int
      p|проверочни символи|check symbols||32|2|64|int
      b|пакет от грешки|error burst|bit|60|0|400|int
      a|начало на пакета в символа|start of the burst in a symbol||3|0|9|int''',
        r'''
      n|дължина в символи|length in symbols||2^m - 1
      k|символи данни|data symbols||=
      t|поправими символи|correctable symbols||=
      x|засегнати символи|affected symbols||=
      b_m|винаги поправим пакет|always correctable burst|bit|(t - 1) m + 1''',
        fn: {
          'k': (v) => max(1.0, pow(2, v['m']) - 1 - v['p']),
          't': (v) => (min(v['p'], pow(2, v['m']) - 2) / 2).floorToDouble(),
          'x': (v) => v['b'] == 0 ? 0 : ((v['b'] + v['a'] % v['m']) / v['m']).ceilToDouble(),
        },
        draw: (s) {
          final m = s['m'].round(), a = s['a'].round() % m, b = s['b'].round(), w = min(26.0, 320 / m);
          for (var r = 0; r < 8; r++) {
            for (var i = 0; i < m; i++) {
              final k = r * m + i - m, hit = k >= a && k < a + b;
              s.rect(Rect.fromLTWH(60 + i * w, 72.0 + r * 22, w - 2, 17), hit ? C.red : C.line, fill: hit, round: 3);
            }
            final h = r >= 1 && b > 0 && (r - 1) * m < a + b && r * m > a;
            s.text(h ? '×' : '✓', Offset(66 + m * w, 72.0 + r * 22), c: h ? C.red : C.green, bold: true);
          }
          s.text('m', const Offset(52, 72), align: 1, c: C.dim);
          final ok = s['x'] <= s['t'];
          s.text(
            ok ? tr('поправимо', 'correctable') : tr('непоправимо', 'not correctable'),
            const Offset(388, 14),
            align: 1,
            bold: true,
            c: ok ? C.green : C.red,
          );
          vals(s, ['t', 'x', 'b_m']);
        },
      ),
    ],
    limits: 'Дълъг пакет не се поправя винаги: важен е броят на засегнатите символи. Показани са само първите осем.|A long burst is not always correctable: the number of affected symbols matters. Only the first eight are drawn.',
    tags: 'Reed Solomon CD QR DVB RAID пакет burst',
  ),
  _cd(
    'hadamard',
    Level.advanced,
    'Код на Адамар (Уолш)|Hadamard (Walsh) code',
    'Думите са редове от +1 и −1, всеки два от които са перпендикулярни. Приемникът сравнява с всички и взема най-близкия.|The words are rows of +1 and −1, any two of them orthogonal. The receiver compares with all and takes the closest.',
    'Матрица на Силвестър от ред 2ᵏ; 0 се предава като +1, 1 като −1.|Sylvester matrix of order 2ᵏ; 0 is sent as +1, 1 as −1.',
    'proakis',
    r'\t{Σ} w_i w_j = 0,  i ≠ j',
    [
      sc(
        '''
      k|битове данни|data bits||4|2|5|int
      i|предадена дума|word sent||5|0|31|int
      j|сравнявана дума|word compared||6|0|31|int''',
        r'''
      n|дължина|length||2^k
      d|разстояние между думите|distance between words||\frac{n}{2}
      t|поправими грешки|correctable errors||\frac{n}{4} - 1
      r|сходство (сума от произведенията)|correlation (sum of products)||=''',
        fn: {
          'r': (v) => [
            for (var c = 0; c < pow(2, v['k']); c++)
              1 - 2 * (walsh(v['i'].round() % pow(2, v['k']).round(), c) ^ walsh(v['j'].round() % pow(2, v['k']).round(), c)),
          ].fold(0.0, (a, x) => a + x),
        },
        draw: (s) {
          final n = s['n'].round(), w = 176 / n, i = s['i'].round() % n, j = s['j'].round() % n;
          for (var r = 0; r < n; r++) {
            for (var c = 0; c < n; c++) {
              if (walsh(r, c) == 1) continue;
              s.rect(Rect.fromLTWH(150 + c * w, 70 + r * w, w - .5, w - .5), r == i ? C.yellow : (r == j ? C.orange : C.teal), fill: true, round: 0);
            }
          }
          s.text('i', Offset(142, 63 + (i + .5) * w), align: 1, c: C.yellow, bold: true);
          s.text('j', Offset(334, 63 + (j + .5) * w), c: C.orange, bold: true);
          vals(s, ['r', 'n', 'd']);
        },
      ),
    ],
    tags: 'Walsh CDMA ортогонален',
    limits: 'При k = 2 кодът само открива грешка. Думите са перпендикулярни само при точна синхронизация.|With k = 2 the code only detects an error. The words are orthogonal only with exact synchronisation.',
  ),
  _cd(
    'viterbi',
    Level.advanced,
    'Конволюционен код и декодер на Витерби|Convolutional code and Viterbi decoder',
    'Всеки бит влияе на три двойки в изхода. Декодерът намира пътя през решетката с най-малко несъвпадения.|Each bit affects three output pairs. The decoder finds the path through the trellis with the fewest mismatches.',
    'Скорост 1/2, дължина 3, полиноми 7 и 5 (осмични), твърдо решение и две нули в края.|Rate 1/2, constraint length 3, generators 7 and 5 (octal), hard decisions and two tail zeros.',
    'proakis',
    r'd = 5,  t = 2',
    [
      sc(
        '''
      D|данни (8 бита)|data (8 bits)||178|0|255|int
      e_1|1. сгрешен бит (0 – няма)|flipped bit 1 (0 – none)||4|0|20|int
      e_2|2. сгрешен бит|flipped bit 2||11|0|20|int
      e_3|3. сгрешен бит|flipped bit 3||0|0|20|int''',
        r'''
      m|несъвпадения по пътя|mismatches along the path||=
      e|грешни битове след декодиране|wrong bits after decoding||=
      R|скорост с опашката|rate with the tail||\frac{8}{20}''',
        fn: {
          'm': (v) => viterbi75(_conv(v)).metric * 1.0,
          'e': (v) => ones(v['D'].round() ^ viterbi75(_conv(v)).bits.fold(0, (a, b) => a * 2 + b)) * 1.0,
        },
        draw: (s) {
          final y = _conv(s.v), c = conv75(_msg(s.v)), d = viterbi75(y);
          Offset at(int i, int st) => Offset(56 + 32.0 * i, 108 + 34.0 * st);
          for (var i = 0; i < 10; i++) {
            for (var a = 0; a < 4; a++) {
              if (i < 2 && a >> (2 - i) != a % 4 >> (2 - i)) continue;
              for (var x = 0; x < 2; x++) {
                s.line(at(i, a), at(i + 1, (x << 2 | a) >> 1), C.line, 1, x == 1);
              }
            }
          }
          final k = 1 + (s.t * 2.5).floor() % 14;
          for (var i = 0; i < min(10, k); i++) {
            s.line(at(i, d.states[i]), at(i + 1, d.states[i + 1]), C.green, 3);
          }
          for (var i = 0; i <= 10; i++) {
            for (var a = 0; a < 4; a++) {
              s.circle(at(i, a), 3.2, C.dim, fill: true);
            }
            if (i == 10) break;
            for (var h = 0; h < 2; h++) {
              s.mid('${y[2 * i + h]}', Offset(67 + 32.0 * i + 10 * h, 84), bold: true, size: 12, c: y[2 * i + h] == c[2 * i + h] ? C.orange : C.red);
            }
            if (i < 8) s.mid('${d.bits[i]}', Offset(72 + 32.0 * i, 236), bold: true, c: d.bits[i] == _msg(s.v)[i] ? C.green : C.red);
          }
          for (final (a, n) in const ['00', '01', '10', '11'].indexed) {
            s.text(n, at(0, a) + const Offset(-10, -7), align: 1, c: C.dim, size: 11);
          }
          vals(s, ['m', 'e']);
        },
      ),
    ],
    limits: 'Прекъснатата линия е бит 1. С „меки“ стойности декодерът печели още около 2 dB.|A dashed line is a 1 bit. With soft values the decoder gains about 2 dB more.',
    tags: 'trellis решетка GSM GPS convolutional',
  ),
  _cd(
    'turbo',
    Level.advanced,
    'Турбо код|Turbo code',
    'Два прости кодера виждат данните в различен ред. Декодерите им си разменят предположения и грешките намаляват с всяка стъпка.|Two simple encoders see the data in different orders. Their decoders exchange estimates and errors fall with each step.',
    'Два рекурсивни кода (1, 5/7), случайно пренареждане и опростен MAP декодер.|Two recursive (1, 5/7) codes, a random interleaver and a simplified MAP decoder.',
    'proakis',
    r'R = \frac{1}{3}',
    [
      sc(
        '''
      N|битове в блока|bits per block||256|32|512|int
      L|отношение E_b/N_0|E_b/N_0 ratio|dB|1.5|0|5
      i|итерации|iterations||6|1|10|int
      s|номер на блока|block number||3|1|50|int''',
        r'''
      n|предадени битове|transmitted bits||3 N
      e_0|грешки без декодиране|errors without decoding||=
      e|грешки накрая|errors at the end||=
      R|скорост на кода|code rate||\frac{1}{3}''',
        fn: {'e_0': (v) => _turbo(v).first * 1.0, 'e': (v) => _turbo(v).last * 1.0},
        draw: (s) {
          final e = _turbo(s.v), m = e.fold(1, (a, x) => x > a ? x : a);
          for (final (i, x) in e.indexed) {
            final q = 64 + 316.0 * (i + .5) / e.length, h = 130.0 * x / m;
            if (i > (s.t * 2) % (e.length + 6)) continue;
            s.rect(Rect.fromLTWH(q - 11, 230 - h, 22, h + 1), i == 0 ? C.orange : C.teal, fill: true, round: 2);
            s.mid('$x', Offset(q, 221 - h), size: 11, c: i == 0 ? C.orange : C.teal);
            s.mid('$i', Offset(q, 242), size: 11, c: C.dim);
          }
          s.text(tr('итерация →', 'iteration →'), const Offset(384, 252), align: 1, c: C.dim);
          s.text(tr('грешки', 'errors'), const Offset(56, 92), align: 1, c: C.dim);
          vals(s, ['e_0', 'e']);
        },
      ),
    ],
    limits: 'Грешките зависят от случайния шум; няма общо число нужни итерации. Краят на блока не се затваря с опашка.|Errors depend on random noise; no single number of iterations fits all. The block has no tail.',
    tags: '3G 4G LTE BCJR итеративно',
  ),
  _cd(
    'ldpc',
    Level.advanced,
    'Код с редки проверки (LDPC)|Low-density parity-check code (LDPC)',
    'Всяка проверка включва само няколко бита. Бит, който участва в най-много сгрешени проверки, се обръща, докато всички се изпълнят.|Each check covers only a few bits. The bit with the most failed checks is flipped until all are satisfied.',
    'Примерът на Галагер: 20 бита, 15 проверки по 4 бита, всеки бит е в 3. Декодиране с обръщане на битове.|Gallager’s example: 20 bits, 15 checks of 4 bits, each bit in 3. Bit-flipping decoding.',
    'gallager',
    r'H \vec{c} = 0',
    [
      sc(
        '''
      e_1|1. сгрешен бит (0 – няма)|flipped bit 1 (0 – none)||7|0|20|int
      e_2|2. сгрешен бит|flipped bit 2||0|0|20|int
      e_3|3. сгрешен бит|flipped bit 3||0|0|20|int''',
        r'''
      c|сгрешени проверки в началото|failed checks at start||=
      n|стъпки (най-много 10)|steps (at most 10)||=
      e|грешни битове накрая|wrong bits at the end||=
      R|скорост на кода|code rate||\frac{7}{20}''',
        fn: {'c': (v) => _bad(_ldpc(v).first) * 1.0, 'n': (v) => _ldpc(v).length - 1.0, 'e': (v) => _ldpc(v).last.fold(0.0, (a, x) => a + x)},
        draw: (s) {
          final all = _ldpc(s.v), w = all[((s.t * .8).floor() % (all.length + 2)).clamp(0, all.length - 1)];
          for (final (j, c) in gallager.indexed) {
            final f = c.fold(0, (a, i) => a ^ w[i]) == 1, q = Offset(48 + 22.0 * j, 104);
            for (final i in c) {
              s.line(q + const Offset(0, 8), Offset(44 + 16.6 * i, 212), f ? C.red : C.line, f ? 1.6 : .8);
            }
            s.rect(Rect.fromCenter(center: q, width: 15, height: 15), f ? C.red : C.green, fill: true, round: 3);
          }
          for (var i = 0; i < 20; i++) {
            s.circle(Offset(44 + 16.6 * i, 218), 6.5, w[i] == 1 ? C.red : C.teal, fill: true);
          }
          s.text(tr('проверки', 'checks'), const Offset(388, 78), align: 1, c: C.dim);
          s.text(tr('битове (червено – грешен)', 'bits (red – wrong)'), const Offset(388, 232), align: 1, c: C.dim);
          vals(s, ['c', 'n', 'e']);
        },
      ),
    ],
    limits: 'Реалните кодове са с хиляди битове и вероятностно декодиране. Малкият пример не поправя всички двойни грешки.|Real codes have thousands of bits and probabilistic decoding. This small example does not fix every double error.',
    tags: 'Gallager Tanner Wi-Fi 5G DVB-S2',
  ),
  _cd(
    'polar',
    Level.advanced,
    'Полярен код|Polar code',
    'След преобразуването някои канали стават почти идеални, а други почти безполезни. Данните се слагат само в добрите.|After the transform some channels become almost perfect and others almost useless. Data goes only into the good ones.',
    'Канал с изтриване и последователно декодиране (SC).|Erasure channel with successive-cancellation (SC) decoding.',
    'arikan',
    r'Z^- = 2 Z - Z^2,  Z^+ = Z^2',
    [
      sc(
        '''
      m|дължина: 2ᵐ бита|length: 2ᵐ bits||6|2|10|int
      ε|вероятност за изтриване|erasure probability||0.4|0.01|0.99
      R|скорост на кода|code rate||0.5|0.1|0.9''',
        r'''
      N|дължина|length||2^m
      K|битове данни|data bits||=
      Z_g|най-добър канал|best channel||ε^N
      P|граница за грешен блок|block error bound||=|Сборът на избраните Z; за канал с изтриване вероятността не е по-голяма.|The sum of the chosen Z; for the erasure channel the probability is not larger.
      C|капацитет|capacity||1 - ε''',
        fn: {
          'K': (v) => (v['N'] * v['R']).roundToDouble(),
          'P': (v) => min(1, ([...polarBec(v['m'].round(), v['ε'])]..sort()).take((v['N'] * v['R']).round()).fold(0.0, (a, x) => a + x)),
        },
        draw: (s) {
          final z = polarBec(s['m'].round(), s['ε']),
              k = s['K'].round(),
              o = [for (var i = 0; i < z.length; i++) i]..sort((a, b) => z[a].compareTo(z[b])),
              good = o.take(k).toSet();
          final g = s.plot(const Rect.fromLTWH(56, 84, 320, 166), 0, z.length * 1.0, 0, 1.05, x: tr('канал', 'channel'), y: 'Z');
          for (final (i, x) in z.indexed) {
            s.circle(g.at(i + .5, x), z.length > 200 ? 1.5 : 3.2, good.contains(i) ? C.green : C.red, fill: true);
          }
          s.text(tr('зелено – данни, червено – нули', 'green – data, red – zeros'), const Offset(388, 14), align: 1, c: C.dim);
          vals(s, ['N', 'K', 'P']);
        },
      ),
    ],
    tags: 'Arıkan 5G поляризация frozen bits',
    limits: 'В други канали стойностите Z се изчисляват приближено.|In other channels the Z values are computed approximately.',
  ),
  _cd(
    'fountain',
    Level.advanced,
    'Фонтанни кодове (LT, Raptor)|Fountain codes (LT, Raptor)',
    'От K пакета се правят колкото трябва нови смеси. Приемникът събира малко повече от K, без значение кои точно.|Any number of new mixtures is made from K packets. The receiver collects slightly more than K, no matter which.',
    'Случаен линеен фонтан: всеки пакет е XOR на случайна половина от изходните.|Random linear fountain: each packet is the XOR of a random half of the source packets.',
    'mackay',
    r'P = \t{Π} (1 - 2^{i - N})',
    [
      sc(
        '''
      K|изходни пакети|source packets||20|1|200|int
      d|приети повече от K|received beyond K||5|0|20|int
      p|загубени по пътя|lost on the way||0.2|0|0.9''',
        r'''
      N|приети пакети|received packets||K + d
      P|вероятност за възстановяване|recovery probability||=
      M|средно изпратени|sent on average||\frac{N}{1 - p}
      ε|излишък|overhead||\frac{d}{K}''',
        fn: {'P': (v) => _full(v['K'], v['N'])},
        draw: (s) {
          final g = s.plot(const Rect.fromLTWH(56, 84, 320, 166), 0, 12, 0, 1.08, x: tr('повече от K', 'beyond K'), y: 'P');
          for (var d = 0; d <= 12; d++) {
            final p = _full(s['K'], s['K'] + d);
            s.line(g.at(d * 1.0, 0), g.at(d * 1.0, p), C.teal, 6);
            s.circle(g.at(d * 1.0, p), 4, C.teal, fill: true);
          }
          if (s['d'] <= 12) s.circle(g.at(s['d'], s['P']), 7, C.yellow, w: 2.5);
          vals(s, ['N', 'P', 'M']);
        },
      ),
    ],
    limits: 'Кои да е K пакета не гарантират успех. LT и Raptor ползват по-редки смеси – по-бързи са, но искат друг излишък.|Any K packets do not guarantee success. LT and Raptor use sparser mixtures: faster, with a different overhead.',
    tags: 'rateless Luby erasure',
  ),
  _cd(
    'concat',
    Level.advanced,
    'Каскадно кодиране|Concatenated coding',
    'Вътрешният код поправя повечето грешки, а външният – остатъка. Между тях пренареждането разпръсва пакетите.|The inner code fixes most errors and the outer code the rest. Interleaving between them spreads the bursts.',
    'Външен код на Рийд–Соломон върху байтове; грешките след пренареждането са независими.|Outer Reed–Solomon code on bytes; errors after interleaving are independent.',
    'proakis',
    r'R = R_i \frac{n - 2 t}{n}',
    [
      sc(
        '''
      R_i|скорост на вътрешния код|inner code rate||0.5|0.25|1
      n|дължина на външния|outer length||255|50|255|int
      t|поправими байтове|correctable bytes||16|1|24|int
      p|грешни битове след вътрешния код|bit errors after the inner code||0.002|0.00001|0.05|log''',
        r'''
      R|обща скорост|overall rate||R_i \frac{n - 2 t}{n}
      p_s|грешен байт|byte error||1 - (1 - p)^8
      P|непоправен блок|uncorrected block||=''',
        fn: {'P': (v) => tail(v['n'].round(), v['t'].round(), v['p_s'])},
        draw: (s) {
          final names = [tr('външен', 'outer'), tr('разместване', 'interleaver'), tr('вътрешен', 'inner'), tr('канал', 'channel')];
          for (final (i, n) in names.indexed) {
            final r = Rect.fromLTWH(16.0 + 95 * i, 76, 82, 30);
            s.rect(r, [C.blue, C.violet, C.teal, C.red][i], round: 6);
            s.mid(n, r.center, size: 11);
            if (i < 3) s.arrow(r.centerRight, r.centerRight + const Offset(13, 0), C.dim, w: 1.4);
          }
          final g = s.plot(const Rect.fromLTWH(56, 136, 320, 114), -5, -1.3, -12, 0, x: 'lg p', y: 'lg P');
          g.fn(
            (x) => max(-12.0, log(max(1e-13, tail(s['n'].round(), s['t'].round(), 1 - pow(1 - pow(10, x), 8).toDouble()))) / ln10),
            C.orange,
            n: 90,
          );
          g.dot(log(s['p']) / ln10, max(-12.0, log(max(1e-13, s['P'])) / ln10), C.yellow, guides: true);
          vals(s, ['R', 'P']);
        },
      ),
    ],
    tags: 'Voyager DVB Reed Solomon Viterbi concatenated',
    limits: 'Без пренареждане грешките идват на групи и изчислената вероятност не важи.|Without interleaving errors come in bursts and the computed probability does not hold.',
  ),
  _cd(
    'barker',
    Level.advanced,
    'Код на Баркер|Barker code',
    'Къса поредица, която прилича само на себе си без изместване. Приемникът я открива по острия връх.|A short sequence that resembles itself only without shift. The receiver finds it by the sharp peak.',
    'Непериодично сравнение; известни са само дължини 2, 3, 4, 5, 7, 11 и 13.|Aperiodic correlation; only lengths 2, 3, 4, 5, 7, 11 and 13 are known.',
    'proakis',
    r'¦C(s)¦ ≤ 1,  s ≠ 0',
    [
      sc(
        '''
      k|код (0–6): 2, 3, 4, 5, 7, 11, 13|code (0–6): 2, 3, 4, 5, 7, 11, 13||6|0|6|int
      s|изместване|shift||2|0|12|int''',
        r'''
      N|дължина и връх|length and peak||=
      C|сходство при изместването|correlation at the shift||=
      L|връх спрямо страничните|peak to sidelobe|dB|20 \lg N''',
        fn: {'N': (v) => _bk(v).length * 1.0, 'C': (v) => _corr(_bk(v), v['s'].round()) * 1.0},
        draw: (s) {
          final b = _bk(s.v), n = b.length, x0 = 200 - n * 8.5;
          _row(s, [for (final x in b) x > 0 ? 1 : 0], Offset(x0, 74), c: C.blue);
          final g = s.plot(const Rect.fromLTWH(56, 112, 320, 138), -13, 13, -2, n + 1.0, x: tr('изместване', 'shift'), y: 'C');
          s.poly([for (var i = -13; i <= 13; i++) g.at(i * 1.0, _corr(b, i) * 1.0)], C.teal);
          g.dot(s['s'], s['C'], C.yellow, guides: true);
          vals(s, ['N', 'C', 'L']);
        },
      ),
    ],
    tags: 'радар синхронизация Wi-Fi 802.11 autocorrelation',
  ),
  _cd(
    'interleave',
    Level.university,
    'Пренареждане на битове|Interleaving',
    'Битовете се записват по редове, а се предават по колони. Дълъг пакет грешки се разпръсква по много думи.|Bits are written by rows and sent by columns. A long burst of errors is spread over many words.',
    'Един блок от D думи; пакетът не излиза от блока.|One block of D words; the burst stays inside the block.',
    'proakis',
    r'e = \t{⌈}\frac{b}{D}\t{⌉}',
    [
      sc(
        '''
      D|думи (редове)|words (rows)||6|1|10|int
      n|битове в дума|bits per word||12|4|16|int
      b|дължина на пакета|burst length|bit|6|0|40|int
      a|начало на пакета|start of the burst||14|0|100|int
      t|кодът поправя в дума|code corrects per word||1|0|3|int''',
        r'''
      e|най-много грешки в една дума|most errors in one word||=
      T|общо закъснение|total delay|bit|2 D n
      b_m|поправим пакет|correctable burst|bit|D t''',
        fn: {'e': (v) => min(v['n'], (v['b'] / v['D']).ceilToDouble())},
        draw: (s) {
          final d = s['D'].round(), n = s['n'].round(), h = min(20.0, 170 / d), a = min(s['a'].round(), max(0, d * n - s['b'].round())), w = 300 / n;
          final now = (s.t * 12).floor() % (d * n);
          for (var r = 0; r < d; r++) {
            for (var c = 0; c < n; c++) {
              final k = c * d + r, bad = k >= a && k < a + s['b'];
              s.rect(
                Rect.fromLTWH(60 + c * w, 74 + r * h, w - 3, h - 3),
                bad ? C.red : (k == now ? C.yellow : C.blue),
                fill: bad || k == now,
                round: 3,
              );
            }
          }
          s.arrow(const Offset(44, 78), Offset(44, 70 + d * h), C.dim);
          s.text(tr('предаване ↓', 'sending ↓'), const Offset(60, 254), c: C.dim);
          final ok = s['e'] <= s['t'];
          s.text(
            ok ? tr('кодът ще го поправи', 'the code will fix it') : tr('твърде много в дума', 'too many in a word'),
            const Offset(388, 14),
            align: 1,
            bold: true,
            c: ok ? C.green : C.red,
          );
          vals(s, ['e', 'b_m']);
        },
      ),
    ],
    limits: 'Пренареждането само по себе си не поправя нищо – нужен е код.|Interleaving alone corrects nothing – a code is needed.',
    tags: 'interleaver пакет burst CD',
  ),
  _cd(
    'arq',
    Level.university,
    'Повторно предаване (ARQ)|Automatic repeat request (ARQ)',
    'Приемникът проверява всеки кадър и потвърждава. Ако потвърждението не дойде навреме, кадърът се изпраща отново.|The receiver checks each frame and acknowledges it. If no acknowledgement arrives in time, the frame is sent again.',
    'Кадрите се губят независимо, потвържденията са къси и сигурни, изпращачът винаги има данни.|Frames are lost independently, acknowledgements are short and safe, and the sender always has data.',
    'tanenbaum',
    r'η = \frac{1 - P}{1 + 2 a}',
    [
      sc(
        '''
      L|дължина на кадъра|frame length|bit|8000|100|100000|log
      R|скорост|bit rate|Mbit/s|1|0.01|1000|log
      t|закъснение в една посока|one-way delay|ms|10|0.001|300|log
      P|вероятност за загуба|loss probability||0.1|0|0.9
      W|прозорец|window||7|1|127|int''',
        r'''
      T|време за кадър|frame time|s|\frac{L}{R}
      a|закъснение спрямо кадъра|delay relative to the frame||\frac{t}{T}
      n|средно изпращания|sendings on average||\frac{1}{1 - P}
      η_1|спиране и изчакване|stop-and-wait||\frac{1 - P}{1 + 2 a}
      η_2|избирателно повторение|selective repeat||=''',
        fn: {'η_2': (v) => (1 - v['P']) * min(1, v['W'] / (1 + 2 * v['a']))},
        draw: (s) {
          const x1 = 120.0, x2 = 300.0;
          s.line(const Offset(x1, 76), const Offset(x1, 256), C.dim, 2);
          s.line(const Offset(x2, 76), const Offset(x2, 256), C.dim, 2);
          s.text(tr('подател', 'sender'), const Offset(x1 - 8, 72), align: 1, c: C.dim);
          s.text(tr('получател', 'receiver'), const Offset(x2 + 8, 72), c: C.dim);
          final lost = s['P'] > .001, ph = s.t % 9;
          void go(double t0, double y, bool right, Color c, String n, bool ok) {
            final f = clamp01(ph - t0),
                a = Offset(right ? x1 : x2, y),
                b = Offset(right ? x2 : x1, y + 24),
                e = Offset.lerp(a, b, ok ? f : min(f, .55))!;
            if (f <= 0) return;
            s.arrow(a, e, c, w: 2.2);
            if (!ok && f > .5) s.mid('×', e + const Offset(8, 2), c: C.red, bold: true, size: 15);
            s.mid(n, Offset(right ? x1 - 34 : x2 + 34, y + (right ? 0 : 2)), c: c, size: 11);
          }

          go(.3, 90, true, C.teal, tr('кадър 0', 'frame 0'), true);
          go(1.4, 118, false, C.orange, 'ACK 0', true);
          go(2.6, 148, true, C.teal, tr('кадър 1', 'frame 1'), !lost);
          if (lost) go(5.2, 196, true, C.yellow, tr('кадър 1', 'frame 1'), true);
          go(lost ? 6.4 : 3.8, lost ? 224 : 176, false, C.orange, 'ACK 1', true);
          vals(s, ['η_1', 'η_2', 'n'], at: const Offset(12, 10));
        },
      ),
    ],
    tags: 'ACK NACK timeout TCP прозорец go-back-N',
  ),
  _cd(
    'harq',
    Level.advanced,
    'Хибридно ARQ (HARQ)|Hybrid ARQ (HARQ)',
    'Сгрешеният кадър не се изхвърля, а се събира с повторението. Така всяко следващо изпращане помага.|A damaged frame is not thrown away but combined with its repeat. So each further sending helps.',
    'Приема се при C ≥ R, където C е събраната информация; шумът е еднакъв при всяко изпращане.|Decoding succeeds when the collected information C reaches R; the noise is equal in every sending.',
    'proakis',
    r'C_1 = \log2(1 + n γ),  C_2 = n \log2(1 + γ)',
    [
      sc(
        '''
      L|сигнал/шум|signal-to-noise|dB|0|-10|20
      R|скорост в първото изпращане|rate of the first sending|bit/s/Hz|2|0.1|8
      n|изпращания|sendings||2|1|8|int''',
        r'''
      γ|отношение като число|ratio as a number||10^{\frac{L}{10}}
      C_1|еднакви повторения (Chase)|equal repeats (Chase)||\log2(1 + n γ)
      C_2|нова проверка всеки път (IR)|new parity each time (IR)||n \log2(1 + γ)
      G|печалба при еднакви повторения|gain of equal repeats|dB|10 \lg n
      R_n|действителна скорост|effective rate||\frac{R}{n}''',
        draw: (s) {
          final g = s.plot(const Rect.fromLTWH(56, 84, 320, 166), .5, 8.5, 0, max(s['R'] * 1.6, 1), x: tr('изпращания', 'sendings'), y: 'C');
          for (var n = 1; n <= 8; n++) {
            for (final (d, c, y) in [(-.14, C.orange, log(1 + n * s['γ']) / log(2)), (.14, C.teal, n * log(1 + s['γ']) / log(2))]) {
              s.line(g.at(n + d, 0), g.at(n + d, min(y, s['R'] * 1.6)), n <= s['n'] ? c : c.withValues(alpha: .25), 8);
            }
          }
          g.hline(s['R'], C.yellow, 'R');
          s.text('Chase', const Offset(388, 12), align: 1, c: C.orange, bold: true);
          s.text('IR', const Offset(388, 30), align: 1, c: C.teal, bold: true);
          vals(s, ['C_1', 'C_2']);
        },
      ),
    ],
    limits: 'Границата е на Шанън; реалните кодове искат малко повече. Числата са за един кадър без замиране.|This is the Shannon limit; real codes need slightly more. Values are for one frame without fading.',
    tags: 'LTE 5G Chase incremental redundancy',
  ),
];

List<int> _turbo(Vals v) =>
    memo('turbo', [v['N'], v['L'], v['i'], v['s']], () => turboErrors(v['N'].round(), pow(10, v['L'] / 10) * 1.0, v['i'].round(), v['s'].round()));
List<List<int>> _ldpc(Vals v) => bitFlip(_flipAt(List.filled(20, 0), [v['e_1'], v['e_2'], v['e_3']]));
int _bad(List<int> w) => gallager.where((c) => c.fold(0, (a, i) => a ^ w[i]) == 1).length;
double _full(double k, double n) {
  var p = 1.0;
  for (var i = 0; i < k; i++) {
    p *= 1 - pow(2, i - n);
  }
  return p;
}
