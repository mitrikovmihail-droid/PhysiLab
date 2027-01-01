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
///   python3 tool/spice/run.py /път /нов/еталон.json
void main() => test('export', () {
  exportCatalog(Directory(Platform.environment['OUT']!));
});

void exportCatalog(Directory out) {
  out.createSync(recursive: true);
  if (out.listSync().isNotEmpty) throw StateError('Export requires an empty directory.');
  final manifest = <Map<String, Object?>>[];
  for (final e in Registry.all) {
    for (var k = 0; k < e.demos.length; k++) {
      final d = e.demos[k];
      if (d is! CircuitDemo) continue;
      final s = d.build();
      final sim = CircuitSim(s);
      final cards = StringBuffer('* ${e.id}/$k\n.options temp=26.85 tnom=26.85 reltol=1e-6 abstol=1e-14 vntol=1e-9 gmin=1e-13 numdgt=12\n');
      String? why;
      final breakdownBranches = <List<String>>[];
      for (var i = 0; i < sim.devs.length && why == null; i++) {
        final c = card(sim.devs[i], s.parts[i].type, 'x$i');
        c == null ? why = s.parts[i].type : cards.write(c);
        if (c != null && sim.devs[i].model is DiodeModel && sim.devs[i].p['Uz'] != null) {
          breakdownBranches.add(['x${i}b', 'x${i}j']);
        }
      }
      final name = '${e.id}_$k';
      manifest.add({
        'id': name,
        'mode': d.mode.name,
        'status': why == null ? 'exported' : 'unsupported',
        'unsupportedType': why,
        if (name == 'an.detector_1') 'analyticalOnly': true,
      });
      if (why != null) continue;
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
      File('${out.path}/$name.cir').writeAsStringSync('$cards');
      File('${out.path}/$name.json').writeAsStringSync(
        jsonEncode({
          'mode': d.mode.name,
          'nodes': sim.topo.nodeCount,
          'f': sim.frequency,
          if (breakdownBranches.isNotEmpty) 'breakdownBranches': breakdownBranches,
          if (setup != null) ...{'stop': setup.tStop, 'dt': setup.dt, 'fromDc': setup.fromDc, 'events': prescribedEdges(sim.devs, setup.tStop)},
        }),
      );
    }
  }
  File('${out.path}/manifest.json').writeAsStringSync(jsonEncode(manifest));
}

// Native 44.2 uses CODATA 2014 k/q. Normalize the numerical SPICE emission
// factor so that n*k*T/q is exactly the model's SI thermal exponent. The
// runner's preflight checks the native convention, resistance and conductance.
const ngspice44ThermalVoltage = 1.38064852e-23 * 300 / 1.6021766208e-19;
const ngspice44EmissionScale = thermalVoltage / ngspice44ThermalVoltage;

/// Control signal for the *ideal* switching threshold, not a physical slew
/// on the device. A finite control ramp makes native SPICE locate its edges;
/// switching happens at the centre (0.5), the same time as the Dart model.
(bool, String) periodicControl(double f, double duty, double delay, {bool inverted = false}) {
  if (!f.isFinite || f <= 0 || !duty.isFinite || !delay.isFinite) throw ArgumentError('Invalid periodic control');
  final period = 1 / f;
  const phaseBias = 1e-9; // same as pulseWave / pwmClosed
  int level(bool active) => active != inverted ? 1 : 0;
  if (duty <= 0) return (inverted, 'DC ${level(false)}');
  final start = delay - phaseBias * period;
  if (duty >= 1) {
    if (start <= 0) return (!inverted, 'DC ${level(true)}');
    final e = math.min(period * 1e-5, start / 2);
    return (inverted, 'PWL(0 ${level(false)} ${start - e / 2} ${level(false)} ${start + e / 2} ${level(true)})');
  }
  final x = -delay * f + phaseBias;
  final frac = x - x.floorToDouble();
  final active = x >= 0 && frac < duty;
  final first = x < 0 ? start : (active ? duty - frac : 1 - frac) * period;
  final nextDuration = (active ? 1 - duty : duty) * period;
  final edge = math.min(period * 1e-5, math.min(first / 2, math.min(duty, 1 - duty) * period / 4));
  if (!(edge > 0)) throw ArgumentError('Unrepresentable periodic edge');
  return (active != inverted, 'PULSE(${level(active)} ${level(!active)} ${first - edge / 2} $edge $edge ${nextDuration - edge} $period)');
}

