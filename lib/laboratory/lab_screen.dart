import 'package:material_ui/material_ui.dart';

import '../electronics/schematic.dart';

class LabScreen extends StatelessWidget {
  const LabScreen({super.key, this.initial, this.title, this.tranHint});
  final Schematic? initial;
  final String? title;
  final double? tranHint;
  @override
  Widget build(BuildContext context) => const Placeholder();
}
