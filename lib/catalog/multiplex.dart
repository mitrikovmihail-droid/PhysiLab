import 'dsl.dart';

int byteOf(String digits, int base) {
  if (![2, 8, 10, 16].contains(base) || !RegExp(r'^[0-9A-Fa-f]+$').hasMatch(digits)) throw const FormatException('digits');
  var n = 0;
  for (final c in digits.toUpperCase().split('')) {
    final d = '0123456789ABCDEF'.indexOf(c);
    if (d >= base || (n = n * base + d) > 255) throw const FormatException('byte');
  }
  return n;
}

String _repr(int n, int b) => n.toRadixString(b).toUpperCase();
String _bits(num n) => _repr(n.round(), 2).padLeft(8, '0');
PSpec _input(String k, double d) => PSpec(k, Tx('байт $k', 'byte $k'), '', d, 0, 255, integer: true, byte: true);
List<int> interleave(int a, int b) => [
  for (var i = 7; i >= 0; i--) ...[a >> i & 1, b >> i & 1],
];
int recover(List<int> stream, int slot) => [for (var i = slot; i < stream.length; i += 2) stream[i]].fold(0, (a, b) => a * 2 + b);

/// Пропускане на гаусов филтър с пълна ширина [w] на ниво −3 dB.
double gaussianFilter(double offset, double w) => exp(-4 * log(2) * sq(offset / w));

/// Битовете на [own] след филтър, който пропуска дял [t] от [other]; праг 0,5.
List<int> demux(int own, int other, double t) => [for (var i = 7; i >= 0; i--) (own >> i & 1) + t * (other >> i & 1) > .5 ? 1 : 0];

void _row(Pen s, String label, String digits, double y, Color color, int pos) {
  s.mid(label, Offset(39, y), c: color);
  final step = 304 / digits.length;
  for (var i = 0; i < digits.length; i++) {
    s.block(
      Rect.fromLTWH(74 + i * step, y - 14, step - 1, 28),
      pos == i
          ? C.yellow
          : digits[i] == '1'
          ? color
          : C.steel,
      digits[i],
    );
  }
}

