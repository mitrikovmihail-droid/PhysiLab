import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../app/app_state.dart';
import '../../app/theme.dart';
import '../../calculator/spec.dart';
import '../../catalog/entry.dart';
import '../../catalog/sources.dart';
import '../../core/format.dart';
import '../../electronics/parts.dart';
import '../../laboratory/lab_screen.dart';
import '../../shared/section_art.dart';
import '../../visualizations/formula_view.dart';
import '../../visualizations/looks.dart';
import '../../visualizations/palette.dart';
import '../calculator/choose.dart';
import '../demo/demo_view.dart';
import '../demo/measure.dart';
import '../demo/panels.dart';
import '../demo/session.dart';

/// Екран на закон, явление или компонент.
/// Горе – име, обяснение и величини; в средата – симулацията; долу –
/// формулите, синхронизирани с нея.
class EntryScreen extends StatefulWidget {
  const EntryScreen(this.entry, {super.key, this.demo = 0, this.params, this.measure = false});
  final Entry entry;

  /// Начална демонстрация и параметри (от калкулатора или физичните опити).
  final int demo;
  final Map<String, double>? params;

  /// Физичен опит: отчитане на измервания в таблица и CSV.
  final bool measure;
  @override
  State<EntryScreen> createState() => _EntryScreenState();
}

class _EntryScreenState extends State<EntryScreen> {
  late int _demo = widget.demo;
  int _tab = 0;
  bool _labels = true;
  String? _selected;
  late DemoSession _s;
  final _viewport = GlobalKey<DemoViewportState>();
  bool _ready = false;

