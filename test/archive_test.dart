import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:physilab/app/app_state.dart';
import 'package:physilab/digital/board.dart';
import 'package:physilab/storage/archive.dart';
import 'package:physilab/electronics/schematic.dart';
import 'package:physilab/laboratory/lab_model.dart';
import 'package:physilab/storage/store.dart';

class FailingStore extends MemoryStore {
  String? fail;
  @override
  Future<void> write(String key, Object? value) {
    if (key == fail) throw StateError('rejected');
    return super.write(key, value);
  }
}

class CountingStore extends MemoryStore {
  int writes = 0, from = 0, to = 0;
  @override
  Future<void> write(String key, Object? value) async {
    writes++;
    if (writes >= from && writes < to) throw StateError('rejected');
    return super.write(key, value);
  }
}

void main() {
  test('Legacy angles convert once across save, restart and reset', () async {
    final disk = MemoryStore();
    await disk.write('params/other/0', {'φ': 180});
    for (final entry in {'me.servo/0': 'θ_0', 'cp.varcap/0': 'φ'}.entries) {
      final key = entry.key, angle = entry.value;
      await disk.write('params/$key', {angle: 90, 'x': 7});
      final app = AppState(disk);
      final params = app.savedParams(key);
      expect(params[angle], closeTo(1.5707963267948966, 1e-15));
      expect(app.savedParams(key), params);
      app.saveParams(key, params);
      final restarted = AppState(disk);
      expect(restarted.savedParams(key), {angle: params[angle], 'x': 7});
      expect(restarted.savedParams('other/0'), {'φ': 180});
      restarted.saveParams(key, null);
      expect(AppState(disk).savedParams(key), isEmpty);
    }
  });

  test('Legacy storage, archive, conflict and rollback', () async {
    final src = AppState(MemoryStore())
      ..toggleFavorite('em.ohm')
      ..update((s) => s.textScale = 1.3);
    final m = LabModel();
    addTearDown(m.dispose);
    final a = m.addPart('resistor', const GP(2, 0)), b = m.addPart('battery', const GP(2, 6));
    m
      ..connect(a.pin(0), b.pin(0))
      ..toggleProbe(LabProbe(a.id, 'I'));
    final old = m.toJson()..remove('version');
    await src.saveCircuit('demo', old, id: '001');
    final archive = await src.exportArchive();
    final disk = FailingStore(), dest = AppState(disk);
    await dest.saveCircuit('other', old, id: '001');
    disk.fail = 'favorites';
    await expectLater(dest.importArchive(archive), throwsStateError);
    expect(dest.circuits.single['name'], 'other');
    disk.fail = null;
    await dest.importArchive(archive);
    final restarted = AppState(disk);
    expect(restarted.textScale, 1.3);
    expect(restarted.favorites, ['em.ohm']);
    expect(restarted.circuits.map((e) => e['id']), ['001', '001_copy']);
    final restored = LabModel()..restore(restarted.circuits.last['data'] as Map<String, dynamic>);
    addTearDown(restored.dispose);
    expect(restored.toJson(), m.toJson());
    final bad = jsonDecode(archive) as Map;
    bad['version'] = 42;
    await expectLater(dest.importArchive(jsonEncode(bad)), throwsFormatException);
    expect(dest.circuits, lengthHasTwo);
  });
  test('Second failure during rollback and restart never lose or mix data', () async {
    final src = AppState(MemoryStore())..toggleFavorite('em.ohm');
    await src.saveCircuit('new', {
      'sch': {'v': 1, 'parts': <Object>[], 'wires': <Object>[]},
      'scale': 1,
    }, id: 'n');
    await src.saveBoard(Board().add('gt.not/0').connect(1, 'A', '0'));
    final archive = await src.exportArchive();
    // Every position of a persistent failure, then every length of a temporary one.
    for (var first = 1; first <= 12; first++) {
      for (final length in [1, 2, 3, 100]) {
        final disk = CountingStore(), app = AppState(disk)..toggleFavorite('em.power');
        await app.saveCircuit('old', {'x': 1}, id: 'o');
        final before = (app.circuits.toString(), app.favorites.toString(), app.boardCount, app.toJson().toString());
        disk
          ..writes = 0
          ..from = first
          ..to = first + length;
        Object? error;
        try {
          await app.importArchive(archive);
        } on StateError catch (e) {
          error = e;
        }
        (String, String, int, String) seen(AppState s) => (s.circuits.toString(), s.favorites.toString(), s.boardCount, s.toJson().toString());
        final imported = error == null;
        if (!imported) expect(seen(app), before, reason: '$first+$length');
        if (imported) expect(app.circuits, hasLength(2));
        // A restart with a disk which is still broken shows the same data.
        final view = seen(app);
        expect(seen(AppState(disk)), view, reason: 'restart $first+$length');
        await pumpEventQueue();
        disk.to = 0;
        // The next edits neither lose nor resurrect anything.
        final next = AppState(disk)..toggleFavorite('em.charge');
        await next.saveCircuit('later', {'x': 2}, id: 'l');
        await pumpEventQueue();
        final last = AppState(disk);
        expect(last.circuits.map((c) => c['id']), ['l', 'o', if (imported) 'n'], reason: '$first+$length');
        expect(last.favorites, ['em.charge', 'em.power', if (imported) 'em.ohm']);
        expect(disk.data.containsKey('import/journal'), isFalse);
      }
    }
  });
  final gate = Board().add('gt.not/0').connect(1, 'A', '0');
  test('Archive v1 and v2, concurrent writes, rollback and restart', () async {
    final s = AppState(MemoryStore());
    final old = await s.exportArchive();
    expect(jsonDecode(old)['version'], 1);
    final first = s.saveBoard(gate);
    final second = s.saveBoard(gate.add('rom4'));
    final archive = await s.exportArchive();
    expect(await first, 1);
    expect(await second, 2);
    expect(jsonDecode(archive)['version'], 2);
    final disk = FailingStore(), app = AppState(disk);
    await app.saveBoard(gate);
    disk.fail = 'settings';
    await expectLater(app.importArchive(archive), throwsStateError);
    expect(app.boards, hasLength(1));
    disk.fail = null;
    await app.importArchive(old);
    expect(app.boards, hasLength(1));
    final merged = app.importArchive(archive);
    final end = app.saveBoard(gate);
    await merged;
    expect(await end, 4);
    final reopened = AppState(disk);
    expect(reopened.boards.map((b) => b.blocks.length), [1, 1, 2, 1]);
    expect(reopened.boards[1].compile()['B1.Y'], isTrue);
    expect(LabArchive.decode(await reopened.exportArchive()).boards.length, 4);
  });
  test('Bad board, broken wire, excessive blocks or hidden v2 data never change storage', () async {
    final disk = MemoryStore(), app = AppState(disk);
    await app.saveBoard(gate);
    final saved = await app.exportArchive();
    final block = gate.blocks.first.json();
    for (final broken in [
      {'version': 1},
      {'boards': null},
      {
        'boards': [
          {'version': 4, 'blocks': []},
        ],
      },
      for (final blocks in [
        [block, block],
        [
          {
            ...block,
            'links': {'A': 'B9.Y'},
          },
        ],
        [
          {...block, 'type': 'missing'},
        ],
        List.filled(65, block),
      ])
        {
          'boards': [
            {'version': 1, 'blocks': blocks},
          ],
        },
    ]) {
      final data = jsonDecode(saved) as Map;
      data.addAll(broken);
      await expectLater(app.importArchive(jsonEncode(data)), throwsFormatException);
      expect(await app.exportArchive(), saved);
    }
  });
  test('Failed save can be retried', () async {
    final store = FailingStore()..fail = 'circuits';
    final s = AppState(store);
    await expectLater(s.saveCircuit('A', {}), throwsStateError);
    expect(s.circuits, isEmpty);
    store.fail = null;
    await Future.wait([s.saveCircuit('A', {}), s.saveCircuit('B', {})]);
    expect(s.circuits, lengthHasTwo);
  });
}

final lengthHasTwo = hasLength(2);
