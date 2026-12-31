import 'board.dart';
import 'logic.dart';

/// Логически нива: 0, 1, неизвестно (X) и изключен изход (Z).
enum L4 {
  zero('0'),
  one('1'),
  x('X'),
  z('Z');

  const L4(this.text);
  final String text;
  static L4 of(bool v) => v ? one : zero;

  /// Входът на елемент не различава Z от неизвестно ниво.
  L4 get read => this == z ? x : this;
  bool get known => this == zero || this == one;

  /// Няколко изхода върху една линия: Z отстъпва, а 0 срещу 1 дава X.
  static L4 resolve(Iterable<L4> l) => l.fold(z, (a, b) => a == z ? b : (b == z || a == b ? a : x));
  static L4 not(L4 a) => a.known ? of(a == zero) : x;
  static L4 and(Iterable<L4> l) => l.contains(zero) ? zero : (l.every((e) => e == one) ? one : x);
  static L4 or(Iterable<L4> l) => l.contains(one) ? one : (l.every((e) => e == zero) ? zero : x);
  static L4 xor(Iterable<L4> l) => l.every((e) => e.known) ? of(l.where((e) => e == one).length.isOdd) : x;

  /// Буфер с три състояния.
  static L4 tri(L4 a, L4 en) => switch (en.read) {
    zero => z,
    one => a.read,
    _ => x,
  };
}

/// Симулация на цифрова схема с четири нива. Свободният вход е Z и не
/// забранява работата, а се разпространява като неизвестно ниво.
///
/// Вътрешната памет на блоковете се пази като множество от възможни
/// състояния. Така неизвестен такт не изтрива знание, което не зависи от него.
class FourState {
  FourState(this.board) {
    for (final b in board.blocks) {
      final c = b.module.create();
      String wire(String n) => b.links[n] ?? b.out(n);
      // Възел без източник: свободен вход.
      for (final i in c.inputs) {
        nets[wire(i)] = L4.z;
      }
      for (final g in c.gates) {
        final q = FourGate(g, [for (final n in g.ins) wire(n)], [for (final n in g.outs) wire(n)], b.type);
        gates.add(q);
        for (final o in q.outs) {
          nets[o] = L4.x;
        }
      }
      // Обявените начални стойности описват нулиране при включване.
      c.initial.forEach((k, v) {
        if (!c.inputs.contains(k)) nets[wire(k)] = L4.of(v);
      });
    }
    for (final i in Board.inputs) {
      nets[i] = i == '1' ? L4.one : L4.zero;
    }
    _settle();
  }

  final Board board;
  final Map<String, L4> nets = {};
  final List<FourGate> gates = [];
  bool settled = true;
  L4 operator [](String n) => nets[n] ?? L4.z;

  void apply(Map<String, L4> v) {
    v.forEach((k, e) {
      if (k != '0' && k != '1') nets[k] = e;
    });
    _settle();
  }

  void _settle() {
    settled = false;
    final limit = 64 + 4 * gates.length;
    for (var t = 0; t < limit; t++) {
      final next = <String, L4>{};
      for (final g in gates) {
        final r = g.eval([for (final n in g.ins) nets[n] ?? L4.z]);
        for (final (k, o) in g.outs.indexed) {
          if (nets[o] != r[k]) next[o] = r[k];
        }
      }
      if (next.isEmpty) {
        settled = true;
        return;
      }
      nets.addAll(next);
    }
    // Непрекъснато трептене: нивото е неизвестно.
    for (final g in gates) {
      for (final o in g.outs) {
        nets[o] = L4.x;
      }
    }
  }
}

class FourGate {
  FourGate(this.g, this.ins, this.outs, this.type) : states = [List.of(g.state)..setAll(0, g.init)];
  final LGate g;
  final List<String> ins, outs;
  final String type;

  /// Възможните състояния; null – напълно неизвестно.
  List<List<int>>? states;
  static const maxStates = 64, maxUnknown = 8;

  List<L4> eval(List<L4> a) {
    switch (type) {
      case 'tri':
        return [L4.tri(a[0], a[1])];
      case 'line2' || 'line4':
        return [L4.resolve(a)];
    }
    final r = [for (final e in a) e.read];
    switch (g.kind) {
      case GateKind.and:
        return [L4.and(r)];
      case GateKind.or:
        return [L4.or(r)];
      case GateKind.not:
        return [L4.not(r[0])];
      case GateKind.nand:
        return [L4.not(L4.and(r))];
      case GateKind.nor:
        return [L4.not(L4.or(r))];
      case GateKind.xor:
        return [L4.xor(r)];
      case GateKind.xnor:
        return [L4.not(L4.xor(r))];
      case GateKind.buf:
        return [r[0]];
      case GateKind.block:
        break;
    }
    // Блок: пробват се всички съчетания на неизвестните входове.
    final open = [
          for (final (i, e) in r.indexed)
            if (!e.known) i,
        ],
        from = states;
    if (from == null || open.length > maxUnknown) {
      states = g.state.isEmpty ? from : null;
      return List.filled(outs.length, L4.x);
    }
    final next = <String, List<int>>{};
    List<L4>? out;
    for (final s in from) {
      for (var m = 0; m < 1 << open.length; m++) {
        final v = [for (final e in r) e == L4.one];
        for (final (k, i) in open.indexed) {
          v[i] = m >> k & 1 == 1;
        }
        final q = List.of(s), o = [for (final e in g.fn!(v, q)) L4.of(e)];
        next['$q'] = q;
        out = out == null ? o : [for (final (i, e) in out.indexed) e == o[i] ? e : L4.x];
      }
    }
    states = next.length > maxStates ? null : next.values.toList();
    return out!;
  }
}
