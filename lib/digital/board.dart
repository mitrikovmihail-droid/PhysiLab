import 'packages.dart';
import 'display.dart';
import '../catalog/panels.dart';
import '../catalog/entry.dart';
import '../catalog/registry.dart';
import 'logic.dart';

/// The library is a set of factories, never a set of shared flip-flop states.
/// A saved circuit identifies the catalogue entry and demo, not its translation.
class Module {
  Module(this.title, this.create);
  final Tx title;
  final LogicCircuit Function() create;
  static final all = <String, Module>{
    // Корпусите се добавят по-долу направо, без да се повтарят от справочника.
    for (final e in Registry.all.where((e) => e.cat != Cat.ics))
      for (final (i, d) in e.demos.indexed)
        if (d is LogicDemo) '${e.id}/$i': Module(Tx('${e.name.bg} · ${d.title.bg}', '${e.name.en} · ${d.title.en}'), d.build),
    for (final p in packages)
      'ic.${p.id}': Module(
        Tx('${p.id} · ${p.function}${p.pins == 0 ? ' · учебен' : ''}', '${p.id} · ${p.function}${p.pins == 0 ? ' · teaching' : ''}'),
        p.build,
      ),
    'bus2': Module(const Tx('Тристабилна шина · два драйвера', 'Tri-state bus · two drivers'), sharedBus),
    // Блокове за режима с четири нива; в двоичния режим не се допускат.
    'tri': Module(const Tx('Буфер с три състояния', 'Tri-state buffer'), () => _four(['A', 'EN'])),
    'line2': Module(const Tx('Обща линия · 2 изхода', 'Shared line · 2 outputs'), () => _four(['A', 'B'])),
    'line4': Module(const Tx('Обща линия · 4 изхода', 'Shared line · 4 outputs'), () => _four(['A', 'B', 'C', 'D'])),
    for (final panel in Panel.values) 'display.${panel.name}': Module(panelNames[panel]!, panel.circuit),
    for (final kind in [GateKind.and, GateKind.or, GateKind.nand, GateKind.nor, GateKind.xor])
      '${kind.name}4': Module(Tx('${kind.name.toUpperCase()} × 4', '${kind.name.toUpperCase()} × 4'), () {
        const ins = ['A', 'B', 'C', 'D'];
        return LogicCircuit(
          ins,
          [
            LGate('1', kind, ins, ['Y'], 1, 0),
          ],
          ['Y'],
        );
      }),
    'rom4': Module(const Tx('ROM 4×2 · 00 10 11 01', 'ROM 4×2 · 00 10 11 01'), () {
      const ins = ['A1', 'A0'], outs = ['Q1', 'Q0'];
      return LogicCircuit(ins, [
        LGate(
          '1',
          GateKind.block,
          ins,
          outs,
          1,
          0,
          fn: (v, s) {
            final word = [0, 2, 3, 1][(v.first ? 2 : 0) + (v.last ? 1 : 0)];
            return [word & 2 != 0, word & 1 != 0];
          },
        ),
      ], outs);
    }),
  };
}

LogicCircuit _four(List<String> ins) => LogicCircuit(
  ins,
  [
    LGate('1', GateKind.or, ins, ['Y'], 1, 0),
  ],
  ['Y'],
);

class Block {
  Block(this.id, this.type, Map<String, String> links) : links = Map.unmodifiable(links);
  final int id;
  final String type;
  final Map<String, String> links;
  Module get module => Module.all[type]!;
  late final LogicCircuit model = module.create();
  String out(String pin) => 'B$id.$pin';
  List<String> get outputs => model.outputs.map(out).toList();
  Block wired(String pin, String net) => Block(id, type, {...links, pin: net});
  Map<String, Object> json() => {'id': id, 'type': type, 'links': links};
}

