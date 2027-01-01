import '../core/antennas.dart';
import 'compact.dart';
import 'kit.dart';

const _o = Offset(292, 162);

/// Диаграма на излъчване; [f] е нормирано поле, 0 е нагоре.
void _pat(Pen s, double Function(double a) f, {Offset o = _o, double r = 72, Color c = C.teal, String? name}) {
  for (final k in [1.0, .5]) {
    s.circle(o, r * k, C.line);
  }
  s.line(o - Offset(r, 0), o + Offset(r, 0), C.line);
  s.line(o - Offset(0, r), o + Offset(0, r), C.line);
  s.poly([for (var i = 0; i <= 360; i++) o + Offset(sin(i * pi / 180), -cos(i * pi / 180)) * (r * f(i * pi / 180).abs().clamp(0.0, 1.0))], c, w: 2.4);
  if (name != null) s.mid(name, o + Offset(0, r + 16), c: C.dim, size: 11);
}

/// Вълни, които се отдалечават.
void _emit(Pen s, Offset o, {double r0 = 10, double r1 = 70, double a0 = 0, double a1 = 2 * pi, Color c = C.teal}) {
  for (var i = 0; i < 4; i++) {
    final u = (s.t * .35 + i / 4) % 1, r = r0 + (r1 - r0) * u;
    s.poly(
      [for (var k = 0; k <= 40; k++) o + Offset(cos(a0 + (a1 - a0) * k / 40), -sin(a0 + (a1 - a0) * k / 40)) * r],
      c.withValues(alpha: .6 * (1 - u)),
      w: 1.6,
    );
  }
}

Entry _ln(
  String id,
  Level l,
  String name,
  String descr,
  String cond,
  String src,
  String formula,
  String ps,
  String os,
  void Function(Pen) draw, {
  String? limits,
  String tags = '',
  Map<String, double Function(Vals v)> fn = const {},
  Map<String, DomainRule> domains = const {},
}) => en(
  'ln.$id',
  Cat.links,
  l,
  name,
  descr,
  cond,
  limits: limits,
  src: src,
  formula: formula,
  tags: tags,
  demos: [sc(ps, os, fn: fn, domains: domains, draw: draw)],
);

const _f = 'f|честота|frequency|MHz';

