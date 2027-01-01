import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:physilab/catalog/entry.dart';
import 'package:physilab/catalog/registry.dart';
import 'package:physilab/circuit_solver/devices.dart';
import 'package:physilab/circuit_solver/engine.dart';
import 'package:physilab/circuit_solver/semiconductors.dart';
import 'package:physilab/electronics/circuit_sim.dart';

/// Изнася схемите от каталога като netlist за ngspice – независим решавател,
/// с който се сверява собственото изчислително ядро.
///   OUT=/път flutter test tool/spice/export.dart
///   python3 tool/spice/run.py /път test/fixtures/spice.json
void main() => test('export', () {
  final out = Directory(Platform.environment['OUT']!)..createSync(recursive: true);
  final skipped = <String, int>{};
  var n = 0;
  for (final e in Registry.all) {
    for (var k = 0; k < e.demos.length; k++) {
      final d = e.demos[k];
      if (d is! CircuitDemo) continue;
      final s = d.build();
      final sim = CircuitSim(s);
      final cards = StringBuffer('* ${e.id}/$k\n.options temp=26.85 tnom=26.85 reltol=1e-6 abstol=1e-14 vntol=1e-9 gmin=1e-13 numdgt=12\n');
      String? why;
      for (var i = 0; i < sim.devs.length && why == null; i++) {
        final c = card(sim.devs[i], s.parts[i].type, 'x$i');
        c == null ? why = s.parts[i].type : cards.write(c);
      }
      if (why != null) {
        skipped.update(why, (v) => v + 1, ifAbsent: () => 1);
        continue;
      }
      // Галванично отделените части получават същата опорна точка.
      for (final t in sim.ties) {
        cards.writeln('Rtie$t n${t + 1} 0 1');
      }
      if (d.mode != SimMode.dc || sim.engine().dcNodeLeak != 0) {
        for (var i = 1; i < sim.topo.nodeCount; i++) {
          cards.writeln('Rleak$i n$i 0 1e12');
        }
      }
      final setup = d.mode == SimMode.transient ? d.tran!(s) : null;
      final name = '${e.id}_$k';
      File('${out.path}/$name.cir').writeAsStringSync('$cards');
      File('${out.path}/$name.json').writeAsStringSync(
        jsonEncode({
          'mode': d.mode.name,
          'nodes': sim.topo.nodeCount,
          'f': sim.frequency,
          if (setup != null) ...{'stop': setup.tStop, 'dt': setup.dt, 'fromDc': setup.fromDc},
        }),
      );
      n++;
    }
  }
  stdout.writeln('изнесени: $n, пропуснати по вид компонент: $skipped');
});

String node(int n) => n < 0 ? '0' : 'n${n + 1}';

