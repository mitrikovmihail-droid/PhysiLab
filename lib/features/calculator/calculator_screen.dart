import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/app_state.dart';
import '../../app/theme.dart';
import '../../calculator/extra.dart';
import '../../calculator/solver.dart';
import '../../calculator/spec.dart';
import '../../calculator/units.dart';
import '../../catalog/entry.dart';
import '../../catalog/experiments.dart';
import '../../catalog/registry.dart';
import '../../catalog/sources.dart';
import '../../core/formula_ast.dart';
import '../../core/units.dart';
import '../../electronics/schematic.dart';
import '../../export/csv.dart';
import '../../export/files.dart';
import '../../export/pdf.dart';
import '../../laboratory/lab_screen.dart';
import '../../shared/widgets.dart';
import '../../storage/calculation.dart';
import '../../visualizations/formula_view.dart';
import '../demo/demo_view.dart';
import '../demo/session.dart';
import '../entry/entry_screen.dart';
import 'graph.dart';

void openCalculator(BuildContext context, FormulaSpec spec, {Calculation? restore}) =>
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => CalculatorScreen(spec, restore: restore)));

/// Общият екран за всички формули.
class CalculatorScreen extends StatefulWidget {
  const CalculatorScreen(this.spec, {super.key, this.restore});
  final FormulaSpec spec;
  final Calculation? restore;
  @override
  State<CalculatorScreen> createState() => _CalculatorScreenState();
}

enum _View { circuit, scene, graph }

class _CalculatorScreenState extends State<CalculatorScreen> {
  FormulaSpec get spec => widget.spec;
  late String _unknown;
  final _text = <String, TextEditingController>{};
  final _unit = <String, Unit>{};
  late Solution _s;
  int _root = 0;
  bool _touched = false;
  _View? _view;
  String? _axis;
  DemoSession? _session;
  _View? _sessionKind;
  late final AppState _app = AppState.read(context);

  CalcFormat get _fmt => CalcFormat(decimals: _app.calcDecimals < 0 ? null : _app.calcDecimals, scientific: _app.calcScientific);

  @override
  void initState() {
    super.initState();
    for (final q in spec.quantities) {
      _text[q.key] = TextEditingController();
    }
    _reset();
    final r = widget.restore;
    if (r != null && _text.containsKey(r.unknown)) {
      _unknown = r.unknown;
      for (final e in r.inputs.entries) {
        final q = spec.quantities.where((q) => q.key == e.key).firstOrNull;
        if (q == null) continue;
        _text[e.key]!.text = e.value.$1;
        _unit[e.key] = q.units.firstWhere((u) => u.symbol == e.value.$2, orElse: () => q.unit0);
      }
      _unit[_unknown] = spec.quantity(_unknown).units.firstWhere((u) => u.symbol == r.unit, orElse: () => spec.quantity(_unknown).unit0);
      _root = r.root;
      _solve();
    }
  }

  void _reset() {
    _unknown = spec.result.key;
    for (final q in spec.quantities) {
      _unit[q.key] = q.unit0;
      _text[q.key]!.text = _plain(toUnit(q.value, q.unit0));
    }
    _root = 0;
    _touched = false;
    _solve();
  }

  /// Число за редактиране – без разделители и с десетичния знак на езика.
  static String _plain(double v) {
    var s = v.toString();
    if (s.endsWith('.0')) s = s.substring(0, s.length - 2);
    s = s.replaceFirst('.0e', 'e').replaceFirst('e+', 'e');
    return Lang.bg ? s.replaceAll('.', ',') : s;
  }

  Map<String, double> get _known {
    final m = <String, double>{};
    for (final q in spec.quantities) {
      if (q.key == _unknown) continue;
      final x = parseNumber(_text[q.key]!.text);
      if (x != null) m[q.key] = fromUnit(x, _unit[q.key]!);
    }
    return m;
  }

  void _solve() {
    _s = spec.solve(_unknown, _known);
    if (_root >= _s.roots.length) _root = 0;
    _refreshView();
  }

