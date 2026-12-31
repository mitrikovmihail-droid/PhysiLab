import '../digital/board.dart';
import '../digital/coupler.dart';
import 'kit.dart';

Schematic _demo() {
  final sch = Schematic()
    ..add('IO', 'logicIO', 14, 7)
    ..add('U', 'vdc', -2, 8, rot: 1, p: {'U': 5})
    ..add('A', 'vdc', 3, 8, rot: 1, p: {'U': 1.4})
    ..add('R1', 'resistor', 22, 2, p: {'R': 1000})
    ..add('R2', 'resistor', 22, 6, p: {'R': 1000})
    ..add('R3', 'resistor', 22, 10, p: {'R': 1000})
    ..add('V', 'vdc', 25, 13, rot: 1, p: {'U': 5})
    ..wire('-2,6 -2,0 14,0 14,2')
    ..wire('3,6 3,5 10,5')
    ..wire('10,7 6,7 6,16')
    ..wire('10,9 8,9 8,16')
    ..wire('18,4 19,4 19,2 20,2')
    ..wire('24,2 27,2 27,6')
    ..wire('18,6 20,6')
    ..wire('24,6 27,6')
    ..wire('18,8 19,8 19,10 20,10')
    ..wire('24,10 25,10 25,11')
    ..wire('18,10 18,16')
    ..wire('-2,10 -2,16 3,16')
    ..wire('3,10 3,16')
    ..wire('3,16 6,16')
    ..wire('6,16 8,16')
    ..wire('8,16 14,16')
    ..wire('14,12 14,16')
    ..wire('14,16 18,16')
    ..wire('18,16 25,16')
    ..wire('25,15 25,16')
    ..wire('25,16 27,16 27,6');
  sch.part('IO').routing = Routing(Board().add('gt.not/0').connect(1, 'A', 'D'), ['A', 'B', 'C', 'B1.Y']);
  return sch;
}

final mixed = Entry(
  'cb.mixed',
  Cat.combinational,
  Level.university,
  const Tx('Смесена схема · АЦП, логика и ЦАП', 'Mixed circuit · ADC, logic and DAC'),
  const Tx(
    'Променете вход A. Инверторът обръща най-старшия бит и управлява ключа. В лабораторията може да поставите своя цифрова схема.',
    'Vary input A. An inverter flips the top bit and controls the switch. Load your own logic board in the lab.',
  ),
  part: 'logicIO',
  tags: 'ADC DAC driver ключ дискретизация цифров интерфейс',
  src: ['sedra', 'sadiku'],
  formula: 'U = V K R / (16 (R + r))',
  cond: const Tx(
    'Учебни 3…5,5 V. На всяка проба четем 4 бита, установяваме логиката и решаваме отново при промяна на изхода. CLK и E са заземени тук.',
    'Teaching supply 3…5.5 V. Each sample reads four bits, settles logic and solves again on output changes. CLK and E are grounded here.',
  ),
  limits: const Tx(
    'Идеална дискретизация без шум и без време за преобразуване. Вход 10 MΩ, изходи 100 Ω. Бит 3 включва ключ с 5 Ω.',
    'Ideal sampling without noise or conversion time. Input 10 MΩ, outputs 100 Ω. Bit 3 closes a 5 Ω switch.',
  ),
  demos: [
    dc(
      'Инверсия на бит 3',
      'Bit 3 inversion',
      _demo,
      knobs: ['A.U', 'R1.R'],
      steps: (c) {
        final s = c.dcAt('IO').s;
        final v = {'V': c.p('U', 'U'), 'K': s[5], 'R': c.p('R1', 'R'), 'r': 100.0, 'U': c.dcAt('R1').u};
        return [
          law(
            'Отчитане',
            'Sample',
            null,
            'N = floor(16 A/VDD), ограничено до 0…15. N = ${s[2].round()}.',
            'N = floor(16 A/VDD), clipped to 0…15. N = ${s[2].round()}.',
          ),
          law(
            'Логика',
            'Logic',
            null,
            'K = N XOR 8 = ${s[5].round()}. При K ≥ 8 ключът е затворен.',
            'K = N XOR 8 = ${s[5].round()}. K ≥ 8 closes the switch.',
          ),
          c.st('Натоварен ЦАП', 'Loaded DAC', 'U = V K R / (16 (R + r))', 'V', v),
        ];
      },
    ),
  ],
);
