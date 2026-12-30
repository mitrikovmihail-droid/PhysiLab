import '../digital/logic.dart';
import 'dsl.dart';

const _src = ['mano'];
const _delay = Tx('Всеки елемент закъснява с една единица време.', 'Every gate has a delay of one time unit.');
const _lim = Tx(
  'Нивата са идеални 0 и 1; електрическите свойства не се моделират.',
  'Levels are ideal 0 and 1; electrical properties are not modelled.',
);

/// Текущо състояние на схемата като последна стъпка от обяснението.
CalcStep _now(LogicCircuit c, [String Function()? bg, String Function()? en]) {
  String l(List<String> n) => n.map((e) => '$e = ${c[e] ? 1 : 0}').join(', ');
  final s = '${l(c.inputs)} → ${l(c.outputs)}';
  return law('Сега', 'Now', null, bg == null ? s : '$s. ${bg()}', en == null ? s : '$s. ${en()}');
}

/// Всички комбинации на входовете в естествен ред.
List<Map<String, bool>> _all(List<String> n) => [
  for (var k = 0; k < (1 << n.length); k++) {for (var i = 0; i < n.length; i++) n[i]: (k >> (n.length - 1 - i)) & 1 == 1},
];

/// Към всяка комбинация добавя ниско и високо ниво на такта.
List<Map<String, bool>> _clk(List<Map<String, bool>> l) => [
  for (final m in l) ...[
    {...m, 'C': false},
    {...m, 'C': true},
  ],
];

const _ab = [
  {'A': false, 'B': false},
  {'A': false, 'B': true},
  {'A': true, 'B': true},
  {'A': true, 'B': false},
];

Entry _gate(
  String id,
  GateKind k,
  String bg,
  String en,
  String dbg,
  String den,
  String f,
  String tags,
  String nbg,
  String nen, {
  String? useBg,
  String? useEn,
}) => Entry(
  id,
  Cat.gates,
  Level.basic,
  Tx(bg, en),
  Tx(dbg, den),
  formula: f,
  tags: tags,
  src: _src,
  cond: _delay,
  limits: _lim,
  uses: useBg == null ? null : Tx(useBg, useEn!),
  demos: [
    LogicDemo(
      Tx(bg, en),
      () => LogicCircuit(
        k == GateKind.not || k == GateKind.buf ? ['A'] : ['A', 'B'],
        [
          LGate('g', k, k == GateKind.not || k == GateKind.buf ? ['A'] : ['A', 'B'], ['Y'], 1.2, k == GateKind.not || k == GateKind.buf ? 0 : .5),
        ],
        ['Y'],
      ),
      script: k == GateKind.not || k == GateKind.buf
          ? const [
              {'A': false},
              {'A': true},
            ]
          : _ab,
      steps: (c) => [law('Логическа функция', 'Logic function', f, nbg, nen), _now(c)],
    ),
  ],
);

final gates = <Entry>[
  _gate(
    'gt.and',
    GateKind.and,
    'Елемент И (AND)',
    'AND gate',
    'Изходът е 1 само когато всички входове са 1.',
    'The output is 1 only when all inputs are 1.',
    r'Y = A · B',
    'конюнкция логическо умножение conjunction',
    'Като два последователни ключа.',
    'Like two switches in series.',
    useBg: 'Разрешаване на сигнали, адресиране.',
    useEn: 'Enabling signals, addressing.',
  ),
  _gate(
    'gt.or',
    GateKind.or,
    'Елемент ИЛИ (OR)',
    'OR gate',
    'Изходът е 1, когато поне един вход е 1.',
    'The output is 1 when at least one input is 1.',
    r'Y = A + B',
    'дизюнкция логическо събиране disjunction',
    'Като два паралелни ключа.',
    'Like two switches in parallel.',
    useBg: 'Обединяване на заявки и аларми.',
    useEn: 'Combining requests and alarms.',
  ),
  _gate(
    'gt.not',
    GateKind.not,
    'Инвертор НЕ (NOT)',
    'NOT gate (inverter)',
    'Обръща стойността: 0 става 1 и обратно.',
    'Inverts the value: 0 becomes 1 and vice versa.',
    r'Y = \bar{A}',
    'отрицание negation',
    'Кръгчето на изхода означава инверсия.',
    'The small circle at the output means inversion.',
  ),
  _gate(
    'gt.nand',
    GateKind.nand,
    'Елемент И-НЕ (NAND)',
    'NAND gate',
    'Обърнатата функция И. С него може да се построи всяка логическа схема.',
    'The inverted AND function. Any logic circuit can be built from it.',
    r'Y = \bar{A · B}',
    'универсален universal',
    'Изходът е 0 само при A = B = 1.',
    'The output is 0 only for A = B = 1.',
    useBg: 'Основен елемент в CMOS схемите и паметите.',
    useEn: 'Basic element of CMOS circuits and memories.',
  ),
  _gate(
    'gt.nor',
    GateKind.nor,
    'Елемент ИЛИ-НЕ (NOR)',
    'NOR gate',
    'Обърнатата функция ИЛИ. Също е универсален елемент.',
    'The inverted OR function. It is also a universal gate.',
    r'Y = \bar{A + B}',
    'универсален universal',
    'Изходът е 1 само при A = B = 0.',
    'The output is 1 only for A = B = 0.',
  ),
  _gate(
    'gt.xor',
    GateKind.xor,
    'Изключващо ИЛИ (XOR)',
    'XOR gate',
    'Изходът е 1, когато входовете са различни.',
    'The output is 1 when the inputs differ.',
    r'Y = A · \bar{B} + \bar{A} · B',
    'сума по модул 2 parity',
    'Това е и сборът на два бита без преноса.',
    'It is also the sum of two bits without carry.',
    useBg: 'Суматори, проверка по четност, шифриране.',
    useEn: 'Adders, parity checks, encryption.',
  ),
  _gate(
    'gt.xnor',
    GateKind.xnor,
    'Равнозначност (XNOR)',
    'XNOR gate',
    'Изходът е 1, когато входовете са еднакви.',
    'The output is 1 when the inputs are equal.',
    r'Y = A · B + \bar{A} · \bar{B}',
    'сравнение equality',
    'Използва се за сравняване на битове.',
    'It is used to compare bits.',
  ),
  _gate(
    'gt.buf',
    GateKind.buf,
    'Буфер',
    'Buffer',
    'Повтаря входа, но може да захрани повече елементи.',
    'Repeats the input but can drive more gates.',
    r'Y = A',
    'повторител усилвател driver fan-out',
    'Логически нищо не се променя – добавя се само закъснение и мощност.',
    'Logically nothing changes – only delay and drive strength are added.',
  ),
  Entry(
    'gt.demorgan',
    Cat.gates,
    Level.school,
    const Tx('Закони на Де Морган', 'De Morgan’s laws'),
    const Tx(
      'Отрицанието превръща И в ИЛИ и обратно. Двете схеми дават винаги еднакъв резултат.',
      'Negation turns AND into OR and vice versa. Both circuits always give the same result.',
    ),
    formula: r'\bar{A · B} = \bar{A} + \bar{B}',
    tags: 'булева алгебра Boolean algebra',
    src: _src,
    cond: _delay,
    uses: const Tx('Опростяване на логически схеми.', 'Simplifying logic circuits.'),
    demos: [
      for (final n in [true, false])
        LogicDemo(
          n ? const Tx('НЕ-И = ИЛИ на отрицанията', 'NAND = OR of negations') : const Tx('НЕ-ИЛИ = И на отрицанията', 'NOR = AND of negations'),
          () => LogicCircuit(
            ['A', 'B'],
            [
              LGate('1', n ? GateKind.nand : GateKind.nor, ['A', 'B'], ['Y1'], 2, 0),
              LGate('2', GateKind.not, ['A'], ['nA'], 1, 1.6),
              LGate('3', GateKind.not, ['B'], ['nB'], 1, 2.8),
              LGate('4', n ? GateKind.or : GateKind.and, ['nA', 'nB'], ['Y2'], 2, 2.2),
            ],
            ['Y1', 'Y2'],
          ),
          script: _ab,
          steps: (c) => [
            law(
              'Закон',
              'Law',
              n ? r'\bar{A · B} = \bar{A} + \bar{B}' : r'\bar{A + B} = \bar{A} · \bar{B}',
              'Y1 е лявата страна, Y2 – дясната.',
              'Y1 is the left side, Y2 the right side.',
            ),
            _now(
              c,
              () => c['Y1'] == c['Y2'] ? 'Двата изхода съвпадат.' : 'Преходно състояние.',
              () => c['Y1'] == c['Y2'] ? 'Both outputs agree.' : 'Transient state.',
            ),
          ],
        ),
    ],
  ),
  Entry(
    'gt.universal',
    Cat.gates,
    Level.school,
    const Tx('Всичко от И-НЕ', 'Everything from NAND'),
    const Tx('Само с елементи И-НЕ могат да се направят НЕ, И, ИЛИ и изключващо ИЛИ.', 'NOT, AND, OR and XOR can all be made from NAND gates only.'),
    formula: r'\bar{A · A} = \bar{A}',
    tags: 'универсален елемент functional completeness',
    src: _src,
    cond: _delay,
    demos: [
      LogicDemo(
        const Tx('И и ИЛИ от И-НЕ', 'AND and OR from NAND'),
        () => LogicCircuit(
          ['A', 'B'],
          [
            LGate('1', GateKind.nand, ['A', 'B'], ['x'], 1, 0),
            LGate('2', GateKind.nand, ['x', 'x'], ['AND'], 2, 0),
            LGate('3', GateKind.nand, ['A', 'A'], ['a'], 1, 1.5),
            LGate('4', GateKind.nand, ['B', 'B'], ['b'], 1, 2.8),
            LGate('5', GateKind.nand, ['a', 'b'], ['OR'], 2, 2.1),
          ],
          ['AND', 'OR'],
        ),
        script: _ab,
        steps: (c) => [
          law('И от два елемента', 'AND from two gates', r'A · B = \bar{\bar{A · B}}'),
          law('ИЛИ от три елемента', 'OR from three gates', r'A + B = \bar{\bar{A} · \bar{B}}'),
          _now(c),
        ],
      ),
      LogicDemo(
        const Tx('Изключващо ИЛИ от четири И-НЕ', 'XOR from four NANDs'),
        () => LogicCircuit(
          ['A', 'B'],
          [
            LGate('1', GateKind.nand, ['A', 'B'], ['x'], 1, .9),
            LGate('2', GateKind.nand, ['A', 'x'], ['p'], 2, 0),
            LGate('3', GateKind.nand, ['x', 'B'], ['q'], 2, 1.8),
            LGate('4', GateKind.nand, ['p', 'q'], ['Y'], 3, .9),
          ],
          ['Y'],
        ),
        script: _ab,
        steps: (c) => [law('Структура', 'Structure', r'Y = \bar{\bar{A · x} · \bar{B · x}}', 'x = И-НЕ от A и B.', 'x = NAND of A and B.'), _now(c)],
      ),
    ],
  ),
];

