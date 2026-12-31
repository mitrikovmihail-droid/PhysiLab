import '../digital/display.dart';
import '../digital/packages.dart';

import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../app/app_state.dart';
import '../core/tx.dart';
import '../digital/board.dart';
import '../digital/four_state.dart';
import '../digital/logic.dart';
import '../visualizations/palette.dart';
import 'logic_canvas.dart';

class LogicLab extends StatefulWidget {
  const LogicLab({super.key});
  @override
  State<LogicLab> createState() => _LogicLabState();
}

class _LogicLabState extends State<LogicLab> {
  Board board = Board();
  final undo = <Board>[], redo = <Board>[];
  final traces = <Map<String, String>>[];
  LogicCircuit? circuit;

  /// Симулация с нива 0, 1, X и Z; null в двоичния режим.
  FourState? four;
  bool _four = false, _drawing = false;
  bool get _multi => _four || board.fourState;
  Timer? clock;
  bool saving = false;
  late final app = AppState.read(context);
  String t(String bg, String en) => Tx(bg, en).s;
  @override
  void dispose() {
    clock?.cancel();
    super.dispose();
  }

  void pause() {
    clock?.cancel();
    clock = null;
  }

  void reset() {
    pause();
    traces.clear();
    four = _multi && board.blocks.isNotEmpty ? FourState(board) : null;
    circuit = !_multi && board.floating == null ? board.compile() : null;
    sample();
  }

  void sample() {
    final f = four;
    if (f != null) {
      traces.add({for (final e in f.nets.entries) e.key: e.value.text});
      if (traces.length > 16) traces.removeAt(0);
      return;
    }
    final c = circuit;
    if (c == null) return;
    if (c.oscillates) {
      pause();
      return;
    }
    traces.add({for (final e in c.nets.entries) e.key: e.value ? '1' : '0'});
    if (traces.length > 16) traces.removeAt(0);
  }

  void change(Board next, {bool remember = true}) => setState(() {
    if (remember) {
      undo.add(board);
      redo.clear();
      if (undo.length > 64) undo.removeAt(0);
    }
    board = next;
    reset();
  });
  void flip(String net) => setState(() {
    final f = four;
    if (f != null) {
      // Тактът е двоичен; останалите входове обхождат 0 → 1 → X → Z.
      f.apply({net: net == 'CLK' ? L4.of(f[net] != L4.one) : nextLevel(f[net])});
      sample();
      return;
    }
    final c = circuit;
    if (c == null) return;
    c.apply({net: !c[net]});
    sample();
  });
  void message(String text) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  Future<String?> choose(Map<String, String> items) {
    setState(pause);
    return showModalBottomSheet<String>(
      context: context,
      builder: (ctx) => SafeArea(
        child: ListView(
          children: [for (final e in items.entries) ListTile(title: Text(e.value), onTap: () => Navigator.pop(ctx, e.key))],
        ),
      ),
    );
  }

  Future<void> add() async {
    final k = await choose({for (final e in Module.all.entries) e.key: e.value.title.s});
    if (k != null && mounted) change(board.add(k));
  }

  Future<void> wire(Block b, String pin) async {
    final n = await choose({for (final s in board.signals) s: 'B${b.id} · $pin ← $s'});
    if (n != null && mounted) change(board.connect(b.id, pin, n));
  }

