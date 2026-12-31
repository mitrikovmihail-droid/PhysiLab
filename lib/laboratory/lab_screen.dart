import 'logic_lab.dart';
import 'routing_picker.dart';

import 'package:material_ui/material_ui.dart';

import '../app/app_state.dart';
import '../app/theme.dart';
import '../core/format.dart';
import '../core/tx.dart';
import '../electronics/component_tester.dart';
import '../electronics/parts.dart';
import '../electronics/schematic.dart';
import '../features/demo/panels.dart';
import '../features/demo/session.dart';
import '../shared/section_art.dart';
import '../shared/widgets.dart';
import '../visualizations/palette.dart';
import '../visualizations/scope_painter.dart';
import 'lab_canvas.dart';
import 'lab_model.dart';
import 'lab_tools.dart';

const _groupNames = {
  PartGroup.supply: Tx('Захранване', 'Supply'),
  PartGroup.passive: Tx('Пасивни', 'Passive'),
  PartGroup.semiconductor: Tx('Полупроводници', 'Semiconductors'),
  PartGroup.protection: Tx('Ключове и защита', 'Switches, protection'),
  PartGroup.electromech: Tx('Електромеханични', 'Electromechanical'),
  PartGroup.analog: Tx('Аналогови', 'Analogue'),
  PartGroup.meter: Tx('Измервателни', 'Meters'),
};

/// Виртуална лаборатория: свободно сглобяване и изпитване на схеми.
class LabScreen extends StatefulWidget {
  const LabScreen({super.key, this.initial, this.title, this.tranHint});

  /// Копие на готов опит; оригиналът никога не се променя.
  final Schematic? initial;
  final String? title;
  final double? tranHint;
  @override
  State<LabScreen> createState() => _LabScreenState();
}