// ── Тригери и регистри ──

/// D тригер по нарастващ фронт. Състояние: [предишен такт, Q].
LGate _dff(String id, String d, String q, double x, double y, {String c = 'C', String? nq, String label = 'D'}) => LGate(
  id,
  GateKind.block,
  [d, c],
  [q, ?nq],
  x,
  y,
  stateSize: 2,
  label: label,
  inNames: const ['D', '>'],
  outNames: ['Q', if (nq != null) '¬Q'],
  fn: (i, s) {
    if (risingEdge(i[1], s)) s[1] = i[0] ? 1 : 0;
    return [s[1] == 1, if (nq != null) s[1] == 0];
  },
);

/// T тригер: обръща изхода при фронт, ако T = 1 (или няма вход T).
LGate _tff(String id, String? t, String c, String q, String? nq, double x, double y, {bool idleHigh = false}) => LGate(
  id,
  GateKind.block,
  [?t, c],
  [q, ?nq],
  x,
  y,
  stateSize: 2,
  label: 'T',
  // Тактът от инверсен изход е висок още в началото – това не е фронт.
  init: [idleHigh ? 1 : 0],
  inNames: [if (t != null) 'T', '>'],
  outNames: ['Q', if (nq != null) '¬Q'],
  fn: (i, s) {
    if (risingEdge(i.last, s) && (t == null || i[0])) s[1] ^= 1;
    return [s[1] == 1, if (nq != null) s[1] == 0];
  },
);

