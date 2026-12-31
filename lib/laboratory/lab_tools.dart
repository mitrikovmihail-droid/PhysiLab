import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../circuit_solver/engine.dart';
import '../core/format.dart';
import '../core/tx.dart';
import '../features/demo/session.dart';
import '../electronics/component_tester.dart';
import '../electronics/parts.dart';
import '../electronics/schematic.dart';
import '../electronics/spice.dart';
import '../electronics/steady_state.dart';
import '../export/csv.dart';
import '../export/files.dart';
import '../shared/section_art.dart';
import '../visualizations/palette.dart';
import 'board_views.dart';
import 'data_logger.dart';
import 'lab_model.dart';
import 'phone_sensors.dart';
import 'smith_painter.dart';

void _note(BuildContext context, Tx t) => ScaffoldMessenger.of(context)
  ..hideCurrentSnackBar()
  ..showSnackBar(SnackBar(content: Text(t.s)));

/// Запис чрез системния диалог със съобщение за резултата.
Future<void> exportFile(BuildContext context, String name, String mime, List<int> bytes) async {
  Tx r;
  try {
    r = await saveFile(name, mime, Uint8List.fromList(bytes))
        ? const Tx('Файлът е записан.', 'The file is saved.')
        : const Tx('Записът е отказан.', 'Saving was cancelled.');
  } on Exception {
    r = const Tx('Файлът не можа да се запише.', 'The file could not be saved.');
  }
  if (context.mounted) _note(context, r);
}

void _open(BuildContext c, Widget w) => Navigator.of(c).push(MaterialPageRoute<void>(builder: (_) => w));

/// Списък с инструментите на лабораторията.
Future<void> showLabTools(BuildContext context, LabModel m, {required VoidCallback onReplaced}) => showModalBottomSheet<void>(
  context: context,
  showDragHandle: true,
  isScrollControlled: true,
  builder: (sheet) {
    void go(VoidCallback f) {
      Navigator.pop(sheet);
      f();
    }

    Widget item(IconData i, Tx t, Tx d, VoidCallback? f) =>
        ListTile(leading: Icon(i), title: Text(t.s), subtitle: Text(d.s), enabled: f != null, onTap: f == null ? null : () => go(f));
    final any = m.sch.parts.any((p) => p.type != 'gnd');
    return SafeArea(
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            item(
              Icons.table_chart_outlined,
              const Tx('Записвач на данни', 'Data logger'),
              const Tx('Записва каналите на осцилоскопа и ги изнася в CSV', 'Records the scope channels and exports CSV'),
              () => showModalBottomSheet<void>(context: context, showDragHandle: true, isScrollControlled: true, builder: (_) => LoggerSheet(m)),
            ),
            item(
              Icons.thermostat_rounded,
              m.thermal ? const Tx('Скрий топлинния изглед', 'Hide the thermal view') : const Tx('Топлинен изглед', 'Thermal view'),
              const Tx('Приблизителна температура при 25 °C околна среда', 'Approximate temperature at 25 °C ambient'),
              m.toggleThermal,
            ),
            item(
              Icons.description_outlined,
              const Tx('SPICE файл', 'SPICE file'),
              const Tx('Изнасяне и внасяне на схемата като текст', 'Export and import the circuit as text'),
              () => _open(context, SpicePage(m, onReplaced: onReplaced)),
            ),
            item(
              Icons.grid_on_rounded,
              const Tx('Макетна платка', 'Breadboard'),
              const Tx('Подреждане на схемата в отвори и мостове', 'The circuit placed in holes and jumpers'),
              any ? () => _open(context, BreadboardPage(m.sch.copy())) : null,
            ),
            item(
              Icons.developer_board_rounded,
              const Tx('Печатна платка', 'Printed circuit board'),
              const Tx('Автоматично прокарване, проверка и Gerber', 'Automatic routing, checks and Gerber'),
              any ? () => _open(context, PcbPage(m.sch.copy(), live: m.netCurrents())) : null,
            ),
            item(
              Icons.category_outlined,
              const Tx('Графични символи', 'Graphic symbols'),
              const Tx('Символ, означение и изводи на всеки компонент', 'Symbol, designator and terminals of every part'),
              () => _open(context, const SymbolsPage()),
            ),
            item(
              Icons.sensors_rounded,
              const Tx('Сензори на телефона', 'Phone sensors'),
              const Tx('Истински показания, ако устройството има сензори', 'Real readings if the device has sensors'),
              () => _open(context, const SensorsPage()),
            ),
          ],
        ),
      ),
    );
  },
);

