import 'package:material_ui/material_ui.dart';

import '../app/app_state.dart';
import '../core/tx.dart';
import '../digital/coupler.dart';
import '../electronics/schematic.dart';
import 'lab_model.dart';

class RoutingPicker extends StatelessWidget {
  const RoutingPicker(this.lab, this.part, {super.key});
  final LabModel lab;
  final Part part;
  Routing get config => part.routing ?? Routing.direct;

  Future<void> choose(BuildContext context) async {
    final app = AppState.read(context);
    try {
      final count = app.boardCount;
      final k = await showModalBottomSheet<int>(
        context: context,
        builder: (ctx) => SafeArea(
          child: ListView.builder(
            itemCount: count + 1,
            itemBuilder: (_, i) => ListTile(
              title: Text(i == 0 ? const Tx('Директно АЦП → ЦАП', 'Direct ADC → DAC').s : '${const Tx('Копие на схема', 'Copy circuit').s} #$i'),
              onTap: () => Navigator.pop(ctx, i),
            ),
          ),
        ),
      );
      if (k == null || !context.mounted) return;
      if (k == 0) {
        lab.setRouting(part.id, Routing.direct);
        return;
      }
      final board = app.boardAt(k - 1);
      if (board.floating != null || board.compile().oscillates) throw const FormatException();
      final outs = board.blocks.expand((b) => b.outputs).toList();
      lab.setRouting(part.id, Routing(board, [for (var i = 0; i < 4; i++) i < outs.length ? outs[i] : '0']));
    } on Object {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(const Tx('Проверете записа, свободните входове и обратните връзки.', 'Check saved data, floating inputs and feedback.').s),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final r = config;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          const Tx(
            'AIN → A…D от бит 0 до 3. CLK и E имат прагове 0,3 и 0,7 от VDD. F…H са 0. Бит 3 управлява Y и ключа.',
            'AIN → A…D from bit 0 to 3. CLK and E thresholds are 0.3 and 0.7 of VDD. F…H are 0. Bit 3 drives Y and the switch.',
          ).s,
        ),
        OutlinedButton(onPressed: () => choose(context), child: Text(const Tx('Избери запазена цифрова схема', 'Choose saved logic board').s)),
        for (final b in r.board.blocks) Text('B${b.id} · ${b.module.title.s} · ${b.links.entries.map((e) => "${e.key} ← ${e.value}").join(", ")}'),
        Wrap(
          children: [
            for (var i = 0; i < 4; i++)
              PopupMenuButton<String>(
                tooltip: 'DAC$i',
                itemBuilder: (_) => [for (final net in r.board.signals) PopupMenuItem(value: net, child: Text(net))],
                onSelected: (net) => lab.setRouting(part.id, Routing(r.board, List<String>.of(r.bits)..[i] = net)),
                child: Padding(padding: const EdgeInsets.all(10), child: Text('DAC$i ← ${r.bits[i]} ▾')),
              ),
          ],
        ),
      ],
    );
  }
}
