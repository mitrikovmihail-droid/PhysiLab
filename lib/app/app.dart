import 'package:material_ui/material_ui.dart';

import '../features/home_screen.dart';
import 'app_state.dart';
import 'theme.dart';

class PhysiLabApp extends StatelessWidget {
  const PhysiLabApp(this.state, {super.key});
  final AppState state;

  static final _dark = buildTheme(true), _light = buildTheme(false);

  @override
  Widget build(BuildContext context) => AppScope(
    state: state,
    child: Builder(
      builder: (context) {
        final s = AppState.of(context);
        return MaterialApp(
          title: 'PhysiLab',
          debugShowCheckedModeBanner: false,
          theme: _light,
          darkTheme: _dark,
          themeMode: s.dark ? ThemeMode.dark : ThemeMode.light,
          locale: Locale(s.lang),
          supportedLocales: const [Locale('bg'), Locale('en')],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          builder: (context, child) {
            // Настройката се умножава с системния мащаб на текста.
            final sys = MediaQuery.textScalerOf(context).scale(1);
            return MediaQuery(
              data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear((sys * s.textScale).clamp(.8, 2.2))),
              child: child!,
            );
          },
          // Ключът презарежда текстовете при смяна на езика.
          home: HomeScreen(key: ValueKey(s.lang)),
        );
      },
    ),
  );
}
