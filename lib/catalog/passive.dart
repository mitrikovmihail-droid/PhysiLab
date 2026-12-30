import 'em.dart' show measured;
import 'kit.dart';

const _bands = [0xFF101010, 0xFF7A4A21, 0xFFD62828, 0xFFFF8C1A, 0xFFFFE135, 0xFF2EAA4F, 0xFF2F6FE0, 0xFF8E44AD, 0xFF8A8F98, 0xFFFFFFFF];
const _bandNames = [
  Tx('черно', 'black'),
  Tx('кафяво', 'brown'),
  Tx('червено', 'red'),
  Tx('оранжево', 'orange'),
  Tx('жълто', 'yellow'),
  Tx('зелено', 'green'),
  Tx('синьо', 'blue'),
  Tx('виолетово', 'violet'),
  Tx('сиво', 'grey'),
  Tx('бяло', 'white'),
];

/// Две значещи цифри и степен на множителя за цветния код (E24).
(int, int, int) colourCode(double r) {
  var e = (log(r) / ln10 + 1e-9).floor() - 1;
  var m = (r / pow(10.0, e)).round();
  if (m >= 100) {
    m = 10;
    e++;
  }
  return (m ~/ 10, m % 10, e);
}

/// Източник, елемент отгоре и нелинеен/зависим елемент отдолу в делител с волтметър.
Schematic senseDivider(El top, El bot, {double u = 5}) => Schematic()
  ..add('U', 'vdc', 2, 7, rot: 1, p: {'U': u})
  ..add(top.id, top.type, 9, 4, rot: 1, p: top.p)
  ..add(bot.id, bot.type, 9, 10, rot: 1, p: bot.p)
  ..add('V1', 'voltmeter', 16, 10, rot: 1)
  ..wire('2,5 2,1 9,1 9,2')
  ..wire('9,6 9,7')
  ..wire('9,7 9,8')
  ..wire('9,7 16,7 16,8')
  ..wire('9,12 9,13')
  ..wire('2,9 2,13 9,13')
  ..wire('9,13 16,13 16,12');

/// Мрежово захранване, трансформатор и товар.
Schematic xfmr(Map<String, double> p, El load, {double u = 230}) => Schematic()
  ..add('U', 'vac', 2, 6, rot: 1, p: {'U': u, 'f': 50})
  ..add('TR1', 'transformer', 12, 6, p: p)
  ..add(load.id, load.type, 19, 6, rot: 1, p: load.p)
  ..wire('2,4 10,4')
  ..wire('2,8 10,8')
  ..wire('14,4 19,4')
  ..wire('14,8 19,8');