  void _pick(String key) {
    if (key == _unknown) return;
    setState(() {
      // Досегашният резултат става известна величина.
      if (_s.ok) _text[_unknown]!.text = _plain(toUnit(_s.roots[_root].value, _unit[_unknown]!));
      _unknown = key;
      _root = 0;
      _touched = true;
      _axis = null;
      _solve();
    });
  }

  LabLink? get _link => labLinks[spec.id] ?? labLinks[spec.entry.id];
  CircuitDemo? get _circuit {
    final l = _link;
    return l == null ? null : spec.entry.demos[l.demo] as CircuitDemo;
  }

  /// Схемата с решените стойности; null – стойност извън обхвата на частта.
  Schematic? _schematic() {
    final l = _link;
    if (l == null || !_s.ok || !spec.quantities.any((q) => l.set.containsKey(q.key))) return null;
    final v = {..._s.values(_root), for (final (q, x) in _s.related(_root)) q.key: x};
    final sch = _circuit!.build();
    for (final e in l.set.entries) {
      final x = v[e.key];
      if (x == null) continue;
      final (id, key) = (e.value.split('.').first, e.value.split('.').last);
      final part = sch.part(id), p = part.def.params.firstWhere((p) => p.key == key);
      if (x < p.min * p.scale * (1 - 1e-9) || x > p.max * p.scale * (1 + 1e-9)) return null;
      part.p[key] = x;
    }
    return sch;
  }

  /// Изгледите, които могат да покажат точно решеното състояние.
  List<_View> _views = const [_View.graph];

  void _refreshView() {
    final sch = _schematic(), scene = _s.sceneParams(_root);
    final d = _circuit;
    DemoSession? circuit;
    if (sch != null) {
      final c = CircuitSession(
        spec.entry,
        CircuitDemo(d!.title, () => sch, mode: d.mode, tran: d.tran, probes: d.probes, steps: d.steps, knobs: d.knobs),
      );
      c.rt.error == null ? circuit = c : c.dispose();
    }
    _views = [if (circuit != null) _View.circuit, if (scene != null) _View.scene, _View.graph];
    if (_view != null && !_views.contains(_view)) _view = null;
    final show = _view ?? _views.first;
    final old = _session;
    if (show == _View.scene && _sessionKind == _View.scene) {
      old!.importParams(scene!);
    } else {
      _session = switch (show) {
        _View.circuit => circuit!..controller.play(),
        _View.scene =>
          DemoSession.create(spec.entry, spec.demo)
            ..importParams(scene!)
            ..controller.play(),
        _View.graph => null,
      };
      _sessionKind = show;
      if (old != null) WidgetsBinding.instance.addPostFrameCallback((_) => old.dispose());
    }
    if (circuit != null && !identical(circuit, _session)) circuit.dispose();
  }

  @override
  void dispose() {
    _record();
    _session?.dispose();
    for (final c in _text.values) {
      c.dispose();
    }
    super.dispose();
  }

  /// Записва завършено изчисление – при потвърждение, копиране, експорт или
  /// излизане, не при всяко натискане на клавиш.
  void _record() {
    if (!_s.ok || !_touched) return;
    final u = _unit[_unknown]!;
    _app
        .addCalculation(
          Calculation(
            spec.id,
            _unknown,
            {
              for (final q in spec.quantities)
                if (q.key != _unknown) q.key: (_text[q.key]!.text, _unit[q.key]!.symbol),
            },
            u.symbol,
            toUnit(_s.roots[_root].value, u),
            DateTime.now(),
            root: _root,
          ),
        )
        .ignore();
  }

