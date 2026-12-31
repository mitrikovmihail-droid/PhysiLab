import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:physilab/electronics/parts.dart';
import 'package:physilab/visualizations/part_painter.dart';
import 'package:physilab/visualizations/pen.dart';

/// §18–19: измерена светлина в пикселите около символа, не само формулата.
const _px = 24.0, _half = 4;

Future<Uint8List> render(String type, double current, {double u = 2, Map<String, double> p = const {}, bool idle = false}) async {
  final t = PartLib.of(type);
  final rec = PictureRecorder(), c = Canvas(rec);
  c
    ..drawRect(const Rect.fromLTWH(0, 0, 2 * _half * _px, 2 * _half * _px), Paint()..color = const Color(0xFF000000))
    ..translate(_half * _px, _half * _px)
    ..scale(_px);
  PartPainter(
    c,
    PartState('X', t, {...t.defaults, ...p}, [current >= 0 ? u : -u, 0], [current, -current], List.filled(8, 0), 0),
    0,
    const RenderQuality(),
    idle: idle,
  ).paint();
  final img = await rec.endRecording().toImage((2 * _half * _px).round(), (2 * _half * _px).round());
  return (await img.toByteData())!.buffer.asUint8List();
}

/// Средна яркост в долната половина извън тялото: там няма линии и стрелки.
double halo(Uint8List d) {
  final w = (2 * _half * _px).round();
  var sum = 0.0, n = 0;
  for (var y = 0; y < w; y++) {
    for (var x = 0; x < w; x++) {
      final dx = (x + .5) / _px - _half, dy = (y + .5) / _px - _half, r = math.sqrt(dx * dx + dy * dy);
      if (dy < .8 || dx > .1 || r > 3.4) continue;
      final k = 4 * (y * w + x);
      sum += (.2126 * d[k] + .7152 * d[k + 1] + .0722 * d[k + 2]) / 255;
      n++;
    }
  }
  return sum / n;
}

void main() {
  test('Обикновен диод никога няма ореол; LED свети само при прав ток', () async {
    for (final type in ['diode', 'schottky', 'zener', 'tvs']) {
      for (final i in [-.02, 0.0, 1e-5, .02, 1.0]) {
        expect(halo(await render(type, i)), 0, reason: '$type при $i A');
      }
    }
    expect(halo(await render('led', -.001)), 0);
    expect(halo(await render('led', 0)), 0);
    expect(halo(await render('led', .02, idle: true)), 0);
    expect(halo(await render('led', .02)), greaterThan(.01));
  });

  test('LED: измерената светлина расте при всяка стъпка от 0,5 % до границата', () async {
    final p = PartLib.of('led').defaults, limit = p['Imax']!, nominal = p['Inom']!;
    var last = 0.0;
    final seen = <double>[];
    for (final k in [.005, .02, .05, .1, .2, .35, .5, .75, 1.0, limit / nominal]) {
      final v = halo(await render('led', nominal * k));
      expect(v, greaterThan(last), reason: 'при ${k * 100} % от номиналния ток');
      last = v;
      seen.add(v);
    }
    // Без ранно насищане: половин ток е видимо по-слаб от номиналния.
    expect(seen[6] / seen[8], lessThan(.9));
    expect(seen[3] / seen[8], lessThan(.5));
    // Над границата яркостта не расте повече, появява се предупреждение.
    expect(halo(await render('led', 2 * limit)), closeTo(last, 1e-3));
  });

  test('RGB: всеки канал дава своя цвят', () async {
    final t = PartLib.of('rgb');
    for (var k = 1; k <= 3; k++) {
      final rec = PictureRecorder(),
          c = Canvas(rec)
            ..translate(96, 96)
            ..scale(_px);
      final i = List.filled(4, 0.0)
        ..[0] = .02
        ..[k] = -.02;
      PartPainter(c, PartState('X', t, t.defaults, [5, 2, 2, 2], i, List.filled(8, 0), 0), 0, const RenderQuality()).paint();
      final d = (await (await rec.endRecording().toImage(192, 192)).toByteData())!.buffer.asUint8List();
      // Сместителният кръг е в (1; −1).
      final at = 4 * ((96 - 24) * 192 + 96 + 24);
      for (var j = 0; j < 3; j++) {
        expect(d[at + j], j == k - 1 ? greaterThan(200) : lessThan(60), reason: 'канал $k, цвят $j');
      }
    }
  });
}
