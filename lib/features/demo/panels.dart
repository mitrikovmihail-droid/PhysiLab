import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../app/app_state.dart';
import '../../app/theme.dart';
import '../../catalog/entry.dart';
import '../../core/format.dart';
import '../../core/formula_ast.dart';
import '../../core/radix.dart';
import '../../electronics/explain.dart' show keyOf;
import '../../shared/widgets.dart';
import '../../visualizations/circuit_painter.dart' show partColor;
import '../../visualizations/formula_view.dart';
import 'session.dart';

/// Плъзгач за параметър с точна стойност и ръчно въвеждане.
class ParamSlider extends StatelessWidget {
  const ParamSlider(this.r, {super.key, this.onChanged});
  final ParamRef r;
  final VoidCallback? onChanged;

  /// Линеен плъзгач с много широк обхват (0…400 V при 9 V) се свива
  /// квадратично, за да се избират лесно и малките стойности.
  bool get _wide => !r.spec.log && r.spec.min >= 0 && r.spec.def > 0 && r.spec.max > 12 * r.spec.def;

  double _toUnit(double x) {
    final s = r.spec;
    if (_wide) x *= x;
    var v = s.log ? s.min * math.pow(s.max / s.min, x) : s.min + (s.max - s.min) * x;
    if (s.integer) v = v.roundToDouble();
    // Плъзгачът дава „кръгли“ стойности с три значещи цифри.
    return v == 0 ? 0 : double.parse(v.toStringAsPrecision(3));
  }

  double _pos(double v) {
    final s = r.spec;
    final x = s.log ? math.log(v / s.min) / math.log(s.max / s.min) : (v - s.min) / (s.max - s.min);
    if (!x.isFinite) return 0;
    final k = x.clamp(0.0, 1.0);
    return _wide ? math.sqrt(k) : k;
  }

  @override
  Widget build(BuildContext context) {
    final s = r.spec;
    final v = r.get() / s.scale;
    final l = Lab.of(context);
    final name = '${r.label.isEmpty ? '' : '${r.label}: '}${s.name.s}';
    if (s.toggle) {
      return SwitchListTile(
        dense: true,
        contentPadding: EdgeInsets.zero,
        title: Text(name),
        value: v > .5,
        onChanged: (b) {
          r.set(b ? 1 : 0);
          onChanged?.call();
        },
      );
    }
    return Padding(
      padding: const EdgeInsets.only(bottom: 2),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(name, style: TextStyle(fontSize: 13, color: l.dim)),
              ),
              TextButton(
                style: TextButton.styleFrom(visualDensity: VisualDensity.compact, padding: const EdgeInsets.symmetric(horizontal: 6)),
                onPressed: () => _type(context, v),
                child: Text('${fmt(v)}${s.unit.isEmpty ? '' : ' ${s.unit}'}', style: const TextStyle(fontWeight: FontWeight.w600)),
              ),
            ],
          ),
          SizedBox(
            height: 30,
            child: Slider(
              value: _pos(v),
              semanticFormatterCallback: (x) => '${fmt(_toUnit(x))} ${s.unit}',
              onChanged: (x) {
                r.set(_toUnit(x) * s.scale);
                onChanged?.call();
              },
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _type(BuildContext context, double v) async {
    final s = r.spec;
    if (s.byte) {
      final n = await showDialog<int>(context: context, builder: (_) => ByteDialog(s.name, v.round()));
      if (n != null) {
        r.set(n * s.scale);
        onChanged?.call();
      }
      return;
    }
    final c = TextEditingController(text: fmt(v, 6).contains('×') ? v.toString() : fmt(v, 6));
    final x = await showDialog<double>(
      context: context,
      builder: (context) {
        String? err;
        return StatefulBuilder(
          builder: (context, set) {
            void submit() {
              final d = double.tryParse(c.text.trim().replaceAll(',', '.').replaceAll('−', '-'));
              if (d == null || !d.isFinite || d < s.min || d > s.max) {
                set(() => err = '${const Tx('Допустимо', 'Allowed').s}: ${fmt(s.min)} … ${fmt(s.max)} ${s.unit}');
              } else {
                Navigator.pop(context, s.integer ? d.roundToDouble() : d);
              }
            }

            return AlertDialog(
              title: Text(s.name.s),
              content: TextField(
                controller: c,
                autofocus: true,
                keyboardType: const TextInputType.numberWithOptions(decimal: true, signed: true),
                decoration: InputDecoration(suffixText: s.unit, errorText: err),
                onSubmitted: (_) => submit(),
              ),
              actions: [
                TextButton(onPressed: () => Navigator.pop(context), child: Text(const Tx('Отказ', 'Cancel').s)),
                FilledButton(onPressed: submit, child: Text(const Tx('Приложи', 'Apply').s)),
              ],
            );
          },
        );
      },
    );
    if (x != null) {
      r.set(x * s.scale);
      onChanged?.call();
    }
  }
}

/// Въвеждане на байт като текст в избрана основа.
class ByteDialog extends StatefulWidget {
  const ByteDialog(this.title, this.value, {super.key});
  final Tx title;
  final int value;
  @override
  State<ByteDialog> createState() => _ByteDialogState();
}

class _ByteDialogState extends State<ByteDialog> {
  int _base = 2;
  late final _text = TextEditingController(text: _show(widget.value));
  String _show(int n) => n.toRadixString(_base).toUpperCase();

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final (value, error) = parseByte(_text.text, _base);
    void submit() {
      if (value != null) Navigator.pop(context, value);
    }

    return AlertDialog(
      scrollable: true,
      title: Text(widget.title.s),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(const Tx('Основа', 'Base').s),
          Wrap(
            spacing: 6,
            children: [
              for (final b in radixBases)
                ChoiceChip(
                  key: ValueKey('base-$b'),
                  label: Text('$b'),
                  selected: b == _base,
                  // Валидната стойност се преобразува, невалидният текст остава за поправка.
                  onSelected: (_) => setState(() {
                    _base = b;
                    if (value != null) _text.text = _show(value);
                  }),
                ),
            ],
          ),
          TextField(
            key: const ValueKey('byte-text'),
            controller: _text,
            autofocus: true,
            autocorrect: false,
            enableSuggestions: false,
            keyboardType: TextInputType.visiblePassword,
            decoration: InputDecoration(
              errorText: error?.s,
              errorMaxLines: 3,
              helperText: value == null ? null : 'uint8 = $value   int8 = ${value.toSigned(8)}',
            ),
            onChanged: (_) => setState(() {}),
            onSubmitted: (_) => submit(),
          ),
        ],
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(const Tx('Отказ', 'Cancel').s)),
        FilledButton(onPressed: value == null ? null : submit, child: Text(const Tx('Приложи', 'Apply').s)),
      ],
    );
  }
}

