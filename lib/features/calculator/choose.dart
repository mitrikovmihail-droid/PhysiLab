import 'package:material_ui/material_ui.dart';

import '../../app/app_state.dart';
import '../../calculator/spec.dart';
import '../../catalog/entry.dart';
import '../../visualizations/formula_view.dart';
import 'calculator_screen.dart';

/// Отваря калкулатора на записа; при няколко формули – избор.
void chooseCalculator(BuildContext context, Entry e) {
  final specs = FormulaSpec.of(e.id);
  if (specs.length == 1) return openCalculator(context, specs.single);
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    useSafeArea: true,
    builder: (c) => ConstrainedBox(
      constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(c).height * .8),
      child: ListView(
        shrinkWrap: true,
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
        children: [
          Text(
            const Tx('Коя формула да пресметнем?', 'Which formula should be calculated?').s,
            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
          ),
          for (final s in specs)
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: FormulaView.src(s.formula, color: Theme.of(c).colorScheme.onSurface, size: 17 * AppState.read(c).formulaScale),
              subtitle: Text(s.result.name.s),
              onTap: () {
                Navigator.pop(c);
                openCalculator(context, s);
              },
            ),
        ],
      ),
    ),
  );
}
