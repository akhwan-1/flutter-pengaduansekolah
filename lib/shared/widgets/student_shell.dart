import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme.dart';
import '../../core/tokens.dart';

class StudentShell extends StatelessWidget {
  final Widget child;
  const StudentShell({super.key, required this.child});

  static const _items = [
    (Icons.home_rounded, Icons.home_outlined, 'Beranda', '/app'),
    (Icons.add_circle_rounded, Icons.add_circle_outline, 'Buat Aduan', '/app/complaints/new'),
    (Icons.assignment_rounded, Icons.assignment_outlined, 'Aduan Saya', '/app/complaints'),
    (Icons.person_rounded, Icons.person_outline, 'Profil', '/app/profile'),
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

    if (width >= AppBreakpoint.tablet) {
      final isDesktop = width >= AppBreakpoint.desktop;
      return Scaffold(
        body: Row(
          children: [
            _Sidebar(width: isDesktop ? 248 : 84, compact: !isDesktop, idx: idx),
            Expanded(child: child),
          ],
        ),
      );
    }

    return Scaffold(
      body: child,
      bottomNavigationBar: NavigationBar(
        selectedIndex: idx,
        onDestinationSelected: (i) => context.go(_items[i].$4),
        height: 68,
        backgroundColor: Theme.of(context).cardTheme.color,
        indicatorColor: AppColors.primary.withOpacity(0.12),
        destinations: [
          for (final it in _items)
            NavigationDestination(
              icon: Icon(it.$2),
              selectedIcon: Icon(it.$1, color: AppColors.primary),
              label: it.$3,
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
    return Container(
      width: width,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF4F46E5), Color(0xFF4338CA), Color(0xFF3730A3)],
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
                    decoration: BoxDecoration(color: Colors.white.withOpacity(0.15), borderRadius: AppRadius.rMd),
                    child: const Icon(Icons.school_rounded, color: Colors.white, size: 24),
                  )
                : const Row(
                    children: [
                      Icon(Icons.school_rounded, color: Colors.white, size: 28),
                      SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Pengaduan', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 17, height: 1.1)),
                            Text('Sarana Sekolah', style: TextStyle(color: Colors.white70, fontSize: 12)),
                          ],
                        ),
                      ),
                    ],
                  ),
          ),
          const SizedBox(height: 36),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              children: [
                for (var i = 0; i < StudentShell._items.length; i++)
                  _navItem(context, i, StudentShell._items[i]),
              ],
            ),
          ),
          if (!compact)
            Padding(
              padding: const EdgeInsets.all(16),
              child: GestureDetector(
                onTap: () => context.go('/app/profile'),
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.12),
                    borderRadius: AppRadius.rMd,
                  ),
                  child: const Row(
                    children: [
                      CircleAvatar(radius: 16, backgroundColor: Colors.white24, child: Icon(Icons.person, color: Colors.white, size: 18)),
                      SizedBox(width: 10),
                      Expanded(child: Text('Akun Siswa', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 13))),
                      Icon(Icons.chevron_right, color: Colors.white70, size: 18),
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
        color: selected ? Colors.white.withOpacity(0.18) : Colors.transparent,
        borderRadius: AppRadius.rMd,
        child: GestureDetector(
          onTap: () => context.go(item.$4),
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: compact ? 12 : 14, vertical: 12),
            child: compact
                ? Icon(selected ? item.$1 : item.$2, color: Colors.white, size: 22)
                : Row(
                    children: [
                      Icon(selected ? item.$1 : item.$2, color: Colors.white, size: 21),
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
                      if (selected) Container(width: 4, height: 4, decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle)),
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}
