import 'dart:io';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:physilab/catalog/entry.dart';
import 'package:physilab/catalog/registry.dart';
import 'package:physilab/features/demo/session.dart';

void main() {
  test('Гранични случаи и чипове', () async {
    final lines = <String>['ID\tусловие\tрезултат'];
    for (final (id, key, high) in [
      ('an.monostable', 'R3.R', false),
      ('an.monostable', 'R2.R', false),
      ('an.monostable', 'R4.R', false),
      ('an.monostable', 'R1.R', true),
      ('sd.lascr', 'VS1.Ih', true),
      ('sm.gummelpoon', 'UB.U', true),
    ]) {
      final e = Registry.byId(id)!;
      final x = CircuitSession(e, e.demos.first as CircuitDemo);
      final r = x
          .partParams(key.split('.').first)
          .firstWhere((a) => a.id.endsWith(key.split('.').last));
      final v = high ? r.spec.max : r.spec.min;
      for (final val in [v, (high ? 0.99 : 1.01) * v]) {
        r.set(val * r.spec.scale);
        lines.add('$id\t$key=$val\t${x.rt.error?.fault.name ?? "OK"}');
      }
      x.dispose();
    }
    for (final id in ['ics.74ls47', 'ics.74hc160', 'ics.74hc189']) {
      final c = (Registry.byId(id)!.demos.first as LogicDemo).build();
      int run(int x) {
        c.apply({for (final (i, k) in c.inputs.indexed) k: x & (1 << i) != 0});
        return [
          for (final (i, k) in c.outputs.indexed)
            if (c.nets[k]!) 1 << i,
        ].fold(0, (a, b) => a + b);
      }

      if (id.endsWith('47')) {
        for (var n = 0; n < 16; n++) {
          lines.add('$id\t$n\t${127 ^ (run(n | 112) & 127)}');
        }
      } else if (id.endsWith('160')) {
        run(448);
        for (var n = 1; n <= 20; n++) {
          run(449);
          lines.add('$id\t$n\t${run(451) & 15}');
        }
      } else {
        for (var n = 0; n < 16; n++) {
          run(n | (n << 6));
        }
        for (var n = 0; n < 16; n++) {
          lines.add('$id\t$n\t${run(n | 32) & 15}');
        }
      }
    }
    for (final id in ['cb.esp32', 'cb.esp8266', 'cb.pico']) {
      final d = Registry.byId(id)!.demos.first as SceneDemo;
      for (final a in [0.0, 0.5, 1.0]) {
        final v = d.compute({
          'U': a * d.params.firstWhere((p) => p.key == 'U').max,
        });
        lines.add('$id\t${v['U']}\t${v.map}');
      }
    }
    final d = Registry.byId('mech.newton1')!.demos.first as SceneDemo;
    final v = d.compute({'F': -4});
    for (final t in [0.0, .5, 1.0, 1.5, 2.0]) {
      final rec = PictureRecorder();
      d.paint(Pen(Canvas(rec), v, t, units: d.units));
      final pic = rec.endRecording(), im = await pic.toImage(400, 300);
      File('/tmp/motion$t.png').writeAsBytesSync(
        (await im.toByteData(format: ImageByteFormat.png))!.buffer
            .asUint8List(),
      );
      im.dispose();
      pic.dispose();
    }
    File('docs/audit-3.1.0/SPECIAL.tsv')
        .writeAsStringSync('${lines.join("\n")}\n');
    expect(v['v'], -2);
  });
}
