import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/app_state.dart';
import '../../app/theme.dart';
import '../../core/tx.dart';
import '../../electronics/schematic.dart';
import '../../visualizations/circuit_painter.dart';
import '../../visualizations/logic_painter.dart';
import '../../visualizations/logic_strip.dart';
import '../../visualizations/palette.dart';
import '../../simulation_engine/circuit_runtime.dart';
import '../../visualizations/pen.dart';
import '../../visualizations/scope_painter.dart';
import 'session.dart';

/// Екран на симулацията: рисунка, увеличение, докосване на компоненти.
class DemoViewport extends StatefulWidget {
  const DemoViewport(this.session, {super.key, this.selected, this.onSelect, required this.labels});
  final DemoSession session;
  final String? selected;
  final ValueChanged<String?>? onSelect;
  final bool labels;
  @override
  State<DemoViewport> createState() => DemoViewportState();
}

class DemoViewportState extends State<DemoViewport> with SingleTickerProviderStateMixin {
  late final Ticker _ticker = createTicker(_onTick);
  final _zoom = TransformationController();
  final _frame = ValueNotifier(0);
  Duration _last = Duration.zero;
  double _acc = 0, _real = 0;
  double _yaw = .6, _pitch = .35;
  LogicLayout? _logic;

  @override
  void initState() {
    super.initState();
    widget.session.controller.addListener(_changed);
    widget.session.addListener(_repaint);
    _changed();
  }

  @override
  void didUpdateWidget(DemoViewport old) {
    super.didUpdateWidget(old);
    if (old.session != widget.session) {
      old.session.controller.removeListener(_changed);
      old.session.removeListener(_repaint);
      widget.session.controller.addListener(_changed);
      widget.session.addListener(_repaint);
      _logic = null;
      _zoom.value = Matrix4.identity();
      _changed();
    }
    _repaint();
  }

  /// Тактовият генератор работи само докато демонстрацията тече – при
  /// пауза няма нито един излишен кадър.
  void _changed() {
    final play = widget.session.controller.playing;
    if (play && !_ticker.isActive) {
      _last = Duration.zero;
      _ticker.start();
    } else if (!play && _ticker.isActive) {
      _ticker.stop();
    }
    _repaint();
  }

  void _repaint() => _frame.value++;

  void _onTick(Duration d) {
    final dt = (d - _last).inMicroseconds / 1e6;
    _last = d;
    _acc += dt.clamp(0, .25);
    final fps = AppState.read(context).effectiveFps;
    if (_acc + 1e-3 < 1 / fps) return;
    _real += _acc;
    final step = _acc;
    _acc = 0;
    widget.session.controller.tick(step);
  }

  @override
  void dispose() {
    widget.session.controller.removeListener(_changed);
    widget.session.removeListener(_repaint);
    _ticker.dispose();
    _zoom.dispose();
    _frame.dispose();
    super.dispose();
  }

  void zoomBy(double f) {
    final s = _zoom.value.getMaxScaleOnAxis();
    final n = (s * f).clamp(1.0, 6.0);
    if (n == 1) {
      _zoom.value = Matrix4.identity();
    } else {
      final size = context.size ?? const Size(1, 1);
      final c = _zoom.toScene(size.center(Offset.zero));
      _zoom.value = Matrix4.identity()
        ..translateByDouble(size.width / 2 - c.dx * n, size.height / 2 - c.dy * n, 0, 1)
        ..scaleByDouble(n, n, 1, 1);
    }
    setState(() {});
  }

  Set<String> _focus(DemoSession s) {
    final k = s.controller.visibleSteps - 1;
    return k >= 0 && k < s.steps.length ? s.steps[k].focus : const {};
  }

