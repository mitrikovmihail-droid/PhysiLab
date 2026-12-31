import 'dart:math' as math;

import '../circuit_solver/devices.dart';
import '../circuit_solver/engine.dart';
import '../circuit_solver/semiconductors.dart';
import '../core/step.dart';
import '../core/tx.dart';
import '../simulation_engine/flow_timeline.dart';
import 'circuit_sim.dart';
import 'parts.dart';

/// Символ за компонент: „R12“ → „R_{12}“, „U“ → „U“.
String symOf(String id) {
  final m = RegExp(r'^([^\d]+?)(\d+)$').firstMatch(id);
  if (m == null) return id.length > 1 ? '\\v{$id}' : id;
  final b = m[1]!;
  return b.length > 1 ? '\\v{${b}_${m[2]}}' : '${b}_${m[2]!.length > 1 ? '{${m[2]}}' : m[2]}';
}

String keyOf(String id) {
  final m = RegExp(r'^([^\d]+?)(\d+)$').firstMatch(id);
  return m == null ? id : '${m[1]}_${m[2]}';
}

String uSym(String id) => 'U_{$id}';
String iSym(String id) => 'I_{$id}';

/// Стойности на всички величини от решението, ключови по символ.
Map<String, double> circuitEnv(CircuitSim sim, Snapshot s) {
  final env = <String, double>{};
  for (var k = 0; k < sim.sch.parts.length; k++) {
    final p = sim.sch.parts[k];
    if (p.type == 'gnd') continue;
    final st = sim.state(k, s);
    env['U_${p.id}'] = p.type == 'rheostat' && p.p['k'] == 0 ? 0 : st.u.abs();
    env['I_${p.id}'] = st.cur.abs();
    env['P_${p.id}'] = st.power.abs();
    final main = switch (p.type) {
      'resistor' => p.p['R'],
      'rheostat' => p.p['R']! * p.p['k']!,
      'ntc' => ntcResistance(p.p),
      'ptc' => ptcResistance(p.p),
      'ldr' => ldrResistance(p.p),
      'capacitor' || 'elcap' => p.p['C'],
      'inductor' => p.p['L'],
      'vdc' || 'battery' || 'vac' || 'pulse' => p.p['U'],
      'idc' => p.p['I'],
      _ => null,
    };
    if (main != null) env[keyOf(p.id)] = main;
  }
  return env;
}

/// Елемент от редукцията: реален резистор или еквивалент на група.
class _Eq {
  _Eq(this.key, this.sym, this.r, this.a, this.b, [this.kids = const [], this.series = false, this.id]);
  final String key, sym;
  final double r;
  final int a, b;
  final List<_Eq> kids;
  final bool series;
  final String? id;

  Set<String> get parts => id != null ? {id!} : {for (final k in kids) ...k.parts};
}

/// Автоматично изгражда пълното обяснение на постояннотокова схема.
class DcExplainer {
  DcExplainer(this.sim, this.snap, this.flow) : env = circuitEnv(sim, snap);
  final CircuitSim sim;
  final Snapshot snap;
  final FlowTimeline flow;
  final Map<String, double> env;

  /// Уредите и контактите на ключовете имат малко собствено съпротивление – затова допускът е по-голям.
  late final double _tol = sim.sch.parts.any((p) => const {'voltmeter', 'ammeter', 'switch', 'button'}.contains(p.type)) ? 2e-3 : 1e-4;

  static const _resistive = {'resistor', 'rheostat', 'ntc', 'ptc', 'ldr'};
  static const _wireLike = {'ammeter', 'switch', 'button', 'voltmeter', 'gnd'};

  /// Резултат: стъпки преди движението, по време на него и след него.
  ({List<CalcStep> before, List<(int, CalcStep)> during, List<CalcStep> after}) build() {
    final before = <CalcStep>[];
    final during = <(int, CalcStep)>[];
    final after = <CalcStep>[];
    if (flow.legs.isEmpty) {
      before.add(
        CalcStep(
          const Tx('Веригата е отворена', 'The circuit is open'),
          formula: 'I = 0',
          lawOnly: true,
          note: const Tx(
            'Няма затворен път, по който да тече ток. Напрежението на източника се появява върху прекъснатото място.',
            'There is no closed path for current. The source voltage appears across the break.',
          ),
        ),
      );
      return (before: before, during: during, after: after);
    }
    final red = _reduce();
    if (red != null) {
      before.addAll(red.steps);
      during.addAll(_expand(red.root));
    } else {
      before.add(_nodeStep());
    }
    during.addAll(_deviceSteps(skipResistors: red != null));
    during.sort((a, b) => (flow.arrivals[a.$1] ?? 1e9).compareTo(flow.arrivals[b.$1] ?? 1e9));
    after.addAll(_kcl());
    final kvl = _kvl();
    if (kvl != null) after.add(kvl);
    after.add(_power());
    return (before: before, during: during, after: after);
  }

