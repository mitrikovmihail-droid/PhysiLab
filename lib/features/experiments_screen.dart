import 'package:material_ui/material_ui.dart';

import '../app/theme.dart';
import '../catalog/experiments.dart';
import '../catalog/registry.dart';
import '../core/tx.dart';
import '../shared/section_art.dart';
import '../shared/widgets.dart';
import 'entry/entry_screen.dart';

/// Раздел „Физични опити“: втори вход към същите модели, с измервания.
class ExperimentsScreen extends StatelessWidget {
  const ExperimentsScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final l = Lab.of(context), dark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      appBar: AppBar(title: Text(const Tx('Физични опити', 'Physics experiments').s)),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(12, 4, 12, 24),
          child: PageWidth(
            max: 980,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  const Tx(
                    'Задайте условията, пуснете опита и записвайте измервания в таблица.',
                    'Set the conditions, run the experiment and record measurements in a table.',
                  ).s,
                  style: TextStyle(color: l.dim),
                ),
                for (final (title, list) in experiments) ...[
                  Padding(
                    padding: const EdgeInsets.fromLTRB(2, 18, 2, 8),
                    child: Text(title.s, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                  ),
                  AdaptiveList(
                    children: [
                      for (final x in list)
                        if (Registry.byId(x.id) case final e?)
                          Panel(
                            padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
                            onTap: () =>
                                Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => EntryScreen(e, demo: x.demo, measure: true))),
                            child: Row(
                              children: [
                                SizedBox(width: 46, height: 46, child: CustomPaint(painter: EntryGlyph(e, dark))),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Text(e.name.s, style: const TextStyle(fontWeight: FontWeight.w600)),
                                ),
                                const Icon(Icons.chevron_right_rounded),
                              ],
                            ),
                          ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