class Board {
  Board([List<Block> blocks = const [], Map<int, (int, int)> at = const {}])
    : blocks = List.unmodifiable(blocks),
      at = Map.unmodifiable({
        for (final e in at.entries)
          if (blocks.any((b) => b.id == e.key)) e.key: e.value,
      }) {
    if (blocks.length > 64 || blocks.map((b) => b.id).toSet().length != blocks.length) throw const FormatException('blocks');
    for (final b in blocks) {
      if (b.id < 1 || b.id > 2147483647 || !Module.all.containsKey(b.type) || b.links.keys.any((pin) => !b.model.inputs.contains(pin))) {
        throw const FormatException('block');
      }
    }
    final pins = signals.toSet();
    if (signals.length != pins.length || blocks.any((b) => b.links.values.any((w) => !pins.contains(w)))) throw const FormatException('wire');
  }
  static const inputs = ['0', '1', 'CLK', 'A', 'B', 'C', 'D', 'E', 'F', 'G', 'H'];
  final List<Block> blocks;

  /// Места на блоковете в изгледа с проводници; без запис важи подредба по ред.
  final Map<int, (int, int)> at;
  Board move(int id, int x, int y) => Board(blocks, {...at, id: (x.clamp(-500, 500), y.clamp(-500, 500))});
  List<String> get signals => [...inputs, for (final b in blocks) ...b.outputs];
  Board add(String type) {
    final id = blocks.fold(0, (n, b) => n > b.id ? n : b.id) + 1;
    return Board([...blocks, Block(id, type, {})], at);
  }

  Board connect(int id, String pin, String net) => Board([for (final b in blocks) b.id == id ? b.wired(pin, net) : b], at);
  Board remove(int id) {
    final lost = blocks.singleWhere((b) => b.id == id).outputs;
    return Board([
      for (final b in blocks)
        if (b.id != id) Block(b.id, b.type, Map.of(b.links)..removeWhere((_, s) => lost.contains(s))),
    ], at);
  }

  /// Има ли блокове, които работят само с нива 0, 1, X и Z.
  bool get fourState => blocks.any((b) => const {'tri', 'line2', 'line4'}.contains(b.type));

  String? get floating {
    for (final b in blocks) {
      for (final pin in b.model.inputs) {
        if (!b.links.containsKey(pin)) return b.out(pin);
      }
    }
    return null;
  }

  /// Flatten all gates into the same unit-delay queue as the demonstrations.
  /// Only output-to-input connections exist, so a net has exactly one driver.
  LogicCircuit compile() {
    if (floating != null) throw StateError('floating $floating');
    final gates = <LGate>[], initial = {'1': true};
    for (final b in blocks) {
      final c = b.module.create();
      String wire(String n) => b.links[n] ?? b.out(n);
      for (final g in c.gates) {
        gates.add(
          LGate(
            b.out(g.id),
            g.kind,
            g.ins.map(wire).toList(),
            g.outs.map(wire).toList(),
            g.x,
            g.y,
            fn: g.fn,
            label: g.label,
            stateSize: g.state.length,
            init: g.init,
            inNames: g.inNames,
            outNames: g.outNames,
            info: g.info,
          ),
        );
      }
      for (final entry in c.initial.entries) {
        if (!c.inputs.contains(entry.key)) initial[wire(entry.key)] = entry.value;
      }
    }
    return LogicCircuit(inputs, gates, [for (final b in blocks) ...b.outputs], initial: initial);
  }

  Map<String, Object> json() => {
    'version': 1,
    'blocks': blocks.map((b) => b.json()).toList(),
    if (at.isNotEmpty)
      'at': {
        for (final e in at.entries) '${e.key}': [e.value.$1, e.value.$2],
      },
  };
  factory Board.read(Object? raw) {
    if (raw is! Map || raw['version'] != 1 || raw['blocks'] is! List || (raw['blocks'] as List).length > 64) throw const FormatException('schema');
    try {
      return Board(
        [for (final b in raw['blocks'] as List) Block((b as Map)['id'] as int, b['type'] as String, Map<String, String>.from(b['links'] as Map))],
        {
          for (final e in (raw['at'] as Map? ?? const {}).entries)
            int.parse(e.key as String): ((e.value as List)[0] as int, (e.value as List)[1] as int),
        },
      );
    } on TypeError {
      throw const FormatException('block data');
    } on RangeError {
      throw const FormatException('block place');
    }
  }
}
