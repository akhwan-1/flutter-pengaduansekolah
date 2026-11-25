import 'package:material_ui/material_ui.dart';
import '../../core/supabase_client.dart';
import '../../data/repositories/repositories.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class AuthProvider extends ChangeNotifier {
  final AuthRepository _repo = AuthRepository();
  Map<String, dynamic>? profile;
  bool loading = false;
  String? error;

  bool get isAuth => supabase.auth.currentUser != null;
  String get role => profile?['role'] ?? '';

  Future<void> loadProfile() async {
    final uid = supabase.auth.currentUser?.id;
    if (uid == null) {
      profile = null;
      notifyListeners();
      return;
    }
    profile = await _repo.getProfile(uid);
    if (profile == null) {
      error = 'Profil tidak ditemukan';
    } else {
      final status = profile?['account_status'] as String? ?? 'active';
      if (status == 'pending') error = 'Akun menunggu persetujuan admin';
      if (status == 'disabled') error = 'Akun dinonaktifkan';
    }
    notifyListeners();
  }

  Future<bool> signInSiswa(String nis, String password) async {
    loading = true; error = null; notifyListeners();
    try {
      await _repo.signInSiswa(nis, password);
      await loadProfile();
      loading = false; notifyListeners();
      return true;
    } catch (e) {
      error = _msg(e);
      loading = false; notifyListeners();
      return false;
    }
  }

  Future<bool> signInAdmin(String username, String password) async {
    loading = true; error = null; notifyListeners();
    try {
      await _repo.signInAdmin(username, password);
      await loadProfile();
      loading = false; notifyListeners();
      return true;
    } catch (e) {
      error = _msg(e);
      loading = false; notifyListeners();
      return false;
    }
  }

  Future<bool> registerSiswa(String nis, String nama, String kelas, String password) async {
    loading = true; error = null; notifyListeners();
    try {
      await _repo.registerSiswa(nis: nis, nama: nama, kelas: kelas, password: password);
      await loadProfile();
      loading = false; notifyListeners();
      return true;
    } catch (e) {
      error = _msg(e);
      loading = false; notifyListeners();
      return false;
    }
  }

  String _msg(Object e) {
    if (e is AuthException) return e.message;
    return e.toString();
  }

  Future<void> signOut() async {
    await _repo.signOut();
    profile = null;
    notifyListeners();
  }
}
