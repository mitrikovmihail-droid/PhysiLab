import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:physilab/storage/store.dart';

import 'flow.dart';

/// Изпълнение на Android: `flutter test integration_test/app_test.dart -d <устройство>`.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('Пълен потребителски сценарий с истинско хранилище', (t) async {
    await userFlow(t, await PrefsStore.open());
  }, timeout: const Timeout(Duration(minutes: 8)));
}
