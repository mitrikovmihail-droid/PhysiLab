import 'dart:math' as math;

import '../core/tx.dart';
import 'netlist.dart' show busLayout;
import 'schematic.dart';
import 'topology.dart';

/// Обмен на схеми като текстов списък (SPICE netlist).
///
/// Поддържано подмножество: R, C, L, V (DC, SIN, PULSE, AC), I (DC),
/// D, Q, M (LEVEL=1), J, E, G, .model, .end и продължаващи редове „+“.
/// Всичко останало се отчита като предупреждение и не се подменя мълчаливо.
class SpiceExport {
  SpiceExport(this.text, this.warnings);
  final String text;
  final List<Tx> warnings;
}

class SpiceImport {
  SpiceImport(this.schematic, this.warnings);
  final Schematic schematic;
  final List<Tx> warnings;
}

class SpiceError implements FormatException {
  SpiceError(this.line, this.text);
  final int line;
  final Tx text;
  @override
  String get message => '$line: ${text.s}';
  @override
  int? get offset => null;
  @override
  Object? get source => null;
  @override
  String toString() => message;
}

String _v(double x) => x == 0 ? '0' : x.toStringAsPrecision(10).replaceFirst(RegExp(r'\.?0+(?=e|$)'), '');

SpiceExport toSpice(Schematic sch, {String title = 'PhysiLab'}) {
  final top = Topology(sch), warn = <Tx>[], body = <String>[], models = <String>[], used = <String>{};
  // Имената в SPICE започват с буквата на типа и са само от латински знаци.
  String name(String letter, String id) {
    var s = id.replaceAll(RegExp('[^A-Za-z0-9_]'), '_');
    if (!s.toUpperCase().startsWith(letter)) s = '$letter$s';
    var t = s;
    for (var i = 2; !used.add(t.toUpperCase()); i++) {
      t = '${s}_$i';
    }
    return t;
  }

  for (final p in sch.parts) {
    if (p.type == 'gnd') continue;
    final q = p.p, n = [for (final g in p.pinPoints) '${top.nodeAt[g]}'];
    void approx(String bg, String en) => warn.add(Tx('${p.id}: $bg', '${p.id}: $en'));
    void series(String letter, String value, double r, {String tail = ''}) {
      final id = name(letter, p.id);
      if (r <= 1e-6) {
        body.add('$id ${n[0]} ${n[1]} $value$tail');
      } else {
        body
          ..add('$id ${n[0]} ${id}_r $value$tail')
          ..add('${name('R', '${id}_r')} ${id}_r ${n[1]} ${_v(r)}');
      }
    }

    void model(String letter, String kind, List<int> pins, Map<String, double> m) {
      final id = name(letter, p.id);
      body.add('$id ${pins.map((k) => n[k]).join(' ')} M_$id');
      models.add('.model M_$id $kind(${m.entries.map((e) => '${e.key}=${_v(e.value)}').join(' ')})');
    }

    switch (p.type) {
      case 'resistor' || 'thermRes' || 'ratedRes':
        if (p.type != 'resistor') approx('изнася се като постоянно съпротивление', 'exported as a constant resistance');
        body.add('${name('R', p.id)} ${n[0]} ${n[1]} ${_v(q['R']!)}');
      case 'capacitor' || 'elcap':
        body.add('${name('C', p.id)} ${n[0]} ${n[1]} ${_v(q['C']!)}${q['U0'] == 0 ? '' : ' IC=${_v(q['U0']!)}'}');
      case 'inductor' || 'choke':
        series('L', _v(q['L']!), q['r']!);
      case 'vdc':
        body.add('${name('V', p.id)} ${n[0]} ${n[1]} DC ${_v(q['U']!)}');
      case 'battery':
        series('V', 'DC ${_v(q['U']!)}', q['r']!);
      case 'vac':
        final a = q['U']! * math.sqrt2;
        body.add('${name('V', p.id)} ${n[0]} ${n[1]} SIN(0 ${_v(a)} ${_v(q['f']!)} 0 0 ${_v(q['φ']!)}) AC ${_v(a)} ${_v(q['φ']! - 90)}');
      case 'pulse':
        final t = 1 / q['f']!, e = t * 1e-6;
        body.add(
          '${name('V', p.id)} ${n[0]} ${n[1]} PULSE(${_v(q['Ulow'] ?? 0)} ${_v(q['U']!)} ${_v(q['td']!)} ${_v(e)} ${_v(e)} ${_v(q['D']! * t - e)} ${_v(t)})',
        );
      case 'idc':
        // В SPICE токът тече през източника от първия към втория възел.
        body.add('${name('I', p.id)} ${n[1]} ${n[0]} DC ${_v(q['I']!)}');
      case 'diode' || 'schottky' || 'zener' || 'tvs' || 'led' || 'diodeQ':
        model(
          'D',
          'D',
          [0, 1],
          {
            'IS': q['Is']!,
            'N': q['n']!,
            'RS': q['Rs']!,
            'BV': ?q['Uz'],
            if (q['Uz'] != null) 'IBV': 5e-3,
            if (p.type == 'diodeQ') ...{'CJO': q['C0']!, 'VJ': q['φ']!, 'M': q['m']!, 'TT': q['τt']!},
          },
        );
      case 'npn' || 'pnp':
        model('Q', p.type.toUpperCase(), [0, 1, 2], {'IS': q['Is']!, 'BF': q['β']!, 'BR': 1});
      case 'npnGP':
        model(
          'Q',
          'NPN',
          [0, 1, 2],
          {
            'IS': q['Is']!, 'BF': q['β']!, 'BR': q['βr']!, 'VAF': q['Ua']!, 'IKF': q['Ikf']!, 'ISE': q['Ise']!, 'NE': q['ne']!, //
            'TF': q['τF']!, 'CJE': q['Cje']!, 'CJC': q['Cjc']!, 'XTB': 1.5,
          },
        );
        if ((q['T']! - 300.15).abs() > .01) approx('температурата се задава с .temp', 'set the temperature with .temp');
      case 'nmos' || 'pmos':
        final id = name('M', p.id), s = p.type == 'pmos' ? -1 : 1;
        body.add('$id ${n[0]} ${n[1]} ${n[2]} ${n[2]} M_$id W=1u L=1u');
        models.add('.model M_$id ${p.type.toUpperCase()}(LEVEL=1 VTO=${_v(s * q['Ut']!)} KP=${_v(q['K']!)} LAMBDA=${_v(q['λ']!)})');
      case 'njfet':
        model('J', 'NJF', [0, 1, 2], {'VTO': q['Up']!, 'BETA': q['Idss']! / (q['Up']! * q['Up']!), 'LAMBDA': q['λ']!});
      case 'vcvs':
        body.add('${name('E', p.id)} ${n[2]} ${n[3]} ${n[0]} ${n[1]} ${_v(q['k']!)}');
      case 'vccs':
        body.add('${name('G', p.id)} ${n[3]} ${n[2]} ${n[0]} ${n[1]} ${_v(q['k']!)}');
      case 'opamp':
        approx('усилвателят се изнася без насищане', 'the op-amp is exported without saturation');
        body.add('${name('E', p.id)} ${n[2]} 0 ${n[0]} ${n[1]} ${_v(q['A']!)}');
      case 'switch' || 'button':
        approx('ключът се изнася като съпротивление', 'the switch is exported as a resistance');
        body.add('${name('R', p.id)} ${n[0]} ${n[1]} ${q['on']! > .5 ? '1e-3' : '1e12'}');
      case 'ammeter':
        body.add('${name('V', p.id)} ${n[0]} ${n[1]} DC 0');
      case 'voltmeter':
        body.add('${name('R', p.id)} ${n[0]} ${n[1]} 1e10');
      default:
        warn.add(Tx('${p.id} (${p.def.name.bg}) не се поддържа и е пропуснат.', '${p.id} (${p.def.name.en}) is not supported and was left out.'));
        body.add('* unsupported: ${name('X', p.id)} ${p.type} ${n.join(' ')}');
    }
  }
  return SpiceExport(['* ${title.replaceAll(RegExp('[\r\n]'), ' ')}', ...body, ...models, '.end', ''].join('\n'), warn);
}