/// Записвач: интервал, състояние и износ.
class LoggerSheet extends StatefulWidget {
  const LoggerSheet(this.m, {super.key});
  final LabModel m;
  @override
  State<LoggerSheet> createState() => _LoggerSheetState();
}

class _LoggerSheetState extends State<LoggerSheet> {
  double _k = 1;
  LabModel get m => widget.m;
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: m,
    builder: (context, _) {
      // Базовият интервал следва времевия мащаб: 20 отчета за екранна секунда.
      final dt = math.max(m.minInterval, m.timeScale / 20 * _k);
      final l = m.logger;
      final ready = m.powered && m.probes.isNotEmpty;
      return SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(const Tx('Записвач на данни', 'Data logger').s, style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 8),
              if (!ready)
                Text(
                  const Tx(
                    'Включете схемата и изберете поне един канал на осцилоскопа.',
                    'Switch the circuit on and choose at least one scope channel.',
                  ).s,
                )
              else
                Text('${const Tx('Канали', 'Channels').s}: ${m.probes.map((q) => q.label(m.sch.part(q.part).def)).join(', ')}'),
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                children: [
                  for (final k in const [.1, 1.0, 10.0])
                    ChoiceChip(
                      label: Text(fq(math.max(m.minInterval, m.timeScale / 20 * k), 's')),
                      selected: _k == k,
                      onSelected: m.recording ? null : (_) => setState(() => _k = k),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children: [
                  FilledButton(
                    onPressed: m.recording ? m.stopLog : (ready ? () => m.startLog(dt) : null),
                    child: Text(m.recording ? const Tx('Спри', 'Stop').s : const Tx('Запиши', 'Record').s),
                  ),
                  OutlinedButton(
                    onPressed: l == null || l.rows.isEmpty || m.recording
                        ? null
                        : () => exportFile(context, 'PhysiLab.csv', 'text/csv', csvBytes(l.table())),
                    child: const Text('CSV'),
                  ),
                ],
              ),
              if (l != null && !m.recording) ...[const SizedBox(height: 8), _Log(l)],
              const SizedBox(height: 8),
              Text(
                const Tx(
                  'Времето е симулирано. Празна клетка означава липсващ отчет. До 2000 реда.',
                  'Time is simulated. An empty cell means a missing sample. Up to 2000 rows.',
                ).s,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
        ),
      );
    },
  );
}

class _Log extends StatelessWidget {
  const _Log(this.l);
  final DataLogger l;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text('${const Tx('Редове', 'Rows').s}: ${l.rows.length} · ${const Tx('липсващи', 'missing').s}: ${l.missing}'),
      for (final (t, v) in l.rows.reversed.take(5))
        Text(
          '${fq(t, 's', 3)}   ${[for (final (i, x) in v.indexed) x == null ? '–' : fq(x, l.units[i], 3)].join('   ')}',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
    ],
  );
}

/// Обмен с други симулатори чрез текст.
class SpicePage extends StatefulWidget {
  const SpicePage(this.m, {super.key, required this.onReplaced});
  final LabModel m;
  final VoidCallback onReplaced;
  @override
  State<SpicePage> createState() => _SpicePageState();
}

