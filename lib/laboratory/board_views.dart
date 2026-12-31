import 'dart:convert';

import 'package:material_ui/material_ui.dart';

import '../core/format.dart';
import '../core/tx.dart';
import '../electronics/boards.dart';
import '../electronics/schematic.dart';
import '../visualizations/palette.dart';
import 'lab_tools.dart' show exportFile;

const _colors = [C.yellow, C.teal, C.pink, C.blue, C.orange, C.green, C.red];
Color _netColor(int n) => n == 0 ? const Color(0xFF9AA4B8) : _colors[n % _colors.length];

void _text(Canvas c, String t, Offset center, double size, [Color col = C.text]) {
  final p = TextPainter(
    text: TextSpan(
      text: t,
      style: TextStyle(fontFamily: 'Manrope', color: col, fontSize: size, fontWeight: FontWeight.w600),
    ),
    textDirection: TextDirection.ltr,
  )..layout();
  p.paint(c, center - Offset(p.width / 2, p.height / 2));
}

Widget _view(Size size, CustomPainter p) => ColoredBox(
  color: C.bg,
  child: LayoutBuilder(
    builder: (context, box) {
      final k = (box.maxHeight / size.height).clamp(.2, 3.0);
      return InteractiveViewer(
        constrained: false,
        minScale: .2,
        maxScale: 6,
        boundaryMargin: const EdgeInsets.all(80),
        child: CustomPaint(size: size * k, painter: p),
      );
    },
  ),
);

Widget _problem(Tx t) => Center(
  child: Padding(
    padding: const EdgeInsets.all(24),
    child: Text(t.s, textAlign: TextAlign.center),
  ),
);

