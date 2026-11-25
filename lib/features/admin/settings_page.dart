import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../core/theme.dart';
import '../../core/tokens.dart';
import '../../shared/widgets/components.dart';
import '../auth/auth_provider.dart';

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  Future<void> _logout(BuildContext context) async {
    final auth = context.read<AuthProvider>();
    await auth.signOut();
    if (context.mounted) context.go('/login');
  }

  @override
  Widget build(BuildContext context) {
    final controller = ThemeController.instance;
    final current = controller.mode;

    return AppPage(
      maxWidth: 760,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const PageHeader(title: 'Pengaturan', subtitle: 'Preferensi tampilan dan akun'),

          // Appearance
          SectionCard(
            title: 'Tampilan',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Mode tema', style: AppText.muted(context)),
                const SizedBox(height: 12),
                LayoutBuilder(
                  builder: (context, c) {
                    final wide = c.maxWidth >= 520;
                    final options = [
                      (ThemeMode.system, Icons.brightness_auto_outlined, 'Ikut Sistem'),
                      (ThemeMode.light, Icons.light_mode_outlined, 'Terang'),
                      (ThemeMode.dark, Icons.dark_mode_outlined, 'Gelap'),
                    ];
                    Widget tile((ThemeMode, IconData, String) o) {
                      final sel = current == o.$1;
                      return Expanded(
                        child: GestureDetector(
                          onTap: () => controller.set(o.$1),
                          child: Container(
                            margin: wide ? const EdgeInsets.only(right: 12) : const EdgeInsets.only(bottom: 10),
                            padding: const EdgeInsets.symmetric(vertical: 18),
                            decoration: BoxDecoration(
                              color: sel ? AppColors.primary.withOpacity(0.08) : Theme.of(context).cardTheme.color,
                              borderRadius: AppRadius.rMd,
                              border: Border.all(
                                color: sel ? AppColors.primary : Theme.of(context).dividerTheme.color ?? AppColors.borderLight,
                                width: sel ? 1.5 : 1,
                              ),
                            ),
                            child: Column(
                              children: [
                                Icon(o.$2, color: sel ? AppColors.primary : AppColors.textMutedLight, size: 26),
                                const SizedBox(height: 8),
                                Text(
                                  o.$3,
                                  style: TextStyle(
                                    fontWeight: sel ? FontWeight.w700 : FontWeight.w500,
                                    color: sel ? AppColors.primary : null,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    }

                    if (wide) {
                      return Row(children: options.map(tile).toList());
                    }
                    return Column(children: options.map(tile).toList());
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),

          // About
          SectionCard(
            title: 'Tentang',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const InfoRow(label: 'Aplikasi', value: 'Pengaduan Sarana Sekolah'),
                const InfoRow(label: 'Versi', value: '1.0.0'),
                const InfoRow(label: 'Backend', value: 'Supabase'),
                const InfoRow(label: 'Framework', value: 'Flutter Web'),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),

          // Account
          SectionCard(
            title: 'Akun',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Keluar dari sesi admin saat ini.',
                  style: AppText.muted(context),
                ),
                const SizedBox(height: AppSpacing.lg),
                SizedBox(
                  height: 48,
                  child: OutlinedButton.icon(
                    onPressed: () => _logout(context),
                    icon: const Icon(Icons.logout_rounded),
                    label: const Text('Logout'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.danger,
                      side: BorderSide(color: AppColors.danger.withOpacity(0.4)),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.xxl),
        ],
      ),
    );
  }
}
