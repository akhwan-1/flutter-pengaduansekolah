import 'package:material_ui/material_ui.dart';
import '../../core/theme.dart';
import '../../core/tokens.dart';

/// Label seksi pada sidebar (mis. "MENU").
class SideNavSectionLabel extends StatelessWidget {
  final String text;

  /// true = di atas latar gelap, false = di atas latar terang.
  final bool onDark;
  const SideNavSectionLabel({super.key, required this.text, this.onDark = true});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg, vertical: AppSpacing.sm),
      child: Align(
        alignment: Alignment.centerLeft,
        child: Text(
          text,
          style: TextStyle(
            color: onDark ? const Color(0x61FFFFFF) : AppColors.textMutedLight,
            fontSize: 11,
            fontWeight: FontWeight.w700,
            letterSpacing: 1.2,
          ),
        ),
      ),
    );
  }
}

/// Item navigasi sidebar: punya state hover, splash/ripple, focus, tooltip
/// (saat compact), dan animasi transisi ikon/latar terpilih.
class SideNavItem extends StatefulWidget {
  final IconData icon;
  final IconData activeIcon;
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final bool compact;

  /// Titik penanda aktif di ujung kanan.
  final bool showDot;
  final Color dotColor;
  final EdgeInsetsGeometry? margin;

  /// true = di atas latar gelap (sidebar gradien), false = di atas latar terang.
  final bool onDark;

  const SideNavItem({
    super.key,
    required this.icon,
    required this.activeIcon,
    required this.label,
    required this.selected,
    required this.onTap,
    this.compact = false,
    this.showDot = true,
    this.dotColor = Colors.white,
    this.margin,
    this.onDark = true,
  });

  @override
  State<SideNavItem> createState() => _SideNavItemState();
}

class _SideNavItemState extends State<SideNavItem> {
  bool _hover = false;
  bool _focus = false;

  Color _fg(BuildContext context) {
    if (widget.onDark) {
      if (widget.selected) return Colors.white;
      return _hover || _focus ? Colors.white : const Color(0xCCFFFFFF); // white80
    }
    if (widget.selected) return AppColors.primary;
    return _hover || _focus
        ? Theme.of(context).colorScheme.onSurface
        : AppText.muted(context).color ?? AppColors.textMutedLight;
  }

  Color _bg(BuildContext context) {
    if (widget.onDark) {
      if (widget.selected) return const Color(0x2EFFFFFF); // white18
      if (_hover || _focus) return const Color(0x14FFFFFF); // white8
      return Colors.transparent;
    }
    if (widget.selected) return AppColors.primary.withValues(alpha: 0.10);
    if (_hover || _focus) return Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.05);
    return Colors.transparent;
  }

  Color _ring(BuildContext context) => widget.onDark
      ? const Color(0x66FFFFFF) // white40
      : AppColors.primary.withValues(alpha: 0.45);

  Color _dot(BuildContext context) =>
      widget.onDark ? widget.dotColor : AppColors.primary;

  @override
  Widget build(BuildContext context) {
    final compact = widget.compact;

    Widget content;
    if (compact) {
      content = Center(
        child: Icon(
          widget.selected ? widget.activeIcon : widget.icon,
          color: _fg(context),
          size: 22,
        ),
      );
    } else {
      content = Row(
        children: [
          AnimatedSwitcher(
            duration: AppMotion.fast,
            switchInCurve: AppMotion.curve,
            switchOutCurve: AppMotion.curve,
            transitionBuilder: (child, anim) =>
                FadeTransition(opacity: anim, child: ScaleTransition(scale: anim, child: child)),
            child: Icon(
              widget.selected ? widget.activeIcon : widget.icon,
              key: ValueKey<bool>(widget.selected),
              color: _fg(context),
              size: 21,
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Text(
              widget.label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: _fg(context),
                fontSize: 14,
                fontWeight: widget.selected ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ),
          if (widget.selected && widget.showDot)
            Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(color: _dot(context), shape: BoxShape.circle),
            ),
        ],
      );
    }

    final item = Material(
      type: MaterialType.transparency,
      child: InkWell(
        borderRadius: AppRadius.rMd,
        onTap: widget.onTap,
        onHover: (v) => setState(() => _hover = v),
        onFocusChange: (v) => setState(() => _focus = v),
        child: AnimatedContainer(
          duration: AppMotion.fast,
          curve: AppMotion.curve,
          padding: compact
              ? const EdgeInsets.symmetric(vertical: AppSpacing.md)
              : const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
          decoration: BoxDecoration(
            color: _bg(context),
            borderRadius: AppRadius.rMd,
            border: Border.all(
              color: _focus && !_hover ? _ring(context) : Colors.transparent,
              width: 1,
            ),
          ),
          child: content,
        ),
      ),
    );

    return Padding(
      padding: widget.margin ?? const EdgeInsets.symmetric(vertical: 3),
      child: compact
          ? Tooltip(
              message: widget.label,
              preferBelow: false,
              child: item,
            )
          : item,
    );
  }
}

/// Kartu akun di kaki sidebar: punya hover & ripple, menampilkan identitas
/// pengguna sebenarnya.
class SideNavAccount extends StatefulWidget {
  final IconData icon;
  final String title;
  final String? subtitle;
  final VoidCallback onTap;
  final bool compact;

  const SideNavAccount({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
    required this.onTap,
    this.compact = false,
  });

  @override
  State<SideNavAccount> createState() => _SideNavAccountState();
}

class _SideNavAccountState extends State<SideNavAccount> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final card = Material(
      type: MaterialType.transparency,
      child: InkWell(
        borderRadius: AppRadius.rMd,
        onTap: widget.onTap,
        onHover: (v) => setState(() => _hover = v),
        child: AnimatedContainer(
          duration: AppMotion.fast,
          curve: AppMotion.curve,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: _hover ? const Color(0x1FFFFFFF) : const Color(0x0FFFFFFF), // white 12/6
            borderRadius: AppRadius.rMd,
            border: Border.all(color: const Color(0x1FFFFFFF)),
          ),
          child: widget.compact
              ? const Center(child: Icon(Icons.person_rounded, color: Colors.white70, size: 20))
              : Row(
                  children: [
                    CircleAvatar(
                      radius: 16,
                      backgroundColor: const Color(0x33FFFFFF),
                      child: Icon(widget.icon, color: Colors.white, size: 18),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            widget.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w600,
                              fontSize: 13,
                            ),
                          ),
                          if (widget.subtitle != null)
                            Text(
                              widget.subtitle!,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(color: Colors.white60, fontSize: 11),
                            ),
                        ],
                      ),
                    ),
                    const Icon(Icons.chevron_right_rounded, color: Colors.white54, size: 18),
                  ],
                ),
        ),
      ),
    );

    return Padding(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: widget.compact
          ? Tooltip(message: widget.title, preferBelow: false, child: card)
          : card,
    );
  }
}