class _SpicePageState extends State<SpicePage> {
  late final _x = toSpice(widget.m.sch);
  late final _text = TextEditingController(text: _x.text);
  late List<Tx> _warn = _x.warnings;
  Tx? _error;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _import() {
    setState(() => _error = null);
    try {
      final r = fromSpice(_text.text);
      widget.m.replace(r.schematic);
      setState(() => _warn = r.warnings);
      widget.onReplaced();
      _note(context, const Tx('Схемата е внесена. Старата се връща с „Отмени“.', 'The circuit is imported. Undo restores the old one.'));
    } on SpiceError catch (e) {
      setState(() => _error = e.line == 0 ? e.text : Tx('Ред ${e.line}: ${e.text.bg}', 'Line ${e.line}: ${e.text.en}'));
    } on StateError {
      setState(() => _error = const Tx('Схемата не може да се подреди.', 'The circuit cannot be laid out.'));
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(const Tx('SPICE файл', 'SPICE file').s),
      actions: [
        IconButton(
          tooltip: const Tx('Копирай', 'Copy').s,
          icon: const Icon(Icons.copy_rounded),
          onPressed: () async {
            await Clipboard.setData(ClipboardData(text: _text.text));
            if (context.mounted) _note(context, const Tx('Копирано.', 'Copied.'));
          },
        ),
        IconButton(
          tooltip: const Tx('Запиши файл', 'Save file').s,
          icon: const Icon(Icons.save_alt_rounded),
          onPressed: () => exportFile(context, 'PhysiLab.cir', 'text/plain', utf8.encode(_text.text)),
        ),
      ],
    ),
    body: SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              const Tx(
                'Поддържат се R, C, L, V (DC, SIN, PULSE), I (DC), D, Q, M (LEVEL=1), J, E, G и .model. Подсхеми и библиотеки не се поддържат.',
                'Supported: R, C, L, V (DC, SIN, PULSE), I (DC), D, Q, M (LEVEL=1), J, E, G and .model. Subcircuits and libraries are not supported.',
              ).s,
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 8),
            Expanded(
              child: TextField(
                controller: _text,
                expands: true,
                maxLines: null,
                autocorrect: false,
                enableSuggestions: false,
                textAlignVertical: TextAlignVertical.top,
                style: const TextStyle(fontSize: 13),
                decoration: InputDecoration(border: const OutlineInputBorder(), labelText: const Tx('Списък на връзките', 'Netlist').s),
              ),
            ),
            if (_error != null || _warn.isNotEmpty)
              ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 110),
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (_error != null) Text(_error!.s, style: TextStyle(color: Theme.of(context).colorScheme.error)),
                      for (final w in _warn) Text('• ${w.s}', style: Theme.of(context).textTheme.bodySmall),
                    ],
                  ),
                ),
              ),
            const SizedBox(height: 8),
            FilledButton(onPressed: _import, child: Text(const Tx('Внеси в лабораторията', 'Import into the lab').s)),
          ],
        ),
      ),
    ),
  );
}

/// Символите са собствени чертежи на приложението.
class SymbolsPage extends StatelessWidget {
  const SymbolsPage({super.key});
  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark, l = PartLib.all.values.toList();
    return Scaffold(
      appBar: AppBar(title: Text(const Tx('Графични символи', 'Graphic symbols').s)),
      body: SafeArea(
        child: ListView.builder(
          itemCount: l.length + 1,
          itemBuilder: (context, i) {
            if (i == 0) {
              return Padding(
                padding: const EdgeInsets.all(14),
                child: Text(
                  const Tx(
                    'Символите са собствени чертежи в стила на IEC: резисторът е правоъгълник. Пълно съответствие с IEC 60617 не е проверено.',
                    'The symbols are our own drawings in the IEC style: a resistor is a rectangle. Full conformity with IEC 60617 has not been verified.',
                  ).s,
                ),
              );
            }
            final t = l[i - 1];
            return ListTile(
              leading: SizedBox(width: 52, height: 52, child: CustomPaint(painter: PartGlyph(t.id, dark))),
              title: Text(t.name.s),
              subtitle: Text([t.prefix, if (t.pins.length > 1) t.pins.map((p) => p.name).join(' · ')].join('   ')),
            );
          },
        ),
      ),
    );
  }
}

/// Резултат от тестера за избрания компонент.
Future<void> showTester(BuildContext context, Part p) => showDialog<void>(
  context: context,
  builder: (context) => AlertDialog(
    title: Text(const Tx('Тестер за компоненти', 'Component tester').s),
    content: Text(
      '${ComponentTester.run(p).text}\n\n${const Tx('Измерва се отделен компонент с ток 1 mA до 6 V.', 'The part is measured alone with 1 mA up to 6 V.').s}',
    ),
    actions: [TextButton(onPressed: () => Navigator.pop(context), child: Text(const Tx('Затвори', 'Close').s))],
  ),
);

/// Честотно обхождане с анализатора: |S| в dB и диаграма на Смит.
class SParamPage extends StatefulWidget {
  const SParamPage(this.sch, this.vna, {super.key});
  final Schematic sch;
  final String vna;
  @override
  State<SParamPage> createState() => _SParamPageState();
}

class _SParamPageState extends State<SParamPage> {
  static const _n = 121;
  double _pos = .5;
  List<SParams> _s = const [];
  Tx? _error;