class BreadboardPage extends StatelessWidget {
  const BreadboardPage(this.sch, {super.key});
  final Schematic sch;
  @override
  Widget build(BuildContext context) {
    Breadboard? b;
    Tx? error;
    try {
      b = Breadboard(sch);
    } on BoardError catch (e) {
      error = e.text;
    }
    return Scaffold(
      appBar: AppBar(title: Text(const Tx('Макетна платка', 'Breadboard').s)),
      body: SafeArea(
        child: b == null
            ? _problem(error!)
            : Column(
                children: [
                  Expanded(flex: 3, child: _view(const Size(1300, 400), BreadboardPainter(b))),
                  Expanded(
                    flex: 2,
                    child: ListView(
                      padding: const EdgeInsets.all(12),
                      children: [
                        Text(
                          b.equivalent
                              ? const Tx('Връзките през платката съвпадат със схемата.', 'The board connections match the schematic.').s
                              : const Tx('Връзките не съвпадат със схемата.', 'The connections do not match the schematic.').s,
                          style: TextStyle(color: b.equivalent ? null : Theme.of(context).colorScheme.error, fontWeight: FontWeight.w600),
                        ),
                        const SizedBox(height: 6),
                        for (final e in b.places.entries)
                          Text('${e.key.id}: ${[for (final (k, h) in e.value.indexed) '${e.key.def.pins[k].name} → ${h.name}'].join(', ')}'),
                        const SizedBox(height: 6),
                        Text('${const Tx('Мостове', 'Jumpers').s}: ${b.jumpers.map((j) => '${j.a.name} ↔ ${j.b.name}').join(', ')}'),
                        const SizedBox(height: 6),
                        Text(
                          const Tx(
                            'Корпусите са условни. Проверете изводите по документацията на вашия компонент. Не използвайте макетна платка за мрежово напрежение.',
                            'Packages are schematic. Check the pinout of your actual part. Do not use a breadboard for mains voltage.',
                          ).s,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

class BreadboardPainter extends CustomPainter {
  BreadboardPainter(this.b);
  final Breadboard b;
  @override
  void paint(Canvas c, Size size) {
    final s = size.width / 65;
    Offset at(Hole h) => Offset((h.col + .5) * s, (h.row + 4 + (h.row < 0 ? -1.0 : 0) + (h.row > 4 ? 1.6 : 0) + (h.row > 9 ? 1.0 : 0)) * s);
    c.drawRRect(RRect.fromRectAndRadius(Offset.zero & size, Radius.circular(s * .6)), Paint()..color = const Color(0xFFE9EBEF));
    for (final (row, col) in const [(-2, Color(0xFFD23B3B)), (-1, Color(0xFF2E63C9)), (10, Color(0xFFD23B3B)), (11, Color(0xFF2E63C9))]) {
      for (final (a, z) in const [(1, Hole.middle - 1), (Hole.middle, Hole.columns)]) {
        final d = Offset(0, row == -2 || row == 10 ? -s * .55 : s * .55);
        c.drawLine(
          at(Hole(a, row)) + d,
          at(Hole(z, row)) + d,
          Paint()
            ..color = col
            ..strokeWidth = s * .1,
        );
      }
    }
    final hole = Paint()..color = const Color(0xFF4A5060);
    for (var x = 1; x <= Hole.columns; x++) {
      for (var y = -2; y <= 11; y++) {
        c.drawCircle(at(Hole(x, y)), s * .16, hole);
      }
      if (x % 5 == 0) _text(c, '$x', at(Hole(x, 4)) + Offset(0, s * 1.3), s * .6, const Color(0xFF6A7080));
    }
    for (var r = 0; r < 10; r++) {
      _text(c, 'abcdefghij'[r], at(Hole(1, r)) - Offset(s, 0), s * .6, const Color(0xFF6A7080));
    }
    for (final e in b.places.entries) {
      final l = [for (final h in e.value) at(h)];
      var r = Rect.fromPoints(l.first, l.first);
      for (final o in l) {
        r = r.expandToInclude(Rect.fromPoints(o, o));
      }
      final body = l.length == 2 ? r.deflate(0).inflate(s * .34) : r.inflate(s * .45);
      c.drawRRect(RRect.fromRectAndRadius(body, Radius.circular(s * .3)), Paint()..color = Color(e.key.def.color).withValues(alpha: .82));
      c.drawRRect(
        RRect.fromRectAndRadius(body, Radius.circular(s * .3)),
        Paint()
          ..style = PaintingStyle.stroke
          ..color = const Color(0xFF20242E),
      );
      for (final o in l) {
        c.drawCircle(o, s * .2, Paint()..color = const Color(0xFF20242E));
      }
      _text(c, e.key.id, body.center, s * .62, const Color(0xFF10131A));
    }
    for (final j in b.jumpers) {
      final p = at(j.a), q = at(j.b), v = q - p, n = Offset(-v.dy, v.dx) * .12;
      c.drawPath(
        Path()
          ..moveTo(p.dx, p.dy)
          ..quadraticBezierTo((p.dx + q.dx) / 2 + n.dx, (p.dy + q.dy) / 2 + n.dy, q.dx, q.dy),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeWidth = s * .22
          ..color = Color.lerp(_netColor(j.net), Colors.black, .25)!,
      );
    }
  }

  @override
  bool shouldRepaint(BreadboardPainter old) => old.b != b;
}

class PcbPage extends StatefulWidget {
  const PcbPage(this.sch, {super.key, this.live = const {}});
  final Schematic sch;

  /// Токове по възли от включената симулация.
  final Map<int, double> live;
  @override
  State<PcbPage> createState() => _PcbPageState();
}

class _PcbPageState extends State<PcbPage> {
  Pcb? p;
  Tx? error;
  @override
  void initState() {
    super.initState();
    try {
      p = Pcb(widget.sch, current: widget.live);
    } on BoardError catch (e) {
      error = e.text;
    }
  }

  @override
  Widget build(BuildContext context) {
    final b = p;
    if (b == null) {
      return Scaffold(
        appBar: AppBar(title: Text(const Tx('Печатна платка', 'Printed circuit board').s)),
        body: _problem(error!),
      );
    }
    final issues = b.check();
    return Scaffold(
      appBar: AppBar(title: Text(const Tx('Печатна платка', 'Printed circuit board').s)),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(flex: 3, child: _view(Size(b.widthMm * 10, b.heightMm * 10), PcbPainter(b))),
            Expanded(
              flex: 2,
              child: ListView(
                padding: const EdgeInsets.all(12),
                children: [
                  Text('${fmt(b.widthMm)} × ${fmt(b.heightMm)} mm · ${b.vias.length} ${const Tx('прехода', 'vias').s}'),
                  if (issues.isEmpty)
                    Text(
                      const Tx('Свързаността и разстоянията са проверени.', 'Connectivity and spacing are checked.').s,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                  for (final i in issues) Text('• ${i.text.s}', style: TextStyle(color: i.error ? Theme.of(context).colorScheme.error : null)),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    children: [
                      for (final (t, name, f) in [
                        (const Tx('Горна мед', 'Top copper'), 'PhysiLab-F_Cu.gbr', () => b.gerber(0)),
                        (const Tx('Долна мед', 'Bottom copper'), 'PhysiLab-B_Cu.gbr', () => b.gerber(1)),
                        (const Tx('Контур', 'Outline'), 'PhysiLab-Edge.gbr', () => b.gerber(2)),
                        (const Tx('Отвори', 'Drill'), 'PhysiLab.drl', b.drillFile),
                      ])
                        OutlinedButton(
                          // Непълна платка не се изнася за производство.
                          onPressed: issues.any((i) => i.error) ? null : () => exportFile(context, name, 'text/plain', utf8.encode(f())),
                          child: Text(t.s),
                        ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  for (final e in b.at.keys) Text('${e.id}: ${Footprint.of(e).name}'),
                  const SizedBox(height: 6),
                  Text(
                    const Tx(
                      'Учебна платка: писти 0,5 mm, разстояние поне 0,2 mm, условни корпуси. Няма гаранция за производство – проверете файловете и размерите.',
                      'A teaching board: 0.5 mm tracks, at least 0.2 mm spacing, generic footprints. Manufacturability is not guaranteed; check the files and dimensions.',
                    ).s,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class PcbPainter extends CustomPainter {
  PcbPainter(this.b);
  final Pcb b;
  @override
  void paint(Canvas c, Size size) {
    final s = size.width / b.w, mm = s / Pcb.pitch;
    Offset o(num x, num y) => Offset(x * s, y * s);
    c.drawRect(Offset.zero & size, Paint()..color = const Color(0xFF0E3B2A));
    for (final layer in const [1, 0]) {
      final p = Paint()
        ..color = layer == 0 ? const Color(0xE6E0563F) : const Color(0xE64C86F0)
        ..strokeWidth = Pcb.track * mm
        ..strokeCap = StrokeCap.round;
      for (final t in b.tracks.where((t) => t.a.$3 == layer)) {
        c.drawLine(o(t.a.$1, t.a.$2), o(t.b.$1, t.b.$2), p);
      }
    }
    void pad(Offset at, double d, double hole) {
      c
        ..drawCircle(at, d / 2 * mm, Paint()..color = const Color(0xFFE3C56A))
        ..drawCircle(at, hole / 2 * mm, Paint()..color = const Color(0xFF10131A));
    }

    for (final (_, x, y) in b.vias) {
      pad(o(x, y), Pcb.via, Pcb.viaDrill);
    }
    for (final e in b.at.entries) {
      final f = Footprint.of(e.key);
      final (x, y) = e.value;
      c.drawRect(
        Rect.fromPoints(o(x - .9, y - .9), o(x + f.w + .9, y + f.h + .9)),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = .15 * mm
          ..color = const Color(0xCCFFFFFF),
      );
      for (final (k, _) in f.pads.indexed) {
        final (a, d) = b.padAt(e.key, k);
        pad(o(a, d), Pcb.pad, Pcb.drill);
      }
      _text(c, e.key.id, o(x + f.w / 2, y - 1.7), 1.5 * mm, const Color(0xFFFFFFFF));
    }
  }

  @override
  bool shouldRepaint(PcbPainter old) => old.b != b;
}
