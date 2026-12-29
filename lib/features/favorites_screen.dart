import 'package:material_ui/material_ui.dart';

import '../app/app_state.dart';
import '../catalog/registry.dart';
import '../core/tx.dart';
import '../shared/widgets.dart';

class FavoritesScreen extends StatelessWidget {
  const FavoritesScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final list = [for (final id in AppState.of(context).favorites) ?Registry.byId(id)];
    return Scaffold(
      appBar: AppBar(title: Text(const Tx('Любими', 'Favourites').s)),
      body: SafeArea(
        child: list.isEmpty
            ? EmptyState(
                Icons.star_outline_rounded,
                const Tx(
                  'Докоснете звездата до закон или компонент, за да го намирате бързо тук.',
                  'Tap the star next to a law or component to find it quickly here.',
                ).s,
              )
            : ListView(
                padding: const EdgeInsets.fromLTRB(12, 6, 12, 24),
                children: [
                  PageWidth(max: 980, child: AdaptiveList(children: [for (final e in list) EntryTile(e)])),
                ],
              ),
      ),
    );
  }
}