  // ── Еквивалентно съпротивление ──

  ({_Eq root, List<CalcStep> steps})? _reduce() {
    // Приложимо само за един източник и чисто съпротивителна мрежа.
    final src = <int>[];
    var net = <_Eq>[];
    final merge = <int, int>{};
    int nd(int n) {
      while (merge.containsKey(n)) {
        n = merge[n]!;
      }
      return n;
    }

    int node(int part, int pin) => sim.devs[part].n[pin] + 1;
    for (var k = 0; k < sim.sch.parts.length; k++) {
      final p = sim.sch.parts[k];
      if (p.type == 'vdc' || p.type == 'battery') {
        src.add(k);
      } else if (p.type == 'ammeter' || ((p.type == 'switch' || p.type == 'button') && p.p['on']! > 0.5)) {
        final a = nd(node(k, 0)), b = nd(node(k, 1));
        if (a != b) merge[a] = b;
      } else if (!_resistive.contains(p.type) && !_wireLike.contains(p.type)) {
        return null;
      }
    }
    if (src.length != 1) return null;
    for (var k = 0; k < sim.sch.parts.length; k++) {
      final p = sim.sch.parts[k];
      if (!_resistive.contains(p.type)) continue;
      if (env['I_${p.id}']! <= math.max(1e-8, flow.maxCurrent * 1e-5)) continue;
      net.add(_Eq(keyOf(p.id), symOf(p.id), env[keyOf(p.id)]!, nd(node(k, 0)), nd(node(k, 1)), const [], false, p.id));
    }
    final s = sim.sch.parts[src.first];
    final top = nd(node(src.first, 0)), bot = nd(node(src.first, 1));
    final steps = <CalcStep>[];
    var np = 0, ns = 0;

    void add(_Eq q, String formula) {
      env[q.key] = q.r;
      steps.add(
        CalcStep(
          q.series ? Tx('Последователно: ${_ids(q.kids)}', 'Series: ${_ids(q.kids)}') : Tx('Паралелно: ${_ids(q.kids)}', 'Parallel: ${_ids(q.kids)}'),
          formula: '${q.sym} = $formula',
          vars: env,
          unit: 'Ω',
          focus: q.parts,
          note: q.series
              ? const Tx(
                  'През последователно свързаните елементи тече един и същ ток, затова съпротивленията се събират.',
                  'The same current flows through series elements, so their resistances add.',
                )
              : const Tx(
                  'Паралелните клонове имат общо напрежение; събират се проводимостите 1/R.',
                  'Parallel branches share the same voltage; the conductances 1/R add.',
                ),
        ),
      );
    }

    while (net.length > 1) {
      var changed = false;
      // Последователни вериги: максимална поредица през възли от степен 2.
      for (final n in {
        for (final e in net) ...[e.a, e.b],
      }) {
        if (n == top || n == bot) continue;
        final at = net.where((e) => e.a == n || e.b == n).toList();
        if (at.length != 2 || at[0].a == at[0].b) continue;
        final chain = List.of(at);
        var l = at[0].a == n ? at[0].b : at[0].a, r = at[1].a == n ? at[1].b : at[1].a;
        void grow(bool front) {
          while (true) {
            final v = front ? l : r;
            if (v == top || v == bot || l == r) return;
            final m = net.where((e) => (e.a == v || e.b == v) && !chain.contains(e)).toList();
            if (m.length != 1 || net.where((e) => e.a == v || e.b == v).length != 2) return;
            final o = m[0].a == v ? m[0].b : m[0].a;
            if (front) {
              chain.insert(0, m[0]);
              l = o;
            } else {
              chain.add(m[0]);
              r = o;
            }
          }
        }

        grow(true);
        grow(false);
        final key = 'R_s${++ns}', sym = 'R_{s$ns}';
        final q = _Eq(key, sym, chain.fold(0.0, (s, e) => s + e.r), l, r, chain, true);
        add(q, chain.map((e) => e.sym).join(' + '));
        net = [
          for (final e in net)
            if (!chain.contains(e)) e,
          q,
        ];
        changed = true;
        break;
      }
      if (changed) continue;
      // Паралелни групи.
      final byPair = <String, List<_Eq>>{};
      for (final e in net) {
        byPair.putIfAbsent('${math.min(e.a, e.b)}-${math.max(e.a, e.b)}', () => []).add(e);
      }
      for (final g in byPair.values) {
        if (g.length < 2) continue;
        final rEq = 1 / g.fold(0.0, (s, e) => s + 1 / e.r);
        final key = 'R_p${++np}', sym = 'R_{p$np}';
        final q = _Eq(key, sym, rEq, g.first.a, g.first.b, g);
        add(
          q,
          g.length == 2
              ? '\\frac{${g[0].sym} ${g[1].sym}}{${g[0].sym} + ${g[1].sym}}'
              : '\\frac{1}{${g.map((e) => '\\frac{1}{${e.sym}}').join(' + ')}}',
        );
        net = [
          for (final e in net)
            if (!g.contains(e)) e,
          q,
        ];
        changed = true;
        break;
      }
      if (!changed) return null; // напр. мост – нужен е възлов анализ
    }
    if (net.isEmpty || {net[0].a, net[0].b}.difference({top, bot}).isNotEmpty) return null;
    final root = net.single;
    final u = symOf(s.id), ri = s.p['r'];
    env['I'] = env['I_${s.id}']!;
    if (ri != null) env['r'] = ri;
    steps.add(
      CalcStep(
        const Tx('Общ ток от закона на Ом', 'Total current from Ohm’s law'),
        formula: ri == null ? 'I = \\frac{$u}{${root.sym}}' : 'I = \\frac{$u}{${root.sym} + r}',
        vars: env,
        unit: 'A',
        focus: {s.id},
        tol: _tol,
        note: ri == null
            ? Tx(
                'Цялата верига е еквивалентна на едно съпротивление ${_plain(root)}.',
                'The whole circuit is equivalent to a single resistance ${_plain(root)}.',
              )
            : const Tx(
                'Вътрешното съпротивление r на батерията е последователно с външната верига.',
                'The battery’s internal resistance r is in series with the external circuit.',
              ),
      ),
    );
    return (root: root, steps: steps);
  }

