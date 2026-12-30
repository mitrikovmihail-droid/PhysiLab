import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:physilab/app/app.dart';
import 'package:physilab/app/app_state.dart';
import 'package:physilab/storage/store.dart';

/// Истинските шрифтове на приложението – иначе ширините не са действителните.
Future<void> loadAppFonts() async {
  final m = File('pubspec.yaml').readAsLinesSync();
  var family = '';
  for (final l in m) {
    final f = RegExp(r'family:\s*(.+)').firstMatch(l), a = RegExp(r'asset:\s*(.+\.[to]tf)').firstMatch(l);
    if (f != null) family = f[1]!.trim();
    if (a != null) {
      final b = File(a[1]!.trim()).readAsBytesSync();
      await (FontLoader(family)..addFont(Future.value(ByteData.sublistView(b)))).load();
    }
  }
}

extension Ui on WidgetTester {
  /// Стартира приложението на екран [w]×[h] логически пиксела.
  Future<AppState> start({double w = 360, double h = 640, Store? store, void Function(AppState s)? set}) async {
    view
      ..physicalSize = Size(w * 2, h * 2)
      ..devicePixelRatio = 2;
    addTearDown(view.reset);
    final s = AppState(store ?? MemoryStore());
    if (set != null) s.update(set);
    await pumpWidget(PhysiLabApp(s));
    await run(.4);
    return s;
  }

  /// Пропуска [s] секунди време на анимациите (без чакане на покой –
  /// непрекъснатите симулации никога не спират сами).
  Future<void> run(double s) async {
    for (var i = 0; i < s * 20; i++) {
      await pump(const Duration(milliseconds: 50));
    }
  }

  NavigatorState get nav => state<NavigatorState>(find.byType(Navigator).first);
  void push(Widget w) => nav.push(MaterialPageRoute<void>(builder: (_) => w));

  Future<void> tapVisible(Finder f) async {
    if (f.hitTestable().evaluate().isEmpty) {
      await Scrollable.ensureVisible(element(f), alignment: .5);
      await run(.15);
    }
    expect(f.hitTestable(), findsOneWidget, reason: 'Target outside viewport: $f');
    await tap(f);
    await pump();
  }

  Future<void> tapAnd(Finder f, [double s = .4]) async {
    await ensureVisible(f);
    await pump();
    await tap(f);
    await run(s);
  }

  Future<void> close() async {
    await pumpWidget(const SizedBox());
    await pump(const Duration(seconds: 1));
  }
}
