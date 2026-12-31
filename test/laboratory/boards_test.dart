import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:physilab/catalog/entry.dart';
import 'package:physilab/catalog/registry.dart';
import 'package:physilab/electronics/boards.dart';
import 'package:physilab/electronics/netlist.dart';
import 'package:physilab/electronics/schematic.dart';

final amp = net('''
  U1 vdc 0,0 v 0 ; U=9
  R1 resistor 10,0 v b ; R=220000
  R2 resistor 20,0 v c ; R=1000
  Q1 npn 30,0 c b e
  R3 resistor 40,0 e 0 ; R=100
  C1 capacitor 50,0 c o ; C=1e-6
  RL resistor 60,0 o 0 ; R=10000''');

void main() {
  final all = <String, Schematic>{
    for (final e in Registry.all)
      for (final (i, d) in e.demos.whereType<CircuitDemo>().indexed) '${e.id}/$i': d.build(),
  };

  test('прототипна платка: всеки отвор се ползва веднъж, списъкът съвпада', () {
    var fit = 0, big = 0;
    for (final e in all.entries) {
      final Breadboard b;
      try {
        b = Breadboard(e.value);
      } on BoardError {
        big++;
        continue;
      }
      fit++;
      expect(b.equivalent, isTrue, reason: e.key);
      final holes = [
        ...b.places.values.expand((h) => h),
        for (final j in b.jumpers) ...[j.a, j.b],
      ];
      expect(holes.toSet().length, holes.length, reason: '${e.key}: зает отвор');
      expect(holes.every((h) => h.col >= 1 && h.col <= Hole.columns && h.row >= -2 && h.row <= 11), isTrue);
    }
    expect(fit, greaterThan(all.length * .9), reason: 'голями: $big');
  });

  test('прекъсването на захранващите шини се мости', () {
    const a = Hole(10, -2), b = Hole(40, -2);
    expect(a.group == b.group, isFalse);
    final s = net([for (var i = 0; i < 14; i++) 'R$i resistor ${10 * i},0 ${i.isEven ? 'v' : 'x$i'} 0', 'U1 vdc 150,0 v 0'].join('\n'));
    final board = Breadboard(s);
    expect(board.jumpers.any((j) => j.a.row == j.b.row && j.a.row < 0 && (j.a.col < 32) != (j.b.col < 32)), isTrue);
    expect(board.equivalent, isTrue);
  });

  test('проверката открива грешна връзка', () {
    final b = Breadboard(amp);
    b.jumpers.removeLast();
    expect(b.equivalent, isFalse);
  });

  test('печатна платка: свързаност и разстояния за схемите от каталога', () {
    var ok = 0, partial = 0;
    for (final e in all.entries) {
      if (NetList(e.value).pins.length > 25) continue;
      final p = Pcb(e.value), issues = p.check();
      if (p.failed.isNotEmpty) {
        partial++;
        continue;
      }
      ok++;
      expect(issues, isEmpty, reason: '${e.key}: ${issues.map((i) => i.text.bg)}');
    }
    // ignore: avoid_print
    print('прокарани $ok, непълни $partial');
    expect(ok, greaterThan((ok + partial) * .95));
  });

  test('широчина за тока: IPC-2221, 1 A и 10 K → около 0,3 mm', () {
    expect(Pcb.widthFor(1), closeTo(.30, .02));
    expect(Pcb.widthFor(5), closeTo(2.8, .2));
    final p = Pcb(amp, current: {1: 3});
    expect(p.check().single.error, isFalse);
  });

  test('Gerber и Excellon: брой площадки, координати и край на файла', () {
    final p = Pcb(amp), pads = NetList(amp).pins.values.expand((e) => e).length;
    for (final l in [0, 1]) {
      final g = p.gerber(l);
      expect('D03*'.allMatches(g).length, pads + p.vias.length);
      expect('D01*'.allMatches(g).length, p.tracks.where((t) => t.a.$3 == l).length);
      expect(g, startsWith('%FSLAX46Y46*%'));
      expect(g.trimRight(), endsWith('M02*'));
    }
    final d = p.drillFile().split('\n');
    expect(d.where((l) => l.startsWith('X')).length, pads + p.vias.length);
    final x = double.parse(RegExp(r'^X([\d.]+)Y').firstMatch(d.firstWhere((l) => l.startsWith('X')))![1]!);
    expect(x % Pcb.pitch, anyOf(closeTo(0, 1e-3), closeTo(Pcb.pitch, 1e-3)));
  });

  // GERBER_OUT=/папка: файлове за проверка с независим четец (gerbonara).
  final out = Platform.environment['GERBER_OUT'];
  if (out != null) {
    test('износ за независима проверка', () {
      final p = Pcb(amp);
      File('$out/b-F_Cu.gbr').writeAsStringSync(p.gerber(0));
      File('$out/b-B_Cu.gbr').writeAsStringSync(p.gerber(1));
      File('$out/b-Edge.gbr').writeAsStringSync(p.gerber(2));
      File('$out/b.drl').writeAsStringSync(p.drillFile());
      File('$out/size.txt')
          .writeAsStringSync('${p.widthMm} ${p.heightMm} ${p.tracks.length} ${p.vias.length} ${NetList(amp).pins.values.expand((e) => e).length}');
    });
  }
}
