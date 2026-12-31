import 'dart:math' show sqrt;

import 'ics.dart';
import 'mixed.dart';
import 'microcontrollers.dart';
import 'panels.dart';
import 'resonance.dart';
import 'protection.dart';
import 'transforms.dart';
import 'nonlinear.dart';
import 'multiplex.dart';
import 'field_laws.dart';
import 'transport.dart';
import 'network_methods.dart';
import 'advanced.dart';
import 'analog.dart';
import '../electronics/circuit_sim.dart' show SimMode;
import 'digital.dart';
import 'electrical.dart';
import 'electromech.dart';
import 'em.dart';
import 'entry.dart';
import 'fluids.dart';
import 'links.dart';
import 'mechanics.dart';
import 'meters.dart';
import 'nuclear.dart';
import 'optics.dart';
import 'passive.dart';
import 'power.dart';
import 'quantum.dart';
import 'relativity.dart';
import 'semi.dart';
import 'sensors.dart';
import 'supply.dart';
import 'telecom.dart';
import 'thermo.dart';
import 'v31_astro.dart';
import 'v31_fields.dart';
import 'v31_heat.dart';
import 'v31_lab.dart';
import 'v31_lab2.dart';
import 'v31_mechanics.dart';
import 'v31_mechanics2.dart';
import 'v31_circuits.dart';
import 'v31_circuits2.dart';
import 'v31_parts1.dart';
import 'v31_parts2.dart';
import 'v31_ics.dart';
import 'v31_parts3.dart';
import 'v31_digital.dart';
import 'v31_electro.dart';
import 'v31_antennas.dart';
import 'v31_coding.dart';
import 'v31_linecodes.dart';
import 'v31_modulation.dart';
import 'v31_networks.dart';
import 'v31_numeric.dart';
import 'v31_quantum.dart';
import 'v31_quantum2.dart';
import 'v31_statphys.dart';
import 'v31_waves.dart';
import 'waves.dart';

/// Единен регистър. Нова област се добавя като списък от записи тук –
/// екраните, търсачката и тестовете я откриват автоматично.
class Registry {
  static final List<Entry> all = [
    ...mechanics,
    ...em,
    ...thermo,
    ...fluids,
    ...waves,
    ...optics,
    ...quantum,
    ...nuclear,
    ...relativity,
    ...advanced,
    ...electrical,
    ...passive,
    ...semi,
    ...supply,
    ...power,
    ...electromech,
    ...machines,
    ...analog,
    ...ics,
    ...sensors,
    ...meters,
    ...gates,
    ...sequential,
    ...combinational,
    ...telecom,
    ...links,
    ...coding,
    ...networkMethods,
    ...transport,
    ...fieldLaws,
    ...multiplex,
    ...nonlinear,
    ...transforms,
    ...protection,
    ...resonances,
    ...displayLessons,
    ...controllers,
    mixed,
    ...v31Mechanics,
    ...v31Mechanics2,
    ...v31StatPhys,
    ...v31Quantum2,
    ...v31Numeric,
    ...v31Electro,
    ...v31Circuits,
    ...v31Circuits2,
    ...v31Parts1,
    ...v31Parts2,
    ...v31Parts3,
    ...v31Ics,
    ...v31Digital,
    ...v31Modulation,
    ...v31LineCodes,
    ...v31Coding,
    ...v31Networks,
    ...v31Antennas,
    ...v31Lab,
    ...v31Lab2,
    ...v31Astro,
    ...v31Quantum,
    ...v31Waves,
    ...v31Heat,
    ...v31Fields,
  ];

  static final Map<String, Entry> _ids = {for (final e in all) e.id: e};
  static Entry? byId(String id) => _ids[id];
  static List<Entry> bySection(Section s) => [
    for (final e in all)
      if (e.cat.section == s) e,
  ];

  static final Map<String, String> _index = {
    for (final e in all)
      e.id: [
        e.name.bg, e.name.en, e.tags, e.cat.name_.bg, e.cat.name_.en, _plain(e.formula ?? ''), e.desc.bg, e.desc.en, //
        for (final d in e.demos)
          if (d is SceneDemo) ...[for (final p in d.params) '${p.name.bg} ${p.name.en}', for (final o in d.outs) '${o.name.bg} ${o.name.en}'],
      ].join(' ').toLowerCase(),
  };