class _LabScreenState extends State<LabScreen> {
  late final LabModel m = LabModel(initial: widget.initial, tranHint: widget.tranHint);
  final _frame = ValueNotifier(0);
  final _canvas = GlobalKey<LabCanvasState>();
  bool _wiring = false, _labels = true, _loaded = false;
  String? _id;
  late String _name = widget.title ?? '';

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_loaded) return;
    _loaded = true;
    if (widget.initial != null) return;
    // Продължава от последната работна схема.
    final d = AppState.read(context).store.read('lab/draft');
    if (d is Map && d['data'] is Map) {
      try {
        m.restore((d['data'] as Map).cast<String, dynamic>());
        _id = d['id'] as String?;
        _name = d['name'] as String? ?? '';
      } on Object {
        m.open(Schematic()); // повреден запис
      }
    }
  }

  late final _store = AppState.read(context).store;
  void _draft() {
    if (widget.initial == null) {
      _store.write('lab/draft', {'id': _id, 'name': _name, 'data': m.toJson()}).catchError((Object error) {
        if (mounted && context.mounted) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted && context.mounted && ModalRoute.of(context)?.isCurrent == true) {
              _say(const Tx('Черновата не се запази.', 'Draft save failed.'));
            }
          });
        }
      });
    }
  }

  @override
  void deactivate() {
    _draft();
    super.deactivate();
  }

  @override
  void dispose() {
    m.dispose();
    _frame.dispose();
    super.dispose();
  }

  void _say(Tx t) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(t.s), duration: const Duration(seconds: 3)));

  // ── Запис и отваряне ──

  Future<void> _save({bool copy = false}) async {
    final app = AppState.read(context);
    final c = TextEditingController(text: _name.isEmpty ? const Tx('Моята схема', 'My circuit').s : _name);
    final name = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(const Tx('Запазване на схемата', 'Save the circuit').s),
        content: TextField(
          controller: c,
          autofocus: true,
          maxLength: 60,
          decoration: InputDecoration(labelText: const Tx('Име', 'Name').s),
          onSubmitted: (v) => Navigator.pop(context, v),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: Text(const Tx('Отказ', 'Cancel').s)),
          FilledButton(onPressed: () => Navigator.pop(context, c.text), child: Text(const Tx('Запази', 'Save').s)),
        ],
      ),
    );
    if (name == null || name.trim().isEmpty || !mounted) return;
    // Ново име означава нов запис; същото име обновява отворения.
    final same = !copy && _id != null && name.trim() == _name && app.circuits.any((e) => e['id'] == _id);
    if (same && !await _confirm(const Tx('Да се замени ли запазената схема?', 'Replace the saved circuit?'), const Tx('Замени', 'Replace'))) return;
    if (!mounted) return;
    try {
      final id = await app.saveCircuit(name.trim(), m.toJson(), id: same ? _id : null);
      if (!mounted) return;
      setState(() {
        _name = name.trim();
        _id = id;
      });
      _draft();
      _say(
        app.temporary
            ? const Tx('Само във временната памет. Експортирайте схемата преди изход.', 'Temporary memory only. Export before exiting.')
            : const Tx('Схемата е запазена на устройството.', 'The circuit is saved on this device.'),
      );
    } catch (_) {
      if (mounted) {
        _say(const Tx('Записът не успя. Схемата остава отворена. Опитайте отново.', 'Save failed. The circuit remains open. Please retry.'));
      }
    }
  }

  Future<void> _open() => showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (sheet) => FractionallySizedBox(
      heightFactor: .7,
      child: Builder(
        builder: (context) {
          final app = AppState.of(context);
          final l = app.circuits;
          if (l.isEmpty) {
            return EmptyState(Icons.folder_open_rounded, const Tx('Още няма запазени схеми.', 'There are no saved circuits yet.').s);
          }
          return ListView(
            children: [
              for (final e in l)
                ListTile(
                  title: Text(e['name'] as String),
                  subtitle: Text(_date(e['at'])),
                  onTap: () {
                    try {
                      m.restore((e['data'] as Map).cast<String, dynamic>());
                    } on Object {
                      _say(const Tx('Записът е повреден и не може да се отвори.', 'The record is damaged and cannot be opened.'));
                      return;
                    }
                    setState(() {
                      _id = e['id'] as String;
                      _name = e['name'] as String;
                    });
                    Navigator.pop(sheet);
                    WidgetsBinding.instance.addPostFrameCallback((_) => _canvas.currentState?.fit());
                  },
                  trailing: IconButton(
                    icon: const Icon(Icons.delete_outline_rounded),
                    tooltip: const Tx('Изтрий записа', 'Delete the record').s,
                    onPressed: () async {
                      if (await _confirm(Tx('Да се изтрие ли „${e['name']}“?', 'Delete “${e['name']}”?'), const Tx('Изтрий', 'Delete'))) {
                        try {
                          await app.deleteCircuit(e['id'] as String);
                        } catch (_) {
                          if (mounted) _say(const Tx('Изтриването не успя.', 'Could not delete the record.'));
                        }
                      }
                    },
                  ),
                ),
            ],
          );
        },
      ),
    ),
  );

  static String _date(Object? v) {
    final d = DateTime.tryParse('$v');
    String two(int x) => x.toString().padLeft(2, '0');
    return d == null ? '' : '${two(d.day)}.${two(d.month)}.${d.year}, ${two(d.hour)}:${two(d.minute)}';
  }

  Future<bool> _confirm(Tx q, Tx yes) async =>
      await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          content: Text(q.s),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context, false), child: Text(const Tx('Отказ', 'Cancel').s)),
            FilledButton(onPressed: () => Navigator.pop(context, true), child: Text(yes.s)),
          ],
        ),
      ) ??
      false;

  Future<void> _new() async {
    if (m.sch.parts.isNotEmpty &&
        !await _confirm(
          const Tx('Да се изчисти ли работната маса? Незапазената схема ще се загуби.', 'Clear the bench? The unsaved circuit will be lost.'),
          const Tx('Изчисти', 'Clear'),
        )) {
      return;
    }
    if (!mounted) return;
    setState(() {
      m.power(false);
      m.clear();
      _id = null;
      _name = '';
    });
    _canvas.currentState?.fit();
  }

  Future<void> _palette() async {
    final t = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (_) => const PartPalette(),
    );
    if (t == null || !mounted) return;
    m.addPart(t, _canvas.currentState?.center ?? const GP(0, 0));
    _canvas.currentState?.reveal();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    resizeToAvoidBottomInset: false,
    appBar: AppBar(
      title: Text(_name.isEmpty ? const Tx('Лаборатория', 'Laboratory').s : _name, maxLines: 1, overflow: TextOverflow.ellipsis),
      actions: [
        ListenableBuilder(
          listenable: m,
          builder: (context, _) => Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(icon: const Icon(Icons.undo_rounded), tooltip: const Tx('Отмени', 'Undo').s, onPressed: m.canUndo ? m.undo : null),
              IconButton(icon: const Icon(Icons.redo_rounded), tooltip: const Tx('Върни', 'Redo').s, onPressed: m.canRedo ? m.redo : null),
            ],
          ),
        ),
        PopupMenuButton<VoidCallback>(
          tooltip: const Tx('Меню', 'Menu').s,
          onSelected: (f) => f(),
          itemBuilder: (_) => [
            for (final (i, t, f) in <(IconData, Tx, VoidCallback)>[
              (Icons.save_outlined, const Tx('Запази', 'Save'), _save),
              (Icons.folder_open_rounded, const Tx('Отвори', 'Open'), _open),
              (Icons.note_add_outlined, const Tx('Нова схема', 'New circuit'), _new),
              (
                Icons.handyman_outlined,
                const Tx('Инструменти', 'Tools'),
                () => showLabTools(context, m, onReplaced: () => _canvas.currentState?.fit()),
              ),
              (
                Icons.timeline_rounded,
                const Tx('Цифрова схема', 'Logic circuit'),
                () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const LogicLab())),
              ),
              (Icons.fit_screen_rounded, const Tx('Покажи всичко', 'Show all'), () => _canvas.currentState?.fit()),
              (
                _labels ? Icons.label_off_outlined : Icons.label_rounded,
                _labels ? const Tx('Скрий означенията', 'Hide labels') : const Tx('Покажи означенията', 'Show labels'),
                () => setState(() => _labels = !_labels),
              ),
            ])
              PopupMenuItem(
                value: f,
                child: Row(
                  children: [
                    Icon(i, size: 20),
                    const SizedBox(width: 12),
                    Flexible(child: Text(t.s)),
                  ],
                ),
              ),
          ],
        ),
      ],
    ),
    body: SafeArea(
      child: LayoutBuilder(
        builder: (context, box) {
          final wide = box.maxWidth > 720 && box.maxWidth > box.maxHeight * 1.05 || (box.maxHeight < 480 && box.maxWidth > 560);
          final view = Stack(
            children: [
              Positioned.fill(
                child: LabCanvas(m, key: _canvas, frame: _frame, wiring: _wiring, labels: _labels),
              ),
              Positioned(left: 8, right: 8, top: 8, child: _Issues(m, _frame, _canvas)),
              Positioned(right: 6, bottom: 6, child: _zoomButtons()),
            ],
          );
          return ListenableBuilder(
            listenable: m,
            builder: (context, _) {
              final scope = m.probes.isEmpty ? null : _Scope(m, _frame);
              final sel = m.selected != null || m.selectedWire != null;
              if (wide) {
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      child: Column(
                        children: [
                          Expanded(child: view),
                          if (scope != null) SizedBox(height: (box.maxHeight * .28).clamp(90, 220), child: scope),
                          _bar(),
                        ],
                      ),
                    ),
                    if (sel) SizedBox(width: 330, child: _Inspector(m, _frame)),
                  ],
                );
              }
              return Column(
                children: [
                  Expanded(child: view),
                  if (scope != null) SizedBox(height: (box.maxHeight * .2).clamp(80, 170), child: scope),
                  if (sel)
                    ConstrainedBox(
                      constraints: BoxConstraints(maxHeight: box.maxHeight * .36),
                      child: _Inspector(m, _frame),
                    ),
                  _bar(),
                ],
              );
            },
          );
        },
      ),
    ),
  );

  Widget _zoomButtons() => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      for (final (i, t, f) in <(IconData, Tx, VoidCallback)>[
        (Icons.zoom_out_rounded, const Tx('Намали', 'Zoom out'), () => _canvas.currentState?.zoomBy(1 / 1.3)),
        (Icons.zoom_in_rounded, const Tx('Увеличи', 'Zoom in'), () => _canvas.currentState?.zoomBy(1.3)),
      ])
        IconButton(
          icon: Icon(i, color: C.text),
          tooltip: t.s,
          onPressed: f,
          style: IconButton.styleFrom(backgroundColor: C.bg2.withValues(alpha: .8)),
        ),
    ],
  );

  Widget _bar() {
    final l = Lab.of(context);
    final scheme = Theme.of(context).colorScheme;
    final on = m.powered;
    return Container(
      color: l.panel,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: m.sch.parts.isEmpty ? null : () => m.power(!on),
                  icon: const Icon(Icons.power_settings_new_rounded),
                  label: Text(
                    on ? const Tx('Изключи', 'Switch off').s : const Tx('Включи', 'Switch on').s,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  style: FilledButton.styleFrom(
                    backgroundColor: on ? scheme.tertiary : null,
                    foregroundColor: on ? C.bg : null,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    minimumSize: const Size(0, 44),
                  ),
                ),
              ),
              const SizedBox(width: 6),
              IconButton(
                icon: Icon(m.paused ? Icons.play_arrow_rounded : Icons.pause_rounded),
                tooltip: m.paused ? const Tx('Продължи', 'Resume').s : const Tx('Пауза', 'Pause').s,
                onPressed: on ? () => m.pause(!m.paused) : null,
              ),
              _TimeBase(m),
            ],
          ),
          const SizedBox(height: 2),
          Row(
            children: [
              Expanded(
                child: TextButton.icon(
                  onPressed: _palette,
                  icon: const Icon(Icons.add_circle_outline_rounded),
                  label: FittedBox(fit: BoxFit.scaleDown, child: Text(const Tx('Компонент', 'Component').s)),
                ),
              ),
              Expanded(
                child: TextButton.icon(
                  style: TextButton.styleFrom(backgroundColor: _wiring ? scheme.primary.withValues(alpha: .18) : null),
                  onPressed: () => setState(() => _wiring = !_wiring),
                  icon: const Icon(Icons.timeline_rounded),
                  label: FittedBox(fit: BoxFit.scaleDown, child: Text(const Tx('Проводник', 'Wire').s)),
                ),
              ),
              IconButton(
                icon: const Icon(Icons.rotate_right_rounded),
                tooltip: const Tx('Завърти', 'Rotate').s,
                onPressed: m.selected == null ? null : m.rotate,
              ),
              IconButton(
                icon: const Icon(Icons.delete_outline_rounded),
                tooltip: const Tx('Изтрий избраното', 'Delete the selection').s,
                onPressed: m.selected == null && m.selectedWire == null ? null : m.removeSelected,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Избор на мащаб на времето: колко симулирано време минава за една секунда.
class _TimeBase extends StatelessWidget {
  const _TimeBase(this.m);
  final LabModel m;
  @override
  Widget build(BuildContext context) => PopupMenuButton<double>(
    tooltip: const Tx('Мащаб на времето', 'Time scale').s,
    onSelected: (v) => m.setScale(v == 0 ? null : v),
    itemBuilder: (_) => [
      CheckedPopupMenuItem(value: 0, checked: m.autoScale, child: Text(const Tx('Автоматично', 'Automatic').s)),
      for (final s in LabModel.scales)
        CheckedPopupMenuItem(value: s, enabled: m.allowed(s), checked: !m.autoScale && m.timeScale == s, child: Text('1 s ▸ ${fq(s, 's')}')),
    ],
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.speed_rounded, size: 20),
          const SizedBox(width: 4),
          Text('1 s ▸ ${fq(m.timeScale, 's', 2)}', style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
        ],
      ),
    ),
  );
}

