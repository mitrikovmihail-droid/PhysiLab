import 'package:material_ui/material_ui.dart';

import '../app/theme.dart';
import '../catalog/entry.dart';
import '../catalog/registry.dart';
import '../shared/widgets.dart';

/// Списък на раздел с филтри по категория и ниво.
class CatalogScreen extends StatefulWidget {
  const CatalogScreen(this.section, {super.key, this.initial});
  final Section section;
  final Cat? initial;
  @override
  State<CatalogScreen> createState() => _CatalogScreenState();
}

class _CatalogScreenState extends State<CatalogScreen> {
  late Cat? _cat = widget.initial;
  Level? _level;

  @override
  Widget build(BuildContext context) {
    final all = Registry.bySection(widget.section);
    final cats = [
      for (final c in Cat.values)
        if (all.any((e) => e.cat == c)) c,
    ];
    final list = all.where((e) => (_cat == null || e.cat == _cat) && (_level == null || e.level == _level)).toList();
    Widget chip(String t, bool on, VoidCallback f) => Padding(
      padding: const EdgeInsets.only(right: 6),
      child: ChoiceChip(label: Text(t), selected: on, onSelected: (_) => f()),
    );
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.section.name_.s),
        actions: [
          PopupMenuButton<Level?>(
            tooltip: const Tx('Ниво на сложност', 'Difficulty level').s,
            icon: Icon(Icons.tune_rounded, color: _level == null ? null : Theme.of(context).colorScheme.primary),
            onSelected: (v) => setState(() => _level = v == _level ? null : v),
            itemBuilder: (_) => [for (final v in Level.values) CheckedPopupMenuItem(value: v, checked: v == _level, child: Text(v.name_.s))],
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            if (cats.length > 1)
              SizedBox(
                height: 48,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  children: [
                    chip(const Tx('Всички', 'All').s, _cat == null, () => setState(() => _cat = null)),
                    for (final c in cats) chip(c.name_.s, _cat == c, () => setState(() => _cat = _cat == c ? null : c)),
                  ],
                ),
              ),
            Expanded(
              child: list.isEmpty
                  ? EmptyState(
                      Icons.filter_alt_off_rounded,
                      const Tx('Няма записи с тези филтри.', 'No entries match these filters.').s,
                      action: TextButton(onPressed: () => setState(() => _level = _cat = null), child: Text(const Tx('Покажи всички', 'Show all').s)),
                    )
                  : LayoutBuilder(
                      builder: (context, box) {
                        final n = (box.maxWidth / 380).floor().clamp(1, 3);
                        final rows = (list.length / n).ceil();
                        return ListView.builder(
                          padding: const EdgeInsets.fromLTRB(12, 6, 12, 24),
                          itemCount: rows + 1,
                          itemBuilder: (context, r) {
                            if (r == rows) {
                              return Padding(
                                padding: const EdgeInsets.only(top: 8),
                                child: Text(
                                  '${list.length} ${const Tx('записа', 'entries').s}',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(color: Lab.of(context).dim),
                                ),
                              );
                            }
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  for (var k = 0; k < n; k++) ...[
                                    if (k > 0) const SizedBox(width: 8),
                                    Expanded(
                                      child: r * n + k < list.length ? EntryTile(list[r * n + k], showCategory: _cat == null) : const SizedBox(),
                                    ),
                                  ],
                                ],
                              ),
                            );
                          },
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
