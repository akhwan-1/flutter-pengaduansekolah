import 'package:material_ui/material_ui.dart';

/// Design tokens — single source of truth for spacing, radius, shadow, motion.
class AppSpacing {
  static const xs = 4.0;
  static const sm = 8.0;
  static const md = 12.0;
  static const lg = 16.0;
  static const xl = 24.0;
  static const xxl = 32.0;
  static const xxxl = 48.0;

  static const pagePadMobile = EdgeInsets.all(16);
  static const pagePadDesktop = EdgeInsets.all(32);
}

class AppRadius {
  static const sm = 8.0;
  static const md = 12.0;
  static const lg = 16.0;
  static const xl = 20.0;
  static const xxl = 24.0;
  static const pill = 999.0;

  static BorderRadius get rSm => BorderRadius.circular(sm);
  static BorderRadius get rMd => BorderRadius.circular(md);
  static BorderRadius get rLg => BorderRadius.circular(lg);
  static BorderRadius get rXl => BorderRadius.circular(xl);
  static BorderRadius get rXxl => BorderRadius.circular(xxl);
  static BorderRadius get rPill => BorderRadius.circular(pill);
}

class AppShadow {
  static final card = [
    BoxShadow(
      color: const Color(0xFF0F172A).withOpacity(0.05),
      blurRadius: 12,
      offset: const Offset(0, 4),
    ),
  ];
  static final raised = [
    BoxShadow(
      color: const Color(0xFF0F172A).withOpacity(0.10),
      blurRadius: 24,
      offset: const Offset(0, 8),
    ),
  ];

  /// Bayangan yang menyesuaikan kecerahan tema (lebih pekat di mode gelap).
  static List<BoxShadow> cardFor(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return [
      BoxShadow(
        color: (dark ? const Color(0xFF000000) : const Color(0xFF0F172A))
            .withOpacity(dark ? 0.35 : 0.05),
        blurRadius: 12,
        offset: const Offset(0, 4),
      ),
    ];
  }

  static List<BoxShadow> raisedFor(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return [
      BoxShadow(
        color: (dark ? const Color(0xFF000000) : const Color(0xFF0F172A))
            .withOpacity(dark ? 0.45 : 0.10),
        blurRadius: 24,
        offset: const Offset(0, 8),
      ),
    ];
  }
}

class AppMotion {
  static const fast = Duration(milliseconds: 150);
  static const normal = Duration(milliseconds: 250);
  static const slow = Duration(milliseconds: 400);
  static const curve = Curves.easeOutCubic;
}

class AppBreakpoint {
  static const mobile = 600.0;
  static const tablet = 900.0;
  static const desktop = 1200.0;
}