final v31Antennas = <Entry>[
  _ln(
    'monopole',
    Level.university,
    'Четвъртвълнов монопол|Quarter-wave monopole',
    'Вертикален прът над проводяща земя. Земята действа като огледало и прътът работи като половин дипол.|A vertical rod above conducting ground. The ground acts as a mirror and the rod works like half a dipole.',
    'Тънък прът над безкрайна идеално проводяща равнина.|A thin rod above an infinite perfectly conducting plane.',
    'balanis',
    r'l = k \frac{λ}{4}',
    '''
      $_f|145|1|3000|log
      k|скъсяване|shortening factor||0.95|0.8|1''',
    r'''
      λ|дължина на вълната|wavelength|m|\frac{c}{f}
      l|дължина на пръта|rod length|m|\frac{k c}{4 f}
      R|съпротивление на излъчване|radiation resistance|Ω|\frac{73.13}{2}
      G|усилване спрямо изотропна|gain over isotropic|dB|10 \lg(2 · 1.641)''',
    (s) {
      s.line(const Offset(30, 220), const Offset(180, 220), C.steel, 4);
      s.line(const Offset(105, 216), const Offset(105, 116), C.orange, 4);
      s.line(const Offset(105, 224), const Offset(105, 262), C.orange.withValues(alpha: .3), 3, true);
      s.poly([for (var i = 0; i <= 50; i++) Offset(105 + 30 * cos(pi / 2 * i / 50) * sin(4 * s.t), 216 - 2.0 * i)], C.yellow);
      _emit(s, const Offset(105, 216), a1: pi, r1: 80);
      s.dim(const Offset(62, 216), const Offset(62, 116), 'l');
      _pat(s, (a) => cos(a) < -1e-9 ? 0 : dipole(a), name: tr('вертикален разрез', 'vertical cut'));
      vals(s, ['l', 'R', 'G']);
    },
    limits: 'При малка или лошо проводяща площ съпротивлението, лъчът и загубите се променят.|With a small or poor ground the resistance, beam and losses change.',
    tags: 'антена камшик земя GP monopole whip',
  ),
  _ln(
    'foldeddipole',
    Level.university,
    'Сгънат дипол|Folded dipole',
    'Два успоредни проводника, свързани в краищата. Токът се дели между тях и съпротивлението става четири пъти по-голямо.|Two parallel conductors joined at the ends. The current splits between them, so the resistance becomes four times larger.',
    'Еднакви близки проводници, половин вълна, свободно пространство.|Equal close conductors, half a wavelength, free space.',
    'balanis',
    r'R = n^2 R_d',
    '''
      $_f|100|1|3000|log
      n|успоредни проводника|parallel conductors||2|1|4|int
      k|скъсяване|shortening factor||0.95|0.8|1
      Z_0|импеданс на линията|line impedance|Ω|300|50|600''',
    r'''
      l|дължина|length|m|\frac{k c}{2 f}
      R|входно съпротивление|input resistance|Ω|73.13 n^2
      Γ|отразена част от напрежението|reflected voltage fraction||¦\frac{R - Z_0}{R + Z_0}¦
      S|КСВ|SWR||\frac{1 + Γ}{1 - Γ}''',
    (s) {
      final n = s['n'].round();
      for (var i = 0; i < n; i++) {
        final y = 150.0 - 14 * i;
        s.line(Offset(30, y), Offset(i == 0 ? 98 : 180, y), C.orange, 3);
        if (i == 0) s.line(Offset(112, y), Offset(180, y), C.orange, 3);
        final u = .5 + .5 * sin(4 * s.t);
        for (var q = 0; q < 5; q++) {
          s.circle(Offset(42 + 126 * (q + u) / 5, y), 2 + 2.4 * sin(pi * (q + u) / 5), C.yellow, fill: true);
        }
      }
      s.line(const Offset(30, 150), Offset(30, 150.0 - 14 * (n - 1)), C.orange, 3);
      s.line(const Offset(180, 150), Offset(180, 150.0 - 14 * (n - 1)), C.orange, 3);
      s.line(const Offset(98, 150), const Offset(98, 200), C.steel, 2);
      s.line(const Offset(112, 150), const Offset(112, 200), C.steel, 2);
      s.mid('Z₀', const Offset(105, 212), c: C.steel);
      s.dim(const Offset(30, 236), const Offset(180, 236), 'l');
      _pat(s, (a) => dipole(a - pi / 2), name: tr('в равнината на проводниците', 'plane of the wires'));
      vals(s, ['R', 'S', 'l']);
    },
    limits: 'Различна дебелина на проводниците или близка земя дават друга стойност.|Different wire diameters or nearby ground give another value.',
    tags: 'антена телевизия folded',
  ),
  _ln(
    'loop',
    Level.advanced,
    'Рамкова антена|Loop antenna',
    'Малката рамка усеща магнитното поле и не приема по оста си. Рамка с обиколка една вълна излъчва точно по оста.|A small loop senses the magnetic field and is deaf along its axis. A loop one wavelength around radiates along the axis.',
    'Малка кръгла рамка с равномерен ток: обиколката е под λ/10.|Small circular loop with uniform current: circumference below λ/10.',
    'balanis',
    r'R = 20 π^2 N^2 (\frac{C}{λ})^4',
    '''
      $_f|7|0.5|30|log
      D|диаметър|diameter|m|1|0.1|1.3
      N|навивки|turns||1|1|10|int''',
    r'''
      k|обиколка в дължини на вълната|circumference in wavelengths||\frac{π D f}{c}
      R|съпротивление на излъчване|radiation resistance|Ω|20 π^2 N^2 k^4
      G|насоченост|directivity|dB|10 \lg 1.5''',
    (s) {
      s.poly(
        [for (var i = 0; i <= 60; i++) const Offset(100, 160) + Offset(22 * cos(2 * pi * i / 60 - 1.4), 56 * sin(2 * pi * i / 60 - 1.4))],
        C.orange,
        w: 4,
      );
      s.line(const Offset(40, 160), const Offset(170, 160), C.dim, 1, true);
      final a = 4 * s.t;
      for (final x in [-26.0, 0.0, 26.0]) {
        s.arrow(Offset(100 - 24 * sin(a), 160 + x), Offset(100 + 24 * sin(a), 160 + x), C.violet, w: 2);
      }
      s.mid('B', const Offset(150, 146), c: C.violet);
      if (s['k'] < .1) {
        _pat(s, (t) => sin(t - pi / 2), name: tr('малка рамка: нула по оста', 'small loop: null on the axis'));
      } else {
        s.mid(tr('Извън областта C < λ/10', 'Outside C < λ/10 domain'), const Offset(290, 140), c: C.red);
      }
      vals(s, ['k', 'R']);
    },
    limits: 'При k ≥ 0,1 стойностите R и G не се изчисляват извън областта на малка рамка. Загубите в проводника често са по-големи от R.|At k ≥ 0.1, R and G are not evaluated outside the small-loop approximation. Wire losses are often larger than R.',
    domains: {
      for (final key in ['R', 'G'])
        key: DomainRule(const Tx('Моделът на малка рамка изисква C/λ < 0,1.', 'The small-loop model requires C/λ < 0.1.'), (v, _) => v['k'] < .1),
    },
    tags: 'антена магнитна рамка пеленгатор loop',
  ),
  _ln(
    'ferriterod',
    Level.university,
    'Феритна антена|Ferrite rod antenna',
    'Феритната пръчка събира магнитното поле в бобината. С кондензатор тя се настройва на станцията.|The ferrite rod gathers magnetic field into the coil. A capacitor tunes it to the station.',
    'Поле успоредно на пръчката при θ = 0; μₑ е ефективната проницаемост на пръчката.|Field parallel to the rod at θ = 0; μₑ is the effective permeability of the rod.',
    'balanis',
    r'U = \frac{2 π N A μ_e E Q}{λ} \cos θ',
    '''
      f|честота|frequency|kHz|1000|100|2000
      E|сила на полето|field strength|mV/m|1|0.01|50|log
      N|навивки|turns||60|5|300|int
      d|диаметър на пръчката|rod diameter|mm|10|4|20
      μ_e|ефективна проницаемост|effective permeability||60|1|200
      Q|качествен фактор|quality factor||80|5|300
      θ|завъртане|rotation|°|0|0|90''',
    r'''
      h|действаща височина|effective height|m|2 π N \frac{π d^2}{4} μ_e \frac{f}{c}
      U|напрежение при настройка|voltage when tuned|V|h E Q \cos θ
      R|съпротивление на излъчване|radiation resistance|Ω|20 (N μ_e)^2 (\frac{2 π f}{c})^4 (\frac{π d^2}{4})^2''',
    (s) {
      const o = Offset(105, 160);
      final a = s['θ'], d = Offset(cos(a), -sin(a)), n = Offset(sin(a), cos(a));
      for (var i = -3; i <= 3; i++) {
        final y = 160.0 + i * 24, b = i.abs() <= 1 ? .55 * cos(a) : 0.0;
        s.poly(
          [for (var k = 0; k <= 30; k++) Offset(26 + 158 * k / 30, y - i * 24 * b * exp(-sq((k - 15) / 7)))],
          C.violet.withValues(alpha: .35 + .3 * sin(5 * s.t + i)),
          w: 1.6,
        );
      }
      s.poly([o - d * 58 + n * 7, o + d * 58 + n * 7, o + d * 58 - n * 7, o - d * 58 - n * 7, o - d * 58 + n * 7], C.steel, w: 3);
      for (var i = -5; i <= 5; i++) {
        s.line(o + d * (i * 5.0) + n * 10, o + d * (i * 5.0 + 2) - n * 10, C.orange, 2.2);
      }
      _pat(s, (t) => cos(t - pi / 2), name: tr('чувствителност според θ', 'sensitivity against θ'));
      vals(s, ['U', 'h']);
    },
    limits: 'μₑ зависи от формата на пръчката и е много под μ на ферита. Загубите в сърцевината са включени само чрез Q.|μₑ depends on the rod shape and is far below the ferrite’s μ. Core losses enter only through Q.',
    tags: 'антена приемник средни вълни AM радио',
  ),
  _ln(
    'yagi',
    Level.advanced,
    'Антена Яги–Уда|Yagi–Uda antenna',
    'Само един елемент е захранен. Рефлекторът отзад и директорът отпред се възбуждат от него и събират лъча напред.|Only one element is fed. The reflector behind and the director in front are excited by it and gather the beam forward.',
    'Три тънки дипола λ/2; по-дълъг елемент добавя положително реактивно съпротивление, по-къс – отрицателно.|Three thin λ/2 dipoles; a longer element adds positive reactance, a shorter one negative.',
    'balanis',
    r'\t{Σ} Z_{mn} I_n = U_m',
    '''
      a|рефлектор – вибратор (в λ)|reflector to driven (in λ)||0.2|0.1|0.4
      b|вибратор – директор (в λ)|driven to director (in λ)||0.15|0.1|0.4
      X_1|реактивно на рефлектора|reflector reactance|Ω|40|0|120
      X_3|реактивно на директора|director reactance|Ω|-40|-120|0''',
    '''
      G|усилване спрямо изотропна|gain over isotropic|dB|=
      F|напред спрямо назад|front to back|dB|=
      R|входно съпротивление|input resistance|Ω|=''',
    (s) {
      final y = _yg(s.v), k = 150.0, x = [70.0, 70 + k * s['a'], 70 + k * (s['a'] + s['b'])];
      s.line(Offset(x[0] - 12, 162), Offset(x[2] + 12, 162), C.steel, 3);
      for (final (i, h) in [56 + s['X_1'] * .08, 54.0, 54 + s['X_3'] * .08].indexed) {
        s.line(Offset(x[i], 162 - h), Offset(x[i], 162 + h), i == 1 ? C.orange : C.blue, 4);
      }
      s.circle(Offset(x[1], 162), 5, C.yellow, fill: true);
      _emit(s, Offset(x[2] + 6, 162), a0: -.5, a1: .5, r1: 46);
      var m = 0.0;
      for (var i = 0; i <= 90; i++) {
        m = max(m, y.field(i * pi / 90));
      }
      _pat(s, (t) => y.field(t - pi / 2) / m, name: tr('напречно на елементите', 'across the elements'));
      vals(s, ['G', 'F', 'R']);
    },
    fn: {'G': (v) => 10 * log(_yg(v).gain) / ln10, 'F': (v) => 10 * log(_yg(v).front) / ln10, 'R': (v) => _yg(v).r},
    limits: 'Връзката между дължина и реактивно съпротивление зависи от дебелината на елементите и не се изчислява тук.|The link between length and reactance depends on element thickness and is not computed here.',
    tags: 'антена телевизия рефлектор директор',
  ),
  _ln(
    'logperiodic',
    Level.advanced,
    'Логопериодична антена|Log-periodic antenna',
    'Всеки следващ дипол е по-къс с един и същ множител. При дадена честота работят само тези около половин вълна.|Each next dipole is shorter by the same factor. At any frequency only those near half a wavelength are active.',
    'Постоянни τ и σ; броят е по метода на Карел.|Constant τ and σ; the count follows Carrel’s method.',
    'balanis',
    r'τ = \frac{l_{n+1}}{l_n},  σ = \frac{d_n}{2 l_n}',
    '''
      f_1|най-ниска честота|lowest frequency|MHz|200|10|1000
      f_2|най-висока честота|highest frequency|MHz|600|200|3000
      τ|отношение на дължините|length ratio||0.88|0.76|0.97
      σ|относително разстояние|relative spacing||0.15|0.04|0.22
      f|работна честота|operating frequency|MHz|350|10|3000''',
    r'''
      α|половин ъгъл на антената|half-angle of the antenna|°|\arctan \frac{1 - τ}{4 σ}
      B|проектна лента|design bandwidth||\frac{f_2}{f_1} (1.1 + 7.7 (1 - τ)^2 \frac{4 σ}{1 - τ})
      N|нужни елементи|elements needed||1 + \frac{\ln B}{\ln \frac{1}{τ}}
      l_1|най-дълъг елемент|longest element|m|\frac{c}{2 f_1}
      l|активен елемент|active element|m|\frac{c}{2 f}''',
    (s) {
      final n = min(26, s['N'].ceil()), ta = s['τ'];
      var tot = 0.0, l = s['l_1'];
      for (var i = 0; i < n - 1; i++) {
        tot += 2 * s['σ'] * l;
        l *= ta;
      }
      final k = min(270 / max(tot, 1e-9), 160 / s['l_1']);
      var x = 200 - tot * k / 2;
      l = s['l_1'];
      s.line(Offset(x - 8, 164), Offset(x + tot * k + 14, 164), C.steel, 3);
      for (var i = 0; i < n; i++) {
        final a = exp(-sq(log(l / s['l']) / .16));
        s.line(Offset(x, 164 - l * k / 2), Offset(x, 164 + l * k / 2), Color.lerp(C.blue, C.yellow, a)!, 2 + 3 * a);
        if (a > .5) _emit(s, Offset(x, 164), r1: 40, a0: -.6, a1: .6, c: C.yellow);
        x += 2 * s['σ'] * l * k;
        l *= ta;
      }
      s.arrow(const Offset(330, 250), const Offset(384, 250), C.teal, label: '');
      vals(s, ['N', 'α', 'l_1']);
    },
    limits: 'Лъчът е към късите елементи. Усилването и импедансът искат таблици или електромагнитен модел.|The beam points to the short elements. Gain and impedance need tables or an electromagnetic model.',
    tags: 'антена широколентова LPDA',
  ),
  _ln(
    'patch',
    Level.advanced,
    'Микролентова антена|Microstrip patch antenna',
    'Метален правоъгълник върху изолатор над метална плоскост. Полето излиза от двата му края и антената изглежда малко по-дълга.|A metal rectangle on an insulator above a metal plane. The field spills from two edges, so the antenna looks slightly longer.',
    'Правоъгълна площадка, тънък изолатор и основен режим.|Rectangular patch, thin substrate and the dominant mode.',
    'balanis',
    r'L = \frac{c}{2 f \sqrt{ε_e}} - 2 ΔL',
    '''
      f|честота|frequency|GHz|2.45|0.5|30
      ε|диелектрична проницаемост|dielectric constant||4.4|1.1|12
      h|дебелина на изолатора|substrate thickness|mm|1.6|0.1|3''',
    r'''
      W|широчина|width|m|\frac{c}{2 f} \sqrt{\frac{2}{ε + 1}}
      ε_e|действаща проницаемост|effective constant||\frac{ε + 1}{2} + \frac{ε - 1}{2 \sqrt{1 + \frac{12 h}{W}}}
      ΔL|привидно удължаване|apparent extension|m|0.412 h \frac{(ε_e + 0.3) (\frac{W}{h} + 0.264)}{(ε_e - 0.258) (\frac{W}{h} + 0.8)}
      L|дължина|length|m|\frac{c}{2 f \sqrt{ε_e}} - 2 ΔL''',
    (s) {
      s.rect(const Rect.fromLTWH(24, 206, 160, 16), C.green, fill: true, round: 0);
      s.line(const Offset(24, 224), const Offset(184, 224), C.steel, 4);
      s.line(const Offset(58, 204), const Offset(150, 204), C.orange, 5);
      for (final (x, d) in [(58.0, -1), (150.0, 1)]) {
        for (var i = 0; i < 3; i++) {
          s.arrow(Offset(x, 203), Offset(x + d * (8.0 + 7 * i), 221), C.violet.withValues(alpha: .4 + .5 * sq(sin(4 * s.t))), w: 1.4);
        }
      }
      final k = 74 / max(s['W'], s['L']);
      s.rect(Rect.fromCenter(center: const Offset(104, 132), width: s['L'] * k, height: s['W'] * k), C.orange, fill: true, round: 2);
      s.mid('L × W', const Offset(104, 132), c: C.bg, bold: true);
      _pat(s, (a) => cos(a) <= 0 ? 0 : cos(a), name: tr('приблизително, нагоре', 'approximate, upwards'));
      vals(s, ['L', 'W', 'ε_e']);
    },
    limits: 'Важи при h много по-малко от λ. Точната честота зависи от захранването и размера на основата.|Valid when h is much less than λ. The exact frequency depends on the feed and ground size.',
    tags: 'patch антена печатна платка GPS',
  ),
  _ln(
    'ifa',
    Level.advanced,
    'Инвертирана F антена|Inverted-F antenna',
    'Четвъртвълнов проводник, прегънат успоредно на масата. Мястото на захранването настройва съпротивлението.|A quarter-wave conductor bent parallel to the ground. The feed position sets the resistance.',
    'Първо приближение: височината и дължината дават общо λ/4.|First estimate: height and length together make λ/4.',
    'balanis',
    r'L + H = \frac{λ}{4 \sqrt{ε_e}}',
    '''
      f|честота|frequency|GHz|2.45|0.4|6
      H|височина|height|mm|5|1|12
      ε_e|действаща проницаемост|effective permittivity||1.5|1|4''',
    r'''
      λ_g|дължина на вълната в антената|wavelength in the antenna|m|\frac{c}{f \sqrt{ε_e}}
      L|хоризонтална част|horizontal part|m|\frac{c}{4 f \sqrt{ε_e}} - H
      l|обща дължина|total length|m|L + H''',
    (s) {
      s.rect(const Rect.fromLTWH(60, 190, 280, 60), C.steel, fill: true, round: 3);
      s.mid(tr('маса', 'ground'), const Offset(200, 222), c: C.bg);
      s.line(const Offset(90, 190), const Offset(90, 120), C.orange, 6);
      s.line(const Offset(90, 120), const Offset(310, 120), C.orange, 6);
      s.line(const Offset(130, 120), const Offset(130, 180), C.yellow, 5);
      s.circle(const Offset(130, 184), 5, C.yellow, fill: true);
      s.poly([for (var i = 0; i <= 60; i++) Offset(90 + 220.0 * i / 60, 112 - 26 * sin(pi / 2 * i / 60) * sin(4 * s.t).abs())], C.violet);
      s.mid('u', const Offset(322, 96), c: C.violet);
      s.dim(const Offset(90, 140), const Offset(310, 140), 'L');
      s.dim(const Offset(70, 190), const Offset(70, 120), 'H');
      vals(s, ['L', 'λ_g'], at: const Offset(12, 10));
    },
    limits: 'Настройката зависи от корпуса, батерията и ръката. Окончателният размер се намира с измерване или електромагнитен модел.|Tuning depends on the case, battery and hand. The final size needs measurement or an electromagnetic model.',
    tags: 'антена телефон PIFA IFA Bluetooth',
  ),
  _ln(
    'horn',
    Level.advanced,
    'Рупорна антена|Horn antenna',
    'Вълноводът се разширява плавно и вълната излиза в свободното пространство почти без отражение.|The waveguide widens gradually, so the wave enters free space almost without reflection.',
    'Пирамидален рупор с най-добра дължина: ефективност около 0,51.|Pyramidal horn of optimum length: efficiency about 0.51.',
    'balanis',
    r'G = \frac{4 π}{λ^2} η A B',
    '''
      f|честота|frequency|GHz|10|1|40
      A|широчина на отвора|aperture width|mm|150|30|500
      B|височина на отвора|aperture height|mm|110|20|400
      η|ефективност на отвора|aperture efficiency||0.51|0.3|0.8''',
    r'''
      λ|дължина на вълната|wavelength|m|\frac{c}{f}
      G|усилване|gain|dB|10 \lg \frac{4 π η A B}{λ^2}
      R_H|дължина в равнина H|length in the H plane|m|\frac{A^2}{3 λ}
      R_E|дължина в равнина E|length in the E plane|m|\frac{B^2}{2 λ}''',
    (s) {
      const x0 = 90.0, x1 = 210.0;
      s.poly(const [Offset(30, 148), Offset(x0, 148), Offset(x1, 96)], C.steel, w: 4);
      s.poly(const [Offset(30, 172), Offset(x0, 172), Offset(x1, 224)], C.steel, w: 4);
      for (var i = 0; i < 12; i++) {
        final x = 30 + ((s.t * 40 + i * 30) % 350), c = C.teal.withValues(alpha: x > 330 ? .25 : .8);
        if (x < x0) {
          s.line(Offset(x, 150), Offset(x, 170), c, 2);
        } else {
          final h = 12 + (x - x0) * 52 / 120, m = min(h, 64.0) + max(0.0, x - x1) * .22, b = (x - x0) * .08;
          s.poly([for (var k = -10; k <= 10; k++) Offset(x - b * sq(k / 10), 160 + m * k / 10)], c);
        }
      }
      vals(s, ['G', 'R_H', 'R_E']);
    },
    limits: 'По-къс рупор от оптималния има по-малка ефективност, защото фазата в отвора се изкривява.|A horn shorter than optimum is less efficient because the phase across the aperture is curved.',
    tags: 'антена вълновод рупор микровълни',
  ),
  _ln(
    'parabolic',
    Level.university,
    'Параболична антена|Parabolic antenna',
    'Огледалото превръща вълната от фокуса в успореден лъч. По-голяма чиния дава по-тесен и по-силен лъч.|The reflector turns the wave from its focus into a parallel beam. A larger dish gives a narrower and stronger beam.',
    'Диаметърът е много по-голям от вълната.|The diameter is much larger than the wavelength.',
    'balanis',
    r'G = η (\frac{π D}{λ})^2',
    '''
      f|честота|frequency|GHz|12|0.5|60
      D|диаметър|diameter|m|0.8|0.3|10
      η|ефективност|efficiency||0.6|0.2|0.9
      F|фокусно разстояние|focal length|m|0.32|0.1|4''',
    r'''
      G|усилване спрямо изотропна|gain over isotropic|dB|10 \lg(η (\frac{π D f}{c})^2)
      β|ширина на лъча (приблизително)|beamwidth (approximate)|°|\frac{70 π c}{180 D f}
      h|дълбочина на чинията|dish depth|m|\frac{D^2}{16 F}
      ψ|ъгъл към ръба|angle to the rim|°|2 \arctan \frac{D}{4 F}''',
    (s) {
      final k = 130 / s['D'], f = s['F'] * k;
      double x(double y) => 70 + y * y / (4 * f);
      s.poly([for (var i = -30; i <= 30; i++) Offset(x(65.0 * i / 30), 162 + 65.0 * i / 30)], C.steel, w: 5);
      final p = Offset(70 + f, 162);
      for (final y in [-54.0, -30.0, 30.0, 54.0]) {
        final q = Offset(x(y), 162 + y), a = (q - p).distance, b = 385 - q.dx;
        s.line(p, q, C.orange.withValues(alpha: .4), 1.4);
        s.line(q, Offset(385, q.dy), C.orange.withValues(alpha: .4), 1.4);
        for (var i = 0; i < 6; i++) {
          final d = (s.t * 60 + i * 70) % 420;
          s.circle(d < a ? Offset.lerp(p, q, d / a)! : Offset(q.dx + min(d - a, b), q.dy), 3, C.yellow, fill: true);
        }
      }
      s.rect(Rect.fromCenter(center: p, width: 12, height: 14), C.violet, fill: true, round: 3);
      vals(s, ['G', 'β', 'h']);
    },
    limits:
        'Коефициентът 70 е обичайна стойност; тя зависи от осветяването на ръба.|The factor 70 is a typical value; it depends on edge illumination.',
    tags: 'чиния сателит радар усилване dish',
  ),
  _ln(
    'lens',
    Level.advanced,
    'Лещова антена|Lens antenna',
    'Изолатор забавя средата на вълната и я изравнява с краищата. От фокуса излиза успореден лъч.|A dielectric delays the middle of the wave to match the edges. A parallel beam leaves from the focus.',
    'Изпъкнала (хиперболична) страна към фокуса, плоска навън, без отражения.|Convex (hyperbolic) side toward the focus, flat side outward, no reflections.',
    'balanis',
    r'r = \frac{(n - 1) F}{n \cos θ - 1}',
    '''
      n|показател на пречупване|refractive index||1.6|1.2|3.5
      D|диаметър|diameter|mm|100|20|300
      F|фокусно разстояние|focal length|mm|100|40|500
      f|честота|frequency|GHz|30|5|100''',
    r'''
      T|дебелина в средата|centre thickness|m|\frac{1}{n + 1} (\sqrt{F^2 + \frac{(n + 1) D^2}{4 (n - 1)}} - F)
      G|най-голямо усилване|largest gain|dB|20 \lg \frac{π D f}{c}
      ρ|отразена мощност от една повърхност|power reflected by one surface|%|100 (\frac{n - 1}{n + 1})^2''',
    (s) {
      final k = min(130 / s['D'], 150 / (s['F'] + s['T'])), n = s['n'], xf = 60.0, v = xf + s['F'] * k, h = s['D'] * k / 2, back = v + s['T'] * k;
      double sx(double y) {
        final a = s['F'] * k, b = n * n - 1, c = 2 * a * (n - 1), q = y * y;
        return v + (-c + sqrt(c * c + 4 * b * q)) / (2 * b);
      }

      s.poly(
        [
          for (var i = -20; i <= 20; i++) Offset(sx(h * i / 20), 162 + h * i / 20),
          Offset(back, 162 + h),
          Offset(back, 162 - h),
          Offset(sx(-h), 162 - h),
        ],
        C.blue,
        w: 2.5,
      );
      for (var i = -4; i <= 4; i++) {
        final y = h * i / 4.4, a = Offset(xf, 162), b = Offset(sx(y), 162 + y);
        s.line(a, b, C.orange.withValues(alpha: .4), 1.3);
        s.line(b, Offset(385, b.dy), C.orange.withValues(alpha: .4), 1.3);
        final l1 = (b - a).distance, l2 = (back - b.dx) * n;
        for (var w = 0; w < 7; w++) {
          final d = (s.t * 50 + w * 64) % 448;
          final p = d < l1 ? Offset.lerp(a, b, d / l1)! : (d < l1 + l2 ? Offset(b.dx + (d - l1) / n, b.dy) : Offset(back + d - l1 - l2, b.dy));
          if (p.dx < 386) s.circle(p, 2.6, C.yellow, fill: true);
        }
      }
      s.circle(Offset(xf, 162), 5, C.violet, fill: true);
      vals(s, ['T', 'G', 'ρ']);
    },
    limits: 'Усилването е за равномерно осветен отвор без загуби; реалното е по-ниско.|The gain is for a uniformly lit lossless aperture; the real one is lower.',
    tags: 'антена диелектрик леща радар микровълни',
  ),
  _ln(
    'slot',
    Level.advanced,
    'Процепна антена|Slot antenna',
    'Тесен процеп в метална плоча излъчва като дипол със същата форма, но електричното и магнитното поле са разменени.|A narrow slot in a metal sheet radiates like a dipole of the same shape, with electric and magnetic fields swapped.',
    'Безкрайна тънка плоча, процеп λ/2 и излъчване от двете страни.|Infinite thin sheet, a λ/2 slot, radiating on both sides.',
    'balanis',
    r'Z_s Z_d = \frac{η_0^2}{4}',
    '''
      f|честота|frequency|GHz|3|0.1|30
      R|съпротивление на дипола|dipole resistance|Ω|73|30|120
      X|реактивно на дипола|dipole reactance|Ω|42.5|-60|100''',
    r'''
      l|дължина на процепа|slot length|m|\frac{c}{2 f}
      R_s|съпротивление на процепа|slot resistance|Ω|\frac{(μ_0 c)^2 R}{4 (R^2 + X^2)}
      X_s|реактивно на процепа|slot reactance|Ω|-\frac{(μ_0 c)^2 X}{4 (R^2 + X^2)}
      Z|пълно съпротивление|impedance magnitude|Ω|\sqrt{R_s^2 + X_s^2}''',
    (s) {
      s.rect(const Rect.fromLTWH(30, 84, 150, 156), C.steel, fill: true, round: 3);
      s.rect(const Rect.fromLTWH(98, 112, 14, 100), C.bg, fill: true, round: 0);
      final a = sin(4 * s.t);
      for (var i = 1; i < 8; i++) {
        final y = 112 + 100.0 * i / 8, m = 12 * sin(pi * i / 8) * a;
        s.arrow(Offset(105 - m, y), Offset(105 + m, y), C.yellow, w: 2);
      }
      s.mid('E', const Offset(76, 162), c: C.bg, bold: true);
      s.dim(const Offset(136, 212), const Offset(136, 112), 'l', c: C.bg);
      _pat(s, dipole, name: tr('по дължината на процепа', 'along the slot'));
      vals(s, ['R_s', 'X_s', 'l']);
    },
    limits: 'При крайна плоча или кухина отзад импедансът се променя.|A finite sheet or a cavity behind changes the impedance.',
    tags: 'процеп Бабине Букер дуалност slot',
  ),
  _ln(
    'helical',
    Level.advanced,
    'Спирална антена|Helical antenna',
    'Когато една навивка е около една вълна, спиралата излъчва по оста си с кръгова поляризация.|When one turn is about one wavelength, the helix radiates along its axis with circular polarisation.',
    'Осев режим: обиколка 3/4–4/3 λ, наклон 12°–14°, поне 3 навивки.|Axial mode: circumference 3/4–4/3 λ, pitch 12°–14°, at least 3 turns.',
    'balanis',
    r'D = 15 N \frac{C^2 S}{λ^3}',
    '''
      f|честота|frequency|MHz|1200|100|5000
      C|обиколка (в λ)|circumference (in λ)||1|0.75|1.33
      α|наклон|pitch angle|°|13|12|14
      N|навивки|turns||8|3|20|int''',
    r'''
      S|стъпка (в λ)|spacing (in λ)||C \tan α
      d|диаметър|diameter|m|\frac{C c}{π f}
      D|насоченост|directivity|dB|10 \lg(15 N C^2 S)
      β|ширина на лъча|beamwidth|°|\frac{52 π}{180 C \sqrt{N S}}
      R|входно съпротивление|input resistance|Ω|140 C
      A|осово отношение|axial ratio||\frac{2 N + 1}{2 N}''',
    (s) {
      s.line(const Offset(40, 100), const Offset(40, 224), C.steel, 5);
      final n = s['N'].round(), w = min(170.0, n * 22.0);
      s.poly([for (var i = 0; i <= n * 40; i++) Offset(44 + w * i / (n * 40), 162 - 30 * cos(2 * pi * i / 40))], C.orange, w: 2.6);
      for (var i = 0; i < 40; i++) {
        final x = 50 + w + 4.0 * i, a = i * .32 - 5 * s.t;
        if (x < 380) s.line(Offset(x, 162), Offset(x, 162 - 26 * cos(a)), Color.lerp(C.teal, C.violet, .5 + .5 * sin(a))!, 2);
      }
      vals(s, ['D', 'β', 'R']);
    },
    limits: 'Това са опитни формули на Краус. Когато спиралата е много по-малка от вълната, тя излъчва настрани и поляризацията обикновено не е кръгова.|These are Kraus’s empirical formulas. A helix much smaller than the wavelength radiates sideways and is usually not circularly polarised.',
    tags: 'антена helix кръгова поляризация сателит',
  ),
  _ln(
    'turnstile',
    Level.advanced,
    'Турникетна антена|Turnstile antenna',
    'Два кръстосани дипола се захранват с фазова разлика 90°. В равнината им излъчването е почти еднакво във всички посоки.|Two crossed dipoles are fed 90° apart. In their plane the radiation is nearly equal in all directions.',
    'Еднакви токове и полувълнови диполи.|Equal currents and half-wave dipoles.',
    'balanis',
    r'U = f_1^2 + f_2^2 + 2 f_1 f_2 \cos δ',
    '''
      δ|фазова разлика|phase difference|°|90|0|180
      φ|посока|direction|°|30|1|89''',
    r'''
      f_1|първи дипол|first dipole||\frac{\cos(\frac{π}{2} \cos φ)}{\sin φ}
      f_2|втори дипол|second dipole||\frac{\cos(\frac{π}{2} \sin φ)}{\cos φ}
      E|поле в тази посока|field in this direction||\sqrt{f_1^2 + f_2^2 + 2 f_1 f_2 \cos δ}''',
    (s) {
      const o = Offset(105, 162);
      for (final (a, c, p) in [(0.0, C.orange, 0.0), (pi / 2, C.blue, s['δ'])]) {
        final d = Offset(cos(a), -sin(a));
        s.line(o - d * 58, o - d * 5, c, 4);
        s.line(o + d * 5, o + d * 58, c, 4);
        final m = cos(4 * s.t - p);
        s.arrow(o - d * (24 * m), o + d * (24 * m), C.yellow, w: 2);
      }
      final e = Offset(cos(4 * s.t), -cos(4 * s.t - s['δ'])) * 40;
      s.arrow(o, o + e, C.green, label: 'E');
      double f(double a) => sqrt(max(0, sq(dipole(a)) + sq(dipole(a + pi / 2)) + 2 * dipole(a) * dipole(a + pi / 2) * cos(s['δ'])));
      _pat(s, (a) => f(a + pi / 2) / 1.45, name: tr('в равнината на диполите', 'plane of the dipoles'));
      vals(s, ['E', 'f_1', 'f_2']);
    },
    limits: 'Нагоре поляризацията е кръгова, а в равнината на диполите – линейна.|Straight up the polarisation is circular; in the plane of the dipoles it is linear.',
    tags: 'антена кръстосани диполи квадратура сателит',
  ),
  _ln(
    'biconical',
    Level.advanced,
    'Биконична антена|Biconical antenna',
    'Два конуса с допрени върхове. Формата им е еднаква във всеки мащаб, затова работят в широка лента.|Two cones tip to tip. Their shape is the same at every scale, so they work over a wide band.',
    'Безкрайни конуси; при крайна дължина – над честотата, при която конусът е λ/4.|Infinite cones; for finite length, above the frequency where a cone is λ/4 long.',
    'balanis',
    r'Z = \frac{η_0}{π} \ln \cot \frac{θ}{2}',
    '''
      θ|половин ъгъл на конуса|cone half-angle|°|47|2|80
      l|дължина на конуса|cone length|m|0.5|0.05|3
      Z_0|импеданс на линията|line impedance|Ω|50|50|600''',
    r'''
      Z|вълново съпротивление|characteristic impedance|Ω|\frac{μ_0 c}{π} \ln(\cot \frac{θ}{2})
      f_1|най-ниска честота (приблизително)|lowest frequency (approximate)|Hz|\frac{c}{4 l}
      Γ|отразена част|reflected fraction||¦\frac{Z - Z_0}{Z + Z_0}¦''',
    (s) {
      const o = Offset(200, 164);
      final a = s['θ'];
      for (final d in [-1.0, 1.0]) {
        s.poly([o, o + Offset(84 * sin(a), 84 * d * cos(a)), o + Offset(-84 * sin(a), 84 * d * cos(a)), o], C.orange, w: 3);
      }
      for (final q in [0.0, pi]) {
        _emit(s, o, a0: q - pi / 2 + a, a1: q + pi / 2 - a, r1: 120);
      }
      s.circle(o, 4, C.yellow, fill: true);
      vals(s, ['Z', 'f_1', 'Γ'], at: const Offset(12, 10));
    },
    limits: 'Крайните конуси отразяват от краищата и импедансът се колебае около Z.|Finite cones reflect from their ends, so the impedance swings around Z.',
    tags: 'антена широколентова измерване EMC',
  ),
  _ln(
    'discone',
    Level.university,
    'Дискоконусна антена|Discone antenna',
    'Диск над конус с обща точка на захранване. Приема еднакво от всички страни в много широка лента.|A disc above a cone with a common feed point. It receives equally from all sides over a very wide band.',
    'Първо приближение: конус с дължина λ/4 при най-ниската честота; дискът е 0,7 от основата.|First estimate: cone side λ/4 at the lowest frequency; the disc is 0.7 of the base.',
    'balanis',
    r'l = \frac{c}{4 f_1}',
    '''
      f_1|най-ниска честота|lowest frequency|MHz|100|20|2000
      θ|половин ъгъл на конуса|cone half-angle|°|30|12|45''',
    r'''
      l|страна на конуса|cone side|m|\frac{c}{4 f_1}
      C|основа на конуса|cone base|m|2 l \sin θ
      D|диск|disc|m|0.7 C
      Z|съпротивление (безкраен конус)|impedance (infinite cone)|Ω|\frac{μ_0 c}{2 π} \ln(\cot \frac{θ}{2})''',
    (s) {
      const o = Offset(200, 112);
      final a = s['θ'], l = 130.0, w = l * sin(a);
      s.line(o - Offset(.7 * w, 4), o + Offset(.7 * w, -4), C.blue, 5);
      s.poly([o + const Offset(0, 4), o + Offset(w, 4 + l * cos(a)), o + Offset(-w, 4 + l * cos(a)), o + const Offset(0, 4)], C.orange, w: 3);
      _emit(s, o, a0: -.7, a1: .35, r1: 150);
      _emit(s, o, a0: pi - .35, a1: pi + .7, r1: 150);
      s.circle(o, 4, C.yellow, fill: true);
      vals(s, ['l', 'C', 'D'], at: const Offset(12, 10));
    },
    limits: 'При високи честоти лъчът се навежда към конуса. Окончателните размери се настройват с измерване.|At high frequencies the beam tilts toward the cone. Final sizes are adjusted by measurement.',
    tags: 'антена скенер широколентова discone',
  ),
  _ln(
    'rhombic',
    Level.advanced,
    'Ромбична антена|Rhombic antenna',
    'Вълната минава веднъж по четирите дълги проводника и се поглъща в края. Лъчите на страните се събират напред.|The wave travels once along four long wires and is absorbed at the end. The beams of the sides add up forward.',
    'Идеална земя, без загуби и пълно съгласуване; най-голямо поле под ъгъл β.|Perfect ground, no losses and full matching; maximum field at elevation β.',
    'balanis',
    r'h = \frac{λ}{4 \sin β},  l = \frac{λ}{2 \sin^2 β}',
    '''
      $_f|15|3|30
      β|ъгъл над хоризонта|elevation angle|°|14|5|35''',
    r'''
      λ|дължина на вълната|wavelength|m|\frac{c}{f}
      h|височина|height|m|\frac{c}{4 f \sin β}
      l|страна на ромба|side of the rhombus|m|\frac{c}{2 f (\sin β)^2}
      φ|половината тъп ъгъл|half of the obtuse angle|°|\frac{π}{2} - β''',
    (s) {
      final b = s['β'], w = 130 * cos(b), h = 130 * sin(b) + 14;
      final p = [Offset(200 - w, 160), Offset(200, 160 - h), Offset(200 + w, 160), Offset(200, 160 + h)];
      for (final i in [1, 3]) {
        s.line(p[0], p[i], C.orange, 3);
        s.line(p[i], p[2], C.orange, 3);
        for (var k = 0; k < 10; k++) {
          final u = (s.t * .35 + k / 10) % 1 * 2;
          s.circle(u < 1 ? Offset.lerp(p[0], p[i], u)! : Offset.lerp(p[i], p[2], u - 1)!, 3, i == 1 ? C.yellow : C.blue, fill: true);
        }
      }
      s.rect(Rect.fromCenter(center: p[2], width: 12, height: 26), C.red, fill: true, round: 3);
      s.mid('R', p[2] + const Offset(16, 0), c: C.red);
      s.circle(p[0], 9, C.teal, w: 2);
      s.arrow(const Offset(150, 262), const Offset(250, 262), C.teal);
      vals(s, ['h', 'l', 'φ'], at: const Offset(12, 10));
    },
    limits: 'Част от мощността (често около половината) остава в крайния резистор.|Part of the power (often about half) is lost in the end resistor.',
    tags: 'антена бягаща вълна къси вълни',
  ),
  _ln(
    'phasedarray',
    Level.advanced,
    'Фазирана антенна решетка|Phased antenna array',
    'Много еднакви антени предават с нарастващо закъснение. Лъчът се завърта електронно, без нищо да се движи.|Many equal antennas transmit with growing delay. The beam turns electronically, with nothing moving.',
    'Еднакви изотропни източници в една линия без взаимно влияние.|Equal isotropic sources in a line without mutual coupling.',
    'balanis',
    r'A = ¦\frac{\sin(N ψ / 2)}{N \sin(ψ / 2)}¦',
    '''
      N|антени|antennas||8|2|32|int
      d|разстояние (в λ)|spacing (in λ)||0.5|0.1|1.5
      α|фазова стъпка|phase step|°|60|-180|180
      θ|наблюдавана посока|observed direction|°|20|-90|90''',
    r'''
      ψ|фаза между съседни|phase between neighbours|°|2 π d \sin θ - α
      A|относително поле|relative field||=
      s|синус на ъгъла на лъча|sine of the beam angle||\frac{α}{2 π d}
      d_m|разстояние без втори лъч (в λ)|spacing without a second beam (in λ)||\frac{1}{1 + ¦s¦}''',
    (s) {
      final n = s['N'].round();
      double f(double a) => arrayFactor(n, 2 * pi * s['d'] * sin(a) - s['α']);
      const o = Offset(200, 232);
      for (final r in [70.0, 140.0]) {
        s.poly([for (var i = 0; i <= 60; i++) o + Offset(cos(pi * i / 60), -sin(pi * i / 60)) * r], C.line, w: 1);
      }
      s.poly([for (var i = -360; i <= 360; i++) o + Offset(sin(i * pi / 720), -cos(i * pi / 720)) * (140 * f(i * pi / 720))], C.teal, w: 2.4);
      s.line(o, o + Offset(sin(s['θ']), -cos(s['θ'])) * 150, C.yellow, 1.4, true);
      for (var i = 0; i < n && i < 16; i++) {
        final x = 200 + (i - (min(n, 16) - 1) / 2) * 16, u = .5 + .5 * sin(6 * s.t - i * s['α']);
        s.circle(Offset(x, 248), 4 + 2 * u, Color.lerp(C.blue, C.orange, u)!, fill: true);
      }
      vals(s, ['A', 's', 'd_m'], at: const Offset(12, 10));
    },
    fn: {'A': (v) => arrayFactor(v['N'].round(), v['ψ'])},
    limits: 'Лъч има само при ¦s¦ ≤ 1. При по-голямо разстояние от d_m се появява втори, нежелан лъч.|A beam exists only for ¦s¦ ≤ 1. With spacing above d_m a second, unwanted beam appears.',
    tags: 'решетка радар 5G beamforming grating lobe',
  ),
  _ln(
    'waveguide',
    Level.advanced,
    'Вълновод|Waveguide',
    'Метална тръба, в която вълната се отразява от стените. Под граничната си честота тя изобщо не минава.|A metal pipe in which the wave bounces off the walls. Below its cutoff frequency it cannot pass at all.',
    'Правоъгълен вълновод без загуби, въздух, режим TE₁₀; b ≤ a/2.|Lossless rectangular guide, air, TE₁₀ mode; b ≤ a/2.',
    'pozar',
    r'f_c = \frac{c}{2 a},  λ_g = \frac{λ}{\sqrt{1 - (f_c / f)^2}}',
    '''
      a|широка страна|broad side|mm|22.86|2|200
      f|честота|frequency|GHz|10|0.5|100''',
    r'''
      f_c|гранична честота|cutoff frequency|Hz|\frac{c}{2 a}
      f_2|следващ режим|next mode|Hz|\frac{c}{a}
      λ_g|дължина на вълната вътре|guide wavelength|m|=
      v_g|скорост на енергията|energy velocity|m/s|=
      α|затихване под границата, dB на метър|attenuation below cutoff, dB per metre||=''',
    (s) {
      s.rect(const Rect.fromLTWH(40, 96, 320, 130), C.steel, w: 4, round: 0);
      final q = s['f_c'] / s['f'], on = q < 1;
      final k = on ? 2 * pi / s['λ_g'] * s['a'] / 130 : 0.0, dec = on ? 0.0 : s['α'] / 8.686 * s['a'] / 130;
      for (var i = 0; i < 40; i++) {
        for (var j = 1; j < 13; j++) {
          final x = i * 8.0 + 4, e = sin(pi * j / 13) * cos(k * x - 5 * s.t) * exp(-dec * x);
          s.circle(Offset(40 + x, 96.0 + 10 * j), .6 + 3.6 * e.abs(), e > 0 ? C.orange : C.blue, fill: true);
        }
      }
      if (on) {
        final a = asin(q), dx = 130 / tan(a) * 1.0;
        if (dx > 6) {
          final pts = <Offset>[const Offset(40, 226)];
          for (var i = 1; pts.last.dx < 360 && i < 60; i++) {
            pts.add(Offset(40 + dx * i, i.isOdd ? 96 : 226));
          }
          if (pts.last.dx > 360) {
            final a = pts[pts.length - 2], b = pts.last, u = (360 - a.dx) / (b.dx - a.dx);
            pts[pts.length - 1] = Offset.lerp(a, b, u)!;
          }
          s.poly(pts, C.yellow.withValues(alpha: .7), w: 1.4);
        }
      }
      s.text(on ? tr('минава', 'passes') : tr('под границата', 'below cutoff'), const Offset(388, 14), align: 1, bold: true, c: on ? C.green : C.red);
      vals(s, ['f_c', on ? 'λ_g' : 'α', if (on) 'v_g']);
    },
    fn: {
      'λ_g': (v) => v['f'] <= v['f_c'] ? double.infinity : 299792458 / sqrt(sq(v['f']) - sq(v['f_c'])),
      'v_g': (v) => v['f'] <= v['f_c'] ? 0 : 299792458 * sqrt(1 - sq(v['f_c'] / v['f'])),
      'α': (v) => v['f'] >= v['f_c'] ? 0 : 20 / ln10 * 2 * pi / 299792458 * sqrt(sq(v['f_c']) - sq(v['f'])),
    },
    limits: 'Над f₂ минават няколко режима наведнъж. Жълтата линия е пътят на вълната между стените.|Above f₂ several modes pass at once. The yellow line is the path of the wave between the walls.',
    tags: 'вълновод радар микровълни TE10 cutoff',
  ),
  _ln(
    'balun',
    Level.university,
    'Балун|Balun',
    'Свързва симетрична антена с несиметричен кабел. Така токът по външната страна на кабела изчезва.|It connects a balanced antenna to an unbalanced cable. This removes current on the outside of the cable.',
    'Идеален трансформатор с изведена среда към масата.|Ideal transformer with its centre tap at ground.',
    'pozar',
    r'Z_2 = n^2 Z_1',
    '''
      U|напрежение в кабела|cable voltage|V|1|0.1|100
      Z_1|импеданс на кабела|cable impedance|Ω|75|25|100
      n|отношение на навивките|turns ratio||2|0.5|4
      R|антена|antenna|Ω|300|20|1000''',
    r'''
      Z_2|съгласуван товар|matched load|Ω|n^2 Z_1
      U_1|горен край към маса|upper end to ground|V|\frac{n U}{2}
      U_2|долен край към маса|lower end to ground|V|-\frac{n U}{2}
      I|ток през антената|antenna current|A|\frac{n U}{R}
      Γ|отразена част|reflected fraction||¦\frac{R - Z_2}{R + Z_2}¦''',
    (s) {
      final a = sin(4 * s.t);
      for (final (x, n, c) in [(150.0, 5, C.orange), (230.0, 8, C.teal)]) {
        for (var i = 0; i < n; i++) {
          final h = 110 / n;
          s.poly([for (var k = 0; k <= 12; k++) Offset(x + (x < 200 ? 1 : -1) * 12 * sin(pi * k / 12), 106 + h * (i + k / 12))], c, w: 2.6);
        }
      }
      s.line(const Offset(186, 104), const Offset(186, 218), C.steel, 3);
      s.line(const Offset(194, 104), const Offset(194, 218), C.steel, 3);
      s.poly(const [Offset(150, 106), Offset(60, 106)], C.orange);
      s.poly(const [Offset(150, 216), Offset(60, 216), Offset(60, 232)], C.orange);
      s.line(const Offset(46, 232), const Offset(74, 232), C.dim, 3);
      s.line(const Offset(230, 161), const Offset(262, 161), C.dim, 1.6);
      s.line(const Offset(262, 154), const Offset(262, 168), C.dim, 3);
      s.poly(const [Offset(230, 106), Offset(330, 106), Offset(330, 134)], C.teal);
      s.poly(const [Offset(230, 216), Offset(330, 216), Offset(330, 188)], C.teal);
      s.rect(const Rect.fromLTWH(318, 134, 24, 54), C.violet, w: 2.4, round: 3);
      s.mid('R', const Offset(356, 161), c: C.violet);
      s.circle(Offset(60, 161 - 30 * a), 6, C.orange, fill: true);
      s.circle(Offset(284, 106 - 14 * a), 5, C.green, fill: true);
      s.circle(Offset(284, 216 + 14 * a), 5, C.red, fill: true);
      vals(s, ['Z_2', 'U_1', 'U_2'], at: const Offset(12, 10));
    },
    limits: 'Преобразуването на импеданса не е задължително: има и балуни 1:1. Реалният трансформатор работи в ограничена лента.|Changing impedance is optional: 1:1 baluns exist too. A real transformer works in a limited band.',
    tags: 'симетриращ трансформатор антена balun',
  ),
  _ln(
    'coupler',
    Level.advanced,
    'Насочен отклонител|Directional coupler',
    'Отделя малка част от вълната според посоката ѝ. Така се измерват отделно изпратената и върнатата мощност.|It takes a small part of the wave depending on its direction. So sent and returned power are measured separately.',
    'Съгласувани изходи и малки загуби.|Matched ports and small losses.',
    'pozar',
    r'C = 10 \lg \frac{P_1}{P_3}',
    '''
      P|мощност от предавателя|transmitter power|W|10|0.01|1000|log
      C|отклонение|coupling|dB|20|3|40
      D|насоченост|directivity|dB|30|10|50
      Γ|отражение от антената|antenna reflection||0.2|0|1''',
    r'''
      P_3|изход „напред“|forward output|W|P 10^{-\frac{C}{10}}
      P_o|към антената|to the antenna|W|P - P_3
      P_r|върната от антената|returned by the antenna|W|Γ^2 P_o
      P_4|изход „назад“|reverse output|W|P_r 10^{-\frac{C}{10}}
      P_e|грешка от непълна насоченост|error from finite directivity|W|P_3 10^{-\frac{D}{10}}''',
    (s) {
      s.line(const Offset(40, 130), const Offset(360, 130), C.steel, 5);
      s.poly(const [Offset(120, 230), Offset(120, 156), Offset(280, 156), Offset(280, 230)], C.steel, w: 4);
      for (var i = 0; i < 9; i++) {
        final u = (s.t * .3 + i / 9) % 1;
        s.circle(Offset(40 + 320 * u, 124), 5, C.orange, fill: true);
        if (s['Γ'] > .01) s.circle(Offset(360 - 320 * u, 137), 1.5 + 4 * s['Γ'], C.blue, fill: true);
        Offset l(double u) => u < .5 ? Offset(200 - 160 * u, 156) : Offset(120, 156 + 148 * (u - .5));
        s.circle(l(u), 3, C.orange, fill: true);
        final q = l(u);
        if (s['Γ'] > .01) s.circle(Offset(400 - q.dx, q.dy), 1 + 2.4 * s['Γ'], C.blue, fill: true);
      }
      s.mid('P', const Offset(28, 130), bold: true);
      s.mid('Y', const Offset(374, 128), bold: true, size: 20);
      s.mid(tr('напред', 'forward'), const Offset(120, 244), c: C.orange);
      s.mid(tr('назад', 'reverse'), const Offset(280, 244), c: C.blue);
      vals(s, ['P_3', 'P_4', 'P_o'], at: const Offset(12, 10));
    },
    limits: 'Когато P₄ е близо до P_e, измереното отражение не е надеждно.|When P₄ is close to P_e, the measured reflection is unreliable.',
    tags: 'КСВ метър отражение coupler SWR',
  ),
  _ln(
    'circulator',
    Level.advanced,
    'Циркулатор|Circulator',
    'Вълната минава само към следващия извод: 1 към 2, 2 към 3, 3 към 1. Така предавател и приемник ползват една антена.|The wave passes only to the next port: 1 to 2, 2 to 3, 3 to 1. So a transmitter and receiver share one antenna.',
    'Феритен циркулатор в постоянно магнитно поле; мощностите се събират.|Ferrite circulator in a constant magnetic field; powers are added.',
    'pozar',
    r'S = \t{(0 0 1; 1 0 0; 0 1 0)}',
    '''
      P|мощност на предавателя|transmitter power|W|10|0.01|1000|log
      L|загуба напред|insertion loss|dB|0.4|0.1|3
      I|изолация|isolation|dB|20|10|40
      Γ|отражение от антената|antenna reflection||0.1|0|1''',
    r'''
      P_2|към антената|to the antenna|W|P 10^{-\frac{L}{10}}
      P_i|изтичане през изолацията|leakage through isolation|W|P 10^{-\frac{I}{10}}
      P_r|отразено от антената|reflected by the antenna|W|Γ^2 P_2 10^{-\frac{L}{10}}
      P_3|общо в приемника|total at the receiver|W|P_i + P_r''',
    (s) {
      const o = Offset(200, 160);
      s.circle(o, 44, C.violet, w: 3);
      Offset d(double a) => Offset(cos(a), -sin(a));
      const ang = [pi, 0.0, -pi / 2];
      for (final (i, a) in ang.indexed) {
        s.line(o + d(a) * 44, o + d(a) * (i == 2 ? 82 : 120), C.steel, 5);
        s.mid(['1', '2', '3'][i], o + d(a) * 32, bold: true);
      }
      s.poly([for (var i = 0; i <= 30; i++) o + d(pi - 2 * pi * .8 * i / 30) * 18], C.yellow, w: 2.5);
      s.arrow(o + d(pi - 1.55 * pi) * 18, o + d(pi - 1.62 * pi) * 18, C.yellow);
      for (var i = 0; i < 6; i++) {
        final u = (s.t * .35 + i / 6) % 1;
        s.circle(
          u < .4 ? Offset(80 + 190 * u, 160) : (u < .6 ? o + d(pi - pi * (u - .4) / .2) * 44 : Offset(244 + 190 * (u - .6), 160)),
          5,
          C.orange,
          fill: true,
        );
        s.circle(
          u < .4 ? Offset(320 - 190 * u, 168) : (u < .6 ? o + d(-pi / 2 * (u - .4) / .2) * 44 : Offset(200, 204 + 95 * (u - .6))),
          3.4,
          C.teal,
          fill: true,
        );
      }
      s.text(tr('предавател', 'transmitter'), const Offset(20, 132), c: C.orange, size: 11);
      s.text(tr('антена', 'antenna'), const Offset(384, 132), align: 1, c: C.dim, size: 11);
      s.text(tr('приемник', 'receiver'), const Offset(212, 232), c: C.teal, size: 11);
      vals(s, ['P_2', 'P_3'], at: const Offset(12, 10));
    },
    limits: 'Лошо съгласувана антена изпраща мощност право към приемника. Двата пътя всъщност се събират и по фаза.|A poorly matched antenna sends power straight to the receiver. The two paths really also add in phase.',
    tags: 'ферит радар невзаимен duplexer',
  ),
  _ln(
    'lna',
    Level.advanced,
    'Малошумящ усилвател (LNA)|Low-noise amplifier (LNA)',
    'Първият усилвател определя шума на целия приемник. Следващите тежат толкова по-малко, колкото повече усилва той.|The first amplifier sets the noise of the whole receiver. Later stages matter less the more it amplifies.',
    'Съгласувани стъпала и източник при 290 K.|Matched stages and a source at 290 K.',
    'pozar',
    r'F = F_1 + \frac{F_2 - 1}{G_1}',
    '''
      N_1|шум на първото стъпало|noise figure of stage 1|dB|0.8|0.1|10
      G_1|усилване на първото|gain of stage 1|dB|20|0|40
      N_2|шум на останалите|noise figure of the rest|dB|8|0.1|20
      B|лента|bandwidth|MHz|1|0.001|1000|log''',
    r'''
      F_1|шумов фактор на първото|noise factor of stage 1||10^{\frac{N_1}{10}}
      F_2|шумов фактор на останалите|noise factor of the rest||10^{\frac{N_2}{10}}
      F|общ шумов фактор|total noise factor||F_1 + \frac{F_2 - 1}{10^{\frac{G_1}{10}}}
      N|общо число на шума|total noise figure|dB|10 \lg F
      T|шумова температура|noise temperature|K|290 (F - 1)
      P|шум на входа|input noise|W|k_B 290 F B''',
    (s) {
      for (final (x, n) in [(96.0, 'LNA'), (246.0, tr('останалото', 'the rest'))]) {
        s.poly([Offset(x, 70), Offset(x, 126), Offset(x + 58, 98), Offset(x, 70)], C.blue, w: 2.6);
        s.mid(n, Offset(x + 26, 140), c: C.dim, size: 11);
      }
      s.line(const Offset(50, 98), const Offset(96, 98), C.steel, 2.4);
      s.line(const Offset(154, 98), const Offset(246, 98), C.steel, 2.4);
      s.line(const Offset(304, 98), const Offset(350, 98), C.steel, 2.4);
      final k = (s.t * 24).floor();
      double z(double x) => rnd(x.floor() + 37 * (k % 40), 6) * 2 - 1;
      final sn = 14.0, n1 = 3 + 2.2 * sqrt(s['F_1'] - 1), n2 = 3 + 2.2 * sqrt(s['F'] - 1);
      for (final (x0, a, c) in [(28.0, 3.0, C.yellow), (152.0, n1, C.orange), (276.0, n2, C.teal)]) {
        s.poly([for (var i = 0; i <= 90; i++) Offset(x0 + i, 210 - sn * sin(i / 90 * 6 * pi) - a * z(i * 1.0))], c, w: 1.5);
      }
      s.mid(tr('вход', 'input'), const Offset(73, 250), c: C.yellow, size: 11);
      s.mid(tr('след LNA', 'after LNA'), const Offset(197, 250), c: C.orange, size: 11);
      s.mid(tr('изход (същия мащаб)', 'output (same scale)'), const Offset(321, 250), c: C.teal, size: 11);
      vals(s, ['N', 'T'], at: const Offset(12, 10));
    },
    limits: 'Най-малкият шум и най-доброто съгласуване обикновено искат различен импеданс на източника.|Lowest noise and best match usually need different source impedances.',
    tags: 'шум Фрийс приемник noise figure Friis LNA',
  ),
  _ln(
    'transceiver',
    Level.advanced,
    'Оптичен приемо-предавател|Optical transceiver',
    'Лазер превръща битовете в светлина, а фотодиод ги връща в ток. Приемникът избира между двете нива въпреки шума.|A laser turns bits into light and a photodiode turns them back into current. The receiver tells the two levels apart despite noise.',
    'PIN фотодиод, гаусов шум и праг между двете нива.|PIN photodiode, Gaussian noise and a threshold between the levels.',
    'agrawal',
    r'Q = \frac{I_1 - I_0}{σ_1 + σ_0}',
    '''
      P|излъчена мощност|launched power|mW|1|0.1|10
      L|обща загуба|total loss|dB|20|0|40
      r|отношение 1 към 0|ratio of 1 to 0|dB|8|3|20
      R|чувствителност|responsivity|A/W|0.9|0.3|1.2
      s|топлинен шум|thermal noise|µA|0.4|0.05|5
      B|лента на приемника|receiver bandwidth|GHz|7.5|0.1|50''',
    r'''
      P_r|приета мощност|received power|W|P 10^{-\frac{L}{10}}
      I_1|ток при 1|current for 1|A|\frac{2 R P_r}{1 + 10^{-\frac{r}{10}}}
      I_0|ток при 0|current for 0|A|I_1 10^{-\frac{r}{10}}
      σ_1|шум при 1|noise for 1|A|\sqrt{s^2 + 2 e I_1 B}
      σ_0|шум при 0|noise for 0|A|\sqrt{s^2 + 2 e I_0 B}
      Q|качество|quality||\frac{I_1 - I_0}{σ_1 + σ_0}
      E|вероятност за грешка|bit error rate||\frac{1}{2} \erfc \frac{Q}{\sqrt{2}}''',
    (s) {
      const bits = [1, 0, 1, 1, 0, 1, 0, 0, 1, 0];
      s.rect(const Rect.fromLTWH(20, 66, 60, 30), C.orange, round: 5);
      s.mid(tr('лазер', 'laser'), const Offset(50, 81), size: 11);
      s.rect(const Rect.fromLTWH(320, 66, 60, 30), C.teal, round: 5);
      s.mid(tr('диод', 'diode'), const Offset(350, 81), size: 11);
      s.line(const Offset(80, 81), const Offset(320, 81), C.blue, 2);
      for (var i = 0; i < 12; i++) {
        final x = (s.t * 40 + i * 20) % 240;
        if (bits[i % 10] == 1) s.circle(Offset(80 + x, 81), 1.5 + 4 * pow(10, -s['L'] / 10 * x / 240), C.yellow, fill: true);
      }
      final m = s['I_1'] * 1.5, g = s.plot(const Rect.fromLTWH(56, 120, 320, 128), 0, 10, -.2 * m, m, x: tr('битове', 'bits'), y: 'I');
      final f = (s.t * 10).floor() % 50;
      s.poly(
        [
          for (var i = 0; i <= 400; i++)
            () {
              final b = bits[(i ~/ 40).clamp(0, 9)] == 1, n = sqrt(-2 * log(max(1e-6, rnd(i + 401 * f, 1)))) * cos(2 * pi * rnd(i + 401 * f, 2));
              return g.at(i / 40, ((b ? s['I_1'] : s['I_0']) + n * (b ? s['σ_1'] : s['σ_0'])).clamp(-.2 * m, m));
            }(),
        ],
        C.teal,
        w: 1.2,
      );
      g.hline((s['σ_0'] * s['I_1'] + s['σ_1'] * s['I_0']) / (s['σ_0'] + s['σ_1']), C.red, tr('праг', 'threshold'));
      vals(s, ['Q', 'E'], at: const Offset(12, 10));
    },
    limits: 'Разтягането на импулсите във влакното и шумът на лазера не са включени. За конкретен модул се ползват неговите данни.|Pulse spreading in the fibre and laser noise are not included. For a specific module use its own data.',
    tags: 'SFP фотодиод лазер BER влакно',
  ),
  _ln(
    'rfidnfc',
    Level.university,
    'RFID и NFC|RFID and NFC',
    'NFC картата няма батерия: бобината ѝ се захранва от полето на четеца. Далечните UHF етикети отразяват радиовълна.|An NFC card has no battery: its coil is powered by the reader’s field. Long-range UHF tags reflect a radio wave.',
    'Две кръгли бобини на една ос; антената на картата е по-малка от тази на четеца.|Two circular coils on one axis; the card coil is smaller than the reader coil.',
    'balanis',
    r'M = \frac{μ_0 π N_1 N_2 a^2 b^2}{2 (a^2 + d^2)^{3/2}}',
    '''
      f|честота|frequency|MHz|13.56|0.125|13.56|log
      I|ток в четеца|reader current|mA|200|10|1000
      N_1|навивки на четеца|reader turns||4|1|20|int
      N_2|навивки на картата|card turns||4|1|100|int
      a|радиус на четеца|reader radius|mm|40|20|100
      b|радиус на картата|card radius|mm|20|5|20
      d|разстояние|distance|mm|30|0|200''',
    r'''
      B|поле при картата|field at the card|T|\frac{μ_0 N_1 I a^2}{2 (a^2 + d^2)^{1.5}}
      M|взаимна индуктивност|mutual inductance|H|\frac{π N_2 b^2 B}{I}
      U|напрежение в картата|card voltage|V|2 π f M I
      r|край на близкото поле|edge of the near field|m|\frac{c}{2 π f}''',
    (s) {
      final d = 60 + s['d'] * 810, x2 = min(330.0, 90 + d);
      void coil(double x, double r, Color c) =>
          s.poly([for (var i = 0; i <= 50; i++) Offset(x + r * .3 * cos(2 * pi * i / 50), 164 + r * sin(2 * pi * i / 50))], c, w: 4);
      final a = sin(5 * s.t);
      for (final k in [-1.0, -.5, .5, 1.0]) {
        s.poly(
          [for (var i = 0; i <= 40; i++) Offset(90 + 250.0 * i / 40, 164 + k * (28 + 50 * sq(i / 40)))],
          C.violet.withValues(alpha: .15 + .4 * a.abs()),
          w: 1.6,
        );
      }
      s.arrow(Offset(90 - 26 * a, 164), Offset(90 + 26 * a, 164), C.violet, w: 2.4);
      coil(90, 56, C.orange);
      coil(x2, 56 * s['b'] / s['a'], C.teal);
      s.circle(Offset(x2, 250), 6, Color.lerp(C.line, C.green, clamp01(s['U'] / 2))!, fill: true);
      s.mid(tr('четец', 'reader'), const Offset(90, 236), c: C.orange, size: 11);
      s.mid(tr('карта', 'card'), Offset(x2, 232), c: C.teal, size: 11);
      vals(s, ['U', 'M', 'r'], at: const Offset(12, 10));
    },
    limits: 'При ω и резонанс напрежението може да е по-голямо, а насищането на веригата го ограничава. За UHF (около 900 MHz) този модел не важи.|Resonance can raise the voltage and the chip’s limiter caps it. For UHF (around 900 MHz) this model does not hold.',
    tags: 'карта безконтактна индуктивна връзка backscatter етикет',
  ),
];

({double gain, double front, double r, double x, double Function(double) field}) _yg(Vals v) =>
    memo('yagi', [v['a'], v['b'], v['X_1'], v['X_3']], () => yagi(v['a'], v['b'], v['X_1'], v['X_3']));
