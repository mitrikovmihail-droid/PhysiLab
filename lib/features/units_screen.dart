import 'package:material_ui/material_ui.dart';

import '../app/theme.dart';
import '../core/format.dart';
import '../core/tx.dart';
import '../core/units.dart';
import '../shared/widgets.dart';

class UnitsScreen extends StatefulWidget {
  const UnitsScreen({super.key});
  @override
  State<UnitsScreen> createState() => _UnitsScreenState();
}

class _UnitsScreenState extends State<UnitsScreen> {
  UnitGroup _g = unitGroups.first;
  late Unit _from = _g.units.first;
  final _c = TextEditingController(text: '1');

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = Lab.of(context);
    final scheme = Theme.of(context).colorScheme;
    final x = double.tryParse(_c.text.trim().replaceAll(',', '.').replaceAll('−', '-'));
    final belowZero = _g.id == 'temp' && x != null && convertUnit(x, _from, _g.units.first) < -1e-9;
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: Text(const Tx('Мерни единици', 'Units of measurement').s),
          bottom: TabBar(
            tabs: [
              Tab(text: const Tx('Преобразуване', 'Converter').s),
              Tab(text: const Tx('Единици на SI', 'SI units').s),
            ],
          ),
        ),
        body: SafeArea(
          child: TabBarView(
            children: [
              ListView(
                padding: const EdgeInsets.fromLTRB(12, 12, 12, 24),
                children: [
                  PageWidth(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        DropdownButtonFormField<UnitGroup>(
                          initialValue: _g,
                          isExpanded: true,
                          decoration: InputDecoration(labelText: const Tx('Величина', 'Quantity').s, border: const OutlineInputBorder()),
                          items: [for (final g in unitGroups) DropdownMenuItem(value: g, child: Text(g.name.s))],
                          onChanged: (g) => setState(() {
                            _g = g!;
                            _from = g.units.first;
                          }),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: TextField(
                                controller: _c,
                                keyboardType: const TextInputType.numberWithOptions(decimal: true, signed: true),
                                onChanged: (_) => setState(() {}),
                                decoration: InputDecoration(
                                  labelText: const Tx('Стойност', 'Value').s,
                                  border: const OutlineInputBorder(), //
                                  errorText: x == null
                                      ? const Tx('Въведете число', 'Enter a number').s
                                      : (belowZero ? const Tx('Под абсолютната нула', 'Below absolute zero').s : null),
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: DropdownButtonFormField<Unit>(
                                key: ValueKey(_g.id),
                                initialValue: _from,
                                isExpanded: true,
                                decoration: InputDecoration(labelText: const Tx('Единица', 'Unit').s, border: const OutlineInputBorder()),
                                items: [
                                  for (final u in _g.units)
                                    DropdownMenuItem(
                                      value: u,
                                      child: Text('${u.symbol} — ${u.name.s}', overflow: TextOverflow.ellipsis),
                                    ),
                                ],
                                onChanged: (u) => setState(() => _from = u!),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        if (x != null && !belowZero)
                          for (final u in _g.units)
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 8),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Text(u.name.s, style: TextStyle(color: identical(u, _from) ? scheme.primary : l.dim)),
                                  ),
                                  Text('${fmt(convertUnit(x, _from, u), 7)} ${u.symbol}', style: const TextStyle(fontWeight: FontWeight.w600)),
                                ],
                              ),
                            ),
                        const SizedBox(height: 8),
                        Text('${const Tx('Размерност в SI', 'SI dimension').s}: ${_g.dimension}', style: TextStyle(color: l.dim, fontSize: 13)),
                      ],
                    ),
                  ),
                ],
              ),
              ListView.separated(
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 24),
                itemCount: siUnits.length,
                separatorBuilder: (_, _) => const PageWidth(child: Divider()),
                itemBuilder: (_, i) {
                  final u = siUnits[i];
                  return PageWidth(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 9),
                      child: Row(
                        children: [
                          SizedBox(
                            width: 52,
                            child: Text(
                              u.unit,
                              style: TextStyle(color: scheme.primary, fontWeight: FontWeight.w800, fontSize: 17),
                            ),
                          ),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(u.name.s, style: const TextStyle(fontWeight: FontWeight.w600)),
                                Text(u.quantity.s, style: TextStyle(color: l.dim, fontSize: 13)),
                              ],
                            ),
                          ),
                          Text(i < 7 ? const Tx('основна', 'base').s : u.expr, style: TextStyle(color: l.dim)),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
