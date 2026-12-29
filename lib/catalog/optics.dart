import 'dsl.dart';

const _geo = Tx(
  'Геометрична оптика: размерите са много по-големи от дължината на вълната.',
  'Geometrical optics: dimensions much larger than the wavelength.',
);
const _parax = Tx('Параксиални лъчи и тънка леща (огледало).', 'Paraxial rays and a thin lens (mirror).');

/// Лъч със светещи импулси, които се движат по него.
void ray(Pen s, List<Offset> p, Color c, {double w = 2, double speed = 90, double phase = 0, bool dash = false}) {
  for (var i = 0; i + 1 < p.length; i++) {
    s.line(p[i], p[i + 1], c.withValues(alpha: dash ? .5 : .85), w, dash);
  }
  if (dash) return;
  final len = [for (var i = 0; i + 1 < p.length; i++) (p[i + 1] - p[i]).distance], tot = len.fold(0.0, (a, b) => a + b);
  if (tot < 1) return;
  for (var k = 0; k < (tot / 90).ceil(); k++) {
    var d = (s.t * speed + phase + k * 90) % ((tot / 90).ceil() * 90);
    for (var i = 0; i < len.length; i++) {
      if (d <= len[i]) {
        s.circle(Offset.lerp(p[i], p[i + 1], d / len[i])!, w + .8, const Color(0xFFFFFFFF), fill: true);
        break;
      }
      d -= len[i];
    }
  }
}

/// Тънка леща; [conv] – събирателна.
void lens(Pen s, double x, double y, double h, bool conv) {
  final w = conv ? 13.0 : 5.0, e = conv ? 0.0 : 13.0;
  final p = Path()
    ..moveTo(x - e, y - h)
    ..quadraticBezierTo(x - (conv ? 2 * w : -2), y, x - e, y + h)
    ..lineTo(x + e, y + h)
    ..quadraticBezierTo(x + (conv ? 2 * w : -2), y, x + e, y - h)
    ..close();
  s.path(p, C.blue.withValues(alpha: .25), fill: true);
  s.path(p, C.blue, w: 1.6);
}

void _arrowObj(Pen s, double x, double y, double h, Color c, String l, [bool dash = false]) {
  if (!h.isFinite || h.abs() > 400) return;
  if (dash) {
    s.line(Offset(x, y), Offset(x, y - h), c, 2, true);
  }
  s.arrow(Offset(x, y), Offset(x, y - h), dash ? c.withValues(alpha: .6) : c, w: 3);
  s.text(l, Offset(x, y - h - 10 * h.sign), align: 0, c: c, bold: true, aux: true);
}

/// Образ при тънка леща или сферично огледало (огледало → образът е отпред).
void _imaging(Pen s, bool mirror) {
  final f = s['f'], a = s['a'], b = s['b'], m = s['m'];
  const x0 = 200.0, y = 150.0;
  // Мащабът побира предмета, фокусите и – когато е крайно – изображението.
  final far = max(max(a, 2 * f.abs()), b.isFinite && b.abs() < 6 * f.abs() + a ? b.abs() : 0), k = 180 / far;
  final h = min(48, 90 / max(1, m.isFinite ? m.abs() : 1)), xo = x0 - a * k, sg = mirror ? -1.0 : 1.0, xi = x0 + sg * b * k;
  s.line(const Offset(5, y), const Offset(395, y), C.dim, 1);
  for (final z in [f, -f]) {
    final x = x0 + (mirror ? -z : z) * k;
    if (mirror && z != f) continue;
    s.circle(Offset(x, y), 3.5, C.orange, fill: true);
    s.text('F', Offset(x, y + 14), align: 0, c: C.orange, bold: true);
  }
  if (mirror) {
    final cv = f > 0 ? -16.0 : 16.0;
    final p = [for (var i = -20; i <= 20; i++) Offset(x0 + cv * sq(i / 20), y + i * 5.0)];
    s.poly(p, C.blue, w: 4);
    for (var i = -9; i <= 9; i++) {
      final o0 = Offset(x0 + cv * sq(i / 10) + 2, y + i * 10.0);
      s.line(o0, o0.translate(7, 5), C.blue.withValues(alpha: .5), 1);
    }
  } else {
    lens(s, x0, y, 96, f > 0);
  }
  final top = Offset(xo, y - h), img = Offset(xi, y + m.abs() * h * (m < 0 ? 1 : -1));
  final cols = [C.yellow, C.teal, C.violet];
  // Три характерни лъча, които се срещат (или се продължават назад) в образа.
  final hits = [y - h, y, f == a ? double.nan : y + (y - (y - h)) * (f / (a - f)) * 1.0];
  for (var i = 0; i < 3; i++) {
    final hy = hits[i];
    if (!hy.isFinite || (hy - y).abs() > 120) continue;
    final p = Offset(x0, hy);
    Offset dir;
    if (b.isFinite && b.abs() < 1e6) {
      dir = (img - p) * (b > 0 ? 1.0 : -1.0);
    } else {
      dir = Offset(sg * f, h * 1.0 / k * 1.0);
    }
    if (dir.distance < 1e-6) continue;
    dir = dir / dir.distance;
    if (dir.dx * sg < 0) dir = -dir;
    ray(s, [top, p, p + dir * 420], cols[i], w: 1.6, phase: i * 20);
    if (b < 0 && b.isFinite) ray(s, [p, img], cols[i], w: 1.2, dash: true);
  }
  _arrowObj(s, xo, y, h, C.green, tr('предмет', 'object'));
  if (b.isFinite) _arrowObj(s, xi, y, y - img.dy, C.red, b > 0 ? tr('реално', 'real') : tr('мнимо', 'virtual'), b < 0);
  s.text('b = ${fq(b, 'm', 3)}', const Offset(12, 20), c: C.red, bold: true, size: 13);
  s.text('m = ${fmt(m, 3)}', const Offset(388, 20), align: 1, c: C.yellow, bold: true, size: 13);
  s.text(
    !b.isFinite
        ? tr('образът е в безкрайност', 'image at infinity')
        : '${b > 0 ? tr('реален', 'real') : tr('мним', 'virtual')}, ${m < 0 ? tr('обърнат', 'inverted') : tr('прав', 'upright')}, ${m.abs() > 1.001 ? tr('увеличен', 'enlarged') : (m.abs() < .999 ? tr('намален', 'reduced') : tr('същия размер', 'same size'))}',
    const Offset(200, 284),
    align: 0,
    c: C.text,
    bold: true,
  );
}

final _imgP = [p('a', 'разстояние до предмета', 'object distance', 'cm', 30, 3, 100, scale: .01)];
final _imgO = [
  o(
    'b',
    'разстояние до изображението',
    'image distance',
    'm',
    (v) => (v['a'] - v['f']).abs() < 1e-9 ? double.infinity : v['a'] * v['f'] / (v['a'] - v['f']),
  ),
  o('m', 'увеличение', 'magnification', '', (v) => v['b'].isInfinite ? double.infinity : -v['b'] / v['a']),
  o('D', 'оптична сила', 'optical power', 'dpt', (v) => 1 / v['f']),
];
List<CalcStep> _imgS(Vals v, String bg, String en) => [
  law(
    bg,
    en,
    r'\frac{1}{f} = \frac{1}{a} + \frac{1}{b}',
    'f > 0 – събирателна система, b > 0 – реално изображение.',
    'f > 0 – converging system, b > 0 – real image.',
  ),
  if (v['b'].isFinite) ...[
    st('Разстояние до изображението', 'Image distance', r'b = \frac{a f}{a - f}'),
    st('Увеличение', 'Magnification', r'm = -\frac{b}{a}', 'Отрицателно – изображението е обърнато.', 'Negative – the image is inverted.'),
  ] else
    law('Предмет във фокуса', 'Object at the focus', r'a = f ⇒ b → ∞', 'Лъчите излизат успоредни.', 'The rays leave parallel.'),
  st('Оптична сила', 'Optical power', r'D = \frac{1}{f}'),
];

