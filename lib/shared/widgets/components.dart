import 'package:cached_network_image/cached_network_image.dart';
import 'package:material_ui/material_ui.dart';
import '../../core/constants.dart';
import '../../core/theme.dart';
import '../../core/tokens.dart';

/// Consistent page padding + max-width container used by every page.
class AppPage extends StatelessWidget {
  final Widget child;
  final bool scroll;
  final double maxWidth;
  const AppPage({super.key, required this.child, this.scroll = true, this.maxWidth = 1100});

  @override
  Widget build(BuildContext context) {
    final isDesktop = MediaQuery.of(context).size.width >= AppBreakpoint.tablet;
    final content = Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: Padding(
          padding: isDesktop ? AppSpacing.pagePadDesktop : AppSpacing.pagePadMobile,
          child: child,
        ),
      ),
    );
    if (!scroll) return content;
    return SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      child: content,
    );
  }
}

/// Page title + optional subtitle + trailing actions.
class PageHeader extends StatelessWidget {
  final String title;
  final String? subtitle;
  final List<Widget>? actions;
  const PageHeader({super.key, required this.title, this.subtitle, this.actions});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.xl),
      child: Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: AppSpacing.lg,
        runSpacing: AppSpacing.sm,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(title, style: AppText.pageTitle(context)),
              if (subtitle != null) ...[
                const SizedBox(height: 4),
                Text(subtitle!, style: AppText.muted(context)),
              ],
            ],
          ),
          if (actions != null && actions!.isNotEmpty)
            Row(mainAxisSize: MainAxisSize.min, children: actions!),
        ],
      ),
    );
  }
}

/// Card with a title header and body — the standard content container.
class SectionCard extends StatelessWidget {
  final String? title;
  final Widget child;
  final Widget? trailing;
  final EdgeInsetsGeometry padding;
  const SectionCard({
    super.key,
    this.title,
    required this.child,
    this.trailing,
    this.padding = const EdgeInsets.all(AppSpacing.xl),
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Theme.of(context).cardTheme.color,
        borderRadius: AppRadius.rLg,
        border: Border.all(color: Theme.of(context).dividerTheme.color ?? AppColors.borderLight),
        boxShadow: AppShadow.card,
      ),
      padding: padding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (title != null) ...[
            Row(
              children: [
                Expanded(child: Text(title!, style: AppText.sectionTitle(context))),
                if (trailing != null) trailing!,
              ],
            ),
            const SizedBox(height: AppSpacing.lg),
          ],
          child,
        ],
      ),
    );
  }
}

class StatCard extends StatelessWidget {
  final String label;
  final String value;
  final IconData? icon;
  final Color color;
  final String? hint;
  const StatCard({super.key, required this.label, required this.value, this.icon, required this.color, this.hint});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 200,
      constraints: const BoxConstraints(minWidth: 160),
      padding: const EdgeInsets.all(AppSpacing.xl),
      decoration: BoxDecoration(
        color: Theme.of(context).cardTheme.color,
        borderRadius: AppRadius.rLg,
        border: Border.all(color: Theme.of(context).dividerTheme.color ?? AppColors.borderLight),
        boxShadow: AppShadow.card,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(AppSpacing.sm),
                decoration: BoxDecoration(color: color.withOpacity(0.12), borderRadius: AppRadius.rMd),
                child: Icon(icon ?? Icons.circle, size: 20, color: color),
              ),
              const Spacer(),
              if (hint != null)
                Text(hint!, style: Theme.of(context).textTheme.bodySmall?.copyWith(color: color)),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          Text(value, style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800, color: color)),
          const SizedBox(height: 2),
          Text(label, style: AppText.muted(context, base: Theme.of(context).textTheme.bodySmall)),
        ],
      ),
    );
  }
}

class StatusBadge extends StatelessWidget {
  final String status;
  const StatusBadge({super.key, required this.status});

