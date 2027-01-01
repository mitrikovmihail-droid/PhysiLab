import 'compact.dart';
import 'draw.dart';
import 'kit.dart';

/// Сигнал в −1…1 за времедиаграма.
double Function(double) _pm(double Function(double t) f) =>
    (t) => .5 + .5 * f(t);

/// Примерна поредица от битове.
const _bits = [1, 0, 1, 1, 0, 0, 1, 0, 1, 1, 1, 0, 0, 1, 0, 0];

/// Линии на честотния спектър: честота, височина 0…1, цвят, име.
void _spec(Pen s, List<(double, double, Color, String)> l, double f0, double f1, {Rect r = const Rect.fromLTWH(60, 196, 316, 62)}) {
  s.arrow(r.bottomLeft, r.bottomRight + const Offset(8, 0), C.dim, w: 1.2);
  s.text('f', r.bottomRight + const Offset(-2, 14), c: C.dim);
  for (final (f, a, c, n) in l) {
    final x = r.left + r.width * (f - f0) / (f1 - f0);
    if (x < r.left || x > r.right) continue;
    s.line(Offset(x, r.bottom), Offset(x, r.bottom - r.height * a.clamp(0.0, 1.0)), c, 3);
    s.mid(n, Offset(x, r.bottom + 11), c: c, size: 10.5);
  }
}

void _dots(Pen s, Offset o, double r, List<(double, double)> p, Color c) {
  s.circle(o, r, C.line);
  s.line(o + Offset(-r - 12, 0), o + Offset(r + 12, 0), C.line);
  s.line(o + Offset(0, -r - 12), o + Offset(0, r + 12), C.line);
  for (final (x, y) in p) {
    s.circle(o + Offset(x * r, -y * r), 5, c, fill: true);
  }
}

const _wave = Rect.fromLTWH(96, 62, 284, 126);

Entry _m(
  String id,
  Level l,
  String name,
  String descr,
  String cond,
  String formula,
  String ps,
  String os,
  void Function(Pen) draw, {
  String src = 'haykin',
  String? limits,
  String tags = '',
  Map<String, double Function(Vals v)> fn = const {},
}) => en(
  'tc.$id',
  Cat.telecom,
  l,
  name,
  descr,
  cond,
  limits: limits,
  src: src,
  formula: formula,
  tags: 'модулация $tags',
  demos: [sc(ps, os, fn: fn, draw: draw)],
);

