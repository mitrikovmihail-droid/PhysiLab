part of 'parts.dart';

const _stm32 = PartType(
  id: 'stm32f103c8t6',
  prefix: 'MCU',
  name: Tx('STM32F103C8T6 · учебен алгоритъм', 'STM32F103C8T6 · teaching program'),
  group: PartGroup.analog,
  model: Stm32Pwm(),
  color: 0xFF53CDA4,
  pins: [
    PinDef('VDD', GP(0, -4), Tx('общо захранване с VDDA', 'power including VDDA')),
    PinDef('VSS', GP(0, 4), Tx('обща опора с VSSA', 'return including VSSA')),
    PinDef('PA0', GP(-4, -2), Tx('10, аналогов вход ADC1_IN0', '10, analogue input ADC1_IN0')),
    PinDef('PA2', GP(-4, 2), Tx('12, цифрово разрешаване', '12, digital enable')),
    PinDef('PA1', GP(4, -2), Tx('11, изход TIM2_CH2', '11, TIM2_CH2 output')),
    PinDef('PA3', GP(4, 2), Tx('13, повторител на PA2', '13, copy of PA2')),
  ],
  body: [GP(-4, -4), GP(4, 4)],
  paths: [
    InnerPath(0, [(0, -4), (0, 0)]),
    InnerPath(1, [(0, 0), (0, 4)], out: true),
    InnerPath(2, [(-4, -2), (-2, -2), (0, 0)]),
    InnerPath(3, [(-4, 2), (-2, 2), (0, 0)]),
    InnerPath(4, [(0, 0), (2, -2), (4, -2)], out: true),
    InnerPath(5, [(0, 0), (2, 2), (4, 2)], out: true),
  ],
  params: [PSpec('f', Tx('честота на ШИМ', 'PWM frequency'), 'Hz', 500, 100, 1000, integer: true)],
  extras: _mcuRegisters,
);
List<Readout> _mcuRegisters(PartState s) => s.s.length < 7
    ? []
    : [
        Readout(const Tx('данни от ADC1', 'ADC1 data'), 'DR', s.s[1], ''),
        Readout(const Tx('сравнение', 'compare'), 'CCR2', s.s[2], ''),
        Readout(const Tx('брояч', 'counter'), 'CNT', s.s[3], ''),
        Readout(const Tx('вход на порт A', 'port A input'), 'IDR_2', s.s[4], ''),
        Readout(const Tx('изход на порт A', 'port A output'), 'ODR_3', s.s[4], ''),
        Readout(const Tx('такт на таймера', 'timer input clock'), 'f_T', s.p['f']! * 8192, 'Hz'),
        Readout(const Tx('зададено запълване', 'commanded duty'), 'D', 100 * s.s[4] * s.s[2] / 256, '%'),
      ];