Entry _lensEntry(String id, Tx name, Tx desc, String tags, bool conv, bool mirror, {Tx? uses}) => Entry(
  id,
  Cat.optics,
  Level.school,
  name,
  desc,
  formula: r'\frac{1}{f} = \frac{1}{a} + \frac{1}{b}',
  tags: tags,
  src: const ['up3:2', 'hecht:5'],
  cond: _parax,
  uses: uses,
  limits: const Tx('Аберациите не се моделират.', 'Aberrations are not modelled.'),
  demos: [
    SceneDemo(
      [p('f', 'фокусно разстояние', 'focal length', 'cm', conv ? 12 : -12, conv ? 5 : -40, conv ? 40 : -5, scale: .01), ..._imgP],
      _imgO,
      (v) => _imgS(v, mirror ? 'Формула на сферичното огледало' : 'Формула на тънката леща', mirror ? 'Mirror equation' : 'Thin lens equation'),
      (s) => _imaging(s, mirror),
    ),
  ],
);

final optics = <Entry>[
  Entry(
    'op.reflection',
    Cat.optics,
    Level.basic,
    const Tx('Закон за отражението и плоско огледало', 'Law of reflection and plane mirror'),
    const Tx(
      'Ъгълът на отражение е равен на ъгъла на падане. Плоското огледало дава мним образ на същото разстояние зад него.',
      'The angle of reflection equals the angle of incidence. A plane mirror gives a virtual image at the same distance behind it.',
    ),
    formula: r'α = β',
    tags: 'огледало mirror ферма fermat',
    src: ['up3:1'],
    cond: _geo,
    demos: [
      SceneDemo(
        [
          ang('α', 'ъгъл на падане', 'angle of incidence', 40, 0, 80),
          p('a', 'разстояние до огледалото', 'distance to the mirror', 'cm', 20, 5, 35, scale: .01),
        ],
        [
          o('β', 'ъгъл на отражение', 'angle of reflection', '°', (v) => v['α']),
          o('b', 'разстояние до образа', 'image distance', 'm', (v) => v['a']),
          o('x', 'хоризонтално отместване', 'horizontal offset', 'm', (v) => v['a'] * tan(v['α'])),
        ],
        (v) => [
          st('Ъгъл на отражение', 'Angle of reflection', r'β = α'),
          st('Мним образ', 'Virtual image', r'b = a'),
          st('Точка на падане', 'Point of incidence', r'x = a \tan α'),
        ],
        (s) {
          const o0 = Offset(200, 160);
          s.block(const Rect.fromLTRB(20, 160, 380, 168), C.steel);
          final k = min(330, 170 / max(sin(s['α']), .02) / (s['a'] / cos(s['α']))),
              L = min(125 / cos(s['α']), s['a'] / cos(s['α']) * k),
              d = Offset(sin(s['α']), cos(s['α']));
          final src = o0 - d * L, out = o0 + Offset(d.dx, -d.dy) * 170;
          s.line(const Offset(200, 20), const Offset(200, 160), C.dim, 1, true);
          ray(s, [src, o0, out], C.yellow, w: 2.5);
          final img = Offset(src.dx, 320 - src.dy);
          ray(s, [o0, img], C.yellow, dash: true);
          ray(s, [src, Offset(src.dx, 160)], C.teal, w: 1.2);
          ray(s, [Offset(src.dx, 160), img], C.teal, dash: true);
          s.ball(src, 8, C.orange);
          s.circle(img, 8, C.orange.withValues(alpha: .5), w: 2);
          s.angle(o0, 46, pi / 2, pi / 2 + s['α'], 'α');
          s.angle(o0, 46, pi / 2 - s['α'], pi / 2, 'β', C.teal);
          s.text(tr('предмет', 'object'), src.translate(12, 0), aux: true, c: C.orange);
          s.text(tr('мним образ', 'virtual image'), img.translate(12, 0), aux: true, c: C.dim);
        },
      ),
    ],
  ),
  Entry(
    'op.snell',
    Cat.optics,
    Level.school,
    const Tx('Закон на Снелиус и пълно вътрешно отражение', 'Snell’s law and total internal reflection'),
    const Tx(
      'Светлината се пречупва на границата между две среди. От оптически по-плътна към по-рядка среда над критичния ъгъл тя се отразява изцяло.',
      'Light bends at the boundary of two media. Going from a denser to a rarer medium above the critical angle it is totally reflected.',
    ),
    formula: r'n_1 \sin α = n_2 \sin β',
    tags: 'пречупване рефракция снел критичен ъгъл refraction critical angle fresnel',
    src: ['up3:1', 'hecht:4'],
    cond: const Tx(
      'Прозрачни еднородни среди, гладка граница. Интензитетът е по Френел за неполяризирана светлина.',
      'Transparent uniform media, smooth boundary. Intensity follows Fresnel for unpolarised light.',
    ),
    demos: [
      SceneDemo(
        [
          ang('α', 'ъгъл на падане', 'angle of incidence', 40, 0, 89),
          p('n_1', 'показател на пречупване 1', 'refractive index 1', '', 1, 1, 2.5),
          p('n_2', 'показател на пречупване 2', 'refractive index 2', '', 1.5, 1, 2.5),
        ],
        [
          o('q', 'синус на пречупения ъгъл', 'sine of the refracted angle', '', (v) => v['n_1'] * sin(v['α']) / v['n_2']),
          o('β', 'ъгъл на пречупване', 'refraction angle', '°', (v) => v['q'] <= 1 ? asin(v['q']) : pi / 2),
          o('α_k', 'критичен ъгъл', 'critical angle', '°', (v) => v['n_1'] > v['n_2'] ? asin(v['n_2'] / v['n_1']) : pi / 2),
          o('R', 'отразен дял', 'reflected fraction', '', (v) {
            if (v['q'] >= 1) return 1;
            final ca = cos(v['α']),
                cb = cos(v['β']),
                a = (v['n_1'] * ca - v['n_2'] * cb) / (v['n_1'] * ca + v['n_2'] * cb),
                b = (v['n_1'] * cb - v['n_2'] * ca) / (v['n_1'] * cb + v['n_2'] * ca);
            return z0((a * a + b * b) / 2, 1e-20);
          }),
        ],
        (v) => [
          st('Закон на Снелиус', 'Snell’s law', r'q = \frac{n_1 \sin α}{n_2}'),
          if (v['q'] < 1)
            st('Ъгъл на пречупване', 'Refraction angle', r'β = \arcsin q')
          else
            law(
              'Пълно вътрешно отражение',
              'Total internal reflection',
              r'\frac{n_1 \sin α}{n_2} ≥ 1',
              'Няма пречупен лъч.',
              'There is no refracted ray.',
            ),
          if (v['n_1'] > v['n_2']) st('Критичен ъгъл', 'Critical angle', r'α_k = \arcsin(\frac{n_2}{n_1})'),
        ],
        (s) {
          const o0 = Offset(200, 150);
          s.rect(const Rect.fromLTRB(0, 0, 400, 150), C.blue.withValues(alpha: .28 * (s['n_1'] - 1)), fill: true);
          s.rect(const Rect.fromLTRB(0, 150, 400, 300), C.blue.withValues(alpha: .28 * (s['n_2'] - 1)), fill: true);
          s.line(const Offset(0, 150), const Offset(400, 150), C.line, 1.5);
          s.line(const Offset(200, 10), const Offset(200, 290), C.dim, 1, true);
          final a = s['α'], b = s['β'], R = s['R'];
          ray(s, [o0 - Offset(sin(a), cos(a)) * 220, o0], C.red, w: 3);
          ray(s, [o0, o0 + Offset(sin(a), -cos(a)) * 220], C.red.withValues(alpha: 1), w: .6 + 2.6 * R);
          if (R < 1) ray(s, [o0, o0 + Offset(sin(b), cos(b)) * 220], C.red, w: .6 + 2.6 * (1 - R));
          s.angle(o0, 50, pi / 2, pi / 2 + a, 'α');
          if (R < 1) s.angle(o0, 50, -pi / 2, -pi / 2 + b, 'β', C.teal);
          s.text('n₁ = ${fmt(s['n_1'], 3)}', const Offset(12, 130), bold: true, c: C.blue);
          s.text('n₂ = ${fmt(s['n_2'], 3)}', const Offset(12, 170), bold: true, c: C.blue);
          s.text(
            R >= 1 ? tr('пълно вътрешно отражение', 'total internal reflection') : 'β = ${fmt(deg(b), 3)}°',
            const Offset(388, 280),
            align: 1,
            c: R >= 1 ? C.yellow : C.teal,
            bold: true,
            size: 13,
          );
          s.text(tr('отразени: ${fmt(R * 100, 3)} %', 'reflected: ${fmt(R * 100, 3)} %'), const Offset(388, 20), align: 1, c: C.red);
        },
      ),
    ],
  ),
  Entry(
    'op.fiber',
    Cat.optics,
    Level.university,
    const Tx('Оптично влакно', 'Optical fibre'),
    const Tx(
      'Светлината се води по сърцевината чрез многократно пълно вътрешно отражение, ако влезе под достатъчно малък ъгъл.',
      'Light is guided along the core by repeated total internal reflection if it enters at a small enough angle.',
    ),
    formula: r'\v{NA} = \sqrt{n_1^2 - n_2^2}',
    tags: 'числова апертура numerical aperture интернет',
    src: ['hecht:5', 'agrawal'],
    cond: const Tx('Стъпално многомодово влакно, меридионални лъчи.', 'Step-index multimode fibre, meridional rays.'),
    uses: const Tx('Оптични комуникации, ендоскопия.', 'Optical communications, endoscopy.'),
    demos: [
      SceneDemo(
        [
          p('n_1', 'показател на сърцевината', 'core index', '', 1.48, 1.4, 1.6),
          p('n_2', 'показател на обвивката', 'cladding index', '', 1.38, 1.3, 1.399),
          ang('θ', 'ъгъл на въвеждане', 'launch angle', 25, 0, 45),
        ],
        [
          o('NA', 'числова апертура', 'numerical aperture', '', (v) => sqrt(sq(v['n_1']) - sq(v['n_2']))),
          o('θ_max', 'максимален ъгъл на въвеждане', 'acceptance angle', '°', (v) => asin(min(1, v['NA']))),
          o('φ', 'ъгъл в сърцевината', 'angle inside the core', '°', (v) => asin(sin(v['θ']) / v['n_1'])),
        ],
        (v) => [
          st('Числова апертура', 'Numerical aperture', r'\v{NA} = \sqrt{n_1^2 - n_2^2}'),
          st('Максимален ъгъл', 'Acceptance angle', r'θ_{max} = \arcsin(\v{NA})'),
          st(
            'Ъгъл в сърцевината',
            'Angle inside the core',
            r'φ = \arcsin(\frac{\sin θ}{n_1})',
            v['θ'] <= v['θ_max'] ? 'Лъчът се води по влакното.' : 'Лъчът излиза в обвивката и се губи.',
            v['θ'] <= v['θ_max'] ? 'The ray is guided by the fibre.' : 'The ray leaks into the cladding and is lost.',
          ),
        ],
        (s) {
          s.rect(const Rect.fromLTRB(80, 85, 400, 215), C.violet.withValues(alpha: .18), fill: true);
          s.rect(const Rect.fromLTRB(80, 115, 400, 185), C.blue.withValues(alpha: .35), fill: true);
          final ok = s['θ'] <= s['θ_max'], t = tan(s['φ']), pts = [Offset(80 - 75 * cos(s['θ']), 150 + 75 * sin(s['θ'])), const Offset(80, 150)];
          var x = 80.0, y = 150.0, up = true;
          if (t > 1e-6) {
            while (x < 400 && pts.length < 60) {
              final dy = up ? y - 115 : 185 - y, dx = dy / t;
              if (x + dx > 400) {
                pts.add(Offset(400, up ? y - (400 - x) * t : y + (400 - x) * t));
                break;
              }
              x += dx;
              y = up ? 115 : 185;
              pts.add(Offset(x, y));
              if (!ok) break;
              up = !up;
            }
          } else {
            pts.add(const Offset(400, 150));
          }
          if (!ok) {
            final c = s['n_1'] * cos(s['φ']) / s['n_2'], b = c < 1 ? acos(c) : .05;
            pts.add(pts.last + Offset(cos(b), -sin(b)) * 90);
          }
          ray(s, pts, ok ? C.yellow : C.red, w: 2.6, speed: 160);
          final m = s['θ_max'];
          s.poly(
            [const Offset(80, 150), Offset(80 - 70 * cos(m), 150 - 70 * sin(m)), Offset(80 - 70 * cos(m), 150 + 70 * sin(m))],
            C.green.withValues(alpha: .15),
            fill: true,
            close: true,
          );
          s.text('n₁', const Offset(384, 140), align: 1, bold: true);
          s.text('n₂', const Offset(384, 100), align: 1, bold: true, c: C.violet);
          s.text('${s.val('NA')}   ${s.val('θ_max')}', const Offset(200, 40), align: 0, c: C.yellow, bold: true, size: 13);
          s.text(
            ok ? tr('светлината се води', 'light is guided') : tr('светлината излиза', 'light escapes'),
            const Offset(200, 250),
            align: 0,
            bold: true,
            c: ok ? C.green : C.red,
          );
        },
      ),
    ],
  ),
  _lensEntry(
    'op.converging',
    const Tx('Събирателна леща', 'Converging lens'),
    const Tx(
      'Събира успоредни лъчи във фокуса. В зависимост от разстоянието дава реален или мним образ.',
      'Brings parallel rays to a focus. Depending on the distance it gives a real or a virtual image.',
    ),
    'леща фокусно разстояние изображение lens focal length image диоптър',
    true,
    false,
    uses: const Tx('Лупа, фотоапарат, око, проектор.', 'Magnifier, camera, eye, projector.'),
  ),
  _lensEntry(
    'op.diverging',
    const Tx('Разсейвателна леща', 'Diverging lens'),
    const Tx(
      'Разсейва успоредните лъчи; образът винаги е мним, прав и намален.',
      'Spreads parallel rays; the image is always virtual, upright and reduced.',
    ),
    'леща lens focal length очила късогледство',
    false,
    false,
    uses: const Tx('Очила за късогледство.', 'Glasses for short-sightedness.'),
  ),
  _lensEntry(
    'op.concave',
    const Tx('Вдлъбнато сферично огледало', 'Concave spherical mirror'),
    const Tx(
      'Събира лъчите пред огледалото. Далечните предмети дават реален обърнат образ, близките – мним и увеличен.',
      'Collects rays in front of the mirror. Distant objects give a real inverted image, near ones a virtual enlarged image.',
    ),
    'огледало сферично mirror telescope',
    true,
    true,
    uses: const Tx('Телескопи, фарове, козметични огледала.', 'Telescopes, headlights, shaving mirrors.'),
  ),
  _lensEntry(
    'op.convex',
    const Tx('Изпъкнало сферично огледало', 'Convex spherical mirror'),
    const Tx('Дава мним, прав и намален образ с широко зрително поле.', 'Gives a virtual, upright, reduced image with a wide field of view.'),
    'огледало сферично mirror car',
    false,
    true,
    uses: const Tx('Огледала за обратно виждане и за сигурност.', 'Rear-view and security mirrors.'),
  ),
  Entry(
    'op.prism',
    Cat.optics,
    Level.school,
    const Tx('Призма и дисперсия', 'Prism and dispersion'),
    const Tx(
      'Показателят на пречупване зависи от дължината на вълната, затова призмата разлага бялата светлина в спектър.',
      'The refractive index depends on wavelength, so a prism splits white light into a spectrum.',
    ),
    formula: r'n(λ) = A + \frac{B}{λ^2}',
    tags: 'дисперсия спектър дъга коши rainbow cauchy spectrum',
    src: ['up3:1', 'hecht:3'],
    cond: const Tx(
      'Формула на Коши за плътен флинт (SF10): A = 1,728, B = 0,01342 µm² (приближение за видимата област).',
      'Cauchy formula for dense flint glass (SF10): A = 1.728, B = 0.01342 µm² (visible-range approximation).',
    ),
    demos: [
      SceneDemo(
        [
          ang('φ', 'пречупващ ъгъл', 'apex angle', 60, 20, 65),
          ang('α', 'ъгъл на падане', 'angle of incidence', 62, 40, 80),
          p('λ', 'дължина на вълната', 'wavelength', 'nm', 550, 400, 700, scale: 1e-9),
        ],
        [
          o('n', 'показател на пречупване', 'refractive index', '', (v) => 1.728 + 1.342e-14 / sq(v['λ'])),
          o('β_1', 'ъгъл на първото пречупване', 'first refraction angle', '°', (v) => asin(sin(v['α']) / v['n'])),
          o('β_2', 'ъгъл върху втората стена', 'angle at the second face', '°', (v) => v['φ'] - v['β_1']),
          o('δ', 'ъгъл на отклонение', 'deviation angle', '°', (v) => _dev(v['n'], v['α'], v['φ'])),
        ],
        (v) => [
          CalcStep(
            const Tx('Показател на пречупване (Коши)', 'Refractive index (Cauchy)'),
            formula: r'n = A_0 + \frac{B_0}{λ^2}',
            vars: const {'A_0': 1.728, 'B_0': 1.342e-14},
          ),
          st('Първо пречупване', 'First refraction', r'β_1 = \arcsin(\frac{\sin α}{n})'),
          st('Ъгъл върху втората стена', 'Angle at the second face', r'β_2 = φ - β_1'),
          if (v['δ'].isFinite)
            st(
              'Отклонение',
              'Deviation',
              r'δ = α + \arcsin(n \sin β_2) - φ',
              'Виолетовите лъчи се отклоняват най-силно.',
              'Violet rays are deviated the most.',
            )
          else
            law(
              'Пълно вътрешно отражение',
              'Total internal reflection',
              r'n \sin β_2 > 1',
              'При този ъгъл светлината не излиза през втората стена.',
              'At this angle the light does not leave through the second face.',
            ),
        ],
        (s) {
          final f = s['φ'], h = 170.0, w = h * tan(f / 2);
          final top = const Offset(180, 60), l = top + Offset(-w, h), r = top + Offset(w, h);
          s.poly([top, l, r], C.blue.withValues(alpha: .2), fill: true, close: true);
          s.poly([top, l, r], C.blue, close: true, w: 2);
          final p0 = Offset.lerp(top, l, .55)!, nI = Offset(-cos(f / 2), -sin(f / 2)); // външна нормала на лявата стена
          Offset rot(Offset v, double a) => Offset(v.dx * cos(a) - v.dy * sin(a), v.dx * sin(a) + v.dy * cos(a));
          final din = -rot(nI, -s['α']); // падащ лъч отдолу-ляво
          s.line(p0 - din * 220, p0, C.text, 3);
          void out(double lam, double wd) {
            final n = 1.728 + 1.342e-14 / sq(lam), b1 = asin(sin(s['α']) / n), d1 = -rot(nI, -b1);
            // Пресичане с дясната стена.
            final e = r - top, den = d1.dx * e.dy - d1.dy * e.dx;
            final u = ((top - p0).dx * e.dy - (top - p0).dy * e.dx) / den, p1 = p0 + d1 * u, nO = Offset(cos(f / 2), -sin(f / 2));
            final b2 = f - b1, q = n * sin(b2), c = wavelengthColor(lam * 1e9);
            s.line(p0, p1, c.withValues(alpha: .7), wd);
            if (q.abs() < 1) s.line(p1, p1 + rot(nO, asin(q)) * 260, c.withValues(alpha: .8), wd + .6);
          }

          for (var i = 0; i <= 24; i++) {
            out((400 + i * 12.5) * 1e-9, 1.4);
          }
          out(s['λ'], 2.6);
          final pl = s.plot(const Rect.fromLTWH(286, 40, 100, 60), 400, 700, 1.75, 1.82, x: 'λ, nm', y: 'n');
          pl.fn((x) => 1.728 + 1.342e-14 / sq(x * 1e-9), C.teal);
          pl.dot(s['λ'] * 1e9, s['n'], wavelengthColor(s['λ'] * 1e9));
          s.text('n = ${fmt(s['n'], 5)}', const Offset(12, 20), bold: true, c: C.teal, size: 13);
          s.text(
            s['δ'].isFinite ? 'δ = ${fmt(deg(s['δ']), 4)}°' : tr('пълно вътрешно отражение', 'total internal reflection'),
            const Offset(12, 42),
            bold: true,
            c: wavelengthColor(s['λ'] * 1e9),
          );
        },
      ),
    ],
  ),
  Entry(
    'op.beer',
    Cat.optics,
    Level.school,
    const Tx('Закон на Бугер–Ламберт–Бер', 'Beer–Lambert law'),
    const Tx(
      'Интензитетът на светлината намалява експоненциално с дебелината и концентрацията на поглъщащата среда.',
      'Light intensity falls exponentially with the thickness and concentration of an absorbing medium.',
    ),
    formula: r'I = I_0·10^{-ε c l}',
    tags: 'поглъщане абсорбция absorption spectrophotometer transmittance',
    src: ['hecht:4'],
    cond: const Tx('Монохроматична светлина, разреден разтвор, без разсейване.', 'Monochromatic light, dilute solution, no scattering.'),
    uses: const Tx('Спектрофотометрия, лабораторен анализ.', 'Spectrophotometry, laboratory analysis.'),
    demos: [
      SceneDemo(
        [
          p('I_0', 'входен интензитет', 'incident intensity', 'W/m²', 100, 1, 500),
          p('ε', 'моларен коефициент', 'molar absorptivity', 'L/(mol·cm)', 1000, 10, 20000, log: true),
          p('c_m', 'концентрация', 'concentration', 'mmol/L', .5, 0, 2),
          p('l', 'дебелина на кюветата', 'cuvette length', 'cm', 1, .1, 5),
        ],
        [
          o('A', 'оптична плътност', 'absorbance', '', (v) => v['ε'] * v['c_m'] * .001 * v['l']),
          o('T_r', 'пропускане', 'transmittance', '', (v) => pow(10, -v['A']).toDouble()),
          o('I', 'изходен интензитет', 'transmitted intensity', 'W/m²', (v) => v['I_0'] * v['T_r']),
        ],
        (v) => [
          st('Оптична плътност', 'Absorbance', r'A = 0.001 ε c_m l', 'c_m е в mmol/L, l – в cm.', 'c_m is in mmol/L, l in cm.'),
          st('Пропускане', 'Transmittance', r'T_r = 10^{-A}'),
          st('Изходен интензитет', 'Transmitted intensity', r'I = I_0 T_r'),
        ],
        (s) {
          final w = 40 + s['l'] * 36, x0 = 120.0, k = s['A'] * log(10) / w;
          s.rect(Rect.fromLTWH(x0, 70, w, 90), C.violet.withValues(alpha: .1 + .3 * clamp01(s['c_m'])), fill: true);
          s.rect(Rect.fromLTWH(x0, 70, w, 90), C.line, w: 2);
          for (var i = 0; i < 70; i++) {
            final x = i * 400 / 70, a = x < x0 ? 1.0 : exp(-k * min(x - x0, w));
            s.rect(Rect.fromLTWH(x, 100, 400 / 70 + .5, 30), C.green.withValues(alpha: .75 * a), fill: true);
          }
          for (var i = 0; i < 26; i++) {
            // Всеки фотон се поглъща на случайна дълбочина по експоненциалния закон.
            final d = k <= 0 ? 1e9 : -log(rnd(i, 1) + 1e-9) / k, x = (rnd(i) * 420 + s.t * 120) % 420;
            if (x < x0 + d || x0 + d > x0 + w) {
              s.circle(Offset(x, 103 + rnd(i, 2) * 24), 2, C.text, fill: true);
            } else if (x < x0 + d + 26) {
              s.glow(Offset(x0 + d, 103 + rnd(i, 2) * 24), 9, C.yellow, 1 - (x - x0 - d) / 26);
            }
          }
          final pl = s.plot(const Rect.fromLTWH(60, 195, 290, 65), 0, 5, 0, 1.05, x: 'l, cm', y: 'I / I₀');
          pl.fn((x) => pow(10, -s['ε'] * s['c_m'] * .001 * x).toDouble(), C.green);
          pl.dot(s['l'], s['T_r'], C.yellow, guides: true);
          s.text(s.val('I'), const Offset(388, 24), align: 1, c: C.green, bold: true, size: 13);
          s.text(s.val('A'), const Offset(12, 24), c: C.violet, bold: true, size: 13);
        },
      ),
    ],
  ),
  Entry(
    'op.malus',
    Cat.optics,
    Level.school,
    const Tx('Поляризация и закон на Малюс', 'Polarisation and Malus’s law'),
    const Tx(
      'Поляризаторът пропуска само едно направление на трептене. Интензитетът след втори поляризатор зависи от квадрата на косинуса на ъгъла.',
      'A polariser passes only one direction of oscillation. The intensity after a second one follows the square of the cosine of the angle.',
    ),
    formula: r'I = I_0 \cos^2 θ',
    tags: 'поляризатор брюстер polarizer brewster lcd',
    src: ['up3:1', 'hecht:8'],
    cond: const Tx('Идеални поляризатори; входната светлина е неполяризирана.', 'Ideal polarisers; unpolarised incident light.'),
    uses: const Tx('LCD екрани, фотография, анализ на напрежения.', 'LCD screens, photography, stress analysis.'),
    demos: [
      SceneDemo(
        [
          p('I_n', 'неполяризирана светлина', 'unpolarised light', 'W/m²', 100, 1, 500),
          ang('θ', 'ъгъл между поляризаторите', 'angle between polarisers', 40, 0, 90),
          p('n', 'показател на пречупване (Брюстер)', 'refractive index (Brewster)', '', 1.5, 1.2, 2.5),
        ],
        [
          o('I_1', 'след първия поляризатор', 'after the first polariser', 'W/m²', (v) => v['I_n'] / 2),
          o('I_2', 'след анализатора', 'after the analyser', 'W/m²', (v) => v['I_1'] * sq(cos(v['θ']))),
          o('θ_B', 'ъгъл на Брюстер', 'Brewster angle', '°', (v) => atan(v['n'])),
        ],
        (v) => [
          st('След първия поляризатор', 'After the first polariser', r'I_1 = \frac{I_n}{2}'),
          st(
            'Закон на Малюс',
            'Malus’s law',
            r'I_2 = I_1 \cos^2 θ',
            'При 90° светлината се гаси напълно.',
            'At 90° the light is completely blocked.',
          ),
          st(
            'Ъгъл на Брюстер',
            'Brewster angle',
            r'θ_B = \arctan n',
            'При този ъгъл отразената светлина е напълно поляризирана.',
            'At this angle the reflected light is fully polarised.',
          ),
        ],
        (s) {
          const o0 = Offset(200, 140);
          final c = cos(s['θ']);
          void plate(double x, double a, Color col) {
            final q = [
              for (final (u, v) in [(-1.0, -1.0), (1.0, -1.0), (1.0, 1.0), (-1.0, 1.0)]) s.p3(x, u * 1.05, v * 1.05, o: o0, s: 58).$1,
            ];
            s.poly(q, col.withValues(alpha: .2), fill: true, close: true);
            s.poly(q, col, close: true, w: 1.6);
            for (var i = -3; i <= 3; i++) {
              final d = i * .26, y = [d * cos(a), d * -sin(a)], v = [sin(a) * .85, cos(a) * .85];
              s.line3([x, y[0] - v[0], y[1] - v[1]], [x, y[0] + v[0], y[1] + v[1]], col.withValues(alpha: .6), w: 1, o: o0, s: 58);
            }
          }

          void wv(double x0, double x1, double a, double amp, Color col, int salt) {
            final pts = <Offset>[];
            for (var i = 0; i <= 50; i++) {
              final x = lerp(x0, x1, i / 50), y = amp * sin(9 * x - s.t * 5 + salt);
              pts.add(s.p3(x, y * sin(a), y * cos(a), o: o0, s: 58).$1);
              if (i % 5 == 0) s.line3([x, 0, 0], [x, y * sin(a), y * cos(a)], col.withValues(alpha: .4), w: 1, o: o0, s: 58);
            }
            s.poly(pts, col, w: 2);
          }

          for (var i = 0; i < 4; i++) {
            wv(-2.9, -1.2, i * pi / 4, .55, C.yellow.withValues(alpha: .6), i * 2);
          }
          plate(-1.2, 0, C.teal);
          wv(-1.2, 1.0, 0, .75, C.teal, 0);
          plate(1.0, s['θ'], C.orange);
          if (c > .02) wv(1.0, 2.9, s['θ'], .75 * c, C.orange, 0);
          s.text(s.val('I_1'), const Offset(12, 22), c: C.teal, bold: true, size: 13);
          s.text(s.val('I_2'), const Offset(388, 22), align: 1, c: C.orange, bold: true, size: 13);
          final pl = s.plot(const Rect.fromLTWH(110, 235, 180, 36), 0, 90, 0, 1.1, x: 'θ, °', y: 'I₂/I₁');
          pl.fn((x) => sq(cos(rad(x))), C.orange);
          pl.dot(deg(s['θ']), c * c, C.yellow);
        },
        is3d: true,
      ),
    ],
  ),
  Entry(
    'op.young',
    Cat.optics,
    Level.school,
    const Tx('Двойна цепнатина (опит на Юнг)', 'Double slit (Young’s experiment)'),
    const Tx(
      'Светлината от две близки цепнатини интерферира и дава редуващи се светли и тъмни ивици – доказателство за вълновата ѝ природа.',
      'Light from two close slits interferes and gives alternating bright and dark fringes – evidence of its wave nature.',
    ),
    formula: r'Δx = \frac{λ L}{d}',
    tags: 'интерференция юнг double slit fringes',
    src: ['up3:3', 'hecht:9'],
    cond: const Tx(
      'Монохроматична кохерентна светлина, далечен екран (L ≫ d), малки ъгли.',
      'Monochromatic coherent light, distant screen (L ≫ d), small angles.',
    ),
    demos: [
      SceneDemo(
        [
          p('λ', 'дължина на вълната', 'wavelength', 'nm', 600, 400, 700, scale: 1e-9),
          p('d', 'разстояние между процепите', 'slit separation', 'mm', .2, .05, .5, scale: 1e-3),
          p('L', 'разстояние до екрана', 'screen distance', 'm', 1, .5, 3),
          p('w', 'ширина на процепите', 'slit width', 'µm', 40, 10, 45, scale: 1e-6),
        ],
        [
          o('Δx', 'период на ивиците', 'fringe spacing', 'm', (v) => v['λ'] * v['L'] / v['d']),
          o('θ_1', 'ъгъл до първия максимум', 'first-maximum angle', '°', (v) => asin(v['λ'] / v['d'])),
          o('W', 'ширина на централния дифракционен максимум', 'central diffraction width', 'm', (v) => 2 * v['λ'] * v['L'] / v['w']),
        ],
        (v) => [
          law('Условие за максимум', 'Condition for a maximum', r'd \sin θ = m λ'),
          st('Ъгъл до първия максимум', 'First-maximum angle', r'θ_1 = \arcsin(\frac{λ}{d})'),
          st('Разстояние между ивиците', 'Fringe spacing', r'Δx = \frac{λ L}{d}'),
          st('Обвивка от дифракцията', 'Diffraction envelope', r'W = \frac{2 λ L}{w}'),
        ],
        (s) {
          final c = wavelengthColor(s['λ'] * 1e9), half = .012; // ±12 mm екран
          double I(double x) {
            final th = x / s['L'], b = pi * s['w'] * th / s['λ'], a = pi * s['d'] * th / s['λ'];
            return sq(cos(a)) * (b == 0 ? 1 : sq(sin(b) / b));
          }

          s.block(const Rect.fromLTRB(80, 40, 88, 124), C.steel);
          s.block(const Rect.fromLTRB(80, 132, 88, 148), C.steel);
          s.block(const Rect.fromLTRB(80, 156, 88, 240), C.steel);
          for (var i = 0; i < 8; i++) {
            final x = (i * 11 + s.t * 18) % 80;
            s.line(Offset(x, 90), Offset(x, 190), c.withValues(alpha: .6), 1.4);
          }
          for (final y in [128.0, 152.0]) {
            for (var i = 0; i < 17; i++) {
              final r = (i * 11 + s.t * 18) % 187;
              s.canvas.drawArc(
                Rect.fromCircle(center: Offset(88, y), radius: r + 1),
                -.75,
                1.5,
                false,
                Paint()
                  ..color = c.withValues(alpha: .55 * (1 - r / 200))
                  ..style = PaintingStyle.stroke
                  ..strokeWidth = 1.2,
              );
            }
          }
          for (var i = 0; i < 200; i++) {
            final y = 40 + i.toDouble();
            s.rect(Rect.fromLTWH(275, y, 26, 1.4), Color.lerp(C.bg, c, sqrt(I((y - 140) / 100 * half)))!, fill: true);
          }
          s.rect(const Rect.fromLTWH(275, 40, 26, 200), C.line, w: 1);
          s.poly([for (var i = 0; i <= 400; i++) Offset(310 + 75 * I((i / 2 - 100) / 100 * half), 40 + i / 2)], c, w: 1.6);
          s.text('±12 mm', const Offset(288, 252), align: 0, size: 9.5, c: C.dim);
          s.text(s.val('Δx'), const Offset(12, 20), c: C.yellow, bold: true, size: 14);
          s.text(s.val('λ'), const Offset(388, 20), align: 1, c: c, bold: true, size: 13);
          s.caption(tr('ивиците са точни, геометрията вляво е условна', 'the fringes are exact, the geometry on the left is schematic'));
        },
      ),
    ],
  ),
  Entry(
    'op.grating',
    Cat.optics,
    Level.university,
    const Tx('Дифракция от процеп и дифракционна решетка', 'Single-slit diffraction and grating'),
    const Tx(
      'Единичен процеп дава широк централен максимум. Решетка с много процепи дава тесни ярки линии и разделя цветовете.',
      'A single slit gives a broad central maximum. A grating with many slits gives narrow bright lines and separates colours.',
    ),
    formula: r'd \sin θ = m λ',
    tags: 'решетка спектрометър grating spectrometer resolution',
    src: ['up3:4', 'hecht:10'],
    cond: const Tx('Фраунхоферова дифракция, нормално падане.', 'Fraunhofer diffraction, normal incidence.'),
    demos: [
      SceneDemo(
        [
          p('λ', 'дължина на вълната', 'wavelength', 'nm', 550, 400, 700, scale: 1e-9),
          p('d', 'период на решетката', 'grating period', 'µm', 4, 2, 10, scale: 1e-6),
          p('w', 'ширина на процепа', 'slit width', 'µm', 1.2, .5, 1.9, scale: 1e-6),
          p('N', 'брой процепи', 'number of slits', '', 6, 1, 40, integer: true),
        ],
        [
          o('θ_1', 'ъгъл на първия порядък', 'first-order angle', '°', (v) => asin(v['λ'] / v['d'])),
          o('M', 'най-висок порядък', 'highest order', '', (v) => (v['d'] / v['λ']).floorToDouble()),
          o('R', 'разделителна способност (m = 1)', 'resolving power (m = 1)', '', (v) => v['N']),
        ],
        (v) => [
          law('Главни максимуми', 'Principal maxima', r'd \sin θ = m λ'),
          st('Първи порядък', 'First order', r'θ_1 = \arcsin(\frac{λ}{d})'),
          law(
            'Разпределение на интензитета',
            'Intensity distribution',
            r'I = I_0 (\frac{\sin β}{β})^2 (\frac{\sin(N γ)}{N \sin γ})^2',
            'β = πw sin θ / λ, γ = πd sin θ / λ',
            'β = πw sin θ / λ, γ = πd sin θ / λ',
          ),
          st('Разделителна способност', 'Resolving power', r'R = N', 'Повече процепи – по-тесни линии.', 'More slits – narrower lines.'),
        ],
        (s) {
          final c = wavelengthColor(s['λ'] * 1e9), n = s['N'];
          double I(double sn) {
            final b = pi * s['w'] * sn / s['λ'], g = pi * s['d'] * sn / s['λ'], e = b.abs() < 1e-9 ? 1.0 : sq(sin(b) / b), q = sin(g);
            return e * (q.abs() < 1e-7 ? 1 : sq(sin(n * g) / (n * q)));
          }

          for (var i = -20; i <= 20; i++) {
            s.rect(Rect.fromLTWH(200 + i * 9.0 - 3, 262, i % 2 == 0 ? 6 : 0.1, 5), C.steel, fill: true);
          }
          for (var m = -4; m <= 4; m++) {
            final sn = m * s['λ'] / s['d'];
            if (sn.abs() > .72) continue;
            s.line(
              const Offset(200, 260),
              Offset(200 + 240 * sn / sqrt(1 - sn * sn) * .55, 128),
              c.withValues(alpha: .15 + .7 * I(sn)),
              1.5 + 2 * I(sn),
            );
            // При гъсти порядъци се надписва всеки втори или четвърти.
            if (m % (240 * s['λ'] / s['d'] < 15 ? 4 : (240 * s['λ'] / s['d'] < 28 ? 2 : 1)) == 0) {
              s.text('m=$m', Offset(200 + 240 * sn, 140), align: 0, size: 9, c: C.dim, aux: true);
            }
          }
          for (var i = 0; i < 360; i++) {
            s.rect(Rect.fromLTWH(20.0 + i, 100, 1.4, 22), Color.lerp(C.bg, c, sqrt(I((i - 180) / 240)))!, fill: true);
          }
          final pl = s.plot(const Rect.fromLTWH(20, 35, 360, 55), -.75, .75, 0, 1.05, x: 'sin θ', y: 'I / I₀');
          pl.fn(I, c, n: 720, w: 1.3);
          s.text(s.val('θ_1'), const Offset(388, 16), align: 1, c: C.yellow, bold: true, size: 13);
        },
      ),
    ],
  ),
  Entry(
    'op.laser',
    Cat.optics,
    Level.university,
    const Tx('Лазер', 'Laser'),
    const Tx(
      'Стимулираното излъчване усилва светлината в резонатор. Получава се кохерентен, насочен и почти едноцветен лъч.',
      'Stimulated emission amplifies light in a resonator, producing a coherent, directional and nearly monochromatic beam.',
    ),
    formula: r'E_2 - E_1 = h f',
    tags: 'стимулирано излъчване кохерентност stimulated emission resonator',
    src: ['up3:8', 'hecht:13'],
    cond: const Tx(
      'Гаусов лъч, идеален резонатор. Енергийната картина е условна графика.',
      'Gaussian beam, ideal resonator. The energy picture is schematic.',
    ),
    demos: [
      SceneDemo(
        [
          p('λ', 'дължина на вълната', 'wavelength', 'nm', 633, 400, 1100, scale: 1e-9),
          p('P', 'мощност', 'power', 'mW', 1, .1, 1000, scale: 1e-3, log: true),
          p('w_0', 'радиус на талията', 'beam waist radius', 'mm', .4, .1, 3, scale: 1e-3),
          p('L', 'дължина на резонатора', 'resonator length', 'cm', 30, 5, 100, scale: .01),
          p('z', 'разстояние', 'distance', 'm', 10, 0, 1000),
        ],
        [
          o('E_f', 'енергия на фотона', 'photon energy', 'J', (v) => K.h * K.c / v['λ']),
          o('N_s', 'фотони в секунда', 'photons per second', '1/s', (v) => v['P'] / v['E_f']),
          o('θ', 'разходимост (полуъгъл)', 'divergence (half-angle)', 'rad', (v) => v['λ'] / (pi * v['w_0'])),
          o('w', 'радиус на разстояние z', 'radius at distance z', 'm', (v) => v['w_0'] * sqrt(1 + sq(v['z'] * v['λ'] / (pi * sq(v['w_0']))))),
          o('Δf', 'разстояние между модите', 'mode spacing', 'Hz', (v) => K.c / (2 * v['L'])),
        ],
        (v) => [
          st('Енергия на фотона', 'Photon energy', r'E_f = \frac{h c}{λ}'),
          st('Фотони за секунда', 'Photons per second', r'N_s = \frac{P}{E_f}'),
          st('Разходимост на Гаусов лъч', 'Gaussian beam divergence', r'θ = \frac{λ}{π w_0}'),
          st('Радиус на разстояние z', 'Radius at distance z', r'w = w_0 \sqrt{1 + (\frac{z λ}{π w_0^2})^2}'),
          st('Надлъжни моди', 'Longitudinal modes', r'Δf = \frac{c}{2 L}'),
        ],
        (s) {
          final nm = s['λ'] * 1e9, c = nm > 720 ? C.red : wavelengthColor(nm);
          s.rect(const Rect.fromLTRB(40, 60, 270, 130), c.withValues(alpha: .12), fill: true);
          s.block(const Rect.fromLTRB(30, 50, 40, 140), C.steel);
          s.block(const Rect.fromLTRB(270, 50, 277, 140), C.blue);
          for (var i = 0; i < 18; i++) {
            final o0 = Offset(55 + (i % 9) * 25.0, 78 + (i ~/ 9) * 34.0), ph = (s.t * .8 + rnd(i) * 3) % 3, ex = ph < 2;
            s.ball(o0, 5, ex ? C.orange : C.steel);
            if (ph > 2 && ph < 2.3) s.glow(o0, 16, c, 1);
          }
          for (var i = 0; i < 5; i++) {
            final u = (s.t * .7 + i / 5) % 2, x = u < 1 ? 42 + u * 226 : 268 - (u - 1) * 226;
            s.poly([for (var k = 0; k <= 16; k++) Offset(x - 12 + k * 1.5, 95 + (i - 2) * 9 + 3 * sin(k * 1.2))], c, w: 1.8);
          }
          s.rect(const Rect.fromLTRB(277, 91, 400, 99), c.withValues(alpha: .7), fill: true);
          s.glow(const Offset(277, 95), 22, c, .7);
          s.text(tr('100 % огледало', '100 % mirror'), const Offset(20, 154), size: 9.5, c: C.dim);
          s.text(tr('полупропускливо', 'output coupler'), const Offset(300, 154), align: 0, size: 9.5, c: C.dim);
          // Енергийни нива.
          for (final (y, l) in [(185.0, 'E₃'), (205.0, 'E₂'), (258.0, 'E₁')]) {
            s.line(Offset(60, y), Offset(190, y), C.line, 2);
            s.text(l, Offset(48, y), align: 1, bold: true);
          }
          s.arrow(const Offset(80, 258), const Offset(80, 186), C.violet, label: null);
          s.arrow(const Offset(105, 186), const Offset(118, 204), C.dim, w: 1.5);
          s.arrow(const Offset(150, 206), const Offset(150, 257), c, w: 3);
          s.text('hf', const Offset(158, 230), c: c, bold: true);
          s.text(tr('напомпване', 'pumping'), const Offset(66, 274), size: 9, c: C.violet);
          s.text('E = ${fmt(s['E_f'] / K.e, 4)} eV', const Offset(225, 195), c: c, bold: true, size: 13);
          s.text('N = ${fmt(s['N_s'], 3)} /s', const Offset(225, 217), c: C.text);
          s.text('w(z) = ${fq(s['w'], 'm', 3)}', const Offset(225, 237), c: C.teal);
        },
      ),
    ],
  ),
  Entry(
    'op.microscope',
    Cat.optics,
    Level.school,
    const Tx('Микроскоп', 'Microscope'),
    const Tx(
      'Обективът създава увеличен реален образ, а окулярът работи като лупа. Увеличенията се умножават; разделителната способност е ограничена от дифракцията.',
      'The objective forms an enlarged real image and the eyepiece acts as a magnifier. Magnifications multiply; resolution is limited by diffraction.',
    ),
    formula: r'M = \frac{L}{f_1} \frac{25\t{ cm}}{f_2}',
    tags: 'обектив окуляр увеличение abbe magnification objective eyepiece',
    src: ['up3:2', 'hecht:5'],
    cond: const Tx('Окото гледа отпуснато (образ в безкрайност); D = 25 cm.', 'Relaxed eye (image at infinity); D = 25 cm.'),
    demos: [
      SceneDemo(
        [
          p('f_1', 'фокус на обектива', 'objective focal length', 'mm', 8, 2, 40, scale: 1e-3),
          p('f_2', 'фокус на окуляра', 'eyepiece focal length', 'mm', 25, 10, 50, scale: 1e-3),
          p('L_t', 'оптична дължина на тубуса', 'optical tube length', 'cm', 16, 10, 25, scale: .01),
          p('NA', 'числова апертура', 'numerical aperture', '', .4, .1, 1.4),
          p('λ', 'дължина на вълната', 'wavelength', 'nm', 550, 400, 700, scale: 1e-9),
        ],
        [
          o('M_1', 'увеличение на обектива', 'objective magnification', '', (v) => v['L_t'] / v['f_1']),
          o('M_2', 'увеличение на окуляра', 'eyepiece magnification', '', (v) => .25 / v['f_2']),
          o('M', 'общо увеличение', 'total magnification', '', (v) => v['M_1'] * v['M_2']),
          o('d_r', 'граница на разделяне', 'resolution limit', 'm', (v) => v['λ'] / (2 * v['NA'])),
        ],
        (v) => [
          st('Обектив', 'Objective', r'M_1 = \frac{L_t}{f_1}'),
          st('Окуляр', 'Eyepiece', r'M_2 = \frac{0.25}{f_2}'),
          st('Общо увеличение', 'Total magnification', r'M = M_1 M_2'),
          st(
            'Граница на Абе',
            'Abbe limit',
            r'd_r = \frac{λ}{2 \v{NA}}',
            'По-малки детайли не се разделят, колкото и да увеличаваме.',
            'Smaller details cannot be resolved no matter the magnification.',
          ),
        ],
        (s) => _tube(s, true),
      ),
    ],
  ),
  Entry(
    'op.telescope',
    Cat.optics,
    Level.school,
    const Tx('Телескоп', 'Telescope'),
    const Tx(
      'Обективът събира светлина от далечен предмет, а окулярът увеличава ъгъла, под който го виждаме.',
      'The objective gathers light from a distant object and the eyepiece enlarges the angle at which we see it.',
    ),
    formula: r'M = \frac{f_1}{f_2}',
    tags: 'кеплер рефрактор ъглово увеличение rayleigh angular magnification',
    src: ['up3:2', 'up3:4'],
    cond: const Tx('Кеплеров телескоп, предмет в безкрайност, отпуснато око.', 'Keplerian telescope, object at infinity, relaxed eye.'),
    demos: [
      SceneDemo(
        [
          p('f_1', 'фокус на обектива', 'objective focal length', 'mm', 900, 200, 2000, scale: 1e-3),
          p('f_2', 'фокус на окуляра', 'eyepiece focal length', 'mm', 20, 5, 50, scale: 1e-3),
          p('D', 'диаметър на обектива', 'objective diameter', 'mm', 90, 30, 300, scale: 1e-3),
          p('λ', 'дължина на вълната', 'wavelength', 'nm', 550, 400, 700, scale: 1e-9),
        ],
        [
          o('M', 'ъглово увеличение', 'angular magnification', '', (v) => v['f_1'] / v['f_2']),
          o('L', 'дължина на тръбата', 'tube length', 'm', (v) => v['f_1'] + v['f_2']),
          o('θ_r', 'разделителен ъгъл', 'resolution angle', 'rad', (v) => 1.22 * v['λ'] / v['D']),
          o('G', 'събрана светлина спрямо окото (7 mm)', 'light gathered vs the eye (7 mm)', '', (v) => sq(v['D'] / .007)),
        ],
        (v) => [
          st('Ъглово увеличение', 'Angular magnification', r'M = \frac{f_1}{f_2}'),
          st('Дължина', 'Length', r'L = f_1 + f_2'),
          st('Критерий на Релей', 'Rayleigh criterion', r'θ_r = \frac{1.22 λ}{D}'),
          st('Светлосила спрямо окото', 'Light gathering vs the eye', r'G = (\frac{D}{0.007})^2'),
        ],
        (s) => _tube(s, false),
      ),
    ],
  ),
];

