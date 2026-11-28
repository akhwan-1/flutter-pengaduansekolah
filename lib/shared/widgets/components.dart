import 'package:cached_network_image/cached_network_image.dart';
import 'package:material_ui/material_ui.dart';
import '../../core/l10n/l10n.dart';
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
  final Widget? leading;
  final EdgeInsetsGeometry padding;
  final Clip clipBehavior;
  const SectionCard({
    super.key,
    this.title,
    required this.child,
    this.trailing,
    this.leading,
    this.padding = const EdgeInsets.all(AppSpacing.lg),
    this.clipBehavior = Clip.none,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      clipBehavior: clipBehavior,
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
                if (leading != null) ...[leading!, const SizedBox(width: 12)],
                Expanded(child: Text(title!, style: AppText.sectionTitle(context))),
                ?trailing,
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
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.lg),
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
                decoration: BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: AppRadius.rMd),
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

/// Grid yang menyesuaikan jumlah kolom dengan lebar kontainer.
class ResponsiveGrid extends StatelessWidget {
  final List<Widget> children;
  final double minTileWidth;
  final double spacing;

  const ResponsiveGrid({
    super.key,
    required this.children,
    this.minTileWidth = 220,
    this.spacing = AppSpacing.lg,
  });

  @override
  Widget build(BuildContext context) {
    if (children.isEmpty) return const SizedBox.shrink();
    return LayoutBuilder(
      builder: (context, c) {
        final cols = (((c.maxWidth + spacing) / (minTileWidth + spacing)).floor())
            .clamp(1, children.length);
        final rows = <List<Widget>>[];
        for (var i = 0; i < children.length; i += cols) {
          rows.add(children.sublist(i, i + cols > children.length ? children.length : i + cols));
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var r = 0; r < rows.length; r++)
              Padding(
                padding: EdgeInsets.only(bottom: r == rows.length - 1 ? 0 : spacing),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (final w in rows[r]) Expanded(child: w),
                    for (var i = rows[r].length; i < cols; i++) const Expanded(child: SizedBox()),
                  ],
                ),
              ),
          ],
        );
      },
    );
  }
}

/// Kartu konten yang dapat diklik: hover (angkat + bayangan), ripple, fokus.
class HoverCard extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry padding;
  final BorderRadius? borderRadius;

  const HoverCard({
    super.key,
    required this.child,
    this.onTap,
    this.padding = const EdgeInsets.all(AppSpacing.lg),
    this.borderRadius,
  });

  @override
  State<HoverCard> createState() => _HoverCardState();
}

class _HoverCardState extends State<HoverCard> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final radius = widget.borderRadius ?? AppRadius.rLg;
    final interactive = widget.onTap != null;

    return MouseRegion(
      onEnter: interactive ? (_) => setState(() => _hover = true) : null,
      onExit: interactive ? (_) => setState(() => _hover = false) : null,
      cursor: interactive ? SystemMouseCursors.click : MouseCursor.defer,
      child: AnimatedContainer(
        duration: AppMotion.fast,
        curve: AppMotion.curve,
        transform: Matrix4.translationValues(0, _hover ? -3 : 0, 0),
        decoration: BoxDecoration(
          color: Theme.of(context).cardTheme.color,
          borderRadius: radius,
          border: Border.all(color: Theme.of(context).dividerTheme.color ?? AppColors.borderLight),
          boxShadow: _hover && interactive ? AppShadow.raisedFor(context) : AppShadow.cardFor(context),
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            onTap: widget.onTap,
            borderRadius: radius,
            child: Padding(padding: widget.padding, child: widget.child),
          ),
        ),
      ),
    );
  }
}

String _statusLabel(BuildContext context, String status) {
  final key = 'status.${status.toLowerCase()}';
  final t = context.tr(key);
  return t == key ? status : t;
}
class StatusBadge extends StatelessWidget {
  final String status;
  const StatusBadge({super.key, required this.status});

  Color _color(BuildContext context) {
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
        return Theme.of(context).brightness == Brightness.dark
            ? AppColors.textMutedDark
            : AppColors.textMutedLight;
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
    final color = _color(context);
    final label = _label(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: AppRadius.rPill,
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(_icon(), size: 13, color: color),
        const SizedBox(width: 5),
        Text(label, style: TextStyle(color: color, fontWeight: FontWeight.w600, fontSize: 12)),
      ]),
    );
  }

  String _label(BuildContext context) {
    final key = 'status.${status.toLowerCase()}';
    final t = context.tr(key);
    return t == key ? status : t;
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
                color: primary.withValues(alpha: 0.08),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 44, color: primary.withValues(alpha: 0.7)),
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

  Color _colorFor(BuildContext context, String s, bool done) {
    if (s == AppConstants.statusDitolak) return AppColors.danger;
    if (!done) return Theme.of(context).dividerTheme.color ?? AppColors.borderLight;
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
    final pendingColor = Theme.of(context).dividerTheme.color ?? AppColors.borderLight;
    final pendingText = AppText.muted(context);

    return Column(
      children: List.generate(steps.length, (i) {
        final done = i <= activeIdx && activeIdx >= 0;
        final isCurrent = i == activeIdx;
        final color = _colorFor(context, steps[i], done);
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
                  border: Border.all(color: done ? color : pendingColor, width: 2),
                ),
                child: done ? const Icon(Icons.check, size: 14, color: Colors.white) : null,
              ),
              if (!last)
                Container(width: 2, height: 26, color: done ? color : pendingColor),
            ]),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(top: 2),
                  child: Text(
                    _statusLabel(context, steps[i]),
                    style: TextStyle(
                    fontWeight: isCurrent ? FontWeight.w700 : FontWeight.w500,
                    color: done ? null : pendingText.color,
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
    final placeholderColor = Theme.of(context).colorScheme.surfaceContainerHighest;
    final brokenColor = AppText.muted(context).color;
    return Semantics(
      label: 'Foto bukti aduan',
      button: true,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: AppRadius.rMd,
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
                    placeholder: (_, _) => const SizedBox(width: 240, height: 240, child: Center(child: CircularProgressIndicator())),
                    errorWidget: (_, _, _) => SizedBox(
                      width: 240,
                      height: 240,
                      child: Icon(Icons.broken_image_outlined, color: brokenColor),
                    ),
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
                placeholder: (_, _) => Container(width: 96, height: 96, color: placeholderColor),
                errorWidget: (_, _, _) => Container(
                  width: 96,
                  height: 96,
                  color: placeholderColor,
                  child: Icon(Icons.broken_image_outlined, color: brokenColor),
                ),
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
    final successBg =
        Theme.of(context).snackBarTheme.backgroundColor ?? const Color(0xFF1E293B);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Row(children: [
            Icon(error ? Icons.error_outline : Icons.check_circle_outline, size: 18, color: Colors.white),
            const SizedBox(width: 10),
            Expanded(child: Text(message)),
          ]),
          backgroundColor: error ? AppColors.danger : successBg,
        ),
      );
  }
}
