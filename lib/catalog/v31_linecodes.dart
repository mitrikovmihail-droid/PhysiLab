import '../core/line_codes.dart';
import 'compact.dart';
import 'kit.dart';

List<int> bitsOf(double w, int n) => [for (var i = n - 1; i >= 0; i--) (w.round() >> i) & 1];

/// Битовете над сигнала и движещ се курсор.
void drawLine(Pen s, List<String> top, Line l, {Rect r = const Rect.fromLTWH(44, 100, 332, 120), List<String> levels = const ['+', '0', '−']}) {
  final w = r.width / top.length, k = r.width / l.length, h = r.height / 2;
  for (final (i, n) in levels.indexed) {
    final y = r.top + r.height * i / (levels.length - 1);
    s.line(Offset(r.left, y), Offset(r.right, y), C.line, 1);
    s.mid(n, Offset(r.left - 14, y), c: C.dim);
  }
  for (var i = 0; i <= top.length; i++) {
    s.line(Offset(r.left + i * w, r.top - 24), Offset(r.left + i * w, r.bottom + 6), C.line, 1, true);
    if (i < top.length) s.mid(top[i], Offset(r.left + (i + .5) * w, r.top - 20), c: C.yellow, bold: true, size: w < 30 ? 12 : 14);
  }
  double y(double v) => r.center.dy - v * h;
  s.poly(
    [
      for (final (i, v) in l.indexed) ...[Offset(r.left + i * k, y(v)), Offset(r.left + (i + 1) * k, y(v))],
    ],
    C.teal,
    w: 2.6,
  );
  final x = s.t * .09 % 1;
  s.circle(Offset(r.left + x * r.width, y(l[(x * l.length).floor()])), 5.5, C.orange, fill: true);
}

double _jumps(Line l) => [for (var i = 1; i < l.length; i++) l[i] != l[i - 1]].where((x) => x).length * 1.0;
double _mean(Line l) => l.fold(0.0, (a, x) => a + x) / l.length;

Entry _lc(
  String id,
  Level l,
  String name,
  String descr,
  String cond,
  String formula,
  Line Function(List<int> b, bool k) code, {
  int n = 8,
  int w = 178,
  String kind = '',
  String? limits,
  String src = 'haykin',
  String tags = '',
}) {
  final base = 'w|редица от $n бита като число|$n-bit word as a number||$w|0|${(1 << n) - 1}|int\nR|скорост|bit rate|Mbit/s|2|0.01|1000|log';
  Line of(Vals v) => code(bitsOf(v['w'], n), kind.isNotEmpty && v['k'] > .5);
  return en(
    'lc.$id',
    Cat.coding,
    l,
    name,
    descr,
    cond,
    limits: limits,
    src: src,
    formula: formula,
    tags: 'линеен код line code $tags',
    demos: [
      sc(
        kind.isEmpty ? base : '$base\nk|$kind||0|0|1|int',
        '''
      f_m|най-висока основна честота|highest fundamental frequency|Hz|${formula.split('=').last.trim()}
      n|преходи в редицата|transitions in the word||=
      s|средно ниво (−1…1)|mean level (−1…1)||=|Постоянна съставка пречи при връзка през трансформатор.|A DC component is a problem with transformer coupling.''',
        fn: {'n': (v) => _jumps(of(v)), 's': (v) => _mean(of(v))},
        draw: (s) {
          final b = bitsOf(s['w'], n);
          drawLine(s, [for (final x in b) '$x'], code(b, kind.isNotEmpty && s['k'] > .5));
          vals(s, ['f_m', 'n', 's']);
        },
      ),
    ],
  );
}