final passive = <Entry>[
  Entry(
    'cp.resistor',
    Cat.passive,
    Level.basic,
    const Tx('Резистор', 'Resistor'),
    const Tx(
      'Ограничава тока и превръща електрическата енергия в топлина. Съпротивлението му се означава с цветни ивици или цифри.',
      'Limits current and turns electrical energy into heat. Its value is marked with coloured bands or digits.',
    ),
    part: 'resistor',
    formula: r'U = I R',
    tags: 'съпротивление цветен код ивици colour code bands',
    src: ['aoe:1', 'up2:9'],
    cond: const Tx('Линеен резистор в границите на допустимата мощност.', 'Linear resistor within its power rating.'),
    limits: const Tx('Нагряването е оценено с постоянно топлинно съпротивление Rθ.', 'Heating is estimated with a constant thermal resistance Rθ.'),
    uses: const Tx('Ограничаване на ток, делители, товари.', 'Current limiting, dividers, loads.'),
    demos: [
      dc(
        'Измерване с амперметър и волтметър',
        'Measuring with an ammeter and voltmeter',
        () => measured('resistor', 'R1', const {'R': 470}),
        knobs: const ['U.U', 'R1.R'],
      ),
      SceneDemo(
        [p('R', 'съпротивление', 'resistance', 'Ω', 4700, 1, 1e7, log: true), p('δ', 'допуск', 'tolerance', '%', 5, 1, 10, scale: .01)],
        [
          o('a', 'първа цифра', 'first digit', '', (v) => colourCode(v['R']).$1.toDouble()),
          o('b', 'втора цифра', 'second digit', '', (v) => colourCode(v['R']).$2.toDouble()),
          o('n', 'степен на множителя', 'multiplier power', '', (v) => colourCode(v['R']).$3.toDouble()),
          o('R_n', 'стойност по цветния код', 'coded value', 'Ω', (v) => (10 * v['a'] + v['b']) * pow(10.0, v['n'])),
          o('R_min', 'най-малка стойност', 'lowest value', 'Ω', (v) => v['R_n'] * (1 - v['δ'])),
          o('R_max', 'най-голяма стойност', 'highest value', 'Ω', (v) => v['R_n'] * (1 + v['δ'])),
        ],
        (v) => [
          st('Стойност по първите три ивици', 'Value from the first three bands', r'R_n = (10 a + b) 10^n'),
          st('Долна граница', 'Lower limit', r'R_{min} = R_n (1 - δ)'),
          st('Горна граница', 'Upper limit', r'R_{max} = R_n (1 + δ)'),
        ],
        (s) {
          const cx = 200.0, cy = 120.0;
          final n = s['n'].round(), d = s['δ'];
          s.line(const Offset(10, cy), const Offset(390, cy), const Color(0xFFB8C4CC), 5);
          s.rect(Rect.fromCenter(center: const Offset(cx, cy), width: 220, height: 66), const Color(0xFFD9B98A), fill: true, round: 24);
          s.rect(Rect.fromCenter(center: const Offset(cx, cy), width: 220, height: 66), const Color(0xFF8A6B3E), w: 1.5, round: 24);
          final cols = [
            Color(_bands[s['a'].round()]),
            Color(_bands[s['b'].round()]),
            n >= 0
                ? Color(_bands[min(n, 9).round()])
                : n == -1
                ? const Color(0xFFD4AF37)
                : const Color(0xFFC0C0C0),
            d <= .015
                ? Color(_bands[1])
                : d <= .03
                ? Color(_bands[2])
                : d <= .07
                ? const Color(0xFFD4AF37)
                : const Color(0xFFC0C0C0),
          ];
          final names = [
            _bandNames[s['a'].round()].s,
            _bandNames[s['b'].round()].s,
            n >= 0
                ? _bandNames[min(n, 9).round()].s
                : n == -1
                ? const Tx('златно', 'gold').s
                : const Tx('сребристо', 'silver').s,
            d <= .015
                ? _bandNames[1].s
                : d <= .03
                ? _bandNames[2].s
                : d <= .07
                ? const Tx('златно', 'gold').s
                : const Tx('сребристо', 'silver').s,
          ];
          final xs = [125.0, 160.0, 195.0, 268.0];
          final on = (s.t * .7).floor() % 5;
          final lab = [
            '${s['a'].round()}',
            '${s['b'].round()}',
            '×10${superscript(n)}',
            '±${fmt((d <= .015
                    ? .01
                    : d <= .03
                    ? .02
                    : d <= .07
                    ? .05
                    : .1) * 100, 3)} %',
          ];
          for (var i = 0; i < 4; i++) {
            s.rect(Rect.fromCenter(center: Offset(xs[i], cy), width: 16, height: 65), cols[i], fill: true);
            final y = const [200.0, 226.0, 200.0, 226.0][i];
            s.line(Offset(xs[i], cy + 34), Offset(xs[i], y - 9), on == i ? C.yellow : C.dim, 1);
            s.mid(
              '${lab[i]} (${names[i]})',
              Offset(xs[i] + const [-18.0, -8.0, 26.0, 14.0][i], y),
              size: 11.5,
              c: on == i ? C.yellow : C.text,
              bold: on == i,
            );
          }
          s.mid('R = ${fq(s['R_n'], 'Ω', 3)}', const Offset(cx, 50), size: 20, c: C.teal, bold: true);
          s.caption(const Tx('Стойността се закръглява до две значещи цифри', 'The value is rounded to two significant digits').s);
        },
        title: const Tx('Цветен код', 'Colour code'),
      ),
    ],
  ),
  Entry(
    'cp.varresistor',
    Cat.passive,
    Level.basic,
    const Tx('Променлив резистор и реостат', 'Variable resistor and rheostat'),
    const Tx(
      'Плъзгачът променя дължината на използваната част от резистивния слой, а с това и тока във веригата.',
      'The slider changes the length of the resistive track in use and thus the current in the circuit.',
    ),
    part: 'rheostat',
    formula: r'R = k R_{max}',
    tags: 'реостат плъзгач slider rheostat',
    src: ['up2:10', 'aoe:1'],
    cond: const Tx('Линейна зависимост от положението.', 'Linear dependence on position.'),
    uses: const Tx('Регулиране на ток и яркост.', 'Adjusting current and brightness.'),
    demos: [
      dc(
        'Реостат регулира яркостта на лампа',
        'Rheostat dimming a lamp',
        () => loop(
          const Ser([
            El('RP1', 'rheostat', {'R': 100, 'k': .3}),
            El('HL1', 'lamp', {'Un': 12, 'Pn': 5}),
          ]),
          p: const {'U': 12},
        ),
        knobs: const ['RP1.k', 'RP1.R', 'U.U'],
      ),
      dc(
        'Променлив резистор и постоянен резистор',
        'Variable and fixed resistor',
        () => loop(
          Ser([
            r('R1', 100),
            const El('RP1', 'rheostat', {'R': 1000, 'k': .5}),
          ]),
          p: const {'U': 9},
        ),
        knobs: const ['RP1.k', 'R1.R', 'U.U'],
      ),
    ],
  ),
  Entry(
    'cp.potentiometer',
    Cat.passive,
    Level.school,
    const Tx('Потенциометър', 'Potentiometer'),
    const Tx(
      'Резистор с три извода. Между плъзгача и края се получава плавно регулируема част от напрежението.',
      'A three-terminal resistor. Between the wiper and one end you get a smoothly adjustable part of the voltage.',
    ),
    part: 'pot',
    formula: r'U_{out} = k U',
    tags: 'плъзгач делител wiper divider',
    src: ['aoe:1', 'up2:10'],
    cond: const Tx('Линеен потенциометър; товарът е много по-голям от R.', 'Linear potentiometer; the load is much larger than R.'),
    uses: const Tx('Сила на звука, задаване на ниво.', 'Volume and level setting.'),
    demos: [
      dc(
        'Регулируемо напрежение',
        'Adjustable voltage',
        () => Schematic()
          ..add('U', 'vdc', 2, 7, rot: 1, p: {'U': 5})
          ..add('RP1', 'pot', 9, 7, rot: 1, p: {'R': 10000, 'k': .6})
          ..add('V1', 'voltmeter', 15, 10, rot: 1)
          ..wire('2,5 2,2 9,2 9,5')
          ..wire('11,7 15,7 15,8')
          ..wire('9,9 9,13')
          ..wire('2,9 2,13 9,13')
          ..wire('9,13 15,13 15,12'),
        knobs: const ['RP1.k', 'RP1.R', 'U.U'],
        steps: (c) => [
          c.st(
            'Напрежение на плъзгача',
            'Wiper voltage',
            r'U_{V1} = U k',
            'V',
            {'k': c.p('RP1', 'k'), 'U_V1': z0(c.env['U_V1']!, 1e-5 * c.p('U', 'U'))},
            'Волтметърът почти не натоварва делителя.',
            'The voltmeter hardly loads the divider.',
            1e-3,
          ),
        ],
      ),
    ],
  ),
  Entry(
    'cp.ntc',
    Cat.passive,
    Level.school,
    const Tx('NTC термистор', 'NTC thermistor'),
    const Tx(
      'Полупроводников резистор, чието съпротивление намалява силно при нагряване.',
      'A semiconductor resistor whose resistance falls strongly when heated.',
    ),
    part: 'ntc',
    formula: r'R = R_{25} \e{β(1/T - 1/T_{25})}',
    tags: 'термосъпротивление температура sensor thermistor',
    src: ['aoe', 'fraden'],
    cond: const Tx('β-модел, точен в ограничен температурен интервал.', 'β model, accurate over a limited temperature range.'),
    limits: const Tx('Собственото нагряване не се отчита.', 'Self-heating is neglected.'),
    uses: const Tx('Термометри, термозащита, ограничаване на пусков ток.', 'Thermometers, thermal protection, inrush limiting.'),
    demos: [
      dc(
        'Термометър с делител',
        'Divider thermometer',
        () => senseDivider(r('R1', 10000), const El('NTC1', 'ntc', {'R': 10000, 'β': 3950, 'T': 40})),
        knobs: const ['NTC1.T', 'NTC1.β', 'R1.R', 'U.U'],
        steps: (c) {
          final v = {
            'T': c.p('NTC1', 'T') + 273.15,
            't': c.p('NTC1', 'T'),
            'β': c.p('NTC1', 'β'),
            'R_25': c.p('NTC1', 'R'),
            'R_T': ntcResistance(c.sim.sch.part('NTC1').p),
          };
          return [
            c.st('Абсолютна температура', 'Absolute temperature', r'T = t + 273.15', 'K', v),
            c.st('Съпротивление на термистора', 'Thermistor resistance', r'R_T = R_{25} \e{β (\frac{1}{T} - \frac{1}{298.15})}', 'Ω', v),
            c.st('Напрежение върху термистора', 'Thermistor voltage', r'U_{V1} = U \frac{R_T}{R_1 + R_T}', 'V', v, null, null, 2e-3),
          ];
        },
      ),
      SceneDemo(
        [
          p('t', 'температура', 'temperature', '°C', 40, -40, 125),
          p('R_25', 'съпротивление при 25 °C', 'resistance at 25 °C', 'kΩ', 10, 1, 100, scale: 1e3, log: true),
          p('β', 'материална константа', 'material constant', 'K', 3950, 2500, 4500),
        ],
        [
          o('T', 'абсолютна температура', 'absolute temperature', 'K', (v) => v['t'] + 273.15),
          o('R_T', 'съпротивление', 'resistance', 'Ω', (v) => v['R_25'] * exp(v['β'] * (1 / v['T'] - 1 / 298.15))),
          o('a', 'чувствителност', 'sensitivity', '1/K', (v) => -v['β'] / sq(v['T'])),
        ],
        (v) => [
          st('Абсолютна температура', 'Absolute temperature', r'T = t + 273.15'),
          st('Съпротивление', 'Resistance', r'R_T = R_{25} \e{β (\frac{1}{T} - \frac{1}{298.15})}'),
          st(
            'Относителна чувствителност',
            'Relative sensitivity',
            r'a = -\frac{β}{T^2}',
            'При 25 °C е около −4 % на градус.',
            'About −4 % per degree at 25 °C.',
          ),
        ],
        (s) {
          final hi = s['R_25'] * exp(s['β'] * (1 / 253.15 - 1 / 298.15));
          final g = s.plot(const Rect.fromLTWH(50, 40, 330, 200), -20, 125, 0, hi / 1e3, x: 't, °C', y: 'R, kΩ');
          double f(double t) => s['R_25'] * exp(s['β'] * (1 / (t + 273.15) - 1 / 298.15)) / 1e3;
          g.fn(f, C.blue, w: 2.4);
          g.dot(max(-20, s['t']), min(f(s['t']), hi / 1e3), C.yellow, guides: true, label: fq(s['R_T'], 'Ω', 3));
          g.dot(25, f(25), C.dim, size: 3);
          for (final q in s.q.particles > 0 ? List.generate(24, (i) => i) : <int>[]) {
            final a = (s['t'] + 60) / 185 * 5;
            s.circle(
              Offset(300 + (q % 6) * 13 + rnd(q) * a * sin(s.t * 9 + q), 70 + (q ~/ 6) * 13 + rnd(q + 50) * a * cos(s.t * 11 + q)),
              3,
              C.teal.withValues(alpha: .7),
              fill: true,
            );
          }
          s.caption(const Tx('Топлината освобождава повече носители на заряд', 'Heat releases more charge carriers').s);
        },
        title: const Tx('Характеристика R(t)', 'R(t) characteristic'),
      ),
    ],
  ),
  Entry(
    'cp.ptc',
    Cat.passive,
    Level.school,
    const Tx('PTC термистор', 'PTC thermistor'),
    const Tx(
      'Съпротивлението му расте с температурата. Тук е моделиран силициев тип за измерване.',
      'Its resistance rises with temperature. A silicon measuring type is modelled here.',
    ),
    part: 'ptc',
    formula: r'R = R_{25} (1 + a Δt + b Δt^2)',
    tags: 'термистор silistor KTY',
    src: ['fraden', 'aoe'],
    cond: const Tx('Квадратично приближение за силициев датчик, −40…125 °C.', 'Quadratic approximation for a silicon sensor, −40…125 °C.'),
    limits: const Tx(
      'Керамичните превключващи PTC имат рязък скок, който не се моделира.',
      'Ceramic switching PTCs have a sharp jump that is not modelled.',
    ),
    uses: const Tx('Измерване на температура, защита на двигатели.', 'Temperature measurement, motor protection.'),
    demos: [
      dc(
        'PTC в делител',
        'PTC in a divider',
        () => senseDivider(r('R1', 1000), const El('PTC1', 'ptc', {'R': 1000, 'T': 80})),
        knobs: const ['PTC1.T', 'R1.R', 'U.U'],
        steps: (c) {
          final v = {'Δt': z0(c.p('PTC1', 'T') - 25), 'R_o': c.p('PTC1', 'R'), 'R_T': ptcResistance(c.sim.sch.part('PTC1').p)};
          return [
            c.st('Съпротивление на термистора', 'Thermistor resistance', r'R_T = R_o (1 + 0.00788 Δt + 0.00001937 Δt^2)', 'Ω', v),
            c.st('Напрежение върху термистора', 'Thermistor voltage', r'U_{V1} = U \frac{R_T}{R_1 + R_T}', 'V', v, null, null, 2e-3),
          ];
        },
      ),
    ],
  ),
  Entry(
    'cp.ldr',
    Cat.passive,
    Level.school,
    const Tx('Фоторезистор', 'Photoresistor (LDR)'),
    const Tx(
      'Светлината освобождава носители на заряд и съпротивлението намалява от мегаоми до стотици оми.',
      'Light releases charge carriers and the resistance drops from megohms to hundreds of ohms.',
    ),
    part: 'ldr',
    formula: r'R = R_{10} (\frac{E}{10})^{-γ}',
    tags: 'светлина осветеност light sensor',
    src: ['aoe', 'fraden'],
    cond: const Tx('Степенна зависимост между около 1 и 1000 lx.', 'Power law between about 1 and 1000 lx.'),
    limits: const Tx('Инерционността (десетки ms) не се моделира.', 'The slow response (tens of ms) is not modelled.'),
    uses: const Tx('Автоматично осветление, фотоапарати.', 'Automatic lighting, cameras.'),
    demos: [
      dc(
        'Автоматична нощна лампа',
        'Automatic night light',
        () => stage(
          up: r('R1', 100000),
          low: const El('LDR1', 'ldr', {'E': 1, 'R': 15000, 'γ': .7}),
          load: [r('R2', 330), const El('LED1', 'led', {})],
        ),
        knobs: const ['LDR1.E', 'R1.R', 'U.U'],
        steps: (c) => [
          c.st(
            'Съпротивление на фоторезистора',
            'LDR resistance',
            r'R_f = R_o (\frac{E}{10})^{-γ}',
            'Ω',
            {'E': c.p('LDR1', 'E'), 'γ': c.p('LDR1', 'γ'), 'R_o': c.p('LDR1', 'R'), 'R_f': ldrResistance(c.sim.sch.part('LDR1').p)},
            'На тъмно съпротивлението е голямо и базата на транзистора получава ток.',
            'In the dark the resistance is high and the transistor base receives current.',
          ),
        ],
      ),
      dc(
        'Измерване на осветеност',
        'Light measurement',
        () => senseDivider(r('R1', 10000), const El('LDR1', 'ldr', {'E': 100})),
        knobs: const ['LDR1.E', 'R1.R', 'U.U'],
      ),
    ],
  ),
  Entry(
    'cp.varistor',
    Cat.passive,
    Level.university,
    const Tx('Варистор', 'Varistor'),
    const Tx(
      'При нормално напрежение почти не провежда. При пренапрежение съпротивлението му рязко пада и отвежда импулса.',
      'It hardly conducts at normal voltage. On a surge its resistance collapses and diverts the pulse.',
    ),
    part: 'varistor',
    formula: r'I = 1 \t{mA} \t{sgn}(U) |\frac{U}{U_1}|^α',
    tags: 'MOV пренапрежение защита surge protection',
    src: ['sadiku', 'aoe'],
    cond: const Tx('Степенен модел около работната област.', 'Power-law model around the working region.'),
    limits: const Tx('Стареенето и допустимата енергия не се моделират.', 'Ageing and energy rating are not modelled.'),
    uses: const Tx('Защита от мълнии и комутационни импулси.', 'Protection against lightning and switching surges.'),
    demos: [
      dc(
        'Ограничаване на напрежението',
        'Voltage clamping',
        () => loop(
          Ser([
            r('R1', 10),
            Par([
              const El('RV1', 'varistor', {'U1': 22, 'α': 30}),
              r('R2', 1000),
            ]),
          ]),
          p: const {'U': 40},
        ),
        knobs: const ['U.U', 'RV1.U1', 'R1.R'],
      ),
      tran(
        'Импулс на пренапрежение',
        'Surge pulse',
        () => loop(
          Ser([
            r('R1', 10),
            Par([
              const El('RV1', 'varistor', {'U1': 22, 'α': 30}),
              r('R2', 1000),
            ]),
          ]),
          type: 'pulse',
          p: const {'U': 60, 'f': 100, 'D': .3},
        ),
        (q) => 3 / q('U', 'f'),
        (c) {
          final (_, hi) = c.range((t) => c.at('RV1', t).u, 0, c.end);
          return [
            say('Входен импулс', 'Input pulse', null, 'Импулсът е ${fq(c.p('U', 'U'), 'V', 3)}.', 'The pulse is ${fq(c.p('U', 'U'), 'V', 3)}.'),
            say(
              'Напрежение върху товара',
              'Load voltage',
              null,
              'Варисторът го ограничава до ${fq(hi, 'V', 3)}. Останалото напрежение пада върху R1.',
              'The varistor clamps it to ${fq(hi, 'V', 3)}. The rest drops across R1.',
            ),
          ];
        },
        knobs: const ['U.U', 'RV1.U1', 'RV1.α', 'R1.R'],
        probes: const [Probe.u('U'), Probe.u('RV1')],
      ),
    ],
  ),
  Entry(
    'cp.ceramic',
    Cat.passive,
    Level.school,
    const Tx('Керамичен кондензатор', 'Ceramic capacitor'),
    const Tx(
      'Малък неполярен кондензатор за високи честоти. Пропуска бързите промени и спира постоянното напрежение.',
      'A small non-polar capacitor for high frequencies. It passes fast changes and blocks DC.',
    ),
    part: 'ceramic',
    formula: r'i = C \frac{du}{dt}',
    tags: 'капацитет диференцираща верига coupling decoupling differentiator',
    src: ['aoe:1', 'up2'],
    cond: const Tx('Идеален капацитет без паразитни елементи.', 'Ideal capacitance without parasitics.'),
    limits: const Tx(
      'Зависимостта на C от напрежението при някои керамики не се отчита.',
      'The voltage dependence of C in some ceramics is ignored.',
    ),
    uses: const Tx('Филтриране на захранване, разделяне на сигнали.', 'Supply decoupling, signal coupling.'),
    demos: [
      tran(
        'Диференцираща верига',
        'Differentiator circuit',
        () => loop(
          Ser([
            const El('C1', 'capacitor', {'C': 10e-9}),
            r('R1', 10000),
          ]),
          type: 'pulse',
          p: const {'U': 5, 'f': 1000, 'D': .5},
        ),
        (q) => 3 / q('U', 'f'),
        (c) => [
          c.st(
            'Времеконстанта',
            'Time constant',
            r'τ = R_1 C_1',
            's',
            {'τ': c.p('R1', 'R') * c.p('C1', 'C')},
            'Само промените достигат до R1; постоянното ниво е спряно.',
            'Only changes reach R1; the constant level is blocked.',
          ),
          say('Ток през кондензатора', 'Capacitor current', r'i = C \frac{du}{dt}'),
        ],
        knobs: const ['C1.C', 'R1.R', 'U.f'],
        probes: const [Probe.u('U'), Probe.u('R1')],
        n: 4000,
      ),
      acs(
        'Променлив ток през кондензатор',
        'AC through a capacitor',
        () => loop(
          Ser([
            const El('C1', 'capacitor', {'C': 100e-9}),
            r('R1', 1000),
          ]),
          type: 'vac',
          p: const {'U': 1, 'f': 1000},
        ),
        (c) {
          final w = 2 * pi * c.p('U', 'f'), v = {'f': c.p('U', 'f'), 'X_C': 1 / (w * c.p('C1', 'C')), 'I': c.ac!.irms('R1')};
          return [
            c.st('Капацитивно съпротивление', 'Capacitive reactance', r'X_C = \frac{1}{2π f C_1}', 'Ω', v),
            c.st('Ефективен ток', 'RMS current', r'I = \frac{U}{\sqrt{R_1^2 + X_C^2}}', 'A', v, null, null, 1e-3),
          ];
        },
        knobs: const ['U.f', 'C1.C', 'R1.R'],
        probes: const [Probe.u('U'), Probe.u('R1')],
      ),
      _impedance('ceramic'),
    ],
  ),
  Entry(
    'cp.electrolytic',
    Cat.passive,
    Level.school,
    const Tx('Електролитен кондензатор', 'Electrolytic capacitor'),
    const Tx(
      'Полярен кондензатор с голям капацитет. Натрупва енергия и изглажда пулсациите в захранванията.',
      'A polar capacitor with large capacitance. It stores energy and smooths ripple in power supplies.',
    ),
    part: 'elcap',
    formula: r'W = \frac{C U^2}{2}',
    tags: 'полярност изглаждане филтър smoothing polarity ripple',
    src: ['aoe:1', 'aoe:9'],
    cond: const Tx('Правилна полярност и напрежение под допустимото.', 'Correct polarity and voltage below the rating.'),
    limits: const Tx(
      'ESR и утечката не се моделират; обратното включване само се отбелязва.',
      'ESR and leakage are not modelled; reverse connection is only flagged.',
    ),
    uses: const Tx('Токоизправители, усилватели.', 'Rectifiers, amplifiers.'),
    demos: [
      tran(
        'Изглаждане след диод',
        'Smoothing after a diode',
        () => loop(
          Ser([
            const El('D1', 'diode', {}),
            Par([
              const El('C1', 'elcap', {'C': 470e-6}),
              r('R1', 220),
            ]),
          ]),
          type: 'vac',
          p: const {'U': 9, 'f': 50},
        ),
        (q) => 6 / q('U', 'f'),
        (c) {
          final e = c.end, T = 1 / c.p('U', 'f');
          final (lo, hi) = c.range((t) => c.at('C1', t).u, e - 2 * T, e);
          return [
            c.st('Амплитуда на входа', 'Input amplitude', r'U_m = \sqrt{2} U', 'V', {'U_m': c.p('U', 'U') * sqrt(2)}),
            say(
              'Върхово напрежение върху C1',
              'Peak voltage across C1',
              null,
              '${fq(hi, 'V', 3)} – по-малко от Uₘ заради диода.',
              '${fq(hi, 'V', 3)} – below Uₘ because of the diode.',
            ),
            say(
              'Пулсации',
              'Ripple',
              r'ΔU ≈ \frac{I}{f C}',
              'Измерени: ${fq(hi - lo, 'V', 3)}. По-голям кондензатор – по-малки пулсации.',
              'Measured: ${fq(hi - lo, 'V', 3)}. A larger capacitor gives less ripple.',
            ),
          ];
        },
        knobs: const ['C1.C', 'R1.R', 'U.U'],
        probes: const [Probe.u('U'), Probe.u('C1')],
        n: 3000,
      ),
      dc(
        'Зареден кондензатор при постоянно напрежение',
        'Charged capacitor with DC',
        () => loop(
          Ser([
            r('R1', 1000),
            const El('C1', 'elcap', {'C': 470e-6}),
          ]),
          p: const {'U': 9},
        ),
        knobs: const ['U.U', 'C1.C', 'C1.Umax'],
      ),
    ],
  ),
  Entry(
    'cp.varcap',
    Cat.passive,
    Level.university,
    const Tx('Променлив кондензатор', 'Variable capacitor'),
    const Tx(
      'Завъртането на плочите променя припокритата площ и капацитета. Така се настройва трептящ кръг.',
      'Rotating the plates changes the overlap area and the capacitance. This tunes a resonant circuit.',
    ),
    part: 'varcap',
    formula: r'C = ε_0 \frac{S}{d}',
    tags: 'настройка радио trimmer tuning',
    src: ['up2', 'aoe:1'],
    cond: const Tx('Плоски плочи във въздух, без крайни ефекти.', 'Parallel plates in air, no edge effects.'),
    uses: const Tx('Радиоприемници, антенни съгласуватели.', 'Radio receivers, antenna tuners.'),
    demos: [
      SceneDemo(
        [
          p('φ', 'ъгъл на завъртане', 'rotation angle', '°', 100, 5, 180),
          p('r', 'радиус на плочите', 'plate radius', 'mm', 20, 10, 40, scale: 1e-3),
          p('d', 'разстояние', 'gap', 'mm', .4, .2, 1, scale: 1e-3),
          p('N', 'брой междини', 'number of gaps', '', 18, 2, 40, integer: true),
          p('L', 'индуктивност на кръга', 'circuit inductance', 'µH', 200, 10, 1000, scale: 1e-6, log: true),
        ],
        [
          o('S', 'припокрита площ', 'overlap area', 'm²', (v) => pi * sq(v['r']) * v['φ'] / 360),
          o('C', 'капацитет', 'capacitance', 'F', (v) => v['N'] * K.eps0 * v['S'] / v['d']),
          o('f_0', 'резонансна честота', 'resonant frequency', 'Hz', (v) => 1 / (2 * pi * sqrt(v['L'] * v['C']))),
        ],
        (v) => [
          st('Припокрита площ', 'Overlap area', r'S = π r^2 \frac{φ}{360}'),
          st('Капацитет', 'Capacitance', r'C = \frac{N ε_0 S}{d}'),
          st('Честота на настройката', 'Tuned frequency', r'f_0 = \frac{1}{2π\sqrt{L C}}'),
        ],
        (s) {
          const o = Offset(120, 140);
          final a = s['φ'] * pi / 180, r = 40 + s['r'] * 1000 * .9;
          void half(double from, Color c, double al) {
            final q = Path()
              ..moveTo(o.dx, o.dy)
              ..arcTo(Rect.fromCircle(center: o, radius: r), from, pi, false)
              ..close();
            s.path(q, c.withValues(alpha: al), fill: true);
            s.path(q, c, w: 1.5);
          }

          half(0, C.blue, .35);
          half(pi + a, C.orange, .35);
          s.circle(o, 5, C.text, fill: true);
          s.mid(const Tx('неподвижни', 'fixed').s, const Offset(120, 240), c: C.blue, size: 11);
          s.mid(const Tx('подвижни', 'moving').s, const Offset(120, 40), c: C.orange, size: 11);
          final g = s.plot(
            const Rect.fromLTWH(235, 70, 145, 130),
            0,
            180,
            0,
            s['N'] * K.eps0 * pi * sq(s['r']) / 2 / s['d'] * 1.1e12,
            x: 'φ, °',
            y: 'C, pF',
          );
          g.fn((q) => s['N'] * K.eps0 * pi * sq(s['r']) * q / 360 / s['d'] * 1e12, C.teal);
          g.dot(s['φ'], s['C'] * 1e12, C.yellow, guides: true, label: fq(s['C'], 'F', 3));
          s.mid('f_0 = ${fq(s['f_0'], 'Hz', 4)}', const Offset(308, 245), c: C.yellow, bold: true, size: 15);
          final w = [for (var i = 0; i <= 140; i++) Offset(238.0 + i, 40 + 13 * sin(i * .12 * min(9.0, sqrt(s['f_0'] / 1e6) * 2) - s.t * 5))];
          s.poly(w, C.yellow, w: 1.6);
        },
        title: const Tx('Плочи и настройка', 'Plates and tuning'),
      ),
      acs(
        'Настройване на последователен кръг',
        'Tuning a series circuit',
        () => loop(
          Ser([
            r('R1', 10),
            const El('L1', 'inductor', {'L': 200e-6, 'r': 1e-6}),
            const El('C1', 'capacitor', {'C': 126.7e-12}),
          ]),
          type: 'vac',
          p: const {'U': .01, 'f': 1e6},
        ),
        (c) {
          final w = 2 * pi * c.p('U', 'f'),
              l = c.p('L1', 'L'),
              cc = c.p('C1', 'C'),
              xl = w * l,
              xc = 1 / (w * cc),
              v = {'f': c.p('U', 'f'), 'f_0': 1 / (2 * pi * sqrt(l * cc)), 'X_L': xl, 'X_C': xc, 'I': c.ac!.irms('R1')};
          return [
            c.st('Резонансна честота', 'Resonant frequency', r'f_0 = \frac{1}{2π\sqrt{L_1 C_1}}', 'Hz', v),
            c.st('Индуктивно съпротивление', 'Inductive reactance', r'X_L = 2π f L_1', 'Ω', v),
            c.st('Капацитивно съпротивление', 'Capacitive reactance', r'X_C = \frac{1}{2π f C_1}', 'Ω', v),
            c.st(
              'Ток',
              'Current',
              r'I = \frac{U}{\sqrt{R_1^2 + (X_L - X_C)^2}}',
              'A',
              v,
              'Токът е най-голям, когато f₀ съвпадне с честотата на сигнала.',
              'The current is greatest when f₀ matches the signal frequency.',
              1e-3,
            ),
          ];
        },
        knobs: const ['C1.C', 'R1.R', 'L1.L'],
        probes: const [Probe.u('C1'), Probe.u('L1')],
      ),
      _impedance('varcap'),
    ],
  ),
  Entry(
    'cp.supercap',
    Cat.passive,
    Level.school,
    const Tx('Суперкондензатор', 'Supercapacitor'),
    const Tx(
      'Капацитет от фаради, но ниско допустимо напрежение. Отдава енергия бързо и издържа много цикли.',
      'Capacitance of farads but a low rated voltage. It delivers energy quickly and survives many cycles.',
    ),
    part: 'supercap',
    formula: r'W = \frac{C U^2}{2}',
    tags: 'йонистор EDLC енергия backup',
    src: ['aoe', 'up2'],
    cond: const Tx(
      'Първа схема с идеален капацитет, втора с утечка и ESR, напрежение до около 2,7 V на клетка.',
      'Ideal first example, leakage and ESR in the second, up to about 2.7 V per cell.',
    ),
    limits: const Tx(
      'В първата схема вътрешното съпротивление е представено с отделен резистор.',
      'In the first circuit internal resistance is shown as a separate resistor.',
    ),
    uses: const Tx('Резервно захранване, рекуперация.', 'Backup supply, energy recovery.'),
    demos: [
      tran(
        'Захранване на лампа',
        'Powering a lamp',
        () => loop(
          Ser([
            r('R1', .05),
            const El('HL1', 'lamp', {'Un': 2.5, 'Pn': .75, 'τ': .05}),
          ]),
          src: 'C1',
          type: 'capacitor',
          p: const {'C': 10, 'U0': 2.7},
        ),
        (q) => 12 * q('C1', 'C'),
        (c) {
          final v = {'W': c.p('C1', 'C') * sq(c.p('C1', 'U0')) / 2, 'U_0': c.p('C1', 'U0'), 'u': c.at('C1', c.end).u};
          return [
            c.st('Начална енергия', 'Initial energy', r'W = \frac{C_1 U_0^2}{2}', 'J', v),
            say(
              'Напрежение в края',
              'Final voltage',
              null,
              'След ${fq(c.end, 's', 3)} остават ${fq(v['u']!, 'V', 3)}. Светлината отслабва постепенно.',
              'After ${fq(c.end, 's', 3)}, ${fq(v['u']!, 'V', 3)} remain. The light fades gradually.',
            ),
          ];
        },
        knobs: const ['C1.C', 'C1.U0', 'HL1.Pn'],
        probes: const [Probe.u('C1'), Probe.i('HL1')],
      ),
      tran(
        'Зареждане с ESR и утечка',
        'Charging with ESR and leakage',
        () => loop(Ser([r('R1', 10), const El('C1', 'supercap')]), p: const {'U': 2.5}),
        (q) => 5 * q('C1', 'C') / (1 / q('C1', 'Rp') + 1 / (q('R1', 'R') + q('C1', 'r'))),
        (c) {
          final a = c.p('R1', 'R') + c.p('C1', 'r'), b = c.p('C1', 'Rp'), cap = c.p('C1', 'C');
          final u = c.at('C1', c.run!.last.t).x[1];
          final v = {'R': a, 'R_p': b, 'C': cap, 'U_c': u, 'τ': cap * a * b / (a + b), 'W': cap * u * u / 2};
          return [
            c.st(
              'Времеконстанта с утечка',
              'Time constant including leakage',
              r'τ = C \frac{R R_p}{R+R_p}',
              's',
              v,
              'R включва ESR.',
              'R includes ESR.',
            ),
            c.st('Крайна запасена енергия', 'Final stored energy', r'W = \frac{C U_c^2}{2}', 'J', v),
          ];
        },
        knobs: const ['C1.C', 'C1.Rp', 'C1.r', 'C1.U0'],
        probes: const [Probe.u('C1'), Probe.i('C1')],
      ),
    ],
  ),
  Entry(
    'cp.inductor',
    Cat.passive,
    Level.school,
    const Tx('Бобина', 'Inductor'),
    const Tx(
      'Натрупва енергия в магнитно поле. Противодейства на промяната на тока и при прекъсване създава високо напрежение.',
      'Stores energy in a magnetic field. It opposes changes of current and produces a high voltage when interrupted.',
    ),
    part: 'inductor',
    formula: r'u = L \frac{di}{dt}',
    tags: 'индуктивност индуктор самоиндукция coil flyback',
    src: ['up2:14', 'aoe:1'],
    cond: const Tx('Постоянна индуктивност (без насищане).', 'Constant inductance (no saturation).'),
    uses: const Tx('Филтри, преобразуватели, релета.', 'Filters, converters, relays.'),
    demos: [
      tran(
        'Включване и изключване с обратен диод',
        'Switching with a flyback diode',
        () => loop(
          Ser([
            const El('S1', 'tswitch', {'on': 1, 't0': .06}),
            Par([
              const El('D1', 'diode', {}, true),
              Ser([
                r('R1', 10),
                const El('L1', 'inductor', {'L': .1, 'r': .01}),
              ]),
            ]),
          ]),
          p: const {'U': 10},
        ),
        (q) => .12,
        (c) {
          final v = {
            'τ': c.p('L1', 'L') / (c.p('R1', 'R') + c.p('L1', 'r')),
            'W': c.p('L1', 'L') * sq(c.at('L1', .0598).cur) / 2,
            'I': c.at('L1', .0598).cur,
          };
          return [
            c.st('Времеконстанта', 'Time constant', r'τ = \frac{L_1}{R_1 + r}', 's', {...v, 'r': c.p('L1', 'r')}),
            c.st(
              'Енергия преди изключването',
              'Energy before switching off',
              r'W = \frac{L_1 I^2}{2}',
              'J',
              v,
              'След отварянето на ключа токът продължава през диода и енергията се превръща в топлина.',
              'After the switch opens the current continues through the diode and the energy turns into heat.',
            ),
          ];
        },
        knobs: const ['L1.L', 'R1.R', 'U.U'],
        probes: const [Probe.i('L1'), Probe.i('D1')],
      ),
      acs(
        'Бобина при променлив ток',
        'Inductor with AC',
        () => loop(
          Ser([
            r('R1', 100),
            const El('L1', 'inductor', {'L': .1, 'r': .001}),
          ]),
          type: 'vac',
          p: const {'U': 12, 'f': 200},
        ),
        (c) {
          final v = {'f': c.p('U', 'f'), 'X_L': 2 * pi * c.p('U', 'f') * c.p('L1', 'L'), 'I': c.ac!.irms('R1'), 'U_L': c.ac!.urms('L1')};
          return [
            c.st('Индуктивно съпротивление', 'Inductive reactance', r'X_L = 2π f L_1', 'Ω', v),
            c.st('Ток', 'Current', r'I = \frac{U}{\sqrt{R_1^2 + X_L^2}}', 'A', v, null, null, 1e-3),
            c.st('Напрежение върху бобината', 'Inductor voltage', r'U_L = I X_L', 'V', v, 'Токът изостава.', 'The current lags.', 1e-2),
          ];
        },
        knobs: const ['U.f', 'L1.L', 'R1.R'],
        probes: const [Probe.u('L1'), Probe.u('R1')],
      ),
    ],
  ),
  Entry(
    'cp.choke',
    Cat.passive,
    Level.university,
    const Tx('Дросел', 'Choke'),
    const Tx(
      'Бобина за изглаждане: пропуска постоянния ток, но потиска пулсациите и смущенията.',
      'A smoothing inductor: it passes DC but suppresses ripple and interference.',
    ),
    part: 'choke',
    formula: r'ΔI = \frac{U D (1 - D)}{L f}',
    tags: 'филтър пулсации ripple filter',
    src: ['mohan', 'aoe'],
    cond: const Tx('τ = L/R е много по-голяма от периода.', 'τ = L/R is much longer than the period.'),
    limits: const Tx('Насищането на сърцевината не се моделира.', 'Core saturation is not modelled.'),
    uses: const Tx('Импулсни захранвания, мрежови филтри.', 'Switching supplies, mains filters.'),
    demos: [
      tran(
        'Изглаждане на импулсно напрежение',
        'Smoothing a pulsed voltage',
        () => loop(
          Ser([
            const El('L1', 'inductor', {'L': .05, 'r': .01}),
            r('R1', 10),
          ]),
          type: 'pulse',
          p: const {'U': 12, 'f': 1000, 'D': .5},
        ),
        (q) => max(6 * q('L1', 'L') / q('R1', 'R'), 8 / q('U', 'f')),
        (c) {
          final T = 1 / c.p('U', 'f'), e = c.end, im = c.mean((t) => c.at('R1', t).cur, e - 4 * T, e);
          final (lo, hi) = c.range((t) => c.at('R1', t).cur, e - 2 * T, e);
          final v = {'D': c.p('U', 'D'), 'I_sr': c.p('U', 'U') * c.p('U', 'D') / c.p('R1', 'R'), 'f': c.p('U', 'f')};
          return [
            c.st('Среден ток в установен режим', 'Average steady-state current', r'I_{sr} = \frac{U D}{R_1}', 'A', v),
            say(
              'Пулсации на тока',
              'Current ripple',
              r'ΔI ≈ \frac{U D (1 - D)}{L f}',
              'Измерени: ${fq(hi - lo, 'A', 3)} при среден ток ${fq(im, 'A', 3)}.',
              'Measured: ${fq(hi - lo, 'A', 3)} at an average of ${fq(im, 'A', 3)}.',
            ),
          ];
        },
        knobs: const ['L1.L', 'U.D', 'R1.R'],
        probes: const [Probe.u('U'), Probe.u('R1')],
        n: 6000,
      ),
      _impedance('choke'),
    ],
  ),
  Entry(
    'cp.transformer',
    Cat.passive,
    Level.school,
    const Tx('Трансформатор', 'Transformer'),
    const Tx(
      'Две намотки с общ магнитен поток. Напрежението се променя според броя на навивките, а веригите остават разделени.',
      'Two windings sharing one magnetic flux. The voltage changes with the turns ratio while the circuits stay isolated.',
    ),
    part: 'transformer',
    formula: r'\frac{U_1}{U_2} = \frac{N_1}{N_2}',
    tags: 'намотки преобразуване turns ratio isolation',
    src: ['up2:15', 'sadiku'],
    cond: const Tx('Линейна сърцевина, синусоидален режим.', 'Linear core, sinusoidal operation.'),
    limits: const Tx('Насищането, хистерезисът и вихровите токове не се моделират.', 'Saturation, hysteresis and eddy currents are not modelled.'),
    uses: const Tx('Електропренос, захранвания, галванично разделяне.', 'Power transmission, supplies, isolation.'),
    demos: [
      acs(
        'Понижаващ трансформатор',
        'Step-down transformer',
        () => xfmr(const {'N1': 460, 'N2': 48, 'L1': 5, 'k': .9999, 'r1': 2, 'r2': .05}, const El('R1', 'resistor', {'R': 24, 'Rθ': 2})),
        _xf,
        knobs: const ['TR1.N1', 'TR1.N2', 'R1.R', 'U.U'],
        probes: const [
          Probe.u('R1'),
          Probe.i('R1', scale: 10, label: 'i(R1)·10'),
        ],
      ),
      acs(
        'Повишаващ трансформатор',
        'Step-up transformer',
        () => xfmr(const {'N1': 100, 'N2': 400, 'L1': 2, 'k': .9999, 'r1': .1, 'r2': 1}, const El('R1', 'resistor', {'R': 1000}), u: 12),
        _xf,
        knobs: const ['TR1.N1', 'TR1.N2', 'R1.R', 'U.U'],
        probes: const [Probe.u('U'), Probe.u('R1')],
      ),
      SceneDemo(
        [
          p('U_1', 'първично напрежение', 'primary voltage', 'V', 230, 12, 400),
          p('N_1', 'първични навивки', 'primary turns', '', 460, 50, 1000, integer: true),
          p('N_2', 'вторични навивки', 'secondary turns', '', 48, 5, 1000, integer: true),
          p('R', 'товар', 'load', 'Ω', 24, 1, 1000, log: true),
          p('f', 'честота', 'frequency', 'Hz', 50, 10, 400),
          p('S', 'сечение на сърцевината', 'core area', 'cm²', 16, 1, 100, scale: 1e-4),
        ],
        [
          o('n', 'преводно отношение', 'turns ratio', '', (v) => v['N_1'] / v['N_2']),
          o('U_2', 'вторично напрежение', 'secondary voltage', 'V', (v) => v['U_1'] / v['n']),
          o('I_2', 'вторичен ток', 'secondary current', 'A', (v) => v['U_2'] / v['R']),
          o('I_1', 'първичен ток', 'primary current', 'A', (v) => v['I_2'] / v['n']),
          o('P', 'мощност', 'power', 'W', (v) => v['U_2'] * v['I_2']),
          o('B_m', 'максимална индукция', 'peak flux density', 'T', (v) => v['U_1'] * sqrt(2) / (2 * pi * v['f'] * v['N_1'] * v['S'])),
        ],
        (v) => [
          st('Преводно отношение', 'Turns ratio', r'n = \frac{N_1}{N_2}'),
          st('Вторично напрежение', 'Secondary voltage', r'U_2 = \frac{U_1}{n}'),
          st('Вторичен ток', 'Secondary current', r'I_2 = \frac{U_2}{R}'),
          st('Първичен ток', 'Primary current', r'I_1 = \frac{I_2}{n}', 'Мощността се запазва: U₁I₁ = U₂I₂.', 'Power is conserved: U₁I₁ = U₂I₂.'),
          st('Мощност', 'Power', r'P = U_2 I_2'),
          st(
            'Индукция в сърцевината',
            'Core flux density',
            r'B_m = \frac{\sqrt{2} U_1}{2π f N_1 S}',
            v['B_m'] > 1.6
                ? 'Над 1,6 T стоманата се насища – реалният трансформатор би прегрял.'
                : 'Под границата на насищане (около 1,6 T) за трансформаторна стомана.',
            v['B_m'] > 1.6
                ? 'Above 1.6 T steel saturates – a real transformer would overheat.'
                : 'Below the saturation limit (about 1.6 T) of transformer steel.',
          ),
        ],
        (s) {
          const out = Rect.fromLTWH(110, 60, 180, 160), inn = Rect.fromLTWH(145, 95, 110, 90);
          s.rect(out, const Color(0xFF55657A), fill: true, round: 6);
          s.rect(inn, C.bg, fill: true, round: 3);
          final ph = sin(s.t * 2.2), b = ph.abs();
          s.rect(out.deflate(17), C.violet.withValues(alpha: .15 + .55 * b), w: 9, round: 8);
          // Стрелка на потока: посоката се сменя всеки полупериод.
          if (b > .12) s.arrow(Offset(200 - 28 * ph, 77), Offset(200 + 28 * ph, 77), C.violet, w: 2.5);
          int turns(double n) => (3 + 11 * log(n) / log(1000)).round();
          void coil(double x, int n, Color c, double flow) {
            for (var i = 0; i < n; i++) {
              final y = 100 + 80 * (i + .5) / n;
              s.line(Offset(x - 20, y - 2), Offset(x + 20, y + 2), c, 80 / n * .5);
            }
            for (var i = 0; i < 6; i++) {
              final u = (i / 6 + flow) % 1;
              s.glow(Offset(x - 20 + 40 * ((u * 3) % 1), 100 + 80 * u), 7, C.yellow, .8);
            }
          }

          final fl = .15 * cos(s.t * 2.2);
          coil(127, turns(s['N_1']), C.orange, fl);
          coil(273, turns(s['N_2']), C.teal, -fl);
          for (final (x, a, c, u, i, n) in [
            (60.0, 1.0, C.orange, s['U_1'], s['I_1'], s['N_1']),
            (340.0, -1.0, C.teal, s['U_2'], s['I_2'], s['N_2']),
          ]) {
            s.line(Offset(x, 102), Offset(x + 47 * a, 102), c, 2);
            s.line(Offset(x, 178), Offset(x + 47 * a, 178), c, 2);
            s.mid(fq(u, 'V', 3), Offset(x, 126), c: c, bold: true, size: 14);
            s.mid(fq(i, 'A', 3), Offset(x, 150), c: c, size: 13);
            s.mid('${n.round()} ${tr('нав.', 'turns')}', Offset(x, 200), c: C.dim, size: 11);
          }
          s.mid('B_m = ${fq(s['B_m'], 'T', 3)}', const Offset(200, 134), c: s['B_m'] > 1.6 ? C.red : C.violet, size: 13);
          if (s['B_m'] > 1.6) s.mid(tr('над насищането', 'above saturation'), const Offset(200, 154), c: C.red, size: 10.5);
          s.mid('P = ${fq(s['P'], 'W', 3)}', const Offset(200, 245), c: C.yellow, bold: true, size: 14);
          s.caption(
            const Tx('Идеален трансформатор: общият поток свързва двете намотки', 'Ideal transformer: the shared flux links both windings').s,
          );
        },
        title: const Tx('Поток и навивки', 'Flux and turns'),
      ),
    ],
  ),
  Entry(
    'cp.autotransformer',
    Cat.passive,
    Level.university,
    const Tx('Автотрансформатор', 'Autotransformer'),
    const Tx(
      'Една намотка с извод. Част от енергията преминава директно, затова е по-малък от обикновен трансформатор, но няма галванично разделяне.',
      'One winding with a tap. Part of the energy passes directly, so it is smaller than an ordinary transformer but gives no isolation.',
    ),
    part: 'autotransformer',
    formula: r'U_2 = U_1 \frac{N_2}{N_1}',
    tags: 'вариак латр variac tap',
    src: ['sadiku'],
    cond: const Tx('Линейна сърцевина, синусоидален режим.', 'Linear core, sinusoidal operation.'),
    limits: const Tx('Няма галванично разделяне от мрежата!', 'No isolation from the mains!'),
    uses: const Tx('Регулируеми лабораторни източници, пускане на двигатели.', 'Adjustable lab supplies, motor starting.'),
    demos: [
      acs(
        'Понижаване с извод',
        'Stepping down with a tap',
        () => Schematic()
          ..add('U', 'vac', 2, 7, rot: 1, p: {'U': 230, 'f': 50})
          ..add('TR1', 'autotransformer', 9, 7, rot: 1, p: {'N1': 460, 'N2': 240, 'L1': 10})
          ..add('R1', 'resistor', 16, 10, rot: 1, p: {'R': 60, 'Rθ': .4})
          ..wire('2,5 2,2 9,2 9,5')
          ..wire('11,7 16,7 16,8')
          ..wire('9,9 9,13')
          ..wire('2,9 2,13 9,13')
          ..wire('9,13 16,13 16,12'),
        (c) {
          final v = {'N_1': c.p('TR1', 'N1'), 'N_2': c.p('TR1', 'N2'), 'U_2': c.ac!.urms('R1'), 'I_2': c.ac!.irms('R1')};
          return [
            c.st('Идеално изходно напрежение', 'Ideal output voltage', r'U_i = U \frac{N_2}{N_1}', 'V', {
              ...v,
              'U_i': c.p('U', 'U') * v['N_2']! / v['N_1']!,
            }),
            say(
              'Напрежение върху товара',
              'Load voltage',
              null,
              '${fq(v['U_2']!, 'V', 4)} – по-малко заради съпротивлението на намотката.',
              '${fq(v['U_2']!, 'V', 4)} – lower because of the winding resistance.',
            ),
            c.st('Ток през товара', 'Load current', r'I_2 = \frac{U_2}{R_1}', 'A', v, null, null, 1e-4),
            say(
              'Ток в общата част',
              'Current in the common part',
              r'I_c = I_2 - I_1',
              'Общата част носи само разликата между двата тока.',
              'The common part carries only the difference of the two currents.',
            ),
          ];
        },
        knobs: const ['R1.R', 'U.U'],
        probes: const [Probe.u('U'), Probe.u('R1')],
      ),
    ],
  ),
  Entry(
    'cp.ferrite',
    Cat.passive,
    Level.university,
    const Tx('Феритен елемент', 'Ferrite bead'),
    const Tx(
      'При ниски честоти е почти проводник, а при високи се държи като резистор и превръща смущенията в топлина.',
      'At low frequencies it is almost a wire; at high frequencies it acts as a resistor and turns interference into heat.',
    ),
    part: 'ferrite',
    formula: r'Z = R_s + \frac{1}{\frac{1}{R_p} + \frac{1}{j ω L} + j ω C_p}',
    tags: 'феритна перла смущения EMI bead noise',
    src: ['aoe', 'pozar'],
    cond: const Tx('Заместваща схема: паралелни L, Rₚ и паразитен Cₚ.', 'Equivalent circuit: parallel L, Rₚ and stray Cₚ.'),
    limits: const Tx('Насищането от постоянен ток не се отчита.', 'Saturation by DC current is ignored.'),
    uses: const Tx('Филтри на захранване, кабели.', 'Supply filters, cables.'),
    demos: [
      SceneDemo(
        [
          p('f', 'честота', 'frequency', 'MHz', 100, .1, 1000, scale: 1e6, log: true),
          p('L', 'индуктивност', 'inductance', 'µH', 1.6, .1, 10, scale: 1e-6, log: true),
          p('R_p', 'съпротивление при пика', 'peak resistance', 'Ω', 600, 50, 2000),
          p('C_p', 'паразитен капацитет', 'stray capacitance', 'pF', .6, .1, 5, scale: 1e-12),
          p('R_L', 'товар', 'load', 'Ω', 50, 5, 500),
        ],
        [
          o('X_L', 'индуктивно съпротивление', 'inductive reactance', 'Ω', (v) => 2 * pi * v['f'] * v['L']),
          o('X_C', 'капацитивно съпротивление', 'capacitive reactance', 'Ω', (v) => 1 / (2 * pi * v['f'] * v['C_p'])),
          o('Z', 'импеданс', 'impedance', 'Ω', (v) => _bead(v, v['f']).$1),
          o('R', 'активна част', 'resistive part', 'Ω', (v) => _bead(v, v['f']).$2),
          o('X', 'реактивна част', 'reactive part', 'Ω', (v) => _bead(v, v['f']).$3),
          o('A', 'предаване към товара', 'transmission to the load', '', (v) => v['R_L'] / sqrt(sq(v['R_L'] + v['R']) + sq(v['X']))),
        ],
        (v) => [
          st('Индуктивно съпротивление', 'Inductive reactance', r'X_L = 2π f L'),
          st('Капацитивно съпротивление', 'Capacitive reactance', r'X_C = \frac{1}{2π f C_p}'),
          st('Импеданс', 'Impedance', r'Z = \frac{1}{\sqrt{\frac{1}{R_p^2} + (\frac{1}{X_L} - \frac{1}{X_C})^2}}'),
          st('Активна част', 'Resistive part', r'R = \frac{Z^2}{R_p}', 'Тя превръща смущението в топлина.', 'It turns the interference into heat.'),
          st('Предаване към товара', 'Transmission to the load', r'A = \frac{R_L}{\sqrt{(R_L + R)^2 + X^2}}'),
        ],
        (s) {
          final g = s.plot(const Rect.fromLTWH(48, 35, 332, 130), -1, 3, 0, s['R_p'] * 1.1, x: 'lg f, MHz', y: 'Z, Ω');
          double q(double x, int i) {
            final (z, r, xx) = _bead(s.v, pow(10.0, x) * 1e6);
            return i == 0
                ? z
                : i == 1
                ? r
                : xx.abs();
          }

          g.fn((x) => q(x, 0), C.yellow, w: 2.6);
          g.fn((x) => q(x, 1), C.orange, w: 1.6);
          g.fn((x) => q(x, 2), C.blue, w: 1.6);
          final x0 = log(s['f'] / 1e6) / ln10;
          g.dot(x0, s['Z'], C.yellow, guides: true, label: fq(s['Z'], 'Ω', 3));
          s.mid('Z', const Offset(360, 48), c: C.yellow, size: 12);
          s.mid('R', const Offset(360, 64), c: C.orange, size: 12);
          s.mid('|X|', const Offset(360, 80), c: C.blue, size: 12);
          // Сигнал с шум преди и след елемента.
          double sig(double x, double a) => 20 * sin(x * .06) + a * 9 * sin(x * .9 + s.t * 12);
          s.poly([for (var x = 20.0; x <= 165; x += 1) Offset(x, 225 - sig(x, 1))], C.red, w: 1.4);
          s.poly([for (var x = 235.0; x <= 380; x += 1) Offset(x, 225 - sig(x - 215, s['A']))], C.teal, w: 1.8);
          s.rect(const Rect.fromLTWH(178, 210, 44, 30), const Color(0xFF4A5568), fill: true, round: 6);
          s.line(const Offset(166, 225), const Offset(234, 225), C.text, 2);
          s.mid(tr('преди', 'before'), const Offset(92, 262), c: C.dim, size: 11);
          s.mid(tr('след', 'after'), const Offset(308, 262), c: C.dim, size: 11);
          s.caption('${tr('Остава', 'Remaining')} ${fmt(s['A'] * 100, 3)} % ${tr('от смущението', 'of the interference')}');
        },
      ),
      _impedance('ferrite'),
    ],
  ),
];

