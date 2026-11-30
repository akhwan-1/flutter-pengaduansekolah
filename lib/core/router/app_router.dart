import 'package:go_router/go_router.dart';
import 'redirect_guard.dart';
import '../supabase_client.dart';
import '../../features/auth/auth_provider.dart';
import '../../features/landing/landing_page.dart';
import '../../features/auth/login_page.dart';
import '../../features/auth/register_page.dart';
import '../../features/aspirasi/form_page.dart';
import '../../features/aspirasi/status_page.dart';
import '../../features/aspirasi/detail_siswa_page.dart';
import '../../features/aspirasi/tracking_page.dart';
import '../../features/student/home_page.dart';
import '../../features/student/profile_page.dart';
import '../../features/admin/admin_dashboard.dart';
import '../../features/admin/complaints_page.dart';
import 'package:learning_flutter/features/admin/detail_admin_page.dart';
import '../../features/admin/kategori_page.dart';
import '../../features/admin/users_page.dart';
import '../../features/admin/settings_page.dart';
import '../../features/petugas/petugas_dashboard.dart';
import '../../features/petugas/tasks_page.dart';
import '../../features/petugas/task_detail_page.dart';
import '../../features/petugas/kategori_page.dart';
import '../../shared/widgets/student_shell.dart';
import '../../shared/widgets/admin_shell.dart';
import '../../shared/widgets/petugas_shell.dart';

GoRouter createAppRouter(AuthProvider auth) {
  return GoRouter(
    initialLocation: '/',
    refreshListenable: auth,
    redirect: (ctx, state) {
      return redirectPath(
        loc: state.matchedLocation,
        loggedIn: supabase.auth.currentUser != null,
        profile: auth.profile,
      );
    },
    routes: [
      GoRoute(path: '/', builder: (_, _) => const LandingPage()),
      GoRoute(path: '/lacak', builder: (_, _) => const TrackingPage()),
      GoRoute(path: '/lacak/:kode', builder: (_, s) => TrackingPage(code: s.pathParameters['kode'])),
      GoRoute(path: '/login', builder: (_, _) => const LoginPage()),
      GoRoute(path: '/register', builder: (_, _) => const RegisterPage()),
      ShellRoute(
        builder: (_, _, child) => StudentShell(child: child),
        routes: [
          GoRoute(path: '/app', builder: (_, _) => const StudentHomePage()),
          GoRoute(path: '/app/complaints/new', builder: (_, _) => const FormPage()),
          GoRoute(path: '/app/complaints', builder: (_, _) => const StatusPage()),
          GoRoute(path: '/app/complaints/:id', builder: (_, s) => DetailSiswaPage(id: int.parse(s.pathParameters['id']!))),
          GoRoute(path: '/app/profile', builder: (_, _) => const StudentProfilePage()),
        ],
      ),
      ShellRoute(
        builder: (_, _, child) => AdminShell(child: child),
        routes: [
          GoRoute(path: '/admin', builder: (_, _) => const AdminDashboard()),
          GoRoute(path: '/admin/complaints', builder: (_, _) => const ComplaintsPage()),
          GoRoute(path: '/admin/complaints/:id', builder: (_, s) => DetailAdminPage(id: int.parse(s.pathParameters['id']!))),
          GoRoute(path: '/admin/kategori', builder: (_, _) => const KategoriPage()),
          GoRoute(path: '/admin/users', builder: (_, _) => const UsersPage()),
          GoRoute(path: '/admin/settings', builder: (_, _) => const SettingsPage()),
        ],
      ),
      ShellRoute(
        builder: (_, _, child) => PetugasShell(child: child),
        routes: [
          GoRoute(path: '/petugas', builder: (_, _) => const PetugasDashboard()),
          GoRoute(path: '/petugas/tasks', builder: (_, _) => const PetugasTasksPage()),
          GoRoute(path: '/petugas/tasks/:id', builder: (_, s) => PetugasTaskDetailPage(id: int.parse(s.pathParameters['id']!))),
          GoRoute(path: '/petugas/kategori', builder: (_, _) => const PetugasKategoriPage()),
          GoRoute(path: '/petugas/profile', builder: (_, _) => const SettingsPage()),
        ],
      ),
    ],
  );
}
