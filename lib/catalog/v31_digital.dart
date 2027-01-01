import '../digital/logic.dart';
import 'compact.dart';
import 'draw.dart';
import 'kit.dart';
import 'v31_ics.dart' show icScript;

const _gateCond = 'Идеални нива 0 и 1; всеки елемент закъснява с една единица време.|Ideal levels 0 and 1; each gate has a delay of one time unit.';

LGate _g(String id, GateKind k, String ins, String out, double x, double y) => LGate(id, k, ins.split(' '), [out], x, y);

/// D тригер по нарастващ фронт. [set]/[reset] са асинхронни входове.
LGate _dff(
  String id,
  String d,
  String clk,
  String q,
  double x,
  double y, {
  String? nq,
  String? set,
  String? reset,
  bool fall = false,
  int start = 0,
}) => LGate(
  id,
  GateKind.block,
  [d, clk, ?set, ?reset],
  [q, ?nq],
  x,
  y,
  stateSize: 2,
  init: [0, start],
  label: 'D',
  inNames: ['D', '>', if (set != null) 'S', if (reset != null) 'R'],
  outNames: ['Q', if (nq != null) '¬Q'],
  fn: (v, s) {
    final was = s[0] == 1;
    s[0] = v[1] ? 1 : 0;
    if (fall ? was && !v[1] : !was && v[1]) s[1] = v[0] ? 1 : 0;
    if (set != null && v[2]) s[1] = 1;
    if (reset != null && v.last) s[1] = 0;
    return [s[1] == 1, if (nq != null) s[1] == 0];
  },
);

LogicDemo _logic(
  String title,
  LogicCircuit Function() b,
  String script,
  List<CalcStep> Function(LogicCircuit c) steps, {
  bool clocked = true,
  bool table = false,
}) {
  final t = title.split('|');
  return LogicDemo(
    Tx(t[0], t[1]),
    b,
    clocked: clocked,
    table: table,
    script: icScript(b().inputs, script),
    steps: (c) {
      final now =
          '${[for (final n in c.inputs) '$n = ${c[n] ? 1 : 0}'].join(', ')} → ${[for (final n in c.outputs) '$n = ${c[n] ? 1 : 0}'].join(', ')}';
      return [...steps(c), law('Сега', 'Now', null, now, now)];
    },
  );
}

/// Проверява всички четири комбинации на A и B в последния общ период.
List<CalcStep> _truth(CircuitCtx c, String load, bool Function(bool a, bool b) f, String formula, {double hi = 2.4, double lo = .8}) {
  final T = 1 / c.p('UA', 'f'), rows = <String>[];
  var ok = 0;
  for (var i = 0; i < 4; i++) {
    final t = c.end - 2 * T + (i + .5) * T / 2, a = c.at('UA', t).u > 2, b = c.at('UB', t).u > 2, y = c.at(load, t).u;
    rows.add('${a ? 1 : 0}${b ? 1 : 0} → ${fq(y, 'V', 3)}');
    if (f(a, b) ? y > hi : y < lo) ok++;
  }
  return [
    say('Изход за AB', 'Output for AB', formula, rows.join('; '), rows.join('; ')),
    cmp(
      'Верни комбинации',
      'Correct combinations',
      r'n = 2^2',
      '',
      4,
      ok * 1.0,
      tol: 1e-9,
      nbg: 'Нивата се сравняват с ${fmt(hi, 2)} V и ${fmt(lo, 2)} V.',
      nen: 'Levels are compared with ${fmt(hi, 2)} V and ${fmt(lo, 2)} V.',
    ),
  ];
}

CircuitDemo _cell(
  String title,
  String parts,
  bool Function(bool, bool) f,
  String formula, {
  Map<String, int> rails = const {'0': 24, 'v': -1},
  double hi = 2.4,
  double lo = .8,
  List<String> knobs = const [],
}) {
  final t = title.split('|');
  return tran(
    t[0],
    t[1],
    () => net('''
      UA signalGen 2,14,1 a 0 ; U=2.5 off=2.5 f=1000 shape=1 r=1
      UB signalGen 6,18,1 b 0 ; U=2.5 off=2.5 f=500 shape=1 r=1
      $parts''', rails: rails),
    (p) => 4 / p('UA', 'f'),
    (c) => _truth(c, 'RL', f, formula, hi: hi, lo: lo),
    n: 3000,
    knobs: knobs,
    probes: const [Probe.u('UA'), Probe.u('UB'), Probe.u('RL')],
  );
}

/// Карта на Карно за 4 променливи: минимално покритие с прости импликанти.
/// Импликантът е (стойност, маска на свободните битове).
List<(int, int)> kmap(int f) => memo('kmap', [f.toDouble()], () {
  final prime = <(int, int)>[];
  bool inside(int v, int m) => [for (var i = 0; i < 16; i++) i].where((i) => i & ~m & 15 == v).every((i) => f >> i & 1 == 1);
  for (var m = 15; m >= 0; m--) {
    for (var v = 0; v < 16; v++) {
      if (v & m == 0 && inside(v, m) && ![for (var b = 1; b < 16; b <<= 1) b].any((b) => m & b == 0 && inside(v & ~b, m | b))) prime.add((v, m));
    }
  }
  int cells((int, int) p) => [for (var i = 0; i < 16; i++) i & ~p.$2 & 15 == p.$1 ? 1 << i : 0].fold(0, (a, b) => a | b);
  int cost((int, int) p) => 4 - p.$2.toRadixString(2).replaceAll('0', '').length;
  var best = <(int, int)>[], score = 1 << 20;
  void go(int left, List<(int, int)> used) {
    final k = used.fold(0, (a, p) => a + 100 + cost(p));
    if (k >= score) return;
    if (left == 0) {
      best = used;
      score = k;
      return;
    }
    final bit = left & -left;
    for (final p in prime) {
      if (cells(p) & bit != 0) go(left & ~cells(p), [...used, p]);
    }
  }

  go(f & 0xFFFF, const []);
  return best;
});

String _term((int, int) p) {
  final r = [
    for (final (i, n) in const ['A', 'B', 'C', 'D'].indexed)
      if (p.$2 >> (3 - i) & 1 == 0) p.$1 >> (3 - i) & 1 == 1 ? n : '¬$n',
  ].join('·');
  return r.isEmpty ? '1' : r;
}

bool _venn(int op, bool a, bool b, bool c) => switch (op) {
  0 => a && b,
  1 => a || b,
  2 => a != b,
  3 => a && !b,
  4 => !(a || b),
  5 => a && b && c,
  6 => a || (b && c),
  _ => (a && b) || (b && c) || (a && c),
};
const _ops = ['A · B', 'A + B', 'A ⊕ B', 'A · ¬B', '¬(A + B)', 'A · B · C', 'A + B · C', 'A·B + B·C + A·C'];

/// Първи ред ΔΣ модулатор: поток от ±1 със средна стойност x.
List<int> _bitstream(double x, int n) {
  var v = 0.0, y = 1;
  return [
    for (var i = 0; i < n; i++)
      () {
        v += x - y;
        return y = v >= 0 ? 1 : -1;
      }(),
  ];
}

/// Платка с означени изводи и светодиод, който следва ШИМ.
void _board(Pen s, String name, List<String> l, List<String> r, double duty) {
  const b = Rect.fromLTWH(140, 64, 120, 116);
  s.rect(b, C.green.withValues(alpha: .16), fill: true, round: 8);
  s.rect(b, C.green, round: 8);
  s.rect(const Rect.fromLTWH(172, 96, 56, 46), C.dim.withValues(alpha: .3), fill: true, round: 3);
  s.mid(name, const Offset(200, 119), size: 10.5, bold: true);
  for (final (k, side) in [l, r].indexed) {
    for (final (i, n) in side.indexed) {
      final y = 80 + 84.0 * i / max(1, side.length - 1), x = k == 0 ? b.left : b.right, d = k == 0 ? -1 : 1;
      s.line(Offset(x, y), Offset(x + 14 * d, y), C.yellow, 3);
      s.text(n, Offset(x + 20 * d, y - 7), align: k == 0 ? 1 : -1, size: 10.5);
    }
  }
  final d = duty.clamp(0.0, 1.0);
  s.glow(const Offset(340, 86), 10 + 24 * d, C.red, .2 + .7 * d);
  s.circle(const Offset(340, 86), 8, C.red, fill: true);
}

void _pwm(Pen s, double duty) =>
    timeline(s, [(tr('ШИМ', 'PWM'), C.orange, (t) => t % 1 < duty.clamp(0.0, 1.0) ? 1 : 0)], 4, r: const Rect.fromLTWH(96, 206, 284, 56), unit: 'T');

