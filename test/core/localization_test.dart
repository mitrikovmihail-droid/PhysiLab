import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:physilab/catalog/entry.dart';
import 'package:physilab/catalog/registry.dart';
import 'package:physilab/catalog/sources.dart';
import 'package:physilab/electronics/parts.dart';
import 'package:physilab/features/demo/session.dart';

final _cyr = RegExp('[а-яА-Я]');

void main() {
  final bad = <String>[];
  void tx(String where, Tx? t) {
    if (t == null) return;
    if (t.bg.trim().isEmpty || t.en.trim().isEmpty) bad.add('$where: празен текст „${t.bg}“/“${t.en}”');
    if (_cyr.hasMatch(t.en)) bad.add('$where: кирилица в английския текст “${t.en}”');
    // Български текст от две и повече думи не може да е изцяло на латиница.
    if (!_cyr.hasMatch(t.bg) && RegExp(r'[a-z]{4,} [a-z]{3,}').hasMatch(t.bg)) bad.add('$where: непреведен текст „${t.bg}“');
  }

  tearDown(() {
    final b = [...bad];
    bad.clear();
    Lang.current = 'bg';
    expect(b, isEmpty, reason: b.take(20).join('\n'));
  });

  test('Каталог: имена, описания, условия, параметри, величини', () {
    for (final e in Registry.all) {
      for (final (k, t) in [('име', e.name), ('описание', e.desc), ('условия', e.cond), ('граници', e.limits), ('приложения', e.uses)]) {
        tx('${e.id} $k', t);
      }
      for (final (n, t) in e.pins ?? const <(String, Tx)>[]) {
        tx('${e.id} извод $n', t);
      }
      for (final d in e.demos) {
        tx('${e.id} демонстрация', d.title);
        if (d is SceneDemo) {
          for (final p in d.params) {
            tx('${e.id} ${p.key}', p.name);
          }
          for (final o in d.outs.where((o) => o.show)) {
            tx('${e.id} ${o.key}', o.name);
          }
        }
        if (d is CircuitDemo) tx('${e.id} бележка', d.note);
      }
      expect(e.src, isNotEmpty, reason: '${e.id} няма източник');
      for (final s in e.src) {
        expect(sources.containsKey(s.split(':').first), isTrue, reason: '${e.id}: непознат източник $s');
      }
    }
  });

  test('Обясненията на всички демонстрации на двата езика', () {
    for (final lang in ['bg', 'en']) {
      Lang.current = lang;
      for (final e in Registry.all) {
        for (final d in e.demos) {
          final s = DemoSession.create(e, d);
          for (final q in s.steps) {
            tx('${e.id} стъпка', q.title);
            tx('${e.id} обяснение', q.note);
          }
          s.dispose();
        }
      }
    }
  });

  test('Компоненти: имена, параметри, изводи', () {
    for (final p in PartLib.all.values) {
      tx(p.id, p.name);
      for (final q in p.params) {
        tx('${p.id}.${q.key}', q.name);
        expect(q.min <= q.def && q.def <= q.max, isTrue, reason: '${p.id}.${q.key}');
      }
      for (final q in p.pins) {
        tx('${p.id}.${q.name}', q.role);
      }
    }
  });

  test('Изходен код: всеки Tx(…) има два непразни и различни по език текста', () {
    final re = RegExp(r"""\bTx\(\s*'((?:[^'\\]|\\.)*)',\s*'((?:[^'\\]|\\.)*)',?\s*\)""");
    var n = 0;
    for (final f in Directory('lib').listSync(recursive: true).whereType<File>()) {
      // Подсказката в търсачката нарочно дава пример и на двата езика.
      if (!f.path.endsWith('.dart') || f.path.endsWith('search_screen.dart')) continue;
      for (final m in re.allMatches(f.readAsStringSync())) {
        n++;
        tx(f.path, Tx(m[1]!, m[2]!));
      }
    }
    expect(n, greaterThan(1000));
  });
}
