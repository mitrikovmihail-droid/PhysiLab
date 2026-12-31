import 'dart:math' as math;

import 'parts.dart';
import '../digital/coupler.dart';

/// Точка от координатната мрежа на схемата.
class GP {
  const GP(this.x, this.y);
  final int x, y;
  @override
  bool operator ==(Object o) => o is GP && o.x == x && o.y == y;
  @override
  int get hashCode => x * 73856093 ^ y * 19349663;
  @override
  String toString() => '($x,$y)';
  GP operator +(GP o) => GP(x + o.x, y + o.y);

  /// Завъртане на r·90° по часовниковата стрелка (оста y сочи надолу).
  GP rot(int r) => switch (r & 3) {
    0 => this,
    1 => GP(-y, x),
    2 => GP(-x, -y),
    _ => GP(y, -x),
  };
  List<int> toJson() => [x, y];
}

/// Поставен върху схемата компонент.
class Part {
  Part(this.id, this.type, this.at, {this.rot = 0, this.routing, Map<String, double>? p}) : p = {...PartLib.of(type).defaults, ...?p};

  Routing? routing;
  final String id;
  final String type;
  GP at;
  int rot;
  final Map<String, double> p;

  PartType get def => PartLib.of(type);
  GP pin(int i) => at + def.pins[i].at.rot(rot);
  Iterable<GP> get pinPoints => [for (var i = 0; i < def.pins.length; i++) pin(i)];

  Map<String, Object> toJson() => {'id': id, 'type': type, 'at': at.toJson(), 'rot': rot, 'p': p, if (routing != null) 'routing': routing!.json()};
  static Part fromJson(Map<String, dynamic> j) {
    final at = (j['at'] as List).cast<num>();
    if (j.containsKey('routing') && j['type'] != 'logicIO') throw const FormatException('unexpected routing');
    return Part(
      j['id'] as String,
      j['type'] as String,
      GP(at[0].toInt(), at[1].toInt()),
      routing: j.containsKey('routing') ? Routing.read(j['routing']) : null,
      rot: (j['rot'] as num).toInt() & 3,
      p: (j['p'] as Map).map((k, v) => MapEntry(k as String, (v as num).toDouble())),
    );
  }
}

/// Проводник – начупена линия по мрежата.
class Wire {
  Wire(this.pts);
  final List<GP> pts;
}

/// Електрическа схема: единственият източник за геометрията, от която се
/// чертаят проводниците, извлича се топологията и се строят траекториите.
class Schematic {
  Schematic([List<Part>? parts, List<Wire>? wires]) : parts = parts ?? [], wires = wires ?? [];
  final List<Part> parts;
  final List<Wire> wires;

  Part add(String id, String type, int x, int y, {int rot = 0, Map<String, double>? p}) {
    final q = Part(id, type, GP(x, y), rot: rot, p: p);
    parts.add(q);
    return q;
  }

  /// Проводник, зададен като „x,y x,y …“.
  void wire(String s) => wires.add(
    Wire([
      for (final q in s.trim().split(RegExp(r'\s+')))
        () {
          final k = q.split(',');
          return GP(int.parse(k[0]), int.parse(k[1]));
        }(),
    ]),
  );

  Part part(String id) => parts.firstWhere((e) => e.id == id);

  Schematic copy() => Schematic(
    [for (final q in parts) Part(q.id, q.type, q.at, rot: q.rot, p: q.p, routing: q.routing)],
    [for (final w in wires) Wire(List.of(w.pts))],
  );

  /// Свободен номер за нов компонент: R1, R2, …
  String nextId(String prefix) {
    for (var i = 1; ; i++) {
      final id = '$prefix$i';
      if (parts.every((q) => q.id != id)) return id;
    }
  }

  /// Ограждащ правоъгълник (x0, y0, x1, y1) в единици на мрежата.
  (double, double, double, double) get bounds {
    var x0 = double.infinity, y0 = double.infinity, x1 = -double.infinity, y1 = -double.infinity;
    void inc(num x, num y) {
      x0 = math.min(x0, x.toDouble());
      y0 = math.min(y0, y.toDouble());
      x1 = math.max(x1, x.toDouble());
      y1 = math.max(y1, y.toDouble());
    }

    for (final q in parts) {
      for (final b in q.def.body) {
        final g = q.at + b.rot(q.rot);
        inc(g.x, g.y);
      }
      for (final g in q.pinPoints) {
        inc(g.x, g.y);
      }
    }
    for (final w in wires) {
      for (final g in w.pts) {
        inc(g.x, g.y);
      }
    }
    return x0.isFinite ? (x0, y0, x1, y1) : (0, 0, 10, 10);
  }

  Map<String, Object> toJson() => {
    'v': 1,
    'parts': [for (final q in parts) q.toJson()],
    'wires': [
      for (final w in wires) [for (final g in w.pts) g.toJson()],
    ],
  };

  static Schematic fromJson(Map<String, dynamic> j) => Schematic(
    [
      for (final q in j['parts'] as List)
        if (PartLib.all.containsKey((q as Map)['type'])) Part.fromJson(q.cast<String, dynamic>()),
    ],
    [
      for (final w in j['wires'] as List) Wire([for (final g in w as List) GP(((g as List)[0] as num).toInt(), (g[1] as num).toInt())]),
    ],
  );
}