  static String _plain(_Eq e) => e.key.replaceAll('_', '');
  static String _ids(List<_Eq> l) => l.map(_plain).join(', ');

  /// Обратен ход: от общия ток към токовете и напреженията в клоновете.
  List<(int, CalcStep)> _expand(_Eq root) {
    final out = <(int, CalcStep)>[];
    void walk(_Eq e, String cur, String curKey, String? volt) {
      // cur – израз за тока през e; volt – израз за напрежението, ако е известно.
      if (e.id != null) {
        final k = sim.indexOf(e.id!);
        final i = iSym(e.id!), u = uSym(e.id!);
        if (volt != null) {
          out.add((
            k,
            CalcStep(
              Tx('Ток през ${e.id}', 'Current through ${e.id}'),
              formula: '$i = \\frac{$volt}{${e.sym}}',
              vars: env,
              unit: 'A',
              focus: {e.id!},
              tol: _tol,
            ),
          ));
        } else {
          out.add((
            k,
            CalcStep(
              Tx('Напрежение върху ${e.id}', 'Voltage across ${e.id}'),
              formula: '$u = $cur ${e.sym}',
              vars: env,
              unit: 'V',
              focus: {e.id!},
              tol: _tol,
              note: Tx('Токът през ${e.id} е $curKey.', 'The current through ${e.id} is $curKey.'),
            ),
          ));
        }
        return;
      }
      final first = e.kids.expand((c) => c.parts).map(sim.indexOf).reduce((a, b) => (flow.arrivals[a] ?? 1e9) <= (flow.arrivals[b] ?? 1e9) ? a : b);
      if (e.series) {
        var c = cur, ck = curKey;
        if (volt != null) {
          // Токът на последователния клон при известно напрежение.
          final n = _plain(e).substring(1);
          c = 'I_{$n}';
          ck = 'I$n';
          env['I_$n'] = env['I_${e.parts.first}']!;
          env['I_$n'] = _currentOf(e);
          out.add((
            first,
            CalcStep(
              Tx('Ток в клона с ${_ids(e.kids)}', 'Current in the branch with ${_ids(e.kids)}'),
              formula: '$c = \\frac{$volt}{${e.sym}}',
              vars: env,
              unit: 'A',
              focus: e.parts,
              tol: _tol,
            ),
          ));
        }
        for (final kid in e.kids) {
          walk(kid, c, ck, null);
        }
      } else {
        var v = volt;
        if (v == null) {
          final n = _plain(e).substring(1);
          v = 'U_{$n}';
          env['U_$n'] = _currentOf(e) * e.r;
          out.add((
            first,
            CalcStep(
              Tx('Напрежение върху паралелната група', 'Voltage across the parallel group'),
              formula: '$v = $cur ${e.sym}',
              vars: env,
              unit: 'V',
              focus: e.parts,
              tol: _tol,
              note: const Tx('Общо за всички клонове на групата.', 'Common to all branches of the group.'),
            ),
          ));
        }
        for (final kid in e.kids) {
          walk(kid, '', '', v);
        }
      }
    }

    final src = sim.sch.parts.firstWhere((p) => p.def.source);
    walk(root, 'I', 'I', !root.series && !src.p.containsKey('r') ? symOf(src.id) : null);
    return out;
  }