  @override
  Widget build(BuildContext context) {
    final app = AppState.of(context);
    final s = widget.session;
    return ColoredBox(
      color: C.bg,
      child: LayoutBuilder(
        builder: (context, box) {
          final Widget art = switch (s) {
            SceneSession() => _scene(s, app),
            CircuitSession() => _circuit(s, app),
            LogicSession() => _logicView(s, app),
          };
          final zoomed = _zoom.value.getMaxScaleOnAxis() > 1.01;
          return ClipRect(
            child: InteractiveViewer(
              transformationController: _zoom,
              maxScale: 6,
              minScale: 1,
              // Без увеличение плъзгането остава за превъртане на страницата.
              panEnabled: zoomed,
              onInteractionEnd: (_) => setState(() {}),
              child: SizedBox(width: box.maxWidth, height: box.maxHeight, child: art),
            ),
          );
        },
      ),
    );
  }

  Widget _scene(SceneSession s, AppState app) {
    final paint = RepaintBoundary(
      child: CustomPaint(painter: _ScenePainter(s, () => (_yaw, _pitch), widget.labels, app.quality, _frame), size: Size.infinite),
    );
    if (!s.demo.is3d) return paint;
    return GestureDetector(
      onPanUpdate: (d) {
        _yaw += d.delta.dx * .01;
        _pitch = (_pitch + d.delta.dy * .01).clamp(-1.4, 1.4);
        _repaint();
      },
      child: paint,
    );
  }

  Widget _circuit(CircuitSession s, AppState app) => LayoutBuilder(
    builder: (context, box) {
      final size = box.biggest;
      final tr = SchematicTransform.fit(s.sch, size);
      return GestureDetector(
        onTapUp: (d) {
          final g = tr.inverse(d.localPosition);
          Part? hit;
          var best = 3.2;
          for (final p in s.sch.parts) {
            final r = (Offset(p.at.x.toDouble(), p.at.y.toDouble()) - g).distance;
            if (r < best) {
              best = r;
              hit = p;
            }
          }
          if (hit != null && hit.type == 'gnd') hit = null;
          // Докосването на ключ го превключва.
          if (hit != null && (hit.type == 'switch' || hit.type == 'button')) {
            final q = s.partParams(hit.id).firstWhere((e) => e.spec.toggle);
            q.set(q.get() > .5 ? 0 : 1);
          }
          widget.onSelect?.call(hit?.id);
        },
        child: RepaintBoundary(
          child: AnimatedBuilder(
            animation: Listenable.merge([s, s.controller]),
            builder: (context, _) => s.rt.error != null
                ? Stack(
                    children: [
                      Positioned.fill(
                        child: CustomPaint(
                          painter: CircuitPainter(rt: null, editable: s.sch, time: () => 0, tick: () => 0, q: app.quality),
                        ),
                      ),
                      Align(alignment: Alignment.bottomCenter, child: FaultBanner(faultText(s.rt.error!).s)),
                    ],
                  )
                : CustomPaint(
                    size: size,
                    painter: CircuitPainter(
                      rt: s.rt,
                      time: () => s.controller.time,
                      tick: () => _real,
                      q: app.quality,
                      labels: widget.labels, //
                      focus: _focus(s),
                      selected: widget.selected,
                      transform: tr,
                      started: s.controller.started,
                    ),
                  ),
          ),
        ),
      );
    },
  );

  Widget _logicView(LogicSession s, AppState app) => LayoutBuilder(
    builder: (context, box) {
      final l = _logic ??= LogicLayout(s.circuit);
      final (k, o) = LogicPainter.fit(l, box.biggest);
      return GestureDetector(
        onTapUp: (d) {
          final g = (d.localPosition - o) / k;
          for (final n in s.circuit.inputs) {
            if ((l.inputPin(n).translate(-17, 0) - g).distance < 26) {
              s.toggle(n);
              return;
            }
          }
        },
        child: AnimatedBuilder(
          animation: Listenable.merge([s, s.controller]),
          builder: (context, _) {
            s.sync();
            return CustomPaint(
              size: box.biggest,
              painter: LogicPainter(s.circuit, l, since: () => s.sinceChange, q: app.quality),
            );
          },
        ),
      );
    },
  );
}