final sequential = <Entry>[
  Entry(
    'sq.rs',
    Cat.sequential,
    Level.school,
    const Tx('RS тригер', 'RS latch'),
    const Tx(
      'Два елемента, свързани кръстосано, помнят един бит. S записва 1, R записва 0.',
      'Two cross-coupled gates remember one bit. S sets it to 1 and R resets it to 0.',
    ),
    formula: r'Q = \bar{R + \bar{Q}}',
    tags: 'памет защелка set reset memory',
    src: _src,
    cond: _delay,
    limits: const Tx('При R = S = 1 двата изхода са 0 – забранена комбинация.', 'For R = S = 1 both outputs are 0 – a forbidden combination.'),
    uses: const Tx('Премахване на трептене от бутони, памет.', 'Button debouncing, memory.'),
    demos: [
      LogicDemo(
        const Tx('С елементи ИЛИ-НЕ', 'With NOR gates'),
        () => LogicCircuit(
          ['R', 'S'],
          [
            LGate('1', GateKind.nor, ['R', '¬Q'], ['Q'], 1.4, 0),
            LGate('2', GateKind.nor, ['Q', 'S'], ['¬Q'], 1.4, 1.9),
          ],
          ['Q', '¬Q'],
          initial: const {'¬Q': true},
        ),
        clocked: true,
        script: const [
          {'R': false, 'S': false},
          {'S': true},
          {'S': false},
          {'R': true},
          {'R': false},
          {'S': true},
          {'S': false},
          {'R': true},
        ],
        steps: (c) => [
          law('Запис', 'Set', r'S = 1 ⇒ Q = 1'),
          law('Нулиране', 'Reset', r'R = 1 ⇒ Q = 0'),
          law(
            'Памет',
            'Memory',
            r'R = S = 0',
            'Изходът запазва последната стойност чрез обратната връзка.',
            'The output keeps its last value through the feedback.',
          ),
          _now(c),
        ],
      ),
    ],
  ),
  Entry(
    'sq.d',
    Cat.sequential,
    Level.school,
    const Tx('D тригер', 'D flip-flop'),
    const Tx(
      'Записва стойността на входа D в момента, в който тактът се покачва, и я пази до следващия такт.',
      'Stores the D input at the instant the clock rises and keeps it until the next clock edge.',
    ),
    formula: r'Q_{n+1} = D',
    tags: 'фронт защелка latch edge clock',
    src: _src,
    cond: _delay,
    limits: const Tx('Времената за установяване и задържане не се проверяват.', 'Setup and hold times are not checked.'),
    uses: const Tx('Регистри, синхронизация.', 'Registers, synchronisation.'),
    demos: [
      LogicDemo(
        const Tx('По фронт на такта', 'Edge-triggered'),
        () => LogicCircuit(['D', 'C'], [_dff('1', 'D', 'Q', 1.2, .1, nq: '¬Q')], ['Q', '¬Q']),
        clocked: true,
        script: _clk(const [
          {'D': true},
          {'D': true},
          {'D': false},
          {'D': true},
          {'D': false},
          {'D': false},
        ]),
        steps: (c) => [
          law('Правило', 'Rule', r'Q_{n+1} = D', 'Промяна на D между фронтовете не влияе.', 'Changes of D between edges have no effect.'),
          _now(c),
        ],
      ),
      LogicDemo(
        const Tx('D защелка с И-НЕ', 'D latch with NANDs'),
        () => LogicCircuit(
          ['D', 'E'],
          [
            LGate('0', GateKind.not, ['D'], ['d'], 1, 1.9),
            LGate('1', GateKind.nand, ['D', 'E'], ['s'], 2, 0),
            LGate('2', GateKind.nand, ['E', 'd'], ['r'], 2, 1.9),
            LGate('3', GateKind.nand, ['s', '¬Q'], ['Q'], 3.1, 0),
            LGate('4', GateKind.nand, ['Q', 'r'], ['¬Q'], 3.1, 1.9),
          ],
          ['Q', '¬Q'],
          initial: const {'¬Q': true, 's': true, 'r': true},
        ),
        clocked: true,
        script: const [
          {'D': true, 'E': false},
          {'E': true},
          {'D': false},
          {'D': true},
          {'E': false},
          {'D': false},
          {'E': true},
          {'E': false},
        ],
        steps: (c) => [
          law('Прозрачна при E = 1', 'Transparent for E = 1', r'E = 1 ⇒ Q = D'),
          law('Заключена при E = 0', 'Latched for E = 0', r'E = 0', 'Изходът не се променя.', 'The output does not change.'),
          _now(c),
        ],
      ),
    ],
  ),
  Entry(
    'sq.jk',
    Cat.sequential,
    Level.university,
    const Tx('JK тригер', 'JK flip-flop'),
    const Tx(
      'J записва 1, K записва 0, а когато и двата са 1, изходът се обръща при всеки такт.',
      'J sets 1, K sets 0, and when both are 1 the output toggles at every clock.',
    ),
    formula: r'Q_{n+1} = J · \bar{Q} + \bar{K} · Q',
    tags: 'универсален тригер toggle',
    src: _src,
    cond: _delay,
    uses: const Tx('Броячи, управляваща логика.', 'Counters, control logic.'),
    demos: [
      LogicDemo(
        const Tx('JK по нарастващ фронт', 'Rising-edge JK'),
        () => LogicCircuit(
          ['J', 'C', 'K'],
          [
            LGate(
              '1',
              GateKind.block,
              ['J', 'C', 'K'],
              ['Q', '¬Q'],
              1.2,
              .1,
              stateSize: 2,
              label: 'JK',
              inNames: const ['J', '>', 'K'],
              outNames: const ['Q', '¬Q'],
              fn: (i, s) {
                if (risingEdge(i[1], s)) s[1] = i[0] && s[1] == 0 || !i[2] && s[1] == 1 ? 1 : 0;
                return [s[1] == 1, s[1] == 0];
              },
            ),
          ],
          ['Q', '¬Q'],
        ),
        clocked: true,
        script: _clk(const [
          {'J': true, 'K': false},
          {'J': false, 'K': false},
          {'J': false, 'K': true},
          {'J': true, 'K': true},
          {'J': true, 'K': true},
          {'J': true, 'K': true},
        ]),
        steps: (c) => [
          law('Характеристично уравнение', 'Characteristic equation', r'Q_{n+1} = J · \bar{Q} + \bar{K} · Q'),
          law('Обръщане', 'Toggle', r'J = K = 1 ⇒ Q_{n+1} = \bar{Q}'),
          _now(c),
        ],
      ),
    ],
  ),
  Entry(
    'sq.t',
    Cat.sequential,
    Level.school,
    const Tx('T тригер – делител на честота', 'T flip-flop – frequency divider'),
    const Tx(
      'Обръща изхода си при всеки такт. Изходната честота е половината от входната.',
      'Toggles its output at every clock. The output frequency is half the input frequency.',
    ),
    formula: r'f_Q = \frac{f_C}{2}',
    tags: 'делител divide by two toggle',
    src: _src,
    cond: _delay,
    uses: const Tx('Броячи, часовници.', 'Counters, clocks.'),
    demos: [
      LogicDemo(
        const Tx('Деление на 2 и на 4', 'Divide by 2 and by 4'),
        () => LogicCircuit(
          ['C'],
          [_tff('1', null, 'C', 'Q0', 'q0', 1.1, 0), _tff('2', null, 'q0', 'Q1', null, 2.3, 0, idleHigh: true)],
          ['Q0', 'Q1'],
          initial: const {'q0': true},
        ),
        clocked: true,
        script: _clk(const [{}]),
        steps: (c) => [
          law('След първия тригер', 'After the first flip-flop', r'f_0 = \frac{f_C}{2}'),
          law('След втория', 'After the second', r'f_1 = \frac{f_C}{4}'),
          _now(c),
        ],
      ),
    ],
  ),
  Entry(
    'sq.counter',
    Cat.sequential,
    Level.university,
    const Tx('Двоичен брояч', 'Binary counter'),
    const Tx('Верига от тригери брои тактовете в двоична система.', 'A chain of flip-flops counts clock pulses in binary.'),
    formula: r'n = 4 Q_2 + 2 Q_1 + Q_0',
    tags: 'асинхронен синхронен ripple synchronous',
    src: _src,
    cond: _delay,
    uses: const Tx('Часовници, таймери, адресиране.', 'Clocks, timers, addressing.'),
    demos: [
      LogicDemo(
        const Tx('Асинхронен (с пренос по верига)', 'Asynchronous (ripple)'),
        () => LogicCircuit(
          ['C'],
          [
            _tff('1', null, 'C', 'Q0', 'q0', 1.1, 0),
            _tff('2', null, 'q0', 'Q1', 'q1', 2.2, 0, idleHigh: true),
            _tff('3', null, 'q1', 'Q2', null, 3.3, 0, idleHigh: true),
          ],
          ['Q0', 'Q1', 'Q2'],
          initial: const {'q0': true, 'q1': true},
        ),
        clocked: true,
        script: _clk(const [{}]),
        steps: (c) => [
          law(
            'Число',
            'Number',
            r'n = 4 Q_2 + 2 Q_1 + Q_0',
            'Всеки тригер се задейства от предишния – промените не са едновременни.',
            'Each flip-flop is triggered by the previous one – the changes are not simultaneous.',
          ),
          _now(c, () => 'Число: ${c.number(['Q0', 'Q1', 'Q2'])}.', () => 'Number: ${c.number(['Q0', 'Q1', 'Q2'])}.'),
        ],
      ),
      LogicDemo(
        const Tx('Синхронен', 'Synchronous'),
        () => LogicCircuit(
          ['EN', 'C'],
          [
            _tff('1', 'EN', 'C', 'Q0', null, 1, 0),
            LGate('a', GateKind.and, ['EN', 'Q0'], ['t1'], 2, 1.7),
            _tff('2', 't1', 'C', 'Q1', null, 3, 1.6),
            LGate('b', GateKind.and, ['t1', 'Q1'], ['t2'], 4, 3.4),
            _tff('3', 't2', 'C', 'Q2', null, 5, 3.3),
          ],
          ['Q0', 'Q1', 'Q2'],
        ),
        clocked: true,
        script: _clk(const [
          {'EN': true},
          {'EN': true},
          {'EN': true},
          {'EN': true},
          {'EN': true},
          {'EN': false},
        ]),
        steps: (c) => [
          law(
            'Условие за обръщане',
            'Toggle condition',
            r'T_2 = E · Q_0 · Q_1',
            'Общ такт – всички изходи се сменят едновременно.',
            'Common clock – all outputs change together.',
          ),
          _now(c, () => 'Число: ${c.number(['Q0', 'Q1', 'Q2'])}.', () => 'Number: ${c.number(['Q0', 'Q1', 'Q2'])}.'),
        ],
      ),
    ],
  ),
  Entry(
    'sq.register',
    Cat.sequential,
    Level.university,
    const Tx('Регистри', 'Registers'),
    const Tx(
      'Няколко D тригера с общ такт пазят цяло число. В преместващия регистър данните минават по веригата бит по бит.',
      'Several D flip-flops with a common clock store a whole number. In a shift register the data move along bit by bit.',
    ),
    formula: r'Q_k(n+1) = Q_{k-1}(n)',
    tags: 'преместващ паралелен shift serial parallel UART SPI',
    src: _src,
    cond: _delay,
    uses: const Tx('Серийна връзка, процесори.', 'Serial links, processors.'),
    demos: [
      LogicDemo(
        const Tx('Преместващ регистър', 'Shift register'),
        () => LogicCircuit(
          ['D', 'C'],
          [_dff('1', 'D', 'Q0', 1, 0), _dff('2', 'Q0', 'Q1', 2.1, 0), _dff('3', 'Q1', 'Q2', 3.2, 0), _dff('4', 'Q2', 'Q3', 4.3, 0)],
          ['Q0', 'Q1', 'Q2', 'Q3'],
        ),
        clocked: true,
        script: _clk(const [
          {'D': true},
          {'D': false},
          {'D': true},
          {'D': true},
          {'D': false},
          {'D': false},
        ]),
        steps: (c) => [
          law(
            'Преместване',
            'Shift',
            r'Q_1 ← Q_0, Q_0 ← D',
            'При всеки такт всички битове се преместват с една позиция.',
            'At every clock all bits move by one position.',
          ),
          _now(c),
        ],
      ),
      LogicDemo(
        const Tx('Паралелен регистър', 'Parallel register'),
        () => LogicCircuit(['D0', 'D1', 'D2', 'C'], [for (var i = 0; i < 3; i++) _dff('$i', 'D$i', 'Q$i', 1.4, i * 1.9)], ['Q0', 'Q1', 'Q2']),
        clocked: true,
        script: _clk(const [
          {'D0': true, 'D1': false, 'D2': true},
          {'D0': false, 'D1': true, 'D2': true},
          {'D0': true, 'D1': true, 'D2': false},
        ]),
        steps: (c) => [
          law('Запис на цялото число', 'Storing the whole number', r'Q_k ← D_k'),
          _now(c, () => 'Съхранено: ${c.number(['Q0', 'Q1', 'Q2'])}.', () => 'Stored: ${c.number(['Q0', 'Q1', 'Q2'])}.'),
        ],
      ),
    ],
  ),
  Entry(
    'sq.memory',
    Cat.sequential,
    Level.university,
    const Tx('Памет (RAM)', 'Memory (RAM)'),
    const Tx(
      'Адресът избира клетка. При WE = 1 тактът записва данните, иначе се чете съдържанието.',
      'The address selects a cell. With WE = 1 the clock writes the data, otherwise the content is read.',
    ),
    formula: r'\v{битове} = 2^n m',
    tags: 'адрес запис четене address read write',
    src: _src,
    cond: _delay,
    limits: const Tx('Функционален модел на 4 клетки по 2 бита.', 'A functional model of 4 cells of 2 bits.'),
    uses: const Tx('Компютри, микроконтролери.', 'Computers, microcontrollers.'),
    demos: [
      LogicDemo(
        const Tx('Памет 4 × 2 бита', '4 × 2-bit memory'),
        () => LogicCircuit(
          ['A1', 'A0', 'D1', 'D0', 'WE', 'C'],
          [
            LGate(
              'm',
              GateKind.block,
              ['A1', 'A0', 'D1', 'D0', 'WE', 'C'],
              ['Q1', 'Q0'],
              1.5,
              .3,
              stateSize: 5,
              label: 'RAM 4×2',
              inNames: const ['A1', 'A0', 'D1', 'D0', 'WE', '>'],
              outNames: const ['Q1', 'Q0'],
              fn: (i, s) {
                final a = (i[0] ? 2 : 0) + (i[1] ? 1 : 0);
                if (risingEdge(i[5], s) && i[4]) s[1 + a] = (i[2] ? 2 : 0) + (i[3] ? 1 : 0);
                return [s[1 + a] & 2 != 0, s[1 + a] & 1 != 0];
              },
              info: (g) => [for (var a = 0; a < 4; a++) '$a:${g.state[1 + a].toRadixString(2).padLeft(2, '0')}'].join('  '),
            ),
          ],
          ['Q1', 'Q0'],
        ),
        clocked: true,
        table: false,
        script: _clk(const [
          {'A1': false, 'A0': false, 'D1': true, 'D0': true, 'WE': true},
          {'A0': true, 'D1': false, 'D0': true},
          {'A1': true, 'D1': true, 'D0': false},
          {'WE': false, 'A1': false, 'A0': false},
          {'A0': true},
          {'A1': true},
          {'A0': false},
        ]),
        steps: (c) => [
          law('Обем', 'Capacity', r'2^2 · 2 = 8', 'Четири клетки по два бита.', 'Four cells of two bits.'),
          law('Запис', 'Write', r'\v{WE} = 1', 'Данните се записват на фронта на такта.', 'Data are written at the clock edge.'),
          _now(c),
        ],
      ),
    ],
  ),
  Entry(
    'sq.clock',
    Cat.sequential,
    Level.university,
    const Tx('Тактов генератор', 'Clock generator'),
    const Tx(
      'Нечетен брой инвертори, свързани в кръг, няма устойчиво състояние и сам създава такт.',
      'An odd number of inverters in a ring has no stable state and produces a clock by itself.',
    ),
    formula: r'f = \frac{1}{2 N t_d}',
    tags: 'кръгов осцилатор кварц ring oscillator crystal',
    src: _src,
    cond: const Tx('Еднакво закъснение на всички инвертори.', 'Equal delay of all inverters.'),
    limits: const Tx('Реалните закъснения зависят от температурата и захранването.', 'Real delays depend on temperature and supply.'),
    uses: const Tx('Процесори, цифрови схеми.', 'Processors, digital circuits.'),
    demos: [
      SceneDemo(
        [
          p('k', 'двойки инвертори', 'inverter pairs', '', 1, 1, 7, integer: true),
          p('t_d', 'закъснение на инвертор', 'inverter delay', 'ns', 1, .05, 10, scale: 1e-9, log: true),
        ],
        [
          o('N', 'брой инвертори', 'number of inverters', '', (v) => 2 * v['k'] + 1),
          o('T', 'период', 'period', 's', (v) => 2 * v['N'] * v['t_d']),
          o('f', 'честота', 'frequency', 'Hz', (v) => 1 / v['T']),
        ],
        (v) => [
          st('Нечетен брой', 'Odd number', r'N = 2 k + 1'),
          st('Период', 'Period', r'T = 2 N t_d', 'Промяната трябва да обиколи кръга два пъти.', 'A change has to go round the ring twice.'),
          st('Честота', 'Frequency', r'f = \frac{1}{T}'),
        ],
        (s) {
          final n = s['N'].round(), q = s.t * 1.6, k = q.floor();
          // Изход на инвертор j след k закъснения: активният фронт обикаля кръга.
          bool out(int j) => ((j + (k > j ? (k - j - 1) ~/ n + 1 : 0)) % 2) == 1;
          final w = 330 / n;
          for (var j = 0; j < n; j++) {
            final x = 35 + w * j, c = out(j) ? C.green : C.line;
            final on = k % n == j;
            s.poly([Offset(x + 4, 55), Offset(x + 4 + min(26, w * .6), 70), Offset(x + 4, 85)], on ? C.yellow : C.blue, w: 2, close: true);
            s.circle(Offset(x + 8 + min(26, w * .6), 70), 3.5, on ? C.yellow : C.blue);
            s.line(Offset(x + 12 + min(26, w * .6), 70), Offset(x + w + 4, 70), c, 2.4);
            if (on) s.glow(Offset(x + 12 + min(26, w * .6) + (w - 8 - min(26, w * .6)) * (q - k), 70), 10, C.yellow);
          }
          s.poly(
            [const Offset(369, 70), const Offset(385, 70), const Offset(385, 115), const Offset(20, 115), const Offset(20, 70), const Offset(39, 70)],
            out(n - 1) ? C.green : C.line,
            w: 2.4,
          );
          final g = s.plot(const Rect.fromLTWH(45, 160, 335, 85), 0, 3, -.15, 1.25, x: 't/T', y: 'u');
          g.pts(
            [
              for (var i = 0; i < 6; i++) ...[(i / 2, i.isEven ? 1.0 : 0.0), ((i + 1) / 2, i.isEven ? 1.0 : 0.0)],
            ],
            C.green,
            w: 2.4,
          );
          g.vline(q / (2 * n) % 3, C.yellow);
          s.mid('f = ${fq(s['f'], 'Hz', 3)}', const Offset(200, 268), c: C.teal, bold: true, size: 15);
        },
        title: const Tx('Кръгов осцилатор', 'Ring oscillator'),
      ),
    ],
  ),
];

