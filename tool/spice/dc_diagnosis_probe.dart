import 'dart:io';

import 'package:physilab/circuit_solver/devices.dart';
import 'package:physilab/circuit_solver/engine.dart';
import 'package:physilab/circuit_solver/semiconductors.dart';
import 'package:physilab/circuit_solver/dc_diagnosis.dart';
import 'package:physilab/digital/packages.dart';

Dev r(String name, int a, int b, double value) => Dev(name, const ResistorModel(), {'R': value})..n = [a, b];
Dev diode(String name, int a, int b) => Dev(name, const DiodeModel(), {'Is': 2.52e-9, 'n': 1.752, 'Rs': .568})..n = [a, b];
List<Dev> build(String param, double value) {
  double v(String p) => p == param ? value : 1e4;
  return [
    r('R3', 1, 2, v('R3')),
    diode('D1', 1, -1),
    Dev('DA1', const ComparatorModel(), {'Uoh': 12, 'Uol': -12, 'Uh': 0, 'init': 1})..n = [0, 1, 2],
    r('R1', 2, 0, v('R1')),
    r('R2', 0, -1, v('R2')),
    diode('D2', 0, 3),
    r('R4', 3, -1, v('R4')),
    Dev('C1', const CapacitorModel(), {'C': 1e-7})..n = [1, -1],
    Dev('C2', const CapacitorModel(), {'C': 1e-9})..n = [4, 3],
    Dev('U1', const VSourceModel(pulseWave), {'U': 10, 'f': 200, 'D': .8, 'td': .001})..n = [4, -1],
  ];
}

void main() {
  for (final (p, v, want) in [
    ('R1', 1e4, false),
    ('R1', 1e6, true),
    ('R1', 990e3, true),
    ('R2', 1.0, true),
    ('R2', 1.01, true),
    ('R3', 1.0, true),
    ('R3', 1.01, true),
    ('R4', 1.0, true),
    ('R4', 1.01, true),
  ]) {
    final got = contradictoryComparatorDc(build(p, v), 6, [], 'DA1');
    if (got != want) throw Exception('$p $v got $got');
    stdout.writeln('$p $v $got');
  }
  for (final (id, want) in [('74HC160', 'HC'), ('74HCT32', 'HCT'), ('74LS47', 'LS'), ('74121', 'TTL')]) {
    final got = (id == '74121' ? LogicPackage('74121', 'TTL monostable', packages.first.build) : packages.singleWhere((p) => p.id == id)).family;
    if (got != want) throw Exception('$id $got');
    stdout.writeln('$id $got');
  }
  Dev u(int a) => Dev('U', const VSourceModel(dcWave), {'U': 1})..n = [a, -1];
  final open = CircuitEngine([u(0), r('R', 0, 1, 1e12)], 3).solveDc();
  final div = CircuitEngine([u(0), r('R1', 0, 1, 1e12), r('R2', 1, -1, 1e12)], 3).solveDc();
  if ((open.v[2] - 1).abs() > 1e-12 || open.pins[1][0].abs() > 1e-22 || open.nodeLeak != 0) throw Exception('unloaded high-Z');
  if ((div.v[2] - .5).abs() > 1e-12 || (div.pins[1][0] - .5e-12).abs() > 1e-21 || div.nodeLeak != 0) throw Exception('high-Z divider');
  stdout.writeln('unloaded V=${open.v[2]} I=${open.pins[1][0]} shunt=${open.nodeLeak}');
  stdout.writeln('divider V=${div.v[2]} I=${div.pins[1][0]} shunt=${div.nodeLeak}');
  if (CircuitEngine([u(0), r('R', 0, 1, 1e3)], 3).solveDc().nodeLeak != 1e-12 || CircuitEngine([u(0), r('R', 1, 2, 1e12)], 4).dcNodeLeak != 1e-12) {
    throw Exception('stabilization regression');
  }
  stdout.writeln('ordinary and floating branches retain existing stabilization');
}