  static String _plain(String f) => f.replaceAll(RegExp(r'\\(frac|sqrt|vec|v|t)|[{}_\\ ]'), '');

  /// Търсене с подреждане: съвпадение в името → ключови думи → останалото.
  static List<Entry> search(String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return const [];
    final words = q.split(RegExp(r'\s+'));
    final compact = _plain(q);
    final hits = <(int, Entry)>[];
    for (final e in all) {
      final ix = _index[e.id]!;
      final formula = compact.contains('=') && _plain(e.formula ?? '').toLowerCase().contains(compact);
      if (!formula && !words.every(ix.contains)) continue;
      final n = '${e.name.bg} ${e.name.en}'.toLowerCase();
      final score = formula || n.startsWith(q) || e.name.en.toLowerCase().startsWith(q)
          ? 0
          : (words.every(n.contains) ? 1 : (words.every(e.tags.toLowerCase().contains) ? 2 : 3));
      hits.add((score, e));
    }
    if (hits.isEmpty) return _loose(words);
    hits.sort((a, b) => a.$1 != b.$1 ? a.$1 - b.$1 : a.$2.name.s.compareTo(b.$2.name.s));
    // Малко точни съвпадения: добавят се и близките по корен.
    return {for (final h in hits) h.$2, if (hits.length < 4 && words.length > 1) ..._loose(words)}.toList();
  }

  static const _stop = {
    'закон',
    'закони',
    'закона',
    'уравнение',
    'уравнения',
    'на',
    'за',
    'от',
    'по',
    'със',
    'при',
    'the',
    'law',
    'laws',
    'and',
    'equation',
  };

  /// Корен на дума: без окончанието за род, число и членуване.
  static String _stem(String w) =>
      w.length > 7 ? w.substring(0, w.length - 3) : (w.length > 4 ? w.substring(0, w.length - (w.length > 5 ? 2 : 1)) : w);

  /// Резервно търсене по корени („събирателни лещи“ → „Събирателна леща“),
  /// подредено по броя на съвпадналите думи.
  static List<Entry> _loose(List<String> words) {
    final q = [
      for (final w in words)
        for (final x in w.split(RegExp('[–-]')))
          if (x.length > 2 && !_stop.contains(x)) _stem(x),
    ];
    if (q.isEmpty) return const [];
    // Рядката дума тежи повече от често срещаната.
    final rare = [for (final w in q) 1 / (1 + sqrt(_index.values.where((ix) => ix.contains(w)).length))];
    final hits = <(double, Entry)>[];
    for (final e in all) {
      final name = '${e.name.bg} ${e.name.en} ${e.tags}'.toLowerCase(), ix = _index[e.id]!;
      var s = 0.0, n = 0, named = false;
      for (final (i, w) in q.indexed) {
        if (!ix.contains(w)) continue;
        n++;
        named |= name.contains(w);
        s += (name.contains(w) ? 1.5 : 1) * rare[i];
      }
      if (n * 2 > q.length || (n == 1 && q.length == 2 && named)) hits.add((s * n, e));
    }
    hits.sort((a, b) => a.$1 != b.$1 ? b.$1.compareTo(a.$1) : a.$2.name.s.compareTo(b.$2.name.s));
    return [for (final h in hits.take(30)) h.$2];
  }

  /// Статистика за документацията и отчета.
  static Map<String, int> stats() {
    final d = all.expand((e) => e.demos).toList();
    return {
      'entries': all.length,
      'demos': d.length,
      'scenes': d.whereType<SceneDemo>().length,
      'circuits': d.whereType<CircuitDemo>().length,
      'circuits_dc': d.whereType<CircuitDemo>().where((c) => c.mode == SimMode.dc).length,
      'logic': d.whereType<LogicDemo>().length,
      for (final s in Section.values) 'section_${s.name}': bySection(s).length,
      for (final c in Cat.values) 'cat_${c.name}': all.where((e) => e.cat == c).length,
    };
  }
}