  Entry get e => widget.entry;
  String get _key => '${e.id}/$_demo';

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_ready) return;
    _ready = true;
    _open();
    final app = AppState.read(context);
    WidgetsBinding.instance.addPostFrameCallback((_) => app.visited(e.id));
  }

  void _open() {
    final app = AppState.read(context);
    _s = DemoSession.create(e, e.demos[_demo])..controller.speed = app.speed;
    final saved = app.savedParams(_key);
    if (saved.isNotEmpty) _s.importParams(saved);
    if (_demo == widget.demo && widget.params != null) _s.importParams(widget.params!);
    _selected = null;
  }

  void _switch(int i) {
    if (i == _demo) return;
    final old = _s;
    setState(() {
      _demo = i;
      _open();
    });
    WidgetsBinding.instance.addPostFrameCallback((_) => old.dispose());
  }

  @override
  void dispose() {
    _s.dispose();
    super.dispose();
  }

  void _save() {
    AppState.read(context).saveParams(_key, _s.exportParams());
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        persist: false,
        duration: const Duration(seconds: 3),
        content: Text(const Tx('Параметрите са запазени за този експеримент.', 'Parameters saved for this experiment.').s),
        action: SnackBarAction(
          label: const Tx('Изчисти', 'Clear').s,
          onPressed: () {
            AppState.read(context).saveParams(_key, null);
            _s.resetParams();
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final app = AppState.of(context);
    final fav = app.isFavorite(e.id);
    return Scaffold(
      // Тук няма полета за писане; клавиатурата (от търсачката или диалог)
      // не бива да свива симулацията.
      resizeToAvoidBottomInset: false,
      appBar: AppBar(
        title: Text(e.name.s, maxLines: 2, overflow: TextOverflow.ellipsis),
        actions: [
          if (_s is CircuitSession)
            IconButton(
              icon: const Icon(Icons.science_outlined),
              tooltip: const Tx('Отвори копие в лабораторията', 'Open a copy in the laboratory').s,
              onPressed: () {
                final c = _s as CircuitSession;
                _s.controller.pause();
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => LabScreen(initial: c.sch.copy(), title: e.name.s, tranHint: c.rt.setup?.tStop),
                  ),
                );
              },
            ),
          if (widget.measure && _s is SceneSession) MeasureButton(_s as SceneSession),
          if (FormulaSpec.of(e.id).isNotEmpty)
            IconButton(
              icon: const Icon(Icons.calculate_outlined),
              tooltip: const Tx('Калкулатор', 'Calculator').s,
              onPressed: () {
                _s.controller.pause();
                chooseCalculator(context, e);
              },
            ),
          IconButton(
            icon: Icon(fav ? Icons.star_rounded : Icons.star_outline_rounded, color: fav ? Theme.of(context).colorScheme.tertiary : null),
            tooltip: const Tx('Любими', 'Favourites').s,
            onPressed: () => app.toggleFavorite(e.id),
          ),
        ],
      ),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, box) {
            final wide = box.maxWidth > 760 && box.maxWidth > box.maxHeight * 1.05 || (box.maxHeight < 480 && box.maxWidth > 560);
            return wide ? _wide(box) : _narrow(box);
          },
        ),
      ),
    );
  }

  /// Има ли графика под сцената: осцилоскоп, таблица на истинност, времедиаграма.
  static bool _hasStrip(DemoSession s) => switch (s) {
    CircuitSession() => s.demo.probes.isNotEmpty,
    LogicSession() => s.table != null || s.demo.clocked,
    _ => false,
  };

  Widget _stage({required double height}) {
    final s = _s;
    final hasScope = _hasStrip(s);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          height: height - (hasScope ? height * .33 : 0),
          child: DemoViewport(
            s,
            key: _viewport,
            labels: _labels,
            selected: _selected,
            onSelect: (id) => setState(() {
              _selected = id;
              if (id != null) _tab = 1;
            }),
          ),
        ),
        if (hasScope) SizedBox(height: height * .33, child: s is LogicSession ? LogicStrip(s) : ScopeView(s as CircuitSession)),
      ],
    );
  }

  Widget _controls() => DemoControls(_s, labels: _labels, onLabels: () => setState(() => _labels = !_labels), viewport: _viewport);

  Widget _narrow(BoxConstraints box) {
    final s = _s;
    final hasScope = _hasStrip(s);
    final h = (box.maxWidth * (hasScope ? 1.0 : .75)).clamp(180.0, math.max(180.0, box.maxHeight * (hasScope ? .56 : .46))).toDouble();
    final scale = MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 2.2);
    final controls = 98 + 26 * (scale - 1);
    return CustomScrollView(
      slivers: [
        SliverToBoxAdapter(
          child: Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 10), child: _header()),
        ),
        SliverPersistentHeader(
          // В нисък прозорец (разделен екран) симулацията се превърта с текста.
          pinned: h + controls + 46 * scale < box.maxHeight * .85,
          delegate: _Pinned(
            height: h + controls + 46 * scale,
            child: Material(
              color: Theme.of(context).colorScheme.surface,
              child: Column(
                children: [
                  _stage(height: h),
                  SizedBox(height: controls, child: _controls()),
                  Expanded(child: _tabs()),
                ],
              ),
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: Padding(padding: const EdgeInsets.fromLTRB(12, 10, 12, 28), child: _body()),
        ),
      ],
    );
  }

  Widget _wide(BoxConstraints box) => Row(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Expanded(
        flex: 6,
        child: Column(
          children: [
            Expanded(
              child: LayoutBuilder(builder: (context, b) => _stage(height: b.maxHeight)),
            ),
            _controls(),
          ],
        ),
      ),
      Expanded(
        flex: 5,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(14, 4, 14, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _header(),
              const SizedBox(height: 10),
              SizedBox(height: 48, child: _tabs()),
              const SizedBox(height: 10),
              _body(),
            ],
          ),
        ),
      ),
    ],
  );

  Widget _header() {
    final l = Lab.of(context);
    final scheme = Theme.of(context).colorScheme;
    final d = e.demos[_demo];
    final qs = switch (d) {
      SceneDemo(:final params, :final outs) => [
        for (final p in params) (p.key, p.name.s),
        for (final o in outs.where((o) => o.show)) (o.key, o.name.s),
      ],
      _ => <(String, String)>[],
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (d is CircuitDemo && _labels)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Text(
              const Tx(
                'Точките показват условен ток. Цветът следва клона, Σ е общият ток. Ореолът на LED показва относителна яркост. При AC източникът е в RMS, показанията са моментни по модул, пикът е √2 × RMS за синусоида.',
                'Dots trace conventional current. Colour identifies the branch, Σ is total current. LED glow indicates relative brightness. AC sources show RMS, readings show instantaneous magnitudes. Sine peak = √2 × RMS.',
              ).s,
              style: TextStyle(color: l.dim, fontSize: 12),
            ),
          ),
        Text(e.desc.s, style: const TextStyle(height: 1.42)),
        if (qs.isNotEmpty) ...[
          const SizedBox(height: 8),
          Wrap(
            spacing: 14,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              for (final (k, n) in qs.take(8))
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    FormulaView.src(k.contains('_') ? '${k.split('_').first}_{${k.split('_').last}}' : k, color: scheme.primary, size: 15),
                    const SizedBox(width: 5),
                    Flexible(
                      child: Text(n, style: TextStyle(fontSize: 12, color: l.dim)),
                    ),
                  ],
                ),
            ],
          ),
        ],
        if (e.demos.length > 1) ...[
          const SizedBox(height: 10),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (var i = 0; i < e.demos.length; i++)
                  Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: ChoiceChip(
                      key: ValueKey('demo-$i'),
                      // Ограничава се самият надпис: чипът мери височината му при
                      // свободна ширина и иначе отрязва втория ред.
                      label: ConstrainedBox(
                        constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width.clamp(210.0, 320.0) - 80),
                        child: Text(e.demos[i].title.s, softWrap: true, maxLines: 6, overflow: TextOverflow.visible),
                      ),
                      selected: i == _demo,
                      onSelected: (_) => _switch(i),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _tabs() {
    final scheme = Theme.of(context).colorScheme;
    final l = Lab.of(context);
    const names = [Tx('Обяснение', 'Explanation'), Tx('Параметри', 'Parameters'), Tx('Стойности', 'Values'), Tx('Теория', 'Theory')];
    return Row(
      children: [
        for (var i = 0; i < names.length; i++)
          Expanded(
            child: Semantics(
              selected: i == _tab,
              button: true,
              child: InkWell(
                onTap: () => setState(() => _tab = i),
                child: Container(
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    border: Border(
                      bottom: BorderSide(color: i == _tab ? scheme.primary : l.stroke, width: i == _tab ? 2.5 : 1),
                    ),
                  ),
                  padding: const EdgeInsets.symmetric(horizontal: 3),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      names[i].s,
                      style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: i == _tab ? scheme.primary : l.dim),
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _body() => switch (_tab) {
    0 => StepsPanel(_s, key: ValueKey('steps$_demo')),
    1 => _params(),
    2 => ValuesPanel(_s),
    _ => _theory(),
  };

  Widget _params() => AnimatedBuilder(
    animation: _s,
    builder: (context, _) {
      final s = _s;
      final l = Lab.of(context);
      final part = _selected != null && s is CircuitSession && s.sch.parts.any((p) => p.id == _selected) ? s.sch.part(_selected!) : null;
      final list = part != null ? (s as CircuitSession).partParams(part.id) : s.params;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (part != null)
            Row(
              children: [
                Expanded(
                  child: Text('${part.id} — ${part.def.name.s}', style: const TextStyle(fontWeight: FontWeight.w800)),
                ),
                TextButton(onPressed: () => setState(() => _selected = null), child: Text(const Tx('Основни параметри', 'Main parameters').s)),
              ],
            )
          else if (s is CircuitSession)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Text(
                const Tx(
                  'Докоснете компонент в схемата, за да промените всичките му параметри.',
                  'Tap a component in the circuit to change all its parameters.',
                ).s,
                style: TextStyle(color: l.dim, fontSize: 13),
              ),
            )
          else if (s is LogicSession)
            Text(
              const Tx('Докоснете вход в схемата, за да го превключите между 0 и 1.', 'Tap an input in the circuit to toggle it between 0 and 1.').s,
              style: TextStyle(color: l.dim),
            ),
          if (s is LogicSession && s.demo.table && s.circuit.inputs.length <= 4)
            Padding(padding: const EdgeInsets.only(top: 10), child: TruthTable(s)),
          for (final p in list) ParamSlider(p),
          if (list.isEmpty && s is! LogicSession)
            Text(
              const Tx('Този компонент няма променливи параметри.', 'This component has no adjustable parameters.').s,
              style: TextStyle(color: l.dim),
            ),
          if (s is! LogicSession)
            Wrap(
              spacing: 8,
              children: [
                OutlinedButton.icon(onPressed: _save, icon: const Icon(Icons.save_outlined, size: 18), label: Text(const Tx('Запази', 'Save').s)),
                OutlinedButton.icon(
                  onPressed: s.resetParams,
                  icon: const Icon(Icons.settings_backup_restore_rounded, size: 18),
                  label: Text(const Tx('Начални', 'Defaults').s),
                ),
              ],
            ),
        ],
      );
    },
  );

  Widget _theory() {
    final l = Lab.of(context);
    final scheme = Theme.of(context).colorScheme;
    Widget sec(Tx t, Widget w) => Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            t.s,
            style: TextStyle(fontWeight: FontWeight.w800, color: scheme.primary),
          ),
          const SizedBox(height: 4),
          w,
        ],
      ),
    );
    Text txt(Tx t) => Text(t.s, style: const TextStyle(height: 1.45));
    final part = e.part == null ? null : PartLib.of(e.part!);
    final d = e.demos[_demo];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (part != null || Looks.has(e.id)) _gallery(part),
        if (e.formula != null) sec(const Tx('Основна зависимост', 'Main relation'), FormulaView.src(e.formula!, color: scheme.onSurface, size: 22)),
        if (d is SceneDemo) sec(const Tx('Величини', 'Quantities'), _symbols(d)),
        if (part != null)
          sec(
            const Tx('Изводи', 'Terminals'),
            Column(crossAxisAlignment: CrossAxisAlignment.start, children: [for (final p in part.pins) Text('${p.name} — ${p.role.s}')]),
          ),
        if (part != null && part.params.isNotEmpty) sec(const Tx('Параметри на модела', 'Model parameters'), _partParams(part)),
        if (e.pins != null)
          sec(
            const Tx('Изводи', 'Terminals'),
            Column(crossAxisAlignment: CrossAxisAlignment.start, children: [for (final p in e.pins!) Text('${p.$1} — ${p.$2.s}')]),
          ),
        sec(const Tx('Условия и предположения', 'Conditions and assumptions'), txt(e.cond)),
        if (e.limits != null) sec(const Tx('Ограничения на модела', 'Limits of the model'), txt(e.limits!)),
        if (e.uses != null) sec(const Tx('Приложения', 'Applications'), txt(e.uses!)),
        if (d is CircuitDemo)
          sec(
            const Tx('За светещите маркери', 'About the glowing markers'),
            txt(
              const Tx(
                'Маркерите показват условно посоката и големината на тока (от + към −). Те не са отделни електрони и скоростта им не е скоростта на електроните. Цветът само помага да се следи клонът.',
                'The markers show the direction and size of the conventional current (from + to −). They are not individual electrons and do not move at electron speed. Colour only helps to follow a branch.',
              ),
            ),
          ),
        sec(
          const Tx('Източници', 'Sources'),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final k in e.src)
                Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Text('• ${sourceText(k)}', style: TextStyle(color: l.dim, height: 1.35, fontSize: 13)),
                ),
            ],
          ),
        ),
        Text('${const Tx('Ниво', 'Level').s}: ${e.level.name_.s} · ID: ${e.id}', style: TextStyle(color: l.dim, fontSize: 12)),
      ],
    );
  }

  /// Външен вид и схемен символ, един до друг.
  Widget _gallery(PartType? part) {
    final l = Lab.of(context);
    Widget tile(Tx t, CustomPainter p, double aspect) => Column(
      children: [
        Container(
          height: 122,
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(color: C.bg, borderRadius: BorderRadius.circular(10)),
          child: AspectRatio(
            aspectRatio: aspect,
            child: CustomPaint(painter: p),
          ),
        ),
        const SizedBox(height: 4),
        Text(t.s, style: TextStyle(color: l.dim, fontSize: 12)),
      ],
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Wrap(
        spacing: 10,
        runSpacing: 10,
        children: [
          if (Looks.has(e.id)) tile(const Tx('Външен вид', 'Appearance'), LookPainter(e.id), 1.72),
          if (part != null) tile(const Tx('Схемен символ', 'Circuit symbol'), PartGlyph(part.id, true), 1),
        ],
      ),
    );
  }

  Widget _partParams(PartType part) {
    final l = Lab.of(context);
    final scheme = Theme.of(context).colorScheme;
    return Column(
      children: [
        for (final s in part.params)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 3),
            child: Row(
              children: [
                SizedBox(width: 52, child: ValuesPanel.symbol(s.key, scheme.primary)),
                Expanded(child: Text(s.name.s)),
                const SizedBox(width: 8),
                Text(
                  s.toggle ? const Tx('да / не', 'yes / no').s : '${fmt(s.min)} … ${fmt(s.max)}${s.unit.isEmpty ? '' : ' ${s.unit}'}',
                  style: TextStyle(color: l.dim, fontSize: 13),
                ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _symbols(SceneDemo d) {
    final l = Lab.of(context);
    final scheme = Theme.of(context).colorScheme;
    final u = d.units;
    return Column(
      children: [
        for (final (k, n) in [for (final p in d.params) (p.key, p.name), for (final o in d.outs.where((o) => o.show)) (o.key, o.name)])
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 3),
            child: Row(
              children: [
                SizedBox(
                  width: 60,
                  child: FormulaView.src(k.contains('_') ? '${k.split('_').first}_{${k.split('_').last}}' : k, color: scheme.primary, size: 16),
                ),
                Expanded(child: Text(n.s)),
                Text(u[k]!.isEmpty ? '—' : u[k]!, style: TextStyle(color: l.dim)),
              ],
            ),
          ),
      ],
    );
  }
}

class _Pinned extends SliverPersistentHeaderDelegate {
  _Pinned({required this.height, required this.child});
  final double height;
  final Widget child;
  @override
  double get minExtent => height;
  @override
  double get maxExtent => height;
  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlapsContent) => SizedBox.expand(child: child);
  @override
  bool shouldRebuild(_Pinned old) => true;
}

/// Таблица на истинност; текущият ред е осветен.
class TruthTable extends StatelessWidget {
  const TruthTable(this.s, {super.key});
  final LogicSession s;
  @override
  Widget build(BuildContext context) {
    final rows = s.demo.build().truthTable();
    final c = s.circuit;
    final scheme = Theme.of(context).colorScheme;
    final l = Lab.of(context);
    return AnimatedBuilder(
      animation: Listenable.merge([s, s.controller]),
      builder: (context, _) {
        final cur = [for (final i in c.inputs) s.circuit[i]].join();
        Widget cell(String t, {bool head = false, bool on = false}) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Text(
            t,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontWeight: head || on ? FontWeight.w800 : FontWeight.w400,
              color: head ? scheme.primary : (on ? scheme.tertiary : null),
            ),
          ),
        );
        return Table(
          border: TableBorder.all(color: l.stroke),
          children: [
            TableRow(
              children: [
                for (final i in [...c.inputs, ...c.outputs]) cell(i, head: true),
              ],
            ),
            for (final (a, b) in rows)
              TableRow(
                decoration: a.join() == cur ? BoxDecoration(color: l.panel2) : null,
                children: [
                  for (final v in a) cell(v ? '1' : '0'),
                  for (final v in b) cell(v ? '1' : '0', on: v),
                ],
              ),
          ],
        );
      },
    );
  }
}
