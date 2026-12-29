import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:physilab/catalog/entry.dart';
import 'package:physilab/catalog/registry.dart';
import 'package:physilab/features/demo/session.dart';
import 'package:physilab/visualizations/pen.dart';

import 'dart:io';

/// Бюджети за настолен процесор в JIT режим. Те са предпазител срещу
/// влошаване с порядък, а не измерване на реален телефон.
void main() {
  double ms(void Function() f) {
    final w = Stopwatch()..start();
    f();
    return w.elapsedMicroseconds / 1000;
  }

  final log = <(double, String)>[];
  void report(String title) {
    log.sort((a, b) => b.$1.compareTo(a.$1));
    final m = log[log.length ~/ 2].$1;
    // ignore: avoid_print
    print(
      '$title: n=${log.length}, медиана ${m.toStringAsFixed(2)} ms; най-бавни ${log.take(4).map((e) => '${e.$2} ${e.$1.toStringAsFixed(1)}').join(', ')}',
    );
  }

  setUp(log.clear);

  test('кадър на сцена: рисуване под 16 ms', () {
    for (final e in Registry.all) {
      for (final d in e.demos.whereType<SceneDemo>()) {
        final x = SceneSession(e, d);
        void paint(double t) {
          x.controller.seek(t);
          final r = PictureRecorder();
          x.paint(Canvas(r), labels: true, q: const RenderQuality());
          r.endRecording().dispose();
        }

        for (var i = 0; i < 4; i++) {
          paint(i * .4); // загряване на JIT и кешовете
        }
        log.add((
          ms(() {
                for (var i = 0; i < 10; i++) {
                  paint(2 + i / 60);
                }
              }) /
              10,
          e.id,
        ));
        x.dispose();
      }
    }
    report('кадър на сцена');
    expect(log.first.$1, lessThan(16), reason: log.first.$2);
  });

  test('преизчисляване на схема след промяна на параметър', () {
    for (final e in Registry.all) {
      for (final d in e.demos.whereType<CircuitDemo>()) {
        final x = CircuitSession(e, d);
        x.rt.recompute();
        log.add((ms(x.rt.recompute), e.id));
        x.dispose();
      }
    }
    report('решаване на схема');
    expect(log[log.length ~/ 2].$1, lessThan(40));
    expect(log.first.$1, lessThan(1500), reason: log.first.$2);
  });

  test('памет: 400 отваряния на демонстрации не задържат сесии', () {
    final e = Registry.byId('dc.series')!, d = e.demos.whereType<CircuitDemo>().first;
    void round() {
      for (var i = 0; i < 200; i++) {
        CircuitSession(e, d).dispose();
      }
    }

    round();
    final a = ProcessInfo.currentRss;
    round();
    final grown = (ProcessInfo.currentRss - a) / 1048576;
    // ignore: avoid_print
    print('памет: +${grown.toStringAsFixed(1)} MB след 200 отваряния');
    expect(grown, lessThan(120));
  });
}
