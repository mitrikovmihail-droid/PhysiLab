import 'package:flutter_test/flutter_test.dart';
import 'package:physilab/digital/board.dart';
import 'package:physilab/catalog/registry.dart';
import 'package:physilab/storage/store.dart';

void main() {
  test('Всички шаблони се свързват в общата опашка', () {
    for (final e in Module.all.entries) {
      var b = Board().add(e.key);
      for (final (i, n) in b.blocks.first.model.inputs.indexed) {
        b = b.connect(1, n, Board.inputs[3 + i % 8]);
      }
      final c = b.compile(), original = e.value.create();
      expect(c.oscillates, original.oscillates, reason: e.key);
      for (final n in original.outputs) {
        expect(c['B1.$n'], original[n], reason: e.key);
      }
    }
    expect(Registry.stats()['entries'], greaterThanOrEqualTo(388));
    expect(Module.all.length, greaterThanOrEqualTo(38));
  });
  test('Каскада, закъснение, смяна на драйвер и премахване', () {
    final start = Board().add('gt.and/0').connect(1, 'A', 'A').connect(1, 'B', '1').add('gt.not/0');
    expect(start.compile, throwsStateError);
    final b = start.connect(2, 'A', 'B1.Y'), c = b.compile();
    expect(c['B2.Y'], isTrue);
    c.apply({'A': true});
    expect(c['B2.Y'], isFalse);
    expect(c.depth, 2);
    expect(b.connect(2, 'A', '1').compile()['B2.Y'], isFalse);
    expect(b.remove(1).floating, 'B2.A');
    expect(() => b.connect(2, 'A', 'B3.Y'), throwsFormatException);
    expect(() => Board([b.blocks.first, b.blocks.first]), throwsFormatException);
  });
  test('Инвертор с обратна връзка', () {
    final loop = Board().add('gt.not/0').connect(1, 'A', 'B1.Y');
    expect(loop.compile().oscillates, isTrue);
  });
  test('64 инвертора в каскада се установяват, 63 в пръстен генерират', () {
    var b = Board();
    for (var i = 1; i <= 64; i++) {
      b = b.add('gt.not/0').connect(i, 'A', i == 1 ? 'A' : 'B${i - 1}.Y');
    }
    final c = b.compile();
    expect(c.oscillates, isFalse);
    expect(c['B64.Y'], isFalse);
    c.apply({'A': true});
    expect(c.oscillates, isFalse);
    expect(c['B64.Y'], isTrue);
    expect(c.depth, 64);
    expect(b.remove(64).connect(1, 'A', 'B63.Y').compile().oscillates, isTrue);
    // Четен брой: две устойчиви състояния, но едновременният старт може да циклира.
    final ring = b.connect(1, 'A', 'B64.Y').compile();
    expect(ring.oscillates || [for (var i = 1; i < 64; i++) ring['B$i.Y'] != ring['B${i + 1}.Y']].every((x) => x), isTrue);
  });
  test('Каскада от 32 AND и 32 OR: пълна дълбочина, запис и отваряне', () {
    // 32 степени по AND+OR: всяка добавя две закъснения, общо 64.
    var b = Board();
    for (var i = 0; i < 32; i++) {
      final n = 2 * i + 1;
      b = b
          .add('gt.and/0')
          .connect(n, 'A', '1')
          .connect(n, 'B', i == 0 ? 'A' : 'B${n - 1}.Y')
          .add('gt.or/0')
          .connect(n + 1, 'A', '0')
          .connect(n + 1, 'B', 'B$n.Y');
    }
    final c = b.compile()..apply({'A': true});
    expect(c.oscillates, isFalse);
    expect(c['B64.Y'], isTrue);
    expect(c.depth, 64);
    expect(Board.read(b.json()).compile().gates.length, c.gates.length);
  });
  test('Независими тригери, фронт, запис и отваряне', () async {
    final store = MemoryStore();
    final b = Board().add('sq.d/0').connect(1, 'D', 'A').connect(1, 'C', 'CLK').add('sq.d/0').connect(2, 'D', 'B1.Q').connect(2, 'C', 'CLK');
    await store.write('logic/boards', b.json());
    final c = Board.read(store.read('logic/boards')).compile();
    c.apply({'A': true});
    expect(c['B1.Q'], isFalse);
    c.apply({'CLK': true});
    expect(c['B1.Q'], isTrue);
    expect(c['B2.Q'], isFalse);
    c.apply({'CLK': false, 'A': false});
    c.apply({'CLK': true});
    expect(c['B1.Q'], isFalse);
    expect(c['B2.Q'], isTrue);
    c.reset();
    expect(c['B2.Q'], isFalse);
    expect(() => Board.read({'version': 2}), throwsFormatException);
  });
}
