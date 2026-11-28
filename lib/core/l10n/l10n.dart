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

    // ── Dashboard ─────────────────────────────────────────────────
    'dash.title': {'id': 'Dashboard', 'en': 'Dashboard'},
    'dash.subtitle': {'id': 'Ringkasan aduan sekolah', 'en': 'School complaint overview'},
    'dash.total': {'id': 'Total Aduan', 'en': 'Total Complaints'},
    'dash.pending': {'id': 'Menunggu', 'en': 'Pending'},
    'dash.progress': {'id': 'Diproses', 'en': 'In Progress'},
    'dash.resolved': {'id': 'Selesai', 'en': 'Resolved'},
    'dash.recent': {'id': 'Aduan Terbaru', 'en': 'Recent Complaints'},
    'dash.quick': {'id': 'Aksi Cepat', 'en': 'Quick Actions'},
    'dash.allComplaints': {'id': 'Lihat semua', 'en': 'View all'},
    'dash.noComplaints': {'id': 'Belum ada aduan', 'en': 'No complaints yet'},
    'dash.trend': {'id': 'Tren 7 Hari', 'en': '7-Day Trend'},
    'dash.priority': {'id': 'Prioritas', 'en': 'Priority'},
    'dash.category': {'id': 'Kategori', 'en': 'Category'},

    // ── Home siswa ────────────────────────────────────────────────
    'home.title': {'id': 'Beranda', 'en': 'Home'},
    'home.hello': {'id': 'Halo', 'en': 'Hello'},
    'home.subtitle': {'id': 'Pantau aduanmu di sini', 'en': 'Track your complaints here'},
    'home.newComplaint': {'id': 'Buat Aduan', 'en': 'New Complaint'},
    'home.myComplaints': {'id': 'Aduan Saya', 'en': 'My Complaints'},
    'home.track': {'id': 'Lacak Aduan', 'en': 'Track Complaint'},
    'home.stats': {'id': 'Statistik', 'en': 'Statistics'},
    'home.recent': {'id': 'Aduan Terbaru', 'en': 'Recent Complaints'},
    'home.empty': {'id': 'Belum ada aduan', 'en': 'No complaints yet'},

    // ── Status / daftar aduan siswa ───────────────────────────────
    'stt.title': {'id': 'Aduan Saya', 'en': 'My Complaints'},
    'stt.subtitle': {'id': 'Pantau status dan tanggapan admin', 'en': 'Track status and admin responses'},
    'stt.search': {'id': 'Cari NIS', 'en': 'Search student ID'},
    'stt.filter': {'id': 'Filter', 'en': 'Filter'},
    'stt.all': {'id': 'Semua', 'en': 'All'},
    'stt.empty': {'id': 'Tidak ada aduan', 'en': 'No complaints'},
    'stt.notFound': {'id': 'NIS tidak terdaftar', 'en': 'Student ID not found'},
    'stt.notifications': {'id': 'Notifikasi', 'en': 'Notifications'},
    'stt.noNotif': {'id': 'Belum ada notifikasi', 'en': 'No notifications'},
    'stt.close': {'id': 'Tutup', 'en': 'Close'},

    // ── Detail aduan siswa ─────────────────────────────────────────
    'det.title': {'id': 'Detail Aduan', 'en': 'Complaint Detail'},
    'det.notFound': {'id': 'Data tidak ditemukan', 'en': 'Data not found'},
    'det.deleted': {'id': 'Aduan ini mungkin sudah dihapus', 'en': 'This complaint may have been deleted'},
    'det.status': {'id': 'Status Aduan', 'en': 'Complaint Status'},
    'det.student': {'id': 'Siswa', 'en': 'Student'},
    'det.category': {'id': 'Kategori', 'en': 'Category'},
    'det.location': {'id': 'Lokasi', 'en': 'Location'},
    'det.date': {'id': 'Tanggal', 'en': 'Date'},
    'det.priority': {'id': 'Prioritas', 'en': 'Priority'},
    'det.progress': {'id': 'Progres', 'en': 'Progress'},
    'det.evidence': {'id': 'Bukti Foto', 'en': 'Evidence Photos'},
    'det.conversation': {'id': 'Percakapan', 'en': 'Conversation'},
    'det.noFeedback': {'id': 'Belum ada feedback', 'en': 'No response yet'},
    'det.waitingAdmin': {'id': 'Menunggu tanggapan admin', 'en': 'Waiting for admin reply'},
    'det.reply': {'id': 'Tulis balasan…', 'en': 'Write a reply…'},
    'det.send': {'id': 'Kirim', 'en': 'Send'},

    // ── Form buat aduan ───────────────────────────────────────────
    'form.title': {'id': 'Buat Aduan', 'en': 'New Complaint'},
    'form.category': {'id': 'Kategori', 'en': 'Category'},
    'form.location': {'id': 'Lokasi', 'en': 'Location'},
    'form.description': {'id': 'Deskripsi', 'en': 'Description'},
    'form.evidence': {'id': 'Bukti Foto', 'en': 'Evidence Photos'},
    'form.submit': {'id': 'Kirim Aduan', 'en': 'Submit Complaint'},
    'form.similar': {'id': 'Aduan serupa sudah ada', 'en': 'Similar complaints already exist'},
    'form.submitAnyway': {'id': 'Tetap kirim', 'en': 'Submit anyway'},
    'form.success': {'id': 'Aduan Terkirim', 'en': 'Complaint Submitted'},
    'form.keepCode': {'id': 'Simpan kode lacak berikut:', 'en': 'Save the tracking code below:'},
    'form.as': {'id': 'Melapor sebagai', 'en': 'Reporting as'},
    'form.draft': {'id': 'Draf dipulihkan', 'en': 'Draft restored'},

    // ── Admin: kelola aduan ───────────────────────────────────────
    'cmp.title': {'id': 'Kelola Aduan', 'en': 'Manage Complaints'},
    'cmp.subtitle': {'id': 'Filter, prioritaskan, dan tindak lanjuti aduan masuk', 'en': 'Filter, prioritize, and follow up on incoming complaints'},
    'cmp.empty': {'id': 'Tidak ada aduan', 'en': 'No complaints'},
    'cmp.emptySub': {'id': 'Coba ubah filter', 'en': 'Try changing filters'},
    'cmp.filterNis': {'id': 'Filter NIS', 'en': 'Filter by student ID'},
    'cmp.filterCat': {'id': 'Kategori', 'en': 'Category'},
    'cmp.reset': {'id': 'Reset filter', 'en': 'Reset filters'},
    'cmp.detail': {'id': 'Detail', 'en': 'Details'},
    'cmp.tracking': {'id': 'Kode lacak', 'en': 'Tracking code'},

    // ── Admin: detail aduan ───────────────────────────────────────
    'adet.title': {'id': 'Detail Aduan', 'en': 'Complaint Detail'},
    'adet.save': {'id': 'Simpan', 'en': 'Save'},
    'adet.saved': {'id': 'Status tersimpan', 'en': 'Status saved'},
    'adet.assign': {'id': 'Teknisi / Admin', 'en': 'Technician / Admin'},
    'adet.priority': {'id': 'Prioritas', 'en': 'Priority'},
    'adet.status': {'id': 'Status', 'en': 'Status'},
    'adet.progress': {'id': 'Progres', 'en': 'Progress'},
    'adet.sla': {'id': 'Batas penyelesaian', 'en': 'Resolution due'},
    'adet.audit': {'id': 'Riwayat', 'en': 'Audit log'},
    'adet.feedback': {'id': 'Umpan Balik Admin', 'en': 'Admin Response'},

    // ── Admin: pengguna ───────────────────────────────────────────
    'usr.title': {'id': 'Pengguna', 'en': 'Users'},
    'usr.subtitle': {'id': 'Approval akun siswa dan daftar pengguna', 'en': 'Student account approval and user list'},
    'usr.search': {'id': 'Cari nama, NIS, atau role', 'en': 'Search name, student ID, or role'},
    'usr.pending': {'id': 'Menunggu Approval', 'en': 'Pending Approval'},
    'usr.all': {'id': 'Semua Pengguna', 'en': 'All Users'},
    'usr.approve': {'id': 'Setujui', 'en': 'Approve'},
    'usr.reject': {'id': 'Tolak', 'en': 'Reject'},
    'usr.approved': {'id': 'Akun disetujui', 'en': 'Account approved'},
    'usr.rejected': {'id': 'Akun ditolak', 'en': 'Account rejected'},
    'usr.empty': {'id': 'Belum ada pengguna', 'en': 'No users yet'},
    'usr.role': {'id': 'Role', 'en': 'Role'},

    // ── Admin: kategori ───────────────────────────────────────────
    'kat.title': {'id': 'Kategori', 'en': 'Categories'},
    'kat.add': {'id': 'Tambah', 'en': 'Add'},
    'kat.edit': {'id': 'Ubah', 'en': 'Edit'},
    'kat.delete': {'id': 'Hapus', 'en': 'Delete'},
    'kat.name': {'id': 'Nama Kategori', 'en': 'Category Name'},
    'kat.empty': {'id': 'Belum ada kategori', 'en': 'No categories yet'},
    'kat.cancel': {'id': 'Batal', 'en': 'Cancel'},
    'kat.save': {'id': 'Simpan', 'en': 'Save'},

    // ── Admin: pengaturan ─────────────────────────────────────────
    'set.title': {'id': 'Pengaturan', 'en': 'Settings'},
    'set.profile': {'id': 'Profil', 'en': 'Profile'},
    'set.theme': {'id': 'Tema', 'en': 'Theme'},
    'set.language': {'id': 'Bahasa', 'en': 'Language'},
    'set.logout': {'id': 'Keluar', 'en': 'Sign out'},

    // ── Profil siswa ──────────────────────────────────────────────
    'prof.title': {'id': 'Profil', 'en': 'Profile'},
    'prof.name': {'id': 'Nama', 'en': 'Name'},
    'prof.nis': {'id': 'NIS', 'en': 'Student ID'},
    'prof.class': {'id': 'Kelas', 'en': 'Class'},
    'prof.status': {'id': 'Status', 'en': 'Status'},

    // ── Landing ───────────────────────────────────────────────────
    'land.hero': {'id': 'Laporkan kerusakan, pantau progres perbaikan', 'en': 'Report damage, track repair progress'},
    'land.cta': {'id': 'Mulai', 'en': 'Get Started'},
    'land.features': {'id': 'Fitur', 'en': 'Features'},
    'land.how': {'id': 'Cara Kerja', 'en': 'How it Works'},
    'land.stats': {'id': 'Statistik', 'en': 'Stats'},
    'land.track': {'id': 'Lacak Aduan', 'en': 'Track Complaint'},
    'land.footer': {'id': 'Seluruh hak cipta dilindungi.', 'en': 'All rights reserved.'},

    // ── Auth ──────────────────────────────────────────────────────
  };
}