  double _currentOf(_Eq e) =>
      e.id != null ? env['I_${e.id}']! : (e.series ? _currentOf(e.kids.first) : e.kids.fold(0.0, (s, k) => s + _currentOf(k)));

  // ── Общ случай ──

  CalcStep _nodeStep() {
    final v = <String, double>{};
    final parts = <String>[];
    for (var n = 1; n < sim.topo.nodeCount; n++) {
      v['φ_$n'] = snap.v[n];
      parts.add('φ_{$n}');
    }
    return CalcStep(
      const Tx('Метод на възловите потенциали', 'Nodal analysis'),
      formula: '∑_k I_k = 0',
      lawOnly: true,
      vars: v,
      note: const Tx(
        'Схемата не се свежда само до последователни и паралелни съпротивления. За всеки възел се записва първият закон на Кирхоф, а нелинейните елементи се решават итеративно (Нютон–Рафсън).',
        'The circuit does not reduce to series and parallel resistances alone. Kirchhoff’s current law is written for every node; nonlinear elements are solved iteratively (Newton–Raphson).',
      ),
    );
  }

  List<(int, CalcStep)> _deviceSteps({required bool skipResistors}) {
    final out = <(int, CalcStep)>[];
    for (var k = 0; k < sim.sch.parts.length; k++) {
      final p = sim.sch.parts[k];
      if (_wireLike.contains(p.type) || p.def.source && p.type != 'opamp' && p.type != 'photodiode') continue;
      if (skipResistors && _resistive.contains(p.type)) continue;
      out.addAll(deviceSteps(sim.state(k, snap), env).map((s) => (k, s)));
    }
    return out;
  }

  // ── Проверки ──

  List<CalcStep> _kcl() {
    final out = <CalcStep>[];
    final at = <int, List<(String, double)>>{};
    for (var k = 0; k < sim.sch.parts.length; k++) {
      final p = sim.sch.parts[k];
      if (p.type == 'gnd' || p.type == 'voltmeter') continue;
      for (var j = 0; j < p.def.pins.length; j++) {
        final i = snap.pins[k][j];
        if (i.abs() <= math.max(1e-8, flow.maxCurrent * 1e-5)) continue;
        at.putIfAbsent(sim.devs[k].n[j], () => []).add((p.def.pins.length == 2 ? p.id : '${p.id}.${p.def.pins[j].name}', i));
      }
    }
    // Операционният усилвател затваря тока си през захранването (не е начертано),
    // затова балансът в масата не се показва.
    final hidden = sim.sch.parts.any((p) => p.type == 'opamp' || p.type == 'comparator');
    for (final MapEntry(:key, value: l) in at.entries) {
      if (l.length < 3 || out.length >= 3 || hidden && key < 0) continue;
      // Токовете, влизащи в елементите, излизат от възела.
      final ins = l.where((e) => e.$2 < 0).toList(), outs = l.where((e) => e.$2 > 0).toList();
      if (ins.isEmpty || outs.isEmpty) continue;
      final one = ins.length == 1 ? ins : outs, many = ins.length == 1 ? outs : ins;
      if (one.length != 1) continue;
      final v = {for (final e in l) 'I_${e.$1}': e.$2.abs()};
      out.add(
        CalcStep(
          const Tx('Проверка: първи закон на Кирхоф', 'Check: Kirchhoff’s current law'),
          formula: 'I_{${one.single.$1}} = ${many.map((e) => 'I_{${e.$1}}').join(' + ')}',
          vars: v,
          unit: 'A',
          tol: _tol,
          focus: {for (final e in l) e.$1.split('.').first},
          note: const Tx(
            'Сумата на влизащите във възела токове е равна на сумата на излизащите.',
            'The sum of currents entering the node equals the sum leaving it.',
          ),
        ),
      );
    }
    return out;
  }