  @override
  void initState() {
    super.initState();
    final f = widget.sch.part(widget.vna).p['f']!;
    try {
      _s = SParams.sweep(widget.sch, widget.vna, f / 30, f * 30, _n);
    } on CircuitError catch (e) {
      _error = faultText(e);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_error != null) {
      return Scaffold(
        appBar: AppBar(),
        body: Center(
          child: Padding(padding: const EdgeInsets.all(20), child: Text(_error!.s)),
        ),
      );
    }
    final k = (_pos * (_n - 1)).round(), s = _s[k], z = SParams.impedance(s.s11).scale(widget.sch.part(widget.vna).p['Z0']!), w = SParams.vswr(s.s11);
    return Scaffold(
      appBar: AppBar(title: Text(const Tx('S-параметри', 'S-parameters').s)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(12),
          children: [
            SizedBox(
              height: 190,
              child: CustomPaint(size: Size.infinite, painter: _DbPainter(_s, k)),
            ),
            Text(const Tx('жълто |S11| · синьо |S21|', 'yellow |S11| · blue |S21|').s, textAlign: TextAlign.center),
            Slider(value: _pos, onChanged: (v) => setState(() => _pos = v), semanticFormatterCallback: (_) => fq(s.f, 'Hz', 3)),
            Wrap(
              spacing: 16,
              runSpacing: 4,
              children: [
                for (final t in [
                  'f = ${fq(s.f, 'Hz', 3)}',
                  'S11 = ${fmt(SParams.db(s.s11))} dB',
                  'S21 = ${fmt(SParams.db(s.s21))} dB',
                  'S12 = ${fmt(SParams.db(s.s12))} dB',
                  'S22 = ${fmt(SParams.db(s.s22))} dB',
                  if (z.re.abs() < 1e9) 'Z = ${fmt(z.re)} ${z.im < 0 ? '−' : '+'} j${fmt(z.im.abs())} Ω',
                  'VSWR = ${w.isFinite ? fmt(w) : '∞'}',
                ])
                  Text(t),
              ],
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 300,
              child: CustomPaint(
                size: Size.infinite,
                painter: SmithPainter([for (final e in _s) e.s11], mark: k),
              ),
            ),
            Text(
              const Tx(
                'Идеален анализатор: малък сигнал, без кабели и без грешка от калибриране.',
                'An ideal analyser: small signal, no cables and no calibration error.',
              ).s,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}

class _DbPainter extends CustomPainter {
  _DbPainter(this.s, this.k);
  final List<SParams> s;
  final int k;
  static const floor = -60.0;
  @override
  void paint(Canvas c, Size z) {
    final box = Rect.fromLTRB(38, 8, z.width - 6, z.height - 20), grid = Paint()..color = C.grid.withValues(alpha: 1);
    void text(String t, Offset o) => (TextPainter(
      text: TextSpan(
        text: t,
        style: const TextStyle(fontFamily: 'Manrope', color: C.dim, fontSize: 11),
      ),
      textDirection: TextDirection.ltr,
    )..layout()).paint(c, o);
    c.drawRect(Offset.zero & z, Paint()..color = C.bg);
    double y(double db) => box.top + box.height * (10 - db.clamp(floor, 10)) / (10 - floor);
    double x(int i) => box.left + box.width * i / (s.length - 1);
    for (var d = 0; d >= floor; d -= 20) {
      c.drawLine(Offset(box.left, y(d.toDouble())), Offset(box.right, y(d.toDouble())), grid);
      text('$d', Offset(6, y(d.toDouble()) - 7));
    }
    for (final (g, col) in <(double Function(SParams), Color)>[((e) => SParams.db(e.s11), C.yellow), ((e) => SParams.db(e.s21), C.blue)]) {
      final p = Path();
      for (final (i, e) in s.indexed) {
        i == 0 ? p.moveTo(x(i), y(g(e))) : p.lineTo(x(i), y(g(e)));
      }
      c.drawPath(
        p,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = col,
      );
    }
    c.drawLine(Offset(x(k), box.top), Offset(x(k), box.bottom), Paint()..color = C.teal);
    text(fq(s.first.f, 'Hz'), Offset(box.left, box.bottom + 4));
    text('${fq(s.last.f, 'Hz')}  dB', Offset(box.right - 74, box.bottom + 4));
  }

  @override
  bool shouldRepaint(_DbPainter old) => old.k != k || old.s != s;
}