  Color _color() {
    switch (status) {
      case AppConstants.statusDisetujui:
        return AppColors.success;
      case AppConstants.statusDitolak:
        return AppColors.danger;
      case AppConstants.statusProses:
        return AppColors.warning;
      case AppConstants.statusSelesai:
        return AppColors.primary;
      default:
        return AppColors.textMutedLight;
    }
  }

  IconData _icon() {
    switch (status) {
      case AppConstants.statusDisetujui:
        return Icons.check_circle_outline;
      case AppConstants.statusDitolak:
        return Icons.cancel_outlined;
      case AppConstants.statusProses:
        return Icons.autorenew;
      case AppConstants.statusSelesai:
        return Icons.verified_outlined;
      default:
        return Icons.schedule;
    }
  }

  @override
  Widget build(BuildContext context) {
    final color = _color();
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withOpacity(0.10),
        borderRadius: AppRadius.rPill,
        border: Border.all(color: color.withOpacity(0.35)),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(_icon(), size: 13, color: color),
        const SizedBox(width: 5),
        Text(status, style: TextStyle(color: color, fontWeight: FontWeight.w600, fontSize: 12)),
      ]),
    );
  }
}

class EmptyState extends StatelessWidget {
  final String title;
  final String? subtitle;
  final IconData icon;
  final Widget? action;
  const EmptyState({super.key, required this.title, this.subtitle, this.icon = Icons.inbox_outlined, this.action});

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xxl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(AppSpacing.xl),
              decoration: BoxDecoration(
                color: primary.withOpacity(0.08),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 44, color: primary.withOpacity(0.7)),
            ),
            const SizedBox(height: AppSpacing.lg),
            Text(title, style: AppText.sectionTitle(context), textAlign: TextAlign.center),
            if (subtitle != null) ...[
              const SizedBox(height: AppSpacing.xs),
              Text(subtitle!, style: AppText.muted(context), textAlign: TextAlign.center),
            ],
            if (action != null) ...[const SizedBox(height: AppSpacing.xl), action!],
          ],
        ),
      ),
    );
  }
}

class LoadingSkeleton extends StatelessWidget {
  final int lines;
  final double height;
  const LoadingSkeleton({super.key, this.lines = 3, this.height = 16});
  @override
  Widget build(BuildContext context) {
    final base = Theme.of(context).colorScheme.surfaceContainerHighest;
    return Column(
      children: List.generate(
        lines,
        (i) => Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
          child: TweenAnimationBuilder<double>(
            tween: Tween(begin: 0.4, end: 1),
            duration: const Duration(milliseconds: 900),
            curve: Curves.easeInOut,
            builder: (_, v, child) => Opacity(opacity: v, child: child),
            child: Container(
              height: height,
              width: double.infinity,
              decoration: BoxDecoration(color: base, borderRadius: AppRadius.rSm),
            ),
          ),
        ),
      ),
    );
  }
}

/// Label / value row used in detail pages.
class InfoRow extends StatelessWidget {
  final String label;
  final String value;
  const InfoRow({super.key, required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    final isNarrow = MediaQuery.of(context).size.width < 600;
    final labelWidget = Text(label, style: AppText.muted(context, base: Theme.of(context).textTheme.bodyMedium));
    final valueWidget = Text(value, style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600));
    if (isNarrow) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [labelWidget, const SizedBox(height: 2), valueWidget]),
      );
    }
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(width: 160, child: labelWidget),
          Expanded(child: valueWidget),
        ],
      ),
    );
  }
}

/// Vertical progress timeline (Menunggu → Disetujui → Proses → Selesai).
class StatusTimeline extends StatelessWidget {
  final String status;
  const StatusTimeline({super.key, required this.status});

  static const _steps = [
    AppConstants.statusMenunggu,
    AppConstants.statusDisetujui,
    AppConstants.statusProses,
    AppConstants.statusSelesai,
  ];

  Color _colorFor(String s, bool done) {
    if (s == AppConstants.statusDitolak) return AppColors.danger;
    if (!done) return AppColors.borderLight;
    switch (s) {
      case AppConstants.statusSelesai:
        return AppColors.success;
      case AppConstants.statusProses:
        return AppColors.warning;
      default:
        return AppColors.primary;
    }
  }