  CalcStep? _kvl() {
    final src = _mainSource();
    if (src == null || flow.legs.isEmpty) return null;
    // Път на маркера от − назад до +.
    FlowLeg? leg;
    for (final l in flow.legs) {
      if (leg == null || l.t1 > leg.t1) leg = l;
    }
    final path = <int>[];
    for (var l = leg; l != null; l = l.prev) {
      final k = l.edge.part;
      if (k >= 0 && (path.isEmpty || path.first != k)) path.insert(0, k);
    }
    final a = sim.state(sim.indexOf(src), snap);
    final u = a.v[0] - a.v[1];
    final terms = <String>[];
    final v = <String, double>{'U': u.abs()};
    var sum = 0.0;
    for (final k in path) {
      final s = sim.state(k, snap);
      if (s.type.pins.length != 2) return null;
      if (s.type.id == 'switch' || s.type.id == 'ammeter') continue;
      final drop = s.cur >= 0 ? s.u : -s.u;
      terms.add('${drop < 0 ? '-' : (terms.isEmpty ? '' : '+')} ${uSym(s.id)}');
      v['U_${s.id}'] = drop.abs();
      sum += drop;
    }
    if (terms.length < 2 || (sum - u.abs()).abs() > 1e-3 * u.abs()) return null;
    return CalcStep(
      const Tx('Проверка: втори закон на Кирхоф', 'Check: Kirchhoff’s voltage law'),
      formula: 'U = ${terms.join(' ')}',
      vars: v,
      unit: 'V',
      tol: 2e-3,
      focus: {for (final k in path) sim.sch.parts[k].id},
      note: const Tx(
        'Падовете на напрежение по затворения контур се уравновесяват с напрежението на източника.',
        'Voltage drops around the closed loop balance the source voltage.',
      ),
    );
  }

  String? _mainSource() {
    String? id;
    var best = 0.0;
    for (var k = 0; k < sim.sch.parts.length; k++) {
      final p = sim.sch.parts[k];
      if (!p.def.source || p.def.pins.length != 2) continue;
      final w = -sim.state(k, snap).power;
      if (w > best) {
        best = w;
        id = p.id;
      }
    }
    return id;
  }

  CalcStep _power() {
    var given = 0.0, taken = 0.0;
    for (var k = 0; k < sim.sch.parts.length; k++) {
      final w = sim.state(k, snap).power;
      w < 0 ? given -= w : taken += w;
    }
    final hidden = sim.sch.parts.any((p) => p.type == 'opamp' || p.type == 'comparator');
    if (hidden) {
      return CalcStep(
        const Tx('Мощност в товарите', 'Power in the loads'),
        formula: 'P = ∑_k U_k I_k',
        lawOnly: true,
        note: const Tx(
          'Операционният усилвател черпи енергия от собственото си захранване, което не е начертано.',
          'The operational amplifier draws energy from its own supply, which is not drawn.',
        ),
      );
    }
    final umax = snap.v.fold(0.0, (double m, x) => math.max(m, x.abs()));
    if (given < 1e-8 * umax * umax) {
      return const CalcStep(
        Tx('Практически няма консумация', 'Practically no consumption'),
        formula: 'P ≈ 0',
        lawOnly: true,
        note: Tx('През схемата тече само нищожен ток на утечка.', 'Only a negligible leakage current flows through the circuit.'),
      );
    }
    final src = _mainSource();
    if (src != null && sim.sch.parts.where((p) => p.def.source).length == 1) {
      return CalcStep(
        const Tx('Мощност и баланс на енергията', 'Power and energy balance'),
        formula: 'P = ${uSym(src)} ${iSym(src)}',
        vars: {...env, 'P': given},
        unit: 'W',
        tol: _tol,
        focus: {src},
        note: const Tx(
          'Отдадената от източника мощност е равна на сумата от мощностите на всички консуматори.',
          'The power delivered by the source equals the total power taken by all loads.',
        ),
      );
    }
    return CalcStep(
      const Tx('Баланс на мощностите', 'Power balance'),
      formula: '\\v{P_src} = \\v{P_load}',
      vars: {'P_src': given, 'P_load': taken},
      unit: 'W',
      tol: 1e-3,
    );
  }
}