/// Карта на една стъпка: закон → заместване → резултат → обяснение.
class StepCard extends StatelessWidget {
  const StepCard(this.step, this.index, {super.key, required this.current, this.colorOf});
  final CalcStep step;
  final int index;
  final bool current;
  final Color? Function(String key)? colorOf;

  @override
  Widget build(BuildContext context) {
    final app = AppState.of(context);
    final scheme = Theme.of(context).colorScheme;
    final l = Lab.of(context);
    final size = 19.0 * app.formulaScale;
    final f = step.formula == null ? null : FormulaParser.parse(step.formula!);
    final rows = <Widget>[];
    if (f != null) {
      rows.add(FormulaView(f, color: scheme.onSurface, size: size, colorOf: colorOf, semantic: step.formula));
      final r = step.result;
      if (r != null) {
        final (lhs, rhs) = splitEquation(f)!;
        final sub = FormulaSubstitution((k) => step.vars[k], isAngle: step.angles.contains);
        final num = sub.apply(rhs);
        final ang = step.unit == '°';
        final rv = ang ? r * 180 / math.pi : r;
        // „=“ само когато и числата, и резултатът са показани точно.
        final approx = sub.rounded || !exactShown(rv);
        final plain = rhs is FSym || rhs is FNum;
        rows.add(
          FormulaView(
            FRow([
              lhs,
              if (!plain) ...[FOp(sub.rounded ? '≈' : '='), num],
              FOp(approx ? '≈' : '='),
              FColor('1ABC9C', FormulaParser.parse(fmtTex(rv))),
              if (step.unit.isNotEmpty) FText('\u00A0${step.unit}'),
            ]),
            color: l.dim,
            size: size * .92,
            semantic: '${step.resultKey} = ${fmt(rv)} ${step.unit}',
          ),
        );
      }
    }
    return AnimatedContainer(
      duration: Duration(milliseconds: app.reducedMotion ? 0 : 300),
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      decoration: BoxDecoration(
        color: current ? l.panel2 : l.panel,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: current ? scheme.primary : l.stroke),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${index + 1}',
                style: TextStyle(color: scheme.primary, fontWeight: FontWeight.w800),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Text(step.title.s, style: const TextStyle(fontWeight: FontWeight.w600, height: 1.3)),
              ),
            ],
          ),
          for (final r in rows) Padding(padding: const EdgeInsets.only(top: 6), child: r),
          if (step.note != null)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(step.note!.s, style: TextStyle(color: l.dim, height: 1.42, fontSize: 13.5)),
            ),
        ],
      ),
    );
  }
}

/// Последователно обяснение, синхронизирано с часовника на демонстрацията.
class StepsPanel extends StatefulWidget {
  const StepsPanel(this.session, {super.key});
  final DemoSession session;
  @override
  State<StepsPanel> createState() => _StepsPanelState();
}

class _StepsPanelState extends State<StepsPanel> {
  bool _all = false;
  int _shown = -1;
  final _lastKey = GlobalKey();

