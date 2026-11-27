import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme.dart';
import '../../core/tokens.dart';
import '../../core/l10n/l10n.dart';
import '../../shared/widgets/logo.dart';
import '../../shared/widgets/theme_toggle.dart';

/// Kerangka halaman masuk/daftar: panel merek di kiri (desktop) + area formulir
/// di kanan. Memastikan login dan register tampil identik.
class AuthShell extends StatelessWidget {
  final String title;
  final String subtitle;
  final List<Widget> highlights;
  final List<Widget> children;
  final double formMaxWidth;
  final Widget? trailing;

  const AuthShell({
    super.key,
    required this.title,
    required this.subtitle,
    this.highlights = const [],
    required this.children,
    this.formMaxWidth = 440,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isDesktop = MediaQuery.of(context).size.width >= AppBreakpoint.tablet;

    return Scaffold(
      body: isDesktop
          ? Row(
              children: [
                Expanded(
                  flex: 5,
                  child: _BrandPanel(
                    isDark: isDark,
                    title: title,
                    subtitle: subtitle,
                    highlights: highlights,
                  ),
                ),
                Expanded(flex: 4, child: _formArea(context, withBrandStrip: false)),
              ],
            )
          : _formArea(context, withBrandStrip: true),
    );
  }

  Widget _formArea(BuildContext context, {required bool withBrandStrip}) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: formMaxWidth),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  TextButton.icon(
                    onPressed: () => context.go('/'),
                    icon: const Icon(Icons.arrow_back_rounded, size: 16),
                    label: Text(context.tr('landing.brand')),
                  ),
                  const Spacer(),
                  if (trailing != null) trailing!,
                  const ThemeToggle(),
                ],
              ),
              const SizedBox(height: 8),
              if (withBrandStrip) ...[
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(gradient: AppGradients.brand, borderRadius: AppRadius.rXl),
                  child: const Row(children: [
                    LogoMark(size: 30, tone: LogoTone.white),
                    SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Pengaduan Sarana Sekolah',
                        style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 15),
                      ),
                    ),
                  ]),
                ),
                const SizedBox(height: 28),
              ],
              ...children,
            ],
          ),
        ),
      ),
    );
  }
}

class _BrandPanel extends StatelessWidget {
  final bool isDark;
  final String title;
  final String subtitle;
  final List<Widget> highlights;

  const _BrandPanel({
    required this.isDark,
    required this.title,
    required this.subtitle,
    required this.highlights,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(gradient: isDark ? AppGradients.heroDark : AppGradients.brand),
      child: Stack(
        children: [
          // Watermark logo untuk memberi kedalaman pada panel merek.
          Positioned(
            right: -60,
            bottom: -60,
            child: Opacity(
              opacity: 0.10,
              child: LogoMark(size: 300, tone: LogoTone.white),
            ),
          ),
          Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(56),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const AppLogo(
                    markSize: 44,
                    tone: LogoTone.white,
                    label: 'Pengaduan Sekolah',
                    textColor: Colors.white,
                    taglineColor: Colors.white70,
                    spacing: 14,
                  ),
                  const SizedBox(height: 32),
                  Text(
                    title,
                    style: Theme.of(context).textTheme.displaySmall?.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -1,
                        ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    subtitle,
                    style: Theme.of(context).textTheme.bodyLarge?.copyWith(color: Colors.white70, height: 1.6),
                  ),
                  const SizedBox(height: 32),
                  ...highlights,
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Pil putih untuk panel merek (dipakai login).
class BrandPill extends StatelessWidget {
  final IconData icon;
  final String label;
  const BrandPill(this.icon, this.label, {super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.14), borderRadius: AppRadius.rPill),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, size: 14, color: Colors.white),
        const SizedBox(width: 6),
        Text(label, style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600)),
      ]),
    );
  }
}

/// Langkah bernomor untuk panel merek (dipakai register).
class BrandStep extends StatelessWidget {
  final IconData icon;
  final String text;
  const BrandStep({super.key, required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.15), borderRadius: AppRadius.rPill),
          child: Icon(icon, size: 16, color: Colors.white),
        ),
        const SizedBox(width: 12),
        Text(text, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
      ]),
    );
  }
}
