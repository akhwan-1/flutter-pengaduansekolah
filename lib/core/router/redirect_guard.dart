import '../constants.dart';

/// Logika redirect router — fungsi murni agar bisa diuji tanpa Supabase/UI.
/// Mengembalikan path tujuan, atau null jika boleh tinggal di lokasi sekarang.
String? redirectPath({
  required String loc,
  required bool loggedIn,
  required Map<String, dynamic>? profile,
}) {
  final role = profile?['role'] as String?;
  final status = profile?['account_status'] as String? ?? 'active';

  // Public routes
  if (loc == '/' || loc == '/login' || loc == '/register' ||
      loc == '/lacak' || loc.startsWith('/lacak/')) {
    if (loggedIn && profile != null) {
      if (role == AppConstants.roleAdmin) return '/admin';
      if (role == AppConstants.rolePetugas) return '/petugas';
      if (role == AppConstants.roleSiswa && status == 'active') return '/app';
    }
    return null;
  }

  // Student area
  if (loc.startsWith('/app')) {
    if (!loggedIn || profile == null) return '/login';
    if (role == AppConstants.rolePetugas) return '/petugas';
    if (role != AppConstants.roleSiswa) {
      return role == AppConstants.roleAdmin ? '/admin' : '/login';
    }
    if (status != 'active') return '/login';
    return null;
  }

  // Petugas area
  if (loc.startsWith('/petugas')) {
    if (!loggedIn || profile == null) return '/login';
    if (role == AppConstants.roleAdmin) return '/admin';
    if (role != AppConstants.rolePetugas) return '/app';
    if (status != 'active') return '/login';
    return null;
  }

  // Admin area
  if (loc.startsWith('/admin')) {
    if (!loggedIn || profile == null) return '/login';
    if (role == AppConstants.rolePetugas) return '/petugas';
    if (role != AppConstants.roleAdmin) return '/app';
    return null;
  }

  return null;
}