final multiplex = [
  Entry(
    'cd.radix',
    Cat.coding,
    Level.university,
    const Tx('Бройни системи и осембитов регистър', 'Number bases and eight-bit register'),
    const Tx(
      'Променете байта или го въведете като текст, изберете основа и проследете деленията с остатък и обратното натрупване по Хорнер.',
      'Set a byte or type it as text, pick a base. Trace repeated division and reconstruct the value with Horner’s rule.',
    ),
    tags: 'двоична осмична десетична шестнадесетична binary octal decimal hexadecimal two’s complement',
    formula: 'N = b Q + r',
    src: ['mano'],
    cond: const Tx(
      'Без знак от 0 до 255. В допълнителен код със знак от −128 до 127, старшият бит има тегло −128.',
      'Unsigned 0 to 255. In two’s complement −128 to 127 the high bit has weight −128.',
    ),
    demos: [
      SceneDemo(
        [_input('D', 173), p('k', 'основа 1→2, 2→8, 3→10, 4→16', 'base 1→2, 2→8, 3→10, 4→16', '', 4, 1, 4, integer: true)],
        [
          o('b', 'основа', 'base', '', (v) => [2.0, 8.0, 10.0, 16.0][v['k'].round() - 1]),
          o('S', 'със знак', 'signed', '', (v) => v['D'].toInt().toSigned(8).toDouble()),
          o('N', 'проверка без знак', 'unsigned check', '', (v) => byteOf(_repr(v['D'].round(), v['b'].round()), v['b'].round()).toDouble()),
        ],
        (v) {
          final b = v['b'].round(), n = v['D'].round(), ds = _repr(n, b);
          final steps = <CalcStep>[];
          var q = n, h = 0;
          for (var index = 0; index < ds.length; index++) {
            final t = '$q ÷ $b → ${q ~/ b}   r = ${_repr(q % b, b)}';
            steps.add(law(t, t, 'N = b Q + r'));
            q ~/= b;
          }
          steps.add(law('Остатъците отдолу нагоре → $ds', 'Remainders bottom to top → $ds', null));
          for (final c in ds.split('')) {
            final t = '$h × $b + $c = ${h * b + byteOf(c, b)}';
            h = h * b + byteOf(c, b);
            steps.add(law(t, t, null));
          }
          return steps;
        },
        (s) {
          final d = s['D'].round();
          _row(s, '2', _bits(d), 46, C.teal, -1);
          for (final (i, b) in [8, 10, 16].indexed) {
            _row(s, '$b', _repr(d, b), 102 + 54.0 * i, C.blue, -1);
          }
          s.mid('uint8 = $d     int8 = ${d.toSigned(8)}', const Offset(200, 265), c: C.yellow);
        },
      ),
    ],
  ),
  Entry(
    'tc.tdm',
    Cat.telecom,
    Level.university,
    const Tx('Мултиплексиране по време (TDM)', 'Time division multiplexing (TDM)'),
    const Tx(
      'Два байта се предават от старшия бит. Всяка рамка носи един бит A и един B. Разделете четните и нечетните слотове.',
      'Two bytes sent MSB first. Each frame carries one bit A and one B. Separate even and odd slots.',
    ),
    formula: 'R = 2 r',
    tags: 'слотове демултиплексор frame demultiplexer',
    src: ['haykin'],
    cond: const Tx(
      'Общ такт и известно начало на рамка, без служебни битове или грешки. Забавено възпроизвеждане.',
      'Shared clock and known frame alignment, no overhead or errors. Slow playback.',
    ),
    demos: [
      SceneDemo(
        [_input('A', 170), _input('B', 195), p('r', 'скорост на канал', 'channel rate', 'bit/s', 1000, 100, 10000)],
        [
          o('R', 'обща скорост', 'line rate', 'bit/s', (v) => 2 * v['r']),
          o('T', 'време за рамка', 'frame duration', 's', (v) => 1 / v['r']),
          for (final (i, k) in ['A', 'B'].indexed)
            o('${k}_o', 'изход $k', 'output $k', '', (v) => recover(interleave(v['A'].round(), v['B'].round()), i).toDouble()),
        ],
        (v) => [st('Два слота', 'Two slots', 'R = 2 r'), st('Рамка', 'Frame', 'T = 1 / r')],
        (s) {
          final a = s['A'].round(), b = s['B'].round(), stream = interleave(a, b), i = (s.t * 4 % 16).floor();
          _row(s, 'A', _bits(a), 32, C.teal, i.isEven ? i ~/ 2 : -1);
          _row(s, 'B', _bits(b), 78, C.orange, i.isOdd ? i ~/ 2 : -1);
          _row(s, 'TDM', stream.join(), 146, C.violet, i);
          for (var j = 0; j < 8; j++) {
            s.mid('AB', Offset(93 + j * 38, 116), c: C.dim);
          }
          _row(s, '→ A', _bits(recover(stream, 0)), 211, C.teal, i.isEven ? i ~/ 2 : -1);
          _row(s, '→ B', _bits(recover(stream, 1)), 257, C.orange, i.isOdd ? i ~/ 2 : -1);
        },
      ),
    ],
  ),
  Entry(
    'tc.wdm',
    Cat.telecom,
    Level.university,
    const Tx('Мултиплексиране по дължина на вълната (WDM)', 'Wavelength division multiplexing (WDM)'),
    const Tx(
      'Два оптични предавателя модулират отделни носещи. Идеални филтри разделят каналите по честота.',
      'Two optical transmitters modulate separate carriers. Ideal filters split the channels by frequency.',
    ),
    formula: 'f = c / λ',
    tags: 'оптика спектър optical spectrum',
    src: ['up2:16'],
    cond: const Tx(
      'Вакуумни дължини. Некохерентно сумиране на мощности, 1 mW за единица. Без загуби, дисперсия, ширина на линията и нелинейност.',
      'Vacuum wavelengths. Incoherent power addition, 1 mW per high bit. No losses, dispersion, linewidth or nonlinearity.',
    ),
    demos: [
      SceneDemo(
        [
          _input('A', 202),
          _input('B', 108),
          p('λ', 'канал A', 'channel A', 'nm', 1530, 1500, 1550, scale: 1e-9),
          p('d', 'разлика', 'spacing', 'nm', 20, 1, 50, scale: 1e-9),
        ],
        [
          o('λ_b', 'канал B', 'channel B', 'm', (v) => v['λ'] + v['d']),
          o('f', 'честота A', 'frequency A', 'Hz', (v) => K.c / v['λ']),
          o('g', 'честота B', 'frequency B', 'Hz', (v) => K.c / v['λ_b']),
          o('Δ', 'разлика', 'frequency spacing', 'Hz', (v) => v['f'] - v['g']),
        ],
        (v) => [
          st('Втора дължина', 'Second wavelength', 'λ_b = λ + d'),
          st('Канал A', 'Channel A', 'f = c / λ'),
          st('Канал B', 'Channel B', 'g = c / λ_b'),
          st('Разстояние', 'Separation', 'Δ = f - g'),
        ],
        (s) {
          final i = (s.t * 2 % 8).floor(), f = s['f'], g = s['g'], cut = (f + g) / 2;
          final spectrum = {f: _bits(s['A']), g: _bits(s['B'])};
          final left = spectrum.entries.singleWhere((e) => e.key > cut), right = spectrum.entries.singleWhere((e) => e.key < cut);
          _row(s, 'A', left.value, 33, C.teal, i);
          _row(s, 'B', right.value, 75, C.orange, i);
          final plot = s.plot(const Rect.fromLTWH(52, 121, 300, 91), g - (f - g) / 2, f + (f - g) / 2, 0, 1.3, x: 'Hz', y: 'mW');
          var sum = 0;
          for (final e in spectrum.entries) {
            final p = int.parse(e.value[i]);
            sum += p;
            final color = e.key > cut ? C.teal : C.orange;
            s.line(plot.at(e.key, 0), plot.at(e.key, p.toDouble()), color, 4);
            s.mid('${localDecimal((e.key / 1e12).toStringAsFixed(2))} THz', Offset(plot.at(e.key, 0).dx, 108), c: color);
          }
          s.mid('P = $sum mW', const Offset(200, 259), c: C.yellow);
        },
      ),
      SceneDemo(
        title: const Tx('Реални филтри и преслушване', 'Real filters and crosstalk'),
        [
          _input('A', 202),
          _input('B', 108),
          p('λ', 'канал A', 'channel A', 'nm', 1550, 1500, 1560, scale: 1e-9),
          p('Δ', 'разстояние между каналите', 'channel spacing', 'GHz', 100, 12.5, 400, scale: 1e9, log: true),
          p('w', 'ширина на филтъра (−3 dB)', 'filter width (−3 dB)', 'GHz', 60, 10, 400, scale: 1e9, log: true),
        ],
        [
          o('d', 'разлика в дължините', 'wavelength spacing', 'm', (v) => sq(v['λ']) * v['Δ'] / (K.c - v['λ'] * v['Δ'])),
          o('T', 'пропуснат дял от съседа', 'fraction leaked from the neighbour', '', (v) => gaussianFilter(v['Δ'], v['w'])),
          o('X', 'преслушване', 'crosstalk', 'dB', (v) => 10 * log(v['T']) / ln10),
          o('e', 'грешни битове в A и B', 'wrong bits in A and B', '', (v) {
            final a = v['A'].round(), b = v['B'].round();
            return [
              ...demux(a, b, v['T']),
              ...demux(b, a, v['T']),
            ].indexed.where((q) => q.$2 != ((q.$1 < 8 ? a : b) >> (7 - q.$1 % 8) & 1)).length.toDouble();
          }),
        ],
        (v) => [
          st('Разлика в дължините', 'Wavelength spacing', r'd = \frac{λ^2 Δ}{c - λ Δ}'),
          st('Филтър с форма на Гаус', 'Gaussian filter', r'T = \e{-4 \ln 2 (Δ / w)^2}'),
          st('Преслушване', 'Crosstalk', r'X = 10 \lg T'),
          law(
            'Решение за бита',
            'Bit decision',
            r'P = b_A + T b_B > 0.5',
            'Грешка се появява, щом пропуснатият дял надхвърли половината: филтърът е по-широк от удвоеното разстояние. Преди това запасът намалява.',
            'Errors appear once the leaked part exceeds one half: the filter is wider than twice the spacing. Before that the margin shrinks.',
          ),
        ],
        (s) {
          final i = (s.t * 2 % 8).floor(), d = s['Δ'] / 1e9, w = s['w'] / 1e9, span = max(d, w) * 1.4;
          final a = _bits(s['A']), b = _bits(s['B']);
          _row(s, 'A', a, 30, C.teal, i);
          _row(s, 'B', b, 66, C.orange, i);
          final plot = s.plot(const Rect.fromLTWH(52, 100, 300, 96), -span, d + span, 0, 1.25, x: tr('Δf, GHz', 'Δf, GHz'), y: 'T');
          plot.fn((x) => gaussianFilter(x, w), C.teal, w: 2, n: 240);
          plot.fn((x) => gaussianFilter(x - d, w), C.orange, w: 2, n: 240);
          s.line(plot.at(0, 0), plot.at(0, double.parse(a[i])), C.teal, 4);
          s.line(plot.at(d, 0), plot.at(d, double.parse(b[i])), C.orange, 4);
          final got = [for (final q in demux(s['A'].round(), s['B'].round(), s['T'])) q].join();
          _row(s, '→ A', got, 246, C.teal, i);
        },
      ),
    ],
  ),
];
