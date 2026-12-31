/// Събитиен модел на цифрови схеми, независим от аналоговия решавател.
///
/// Всеки елемент има закъснение от една единица. Промяна на вход поражда
/// събитие; обработката продължава, докато схемата се установи. Така се
/// виждат и разпространението на сигнала, и обратните връзки в тригерите.
library;

enum GateKind { and, or, not, nand, nor, xor, xnor, buf, block }

typedef GateFn = List<bool> Function(List<bool> ins, List<int> state);

class LGate {
  LGate(
    this.id,
    this.kind,
    this.ins,
    this.outs,
    this.x,
    this.y, {
    this.fn,
    this.label = '',
    this.inNames = const [],
    this.outNames = const [],
    int stateSize = 0,
    this.info,
    this.init = const [],
  }) : state = List.filled(stateSize, 0);
  final String id;
  final GateKind kind;
  final List<String> ins, outs;

  /// Положение в колони/редове на схемата.
  final double x, y;
  final GateFn? fn;
  final String label;
  final List<String> inNames, outNames;
  final List<int> state;

  /// Начално вътрешно състояние; липсващите стойности са 0.
  final List<int> init;

  /// Текст за вътрешното състояние (съдържание на регистър, операция …).
  final String Function(LGate g)? info;

  int get rows => ins.length > outs.length ? ins.length : outs.length;

  List<bool> eval(List<bool> a) => switch (kind) {
    GateKind.and => [a.every((e) => e)],
    GateKind.or => [a.any((e) => e)],
    GateKind.not => [!a[0]],
    GateKind.nand => [!a.every((e) => e)],
    GateKind.nor => [!a.any((e) => e)],
    GateKind.xor => [a.where((e) => e).length.isOdd],
    GateKind.xnor => [a.where((e) => e).length.isEven],
    GateKind.buf => [a[0]],
    GateKind.block => fn!(a, state),
  };
}

class NetEvent {
  const NetEvent(this.t, this.net, this.value);
  final int t;
  final String net;
  final bool value;
}

class LogicCircuit {
  LogicCircuit(this.inputs, this.gates, this.outputs, {this.initial = const {}}) {
    reset();
  }

  /// Входове с подредба отгоре надолу.
  final List<String> inputs;
  final List<LGate> gates;
  final List<String> outputs;

  /// Начални стойности на възли (за схеми с памет).
  final Map<String, bool> initial;
  final Map<String, bool> nets = {};

  /// Последно разпространение – за анимацията.
  List<NetEvent> events = [];
  bool oscillates = false;

  bool operator [](String n) => nets[n] ?? false;

  void reset() {
    nets
      ..clear()
      ..addAll({for (final i in inputs) i: false})
      ..addAll({
        for (final g in gates)
          for (final o in g.outs) o: false,
      })
      ..addAll(initial);
    for (final g in gates) {
      g.state.fillRange(0, g.state.length, 0);
      g.state.setAll(0, g.init);
    }
    _run({for (final g in gates) g});
    events = [];
  }

  /// Прилага нови входове и разпространява промените.
  void apply(Map<String, bool> ins) {
    events = [];
    final dirty = <LGate>{};
    ins.forEach((k, v) {
      if (nets[k] == v) return;
      nets[k] = v;
      events.add(NetEvent(0, k, v));
      dirty.addAll(gates.where((g) => g.ins.contains(k)));
    });
    _run(dirty);
  }

  /// Пълното състояние: възли, памет и чакащи елементи. Моделът е
  /// детерминиран, затова повторено състояние означава безкраен цикъл.
  String _configuration(Set<LGate> dirty) {
    final b = StringBuffer();
    for (final v in nets.values) {
      b.write(v ? 1 : 0);
    }
    for (final g in gates) {
      b.write(dirty.contains(g) ? '!' : '.');
      if (g.state.isNotEmpty) b.write(g.state);
    }
    return b.toString();
  }

  void _run(Set<LGate> dirty) {
    oscillates = false;
    // Дълга каскада може да се установява повече от 60 стъпки, без да
    // генерира. След шейсетата търсим повторение на състоянието (метод на Брент).
    String? mark;
    var renew = 64;
    final cap = 4096 + 64 * gates.length;
    for (var t = 1; dirty.isNotEmpty; t++) {
      if (t > 60) {
        final now = _configuration(dirty);
        if (now == mark || t > cap) {
          // Няма устойчиво състояние (напр. нечетен брой инвертори в кръг).
          oscillates = true;
          events.removeWhere((e) => e.t > 60);
          return;
        }
        if (mark == null || t >= renew) {
          mark = now;
          renew = 2 * t;
        }
      }
      final change = <String, bool>{};
      for (final g in dirty) {
        final r = g.eval([for (final i in g.ins) nets[i]!]);
        for (var k = 0; k < g.outs.length; k++) {
          if (nets[g.outs[k]] != r[k]) change[g.outs[k]] = r[k];
        }
      }
      dirty = {};
      change.forEach((k, v) {
        nets[k] = v;
        events.add(NetEvent(t, k, v));
        dirty.addAll(gates.where((g) => g.ins.contains(k)));
      });
    }
  }

  int get depth => events.isEmpty ? 0 : events.last.t;

  /// Число от няколко възела (първият е най-младшият бит).
  int number(List<String> bits) {
    var n = 0;
    for (var i = 0; i < bits.length; i++) {
      if (this[bits[i]]) n |= 1 << i;
    }
    return n;
  }

  /// Таблица на истинност за комбинационна схема.
  List<(List<bool>, List<bool>)> truthTable() {
    final n = inputs.length;
    final save = Map.of(nets);
    final rows = <(List<bool>, List<bool>)>[];
    for (var k = 0; k < (1 << n); k++) {
      final v = [for (var i = 0; i < n; i++) (k >> (n - 1 - i)) & 1 == 1];
      apply({for (var i = 0; i < n; i++) inputs[i]: v[i]});
      rows.add((v, [for (final o in outputs) this[o]]));
    }
    apply({for (final i in inputs) i: save[i]!});
    events = [];
    return rows;
  }
}

/// Нарастващ фронт: състоянието [s][k] пази предишната стойност на такта.
bool risingEdge(bool clk, List<int> s, [int k = 0]) {
  final r = clk && s[k] == 0;
  s[k] = clk ? 1 : 0;
  return r;
}
