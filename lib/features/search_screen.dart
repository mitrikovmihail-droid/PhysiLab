import 'package:material_ui/material_ui.dart';

import '../catalog/registry.dart';
import '../core/tx.dart';
import '../shared/widgets.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});
  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final _c = TextEditingController();
  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final q = _c.text;
    final r = Registry.search(q);
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: TextField(
          controller: _c,
          autofocus: true,
          textInputAction: TextInputAction.search,
          onChanged: (_) => setState(() {}),
          decoration: InputDecoration(
            border: InputBorder.none,
            hintText: const Tx('Закон, компонент, величина, формула', 'Law, component, quantity, formula').s,
            suffixIcon: q.isEmpty
                ? null
                : IconButton(icon: const Icon(Icons.close_rounded), tooltip: const Tx('Изчисти', 'Clear').s, onPressed: () => setState(_c.clear)),
          ),
        ),
      ),
      body: SafeArea(
        child: q.trim().isEmpty
            ? EmptyState(
                Icons.search_rounded,
                const Tx(
                  'Търсете на български или английски: „Ом“, „diode“, „резонанс“, „E = m c^2“, „напрежение“.',
                  'Search in Bulgarian or English: “Ohm”, “диод”, “resonance”, “E = m c^2”, “voltage”.',
                ).s,
              )
            : r.isEmpty
            ? EmptyState(Icons.search_off_rounded, const Tx('Няма резултати. Опитайте с по-кратка дума.', 'No results. Try a shorter word.').s)
            : ListView.separated(
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 24),
                itemCount: r.length,
                separatorBuilder: (_, _) => const SizedBox(height: 8),
                itemBuilder: (_, i) => PageWidth(child: EntryTile(r[i])),
              ),
      ),
    );
  }
}
