import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Controller bahasa aplikasi (ID/EN), dipersist ke SharedPreferences.
/// Mirip [ThemeController]: singleton + notifyListeners.
class LocaleController extends ChangeNotifier {
  LocaleController._();
  static final LocaleController instance = LocaleController._();

  static const _key = 'app_locale';
  static const supported = ['id', 'en'];

  String code = 'id';

  bool get isEn => code == 'en';

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    code = supported.contains(raw) ? raw! : 'id';
    notifyListeners();
  }

  Future<void> set(String c) async {
    if (!supported.contains(c) || c == code) return;
    code = c;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, c);
  }

  void toggle() => set(isEn ? 'id' : 'en');
}

/// Lookup tabel terjemahan.
class L10n {
  final String code;
  const L10n(this.code);

  /// Ambil string untuk [key]. Fallback: EN → key itu sendiri.
  String call(String key) => Strings.table[key]?[code] ?? Strings.table[key]?['en'] ?? key;

  String get locale => code;
}

extension L10nX on BuildContext {
  L10n get l10n => L10n(LocaleController.instance.code);
  String tr(String key) => l10n(key);
}

/// Tabel terjemahan. Kunci berkelompok: `area.item`.
/// ID adalah bahasa sumber; EN wajib ada untuk setiap kunci.
class Strings {
  static const table = <String, Map<String, String>>{
    // ── Navigasi siswa ────────────────────────────────────────────
    'nav.home': {'id': 'Beranda', 'en': 'Home'},
    'nav.new': {'id': 'Buat Aduan', 'en': 'New Complaint'},
    'nav.mine': {'id': 'Aduan Saya', 'en': 'My Complaints'},
    'nav.profile': {'id': 'Profil', 'en': 'Profile'},
    'nav.menu': {'id': 'MENU', 'en': 'MENU'},

    // ── Navigasi admin ────────────────────────────────────────────
    'nav.dashboard': {'id': 'Dashboard', 'en': 'Dashboard'},
    'nav.complaints': {'id': 'Aduan', 'en': 'Complaints'},
    'nav.categories': {'id': 'Kategori', 'en': 'Categories'},
    'nav.users': {'id': 'Pengguna', 'en': 'Users'},
    'nav.settings': {'id': 'Pengaturan', 'en': 'Settings'},
    'nav.adminPanel': {'id': 'Panel Administrator', 'en': 'Admin Panel'},
    'nav.adminDesc': {'id': 'Kelola aduan sekolah', 'en': 'Manage school complaints'},

    // ── Top bar & utilitas ────────────────────────────────────────
    'util.back': {'id': 'Kembali', 'en': 'Back'},
    'util.accountMenu': {'id': 'Menu akun', 'en': 'Account menu'},
    'util.logout': {'id': 'Keluar', 'en': 'Sign out'},
    'util.myProfile': {'id': 'Profil Saya', 'en': 'My Profile'},
    'util.theme': {'id': 'Ganti tema', 'en': 'Toggle theme'},
    'util.language': {'id': 'Bahasa', 'en': 'Language'},
    'util.notifications': {'id': 'Notifikasi', 'en': 'Notifications'},
    'util.openMenu': {'id': 'Buka menu', 'en': 'Open menu'},
    'util.search': {'id': 'Cari', 'en': 'Search'},
    'util.close': {'id': 'Tutup', 'en': 'Close'},
    'util.cancel': {'id': 'Batal', 'en': 'Cancel'},
    'util.save': {'id': 'Simpan', 'en': 'Save'},
    'util.delete': {'id': 'Hapus', 'en': 'Delete'},
    'util.edit': {'id': 'Ubah', 'en': 'Edit'},
    'util.copy': {'id': 'Salin', 'en': 'Copy'},
    'util.copied': {'id': 'Tersalin', 'en': 'Copied'},
    'util.send': {'id': 'Kirim', 'en': 'Send'},
    'util.submit': {'id': 'Kirim', 'en': 'Submit'},
    'util.retry': {'id': 'Coba lagi', 'en': 'Retry'},
    'util.loading': {'id': 'Memuat…', 'en': 'Loading…'},
    'util.all': {'id': 'Semua', 'en': 'All'},
    'util.filter': {'id': 'Filter', 'en': 'Filter'},
    'util.actions': {'id': 'Aksi', 'en': 'Actions'},
    'util.details': {'id': 'Detail', 'en': 'Details'},
    'util.status': {'id': 'Status', 'en': 'Status'},
    'util.category': {'id': 'Kategori', 'en': 'Category'},
    'util.location': {'id': 'Lokasi', 'en': 'Location'},
    'util.date': {'id': 'Tanggal', 'en': 'Date'},
    'util.priority': {'id': 'Prioritas', 'en': 'Priority'},
    'util.progress': {'id': 'Progres', 'en': 'Progress'},
    'util.evidence': {'id': 'Bukti', 'en': 'Evidence'},
    'util.student': {'id': 'Siswa', 'en': 'Student'},
    'util.admin': {'id': 'Admin', 'en': 'Admin'},
    'util.administrator': {'id': 'Administrator', 'en': 'Administrator'},

    // ── Status (nilai identik dengan konstanta DB saat ID) ─────────
    'status.menunggu': {'id': 'Menunggu', 'en': 'Pending'},
    'status.disetujui': {'id': 'Disetujui', 'en': 'Approved'},
    'status.ditolak': {'id': 'Ditolak', 'en': 'Rejected'},
    'status.proses': {'id': 'Proses', 'en': 'In progress'},
    'status.selesai': {'id': 'Selesai', 'en': 'Resolved'},

    // ── Login ─────────────────────────────────────────────────────
    'auth.login': {'id': 'Masuk', 'en': 'Sign in'},
    'auth.register': {'id': 'Daftar', 'en': 'Sign up'},
    'auth.registerStudent': {'id': 'Daftar Siswa', 'en': 'Student Sign up'},
    'auth.welcomeBack': {'id': 'Selamat Datang Kembali', 'en': 'Welcome Back'},
    'auth.loginSubtitle': {'id': 'Masuk untuk melanjutkan.', 'en': 'Sign in to continue.'},
    'auth.pageSubtitle': {
      'id': 'Akses akun siswa atau admin untuk mengelola dan memantau aduan.',
      'en': 'Access a student or admin account to manage and track complaints.',
    },
    'auth.tabSiswa': {'id': 'Siswa', 'en': 'Student'},
    'auth.tabAdmin': {'id': 'Admin', 'en': 'Admin'},
    'auth.nis': {'id': 'NIS', 'en': 'Student ID'},
    'auth.username': {'id': 'Username', 'en': 'Username'},
    'auth.password': {'id': 'Password', 'en': 'Password'},
    'auth.noAccount': {'id': 'Belum punya akun?', 'en': "Don't have an account?"},
    'auth.haveAccount': {'id': 'Sudah punya akun?', 'en': 'Already have an account?'},
    'auth.locked': {
      'id': 'Terlalu banyak percobaan gagal. Coba lagi dalam %s',
      'en': 'Too many failed attempts. Try again in %s',
    },
    'auth.pending': {'id': 'Akun menunggu persetujuan admin', 'en': 'Account awaiting admin approval'},
    'auth.disabled': {'id': 'Akun dinonaktifkan', 'en': 'Account disabled'},
    'auth.forgot': {'id': 'Lupa password?', 'en': 'Forgot password?'},

    // ── Register ──────────────────────────────────────────────────
    'reg.title': {'id': 'Daftar Akun Siswa', 'en': 'Student Registration'},
    'reg.subtitle': {
      'id': 'Buat akun untuk mengajukan dan memantau aduan sarana sekolah.',
      'en': 'Create an account to submit and track facility complaints.',
    },
    'reg.nama': {'id': 'Nama Lengkap', 'en': 'Full Name'},
    'reg.kelas': {'id': 'Kelas', 'en': 'Class'},
    'reg.submit': {'id': 'Daftar', 'en': 'Sign up'},
    'reg.haveAccount': {'id': 'Sudah punya akun?', 'en': 'Already have an account?'},

    // ── Landing ───────────────────────────────────────────────────
    'landing.brand': {'id': 'Pengaduan', 'en': 'Complaints'},
    'landing.tagline': {'id': 'Sarana Sekolah', 'en': 'School Facilities'},
    'landing.navFeatures': {'id': 'Fitur', 'en': 'Features'},
    'landing.navHow': {'id': 'Cara Kerja', 'en': 'How it Works'},
    'landing.navStats': {'id': 'Statistik', 'en': 'Stats'},
    'landing.navTrack': {'id': 'Lacak Aduan', 'en': 'Track Complaint'},
    'landing.ctaLogin': {'id': 'Masuk', 'en': 'Sign in'},
    'landing.ctaRegister': {'id': 'Daftar', 'en': 'Sign up'},
    'landing.footerRights': {'id': 'Seluruh hak cipta dilindungi.', 'en': 'All rights reserved.'},

    // ── Halaman ───────────────────────────────────────────────────
    'page.home': {'id': 'Beranda', 'en': 'Home'},
    'page.myComplaints': {'id': 'Aduan Saya', 'en': 'My Complaints'},
    'page.newComplaint': {'id': 'Buat Aduan', 'en': 'New Complaint'},
    'page.complaintDetail': {'id': 'Detail Aduan', 'en': 'Complaint Detail'},
    'page.profile': {'id': 'Profil', 'en': 'Profile'},
    'page.dashboard': {'id': 'Dashboard', 'en': 'Dashboard'},
    'page.manageComplaints': {'id': 'Kelola Aduan', 'en': 'Manage Complaints'},
    'page.categories': {'id': 'Kelola Kategori', 'en': 'Manage Categories'},
    'page.users': {'id': 'Kelola Pengguna', 'en': 'Manage Users'},
    'page.settings': {'id': 'Pengaturan', 'en': 'Settings'},
    'page.track': {'id': 'Lacak Aduan', 'en': 'Track Complaint'},

    // ── Umum halaman ──────────────────────────────────────────────
    'common.empty': {'id': 'Belum ada data', 'en': 'No data yet'},
    'common.noComplaints': {'id': 'Belum ada aduan', 'en': 'No complaints yet'},
    'common.notFound': {'id': 'Data tidak ditemukan', 'en': 'Data not found'},
    'common.adminFeedback': {'id': 'Umpan Balik Admin', 'en': 'Admin Response'},
    'common.replies': {'id': 'Percakapan', 'en': 'Conversation'},
    'common.noFeedback': {'id': 'Belum ada feedback', 'en': 'No response yet'},
    'common.noFeedbackSub': {'id': 'Admin akan memberikan tanggapan', 'en': 'The admin will reply soon'},
    'common.sendReply': {'id': 'Tulis balasan…', 'en': 'Write a reply…'},
    'common.waitingAdmin': {'id': 'Menunggu tanggapan admin', 'en': 'Waiting for admin reply'},
    'common.waitingYou': {'id': 'Menunggu tanggapan kamu', 'en': 'Waiting for your reply'},
    'common.photos': {'id': 'Bukti Foto', 'en': 'Evidence Photos'},
    'common.track': {'id': 'Lacak Aduan', 'en': 'Track Complaint'},
    'common.trackingCode': {'id': 'Kode lacak', 'en': 'Tracking code'},
    'common.copyCode': {'id': 'Salin kode', 'en': 'Copy code'},
    'common.submitted': {'id': 'terkirim', 'en': 'submitted'},
    'common.submittedTitle': {'id': 'Aduan Terkirim', 'en': 'Complaint Submitted'},
    'common.keepId': {'id': 'Simpan ID aduan berikut untuk mengecek status:', 'en': 'Save the complaint ID below to check its status:'},
    'common.similar': {'id': 'Aduan serupa sudah ada', 'en': 'Similar complaints already exist'},
    'common.submitAnyway': {'id': 'Tetap kirim', 'en': 'Submit anyway'},
    'common.draftRestored': {'id': 'Draf dipulihkan', 'en': 'Draft restored'},
    'common.noNotifications': {'id': 'Belum ada notifikasi', 'en': 'No notifications yet'},
    'common.overdue': {'id': 'Lewat batas', 'en': 'Overdue'},
    'common.onTrack': {'id': 'Aman', 'en': 'On track'},
    'common.slaDue': {'id': 'Batas penyelesaian', 'en': 'Resolution due'},
  };
}