/// Един компонент; null – няма еквивалент в SPICE със същия модел.
String? card(Dev d, String type, String id) {
  final p = d.p;
  final n = [for (final k in d.n) node(k)];
  final m = d.model;
  // Нулева проводимост при отворен ключ, като SwitchModel, без ROFF=1e12.
  String sw(String ctl) =>
      'B$id ${n[0]} ${n[1]} I=V(${n[0]},${n[1]})*ternary_fcn(V(${id}c)>0.5,${1 / math.max(p['Ron'] ?? 1e-3, 1e-4)},0)\nV${id}c ${id}c 0 $ctl\n';
  if (m is ResistorModel) return 'R$id ${n[0]} ${n[1]} ${m.r(d)}\n';
  switch (type) {
    case 'gnd':
      return '';
    case 'pot':
      return 'R${id}a ${n[0]} ${n[1]} ${math.max(p['R']! * (1 - p['k']!), 1e-3)}\nR${id}b ${n[1]} ${n[2]} ${math.max(p['R']! * p['k']!, 1e-3)}\n';
    case 'capacitor' || 'elcap':
      return 'C$id ${n[0]} ${n[1]} ${p['C']} IC=${p['U0'] ?? 0}\n';
    case 'inductor' || 'emagnet' || 'speaker':
      return 'L$id ${n[0]} ${id}l ${p['L']} IC=${p['I0'] ?? 0}\nR$id ${id}l ${n[1]} ${math.max(p['r'] ?? 0, 1e-9)}\n';
    case 'transformer':
      final l2 = p['L1']! * math.pow(p['N2']! / p['N1']!, 2);
      return 'R${id}a ${n[0]} ${id}a ${math.max(p['r1']!, 1e-9)}\nL${id}a ${id}a ${n[1]} ${p['L1']} IC=0\n'
          'R${id}b ${n[2]} ${id}b ${math.max(p['r2']!, 1e-9)}\nL${id}b ${id}b ${n[3]} $l2 IC=0\nK$id L${id}a L${id}b ${p['k']}\n';
    case 'diode' || 'schottky' || 'led' || 'zener' || 'tvs' || 'photodiode' || 'solar':
      final q = m as DiodeModel;
      final j = '${id}j';
      final b = StringBuffer(
        'R${id}s ${n[0]} $j ${math.max(p['Rs']!, 1e-4)}\nD$id $j ${n[1]} ${id}m\n.model ${id}m D(IS=${p['Is']} N=${p['n']} RS=0 CJO=0)\n',
      );
      if (q.iph(d) != 0) b.writeln('I$id ${n[1]} $j DC ${q.iph(d)}');
      if (p['Rsh'] != null) b.writeln('R${id}h $j ${n[1]} ${p['Rsh']}');
      if (p['Uz'] != null) {
        b.writeln('B$id ${n[1]} $j I=5e-3*exp(min((v(${n[1]})-v($j)-${p['Uz']})/${2 * thermalVoltage},80))');
      }
      return '$b';
    case 'npn' || 'pnp':
      return 'Q$id ${n[0]} ${n[1]} ${n[2]} ${id}m\n.model ${id}m ${type.toUpperCase()}(IS=${p['Is']} BF=${p['β']} BR=${p['βr'] ?? 1})\n';
    case 'nmos' || 'pmos' || 'njfet':
      final j = type == 'njfet', k = FetModel.kOf(p, j), v = FetModel.vtOf(p, j);
      return 'M$id ${n[0]} ${n[1]} ${n[2]} ${n[2]} ${id}m W=100u L=100u\n'
          '.model ${id}m ${type == 'pmos' ? 'PMOS' : 'NMOS'}(LEVEL=1 VTO=${type == 'pmos' ? -v : v} KP=$k LAMBDA=${p['λ'] ?? 0} IS=1e-30 CGSO=0 CGDO=0 TOX=1)\n';
    case 'igbt':
      return 'D$id ${n[0]} ${id}x ${id}d\n.model ${id}d D(IS=1e-12 N=1 CJO=0)\n'
          'M$id ${id}x ${n[1]} ${n[2]} ${n[2]} ${id}m W=100u L=100u\n'
          '.model ${id}m NMOS(LEVEL=1 VTO=${p['Ut']} KP=${p['K']} LAMBDA=0.01 IS=1e-30 TOX=1)\n';
    case 'opto':
      return 'V${id}s ${n[0]} ${id}a DC 0\nD$id ${id}a ${n[1]} ${id}d\n.model ${id}d D(IS=1e-18 N=1.3 CJO=0)\n'
          'B$id ${n[2]} ${n[3]} I=${p['CTR']}*i(V${id}s)*tanh((v(${n[2]})-v(${n[3]}))/0.2)\n';
    case 'opamp':
      final s = OpAmpModel.sat(p);
      return 'B$id ${n[2]} 0 V=max(min(${p['A']}*(v(${n[0]})-v(${n[1]})),$s),${-s})\n';
    case 'varistor':
      return 'B$id ${n[0]} ${n[1]} I=1e-3*sgn(v(${n[0]})-v(${n[1]}))*(abs(v(${n[0]})-v(${n[1]}))/${p['U1']})^${p['α']}\n';
    case 'vdc' || 'battery':
      final r = p['r'] ?? 0;
      return r > 0 ? 'V$id ${n[0]} ${id}r DC ${p['U']}\nR$id ${id}r ${n[1]} $r\n' : 'V$id ${n[0]} ${n[1]} DC ${p['U']}\n';
    case 'vac':
      final a = p['U']! * math.sqrt2;
      return 'V$id ${n[0]} ${n[1]} DC 0 AC $a ${(p['φ'] ?? 0) - 90} SIN(0 $a ${p['f']} 0 0 ${p['φ'] ?? 0})\n';
    case 'pulse':
      final per = 1 / p['f']!, tr = per * 1e-5;
      return 'V$id ${n[0]} ${n[1]} PULSE(${p['Ulow'] ?? 0} ${p['U']} ${p['td'] ?? 0} $tr $tr ${per * p['D']! - tr} $per)\n';
    case 'idc':
      return 'I$id ${n[1]} ${n[0]} DC ${p['I']}\n';
    case 'ammeter':
      return 'V$id ${n[0]} ${n[1]} DC 0\n';
    case 'switch' || 'button':
      return p['on']! > .5 ? 'R$id ${n[0]} ${n[1]} ${math.max(p['Ron'] ?? 1e-3, 1e-4)}\n' : '';
    case 'spdt':
      return 'R$id ${n[0]} ${n[p['pos']! > .5 ? 2 : 1]} 1e-3\n';
    case 'tswitch':
      final a = p['on']! > .5 ? 1 : 0, w = p['tw'] ?? 0;
      return w == 0
          ? sw('PWL(0 $a ${p['t0']! + 1e-15} $a ${p['t0']! * (1 + 1e-7) + 2e-12} ${1 - a})')
          : sw('PULSE($a ${1 - a} ${p['t0']} ${w * 1e-6} ${w * 1e-6} $w 1e9)');
    case 'pwm':
      final per = 1 / p['f']!, e = per * 1e-5, a = (p['inv'] ?? 0) > .5 ? 0 : 1;
      return sw('PULSE(${1 - a} $a 0 $e $e ${per * p['D']! - e} $per)');
  }
  return null;
}
