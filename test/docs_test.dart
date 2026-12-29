import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import '../tool/docs.dart';

void main() {
  test('каталозите в docs/ съответстват на регистъра', () {
    buildDocs().forEach((f, s) {
      expect(File('docs/$f').readAsStringSync() == s, isTrue, reason: '$f е остарял: flutter test tool/docs.dart');
    });
  });

  test('вътрешните връзки в документацията водят до съществуващи файлове', () {
    final files = [File('README.md'), ...Directory('docs').listSync().whereType<File>().where((f) => f.path.endsWith('.md'))];
    for (final f in files) {
      for (final m in RegExp(r'\]\((?!https?:|#)([^)#]+)').allMatches(f.readAsStringSync())) {
        final p = f.parent.uri.resolve(m[1]!).toFilePath();
        expect(File(p).existsSync() || Directory(p).existsSync(), isTrue, reason: '${f.path} → ${m[1]}');
      }
    }
  });
}
