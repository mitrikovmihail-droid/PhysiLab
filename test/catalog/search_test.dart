import 'package:flutter_test/flutter_test.dart';
import 'package:physilab/catalog/registry.dart';
import 'package:physilab/catalog/sources.dart';

void main() {
  // Търсене както би писал потребител: множествено число, член, думата „закон“.
  const queries = {
    'закон на ом': 'em.ohm',
    'Уравнение на Бернули': 'fl.bernoulli',
    'събирателни лещи': 'op.converging',
    'разсейвателни лещи': 'op.diverging',
    'трите закона на Нютон': 'mech.newton1',
    'трите закона на Кеплер': 're.kepler12',
    'сили на триене': 'mech.friction',
    'лоренцови преобразувания': 're.lorentz',
    'хипотеза на де Бройл': 'qu.debroglie',
    'уравнение на Планк': 'qu.planck',
    'еквивалентност между маса и енергия': 're.emc2',
    'гравитационно червено отместване': 're.redshift',
    'структура на атомното ядро': 'nu.structure',
    'кристални структури': 'ad.crystal',
    'дарлингтонова двойка': 'sd.darlington',
    'соларна клетка': 'ps.solar',
    'постояннотоков двигател': 'me.dcmotor',
    'терморезистор NTC': 'cp.ntc',
    'капацитет на комуникационния канал': 'cd.capacity',
    'BCH': 'cd.bch',
    'converging lenses': 'op.converging',
    'F = m a': 'mech.newton2',
    'LM317': 'an.lm317',
    'регулируем стабилизатор': 'an.lm317',
    'adjustable regulator': 'an.lm317',
    'lm358': 'an.lm358',
    'двоен операционен усилвател': 'an.lm358',
    'LM386': 'an.lm386',
    'audio amplifier': 'an.lm386',
    'NE556': 'an.ne556',
    'двоен таймер': 'an.ne556',
    'супервъзел': 'dc.nodal',
    'supernode': 'dc.nodal',
    'преслушване': 'tc.wdm',
    'crosstalk': 'tc.wdm',
    'STM32F103C8T6': 'cb.stm32f103',
    'ATmega328P': 'cb.atmega328p',
    'PIC16F84A': 'cb.pic16f84a',
    'PIC18F452': 'cb.pic18f452',
  };
  for (final q in queries.entries) {
    test('търсене „${q.key}“', () {
      expect(Registry.search(q.key).take(8).map((e) => e.id), contains(q.value));
    });
  }

  test('безсмислена заявка не дава резултати', () {
    for (final q in ['', '   ', 'ъъъщщ', 'zzzz qqqq', '%%%', 'закон на']) {
      expect(Registry.search(q).length, anyOf(0, greaterThan(20)), reason: q);
    }
    expect(Registry.search('ъъъщщ'), isEmpty);
  });

  test('главите на книгите в OpenStax съществуват', () {
    const chapters = {'up1': 17, 'up2': 16, 'up3': 11, 'cp': 34, 'as': 30, 'ch': 21};
    for (final e in Registry.all) {
      for (final s in e.src) {
        final [k, ...c] = s.split(':');
        expect(sources, contains(k), reason: e.id);
        if (chapters[k] != null && c.isNotEmpty) expect(int.parse(c[0]), inInclusiveRange(1, chapters[k]!), reason: '${e.id} $s');
      }
    }
  });
}