/// Съобщения от проверката на схемата; следват и моментните стойности.
class _Issues extends StatefulWidget {
  const _Issues(this.m, this.frame, this.canvas);
  final LabModel m;
  final ValueNotifier<int> frame;
  final GlobalKey<LabCanvasState> canvas;
  @override
  State<_Issues> createState() => _IssuesState();
}

class _IssuesState extends State<_Issues> {
  bool _open = true;
  List<LabIssue> _live = const [];
  String _key = '';

  @override
  void initState() {
    super.initState();
    widget.m.addListener(_check);
    widget.frame.addListener(_check);
  }

  @override
  void dispose() {
    widget.m.removeListener(_check);
    widget.frame.removeListener(_check);
    super.dispose();
  }

  void _check() {
    final m = widget.m;
    final l = m.liveIssues();
    final wire = widget.canvas.currentState?.from != null;
    final k =
        '$wire|${m.fault}|${[
          for (final i in [...m.issues, ...l]) i.text.bg,
        ].join('|')}';
    if (k == _key || !mounted) return;
    _key = k;
    _live = l;
    WidgetsBinding.instance.addPostFrameCallback((_) => mounted ? setState(() {}) : null);
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  @override
  Widget build(BuildContext context) {
    final m = widget.m;
    if (widget.canvas.currentState?.from != null) {
      return _chip(Icons.timeline_rounded, C.teal, const Tx('Докоснете втория извод или проводник.', 'Tap the second terminal or a wire.').s);
    }
    final all = [
      if (m.fault != null && m.issues.every((i) => i.level != IssueLevel.error)) LabIssue(IssueLevel.error, faultText(m.fault!), m.fault!.parts),
      ...m.issues,
      ..._live,
    ]..sort((a, b) => a.level.index - b.level.index);
    if (all.isEmpty) return const SizedBox.shrink();
    Widget row(LabIssue i) => _chip(i.level == IssueLevel.info ? Icons.info_outline_rounded : Icons.warning_amber_rounded, switch (i.level) {
      IssueLevel.error => C.red,
      IssueLevel.warning => C.orange,
      _ => C.blue,
    }, i.text.s);
    return GestureDetector(
      onTap: all.length > 1 ? () => setState(() => _open = !_open) : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final i in _open ? all.take(3) : all.take(1)) Padding(padding: const EdgeInsets.only(bottom: 4), child: row(i)),
          if (all.length > (_open ? 3 : 1))
            Text(
              '+${all.length - (_open ? 3 : 1)}',
              style: const TextStyle(color: C.dim, fontWeight: FontWeight.w600),
            ),
        ],
      ),
    );
  }

  static Widget _chip(IconData i, Color c, String t) => Semantics(
    liveRegion: true,
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
      decoration: BoxDecoration(
        color: C.bg2.withValues(alpha: .94),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: c),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(i, size: 17, color: c),
          const SizedBox(width: 7),
          Flexible(
            child: Text(t, style: const TextStyle(color: C.text, fontSize: 12.5, height: 1.3)),
          ),
        ],
      ),
    ),
  );
}

