import '../core/tx.dart';

/// Физичен опит: препратка към сцена от каталога. Моделът е един и същ,
/// независимо дали се отваря оттук или от страницата на закона.
class Experiment {
  const Experiment(this.id, [this.demo = 0]);
  final String id;
  final int demo;
}

const experiments = <(Tx, List<Experiment>)>[
  (
    Tx('Механика и флуиди', 'Mechanics and fluids'),
    [
      Experiment('mech.freefall'),
      Experiment('mech.projectile'),
      Experiment('mech.pendulum'),
      Experiment('mech.elastic'),
      Experiment('mech.friction'),
      Experiment('mech.physpend'),
      Experiment('mech.ballistic'),
      Experiment('mech.lagrange'),
      Experiment('mech.hamilton'),
      Experiment('mech.normalmodes'),
    ],
  ),
  (Tx('Топлина', 'Heat'), [Experiment('th.zeroth'), Experiment('th.convection'), Experiment('th.leidenfrost')]),
  (
    Tx('Вълни и оптика', 'Waves and optics'),
    [Experiment('wv.interference'), Experiment('wv.doppler'), Experiment('op.converging'), Experiment('op.michelson'), Experiment('op.fabryperot')],
  ),
  (
    Tx('Електричество и магнетизъм', 'Electricity and magnetism'),
    [Experiment('em.ohm', 2), Experiment('em.resistivity'), Experiment('em.electrolysis')],
  ),
  (
    Tx('Съвременна физика', 'Modern physics'),
    [Experiment('qu.photo'), Experiment('qu.franckhertz'), Experiment('qu.davisson'), Experiment('nu.decay'), Experiment('re.michelsonmorley')],
  ),
  (Tx('Измерване и случайност', 'Measurement and chance'), [Experiment('ma.montecarlo'), Experiment('ma.leastsquares')]),
];

bool isExperiment(String id, int demo) => experiments.any((g) => g.$2.any((e) => e.id == id && e.demo == demo));