/// Time-controlled contact: the ramp threshold equals timedClosed's t0
/// (including the 1 ps numerical comparison bias). Preserve t=0 state.
(bool, String) timedControl(Map<String, double> p) {
  final initial = timedClosed(p, 0);
  final t0 = p['t0']! - 1e-12, width = p['tw'] ?? 0;
  final times = [if (t0 > 0) t0, if (width > 0 && t0 + width > 0) t0 + width];
  int level(bool state) => state ? 1 : 0;
  if (times.isEmpty) return (initial, 'DC ${level(initial)}');
  var state = initial;
  final out = StringBuffer('PWL(0 ${level(state)}');
  for (final t in times) {
    final edge = math.min(2e-12, math.min(t / 2, width > 0 ? width / 4 : double.infinity));
    out.write(' ${t - edge / 2} ${level(state)}');
    state = !state;
    out.write(' ${t + edge / 2} ${level(state)}');
  }
  out.write(')');
  return (initial, out.toString());
}

/// Known ideal jumps for strict reference sample validation. Do not silently
/// interpolate across a source/contact discontinuity in the native result.
List<double> prescribedEdges(List<Dev> devices, double stop) {
  final events = <double>{};
  void add(double t) {
    if (t > 0 && t <= stop) events.add(t);
  }

  for (final d in devices) {
    final p = d.p, model = d.model;
    final pulse = model is VSourceModel && model.wave == pulseWave;
    final pwm = model is SwitchModel && model.closed == pwmClosed;
    if (pulse || pwm) {
      final f = p['f']!, duty = p['D']!;
      if (!f.isFinite || f <= 0 || !duty.isFinite) throw ArgumentError('Invalid prescribed event');
      if (duty <= 0) continue;
      final period = 1 / f, start = (pulse ? p['td'] ?? 0.0 : 0.0) - 1e-9 * period;
      if (duty >= 1) {
        add(start);
        continue;
      }
      final first = math.max(0, (-start / period).floor()), last = ((stop - start) / period).ceil();
      if (last - first > 100000) throw ArgumentError('Too many prescribed events');
      for (var n = first; n <= last; n++) {
        add(start + n * period);
        add(start + (n + duty) * period);
      }
    } else if (model is SwitchModel && model.closed == timedClosed) {
      final t0 = p['t0']! - 1e-12, width = p['tw'] ?? 0;
      add(t0);
      if (width > 0) add(t0 + width);
    }
  }
  return events.toList()..sort();
}

/// Native shifted Shockley breakdown: I_D + Is, with exact correction for
/// ngspice 44.2's reverse cubic approximation and specified gmin. The runner
/// checks x <= 80 at every native point: the Dart model's artificial tangent
/// extension above that numerical domain is not represented by this card.
String breakdownCard(String id, String cathode, String junction, double uz) {
  final v = '(v(${id}b)-v($junction))';
  final x = '($v/${2 * thermalVoltage})';
  return 'V${id}b $cathode ${id}b $uz\n'
      'D${id}b ${id}b $junction ${id}bm\n'
      '.model ${id}bm D(IS=0.005 N=${2 * ngspice44EmissionScale} RS=0 CJO=0)\n'
      'I${id}b $cathode $junction DC 0.005\n'
      'B${id}bc ${id}b $junction I=ternary_fcn($x < -3,0.005*(ternary_fcn($x < -40,0,exp(min($x,80)))-(3/(2.718281828459045*max(-$x,3)))^3),0)-1e-13*$v\n';
}

String node(int n) => n < 0 ? '0' : 'n${n + 1}';