  Color? _color(String key) {
    final s = widget.session;
    if (s is! CircuitSession) return null;
    for (final p in s.sch.parts) {
      if (key == keyOf(p.id) || key.endsWith('_${p.id}')) {
        return Color.lerp(partColor(p), Theme.of(context).colorScheme.onSurface, Theme.of(context).brightness == Brightness.dark ? .1 : .45);
      }
    }
    return null;
  }

  /// Докъде е превъртяно при последната стъпка.
  double? _followed;

  /// Показва новата стъпка, освен ако читателят се е върнал нагоре – тогава
  /// екранът не се движи под пръста му, докато не слезе пак при стъпките.
  Future<void> _follow(bool instant) async {
    final c = _lastKey.currentContext;
    if (!mounted || c == null || !c.mounted) return;
    final pos = Scrollable.maybeOf(c)?.position;
    if (pos != null && pos.pixels < (_followed ?? pos.pixels) - 24) return;
    await Scrollable.ensureVisible(
      c,
      alignment: 1,
      duration: Duration(milliseconds: instant ? 1 : 350),
      alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
    );
    if (mounted && pos != null && pos.hasPixels) _followed = pos.pixels;
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.session;
    final app = AppState.of(context);
    return AnimatedBuilder(
      animation: Listenable.merge([s, s.controller]),
      builder: (context, _) {
        final steps = s.steps;
        final k = s.controller.visibleSteps.clamp(0, steps.length);
        final n = _all ? steps.length : k;
        if (k != _shown) {
          final follow = _shown >= 0 && !_all && s.controller.playing;
          if (k < _shown) _followed = null;
          _shown = k;
          if (follow) {
            WidgetsBinding.instance.addPostFrameCallback((_) => _follow(app.reducedMotion));
          }
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (n == 0)
              Panel(
                child: Row(
                  children: [
                    Icon(Icons.play_circle_outline_rounded, color: Theme.of(context).colorScheme.primary),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        const Tx(
                          'Натиснете „Стартирай“. Формулите се появяват една по една, заедно с процеса.',
                          'Press “Start”. The formulas appear one by one, together with the process.',
                        ).s,
                      ),
                    ),
                  ],
                ),
              ),
            for (var i = 0; i < n; i++)
              _Reveal(
                key: i == k - 1 ? _lastKey : ValueKey(i),
                instant: app.reducedMotion || _all,
                child: StepCard(steps[i], i, current: i == k - 1, colorOf: _color),
              ),
            if (steps.isNotEmpty)
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: () => setState(() => _all = !_all),
                  icon: Icon(_all ? Icons.unfold_less_rounded : Icons.unfold_more_rounded),
                  label: Text(
                    _all
                        ? const Tx('Само показаните досега', 'Only the steps so far').s
                        : const Tx('Цялото обяснение и всички формули', 'Full explanation and all formulas').s,
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

/// Плавно появяване на нова стъпка.
class _Reveal extends StatelessWidget {
  const _Reveal({super.key, required this.child, required this.instant});
  final Widget child;
  final bool instant;
  @override
  Widget build(BuildContext context) => instant
      ? child
      : TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: 1),
          duration: const Duration(milliseconds: 420),
          curve: Curves.easeOut,
          builder: (_, x, c) => Opacity(
            opacity: x,
            child: Transform.translate(offset: Offset(0, 10 * (1 - x)), child: c),
          ),
          child: child,
        );
}

/// Таблица с текущите стойности на всички величини.
class ValuesPanel extends StatelessWidget {
  const ValuesPanel(this.session, {super.key});
  final DemoSession session;
  @override
  Widget build(BuildContext context) {
    final l = Lab.of(context);
    final scheme = Theme.of(context).colorScheme;
    return AnimatedBuilder(
      animation: Listenable.merge([session, session.controller]),
      builder: (context, _) {
        final q = session.quantities();
        final notes = session is SceneSession ? (session as SceneSession).limitNotes : const <String>{};
        return Panel(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          child: Column(
            children: [
              for (var i = 0; i < q.length; i++) ...[
                if (i > 0) const Divider(),
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 7),
                  child: Row(
                    children: [
                      SizedBox(width: 78, child: symbol(q[i].key, scheme.primary)),
                      Expanded(
                        child: Text(q[i].name.s, style: TextStyle(color: l.dim, fontSize: 13)),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        q[i].unit == '°' ? '${fmt(q[i].value * 180 / math.pi)}°' : fq(q[i].value, q[i].unit),
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                ),
              ],
              for (final note in notes)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Text(note, style: TextStyle(color: scheme.onSurface, fontSize: 13)),
                ),
            ],
          ),
        );
      },
    );
  }

  static Widget symbol(String key, Color c) {
    try {
      return FormulaView.src(_tex(key), color: c, size: 16);
    } on FormulaError {
      return Text(key, style: TextStyle(color: c));
    }
  }

  static String _tex(String k) {
    final i = k.indexOf('_');
    if (i < 0 || k.contains('{')) return k;
    return '${k.substring(0, i)}_{${k.substring(i + 1)}}';
  }
}
