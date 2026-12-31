import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../app/app_state.dart';
import '../app/theme.dart';
import '../catalog/entry.dart';
import '../catalog/registry.dart';
import '../laboratory/lab_screen.dart';
import '../shared/section_art.dart';
import '../shared/widgets.dart';
import '../visualizations/palette.dart';
import 'calculator/calculator_screen.dart';
import 'catalog_screen.dart';
import 'constants_screen.dart';
import 'experiments_screen.dart';
import 'favorites_screen.dart';
import 'search_screen.dart';
import 'settings_screen.dart';
import 'units_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = AppState.of(context);
    final l = Lab.of(context);
    void go(Widget w) => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => w));
    final recent = [for (final id in app.recent.take(6)) ?Registry.byId(id)];
    int n(Section s) => Registry.bySection(s).length;
    final tiles = <(String, Tx, String, Color, Widget Function())>[
      for (final (s, c) in [
        (Section.laws, C.orange), (Section.electrotech, C.blue), (Section.electronics, C.violet), //
        (Section.components, C.teal), (Section.digital, C.green), (Section.telecom, C.pink),
      ])
        (s.name, s.name_, '${n(s)}', c, () => CatalogScreen(s)),
      ('lab', const Tx('Виртуална лаборатория', 'Virtual laboratory'), '', C.yellow, () => const LabScreen()),
      ('experiments', const Tx('Физични опити', 'Physics experiments'), '', C.green, () => const ExperimentsScreen()),
      ('constants', const Tx('Физични константи', 'Physical constants'), '', C.violet, () => const ConstantsScreen()),
      ('units', const Tx('Мерни единици', 'Units of measurement'), '', C.blue, () => const UnitsScreen()),
      ('calculator', const Tx('Калкулатор', 'Calculator'), '', C.teal, () => const CalculatorHome()),
      (
        'favorites',
        const Tx('Любими', 'Favourites'),
        app.favorites.isEmpty ? '' : '${app.favorites.length}',
        C.orange,
        () => const FavoritesScreen(),
      ),
    ];
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
          child: PageWidth(
            max: 980,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('PhysiLab', style: TextStyle(fontSize: 30, fontWeight: FontWeight.w800, height: 1.1, letterSpacing: -.6)),
                          const SizedBox(height: 2),
                          Text(
                            const Tx('Физиката в действие', 'Physics in action').s,
                            style: TextStyle(color: Theme.of(context).colorScheme.primary, fontWeight: FontWeight.w600),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: const Tx('Настройки', 'Settings').s,
                      onPressed: () => go(const SettingsScreen()),
                      icon: SizedBox(
                        width: 24,
                        height: 24,
                        child: CustomPaint(painter: SectionGlyph('settings', Theme.of(context).colorScheme.onSurface)),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Panel(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
                  onTap: () => go(const SearchScreen()),
                  child: Row(
                    children: [
                      Icon(Icons.search_rounded, color: l.dim),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          const Tx('Търсене на закон, компонент, формула…', 'Search a law, component, formula…').s,
                          style: TextStyle(color: l.dim),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                _TileGrid([for (final (k, t, c, col, w) in tiles) _HomeTile(k, t.s, c, col, () => go(w()))]),
                if (recent.isNotEmpty) ...[
                  const SizedBox(height: 22),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          const Tx('Последно разглеждани', 'Recently viewed').s,
                          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
                        ),
                      ),
                      TextButton(onPressed: app.clearRecent, child: Text(const Tx('Изчисти', 'Clear').s)),
                    ],
                  ),
                  const SizedBox(height: 6),
                  AdaptiveList(children: [for (final e in recent) EntryTile(e)]),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _TileGrid extends StatelessWidget {
  const _TileGrid(this.tiles);
  final List<Widget> tiles;
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, c) {
      final n = (c.maxWidth / (158 * math.pow(MediaQuery.textScalerOf(context).scale(1).clamp(1, 2), .8))).floor().clamp(1, 5);
      const g = 8.0;
      final rows = <Widget>[];
      for (var i = 0; i < tiles.length; i += n) {
        rows.add(
          Padding(
            padding: const EdgeInsets.only(bottom: g),
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (var k = 0; k < n; k++) ...[
                    if (k > 0) const SizedBox(width: g),
                    Expanded(child: i + k < tiles.length ? tiles[i + k] : const SizedBox()),
                  ],
                ],
              ),
            ),
          ),
        );
      }
      return Column(children: rows);
    },
  );
}

class _HomeTile extends StatelessWidget {
  const _HomeTile(this.kind, this.title, this.count, this.color, this.onTap);
  final String kind, title, count;
  final Color color;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final c = dark ? color : Color.lerp(color, Colors.black, .42)!;
    return Panel(
      onTap: onTap,
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(width: 38, height: 38, child: CustomPaint(painter: SectionGlyph(kind, c))),
              const Spacer(),
              if (count.isNotEmpty)
                Text(
                  count,
                  style: TextStyle(color: Lab.of(context).dim, fontWeight: FontWeight.w600),
                ),
            ],
          ),
          const SizedBox(height: 10),
          Text(title, style: const TextStyle(fontWeight: FontWeight.w600, height: 1.25)),
        ],
      ),
    );
  }
}