// ── Комбинационни схеми ──

LGate _fa(String a, String b, String ci, String s, String co, double x, double y) => LGate(
  'fa$s',
  GateKind.block,
  [a, b, ci],
  [s, co],
  x,
  y,
  label: 'Σ',
  inNames: const ['A', 'B', 'C'],
  outNames: const ['S', 'C'],
  fn: (i, _) {
    final n = i.where((e) => e).length;
    return [n.isOdd, n > 1];
  },
);

const _ops = ['A + B', 'A − B', 'A · B', 'A ⊕ B'];

const _seg = [0x3F, 0x06, 0x5B, 0x4F, 0x66, 0x6D, 0x7D, 0x07, 0x7F, 0x6F, 0x77, 0x7C, 0x39, 0x5E, 0x79, 0x71];

final combinational = <Entry>[
  Entry(
    'cb.halfadder',
    Cat.combinational,
    Level.school,
    const Tx('Полусуматор', 'Half adder'),
    const Tx('Събира два бита. Сумата е изключващо ИЛИ, а преносът – И.', 'Adds two bits. The sum is XOR and the carry is AND.'),
    formula: r'A + B = 2 C + S',
    tags: 'събиране пренос carry sum',
    src: _src,
    cond: _delay,
    uses: const Tx('Градивен блок на суматорите.', 'Building block of adders.'),
    demos: [
      LogicDemo(
        const Tx('Полусуматор', 'Half adder'),
        () => LogicCircuit(
          ['A', 'B'],
          [
            LGate('1', GateKind.xor, ['A', 'B'], ['S'], 1.3, 0),
            LGate('2', GateKind.and, ['A', 'B'], ['C'], 1.3, 1.6),
          ],
          ['S', 'C'],
        ),
        script: _ab,
        steps: (c) => [law('Сума', 'Sum', r'S = A ⊕ B'), law('Пренос', 'Carry', r'C = A · B'), _now(c)],
      ),
    ],
  ),
  Entry(
    'cb.fulladder',
    Cat.combinational,
    Level.school,
    const Tx('Пълен суматор', 'Full adder'),
    const Tx(
      'Събира два бита и пренос от предишния разряд. Няколко такива блока събират цели числа.',
      'Adds two bits and a carry from the previous digit. Several blocks add whole numbers.',
    ),
    formula: r'S = A ⊕ B ⊕ C_i',
    tags: 'многоразряден пренос ripple carry',
    src: _src,
    cond: _delay,
    uses: const Tx('Процесори, калкулатори.', 'Processors, calculators.'),
    demos: [
      LogicDemo(
        const Tx('От логически елементи', 'From logic gates'),
        () => LogicCircuit(
          ['A', 'B', 'Ci'],
          [
            LGate('1', GateKind.xor, ['A', 'B'], ['x'], 1, 0),
            LGate('2', GateKind.xor, ['x', 'Ci'], ['S'], 2.2, .4),
            LGate('3', GateKind.and, ['x', 'Ci'], ['p'], 2.2, 1.7),
            LGate('4', GateKind.and, ['A', 'B'], ['g'], 2.2, 3),
            LGate('5', GateKind.or, ['p', 'g'], ['Co'], 3.2, 2.3),
          ],
          ['S', 'Co'],
        ),
        script: _all(['A', 'B', 'Ci']),
        steps: (c) => [law('Сума', 'Sum', r'S = A ⊕ B ⊕ C_i'), law('Пренос', 'Carry', r'C_o = A · B + C_i · (A ⊕ B)'), _now(c)],
      ),
      LogicDemo(
        const Tx('Събиране на 3-битови числа', 'Adding 3-bit numbers'),
        () => LogicCircuit(
          ['A0', 'B0', 'A1', 'B1', 'A2', 'B2', '0'],
          [_fa('A0', 'B0', '0', 'S0', 'c1', 1, 0), _fa('A1', 'B1', 'c1', 'S1', 'c2', 2.1, 2.1), _fa('A2', 'B2', 'c2', 'S2', 'S3', 3.2, 4.2)],
          ['S0', 'S1', 'S2', 'S3'],
        ),
        table: false,
        script: [
          for (final (a, b) in [(3, 1), (5, 3), (7, 7), (2, 4)])
            {
              for (var i = 0; i < 3; i++) ...{'A$i': (a >> i) & 1 == 1, 'B$i': (b >> i) & 1 == 1},
            },
        ],
        steps: (c) {
          final a = c.number(['A0', 'A1', 'A2']), b = c.number(['B0', 'B1', 'B2']);
          return [
            law(
              'Пренос по веригата',
              'Ripple carry',
              r'C_{k+1} = A_k · B_k + C_k · (A_k ⊕ B_k)',
              'Старшите битове чакат преноса от младшите.',
              'The higher bits wait for the carry from the lower ones.',
            ),
            law('Сега', 'Now', null, '$a + $b = ${c.number(['S0', 'S1', 'S2', 'S3'])}', '$a + $b = ${c.number(['S0', 'S1', 'S2', 'S3'])}'),
          ];
        },
      ),
    ],
  ),
  Entry(
    'cb.mux',
    Cat.combinational,
    Level.school,
    const Tx('Мултиплексор', 'Multiplexer'),
    const Tx('Избира кой от няколко входа да стигне до изхода.', 'Selects which of several inputs reaches the output.'),
    formula: r'Y = D_0 · \bar{S} + D_1 · S',
    tags: 'MUX избор selector',
    src: _src,
    cond: _delay,
    uses: const Tx('Насочване на данни, споделяне на линия.', 'Data routing, line sharing.'),
    demos: [
      LogicDemo(
        const Tx('2 към 1', '2 to 1'),
        () => LogicCircuit(
          ['D0', 'D1', 'S'],
          [
            LGate('0', GateKind.not, ['S'], ['s'], 1, 2.4),
            LGate('1', GateKind.and, ['D0', 's'], ['a'], 2, 0),
            LGate('2', GateKind.and, ['D1', 'S'], ['b'], 2, 1.4),
            LGate('3', GateKind.or, ['a', 'b'], ['Y'], 3, .7),
          ],
          ['Y'],
        ),
        script: _all(['S', 'D0', 'D1']),
        steps: (c) => [
          law('Функция', 'Function', r'Y = D_0 · \bar{S} + D_1 · S'),
          _now(c, () => 'Избран е D${c['S'] ? 1 : 0}.', () => 'D${c['S'] ? 1 : 0} is selected.'),
        ],
      ),
      LogicDemo(
        const Tx('4 към 1', '4 to 1'),
        () => LogicCircuit(
          ['D0', 'D1', 'D2', 'D3', 'S1', 'S0'],
          [
            LGate('n1', GateKind.not, ['S1'], ['a'], 1, 4.3),
            LGate('n0', GateKind.not, ['S0'], ['b'], 1, 5.4),
            LGate('0', GateKind.and, ['D0', 'a', 'b'], ['p'], 2.2, 0),
            LGate('1', GateKind.and, ['D1', 'a', 'S0'], ['q'], 2.2, 1.3),
            LGate('2', GateKind.and, ['D2', 'S1', 'b'], ['r'], 2.2, 2.6),
            LGate('3', GateKind.and, ['D3', 'S1', 'S0'], ['s'], 2.2, 3.9),
            LGate('4', GateKind.or, ['p', 'q', 'r', 's'], ['Y'], 3.3, 1.9),
          ],
          ['Y'],
        ),
        table: false,
        script: const [
          {'D0': true, 'D2': true, 'S1': false, 'S0': false},
          {'S0': true},
          {'S1': true, 'S0': false},
          {'S0': true},
          {'D3': true},
        ],
        steps: (c) => [
          law('Избран вход', 'Selected input', r'k = 2 S_1 + S_0'),
          _now(c, () => 'Избран е D${c.number(['S0', 'S1'])}.', () => 'D${c.number(['S0', 'S1'])} is selected.'),
        ],
      ),
    ],
  ),
  Entry(
    'cb.demux',
    Cat.combinational,
    Level.school,
    const Tx('Демултиплексор', 'Demultiplexer'),
    const Tx('Насочва един вход към избран изход.', 'Routes one input to a selected output.'),
    formula: r'k = 2 S_1 + S_0',
    tags: 'DEMUX разпределител distributor',
    src: _src,
    cond: _delay,
    uses: const Tx('Адресиране, управление на индикатори.', 'Addressing, driving displays.'),
    demos: [
      LogicDemo(
        const Tx('1 към 4', '1 to 4'),
        () => LogicCircuit(['D', 'S1', 'S0'], _dec('D', 'S1', 'S0'), ['Y0', 'Y1', 'Y2', 'Y3']),
        script: [
          for (var k = 0; k < 4; k++) {'D': true, 'S1': k > 1, 'S0': k.isOdd},
          {'D': false},
        ],
        steps: (c) => [law('Избран изход', 'Selected output', r'k = 2 S_1 + S_0', 'Останалите изходи са 0.', 'The other outputs are 0.'), _now(c)],
      ),
    ],
  ),
  Entry(
    'cb.encoder',
    Cat.combinational,
    Level.university,
    const Tx('Кодер с приоритет', 'Priority encoder'),
    const Tx(
      'Дава номера на активния вход. Ако са няколко, печели най-старшият.',
      'Gives the number of the active input. If there are several, the highest wins.',
    ),
    formula: r'Y_0 = D_3 + D_1 · \bar{D_2}',
    tags: 'клавиатура прекъсване interrupt keyboard',
    src: _src,
    cond: _delay,
    uses: const Tx('Клавиатури, прекъсвания.', 'Keyboards, interrupts.'),
    demos: [
      LogicDemo(
        const Tx('4 към 2', '4 to 2'),
        () => LogicCircuit(
          ['D3', 'D2', 'D1', 'D0'],
          [
            LGate('1', GateKind.or, ['D3', 'D2'], ['Y1'], 3, 0),
            LGate('2', GateKind.not, ['D2'], ['n'], 1, 1.3),
            LGate('3', GateKind.and, ['n', 'D1'], ['a'], 2, 1.6),
            LGate('4', GateKind.or, ['D3', 'a'], ['Y0'], 3, 1.4),
            LGate('5', GateKind.or, ['D3', 'D2', 'D1', 'D0'], ['V'], 3, 2.9),
          ],
          ['Y1', 'Y0', 'V'],
        ),
        script: const [
          {'D0': true},
          {'D1': true},
          {'D2': true},
          {'D3': true},
          {'D3': false, 'D2': false, 'D1': false, 'D0': false},
        ],
        steps: (c) => [
          law('Старши бит', 'High bit', r'Y_1 = D_3 + D_2'),
          law('Младши бит', 'Low bit', r'Y_0 = D_3 + D_1 · \bar{D_2}'),
          law('Валидност', 'Valid', r'V = D_3 + D_2 + D_1 + D_0', 'V = 0 означава, че няма активен вход.', 'V = 0 means that no input is active.'),
          _now(c),
        ],
      ),
    ],
  ),
  Entry(
    'cb.decoder',
    Cat.combinational,
    Level.school,
    const Tx('Декодер', 'Decoder'),
    const Tx(
      'Включва точно един изход – този, чийто номер е подаден в двоичен код.',
      'Activates exactly one output – the one whose binary number is applied.',
    ),
    formula: r'Y_2 = E · A_1 · \bar{A_0}',
    tags: 'седемсегментен индикатор seven segment address',
    src: _src,
    cond: _delay,
    uses: const Tx('Избор на памет, индикатори.', 'Memory selection, displays.'),
    demos: [
      LogicDemo(
        const Tx('2 към 4 с разрешение', '2 to 4 with enable'),
        () => LogicCircuit(['E', 'A1', 'A0'], _dec('E', 'A1', 'A0'), ['Y0', 'Y1', 'Y2', 'Y3']),
        script: [
          for (var k = 0; k < 4; k++) {'E': true, 'A1': k > 1, 'A0': k.isOdd},
          {'E': false},
        ],
        steps: (c) => [law('Пример за един изход', 'Example for one output', r'Y_2 = E · A_1 · \bar{A_0}'), _now(c)],
      ),
      SceneDemo(
        [p('n', 'число', 'number', '', 5, 0, 15, integer: true)],
        [],
        (v) => [
          law(
            'Двоичен код',
            'Binary code',
            null,
            '${v['n'].round()} = ${v['n'].round().toRadixString(2).padLeft(4, '0')}₂',
            '${v['n'].round()} = ${v['n'].round().toRadixString(2).padLeft(4, '0')}₂',
          ),
          law(
            'Включени сегменти',
            'Active segments',
            null,
            [
              for (var i = 0; i < 7; i++)
                if (_seg[v['n'].round()] >> i & 1 == 1) 'abcdefg'[i],
            ].join(', '),
            [
              for (var i = 0; i < 7; i++)
                if (_seg[v['n'].round()] >> i & 1 == 1) 'abcdefg'[i],
            ].join(', '),
          ),
        ],
        (s) {
          final n = s['n'].round(), m = _seg[n];
          const o0 = Offset(285, 45), w = 70.0, h = 80.0;
          final l = [
            (o0, o0 + const Offset(w, 0)),
            (o0 + const Offset(w, 0), o0 + const Offset(w, h)),
            (o0 + const Offset(w, h), o0 + const Offset(w, 2 * h)),
            (o0 + const Offset(0, 2 * h), o0 + const Offset(w, 2 * h)),
            (o0 + const Offset(0, h), o0 + const Offset(0, 2 * h)),
            (o0, o0 + const Offset(0, h)),
            (o0 + const Offset(0, h), o0 + const Offset(w, h)),
          ];
          for (var i = 0; i < 7; i++) {
            final on = m >> i & 1 == 1;
            final (a, b) = l[i];
            final d = (b - a) / (b - a).distance * 9;
            s.line(a + d, b - d, on ? C.red : C.grid, 11);
            if (on) s.glow((a + b) / 2, 26, C.red, .35);
            final y = 45.0 + i * 27;
            s.line(Offset(185, y), Offset(240, y), on ? C.green : C.line, on ? 2.6 : 1.4);
            s.mid('abcdefg'[i], Offset(250, y), c: on ? C.red : C.dim, bold: true);
            if (on) s.glow(Offset(185 + 55 * ((s.t * .8 + i * .1) % 1), y), 8, C.green);
          }
          s.block(const Rect.fromLTWH(105, 30, 80, 195), C.blue, tr('декодер', 'decoder'));
          for (var i = 0; i < 4; i++) {
            final on = n >> i & 1 == 1, y = 60.0 + i * 42;
            s.line(Offset(50, y), Offset(105, y), on ? C.green : C.line, on ? 2.6 : 1.4);
            s.mid(on ? '1' : '0', Offset(38, y), c: on ? C.green : C.dim, bold: true, size: 15);
            s.mid('A$i', Offset(75, y - 10), c: C.dim, size: 10);
          }
        },
        title: const Tx('Седемсегментен индикатор', 'Seven-segment display'),
      ),
    ],
  ),
  Entry(
    'cb.comparator',
    Cat.combinational,
    Level.school,
    const Tx('Цифров компаратор', 'Digital comparator'),
    const Tx(
      'Сравнява две числа и казва кое е по-голямо или дали са равни.',
      'Compares two numbers and tells which is larger or whether they are equal.',
    ),
    formula: r'G = A · \bar{B}',
    tags: 'сравнение по-голямо равно greater equal',
    src: _src,
    cond: _delay,
    uses: const Tx('Процесори, автоматика.', 'Processors, automation.'),
    demos: [
      LogicDemo(
        const Tx('Сравнение на два бита', 'Comparing two bits'),
        () => LogicCircuit(
          ['A', 'B'],
          [
            LGate('1', GateKind.not, ['A'], ['a'], 1, 2.4),
            LGate('2', GateKind.not, ['B'], ['b'], 1, .4),
            LGate('3', GateKind.and, ['A', 'b'], ['A>B'], 2.1, 0),
            LGate('4', GateKind.xnor, ['A', 'B'], ['A=B'], 2.1, 1.3),
            LGate('5', GateKind.and, ['a', 'B'], ['A<B'], 2.1, 2.6),
          ],
          ['A>B', 'A=B', 'A<B'],
        ),
        script: _ab,
        steps: (c) => [
          law('По-голямо', 'Greater', r'G = A · \bar{B}'),
          law('Равно', 'Equal', r'E = \bar{A ⊕ B}'),
          law('По-малко', 'Less', r'L = \bar{A} · B'),
          _now(c),
        ],
      ),
    ],
  ),
  Entry(
    'cb.alu',
    Cat.combinational,
    Level.university,
    const Tx('Аритметично-логическо устройство (ALU)', 'Arithmetic logic unit (ALU)'),
    const Tx(
      'Извършва избраната операция с две числа. Сърцето на всеки процесор.',
      'Performs the selected operation on two numbers. The heart of every processor.',
    ),
    formula: r'A - B = A + \bar{B} + 1',
    tags: 'процесор допълнителен код two’s complement',
    src: _src,
    cond: _delay,
    limits: const Tx('3-битов функционален модел.', 'A 3-bit functional model.'),
    uses: const Tx('Процесори.', 'Processors.'),
    demos: [
      LogicDemo(
        const Tx('3-битово ALU', '3-bit ALU'),
        () => LogicCircuit(
          ['A2', 'A1', 'A0', 'B2', 'B1', 'B0', 'S1', 'S0'],
          [
            LGate(
              'alu',
              GateKind.block,
              ['A2', 'A1', 'A0', 'B2', 'B1', 'B0', 'S1', 'S0'],
              ['C', 'F2', 'F1', 'F0', 'Z'],
              1.6,
              .3,
              label: 'ALU',
              inNames: const ['A2', 'A1', 'A0', 'B2', 'B1', 'B0', 'S1', 'S0'],
              outNames: const ['C', 'F2', 'F1', 'F0', 'Z'],
              fn: (i, _) {
                int n(int k) => (i[k] ? 4 : 0) + (i[k + 1] ? 2 : 0) + (i[k + 2] ? 1 : 0);
                final a = n(0), b = n(3), f = [a + b, a + (b ^ 7) + 1, a & b, a ^ b][(i[6] ? 2 : 0) + (i[7] ? 1 : 0)];
                return [f & 8 != 0, f & 4 != 0, f & 2 != 0, f & 1 != 0, f & 7 == 0];
              },
            ),
          ],
          ['C', 'F2', 'F1', 'F0', 'Z'],
        ),
        table: false,
        script: [
          for (final (a, b, op) in [(5, 2, 0), (5, 2, 1), (5, 3, 2), (5, 3, 3), (6, 6, 1)])
            {
              for (var i = 0; i < 3; i++) ...{'A$i': a >> i & 1 == 1, 'B$i': b >> i & 1 == 1},
              'S1': op > 1,
              'S0': op.isOdd,
            },
        ],
        steps: (c) {
          final a = c.number(['A0', 'A1', 'A2']), b = c.number(['B0', 'B1', 'B2']), f = c.number(['F0', 'F1', 'F2']), op = c.number(['S0', 'S1']);
          return [
            law(
              'Избор на операция',
              'Operation select',
              r'k = 2 S_1 + S_0',
              '0: A + B, 1: A − B, 2: A · B, 3: A ⊕ B',
              '0: A + B, 1: A − B, 2: A · B, 3: A ⊕ B',
            ),
            law(
              'Изваждане',
              'Subtraction',
              r'A - B = A + \bar{B} + 1',
              'В допълнителен код; C = 1 означава, че няма заем.',
              'In two’s complement; C = 1 means no borrow.',
            ),
            law(
              'Сега',
              'Now',
              null,
              'A = $a, B = $b, ${_ops[op]} → F = $f, C = ${c['C'] ? 1 : 0}, Z = ${c['Z'] ? 1 : 0}',
              'A = $a, B = $b, ${_ops[op]} → F = $f, C = ${c['C'] ? 1 : 0}, Z = ${c['Z'] ? 1 : 0}',
            ),
          ];
        },
      ),
    ],
  ),
  Entry(
    'cb.cpu',
    Cat.combinational,
    Level.university,
    const Tx('Микропроцесор', 'Microprocessor'),
    const Tx(
      'Повтаря три действия: извлича команда от паметта, разпознава я и я изпълнява.',
      'Repeats three actions: fetches an instruction from memory, decodes it and executes it.',
    ),
    formula: r'S = \frac{N (N + 1)}{2}',
    tags: 'команда програма регистър fetch decode execute CPU',
    src: _src,
    cond: const Tx(
      'Опростен учебен процесор с два регистъра и седем команди.',
      'A simplified teaching processor with two registers and seven instructions.',
    ),
    limits: const Tx('Функционален модел. Не е емулация на реален процесор.', 'A functional model. It does not emulate a real processor.'),
    uses: const Tx('Компютри, телефони, уреди.', 'Computers, phones, appliances.'),
    demos: [
      SceneDemo(
        [p('N', 'сборът от 1 до N', 'sum from 1 to N', '', 4, 1, 15, integer: true)],
        [
          o('S', 'резултат', 'result', '', (v) => v['N'] * (v['N'] + 1) / 2),
          o('k', 'изпълнени команди', 'executed instructions', '', (v) => 3 * v['N'] + 4),
        ],
        (v) => [
          law(
            'Извличане',
            'Fetch',
            r'\v{IR} ← \t{M}[\v{PC}]',
            'Командата се копира от паметта, а PC сочи следващата.',
            'The instruction is copied from memory and PC points to the next.',
          ),
          law(
            'Разпознаване',
            'Decode',
            null,
            'Управляващото устройство избира операцията и регистрите.',
            'The control unit selects the operation and registers.',
          ),
          law(
            'Изпълнение',
            'Execute',
            null,
            'ALU изчислява и записва резултата в регистър A или B.',
            'The ALU computes and stores the result in register A or B.',
          ),
          st('Проверка на резултата', 'Checking the result', r'S = \frac{N (N + 1)}{2}'),
          st('Общ брой команди', 'Instruction count', r'k = 3 N + 4'),
        ],
        _cpu,
      ),
    ],
  ),
  Entry(
    'cb.mcu',
    Cat.combinational,
    Level.university,
    const Tx('Микроконтролер', 'Microcontroller'),
    const Tx(
      'Процесор, памет и входно-изходни устройства в един чип. АЦП отчита датчика. ШИМ е изчислена отделно по идеалната температура.',
      'Processor, memory and peripherals on one chip. The ADC reads the sensor. Fan PWM is calculated separately from ideal temperature.',
    ),
    formula: r'n = \t{clamp}(\t{⌊}\frac{U}{U_r} 2^{10}\t{⌋},0,1023)',
    tags: 'Arduino АЦП ШИМ ADC PWM embedded',
    src: ['mano', 'aoe:15'],
    cond: const Tx('10-битов АЦП с опорно напрежение 5 V; датчик 10 mV/°C.', '10-bit ADC with a 5 V reference; 10 mV/°C sensor.'),
    limits: const Tx(
      'Функционален модел. Не е емулация на реален микроконтролер.',
      'A functional model. It does not emulate a real microcontroller.',
    ),
    uses: const Tx('Уреди, автомобили, роботи.', 'Appliances, cars, robots.'),
    demos: [
      SceneDemo(
        [
          p('T', 'температура', 'temperature', '°C', 42, 0, 100),
          p('T_1', 'праг за включване', 'switch-on threshold', '°C', 30, 10, 50),
          p('T_2', 'пълна мощност при', 'full power at', '°C', 60, 55, 90),
        ],
        [
          o('U', 'напрежение на датчика', 'sensor voltage', 'V', (v) => .01 * v['T']),
          o('n', 'код от АЦП', 'ADC code', '', (v) => adcCode(v['U'], 5, 10)),
          o('D', 'запълване на ШИМ', 'PWM duty cycle', '', (v) => ((v['T'] - v['T_1']) / (v['T_2'] - v['T_1'])).clamp(0.0, 1.0).toDouble()),
        ],
        (v) => [
          st('Напрежение на датчика', 'Sensor voltage', r'U = 0.01 T'),
          law('Код от АЦП', 'ADC code', r'n = \t{⌊}\frac{U}{5} 1024\t{⌋}', 'n = ${v['n'].round()}', 'n = ${v['n'].round()}'),
          v['T'] <= v['T_1']
              ? law('Под прага', 'Below the threshold', r'T ≤ T_1 ⇒ D = 0')
              : v['T'] >= v['T_2']
              ? law('Над горната граница', 'Above the upper limit', r'T ≥ T_2 ⇒ D = 1')
              : st('Запълване на ШИМ', 'PWM duty cycle', r'D = \frac{T - T_1}{T_2 - T_1}'),
        ],
        (s) {
          final d = s['D'], ph = (s.t / 1.2).floor() % 4;
          s.rect(const Rect.fromLTWH(105, 35, 160, 200), const Color(0xFF14305A), fill: true, round: 6);
          s.rect(const Rect.fromLTWH(105, 35, 160, 200), C.blue, w: 1.6, round: 6);
          for (var i = 0; i < 8; i++) {
            s.rect(Rect.fromLTWH(95, 50.0 + i * 23, 10, 8), C.steel, fill: true);
            s.rect(Rect.fromLTWH(265, 50.0 + i * 23, 10, 8), C.steel, fill: true);
          }
          final l = ['n = adc()', 'T = n·500/1024', 'D = f(T)', 'pwm(D)'];
          for (var i = 0; i < 4; i++) {
            if (i == ph) s.rect(Rect.fromLTWH(115, 58.0 + i * 26, 140, 21), C.teal.withValues(alpha: .4), fill: true, round: 4);
            s.text('${i + 1}  ${l[i]}', Offset(122, 68.0 + i * 26), size: 12, c: i == ph ? C.text : C.dim, bold: i == ph);
          }
          s.mid('n = ${s['n'].round()}', const Offset(185, 180), c: C.yellow, bold: true, size: 13);
          s.mid('D = ${fmt(d * 100, 3)} %', const Offset(185, 202), c: C.green, bold: true, size: 13);
          // Датчик
          s.rect(const Rect.fromLTWH(38, 60, 14, 90), C.dim, w: 1.6, round: 7);
          s.rect(Rect.fromLTWH(41, 147 - .8 * s['T'], 8, .8 * s['T']), C.red, fill: true, round: 3);
          s.circle(const Offset(45, 156), 11, C.red, fill: true);
          s.mid('${fmt(s['T'], 3)} °C', const Offset(45, 185), bold: true, size: 12);
          s.poly(const [Offset(56, 100), Offset(75, 100), Offset(75, 77), Offset(95, 77)], C.yellow, w: 2);
          if (ph == 0) s.glow(Offset(56 + 39 * (s.t / 1.2 % 1), s.t / 1.2 % 1 < .5 ? 100 : 77), 9, C.yellow);
          // Вентилатор
          const o0 = Offset(335, 120);
          s.line(const Offset(275, 77), const Offset(305, 95), C.green, 2);
          s.circle(o0, 42, C.dim, w: 2);
          final a = s.t * 9 * d;
          for (var i = 0; i < 4; i++) {
            final b = a + i * pi / 2;
            s.poly(
              [o0, o0 + Offset(cos(b), sin(b)) * 36, o0 + Offset(cos(b + .55), sin(b + .55)) * 34],
              C.teal.withValues(alpha: .7),
              fill: true,
              close: true,
            );
          }
          s.circle(o0, 6, C.steel, fill: true);
          final g = s.plot(const Rect.fromLTWH(290, 195, 95, 38), 0, 3, 0, 1.2);
          g.pts(
            [
              for (var i = 0; i < 3; i++) ...[
                (i.toDouble(), d > 0 ? 1.0 : 0.0),
                (i + d, d > 0 ? 1.0 : 0.0),
                (i + d, d < 1 ? 0.0 : 1.0),
                (i + 1.0, d < 1 ? 0.0 : 1.0),
              ],
            ],
            C.green,
            w: 2,
          );
          s.caption(tr('Програмата се повтаря непрекъснато', 'The program repeats continuously'));
        },
      ),
    ],
  ),
];