  void _say(Tx t) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(persist: false, duration: const Duration(seconds: 3), content: Text(t.s)));

  String _value(double si, Unit u) => '${_fmt.text(toUnit(si, u))}${u.symbol.isEmpty ? '' : ' ${u.symbol}'}';
  String get _answer => '${plainFormula(spec.quantity(_unknown).symbol)} = ${_value(_s.roots[_root].value, _unit[_unknown]!)}';
  List<SolutionLine> get _lines => explain(_s, _unit, _fmt, root: _root);

  void _copy(bool full) {
    Clipboard.setData(ClipboardData(text: full ? [spec.entry.name.s, for (final l in _lines) '${l.title.s}: ${l.plain}'].join('\n') : _answer));
    _touched = true;
    _record();
    _say(const Tx('Копирано.', 'Copied.'));
  }

  List<List<Object?>> _table() {
    final v = _s.values(_root);
    final (x, pts) = graphPoints(_s, _root, _axisKey);
    return [
      [const Tx('Величина', 'Quantity').s, const Tx('Символ', 'Symbol').s, const Tx('Стойност', 'Value').s, const Tx('Единица', 'Unit').s],
      for (final q in spec.quantities)
        [
          '${q.name.s}${q.key == _unknown ? ' (${const Tx('резултат', 'result').s})' : ''}',
          plainFormula(q.symbol),
          toUnit(v[q.key]!, _unit[q.key]!),
          _unit[q.key]!.symbol,
        ],
      for (final (q, y) in _s.related(_root)) [q.name.s, plainFormula(q.symbol), toUnit(y, q.unit0), q.unit0.symbol],
      [],
      ['${plainFormula(x.symbol)}, ${_unit[x.key]!.symbol}', '${plainFormula(spec.result.symbol)}, ${_unit[spec.result.key]!.symbol}'],
      for (final (a, b) in pts) [toUnit(a, _unit[x.key]!), toUnit(b, _unit[spec.result.key]!)],
    ];
  }

  Future<void> _export(bool pdf) async {
    _touched = true;
    _record();
    final name = 'PhysiLab_${spec.entry.id.replaceAll('.', '_')}';
    try {
      final Uint8List data;
      if (pdf) {
        final e = spec.entry, now = DateTime.now();
        data = await buildPdf(e.name.s, [
          PdfText('PhysiLab · ${const Tx('Калкулатор', 'Calculator').s} · ${now.day}.${now.month}.${now.year}', size: 9, dim: true),
          PdfText(e.name.s, size: 20, bold: true, gap: 10),
          for (final q in spec.quantities)
            if (q.key != _unknown) PdfText('${q.name.s}:  ${plainFormula(q.symbol)} = ${_text[q.key]!.text} ${_unit[q.key]!.symbol}'),
          PdfText('${const Tx('Търсим', 'Find').s}: ${spec.quantity(_unknown).name.s}', gap: 10),
          for (final l in _lines) ...[PdfText(l.title.s, size: 9.5, dim: true, gap: 0), PdfFormula(l.node)],
          PdfPicture((c, s) => GraphPainter(_s, _root, _axisKey, _unit, light: true).paint(c, s), 1.7),
          PdfText('${const Tx('Условия', 'Conditions').s}: ${e.cond.s}', size: 9.5, dim: true),
          PdfText('${const Tx('Източници', 'Sources').s}: ${{for (final s in e.src) sources[s.split(':').first]!}.join('; ')}', size: 8.5, dim: true),
        ]);
      } else {
        data = csvBytes(_table());
      }
      if (await saveFile('$name.${pdf ? 'pdf' : 'csv'}', pdf ? 'application/pdf' : 'text/csv', data) && mounted) {
        _say(const Tx('Файлът е записан.', 'File saved.'));
      }
    } on Exception {
      if (mounted) _say(const Tx('Файлът не беше записан.', 'The file was not saved.'));
    }
  }

  String get _axisKey => _axis ?? (_unknown != spec.result.key ? _unknown : spec.quantities[1].key);

  @override
  Widget build(BuildContext context) {
    final app = AppState.of(context), l = Lab.of(context), scheme = Theme.of(context).colorScheme;
    final e = spec.entry, u = spec.quantity(_unknown);
    final formula = _s.ok && _unknown != spec.result.key && _s.roots[_root].formula != null
        ? FRow([u.symbol, const FOp('='), _s.roots[_root].formula!])
        : FormulaParser.parse(spec.formula);
    Widget head(Tx t) => Padding(
      padding: const EdgeInsets.fromLTRB(2, 18, 2, 8),
      child: Text(t.s, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
    );
    final sch = _s.ok && _views.contains(_View.circuit) ? _schematic() : null;
    final scene = _s.sceneParams(_root);
    return Scaffold(
      appBar: AppBar(title: Text(e.name.s, maxLines: 2, overflow: TextOverflow.ellipsis)),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(12, 4, 12, 28),
          child: PageWidth(
            max: 760,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('${e.cat.section.name_.s} · ${e.cat.name_.s}', style: TextStyle(color: l.dim, fontSize: 13)),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: AspectRatio(
                    aspectRatio: 1.6,
                    child: _session != null
                        ? DemoViewport(_session!, key: ObjectKey(_session), labels: true)
                        : CustomPaint(painter: GraphPainter(_s, _root, _axisKey, _unit)),
                  ),
                ),
                if (_views.length > 1 || _sessionKind == _View.graph && spec.quantities.length > 2)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Wrap(
                      spacing: 6,
                      children: [
                        if (_views.length > 1)
                          for (final v in _views)
                            ChoiceChip(
                              label: Text(
                                switch (v) {
                                  _View.circuit => const Tx('Схема', 'Circuit'),
                                  _View.scene => const Tx('Модел', 'Model'),
                                  _View.graph => const Tx('Графика', 'Graph'),
                                }.s,
                              ),
                              selected: _sessionKind == v,
                              onSelected: (_) => setState(() {
                                _view = v;
                                _refreshView();
                              }),
                            ),
                        if (_sessionKind == _View.graph && spec.quantities.length > 2)
                          DropdownButton<String>(
                            value: _axisKey,
                            items: [
                              for (final q in spec.quantities.skip(1)) DropdownMenuItem(value: q.key, child: Text('↔ ${plainFormula(q.symbol)}')),
                            ],
                            onChanged: (k) => setState(() => _axis = k),
                          ),
                      ],
                    ),
                  ),
                const SizedBox(height: 10),
                Panel(
                  child: Center(
                    child: FormulaView(formula, color: scheme.onSurface, size: 22 * app.formulaScale, semantic: plainFormula(formula)),
                  ),
                ),
                head(const Tx('Какво търсим?', 'What are we looking for?')),
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  children: [
                    for (final q in spec.quantities)
                      ChoiceChip(label: Text('${q.name.s} ${plainFormula(q.symbol)}'), selected: q.key == _unknown, onSelected: (_) => _pick(q.key)),
                  ],
                ),
                head(const Tx('Известни величини', 'Known quantities')),
                for (final q in spec.quantities)
                  if (q.key != _unknown) _field(q),
                const SizedBox(height: 6),
                _resultCard(u, scheme),
                if (_s.ok) ..._relatedRows(l),
                if (_s.ok) ...[
                  head(const Tx('Решение стъпка по стъпка', 'Step-by-step solution')),
                  for (final (i, line) in _lines.indexed)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SizedBox(
                            width: 26,
                            child: Text(
                              '${i + 1}.',
                              style: TextStyle(color: scheme.primary, fontWeight: FontWeight.w800),
                            ),
                          ),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(line.title.s, style: TextStyle(color: l.dim, fontSize: 13)),
                                const SizedBox(height: 2),
                                FormulaView(line.node, color: scheme.onSurface, size: 17 * app.formulaScale, semantic: line.plain),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    OutlinedButton.icon(
                      icon: const Icon(Icons.restart_alt_rounded),
                      label: Text(const Tx('Нулиране', 'Reset').s),
                      onPressed: () => setState(_reset),
                    ),
                    if (_s.ok) ...[
                      _menu(const Tx('Копирай', 'Copy'), Icons.copy_rounded, [
                        (const Tx('Само резултата', 'Result only'), () => _copy(false)),
                        (const Tx('Цялото решение', 'Full solution'), () => _copy(true)),
                      ]),
                      _menu(const Tx('Експорт', 'Export'), Icons.file_upload_outlined, [
                        (const Tx('Решение в PDF', 'Solution as PDF'), () => _export(true)),
                        (const Tx('Таблица в CSV', 'Table as CSV'), () => _export(false)),
                      ]),
                    ],
                    if (sch != null)
                      FilledButton.tonalIcon(
                        icon: const Icon(Icons.science_outlined),
                        label: Text(const Tx('Отвори във виртуалната лаборатория', 'Open in the virtual laboratory').s),
                        onPressed: () {
                          _record();
                          _session?.controller.pause();
                          // Отваря се като отделно копие: активната схема не се променя.
                          Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => LabScreen(initial: sch, title: e.name.s),
                            ),
                          );
                        },
                      ),
                    if (scene != null)
                      FilledButton.tonalIcon(
                        icon: const Icon(Icons.play_circle_outline_rounded),
                        label: Text(
                          (isExperiment(e.id, spec.demoIndex)
                                  ? const Tx('Отвори във физични опити', 'Open in physics experiments')
                                  : const Tx('Отвори в симулацията', 'Open in the simulation'))
                              .s,
                        ),
                        onPressed: () {
                          _record();
                          _session?.controller.pause();
                          Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => EntryScreen(e, demo: spec.demoIndex, params: scene, measure: isExperiment(e.id, spec.demoIndex)),
                            ),
                          );
                        },
                      ),
                  ],
                ),
                const SizedBox(height: 14),
                Text('${const Tx('Условия', 'Conditions').s}: ${e.cond.s}', style: TextStyle(color: l.dim, fontSize: 13, height: 1.4)),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _menu(Tx t, IconData icon, List<(Tx, VoidCallback)> items) => MenuAnchor(
    menuChildren: [for (final (n, f) in items) MenuItemButton(onPressed: f, child: Text(n.s))],
    builder: (_, c, _) => OutlinedButton.icon(icon: Icon(icon), label: Text(t.s), onPressed: () => c.isOpen ? c.close() : c.open()),
  );

  Widget _units(CalcQuantity q, void Function(Unit u) set) => q.units.length < 2
      ? Text(_unit[q.key]!.symbol, style: const TextStyle(fontWeight: FontWeight.w600))
      : DropdownButton<Unit>(
          value: _unit[q.key],
          isExpanded: true,
          underline: const SizedBox(),
          items: [
            for (final u in q.units)
              DropdownMenuItem(
                value: u,
                child: Text(u.symbol.isEmpty ? '1' : u.symbol, overflow: TextOverflow.ellipsis),
              ),
          ],
          onChanged: (u) => set(u!),
        );

  Widget _field(CalcQuantity q) {
    final bad = parseNumber(_text[q.key]!.text) == null;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 5,
            child: TextField(
              key: ValueKey('calc-${q.key}'),
              controller: _text[q.key],
              keyboardType: const TextInputType.numberWithOptions(decimal: true, signed: true),
              textInputAction: TextInputAction.done,
              onChanged: (_) => setState(() {
                _touched = true;
                _solve();
              }),
              onSubmitted: (_) => _record(),
              decoration: InputDecoration(
                labelText: '${q.name.s} ${plainFormula(q.symbol)}',
                border: const OutlineInputBorder(),
                isDense: true,
                errorText: bad
                    ? const Tx('Въведете число', 'Enter a number').s
                    : (_s.error != null && _s.about == q ? const Tx('Недопустима стойност', 'Invalid value').s : null),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            flex: 2,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48),
              child: Align(
                alignment: Alignment.centerLeft,
                child: _units(q, (u) {
                  // Числото остава, сменя се единицата – както е избрал потребителят.
                  setState(() {
                    _unit[q.key] = u;
                    _touched = true;
                    _solve();
                  });
                }),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _resultCard(CalcQuantity u, ColorScheme scheme) {
    const ink = Color(0xFF04211B);
    if (!_s.ok) {
      return Panel(
        accent: scheme.error,
        child: Row(
          children: [
            Icon(Icons.info_outline_rounded, color: scheme.error),
            const SizedBox(width: 10),
            Expanded(child: Text(_s.message)),
          ],
        ),
      );
    }
    final many = _s.roots.length > 1;
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      decoration: BoxDecoration(color: teal, borderRadius: BorderRadius.circular(12)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${const Tx('Резултат', 'Result').s} · ${u.name.s}',
            style: const TextStyle(color: ink, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              Expanded(
                flex: 5,
                child: Text(
                  '${plainFormula(u.symbol)} = ${_fmt.text(toUnit(_s.roots[_root].value, _unit[_unknown]!))}',
                  key: const ValueKey('calc-result'),
                  style: const TextStyle(color: ink, fontSize: 24, fontWeight: FontWeight.w800),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                flex: 2,
                child: DefaultTextStyle.merge(
                  style: const TextStyle(color: ink, fontSize: 18),
                  child: Theme(
                    data: Theme.of(context).copyWith(canvasColor: teal),
                    child: DropdownButtonHideUnderline(
                      child: u.units.length < 2
                          ? Text(
                              u.units.first.symbol,
                              style: const TextStyle(fontWeight: FontWeight.w700, color: ink),
                            )
                          : DropdownButton<Unit>(
                              value: _unit[_unknown],
                              isExpanded: true,
                              iconEnabledColor: ink,
                              style: const TextStyle(color: ink, fontSize: 17, fontWeight: FontWeight.w700, fontFamily: 'Manrope'),
                              items: [
                                for (final x in u.units)
                                  DropdownMenuItem(
                                    value: x,
                                    child: Text(x.symbol.isEmpty ? '1' : x.symbol, overflow: TextOverflow.ellipsis),
                                  ),
                              ],
                              onChanged: (x) => setState(() => _unit[_unknown] = x!),
                            ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          if (many) ...[
            const SizedBox(height: 8),
            Text(const Tx('Има повече от едно решение. Изберете:', 'There is more than one solution. Choose:').s, style: const TextStyle(color: ink)),
            Wrap(
              spacing: 6,
              children: [
                for (var i = 0; i < _s.roots.length; i++)
                  ChoiceChip(
                    label: Text(_value(_s.roots[i].value, _unit[_unknown]!)),
                    selected: i == _root,
                    onSelected: (_) => setState(() {
                      _root = i;
                      _touched = true;
                      _refreshView();
                    }),
                  ),
              ],
            ),
          ],
          if (spec.id == 'ad.semiconductor/σ_e' && (_unknown == 'p_h' || _unknown == 'n'))
            Text(
              const Tx(
                'Ако единият вид носители преобладава, малки грешки в проводимостта могат силно да променят изчислената концентрация на другия вид.',
                'If one carrier dominates, small conductivity errors can greatly change the inferred concentration of the other carrier.',
              ).s,
              style: const TextStyle(color: ink, fontSize: 12.5),
            ),
          if (spec.id == 'an.dualslope/k' && _unknown != 'k' && _s.known['k'] == 0)
            Text(
              const Tx(
                'Всички решения удовлетворяват fₙT₁ = 1, 2, 3, … Показани са първите шест.',
                'All solutions satisfy fₙT₁ = 1, 2, 3, … The first six are shown.',
              ).s,
              style: const TextStyle(color: ink, fontSize: 12.5),
            )
          else if (_unknown != spec.result.key && FormulaSolver.periodic(spec.rhs, _unknown))
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                const Tx(
                  'Показани са примери за решения. Допустимите стойности зависят от областта на модела.',
                  'The solutions shown are examples. Valid values depend on the model domain.',
                ).s,
                style: const TextStyle(color: ink, fontSize: 12.5),
              ),
            ),
          if (u.integer && (_s.roots[_root].value - _s.roots[_root].value.roundToDouble()).abs() > 1e-9)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                const Tx('Величината е цяло число; полученото е само ориентир.', 'This quantity is a whole number; the value is only a guide.').s,
                style: const TextStyle(color: ink, fontSize: 12.5),
              ),
            ),
        ],
      ),
    );
  }

  List<Widget> _relatedRows(Lab l) => [
    for (final (q, v) in _s.related(_root))
      Padding(
        padding: const EdgeInsets.fromLTRB(4, 10, 4, 0),
        child: Row(
          children: [
            Expanded(
              child: Text('${q.name.s} ${plainFormula(q.symbol)}', style: TextStyle(color: l.dim)),
            ),
            const SizedBox(width: 8),
            Text(_value(v, q.unitFor(v)), style: const TextStyle(fontWeight: FontWeight.w700)),
          ],
        ),
      ),
  ];
}

/// Списък на калкулаторите, с категории само от действително изчислимите.
class CalculatorHome extends StatefulWidget {
  const CalculatorHome({super.key});
  @override
  State<CalculatorHome> createState() => _CalculatorHomeState();
}

class _CalculatorHomeState extends State<CalculatorHome> {
  Cat? _cat;
  String _q = '';

  @override
  Widget build(BuildContext context) {
    final app = AppState.of(context), l = Lab.of(context), scheme = Theme.of(context).colorScheme;
    final cats = [
      for (final c in Cat.values)
        if (FormulaSpec.all.any((s) => s.category == c)) c,
    ];
    final found = _q.trim().isEmpty ? null : {for (final e in Registry.search(_q)) e.id};
    final entries = [
      for (final e in Registry.all)
        if (FormulaSpec.byEntry.containsKey(e.id) && (found?.contains(e.id) ?? true) && (_cat == null || e.cat == _cat)) e,
    ];
    final history = [
      if (_q.isEmpty && _cat == null)
        for (final c in app.calculations)
          if (FormulaSpec.byId.containsKey(c.spec)) c,
    ];
    return Scaffold(
      appBar: AppBar(title: Text(const Tx('Калкулатор', 'Calculator').s)),
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 6, 12, 8),
                child: PageWidth(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      TextField(
                        onChanged: (v) => setState(() => _q = v),
                        decoration: InputDecoration(
                          prefixIcon: const Icon(Icons.search_rounded),
                          hintText: const Tx('Закон, величина, формула…', 'Law, quantity, formula…').s,
                          border: const OutlineInputBorder(),
                          isDense: true,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 6,
                        runSpacing: 2,
                        children: [
                          for (final c in [null, ...cats])
                            ChoiceChip(
                              label: Text(c?.name_.s ?? const Tx('Всички', 'All').s),
                              selected: _cat == c,
                              onSelected: (_) => setState(() => _cat = c),
                            ),
                        ],
                      ),
                      if (history.isNotEmpty) ...[
                        const SizedBox(height: 14),
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                const Tx('Последни изчисления', 'Recent calculations').s,
                                style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
                              ),
                            ),
                            TextButton(onPressed: app.clearCalculations, child: Text(const Tx('Изчисти', 'Clear').s)),
                          ],
                        ),
                        for (final c in history) _historyRow(c, l),
                      ],
                    ],
                  ),
                ),
              ),
            ),
            if (entries.isEmpty)
              SliverFillRemaining(
                hasScrollBody: false,
                child: EmptyState(Icons.search_off_rounded, const Tx('Няма калкулатор с тези думи.', 'No calculator matches these words.').s),
              ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 24),
              sliver: SliverList.builder(
                itemCount: entries.length,
                itemBuilder: (_, i) {
                  final e = entries[i], specs = FormulaSpec.of(e.id);
                  return PageWidth(
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Panel(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(e.name.s, style: const TextStyle(fontWeight: FontWeight.w700)),
                            Text(e.cat.name_.s, style: TextStyle(color: l.dim, fontSize: 12.5)),
                            const SizedBox(height: 4),
                            for (final s in specs)
                              InkWell(
                                onTap: () => openCalculator(context, s),
                                child: ConstrainedBox(
                                  constraints: const BoxConstraints(minHeight: 48),
                                  child: Row(
                                    children: [
                                      Expanded(
                                        child: FormulaView.src(s.formula, color: scheme.onSurface, size: 16 * app.formulaScale),
                                      ),
                                      Icon(Icons.chevron_right_rounded, color: scheme.primary),
                                    ],
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _historyRow(Calculation c, Lab l) {
    final s = FormulaSpec.byId[c.spec]!,
        f = CalcFormat(decimals: AppState.read(context).calcDecimals < 0 ? null : AppState.read(context).calcDecimals);
    final q = s.quantities.where((q) => q.key == c.unknown).firstOrNull;
    String two(int n) => '$n'.padLeft(2, '0');
    return ListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(s.entry.name.s, maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: Text(
        '${q == null ? c.unknown : plainFormula(q.symbol)} = ${f.text(c.value)} ${c.unit} · ${two(c.at.day)}.${two(c.at.month)}.${c.at.year} ${two(c.at.hour)}:${two(c.at.minute)}',
        style: TextStyle(color: l.dim),
      ),
      trailing: const Icon(Icons.history_rounded),
      onTap: () => openCalculator(context, s, restore: c),
    );
  }
}
