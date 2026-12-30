import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:physilab/app/app_state.dart';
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

void main() {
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
