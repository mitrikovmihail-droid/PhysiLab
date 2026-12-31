import '../catalog/compact.dart';
import '../catalog/entry.dart';

/// Изчислителни модели за записи, чиито демонстрации са само схеми.
/// Нямат собствена рисунка: калкулаторът показва графика и готова схема.
final calculatorModels = <String, List<SceneDemo>>{
  'dc.series': [
    sc(
      r'''
U|напрежение|voltage|V|12|0|400
R_1|съпротивление 1|resistance 1|Ω|100|1|100000
R_2|съпротивление 2|resistance 2|Ω|220|1|100000
R_3|съпротивление 3|resistance 3|Ω|330|1|100000''',
      r'''
R|общо съпротивление|total resistance|Ω|R_1 + R_2 + R_3
I|ток|current|A|\frac{U}{R}
U_1|напрежение върху R₁|voltage across R₁|V|I R_1
P|обща мощност|total power|W|U I''',
    ),
  ],
  'dc.parallel': [
    sc(
      r'''
U|напрежение|voltage|V|12|0|400
R_1|съпротивление 1|resistance 1|Ω|100|1|100000
R_2|съпротивление 2|resistance 2|Ω|220|1|100000''',
      r'''
R|общо съпротивление|total resistance|Ω|\frac{R_1 R_2}{R_1 + R_2}
I_1|ток през R₁|current through R₁|A|\frac{U}{R_1}
I_2|ток през R₂|current through R₂|A|\frac{U}{R_2}
I|общ ток|total current|A|I_1 + I_2''',
    ),
  ],
  'dc.mixed': [
    sc(
      r'''
U|напрежение|voltage|V|12|0|400
R_1|съпротивление 1|resistance 1|Ω|100|1|100000
R_2|съпротивление 2|resistance 2|Ω|220|1|100000
R_3|съпротивление 3|resistance 3|Ω|330|1|100000''',
      r'''
R|общо съпротивление (R₁ последователно на R₂∥R₃)|total resistance (R₁ in series with R₂∥R₃)|Ω|R_1 + \frac{R_2 R_3}{R_2 + R_3}
I|общ ток|total current|A|\frac{U}{R}''',
    ),
  ],
  'dc.divider': [
    sc(
      r'''
U|напрежение|voltage|V|12|0|400
R_1|съпротивление 1|resistance 1|Ω|1000|1|1e+06
R_2|съпротивление 2|resistance 2|Ω|1000|1|1e+06''',
      r'''
U_{out}|изходно напрежение без товар|unloaded output voltage|V|U \frac{R_2}{R_1 + R_2}
I|ток през делителя|divider current|A|\frac{U}{R_1 + R_2}
R_T|изходно съпротивление|output resistance|Ω|\frac{R_1 R_2}{R_1 + R_2}''',
    ),
  ],
  'dc.currentdivider': [
    sc(
      r'''
I|общ ток|total current|A|0.1|0|100
R_1|съпротивление 1|resistance 1|Ω|100|1|100000
R_2|съпротивление 2|resistance 2|Ω|220|1|100000''',
      r'''
I_1|ток през R₁|current through R₁|A|I \frac{R_2}{R_1 + R_2}
I_2|ток през R₂|current through R₂|A|I \frac{R_1}{R_1 + R_2}''',
    ),
  ],
  'dc.bridge': [
    sc(
      r'''
U|напрежение|voltage|V|12|0|400
R_1|съпротивление 1|resistance 1|Ω|100|1|100000
R_2|съпротивление 2|resistance 2|Ω|220|1|100000
R_3|съпротивление 3|resistance 3|Ω|150|1|100000
R_4|съпротивление 4|resistance 4|Ω|330|1|100000''',
      r'''
R_x|R₄ при равновесие|R₄ at balance|Ω|\frac{R_2 R_3}{R_1}
U_d|напрежение в диагонала (без товар)|open-circuit bridge voltage|V|U (\frac{R_2}{R_1 + R_2} - \frac{R_4}{R_3 + R_4})''',
    ),
  ],
  'dc.thevenin': [
    sc(
      r'''
U|напрежение|voltage|V|12|0|400
R_1|съпротивление 1|resistance 1|Ω|100|1|100000
R_2|съпротивление 2|resistance 2|Ω|220|1|100000
R_L|товар|load|Ω|330|1|100000''',
      r'''
U_T|напрежение на Тевенен|Thévenin voltage|V|\frac{U R_2}{R_1 + R_2}
R_T|съпротивление на Тевенен|Thévenin resistance|Ω|\frac{R_1 R_2}{R_1 + R_2}
I|ток през товара|load current|A|\frac{U_T}{R_T + R_L}
I_N|ток на Нортон|Norton current|A|\frac{U_T}{R_T}''',
    ),
  ],
  'dc.millman': [
    sc(
      r'''
E_1|ЕДН 1|EMF 1|V|12|-400|400
E_2|ЕДН 2|EMF 2|V|9|-400|400
R_1|съпротивление 1|resistance 1|Ω|100|1|100000
R_2|съпротивление 2|resistance 2|Ω|220|1|100000
R_3|съпротивление 3|resistance 3|Ω|330|1|100000''',
      r'''
V|общо напрежение|common voltage|V|\frac{\frac{E_1}{R_1} + \frac{E_2}{R_2}}{\frac{1}{R_1} + \frac{1}{R_2} + \frac{1}{R_3}}''',
    ),
  ],
  'dc.batteries': [
    sc(
      r'''
ℰ|ЕДН на клетка|EMF of a cell|V|1.5|0|100
r|вътрешно съпротивление на клетка|internal resistance of a cell|Ω|0.5|0.001|100
R|товар|load|Ω|10|0.01|10000
n|брой клетки|number of cells||2|1|100|int''',
      r'''
I|ток при последователно свързване|current, series connection|A|\frac{n ℰ}{R + n r}
I_p|ток при успоредно свързване|current, parallel connection|A|\frac{ℰ}{R + \frac{r}{n}}''',
    ),
  ],
  'ac.basic': [
    sc(
      r'''
U|ефективно напрежение|RMS voltage|V|230|0|1000
f|честота|frequency|Hz|50|1|10000000|log
L|индуктивност|inductance|mH|100|0.001|100000|log
C|капацитет|capacitance|µF|10|0.000001|100000|log''',
      r'''
X_L|индуктивно съпротивление|inductive reactance|Ω|2 π f L
X_C|капацитивно съпротивление|capacitive reactance|Ω|\frac{1}{2 π f C}
I_L|ток през бобината|inductor current (RMS)|A|\frac{U}{X_L}
I_C|ток през кондензатора|capacitor current (RMS)|A|\frac{U}{X_C}''',
    ),
  ],
  'ac.rl': [
    sc(
      r'''
U|ефективно напрежение|RMS voltage|V|230|0|1000
f|честота|frequency|Hz|50|1|10000000|log
R|съпротивление|resistance|Ω|100|0.1|1000000|log
L|индуктивност|inductance|mH|100|0.001|100000|log''',
      r'''
X_L|индуктивно съпротивление|inductive reactance|Ω|2 π f L
Z|импеданс|impedance|Ω|\sqrt{R^2 + X_L^2}
I|ток (ефективен)|current (RMS)|A|\frac{U}{Z}
φ|фазова разлика|phase difference|°|\arctan \frac{X_L}{R}''',
    ),
  ],
  'ac.rc': [
    sc(
      r'''
U|ефективно напрежение|RMS voltage|V|230|0|1000
f|честота|frequency|Hz|50|1|10000000|log
R|съпротивление|resistance|Ω|100|0.1|1000000|log
C|капацитет|capacitance|µF|10|0.000001|100000|log''',
      r'''
X_C|капацитивно съпротивление|capacitive reactance|Ω|\frac{1}{2 π f C}
Z|импеданс|impedance|Ω|\sqrt{R^2 + X_C^2}
I|ток (ефективен)|current (RMS)|A|\frac{U}{Z}
φ|фазова разлика|phase difference|°|-\arctan \frac{X_C}{R}''',
    ),
  ],
  'ac.rlc': [
    sc(
      r'''
U|ефективно напрежение|RMS voltage|V|230|0|1000
f|честота|frequency|Hz|50|1|10000000|log
R|съпротивление|resistance|Ω|100|0.1|1000000|log
L|индуктивност|inductance|mH|100|0.001|100000|log
C|капацитет|capacitance|µF|10|0.000001|100000|log''',
      r'''
X_L|индуктивно съпротивление|inductive reactance|Ω|2 π f L
X_C|капацитивно съпротивление|capacitive reactance|Ω|\frac{1}{2 π f C}
Z|импеданс|impedance|Ω|\sqrt{R^2 + (X_L - X_C)^2}
I|ток (ефективен)|current (RMS)|A|\frac{U}{Z}
f_0|резонансна честота|resonant frequency|Hz|\frac{1}{2 π \sqrt{L C}}
Q|качествен фактор|quality factor||\frac{1}{R} \sqrt{\frac{L}{C}}''',
    ),
  ],
  'ac.power': [
    sc(
      r'''
U|ефективно напрежение|RMS voltage|V|230|0|1000
I|ефективен ток|RMS current|A|2|0|1000
φ|фазова разлика|phase difference|°|30|-90|90''',
      r'''
P|активна мощност|real power|W|U I \cos φ
Q|реактивна мощност|reactive power|var|U I \sin φ
S|пълна мощност|apparent power|VA|U I''',
    ),
  ],
  'ac.threephase': [
    sc(
      r'''
U_{ph}|фазно напрежение|phase voltage|V|230|0|100000
I|линеен ток|line current|A|10|0|10000
φ|фазова разлика|phase difference|°|30|-90|90''',
      r'''
U_L|линейно напрежение|line voltage|V|\sqrt{3} U_{ph}
P|активна мощност|real power|W|\sqrt{3} U_L I \cos φ''',
    ),
  ],
  'tr.rc': [
    sc(
      r'''
U|напрежение|voltage|V|12|0|1000
R|съпротивление|resistance|Ω|1000|1|10000000|log
C|капацитет|capacitance|µF|1|0.000001|100000|log
t|време|time|ms|1|0|100000''',
      r'''
τ|времеконстанта|time constant|s|R C
u_C|напрежение при зареждане|charging voltage|V|U (1 - \e{-\frac{t}{τ}})
i|ток при зареждане|charging current|A|\frac{U}{R} \e{-\frac{t}{τ}}
u_r|напрежение при разреждане|discharging voltage|V|U \e{-\frac{t}{τ}}''',
    ),
  ],
  'tr.rl': [
    sc(
      r'''
U|напрежение|voltage|V|12|0|1000
R|съпротивление|resistance|Ω|100|0.1|1000000|log
L|индуктивност|inductance|mH|100|0.001|100000|log
t|време|time|ms|1|0|100000''',
      r'''
τ|времеконстанта|time constant|s|\frac{L}{R}
i|ток|current|A|\frac{U}{R} (1 - \e{-\frac{t}{τ}})
u_L|напрежение върху бобината|inductor voltage|V|U \e{-\frac{t}{τ}}''',
    ),
  ],
  'tr.rlc': [
    sc(
      r'''
R|съпротивление|resistance|Ω|100|0.1|1000000|log
L|индуктивност|inductance|mH|100|0.001|100000|log
C|капацитет|capacitance|µF|10|0.000001|100000|log''',
      r'''
α|затихване|damping|1/s|\frac{R}{2 L}
ω_0|собствена кръгова честота|natural angular frequency|rad/s|\frac{1}{\sqrt{L C}}
ζ|коефициент на затихване|damping ratio||\frac{α}{ω_0}''',
    ),
  ],
  'an.inverting': [
    sc(
      r'''
U_1|входно напрежение|input voltage|V|0.5|-15|15
R_1|резистор R₁|resistor R₁|kΩ|1|0.001|100000|log
R_2|резистор R₂|resistor R₂|kΩ|10|0.001|100000|log''',
      r'''
U_o|изходно напрежение|output voltage|V|-\frac{R_2}{R_1} U_1
A|усилване|gain||-\frac{R_2}{R_1}''',
    ),
  ],
  'an.noninverting': [
    sc(
      r'''
U_1|входно напрежение|input voltage|V|0.5|-15|15
R_1|резистор R₁|resistor R₁|kΩ|1|0.001|100000|log
R_2|резистор R₂|resistor R₂|kΩ|10|0.001|100000|log''',
      r'''
U_o|изходно напрежение|output voltage|V|(1 + \frac{R_2}{R_1}) U_1
A|усилване|gain||1 + \frac{R_2}{R_1}''',
    ),
  ],
  'an.summing': [
    sc(
      r'''
U_1|входно напрежение|input voltage|V|0.5|-15|15
U_2|входно напрежение 2|input voltage 2|V|1|-15|15
R_1|резистор R₁|resistor R₁|kΩ|1|0.001|100000|log
R_3|резистор R₃|resistor R₃|kΩ|2|0.001|100000|log
R_2|резистор R₂|resistor R₂|kΩ|10|0.001|100000|log''',
      r'''
U_o|изходно напрежение|output voltage|V|-R_2 (\frac{U_1}{R_1} + \frac{U_2}{R_3})''',
    ),
  ],
  'an.difference': [
    sc(
      r'''
U_1|входно напрежение|input voltage|V|0.5|-15|15
U_2|входно напрежение 2|input voltage 2|V|1|-15|15
R_1|резистор R₁|resistor R₁|kΩ|1|0.001|100000|log
R_2|резистор R₂|resistor R₂|kΩ|10|0.001|100000|log''',
      r'''
U_o|изходно напрежение|output voltage|V|\frac{R_2}{R_1} (U_2 - U_1)''',
    ),
  ],
  'an.comparator': [
    sc(
      r'''
U_m|изходно ниво|output level|V|12|0|40
R_1|резистор R₁|resistor R₁|kΩ|10|0.001|100000|log
R_2|резистор R₂|resistor R₂|kΩ|10|0.001|100000|log''',
      r'''
U_t|праг|threshold|V|U_m \frac{R_2}{R_1 + R_2}''',
    ),
  ],
  'an.oscillator': [
    sc(
      r'''
R|съпротивление|resistance|kΩ|10|0.01|100000|log
C|капацитет|capacitance|nF|10|0.001|1000000|log''',
      r'''
f|честота (мост на Вин)|frequency (Wien bridge)|Hz|\frac{1}{2 π R C}''',
    ),
  ],
  'an.ne555': [
    sc(
      r'''
R_1|резистор R₁|resistor R₁|kΩ|10|0.1|10000|log
R_2|резистор R₂|resistor R₂|kΩ|47|0.1|10000|log
C|капацитет|capacitance|nF|100|0.01|1000000|log''',
      r'''
t_H|време на високо ниво|high time|s|\ln 2 (R_1 + R_2) C
t_L|време на ниско ниво|low time|s|\ln 2 R_2 C
f|честота|frequency|Hz|\frac{1}{\ln 2 (R_1 + 2 R_2) C}
D|коефициент на запълване|duty cycle||\frac{R_1 + R_2}{R_1 + 2 R_2}''',
    ),
  ],
  'an.ne556': [
    sc(
      r'''
R_1|резистор R₁|resistor R₁|kΩ|10|0.1|10000|log
R_2|резистор R₂|resistor R₂|kΩ|47|0.1|10000|log
C|капацитет|capacitance|nF|100|0.01|1000000|log''',
      r'''
t_H|време на високо ниво|high time|s|\ln 2 (R_1 + R_2) C
t_L|време на ниско ниво|low time|s|\ln 2 R_2 C
f|честота|frequency|Hz|\frac{1}{\ln 2 (R_1 + 2 R_2) C}
D|коефициент на запълване|duty cycle||\frac{R_1 + R_2}{R_1 + 2 R_2}''',
    ),
  ],
  'an.mirror': [
    sc(
      r'''
I_1|опорен ток|reference current|A|0.001|0.000001|1|log
β|усилване по ток|current gain||100|1|1000''',
      r'''
I_2|огледален ток|mirrored current|A|\frac{I_1}{1 + \frac{2}{β}}''',
    ),
  ],
  'an.dac': [
    sc(
      r'''
U_r|опорно напрежение|reference voltage|V|5|0.1|50
n|входен код|input code||9|0|16777215|int
N|разредност|resolution (bits)||4|1|24|int''',
      r'''
U_o|изходно напрежение|output voltage|V|\frac{U_r n}{2^N}''',
    ),
  ],
  'an.lm358': [
    sc(
      r'''
U_1|входно напрежение|input voltage|V|0.5|-15|15
R_1|резистор R₁|resistor R₁|kΩ|1|0.001|100000|log
R_2|резистор R₂|resistor R₂|kΩ|10|0.001|100000|log''',
      r'''
A|усилване|gain||1 + \frac{R_2}{R_1}
U_o|изходно напрежение|output voltage|V|A U_1''',
    ),
  ],
  'an.lm317': [
    sc(
      r'''
R_1|резистор R₁|resistor R₁|Ω|240|50|2000
R_2|резистор R₂|resistor R₂|Ω|720|0|50000
I_a|ток на извод ADJ|ADJ pin current|A|0.00005|0|0.0002''',
      r'''
U_o|изходно напрежение|output voltage|V|1.25 (1 + \frac{R_2}{R_1}) + I_a R_2''',
    ),
  ],
  'pw.bridge': [
    sc(
      r'''
U|ефективно входно напрежение|RMS input voltage|V|12|0|1000
U_F|пад на един диод|drop of one diode|V|0.7|0|2
I|товарен ток|load current|A|0.5|0|100
f|честота на мрежата|mains frequency|Hz|50|1|1000
C|филтърен капацитет|filter capacitance|µF|1000|1|1000000|log''',
      r'''
U_m|върхово изходно напрежение|peak output voltage|V|\sqrt{2} U - 2 U_F
U_{sr}|средно напрежение без кондензатор (идеално)|average without a capacitor (ideal)|V|\frac{2 \sqrt{2} U}{π}
ΔU|пулсации (приближение)|ripple (approximation)|V|\frac{I}{2 f C}''',
    ),
  ],
  'pw.linear': [
    sc(
      r'''
U_{in}|входно напрежение|input voltage|V|12|0|60
U_{out}|изходно напрежение|output voltage|V|5|0|60
I|ток|current|A|0.5|0|20''',
      r'''
P|загубна мощност|power loss|W|(U_{in} - U_{out}) I
η|КПД|efficiency||\frac{U_{out}}{U_{in}}''',
    ),
  ],
  'pw.buck': [
    sc(
      r'''
U_{in}|входно напрежение|input voltage|V|12|0|1000
D|коефициент на запълване|duty cycle||0.4|0|1
L|индуктивност|inductance|mH|0.1|0.0001|1000|log
f|честота на превключване|switching frequency|kHz|100|0.1|10000|log''',
      r'''
U_{out}|изходно напрежение (идеален CCM)|output voltage (ideal CCM)|V|D U_{in}
ΔI|пулсации на тока|current ripple|A|\frac{U_{in} D (1 - D)}{L f}''',
    ),
  ],
  'pw.boost': [
    sc(
      r'''
U_{in}|входно напрежение|input voltage|V|12|0|1000
D|коефициент на запълване|duty cycle||0.4|0|1
L|индуктивност|inductance|mH|0.1|0.0001|1000|log
f|честота на превключване|switching frequency|kHz|100|0.1|10000|log''',
      r'''
U_{out}|изход на повишаващ (идеален CCM)|boost output (ideal CCM)|V|\frac{U_{in}}{1 - D}
U_i|изход на инвертиращ (идеален CCM)|buck-boost output (ideal CCM)|V|-\frac{U_{in} D}{1 - D}
ΔI|пулсации на тока|current ripple|A|\frac{U_{in} D}{L f}''',
    ),
  ],
  'pw.acdc': [
    sc(
      r'''
U_1|първично напрежение|primary voltage|V|230|0|100000
N_1|първични навивки|primary turns||1000|1|100000
N_2|вторични навивки|secondary turns||100|1|100000
I_2|вторичен ток|secondary current|A|1|0|10000''',
      r'''
U_2|вторично напрежение (идеален)|secondary voltage (ideal)|V|U_1 \frac{N_2}{N_1}
I_1|първичен ток (идеален)|primary current (ideal)|A|I_2 \frac{N_2}{N_1}''',
    ),
  ],
  'cp.autotransformer': [
    sc(
      r'''
U_1|първично напрежение|primary voltage|V|230|0|100000
N_1|първични навивки|primary turns||1000|1|100000
N_2|вторични навивки|secondary turns||100|1|100000
I_2|вторичен ток|secondary current|A|1|0|10000''',
      r'''
U_2|вторично напрежение (идеален)|secondary voltage (ideal)|V|U_1 \frac{N_2}{N_1}
I_1|първичен ток (идеален)|primary current (ideal)|A|I_2 \frac{N_2}{N_1}''',
    ),
  ],
  'mt.ammeter': [
    sc(
      r'''
I_A|ток на системата|movement current|A|0.001|0.000001|1|log
R_g|съпротивление на системата|movement resistance|Ω|100|0.1|10000
R_s|шунт|shunt|Ω|1|0.0001|1000|log''',
      r'''
I|измерван ток|measured current|A|I_A (1 + \frac{R_g}{R_s})''',
    ),
  ],
  'mt.voltmeter': [
    sc(
      r'''
I_A|ток на системата|movement current|A|0.001|0.000001|1|log
R_g|съпротивление на системата|movement resistance|Ω|100|0.1|10000
R_p|добавъчен резистор|series resistor|Ω|9900|0|100000000''',
      r'''
U|измервано напрежение|measured voltage|V|I_A (R_p + R_g)''',
    ),
  ],
  'mt.ohmmeter': [
    sc(
      r'''
U|напрежение|voltage|V|1.5|0.01|1000
I|ток|current|A|0.001|0.000001|10|log
R_0|вътрешно съпротивление|internal resistance|Ω|1000|0|1000000''',
      r'''
R_x|измервано съпротивление|measured resistance|Ω|\frac{U}{I} - R_0''',
    ),
  ],
  'cp.potentiometer': [
    sc(
      r'''
U|напрежение|voltage|V|12|0|400
k|положение на плъзгача|wiper position||0.5|0|1''',
      r'''
U_{out}|изходно напрежение (без товар)|output voltage (no load)|V|k U''',
    ),
  ],
  'cp.varresistor': [
    sc(
      r'''
R_m|максимално съпротивление|maximum resistance|Ω|1000|1|10000000|log
k|положение на плъзгача|wiper position||0.5|0|1''',
      r'''
R|съпротивление|resistance|Ω|k R_m''',
    ),
  ],
  'cp.electrolytic': [
    sc(
      r'''
C|капацитет|capacitance|µF|470|0.1|1000000|log
U|напрежение|voltage|V|25|0|1000''',
      r'''
W|енергия|energy|J|\frac{C U^2}{2}
q|заряд|charge|C|C U''',
    ),
  ],
  'cp.supercap': [
    sc(
      r'''
C|капацитет|capacitance|F|10|0.01|10000|log
U|начално напрежение|initial voltage|V|2.7|0|1000
V|крайно напрежение|final voltage|V|1|0|1000
I|ток на разреждане|discharge current|A|1|0.0001|10000|log''',
      r'''
W|използвана енергия|energy used|J|\frac{C (U^2 - V^2)}{2}
t|време на разреждане|discharge time|s|\frac{C (U - V)}{I}''',
    ),
  ],
  'cp.inductor': [
    sc(
      r'''
L|индуктивност|inductance|mH|100|0.001|100000|log
I|ток|current|A|1|0|10000
ΔI|промяна на тока|current change|A|1|-10000|10000
Δt|време на промяната|time of the change|ms|1|0.000001|100000|log''',
      r'''
W|енергия|energy|J|\frac{L I^2}{2}
u|напрежение|voltage|V|L \frac{ΔI}{Δt}''',
    ),
  ],
  'cp.choke': [
    sc(
      r'''
U|входно напрежение|input voltage|V|12|0|1000
D|коефициент на запълване|duty cycle||0.4|0|1
L|индуктивност|inductance|mH|1|0.0001|1000|log
f|честота|frequency|kHz|20|0.1|10000|log''',
      r'''
ΔI|пулсации на тока|current ripple|A|\frac{U D (1 - D)}{L f}''',
    ),
  ],
  'cp.ceramic': [
    sc(
      r'''
C|капацитет|capacitance|nF|100|0.001|1000000|log
f|честота|frequency|Hz|1000|1|1000000000|log''',
      r'''
X_C|капацитивно съпротивление|capacitive reactance|Ω|\frac{1}{2 π f C}''',
    ),
  ],
  'cp.quartz': [
    sc(
      r'''
L|динамична индуктивност|motional inductance|H|0.01|0.000001|100000|log
C|динамичен капацитет|motional capacitance|pF|0.02|0.00001|10000|log
C_p|паралелен капацитет|parallel capacitance|pF|5|0.01|10000|log''',
      r'''
f_s|сериен резонанс|series resonance|Hz|\frac{1}{2 π \sqrt{L C}}
f_p|паралелен резонанс|parallel resonance|Hz|f_s \sqrt{1 + \frac{C}{C_p}}''',
    ),
  ],
  'cp.ceramicRes': [
    sc(
      r'''
L|динамична индуктивност|motional inductance|H|0.01|0.000001|100000|log
C|динамичен капацитет|motional capacitance|pF|0.02|0.00001|10000|log
C_p|паралелен капацитет|parallel capacitance|pF|5|0.01|10000|log''',
      r'''
f_s|сериен резонанс|series resonance|Hz|\frac{1}{2 π \sqrt{L C}}
f_p|паралелен резонанс|parallel resonance|Hz|f_s \sqrt{1 + \frac{C}{C_p}}''',
    ),
  ],
  'cp.saw': [
    sc(
      r'''
L|динамична индуктивност|motional inductance|H|0.01|0.000001|100000|log
C|динамичен капацитет|motional capacitance|pF|0.02|0.00001|10000|log
C_p|паралелен капацитет|parallel capacitance|pF|5|0.01|10000|log''',
      r'''
f_s|сериен резонанс|series resonance|Hz|\frac{1}{2 π \sqrt{L C}}
f_p|паралелен резонанс|parallel resonance|Hz|f_s \sqrt{1 + \frac{C}{C_p}}''',
    ),
  ],
  'sd.rectifier': [
    sc(
      r'''
U|ефективно напрежение|RMS voltage|V|12|0|1000''',
      r'''
U_m|върхово напрежение|peak voltage|V|\sqrt{2} U
U_{sr}|средно изправено (идеален диод)|average rectified (ideal diode)|V|\frac{U_m}{π}''',
    ),
  ],
  'sd.pnp': [
    sc(
      r'''
I_B|базов ток|base current|A|0.0001|0|10
β|усилване по ток|current gain||150|1|2000''',
      r'''
I_C|колекторен ток (активен режим)|collector current (active region)|A|β I_B
I_E|емитерен ток|emitter current|A|I_C + I_B''',
    ),
  ],
  'sd.darlington': [
    sc(
      r'''
I_B|базов ток|base current|A|0.00001|0|1
β_1|усилване на първия|gain of the first||100|1|1000
β_2|усилване на втория|gain of the second||50|1|1000''',
      r'''
β|общо усилване|total gain||β_1 β_2 + β_1 + β_2
I_C|колекторен ток|collector current|A|β I_B''',
    ),
  ],
  'sd.jfet': [
    sc(
      r'''
I_{DSS}|ток на насищане|saturation current|A|0.01|0.0001|1
U_{GS}|напрежение гейт–сорс|gate–source voltage|V|-1|-30|0
U_P|напрежение на отсечка|pinch-off voltage|V|-3|-30|-0.1''',
      r'''
I_D|дрейнов ток (насищане)|drain current (saturation)|A|I_{DSS} (1 - \frac{U_{GS}}{U_P})^2''',
    ),
  ],
  'sd.triac': [
    sc(
      r'''
U|ефективно напрежение|RMS voltage|V|230|0|1000
α|ъгъл на отпушване|firing angle|°|90|0|180''',
      r'''
U_{ef}|ефективно напрежение върху активен товар|RMS voltage across a resistive load|V|U \sqrt{1 - \frac{α}{π} + \frac{\sin(2 α)}{2 π}}''',
    ),
  ],
  'sd.opto': [
    sc(
      r'''
I_F|ток през светодиода|LED current|A|0.01|0|1
k|коефициент на предаване CTR|current transfer ratio CTR||0.8|0.01|20''',
      r'''
I_C|изходен ток (линеен режим)|output current (linear region)|A|k I_F''',
    ),
  ],
  'sn.optical': [
    sc(
      r'''
I_p|фототок|photocurrent|A|0.000001|0|0.01
R_F|резистор в обратната връзка|feedback resistor|Ω|1000000|1|1000000000|log''',
      r'''
U_o|изходно напрежение|output voltage|V|I_p R_F''',
    ),
  ],
  'ps.currentsource': [
    sc(
      r'''
I_J|ток на източника|source current|A|0.02|0|100
R|товар|load|Ω|100|0|1000000''',
      r'''
U|напрежение|voltage|V|I_J R''',
    ),
  ],
  'ps.acsource': [
    sc(
      r'''
U|ефективно напрежение|RMS voltage|V|230|0|1000
f|честота|frequency|Hz|50|0.1|1000000
t|време|time|ms|2|0|1000
φ|начална фаза|initial phase|°|0|-180|180''',
      r'''
u|моментно напрежение|instantaneous voltage|V|\sqrt{2} U \sin(2 π f t + φ)''',
    ),
  ],
  'sq.t': [
    sc(
      r'''
f_C|тактова честота|clock frequency|Hz|1000|0|1000000000
n|брой тригери|number of flip-flops||1|1|32|int''',
      r'''
f_Q|изходна честота|output frequency|Hz|\frac{f_C}{2^n}''',
    ),
  ],
  'sq.memory': [
    sc(
      r'''
n|адресни линии|address lines||4|1|40|int
m|думи по битове|bits per word||8|1|1024|int''',
      r'''
N|капацитет|capacity|bit|2^n m''',
    ),
  ],
  'em.power': [
    sc(
      r'''
U|напрежение|voltage|V|12|0|400
I|ток|current|A|2|0|1000
t|време|time|s|60|0|10000000''',
      r'''
P|мощност|power|W|U I
R|съпротивление|resistance|Ω|\frac{U}{I}
W|работа|work|J|P t''',
    ),
  ],
  'em.kirchhoff1': [
    sc(
      r'''
I_1|ток 1|current 1|A|1|-1000|1000
I_2|ток 2|current 2|A|2|-1000|1000
I_3|ток 3|current 3|A|0.5|-1000|1000''',
      r'''
I|общ ток, излизащ от възела|total current leaving the node|A|I_1 + I_2 + I_3''',
    ),
  ],
  'em.kirchhoff2': [
    sc(
      r'''
U_1|пад 1|drop 1|V|3|-1000|1000
U_2|пад 2|drop 2|V|4|-1000|1000
U_3|пад 3|drop 3|V|5|-1000|1000''',
      r'''
ℰ|ЕДН в контура|loop EMF|V|U_1 + U_2 + U_3''',
    ),
  ],
  'em.selfinduction': [
    sc(
      r'''
L|индуктивност|inductance|mH|100|0.001|100000|log
ΔI|промяна на тока|current change|A|1|-10000|10000
Δt|време на промяната|time of the change|ms|10|0.000001|100000|log''',
      r'''
ℰ|ЕДН на самоиндукция|self-induced EMF|V|-L \frac{ΔI}{Δt}''',
    ),
  ],
  'em.acdc': [
    sc(
      r'''
U|ефективна стойност|RMS value|V|230|0|100000''',
      r'''
U_m|амплитуда (синусоида)|amplitude (sine)|V|\sqrt{2} U
U_a|средна изправена стойност|average rectified value|V|\frac{2 U_m}{π}''',
    ),
  ],
};

