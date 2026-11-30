import 'dart:async';

import 'package:material_ui/material_ui.dart';
import '../../core/constants.dart';
import '../../core/errors.dart';
import '../../core/supabase_client.dart';
import '../../data/repositories/repositories.dart';

class AuthProvider extends ChangeNotifier {
  final AuthRepository _repo = AuthRepository();
  Map<String, dynamic>? profile;
  bool loading = false;
  String? error;

  // Client-side lockout: pelindung tambahan di atas rate limit bawaan
  // Supabase Auth (per email/IP).
  static const _maxAttempts = 5;
  static const _lockDuration = Duration(minutes: 15);
  int _failedAttempts = 0;
  DateTime? _lockedUntil;
  Timer? _lockTimer;

  bool get isAuth => supabase.auth.currentUser != null;
  String get role => profile?['role'] ?? '';

  bool get isLocked => _lockedUntil != null && _lockedUntil!.isAfter(DateTime.now());

  String get lockMessage {
    final s = _lockedUntil == null ? 0 : _lockedUntil!.difference(DateTime.now()).inSeconds;
    final m = (s ~/ 60).toString().padLeft(2, '0');
    final sec = (s % 60).toString().padLeft(2, '0');
    return 'Terlalu banyak percobaan gagal. Coba lagi dalam $m:$sec';
  }

  bool _checkLock() {
    if (!isLocked) return false;
    error = lockMessage;
    loading = false;
    notifyListeners();
    return true;
  }

  void _registerFailure() {
    _failedAttempts++;
    if (_failedAttempts >= _maxAttempts) {
      _failedAttempts = 0;
      _lockedUntil = DateTime.now().add(_lockDuration);
      _startLockTimer();
    }
  }

  void _startLockTimer() {
    _lockTimer?.cancel();
    _lockTimer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!isLocked) {
        t.cancel();
        _lockedUntil = null;
      }
      notifyListeners();
    });
  }

  void _resetFailures() {
    _failedAttempts = 0;
    _lockedUntil = null;
    _lockTimer?.cancel();
  }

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

  /// Login terpadu: satu role, satu percobaan.
  /// Tidak ada fallback ke role lain — itu yang dulu menggandakan
  /// hitungan lockout (2 kegagalan per tekan tombol).
  Future<bool> signIn({required String role, required String id, required String password}) async {
    if (_checkLock()) return false;
    loading = true;
    error = null;
    notifyListeners();
    try {
      if (role == AppConstants.roleAdmin) {
        await _repo.signInAdmin(id, password);
      } else if (role == AppConstants.rolePetugas) {
        await _repo.signInPetugas(id, password);
      } else {
        await _repo.signInSiswa(id, password);
      }
      _resetFailures();
      await loadProfile();
      loading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _registerFailure();
      error = isLocked ? lockMessage : _msg(e);
      loading = false;
      notifyListeners();
      return false;
    }
  }

  Future<bool> signInSiswa(String nis, String password) =>
      signIn(role: AppConstants.roleSiswa, id: nis, password: password);

  Future<bool> signInAdmin(String username, String password) =>
      signIn(role: AppConstants.roleAdmin, id: username, password: password);

  Future<bool> signInPetugas(String username, String password) =>
      signIn(role: AppConstants.rolePetugas, id: username, password: password);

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

  void clearError() {
    error = null;
    notifyListeners();
  }

  String _msg(Object e) => friendlyError(e);

  Future<void> signOut() async {
    await _repo.signOut();
    profile = null;
    _resetFailures();
    notifyListeners();
  }

  @override
  void dispose() {
    _lockTimer?.cancel();
    super.dispose();
  }
}