final v31Modulation = <Entry>[
  _m(
    'dsbsc',
    Level.university,
    'DSB-SC|DSB-SC',
    'Двете странични ленти се предават, а носещата се потиска. Приемникът трябва сам да я възстанови точно по фаза.|Both sidebands are sent and the carrier is suppressed. The receiver must recreate it with the exact phase.',
    'Синусоидално съобщение без постоянна съставка.|A sine message without a DC component.',
    r'u = m(t) \cos(2 π f_c t)',
    '''
      A|амплитуда на съобщението|message amplitude|V|1|0.1|5
      f_m|честота на съобщението|message frequency|kHz|1|0.1|4
      f_c|носеща честота|carrier frequency|kHz|10|8|100
      φ|фазова грешка в приемника|receiver phase error|°|0|0|90''',
    r'''
      f_1|долна странична честота|lower side frequency|Hz|f_c - f_m
      f_2|горна странична честота|upper side frequency|Hz|f_c + f_m
      B|широчина на лентата|bandwidth|Hz|2 f_m
      U_s|амплитуда на всяка странична|amplitude of each sideband|V|\frac{A}{2}
      U_d|възстановен сигнал|recovered signal|V|\frac{A}{2} \cos φ|При грешка 90° сигналът изчезва.|With a 90° error the signal vanishes.''',
    (s) {
      final k = s['f_c'] / s['f_m'];
      timeline(
        s,
        [('m(t)', C.yellow, _pm((t) => sin(2 * pi * t))), ('DSB', C.teal, _pm((t) => sin(2 * pi * t) * cos(2 * pi * min(k, 30) * t)))],
        2,
        r: _wave,
        unit: 'T_m',
      );
      _spec(
        s,
        [(s['f_1'], .8, C.teal, 'f₁'), (s['f_c'], .04, C.dim, 'f_c'), (s['f_2'], .8, C.teal, 'f₂')],
        s['f_c'] - 2 * s['f_m'],
        s['f_c'] + 2 * s['f_m'],
      );
      vals(s, ['B', 'U_d']);
    },
    tags: 'балансна потисната носеща suppressed carrier',
  ),
  _m(
    'ssb',
    Level.university,
    'Еднолентова модулация (SSB)|Single-sideband modulation (SSB)',
    'Предава се само едната странична лента. Тя съдържа цялата информация и заема два пъти по-малко честоти от АМ.|Only one sideband is sent. It holds all the information and takes half the bandwidth of AM.',
    'Идеално потискане на носещата и другата лента.|Ideal suppression of the carrier and the other sideband.',
    r'B = f_{max} - f_{min}',
    '''
      f_m|тон в съобщението|tone in the message|kHz|1|0.3|3.4
      f_c|носеща честота|carrier frequency|kHz|14|10|100
      k|лента: 0 долна, 1 горна|sideband: 0 lower, 1 upper||1|0|1|int
      B|най-висока честота на звука|highest audio frequency|kHz|3.4|3.4|15
      δ|грешка в приемника|receiver offset|Hz|0|-300|300''',
    r'''
      f_1|предадена честота|transmitted frequency|Hz|f_c + (2 k - 1) f_m
      B_2|лента при АМ|AM bandwidth|Hz|2 B
      f_r|чуваем тон|heard tone|Hz|f_m + δ|Грешката в честотата измества всички тонове еднакво.|A frequency error shifts all tones equally.''',
    (s) {
      final k = s['f_1'] / s['f_m'];
      timeline(
        s,
        [(tr('тон', 'tone'), C.yellow, _pm((t) => cos(2 * pi * t))), ('SSB', C.teal, _pm((t) => cos(2 * pi * min(k, 40) * t)))],
        2,
        r: _wave,
        unit: 'T_m',
      );
      _spec(
        s,
        [(s['f_c'], .04, C.dim, 'f_c'), (s['f_1'], .9, C.teal, 'f₁'), (2 * s['f_c'] - s['f_1'], .04, C.dim, '–')],
        s['f_c'] - 5000,
        s['f_c'] + 5000,
      );
      vals(s, ['f_1', 'f_r']);
    },
    tags: 'USB LSB радиолюбители',
  ),
  _m(
    'vsb',
    Level.advanced,
    'Модулация с остатъчна лента (VSB)|Vestigial sideband modulation (VSB)',
    'Едната лента минава цялата, а от другата остава малка част. Така може да се ползва изпълним филтър.|One sideband passes fully and a small part of the other remains. So a realisable filter can be used.',
    'Филтърът е симетричен около носещата, а приемникът е синхронен.|The filter is symmetric about the carrier and detection is synchronous.',
    r'H(f_c + f) + H(f_c - f) = 1',
    '''
      B|лента на съобщението|message bandwidth|MHz|4|1|10
      v|остатъчна лента|vestige|MHz|0.75|0.1|1
      f|честота от съобщението|frequency in the message|MHz|0.4|0|1''',
    r'''
      B_v|обща широчина|total bandwidth|Hz|B + v
      H_1|филтър над носещата|filter above the carrier||=
      H_2|филтър под носещата|filter below the carrier||=
      H|сума след приемане|sum after detection||H_1 + H_2|Сумата винаги е 1, затова сигналът не се изкривява.|The sum is always 1, so the signal is not distorted.''',
    (s) {
      final g = s.plot(const Rect.fromLTWH(60, 70, 316, 180), -2, 5, 0, 1.2, x: 'f − f_c, MHz', y: 'H');
      double h(double x) => clamp01((x * 1e6 + s['v']) / (2 * s['v']));
      g.fn((x) => x > s['B'] / 1e6 ? 0 : h(x), C.teal, n: 600);
      g.dot(s['f'] / 1e6, s['H_1'], C.yellow, guides: true);
      g.dot(-s['f'] / 1e6, s['H_2'], C.orange, guides: true);
      vals(s, ['B_v', 'H']);
    },
    fn: {'H_1': (v) => clamp01((v['f'] + v['v']) / (2 * v['v'])), 'H_2': (v) => clamp01((v['v'] - v['f']) / (2 * v['v']))},
    tags: 'телевизия Nyquist filter',
  ),
  _m(
    'dpsk',
    Level.university,
    'Диференциална фазова манипулация (DPSK)|Differential PSK (DPSK)',
    'Битът е в промяната на фазата спрямо предишния символ. Приемникът не се нуждае от точна опорна фаза.|The bit is in the phase change from the previous symbol. The receiver needs no exact reference phase.',
    'Бит 1 обръща фазата. Бял гаусов шум и диференциално приемане.|Bit 1 reverses the phase. White Gaussian noise and differential detection.',
    r'P = \frac{1}{2} \e{-γ}',
    '''
      L|отношение E_b/N_0|E_b/N_0 ratio|dB|8|0|14
      R|скорост|bit rate|kbit/s|10|1|1000|log''',
    r'''
      γ|отношение като число|ratio as a number||10^{\frac{L}{10}}
      P|вероятност за грешка|error probability||\frac{1}{2} \e{-γ}
      P_c|при точна фаза (BPSK)|with exact phase (BPSK)||\frac{1}{2} \erfc \sqrt{γ}
      T|време за един бит|time per bit|s|\frac{1}{R}''',
    (s) {
      double ph(double t) {
        var p = 0;
        for (var i = 0; i <= t.floor(); i++) {
          p ^= _bits[i % 16];
        }
        return p * pi;
      }

      timeline(
        s,
        [
          (tr('битове', 'bits'), C.yellow, (t) => _bits[t.floor() % 16] * 1.0),
          (tr('фаза', 'phase'), C.violet, (t) => ph(t) / pi),
          ('DPSK', C.teal, _pm((t) => cos(2 * pi * 2 * t + ph(t)))),
        ],
        8,
        unit: 'T',
      );
      vals(s, ['P', 'P_c']);
    },
    tags: 'фаза диференциално кодиране',
  ),
  _m(
    'oqpsk',
    Level.advanced,
    'OQPSK|OQPSK',
    'Едната квадратура е изместена с половин символ. Двете никога не се сменят заедно и фазата скача най-много с 90°.|One quadrature is delayed by half a symbol. They never change together, so the phase jumps by 90° at most.',
    'Преходите са показани като прави линии между точките.|Transitions are shown as straight lines between points.',
    r'τ = \frac{T_s}{2}',
    '''
      R|скорост|bit rate|Mbit/s|1|0.01|100|log
      k|вид: 0 QPSK, 1 OQPSK|type: 0 QPSK, 1 OQPSK||1|0|1|int''',
    r'''
      T_s|време за символ|symbol time|s|\frac{2}{R}
      τ|изместване на Q|delay of Q|s|\frac{k T_s}{2}
      φ|най-голям скок на фазата|largest phase jump|°|=
      A|най-малка обвивка|smallest envelope||=''',
    (s) {
      const o = Offset(110, 158), r = 64.0;
      _dots(s, o, r, const [(.707, .707), (-.707, .707), (-.707, -.707), (.707, -.707)], C.blue);
      int b(int i, int d) => _bits[(2 * i + d) % 16] * 2 - 1;
      final t = s.t * .8, off = s['k'] > .5 ? .5 : 0.0;
      double q(double t, int d) {
        final i = t.floor(), f = smooth(0, 1, (t - i) / .3);
        return lerp(b(i - 1 < 0 ? 7 : i - 1, d) * 1.0, b(i, d) * 1.0, f) * .707;
      }

      Offset at(double t) => o + Offset(q(t, 0), -q(t - off + 8, 1)) * r;
      s.poly([for (var i = 0; i < 240; i++) at(8 + i / 30)], C.dim, w: 1);
      s.circle(at(t % 8 + 8), 7, C.yellow, fill: true);
      timeline(
        s,
        [
          ('I', C.orange, _pm((x) => q(x + 8, 0) / .707)),
          ('Q', C.teal, _pm((x) => q(x + 8 - off, 1) / .707)),
          (tr('обвивка', 'envelope'), C.yellow, (x) => sqrt(sq(q(x + 8, 0)) + sq(q(x + 8 - off, 1)))),
        ],
        8,
        r: const Rect.fromLTWH(238, 80, 146, 168),
        unit: 'T_s',
        period: 10,
      );
      vals(s, ['φ', 'A']);
    },
    fn: {'φ': (v) => v['k'] > .5 ? pi / 2 : pi, 'A': (v) => v['k'] > .5 ? sqrt(.5) : 0},
    limits: 'При реално оформяне на импулсите обвивката на OQPSK се колебае по-малко, но не е постоянна.|With real pulse shaping the OQPSK envelope varies less but is not constant.',
    tags: 'offset QPSK staggered обвивка',
  ),
  _m(
    'pi4qpsk',
    Level.advanced,
    'π/4-DQPSK|π/4-DQPSK',
    'Два бита задават завъртане от предишната точка. Редуват се два набора по четири точки, завъртени на 45°.|Two bits set the rotation from the previous point. Two sets of four points, turned by 45°, alternate.',
    'Код на Грей: 00 +45°, 01 +135°, 11 −135°, 10 −45°.|Gray mapping: 00 +45°, 01 +135°, 11 −135°, 10 −45°.',
    r'φ_n = φ_{n-1} + Δφ',
    '''
      b|двойка битове (0–3)|bit pair (0–3)||1|0|3|int
      φ_0|предишна фаза|previous phase|°|0|0|315
      R|скорост|bit rate|kbit/s|36|1|1000|log''',
    r'''
      Δφ|завъртане|rotation|°|=
      φ|нова фаза|new phase|°|φ_0 + Δφ
      A|най-близо до центъра|closest approach to the centre||\cos \frac{Δφ}{2}|Траекторията никога не минава през нулата.|The path never crosses zero.
      R_s|символна скорост|symbol rate|Bd|\frac{R}{2}''',
    (s) {
      const o = Offset(200, 158), r = 80.0;
      _dots(s, o, r, [for (var i = 0; i < 8; i += 2) (cos(i * pi / 4), sin(i * pi / 4))], C.blue);
      _dots(s, o, r, [for (var i = 1; i < 8; i += 2) (cos(i * pi / 4), sin(i * pi / 4))], C.orange);
      Offset p(double a) => o + Offset(cos(a), -sin(a)) * r;
      final a = p(s['φ_0']), b = p(s['φ']);
      s.arrow(a, b, C.green);
      s.circle(Offset.lerp(a, b, smooth(0, 1, sweep(s.t, 1.5)))!, 7, C.yellow, fill: true);
      vals(s, ['Δφ', 'A', 'R_s']);
    },
    fn: {
      'Δφ': (v) => const [pi / 4, 3 * pi / 4, -pi / 4, -3 * pi / 4][v['b'].round()],
    },
    tags: 'pi/4 TETRA DQPSK',
  ),
  _m(
    'gmsk',
    Level.advanced,
    'GMSK|GMSK',
    'Честотата се сменя плавно, защото импулсите минават през гаусов филтър. Амплитудата остава постоянна.|The frequency changes smoothly because the pulses pass a Gaussian filter. The amplitude stays constant.',
    'Индекс на модулация 0,5 – фазата се мени с ±90° за бит, когато съседните битове са еднакви.|Modulation index 0.5 – the phase changes by ±90° per bit when neighbouring bits are equal.',
    r'Δf = \frac{R}{4}',
    '''
      x|произведение BT|BT product||0.3|0.15|2
      R|скорост|bit rate|kbit/s|270.833|1|2000|log''',
    r'''
      B|лента на филтъра (−3 dB)|filter bandwidth (−3 dB)|Hz|x R
      Δf|отклонение на честотата|frequency deviation|Hz|\frac{R}{4}
      σ|разливане на импулса|pulse spreading|s|\frac{\sqrt{\ln 2}}{2 π x R}|По-малко BT дава по-тесен спектър, но повече смесване на съседни битове.|A smaller BT gives a narrower spectrum but more overlap of neighbouring bits.''',
    (s) {
      final g = sqrt(log(2)) / (2 * pi * s['x']);
      double fr(double t) {
        var y = 0.0;
        for (var i = -3; i < 13; i++) {
          y += (2 * _bits[(i + 16) % 16] - 1) * .5 * (erfc((i - t) / g / sqrt(2)) - erfc((i + 1 - t) / g / sqrt(2)));
        }
        return y;
      }

      final ph = memo('gmsk', [s['x']], () {
        final l = [0.0];
        for (var i = 0; i < 800; i++) {
          l.add(l.last + fr((i + .5) / 100) * .01 * pi / 2);
        }
        return l;
      });
      double p(double t) => ph[(t * 100).round().clamp(0, 800)];
      timeline(
        s,
        [
          (tr('битове', 'bits'), C.yellow, (t) => _bits[t.floor() % 16] * 1.0),
          (tr('честота', 'frequency'), C.violet, _pm((t) => fr(t))),
          (tr('фаза', 'phase'), C.orange, (t) => .5 + p(t) / (3 * pi)),
          ('GMSK', C.teal, _pm((t) => cos(4 * pi * t + p(t)))),
        ],
        8,
        unit: 'T',
      );
      vals(s, ['B', 'Δf']);
    },
    tags: 'GSM MSK Gaussian BT',
  ),
  _m(
    'polar',
    Level.university,
    'Полярна модулация|Polar modulation',
    'Всеки сигнал може да се зададе с амплитуда и фаза вместо с две квадратури.|Any signal can be described by amplitude and phase instead of two quadratures.',
    'I и Q са моментни стойности на теснолентов сигнал.|I and Q are instantaneous values of a narrowband signal.',
    r'u = A \cos(2 π f t + φ)',
    '''
      I|синфазна съставка|in-phase component|V|0.8|-1|1
      Q|квадратурна съставка|quadrature component|V|0.6|-1|1''',
    r'''
      A|амплитуда|amplitude|V|\sqrt{I^2 + Q^2}
      φ|фаза|phase|°|=
      P|мощност върху 50 Ω|power into 50 Ω|W|\frac{A^2}{100}''',
    (s) {
      const o = Offset(116, 156), r = 70.0;
      _dots(s, o, r, const [], C.blue);
      final p = o + Offset(s['I'], -s['Q']) * r;
      s.arrow(o, p, C.yellow, label: 'A');
      s.line(p, Offset(p.dx, o.dy), C.orange, 1.5, true);
      s.line(p, Offset(o.dx, p.dy), C.teal, 1.5, true);
      final a = s['A'] / 1.42;
      timeline(
        s,
        [('A', C.yellow, (_) => a), ('u(t)', C.green, _pm((t) => a * cos(2 * pi * t + s['φ'])))],
        3,
        r: const Rect.fromLTWH(244, 82, 140, 160),
        unit: 'T',
      );
      vals(s, ['A', 'φ']);
    },
    fn: {'φ': (v) => atan2(v['Q'], v['I'])},
    tags: 'EER обвивка IQ',
  ),
  _m(
    'pam',
    Level.university,
    'Импулсно-амплитудна модулация (PAM)|Pulse-amplitude modulation (PAM)',
    'Височината на всеки импулс носи информацията. Повече нива дават повече битове за символ, но са по-близо едно до друго.|The height of each pulse carries the information. More levels give more bits per symbol but lie closer together.',
    'Равномерни нива и импулс с повдигнат косинус.|Evenly spaced levels and a raised-cosine pulse.',
    r'R = R_s \log2 M',
    '''
      k|битове за символ|bits per symbol||2|1|4|int
      R_s|символна скорост|symbol rate|MBd|10|0.1|50000|log
      β|закръгляне на спектъра|roll-off||0.25|0|1
      U|пълен обхват|full range|V|1|0.1|5''',
    r'''
      M|нива|levels||2^k
      R|скорост|bit rate|bit/s|k R_s
      B|широчина на лентата|bandwidth|Hz|\frac{(1 + β) R_s}{2}
      d|разлика между нивата|level spacing|V|\frac{U}{M - 1}''',
    (s) {
      final m = s['M'].round();
      int v(int i) => (rnd(i % 12, 5) * m).floor() % m;
      timeline(
        s,
        [('PAM-$m', C.teal, (t) => v(t.floor()) / (m - 1)), (tr('отчитане', 'sampling'), C.orange, (t) => (t % 1 - .5).abs() < .04 ? 1 : 0)],
        10,
        unit: 'T_s',
      );
      vals(s, ['M', 'R', 'd']);
    },
    tags: 'PAM4 нива Ethernet',
  ),
  _m(
    'ppm',
    Level.university,
    'Импулсно-позиционна модулация (PPM)|Pulse-position modulation (PPM)',
    'Всички импулси са еднакви, а мястото им в кадъра казва числото. Подходяща е за инфрачервени и оптични връзки.|All pulses are identical; their place in the frame gives the number. It suits infrared and optical links.',
    'Приемникът знае точно началото на всеки кадър.|The receiver knows the exact start of each frame.',
    r't = n \frac{T}{M}',
    '''
      k|битове за импулс|bits per pulse||2|1|5|int
      n|предадено число|number sent||2|0|31|int
      T|продължителност на кадъра|frame time|µs|8|0.1|1000|log''',
    r'''
      M|възможни места|possible positions||2^k
      t|начало на импулса|pulse start|s|=
      R|скорост|bit rate|bit/s|\frac{k}{T}
      p|върхова към средна мощност|peak-to-average power||M''',
    (s) {
      final m = s['M'].round(), n = s['n'].round() % m;
      timeline(
        s,
        [
          (tr('места', 'positions'), C.dim, (t) => t * m % 1 < .06 ? 1 : 0),
          ('PPM', C.teal, (t) => ((t % 1) * m).floor() == (t < 1 ? n : (n + t.floor() * 3) % m) ? 1 : 0),
          (tr('кадър', 'frame'), C.orange, (t) => t % 1 < .02 ? 1 : 0),
        ],
        3,
        unit: 'T',
      );
      vals(s, ['M', 't', 'R']);
    },
    fn: {'t': (v) => (v['n'] % v['M']) * v['T'] / v['M']},
    tags: 'IrDA оптика кадър',
    limits: 'Ако числото е по-голямо от броя места, взема се остатъкът.|If the number exceeds the number of positions, the remainder is used.',
  ),
  _m(
    'pfm',
    Level.university,
    'Импулсно-честотна модулация (PFM)|Pulse-frequency modulation (PFM)',
    'Импулсите са с еднаква ширина, а честотата им следва сигнала. При ШИМ е обратното.|The pulses have equal width and their frequency follows the signal. In PWM it is the reverse.',
    'Честотата зависи линейно от напрежението.|The frequency depends linearly on the voltage.',
    r'f = f_0 + K U',
    '''
      U|входно напрежение|input voltage|V|1|0|5
      f_0|честота при 0 V|frequency at 0 V|kHz|2|0|10
      K|чувствителност|sensitivity|1/V·s|4000|100|20000
      w|ширина на импулса|pulse width|µs|5|0.5|9''',
    r'''
      f|честота на импулсите|pulse frequency|Hz|f_0 + K U
      D|запълване|duty cycle||f w
      U_m|средна стойност при импулс 5 V|mean value for 5 V pulses|V|5 D
      f_m|граница: импулсите се сливат|limit: pulses merge|Hz|\frac{1}{w}''',
    (s) {
      timeline(s, [('U', C.yellow, (_) => s['U'] / 5), ('PFM', C.teal, (t) => (t * 1e-3 * s['f']) % 1 < s['D'] ? 1 : 0)], 1, unit: 'ms');
      vals(s, ['f', 'D', 'U_m']);
    },
    tags: 'VCO преобразувател напрежение честота',
  ),
  _m(
    'dpcm',
    Level.advanced,
    'Диференциална ИКМ (DPCM)|Differential PCM (DPCM)',
    'Предава се само разликата от предсказаната стойност. Тя е малка и иска по-малко битове.|Only the difference from a predicted value is sent. It is small and needs fewer bits.',
    'Предсказване от предишния възстановен отчет; приемникът ползва същото правило.|Prediction from the previous reconstructed sample; the receiver uses the same rule.',
    r'G = \frac{1}{1 + a^2 - 2 a ρ}',
    '''
      ρ|сходство на съседни отчети|correlation of neighbouring samples||0.9|0|0.99
      a|коефициент на предсказване|prediction coefficient||0.9|0|1
      N|битове за разликата|bits for the difference||4|2|8|int''',
    r'''
      G|печалба от предсказването|prediction gain||\frac{1}{1 + a^2 - 2 a ρ}
      G_d|печалба|gain|dB|10 \lg G
      G_m|най-добра (a = ρ)|best (a = ρ)||\frac{1}{1 - ρ^2}
      n|спестени битове|bits saved||\frac{G_d}{6.02}''',
    (s) {
      _codec(s, (t) => .55 * sin(2 * pi * t) + .25 * sin(4.6 * pi * t), 48, (state, x) {
        final p = s['a'] * state[0],
            q = .9 / pow(2, s['N'] - 1),
            e = ((x - p) / q).roundToDouble().clamp(-pow(2, s['N'] - 1), pow(2, s['N'] - 1) - 1.0) * q;
        state[0] = p + e;
        return (state[0], e);
      });
      vals(s, ['G_d', 'n']);
    },
    tags: 'предсказване ИКМ говор',
  ),
  _m(
    'adpcm',
    Level.advanced,
    'Адаптивна DPCM (ADPCM)|Adaptive DPCM (ADPCM)',
    'Стъпката на квантуване расте при резки промени и намалява при тихи участъци. С 4 бита се постига качество като с 7–8.|The quantiser step grows for sharp changes and shrinks in quiet parts. Four bits give the quality of 7–8.',
    'Правило на IMA ADPCM: 89 стъпки, всяка с около 10 % по-голяма от предишната.|The IMA ADPCM rule: 89 steps, each about 10 % larger than the previous one.',
    r'Δ_k ≈ 7 · 1.1^k,  d = Δ_k \frac{2 n + 1}{8}',
    '''
      k|номер на стъпката|step index||20|0|88|int
      n|код без знака|code without sign||6|0|7|int
      f_s|отчети в секунда|samples per second|kHz|8|8|48''',
    r'''
      Δ|стъпка (приближена)|step (approximate)||7 · 1.1^k
      d|възстановена разлика|reconstructed difference||Δ \frac{2 n + 1}{8}
      k_2|следващ номер|next index||=
      R|скорост при 4 бита|rate with 4 bits|bit/s|4 f_s''',
    (s) {
      _codec(s, (t) => (t < .5 ? .15 : .8) * sin(2 * pi * 4 * t), 90, (st, x) {
        final h = .0012 * pow(1.1, st[1]), e = x - st[0], n = (e.abs() / h * 4).floor().clamp(0, 7);
        st[0] += (e < 0 ? -1 : 1) * h * (2 * n + 1) / 8;
        st[1] = (st[1] + const [-1, -1, -1, -1, 2, 4, 6, 8][n]).clamp(0.0, 88.0);
        return (st[0], h * 6 - .9);
      }, name: tr('стъпка', 'step'));
      vals(s, ['Δ', 'k_2', 'R']);
    },
    fn: {
      'k_2': (v) => (v['k'] + const [-1, -1, -1, -1, 2, 4, 6, 8][v['n'].round()]).clamp(0.0, 88.0),
    },
    limits: 'Таблицата на стандарта съдържа закръглени цели стъпки. G.726 ползва друго правило.|The standard table holds rounded integer steps. G.726 uses a different rule.',
    tags: 'IMA G.726 говор компресия',
  ),
  _m(
    'delta',
    Level.university,
    'Делта модулация|Delta modulation',
    'Предава се по един бит: нагоре или надолу с една стъпка. При бърз сигнал стъпалата изостават.|One bit is sent each time: up or down by one step. A fast signal leaves the staircase behind.',
    'Постоянна стъпка и синусоидален сигнал.|Fixed step and a sine signal.',
    r'2 π f A ≤ Δ f_s',
    '''
      Δ|стъпка|step|V|0.1|0.01|0.5
      f_s|честота на дискретизация|sampling rate|kHz|32|4|256|log
      A|амплитуда|amplitude|V|0.8|0.1|1
      f|честота на сигнала|signal frequency|Hz|500|50|4000|log''',
    r'''
      S|най-голяма следена скорост|largest tracked slope|V/s|Δ f_s
      S_x|скорост на сигнала|signal slope|V/s|2 π f A
      A_m|най-голяма амплитуда без изоставане|largest amplitude without overload|V|\frac{Δ f_s}{2 π f}
      P_q|мощност на гранулния шум|granular noise power|V²|\frac{Δ^2}{3}''',
    (s) {
      final n = (2 * s['f_s'] / s['f']).round().clamp(4, 2000);
      _codec(s, (t) => s['A'] * sin(4 * pi * t), n, (st, x) {
        final e = x > st[0] ? 1.0 : -1.0;
        st[0] += e * s['Δ'];
        return (st[0], e);
      }, name: tr('битове', 'bits'));
      final ok = s['S_x'] <= s['S'];
      s.text(
        ok ? tr('следи сигнала', 'tracks the signal') : tr('претоварване по наклон', 'slope overload'),
        const Offset(390, 14),
        align: 1,
        c: ok ? C.green : C.red,
        bold: true,
      );
      vals(s, ['S', 'A_m']);
    },
    tags: 'slope overload granular noise',
  ),
  _m(
    'cvsd',
    Level.advanced,
    'Адаптивна делта модулация (CVSD)|Continuously variable slope delta (CVSD)',
    'Три еднакви бита подред означават, че стъпката е малка, и тя се увеличава. След това плавно спада.|Three equal bits in a row mean the step is too small, so it grows. Then it decays smoothly.',
    'Учебно правило: при три еднакви бита към стъпката се добавя δ; на всеки такт тя се умножава с b.|Teaching rule: after three equal bits δ is added to the step; on every clock it is multiplied by b.',
    r'Δ_{n+1} = b Δ_n + δ',
    '''
      δ|добавка|increment|V|0.01|0.001|0.05
      b|спадане на такт|decay per clock||0.95|0.8|0.995
      Δ_0|начална стъпка|initial step|V|0.02|0.001|0.2
      n|такта подред с добавка|clocks in a row with increment||8|0|60|int''',
    r'''
      Δ|стъпка след n такта|step after n clocks|V|b^n Δ_0 + δ \frac{1 - b^n}{1 - b}
      Δ_m|най-голяма стъпка|largest step|V|\frac{δ}{1 - b}
      m|време за спадане e пъти (тактове)|clocks to decay by e||-\frac{1}{\ln b}''',
    (s) {
      _codec(s, (t) => (t < .45 ? .2 : .85) * sin(2 * pi * 3 * t), 150, (st, x) {
        final e = x > st[0] ? 1.0 : -1.0;
        st[2] = e == st[3] ? st[2] + 1 : 1;
        st[3] = e;
        st[1] = max(.008, s['b'] * st[1] + (st[2] >= 3 ? s['δ'] : 0));
        st[0] += e * st[1];
        return (st[0], st[1] * 8 - .9);
      }, name: tr('стъпка', 'step'));
      vals(s, ['Δ', 'Δ_m']);
    },
    limits:
        'Стандартите (напр. за Bluetooth) задават свои константи и ограничения.|Standards (such as Bluetooth) define their own constants and limits.',
    tags: 'CVSD Bluetooth говор',
  ),
  _m(
    'dsss',
    Level.university,
    'Разширяване с кодова последователност (DSSS)|Direct-sequence spread spectrum (DSSS)',
    'Всеки бит се умножава с бърза известна поредица. Приемникът повтаря умножението и сигналът се събира, а смущението се разсейва.|Each bit is multiplied by a fast known sequence. The receiver repeats the multiplication: the signal adds up and interference spreads out.',
    'Приемникът знае поредицата и е точно синхронизиран.|The receiver knows the sequence and is exactly synchronised.',
    r'G = 10 \lg \frac{R_c}{R}',
    '''
      R|скорост на данните|data rate|kbit/s|10|1|1000|log
      N|чипове за бит|chips per bit||11|3|1023|int
      L|сигнал/смущение на входа|input signal-to-interference|dB|-5|-30|10''',
    r'''
      R_c|чипова скорост|chip rate|Hz|N R
      B|лента между нулите|null-to-null bandwidth|Hz|2 R_c
      G|печалба от обработката|processing gain|dB|10 \lg N
      L_o|след свиването|after despreading|dB|L + G''',
    (s) {
      const c = [1, -1, 1, 1, -1, 1, 1, 1, -1, -1, -1];
      double d(double t) => _bits[t.floor() % 16] * 2 - 1.0;
      double k(double t) => c[(t * 11).floor() % 11] * 1.0;
      timeline(
        s,
        [
          (tr('данни', 'data'), C.yellow, _pm(d)),
          (tr('код', 'code'), C.violet, _pm(k)),
          (tr('в ефира', 'on air'), C.teal, _pm((t) => d(t) * k(t))),
          (tr('приети', 'received'), C.green, _pm((t) => d(t) * k(t) * k(t))),
        ],
        4,
        unit: 'T',
      );
      vals(s, ['G', 'L_o', 'B']);
    },
    tags: 'CDMA GPS разширен спектър чип',
    limits: 'На рисунката има 11 чипа за бит. Белият шум не се намалява от разширяването.|The drawing has 11 chips per bit. Spreading does not reduce white noise.',
  ),
  _m(
    'fhss',
    Level.university,
    'Скачаща честота (FHSS)|Frequency hopping (FHSS)',
    'Предавателят и приемникът сменят канала по една и съща поредица. Смущение на един канал разваля само малка част от данните.|Transmitter and receiver change channel in the same order. Interference on one channel spoils only a small part of the data.',
    'Каналите се избират равновероятно и двете страни са синхронизирани.|Channels are chosen with equal probability and both sides are synchronised.',
    r'P = 1 - (1 - \frac{1}{N})^{K - 1}',
    '''
      N|брой канали|number of channels||79|4|200|int
      B|широчина на канал|channel width|MHz|1|0.01|5
      r|скокове в секунда|hops per second|Hz|1600|1|10000|log
      K|мрежи на едно място|networks in the same place||2|1|30|int''',
    r'''
      B_t|обща лента|total bandwidth|Hz|N B
      t|време на един канал|time on one channel|s|\frac{1}{r}
      P|вероятност за сблъсък в един скок|collision probability per hop||1 - (1 - \frac{1}{N})^{K - 1}''',
    (s) {
      const g = Rect.fromLTWH(70, 74, 300, 168);
      s.rect(g, C.line);
      final t = (s.t * 1.6).floor();
      for (var i = 0; i < 14; i++) {
        for (final (k, c) in [(0, C.teal), if (s['K'] > 1) (1, C.orange)]) {
          final y = (rnd((i + t) % 97, 7 + k) * 12).floor();
          s.rect(Rect.fromLTWH(g.left + i * g.width / 14 + 1, g.top + y * 14 + 1, g.width / 14 - 2, 12), c, fill: true, round: 2);
        }
      }
      s.text(tr('канал', 'channel'), const Offset(64, 74), align: 1, c: C.dim);
      s.text(tr('време →', 'time →'), const Offset(370, 246), align: 1, c: C.dim);
      vals(s, ['B_t', 't', 'P']);
    },
    tags: 'Bluetooth hopping разширен спектър',
  ),
  _m(
    'css',
    Level.advanced,
    'Чирп модулация (CSS)|Chirp spread spectrum (CSS)',
    'Символът е сигнал с плавно растяща честота. Началната честота казва числото, а сигналът се разпознава и под шума.|A symbol is a signal with steadily rising frequency. The starting frequency gives the number, and it can be detected below the noise.',
    'Линеен чирп; една от 2ᴷ начални честоти за символ.|Linear chirp; one of 2ᴷ starting frequencies per symbol.',
    r'T = \frac{2^K}{B}',
    '''
      K|битове за символ|bits per symbol||7|5|12|int
      B|широчина на лентата|bandwidth|kHz|125|10|500
      n|предадено число|number sent||40|0|4095|int''',
    r'''
      T|време за символ|symbol time|s|\frac{2^K}{B}
      m|скорост на честотата|chirp rate|Hz/s|\frac{B}{T}
      R|скорост без кодиране|uncoded bit rate|bit/s|\frac{K B}{2^K}
      G|печалба от обработката|processing gain|dB|10 K \lg 2
      f|начална честота|starting frequency|Hz|=''',
    (s) {
      final f0 = s['f'] / s['B'];
      final g = s.plot(const Rect.fromLTWH(60, 68, 316, 86), 0, 2, 0, 1, x: 't / T', y: 'f / B');
      for (final (a, o) in [(0.0, 0.0), (f0, 1.0)]) {
        s.line(g.at(o, a), g.at(o + 1 - a, 1), C.teal, 2.4);
        if (a > 0) s.line(g.at(o + 1 - a, 0), g.at(o + 1, a), C.teal, 2.4);
      }
      double ph(double t) => 2 * pi * (t < 1 ? 7 * t * t : 14 * (f0 * (t - 1) + sq(t - 1) / 2) - (t - 1 > 1 - f0 ? 14 * (t - 2 + f0) : 0));
      timeline(s, [('CSS', C.green, _pm((t) => sin(ph(t))))], 2, r: const Rect.fromLTWH(60, 190, 316, 66), unit: 'T');
      vals(s, ['T', 'R'], at: const Offset(12, 10));
    },
    fn: {'f': (v) => (v['n'] % pow(2, v['K'])) * v['B'] / pow(2, v['K'])},
    limits: 'Обобщен модел; реалните протоколи добавят кодиране, преамбюл и друго подреждане.|Generic model; real protocols add coding, a preamble and other mappings.',
    tags: 'LoRa chirp',
  ),
  _m(
    'dtmf',
    Level.school,
    'Тонално избиране (DTMF)|Dual-tone dialling (DTMF)',
    'Всеки бутон на телефона дава два тона: един за реда и един за колоната. Приемникът ги разпознава по двойката.|Each telephone key gives two tones, one for the row and one for the column. The receiver recognises the pair.',
    'Честотите са по препоръка ITU-T Q.23.|Frequencies follow ITU-T Recommendation Q.23.',
    r'u = A_1 \sin(2 π f_1 t) + A_2 \sin(2 π f_2 t)',
    '''
      n|бутон (0–15, по редове)|key (0–15, by rows)||4|0|15|int
      δ|отклонение на тона|tone error|%|0|-3|3''',
    '''
      f_1|нисък тон|low tone|Hz|=
      f_2|висок тон|high tone|Hz|=
      Δf|разлика между тоновете|difference between tones|Hz|f_2 - f_1''',
    (s) {
      final n = s['n'].round();
      for (final (i, k) in '123A456B789C*0#D'.split('').indexed) {
        final r = Rect.fromLTWH(56 + 34.0 * (i % 4), 74 + 30.0 * (i ~/ 4), 30, 26);
        s.rect(r, i == n ? C.yellow : C.line, fill: i == n, round: 5);
        s.mid(k, r.center, bold: true, c: i == n ? C.bg : C.text);
      }
      timeline(
        s,
        [
          ('f₁', C.orange, _pm((t) => sin(2 * pi * s['f_1'] * t * 1e-3))),
          ('f₂', C.blue, _pm((t) => sin(2 * pi * s['f_2'] * t * 1e-3))),
          ('f₁+f₂', C.teal, _pm((t) => .5 * (sin(2 * pi * s['f_1'] * t * 1e-3) + sin(2 * pi * s['f_2'] * t * 1e-3)))),
        ],
        8,
        r: const Rect.fromLTWH(250, 72, 134, 180),
        unit: 'ms',
      );
      vals(s, ['f_1', 'f_2']);
    },
    src: 'q23',
    fn: {
      'f_1': (v) => const [697, 770, 852, 941][v['n'].round() ~/ 4] * (1 + v['δ']),
      'f_2': (v) => const [1209, 1336, 1477, 1633][v['n'].round() % 4] * (1 + v['δ']),
    },
    tags: 'телефон бутон тон Goertzel',
    limits: 'Q.24 иска приемане при отклонение до 1,5 %. Нивата на двата тона обикновено леко се различават.|Q.24 requires acceptance up to 1.5 % error. The two tone levels usually differ slightly.',
  ),
  _m(
    'dmt',
    Level.advanced,
    'Дискретна многотонова модулация (DMT)|Discrete multitone (DMT)',
    'Линията се дели на много тонове. Всеки носи толкова бита, колкото позволява шумът при неговата честота.|The line is split into many tones. Each carries as many bits as the noise at its frequency allows.',
    'Сигнал/шум спада равномерно с честотата; най-много 15 бита на тон.|Signal-to-noise falls evenly with frequency; at most 15 bits per tone.',
    r'b_k = \t{⌊}\log2(1 + \frac{S_k}{Γ})\t{⌋}',
    '''
      N|брой тонове|number of tones||224|16|512|int
      L_0|сигнал/шум при първия тон|SNR of the first tone|dB|50|20|60
      a|спад за един тон|drop per tone|dB|0.15|0|0.5
      Γ|запас|margin|dB|9.8|0|20
      F|символи в секунда|symbols per second|Hz|4000|1000|8000''',
    '''
      n|битове в един символ|bits in one symbol||=
      R|скорост|bit rate|bit/s|n F
      b_1|битове в първия тон|bits in the first tone||=''',
    (s) {
      final n = s['N'].round();
      final g = s.plot(const Rect.fromLTWH(56, 70, 320, 180), 0, n + 1.0, 0, 16, x: tr('тон', 'tone'), y: 'bit');
      for (var k = 1; k <= n; k++) {
        final b = _load(s['L_0'], s['a'], s['Γ'], k);
        s.line(g.at(k * 1.0, 0), g.at(k * 1.0, b), C.teal, max(1.0, 260 / n));
      }
      vals(s, ['n', 'R']);
    },
    fn: {
      'n': (v) => [for (var k = 1; k <= v['N'].round(); k++) _load(v['L_0'], v['a'], v['Γ'], k)].fold(0.0, (a, b) => a + b),
      'b_1': (v) => _load(v['L_0'], v['a'], v['Γ'], 1),
    },
    tags: 'ADSL VDSL многоканална зареждане на битове',
    limits: 'За да е сигналът реален, спектърът се допълва със спрегнати стойности. Пилотните тонове не са отделени.|The spectrum is completed with conjugate values so the signal is real. Pilot tones are not set aside.',
  ),
  _m(
    'tcm',
    Level.advanced,
    'Кодирана модулация (TCM)|Trellis-coded modulation (TCM)',
    'Допълнителният бит отива в по-гъсто съзвездие, а не в по-широка лента. Кодът разрешава само далечни поредици от точки.|The extra bit goes into a denser constellation instead of more bandwidth. The code allows only distant sequences of points.',
    '8-PSK с код 2/3 на Унгербьок, сравнен с QPSK при същата скорост и мощност.|8-PSK with Ungerboeck’s rate-2/3 code, compared with QPSK at the same rate and power.',
    r'G = 10 \lg \frac{d^2}{2}',
    '''
      k|код: 0 – 4, 1 – 8, 2 – 16 състояния|code: 0 – 4, 1 – 8, 2 – 16 states||0|0|2|int
      n|ниво на разделяне|partition level||1|0|2|int''',
    r'''
      d_0|най-близки точки в 8-PSK|nearest points in 8-PSK||2 \sin \frac{π}{8}
      d_n|разстояние в поднабора|distance in the subset||2 \sin(2^n \frac{π}{8})
      d_2|свободно разстояние на квадрат|squared free distance||=
      G|асимптотична печалба|asymptotic gain|dB|10 \lg \frac{d_2}{2}''',
    (s) {
      final n = s['n'].round(), step = 1 << n;
      for (var g = 0; g < step; g++) {
        final o = Offset(200 + (g - (step - 1) / 2) * (step == 2 ? 130.0 : 92.0), 160), r = step == 4 ? 34.0 : (step == 2 ? 32.0 : 70.0);
        _dots(s, o, r, [for (var i = 0; i < 8; i++) (cos(i * pi / 4), sin(i * pi / 4))], C.line);
        _dots(s, o, r, [for (var i = g; i < 8; i += step) (cos(i * pi / 4), sin(i * pi / 4))], [C.orange, C.teal, C.blue, C.pink][g]);
      }
      s.mid(tr('всяко разделяне раздалечава точките', 'each split moves the points apart'), const Offset(200, 256), c: C.dim);
      vals(s, ['d_n', 'G']);
    },
    src: 'ungerboeck',
    fn: {
      'd_2': (v) => [4.0, 2 * sq(sqrt(2)) + sq(2 * sin(pi / 8)), sq(sqrt(2)) * 2 + 2 * sq(2 * sin(pi / 8))][v['k'].round()],
    },
    limits: 'Печалбата е за много малък шум; при 4 състояния я определят паралелните преходи.|The gain holds for very low noise; with 4 states it is set by the parallel transitions.',
    tags: 'Ungerboeck trellis решетка',
  ),
  _m(
    'amc',
    Level.university,
    'Адаптивна модулация|Adaptive modulation',
    'При добър канал се предават повече битове за символ, при лош – по-малко. Така връзката не прекъсва.|With a good channel more bits are sent per symbol, with a poor one fewer. So the link does not drop.',
    'Учебни режими с 1, 2, 4, 6 и 8 бита. Запасът Γ отчита допустимата грешка.|Teaching modes with 1, 2, 4, 6 and 8 bits. The margin Γ accounts for the allowed error rate.',
    r'b ≤ \log2(1 + \frac{S}{Γ})',
    '''
      L|сигнал/шум|signal-to-noise|dB|18|0|40
      Γ|запас|margin|dB|6|0|12
      W|символна скорост|symbol rate|MBd|10|0.1|100|log''',
    r'''
      x|възможни битове|possible bits||\log2(1 + 10^{\frac{L - Γ}{10}})
      b|избран режим|chosen mode||=
      R|скорост|bit rate|bit/s|b W''',
    (s) {
      double snr(double t) => s['L'] + 9 * sin(1.3 * t) + 4 * sin(3.1 * t + 1);
      double m(double l) => _mode(log(1 + pow(10, (l - s['Γ']) / 10)) / log(2));
      timeline(
        s,
        [(tr('сигнал/шум', 'SNR'), C.orange, (t) => (snr(t) + 14) / 68), (tr('битове', 'bits'), C.teal, (t) => m(snr(t)) / 8)],
        10,
        unit: tr('единици', 'units'),
      );
      vals(s, ['x', 'b', 'R']);
    },
    fn: {'b': (v) => _mode(v['x'])},
    tags: 'AMC MCS LTE Wi-Fi замиране',
    limits: 'Реалните системи избират режим по измерени грешки и ползват хистерезис, за да не превключват постоянно.|Real systems choose the mode from measured errors and use hysteresis to avoid constant switching.',
  ),
];

double _mode(double x) => const [8.0, 6.0, 4.0, 2.0, 1.0].firstWhere((b) => x >= b, orElse: () => 0);
double _load(double l0, double a, double g, int k) => (log(1 + pow(10, (l0 - a * (k - 1) - g) / 10)) / log(2)).floorToDouble().clamp(0.0, 15.0);

/// Кодер и декодер отчет по отчет: вход, възстановен сигнал и трети ред.
void _codec(Pen s, double Function(double) x, int n, (double, double) Function(List<double> state, double x) step, {String? name}) {
  final st = List.filled(6, 0.0), y = <(double, double)>[for (var i = 0; i < n; i++) step(st, x(i / n))];
  timeline(
    s,
    [
      (tr('вход', 'input'), C.yellow, _pm(x)),
      (tr('приет', 'received'), C.teal, _pm((t) => y[(t * n).floor().clamp(0, n - 1)].$1)),
      (name ?? tr('разлика', 'difference'), C.orange, _pm((t) => y[(t * n).floor().clamp(0, n - 1)].$2)),
    ],
    1,
    unit: '',
  );
}
