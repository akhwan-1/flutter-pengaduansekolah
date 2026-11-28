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
          title: localeController.code == 'en' ? 'School Facility Complaints' : 'Pengaduan Sarana Sekolah',
          theme: AppTheme.light(),
          darkTheme: AppTheme.dark(),
          themeMode: themeController.mode,
          locale: Locale(localeController.code),
          localizationsDelegates: const [
            // ignore: deprecated_member_use
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            // ignore: deprecated_member_use
            GlobalCupertinoLocalizations.delegate,
          ],
          supportedLocales: const [Locale('en')],
          routerConfig: router,
          builder: (context, child) {
            ErrorWidget.builder = (details) => Material(
              color: Theme.of(context).scaffoldBackgroundColor,
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.error_outline, size: 48, color: Colors.red),
                      const SizedBox(height: 12),
                      const Text('Terjadi kesalahan. Silakan muat ulang halaman.'),
                      const SizedBox(height: 12),
                      OutlinedButton(
                        onPressed: () {},
                        child: const Text('Muat ulang'),
                      ),
                    ],
                  ),
                ),
              ),
            );
            return child ?? const SizedBox.shrink();
          },
        );
      },
    );
  }
}
