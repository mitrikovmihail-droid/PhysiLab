import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:physilab/electronics/circuit_sim.dart';
import 'package:physilab/electronics/netlist.dart';

/// Потенциометърът и управляемите източници срещу ръчно решение.
void main() {
  for (final k in [0.0, .3, 1.0]) {
    test('потенциометър k = $k: постоянен и променлив режим с капацитивен товар', () {
      const r = 10000.0, u = 5.0, f = 1000.0, c = 1e-8;
      for (final ac in [false, true]) {
        final s = net('''
          U ${ac ? 'vac' : 'vdc'} 0,0 a 0 ; U=$u ${ac ? 'f=$f' : ''}
          RP pot 12,0 a w 0 ; R=$r k=$k
          C capacitor 24,0 w 0 ; C=$c
          RL resistor 34,0 w 0 ; R=10000''');
        final sim = CircuitSim(s), n = sim.devs[sim.indexOf('RP')].n[1] + 1;
        double level(double upper) {
          final lower = r - upper, y = 1 / max(lower, 1e-3) + 1 / 10000, b = ac ? 2 * pi * f * c : 0.0, g = 1 / max(upper, 1e-3);
          return u * g / sqrt(pow(g + y, 2) + b * b);
        }

        final got = ac ? sim.ac().v[n].abs / sqrt2 : sim.dc().v[n];
        // k = 0 – плъзгачът е при долния извод.
        expect(got, closeTo(level(r * (1 - k)), 1e-5 * u));
      }
    });
  }

  test('управляеми източници в променлив режим: усилване и посока', () {
    final s = net('''
      U vac 0,0 a 0 ; U=1 f=1000
      E1 vcvs 12,0 a 0 b 0 ; k=5
      R1 resistor 26,0 b c ; R=1000
      C1 capacitor 36,0 c 0 ; C=1e-7
      G1 vccs 48,0 a 0 d 0 ; k=0.002
      R2 resistor 62,0 d 0 ; R=1000''');
    final sim = CircuitSim(s),
        v = sim.ac(),
        dcSim = CircuitSim(
          net('''
      U vdc 0,0 a 0 ; U=1
      G1 vccs 12,0 a 0 d 0 ; k=0.002
      R2 resistor 26,0 d 0 ; R=1000'''),
        );
    double at(String id) => v.v[sim.devs[sim.indexOf(id)].n[0] + 1].abs / sqrt2;
    expect(at('R1'), closeTo(5, 1e-6));
    expect(at('C1'), closeTo(5 / sqrt(1 + pow(2 * pi * 1000 * 1e-4, 2)), 1e-5));
    expect(at('R2'), closeTo(2, 1e-6));
    // Знакът при постоянен и променлив режим е един и същ.
    final dc = dcSim.stateOf('R2', dcSim.dc()).u;
    expect(dc.abs(), closeTo(2, 1e-7));
    final ratio = v.v[sim.devs[sim.indexOf('R2')].n[0] + 1] / v.v[sim.devs[sim.indexOf('U')].n[0] + 1];
    expect(ratio.re.sign, dc.sign);
  });
}