/// Един компонент; null – няма еквивалент в SPICE със същия модел.
String? card(Dev d, String type, String id) {
  final p = d.p;
  final n = [for (final k in d.n) node(k)];
  final m = d.model;
  // Native switch tracks its own events, unlike a Newton-discontinuous B
  // conductance. ROFF=1e309 is parsed as infinity by tested ngspice 44.2:
  // GOFF = 1/inf = exactly zero, checked by mandatory runner preflight.
  String sw(String ctl, bool on) =>
      'S$id ${n[0]} ${n[1]} ${id}c 0 ${id}m ${on ? 'ON' : 'OFF'}\n.model ${id}m SW(VT=0.5 VH=0 RON=${math.max(p['Ron'] ?? 1e-3, 1e-4)} ROFF=1e309)\nV${id}c ${id}c 0 $ctl\n';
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
        'R${id}s ${n[0]} $j ${math.max(p['Rs']!, 1e-4)}\nD$id $j ${n[1]} ${id}m\n.model ${id}m D(IS=${p['Is']} N=${p['n']! * ngspice44EmissionScale} RS=0 CJO=0)\n',
      );
      if (q.iph(d) != 0) b.writeln('I$id ${n[1]} $j DC ${q.iph(d)}');
      if (p['Rsh'] != null) b.writeln('R${id}h $j ${n[1]} ${p['Rsh']}');
      if (p['Uz'] != null) {
        b.write(breakdownCard(id, n[1], j, p['Uz']!));
      }
      return '$b';
    case 'npn' || 'pnp':
      return 'Q$id ${n[0]} ${n[1]} ${n[2]} ${id}m\n.model ${id}m ${type.toUpperCase()}(IS=${p['Is']} BF=${p['β']} BR=${p['βr'] ?? 1} NF=$ngspice44EmissionScale NR=$ngspice44EmissionScale)\n';
    case 'nmos' || 'pmos' || 'njfet':
      final j = type == 'njfet', k = FetModel.kOf(p, j), v = FetModel.vtOf(p, j);
      return 'M$id ${n[0]} ${n[1]} ${n[2]} ${n[2]} ${id}m W=100u L=100u\n'
          '.model ${id}m ${type == 'pmos' ? 'PMOS' : 'NMOS'}(LEVEL=1 VTO=${type == 'pmos' ? -v : v} KP=$k LAMBDA=${p['λ'] ?? 0} IS=1e-30 CGSO=0 CGDO=0 TOX=1)\n';
    case 'igbt':
      return 'D$id ${n[0]} ${id}x ${id}d\n.model ${id}d D(IS=1e-12 N=$ngspice44EmissionScale CJO=0)\n'
          'M$id ${id}x ${n[1]} ${n[2]} ${n[2]} ${id}m W=100u L=100u\n'
          '.model ${id}m NMOS(LEVEL=1 VTO=${p['Ut']} KP=${p['K']} LAMBDA=0.01 IS=1e-30 TOX=1)\n';
    case 'opto':
      return 'V${id}s ${n[0]} ${id}a DC 0\nD$id ${id}a ${n[1]} ${id}d\n.model ${id}d D(IS=1e-18 N=${1.3 * ngspice44EmissionScale} CJO=0)\n'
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
      final (_, ctl) = periodicControl(p['f']!, p['D']!, p['td'] ?? 0);
      // An ideal step voltage, not a smoothed physical output. The control
      // ramp only locates the discontinuity, at the same threshold as PWM.
      return 'B$id ${n[0]} ${n[1]} V=ternary_fcn(V(${id}c)>0.5,${p['U']},${p['Ulow'] ?? 0})\nV${id}c ${id}c 0 $ctl\n';
    case 'idc':
      return 'I$id ${n[1]} ${n[0]} DC ${p['I']}\n';
    case 'ammeter':
      return 'V$id ${n[0]} ${n[1]} DC 0\n';
    case 'switch' || 'button':
      return p['on']! > .5 ? 'R$id ${n[0]} ${n[1]} ${math.max(p['Ron'] ?? 1e-3, 1e-4)}\n' : '';
    case 'spdt':
      return 'R$id ${n[0]} ${n[p['pos']! > .5 ? 2 : 1]} 1e-3\n';
    case 'tswitch':
      final (on, ctl) = timedControl(p);
      return sw(ctl, on);
    case 'pwm':
      final (on, ctl) = periodicControl(p['f']!, p['D']!, 0, inverted: (p['inv'] ?? 0) > .5);
      return sw(ctl, on);
  }
  return null;
}
