import '../digital/display.dart';

import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../app/app_state.dart';
import '../core/tx.dart';
import '../digital/board.dart';
import '../digital/logic.dart';
import '../storage/store.dart';
import '../visualizations/palette.dart';

class LogicLab extends StatefulWidget {
  const LogicLab({super.key});
  @override
  State<LogicLab> createState() => _LogicLabState();
}

class _LogicLabState extends State<LogicLab> {
  Board board = Board();
  final undo = <Board>[], redo = <Board>[];
  final traces = <Map<String, bool>>[];
  LogicCircuit? circuit;
  Timer? clock;
  bool saving = false;
  static const key = 'logic/boards';
  late final store = AppState.read(context).store;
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
    circuit = board.floating == null ? board.compile() : null;
    sample();
  }

  void sample() {
    final c = circuit;
    if (c == null) return;
    if (c.oscillates) {
      pause();
      return;
    }
    traces.add(Map.of(c.nets));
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
    final c = circuit!;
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
      final existing = store.read(key) ?? <Object?>[];
      if (existing is! List) throw const FormatException();
      final next = [...existing, board.json()];
      await store.write(key, next);
      if (mounted) message(store is MemoryStore ? t('Само в паметта', 'Memory only') : '${t('Запазено', 'Saved')} #${next.length}');
    } on Object {
      if (mounted) message(t('Неуспешен запис', 'Save failed'));
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  Future<void> open() async {
    final list = store.read(key);
    if (list is! List || list.isEmpty) {
      message(t('Няма достъпни записи', 'No available saves'));
      return;
    }
    final k = await choose({for (var i = list.length - 1; i >= 0; i--) '$i': '${t('Схема', 'Circuit')} #${i + 1}'});
    if (k == null || !mounted) return;
    try {
      change(Board.read(list[int.parse(k)]));
    } on Object {
      message(t('Непознат или повреден запис', 'Unknown or damaged save'));
    }
  }

  String value(String n) => circuit == null || circuit!.oscillates
      ? '?'
      : circuit![n]
      ? '1'
      : '0';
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
                      top: v[n] == true ? const BorderSide(color: C.yellow, width: 2) : BorderSide.none,
                      bottom: v[n] == true ? BorderSide.none : const BorderSide(color: C.yellow, width: 2),
                      left: index > 0 && traces[index - 1][n] != v[n] ? const BorderSide(color: C.yellow) : BorderSide.none,
                    ),
                  ),
                ),
            ],
          ),
      ],
    ),
  );
  @override
  Widget build(BuildContext context) {
    final ready = circuit != null && !circuit!.oscillates;
    return Scaffold(
      appBar: AppBar(
        title: Text(t('Цифрова схема', 'Logic circuit')),
        actions: [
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
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(14),
                children: [
                  Text(
                    t(
                      'Изберете източник за всеки вход. Една стъпка обръща CLK. Всеки от последните 16 отчета е след установяване. Редакцията нулира състоянието.',
                      'Choose a source per pin. A step toggles CLK. Each of the last 16 samples follows settling. Edits reset state.',
                    ),
                  ),
                  if (board.blocks.isEmpty) FilledButton(onPressed: add, child: Text(t('Изберете логически блок', 'Choose a logic block'))),
                  if (board.floating != null)
                    Text('${t('Свободен вход', 'Floating input')} ${board.floating}', style: const TextStyle(color: C.orange)),
                  if (circuit?.oscillates == true)
                    Text(
                      t('Няма установяване за 60 закъснения. Проверете обратните връзки.', 'No settling within 60 delays. Check feedback.'),
                      style: const TextStyle(color: C.red),
                    ),
                  if (ready) ...[
                    Wrap(
                      spacing: 6,
                      children: [for (final n in Board.inputs.skip(3)) FilterChip(label: Text(n), selected: circuit![n], onSelected: (_) => flip(n))],
                    ),
                    probe('CLK'),
                    Text('${t('Последно закъснение', 'Last delay')} = ${circuit!.depth} Δt'),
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
                            if (ready && b.type.startsWith('display.')) display(b),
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