/// Пълен импеданс, активна и реактивна част на феритен елемент.
(double, double, double) _bead(Vals v, double f) {
  final g = 1 / v['R_p'], b = 2 * pi * f * v['C_p'] - 1 / (2 * pi * f * v['L']), m = g * g + b * b;
  return (1 / sqrt(m), g / m, -b / m);
}

List<CalcStep> _xf(CircuitCtx c) {
  final v = {
    'N_1': c.p('TR1', 'N1'),
    'N_2': c.p('TR1', 'N2'),
    'n': c.p('TR1', 'N1') / c.p('TR1', 'N2'),
    'U_2': c.ac!.urms('R1'),
    'I_2': c.ac!.irms('R1'),
    'I_1': c.ac!.irms('U'),
    'P_2': c.ac!.power('R1'),
  };
  final id = c.p('U', 'U') / v['n']!;
  return [
    c.st('Преводно отношение', 'Turns ratio', r'n = \frac{N_1}{N_2}', '', v),
    c.st('Идеално вторично напрежение', 'Ideal secondary voltage', r'U_i = \frac{U}{n}', 'V', {...v, 'U_i': id}),
    say(
      'Напрежение върху товара',
      'Load voltage',
      null,
      '${fq(v['U_2']!, 'V', 4)} – разликата идва от съпротивленията и разсейването.',
      '${fq(v['U_2']!, 'V', 4)} – the difference comes from resistances and leakage.',
    ),
    c.st('Ток през товара', 'Load current', r'I_2 = \frac{U_2}{R_1}', 'A', v, null, null, 1e-4),
    c.st('Мощност в товара', 'Load power', r'P_2 = U_2 I_2', 'W', v),
    say(
      'Ток от мрежата',
      'Mains current',
      r'I_1 ≈ \frac{I_2}{n}',
      '${fq(v['I_1']!, 'A', 3)}, включително тока за намагнитване.',
      '${fq(v['I_1']!, 'A', 3)}, including the magnetising current.',
    ),
  ];
}

