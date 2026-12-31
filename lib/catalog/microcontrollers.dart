import 'kit.dart';

Schematic _board() => Schematic()
  ..add('M', 'stm32f103c8t6', 12, 6)
  ..add('U', 'vdc', 0, 6, rot: 1, p: {'U': 3.3})
  ..add('A', 'vdc', 4, 8, rot: 1, p: {'U': 1.65})
  ..add('E', 'vdc', 7, 11, rot: 1, p: {'U': 3.3})
  ..add('R1', 'resistor', 20, 4, p: {'R': 330})
  ..add('D', 'led', 24, 8, rot: 1)
  ..add('R2', 'resistor', 18, 11, rot: 1, p: {'R': 10000})
  ..wire('0,4 0,0 12,0 12,2')
  ..wire('4,6 4,4 8,4')
  ..wire('7,9 7,8 8,8')
  ..wire('16,4 18,4')
  ..wire('22,4 24,4 24,6')
  ..wire('16,8 18,8 18,9')
  ..wire('0,8 0,15 4,15')
  ..wire('4,10 4,15')
  ..wire('4,15 7,15')
  ..wire('7,13 7,15')
  ..wire('7,15 12,15')
  ..wire('12,10 12,15')
  ..wire('12,15 18,15')
  ..wire('18,13 18,15')
  ..wire('18,15 24,15 24,10');

final controllers = [
  Entry(
    'cb.stm32f103',
    Cat.combinational,
    Level.university,
    const Tx('STM32F103C8T6 · АЦП и ШИМ', 'STM32F103C8T6 · ADC and PWM'),
    const Tx(
      'Променете аналоговия сигнал A и цифровото разрешение E. Следете PA1, тока на LED и състоянието на PA3.',
      'Change analogue input A and enable E. Observe PA1, LED current and PA3.',
    ),
    part: 'stm32f103c8t6',
    tags: 'MCU микроконтролер GPIO Cortex M3 timer TIM2 ADC1',
    src: ['stpin', 'sthal', 'streg'],
    formula: 'D = E K / 256',
    cond: const Tx(
      'Учебна програма за LQFP48 при 3…3,6 V. Съединени захранващи домейни. Един отчет на период, без изпълнение на инструкции, време за преобразуване или шум.',
      'Teaching program for LQFP48 at 3…3.6 V. Common supply domains. One sample per cycle with no instruction execution, conversion time or noise.',
    ),
    limits: const Tx(
      'Виртуални входове 10 MΩ, прагове 0,3 и 0,7 от захранването и изходи 50 Ω. За тесни импулси изберете достатъчно малка стъпка.',
      'Virtual 10 MΩ inputs, thresholds at 0.3 and 0.7 of supply and 50 Ω outputs. Narrow pulses need a sufficiently fine time step.',
    ),
    demos: [
      tran(
        'PA0 → TIM2 → LED',
        'PA0 → TIM2 → LED',
        _board,
        (p) => 4 / p('M', 'f'),
        (c) {
          final s = c.at('M', c.end / 2).s;
          final v = {'D': s[2] * s[4] / 256, 'K': s[2], 'E': s[4], 'N': s[1], 'f': c.p('M', 'f'), 'F': 8192 * c.p('M', 'f')};
          return [
            law(
              'PA0, извод 10',
              'PA0, pin 10',
              null,
              'ADC1_DR = min(4095, floor(4096·A/VDD)) за A ≥ 0. Получен код ${s[1].round()}.',
              'ADC1_DR = min(4095, floor(4096·A/VDD)) for A ≥ 0. Captured code ${s[1].round()}.',
            ),
            law(
              'PA2 разрешава изхода',
              'PA2 enables output',
              null,
              'PA3 повтаря IDR2. CCR2 получава старшите осем бита на ADC1_DR.',
              'PA3 mirrors IDR2. CCR2 receives the top eight bits of ADC1_DR.',
            ),
            c.st('PSC = 31, ARR = 255', 'PSC = 31, ARR = 255', 'f = F / (8192)', 'Hz', v),
            c.st(
              'Запълване на PA1',
              'PA1 duty',
              'D = E K / 256',
              '',
              v,
              'K е CCR2. При E=1 изходът е висок за CNT < CCR2.',
              'K is CCR2. When E=1 the output is high while CNT < CCR2.',
            ),
          ];
        },
        knobs: ['A.U', 'E.U', 'M.f'],
        probes: const [
          Probe.i('D'),
          Probe.u('R2'),
          Probe.register('M', 1, '', label: 'ADC1_DR'),
        ],
        n: 1024,
      ),
    ],
  ),
];
