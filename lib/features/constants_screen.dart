import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../app/theme.dart';
import '../core/constants.dart';
import '../core/format.dart';
import '../core/tx.dart';
import '../shared/widgets.dart';
import '../visualizations/formula_view.dart';

class ConstantsScreen extends StatefulWidget {
  const ConstantsScreen({super.key});
  @override
  State<ConstantsScreen> createState() => _ConstantsScreenState();
}

class _ConstantsScreenState extends State<ConstantsScreen> {
  String _q = '';

  static String _tex(ConstantInfo c) {
    if (c.symbol.length > 1 && !c.symbol.contains('_')) return '\\t{${c.symbol}}';
    final i = c.symbol.indexOf('_');
    return i < 0 ? c.symbol : '${c.symbol.substring(0, i)}_{${c.symbol.substring(i + 1)}}';
  }

  @override
  Widget build(BuildContext context) {
    final l = Lab.of(context);
    final scheme = Theme.of(context).colorScheme;
    final list = physicalConstants.where((c) => c.name.matches(_q) || c.symbol.toLowerCase().contains(_q)).toList();
    return Scaffold(
      appBar: AppBar(title: Text(const Tx('Физични константи', 'Physical constants').s)),
      body: SafeArea(
        child: PageWidth(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
                child: TextField(
                  onChanged: (v) => setState(() => _q = v.trim().toLowerCase()),
                  decoration: InputDecoration(
                    prefixIcon: const Icon(Icons.search_rounded),
                    hintText: const Tx('Име или символ', 'Name or symbol').s,
                    isDense: true,
                    border: const OutlineInputBorder(),
                  ),
                ),
              ),
              Expanded(
                child: ListView.separated(
                  padding: const EdgeInsets.fromLTRB(12, 0, 12, 24),
                  itemCount: list.length,
                  separatorBuilder: (_, _) => const Divider(),
                  itemBuilder: (context, i) {
                    final c = list[i];
                    return InkWell(
                      onTap: () {
                        Clipboard.setData(ClipboardData(text: '${c.value}'));
                        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('${const Tx('Копирано', 'Copied').s}: ${c.value}')));
                      },
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 11),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            SizedBox(width: 62, child: FormulaView.src(_tex(c), color: scheme.primary, size: 22)),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(c.name.s, style: const TextStyle(fontWeight: FontWeight.w600)),
                                  const SizedBox(height: 3),
                                  Text('${fmt(c.value, 12)} ${c.unit}', style: const TextStyle(fontSize: 15)),
                                  const SizedBox(height: 3),
                                  Text(
                                    '${c.uncertainty == 0 ? '' : '± ${fmt(c.uncertainty, 2)} ${c.unit}. '}${c.note.s} ${c.source}',
                                    style: TextStyle(color: l.dim, fontSize: 12.5, height: 1.35),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