  @override
  Widget build(BuildContext context) {
    final rejected = status == AppConstants.statusDitolak;
    final currentIdx = rejected ? -1 : _steps.indexOf(status);
    final steps = rejected
        ? [..._steps, AppConstants.statusDitolak]
        : _steps;
    final activeIdx = rejected ? steps.length - 1 : currentIdx;

    return Column(
      children: List.generate(steps.length, (i) {
        final done = i <= activeIdx && activeIdx >= 0;
        final isCurrent = i == activeIdx;
        final color = _colorFor(steps[i], done);
        final last = i == steps.length - 1;
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Column(children: [
              AnimatedContainer(
                duration: AppMotion.normal,
                width: isCurrent ? 26 : 22,
                height: isCurrent ? 26 : 22,
                decoration: BoxDecoration(
                  color: done ? color : Colors.transparent,
                  shape: BoxShape.circle,
                  border: Border.all(color: done ? color : AppColors.borderLight, width: 2),
                ),
                child: done ? const Icon(Icons.check, size: 14, color: Colors.white) : null,
              ),
              if (!last)
                Container(width: 2, height: 26, color: done ? color : AppColors.borderLight),
            ]),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Text(
                  steps[i],
                  style: TextStyle(
                    fontWeight: isCurrent ? FontWeight.w700 : FontWeight.w500,
                    color: done ? null : AppColors.textMutedLight,
                  ),
                ),
              ),
            ),
          ],
        );
      }),
    );
  }
}

/// Grid of evidence photos with tap-to-preview.
class EvidenceGallery extends StatelessWidget {
  final List<String> urls;
  const EvidenceGallery({super.key, required this.urls});

  @override
  Widget build(BuildContext context) {
    if (urls.isEmpty) return const SizedBox.shrink();
    return Wrap(
      spacing: AppSpacing.md,
      runSpacing: AppSpacing.md,
      children: urls.map((u) => _thumb(context, u)).toList(),
    );
  }

  Widget _thumb(BuildContext context, String url) {
    return Semantics(
      label: 'Foto bukti aduan',
      button: true,
      child: GestureDetector(
      onTap: () => showDialog(
        context: context,
        builder: (_) => Dialog(
          backgroundColor: Colors.transparent,
          child: ClipRRect(
            borderRadius: AppRadius.rLg,
            child: InteractiveViewer(
              child: CachedNetworkImage(
                imageUrl: url,
                fit: BoxFit.contain,
                placeholder: (_, __) => const SizedBox(width: 240, height: 240, child: Center(child: CircularProgressIndicator())),
                errorWidget: (_, __, ___) => const SizedBox(width: 240, height: 240, child: Icon(Icons.broken_image_outlined, color: AppColors.textMutedLight)),
              ),
            ),
          ),
        ),
      ),
      child: Hero(
        tag: url,
        child: ClipRRect(
          borderRadius: AppRadius.rMd,
          child: CachedNetworkImage(
            imageUrl: url,
            width: 96,
            height: 96,
            fit: BoxFit.cover,
            placeholder: (_, __) => Container(width: 96, height: 96, color: AppColors.borderLight),
            errorWidget: (_, __, ___) => Container(
              width: 96,
              height: 96,
              color: AppColors.borderLight,
              child: const Icon(Icons.broken_image_outlined, color: AppColors.textMutedLight),
            ),
          ),
        ),
      ),
    ),
    );
  }
}

/// Convenience helper for showing a floating toast.
class Toast {
  static void show(BuildContext context, String message, {bool error = false}) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Row(children: [
            Icon(error ? Icons.error_outline : Icons.check_circle_outline, size: 18, color: Colors.white),
            const SizedBox(width: 10),
            Expanded(child: Text(message)),
          ]),
          backgroundColor: error ? AppColors.danger : const Color(0xFF1E293B),
        ),
      );
  }
}