/// Обяснение на поведението на отделен компонент по неговия модел.
List<CalcStep> deviceSteps(PartState s, Map<String, double> env) {
  final id = s.id, i = iSym(id), u = uSym(id);
  final f = {id};
  const vt = thermalVoltage;
  switch (s.type.id) {
    case 'resistor' || 'rheostat' || 'ntc' || 'ptc' || 'ldr':
      if (env[keyOf(id)]! < 1e-6) {
        return [
          CalcStep(
            Tx('$id: съпротивлението е нула', '$id: the resistance is zero'),
            formula: '$u = 0',
            lawOnly: true,
            focus: f,
            note: const Tx(
              'Плъзгачът е в крайно положение и елементът се държи като проводник.',
              'The slider is at its end and the element acts as a wire.',
            ),
          ),
        ];
      }
      return [
        CalcStep(Tx('$id: закон на Ом', '$id: Ohm’s law'), formula: '$i = \\frac{$u}{${symOf(id)}}', vars: env, unit: 'A', focus: f, tol: 1e-5),
      ];
    case 'diode' || 'schottky' || 'led' || 'zener' || 'tvs':
      final inom = s.p['Inom'];
      if (s.u < 0 && s.p['Uz'] != null && s.cur < -1e-6) {
        return [
          CalcStep(
            Tx('$id: работа в област на пробив', '$id: breakdown region'),
            formula: '$u ≈ U_Z',
            lawOnly: true,
            vars: {...env, 'U_Z': s.p['Uz']!},
            focus: f,
            note: Tx(
              'Диодът е включен обратно и поддържа почти постоянно напрежение около U_Z.',
              'The diode is reverse-biased and holds an almost constant voltage near U_Z.',
            ),
          ),
        ];
      }
      if (s.cur < 1e-9) {
        return [
          CalcStep(
            Tx('$id: диодът е запушен', '$id: the diode is blocking'),
            formula: '$i ≈ 0',
            lawOnly: true,
            focus: f,
            note: s.u <= 0
                ? const Tx('Обратна поляризация: протича само нищожен ток на насищане.', 'Reverse bias: only a negligible saturation current flows.')
                : const Tx('Правото напрежение е недостатъчно за забележим ток.', 'The forward voltage is too small for a noticeable current.'),
          ),
        ];
      }
      final uj = s.u - s.cur * s.p['Rs']!;
      final v = {...env, 'U_j': uj, 'n': s.p['n']!, 'U_T': vt, 'I_S': s.p['Is']!, 'R_s': s.p['Rs']!};
      if (inom != null) {
        v['Φ_${s.id}'] = s.cur / inom;
        v['I_nom'] = inom;
      }
      return [
        CalcStep(
          Tx('$id: уравнение на Шокли', '$id: Shockley equation'),
          formula: '$i = I_S (\\e{\\frac{U_j}{n U_T}} - 1)',
          vars: v,
          unit: 'A',
          focus: f,
          tol: 1e-3,
          note: Tx(
            'U_j = ${_n(uj)} V е напрежението върху самия p–n преход, без пада върху R_s.',
            'U_j = ${_n(uj)} V is the voltage across the p–n junction itself, excluding the drop on R_s.',
          ),
        ),
        if (inom != null)
          CalcStep(
            Tx('$id: яркост', '$id: brightness'),
            formula: 'Φ_{$id} = \\frac{$i}{I_{nom}}',
            vars: v,
            focus: f,
            note: const Tx(
              'В работната област светлинният поток е приблизително пропорционален на тока.',
              'In the operating range luminous flux is approximately proportional to current.',
            ),
          ),
      ];
    case 'npn' || 'pnp':
      final mode = bjtMode(s);
      final v = {'I_C': s.i[0].abs(), 'I_B': s.i[1].abs(), 'I_E': s.i[2].abs(), 'β': s.p['β']!};
      return [
        if (mode.en == 'active')
          CalcStep(
            Tx('$id: активен режим', '$id: active mode'),
            formula: 'I_C = β I_B',
            vars: v,
            unit: 'A',
            focus: f,
            tol: 2e-3,
            note: const Tx(
              'Малък базов ток управлява β пъти по-голям колекторен ток.',
              'A small base current controls a collector current β times larger.',
            ),
          )
        else if (mode.en == 'saturation')
          CalcStep(
            Tx('$id: насищане', '$id: saturation'),
            formula: 'I_C < β I_B',
            lawOnly: true,
            vars: v,
            focus: f,
            note: Tx(
              'Транзисторът работи като затворен ключ: U_CE = ${_n((s.v[0] - s.v[2]).abs())} V.',
              'The transistor acts as a closed switch: U_CE = ${_n((s.v[0] - s.v[2]).abs())} V.',
            ),
          )
        else
          CalcStep(
            Tx('$id: запушен', '$id: cut-off'),
            formula: 'I_C ≈ 0',
            lawOnly: true,
            focus: f,
            note: const Tx('Няма достатъчен базов ток – ключът е отворен.', 'There is not enough base current – the switch is open.'),
          ),
        if (mode.en != 'cut-off')
          CalcStep(Tx('$id: ток на емитера', '$id: emitter current'), formula: 'I_E = I_C + I_B', vars: v, unit: 'A', focus: f),
      ];
    case 'nmos' || 'pmos' || 'njfet':
      final j = s.type.id == 'njfet', pol = s.type.id == 'pmos' ? -1 : 1;
      final back = pol * (s.v[0] - s.v[2]) < 0, vds = (s.v[0] - s.v[2]).abs(), vgs = pol * (s.v[1] - s.v[back ? 0 : 2]);
      final v = {
        'I_D': s.i[0].abs(), 'U_GS': vgs, 'U_DS': vds, 'U_t': FetModel.vtOf(s.p, j), 'K': FetModel.kOf(s.p, j), 'λ': s.p['λ'] ?? 0, //
      };
      final mode = fetMode(s);
      if (mode.en == 'cut-off') {
        return [CalcStep(Tx('$id: запушен', '$id: cut-off'), formula: 'U_{GS} < U_t ⇒ I_D ≈ 0', lawOnly: true, focus: f)];
      }
      return [
        CalcStep(
          Tx('$id: ${mode.bg}', '$id: ${mode.en}'),
          formula: mode.en.startsWith('triode')
              ? 'I_D = K((U_{GS} - U_t)U_{DS} - \\frac{U_{DS}^2}{2})(1 + λ U_{DS})'
              : 'I_D = \\frac{K}{2}(U_{GS} - U_t)^2(1 + λ U_{DS})',
          vars: v,
          unit: 'A',
          focus: f,
          tol: 1e-3,
          note: back
              ? const Tx(
                  'Токът тече обратно през канала; сорсът и дрейнът са с разменени роли във формулата.',
                  'Current flows backwards through the channel; source and drain swap roles in the formula.',
                )
              : const Tx(
                  'Токът се управлява от напрежението на гейта; през гейта не тече постоянен ток.',
                  'The current is controlled by the gate voltage; no DC flows into the gate.',
                ),
        ),
      ];
    case 'lamp':
      final v = {...env, 'T': s.s[0], 'R_T': LampModel.resistance(s.p, s.s[0]), 'R_n': s.p['Un']! * s.p['Un']! / s.p['Pn']!};
      return [
        CalcStep(
          Tx('$id: съпротивление на нагрятата жичка', '$id: hot filament resistance'),
          formula: 'R_T = R_n (\\frac{T}{2700})^{1.2}',
          vars: v,
          unit: 'Ω',
          focus: f,
          tol: 1e-4,
          note: Tx(
            'Жичката е с температура ${_n(s.s[0])} K; студената жичка има много по-малко съпротивление.',
            'The filament is at ${_n(s.s[0])} K; a cold filament has a far lower resistance.',
          ),
        ),
        CalcStep(Tx('$id: мощност', '$id: power'), formula: 'P_{$id} = $u $i', vars: env, unit: 'W', focus: f, tol: 1e-4),
      ];
    case 'motor':
      final v = {...env, 'ω': s.x[1], 'k': s.p['kφ']!, 'R_a': s.p['Ra']!};
      return [
        CalcStep(
          Tx('$id: уравнение на котвата', '$id: armature equation'),
          formula: '$u = $i R_a + k ω',
          vars: v,
          unit: 'V',
          focus: f,
          tol: 1e-4,
          note: Tx('Обратното ЕДН kω расте с оборотите и ограничава тока.', 'The back EMF kω grows with speed and limits the current.'),
        ),
      ];
    case 'vcvs' || 'vccs':
      final e = s.type.id == 'vcvs';
      return [
        CalcStep(
          Tx('$id: зависим източник', '$id: dependent source'),
          formula: e ? 'U_o = k U_c' : 'I_o = g U_c',
          vars: {'U_c': s.v[0] - s.v[1], if (e) 'k': s.p['k']! else 'g': s.p['k']!},
          unit: e ? 'V' : 'A',
          focus: f,
          note: const Tx('Идеален източник: входът не консумира ток.', 'Ideal source: the input draws no current.'),
        ),
      ];
    case 'opamp':
      return [
        CalcStep(
          Tx('$id: изходно напрежение', '$id: output voltage'),
          formula: s.s[0] == 0 ? 'U_{out} = A(U_+ - U_-)' : '|U_{out}| = U_s - 1.5',
          lawOnly: true,
          focus: f,
          note: s.s[0] == 0
              ? Tx(
                  'Отрицателната обратна връзка изравнява входовете: разликата е ${_n((s.v[0] - s.v[1]) * 1e6)} µV, а U_out = ${_n(s.v[2])} V.',
                  'Negative feedback equalises the inputs: they differ by ${_n((s.v[0] - s.v[1]) * 1e6)} µV and U_out = ${_n(s.v[2])} V.',
                )
              : Tx('Изходът е ограничен от захранването при ${_n(s.v[2])} V.', 'The output is limited by the supply at ${_n(s.v[2])} V.'),
        ),
      ];
    case 'photodiode':
      final v = {...env, 'I_ph': s.p['Ee']! * s.p['S']! * s.p['A']!, 'S': s.p['S']!, 'E_e': s.p['Ee']!, 'A': s.p['A']!};
      return [
        CalcStep(
          Tx('$id: фототок', '$id: photocurrent'),
          formula: 'I_{ph} = S E_e A',
          vars: v,
          unit: 'A',
          focus: f,
          note: const Tx(
            'Всеки погълнат фотон с достатъчна енергия може да създаде двойка електрон–дупка.',
            'Each absorbed photon of sufficient energy can create one electron–hole pair.',
          ),
        ),
      ];
    case 'regulator':
      final ok = s.s.isEmpty || s.s[0] == 0;
      final v = {'P_DA': (s.v[0] - s.v[2]) * s.i[2].abs(), 'U_in': s.v[0] - s.v[1], 'U_out': s.v[2] - s.v[1], 'I_out': s.i[2].abs()};
      return [
        CalcStep(
          Tx(ok ? '$id: стабилизация' : '$id: недостатъчно входно напрежение', ok ? '$id: in regulation' : '$id: dropout'),
          formula: 'P_{DA} = (U_{in} - U_{out}) I_{out}',
          vars: v,
          unit: 'W',
          focus: f,
          note: const Tx(
            'Излишното напрежение се превръща в топлина в регулиращия транзистор.',
            'The excess voltage is turned into heat in the pass transistor.',
          ),
        ),
      ];
    case 'capacitor' || 'elcap':
      final v = {...env, 'q_$id': s.p['C']! * s.u.abs()};
      return [
        CalcStep(
          Tx('$id: установен постояннотоков режим', '$id: DC steady state'),
          formula: 'q_{$id} = ${symOf(id)} $u',
          vars: v,
          unit: 'C',
          focus: f,
          note: const Tx('Зареденият кондензатор не пропуска постоянен ток.', 'A charged capacitor passes no direct current.'),
        ),
      ];
    default:
      if (s.type.pins.length != 2) return const [];
      return [CalcStep(Tx('$id: мощност', '$id: power'), formula: 'P_{$id} = $u $i', vars: env, unit: 'W', focus: f, tol: 1e-3)];
  }
}

String _n(double v) {
  final s = v.toStringAsPrecision(3);
  return Lang.bg ? s.replaceAll('.', ',') : s;
}
