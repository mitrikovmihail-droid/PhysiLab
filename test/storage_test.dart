import 'package:flutter_test/flutter_test.dart';
import 'package:physilab/app/app_state.dart';
import 'package:physilab/core/tx.dart';
import 'package:physilab/storage/store.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  tearDown(() => Lang.current = 'bg');

  test('Запис и четене през SharedPreferences', () async {
    SharedPreferences.setMockInitialValues({});
    final a = AppState(await PrefsStore.open())
      ..update(
        (s) => s
          ..lang = 'en'
          ..textScale = 1.3
          ..profile = GraphicsProfile.low,
      )
      ..toggleFavorite('em.ohm')
      ..saveParams('em.ohm/0', {'U': 7.5});
    final id = await a.saveCircuit('Схема 1', {'parts': <Object>[], 'wires': <Object>[]});
    final b = AppState(await PrefsStore.open());
    expect((b.lang, b.textScale, b.profile), ('en', 1.3, GraphicsProfile.low));
    expect(b.favorites, ['em.ohm']);
    expect(b.savedParams('em.ohm/0'), {'U': 7.5});
    expect(b.circuits.single['id'], id);
    await b.saveCircuit('Схема 1а', {'parts': <Object>[]}, id: id);
    b.saveParams('em.ohm/0', null);
    expect(b.circuits.single['name'], 'Схема 1а');
    expect(b.savedParams('em.ohm/0'), isEmpty);
    await b.deleteCircuit(id);
    expect(b.circuits, isEmpty);
  });

  test('Повредени и чужди данни не спират приложението', () async {
    SharedPreferences.setMockInitialValues({
      'settings': '{"lang":5,"textScale":"x","formulaScale":99,"profile":"няма","maxFps":-3,"glow":"да"}',
      'favorites': '{{{',
      'recent': '[1,"em.ohm",null]',
      'circuits': '[{"id":1},{"id":"a","name":"Б","data":{}},7]',
      'params/x': '["a"]',
    });
    final s = AppState(await PrefsStore.open());
    expect((s.lang, s.textScale, s.formulaScale, s.profile, s.maxFps), ('bg', 1.0, 1.8, GraphicsProfile.auto, 15));
    expect(s.favorites, isEmpty);
    expect(s.recent, ['em.ohm']);
    expect(s.circuits.single['name'], 'Б');
    expect(s.savedParams('x'), isEmpty);
  });

  test('Последно разглеждани: без повторения, до 20', () {
    final s = AppState(MemoryStore());
    for (var i = 0; i < 30; i++) {
      s.visited('e$i');
    }
    s.visited('e25');
    expect(s.recent.length, 20);
    expect(s.recent.first, 'e25');
    expect(s.recent.where((e) => e == 'e25').length, 1);
    s.clearRecent();
    expect(s.recent, isEmpty);
  });

  test('Графичните профили променят само украсата', () {
    final s = AppState(MemoryStore());
    int level(void Function(AppState s) f) {
      s.update(f);
      return s.quality.level;
    }

    expect([for (final p in GraphicsProfile.values.take(4)) level((s) => s.profile = p)], [0, 1, 2, 3]);
    expect(level((s) => s.batterySaver = true), 1);
    expect(s.effectiveFps, 30);
    expect(level((s) => s.reducedLoad = true), 0);
    expect(s.quality.glow, isFalse);
  });
}