final v31LineCodes = <Entry>[
  _lc(
    'nrz',
    Level.school,
    'NRZ|NRZ',
    'Нивото остава постоянно през целия бит. Кодът е прост, но дълга редица еднакви битове няма преходи за синхронизация.|The level stays constant for the whole bit. It is simple, but long runs of equal bits give no transitions for timing.',
    'Полярен: 1 е +, 0 е −. Еднополярен: 1 е +, 0 е нула.|Polar: 1 is +, 0 is −. Unipolar: 1 is +, 0 is zero.',
    r'f_m = \frac{R}{2}',
    (b, k) => nrz(b, polar: !k),
    kind: 'вид: 0 полярен, 1 еднополярен|type: 0 polar, 1 unipolar',
    tags: 'UART невръщане към нула',
  ),
  _lc(
    'nrzi',
    Level.university,
    'NRZI|NRZI',
    'Битът се познава по това дали има преход, а не по нивото. Затова разменените проводници не пречат.|The bit is given by whether there is a transition, not by the level. So swapped wires do not matter.',
    'NRZ-M: преход при 1. NRZ-S: преход при 0 (така работи USB). Началното ниво е −.|NRZ-M: transition for 1. NRZ-S: transition for 0 (used by USB). The initial level is −.',
    r'f_m = \frac{R}{2}',
    (b, k) => nrzi(b, mark: !k),
    kind: 'вид: 0 NRZ-M, 1 NRZ-S|type: 0 NRZ-M, 1 NRZ-S',
    tags: 'USB инвертиране bit stuffing',
  ),
  _lc(
    'rz',
    Level.school,
    'RZ|RZ',
    'Импулсът се връща на нула в средата на всеки бит. Преходите са повече, но и лентата е по-широка.|The pulse returns to zero in the middle of each bit. There are more transitions but the bandwidth is wider.',
    'Импулсът трае половин бит.|The pulse lasts half a bit.',
    r'f_m = R',
    (b, k) => rz(b, polar: !k),
    kind: 'вид: 0 полярен, 1 еднополярен|type: 0 polar, 1 unipolar',
    tags: 'връщане към нула',
  ),
  _lc(
    'manchester',
    Level.school,
    'Манчестърски код|Manchester code',
    'В средата на всеки бит има преход, който носи и данните, и такта. Постоянна съставка няма.|Every bit has a mid-bit transition that carries both data and clock. There is no DC component.',
    'По IEEE 802.3 единицата е преход нагоре; по Томас е надолу.|In IEEE 802.3 a one is an upward transition; in Thomas’s convention it is downward.',
    r'f_m = R',
    (b, k) => manchester(b, ieee: !k),
    kind: 'правило: 0 IEEE, 1 Томас|convention: 0 IEEE, 1 Thomas',
    tags: 'Ethernet 10BASE-T biphase',
  ),
  _lc(
    'diffmanchester',
    Level.university,
    'Диференциален манчестърски код|Differential Manchester code',
    'Преходът в средата дава само такта. Данните са в началото на бита: преход означава 0.|The mid-bit transition gives only the clock. The data is at the start of the bit: a transition means 0.',
    'Правило от IEEE 802.5: преход в началото при 0.|IEEE 802.5 rule: a transition at the start for 0.',
    r'f_m = R',
    (b, _) => diffManchester(b),
    tags: 'Token Ring',
  ),
  _lc(
    'ami',
    Level.university,
    'Код AMI|AMI code',
    'Нулата е липса на импулс, а единиците редуват плюс и минус. Две еднакви единици подред издават грешка.|Zero is no pulse, and ones alternate plus and minus. Two equal ones in a row reveal an error.',
    'Импулсите са с пълна ширина; първата единица е +.|Pulses are full width; the first one is +.',
    r'f_m = \frac{R}{2}',
    (b, _) => ami(b),
    limits: 'При много нули приемникът губи такта – затова има HDB3 и B8ZS.|With many zeros the receiver loses timing, hence HDB3 and B8ZS.',
    tags: 'E1 T1 биполярен',
  ),
  _lc(
    'hdb3',
    Level.advanced,
    'Код HDB3|HDB3 code',
    'Четири нули подред се заменят с група, която нарушава редуването. Приемникът я познава и възстановява нулите.|Four zeros in a row are replaced by a group that breaks the alternation. The receiver recognises it and restores the zeros.',
    'Група 000V при нечетен брой импулси след предишното нарушение, иначе B00V.|Group 000V if the number of pulses since the last violation is odd, otherwise B00V.',
    r'f_m = \frac{R}{2}',
    (b, _) => hdb3(b),
    n: 16,
    w: 49249,
    src: 'g703',
    tags: 'E1 нарушение violation',
  ),
  _lc(
    'b8zs',
    Level.advanced,
    'Код B8ZS|B8ZS code',
    'Осем нули подред се заменят с 000VB0VB. Двете нарушения са с противоположен знак и средната стойност остава нула.|Eight zeros in a row are replaced by 000VB0VB. The two violations have opposite signs, so the mean stays zero.',
    'V повтаря знака на последния импулс, B го сменя.|V repeats the sign of the last pulse, B changes it.',
    r'f_m = \frac{R}{2}',
    (b, _) => b8zs(b),
    n: 16,
    w: 49155,
    src: 'g703',
    tags: 'T1 нарушение violation',
  ),
  _lc(
    'cmi',
    Level.advanced,
    'Код CMI|CMI code',
    'Нулата е половин бит ниско и половин бит високо ниво. Единиците са цял бит, редувано високо и ниско.|A zero is half a bit low, then half a bit high. Ones last the whole bit, alternately high and low.',
    'По ITU-T G.703; преходът в средата на нулата е винаги нагоре.|Per ITU-T G.703; the mid-bit transition of a zero is always upward.',
    r'f_m = R',
    (b, _) => cmi(b),
    src: 'g703',
    tags: 'STM-1 E4 coded mark inversion',
  ),
  _lc(
    'miller',
    Level.advanced,
    'Код на Милър|Miller code',
    'Единицата е преход в средата на бита. Между две нули преходът е на границата.|A one is a transition in the middle of the bit. Between two zeros the transition is at the boundary.',
    'Началното ниво е високо, а предишният бит се приема за 1.|The initial level is high and the previous bit is taken as 1.',
    r'f_m = \frac{R}{2}',
    (b, _) => miller(b),
    tags: 'MFM RFID delay modulation',
  ),
  _lc(
    'mlt3',
    Level.advanced,
    'Код MLT-3|MLT-3 code',
    'При всяка единица нивото минава на следващата стъпка от реда 0, +, 0, −. При нула остава същото.|Each one moves the level to the next step of the sequence 0, +, 0, −. A zero keeps it.',
    'Начално ниво 0.|The initial level is 0.',
    r'f_m = \frac{R}{4}',
    (b, _) => mlt3(b),
    w: 255,
    tags: '100BASE-TX Ethernet',
  ),
  _lc(
    '2b1q',
    Level.advanced,
    'Код 2B1Q|2B1Q code',
    'Всяка двойка битове става едно от четири нива. Символите са два пъти по-малко от битовете.|Each pair of bits becomes one of four levels. There are half as many symbols as bits.',
    'Първият бит дава знака, вторият – големината: 10 +3, 11 +1, 01 −1, 00 −3.|The first bit gives the sign and the second the size: 10 +3, 11 +1, 01 −1, 00 −3.',
    r'f_m = \frac{R}{4}',
    (b, _) => pam2b1q(b),
    tags: 'ISDN HDSL четири нива',
    limits: 'Кодът не гарантира нулева средна стойност; преди него данните се разбъркват.|The code does not guarantee zero mean; the data is scrambled first.',
  ),
  en(
    'lc.4b3t',
    Cat.coding,
    Level.advanced,
    'Код 4B3T|4B3T code',
    'Четири бита стават три троични символа. Таблицата се избира според сбора до момента и средната стойност остава близо до нула.|Four bits become three ternary symbols. The table is chosen by the running sum, so the mean stays near zero.',
    'Таблица MMS43 с четири състояния.|The MMS43 table with four states.',
    src: 'proakis',
    formula: r'R_s = \frac{3}{4} R',
    tags: 'ISDN MMS43 троичен линеен код',
    demos: [
      sc(
        '''
      w|16 бита като число|16 bits as a number||37530|0|65535|int
      S_0|начално състояние|initial state||1|1|4|int
      R|скорост|bit rate|kbit/s|160|1|10000|log''',
        r'''
      R_s|символна скорост|symbol rate|Bd|\frac{3}{4} R
      S|състояние накрая|final state||=
      s|средно ниво|mean level||=''',
        fn: {
          'S': (v) => mms43Encode(bitsOf(v['w'], 16), v['S_0'].round()).$2 * 1.0,
          's': (v) => _mean(mms43Encode(bitsOf(v['w'], 16), v['S_0'].round()).$1),
        },
        draw: (s) {
          final b = bitsOf(s['w'], 16);
          drawLine(s, [for (var i = 0; i < 16; i += 4) b.sublist(i, i + 4).join()], mms43Encode(b, s['S_0'].round()).$1);
          vals(s, ['R_s', 'S']);
        },
      ),
    ],
  ),
  en(
    'lc.4b5b',
    Cat.coding,
    Level.university,
    'Код 4B5B|4B5B code',
    'Четири бита се заменят с пет, избрани така, че да няма дълги редици нули. След това се ползва NRZI или MLT-3.|Four bits are replaced by five, chosen to avoid long runs of zeros. NRZI or MLT-3 follows.',
    'Стандартната таблица за данни; линейният код е NRZI с преход при 1.|The standard data table; the line code is NRZI with a transition for 1.',
    src: 'proakis',
    formula: r'R_l = \frac{5}{4} R',
    tags: 'FDDI 100BASE-TX блоков код',
    demos: [
      sc(
        '''
      w|данни (байт)|data (byte)||78|0|255|int
      R|скорост на данните|data rate|Mbit/s|100|1|1000|log''',
        r'''
      R_l|скорост по линията|line rate|bit/s|\frac{5}{4} R
      c|кодова дума|code word||=
      z|най-много нули подред|longest run of zeros||=''',
        fn: {'c': (v) => (table4b5b[v['w'].round() >> 4] * 32 + table4b5b[v['w'].round() & 15]) * 1.0, 'z': (v) => _run(_b45(v['w']), 0)},
        draw: (s) {
          final b = _b45(s['w']);
          drawLine(s, [for (final x in b) '$x'], nrzi(b));
          final d = bitsOf(s['w'], 8);
          for (var i = 0; i < 2; i++) {
            s.mid(d.sublist(4 * i, 4 * i + 4).join(), Offset(127 + 166.0 * i, 56), c: C.blue, bold: true);
          }
          vals(s, ['R_l', 'z']);
        },
      ),
    ],
  ),
  en(
    'lc.8b10b',
    Cat.coding,
    Level.advanced,
    'Код 8b/10b|8b/10b code',
    'Осем бита се кодират в десет. Разликата между единици и нули се следи и следващата дума я връща назад.|Eight bits are encoded into ten. The difference between ones and zeros is tracked and the next word brings it back.',
    'Предават се само думи за данни D.x.y; една и съща дума се повтаря.|Only data words D.x.y are sent; the same word is repeated.',
    src: 'widmer',
    formula: r'R_l = \frac{10}{8} R',
    tags: 'PCIe SATA Gigabit Ethernet disparity',
    limits: 'Не всяка отделна дума е с равен брой 0 и 1: разликата е 0 или ±2 и се изравнява с времето.|Not every single word has equal numbers of 0 and 1: the difference is 0 or ±2 and evens out over time.',
    demos: [
      sc(
        '''
      w|данни (байт)|data (byte)||74|0|255|int
      r|сума преди това: 0 −1, 1 +1|disparity before: 0 −1, 1 +1||0|0|1|int
      R|скорост на данните|data rate|Gbit/s|2|0.1|10''',
        r'''
      R_l|скорост по линията|line rate|bit/s|\frac{10}{8} R
      n|единици в думата|ones in the word||=
      d|разлика единици − нули|ones minus zeros||2 n - 10
      r_2|сума след думата|disparity after the word||=''',
        fn: {
          'n': (v) => encode8b10b(v['w'].round(), v['r'] > .5 ? 1 : -1).$1.fold(0.0, (a, x) => a + x),
          'r_2': (v) => encode8b10b(v['w'].round(), v['r'] > .5 ? 1 : -1).$2 * 1.0,
        },
        draw: (s) {
          final a = encode8b10b(s['w'].round(), s['r'] > .5 ? 1 : -1), b = encode8b10b(s['w'].round(), a.$2);
          final w = [...a.$1, ...b.$1];
          drawLine(s, [for (final x in w) '$x'], nrz(w));
          s.mid('D.${s['w'].round() & 31}.${s['w'].round() >> 5}', const Offset(127, 56), c: C.blue, bold: true);
          s.mid(tr('същата дума', 'same word'), const Offset(293, 56), c: C.dim);
          var d = 0;
          s.poly([const Offset(44, 250), for (final (i, x) in w.indexed) Offset(44 + 16.6 * (i + 1), 250 - 4.0 * (d += 2 * x - 1))], C.orange);
          s.text(tr('сума', 'sum'), const Offset(40, 243), align: 1, c: C.orange, size: 10.5);
          vals(s, ['n', 'd', 'r_2'], at: const Offset(12, 10));
        },
      ),
    ],
  ),
  en(
    'lc.64b66b',
    Cat.coding,
    Level.advanced,
    'Код 64b/66b|64b/66b code',
    'Пред всеки 64 бита стоят два: 01 за данни или 10 за управление. Останалите се разбъркват, за да има преходи.|Two bits precede every 64: 01 for data or 10 for control. The rest is scrambled to give transitions.',
    'Разбъркване с полином x⁵⁸ + x³⁹ + 1.|Scrambling with the polynomial x⁵⁸ + x³⁹ + 1.',
    src: 'proakis',
    formula: r'R_l = \frac{66}{64} R',
    tags: '10 Gigabit Ethernet scrambler',
    limits: 'Равният брой 0 и 1 е само вероятен, а не гарантиран като при 8b/10b.|A balance of 0 and 1 is only likely, not guaranteed as in 8b/10b.',
    demos: [
      sc(
        '''
      w|повтарящ се байт|repeated byte||0|0|255|int
      k|блок: 0 данни, 1 управление|block: 0 data, 1 control||0|0|1|int
      R|скорост на данните|data rate|Gbit/s|10|1|100''',
        r'''
      R_l|скорост по линията|line rate|bit/s|\frac{66}{64} R
      e|добавени битове|overhead|%|100 \frac{2}{64}
      n|единици след разбъркване|ones after scrambling||=''',
        fn: {'n': (v) => _b66(v['w']).fold(0.0, (a, x) => a + x)},
        draw: (s) {
          final p = [for (var i = 0; i < 8; i++) ...bitsOf(s['w'], 8)], y = _b66(s['w']);
          void grid(List<int> b, double top, Color c) {
            for (final (i, x) in b.indexed) {
              s.rect(Rect.fromLTWH(96.0 + (i % 32) * 9, top + (i ~/ 32) * 14, 8, 12), x == 1 ? c : C.line, fill: x == 1, round: 2);
            }
          }

          grid(p, 90, C.yellow);
          s.text(tr('данни', 'data'), const Offset(88, 94), align: 1, c: C.yellow);
          s.rect(const Rect.fromLTWH(148, 134, 180, 34), C.violet, round: 6);
          s.mid('x⁵⁸ + x³⁹ + 1', const Offset(238, 151), c: C.violet);
          grid(y, 184, C.teal);
          s.text(s['k'] > .5 ? '10' : '01', const Offset(88, 190), align: 1, c: C.orange, bold: true);
          s.circle(Offset(100.0 + (s.t * 8).floor() % 32 * 9, 226), 4, C.orange, fill: true);
          vals(s, ['R_l', 'e', 'n']);
        },
      ),
    ],
  ),
];

List<int> _b45(double w) => bitsOf((table4b5b[w.round() >> 4] * 32 + table4b5b[w.round() & 15]) * 1.0, 10);

/// Примерно начално състояние на разбъркването.
List<int> _b66(double w) =>
    scramble64([for (var i = 0; i < 8; i++) ...bitsOf(w, 8)], [for (var i = 0; i < 58; i++) (0x2a5f3c91b7e64d >> (57 - i)) & 1]);

double _run(List<int> b, int v) {
  var m = 0, r = 0;
  for (final x in b) {
    r = x == v ? r + 1 : 0;
    if (r > m) m = r;
  }
  return m * 1.0;
}