/// Число с наставка: 4.7k, 100n, 1meg, 2u2 не се допуска.
double? spiceNumber(String s) {
  final m = RegExp(r'^([+-]?(?:\d+\.?\d*|\.\d+)(?:e[+-]?\d+)?)(meg|mil|[tgkmunpfa])?[a-zµωΩ]*$', caseSensitive: false).firstMatch(s);
  if (m == null) return null;
  const k = {'t': 1e12, 'g': 1e9, 'meg': 1e6, 'k': 1e3, 'mil': 25.4e-6, 'm': 1e-3, 'u': 1e-6, 'n': 1e-9, 'p': 1e-12, 'f': 1e-15, 'a': 1e-18};
  return double.parse(m[1]!) * (k[m[2]?.toLowerCase()] ?? 1);
}

SpiceImport fromSpice(String text) {
  if (text.length > 200000) throw SpiceError(0, const Tx('Текстът е твърде голям.', 'The text is too large.'));
  final lines = <(int, String)>[], warn = <Tx>[];
  final raw = text.replaceAll('\r', '').split('\n');
  for (var i = 0; i < raw.length; i++) {
    // Първият ред на SPICE файл винаги е заглавие.
    var l = raw[i].split(RegExp(r'[;]|\s\$'))[0].trim();
    if (l.isEmpty || l.startsWith('*') || (i == 0 && !RegExp(r'^[RCLVI]\w*\s+\S+\s+\S+\s+\S+', caseSensitive: false).hasMatch(l))) continue;
    if (l.startsWith('+')) {
      if (lines.isEmpty) throw SpiceError(i + 1, const Tx('Няма ред за продължаване.', 'There is no line to continue.'));
      l = '${lines.last.$2} ${l.substring(1)}';
      lines[lines.length - 1] = (lines.last.$1, l);
    } else {
      lines.add((i + 1, l));
    }
  }
  final models = <String, (String, Map<String, double>)>{}, cards = <(int, List<String>)>[];
  for (final (no, l) in lines) {
    final w = l.replaceAll(RegExp(r'[(),]'), ' ').replaceAll(RegExp(r'\s*=\s*'), '=').trim().split(RegExp(r'\s+')), key = w[0].toLowerCase();
    if (key == '.end') break;
    if (key == '.model') {
      if (w.length < 3) throw SpiceError(no, const Tx('Непълен ред .model.', 'Incomplete .model line.'));
      final m = <String, double>{};
      for (final kv in w.skip(3)) {
        final e = kv.split('='), v = e.length == 2 ? spiceNumber(e[1]) : null;
        if (v == null) throw SpiceError(no, Tx('Неразбран параметър „$kv“.', 'Unknown parameter “$kv”.'));
        m[e[0].toUpperCase()] = v;
      }
      models[w[1].toLowerCase()] = (w[2].toUpperCase(), m);
    } else if (key.startsWith('.')) {
      if (key == '.subckt' || key == '.include' || key == '.lib') {
        throw SpiceError(no, Tx('$key не се поддържа.', '$key is not supported.'));
      }
      warn.add(Tx('Ред $no: $key е пропуснат; анализът се избира в лабораторията.', 'Line $no: $key was skipped; the lab chooses the analysis.'));
    } else {
      cards.add((no, w));
    }
  }
  final parts = <(String, String, List<String>, Map<String, double>)>[], ids = <String>{};
  for (final (no, w) in cards) {
    Never bad(String bg, String en) => throw SpiceError(no, Tx('${w[0]}: $bg', '${w[0]}: $en'));
    double number(String s) => spiceNumber(s) ?? bad('„$s“ не е число.', '“$s” is not a number.');
    final c = w[0][0].toUpperCase();
    final count = switch (c) {
      'R' || 'C' || 'L' || 'V' || 'I' || 'D' => 2,
      'Q' || 'J' => 3,
      'M' || 'E' || 'G' => 4,
      _ => bad('елементът не се поддържа.', 'this element is not supported.'),
    };
    if (w.length < count + 2) bad('редът е непълен.', 'the line is incomplete.');
    if (!ids.add(w[0].toUpperCase())) bad('името се повтаря.', 'the name is repeated.');
    final n = [for (final s in w.sublist(1, count + 1)) s.toLowerCase() == 'gnd' ? '0' : s.toLowerCase()], rest = w.sublist(count + 1);
    void put(String type, Map<String, double> p, [List<String>? nodes]) => parts.add((w[0], type, nodes ?? n, p));
    (String, Map<String, double>) model(List<String> kinds) {
      // Биполярният транзистор може да има четвърти възел (подложка).
      final m = models[rest[0].toLowerCase()] ?? bad('липсва .model ${rest[0]}.', '.model ${rest[0]} is missing.');
      if (!kinds.contains(m.$1)) bad('моделът е от вид ${m.$1}.', 'the model has type ${m.$1}.');
      return m;
    }

    void unused(Map<String, double> m, Set<String> known) {
      final x = m.keys.where((k) => !known.contains(k)).join(', ');
      if (x.isNotEmpty) warn.add(Tx('${w[0]}: параметрите $x не се използват.', '${w[0]}: parameters $x are not used.'));
    }

    switch (c) {
      case 'R' || 'C' || 'L':
        final v = number(rest[0]);
        if (v < 0 || v == 0 && c != 'R') bad('стойността трябва да е положителна.', 'the value must be positive.');
        final ic = {for (final kv in rest.skip(1).where((e) => e.contains('='))) kv.split('=')[0].toUpperCase(): number(kv.split('=')[1])};
        unused(ic, c == 'R' ? {} : {'IC'});
        put(const {'R': 'resistor', 'C': 'capacitor', 'L': 'inductor'}[c]!, switch (c) {
          'R' => {'R': math.max(v, 1e-3)},
          'C' => {'C': v, 'U0': ic['IC'] ?? 0},
          _ => {'L': v, 'r': 0, 'I0': ic['IC'] ?? 0},
        });
      case 'V' || 'I':
        final u = rest.map((e) => e.toUpperCase()).toList();
        final s = u.indexOf('SIN'), q = u.indexOf('PULSE');
        final other = u.indexWhere((e) => const {'PWL', 'EXP', 'SFFM', 'AM'}.contains(e));
        if (other >= 0) bad('формата ${u[other]} не се поддържа.', 'the ${u[other]} shape is not supported.');
        List<double> args(int from) => [for (final e in rest.skip(from + 1).takeWhile((e) => spiceNumber(e) != null)) number(e)];
        if (s >= 0 && c == 'V') {
          final a = args(s);
          if (a.length < 3) bad('SIN иска поне три числа.', 'SIN needs at least three numbers.');
          if (a[0] != 0 || a.length > 3 && a[3] != 0 || a.length > 4 && a[4] != 0) {
            bad('SIN се поддържа без отместване, закъснение и затихване.', 'SIN is supported without offset, delay or damping.');
          }
          put('vac', {'U': a[1] / math.sqrt2, 'f': a[2], 'φ': a.length > 5 ? a[5] : 0});
        } else if (q >= 0 && c == 'V') {
          final a = args(q);
          if (a.length < 7) bad('PULSE иска седем числа.', 'PULSE needs seven numbers.');
          if (a[3] + a[4] > .02 * a[6]) warn.add(Tx('${w[0]}: наклонът на фронтовете се пренебрегва.', '${w[0]}: finite edges are ignored.'));
          put('pulse', {'Ulow': a[0], 'U': a[1], 'td': a[2], 'D': (a[5] + (a[3] + a[4]) / 2) / a[6], 'f': 1 / a[6]});
        } else if (s >= 0 || q >= 0) {
          bad('източникът на ток се поддържа само постоянен.', 'a current source is supported only as DC.');
        } else {
          final i = u.indexOf('DC'), ac = u.indexOf('AC');
          if (ac >= 0) warn.add(Tx('${w[0]}: стойността AC е пропусната.', '${w[0]}: the AC value was skipped.'));
          final v = i >= 0 ? number(rest.elementAtOrNull(i + 1) ?? '') : (ac == 0 ? 0.0 : number(rest[0]));
          c == 'V' ? put('vdc', {'U': v}) : put('idc', {'I': v}, [n[1], n[0]]);
        }
      case 'D':
        final m = model(const ['D']).$2, z = m['BV'];
        unused(m, const {'IS', 'N', 'RS', 'BV', 'IBV', 'CJO', 'CJ0', 'VJ', 'M', 'TT'});
        final p = {'Is': m['IS'] ?? 1e-14, 'n': m['N'] ?? 1, 'Rs': math.max(m['RS'] ?? 0, 1e-4)};
        final charge = m.containsKey('TT') || m.containsKey('CJO') || m.containsKey('CJ0');
        if (z != null) {
          if (charge) warn.add(Tx('${w[0]}: зарядът не се моделира заедно с пробив.', '${w[0]}: charge is not modelled together with breakdown.'));
          put('zener', {...p, 'Uz': z});
        } else if (charge) {
          put('diodeQ', {...p, 'C0': m['CJO'] ?? m['CJ0'] ?? 1e-15, 'φ': m['VJ'] ?? 1, 'm': m['M'] ?? .5, 'τt': m['TT'] ?? 0});
        } else {
          put('diode', p);
        }
      case 'Q':
        final (kind, m) = model(const ['NPN', 'PNP']);
        const full = {'VAF': 'Ua', 'IKF': 'Ikf', 'ISE': 'Ise', 'NE': 'ne', 'TF': 'τF', 'CJE': 'Cje', 'CJC': 'Cjc'};
        unused(m, {'IS', 'BF', 'BR', 'XTB', 'XTI', 'EG', ...full.keys});
        if (kind == 'NPN' && (m.keys.any(full.containsKey) || (m['BR'] ?? 1) != 1)) {
          put('npnGP', {
            'Is': m['IS'] ?? 1e-16, 'β': m['BF'] ?? 100, 'βr': m['BR'] ?? 1, 'Ua': m['VAF'] ?? 1e12, 'Ikf': m['IKF'] ?? 1e12, //
            'Ise': m['ISE'] ?? 0, 'ne': m['NE'] ?? 1.5, 'τF': m['TF'] ?? 0, 'Cje': m['CJE'] ?? 0, 'Cjc': m['CJC'] ?? 0, 'T': 300.15,
          });
        } else {
          if (m.keys.any(full.containsKey)) warn.add(Tx('${w[0]}: PNP се внася с основния модел.', '${w[0]}: the PNP uses the basic model.'));
          put(kind.toLowerCase(), {'Is': m['IS'] ?? 1e-16, 'β': m['BF'] ?? 100});
        }
      case 'M':
        final (kind, m) = model(const ['NMOS', 'PMOS']);
        if (n[3] != n[2]) bad('подложката трябва да е свързана със сорса.', 'the bulk must be tied to the source.');
        if ((m['LEVEL'] ?? 1) != 1) bad('поддържа се само LEVEL=1.', 'only LEVEL=1 is supported.');
        final g = {for (final kv in rest.skip(1).where((e) => e.contains('='))) kv.split('=')[0].toUpperCase(): number(kv.split('=')[1])};
        unused(m, const {'LEVEL', 'VTO', 'KP', 'LAMBDA'});
        put(kind.toLowerCase(), {
          'Ut': (m['VTO'] ?? 0) * (kind == 'PMOS' ? -1 : 1),
          'K': (m['KP'] ?? 2e-5) * (g['W'] ?? 1e-4) / (g['L'] ?? 1e-4),
          'λ': m['LAMBDA'] ?? 0,
        }, n.sublist(0, 3));
      case 'J':
        final m = model(const ['NJF']).$2, v = m['VTO'] ?? -2;
        unused(m, const {'VTO', 'BETA', 'LAMBDA'});
        put('njfet', {'Up': v, 'Idss': (m['BETA'] ?? 1e-4) * v * v, 'λ': m['LAMBDA'] ?? 0});
      case 'E':
        put('vcvs', {'k': number(rest[0])}, [n[2], n[3], n[0], n[1]]);
      case 'G':
        put('vccs', {'k': number(rest[0])}, [n[2], n[3], n[1], n[0]]);
    }
  }
  if (parts.isEmpty) throw SpiceError(0, const Tx('Няма нито един елемент.', 'There are no elements.'));
  if (!parts.any((p) => p.$3.contains('0'))) throw SpiceError(0, const Tx('Липсва възел 0 (маса).', 'Node 0 (ground) is missing.'));
  return SpiceImport(busLayout(parts), warn);
}