final v31Digital = <Entry>[
  en(
    'gt.boolean',
    Cat.gates,
    Level.school,
    'Булева алгебра|Boolean algebra',
    'Правилата на 0 и 1 позволяват да се получи същата функция с по-малко елементи.|The rules of 0 and 1 let us build the same function with fewer gates.',
    'Променливите имат само стойности 0 и 1.|Variables take only the values 0 and 1.',
    limits: 'Знакът + означава ИЛИ, а не събиране. Статичните смущения не се разглеждат.|The + sign means OR, not addition. Static hazards are not covered.',
    src: 'mano',
    formula: r'A B + A C = A (B + C)',
    tags: 'закони тъждества опростяване де Морган поглъщане разпределителен',
    demos: [
      _logic(
        'Преди и след опростяване|Before and after simplification',
        () => LogicCircuit(
          ['A', 'B', 'C'],
          [
            _g('1', GateKind.and, 'A B', 'p', 1.2, 0),
            _g('2', GateKind.and, 'A C', 'q', 1.2, 1.2),
            _g('3', GateKind.or, 'p q', 'F1', 2.2, .6),
            _g('4', GateKind.or, 'B C', 'r', 1.2, 2.8),
            _g('5', GateKind.and, 'A r', 'F2', 2.2, 2.4),
          ],
          ['F1', 'F2'],
        ),
        'A=1; B=1; B=0 C=1; B=1; A=0; A=1 B=0 C=0',
        (c) => [
          law(
            'Разпределителен закон',
            'Distributive law',
            r'A B + A C = A (B + C)',
            'F1 и F2 съвпадат за всички 8 комбинации, но F2 ползва два елемента вместо три.',
            'F1 and F2 agree for all 8 combinations, but F2 uses two gates instead of three.',
          ),
          law('Поглъщане', 'Absorption', r'A + A B = A'),
          law('Допълнение', 'Complement', r'A + \bar{A} = 1,  A \bar{A} = 0'),
          law('Де Морган', 'De Morgan', r'\bar{A B} = \bar{A} + \bar{B}'),
        ],
        clocked: false,
        table: true,
      ),
    ],
  ),
  en(
    'gt.karnaugh',
    Cat.gates,
    Level.university,
    'Карта на Карно|Karnaugh map',
    'Съседните клетки се различават само по един бит. Всяка група от 1, 2, 4, 8 или 16 единици дава едно произведение.|Neighbouring cells differ in one bit only. Each group of 1, 2, 4, 8 or 16 ones gives one product.',
    'Редовете и колоните са в ред на Грей: 00, 01, 11, 10. Краищата също са съседни.|Rows and columns follow Gray order: 00, 01, 11, 10. The edges are neighbours too.',
    limits: 'Показани са 4 променливи без „безразлични“ клетки. При 5 и 6 променливи се ползват няколко свързани карти.|Four variables without “don’t care” cells are shown. Five and six variables need several linked maps.',
    src: 'mano',
    formula: r'A B + A \bar{B} = A',
    tags: 'Karnaugh минимизация код на Грей импликант',
    demos: [
      sc(
        'F|функция: бит i е стойността за ABCD = i|function: bit i is the value for ABCD = i||44975|0|65535|int',
        '''
        m|единици в таблицата|ones in the table||=
        k|произведения след опростяване|products after simplification||=
        l|букви в тях|literals in them||=''',
        fn: {
          'm': (v) => v['F'].round().toRadixString(2).replaceAll('0', '').length * 1.0,
          'k': (v) => kmap(v['F'].round()).length * 1.0,
          'l': (v) => kmap(v['F'].round()).fold(0.0, (a, p) => a + 4 - p.$2.toRadixString(2).replaceAll('0', '').length),
        },
        draw: (s) {
          const gray = [0, 1, 3, 2], w = 46.0, o = Offset(120, 62), col = [C.orange, C.teal, C.blue, C.pink, C.green, C.violet, C.red, C.yellow];
          final f = s['F'].round(), g = kmap(f);
          s.text('AB', o + const Offset(-50, -4), c: C.dim);
          s.text('CD', o + const Offset(-24, -24), c: C.dim);
          for (var i = 0; i < 4; i++) {
            final n = gray[i].toRadixString(2).padLeft(2, '0');
            s.mid(n, o + Offset(w * (i + .5), -12), c: C.dim);
            s.mid(n, o + Offset(-16, w * (i + .5)), c: C.dim);
            for (var j = 0; j < 4; j++) {
              final m = gray[i] << 2 | gray[j], r = (o + Offset(w * j, w * i)) & const Size(w, w);
              s.rect(r, C.line);
              for (final (q, p) in g.indexed) {
                if (m & ~p.$2 & 15 == p.$1) s.rect(r.deflate(3.0 + 2.6 * (q % 6)), col[q % 8], round: 5, w: 2);
              }
              s.mid('${f >> m & 1}', r.center, size: 14, bold: f >> m & 1 == 1, c: f >> m & 1 == 1 ? C.text : C.dim);
            }
          }
          for (final (q, p) in g.indexed) {
            s.text(_term(p), Offset(322, 66 + 20.0 * q), c: col[q % 8], bold: true);
          }
          if (g.isEmpty) s.text('F = 0', const Offset(322, 66));
          vals(s, ['m', 'k', 'l']);
        },
      ),
    ],
  ),
  en(
    'gt.venn',
    Cat.gates,
    Level.school,
    'Диаграми на Вен|Venn diagrams',
    'Всеки кръг е множество. Оцветената част са точките, за които логическата функция е 1.|Each circle is a set. The coloured part holds the points where the logic function is 1.',
    'Правоъгълникът е универсалното множество; НЕ означава всичко в него извън кръга.|The rectangle is the universal set; NOT means everything in it outside the circle.',
    limits: 'Площите нямат числено значение. Показани са до три множества.|Areas have no numerical meaning. Up to three sets are shown.',
    src: 'mano',
    formula: r'A ∩ B ⇔ A B,  A ∪ B ⇔ A + B',
    tags: 'множества сечение обединение разлика допълнение Venn',
    demos: [
      sc(
        '''
        k|операция (0–7)|operation (0–7)||0|0|7|int
        A|точката е в A|the point is in A||1|0|1|int
        B|точката е в B|the point is in B||1|0|1|int
        C|точката е в C|the point is in C||0|0|1|int''',
        '''
        F|стойност на функцията|function value||=
        n|оцветени области от 8|coloured regions of 8||=''',
        fn: {
          'F': (v) => _venn(v['k'].round(), v['A'] > .5, v['B'] > .5, v['C'] > .5) ? 1 : 0,
          'n': (v) => [for (var i = 0; i < 8; i++) _venn(v['k'].round(), i & 1 > 0, i & 2 > 0, i & 4 > 0) ? 1.0 : 0.0].reduce((a, b) => a + b),
        },
        draw: (s) {
          const r = 58.0, c = [Offset(172, 128), Offset(236, 128), Offset(204, 182)], box = Rect.fromLTRB(84, 56, 324, 254);
          final k = s['k'].round();
          s.rect(box, C.line);
          for (var x = box.left + 4; x < box.right; x += 5) {
            for (var y = box.top + 4; y < box.bottom; y += 5) {
              final p = Offset(x, y), i = [for (final q in c) (p - q).distance < r];
              if (_venn(k, i[0], i[1], i[2])) s.circle(p, 1.9, C.teal.withValues(alpha: .75), fill: true);
            }
          }
          for (final (i, n) in const ['A', 'B', 'C'].indexed) {
            s.circle(c[i], r, [C.orange, C.blue, C.violet][i], w: 2.4);
            s.mid(n, const [Offset(124, 84), Offset(284, 84), Offset(204, 246)][i], c: [C.orange, C.blue, C.violet][i], bold: true, size: 14);
          }
          // Представител на избраната област.
          final want = [s['A'] > .5, s['B'] > .5, s['C'] > .5];
          const at = [
            Offset(306, 240),
            Offset(142, 114),
            Offset(266, 114),
            Offset(204, 104),
            Offset(204, 214),
            Offset(170, 164),
            Offset(238, 164),
            Offset(204, 146),
          ];
          final p = at[(want[0] ? 1 : 0) + (want[1] ? 2 : 0) + (want[2] ? 4 : 0)];
          s.glow(p, 14, C.yellow);
          s.circle(p, 5, C.yellow, fill: true);
          s.mid('F = ${_ops[k]}', const Offset(204, 30), bold: true, size: 13);
          s.text(s.val('F'), const Offset(336, 120), c: C.yellow);
          s.text(s.val('n'), const Offset(336, 140), c: C.dim);
        },
      ),
    ],
  ),
  en(
    'gt.sop',
    Cat.gates,
    Level.university,
    'Сума от произведения и произведение от суми|Sum of products and product of sums',
    'Една и съща функция може да се запише по единиците в таблицата или по нулите. Двете схеми дават еднакъв изход.|The same function can be written from the ones in its table or from the zeros. Both circuits give the same output.',
    'Първата форма събира минтерми, втората умножава макстерми.|The first form sums minterms, the second multiplies maxterms.',
    limits: 'Безразлични комбинации се ползват само ако изрично са разрешени.|Don’t-care combinations are used only when explicitly allowed.',
    src: 'mano',
    formula: r'A B + \bar{A} C = (A + C) (\bar{A} + B)',
    tags: 'SOP POS минтерм макстерм дизюнктивна конюнктивна нормална форма',
    demos: [
      _logic(
        'Двете форми|Both forms',
        () => LogicCircuit(
          ['A', 'B', 'C'],
          [
            _g('0', GateKind.not, 'A', 'nA', .9, 1.4),
            _g('1', GateKind.and, 'A B', 'p', 1.9, 0),
            _g('2', GateKind.and, 'nA C', 'q', 1.9, 1.2),
            _g('3', GateKind.or, 'p q', 'SOP', 2.9, .6),
            _g('4', GateKind.or, 'A C', 'r', 1.9, 2.6),
            _g('5', GateKind.or, 'nA B', 's', 1.9, 3.8),
            _g('6', GateKind.and, 'r s', 'POS', 2.9, 3.2),
          ],
          ['SOP', 'POS'],
        ),
        'C=1; B=1; A=1; C=0; B=0; C=1; A=0',
        (c) => [
          law(
            'Сума от минтерми',
            'Sum of minterms',
            r'F = \bar{A} \bar{B} C + \bar{A} B C + A B \bar{C} + A B C',
            'По едно произведение за всяка единица: 1, 3, 6, 7.',
            'One product per one in the table: 1, 3, 6, 7.',
          ),
          law('След опростяване', 'After simplification', r'F = A B + \bar{A} C'),
          law(
            'Произведение от макстерми',
            'Product of maxterms',
            r'F = (A + B + C) (A + \bar{B} + C) (\bar{A} + B + C) (\bar{A} + B + \bar{C})',
            'По една сума за всяка нула: 0, 2, 4, 5.',
            'One sum per zero in the table: 0, 2, 4, 5.',
          ),
          law('След опростяване', 'After simplification', r'F = (A + C) (\bar{A} + B)'),
        ],
        clocked: false,
        table: true,
      ),
    ],
  ),
  en(
    'gt.ttl',
    Cat.gates,
    Level.advanced,
    'Вътрешна схема на TTL елемент|Inside a TTL gate',
    'Входният транзистор има два емитера. Когато и двата входа са 1, долният изходен транзистор се отпушва и изходът става 0.|The input transistor has two emitters. When both inputs are 1, the lower output transistor turns on and the output becomes 0.',
    'Класически И-НЕ от серия 74 с двутактен изход и захранване 5 V.|Classic 74-series NAND with a totem-pole output and a 5 V supply.',
    limits: 'Двата емитера са показани като два транзистора с обща база и колектор. Другите TTL серии имат различна схема.|The two emitters are drawn as two transistors sharing base and collector. Other TTL series use a different circuit.',
    src: 'sedra aoe',
    formula: r'Y = \bar{A B}',
    tags: 'TTL 7400 многоемитерен транзистор totem pole',
    demos: [
      _cell(
        'И-НЕ от серия 74|74-series NAND',
        '''
      R1 resistor 11,3,1 v q ; R=4000
      Q1 npn 11,9 m q a ; β=20
      Q2 npn 11,15 m q b ; β=20
      Q3 npn 18,11 k m e ; β=50
      R2 resistor 19,3,1 v k ; R=1600
      R3 resistor 19,18,1 e 0 ; R=1000
      R4 resistor 26,2,1 v t ; R=130
      Q4 npn 25,7 t k d ; β=50
      D1 diode 26,12,1 d y
      Q5 npn 25,17 y e 0 ; β=50
      C1 capacitor 31,16,1 y 0 ; C=1e-10
      RL resistor 35,16,1 y 0 ; R=4700
      U vdc 40,12,1 v 0 ; U=5''',
        (a, b) => !(a && b),
        r'Y = \bar{A B}',
        lo: .5,
        knobs: const ['RL.R', 'U.U'],
      ),
    ],
  ),
  en(
    'gt.cmosnand',
    Cat.gates,
    Level.university,
    'Вътрешна схема на CMOS И-НЕ|Inside a CMOS NAND',
    'Два p-канални транзистора са паралелно към плюса, два n-канални – последователно към маса. В покой няма път между плюса и масата.|Two p-channel transistors are in parallel to the supply, two n-channel ones in series to ground. At rest there is no path between supply and ground.',
    'Праговото напрежение е по-малко от половината захранване.|The threshold voltage is below half the supply.',
    limits: 'Паразитните капацитети не се моделират, затова преходите са мигновени.|Parasitic capacitances are not modelled, so transitions are immediate.',
    src: 'sedra',
    formula: r'Y = \bar{A B}',
    tags: 'CMOS NAND pMOS nMOS комплементарна двойка',
    demos: [
      _cell(
        'И-НЕ с четири транзистора|Four-transistor NAND',
        '''
      VT1 pmos 13,3 y a v ; Ut=1 K=0.02
      VT2 pmos 21,3 y b v ; Ut=1 K=0.02
      VT3 nmos 17,10 y a x ; Ut=1 K=0.02
      VT4 nmos 17,17 x b 0 ; Ut=1 K=0.02
      C1 capacitor 26,14,1 y 0 ; C=1e-10
      RL resistor 30,14,1 y 0 ; R=100000
      U vdc 35,11,1 v 0 ; U=5''',
        (a, b) => !(a && b),
        r'Y = \bar{A B}',
        hi: 4.5,
        lo: .5,
        knobs: const ['RL.R', 'U.U'],
      ),
    ],
  ),
  en(
    'gt.xortrans',
    Cat.gates,
    Level.advanced,
    'Изключващо ИЛИ с транзистори|XOR from transistors',
    'Дванадесет транзистора: два инвертора правят обратните сигнали, а осем избират дали изходът е към плюса или към масата.|Twelve transistors: two inverters make the complements and eight select whether the output goes to the supply or to ground.',
    'Избрана е пълна статична CMOS схема; изходът достига двете захранвания.|A full static CMOS circuit is chosen; the output reaches both supplies.',
    limits: 'Кондензаторите заместват паразитните капацитети, но са увеличени. Има и други реализации, например с проходни ключове; те не дават винаги пълни нива.|The capacitors stand for the parasitic ones but are enlarged. Other versions exist, such as pass-transistor ones; they do not always give full levels.',
    src: 'sedra',
    formula: r'Y = A \bar{B} + \bar{A} B',
    tags: 'XOR CMOS 12T сума по модул 2',
    demos: [
      _cell(
        'Статична CMOS схема|Static CMOS circuit',
        '''
      VT1 pmos 11,3 na a v ; Ut=1 K=0.0005
      VT2 nmos 11,12 na a 0 ; Ut=1 K=0.0005
      VT3 pmos 20,3 nb b v ; Ut=1 K=0.0005
      VT4 nmos 20,12 nb b 0 ; Ut=1 K=0.0005
      VT5 pmos 30,1 p na v ; Ut=1 K=0.0005
      VT6 pmos 30,7 y b p ; Ut=1 K=0.0005
      VT7 pmos 41,1 q a v ; Ut=1 K=0.0005
      VT8 pmos 41,7 y nb q ; Ut=1 K=0.0005
      VT9 nmos 30,14 y a r ; Ut=1 K=0.0005
      VT10 nmos 30,20 r b 0 ; Ut=1 K=0.0005
      VT11 nmos 41,14 y na s ; Ut=1 K=0.0005
      VT12 nmos 41,20 s nb 0 ; Ut=1 K=0.0005
      C4 capacitor 35,5,1 p 0 ; C=1e-9
      C5 capacitor 46,5,1 q 0 ; C=1e-9
      C2 capacitor 15,17,1 na 0 ; C=1e-9
      C3 capacitor 24,17,1 nb 0 ; C=1e-9
      C1 capacitor 49,16,1 y 0 ; C=1e-9
      RL resistor 54,16,1 y 0 ; R=100000
      U vdc 59,12,1 v 0 ; U=5''',
        (a, b) => a != b,
        r'Y = A ⊕ B',
        rails: const {'0': 27, 'v': -4},
        hi: 4.5,
        lo: .5,
        knobs: const ['RL.R'],
      ),
    ],
  ),
  en(
    'gt.wiredand',
    Cat.gates,
    Level.school,
    'Отворен колектор и жично И|Open collector and wired AND',
    'Изходите само дърпат към маса и могат да се свържат в една линия. Линията е 1 само ако всички са отпуснати.|The outputs only pull to ground and may share one line. The line is 1 only if all of them are released.',
    'Положителна логика и издърпващ резистор към плюса.|Positive logic and a pull-up resistor to the supply.',
    limits: 'Обикновени двутактни изходи не бива да се свързват така – получава се късо съединение.|Ordinary push-pull outputs must not be joined like this – they would short-circuit.',
    src: 'aoe',
    formula: r'Y = \bar{A} · \bar{B}',
    tags: 'open collector open drain I2C шина прекъсване издърпващ резистор pull-up',
    demos: [
      _cell(
        'Две схеми на една линия|Two devices on one line',
        '''
      R1 resistor 11,12 a p ; R=10000
      VT1 npn 16,11 y p 0 ; β=200
      R2 resistor 11,18 b q ; R=10000
      VT2 npn 23,14 y q 0 ; β=200
      R3 resistor 20,2,1 v y ; R=4700
      C1 capacitor 30,14,1 y 0 ; C=1e-10
      RL resistor 34,14,1 y 0 ; R=1000000
      U vdc 39,11,1 v 0 ; U=5''',
        (a, b) => !a && !b,
        r'Y = \bar{A} · \bar{B}',
        knobs: const ['R3.R', 'RL.R'],
      ),
    ],
  ),
  en(
    'gt.noisemargin',
    Cat.gates,
    Level.school,
    'Логически нива и запас от шум|Logic levels and noise margin',
    'Изходът дава по-добри нива, отколкото входът изисква. Разликата е шумът, който още не променя бита.|The output gives better levels than the input requires. The difference is the noise that does not yet change the bit.',
    'Начални стойности: серия 74HC при 4,5 V и много малък товар. Други серии имат други нива.|Defaults: 74HC series at 4.5 V with a very light load. Other families have other levels.',
    limits: 'Между двата прага нивото е неопределено. При товар и друго захранване се ползват данните от паспорта.|Between the two thresholds the level is undefined. For a load or another supply use the data sheet.',
    src: 'aoe mano',
    formula: r'N_H = U_{OH} - U_{IH},  N_L = U_{IL} - U_{OL}',
    tags: 'VOH VIH VIL VOL noise margin праг съвместимост TTL CMOS',
    demos: [
      sc(
        r'''
        U_{OH}|най-ниска 1 на изхода|lowest output 1|V|4.4|2|5
        U_{IH}|праг за 1 на входа|input threshold for 1|V|3.15|1.5|4.5
        U_{IL}|праг за 0 на входа|input threshold for 0|V|1.35|0.5|1.5
        U_{OL}|най-висока 0 на изхода|highest output 0|V|0.1|0|0.8
        n|шум по линията|noise on the line|V|0.6|0|3''',
        r'''
        N_H|запас при 1|margin at 1|V|U_{OH} - U_{IH}
        N_L|запас при 0|margin at 0|V|U_{IL} - U_{OL}
        k|най-голям допустим шум|largest allowed noise|V|=''',
        fn: {'k': (v) => min(v['N_H'], v['N_L'])},
        draw: (s) {
          double y(double u) => 250 - 38 * u;
          for (final (x, hi, lo, t) in [(60.0, s['U_OH'], s['U_OL'], tr('изход', 'output')), (150.0, s['U_IH'], s['U_IL'], tr('вход', 'input'))]) {
            s.rect(Rect.fromLTRB(x, y(5), x + 60, y(hi)), C.green.withValues(alpha: .35), fill: true);
            s.rect(Rect.fromLTRB(x, y(lo), x + 60, y(0)), C.blue.withValues(alpha: .35), fill: true);
            s.rect(Rect.fromLTRB(x, y(5), x + 60, y(0)), C.line);
            s.mid(t, Offset(x + 30, 266), c: C.dim);
          }
          s.dim(Offset(135, y(s['U_OH'])), Offset(135, y(s['U_IH'])), 'N_H');
          s.dim(Offset(135, y(s['U_IL'])), Offset(135, y(s['U_OL'])), 'N_L');
          final ok = s['n'] <= s['k'];
          s.poly([
            for (var i = 0; i <= 150; i++)
              Offset(232 + i.toDouble(), y((((i / 30 + s.t * .3) % 2) < 1 ? s['U_OH'] : s['U_OL']) + s['n'] * sin(i * 1.7 + s.t * 5))),
          ], ok ? C.yellow : C.red);
          s.line(Offset(232, y(s['U_IH'])), Offset(382, y(s['U_IH'])), C.green, 1.2, true);
          s.line(Offset(232, y(s['U_IL'])), Offset(382, y(s['U_IL'])), C.blue, 1.2, true);
          s.text(
            ok ? tr('битовете се четат вярно', 'bits are read correctly') : tr('възможна е грешка', 'an error is possible'),
            const Offset(390, 14),
            align: 1,
            c: ok ? C.green : C.red,
            bold: true,
          );
          vals(s, ['N_H', 'N_L']);
        },
      ),
    ],
  ),
  en(
    'sq.gatedrs',
    Cat.sequential,
    Level.school,
    'RS защелка с разрешение|Gated RS latch',
    'S и R действат само докато E = 1. При E = 0 битът се пази.|S and R act only while E = 1. With E = 0 the bit is kept.',
    _gateCond,
    limits: 'S = R = 1 при E = 1 е забранено: двата изхода стават 0, а после състоянието е неопределено.|S = R = 1 with E = 1 is not allowed: both outputs become 0 and the next state is undefined.',
    src: 'mano',
    formula: r'Q_{n+1} = E S + \bar{E R} Q_n',
    tags: 'gated latch enable разрешаващ вход',
    demos: [
      _logic(
        'С елементи И и ИЛИ-НЕ|With AND and NOR gates',
        () => LogicCircuit(
          ['R', 'E', 'S'],
          [
            _g('1', GateKind.and, 'R E', 'r', 1.1, 0),
            _g('2', GateKind.and, 'E S', 's', 1.1, 2),
            _g('3', GateKind.nor, 'r ¬Q', 'Q', 2.3, 0),
            _g('4', GateKind.nor, 'Q s', '¬Q', 2.3, 2),
          ],
          ['Q', '¬Q'],
          initial: const {'¬Q': true},
        ),
        'S=1; E=1; S=0; E=0; R=1; E=1; R=0; E=0',
        (c) => [
          law('При E = 1', 'With E = 1', r'S = 1 ⇒ Q = 1,  R = 1 ⇒ Q = 0'),
          law('При E = 0', 'With E = 0', r'Q_{n+1} = Q_n', 'Входовете не влияят.', 'The inputs have no effect.'),
          if (c['E'] && c['R'] && c['S']) law('Забранена комбинация', 'Forbidden combination', r'Q = \bar{Q} = 0'),
        ],
      ),
    ],
  ),
  en(
    'sq.modn',
    Cat.sequential,
    Level.university,
    'Брояч с произволен модул|Modulo-N counter',
    'Броячът се връща на нула след N такта. Синхронният сменя всички битове заедно, а асинхронният за миг показва и N.|The counter returns to zero after N clocks. The synchronous one changes all bits together; the asynchronous one briefly shows N.',
    'Показан е модул 6. Неизползваните състояния на синхронния брояч също водят към цикъла.|Modulo 6 is shown. Unused states of the synchronous counter also lead back into the cycle.',
    limits: 'Краткият импулс при нулиране може да подведе следваща схема.|The short pulse at reset can mislead the next circuit.',
    src: 'mano',
    formula: r'f_o = \frac{f}{N}',
    tags: 'делител на честота mod-N нулиране glitch',
    demos: [
      _logic(
        'Синхронен брояч до 6|Synchronous modulo-6 counter',
        () => LogicCircuit(
          ['C'],
          [
            _dff('0', 'n0', 'C', 'Q0', 1.1, 0, nq: 'n0'),
            _g('x', GateKind.xor, 'Q0 Q1', 'x', 2.1, 1.9),
            _g('y', GateKind.and, 'x n2', 'd1', 3.0, 1.9),
            _dff('1', 'd1', 'C', 'Q1', 4.0, 1.9),
            _g('a', GateKind.and, 'Q0 Q1', 'a', 2.1, 3.8),
            _g('b', GateKind.and, 'n0 Q2', 'b', 2.1, 5.2),
            _g('o', GateKind.or, 'a b', 'd2', 3.0, 4.5),
            _dff('2', 'd2', 'C', 'Q2', 4.0, 4.4, nq: 'n2'),
          ],
          ['Q0', 'Q1', 'Q2'],
        ),
        'C^8',
        (c) => [
          law('Младши бит', 'Lowest bit', r'D_0 = \bar{Q_0}'),
          law('Среден бит', 'Middle bit', r'D_1 = \bar{Q_2} (Q_1 ⊕ Q_0)'),
          law('Старши бит', 'Highest bit', r'D_2 = Q_1 Q_0 + Q_2 \bar{Q_0}'),
          law('Състояние', 'State', r'N = 6', 'Сега: ${c.number(['Q0', 'Q1', 'Q2'])}', 'Now: ${c.number(['Q0', 'Q1', 'Q2'])}'),
        ],
      ),
      _logic(
        'Асинхронен брояч с нулиране|Asynchronous counter with reset',
        () => LogicCircuit(
          ['C'],
          [
            _dff('0', 'n0', 'C', 'Q0', 1.1, 0, nq: 'n0', reset: 'R', fall: true),
            _dff('1', 'n1', 'Q0', 'Q1', 2.3, 0, nq: 'n1', reset: 'R', fall: true),
            _dff('2', 'n2', 'Q1', 'Q2', 3.5, 0, nq: 'n2', reset: 'R', fall: true),
            _g('r', GateKind.and, 'Q1 Q2', 'R', 4.6, 2.4),
          ],
          ['Q0', 'Q1', 'Q2', 'R'],
        ),
        'C^8',
        (c) => [
          law(
            'Разпознаване на 6',
            'Decoding 6',
            r'R = Q_2 Q_1',
            'Състоянието 6 трае само колкото закъснението на елементите. На времедиаграмата R е кратък импулс.',
            'State 6 lasts only as long as the gate delays. In the timing diagram R is a short pulse.',
          ),
          law('Състояние', 'State', r'N = 6', 'Сега: ${c.number(['Q0', 'Q1', 'Q2'])}', 'Now: ${c.number(['Q0', 'Q1', 'Q2'])}'),
        ],
      ),
      sc(
        '''
        N|модул|modulus||10|2|64|int
        f|честота на такта|clock frequency|kHz|100|1|10000|log''',
        r'''
        k|нужни тригери|flip-flops needed||=
        z|неизползвани състояния|unused states||2^k - N
        f_o|честота на изхода|output frequency|Hz|\frac{f}{N}''',
        fn: {'k': (v) => (v['N'].round() - 1).bitLength * 1.0},
        title: 'Избор на модул|Choosing the modulus',
        draw: (s) {
          final n = s['N'].round();
          timeline(
            s,
            [
              (tr('такт', 'clock'), C.orange, (t) => t * n % 1 < .5 ? 1 : 0),
              (tr('състояние', 'state'), C.teal, (t) => (t * n % n).floor() / (n - 1)),
              (tr('старши бит', 'top bit'), C.blue, (t) => (t * n % n).floor() >> (s['k'].round() - 1) & 1 == 1 ? 1 : 0),
            ],
            2,
            unit: 'T',
          );
          vals(s, ['k', 'z', 'f_o']);
        },
      ),
    ],
  ),
  en(
    'sq.ring',
    Cat.sequential,
    Level.university,
    'Пръстенов брояч|Ring counter',
    'Една единица обикаля по веригата от тригери. Изходите не се нуждаят от дешифратор.|A single one travels round the chain of flip-flops. The outputs need no decoder.',
    'Първо P записва само една единица; без нея броячът остава на нула.|P first writes exactly one 1; without it the counter stays at zero.',
    limits: 'Не е брояч на Джонсън: там се връща обърнатият изход и състоянията са два пъти повече.|This is not a Johnson counter: there the inverted output is fed back and the states double.',
    src: 'mano',
    formula: r'D_0 = Q_3,  D_{i+1} = Q_i',
    tags: 'one-hot пръстен бягаща светлина',
    demos: [
      _logic(
        'Четири тригера в кръг|Four flip-flops in a loop',
        () => LogicCircuit(
          ['P', 'C'],
          [
            _dff('0', 'Q3', 'C', 'Q0', 1.1, 0, set: 'P'),
            _dff('1', 'Q0', 'C', 'Q1', 2.2, 0, reset: 'P'),
            _dff('2', 'Q1', 'C', 'Q2', 3.3, 0, reset: 'P'),
            _dff('3', 'Q2', 'C', 'Q3', 4.4, 0, reset: 'P'),
          ],
          ['Q0', 'Q1', 'Q2', 'Q3'],
        ),
        'P=1; P=0; C^6',
        (c) {
          final n = ['Q0', 'Q1', 'Q2', 'Q3'].where((q) => c[q]).length;
          return [
            law('Преместване', 'Shift', r'D_{i+1} = Q_i,  D_0 = Q_3'),
            law(
              'Състояния',
              'States',
              r'N = 4',
              'Четири тригера дават само 4 от 16-те възможни състояния.',
              'Four flip-flops give only 4 of the 16 possible states.',
            ),
            law(
              'Проверка',
              'Check',
              null,
              n == 1 ? 'Точно един изход е 1.' : 'Броячът не е зададен начално – натиснете P.',
              n == 1 ? 'Exactly one output is 1.' : 'The counter is not initialised – press P.',
            ),
          ];
        },
      ),
    ],
  ),
  en(
    'sq.fsm',
    Cat.sequential,
    Level.university,
    'Краен автомат|Finite-state machine',
    'Помни в кое състояние е и на всеки такт преминава в следващо според входа. Този разпознава поредицата 101.|It remembers its state and on every clock moves to the next one according to the input. This one recognises the sequence 101.',
    'Автомат на Мур: изходът зависи само от състоянието. Началото е 00.|A Moore machine: the output depends only on the state. It starts at 00.',
    limits: 'При автомат на Мили изходът зависи и от текущия вход и се появява един такт по-рано.|In a Mealy machine the output also depends on the present input and appears one clock earlier.',
    src: 'mano',
    formula: r'S_{n+1} = δ(S_n, X),  Y = λ(S_n)',
    tags: 'FSM Moore Mealy Мур Мили разпознаване на поредица състояния',
    demos: [
      _logic(
        'Разпознаване на 101|Detecting 101',
        () => LogicCircuit(
          ['X', 'C', 'R'],
          [
            _g('n', GateKind.not, 'X', 'nX', .9, 1.4),
            _g('a', GateKind.and, 'nX S0', 'a', 1.9, .6),
            _g('b', GateKind.and, 'X S1 nS0', 'b', 1.9, 1.9),
            _g('o', GateKind.or, 'a b', 'd1', 2.8, 1.2),
            _dff('1', 'd1', 'C', 'S1', 3.8, .6, reset: 'R'),
            _dff('0', 'X', 'C', 'S0', 2.4, 4.0, nq: 'nS0', reset: 'R'),
            _g('y', GateKind.and, 'S1 S0', 'Y', 5.0, 2.4),
          ],
          ['S1', 'S0', 'Y'],
        ),
        'X=1 C^; X=0 C^; X=1 C^; X=0 C^; X=1 C^; X=1 C^; X=0 C^; X=0 C^; R=1; R=0',
        (c) => [
          law('Следващо състояние', 'Next state', r'D_1 = \bar{X} S_0 + X S_1 \bar{S_0},  D_0 = X'),
          law('Изход', 'Output', r'Y = S_1 S_0'),
          law(
            'Всички преходи',
            'All transitions',
            null,
            '00: 0→00, 1→01. 01: 0→10, 1→01. 10: 0→00, 1→11. 11: 0→10, 1→01.',
            '00: 0→00, 1→01. 01: 0→10, 1→01. 10: 0→00, 1→11. 11: 0→10, 1→01.',
          ),
          law(
            'Запомнено',
            'Remembered',
            null,
            const ['нищо полезно', 'последно 1', 'последно 10', 'намерено 101'][c.number(['S0', 'S1'])],
            const ['nothing useful', 'last 1', 'last 10', 'found 101'][c.number(['S0', 'S1'])],
          ),
        ],
      ),
    ],
  ),
  en(
    'an.flashadc',
    Cat.analog,
    Level.university,
    'АЦП с паралелно преобразуване|Flash ADC',
    'Много компаратори сравняват входа едновременно с различни прагове. Това е най-бързият начин, но всеки бит удвоява компараторите.|Many comparators compare the input with different thresholds at once. It is the fastest way, but every bit doubles the comparators.',
    'Идеални еднакви резистори и прагове през една стъпка.|Ideal equal resistors with thresholds one step apart.',
    limits: 'Отместването на компараторите и метастабилността не се моделират.|Comparator offset and metastability are not modelled.',
    src: 'aoe',
    formula: r'M = 2^N - 1',
    tags: 'flash ADC термометърен код компаратори приоритетен шифратор',
    demos: [
      sc(
        '''
        U|вход|input|V|1.7|0|4
        U_r|опорно напрежение|reference voltage|V|4|4|10
        N|битове|bits||3|2|8|int''',
        r'''
        M|компаратори|comparators||2^N - 1
        q|стъпка|step|V|\frac{U_r}{2^N}
        n|код|code||=''',
        fn: {'n': (v) => min(v['M'], (v['U'] / v['q'] + 1e-9).floorToDouble())},
        draw: (s) {
          final m = s['M'].round(), n = s['n'].round();
          double y(double u) => 256 - 200 * u / s['U_r'];
          s.line(const Offset(120, 56), const Offset(120, 256), C.dim, 3);
          s.text('U_r', const Offset(112, 48), align: 1, c: C.dim);
          for (var i = 1; i <= m; i++) {
            final h = y(i * s['q']), on = i <= n, z = min(9.0, 80 / m);
            s.line(Offset(120, h), Offset(170, h), on ? C.green : C.line, m > 40 ? .7 : 1.4);
            if (m < 40) s.poly([Offset(170, h - z), Offset(170, h + z), Offset(170 + 1.8 * z, h)], on ? C.green : C.dim, close: true);
            s.line(Offset(170 + 1.8 * z, h), Offset(250, h), on ? C.green : C.line, m > 40 ? .7 : 1.4);
            if (m < 16) s.text(on ? '1' : '0', Offset(256, h - 7), c: on ? C.green : C.dim);
          }
          s.arrow(Offset(60, y(s['U'])), Offset(116, y(s['U'])), C.yellow);
          s.text('U', Offset(52, y(s['U']) - 8), align: 1, c: C.yellow);
          s.rect(const Rect.fromLTWH(284, 116, 92, 60), C.blue, round: 6);
          s.mid(n.toRadixString(2).padLeft(s['N'].round(), '0'), const Offset(330, 138), bold: true, size: 15, c: C.teal);
          s.mid(tr('шифратор', 'encoder'), const Offset(330, 160), c: C.dim);
          vals(s, ['M', 'n']);
        },
      ),
    ],
  ),
  en(
    'an.rampadc',
    Cat.analog,
    Level.university,
    'АЦП с цифров наклон|Digital-ramp ADC',
    'Броячът вдига стъпаловидно напрежение, докато то достигне входа. Числото в брояча е отговорът.|A counter raises a staircase voltage until it reaches the input. The number in the counter is the answer.',
    'Преобразуването започва от нула; по-голям вход иска повече време.|Conversion starts at zero; a larger input takes longer.',
    limits: 'Закъсненията на ЦАП и компаратора не се моделират. Кодът се закръглява нагоре.|DAC and comparator delays are not modelled. The code is rounded up.',
    src: 'aoe',
    formula: r't = \frac{n}{f}',
    tags: 'counter ramp ADC стъпаловиден брояч',
    demos: [
      sc(
        '''
        U|вход|input|V|2.8|0|5
        U_r|опорно напрежение|reference voltage|V|5|5|10
        N|битове|bits||4|3|12|int
        f|честота на такта|clock frequency|kHz|100|1|10000|log''',
        r'''
        q|стъпка|step|V|\frac{U_r}{2^N}
        n|код|code||=
        t|време за преобразуване|conversion time|s|\frac{n}{f}
        t_m|най-дълго време|longest time|s|\frac{2^N - 1}{f}''',
        fn: {'n': (v) => min(pow(2, v['N']) - 1.0, (v['U'] / v['q'] - 1e-9).ceilToDouble())},
        draw: (s) {
          final n = max(1.0, s['n']), u = s['U'] / s['U_r'];
          timeline(
            s,
            [
              (tr('ЦАП', 'DAC'), C.teal, (x) => min(s['n'], (x * n * 1.3).floorToDouble()) * s['q'] / s['U_r']),
              (tr('вход', 'input'), C.yellow, (_) => u),
              (tr('брои', 'counting'), C.green, (x) => (x * n * 1.3).floor() < s['n'] ? 1 : 0),
            ],
            1,
            unit: tr('от цикъла', 'of the cycle'),
          );
          vals(s, ['n', 't', 't_m']);
        },
      ),
    ],
  ),
  en(
    'an.trackadc',
    Cat.analog,
    Level.university,
    'Следящ АЦП|Tracking ADC',
    'Реверсивен брояч следи входа и на всеки такт се мести с една стъпка. Бавен сигнал се следва почти веднага, а бързият се изпуска.|An up/down counter follows the input and moves one step per clock. A slow signal is tracked almost at once; a fast one is lost.',
    'Синусоидален вход в средата на обхвата.|A sine input at mid-range.',
    limits: 'В покой кодът трепти с една стъпка.|At rest the code flickers by one step.',
    src: 'aoe',
    formula: r'S = q f_C,  f_m = \frac{S}{2 π A}',
    tags: 'tracking ADC up/down counter скорост на нарастване',
    demos: [
      sc(
        '''
        A|амплитуда|amplitude|V|1.5|0.1|2.5
        f|честота на сигнала|signal frequency|Hz|100|10|10000|log
        N|битове|bits||6|4|12|int
        f_C|честота на такта|clock frequency|kHz|50|1|10000|log''',
        r'''
        q|стъпка при обхват 5 V|step for a 5 V range|V|\frac{5}{2^N}
        S|най-голяма скорост|largest slope|V/s|q f_C
        f_m|най-висока следена честота|highest tracked frequency|Hz|\frac{S}{2 π A}''',
        draw: (s) {
          final T = 1 / s['f'], k = (2.5 * T * s['f_C']).clamp(1, 60000).round(), step = max(1, k ~/ 560), pts = <double>[];
          var code = (pow(2, s['N']) / 2).toDouble();
          double u(int i) => 2.5 + s['A'] * sin(2 * pi * i / s['f_C'] / T);
          for (var i = 0; i < k; i++) {
            code = (code + (u(i) > code * s['q'] ? 1 : -1)).clamp(0.0, pow(2, s['N']) - 1.0);
            if (i % step == 0) pts.add(code * s['q']);
          }
          final g = s.plot(const Rect.fromLTWH(56, 70, 320, 180), 0, 2.5, 0, 5, x: 't / T', y: 'U, V');
          g.fn((x) => 2.5 + s['A'] * sin(2 * pi * x), C.yellow);
          s.poly(
            [
              for (var i = 0; i < pts.length; i++) ...[g.at(2.5 * i / pts.length, pts[i]), g.at(2.5 * (i + 1) / pts.length, pts[i])],
            ],
            C.teal,
            w: 2,
          );
          final ok = s['f'] <= s['f_m'];
          s.text(
            ok ? tr('следи сигнала', 'tracks the signal') : tr('изостава', 'falls behind'),
            const Offset(390, 14),
            align: 1,
            c: ok ? C.green : C.red,
            bold: true,
          );
          vals(s, ['S', 'f_m']);
        },
      ),
    ],
  ),
  en(
    'an.dualslope',
    Cat.analog,
    Level.university,
    'Интегриращ АЦП|Integrating ADC',
    'Входът зарежда интегратора за точно време, после опорното напрежение го разрежда. Времето за разреждане е мярката.|The input charges the integrator for an exact time, then the reference discharges it. The discharge time is the measure.',
    'Двоен наклон: R и C са еднакви за двата етапа и се съкращават.|Dual slope: R and C are the same in both phases and cancel out.',
    limits: 'Смущение от мрежата се потиска напълно само ако времето за интегриране е цял брой периоди.|Mains hum is fully rejected only if the integration time is a whole number of periods.',
    src: 'aoe',
    formula: r't_2 = T_1 \frac{U}{U_r}',
    tags: 'dual slope мултицет двоен наклон 50 Hz потискане',
    demos: [
      sc(
        r'''
        U|измервано напрежение|measured voltage|V|1.2|0|2
        U_r|опорно напрежение|reference voltage|V|2|0.5|5
        T_1|време за интегриране|integration time|ms|20|1|200
        f_n|честота на смущението|interference frequency|Hz|50|10|1000|log
        f|честота на такта|clock frequency|kHz|100|10|10000|log''',
        r'''
        t_2|време за разреждане|discharge time|s|T_1 \frac{U}{U_r}
        n|отчетени тактове|counted clocks||=
        k|остатък от смущението|remaining interference||\frac{¦\sin(π f_n T_1)¦}{π f_n T_1}''',
        fn: {'n': (v) => (v['t_2'] * v['f'] + 1e-6).floorToDouble()},
        draw: (s) {
          final a = s['T_1'], b = s['t_2'], h = max(1.0, s['U'] / s['U_r']), top = s['U'] / s['U_r'] / h;
          timeline(s, [
            (tr('интегратор', 'integrator'), C.teal, (t) => t < a ? top * t / a : max(0, top * (1 - (t - a) / max(1e-12, b)))),
            (tr('вход', 'input'), C.orange, (t) => t < a ? 1 : 0),
            (tr('опорно', 'reference'), C.violet, (t) => t >= a && t < a + b ? 1 : 0),
            (tr('брояч', 'counter'), C.green, (t) => t >= a && t < a + b ? (t - a) / b : (t >= a + b && b > 0 ? 1 : 0)),
          ], (a + b) * 1.15);
          vals(s, ['t_2', 'n', 'k']);
        },
      ),
    ],
  ),
  en(
    'an.deltasigma',
    Cat.analog,
    Level.advanced,
    'Делта-сигма АЦП|Delta-sigma ADC',
    'Бърз еднобитов поток съдържа сигнала в средната си стойност. Цифров филтър го превръща в точно, но по-бавно число.|A fast one-bit stream holds the signal in its mean value. A digital filter turns it into an accurate but slower number.',
    'Модулатор от първи ред с еднобитов квантувател и идеален филтър.|First-order modulator with a one-bit quantiser and an ideal filter.',
    limits: 'Формулата приема квантуването за бял шум; при постоянен вход се появяват повтарящи се тонове.|The formula treats quantisation as white noise; a constant input gives repeating tones.',
    src: 'aoe',
    formula: r'\v{SNR} = 6.02 + 1.76 - 5.17 + 30 \lg \v{OSR}',
    tags: 'ΔΣ sigma-delta свръхдискретизация оформяне на шума децимация',
    demos: [
      sc(
        r'''
        x|вход (дял от обхвата)|input (fraction of range)||0.3|-0.9|0.9
        f_s|честота на модулатора|modulator frequency|kHz|1000|10|20000|log
        B|честотна лента|signal bandwidth|kHz|4|0.01|4|log''',
        r'''
        \v{OSR}|свръхдискретизация|oversampling ratio||\frac{f_s}{2 B}
        \v{SNR}|сигнал/шум|signal-to-noise|dB|6.02 + 1.76 - 5.17 + 30 \lg \v{OSR}
        N|ефективни битове|effective bits||\frac{\v{SNR} - 1.76}{6.02}
        d|дял на единиците|fraction of ones||\frac{1 + x}{2}''',
        draw: (s) {
          final b = _bitstream(s['x'], 560);
          s.text(tr('поток', 'stream'), const Offset(48, 86), align: 1, size: 11, c: C.orange);
          s.poly(
            [
              for (var i = 0; i < 40; i++) ...[Offset(56 + 8.0 * i, b[i] > 0 ? 78 : 104), Offset(64 + 8.0 * i, b[i] > 0 ? 78 : 104)],
            ],
            C.orange,
            w: 2,
          );
          final g = s.plot(const Rect.fromLTWH(56, 132, 320, 118), 1, 560, -1, 1, x: tr('осреднени битове', 'averaged bits'), y: 'x');
          var sum = 0.0;
          s.poly([for (final (i, y) in b.indexed) g.at(i + 1.0, (sum += y) / (i + 1))], C.teal);
          g.hline(s['x'], C.yellow, 'x');
          vals(s, ['SNR', 'N'], at: const Offset(12, 14));
        },
      ),
    ],
  ),
  en(
    'an.weighteddac',
    Cat.analog,
    Level.school,
    'ЦАП с тегловни резистори|Binary-weighted DAC',
    'Всеки бит дава два пъти по-голям ток от предишния. Операционният усилвател ги събира и обръща знака.|Each bit supplies twice the current of the previous one. The op-amp adds them and inverts the sign.',
    'Резисторите са R, 2R, 4R и 8R; битовете дават точно 0 или 5 V.|The resistors are R, 2R, 4R and 8R; the bits give exactly 0 or 5 V.',
    limits: 'При много битове отношенията на резисторите стават трудни за точна изработка; тогава се ползва R–2R.|With many bits the resistor ratios become hard to make accurately; then R–2R is used.',
    src: 'aoe sedra',
    formula: r'U_o = -U_b \frac{R_5}{R} \frac{n}{8}',
    tags: 'weighted resistor DAC сумиращ усилвател',
    demos: [
      dc(
        'Четириразряден ЦАП',
        'Four-bit DAC',
        () => net('''
          U3 vdc 2,8,1 a 0 ; U=5
          U2 vdc 6,11,1 b 0 ; U=0
          U1 vdc 10,14,1 c 0 ; U=5
          U0 vdc 14,17,1 d 0 ; U=0
          R1 resistor 19,2 a m ; R=10000
          R2 resistor 19,5 b m ; R=20000
          R3 resistor 19,8 c m ; R=40000
          R4 resistor 19,11 d m ; R=80000
          R5 resistor 27,2 m o ; R=8000
          DA1 opamp 26,10 0 m o
          RL resistor 33,15,1 o 0 ; R=10000'''),
        knobs: const ['U3.U', 'U2.U', 'U1.U', 'U0.U', 'R5.R'],
        steps: (c) {
          final n = 8 * c.p('U3', 'U') / 5 + 4 * c.p('U2', 'U') / 5 + 2 * c.p('U1', 'U') / 5 + c.p('U0', 'U') / 5, r = c.p('R5', 'R');
          final i =
              c.p('U3', 'U') / c.p('R1', 'R') + c.p('U2', 'U') / c.p('R2', 'R') + c.p('U1', 'U') / c.p('R3', 'R') + c.p('U0', 'U') / c.p('R4', 'R');
          final lim = c.p('DA1', 'Us') - 1.5;
          return [
            say(
              'Число',
              'Number',
              r'n = 8 b_3 + 4 b_2 + 2 b_1 + b_0',
              'n = ${fmt(n, 3)}. Бит 1 е 5 V, бит 0 е 0 V.',
              'n = ${fmt(n, 3)}. Bit 1 is 5 V, bit 0 is 0 V.',
            ),
            say(
              'Сумарен ток',
              'Total current',
              r'I = \frac{U_3}{R} + \frac{U_2}{2 R} + \frac{U_1}{4 R} + \frac{U_0}{8 R}',
              fq(i, 'A', 3),
              fq(i, 'A', 3),
            ),
            if (i * r < lim)
              cmp('Изходно напрежение', 'Output voltage', r'U_o = -I R_5', 'V', -i * r, c.dcAt('RL').u, tol: .002)
            else
              say('Насищане', 'Saturation', null, 'Изходът е ограничен от захранването.', 'The output is limited by the supply.'),
          ];
        },
      ),
    ],
  ),
  en(
    'cb.rom',
    Cat.combinational,
    Level.university,
    'Постоянна памет като таблица|ROM as a look-up table',
    'Адресът избира ред, а на изхода излиза записаната дума. Така всяка логическа функция може да се замени с таблица.|The address selects a row and the stored word appears at the output. So any logic function can be replaced by a table.',
    'Записани са квадратите на числата от 0 до 7.|The squares of the numbers 0 to 7 are stored.',
    limits: 'Времето за достъп не се моделира. При повече думи, отколкото се ползват, останалите адреси трябва да се зададат.|Access time is not modelled. If some addresses are unused, their contents must still be defined.',
    src: 'mano',
    formula: r'D = M[A],  M[A] = A^2',
    tags: 'ROM LUT таблица адрес дума',
    demos: [
      _logic(
        'Таблица на квадратите|Table of squares',
        () => LogicCircuit(
          ['A2', 'A1', 'A0'],
          [
            LGate(
              'm',
              GateKind.block,
              ['A2', 'A1', 'A0'],
              ['D5', 'D4', 'D3', 'D2', 'D1', 'D0'],
              1.4,
              0,
              label: 'ROM 8 × 6',
              fn: (v, _) {
                final a = (v[0] ? 4 : 0) + (v[1] ? 2 : 0) + (v[2] ? 1 : 0);
                return [for (var i = 5; i >= 0; i--) a * a >> i & 1 == 1];
              },
            ),
          ],
          ['D5', 'D4', 'D3', 'D2', 'D1', 'D0'],
        ),
        'A:1; A:2; A:3; A:4; A:5; A:6; A:7; A:0',
        (c) {
          final a = c.number(['A0', 'A1', 'A2']), d = c.number(['D0', 'D1', 'D2', 'D3', 'D4', 'D5']);
          return [
            law('Обем', 'Size', r'2^3 · 6 = 48', '8 думи по 6 бита = 48 бита.', '8 words of 6 bits = 48 bits.'),
            law('Прочетено', 'Read', r'D = M[A]', 'A = $a → D = $d', 'A = $a → D = $d'),
          ];
        },
        clocked: false,
        table: true,
      ),
    ],
  ),
  en(
    'sq.eeprom',
    Cat.sequential,
    Level.university,
    'EEPROM|EEPROM',
    'Помни без захранване: заряд върху изолиран гейт държи бита. Всеки запис леко износва клетката.|It remembers without power: charge on an insulated gate holds the bit. Every write wears the cell slightly.',
    'Запис по страници; времето за запис е едно и също за байт и за цяла страница.|Writing by pages; the write time is the same for one byte and for a full page.',
    limits: 'Размерът на страницата, времето и издръжливостта са по паспорта на конкретния чип.|Page size, write time and endurance come from the data sheet of the actual chip.',
    src: 'aoe',
    formula: r't = \t{⌈}\frac{B}{P}\t{⌉} t_w',
    tags: 'енергонезависима памет страница издръжливост плаващ гейт I2C 24C',
    demos: [
      sc(
        '''
        B|данни за запис|data to write||48|1|256|int
        P|байтове в страница|bytes per page||16|8|128|int
        t_w|време за един запис|time for one write|ms|5|1|10
        n|издръжливост (записи)|endurance (writes)||1000000|10000|4000000|log
        T|време между записите|time between writes|s|60|0.1|100000|log''',
        r'''
        k|нужни страници|pages needed||=
        t|общо време за запис|total write time|s|k t_w
        t_1|ако се пише байт по байт|if written byte by byte|s|B t_w
        L|живот на клетката|cell lifetime|s|n T''',
        fn: {'k': (v) => (v['B'] / v['P'] - 1e-9).ceilToDouble()},
        draw: (s) {
          _floating(s, const Offset(92, 150), (s.t % 4) < 2);
          final k = s['k'].round(), p = (s.t * 2 % (k + 1)).floor();
          for (var i = 0; i < min(k, 32); i++) {
            final r = Rect.fromLTWH(210 + 22.0 * (i % 8), 84 + 22.0 * (i ~/ 8), 18, 18);
            s.rect(r, i <= p ? C.green : C.line, fill: i <= p, round: 3);
          }
          s.text(tr('страници', 'pages'), const Offset(210, 64), c: C.dim);
          vals(s, ['k', 't', 'L'], at: const Offset(210, 190));
        },
      ),
    ],
  ),
  en(
    'sq.flash',
    Cat.sequential,
    Level.university,
    'Флаш памет|Flash memory',
    'Записът може само да сваля битове от 1 към 0. За да станат пак 1, се изтрива цял сектор.|Writing can only take bits from 1 to 0. To make them 1 again a whole sector is erased.',
    'NOR памет със страници по 256 байта; старите данни в сектора се презаписват заедно с новите.|NOR memory with 256-byte pages; old data in the sector are rewritten together with the new data.',
    limits: 'NAND паметта чете и пише по страници и има нужда от корекция на грешки. Времената са по паспорта.|NAND memory reads and writes by pages and needs error correction. Times come from the data sheet.',
    src: 'aoe',
    formula: r't = k t_e + p t_p',
    tags: 'NOR NAND сектор изтриване SSD усилване на записа write amplification',
    demos: [
      sc(
        '''
        D|променени данни|changed data||1024|1|65536|log
        S|байтове в сектор|bytes per sector||4096|1024|65536|log
        t_e|изтриване на сектор|sector erase|ms|45|5|400
        t_p|запис на страница|page write|ms|0.7|0.1|5''',
        r'''
        k|изтрити сектори|erased sectors||=
        p|записани страници|written pages||=
        t|общо време|total time|s|k t_e + p t_p
        a|усилване на записа|write amplification||\frac{k S}{D}''',
        fn: {'k': (v) => (v['D'] / v['S'] - 1e-9).ceilToDouble(), 'p': (v) => (v['k'] * v['S'] / 256 - 1e-9).ceilToDouble()},
        draw: (s) {
          final q = s.t % 6;
          final step = q < 2 ? 0 : (q < 3 ? 1 : 2);
          s.text(
            [
              tr('1. старо съдържание', '1. old contents'),
              tr('2. изтриване: всичко е 1', '2. erase: all ones'),
              tr('3. запис: само 1 → 0', '3. write: only 1 → 0'),
            ][step],
            const Offset(200, 62),
            align: 0,
            bold: true,
            c: C.yellow,
          );
          for (var i = 0; i < 48; i++) {
            final old = rnd(i) > .5, neu = rnd(i, 3) > .5;
            final v = step == 0 ? old : (step == 1 ? true : (i / 48 < (q - 3) / 2 ? neu : true));
            final r = Rect.fromLTWH(80 + 20.0 * (i % 12), 88 + 24.0 * (i ~/ 12), 18, 20);
            s.rect(r, v ? C.green.withValues(alpha: .35) : C.blue.withValues(alpha: .5), fill: true, round: 3);
            s.mid(v ? '1' : '0', r.center, size: 10.5);
          }
          vals(s, ['k', 't', 'a'], at: const Offset(80, 200));
        },
      ),
    ],
  ),
  en(
    'sq.dram',
    Cat.sequential,
    Level.advanced,
    'Динамична памет|DRAM',
    'Един бит е заряд в малък кондензатор. Четенето го изпразва, а утечката го губи, затова клетките се опресняват.|One bit is charge in a tiny capacitor. Reading drains it and leakage loses it, so the cells are refreshed.',
    'Клетка с един транзистор и един кондензатор; линията се зарежда предварително до половината напрежение.|One transistor and one capacitor per cell; the bit line is precharged to half the supply.',
    limits: 'Утечката е приета за експоненциална; в действителност клетките силно се различават.|Leakage is taken as exponential; real cells vary widely.',
    src: 'sedra aoe',
    formula: r'ΔU = (U_C - \frac{U}{2}) \frac{C_S}{C_S + C_B}',
    tags: 'DRAM 1T1C опресняване refresh усилвател на четене sense amplifier',
    demos: [
      sc(
        '''
        U|захранване|supply|V|1.2|1|3.3
        C_S|кондензатор на клетката|cell capacitor|fF|25|10|50
        C_B|капацитет на линията|bit-line capacitance|fF|100|50|500
        τ|времеконстанта на утечката|leakage time constant|ms|300|20|5000|log
        T|период на опресняване|refresh period|ms|64|8|128
        n|редове|rows||8192|1024|65536|log''',
        r'''
        U_1|клетка 1 преди опресняване|cell 1 before refresh|V|U \e{-\frac{T}{τ}}
        ΔU_0|сигнал веднага след запис|signal right after writing|V|\frac{U}{2} \frac{C_S}{C_S + C_B}
        ΔU|сигнал в края на периода|signal at the end of the period|V|(U_1 - \frac{U}{2}) \frac{C_S}{C_S + C_B}|Четенето разрушава заряда; усилвателят на четене го записва обратно.|Reading destroys the charge; the sense amplifier writes it back.
        t|време между два реда|time between two rows|s|\frac{T}{n}''',
        draw: (s) {
          timeline(
            s,
            [
              (tr('клетка 1', 'cell 1'), C.teal, (t) => exp(-(t % 1) * s['T'] / s['τ'])),
              ('U/2', C.dim, (_) => .5),
              (tr('опресняване', 'refresh'), C.orange, (t) => t % 1 < .03 ? 1 : 0),
            ],
            4,
            unit: 'T',
          );
          final ok = s['ΔU'] > .03;
          s.text(
            ok ? tr('единицата се чете', 'the 1 is readable') : tr('битът може да се загуби', 'the bit may be lost'),
            const Offset(390, 14),
            align: 1,
            c: ok ? C.green : C.red,
            bold: true,
          );
          vals(s, ['ΔU_0', 'ΔU', 't']);
        },
      ),
    ],
  ),
  en(
    'sq.fifo',
    Cat.sequential,
    Level.university,
    'FIFO буфер|FIFO buffer',
    'Първата влязла дума излиза първа. Буферът свързва бърз и бавен участник, без да се губят данни.|The first word in is the first out. The buffer joins a fast and a slow side without losing data.',
    'Пакет от думи влиза с постоянна скорост, а четенето върви през цялото време.|A burst of words enters at a constant rate while reading goes on all the time.',
    limits: 'При два независими такта указателите се предават в код на Грей през синхронизатори; тяхното закъснение не е включено.|With two independent clocks the pointers cross as Gray code through synchronisers; their latency is not included.',
    src: 'mano',
    formula: r'D = B (1 - \frac{f_r}{f_w})',
    tags: 'опашка queue пълен празен full empty Gray pointer тактови области',
    demos: [
      sc(
        '''
        B|думи в пакета|words in a burst||120|1|1000|int
        f_w|скорост на запис|write rate|MHz|100|1|500
        f_r|скорост на четене|read rate|MHz|60|1|500
        D|дълбочина на буфера|buffer depth||64|4|1024|int''',
        r'''
        n|най-много чакащи думи|most waiting words||=
        x|изгубени думи|lost words||=
        t|пакетът влиза за|burst enters in|s|\frac{B}{f_w}''',
        fn: {'n': (v) => max(1.0, (v['B'] * (1 - v['f_r'] / v['f_w']) - 1e-9).ceilToDouble()), 'x': (v) => max(0.0, v['n'] - v['D'])},
        draw: (s) {
          final r = s['f_r'] / s['f_w'], top = max(s['D'], s['n']);
          double fill(double t) => max(0, t < 1 ? min(s['D'], t * s['B'] * (1 - r)) : min(s['D'], s['B'] * (1 - r)) - (t - 1) * s['B'] * r);
          final now = timeline(
            s,
            [
              (tr('запис', 'write'), C.orange, (t) => t < 1 ? 1 : 0),
              (tr('запълване', 'filling'), C.teal, (t) => fill(t) / top),
              (tr('четене', 'read'), C.blue, (t) => fill(t) > 0 || t < 1 ? 1 : 0),
            ],
            2.5,
            unit: 't',
            r: const Rect.fromLTWH(96, 110, 284, 150),
          );
          for (var i = 0; i < 16; i++) {
            s.rect(
              Rect.fromLTWH(96 + 17.6 * i, 80, 15, 18),
              i < 16 * fill(now) / s['D'] - 1e-6 ? C.teal : C.line,
              fill: i < 16 * fill(now) / s['D'] - 1e-6,
              round: 2,
            );
          }
          final ok = s['x'] == 0;
          s.text(
            ok ? tr('буферът стига', 'the buffer is deep enough') : tr('препълване', 'overflow'),
            const Offset(390, 14),
            align: 1,
            c: ok ? C.green : C.red,
            bold: true,
          );
          vals(s, ['n', 'x']);
        },
      ),
    ],
  ),
  en(
    'cb.cpld',
    Cat.combinational,
    Level.university,
    'CPLD|CPLD',
    'Програмируема схема от големи клетки: няколко произведения се събират и накрая има тригер, който може да се прескочи.|A programmable chip of large cells: several products are summed, followed by a flip-flop that can be bypassed.',
    'Показана е една клетка с два запрограмирани произведения.|One cell with two programmed products is shown.',
    limits: 'Броят на произведенията и връзките зависят от производителя. Програмирането се помни без захранване.|The number of product terms and the routing depend on the maker. The configuration is kept without power.',
    src: 'mano',
    formula: r'D = A B + \bar{B} C',
    tags: 'програмируема логика макроклетка product term',
    demos: [
      _logic(
        'Макроклетка|Macrocell',
        () => LogicCircuit(
          ['A', 'B', 'C', 'CLK', 'M'],
          [
            _g('n', GateKind.not, 'B', 'nB', .9, 1.2),
            _g('1', GateKind.and, 'A B', 'p', 1.9, 0),
            _g('2', GateKind.and, 'nB C', 'q', 1.9, 1.4),
            _g('3', GateKind.or, 'p q', 'D', 2.8, .7),
            _dff('4', 'D', 'CLK', 'Q', 3.7, 1.6),
            _mux('5', 4.8, 2.4),
          ],
          ['Q', 'Y'],
        ),
        'A=1 B=1; B=0; C=1; M=1; CLK^; C=0; CLK^; A=1 B=1; CLK^',
        (c) => [
          law('Логика', 'Logic', r'D = A B + \bar{B} C'),
          law(
            'Изход',
            'Output',
            null,
            c['M'] ? 'M = 1: изходът идва от тригера и чака такт.' : 'M = 0: тригерът е прескочен.',
            c['M'] ? 'M = 1: the output comes from the flip-flop and waits for a clock.' : 'M = 0: the flip-flop is bypassed.',
          ),
        ],
      ),
    ],
  ),
  en(
    'cb.fpga',
    Cat.combinational,
    Level.university,
    'FPGA|FPGA',
    'Състои се от хиляди малки таблици с тригери. Четирите бита в таблицата определят коя логическа функция прави клетката.|It consists of thousands of small tables with flip-flops. The four table bits decide which logic function the cell performs.',
    'Таблица с два входа; в истинските чипове входовете са от 4 до 6.|A two-input table; real chips have 4 to 6 inputs.',
    limits: 'Връзките, входно-изходните блокове и закъсненията зависят от конкретния чип. Конфигурацията обикновено се зарежда при включване.|Routing, I/O blocks and delays depend on the actual chip. The configuration is usually loaded at power-up.',
    src: 'mano',
    formula: r'F = c_{BA}',
    tags: 'LUT програмируема логика конфигурация клетка',
    demos: [
      _logic(
        'Логическа клетка|Logic cell',
        () => LogicCircuit(
          ['c0', 'c1', 'c2', 'c3', 'A', 'B', 'CLK', 'M'],
          [
            LGate(
              'l',
              GateKind.block,
              ['c0', 'c1', 'c2', 'c3', 'A', 'B'],
              ['D'],
              1.4,
              .4,
              label: 'LUT',
              inNames: const ['0', '1', '2', '3', 'A', 'B'],
              fn: (v, _) => [v[(v[4] ? 1 : 0) + (v[5] ? 2 : 0)]],
            ),
            _dff('4', 'D', 'CLK', 'Q', 2.6, 4),
            _mux('5', 3.8, 5),
          ],
          ['D', 'Q', 'Y'],
        ),
        'c1=1 c2=1; A=1; B=1; A=0; c1=0 c2=0 c3=1; A=1; M=1; CLK^; A=0; CLK^',
        (c) {
          final f = c.number(['c0', 'c1', 'c2', 'c3']);
          final name = const {0: '0', 1: 'NOR', 6: 'XOR', 7: 'NAND', 8: 'AND', 9: 'XNOR', 14: 'OR', 15: '1'}[f] ?? 'F$f';
          return [
            law('Избор от таблицата', 'Table look-up', r'n = A + 2 B,  F = c_n'),
            law(
              'Записана функция',
              'Stored function',
              null,
              'c3…c0 = ${f.toRadixString(2).padLeft(4, '0')} → $name',
              'c3…c0 = ${f.toRadixString(2).padLeft(4, '0')} → $name',
            ),
            law('Брой функции', 'Number of functions', r'2^{2^2} = 16'),
          ];
        },
      ),
    ],
  ),
  en(
    'cb.dsp',
    Cat.combinational,
    Level.advanced,
    'Сигнален процесор|Digital signal processor',
    'Прави умножение и натрупване за един такт. На това се основават цифровите филтри и обработката на звук.|It multiplies and accumulates in one clock. Digital filters and audio processing rely on this.',
    'Множителите са 8-битови числа със знак, сумата е 16-битова.|The factors are signed 8-bit numbers and the sum is 16-bit.',
    limits: 'Реалните процесори имат по-широк акумулатор с резервни битове.|Real processors have a wider accumulator with guard bits.',
    src: 'aoe',
    formula: r'y = a b + c',
    tags: 'DSP MAC FIR филтър насищане препълване допълнителен код',
    demos: [
      sc(
        '''
        a|отчет|sample||100|-128|127|int
        b|коефициент|coefficient||90|-128|127|int
        c|натрупана сума|accumulated sum||26000|-32768|32767|int''',
        '''
        y|точен резултат|exact result||a b + c
        w|при препълване|with wrap-around||=
        s|при насищане|with saturation||=''',
        fn: {'w': (v) => (v['y'].round() + 32768) % 65536 - 32768.0, 's': (v) => v['y'].clamp(-32768.0, 32767.0)},
        title: 'Умножение и натрупване|Multiply and accumulate',
        draw: (s) {
          for (final (r, t, c) in [
            (const Rect.fromLTWH(50, 74, 60, 34), 'a = ${s['a'].round()}', C.orange),
            (const Rect.fromLTWH(50, 122, 60, 34), 'b = ${s['b'].round()}', C.blue),
            (const Rect.fromLTWH(160, 96, 44, 36), '×', C.text),
            (const Rect.fromLTWH(250, 96, 44, 36), '+', C.text),
          ]) {
            s.rect(r, c, round: 5);
            s.mid(t, r.center, c: c, bold: true);
          }
          s.arrow(const Offset(110, 91), const Offset(158, 106), C.orange);
          s.arrow(const Offset(110, 139), const Offset(158, 122), C.blue);
          s.arrow(const Offset(204, 114), const Offset(248, 114), C.teal);
          s.arrow(const Offset(272, 66), const Offset(272, 94), C.violet);
          s.text('c', const Offset(280, 58), c: C.violet);
          s.arrow(const Offset(294, 114), const Offset(340, 114), C.green);
          bars(s, [
            (tr('точно', 'exact'), s['y'], C.green),
            (tr('препълване', 'wrap'), s['w'], C.red),
            (tr('насищане', 'saturated'), s['s'], C.yellow),
          ], r: const Rect.fromLTWH(110, 180, 230, 72));
        },
      ),
      sc(
        '''
        N|коефициенти на филтъра|filter taps||64|1|512|int
        f_s|отчети в секунда|samples per second|kHz|48|8|1000|log
        f|тактова честота|clock frequency|MHz|100|1|1000|log''',
        r'''
        R|нужни умножения в секунда|multiplications per second needed|Hz|N f_s
        k|тактове за един отчет|clocks per sample||\frac{f}{f_s}
        x|натоварване|load||\frac{R}{f}|Над 1 процесорът с едно умножение на такт не смогва.|Above 1 a processor with one multiply per clock cannot keep up.''',
        title: 'Филтър в реално време|Real-time filter',
        x: 'N',
        y: 'x',
      ),
    ],
  ),
  en(
    'sq.rtc',
    Cat.sequential,
    Level.school,
    'Часовник за реално време|Real-time clock',
    'Кварц с 32 768 Hz се дели 15 пъти на две и дава точно един импулс в секунда. Батерия пази часа без захранване.|A 32,768 Hz crystal is divided by two 15 times and gives exactly one pulse per second. A battery keeps the time without power.',
    'Обобщен модел с камертонен кварц: честотата е най-висока около 25 °C.|A generic model with a tuning-fork crystal: the frequency peaks near 25 °C.',
    limits: 'Календарът следва Григорианските правила. Токът и точността са по паспорта на конкретния чип.|The calendar follows the Gregorian rules. Current and accuracy come from the data sheet of the actual chip.',
    src: 'aoe',
    formula: r'\frac{32768}{2^{15}} = 1',
    tags: 'RTC DS3231 DS1307 PCF8563 кварц отклонение ppm високосна година батерия',
    demos: [
      sc(
        '''
        x|отклонение на кварца|crystal error|10⁻⁶|20|-100|100
        θ|разлика от 25 °C|difference from 25 °C|K|20|-60|60
        Q|батерия|battery|A·h|0.22|0.03|1
        I|ток от батерията|battery current|µA|1|0.1|10|log
        y|година|year||2028|1900|2100|int''',
        r'''
        ε|общо отклонение|total error||x - 0.000000035 θ^2
        d|грешка за денонощие|error per day|s|86400 ε
        t|работа с батерията|battery life|s|\frac{Q}{I}
        n|дни през февруари|days in February||=''',
        fn: {'n': (v) => (v['y'] % 4 == 0 && v['y'] % 100 != 0) || v['y'] % 400 == 0 ? 29 : 28},
        draw: (s) {
          final sec = s.t.floor() + 42, z = [1, 2, (sec ~/ 60) % 60 ~/ 10, (sec ~/ 60) % 60 % 10, sec % 60 ~/ 10, sec % 60 % 10];
          for (final (i, d) in z.indexed) {
            seg7(s, Rect.fromLTWH(84 + 40.0 * i + 10 * (i ~/ 2), 84, 24, 48), d, C.green, w: 5, off: C.line.withValues(alpha: .3));
          }
          timeline(
            s,
            [('Q14', C.orange, (t) => t * 2 % 1 < .5 ? 1 : 0), (tr('1 секунда', '1 second'), C.teal, (t) => t % 1 < .5 ? 1 : 0)],
            4,
            r: const Rect.fromLTWH(96, 160, 284, 96),
            period: 4,
          );
          vals(s, ['d', 't', 'n']);
        },
      ),
    ],
  ),
  en(
    'cb.esp32',
    Cat.combinational,
    Level.school,
    'ESP32|ESP32',
    'Микроконтролер с Wi-Fi и Bluetooth. Показано е как измерено напрежение управлява яркостта на светодиод.|A microcontroller with Wi-Fi and Bluetooth. A measured voltage controls the brightness of an LED here.',
    'Оригиналният ESP32: 12-битов АЦП и ШИМ с такт 80 MHz. АЦП е приет за линеен.|The original ESP32: 12-bit ADC and PWM with an 80 MHz clock. The ADC is taken as linear.',
    limits: 'Учебен линеен АЦП с регулируем идеален обхват, не реален калибриран обхват 0–3,3 V. Реалният ESP32 зависи от затихване и калибриране; не е гарантирана безопасност или точност. ESP32-S3 и C3 имат различни характеристики.|An ideal linear teaching ADC with adjustable full-scale range, not a calibrated real 0–3.3 V range. Actual ESP32 behaviour depends on attenuation and calibration; safety and accuracy are not guaranteed. ESP32-S3 and C3 differ.',
    src: 'aoe',
    formula: r'N ≤ \log2 \frac{f_0}{f}',
    tags: 'микроконтролер Wi-Fi Bluetooth LEDC ADC GPIO Espressif',
    demos: [
      sc(
        '''
        U|напрежение на входа|input voltage|V|1.4|0|3.3
        U_m|идеален учебен обхват на АЦП|ideal teaching ADC full-scale|V|3.3|1|3.3
        f|честота на ШИМ|PWM frequency|kHz|5|0.1|1000|log''',
        r'''
        n|код от АЦП|ADC code||=
        D|запълване|duty cycle||\frac{n}{4096}
        N|най-много битове за ШИМ|most PWM bits||=
        k|нива на яркост|brightness levels||2^N''',
        fn: {
          'n': (v) => (v['U'] / v['U_m'] * 4096 + 1e-9).floorToDouble().clamp(0.0, 4095.0),
          'N': (v) => min(20.0, (log(80e6 / v['f']) / log(2) + 1e-9).floorToDouble()),
        },
        draw: (s) {
          _board(s, 'ESP32', const ['3V3', 'GPIO34', 'GPIO35', 'GND'], const ['GPIO18', 'GPIO21', 'GPIO22', 'GND'], s['D']);
          _pwm(s, s['D']);
          vals(s, ['n', 'D', 'N']);
        },
      ),
    ],
  ),
  en(
    'cb.esp8266',
    Cat.combinational,
    Level.school,
    'ESP8266|ESP8266',
    'Евтин микроконтролер с Wi-Fi. Изводът TOUT на самия чип приема до 1 V; на платките A0 може да има вграден делител.|A low-cost Wi-Fi microcontroller. The raw chip TOUT accepts up to 1 V; development boards may include a divider on A0.',
    '10-битов АЦП; пакетът UDP по IPv4 добавя 28 байта заглавия.|10-bit ADC; a UDP packet over IPv4 adds 28 bytes of headers.',
    limits: 'Връзката е модел без реален интернет; чакането за ефира и повторенията не са включени.|The link is a model without a real network; waiting for the channel and retries are not included.',
    src: 'aoe',
    formula: r'n = \t{⌊}1024 U_A\t{⌋}',
    tags: 'NodeMCU Wi-Fi UDP делител микроконтролер',
    demos: [
      sc(
        '''
        U|измервано напрежение|measured voltage|V|2|0|5
        R_1|горен резистор|upper resistor|kΩ|220|0|1000
        R_2|долен резистор|lower resistor|kΩ|100|10|1000
        L|полезни байтове в пакета|payload bytes per packet||64|1|1472|int
        R|скорост на връзката|link bit rate|Mbit/s|10|1|72''',
        r'''
        U_A|напрежение на суровия извод TOUT|voltage at raw chip TOUT|V|U \frac{R_2}{R_1 + R_2}
        n|код от АЦП|ADC code||=
        t|време за пакета|packet time|s|\frac{8 (L + 28)}{R}
        η|полезна част|useful fraction||\frac{L}{L + 28}''',
        fn: {'n': (v) => (v['U_A'] * 1024 + 1e-9).floorToDouble().clamp(0.0, 1023.0)},
        draw: (s) {
          _board(s, 'ESP8266', const ['A0', '3V3', 'GND'], const ['D1', 'D2', 'D5'], s['n'] / 1023);
          for (var i = 0; i < 3; i++) {
            final k = (s.t * .4 + i / 3) % 1;
            s.poly([
              for (var a = -9; a <= 9; a++) Offset(200 + (16 + 70 * k) * sin(a * .08), 62 - (4 + 30 * k) * cos(a * .08)),
            ], C.teal.withValues(alpha: 1 - k));
          }
          final over = s['U_A'] > 1;
          s.text(
            over ? tr('входът е над 1 V!', 'input above 1 V!') : tr('в обхвата', 'within range'),
            const Offset(200, 206),
            align: 0,
            c: over ? C.red : C.green,
            bold: true,
          );
          vals(s, ['U_A', 'n', 't'], at: const Offset(12, 222));
        },
      ),
    ],
  ),
  en(
    'cb.pico',
    Cat.combinational,
    Level.school,
    'Raspberry Pi Pico|Raspberry Pi Pico',
    'Платка с чип RP2040. Показани са аналоговият вход, ШИМ и вграденият датчик за температура.|A board with the RP2040 chip. The analog input, PWM and built-in temperature sensor are shown.',
    'Първата Pico с RP2040 при 125 MHz, а не Pico 2 с RP2350. 12-битов АЦП с опорно напрежение 3,3 V.|The first Pico with an RP2040 at 125 MHz, not the Pico 2 with an RP2350. 12-bit ADC with a 3.3 V reference.',
    limits: 'Учебен модел, не емулатор. Датчикът за температура има голям разброс и иска калибриране.|A teaching model, not an emulator. The temperature sensor varies a lot and needs calibration.',
    src: 'aoe',
    formula: r'f = \frac{f_0}{d (K + 1)}',
    tags: 'RP2040 микроконтролер PWM ADC GP26 MicroPython',
    demos: [
      sc(
        '''
        U|напрежение на GP26|voltage at GP26|V|1.65|0|3.3
        K|връх на брояча за ШИМ|PWM counter top||4095|1|65535|log
        d|делител на такта|clock divider||1|1|255
        U_t|напрежение на датчика|sensor voltage|V|0.706|0.6|0.85''',
        r'''
        n|код от АЦП|ADC code||=
        D|запълване|duty cycle||\frac{n}{4096}
        f|честота на ШИМ|PWM frequency|Hz|\frac{125000000}{d (K + 1)}
        T|температура на чипа|chip temperature|K|300.15 - \frac{U_t - 0.706}{0.001721}''',
        fn: {'n': (v) => (v['U'] / 3.3 * 4096 + 1e-9).floorToDouble().clamp(0.0, 4095.0)},
        draw: (s) {
          _board(s, 'RP2040', const ['3V3', 'GP26', 'GP27', 'GND'], const ['GP15', 'GP16', 'GP17', 'GND'], s['D']);
          _pwm(s, s['D']);
          vals(s, ['n', 'f', 'T']);
        },
      ),
    ],
  ),
  en(
    'cb.amdahl',
    Cat.combinational,
    Level.university,
    'Закон на Амдал|Amdahl’s law',
    'Частта, която не може да се раздели, ограничава ускорението. Дори безкрайно много ядра не я съкращават.|The part that cannot be split limits the speed-up. Even infinitely many cores do not shorten it.',
    'Размерът на задачата е постоянен и няма допълнителен разход за разпределяне.|The problem size is fixed and there is no overhead for splitting.',
    src: 'amdahl',
    formula: r'S = \frac{1}{(1 - p) + \frac{p}{N}}',
    tags: 'паралелни изчисления ядра процесор ускорение',
    demos: [
      sc(
        '''
        p|дял, който се разделя|parallel fraction|%|90|0|99.9
        N|процесори|processors||8|1|1024|int''',
        r'''
        S|ускорение|speed-up||\frac{1}{(1 - p) + \frac{p}{N}}
        S_m|граница при N → ∞|limit for N → ∞||\frac{1}{1 - p}
        η|използване на процесорите|processor efficiency||\frac{S}{N}''',
        x: 'N',
        y: 'S',
        draw: (s) => _work(s, 1 - s['p'], s['p'] / s['N'], 1),
      ),
    ],
  ),
  en(
    'cb.gustafson',
    Cat.combinational,
    Level.university,
    'Закон на Густафсон|Gustafson’s law',
    'С повече процесори се решава по-голяма задача за същото време. Тогава ускорението расте почти пропорционално.|With more processors a larger problem is solved in the same time. Then the speed-up grows almost in proportion.',
    'α е серийната част от времето при паралелното изпълнение; задачата расте с N.|α is the serial fraction of the time in the parallel run; the problem grows with N.',
    limits: 'Не противоречи на закона на Амдал: там размерът на задачата е постоянен.|It does not contradict Amdahl’s law: there the problem size is fixed.',
    src: 'gustafson',
    formula: r'S = N - α (N - 1)',
    tags: 'мащабиране паралелни изчисления scaled speedup',
    demos: [
      sc(
        '''
        α|серийна част|serial fraction|%|10|0|100
        N|процесори|processors||8|1|1024|int''',
        r'''
        S|ускорение|speed-up||N - α (N - 1)
        S_A|същата програма без растеж|same program without scaling||\frac{1}{\frac{α}{S} + \frac{1 - \frac{α}{S}}{N}}|β = α / S е серийната част при един процесор и дава отново същото S.|β = α / S is the serial fraction on one processor and gives the same S again.
        η|използване на процесорите|processor efficiency||\frac{S}{N}''',
        x: 'N',
        y: 'S',
        draw: (s) => _work(s, s['α'], 1 - s['α'], s['α'] + (1 - s['α']) * s['N']),
      ),
    ],
  ),
  en(
    'cb.moore',
    Cat.combinational,
    Level.school,
    'Закон на Мур|Moore’s law',
    'Наблюдение от историята: броят транзистори в един чип се е удвоявал приблизително на всеки две години.|A historical observation: the number of transistors on a chip has doubled roughly every two years.',
    'Емпирична тенденция, а не физичен закон. Няма гаранция, че ще продължи.|An empirical trend, not a law of physics. Nothing guarantees that it continues.',
    limits: 'Точките са обявени от производителите закръглени числа. Мур през 1965 г. пише за удвояване всяка година, а през 1975 г. го променя на две.|The points are rounded figures announced by the makers. In 1965 Moore wrote of doubling every year and in 1975 changed it to two.',
    src: 'moore',
    formula: r'N = N_0 · 2^{\frac{t - t_0}{T}}',
    tags: 'транзистори удвояване тенденция история процесори',
    demos: [
      sc(
        r'''
        N_0|транзистори в началото|transistors at the start||2300|1000|10000
        y|година (начало 1971)|year (start 1971)||2020|1971|2030|int
        x|години за удвояване|years to double||2|1|4''',
        r'''
        k|удвоявания|doublings||\frac{y - 1971}{x}
        N|транзистори по тенденцията|transistors by the trend||N_0 · 2^k''',
        draw: (s) {
          const data = [(1971, 2300.0, '4004'), (1978, 29e3, '8086'), (1989, 1.2e6, '486'), (2000, 42e6, 'Pentium 4'), (2020, 16e9, 'M1')];
          final g = s.plot(const Rect.fromLTWH(62, 44, 312, 206), 1970, 2030, 3, 12, x: tr('година', 'year'), y: 'lg N');
          g.fn((x) => log(s['N_0']) / ln10 + (x - 1971) / s['x'] * log(2) / ln10, C.teal);
          for (final (y, n, t) in data) {
            final p = g.at(y * 1.0, log(n) / ln10);
            s.circle(p, 4, C.orange, fill: true);
            s.text(t, p + const Offset(6, 2), c: C.orange, size: 10.5);
          }
          final q = log(s['N']) / ln10;
          if (q <= 12) g.dot(s['y'], q, C.yellow, guides: true);
          vals(s, ['k', 'N'], at: const Offset(76, 50));
        },
      ),
    ],
  ),
];

