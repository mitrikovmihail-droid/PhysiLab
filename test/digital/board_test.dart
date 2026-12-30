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
