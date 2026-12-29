import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:physilab/catalog/entry.dart';
import 'package:physilab/catalog/registry.dart';
import 'package:physilab/features/demo/demo_view.dart';
import 'package:physilab/features/demo/session.dart';
import 'package:physilab/visualizations/circuit_painter.dart';
import 'package:physilab/visualizations/logic_painter.dart';
import 'package:physilab/visualizations/logic_strip.dart';
import 'package:physilab/visualizations/pen.dart';
import 'package:physilab/visualizations/scope_painter.dart';

import 'sheet.dart';

/// Визуален преглед: CAT=mechanics OUT=/път T=1.7,4 [ID=…] [LANG2=en] [SET=max|min]
/// flutter test tool/review.dart
void main() {
  test('sheets', () async {
    await loadFonts();
    final env = Platform.environment;
    if (env['LANG2'] == 'en') Lang.current = 'en';
    final times = (env['T'] ?? '2.3').split(',').map(double.parse).toList();
    final cols = int.parse(env['COLS'] ?? '4');
    final tiles = <(String, void Function(Canvas, Size))>[];
    for (final e in Registry.all) {
      if (env['CAT'] != null && !env['CAT']!.split(',').contains(e.cat.name)) continue;
      if (env['ID'] != null && !env['ID']!.split(',').contains(e.id)) continue;
      for (final d in e.demos.where((d) => env['SCENES'] == null || d is SceneDemo)) {
        for (final t in times) {
          tiles.add((
            '${e.id} t=$t',
            (c, s) {
              final x = DemoSession.create(e, d);
              if (env['SET'] != null) {
                x.importParams({for (final p in x.params) p.id: (env['SET'] == 'max' ? p.spec.max : p.spec.min) * p.spec.scale});
              }
              x.controller.seek(t);
              switch (x) {
                case SceneSession():
                  x.paint(c, labels: true, q: const RenderQuality());
                case CircuitSession():
                  final scope = x.demo.probes.isNotEmpty && x.rt.error == null && x.rt.dcSnap == null;
                  CircuitPainter(
                    rt: x.rt.error == null ? x.rt : null,
                    editable: x.rt.error == null ? null : x.sch,
                    time: () => t,
                    tick: () => t,
                    q: const RenderQuality(),
                  ).paint(c, Size(s.width, scope ? 195 : s.height));
                  if (scope) {
                    c.translate(0, 195);
                    ScopePainter(ScopeView.traces(x), span: ScopeView.spanOf(x.rt), cursor: () => null).paint(c, Size(s.width, 105));
                  }
                case LogicSession():
                  x.controller.seek(t);
                  x.sync();
                  final strip = x.table != null || x.demo.clocked ? s.height * .33 : 0.0;
                  LogicPainter(
                    x.circuit,
                    LogicLayout(x.circuit),
                    since: () => x.sinceChange,
                    q: const RenderQuality(),
                  ).paint(c, Size(s.width, s.height - strip));
                  if (strip > 0) {
                    c.save();
                    c.translate(0, s.height - strip);
                    LogicStripPainter(
                      circuit: x.circuit,
                      table: x.table,
                      history: x.history,
                      progress: () => x.sinceChange / LogicSession.slot,
                    ).paint(c, Size(s.width, strip));
                    c.restore();
                  }
              }
            },
          ));
        }
      }
    }
    const per = 24;
    for (var i = 0; i * per < tiles.length; i++) {
      await sheet('${env['OUT'] ?? '/tmp'}/${env['NAME'] ?? env['CAT'] ?? 'sheet'}_$i.png', tiles.skip(i * per).take(per).toList(), cols: cols);
    }
    // ignore: avoid_print
    print('tiles: ${tiles.length}');
  });
}
