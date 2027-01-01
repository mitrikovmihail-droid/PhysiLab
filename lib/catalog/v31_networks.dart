import '../core/fec.dart' show tail, walsh;
import '../core/traffic.dart';
import 'compact.dart';
import 'draw.dart';
import 'kit.dart';

const _colors = [C.teal, C.orange, C.blue, C.violet, C.yellow, C.pink, C.green, C.red];
Color _col(int i) => _colors[i % 8];

Entry _nt(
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
  String? x,
  String? y,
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
  tags: tags,
  demos: [sc(ps, os, fn: fn, draw: draw, x: x, y: y, domains: domains)],
);

double _cdm(Vals v) {
  const a = [1.0, 1.0, -1.0];
  final own = v['k'].round(), sh = v['s'].round();
  var r = 0.0;
  for (var c = 0; c < 8; c++) {
    var y = 0.0;
    for (var u = 0; u < 3; u++) {
      y += a[u] * (u == own ? 1 : v['A']) * (1 - 2 * walsh(u + 1, c));
    }
    r += y * (1 - 2 * walsh(own + 1, (c + sh) % 8));
  }
  return r / 8;
}

final v31Networks = <Entry>[
  _nt(
    'fdm',
    Level.school,
    'Честотно мултиплексиране (FDM)|Frequency-division multiplexing (FDM)',
    'Всеки сигнал получава свое място в общата честотна лента. Между каналите се оставя празна ивица.|Each signal gets its own place in the shared band. An empty gap is left between channels.',
    'Каналите са еднакви и филтрите ги разделят напълно.|Channels are equal and the filters separate them completely.',
    'haykin',
    r'B = N b + (N - 1) g',
    '''
      N|канали|channels||12|2|24|int
      b|широчина на канал|channel width|kHz|3.1|1|200
      g|празна ивица|guard band|kHz|0.9|0|50
      f_1|начало на лентата|start of the band|kHz|60|0|1000
      n|избран канал|chosen channel||4|1|24|int''',
    r'''
      B|обща лента|total bandwidth|Hz|N b + (N - 1) g
      f_n|среда на избрания канал|centre of the chosen channel|Hz|f_1 + (n - 1) (b + g) + \frac{b}{2}
      η|използвана лента|used share|%|100 \frac{N b}{B}''',
    (s) {
      final n = s['N'].round(), k = 316 / s['B'];
      s.arrow(const Offset(52, 200), const Offset(388, 200), C.dim, w: 1.3);
      for (var i = 0; i < n; i++) {
        final x = 60 + i * (s['b'] + s['g']) * k, w = s['b'] * k, on = i == s['n'] - 1;
        final e = min(4.0, w / 4);
        s.poly([Offset(x, 200), Offset(x + e, 110), Offset(x + w - e, 110), Offset(x + w, 200)], on ? C.yellow : _col(i), w: on ? 3 : 1.8);
        if (n <= 14) s.mid('${i + 1}', Offset(x + w / 2, 160), c: on ? C.yellow : C.dim, size: 11);
      }
      s.text('f', const Offset(384, 206), align: 1, c: C.dim);
      vals(s, ['B', 'f_n', 'η']);
    },
    limits: 'Номер над броя на каналите показва къде би бил следващият.|A number above the channel count shows where a further channel would be.',
    tags: 'мултиплексиране радио канали защитна ивица',
  ),
  _nt(
    'cdm',
    Level.advanced,
    'Кодово мултиплексиране (CDM)|Code-division multiplexing (CDM)',
    'Сигналите минават заедно, но всеки е умножен със свой код. Сходството с точния код отделя само нужния.|Signals travel together, each multiplied by its own code. Correlation with the right code picks out only the wanted one.',
    'Три сигнала с кодове на Уолш от 8 чипа: първият и вторият предават +1, третият −1.|Three signals with 8-chip Walsh codes: the first and second send +1, the third −1.',
    'proakis',
    r'r = \frac{1}{8} \t{Σ} y_i w_i',
    '''
      k|приеман сигнал (0–2)|received signal (0–2)||0|0|2|int
      A|сила на чуждите сигнали|strength of the other signals||1|0|10
      s|грешка в синхронизацията (чипове)|timing error (chips)||0|0|7|int''',
    '''
      r|резултат от сравнението|correlation result||=
      d|вярна стойност|true value||=
      e|отклонение|deviation||r - d''',
    (s) {
      const a = [1.0, 1.0, -1.0];
      final k = s['k'].round();
      double w(int u, double t) => 1.0 - 2 * walsh(u + 1, t.floor() % 8);
      double y(double t) => [for (var u = 0; u < 3; u++) a[u] * (u == k ? 1 : s['A']) * w(u, t)].fold(0.0, (p, q) => p + q);
      timeline(
        s,
        [
          for (var u = 0; u < 3; u++) ('w${'₁₂₃'[u]}', u == k ? C.yellow : C.dim, (t) => .5 + .5 * w(u, t)),
          (tr('общо', 'sum'), C.teal, (t) => .5 + .5 * y(t) / (1 + 2 * s['A'])),
          ('y·w', C.orange, (t) => .5 + .5 * y(t) * w(k, t + s['s']) / (1 + 2 * s['A'])),
        ],
        8,
        unit: tr('чипа', 'chips'),
      );
      vals(s, ['r', 'e']);
    },
    fn: {'r': _cdm, 'd': (v) => v['k'] > 1.5 ? -1 : 1},
    limits: 'При грешка в синхронизацията кодовете вече не са перпендикулярни и силните чужди сигнали пречат.|With a timing error the codes are no longer orthogonal and strong foreign signals interfere.',
    tags: 'код Walsh ортогонален',
  ),
  _nt(
    'statmux',
    Level.advanced,
    'Статистическо мултиплексиране|Statistical multiplexing',
    'Източниците рядко предават всички наведнъж. Затова общата линия може да е по-малка от сбора им.|Sources rarely all transmit at once. So the shared line can be smaller than their sum.',
    'Независими източници, всеки активен с вероятност p; няма буфер.|Independent sources, each active with probability p; no buffer.',
    'kleinrock',
    r'P = \t{Σ}_{i > n} \frac{N!}{i! (N - i)!} p^i (1 - p)^{N - i}',
    '''
      N|източници|sources||30|1|100|int
      p|активност|activity||0.2|0.01|0.99
      n|места в линията|places on the line||10|1|100|int
      r|скорост на източник|source rate|Mbit/s|1|0.01|100|log''',
    r'''
      C|скорост на линията|line rate|bit/s|n r
      m|средно активни|active on average||N p
      P|вероятност за претоварване|overload probability||=
      G|печалба спрямо постоянни места|gain over fixed places||\frac{N}{n}''',
    (s) {
      final n = s['N'].round();
      double act(double t) => [for (var i = 0; i < n; i++) rnd(i * 131 + t.floor() % 60, 3) < s['p'] ? 1 : 0].fold(0.0, (a, b) => a + b);
      final g = s.plot(
        const Rect.fromLTWH(56, 84, 320, 166),
        0,
        60,
        0,
        max(n * 1.0, s['n']) * 1.05,
        x: tr('време', 'time'),
        y: tr('активни', 'active'),
      );
      for (var i = 0; i < 60; i++) {
        final a = act(i * 1.0);
        s.line(g.at(i + .5, 0), g.at(i + .5, a), a > s['n'] ? C.red : C.teal, 3.6);
      }
      g.hline(s['n'], C.yellow, 'n');
      vals(s, ['m', 'P', 'G']);
    },
    fn: {'P': (v) => tail(v['N'].round(), v['n'].round(), v['p'])},
    limits: 'С буфер загубите намаляват, но се появява закъснение.|A buffer lowers losses but adds delay.',
    tags: 'пакети буфер bufferless',
  ),
  _nt(
    'sdm',
    Level.advanced,
    'Пространствено мултиплексиране (MIMO)|Spatial multiplexing (MIMO)',
    'Две антени предават различни данни на една честота. Приемникът ги разделя, ако пътищата са достатъчно различни.|Two antennas send different data on one frequency. The receiver separates them if the paths differ enough.',
    'Симетричен канал 2 × 2 с познати коефициенти и поделена мощност.|Symmetric 2 × 2 channel with known coefficients and equally shared power.',
    'proakis',
    r'C = \t{Σ} \log2(1 + \frac{ρ σ_i^2}{2})',
    '''
      L|сигнал/шум|signal-to-noise|dB|20|0|40
      k|сходство на пътищата|similarity of the paths||0.3|0|1''',
    r'''
      ρ|отношение като число|ratio as a number||10^{\frac{L}{10}}
      σ_1|първи подканал|first subchannel||1 + k
      σ_2|втори подканал|second subchannel||1 - k
      C|два потока|two streams|bit/s/Hz|\log2(1 + \frac{ρ σ_1^2}{2}) + \log2(1 + \frac{ρ σ_2^2}{2})
      C_0|една антена|one antenna|bit/s/Hz|\log2(1 + ρ)''',
    (s) {
      for (var i = 0; i < 2; i++) {
        for (final x in [70.0, 330.0]) {
          final y = 120.0 + 90 * i;
          s.line(Offset(x, y), Offset(x, y - 26), C.steel, 3);
          s.poly([Offset(x - 11, y - 38), Offset(x, y - 26), Offset(x + 11, y - 38)], C.steel, w: 3);
        }
        for (var j = 0; j < 2; j++) {
          final a = Offset(82, 94.0 + 90 * i), b = Offset(318, 94.0 + 90 * j), g = i == j ? 1.0 : s['k'];
          s.line(a, b, (i == 0 ? C.teal : C.orange).withValues(alpha: .15 + .55 * g), 1 + 2 * g);
          for (var q = 0; q < 3; q++) {
            if (g > .02) s.circle(Offset.lerp(a, b, (s.t * .4 + q / 3) % 1)!, 2 + 3 * g, i == 0 ? C.teal : C.orange, fill: true);
          }
        }
      }
      bars(s, [('C', s['C'], C.teal), ('C₀', s['C_0'], C.dim)], r: const Rect.fromLTWH(90, 226, 230, 38), f: (v) => fmt(v, 3));
      vals(s, ['C', 'C_0']);
    },
    limits: 'При k = 1 двата пътя са еднакви и остава само един поток. Във влакна ролята на антените поемат отделни сърцевини или модове.|With k = 1 both paths are equal and only one stream remains. In fibres separate cores or modes play the role of antennas.',
    tags: 'SDM MIMO Wi-Fi 5G антени ранг',
  ),
  _nt(
    'pdm',
    Level.university,
    'Поляризационно мултиплексиране|Polarisation multiplexing',
    'Две вълни на една честота трептят перпендикулярно и носят различни данни. Завъртане на приемника ги смесва.|Two waves on one frequency vibrate at right angles and carry different data. Rotating the receiver mixes them.',
    'Линейни поляризации; единствената причина за смесване е ъгълът.|Linear polarisations; the angle is the only cause of mixing.',
    'balanis',
    r'X = 20 \lg(\cot θ)',
    '''
      θ|завъртане на приемника|receiver rotation|°|10|0.5|89
      R|скорост на един поток|rate of one stream|Gbit/s|100|1|400''',
    r'''
      P_1|мощност от своя сигнал|power from the wanted signal||(\cos θ)^2
      P_2|мощност от чуждия|power from the other||(\sin θ)^2
      X|разделяне|isolation|dB|20 \lg(\cot θ)
      R_2|обща скорост|total rate|bit/s|2 R''',
    (s) {
      const o = Offset(110, 160);
      for (final (a, c, n) in [(0.0, C.teal, '1'), (pi / 2, C.orange, '2')]) {
        final d = Offset(cos(a), -sin(a)) * 62;
        s.line(o - d, o + d, c, 1.4, true);
        s.circle(o + d * sin(4 * s.t + a), 6, c, fill: true);
        s.mid(n, o + d * 1.2, c: c, bold: true);
      }
      final q = Offset(cos(s['θ']), -sin(s['θ'])) * 74;
      s.arrow(o - q, o + q, C.yellow);
      bars(s, [('1', s['P_1'], C.teal), ('2', s['P_2'], C.orange)], r: const Rect.fromLTWH(220, 120, 110, 74), f: (v) => fmt(v, 3));
      vals(s, ['X', 'P_2']);
    },
    limits: 'Дъждът и отраженията също смесват поляризациите. В оптиката приемникът ги разделя изчислително.|Rain and reflections also mix polarisations. In optics the receiver separates them by computation.',
    tags: 'поляризация XPD оптика сателит',
  ),
  _nt(
    'oam',
    Level.advanced,
    'Мултиплексиране с орбитален момент (OAM)|Orbital angular momentum multiplexing (OAM)',
    'Фазата на лъча е усукана като витло. Лъчи с различен брой завъртания могат да се разделят един от друг.|The beam’s phase is twisted like a screw. Beams with different numbers of turns can be told apart.',
    'Лъч на Лагер–Гаус без радиални пръстени, точно насочен приемник.|Laguerre–Gauss beam without radial rings and an exactly aligned receiver.',
    'saleh',
    r'u ∝ \e{i l φ},  r = w \sqrt{\frac{¦l¦}{2}}',
    '''
      l|завъртания на фазата|phase turns||2|-6|6|int
      λ|дължина на вълната|wavelength|nm|1550|400|2000
      w_0|най-тясно място|beam waist|mm|5|0.5|20
      z|разстояние|distance|m|50|0|1000''',
    r'''
      z_R|дължина на Рейли|Rayleigh length|m|\frac{π w_0^2}{λ}
      w|радиус на лъча|beam radius|m|w_0 \sqrt{1 + (\frac{z}{z_R})^2}
      r|радиус на светлия пръстен|radius of the bright ring|m|=
      L|орбитален момент на фотон (в ħ)|orbital momentum per photon (in ħ)||l''',
    (s) {
      const o = Offset(200, 160);
      final l = s['l'].round();
      for (var i = 0; i < 13; i++) {
        for (var a = 0; a < 48; a++) {
          final q = (i + .5) / 13 * 2.6, i2 = pow(q, 2.0 * l.abs()) * exp(-2 * q * q), m = l == 0 ? 1.0 : pow(l.abs() / 2, l.abs()) * exp(-l.abs());
          final f = a * 2 * pi / 48, p = .5 + .5 * cos(l * f - 3 * s.t);
          s.circle(
            o + Offset(cos(f), -sin(f)) * (q * 34),
            3.4,
            Color.lerp(C.blue, C.orange, p)!.withValues(alpha: clamp01(i2 / m * .95 + .03)),
            fill: true,
          );
        }
      }
      vals(s, ['r', 'w', 'L']);
    },
    fn: {'r': (v) => v['w'] * sqrt(v['l'].abs() / 2)},
    limits: 'Лъчите с повече завъртания са по-широки и искат по-голям приемник, затова каналите не са безкрайно много.|Beams with more turns are wider and need a larger receiver, so the number of channels is not unlimited.',
    tags: 'OAM вихър Лагер Гаус усукан',
  ),
  _nt(
    'fdma',
    Level.school,
    'Достъп с честотно разделяне (FDMA)|Frequency-division multiple access (FDMA)',
    'Всеки потребител получава своя честота, докато трае връзката. Така са работили първите мобилни мрежи.|Each user gets a frequency for the whole connection. The first mobile networks worked this way.',
    'Постоянна ширина на каналите и еднакво отстояние.|Fixed channel width and equal spacing.',
    'proakis',
    r'N = \t{⌊}\frac{B - 2 g}{Δ}\t{⌋}',
    '''
      B|налична лента|available band|MHz|12.5|0.5|50
      Δ|отстояние на каналите|channel spacing|kHz|30|5|400
      g|празна ивица в краищата|guard at the edges|kHz|10|0|500
      K|клетки с различни честоти|cells with different frequencies||7|1|12|int''',
    r'''
      N|канали|channels||=
      M|канали в една клетка|channels per cell||\frac{N}{K}
      P_n|топлинен шум в един канал|thermal noise in one channel|W|k_B 290 Δ''',
    (s) {
      final m = 8;
      for (var i = 0; i < m; i++) {
        final y = 82.0 + i * 20, on = rnd(i + (s.t * .5 + rnd(i, 4)).floor() * 17, 2) < .75;
        s.line(Offset(70, y + 8), Offset(330, y + 8), C.line, 1);
        s.rect(Rect.fromLTWH(70, y, 260, 15), on ? _col(i) : C.line, fill: on, round: 3);
        s.text('f${'₁₂₃₄₅₆₇₈'[i]}', Offset(60, y), align: 1, c: _col(i), size: 11);
        s.text(on ? tr('зает', 'busy') : tr('свободен', 'free'), Offset(338, y), c: on ? C.text : C.dim, size: 10.5);
      }
      vals(s, ['N', 'M']);
    },
    fn: {'N': (v) => max(0.0, ((v['B'] - 2 * v['g']) / v['Δ'] + 1e-9).floorToDouble())},
    limits: 'Показани са само осем от каналите.|Only eight of the channels are drawn.',
    tags: 'мобилни AMPS клетка',
  ),
  _nt(
    'tdma',
    Level.university,
    'Достъп с времево разделяне (TDMA)|Time-division multiple access (TDMA)',
    'Потребителите се редуват в къси отрязъци време. Празнините пазят от застъпване, когато телефоните са на различно разстояние.|Users take turns in short time slots. Gaps prevent overlap when phones are at different distances.',
    'Телефоните започват по часовника, който чуват от станцията.|Phones start by the clock they hear from the base station.',
    'proakis',
    r'd = \frac{c t_g}{2}',
    '''
      T|кадър|frame|ms|4.615|0.1|100
      N|отрязъци|slots||8|1|32|int
      g|празнина|guard time|µs|30|1|300
      R|скорост в отрязъка|rate in the slot|kbit/s|270.833|1|10000|log''',
    r'''
      t|продължителност на отрязък|slot time|s|\frac{T}{N}
      b|битове в отрязък|bits per slot||R (t - g)
      R_1|средна скорост на потребител|average user rate|bit/s|\frac{b}{T}
      d|най-голямо разстояние без поправка|largest distance without correction|m|\frac{c g}{2}''',
    (s) {
      final n = s['N'].round();
      timeline(
        s,
        [
          for (var u = 0; u < min(4, n); u++)
            ('${tr('тел.', 'user')} ${u + 1}', _col(u), (t) => (t * n).floor() % n == u && (t * n) % 1 < .94 ? 1 : 0),
          (tr('станция', 'base'), C.text, (t) => (t * n) % 1 < .94 ? .9 : 0),
        ],
        2,
        unit: 'T',
      );
      vals(s, ['t', 'R_1', 'd']);
    },
    tags: 'GSM отрязък timing advance',
    limits: 'GSM измерва закъснението и нарежда на телефона да предава по-рано, затова клетката може да е по-голяма.|GSM measures the delay and tells the phone to send earlier, so the cell can be larger.',
  ),
  _nt(
    'cdma',
    Level.university,
    'Достъп с кодово разделяне (CDMA)|Code-division multiple access (CDMA)',
    'Всички говорят едновременно на една честота с различни кодове. Другите се чуват като шум, затова мощностите трябва да са равни.|All talk at once on one frequency with different codes. The others sound like noise, so their powers must be equal.',
    'Една клетка, само смущения от другите; чуждите сигнали са като бял шум.|One cell, interference only; other signals act as white noise.',
    'proakis',
    r'\frac{E_b}{I_0} = \frac{W / R}{(N - 1) a}',
    '''
      W|чипова скорост|chip rate|MHz|1.2288|0.1|20
      R|скорост на данните|data rate|kbit/s|9.6|1|500|log
      N|потребители|users||20|2|200|int
      a|сила на чуждите спрямо своя|strength of others relative to wanted||1|0.1|20|log
      L|нужно E_b/I_0|required E_b/I_0|dB|6|0|15''',
    r'''
      G|разширение|spreading||\frac{W}{R}
      E|получено E_b/I_0|achieved E_b/I_0|dB|10 \lg \frac{G}{(N - 1) a}
      N_m|най-много потребители|most users||1 + \frac{G}{a 10^{\frac{L}{10}}}''',
    (s) {
      const b = Offset(200, 160);
      final n = min(40, s['N'].round()), ok = s['E'] >= s['L'];
      s.line(b + const Offset(0, 14), b + const Offset(0, -16), C.steel, 4);
      s.circle(b + const Offset(0, -20), 5, C.yellow, fill: true);
      for (var i = 0; i < n; i++) {
        final a = i * 2.39996, r = 34 + 62 * sqrt((i + .5) / n), p = b + Offset(cos(a) * r * 1.7, sin(a) * r * .9);
        s.circle(p, i == 0 ? 6 : 3 + min(4, s['a']), i == 0 ? C.yellow : _col(i), fill: true);
        s.circle(p, 6 + (s.t * 12 + i * 3) % 16, (i == 0 ? C.yellow : _col(i)).withValues(alpha: .3));
      }
      s.text(
        ok ? tr('връзката е добра', 'link is good') : tr('твърде много смущения', 'too much interference'),
        const Offset(388, 14),
        align: 1,
        bold: true,
        c: ok ? C.green : C.red,
      );
      vals(s, ['E', 'N_m']);
    },
    limits: 'Не са отчетени шумът, съседните клетки и паузите в говора.|Noise, neighbouring cells and pauses in speech are ignored.',
    tags: 'близък далечен near-far power control 3G',
  ),
  _nt(
    'ofdma',
    Level.advanced,
    'Достъп с много носещи (OFDMA)|Orthogonal frequency-division multiple access (OFDMA)',
    'Много тесни носещи се раздават на групи между потребителите и разпределението се сменя непрекъснато.|Many narrow carriers are handed out in groups to users, and the allocation keeps changing.',
    'Групи от 12 носещи; всички са точно синхронизирани.|Groups of 12 carriers; all are exactly synchronised.',
    'proakis',
    r'T = \frac{1}{Δf} + T_g',
    '''
      Δf|отстояние на носещите|carrier spacing|kHz|15|15|120
      M|групи общо|groups in total||50|6|100|int
      m|групи на потребителя|groups of the user||10|1|100|int
      b|битове в символ|bits per symbol||4|1|8|int
      g|защитно време|guard time|µs|4.7|0.5|17''',
    r'''
      T|време за символ|symbol time|s|\frac{1}{Δf} + g
      B|обща лента|total bandwidth|Hz|12 M Δf
      R|скорост на потребителя|user rate|bit/s|=
      e|загуба от защитното време|loss from guard time|%|100 \frac{g}{T}''',
    (s) {
      final f = (s.t * 1.2).floor();
      for (var r = 0; r < 12; r++) {
        for (var c = 0; c < 16; c++) {
          final own = rnd(r + 12 * ((c + f) ~/ 2 % 50), 9) < min(1, s['m'] / s['M']), u = 1 + (rnd(r + 12 * ((c + f) ~/ 2 % 50), 5) * 3).floor();
          s.rect(Rect.fromLTWH(70 + c * 19, 76 + r * 14.0, 17, 12), own ? C.yellow : _col(u + 1).withValues(alpha: .45), fill: true, round: 2);
        }
      }
      s.text(tr('група', 'group'), const Offset(62, 76), align: 1, c: C.dim, size: 11);
      s.text(tr('време →', 'time →'), const Offset(374, 248), align: 1, c: C.dim);
      vals(s, ['R', 'B', 'e']);
    },
    fn: {'R': (v) => 12 * v['b'] / v['T'] * min(v['m'], v['M'])},
    limits: 'Без служебните сигнали и кодирането, които в LTE и 5G отнемат част от скоростта.|Without control signals and coding, which take part of the rate in LTE and 5G.',
    tags: 'LTE 5G Wi-Fi 6 ресурсен блок',
  ),
  _nt(
    'csma',
    Level.university,
    'Слушане преди предаване (CSMA)|Carrier-sense multiple access (CSMA)',
    'Устройството първо слуша и предава само при свободен канал. Две могат да започнат едновременно и да се сблъскат.|A device listens first and sends only when the channel is free. Two may still start together and collide.',
    'Всяка от N станции започва в даден отрязък с вероятност p.|Each of N stations starts in a slot with probability p.',
    'tanenbaum',
    r'S = N p (1 - p)^{N - 1}',
    '''
      N|станции с данни|stations with data||10|1|50|int
      p|вероятност за опит|attempt probability||0.1|0.001|0.9
      d|най-дълъг път|longest path|m|500|1|3000
      R|скорост|bit rate|Mbit/s|10|1|1000''',
    r'''
      S|успех в отрязък|success per slot||N p (1 - p)^{N - 1}
      Q|сблъсък в отрязък|collision per slot||1 - (1 - p)^N - S
      p_m|най-добра вероятност|best probability||\frac{1}{N}
      L|най-къс кадър при CSMA/CD|shortest frame with CSMA/CD|bit|\frac{2 d R}{2 · 10^8}|Кадърът трябва да трае поне докато сблъсъкът се върне.|The frame must last until news of a collision returns.''',
    (s) {
      final f = (s.t * 2).floor(), n = min(6, s['N'].round());
      for (var u = 0; u <= n; u++) {
        s.text(u == n ? tr('канал', 'channel') : '${u + 1}', Offset(62, 80.0 + u * 24), align: 1, c: u == n ? C.text : _col(u), size: 11);
        for (var c = 0; c < 15; c++) {
          final act = [for (var i = 0; i < n; i++) rnd(i + 50 * ((c + f) % 80), 8) < s['p'] * s['N'] / n],
              k = act.where((x) => x).length,
              r = Rect.fromLTWH(70 + 20.0 * c, 80.0 + u * 24, 18, 16);
          if (u < n) {
            s.rect(r, act[u] ? _col(u) : C.line, fill: act[u], round: 3);
          } else {
            s.rect(r, k == 0 ? C.line : (k == 1 ? C.green : C.red), fill: k > 0, round: 3);
          }
        }
      }
      vals(s, ['S', 'Q', 'p_m'], at: const Offset(12, 10));
    },
    limits: 'Wi-Fi (CSMA/CA) не чува сблъсъка, а изчаква случайно време и иска потвърждение.|Wi-Fi (CSMA/CA) cannot hear a collision; it waits a random time and needs an acknowledgement.',
    tags: 'Ethernet Wi-Fi сблъсък CSMA/CD CSMA/CA',
  ),
  _nt(
    'topology',
    Level.school,
    'Мрежови топологии|Network topologies',
    'Топологията показва кой с кого е свързан. От нея зависи колко кабела трябват и какво спира при прекъсване.|The topology shows who is connected to whom. It decides how many cables are needed and what stops when one breaks.',
    'Физически връзки; при звездата устройството в средата не се брои.|Physical links; in the star the central device is not counted.',
    'tanenbaum',
    r'L = \frac{N (N - 1)}{2}',
    '''
      k|вид: 0 шина, 1 звезда, 2 пръстен, 3 пълна|type: 0 bus, 1 star, 2 ring, 3 full mesh||1|0|3|int
      N|устройства|devices||6|3|10|int''',
    '''
      L|връзки|links||=
      h|най-много стъпки|most hops||=|При шина и звезда се броят отсечките между устройствата през общата част.|For bus and star, segments between devices through the shared part are counted.
      c|откъснати при една скъсана връзка|cut off by one broken link||=''',
    (s) {
      final n = s['N'].round(), k = s['k'].round();
      const o = Offset(200, 158);
      final p = [
        for (var i = 0; i < n; i++)
          k == 0
              ? Offset(50 + 300 * (i + .5) / n, i.isEven ? 100 : 220)
              : o + Offset(cos(-pi / 2 + 2 * pi * i / n) * 105, sin(-pi / 2 + 2 * pi * i / n) * 78),
      ];
      void l(Offset a, Offset b) => s.line(a, b, C.steel, k == 3 ? 1.2 : 2.4);
      if (k == 0) l(const Offset(40, 160), const Offset(360, 160));
      for (var i = 0; i < n; i++) {
        if (k == 0) l(p[i], Offset(p[i].dx, 160));
        if (k == 1) l(p[i], o);
        if (k == 2) l(p[i], p[(i + 1) % n]);
        if (k == 3) {
          for (var j = 0; j < i; j++) {
            l(p[i], p[j]);
          }
        }
      }
      final a = (s.t / 2).floor() % n, b = (a + 1 + (s.t / 2).floor() ~/ n % (n - 1)) % n, u = s.t / 2 % 1;
      final path = switch (k) {
        0 => [p[a], Offset(p[a].dx, 160), Offset(p[b].dx, 160), p[b]],
        1 => [p[a], o, p[b]],
        2 => [for (var i = 0; i <= (b - a) % n; i++) p[(a + i) % n]],
        _ => [p[a], p[b]],
      };
      if (k == 1) s.rect(Rect.fromCenter(center: o, width: 34, height: 22), C.violet, fill: true, round: 4);
      for (final (i, q) in p.indexed) {
        s.circle(q, 12, i == a ? C.yellow : (i == b ? C.green : C.blue), fill: true);
        s.mid('${i + 1}', q, c: C.bg, bold: true);
      }
      final x = u * (path.length - 1), i = x.floor().clamp(0, path.length - 2);
      s.circle(Offset.lerp(path[i], path[i + 1], x - i)!, 6, C.orange, fill: true);
      vals(s, ['L', 'h', 'c']);
    },
    fn: {
      'L': (v) => [v['N'], v['N'], v['N'], v['N'] * (v['N'] - 1) / 2][v['k'].round()],
      'h': (v) => [3.0, 2.0, (v['N'] / 2).floorToDouble(), 1.0][v['k'].round()],
      'c': (v) => v['k'] < 1.5 ? 1 : 0,
    },
    limits: 'Логическата топология може да е различна: Ethernet със суич е звезда, но кадрите минават като по точка–точка връзки. При скъсана обща шина мрежата се разделя.|The logical topology can differ: switched Ethernet is a star but acts as point-to-point links. If the shared bus breaks, the network splits.',
    tags: 'шина звезда пръстен mesh bus star ring',
  ),
  _nt(
    'protocols',
    Level.university,
    'Мрежови протоколи и капсулиране|Network protocols and encapsulation',
    'Всеки слой добавя свой етикет пред данните, както писмо в плик. Приемникът ги сваля в обратен ред.|Each layer adds its own label to the data, like a letter in an envelope. The receiver removes them in reverse order.',
    'TCP/IPv4 върху Ethernet, заглавия без допълнителни полета.|TCP/IPv4 over Ethernet, headers without options.',
    'tanenbaum',
    r'η = \frac{D}{D + 78 n}',
    '''
      D|данни за изпращане, байтове|data to send, bytes||10000|1|100000|log
      M|най-голям пакет (MTU), байтове|largest packet (MTU), bytes||1500|576|9000
      R|скорост на линията|line rate|Mbit/s|100|1|10000|log''',
    r'''
      n|пакети|packets||=
      W|общо по линията|total on the line|bit|8 (D + 78 n)|Заглавия 20 + 20 + 14, контролна сума 4, начало 8 и пауза 12 байта.|Headers 20 + 20 + 14, checksum 4, preamble 8 and gap 12 bytes.
      η|полезен дял|useful share|%|100 \frac{D}{D + 78 n}
      t|време за изпращане|sending time|s|\frac{W}{R}''',
    (s) {
      final names = [(tr('данни', 'data'), C.yellow), ('TCP', C.green), ('IP', C.blue), ('Ethernet', C.violet)];
      final f = (s.t * .7) % 9, k = f < 4 ? f.floor() : (f < 5 ? 3 : max(0, 8 - f.floor()));
      for (var i = 0; i < 4; i++) {
        final y = 82.0 + 44 * i;
        s.text(names[i].$1, Offset(90, y + 6), align: 1, c: names[i].$2, bold: i == k, size: 12);
        for (var j = i; j >= 0; j--) {
          final w = j == 0 ? 120.0 : 34.0, x = 230.0 - j * 36 + (j == 0 ? 0 : 0);
          s.rect(Rect.fromLTWH(x, y, w, 26), names[j].$2, fill: i == k, round: 4);
          if (j > 0) s.mid(const ['', '20', '20', '14'][j], Offset(x + 17, y + 13), size: 11, c: i == k ? C.bg : C.dim);
        }
        if (i == 3) {
          s.rect(Rect.fromLTWH(352, y, 22, 26), C.violet, fill: i == k, round: 4);
          s.mid('4', Offset(363, y + 13), size: 11, c: i == k ? C.bg : C.dim);
        }
      }
      vals(s, ['n', 'η'], at: const Offset(12, 10));
    },
    fn: {'n': (v) => (v['D'] / (v['M'].round() - 40)).ceilToDouble()},
    limits: 'OSI със седем слоя е модел за сравнение; TCP/IP е по-прост. Потвържденията и установяването на връзка не са включени.|The seven-layer OSI is a reference model; TCP/IP is simpler. Acknowledgements and connection set-up are not included.',
    tags: 'OSI TCP IP Ethernet заглавие слой MTU',
  ),
  _nt(
    'poisson',
    Level.university,
    'Поасонов поток от повиквания|Poisson call arrivals',
    'Повикванията идват случайно и независимо. Формулата дава вероятността за точно k от тях за дадено време.|Calls arrive randomly and independently. The formula gives the probability of exactly k of them in a given time.',
    'Постоянна средна честота и независими повиквания.|Constant average rate and independent calls.',
    'kleinrock',
    r'P(k) = \frac{(λ t)^k}{k!} \e{-λ t}',
    '''
      λ|повиквания за минута|calls per minute|1/min|4|0.1|20
      t|време|time|min|1|0.1|5
      k|търсен брой|number asked for||3|0|40|int''',
    r'''
      m|среден брой|mean number||λ t
      P|вероятност за точно k|probability of exactly k||=
      P_0|вероятност за нито едно|probability of none||\e{-λ t}
      τ|средно между две|average time between two|s|\frac{1}{λ}''',
    (s) {
      final m = s['m'], n = max(8, (m + 4 * sqrt(m) + 2).ceil());
      double p(int k) => exp(-m + k * log(m) - [for (var i = 2; i <= k; i++) log(i)].fold(0.0, (a, b) => a + b));
      var top = 0.0;
      for (var i = 0; i <= n; i++) {
        top = max(top, p(i));
      }
      final g = s.plot(const Rect.fromLTWH(56, 84, 320, 126), -.6, n + .6, 0, top * 1.1, x: 'k', y: 'P');
      for (var i = 0; i <= n; i++) {
        s.line(g.at(i * 1.0, 0), g.at(i * 1.0, p(i)), i == s['k'] ? C.yellow : C.teal, min(14.0, 220 / n));
      }
      final r = Rng(5);
      var x = -(s.t * 40);
      for (var i = 0; i < 400 && x < 330; i++) {
        x += -log(max(1e-9, r.next())) * 330 / max(m, .5);
        if (x > 0 && x < 316) s.line(Offset(58 + x, 238), Offset(58 + x, 252), C.orange, 2);
      }
      s.line(const Offset(56, 252), const Offset(376, 252), C.line);
      vals(s, ['m', 'P', 'P_0']);
    },
    fn: {
      'P': (v) => exp(-v['m'] + v['k'] * log(v['m']) - [for (var i = 2; i <= v['k']; i++) log(i)].fold(0.0, (a, b) => a + b)),
    },
    tags: 'Поасон опашки трафик случаен',
  ),
  _nt(
    'erlang',
    Level.school,
    'Трафик в ерланги|Traffic in erlangs',
    'Един ерланг е една линия, заета през цялото време. Умножава се колко често се обажда някой по колко дълго говори.|One erlang is one line busy all the time. Multiply how often people call by how long they talk.',
    'Средни стойности за час с постоянно натоварване.|Averages over an hour with constant load.',
    'kleinrock',
    r'A = λ h',
    '''
      λ|повиквания за час|calls per hour|1/h|120|1|2000|log
      h|среден разговор|average call|min|3|0.1|60
      n|линии|lines||10|1|100|int''',
    r'''
      A|предложен трафик (ерланги)|offered traffic (erlangs)||λ h
      a|на една линия|per line||\frac{A}{n}
      N|повиквания за час при пълни линии|calls per hour with full lines||3600 \frac{n}{h}''',
    (s) {
      final n = s['n'].round().clamp(1, 8), r = Rng(11), end = List.filled(n, -1.0);
      const x0 = 70.0, w = 306.0;
      final sc = w / 60, off = s.t * 1.5 % 40;
      for (var i = 0; i < n; i++) {
        s.line(Offset(x0, 92.0 + 20 * i), Offset(x0 + w, 92.0 + 20 * i), C.line, 1);
        s.text('${i + 1}', Offset(60, 85.0 + 20 * i), align: 1, c: C.dim, size: 11);
      }
      var t = 0.0;
      for (var c = 0; c < 900 && t < 100; c++) {
        t += -log(max(1e-9, r.next())) / max(s['λ'] * 60, .02);
        final d = -log(max(1e-9, r.next())) * s['h'] / 60, k = end.indexWhere((e) => e <= t);
        if (k < 0) continue;
        end[k] = t + d;
        final a = max(0.0, t - off), b = min(60.0, t + d - off);
        if (b > a) s.rect(Rect.fromLTRB(x0 + a * sc, 86.0 + 20 * k, x0 + b * sc, 98.0 + 20 * k), _col(c), fill: true, round: 3);
      }
      s.text('60 min', const Offset(376, 252), align: 1, c: C.dim);
      vals(s, ['A', 'a']);
    },
    limits: 'Трафикът няма размерност. Показани са най-много осем линии.|Traffic has no dimension. At most eight lines are drawn.',
    tags: 'ерланг телефон натоварване',
  ),
  _nt(
    'erlangb',
    Level.advanced,
    'Формула на Ерланг B|Erlang B formula',
    'Дава вероятността всички линии да са заети и повикването да се откаже. Опашка няма.|It gives the probability that all lines are busy and the call is refused. There is no queue.',
    'Поасонов поток, много потребители, отказаните не опитват пак.|Poisson arrivals, many users, and refused calls do not retry.',
    'kleinrock',
    r'B_n = \frac{A B_{n-1}}{n + A B_{n-1}},  B_0 = 1',
    '''
      A|предложен трафик (ерланги)|offered traffic (erlangs)||6|0.1|100
      n|линии|lines||10|1|120|int''',
    r'''
      B|вероятност за отказ|blocking probability||=
      A_c|обслужен трафик|carried traffic||A (1 - B)
      a|натоварване на линия|load per line||\frac{A_c}{n}''',
    (s) => _curve(s, (n) => erlangB(s['A'], n), 'B'),
    fn: {'B': (v) => erlangB(v['A'], v['n'].round())},
    tags: 'отказ заето Erlang blocking линии',
  ),
  _nt(
    'erlangext',
    Level.advanced,
    'Разширена формула на Ерланг B|Extended Erlang B',
    'Част от хората с отказ звънят пак веднага и увеличават натоварването. Затова отказите стават още повече.|Some of those refused call again at once and raise the load. So even more calls are refused.',
    'Повторните опити се смятат за случайни като останалите; дял r опитва пак след всеки отказ.|Repeated attempts are treated as random like the others; a fraction r retries after each refusal.',
    'kleinrock',
    r'A_t = A + r A_t B(A_t, n)',
    '''
      A|първични опити (ерланги)|first attempts (erlangs)||8|0.1|60
      n|линии|lines||10|1|80|int
      r|опитват пак|try again||0.6|0|0.95''',
    '''
      A_t|общо с повторните|total with retries||=
      B|вероятност за отказ|blocking probability||=
      B_0|без повторения|without retries||=''',
    (s) => _curve(s, (n) => erlangExtended(s['A'], n, s['r']).$2, 'B', (n) => erlangB(s['A'], n), 'B_0'),
    fn: {
      'A_t': (v) => erlangExtended(v['A'], v['n'].round(), v['r']).$1,
      'B': (v) => erlangExtended(v['A'], v['n'].round(), v['r']).$2,
      'B_0': (v) => erlangB(v['A'], v['n'].round()),
    },
    limits: 'Това е приближение, а не точен закон: истинските повторения идват на групи.|This is an approximation, not an exact law: real retries come in clusters.',
    tags: 'повторни опити retrial отказ',
  ),
  _nt(
    'erlangc',
    Level.advanced,
    'Формула на Ерланг C|Erlang C formula',
    'Повикването чака, ако всички оператори са заети. Формулата дава вероятността за чакане и средното време.|A call waits if all agents are busy. The formula gives the probability of waiting and the average time.',
    'Неограничена опашка, никой не се отказва и A < n.|Unlimited queue, nobody gives up, and A < n.',
    'kleinrock',
    r'C = \frac{B}{1 - \frac{A}{n} (1 - B)}',
    '''
      A|трафик (ерланги)|traffic (erlangs)||8|0.1|50
      n|оператори|agents||10|1|60|int
      h|среден разговор|average call|min|3|0.1|30''',
    '''
      C|вероятност за чакане|probability of waiting||=
      W|средно чакане на всички|average wait of all|s|=
      L|средно в опашката|average queue length||=''',
    (s) => _curve(s, (n) => erlangC(s['A'], n), 'C'),
    fn: {
      'C': (v) => erlangC(v['A'], v['n'].round()),
      'W': (v) => v['A'] >= v['n'] ? double.infinity : v['C'] * v['h'] / (v['n'] - v['A']),
      'L': (v) => v['A'] >= v['n'] ? double.infinity : v['C'] * v['A'] / (v['n'] - v['A']),
    },
    limits: 'При A ≥ n опашката расте без край и формулата не важи.|With A ≥ n the queue grows without end and the formula does not hold.',
    tags: 'опашка център за обслужване call centre M/M/c',
  ),
  _nt(
    'engset',
    Level.advanced,
    'Формула на Енгсет|Engset formula',
    'Когато потребителите са малко, говорещите не могат да звънят отново. Затова отказите са по-малко от тези по Ерланг B.|With few users, those already talking cannot call again. So fewer calls are refused than Erlang B predicts.',
    'S еднакви източника; g е трафикът на един свободен източник.|S equal sources; g is the traffic of one free source.',
    'kleinrock',
    r'B = \frac{C_{S-1}^n g^n}{\t{Σ} C_{S-1}^i g^i}',
    '''
      S|източници|sources||20|1|100|int
      n|линии|lines||6|1|60|int
      g|трафик на свободен източник|traffic of a free source||0.25|0.01|2''',
    '''
      E|всички линии заети (дял от времето)|all lines busy (share of time)||=
      B|отказани повиквания|refused calls||=
      B_e|по Ерланг B със същия трафик|Erlang B with the same traffic||=''',
    (s) => _curve(s, (n) => engset(s['S'].round(), n, s['g']).$2, 'B', (n) => erlangB(s['S'] * s['g'] / (1 + s['g']), n), 'B_e'),
    fn: {
      'E': (v) => engset(v['S'].round(), v['n'].round(), v['g']).$1,
      'B': (v) => engset(v['S'].round(), v['n'].round(), v['g']).$2,
      'B_e': (v) => erlangB(v['S'] * v['g'] / (1 + v['g']), v['n'].round()),
    },
    limits: 'Делът на отказите е по-малък от дела на времето с всички линии заети. Сравнението с Ерланг B е при трафик S·g/(1 + g).|The share of refused calls is less than the share of time with all lines busy. Erlang B is compared at traffic S·g/(1 + g).',
    tags: 'краен брой източници finite source',
  ),
  _nt(
    'little',
    Level.university,
    'Закон на Литъл|Little’s law',
    'Средният брой в системата е равен на броя, който влиза за единица време, по средното време вътре.|The average number in the system equals the rate of entry times the average time spent inside.',
    'Устойчива система за дълго време; λ е на тези, които наистина влизат.|A stable system over a long time; λ counts those who actually enter.',
    'kleinrock',
    r'L = λ W',
    '''
      λ|влизат в секунда|entering per second|1/s|5|0.1|100|log
      W|средно време вътре|average time inside|s|2|0.1|20''',
    r'''
      L|средно вътре|average inside||λ W
      τ|средно между две влизания|average time between entries|s|\frac{1}{λ}''',
    (s) {
      s.rect(const Rect.fromLTWH(90, 90, 220, 130), C.blue, w: 2.5, round: 10);
      final n = min(60, s['L'].ceil() + 6);
      for (var i = 0; i < n; i++) {
        final u = ((s.t / s['W'] / 2) + i / max(1.0, s['L'])) % (n / max(1.0, s['L']));
        if (u > 1.25) continue;
        final x = 40 + 330 * u / 1.25 * 1.0;
        s.circle(Offset(x, 155 + 46 * sin(i * 2.4)), 6, x > 90 && x < 310 ? _col(i) : C.dim, fill: true);
      }
      s.arrow(const Offset(30, 240), const Offset(90, 240), C.green, label: 'λ');
      s.arrow(const Offset(310, 240), const Offset(370, 240), C.orange, label: 'λ');
      s.mid('W', const Offset(200, 240), c: C.yellow, bold: true);
      vals(s, ['L', 'τ']);
    },
    limits: 'Законът не зависи от реда на обслужване и от случайността. За отказаните заявки не важи.|The law does not depend on service order or on randomness. It does not cover refused requests.',
    tags: 'опашка пропускателна способност queue throughput',
  ),
  _nt(
    'convolution',
    Level.advanced,
    'Конволюция и импулсна характеристика|Convolution and impulse response',
    'Всеки малък отрязък от входа предизвиква същия затихващ отговор. Изходът е сборът на всички тези отговори.|Each small slice of the input causes the same decaying response. The output is the sum of all these responses.',
    'Линейна система с постоянни параметри, без начална енергия; h(t) = (1/τ)·e^(−t/τ) за t ≥ 0.|A linear time-invariant system with no initial energy; h(t) = (1/τ)·e^(−t/τ) for t ≥ 0.',
    'haykin',
    r'y(t) = \t{∫} x(s) h(t - s) ds',
    '''
      U|височина на импулса|pulse height|V|1|0.1|10
      T|продължителност|duration|ms|2|0.1|10
      τ|времеконстанта|time constant|ms|1|0.1|10
      t|момент|instant|ms|3|0|20''',
    r'''
      h_0|начало на отговора|initial response|1/s|\frac{1}{τ}
      y|изход в момента t|output at time t|V|=
      y_m|най-голям изход|largest output|V|U (1 - \e{-\frac{T}{τ}})''',
    (s) {
      final tt = s['T'] * 1e3, ta = s['τ'] * 1e3, now = s['t'] * 1e3, m = max(now * 1.15, tt + 4 * ta);
      double h(double x) => x < 0 ? 0 : exp(-x / ta);
      double y(double t) => t < 0 ? 0 : (t < tt ? 1 - h(t) : h(t - tt) - h(t));
      final a = s.plot(const Rect.fromLTWH(56, 76, 320, 70), 0, m, 0, 1.15, x: '', y: 'x, h');
      final q = min(now, tt), k = 60;
      for (var i = 0; i < k; i++) {
        final x = q * (i + .5) / k;
        s.line(a.at(x, 0), a.at(x, h(now - x)), C.orange.withValues(alpha: .5), q / m * 320 / k + .5);
      }
      s.poly([a.at(0, 0), a.at(0, 1), a.at(tt, 1), a.at(tt, 0)], C.yellow);
      a.fn((x) => h(now - x), C.orange, n: 400);
      final b = s.plot(const Rect.fromLTWH(56, 176, 320, 74), 0, m, 0, 1.15, x: 't, ms', y: 'y');
      b.fn(y, C.teal, n: 300);
      b.dot(now, y(now), C.yellow, guides: true);
      vals(s, ['y', 'y_m'], at: const Offset(12, 10));
    },
    fn: {'y': (v) => v['U'] * (v['t'] < v['T'] ? 1 - exp(-v['t'] / v['τ']) : exp(-(v['t'] - v['T']) / v['τ']) - exp(-v['t'] / v['τ']))},
    tags: 'конволюция LTI импулсен отговор филтър',
  ),
  _nt(
    'ztransform',
    Level.advanced,
    'Z-преобразуване|Z-transform',
    'Превръща поредица от отчети във функция на z. Полюсите ѝ показват дали системата затихва, трепти или расте.|It turns a sequence of samples into a function of z. Its poles show whether the system decays, oscillates or grows.',
    'Причинна линейна система с два спрегнати полюса r·e^(±jθ).|A causal linear system with two conjugate poles r·e^(±jθ).',
    'haykin',
    r'H(z) = \frac{1}{1 - 2 r \cos θ z^{-1} + r^2 z^{-2}}',
    '''
      r|разстояние на полюсите от центъра|distance of the poles from the centre||0.9|0.1|1.1
      θ|ъгъл на полюсите|angle of the poles|°|30|5|175
      ω|честота за отчитане|frequency to read|°|30|0|180
      n|номер на отчет|sample number||6|0|40|int''',
    r'''
      h|отговор h[n]|response h[n]||r^n \frac{\sin((n + 1) θ)}{\sin θ}
      A|усилване при ω|gain at ω||=
      m|отчети за спадане e пъти|samples to decay by e||-\frac{1}{\ln r}''',
    (s) {
      const o = Offset(112, 162), r = 66.0;
      s.circle(o, r, C.dim);
      s.line(o - const Offset(84, 0), o + const Offset(84, 0), C.line);
      s.line(o - const Offset(0, 80), o + const Offset(0, 80), C.line);
      final st = s['r'] < 1;
      for (final g in [1, -1]) {
        final p = o + Offset(cos(s['θ']), -g * sin(s['θ'])) * (r * s['r']);
        s.line(p - const Offset(5, 5), p + const Offset(5, 5), st ? C.green : C.red, 3);
        s.line(p - const Offset(5, -5), p + const Offset(5, -5), st ? C.green : C.red, 3);
      }
      s.circle(o + Offset(cos(s['ω']), -sin(s['ω'])) * r, 6, C.yellow, fill: true);
      double h(int n) => pow(s['r'], n) * sin((n + 1) * s['θ']) / sin(s['θ']);
      final v = [for (var i = 0; i <= 24; i++) h(i)], top = v.fold(1.0, (a, x) => max(a, x.abs()));
      final g = s.plot(const Rect.fromLTWH(222, 90, 158, 150), 0, 24.5, -top * 1.1, top * 1.1, x: 'n', y: 'h');
      for (final (i, x) in v.indexed) {
        s.line(g.at(i * 1.0, 0), g.at(i * 1.0, x), C.teal, 2);
        s.circle(g.at(i * 1.0, x), 3, i == s['n'] ? C.yellow : C.teal, fill: true);
      }
      s.text(st ? tr('затихва', 'decays') : tr('не затихва', 'does not decay'), const Offset(388, 14), align: 1, bold: true, c: st ? C.green : C.red);
      vals(s, ['h', 'A']);
    },
    fn: {
      'A': (v) {
        double d(double g) => sqrt(sq(cos(v['ω']) - v['r'] * cos(g)) + sq(sin(v['ω']) - v['r'] * sin(g)));
        return v['r'] >= 1 ? double.infinity : 1 / (d(v['θ']) * d(-v['θ']));
      },
    },
    limits: 'Редът се сумира само за ¦z¦ > r. Системата е устойчива, когато всички останали след съкращаване полюси са вътре в единичния кръг.|The series converges only for ¦z¦ > r. The system is stable when all poles left after cancellation lie inside the unit circle.',
    domains: {
      for (final key in ['A', 'm'])
        key: DomainRule(
          const Tx('Затихване и установен отклик изискват 0 < r < 1.', 'Decay and steady response require 0 < r < 1.'),
          (v, _) => v['r'] > 0 && v['r'] < 1,
        ),
    },
    tags: 'дискретен филтър полюс устойчивост ROC',
  ),
];

/// Вероятност спрямо броя линии; [f2] е крива за сравнение.
void _curve(Pen s, double Function(int n) f, String key, [double Function(int n)? f2, String key2 = '']) {
  final n = s['n'].round(), hi = max(12, (n * 1.7).round());
  final g = s.plot(const Rect.fromLTWH(56, 84, 320, 166), 0, hi * 1.0, 0, 1.05, x: tr('линии', 'lines'), y: tr('дял', 'share'));
  if (f2 != null) s.poly([for (var i = 1; i <= hi; i++) g.at(i * 1.0, f2(i))], C.dim, w: 1.6);
  for (var i = 1; i <= hi; i++) {
    s.line(g.at(i * 1.0, 0), g.at(i * 1.0, f(i)), i == n ? C.yellow : C.teal, min(9.0, 200 / hi));
  }
  g.dot(n * 1.0, s[key], C.yellow, guides: true);
  final on = f(n) > .5 + .5 * sin(3 * s.t);
  s.circle(const Offset(374, 22), 7, on ? C.red : C.green, fill: true);
  vals(s, [key, if (key2.isNotEmpty) key2]);
}