List<LGate> _dec(String e, String a1, String a0) => [
  LGate('n1', GateKind.not, [a1], ['a'], 1, 1.5),
  LGate('n0', GateKind.not, [a0], ['b'], 1, 2.8),
  for (var k = 0; k < 4; k++) LGate('$k', GateKind.and, [e, k > 1 ? a1 : 'a', k.isOdd ? a0 : 'b'], ['Y$k'], 2.4, k * 1.25),
];

const _prog = ['LDI A, 0', 'LDI B, N', 'ADD A, B', 'DEC B', 'JNZ 2', 'OUT A', 'HLT'];

/// Състояние на учебния процесор след дадени изпълнени команди.
({int pc, int a, int b, bool z, int out, bool halt}) cpuState(int n, int done) {
  var pc = 0, a = 0, b = 0, out = -1, z = false, halt = false;
  for (var i = 0; i < done && !halt; i++) {
    final op = pc++;
    switch (op) {
      case 0:
        a = 0;
      case 1:
        b = n;
      case 2:
        a += b;
        z = a == 0;
      case 3:
        b--;
        z = b == 0;
      case 4:
        if (!z) pc = 2;
      case 5:
        out = a;
      case 6:
        halt = true;
    }
  }
  return (pc: pc, a: a, b: b, z: z, out: out, halt: halt);
}

