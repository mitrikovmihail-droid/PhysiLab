import '../circuit_solver/engine.dart';
import 'board.dart';
import 'logic.dart';

/// The stored board is immutable. Every device receives its own logic state.
class Routing {
  Routing(this.board, List<String> bits) : bits = List.unmodifiable(bits) {
    final nets = board.signals.toSet();
    if (board.floating != null || bits.length != 4 || !bits.every(nets.contains)) throw const FormatException('routing');
  }
  static final direct = Routing(Board(), ['A', 'B', 'C', 'D']);
  final Board board;
  final List<String> bits;
  Map<String, Object> json() => {'version': 1, 'board': board.json(), 'bits': bits};
  factory Routing.read(Object? raw) {
    if (raw is! Map || raw['version'] != 1 || raw['bits'] is! List || !(raw['bits'] as List).every((e) => e is String)) {
      throw const FormatException('routing');
    }
    return Routing(Board.read(raw['board']), List<String>.from(raw['bits'] as List));
  }
}

/// VDD, VSS, AIN, CLK, E, DAC, Y, S+, S−. Both output stages and
/// the switch are two-terminal conductances, so supply currents are explicit.
class Coupler extends DeviceModel {
  const Coupler([this.routing]);
  final Routing? routing;
  static final _circuits = Expando<LogicCircuit>();
  @override
  int get pins => 9;
  // powered, sample index+1, ADC, CLK, E, DAC, delta cycles
  @override
  int get stateSize => 7;
  @override
  void init(Dev d) => _circuits[d] = null;

  @override
  bool transition(Ctx c, Dev d) {
    final s = d.s, g = c.v(d.n[1]), v = c.v(d.n[0]) - g;
    final was = s[0], old = s[5];
    if (v < 3 - 1e-9 || v > 5.5 + 1e-9) {
      s.fillRange(0, s.length, 0);
      _circuits[d] = null;
      return was != 0;
    }
    final k = (c.t * d['f'] + 1e-10).floor() + 1;
    if (!c.dc && s[1] == k) return false;
    final config = routing ?? Routing.direct;
    final logic = _circuits[d] ??= config.board.compile();
    if (logic.oscillates) throw CircuitError(CircuitFault.noConvergence, [d.id]);
    final code = (16 * (c.v(d.n[2]) - g) / v).floor().clamp(0, 15);
    s[0] = 1;
    s[1] = k.toDouble();
    s[2] = code.toDouble();
    for (final i in [3, 4]) {
      final x = c.v(d.n[i]) - g;
      if (x >= .7 * v) s[i] = 1;
      if (x <= .3 * v) s[i] = 0;
    }
    logic.apply({for (var i = 0; i < 4; i++) 'ABCD'[i]: code & (1 << i) != 0, 'CLK': s[3] != 0, 'E': s[4] != 0});
    if (logic.oscillates) throw CircuitError(CircuitFault.noConvergence, [d.id]);
    s[5] = logic.number(config.bits).toDouble();
    s[6] = logic.depth.toDouble();
    return was != 1 || s[5] != old;
  }

  void paths(Dev d, void Function(int, int, double) add) {
    for (var i = 2; i <= 4; i++) {
      add(i, 1, 1e-7);
    }
    final powered = d.s[0] != 0, code = d.s[5], high = code >= 8;
    if (powered) {
      add(5, 0, code / 1600);
      add(5, 1, (16 - code) / 1600);
      add(6, high ? 0 : 1, 1 / 100);
    } else {
      add(5, 1, 1e-10);
      add(6, 1, 1e-10);
    }
    add(7, 8, powered && high ? 1 / 5 : 1e-10);
  }

  @override
  void stamp(Ctx c, Dev d) => paths(d, (a, b, y) => c.g(d.n[a], d.n[b], y));
  @override
  void currents(Ctx c, Dev d, List<double> out) => paths(d, (a, b, y) {
    final i = y * (c.v(d.n[a]) - c.v(d.n[b]));
    out[a] += i;
    out[b] -= i;
  });
}
