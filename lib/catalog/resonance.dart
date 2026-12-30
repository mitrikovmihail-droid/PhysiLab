import 'kit.dart';

final resonances = [
  for (final (id, title, f) in const [
    ('quartz', Tx('Кварцов резонатор', 'Quartz resonator'), 795774.715459),
    ('ceramicRes', Tx('Керамичен резонатор', 'Ceramic resonator'), 503292.121045),
    ('saw', Tx('SAW филтър', 'SAW filter'), 503292.121045),
  ])
    Entry(
      'cp.$id',
      Cat.passive,
      Level.university,
      title,
      id == 'saw'
          ? const Tx(
              'Променете честотата около центъра на пропускане. Входът и товарът са по 50 Ω. Следете изхода върху RL.',
              'Sweep around the passband centre. Both terminations are 50 Ω. Measure the output across RL.',
            )
          : const Tx(
              'Променете честотата. Сравнете тока при последователен резонанс и близо до антирезонанс.',
              'Sweep frequency. Compare current at series resonance and near antiresonance.',
            ),
      formula: r'f_s = 1/(2 π \sqrt{L C})',
      src: ['sadiku', 'up2:15'],
      part: id,
      tags: 'BVD motional честота доброта реактивност bandwidth',
      cond: id == 'saw'
          ? const Tx(
              'Учебна еднолентова апроксимация чрез серийно RLC в общ обратен проводник. Без акустично поле, странични ленти и закъснение на разпространение.',
              'Teaching approximation of a single passband by a series RLC with a shared return. No acoustic field, sidelobes or propagation delay.',
            )
          : const Tx(
              'Един механичен мод чрез последователни RLC паралелно на Cp. Номинални честоти без загуби. При висока доброта използвайте фазорното решение за установен режим.',
              'One motional series RLC mode in parallel with Cp. Lossless nominal frequencies. Use phasors for high-Q steady state.',
            ),
      demos: [
        acs(
          'Честотен отклик',
          'Frequency response',
          () => loop(Ser([r('Rs', 50), El('X', id, {}), r('RL', 50)]), type: 'vac', p: {'U': 1, 'f': f}),
          (ctx) {
            final l = ctx.p('X', 'Ls'),
                c = ctx.p('X', 'C'),
                r = ctx.p('X', 'r'),
                fs = 1 / (2 * pi * sqrt(l * c)),
                u = ctx.ac!.urms('RL'),
                input = ctx.ac!.urms('U');
            final v = {
              'R': r,
              'L': l,
              'C': c,
              'Q': sqrt(l / c) / r,
              'f_s': fs,
              'U_o': u,
              'U_i': input,
              'H': u / input,
              'B': (100 + r) / (2 * pi * l),
            };
            return [
              law('Механичен клон', 'Motional branch', 'Z = R + j (ω L - 1/(ω C))'),
              ctx.st('Сериен резонанс', 'Series resonance', r'f_s = 1/(2 π \sqrt{L C})', 'Hz', v),
              ctx.st('Ненатоварена доброта', 'Unloaded Q', r'Q = \sqrt{L/C}/R', '', v),
              if (id != 'saw')
                ctx.st('Антирезонанс без загуби', 'Lossless antiresonance', r'f_p = f_s \sqrt{1+C/C_p}', 'Hz', {
                  ...v,
                  'C_p': ctx.p('X', 'Cp'),
                  'f_p': fs * sqrt(1 + c / ctx.p('X', 'Cp')),
                }),
              if (id == 'saw')
                ctx.st(
                  'Лента по половин мощност',
                  'Half-power bandwidth',
                  'B = (100 + R)/(2 π L)',
                  'Hz',
                  v,
                  '100 Ω е сумата на двете терминации.',
                  '100 Ω is the sum of the two terminations.',
                ),
              ctx.st(
                'Измерено предаване по напрежение',
                'Measured voltage transfer',
                'H = U_o / U_i',
                '',
                v,
                'Затихване спрямо източника ${fq(-20 * log(u / input) / ln10, 'dB', 4)}',
                'Attenuation from source ${fq(-20 * log(u / input) / ln10, 'dB', 4)}',
              ),
            ];
          },
          knobs: ['U.f', 'X.r', 'X.Ls', 'X.C', if (id != 'saw') 'X.Cp'],
          probes: const [Probe.u('RL'), Probe.i('X')],
        ),
      ],
    ),
];