  Future<void> save() async {
    setState(() {
      pause();
      saving = true;
    });
    try {
      final count = await app.saveBoard(board);
      if (mounted) message(app.temporary ? t('Само в паметта', 'Memory only') : '${t('Запазено', 'Saved')} #$count');
    } on Object {
      if (mounted) message(t('Неуспешен запис', 'Save failed'));
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  Future<void> open() async {
    try {
      final count = app.boardCount;
      if (count == 0) {
        message(t('Няма достъпни записи', 'No available saves'));
        return;
      }
      final k = await choose({for (var i = count - 1; i >= 0; i--) '$i': '${t('Схема', 'Circuit')} #${i + 1}'});
      if (k == null || !mounted) return;
      change(app.boardAt(int.parse(k)));
    } on Object {
      message(t('Непознат или повреден запис', 'Unknown or damaged save'));
    }
  }

  String value(String n) => four != null
      ? four![n].text
      : circuit == null || circuit!.oscillates
      ? '?'
      : circuit![n]
      ? '1'
      : '0';
  Widget packageNote(Block b) {
    final ic = packages.singleWhere((p) => b.type == 'ic.${p.id}');
    final level = switch (ic.family) {
      'HCT' => t('захранване 4,5…5,5 V, прагове 0,8 / 2 V', 'supply 4.5…5.5 V, thresholds 0.8 / 2 V'),
      'HC' when ic.id == '74HC14' => t(
        'захранване 2…6 V, хистерезис: U_T+ 1,55…3,13 V, U_T− 0,9…2,45 V при 4,5 V',
        'supply 2…6 V, hysteresis: V_T+ 1.55…3.13 V, V_T− 0.9…2.45 V at 4.5 V',
      ),
      'HC' => t('захранване 2…6 V, прагове 1,35 / 3,15 V при 4,5 V', 'supply 2…6 V, thresholds 1.35 / 3.15 V at 4.5 V'),
      'CMOS' when ic.id == 'CD4069' => t('захранване 3…18 V, прагове 2 / 8 V при 10 V', 'supply 3…18 V, thresholds 2 / 8 V at 10 V'),
      'CMOS' => t('захранване 3…18 V, прагове 1,5 / 3,5 V при 5 V', 'supply 3…18 V, thresholds 1.5 / 3.5 V at 5 V'),
      _ => '',
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (ic.pins > 0) Text('${ic.power} · $level'),
        if (ic.doc.isNotEmpty) Text(t('Изводи и функция по TI ${ic.doc}.', 'Pins and function per TI ${ic.doc}.')),
        Text(
          t(
            'Моделът работи с нива 0/1 и единично закъснение. Праговете са само за справка.',
            'The model uses 0/1 levels and unit delays. Thresholds are for reference only.',
          ),
        ),
        if (ic.id == '74HC75')
          Text(
            t(
              'За „74HC77“ не е намерен документ на Texas Instruments. 74HC75 е документираният корпус със същите четири ключалки и допълнителни инверсни изходи.',
              'No Texas Instruments document was found for “74HC77”. 74HC75 is the documented package with the same four latches plus inverted outputs.',
            ),
          ),
        if (ic.id == 'CD4013' || ic.id == '74HC74')
          Text(
            t(
              'S и R заедно са забранени. След тях приложете еднозначно нулиране.',
              'Simultaneous set and reset are forbidden. Apply a valid reset afterwards.',
            ),
          ),
      ],
    );
  }

  Widget display(Block b) {
    final panel = Panel.values.byName(b.type.split('.').last);
    final state = circuit!.gates.singleWhere((g) => g.id == b.out('screen')).state;
    final bits = panel.visible(state);
    return Column(
      children: [
        CustomPaint(size: const Size(160, 100), painter: _ScreenPainter(panel, bits)),
        if (!panel.memory) Text('I = ${panel.milliamps(bits).toStringAsFixed(2)} mA · 5 V / 330 Ω'),
        if (state[3] == 1) Text(t('Невалидна команда или адрес', 'Invalid command or address')),
      ],
    );
  }

  Widget probe(String n) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Wrap(
      spacing: 12,
      children: [
        Text(
          '$n = ${value(n)}',
          style: const TextStyle(fontWeight: FontWeight.bold, color: C.teal),
        ),
        if (traces.isNotEmpty)
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final (index, v) in traces.indexed)
                Container(
                  width: 11,
                  height: 22,
                  decoration: BoxDecoration(
                    border: Border(
                      top: v[n] == '1' || v[n] == 'X' ? const BorderSide(color: C.yellow, width: 2) : BorderSide.none,
                      bottom: v[n] == '1' || v[n] == 'Z' ? BorderSide.none : const BorderSide(color: C.yellow, width: 2),
                      left: index > 0 && traces[index - 1][n] != v[n] ? const BorderSide(color: C.yellow) : BorderSide.none,
                    ),
                  ),
                  alignment: Alignment.center,
                  child: v[n] == 'X' || v[n] == 'Z' ? Text(v[n]!, style: TextStyle(fontSize: 9, color: levelColor(v[n]!))) : null,
                ),
            ],
          ),
      ],
    ),
  );
  @override
  Widget build(BuildContext context) {
    final ready = four != null || circuit != null && !circuit!.oscillates;
    return Scaffold(
      appBar: AppBar(
        title: Text(t('Цифрова схема', 'Logic circuit')),
        actions: [
          IconButton(
            tooltip: _drawing ? t('Списък', 'List') : t('Чертеж', 'Drawing'),
            onPressed: board.blocks.isEmpty ? null : () => setState(() => _drawing = !_drawing),
            icon: Icon(_drawing ? Icons.view_list_rounded : Icons.schema_outlined),
          ),
          IconButton(
            tooltip: t('Запази копие', 'Save copy'),
            onPressed: saving || board.blocks.isEmpty ? null : save,
            icon: const Icon(Icons.save_outlined),
          ),
          IconButton(tooltip: t('Отвори', 'Open'), onPressed: saving ? null : open, icon: const Icon(Icons.folder_open_rounded)),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Wrap(
              alignment: WrapAlignment.center,
              children: [
                IconButton(
                  tooltip: t('Добави блок', 'Add block'),
                  onPressed: board.blocks.length < 64 ? add : null,
                  icon: const Icon(Icons.add_circle_outline_rounded),
                ),
                IconButton(
                  tooltip: t('Отмени', 'Undo'),
                  onPressed: undo.isEmpty
                      ? null
                      : () {
                          redo.add(board);
                          change(undo.removeLast(), remember: false);
                        },
                  icon: const Icon(Icons.undo_rounded),
                ),
                IconButton(
                  tooltip: t('Върни', 'Redo'),
                  onPressed: redo.isEmpty
                      ? null
                      : () {
                          undo.add(board);
                          change(redo.removeLast(), remember: false);
                        },
                  icon: const Icon(Icons.redo_rounded),
                ),
                IconButton(
                  tooltip: t('Такт / пауза', 'Clock / pause'),
                  onPressed: !ready
                      ? null
                      : () => setState(() {
                          if (clock != null) {
                            pause();
                          } else {
                            clock = Timer.periodic(const Duration(milliseconds: 500), (_) => flip('CLK'));
                          }
                        }),
                  icon: Icon(clock == null ? Icons.play_arrow_rounded : Icons.pause_rounded),
                ),
                IconButton(
                  tooltip: t('Половин период', 'Half cycle'),
                  onPressed: !ready || clock != null ? null : () => flip('CLK'),
                  icon: const Icon(Icons.skip_next_rounded),
                ),
                IconButton(tooltip: t('Нулирай', 'Reset'), onPressed: () => setState(reset), icon: const Icon(Icons.replay_rounded)),
              ],
            ),
            if (_drawing && board.blocks.isNotEmpty)
              Expanded(
                child: LogicCanvas(
                  board,
                  value: value,
                  onWire: (id, pin, net) => change(board.connect(id, pin, net)),
                  onInput: (n) => const {'0', '1'}.contains(n) ? null : flip(n),
                  onMove: (id, x, y) => setState(() {
                    // Мястото не влияе на симулацията и не я нулира.
                    undo.add(board);
                    redo.clear();
                    if (undo.length > 64) undo.removeAt(0);
                    board = board.move(id, x, y);
                  }),
                ),
              )
            else
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.all(14),
                  children: [
                    if (board.blocks.isNotEmpty)
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(t('Четири нива: 0, 1, X, Z', 'Four levels: 0, 1, X, Z')),
                        subtitle: Text(
                          t(
                            'X е неизвестно ниво, Z е изключен изход или свободен вход.',
                            'X is an unknown level, Z a disabled output or an open input.',
                          ),
                        ),
                        value: _multi,
                        onChanged: board.fourState
                            ? null
                            : (v) => setState(() {
                                _four = v;
                                reset();
                              }),
                      ),
                    Text(
                      t(
                        'Изберете източник за всеки вход. Една стъпка обръща CLK. Всеки от последните 16 отчета е след установяване. Редакцията нулира състоянието.',
                        'Choose a source per pin. A step toggles CLK. Each of the last 16 samples follows settling. Edits reset state.',
                      ),
                    ),
                    if (board.blocks.isEmpty) FilledButton(onPressed: add, child: Text(t('Изберете логически блок', 'Choose a logic block'))),
                    if (board.floating != null && !_multi)
                      Text('${t('Свободен вход', 'Floating input')} ${board.floating}', style: const TextStyle(color: C.orange)),
                    if (circuit?.oscillates == true)
                      Text(
                        t('Няма установяване за 60 закъснения. Проверете обратните връзки.', 'No settling within 60 delays. Check feedback.'),
                        style: const TextStyle(color: C.red),
                      ),
                    if (ready) ...[
                      Wrap(
                        spacing: 6,
                        children: [
                          for (final n in Board.inputs.skip(3))
                            FilterChip(label: Text(four == null ? n : '$n = ${value(n)}'), selected: value(n) == '1', onSelected: (_) => flip(n)),
                        ],
                      ),
                      probe('CLK'),
                      if (circuit != null) Text('${t('Последно закъснение', 'Last delay')} = ${circuit!.depth} Δt'),
                    ],
                    for (final b in board.blocks)
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(child: Text('B${b.id} · ${b.module.title.s}')),
                                  IconButton(
                                    tooltip: t('Премахни', 'Remove'),
                                    onPressed: () => change(board.remove(b.id)),
                                    icon: const Icon(Icons.delete_outline_rounded),
                                  ),
                                ],
                              ),
                              Wrap(
                                children: [
                                  for (final pin in b.model.inputs)
                                    TextButton(onPressed: () => wire(b, pin), child: Text('$pin ← ${b.links[pin] ?? '…'}')),
                                ],
                              ),
                              if (b.type.startsWith('ic.')) packageNote(b),
                              if (b.type == 'bus2')
                                Text(
                                  t(
                                    'Четете DATA само при VALID=1. Z означава свободна шина, X означава конфликт.',
                                    'Use DATA only when VALID=1. Z indicates a floating bus and X a conflict.',
                                  ),
                                ),
                              if (circuit != null && ready && b.type.startsWith('display.')) display(b),
                              for (final n in b.outputs) probe(n),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _ScreenPainter extends CustomPainter {
  _ScreenPainter(this.panel, this.bits);
  final Panel panel;
  final int bits;
  @override
  void paint(Canvas canvas, Size size) => panel.paint(canvas, Offset.zero & size, bits);
  @override
  bool shouldRepaint(_ScreenPainter old) => old.bits != bits || old.panel != panel;
}
