import 'package:material_ui/material_ui.dart';

import '../../calculator/spec.dart';
import '../../core/format.dart';
import '../../core/formula_ast.dart';
import '../../core/tx.dart';
import '../../export/csv.dart';
import '../../export/files.dart';
import 'session.dart';

/// Таблица с измервания от физичен опит: всеки ред е моментното състояние
/// на модела – зададените параметри, изчислените величини и времето.
class MeasureButton extends StatefulWidget {
  const MeasureButton(this.session, {super.key});
  final SceneSession session;
  @override
  State<MeasureButton> createState() => _MeasureButtonState();
}

class _MeasureButtonState extends State<MeasureButton> {
  final _rows = <List<double>>[];
  SceneSession get s => widget.session;

  @override
  void didUpdateWidget(MeasureButton old) {
    super.didUpdateWidget(old);
    if (old.session != s) _rows.clear();
  }

  List<String> get _head => [
    't, s',
    for (final p in s.demo.params) '${plainFormula(FormulaParser.parse(_sym(p.key)))}${p.unit.isEmpty ? '' : ', ${p.unit}'}',
    for (final o in s.demo.outs)
      if (o.show) '${plainFormula(FormulaParser.parse(_sym(o.key)))}${o.unit.isEmpty ? '' : ', ${o.unit}'}',
  ];

  static String _sym(String k) {
    final i = k.indexOf('_');
    return i < 0 ? '\\v{$k}' : '\\v{${k.substring(0, i)}_${k.substring(i + 1)}}';
  }

  void _add() => _rows.add([
    s.controller.time * s.demo.rate,
    for (final p in s.demo.params) s.vals[p.key] / p.scale,
    for (final o in s.demo.outs)
      if (o.show) o.unit == '°' ? s.vals[o.key] * 57.29577951308232 : s.vals[o.key],
  ]);

  void _open() => showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    useSafeArea: true,
    builder: (c) => StatefulBuilder(
      builder: (c, set) => ConstrainedBox(
        constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(c).height * .8),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(const Tx('Измервания', 'Measurements').s, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
              const SizedBox(height: 8),
              if (_rows.isEmpty)
                Text(
                  const Tx(
                    'Променете параметрите и добавете ред за всяко положение, което искате да сравните.',
                    'Change the parameters and add a row for each state you want to compare.',
                  ).s,
                )
              else
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: DataTable(
                    columnSpacing: 18,
                    columns: [for (final h in _head) DataColumn(label: Text(h))],
                    rows: [
                      for (final r in _rows) DataRow(cells: [for (final v in r) DataCell(Text(fmt(v, 5)))]),
                    ],
                  ),
                ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  FilledButton.icon(
                    icon: const Icon(Icons.add_rounded),
                    label: Text(const Tx('Запиши измерване', 'Record measurement').s),
                    onPressed: _rows.length >= 500 ? null : () => set(_add),
                  ),
                  if (_rows.isNotEmpty) ...[
                    OutlinedButton(
                      onPressed: () => saveFile('PhysiLab_${s.entry.id.replaceAll('.', '_')}.csv', 'text/csv', csvBytes([_head, ..._rows])).ignore(),
                      child: Text(const Tx('Експорт в CSV', 'Export CSV').s),
                    ),
                    OutlinedButton(onPressed: () => set(_rows.clear), child: Text(const Tx('Изчисти', 'Clear').s)),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) =>
      IconButton(icon: const Icon(Icons.table_chart_outlined), tooltip: const Tx('Измервания', 'Measurements').s, onPressed: _open);
}