double _dev(double n, double a, double f) {
  final b2 = f - asin(sin(a) / n), q = n * sin(b2);
  return q.abs() > 1 ? double.infinity : a + asin(q) - f;
}

/// Схематичен ход на лъчите в двулещен уред.
void _tube(Pen s, bool micro) {
  const y = 140.0;
  final x1 = micro ? 110.0 : 90.0, x2 = 310.0, xm = micro ? 260.0 : 268.0;
  s.line(const Offset(5, y), const Offset(395, y), C.dim, 1);
  lens(s, x1, y, micro ? 36 : 62, true);
  lens(s, x2, y, micro ? 52 : 36, true);
  if (micro) {
    final hI = 30.0, o0 = const Offset(76, y - 10);
    s.arrow(const Offset(76, y), o0, C.green, w: 2.5);
    for (final (h, c) in [(-10.0, C.yellow), (8.0, C.teal), (24.0, C.violet)]) {
      final a = Offset(x1, y + h),
          m = Offset(xm, y + hI),
          b = m + (m - a) * ((x2 - xm) / (xm - x1)),
          out = Offset(x2 - xm, -hI) / 1.0; // успоредни на лъча през центъра на окуляра
      ray(s, [o0, a, m, b, b + out * 1.6], c, w: 1.5);
    }
    s.arrow(Offset(xm, y), Offset(xm, y + hI), C.red, w: 2.5);
    s.text(tr('междинен образ', 'intermediate image'), Offset(xm, y + hI + 16), align: 0, size: 10, c: C.red, aux: true);
  } else {
    const hI = 14.0;
    for (final (h, c) in [(-40.0, C.yellow), (0.0, C.teal), (40.0, C.violet)]) {
      final d = Offset(xm - x1, hI),
          a = Offset(x1, y + h),
          m = Offset(xm, y + hI),
          b = m + (m - a) * ((x2 - xm) / (xm - x1)),
          out = Offset(x2 - xm, -hI);
      ray(s, [a - d * .6, a, m, b, b + out * 1.7], c, w: 1.5);
    }
    s.arrow(Offset(xm, y), const Offset(268, y + hI), C.red, w: 2.5);
  }
  s.text(tr('обектив', 'objective'), Offset(x1, micro ? 190 : 214), align: 0, c: C.blue, aux: true);
  s.text(tr('окуляр', 'eyepiece'), Offset(x2, micro ? 206 : 190), align: 0, c: C.blue, aux: true);
  s.text('M = ${fmt(s['M'], 3)}×', const Offset(200, 24), align: 0, c: C.yellow, bold: true, size: 16);
  // Разделителна способност: две точки, размити от дифракцията.
  final cols = wavelengthColor(s['λ'] * 1e9);
  s.text(micro ? s.val('d_r') : 'θ_r = ${fmt(deg(s['θ_r']) * 3600, 3)}″', const Offset(12, 262), c: cols, bold: true);
  for (final d in [-9.0, 9.0]) {
    s.glow(Offset(160 + d, 262), 16, cols, .9);
  }
  s.text(tr('две точки на границата на разделяне', 'two points at the resolution limit'), const Offset(388, 262), align: 1, size: 10, c: C.dim);
  s.caption(tr('схематичен ход на лъчите', 'schematic ray paths'));
}
