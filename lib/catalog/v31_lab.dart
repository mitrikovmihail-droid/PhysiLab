import '../circuit_solver/bench_devices.dart';
import '../circuit_solver/engine.dart' show CircuitError, CircuitFault;
import 'compact.dart';
import 'kit.dart';

CalcStep _q(String bg, String en, String? f, double v, String u) => say(bg, en, f, v.isFinite ? fq(v, u, 3) : '–', v.isFinite ? fq(v, u, 3) : '–');

/// PhysiLab 3.1 · предложения 545–564: уреди и подробни модели.
final v31Lab = <Entry>[
  en(
    'mt.labsupply',
    Cat.meters,
    Level.school,
    'Лабораторно захранване|Laboratory power supply',
    'Държи зададеното напрежение, докато токът е под границата. После държи тока и напрежението само пада.|It holds the set voltage while the current is below the limit. Beyond that it holds the current and the voltage drops.',
    'Товарът определя режима: CV при R > U/I, CC при R < U/I.|The load decides the mode: CV for R > U/I, CC for R < U/I.',
    limits: 'Режимът се сменя мигновено; пулсациите, изходният кондензатор и регулиращият контур не се моделират.|The mode changes instantly; ripple, the output capacitor and the control loop are not modelled.',
    src: 'aoe:9',
    part: 'labSupply',
    formula: r'I = \frac{U}{R}',
    tags: 'CV CC ограничение на тока токоизправител захранващ блок bench',
    demos: [
      dc(
        'От CV към CC и CP',
        'From CV to CC and CP',
        () => net(
          '''
          PSU labSupply 4,9,1 v 0 ; U=12 I=1 P=30
          RL resistor 14,9,1 v 0 ; R=8 Rθ=1''',
          rails: const {'v': 4, '0': 14},
        ),
        knobs: const ['PSU.U', 'PSU.I', 'PSU.P', 'RL.R'],
        steps: (c) {
          final u = c.p('PSU', 'U'), i = c.p('PSU', 'I'), p = c.p('PSU', 'P'), r = c.p('RL', 'R');
          final v = [u, i * r, sqrt(p * r)].reduce(min);
          return [
            _q('Гранично съпротивление', 'Boundary resistance', r'R_0 = \frac{U}{I}', u / i, 'Ω'),
            cmp(
              'Напрежение върху товара',
              'Load voltage',
              u <= i * r && u * u <= p * r
                  ? r'U = U_0'
                  : i * r <= sqrt(p * r)
                  ? r'U = I R'
                  : r'U = \sqrt{P R}',
              'V',
              v,
              c.dcAt('RL').u,
              tol: .002,
            ),
          ];
        },
      ),
    ],
  ),
  en(
    'mt.eload',
    Cat.meters,
    Level.university,
    'Електронен товар|Electronic load',
    'Замества реален консуматор. Може да държи постоянен ток, съпротивление или мощност, за да се изпита източник.|It stands in for a real consumer. It can hold constant current, resistance or power in order to test a source.',
    'Напрежението е достатъчно, за да не е транзисторът напълно отпушен.|The voltage is high enough to keep the transistor out of full conduction.',
    limits: 'Близо до 0 V товарът се държи като малкото съпротивление Rmin и не може да поддържа зададената величина.|Near 0 V the load behaves as the small resistance Rmin and cannot hold the setting.',
    src: 'aoe:9',
    part: 'eLoad',
    formula: r'I = \frac{P}{U}',
    tags: 'CC CR CP изпитване на захранване батерия консуматор',
    demos: [
      dc(
        'Изпитване на източник',
        'Testing a source',
        () => net(
          '''
          U vdc 4,12,1 a 0 ; U=12
          Ri resistor 9,4 a v ; R=0.5 Rθ=1
          EL eLoad 15,12,1 v 0 ; mode=2 I=2 R=6 P=20''',
          rails: const {'0': 17},
        ),
        knobs: const ['EL.mode', 'EL.I', 'EL.R', 'EL.P'],
        steps: (c) {
          final e = c.p('U', 'U'), r = c.p('Ri', 'R'), m = c.p('EL', 'mode').round();
          final v = switch (m) {
            0 => e - c.p('EL', 'I') * r,
            1 => e * c.p('EL', 'R') / (c.p('EL', 'R') + r),
            _ => (e + sqrt(max(0, e * e - 4 * c.p('EL', 'P') * r))) / 2,
          };
          return [
            cmp(
              'Напрежение на източника',
              'Source voltage',
              const [r'U = E - I R_i', r'U = \frac{E R}{R + R_i}', r'U = \frac{E + \sqrt{E^2 - 4 P R_i}}{2}'][m],
              'V',
              v,
              c.dcAt('EL').u,
              tol: .002,
            ),
            _q('Най-голяма мощност на източника', 'Maximum source power', r'P_{max} = \frac{E^2}{4 R_i}', e * e / (4 * r), 'W'),
          ];
        },
      ),
    ],
  ),
  en(
    'mt.decade',
    Cat.meters,
    Level.school,
    'Съпротивителна декада|Decade resistance box',
    'Всеки превключвател добавя от 0 до 9 еднакви резистора. Така се набира точна стойност от 0,1 Ω до няколко килоома.|Each switch adds 0 to 9 equal resistors. This dials an exact value from 0.1 Ω to several kilohms.',
    'Токът е под допустимия за най-голямата включена декада.|The current is below the rating of the largest decade in use.',
    limits: 'Проводниците, индуктивността и капацитетът на кутията променят стойността при малки съпротивления и високи честоти.|Leads, inductance and capacitance of the box alter the value at low resistance and high frequency.',
    src: 'aoe:1',
    part: 'decadeBox',
    formula: r'R = 1000 a + 100 b + 10 c + d + \frac{e}{10}',
    tags: 'магазин на съпротивления еталон калибриране допуск паразитни',
    demos: [
      dc(
        'Измерване по метода на заместване',
        'Measurement by substitution',
        () => net(
          '''
          U vdc 4,12,1 a 0 ; U=5
          R1 resistor 9,4 a v ; R=1000
          RD decadeBox 15,12,1 v 0 ; k=1 h=2 t=5 o=0 d=0''',
          rails: const {'0': 17},
        ),
        knobs: const ['RD.k', 'RD.h', 'RD.t', 'RD.o', 'RD.d', 'RD.δ'],
        steps: (c) {
          final p = c.sim.sch.part('RD').p, r = DecadeBox.actual(p), i = c.dcAt('RD').cur;
          return [
            _q('Набрана стойност', 'Dialled value', null, DecadeBox.nominal(p), 'Ω'),
            cmp('Действителна стойност', 'Actual value', r'R = R_n (1 + δ) + R_c', 'Ω', r, c.dcAt('RD').u / i, tol: .001),
            _q('Допустим ток', 'Permitted current', r'I_{max} = \sqrt{\frac{P}{R_k}}', DecadeBox.maxCurrent(p), 'A'),
          ];
        },
      ),
    ],
  ),
  en(
    'mt.megohm',
    Cat.meters,
    Level.university,
    'Мегаомметър|Insulation tester',
    'Подава високо изпитвателно напрежение през голямо съпротивление и измерва малкия ток на утечка.|It applies a high test voltage through a large resistance and measures the tiny leakage current.',
    'Капацитетът на обекта вече е зареден.|The capacitance of the object is already charged.',
    limits: 'Моделът няма абсорбционен ток. Това е обучение: работата с реален уред изисква правоспособен персонал.|There is no absorption current in the model. This is for learning: using a real tester needs qualified staff.',
    src: 'aoe:1',
    part: 'megohmmeter',
    formula: r'R = \frac{U}{I}',
    tags: 'изолация утечка мегер megger insulation съпротивление на изолацията',
    demos: [
      tran(
        'Зареждане и утечка на кабел',
        'Charging and leakage of a cable',
        () => net(
          '''
          M megohmmeter 4,9,1 v 0 ; U=500
          C1 capacitor 12,9,1 v 0 ; C=1e-8
          RL resistor 20,9,1 v 0 ; R=1e6''',
          rails: const {'v': 4, '0': 14},
        ),
        (p) => 10 * p('M', 'U') / p('M', 'Ik') * p('C1', 'C'),
        (c) {
          final m = c.at('M', c.end), rs = c.p('M', 'U') / c.p('M', 'Ik');
          return [
            cmp('Показание след зареждане', 'Reading once charged', r'R = \frac{U}{I}', 'Ω', c.p('RL', 'R'), -m.u / m.cur, tol: .002),
            _q('Времеконстанта', 'Time constant', r'τ = R_s C', rs * c.p('C1', 'C'), 's'),
          ];
        },
        knobs: const ['M.U', 'RL.R', 'C1.C'],
        probes: const [Probe.u('M'), Probe.i('M')],
      ),
    ],
  ),
  en(
    'mt.battery',
    Cat.meters,
    Level.university,
    'Тестер за батерии|Battery tester',
    'Натоварва батерията с два различни тока и сравнява напреженията. Разликата дава вътрешното съпротивление.|It loads the battery with two different currents and compares the voltages. The difference gives the internal resistance.',
    'Импулсите са кратки и зарядът почти не се променя.|The pulses are short, so the charge barely changes.',
    limits: 'Зарядът не може да се определи само от вътрешното съпротивление: той зависи от химията, температурата и възрастта.|State of charge cannot be found from internal resistance alone: it depends on chemistry, temperature and age.',
    src: 'aoe:9',
    part: 'batteryTester',
    formula: r'R_i = \frac{U_1 - U_2}{I_2 - I_1}',
    tags: 'вътрешно съпротивление ESR импулсен товар ток акумулатор здраве',
    demos: [
      tran(
        'Два импулса на тока',
        'Two current levels',
        () => net(
          '''
          GB accumulator 4,9,1 v 0
          BT batteryTester 14,9,1 v 0 ; I1=0.1 I2=1 f=10''',
          rails: const {'v': 4, '0': 14},
        ),
        (p) => 4 / p('BT', 'f'),
        (c) {
          final s = c.at('BT', c.end).s, d = c.p('BT', 'I2') - c.p('BT', 'I1');
          return [
            cmp(
              'Вътрешно съпротивление',
              'Internal resistance',
              r'R_i = \frac{U_1 - U_2}{I_2 - I_1}',
              'Ω',
              c.p('GB', 'r'),
              (s[0] - s[1]) / d,
              tol: .03,
            ),
            _q('Напрежение при I1', 'Voltage at I1', null, s[0], 'V'),
            _q('Напрежение при I2', 'Voltage at I2', null, s[1], 'V'),
          ];
        },
        knobs: const ['BT.I1', 'BT.I2', 'GB.r'],
        probes: const [Probe.u('BT'), Probe.i('BT')],
      ),
    ],
  ),
  en(
    'mt.smu',
    Cat.meters,
    Level.university,
    'Източник-измервател SMU|Source-measure unit',
    'Задава напрежение или ток и едновременно измерва другата величина. Може както да отдава, така и да поема мощност.|It sets a voltage or a current and measures the other quantity at once. It can deliver or absorb power.',
    'Другата величина не е достигнала зададения предел.|The other quantity has not reached its compliance limit.',
    limits:
        'Времето за установяване, шумът и четирипроводното измерване не се моделират.|Settling time, noise and four-wire sensing are not modelled.',
    src: 'aoe:9',
    part: 'smu',
    formula: r'P = U I',
    tags: 'четири квадранта compliance волт-амперна характеристика полупроводник source measure',
    demos: [
      dc(
        'Диод зад предел на тока',
        'A diode behind a current limit',
        () => net(
          '''
          S smu 4,9,1 v 0 ; U=5 Ic=0.02
          D1 diode 14,9,1 v 0''',
          rails: const {'v': 4, '0': 14},
        ),
        knobs: const ['S.mode', 'S.U', 'S.Ic', 'S.I'],
        steps: (c) {
          final s = c.dcAt('S'), d = c.dcAt('D1');
          return [
            _q('Измерен ток', 'Measured current', null, -s.cur, 'A'),
            _q('Измерено напрежение', 'Measured voltage', null, s.u, 'V'),
            cmp('Мощност: отдадена = поета', 'Power: delivered = absorbed', r'P = U I', 'W', -s.cur * s.u, d.cur * d.u, tol: .001),
          ];
        },
      ),
      dc(
        'SMU поема мощност от батерия',
        'The SMU absorbs power from a battery',
        () => net(
          '''
          S smu 4,12,1 v 0 ; U=5 Ic=0.5
          R1 resistor 11,4 v b ; R=20 Rθ=20
          GB vdc 18,12,1 b 0 ; U=9''',
          rails: const {'0': 17},
        ),
        knobs: const ['S.U', 'GB.U', 'R1.R'],
        steps: (c) {
          final i = min(c.p('S', 'Ic'), max(-c.p('S', 'Ic'), (c.p('S', 'U') - c.p('GB', 'U')) / c.p('R1', 'R')));
          return [
            cmp('Ток на SMU', 'SMU current', r'I = \frac{U - E}{R}', 'A', i, -c.dcAt('S').cur, tol: .002),
            _q('Мощност на SMU', 'SMU power', r'P = U I', -c.dcAt('S').cur * c.dcAt('S').u, 'W'),
          ];
        },
      ),
    ],
  ),
  en(
    'sm.recovery',
    Cat.semi,
    Level.advanced,
    'Обратно възстановяване на диод|Diode reverse recovery',
    'Когато токът през диода се обърне, натрупаните заряди първо трябва да се изчистят. Дотогава диодът провежда и в обратна посока.|When the diode current reverses, stored charge must first be removed. Until then the diode also conducts backwards.',
    'Един заряд Q = τ·I; токът се обръща много по-бързо от τ.|A single charge Q = τ·I; the current reverses much faster than τ.',
    limits: 'Реалните диоди имат разпределен заряд и „мек“ или „рязък“ спад, които този модел не описва.|Real diodes have distributed charge and a soft or snappy tail that this model does not describe.',
    src: 'sze sedra',
    part: 'diodeQ',
    formula: r't_s = τ \ln(1 + \frac{I_F}{I_R})',
    tags: 'заряд време на разсейване trr бариерен дифузионен капацитет',
    demos: [
      tran(
        'Обръщане на тока',
        'Reversing the current',
        () => net(
          '''
          U pulse 4,12,1 a 0 ; U=10 Ulow=-10 f=100000 D=0.5
          R1 resistor 9,4 a v ; R=1000
          D1 diodeQ 15,12,1 v 0 ; Is=1e-14 n=1 Rs=0.1 C0=1e-13 τt=1e-6''',
          rails: const {'0': 17},
        ),
        (p) => 1 / p('U', 'f'),
        (c) {
          final t0 = c.p('U', 'D') / c.p('U', 'f'), r = c.p('R1', 'R'), u = c.p('U', 'U');
          final f = c.at('D1', t0 * .98).cur;
          var t = t0 * 1.002;
          while (t < c.end && c.at('D1', t).u > 0) {
            t += c.end * 2e-4;
          }
          final ir = (u + .7) / r;
          return [
            cmp('Време на разсейване', 'Storage time', r't_s = τ \ln(1 + \frac{I_F}{I_R})', 's', c.p('D1', 'τt') * log(1 + f / ir), t - t0, tol: .05),
            _q('Запасен заряд', 'Stored charge', r'Q = τ I_F', c.p('D1', 'τt') * f, 'C'),
          ];
        },
        n: 5000,
        knobs: const ['D1.τt', 'R1.R', 'U.U'],
        probes: const [Probe.i('D1'), Probe.u('D1')],
      ),
    ],
  ),
  en(
    'sm.gummelpoon',
    Cat.semi,
    Level.advanced,
    'Модел на Гумел–Пун|Gummel–Poon model',
    'Подробен модел на биполярен транзистор. Токът расте леко с напрежението на колектора, а усилването пада при много малък и много голям ток.|A detailed bipolar transistor model. The current rises slightly with collector voltage, and the gain falls at very low and very high current.',
    'Активен режим, еднаква температура на целия кристал.|Active mode, uniform chip temperature.',
    limits: 'Учебен активен модел: 0 ≤ U_BE ≤ 1 V и U_BE ≤ U_CE ≤ 20 V (не е паспортен работен диапазон). Съпротивленията на изводите, пробивът и модулацията на базата не се моделират.|Teaching active-mode model: 0 ≤ U_BE ≤ 1 V and U_BE ≤ U_CE ≤ 20 V (not a device-rated operating range). Terminal resistances, breakdown and base-width effects on transit time are not modelled.',
    src: 'sedra sze',
    part: 'npnGP',
    formula: r'I_C = I_S e^{\frac{U_{BE}}{φ_T}} (1 + \frac{U_{CE}}{U_A})',
    tags: 'ефект на Ърли Early коляно усилване beta температура SPICE',
    demos: [
      dc(
        'Ефект на Ърли',
        'Early effect',
        () => net(
          '''
          UB vdc 4,15,1 b 0 ; U=0.65
          Q1 npnGP 13,10 c b 0
          UC vdc 21,15,1 c 0 ; U=5''',
          rails: const {'0': 20},
        ),
        validate: (sim) {
          final ub = sim.sch.part('UB').p['U']!, uc = sim.sch.part('UC').p['U']!;
          // Обхват само за опростения учебен активен модел на този опит.
          // Не е спецификация за безопасно реално захранване на транзистор.
          if (ub < 0 || ub > 1 || uc < ub || uc > 20) return CircuitError(CircuitFault.modelDomain, ['0 ≤ U_BE ≤ 1 V, U_BE ≤ U_CE ≤ 20 V']);
          return null;
        },
        knobs: const ['UB.U', 'UC.U', 'Q1.Ua', 'Q1.T'],
        steps: (c) {
          final p = c.sim.sch.part('Q1').p, q = c.dcAt('Q1'), i = GummelPoon.isAt(p) * exp(c.p('UB', 'U') / GummelPoon.vt(p));
          return [
            cmp(
              'Ток на колектора',
              'Collector current',
              r'I_C = I_S e^{\frac{U_{BE}}{φ_T}} (1 + \frac{U_{CB}}{U_A})',
              'A',
              i * (1 + (c.p('UC', 'U') - c.p('UB', 'U')) / c.p('Q1', 'Ua')),
              q.i[0],
              tol: .02,
              nbg: 'Разликата е от коляното при голям ток.',
              nen: 'The difference comes from the high-current knee.',
            ),
            _q('Усилване по ток', 'Current gain', r'β = \frac{I_C}{I_B}', q.i[0] / q.i[1], ''),
            _q('Изходно съпротивление', 'Output resistance', r'r_o = \frac{U_A}{I_C}', c.p('Q1', 'Ua') / q.i[0], 'Ω'),
          ];
        },
      ),
    ],
  ),
  en(
    'sm.mosfetx',
    Cat.semi,
    Level.advanced,
    'MOSFET: подпрагов ток и капацитети|MOSFET: subthreshold current and capacitances',
    'Под прага токът не е нула, а намалява десет пъти на всеки 60–100 mV. При превключване гейтът трябва да зареди капацитетите си.|Below threshold the current is not zero; it falls tenfold for every 60–100 mV. When switching, the gate must charge its capacitances.',
    'Стайна температура; капацитетите CGS и CGD са постоянни.|Room temperature; CGS and CGD are constant.',
    limits: 'При реален MOSFET CGD силно зависи от напрежението. Съпротивлението на дрейна и нагряването не са включени.|In a real MOSFET CGD depends strongly on voltage. Drain resistance and heating are not included.',
    src: 'sze sedra',
    part: 'nmosX',
    formula: r'S = n φ_T \ln 10',
    tags: 'плато на Милер вграден диод заряд на гейта Qg body diode subthreshold',
    demos: [
      dc(
        'Подпрагов ток',
        'Subthreshold current',
        () => net(
          '''
          UG vdc 4,15,1 g 0 ; U=1.6
          Q1 nmosX 13,10 d g 0
          UD vdc 21,15,1 d 0 ; U=5''',
          rails: const {'0': 20},
        ),
        knobs: const ['UG.U', 'Q1.Ut', 'Q1.n'],
        steps: (c) {
          final p = c.sim.sch.part('Q1').p, g = c.p('UG', 'U');
          double i(double v) => SmoothChannel.eval(p, v, 5).$1;
          return [
            _q('Ток на дрейна', 'Drain current', null, c.dcAt('Q1').i[0], 'A'),
            cmp(
              'Наклон на декада далеч под прага',
              'Slope per decade well below threshold',
              r'S = n φ_T \ln 10',
              'V',
              p['n']! * thermalVoltage * ln10,
              .02 * ln10 / log(i(min(g, p['Ut']! - .3)) / i(min(g, p['Ut']! - .3) - .02)),
              tol: .02,
            ),
          ];
        },
      ),
      tran(
        'Плато на Милер при включване',
        'The Miller plateau at turn-on',
        () => net(
          '''
          UG pulse 3,16,1 a 0 ; U=10 f=100000 D=0.5 td=1e-7
          RG resistor 8,10 a g ; R=100
          Q1 nmosX 14,10 d g 0 ; Cgd=2e-10
          RL resistor 21,4 d p ; R=24 Rθ=5
          UD vdc 27,16,1 p 0 ; U=24''',
          rails: const {'0': 21},
        ),
        (p) => .4 / p('UG', 'f'),
        (c) {
          final p = c.sim.sch.part('Q1').p, u = c.p('UG', 'U'), e = c.p('UD', 'U');
          final q = c.mean((t) => c.at('Q1', t).i[1], 0, c.end, 8000) * c.end, d = c.at('Q1', c.end);
          return [
            cmp(
              'Заряд на гейта',
              'Gate charge',
              r'Q_g = C_{GS} U + C_{GD} (U + E - U_{DS})',
              'C',
              p['Cgs']! * u + p['Cgd']! * (u + e - (d.v[0] - d.v[2])),
              q,
              tol: .03,
            ),
          ];
        },
        n: 8000,
        fromDc: true,
        knobs: const ['RG.R', 'Q1.Cgd', 'RL.R'],
        probes: const [
          Probe.u('Q1', pins: (1, 2)),
          Probe.u('Q1', pins: (0, 2)),
        ],
      ),
    ],
  ),
  en(
    'an.realopamp',
    Cat.analog,
    Level.university,
    'Реален операционен усилвател|Non-ideal operational amplifier',
    'Реалният усилвател има крайна скорост, честотна лента, отместване и входен ток. Изходът му не може да надхвърли захранването.|A real op-amp has finite speed and bandwidth, an offset and an input current. Its output cannot exceed the supply.',
    'Един доминиращ полюс; изходът остава на 1,5 V от захранванията.|One dominant pole; the output stays 1.5 V away from the supplies.',
    limits: 'Вторият полюс, ограничението на изходния ток, шумът и CMRR не се моделират.|The second pole, output current limit, noise and CMRR are not modelled.',
    src: 'sedra aoe:4',
    part: 'opampR',
    formula: r'f_m = \frac{SR}{2 π U_m}',
    tags: 'GBW slew rate отместване offset входен ток насищане лента 741',
    demos: [
      tran(
        'Ограничена скорост на нарастване',
        'Slew-rate limiting',
        () => net(
          '''
          U vac 4,14,1 i 0 ; U=3.5 f=50000
          DA opampR 13,9 i o o p n ; GBW=1e6 SR=5e5
          RL resistor 23,14,1 o 0 ; R=10000
          V1 vdc 29,14,1 p 0 ; U=15
          V2 vdc 34,14,1 0 n ; U=15''',
          rails: const {'0': 23, 'p': 3, 'n': 19},
        ),
        (p) => 4 / p('U', 'f'),
        (c) {
          double u(double t) => c.at('RL', t).u;
          final f = c.p('U', 'f'), um = c.p('U', 'U') * 1.4142135623730951, sr = c.p('DA', 'SR');
          final (lo, hi) = c.range(u, c.end - 1 / f, c.end);
          return [
            _q('Най-бърза промяна на входа', 'Fastest input change', r'\frac{du}{dt} = 2 π f U_m', 2 * pi * f * um, 'V/s'),
            cmp(
              'Амплитуда на триъгълния изход',
              'Amplitude of the triangular output',
              r'U_o = \frac{SR}{4 f}',
              'V',
              min(um, sr / (4 * f)),
              (hi - lo) / 2,
              tol: .06,
            ),
          ];
        },
        knobs: const ['U.U', 'U.f', 'DA.SR', 'DA.GBW'],
        probes: const [Probe.u('U'), Probe.u('RL')],
      ),
      dc(
        'Усилено отместване',
        'Amplified offset',
        () => net(
          '''
          DA opampR 13,9 0 m o p n ; Uos=0.001 Ib=0
          R1 resistor 6,8 0 m ; R=100
          R2 resistor 13,2 m o ; R=10000
          RL resistor 23,14,1 o 0 ; R=10000
          V1 vdc 29,14,1 p 0 ; U=15
          V2 vdc 34,14,1 0 n ; U=15''',
          rails: const {'0': 23, 'p': 4, 'n': 19},
        ),
        knobs: const ['DA.Uos', 'DA.Ib', 'R2.R', 'R1.R'],
        steps: (c) {
          final g = 1 + c.p('R2', 'R') / c.p('R1', 'R');
          return [
            cmp(
              'Напрежение на изхода',
              'Output voltage',
              r'U_o = U_{os} (1 + \frac{R_2}{R_1}) + I_b R_2',
              'V',
              c.p('DA', 'Uos') * g + c.p('DA', 'Ib') * c.p('R2', 'R'),
              c.dcAt('RL').u,
              tol: .01,
            ),
            _q('Честотна лента', 'Bandwidth', r'f_0 = \frac{GBW}{1 + \frac{R_2}{R_1}}', c.p('DA', 'GBW') / g, 'Hz'),
          ];
        },
      ),
    ],
  ),
  en(
    'ps.saturation',
    Cat.passive,
    Level.university,
    'Насищане на сърцевината|Core saturation',
    'Когато сърцевината се насити, магнитният поток почти спира да расте. Индуктивността пада и токът скача рязко.|When the core saturates, the magnetic flux almost stops growing. The inductance drops and the current shoots up.',
    'Без хистерезис; потокът зависи само от тока.|No hysteresis; the flux depends only on the current.',
    limits: 'Загубите в сърцевината и остатъчната индукция не се моделират.|Core losses and remanence are not modelled.',
    src: 'mohan',
    part: 'satInductor',
    formula: r'λ = L_s i + (L - L_s) I_s \tanh(\frac{i}{I_s})',
    tags: 'индуктивност ферит магнитен поток намагнитване пиков ток B-H',
    demos: [
      tran(
        'Токът скача след насищането',
        'The current jumps after saturation',
        () => net(
          '''
          U vdc 4,12,1 a 0 ; U=10
          R1 resistor 9,4 a v ; R=0.1 Rθ=1
          L1 satInductor 15,12,1 v 0 ; L=0.01 L∞=0.0005 Isat=1 r=0.1''',
          rails: const {'0': 17},
        ),
        (p) => 1.6 * p('L1', 'L') * p('L1', 'Isat') / max(.5, p('U', 'U')),
        (c) {
          final p = c.sim.sch.part('L1').p, l = c.at('L1', c.end).cur, r = c.p('R1', 'R') + p['r']!;
          final e = c.mean((t) => c.p('U', 'U') * c.at('L1', t).cur - r * sq(c.at('L1', t).cur), 0, c.end, 3000) * c.end;
          return [
            _q(
              'Индуктивност в края',
              'Final inductance',
              r'L_d = L_s + \frac{L - L_s}{\cosh^2(\frac{i}{I_s})}',
              SaturableInductor.inductance(p, l),
              'H',
            ),
            _q('Ток без насищане', 'Current without saturation', r'i = \frac{U t}{L}', c.p('U', 'U') * c.end / p['L']!, 'A'),
            cmp(
              'Магнитна енергия',
              'Magnetic energy',
              r'W = \frac{L_s i^2}{2} + (L - L_s) I_s^2 (x \tanh(x) - \ln(\cosh(x)))',
              'J',
              SaturableInductor.energy(p, l),
              e,
              tol: .02,
            ),
          ];
        },
        knobs: const ['U.U', 'L1.Isat', 'L1.L∞'],
        probes: const [Probe.i('L1')],
      ),
    ],
  ),
  en(
    'ps.selfheating',
    Cat.passive,
    Level.university,
    'Самозагряване и топлинна обратна връзка|Self-heating and thermal feedback',
    'Токът загрява резистора, а нагрятият резистор променя съпротивлението си. Двата процеса се влияят взаимно, докато се установят.|Current heats the resistor and the hot resistor changes its resistance. The two processes affect each other until they settle.',
    'Една обща температура; топлинното съпротивление е постоянно.|One uniform temperature; constant thermal resistance.',
    limits: 'При отрицателен коефициент и източник на ток може да няма устойчиво решение – топлинен пробив.|With a negative coefficient and a current source there may be no stable solution – thermal runaway.',
    src: 'incropera aoe:9',
    part: 'thermRes',
    formula: r'C \frac{dT}{dt} = P - \frac{T - T_a}{R_{th}}',
    tags: 'температура съпротивление топлинен капацитет охлаждане runaway',
    demos: [
      tran(
        'Загряване под напрежение',
        'Heating at constant voltage',
        () => net(
          '''
          U vdc 4,9,1 v 0 ; U=10
          R1 thermRes 14,9,1 v 0''',
          rails: const {'v': 4, '0': 14},
        ),
        (p) => 6 * p('R1', 'Rθ') * p('R1', 'Cθ'),
        (c) {
          final a = c.p('R1', 'αR'), k = c.p('R1', 'Rθ') * sq(c.p('U', 'U')) / c.p('R1', 'R');
          final b = 1 + a * (c.p('R1', 'Ta') - 25);
          final th = a.abs() < 1e-9 ? k : (-b + sqrt(max(0, b * b + 4 * a * k))) / (2 * a);
          return [
            cmp(
              'Прегряване в установен режим',
              'Steady temperature rise',
              r'θ (1 + α θ) = R_{th} \frac{U^2}{R}',
              'K',
              th,
              c.at('R1', c.end).x[0],
              tol: .01,
            ),
            _q('Ток в началото', 'Initial current', null, c.at('R1', 0).cur, 'A'),
            _q('Ток след загряване', 'Current when hot', null, c.at('R1', c.end).cur, 'A'),
          ];
        },
        knobs: const ['U.U', 'R1.αR', 'R1.Rθ', 'R1.Cθ'],
        probes: const [Probe.i('R1')],
      ),
    ],
  ),
  en(
    'pr.efuse',
    Cat.supply,
    Level.university,
    'Електронен предпазител|Electronic fuse',
    'Ограничава тока при претоварване и се изключва, ако кристалът прегрее. Когато изстине, се включва отново.|It limits the current on overload and shuts down if the chip overheats. When it cools it turns on again.',
    'Температурата на кристала е еднаква; ограничението действа мигновено.|Uniform chip temperature; the limit acts instantly.',
    limits: 'Праговете се различават между екземплярите. Точните стойности се взимат от документацията.|Thresholds vary between samples. Exact values come from the datasheet.',
    src: 'aoe:9',
    part: 'eFuse',
    formula: r'T_j = T_a + P R_{th}',
    tags: 'foldback ограничение на тока thermal shutdown хистерезис късо съединение eFuse',
    demos: [
      tran(
        'Късо съединение на изхода',
        'Short circuit at the output',
        () => net(
          '''
          U vdc 4,12,1 a 0 ; U=12
          F1 eFuse 9,4 a v ; Im=1 kf=0.3 Rθ=60 τ=0.01
          RL resistor 15,12,1 v 0 ; R=1 Rθ=1''',
          rails: const {'0': 17},
        ),
        (p) => 3 * p('F1', 'τ'),
        (c) {
          final p = c.sim.sch.part('F1').p, hot = p['Tsd']! - p['Ta']!, cold = hot - p['Th']!;
          double off(double t) => c.at('F1', t).s[1] - .5;
          return [
            _q('Ток на foldback', 'Fold-back current', r'I = k I_m', p['kf']! * p['Im']!, 'A'),
            cmp(
              'Време за изстиване до включване',
              'Cooling time before restart',
              r't = τ \ln(\frac{T_1 - T_a}{T_2 - T_a})',
              's',
              p['τ']! * log(hot / cold),
              _firstOff(c, off),
              tol: .1,
            ),
          ];
        },
        n: 6000,
        knobs: const ['RL.R', 'F1.Im', 'F1.kf', 'F1.Rθ'],
        probes: const [Probe.i('F1'), Probe.u('RL')],
      ),
    ],
  ),
  en(
    'em.relaybounce',
    Cat.electromech,
    Level.university,
    'Отскоци и дъга в реле|Relay bounce and arcing',
    'Контактът отскача няколко пъти, преди да се затвори. При прекъсване на голям ток между контактите се появява дъга.|The contact bounces several times before it settles. Breaking a large current draws an arc between the contacts.',
    'Отскоците са зададени по продължителност; напрежението на дъгата расте с разстоянието.|Bounce durations are given; the arc voltage grows with the gap.',
    limits: 'Приблизителен модел: повторно запалване, износване и скорост на разтваряне не се отчитат.|An approximate model: re-striking, wear and opening speed are not included.',
    src: 'aoe:1',
    part: 'relayM',
    formula: r't = -τ \ln(1 - \frac{I_1}{I})',
    tags: 'дребезг контакт закъснение искра електрическа дъга bounce arc',
    demos: [
      tran(
        'Включване и изключване',
        'Switching on and off',
        () => net(
          '''
          U pulse 3,10,1 a 0 ; U=12 f=25 D=0.5
          K1 relayM 12,10 a 0 v x ; tb=0.0012
          E vdc 26,10,1 v 0 ; U=24
          RL resistor 19,15,1 x 0 ; R=12 Rθ=1''',
          rails: const {'a': 4, 'v': 5, '0': 18},
        ),
        (p) => .9 / p('U', 'f'),
        (c) {
          final p = c.sim.sch.part('K1').p, tau = p['L']! / p['r']!;
          var t = 0.0;
          while (t < c.end && c.at('RL', t).u < 1) {
            t += c.end / 4000;
          }
          return [
            cmp(
              'Първи допир',
              'First touch',
              r't = -τ \ln(1 - \frac{I_1 r}{U}) + t_d',
              's',
              -tau * log(max(1e-9, 1 - p['Ion']! * p['r']! / c.p('U', 'U'))) + p['td']!,
              t,
              tol: .02,
            ),
            _q('Енергия на дъгите', 'Arc energy', null, c.at('K1', c.end).s[6], 'J'),
          ];
        },
        n: 8000,
        knobs: const ['K1.tb', 'K1.td', 'E.U', 'RL.R'],
        probes: const [Probe.u('RL'), Probe.i('K1', pin: 2)],
      ),
    ],
  ),
  en(
    'ps.failure',
    Cat.passive,
    Level.school,
    'Повреда от претоварване|Overload failure',
    'Ако мощността е твърде голяма, компонентът прегрява и се поврежда. Обикновено прекъсва, но понякога остава накъсо.|If the power is too large, the part overheats and fails. It usually goes open, but sometimes stays shorted.',
    'Повредата настъпва при една зададена температура.|Failure occurs at one given temperature.',
    limits: 'Начинът на повреда не е универсален: зависи от вида на компонента и от тока. Стойностите са учебни.|The failure mode is not universal: it depends on the part and the current. The values are for teaching.',
    src: 'aoe:1 incropera',
    part: 'ratedRes',
    formula: r't = -R_{th} C \ln(1 - \frac{T_m - T_a}{P R_{th}})',
    tags: 'прегряване изгаряне отказ прекъсване късо съединение мощност',
    demos: [
      tran(
        'Изгаряне на резистор',
        'A resistor burns out',
        () => net(
          '''
          U vdc 4,12,1 a 0 ; U=24
          Ri resistor 9,4 a v ; R=1 Rθ=1
          R1 ratedRes 15,12,1 v 0 ; αR=0''',
          rails: const {'0': 17},
        ),
        (p) => 1.5 * p('R1', 'Rθ') * p('R1', 'Cθ'),
        (c) {
          final p = c.sim.sch.part('R1').p, i = c.p('U', 'U') / (p['R']! + c.p('Ri', 'R')), w = i * i * p['R']!;
          var t = 0.0;
          while (t < c.end && c.at('R1', t).s[2] == 0) {
            t += c.end / 2000;
          }
          final k = 1 - (p['Tmax']! - p['Ta']!) / (w * p['Rθ']!);
          return [
            _q('Мощност', 'Power', r'P = I^2 R', w, 'W'),
            if (k > 0 && p['αR'] == 0)
              cmp(
                'Време до повреда',
                'Time to failure',
                r't = -R_{th} C \ln(1 - \frac{T_m - T_a}{P R_{th}})',
                's',
                -p['Rθ']! * p['Cθ']! * log(k),
                t,
                tol: .01,
              )
            else
              say('Температурата остава под границата.', 'The temperature stays below the limit.'),
          ];
        },
        knobs: const ['U.U', 'R1.Rθ', 'R1.Tmax', 'R1.fail'],
        probes: const [Probe.i('R1')],
      ),
    ],
  ),
];

/// Продължителност на първия цял интервал, в който [f] е положителна.
double _firstOff(CircuitCtx c, double Function(double t) f, [int n = 6000]) {
  var from = -1.0;
  for (var i = 0; i <= n; i++) {
    final t = c.end * i / n, on = f(t) > 0;
    if (on && from < 0) from = t;
    if (!on && from >= 0) return t - from;
  }
  return double.nan;
}