void _cpu(Pen s) {
  const slot = .5;
  final n = s['N'].round(), total = (s['k'] * 3 + 6).round(), q = (s.t / slot) % total, i = q.floor(), k = i ~/ 3, ph = i % 3, u = q - i;
  final x = cpuState(n, k), y = cpuState(n, k + 1), pc = x.pc, end = x.halt, ex = ph == 2 && u > .5 ? y : x;
  s.rect(const Rect.fromLTWH(12, 28, 118, 216), C.bg2, fill: true, round: 5);
  s.mid(tr('памет', 'memory'), const Offset(71, 18), c: C.dim);
  for (var j = 0; j < 7; j++) {
    final on = !end && j == pc, yy = 45.0 + j * 29;
    if (on) s.rect(Rect.fromLTWH(16, yy - 12, 110, 24), C.teal.withValues(alpha: .35), fill: true, round: 4);
    s.text('$j   ${_prog[j].replaceAll(', N', ', $n')}', Offset(24, yy), size: 12, c: on ? C.text : C.dim, bold: on);
  }
  void box(Rect r, String t, String v, Color c, bool on) {
    s.rect(r, c.withValues(alpha: on ? .4 : .12), fill: true, round: 5);
    s.rect(r, c, w: on ? 2.4 : 1.2, round: 5);
    s.mid(t, Offset(r.center.dx, r.top + 11), size: 10, c: C.dim);
    s.mid(v, Offset(r.center.dx, r.center.dy + 7), size: 14, bold: true);
  }

  final f = !end && ph == 0, d = !end && ph == 1, e = !end && ph == 2, op = min(pc, 6).round();
  final alu = op == 2 || op == 3;
  box(const Rect.fromLTWH(160, 28, 70, 44), 'PC', '${end ? 7 : (f ? pc : pc + 1)}', C.blue, f);
  box(const Rect.fromLTWH(160, 96, 100, 44), 'IR', f && u < .8 || end ? '—' : _prog[op].replaceAll(', N', ', $n'), C.violet, f || d);
  box(const Rect.fromLTWH(160, 166, 100, 48), tr('управление', 'control'), d ? tr('избор', 'select') : '•', C.pink, d);
  box(const Rect.fromLTWH(290, 28, 94, 44), 'A', '${ex.a}', C.orange, e && (op == 0 || op == 2 || op == 5));
  box(const Rect.fromLTWH(290, 84, 94, 44), 'B', '${ex.b}', C.orange, e && (op == 1 || op == 3 || op == 2));
  box(
    const Rect.fromLTWH(290, 140, 94, 48),
    'ALU',
    op == 2
        ? 'A + B'
        : op == 3
        ? 'B − 1'
        : '—',
    C.green,
    e && alu,
  );
  box(const Rect.fromLTWH(290, 200, 94, 44), 'OUT', ex.out < 0 ? '—' : '${ex.out}', C.yellow, e && op == 5);
  s.mid('Z = ${ex.z ? 1 : 0}', const Offset(210, 232), c: ex.z ? C.green : C.dim, bold: true, size: 13);
  void go(List<Offset> l, Color c) {
    s.poly(l, c.withValues(alpha: .6), w: 1.6);
    var len = 0.0;
    for (var j = 1; j < l.length; j++) {
      len += (l[j] - l[j - 1]).distance;
    }
    var r = len * u;
    for (var j = 1; j < l.length; j++) {
      final w = (l[j] - l[j - 1]).distance;
      if (r <= w) return s.glow(Offset.lerp(l[j - 1], l[j], w == 0 ? 0 : r / w)!, 11, c, .95);
      r -= w;
    }
  }

  if (f) go([Offset(126, 45.0 + op * 29), Offset(145, 45.0 + op * 29), const Offset(145, 118), const Offset(160, 118)], C.teal);
  if (d) go(const [Offset(210, 140), Offset(210, 166)], C.violet);
  if (e) {
    go(
      alu
          ? const [Offset(260, 190), Offset(276, 190), Offset(276, 164), Offset(290, 164)]
          : [
              const Offset(260, 190),
              const Offset(276, 190),
              Offset(
                276,
                op == 0
                    ? 50
                    : op == 1
                    ? 106
                    : 222,
              ),
              Offset(
                290,
                op == 0
                    ? 50
                    : op == 1
                    ? 106
                    : 222,
              ),
            ],
      C.pink,
    );
  }
  s.caption(
    end
        ? tr('Програмата завърши: сборът е ${s['S'].round()}', 'The program has ended: the sum is ${s['S'].round()}')
        : [tr('1. Извличане', '1. Fetch'), tr('2. Разпознаване', '2. Decode'), tr('3. Изпълнение', '3. Execute')][ph],
  );
}