CircuitDemo _impedance(String type) => acs(
  'Измерване на импеданс с ESR',
  'Impedance with series resistance',
  () => loop(Ser([El('X1', type), r('R1', 50)]), type: 'vac', p: const {'U': 1, 'f': 10000}),
  (c) {
    final a = c.ac!, i = a.irms('X1'), u = a.urms('X1');
    return [
      if (i > 0)
        c.st(
          'Модул на импеданса',
          'Impedance magnitude',
          r'Z = \frac{U_x}{I_x}',
          'Ω',
          {'Z': u / i, 'U_x': u, 'I_x': i},
          'Синусоидален сигнал, ефективни стойности. Линейна заместваща схема без насищане.',
          'Sinusoidal RMS values. Linear equivalent without saturation.',
        ),
      if (i > 0) c.st('Дефазиране', 'Phase shift', r'φ = 180 θ / π', '°', {'φ': a.phase('X1') * 180 / pi, 'θ': a.phase('X1')}),
    ];
  },
  knobs: [
    'U.f',
    'X1.r',
    if (type == 'varcap') 'X1.k' else if (type == 'ceramic') ...['X1.C', 'X1.Ls'] else 'X1.L',
    if (type == 'ferrite') ...['X1.Rp', 'X1.C'],
  ],
  probes: const [Probe.u('X1'), Probe.i('X1')],
);
