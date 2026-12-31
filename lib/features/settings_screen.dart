import 'package:flutter/services.dart';

import '../storage/archive.dart';

import 'package:material_ui/material_ui.dart';

import '../app/app_state.dart';
import '../app/theme.dart';
import '../catalog/registry.dart';
import '../core/format.dart';
import '../core/tx.dart';
import '../shared/widgets.dart';
import '../visualizations/formula_view.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  static const _files = MethodChannel('com.mitrikov.physilab/archive');
  Future<void> _archive(BuildContext context, AppState state, bool save) async {
    void show(Tx message) {
      if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message.s)));
    }

    try {
      if (save) {
        final data = await state.exportArchive();
        if (await _files.invokeMethod<String>('export', data) == 'ok') {
          show(const Tx('Архивът е записан.', 'Archive saved.'));
        }
        return;
      }
      final data = await _files.invokeMethod<String>('import');
      if (data == null || !context.mounted) return;
      final backup = LabArchive.decode(data), n = backup.circuits.length, d = backup.boards.length;
      final ok = await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
          title: Text(const Tx('Възстановяване от архив', 'Restore backup').s),
          content: Text(
            Tx(
              'Добавяне на $n аналогови и $d цифрови схеми и любими и замяна на настройките? Съществуващите схеми остават.',
              'Add $n analogue and $d digital circuits and favourites and replace settings? Existing circuits will be kept.',
            ).s,
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(c, false), child: Text(const Tx('Отказ', 'Cancel').s)),
            FilledButton(onPressed: () => Navigator.pop(c, true), child: Text(const Tx('Възстанови', 'Restore').s)),
          ],
        ),
      );
      if (ok != true) return;
      await state.importArchive(data);
      show(
        state.temporary
            ? const Tx('Данните са само във временната памет.', 'Restored in temporary memory only.')
            : const Tx('Архивът е възстановен.', 'Backup restored.'),
      );
    } catch (_) {
      show(
        const Tx('Неуспешна операция. Проверете файла, версията и свободното място.', 'Operation failed. Check file, version and available storage.'),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = AppState.of(context);
    final l = Lab.of(context);
    final scheme = Theme.of(context).colorScheme;
    Widget head(Tx t) => Padding(
      padding: const EdgeInsets.fromLTRB(4, 20, 4, 6),
      child: Text(
        t.s,
        style: TextStyle(fontWeight: FontWeight.w800, color: scheme.primary),
      ),
    );
    Widget slider(Tx t, double v, double a, double b, int div, String Function(double) f, void Function(AppState s, double v) set) => Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text(t.s)),
              Text(f(v), style: TextStyle(color: l.dim)),
            ],
          ),
          Slider(value: v.clamp(a, b), min: a, max: b, divisions: div, onChanged: (x) => s.update((s) => set(s, x))),
        ],
      ),
    );
    Widget sw(Tx t, Tx sub, bool v, void Function(AppState s, bool v) set) => SwitchListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 4),
      title: Text(t.s),
      subtitle: Text(sub.s, style: TextStyle(color: l.dim, fontSize: 12.5)),
      value: v,
      onChanged: (x) => s.update((s) => set(s, x)),
    );
    String pct(double v) => '${(v * 100).round()} %';
    return Scaffold(
      appBar: AppBar(title: Text(const Tx('Настройки', 'Settings').s)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(14, 0, 14, 28),
          children: [
            PageWidth(
              max: 680,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  head(const Tx('Език и изглед', 'Language and appearance')),
                  SegmentedButton<String>(
                    segments: const [
                      ButtonSegment(value: 'bg', label: Text('Български')),
                      ButtonSegment(value: 'en', label: Text('English')),
                    ],
                    selected: {s.lang},
                    onSelectionChanged: (v) => s.update((s) => s.lang = v.first),
                  ),
                  const SizedBox(height: 10),
                  SegmentedButton<bool>(
                    segments: [
                      ButtonSegment(value: true, icon: const Icon(Icons.dark_mode_outlined), label: Text(const Tx('Тъмна', 'Dark').s)),
                      ButtonSegment(value: false, icon: const Icon(Icons.light_mode_outlined), label: Text(const Tx('Светла', 'Light').s)),
                    ],
                    selected: {s.dark},
                    onSelectionChanged: (v) => s.update((s) => s.dark = v.first),
                  ),
                  const SizedBox(height: 14),
                  slider(const Tx('Размер на текста', 'Text size'), s.textScale, .8, 1.6, 8, pct, (s, v) => s.textScale = v),
                  slider(const Tx('Размер на формулите', 'Formula size'), s.formulaScale, .8, 1.8, 10, pct, (s, v) => s.formulaScale = v),
                  Panel(
                    child: Center(
                      child: FormulaView.src(r'U = I R', color: scheme.onSurface, size: 19 * s.formulaScale),
                    ),
                  ),
                  head(const Tx('Калкулатор', 'Calculator')),
                  Row(
                    children: [
                      Expanded(child: Text(const Tx('Десетични знаци в резултата', 'Decimal places in results').s)),
                      DropdownButton<int>(
                        value: s.calcDecimals,
                        items: [
                          for (var n = -1; n <= 10; n++)
                            DropdownMenuItem(value: n, child: Text(n < 0 ? const Tx('автоматично', 'automatic').s : '$n')),
                        ],
                        onChanged: (v) => s.update((s) => s.calcDecimals = v!),
                      ),
                    ],
                  ),
                  sw(
                    const Tx('Научен запис', 'Scientific notation'),
                    const Tx('Променя само показването, не и точността на сметката', 'Changes only the display, not the precision'),
                    s.calcScientific,
                    (s, v) => s.calcScientific = v,
                  ),
                  Text(
                    const Tx(
                      'Калкулаторът пази само последните 10 завършени изчисления. При единадесетото най-старото се изтрива. Те се съхраняват на устройството и влизат в локалния архив.',
                      'The calculator keeps only the last 10 completed calculations. The eleventh removes the oldest one. They stay on the device and are included in the local backup.',
                    ).s,
                    style: TextStyle(color: l.dim, fontSize: 12.5),
                  ),
                  head(const Tx('Графика', 'Graphics')),
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    children: [
                      for (final p in GraphicsProfile.values)
                        ChoiceChip(label: Text(p.label.s), selected: s.profile == p, onSelected: (_) => s.update((s) => s.profile = p)),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    const Tx(
                      'Качеството променя само украсата. Изчисленията, стойностите и маркерите на тока остават същите.',
                      'Quality changes only the decoration. Calculations, values and current markers stay the same.',
                    ).s,
                    style: TextStyle(color: l.dim, fontSize: 12.5),
                  ),
                  const SizedBox(height: 10),
                  slider(const Tx('Скорост на анимациите', 'Animation speed'), s.speed, .25, 3, 11, (v) => '${fmt(v, 3)}×', (s, v) => s.speed = v),
                  Row(
                    children: [
                      Expanded(child: Text(const Tx('Максимален брой кадри в секунда', 'Maximum frames per second').s)),
                      DropdownButton<int>(
                        value: s.maxFps,
                        items: [
                          for (final f in {15, 30, 60, 90, 120, s.maxFps}.toList()..sort()) DropdownMenuItem(value: f, child: Text('$f')),
                        ],
                        onChanged: (v) => s.update((s) => s.maxFps = v!),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  slider(const Tx('Количество частици', 'Particle amount'), s.particles, .2, 2, 9, pct, (s, v) => s.particles = v),
                  sw(
                    const Tx('Светлинни ефекти', 'Glow effects'),
                    const Tx('Ореоли около маркерите и светещите тела', 'Halos around markers and luminous bodies'),
                    s.glow,
                    (s, v) => s.glow = v,
                  ),
                  head(const Tx('Натоварване и достъпност', 'Load and accessibility')),
                  sw(
                    const Tx('Намалено натоварване', 'Reduced load'),
                    const Tx('Най-ниско качество и до 30 кадъра – за по-стари телефони', 'Lowest quality and up to 30 frames – for older phones'),
                    s.reducedLoad,
                    (s, v) => s.reducedLoad = v,
                  ),
                  sw(
                    const Tx('Пестене на батерия', 'Battery saver'),
                    const Tx('До 30 кадъра и умерени ефекти', 'Up to 30 frames and moderate effects'),
                    s.batterySaver,
                    (s, v) => s.batterySaver = v,
                  ),
                  sw(
                    const Tx('Намалено движение', 'Reduced motion'),
                    const Tx('Без преходи и автоматично превъртане на текста', 'No transitions or automatic text scrolling'),
                    s.reducedMotion,
                    (s, v) => s.reducedMotion = v,
                  ),
                  const SizedBox(height: 14),
                  OutlinedButton.icon(
                    icon: const Icon(Icons.settings_backup_restore_rounded),
                    label: Text(const Tx('Нулиране на настройките', 'Reset settings').s),
                    onPressed: () async {
                      final ok = await showDialog<bool>(
                        context: context,
                        builder: (c) => AlertDialog(
                          title: Text(const Tx('Нулиране на настройките?', 'Reset settings?').s),
                          content: Text(const Tx('Любимите и запазените схеми остават.', 'Favourites and saved circuits are kept.').s),
                          actions: [
                            TextButton(onPressed: () => Navigator.pop(c, false), child: Text(const Tx('Отказ', 'Cancel').s)),
                            FilledButton(onPressed: () => Navigator.pop(c, true), child: Text(const Tx('Нулирай', 'Reset').s)),
                          ],
                        ),
                      );
                      if (ok ?? false) s.resetSettings();
                    },
                  ),
                  head(const Tx('Локален архив', 'Local backup')),
                  Text(
                    const Tx(
                      'JSON файл със запазени аналогови и цифрови схеми, любими, изчисления и настройки. До 4 MiB. Запазете черновата си като схема преди експортиране.',
                      'JSON file with saved analogue and digital circuits, favourites, calculations and settings. Up to 4 MiB. Save your draft as a circuit before exporting.',
                    ).s,
                  ),
                  OutlinedButton.icon(
                    icon: const Icon(Icons.file_upload_outlined),
                    label: Text(const Tx('Експортирай архив', 'Export backup').s),
                    onPressed: () => _archive(context, s, true),
                  ),
                  OutlinedButton.icon(
                    icon: const Icon(Icons.file_download_outlined),
                    label: Text(const Tx('Импортирай архив', 'Import backup').s),
                    onPressed: () => _archive(context, s, false),
                  ),
                  head(const Tx('За приложението', 'About')),
                  Text(
                    Tx(
                      'PhysiLab 2.0 preview · ${Registry.all.length} записа в каталога. Работи изцяло офлайн, без регистрация, реклами и събиране на данни. Симулациите са образователни модели; условията и ограниченията им са описани в раздел „Теория“ на всеки запис.',
                      'PhysiLab 2.0 preview · ${Registry.all.length} catalogue entries. Works fully offline, with no registration, ads or data collection. The simulations are educational models; their conditions and limits are described in the “Theory” tab of each entry.',
                    ).s,
                    style: TextStyle(color: l.dim, height: 1.45),
                  ),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton(
                      onPressed: () => showLicensePage(context: context, applicationName: 'PhysiLab', applicationVersion: '2.0.0-preview.1'),
                      child: Text(const Tx('Лицензи', 'Licences').s),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
