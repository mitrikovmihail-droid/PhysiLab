import 'dart:io';
import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:physilab/catalog/entry.dart';
import 'package:physilab/catalog/registry.dart';
import 'package:physilab/calculator/spec.dart';
import 'package:physilab/electronics/parts.dart' show PartLib;

void main() {
  test('Независим обход', () async {
    final dir = Directory('docs/audit-3.1.0');
    IOSink table(String file, String header) =>
        File('${dir.path}/$file.tsv').openWrite()
          ..writeln(header.split(' ').join('\t'));
    void row(IOSink f, List<Object?> v) => f.writeln(
      v.map((x) => x.toString().replaceAll(RegExp(r'\s+'), ' ')).join('\t'),
    );
    final entries = table(
      'TEXT',
      'ID раздел BG EN описание_BG описание_EN формула',
    );
    final demos = table('RUNTIME', 'ID тип детайли');
    final calc = table(
      'CALC',
      'ID запис величина единица цел корени статус формула',
    );
    final parts = table('PARTS', 'ID изводи настройки');
    final frames = table('FRAMES', 'ID време параметър разлика_пиксели');
    final cases = table('BOUNDS', 'ID параметър вход изход изключение');
    for (final p in PartLib.all.entries) {
      row(parts, [p.key, p.value.pins.length, p.value.defaults]);
    }
    for (final e in Registry.all) {
      row(entries, [
        e.id,
        e.cat.section.name,
        e.name.bg,
        e.name.en,
        e.desc.bg,
        e.desc.en,
        e.formula ?? '',
      ]);
      for (final (i, d) in e.demos.indexed) {
        final id = '${e.id}/$i';
        if (d is CircuitDemo) {
          final s = d.build();
          row(demos, [
            id,
            d.mode.name,
            "${s.wires.length} ${s.parts.map((p) => '${p.id}=${p.type}').join(',')}",
          ]);
        } else if (d is LogicDemo) {
          final c = d.build();
          row(demos, [
            id,
            'logic',
            '${c.inputs} → ${c.outputs}, ${c.gates.length}',
          ]);
        } else if (d is SceneDemo) {
          final v = d.compute({});
          row(demos, [
            id,
            'scene',
            d.resolved(v).map((s) => s.formula ?? '').join(' | '),
          ]);
          for (final p in d.params) {
            for (final a in {
              p.min,
              p.max,
              if (!p.integer) (p.min + p.max) / 2,
              if (p.min <= 0 && p.max >= 0) 0.0,
            }) {
              try {
                final w = d.compute({p.key: a * p.scale});
                final bad = d.outs
                    .where((o) => !w[o.key].isFinite)
                    .map((o) => o.key);
                row(cases, [id, p.key, a, bad.join(','), '']);
              } catch (err) {
                row(cases, [id, p.key, a, '', err]);
              }
            }
          }
          List<int>? base;
          for (final (t, p) in [
            (0.0, <String, double>{}),
            (.37, <String, double>{}),
            (
              0.0,
              {
                for (final a in d.params)
                  a.key: (a.def == a.max ? a.min : a.max) * a.scale,
              },
            ),
          ]) {
            try {
              final w = d.compute(p);
              final rec = PictureRecorder();
              d.paint(
                Pen(Canvas(rec), w, t, y: d.ode?.y0(w) ?? [], units: d.units),
              );
              final pic = rec.endRecording();
              final img = await pic.toImage(400, 300);
              final b = (await img.toByteData())!.buffer.asUint32List();
              var count = 0;
              if (base != null) {
                for (var j = 0; j < b.length; j++) {
                  if (base[j] != b[j]) count++;
                }
              }
              base ??= b;
              row(frames, [id, t, p.isEmpty ? 'стандарт' : 'край', count]);
              img.dispose();
              pic.dispose();
            } catch (err) {
              row(frames, [id, t, 'грешка', err]);
            }
          }
        }
      }
    }
    for (final f in FormulaSpec.all) {
      for (final q in f.quantities) {
        final s = f.solve(q.key, {
          for (final a in f.quantities)
            if (a != q) a.key: a.value,
        });
        final r = s.roots.map((a) => a.value);
        final match = r.any(
          (x) => (x - q.value).abs() <= 1e-7 * math.max(q.value.abs(), 1e-300),
        );
        row(calc, [
          f.id,
          f.entry.id,
          q.key,
          q.unit,
          q.value,
          r.join(','),
          match ? 'PASS' : s.error?.name ?? 'PARTIAL',
          f.formula,
        ]);
      }
    }
    for (final t in [entries, demos, calc, parts, frames, cases]) {
      await t.close();
    }
    stdout.writeln(Registry.stats());
    expect(Registry.all.map((e) => e.id).toSet().length, Registry.all.length);
  }, timeout: const Timeout(Duration(minutes: 15)));
}
