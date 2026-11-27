import 'package:material_ui/material_ui.dart' hide GlobalMaterialLocalizations;
import 'package:flutter_localizations/flutter_localizations.dart';
import '../core/l10n/l10n.dart';
import '../core/theme.dart';

class App extends StatelessWidget {
  final dynamic router;
  final ThemeController themeController;
  final LocaleController localeController;
  const App({
    super.key,
    required this.router,
    required this.themeController,
    required this.localeController,
  });

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([themeController, localeController]),
      builder: (context, _) {
        return MaterialApp.router(
          title: 'Pengaduan Sarana Sekolah',
          theme: AppTheme.light(),
          darkTheme: AppTheme.dark(),
          themeMode: themeController.mode,
          locale: Locale(localeController.code),
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          supportedLocales: const [Locale('id'), Locale('en')],
          routerConfig: router,
        );
      },
    );
  }
}
