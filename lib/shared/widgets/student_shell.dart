import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../core/l10n/l10n.dart';
import '../../core/theme.dart';
import '../../core/tokens.dart';
import '../../features/auth/auth_provider.dart';
import 'logo.dart';
import 'shell_top_bar.dart';
import 'side_nav.dart';

class StudentShell extends StatelessWidget {
  final Widget child;
  const StudentShell({super.key, required this.child});

  static const _items = [
    (Icons.home_rounded, Icons.home_outlined, 'nav.home', '/app'),
    (Icons.add_circle_rounded, Icons.add_circle_outline, 'nav.new', '/app/complaints/new'),
    (Icons.assignment_rounded, Icons.assignment_outlined, 'nav.mine', '/app/complaints'),
    (Icons.person_rounded, Icons.person_outline, 'nav.profile', '/app/profile'),
  ];

  int _index(String loc) {
    if (loc.startsWith('/app/complaints/new')) return 1;
    if (loc.startsWith('/app/complaints')) return 2;
    if (loc.startsWith('/app/profile')) return 3;
    return 0;
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    final loc = GoRouterState.of(context).uri.path;
    final idx = _index(loc);
    final canPop = GoRouter.of(context).canPop();

    if (width >= AppBreakpoint.tablet) {
      final isDesktop = width >= AppBreakpoint.desktop;
      return Scaffold(
        body: Row(
          children: [
            _Sidebar(width: isDesktop ? 256 : 84, compact: !isDesktop, idx: idx),
            Expanded(
              child: Column(
                children: [
                  ShellTopBar(
                    leading: canPop ? const ShellBackButton() : null,
                    actions: shellActions(context),
                  ),
                  Expanded(child: child),
                ],
              ),
            ),
          ],
        ),
      );
    }

    return Scaffold(
      appBar: ShellTopBar(
        leading: canPop
            ? const ShellBackButton()
            : const Padding(
                padding: EdgeInsets.only(left: AppSpacing.sm),
                child: LogoMark(size: 26),
              ),
        actions: shellActions(context),
      ),
      body: child,
      bottomNavigationBar: NavigationBar(
        selectedIndex: idx,
        onDestinationSelected: (i) => context.go(_items[i].$4),
        height: 68,
        backgroundColor: Theme.of(context).cardTheme.color,
        indicatorColor: AppColors.primary.withValues(alpha: 0.12),
        destinations: [
          for (final it in _items)
            NavigationDestination(
              icon: Icon(it.$2),
              selectedIcon: Icon(it.$1, color: AppColors.primary),
              label: context.tr(it.$3),
              tooltip: context.tr(it.$3),
            ),
        ],
      ),
    );
  }
}

class _Sidebar extends StatelessWidget {
  final double width;
  final bool compact;
  final int idx;
  const _Sidebar({required this.width, required this.compact, required this.idx});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final p = auth.profile ?? const <String, dynamic>{};
    final nama = (p['nama'] as String?) ?? context.tr('util.student');
    final kelas = p['kelas'] as String?;
    final subtitle = kelas != null && kelas.isNotEmpty ? '${context.tr('reg.kelas')} $kelas' : context.tr('util.student');

    return Container(
      width: width,
      decoration: const BoxDecoration(
        gradient: AppGradients.brandDeep,
        border: Border(right: BorderSide(color: Color(0x1FFFFFFF))),
      ),
      child: Column(
        children: [
          const SizedBox(height: AppSpacing.xl),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: compact ? 16 : AppSpacing.xl),
            child: compact
                ? const LogoMark(size: 38, tone: LogoTone.white)
                : AppLogo(
                    markSize: 38,
                    tone: LogoTone.white,
                    label: context.tr('landing.brand'),
                    tagline: context.tr('landing.tagline'),
                    textColor: Colors.white,
                    taglineColor: Colors.white70,
                    spacing: 12,
                  ),
          ),
          const SizedBox(height: AppSpacing.xxl),
          if (!compact) SideNavSectionLabel(text: context.tr('nav.menu')),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
              children: [
                for (var i = 0; i < StudentShell._items.length; i++)
                  SideNavItem(
                    icon: StudentShell._items[i].$2,
                    activeIcon: StudentShell._items[i].$1,
                    label: context.tr(StudentShell._items[i].$3),
                    selected: i == idx,
                    compact: compact,
                    onTap: () => context.go(StudentShell._items[i].$4),
                  ),
              ],
            ),
          ),
          SideNavAccount(
            icon: Icons.person_rounded,
            title: nama,
            subtitle: compact ? null : subtitle,
            compact: compact,
            onTap: () => context.go('/app/profile'),
          ),
        ],
      ),
    );
  }
}
