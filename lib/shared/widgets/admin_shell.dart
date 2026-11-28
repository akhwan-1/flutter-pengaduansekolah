import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import '../../core/l10n/l10n.dart';
import '../../core/theme.dart';
import '../../core/tokens.dart';
import 'logo.dart';
import 'shell_top_bar.dart';
import 'side_nav.dart';

class AdminShell extends StatelessWidget {
  final Widget child;
  const AdminShell({super.key, required this.child});

  static const _items = [
    (Icons.dashboard_rounded, Icons.dashboard_outlined, 'nav.dashboard', '/admin'),
    (Icons.inbox_rounded, Icons.inbox_outlined, 'nav.complaints', '/admin/complaints'),
    (Icons.category_rounded, Icons.category_outlined, 'nav.categories', '/admin/kategori'),
    (Icons.people_rounded, Icons.people_outlined, 'nav.users', '/admin/users'),
    (Icons.settings_rounded, Icons.settings_outlined, 'nav.settings', '/admin/settings'),
  ];

  int _index(String loc) {
    if (loc.startsWith('/admin/complaints')) return 1;
    if (loc.startsWith('/admin/kategori')) return 2;
    if (loc.startsWith('/admin/users')) return 3;
    if (loc.startsWith('/admin/settings')) return 4;
    return 0;
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    final loc = GoRouterState.of(context).uri.path;
    final idx = _index(loc);
    final canPop = GoRouter.of(context).canPop();
    final actions = shellActions(context, profileRoute: '/admin/settings');

    if (width >= AppBreakpoint.tablet) {
      final isDesktop = width >= AppBreakpoint.desktop;
      return Scaffold(
        body: Row(
          children: [
            _AdminSidebar(width: isDesktop ? 260 : 84, compact: !isDesktop, idx: idx),
            Expanded(
              child: Column(
                children: [
                  ShellTopBar(
                    leading: canPop ? const ShellBackButton() : null,
                    actions: actions,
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
        leading: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Builder(
              builder: (ctx) => IconButton(
                icon: const Icon(Icons.menu_rounded),
                tooltip: context.tr('util.openMenu'),
                onPressed: () => Scaffold.of(ctx).openDrawer(),
              ),
            ),
            if (canPop) const ShellBackButton(),
          ],
        ),
        actions: actions,
      ),
      drawer: _AdminDrawer(idx: idx),
      body: child,
    );
  }
}

class _AdminDrawer extends StatelessWidget {
  final int idx;
  const _AdminDrawer({required this.idx});

  @override
  Widget build(BuildContext context) {
    return Drawer(
      child: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(20, 40, 20, 24),
            decoration: const BoxDecoration(gradient: AppGradients.adminSide),
            child: Row(
              children: [
                const LogoMark(size: 30, tone: LogoTone.white),
                const SizedBox(width: 12),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('${context.tr('landing.brand')} ${context.tr('landing.tagline')}',
                        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 16)),
                    Text(context.tr('nav.adminPanel'),
                        style: const TextStyle(color: Colors.white60, fontSize: 12)),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          SideNavSectionLabel(text: context.tr('nav.menu'), onDark: false),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
              children: [
                for (var i = 0; i < AdminShell._items.length; i++)
                  SideNavItem(
                    icon: AdminShell._items[i].$2,
                    activeIcon: AdminShell._items[i].$1,
                    label: context.tr(AdminShell._items[i].$3),
                    selected: i == idx,
                    onDark: false,
                    showDot: false,
                    onTap: () {
                      Navigator.pop(context);
                      context.go(AdminShell._items[i].$4);
                    },
                  ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
        ],
      ),
    );
  }
}

class _AdminSidebar extends StatelessWidget {
  final double width;
  final bool compact;
  final int idx;
  const _AdminSidebar({required this.width, required this.compact, required this.idx});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      decoration: const BoxDecoration(
        gradient: AppGradients.adminSide,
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
                    label: '${context.tr('landing.brand')} ${context.tr('landing.tagline')}',
                    tagline: context.tr('nav.adminPanel'),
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
                for (var i = 0; i < AdminShell._items.length; i++)
                  SideNavItem(
                    icon: AdminShell._items[i].$2,
                    activeIcon: AdminShell._items[i].$1,
                    label: context.tr(AdminShell._items[i].$3),
                    selected: i == idx,
                    compact: compact,
                    dotColor: AppColors.accent,
                    onTap: () => context.go(AdminShell._items[i].$4),
                  ),
              ],
            ),
          ),
          SideNavAccount(
            icon: Icons.shield_outlined,
            title: context.tr('util.administrator'),
            subtitle: compact ? null : context.tr('nav.adminDesc'),
            compact: compact,
            onTap: () => context.go('/admin/settings'),
          ),
        ],
      ),
    );
  }
}