class _ScenePainter extends CustomPainter {
  _ScenePainter(this.s, this.view, this.labels, this.q, Listenable frame) : super(repaint: frame);
  final SceneSession s;
  final (double, double) Function() view;
  final bool labels;
  final RenderQuality q;
  @override
  void paint(Canvas canvas, Size size) {
    final k = (size.width / Pen.w) < (size.height / Pen.h) ? size.width / Pen.w : size.height / Pen.h;
    canvas.translate((size.width - Pen.w * k) / 2, (size.height - Pen.h * k) / 2);
    canvas.scale(k);
    canvas.clipRect(const Rect.fromLTWH(0, 0, Pen.w, Pen.h));
    final (y, p) = view();
    s.paint(canvas, labels: labels, q: q, yaw: y, pitch: p);
  }

  @override
  bool shouldRepaint(_ScenePainter old) => true;
}

class FaultBanner extends StatelessWidget {
  const FaultBanner(this.text, {super.key});
  final String text;
  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.all(10),
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
    decoration: BoxDecoration(
      color: const Color(0xF23A1620),
      borderRadius: BorderRadius.circular(8),
      border: Border.all(color: C.red),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Icon(Icons.warning_amber_rounded, color: C.red, size: 20),
        const SizedBox(width: 8),
        Flexible(
          child: Text(text, style: const TextStyle(color: C.text, fontSize: 13, height: 1.35)),
        ),
      ],
    ),
  );
}

/// Таблица на истинност или времедиаграма под логическа схема.
class LogicStrip extends StatelessWidget {
  const LogicStrip(this.s, {super.key});
  final LogicSession s;
  @override
  Widget build(BuildContext context) => RepaintBoundary(
    child: CustomPaint(
      size: Size.infinite,
      painter: LogicStripPainter(
        circuit: s.circuit,
        table: s.table,
        history: s.history,
        progress: () => s.sinceChange / LogicSession.slot,
        repaint: Listenable.merge([s, s.controller]),
      ),
    ),
  );
}

/// Осцилоскоп под схемата за сигналите във времето.
class ScopeView extends StatelessWidget {
  const ScopeView(this.s, {super.key});
  final CircuitSession s;

  static const palette = [C.yellow, C.teal, C.pink, C.blue, C.orange];

  /// Сигналите за осцилоскопа; използва се и при визуалния преглед.
  static List<Trace> traces(CircuitSession s) {
    final rt = s.rt;
    if (rt.error != null) return const [];
    Color col(int k) {
      final p = s.demo.probes[k];
      return p.color != null ? Color(p.color!) : palette[k % palette.length];
    }

    if (rt.run != null) {
      final r = rt.run!;
      return [
        for (var k = 0; k < s.demo.probes.length; k++)
          () {
            final p = s.demo.probes[k], i = rt.sim.indexOf(p.part);
            return Trace(p.name, p.unit, col(k), [for (final e in r) p.read(rt.sim.state(i, e))]);
          }(),
      ];
    }
    final a = rt.acSol!;
    final period = 2 * 3.141592653589793 / a.w;
    return [
      for (var k = 0; k < s.demo.probes.length; k++)
        () {
          final p = s.demo.probes[k], i = rt.sim.indexOf(p.part);
          return Trace(p.name, p.unit, col(k), [for (var j = 0; j <= 240; j++) p.read(rt.sim.state(i, a.at(2 * period * j / 240)))]);
        }(),
    ];
  }

  static double spanOf(CircuitRuntime rt) => rt.run != null ? rt.setup!.tStop : 4 * 3.141592653589793 / rt.acSol!.w;

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: s,
    builder: (context, _) {
      final tr = traces(s);
      final rt = s.rt;
      if (tr.isEmpty) return const SizedBox.shrink();
      final span = spanOf(rt);
      return RepaintBoundary(
        child: CustomPaint(
          size: Size.infinite,
          painter: ScopePainter(
            tr,
            span: span,
            repaint: s.controller,
            cursor: () {
              if (!s.controller.started) return null;
              final x = rt.simTime(s.controller.time) / span;
              return rt.run != null ? x.clamp(0, 1) : x % 1;
            },
          ),
        ),
      );
    },
  );
}

