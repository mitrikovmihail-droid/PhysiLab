part of 'parts.dart';

PartType _micro8(Mcu8 chip) {
  final pic16 = chip == Mcu8.pic16, avr = chip == Mcu8.avr;
  final names = switch (chip) {
    Mcu8.pic16 => ['VDD', 'VSS', 'RA2', 'RA0', 'RB0', 'RA1'],
    Mcu8.pic18 => ['VDD', 'VSS', 'RA0', 'RB0', 'RC2', 'RB1'],
    Mcu8.avr => ['VCC', 'GND', 'PC0', 'PD2', 'PD6', 'PD4'],
  };
  final pins = switch (chip) {
    Mcu8.pic16 => ['14', '5', '1', '17', '6', '18'],
    Mcu8.pic18 => ['11/32', '12/31', '2', '33', '17', '34'],
    Mcu8.avr => ['7/20', '8/22', '23', '4', '12', '6'],
  };
  final fn = [
    const Tx('захранване', 'supply'),
    const Tx('опора', 'ground'),
    if (pic16) const Tx('инверсия', 'invert') else if (avr) const Tx('ADC0', 'ADC0') else const Tx('AN0', 'AN0'),
    const Tx('разрешение', 'enable'),
    if (pic16) const Tx('бит 7 от TMR0', 'TMR0 bit 7') else if (avr) const Tx('OC0A', 'OC0A') else const Tx('CCP1', 'CCP1'),
    const Tx('копие на входа', 'input mirror'),
  ];
  return PartType(
    id: chip.id,
    prefix: 'MCU',
    name: Tx('${chip.name} · учебен модел', '${chip.name} · teaching model'),
    group: PartGroup.analog,
    model: Teaching8(chip),
    color: 0xFF53CDA4,
    body: _stm32.body,
    paths: _stm32.paths,
    pins: [for (var i = 0; i < 6; i++) PinDef(names[i], _stm32.pins[i].at, Tx('${pins[i]} · ${fn[i].bg}', '${pins[i]} · ${fn[i].en}'))],
    params: [PSpec('f', const Tx('честота на цикъла', 'cycle frequency'), 'Hz', chip.hz.toDouble(), 10, pic16 ? 120 : 1000, integer: true)],
    extras: (s) => s.s.length < 9
        ? []
        : [
            Readout(const Tx('такт', 'clock'), 'f_OSC', s.p['f']! * chip.divisor, 'Hz'),
            Readout(
              const Tx('брояч', 'counter'),
              avr
                  ? 'TCNT0'
                  : pic16
                  ? 'TMR0'
                  : 'TMR2',
              s.s[7],
              '',
            ),
            Readout(
              fn[2],
              pic16
                  ? 'RA2'
                  : avr
                  ? 'ADC'
                  : 'ADRES',
              s.s[1],
              '',
            ),
            Readout(fn[3], names[3], s.s[4], ''),
            Readout(fn[4], names[4], s.s[5], ''),
            if (!pic16) ...[
              Readout(const Tx('сравнение', 'compare'), avr ? 'OCR0A' : 'CCPR1L', avr ? s.s[8] : (s.s[8].toInt() >> 2).toDouble(), ''),
              if (!avr) Readout(const Tx('младши битове', 'low bits'), 'DC1B', s.s[8] % 4, ''),
              Readout(const Tx('запълване', 'duty'), 'D', 100 * s.s[2] * s.s[4] / chip.ticks, '%'),
            ],
          ],
  );
}
