import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme.dart';
import '../../core/tokens.dart';

class AdminShell extends StatelessWidget {
  final Widget child;
  const AdminShell({super.key, required this.child});

  static const _items = [
    (Icons.dashboard_rounded, Icons.dashboard_outlined, 'Dashboard', '/admin'),
    (Icons.inbox_rounded, Icons.inbox_outlined, 'Aduan', '/admin/complaints'),
    (Icons.category_rounded, Icons.category_outlined, 'Kategori', '/admin/kategori'),
    (Icons.people_rounded, Icons.people_outlined, 'Pengguna', '/admin/users'),
    (Icons.settings_rounded, Icons.settings_outlined, 'Pengaturan', '/admin/settings'),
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

    if (width >= AppBreakpoint.tablet) {
      final isDesktop = width >= AppBreakpoint.desktop;
      return Scaffold(
        body: Row(
          children: [
            _AdminSidebar(width: isDesktop ? 260 : 84, compact: !isDesktop, idx: idx),
            Expanded(child: child),
          ],
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Admin Panel'),
        leading: Builder(
          builder: (ctx) => IconButton(
            icon: const Icon(Icons.menu_rounded),
            tooltip: 'Buka menu',
            onPressed: () => Scaffold.of(ctx).openDrawer(),
          ),
        ),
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
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [Color(0xFF1E293B), Color(0xFF0F172A)],
              ),
            ),
            child: const Row(
              children: [
                Icon(Icons.admin_panel_settings_rounded, color: Colors.white, size: 30),
                SizedBox(width: 12),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Admin Panel', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 17)),
                    Text('Pengaduan Sarana Sekolah', style: TextStyle(color: Colors.white60, fontSize: 12)),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 10),
              children: [
                for (var i = 0; i < AdminShell._items.length; i++)
                  _drawerItem(context, i, AdminShell._items[i]),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _drawerItem(BuildContext context, int i, (IconData, IconData, String, String) item) {
    final selected = i == idx;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Material(
        color: selected ? AppColors.primary.withOpacity(0.10) : Colors.transparent,
        borderRadius: AppRadius.rMd,
        child: GestureDetector(
          onTap: () {
            Navigator.pop(context);
            context.go(item.$4);
          },
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
            child: Row(
              children: [
                Icon(selected ? item.$1 : item.$2, color: selected ? AppColors.primary : AppColors.textMutedLight, size: 21),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    item.$3,
                    style: TextStyle(
                      color: selected ? AppColors.primary : null,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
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
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF1E293B), Color(0xFF0F172A)],
        ),
      ),
      child: Column(
        children: [
          const SizedBox(height: 28),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: compact ? 18 : 20),
            child: compact
                ? Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(color: Colors.white.withOpacity(0.10), borderRadius: AppRadius.rMd),
                    child: const Icon(Icons.admin_panel_settings_rounded, color: Colors.white, size: 24),
                  )
                : const Row(
                    children: [
                      Icon(Icons.admin_panel_settings_rounded, color: Colors.white, size: 28),
                      SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Admin Panel', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 17, height: 1.1)),
                            Text('Pengaduan Sarana Sekolah', style: TextStyle(color: Colors.white60, fontSize: 12)),
                          ],
                        ),
                      ),
                    ],
                  ),
          ),
          const SizedBox(height: 36),
          if (!compact)
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 24, vertical: 8),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text('MENU', style: TextStyle(color: Colors.white38, fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: 1.2)),
              ),
            ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              children: [
                for (var i = 0; i < AdminShell._items.length; i++)
                  _navItem(context, i, AdminShell._items[i]),
              ],
            ),
          ),
          if (!compact)
            Padding(
              padding: const EdgeInsets.all(16),
              child: GestureDetector(
                onTap: () => context.go('/admin/settings'),
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.06),
                    borderRadius: AppRadius.rMd,
                    border: Border.all(color: Colors.white12),
                  ),
                  child: const Row(
                    children: [
                      CircleAvatar(radius: 16, backgroundColor: Colors.white24, child: Icon(Icons.shield_outlined, color: Colors.white, size: 18)),
                      SizedBox(width: 10),
                      Expanded(child: Text('Administrator', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 13))),
                      Icon(Icons.chevron_right, color: Colors.white54, size: 18),
                    ],
                  ),
                ),
              ),
            ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }

  Widget _navItem(BuildContext context, int i, (IconData, IconData, String, String) item) {
    final selected = i == idx;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Material(
        color: selected ? Colors.white.withOpacity(0.12) : Colors.transparent,
        borderRadius: AppRadius.rMd,
        child: GestureDetector(
          onTap: () => context.go(item.$4),
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: compact ? 12 : 14, vertical: 12),
            child: compact
                ? Icon(selected ? item.$1 : item.$2, color: Colors.white, size: 22)
                : Row(
                    children: [
                      Icon(selected ? item.$1 : item.$2, color: selected ? Colors.white : Colors.white70, size: 21),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          item.$3,
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                            fontSize: 14,
                          ),
                        ),
                      ),
                      if (selected)
                        Container(
                          width: 6,
                          height: 6,
                          decoration: const BoxDecoration(color: AppColors.accent, shape: BoxShape.circle),
                        ),
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}
