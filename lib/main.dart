import 'package:material_ui/material_ui.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'core/supabase_client.dart';
import 'core/l10n/l10n.dart';
import 'core/theme.dart';
import 'core/router/app_router.dart';
import 'features/auth/auth_provider.dart';
import 'app.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  FlutterError.onError = (details) {
    FlutterError.presentError(details);
  };
  await dotenv.load(fileName: '.env');
  await Supabase.initialize(
    url: SupabaseConfig.url,
    publishableKey: SupabaseConfig.publishableKey,
  );
  final auth = AuthProvider()..loadProfile();
  await ThemeController.instance.load();
  await LocaleController.instance.load();
  final router = createAppRouter(auth);
  runApp(
    ChangeNotifierProvider.value(
      value: auth,
      child: App(
        router: router,
        themeController: ThemeController.instance,
        localeController: LocaleController.instance,
      ),
    ),
  );
}
