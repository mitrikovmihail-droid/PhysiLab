import 'package:material_ui/material_ui.dart';

import '../app/app_state.dart';
import '../app/theme.dart';
import '../catalog/entry.dart';
import '../features/entry/entry_screen.dart';
import '../visualizations/formula_view.dart';
import 'section_art.dart';

/// Плоска панелна повърхност.
class Panel extends StatelessWidget {
  const Panel({super.key, required this.child, this.padding = const EdgeInsets.all(14), this.onTap, this.accent});
  final Widget child;
  final EdgeInsets padding;
  final VoidCallback? onTap;
  final Color? accent;
  @override
  Widget build(BuildContext context) {
    final l = Lab.of(context);
    return Material(
      color: l.panel,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: BorderSide(color: accent ?? l.stroke),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(padding: padding, child: child),
      ),
    );
  }
}

/// Ограничава ширината на текстовото съдържание на големи екрани.
class PageWidth extends StatelessWidget {
  const PageWidth({super.key, required this.child, this.max = 860});
  final Widget child;
  final double max;
  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.topCenter,
    child: ConstrainedBox(
      constraints: BoxConstraints(maxWidth: max),
      child: child,
    ),
  );
}

class EmptyState extends StatelessWidget {
  const EmptyState(this.icon, this.text, {super.key, this.action});
  final IconData icon;
  final String text;
  final Widget? action;
  @override
  Widget build(BuildContext context) => Center(
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 44, color: Lab.of(context).dim),
          const SizedBox(height: 14),
          Text(
            text,
            textAlign: TextAlign.center,
            style: TextStyle(color: Lab.of(context).dim, height: 1.4),
          ),
          if (action != null) ...[const SizedBox(height: 14), action!],
        ],
      ),
    ),
  );
}

/// Ред от каталога: рисунка, име, категория и водеща формула.
class EntryTile extends StatelessWidget {
  const EntryTile(this.e, {super.key, this.showCategory = true});
  final Entry e;
  final bool showCategory;
  @override
  Widget build(BuildContext context) {
    final s = AppState.of(context);
    final l = Lab.of(context);
    final scheme = Theme.of(context).colorScheme;
    return Panel(
      padding: const EdgeInsets.fromLTRB(12, 10, 4, 10),
      onTap: () => openEntry(context, e),
      child: Row(
        children: [
          SizedBox(width: 46, height: 46, child: CustomPaint(painter: EntryGlyph(e, Theme.of(context).brightness == Brightness.dark))),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(e.name.s, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15, height: 1.25)),
                const SizedBox(height: 2),
                Text(showCategory ? e.cat.name_.s : e.level.name_.s, style: TextStyle(fontSize: 12, color: l.dim)),
                if (e.formula != null) ...[const SizedBox(height: 3), FormulaView.src(e.formula!, color: scheme.primary, size: 14)],
              ],
            ),
          ),
          IconButton(
            tooltip: s.isFavorite(e.id)
                ? const Tx('Премахни от любими', 'Remove from favourites').s
                : const Tx('Добави в любими', 'Add to favourites').s,
            icon: Icon(s.isFavorite(e.id) ? Icons.star_rounded : Icons.star_outline_rounded, color: s.isFavorite(e.id) ? scheme.tertiary : l.dim),
            onPressed: () => s.toggleFavorite(e.id),
          ),
        ],
      ),
    );
  }
}

void openEntry(BuildContext context, Entry e) => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => EntryScreen(e)));

/// Мрежа, която минава от една към повече колони според ширината.
class AdaptiveList extends StatelessWidget {
  const AdaptiveList({super.key, required this.children, this.min = 330, this.gap = 8});
  final List<Widget> children;
  final double min, gap;
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, c) {
      final n = (c.maxWidth / min).floor().clamp(1, 4);
      if (n == 1) {
        return Column(
          children: [
            for (final w in children)
              Padding(
                padding: EdgeInsets.only(bottom: gap),
                child: w,
              ),
          ],
        );
      }
      final w = (c.maxWidth - gap * (n - 1)) / n;
      return Wrap(
        spacing: gap,
        runSpacing: gap,
        children: [for (final x in children) SizedBox(width: w, child: x)],
      );
    },
  );
}
