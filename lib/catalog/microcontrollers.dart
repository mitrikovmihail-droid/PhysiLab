import '../circuit_solver/mcu8.dart';
import 'kit.dart';

Schematic _board([Mcu8? chip]) => Schematic()
  ..add('M', chip?.id ?? 'stm32f103c8t6', 12, 6)
  ..add('U', 'vdc', 0, 6, rot: 1, p: {'U': chip == null ? 3.3 : 5.0})
  ..add(
    'A',
    'vdc',
    4,
    8,
    rot: 1,
    p: {
      'U': chip == null
          ? 1.65
          : chip == Mcu8.pic16
          ? 0.0
          : 2.5,
    },
  )
  ..add('E', 'vdc', 7, 11, rot: 1, p: {'U': chip == null ? 3.3 : 5.0})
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
    src: ['stds', 'stpin', 'sthal', 'streg'],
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
        () => _board(),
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
  for (final chip in Mcu8.values) _lesson8(chip),
];

Entry _lesson8(Mcu8 chip) {
  final pic16 = chip == Mcu8.pic16, avr = chip == Mcu8.avr;
  final program = switch (chip) {
    Mcu8.pic16 => 'RA2 ⊕ TMR0[7] → RB0',
    Mcu8.pic18 => 'AN0 → CCP1 → RC2',
    Mcu8.avr => 'ADC0 → OC0A → PD6',
  };
  final steps = switch (chip) {
    Mcu8.pic16 => const Tx(
      'Timer0 с вътрешен такт F/4 и делител 32. RA0 разрешава RB0 и се копира в RA1. RA2 обръща бит 7 на TMR0. Няма АЦП.',
      'Timer0 uses F/4 and prescaler 32. RA0 enables RB0 and is copied to RA1. RA2 inverts TMR0 bit 7. No ADC.',
    ),
    Mcu8.pic18 => const Tx(
      'Timer2 с PR2=255 и делител 16. Ниво RB0 разрешава CCP1 и се повтаря на RB1. Десетте бита на ADRES задават CCPR1L и DC1B.',
      'Timer2 with PR2=255 and prescaler 16. RB0 enables CCP1 and is copied to RB1. The ten ADRES bits set CCPR1L and DC1B.',
    ),
    Mcu8.avr => const Tx(
      'Timer0, Fast PWM, делител 64. PD2 разрешава OC0A и се копира в PD4. OCR0A получава старшите 8 бита. При код 0 програмата изключва OC0A, иначе високите тактове са OCR0A+1.',
      'Timer0, Fast PWM, prescaler 64. PD2 enables OC0A and is mirrored on PD4. OCR0A takes the top byte. Code 0 disconnects OC0A, otherwise high counts equal OCR0A+1.',
    ),
  };
  return Entry(
    'cb.${chip.id}',
    Cat.combinational,
    Level.university,
    Tx('${chip.name} · ${pic16 ? "таймер и входове" : "АЦП и ШИМ"}', '${chip.name} · ${pic16 ? "timer and GPIO" : "ADC and PWM"}'),
    Tx(
      '$program. Променете A и разрешението E, проследете LED и напрежението върху R2.',
      '$program. Adjust A and enable E, observe the LED and voltage across R2.',
    ),
    part: chip.id,
    tags: 'microcontroller GPIO PWM timer микроконтролер $program',
    src: [
      switch (chip) {
        Mcu8.pic16 => 'pic16',
        Mcu8.pic18 => 'pic18',
        Mcu8.avr => 'avr',
      },
      'mano',
    ],
    formula: 'f = F / N',
    cond: steps,
    limits: const Tx(
      'Учебна програма при 4,5…5,5 V. Изводите, таймерът и преобразуването са по документа на Microchip. Входове 10 MΩ, прагове 0,3/0,7 от захранването, изходи 50 Ω. Без изпълнение на инструкции или закъснения.',
      'Teaching program at 4.5…5.5 V. Pins, timer and conversion follow the Microchip document. Inputs 10 MΩ, thresholds 0.3/0.7 of supply, outputs 50 Ω. No instruction execution or latency.',
    ),
    demos: [
      tran(
        program,
        program,
        () => _board(chip),
        (p) => 2 / p('M', 'f'),
        (c) {
          final s = c.at('M', c.end / 2).s;
          final f = c.p('M', 'f');
          return [
            law(program, program, null, steps.bg, steps.en),
            c.st('Деление на такта', 'Clock division', 'f = F / N', 'Hz', {'F': f * chip.divisor, 'N': chip.divisor.toDouble(), 'f': f}),
            if (!pic16) ...[
              law(
                'Отчет в началото на периода',
                'Sample at period start',
                null,
                'Кодът е цялата част на 1024 A/VDD с ограничение 0…1023. Получено ${s[1].round()}.',
                'Code is floor(1024 A/VDD) limited to 0…1023. Captured ${s[1].round()}.',
              ),
              c.st('Високи тактове H от L при разрешение E', 'H high counts out of L with enable E', 'D = H E / L', '', {
                'H': s[2],
                'L': chip.ticks.toDouble(),
                'E': s[4],
                'D': s[2] * s[4] / chip.ticks,
              }),
            ] else
              law(
                'Входове',
                'Inputs',
                null,
                'RA2 = ${s[1].round()}, RA0 = ${s[4].round()}. При разрешение RB0 е висок за 128 от 256 такта.',
                'RA2 = ${s[1].round()}, RA0 = ${s[4].round()}. Enabled RB0 is high for 128 of 256 counts.',
              ),
          ];
        },
        n: chip.ticks * 2,
        knobs: ['A.U', 'E.U', 'M.f'],
        probes: [
          const Probe.i('D'),
          const Probe.u('R2'),
          Probe.register(
            'M',
            7,
            '',
            label: avr
                ? 'TCNT0'
                : pic16
                ? 'TMR0'
                : 'TMR2',
          ),
        ],
      ),
    ],
  );
}