/// Готова схема за формула: демонстрация на записа и параметрите, които
/// калкулаторът задава. Ключ „запис/резултат“ или само записът.
class LabLink {
  const LabLink(this.demo, this.set, {this.k = const {}});
  final int demo;

  /// Величина → „част.параметър“.
  final Map<String, String> set;

  /// Множител към параметъра, когато единицата в модела на частта е друга.
  final Map<String, double> k;
}

const _u = 'U.U';
const labLinks = <String, LabLink>{
  'em.ohm': LabLink(0, {'U': _u, 'R': 'R1.R'}),
  'dc.series': LabLink(0, {'U': _u, 'R_1': 'R1.R', 'R_2': 'R2.R', 'R_3': 'R3.R'}),
  'dc.parallel': LabLink(0, {'U': _u, 'R_1': 'R1.R', 'R_2': 'R2.R'}),
  'dc.divider': LabLink(0, {'U': _u, 'R_1': 'R1.R', 'R_2': 'R2.R'}),
  'dc.currentdivider': LabLink(0, {'I': 'J.I', 'R_1': 'R1.R', 'R_2': 'R2.R'}),
  'dc.millman': LabLink(0, {'E_1': 'E1.U', 'E_2': 'E2.U', 'R_1': 'R1.R', 'R_2': 'R2.R', 'R_3': 'R3.R'}),
  'ac.basic/X_L': LabLink(0, {'f': 'U.f', 'L': 'L1.L'}),
  'ac.basic/X_C': LabLink(1, {'f': 'U.f', 'C': 'C1.C'}),
  'ac.rl': LabLink(0, {'U': _u, 'f': 'U.f', 'R': 'R1.R', 'L': 'L1.L'}),
  'ac.rc': LabLink(0, {'U': _u, 'f': 'U.f', 'R': 'R1.R', 'C': 'C1.C'}),
  'ac.rlc': LabLink(0, {'U': _u, 'f': 'U.f', 'R': 'R1.R', 'L': 'L1.L', 'C': 'C1.C'}),
  'tr.rc': LabLink(0, {'U': _u, 'R': 'R1.R', 'C': 'C1.C'}),
  'tr.rl': LabLink(0, {'U': _u, 'R': 'R1.R', 'L': 'L1.L'}),
  'tr.rlc': LabLink(0, {'R': 'R1.R', 'L': 'L1.L', 'C': 'C1.C'}),
  'an.inverting': LabLink(0, {'U_1': 'U1.U', 'R_1': 'R1.R', 'R_2': 'R2.R'}),
  'an.noninverting': LabLink(0, {'U_1': 'U1.U', 'R_1': 'R1.R', 'R_2': 'R2.R'}),
  'an.summing': LabLink(0, {'U_1': 'U1.U', 'U_2': 'U2.U', 'R_1': 'R1.R', 'R_3': 'R3.R', 'R_2': 'R2.R'}),
  'an.ne555': LabLink(0, {'R_1': 'R1.R', 'R_2': 'R2.R', 'C': 'C1.C'}),
  'an.lm317': LabLink(0, {'R_1': 'R1.R', 'R_2': 'R2.R', 'I_a': 'VR.Iadj'}),
  'cp.potentiometer': LabLink(0, {'U': _u, 'k': 'RP1.k'}),
  'sn.optical': LabLink(0, {'R_F': 'RF.R'}),
};
