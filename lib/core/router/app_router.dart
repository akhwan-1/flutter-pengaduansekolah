import 'package:go_router/go_router.dart';
import '../constants.dart';
import '../supabase_client.dart';
import '../../features/auth/auth_provider.dart';
import '../../features/landing/landing_page.dart';
import '../../features/auth/login_page.dart';
import '../../features/auth/register_page.dart';
import '../../features/aspirasi/form_page.dart';
import '../../features/aspirasi/status_page.dart';
import '../../features/aspirasi/detail_siswa_page.dart';
import '../../features/student/home_page.dart';
import '../../features/student/profile_page.dart';
import '../../features/admin/admin_dashboard.dart';
import '../../features/admin/complaints_page.dart';
import '../../features/admin/detail_admin_page.dart';
import '../../features/admin/kategori_page.dart';
import '../../features/admin/users_page.dart';
import '../../features/admin/settings_page.dart';
import '../../shared/widgets/student_shell.dart';
import '../../shared/widgets/admin_shell.dart';

GoRouter createAppRouter(AuthProvider auth) {
  return GoRouter(
    initialLocation: '/',
    refreshListenable: auth,
    redirect: (ctx, state) {
      final loc = state.matchedLocation;
      final loggedIn = supabase.auth.currentUser != null;
      final profile = auth.profile;
      final role = profile?['role'] as String?;
      final status = profile?['account_status'] as String? ?? 'active';

      // Public routes
      if (loc == '/' || loc == '/login' || loc == '/register') {
        if (loggedIn && profile != null) {
          if (role == AppConstants.roleAdmin) return '/admin';
          if (role == AppConstants.roleSiswa && status == 'active') return '/app';
        }
        return null;
      }

      // Student area
      if (loc.startsWith('/app')) {
        if (!loggedIn || profile == null) return '/login';
        if (role != AppConstants.roleSiswa) {
          return role == AppConstants.roleAdmin ? '/admin' : '/login';
        }
        if (status != 'active') return '/login';
        return null;
      }

      // Admin area
      if (loc.startsWith('/admin')) {
        if (!loggedIn || profile == null) return '/login';
        if (role != AppConstants.roleAdmin) return '/app';
        return null;
      }

      return null;
    },
    routes: [
      GoRoute(path: '/', builder: (_, __) => const LandingPage()),
      GoRoute(path: '/login', builder: (_, __) => const LoginPage()),
      GoRoute(path: '/register', builder: (_, __) => const RegisterPage()),
      ShellRoute(
        builder: (_, __, child) => StudentShell(child: child),
        routes: [
          GoRoute(path: '/app', builder: (_, __) => const StudentHomePage()),
          GoRoute(path: '/app/complaints/new', builder: (_, __) => const FormPage()),
          GoRoute(path: '/app/complaints', builder: (_, __) => const StatusPage()),
          GoRoute(path: '/app/complaints/:id', builder: (_, s) => DetailSiswaPage(id: int.parse(s.pathParameters['id']!), nis: s.uri.queryParameters['nis'] ?? '')),
          GoRoute(path: '/app/profile', builder: (_, __) => const StudentProfilePage()),
        ],
      ),
      ShellRoute(
        builder: (_, __, child) => AdminShell(child: child),
        routes: [
          GoRoute(path: '/admin', builder: (_, __) => const AdminDashboard()),
          GoRoute(path: '/admin/complaints', builder: (_, __) => const ComplaintsPage()),
          GoRoute(path: '/admin/complaints/:id', builder: (_, s) => DetailAdminPage(id: int.parse(s.pathParameters['id']!))),
          GoRoute(path: '/admin/kategori', builder: (_, __) => const KategoriPage()),
          GoRoute(path: '/admin/users', builder: (_, __) => const UsersPage()),
          GoRoute(path: '/admin/settings', builder: (_, __) => const SettingsPage()),
        ],
      ),
    ],
  );
}