class _Scope extends StatelessWidget {
  const _Scope(this.m, this.frame);
  final LabModel m;
  final ValueNotifier<int> frame;
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: frame,
    builder: (context, _) => RepaintBoundary(
      child: CustomPaint(
        size: Size.infinite,
        painter: ScopePainter(
          [
            for (var k = 0; k < m.probes.length; k++)
              Trace(
                m.probes[k].label(m.sch.part(m.probes[k].part).def),
                m.probes[k].unit,
                const [C.yellow, C.teal, C.pink, C.blue][k],
                m.trace(m.probes[k]),
              ),
          ],
          span: m.scopeSpan,
          cursor: () => m.powered ? 1 : null,
        ),
      ),
    ),
  );
}

/// Избраният компонент: показания, канали на осцилоскопа и параметри.
class _Inspector extends StatelessWidget {
  const _Inspector(this.m, this.frame);
  final LabModel m;
  final ValueNotifier<int> frame;
  @override
  Widget build(BuildContext context) {
    final l = Lab.of(context);
    final scheme = Theme.of(context).colorScheme;
    final p = m.part;
    Widget box(List<Widget> c) => Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: l.panel,
        border: Border(top: BorderSide(color: l.stroke)),
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(14, 8, 14, 10),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: c),
      ),
    );
    if (p == null) {
      return box([Text(const Tx('Избран е проводник.', 'A wire is selected.').s, style: const TextStyle(fontWeight: FontWeight.w600))]);
    }
    final pins = p.def.pins.length;
    final options = pins == 2
        ? [LabProbe(p.id, 'U'), LabProbe(p.id, 'I')]
        : [
            for (var k = 0; k < pins; k++) LabProbe(p.id, 'φ', k),
            if (pins > 1)
              for (var k = 0; k < pins; k++) LabProbe(p.id, 'i', k),
          ];
    return box([
      Row(
        children: [
          Expanded(
            child: Text('${p.id} — ${p.def.name.s}', style: const TextStyle(fontWeight: FontWeight.w800)),
          ),
          IconButton(
            icon: const Icon(Icons.close_rounded, size: 20),
            visualDensity: VisualDensity.compact,
            tooltip: const Tx('Затвори', 'Close').s,
            onPressed: () => m.select(null),
          ),
        ],
      ),
      if (p.type == 'logicIO') RoutingPicker(m, p),
      if (p.type != 'gnd') ...[
        ListenableBuilder(
          listenable: frame,
          builder: (context, _) {
            final s = m.snap, r = m.live;
            if (s == null || r == null) {
              return Text(
                const Tx('Включете захранването, за да видите показанията.', 'Switch the power on to see the readings.').s,
                style: TextStyle(color: l.dim, fontSize: 13),
              );
            }
            final st = r.sim.stateOf(p.id, s);
            return Wrap(
              spacing: 16,
              runSpacing: 4,
              children: [
                if (m.instrument(st) case final reading?) Text(reading, style: TextStyle(color: scheme.primary)),
                for (final q in quantitiesOf(st))
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      ValuesPanel.symbol(q.key, scheme.primary),
                      Text(
                        ' = ${q.unit == '°' ? '${fmt(q.value * 57.29577951308232)}°' : fq(q.value, q.unit, 3)}',
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                if (partMode(st) case final x?)
                  Text(
                    x.s,
                    style: TextStyle(color: scheme.tertiary, fontWeight: FontWeight.w600),
                  ),
              ],
            );
          },
        ),
        const SizedBox(height: 6),
        Wrap(
          spacing: 6,
          runSpacing: 2,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(const Tx('Осцилоскоп:', 'Oscilloscope:').s, style: TextStyle(color: l.dim, fontSize: 13)),
            for (final q in options)
              FilterChip(
                visualDensity: VisualDensity.compact,
                label: Text(q.label(p.def), style: const TextStyle(fontSize: 12.5)),
                selected: m.probes.contains(q),
                onSelected: (_) => m.toggleProbe(q),
              ),
          ],
        ),
      ],
      if (p.type == 'vna')
        TextButton.icon(
          onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => SParamPage(m.sch.copy(), p.id))),
          icon: const Icon(Icons.show_chart_rounded, size: 20),
          label: Text(const Tx('S-параметри', 'S-parameters').s),
        ),
      if (ComponentTester.supports(p.def))
        TextButton.icon(
          onPressed: () => showTester(context, p),
          icon: const Icon(Icons.biotech_outlined, size: 20),
          label: Text(const Tx('Измери с тестер', 'Measure with the tester').s),
        ),
      const SizedBox(height: 4),
      for (final s in p.def.params) ParamSlider(ParamRef('${p.id}.${s.key}', '', s, () => p.p[s.key]!, (v) => m.setParam(p.id, s.key, v), null)),
    ]);
  }
}