/// Бутони: стъпка назад, пуск/пауза, стъпка напред, повторение, скорост,
/// означения, увеличение.
class DemoControls extends StatelessWidget {
  const DemoControls(this.session, {super.key, required this.labels, required this.onLabels, required this.viewport});
  final DemoSession session;
  final bool labels;
  final VoidCallback onLabels;
  final GlobalKey<DemoViewportState> viewport;

  @override
  Widget build(BuildContext context) {
    final l = Lab.of(context);
    final c = session.controller;
    return AnimatedBuilder(
      animation: c,
      builder: (context, _) {
        Widget b(IconData i, Tx tip, VoidCallback? f, {bool on = false}) => IconButton(
          icon: Icon(i, size: 22),
          tooltip: tip.s,
          onPressed: f,
          visualDensity: VisualDensity.compact,
          color: on ? Theme.of(context).colorScheme.primary : null,
        );
        final n = session.steps.length;
        final label = c.playing
            ? const Tx('Пауза', 'Pause')
            : (c.time == 0 || c.finished ? const Tx('Стартирай', 'Start') : const Tx('Продължи', 'Resume'));
        return Container(
          color: l.panel,
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  b(Icons.skip_previous_rounded, const Tx('Предишна стъпка', 'Previous step'), c.started ? c.previous : null),
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: c.toggle,
                      icon: Icon(c.playing ? Icons.pause_rounded : Icons.play_arrow_rounded),
                      label: Text(label.s, maxLines: 1, overflow: TextOverflow.ellipsis),
                      style: FilledButton.styleFrom(
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                        minimumSize: const Size(0, 42),
                      ),
                    ),
                  ),
                  b(Icons.skip_next_rounded, const Tx('Следваща стъпка', 'Next step'), c.visibleSteps < n || c.end.isFinite ? c.next : null),
                  b(Icons.replay_rounded, const Tx('Повторение от началото', 'Replay from the start'), c.started ? c.restart : null),
                ],
              ),
              Row(
                children: [
                  PopupMenuButton<double>(
                    tooltip: const Tx('Скорост', 'Speed').s,
                    initialValue: c.speed,
                    onSelected: c.setSpeed,
                    itemBuilder: (_) => [
                      for (final s in const [.25, .5, 1.0, 1.5, 2.0, 3.0]) PopupMenuItem(value: s, child: Text('${_f(s)}×')),
                    ],
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.speed_rounded, size: 20),
                          const SizedBox(width: 5),
                          Text('${_f(c.speed)}×', style: const TextStyle(fontWeight: FontWeight.w600)),
                        ],
                      ),
                    ),
                  ),
                  Expanded(
                    child: Text(
                      '${c.visibleSteps} / $n',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: l.dim, fontSize: 12),
                    ),
                  ),
                  b(labels ? Icons.label_rounded : Icons.label_off_outlined, const Tx('Означения', 'Labels'), onLabels, on: labels),
                  b(Icons.zoom_out_rounded, const Tx('Намали', 'Zoom out'), () => viewport.currentState?.zoomBy(1 / 1.4)),
                  b(Icons.zoom_in_rounded, const Tx('Увеличи', 'Zoom in'), () => viewport.currentState?.zoomBy(1.4)),
                  b(Icons.settings_backup_restore_rounded, const Tx('Начални параметри', 'Reset parameters'), session.resetParams),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  static String _f(double v) {
    final s = v == v.roundToDouble() ? '${v.round()}' : '$v';
    return Lang.bg ? s.replaceAll('.', ',') : s;
  }
}