/// Избор между тригера (M = 1) и директния сигнал.
LGate _mux(String id, double x, double y) =>
    LGate(id, GateKind.block, ['D', 'Q', 'M'], ['Y'], x, y, label: 'MUX', inNames: const ['0', '1', 'S'], fn: (v, _) => [v[2] ? v[1] : v[0]]);

/// Клетка с плаващ гейт; [on] – електрони върху гейта (бит 0).
void _floating(Pen s, Offset o, bool on) {
  s.rect(Rect.fromCenter(center: o + const Offset(0, 52), width: 136, height: 34), C.dim.withValues(alpha: .25), fill: true);
  s.rect(Rect.fromCenter(center: o + const Offset(-50, 44), width: 36, height: 16), C.blue, fill: true);
  s.rect(Rect.fromCenter(center: o + const Offset(50, 44), width: 36, height: 16), C.blue, fill: true);
  final f = Rect.fromCenter(center: o + const Offset(0, 14), width: 84, height: 18);
  s.rect(f, C.yellow, round: 3);
  s.rect(Rect.fromCenter(center: o + const Offset(0, -18), width: 84, height: 18), C.orange, round: 3, w: 2);
  s.mid(tr('управляващ гейт', 'control gate'), o + const Offset(0, -38), size: 10.5, c: C.orange);
  for (var i = 0; on && i < 8; i++) {
    s.circle(f.centerLeft + Offset(8 + 9.8 * i, 0), 3.2, C.teal, fill: true);
  }
  s.mid(on ? tr('заряд: бит 0', 'charge: bit 0') : tr('без заряд: бит 1', 'no charge: bit 1'), o + const Offset(0, 86), c: C.yellow);
}

/// Време с един и с N процесора: серийна и разделена част.
void _work(Pen s, double serial, double par, double one) {
  final k = 250 / max(one, serial + par), n = s['N'].round();
  for (final (i, (name, a, b)) in [
    (tr('1 процесор', '1 processor'), serial, one - serial),
    ('$n ${tr('процесора', 'processors')}', serial, par),
  ].indexed) {
    final y = 62 + 40.0 * i;
    s.text(name, Offset(100, y + 5), align: 1);
    s.rect(Rect.fromLTWH(110, y, k * a, 24), C.red, fill: true);
    s.rect(Rect.fromLTWH(110 + k * a, y, k * b, 24), C.green, fill: true);
  }
  s.text(tr('червено – серийна част', 'red – serial part'), const Offset(110, 144), size: 10.5, c: C.dim);
  s.text('S = ${s.q_('S')}', const Offset(12, 14), c: C.yellow);
}
