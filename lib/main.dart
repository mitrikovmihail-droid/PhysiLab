import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'app/app.dart';
import 'app/app_state.dart';
import 'storage/store.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  LicenseRegistry.addLicense(() async* {
    for (final (n, f) in [('Manrope', 'OFL-Manrope'), ('STIX Two', 'OFL-STIXTwo')]) {
      yield LicenseEntryWithLineBreaks([n], await rootBundle.loadString('assets/fonts/$f.txt'));
    }
  });
  Store store;
  try {
    store = await PrefsStore.open();
  } on Exception {
    store = MemoryStore(); // без достъп до диска приложението пак работи
  }
  final state = AppState(store)..watchFrames();
  runApp(PhysiLabApp(state));
}