/// Каталог за избор на компонент.
class PartPalette extends StatefulWidget {
  const PartPalette({super.key});
  @override
  State<PartPalette> createState() => _PartPaletteState();
}

class _PartPaletteState extends State<PartPalette> {
  static PartGroup _group = PartGroup.supply;

  /// Най-използваните части стоят първи във всяка група.
  static const _basic = {
    ...{'gnd', 'vdc', 'battery', 'vac', 'pulse', 'idc', 'solar'},
    ...{'resistor', 'rheostat', 'pot', 'capacitor', 'elcap', 'inductor', 'transformer', 'ntc', 'ptc', 'ldr'},
    ...{'diode', 'schottky', 'zener', 'led', 'photodiode', 'npn', 'pnp', 'nmos', 'pmos', 'scr', 'triac'},
    ...{'switch', 'button', 'tswitch', 'spdt', 'pwm', 'fuse', 'breaker', 'relay'},
    ...{'lamp', 'motor', 'emagnet', 'speaker'},
    ...{'opamp', 'comparator', 'ne555', 'regulator'},
    ...{'ammeter', 'voltmeter', 'multimeter', 'scope', 'signalGen'},
  };
  @override
  Widget build(BuildContext context) {
    final l = Lab.of(context);
    final dark = Theme.of(context).brightness == Brightness.dark;
    final list = [
      for (final basic in const [true, false])
        for (final t in PartLib.all.values)
          if (t.group == _group && _basic.contains(t.id) == basic) t,
    ];
    return FractionallySizedBox(
      heightFactor: .72,
      child: Column(
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(
              children: [
                for (final e in _groupNames.entries)
                  Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: ChoiceChip(label: Text(e.value.s), selected: _group == e.key, onSelected: (_) => setState(() => _group = e.key)),
                  ),
              ],
            ),
          ),
          Expanded(
            child: GridView.builder(
              padding: const EdgeInsets.all(12),
              gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
                maxCrossAxisExtent: 128 * MediaQuery.textScalerOf(context).scale(1).clamp(1, 1.5),
                mainAxisExtent: 78 + 40 * MediaQuery.textScalerOf(context).scale(1),
                crossAxisSpacing: 8,
                mainAxisSpacing: 8,
              ),
              itemCount: list.length,
              itemBuilder: (context, i) => Panel(
                padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 6),
                onTap: () => Navigator.pop(context, list[i].id),
                child: Column(
                  children: [
                    SizedBox(width: 62, height: 62, child: CustomPaint(painter: PartGlyph(list[i].id, dark))),
                    const SizedBox(height: 4),
                    Expanded(
                      child: Text(
                        list[i].name.s,
                        textAlign: TextAlign.center,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 11.5, height: 1.2, color: l.dim),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
