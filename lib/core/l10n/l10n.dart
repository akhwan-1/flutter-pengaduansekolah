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

  /// Lookup label status (nilai DB) → teks terjemahan, fallback nilai asli.
  String statusLabel(String status) {
    final key = 'status.${status.toLowerCase()}';
    final t = call(key);
    return t == key ? status : t;
  }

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
    'util.id': {'id': 'ID', 'en': 'ID'},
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
    'landing.product': {'id': 'Produk', 'en': 'Product'},
    'landing.account': {'id': 'Akun', 'en': 'Account'},
    'landing.security': {'id': 'Keamanan', 'en': 'Security'},
    'landing.register': {'id': 'Daftar Siswa', 'en': 'Student Sign up'},
    'landing.platform': {'id': 'Platform Digital Sekolah', 'en': 'Digital School Platform'},
    'landing.createComplaint': {'id': 'Buat Aduan', 'en': 'Create Complaint'},
    'landing.trackComplaint': {'id': 'Lacak Aduan', 'en': 'Track Complaint'},
    'landing.evidence': {'id': 'Bukti foto', 'en': 'Evidence photo'},
    'landing.today': {'id': 'Hari ini', 'en': 'Today'},
    'landing.whySub': {'id': 'Semua yang dibutuhkan untuk mengelola aduan sarana sekolah.', 'en': 'Everything needed to manage school facility complaints.'},
    'landing.howSub': {'id': 'Tiga langkah sederhana dari laporan sampai tuntas.', 'en': 'Three simple steps from report to resolution.'},
    'landing.processed': {'id': 'Aduan Diproses', 'en': 'Complaints Processed'},
    'landing.resolutionRate': {'id': 'Tingkat Penyelesaian', 'en': 'Resolution Rate'},
    'landing.ready': {'id': 'Siap Melaporkan Kerusakan?', 'en': 'Ready to Report Damage?'},
    'landing.adminAct': {'id': 'Admin Menindak', 'en': 'Admin Takes Action'},
    'landing.trackProgres': {'id': 'Pantau Progres', 'en': 'Track Progress'},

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
    'common.reload': {'id': 'Muat ulang', 'en': 'Reload'},
    'common.noData': {'id': 'Belum ada data', 'en': 'No data yet'},
    'common.viewAll': {'id': 'Lihat semua', 'en': 'View all'},
    'common.expectedSolution': {'id': 'Solusi diharapkan', 'en': 'Expected solution'},
    'common.evidence': {'id': 'Bukti Foto', 'en': 'Evidence Photos'},
    'common.codeNotFound': {'id': 'Kode tidak ditemukan', 'en': 'Code not found'},
    'common.overdueSla': {'id': 'Lewat batas (SLA)', 'en': 'Overdue (SLA)'},

    // ── Auth ──────────────────────────────────────────────────────
    'auth.showPassword': {'id': 'Tampilkan password', 'en': 'Show password'},
    'auth.hidePassword': {'id': 'Sembunyikan password', 'en': 'Hide password'},
    'auth.profileMissing': {'id': 'Profil tidak ditemukan', 'en': 'Profile not found'},

    // ── Dashboard admin ───────────────────────────────────────────
    'dash.dist': {'id': 'Distribusi Status', 'en': 'Status Distribution'},
    'dash.needReview': {'id': 'Perlu ditinjau', 'en': 'Needs review'},
    'dash.avgResponse': {'id': 'Rata-rata Respon', 'en': 'Average response'},
    'dash.manage': {'id': 'Kelola Aduan', 'en': 'Manage Complaints'},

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
    'adet.by': {'id': 'oleh', 'en': 'by'},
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
    'usr.pendingStatus': {'id': 'Pending', 'en': 'Pending'},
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

    // ── Form buat aduan (lengkap) ─────────────────────────────────
    'form.evidenceOptional': {'id': 'Bukti Foto (opsional)', 'en': 'Evidence Photos (optional)'},
    'form.locationHint': {'id': 'cth. Ruang 3B, Lab IPA', 'en': 'e.g. Room 3B, Science Lab'},
    'form.detail': {'id': 'Detail Aduan', 'en': 'Complaint Detail'},
    'form.invalidFormat': {'id': 'Format foto tidak didukung', 'en': 'Unsupported photo format'},
    'form.removePhoto': {'id': 'Hapus foto', 'en': 'Remove photo'},
    'form.copiedCode': {'id': 'Kode lacak disalin', 'en': 'Tracking code copied'},
    'form.identity': {'id': 'Identitas Pelapor', 'en': 'Reporter Identity'},
    'form.identityHidden': {'id': 'Identitas tidak ditampilkan pada aduan', 'en': 'Identity is not shown on the complaint'},
    'form.descPlaceholder': {'id': 'Jelaskan kerusakan yang terjadi...', 'en': 'Describe the damage...'},
    'form.categoryLabel': {'id': 'Kategori *', 'en': 'Category *'},
    'form.remarkLabel': {'id': 'Keterangan *', 'en': 'Description *'},
    'form.anonTitle': {'id': 'Lapor sebagai anonim', 'en': 'Report anonymously'},
    'form.anonSub': {'id': 'Identitas tidak ditampilkan pada aduan', 'en': 'Identity is not shown on the complaint'},
    'form.completeFields': {'id': 'Lengkapi kategori, lokasi, dan keterangan', 'en': 'Fill in category, location, and description'},
    'form.viewStatus': {'id': 'Lihat Status', 'en': 'View status'},
    'form.locationLabel': {'id': 'Lokasi *', 'en': 'Location *'},
    'form.maxPhotos': {'id': 'Maksimal 5 foto, format JPG/PNG/WebP, ukuran ≤ 5MB', 'en': 'Max 5 photos, JPG/PNG/WebP, max 5MB each'},
    'form.enterNis': {'id': 'Masukkan NIS lalu tekan centang', 'en': 'Enter student ID then press check'},
    'form.expectedPlaceholder': {'id': 'Opsional - apa yang kamu harapkan?', 'en': 'Optional - what do you expect?'},
    'form.copyCode': {'id': 'Salin kode', 'en': 'Copy code'},
    'form.expectedLabel': {'id': 'Solusi yang diharapkan', 'en': 'Expected solution'},
    'form.addPhoto': {'id': 'Tambah Foto', 'en': 'Add photo'},
    'form.maxSize': {'id': 'Ukuran foto maksimal 5MB', 'en': 'Photo max size 5MB'},
    'form.verifyNis': {'id': 'Verifikasi NIS', 'en': 'Verify student ID'},
    'form.verifyFirst': {'id': 'Verifikasi NIS terlebih dahulu', 'en': 'Verify student ID first'},

    // ── Status siswa (lengkap) ────────────────────────────────────
    'stt.emptySub': {'id': 'Aduan yang kamu buat akan muncul di sini', 'en': 'Complaints you create will appear here'},
    'stt.enterNis': {'id': 'Masukkan NIS untuk melihat aduan', 'en': 'Enter student ID to view complaints'},
    'stt.notifTitle': {'id': 'Notifikasi', 'en': 'Notifications'},

    // ── Detail aduan siswa (lengkap) ──────────────────────────────
    'det.replyPlaceholder': {'id': 'Tulis balasan…', 'en': 'Write a reply…'},
    'det.byAdmin': {'id': 'Admin', 'en': 'Admin'},
    'common.system': {'id': 'Sistem', 'en': 'System'},
    'det.byYou': {'id': 'Kamu', 'en': 'You'},

    // ── Admin: detail aduan (lengkap) ─────────────────────────────
    'adet.assigned': {'id': 'Aduan ditugaskan', 'en': 'Complaint assigned'},
    'adet.feedbackSol': {'id': 'Feedback / solusi admin', 'en': 'Admin feedback / solution'},
    'adet.historyFeedback': {'id': 'Riwayat Feedback', 'en': 'Feedback History'},
    'adet.historyChanges': {'id': 'Riwayat Perubahan', 'en': 'Change History'},
    'adet.setDate': {'id': 'Set Tanggal', 'en': 'Set date'},
    'adet.saveChanges': {'id': 'Simpan Perubahan', 'en': 'Save changes'},
    'adet.savePriority': {'id': 'Simpan Prioritas/SLA', 'en': 'Save priority/SLA'},
    'adet.prioritySla': {'id': 'Prioritas & SLA', 'en': 'Priority & SLA'},
    'adet.prioritySlaSaved': {'id': 'Prioritas/SLA tersimpan', 'en': 'Priority/SLA saved'},
    'adet.statusProgress': {'id': 'Status & Progres', 'en': 'Status & Progress'},
    'adet.slaNotSet': {'id': 'SLA: belum diset', 'en': 'SLA: not set'},
    'adet.replyPlaceholder': {'id': 'Tulis tanggapan untuk siswa (opsional)...', 'en': 'Write a response for the student (optional)...'},
    'adet.noFeedback': {'id': 'Belum ada feedback', 'en': 'No response yet'},

    // ── Admin: kategori (lengkap) ─────────────────────────────────
    'kat.deleteTitle': {'id': 'Hapus kategori?', 'en': 'Delete category?'},
    'kat.deleteMsg': {'id': 'Kategori "%s" akan dihapus permanen.', 'en': 'Category "%s" will be permanently deleted.'},
    'kat.added': {'id': 'Kategori ditambahkan', 'en': 'Category added'},
    'kat.updated': {'id': 'Kategori diperbarui', 'en': 'Category updated'},
    'kat.deleted': {'id': 'Kategori dihapus', 'en': 'Category deleted'},
    'kat.nameHint': {'id': 'Nama kategori', 'en': 'Category name'},
    'kat.addTitle': {'id': 'Tambah Kategori', 'en': 'Add Category'},
    'kat.editTitle': {'id': 'Edit Kategori', 'en': 'Edit Category'},
    'kat.emptyFirst': {'id': 'Tambahkan kategori aduan pertama', 'en': 'Add the first complaint category'},
    'kat.hint': {'id': 'cth. Elektronik, Meubelair', 'en': 'e.g. Electronics, Furniture'},

    // ── Admin: pengaturan (lengkap) ───────────────────────────────
    'set.activity': {'id': 'Aktivitas Terakhir', 'en': 'Recent Activity'},
    'set.noActivity': {'id': 'Belum ada aktivitas tercatat.', 'en': 'No recorded activity.'},
    'set.followSystem': {'id': 'Ikut Sistem', 'en': 'Follow system'},
    'set.logoutDesc': {'id': 'Keluar dari sesi admin saat ini.', 'en': 'Sign out of the current admin session.'},
    'set.changeLog': {'id': 'Log perubahan data terbaru (20 terakhir).', 'en': 'Recent data change log (last 20).'},
    'set.themeMode': {'id': 'Mode tema', 'en': 'Theme mode'},
    'set.appName': {'id': 'Pengaduan Sarana Sekolah', 'en': 'School Facility Complaints'},
    'set.application': {'id': 'Aplikasi', 'en': 'Application'},
    'set.light': {'id': 'Terang', 'en': 'Light'},
    'set.dark': {'id': 'Gelap', 'en': 'Dark'},

    // ── Admin: pengguna (lengkap) ─────────────────────────────────
    'usr.emptyOther': {'id': 'Tidak ada pengguna', 'en': 'No users'},
    'usr.searchHint': {'id': 'Cari nama, NIS, atau role', 'en': 'Search name, ID, or role'},
    'usr.roleLabel': {'id': 'Role', 'en': 'Role'},

    // ── Profil (lengkap) ──────────────────────────────────────────
    'prof.pending': {'id': 'Menunggu Approval', 'en': 'Awaiting approval'},
    'prof.app': {'id': 'Pengaduan Sarana Sekolah - v1.0', 'en': 'School Facility Complaints - v1.0'},

    // ── Beranda siswa (lengkap) ───────────────────────────────────
    'home.broken': {'id': 'Ada yang rusak di sekolah?', 'en': 'Something broken at school?'},
    'home.tagline': {'id': 'Laporkan dalam hitungan detik dan pantau progres perbaikannya secara real-time.', 'en': 'Report in seconds and track repair progress in real time.'},
    'home.manageAccount': {'id': 'Kelola akun & logout', 'en': 'Manage account & sign out'},
    'home.viewStatus': {'id': 'Lihat status & feedback', 'en': 'View status & feedback'},
    'home.quickMenu': {'id': 'Menu Cepat', 'en': 'Quick Menu'},
    'home.startNow': {'id': 'Mulai laporkan kerusakan sarana sekolah', 'en': 'Start reporting school facility damage'},
    'home.emptySub': {'id': 'Mulai laporkan kerusakan sarana sekolah', 'en': 'Start reporting school facility damage'},
    'home.total': {'id': 'Total Aduan', 'en': 'Total Complaints'},

    // ── Register (lengkap) ────────────────────────────────────────
    'reg.approvalNote': {'id': 'Akun perlu disetujui admin sebelum bisa dipakai masuk.', 'en': 'The account needs admin approval before you can sign in.'},
    'reg.classHint': {'id': 'cth. XI IPA 2', 'en': 'e.g. XI Science 2'},
    'reg.submitNis': {'id': 'Daftar dengan NIS', 'en': 'Sign up with student ID'},
    'reg.subtitleShort': {'id': 'Daftar untuk melaporkan dan memantau aduan.', 'en': 'Sign up to report and track complaints.'},
    'reg.pending': {'id': 'Menunggu approval admin', 'en': 'Awaiting admin approval'},
    'reg.startNow': {'id': 'Mulai laporkan aduan', 'en': 'Start reporting'},
    'reg.nisLabel': {'id': 'Nomor induk siswa', 'en': 'Student identification number'},
    'reg.success': {'id': 'Registrasi berhasil - menunggu approval admin', 'en': 'Registration successful - awaiting admin approval'},
    'reg.failed': {'id': 'Registrasi gagal', 'en': 'Registration failed'},
    'reg.subtitleLong': {'id': 'Buat akun siswa, ajukan aduan sarana sekolah, dan ikuti progres perbaikannya secara transparan.', 'en': 'Create a student account, submit facility complaints, and follow repair progress transparently.'},
    'reg.weak': {'id': 'Lemah', 'en': 'Weak'},
    'reg.medium': {'id': 'Sedang', 'en': 'Medium'},
    'reg.strong': {'id': 'Kuat', 'en': 'Strong'},
    'reg.join': {'id': 'Bergabung', 'en': 'Join'},
    'reg.joinSub': {'id': 'Buat akun siswa, ajukan aduan sarana sekolah, dan ikuti progres perbaikannya secara transparan.', 'en': 'Create a student account, submit facility complaints, and follow repair progress transparently.'},
    'reg.step1': {'id': 'Daftar dengan NIS', 'en': 'Sign up with student ID'},
    'reg.step2': {'id': 'Menunggu approval admin', 'en': 'Awaiting admin approval'},
    'reg.step3': {'id': 'Mulai laporkan aduan', 'en': 'Start reporting'},
    'reg.createTitle': {'id': 'Buat Akun Siswa', 'en': 'Create Student Account'},
    'reg.createSub': {'id': 'Daftar untuk melaporkan dan memantau aduan.', 'en': 'Sign up to report and track complaints.'},
    'reg.nis': {'id': 'NIS', 'en': 'Student ID'},
    'reg.nisHelp': {'id': 'Nomor induk siswa', 'en': 'Student identification number'},
    'reg.kelasHint': {'id': 'cth. XI IPA 2', 'en': 'e.g. XI Science 2'},
    'reg.showPw': {'id': 'Tampilkan password', 'en': 'Show password'},
    'reg.hidePw': {'id': 'Sembunyikan password', 'en': 'Hide password'},
    'reg.pendingNotice': {'id': 'Akun perlu disetujui admin sebelum bisa dipakai masuk.', 'en': 'The account needs admin approval before you can sign in.'},
    'reg.fullName': {'id': 'Nama Lengkap', 'en': 'Full Name'},


    // ── Landing (lengkap) ─────────────────────────────────────────
    'land.heroTitle': {'id': 'Sampaikan Aduan,\nPantau Perbaikan\nSecara Real-time', 'en': 'Report Complaints,\nTrack Repairs\nIn Real Time'},
    'land.heroSub': {'id': 'Laporkan kerusakan sarana sekolah dalam hitungan detik. Admin menindaklanjuti dengan transparan, terukur, dan terdokumentasi.', 'en': 'Report school facility damage in seconds. Admin follows up transparently, measurably, and with a full record.'},
    'land.startNow': {'id': 'Mulai Sekarang', 'en': 'Get Started'},
    'land.why': {'id': 'Kenapa Platform Ini?', 'en': 'Why This Platform?'},
    'land.fast': {'id': 'Aduan Cepat', 'en': 'Fast Complaints'},
    'land.fastDesc': {'id': 'Form sederhana dengan verifikasi NIS otomatis, kirim dalam hitungan detik.', 'en': 'A simple form with automatic student ID verification, submitted in seconds.'},
    'land.free': {'id': 'Gratis untuk siswa', 'en': 'Free for students'},
    'land.trackProgres': {'id': 'Pantau Progres', 'en': 'Track Progress'},
    'land.trackProgresDesc': {'id': 'Lihat progres dari Menunggu hingga Selesai lewat timeline visual.', 'en': 'See progress from Pending to Resolved on a visual timeline.'},
    'land.realtime': {'id': 'Respon real-time', 'en': 'Real-time responses'},
    'land.audit': {'id': 'Riwayat audit', 'en': 'Audit history'},
    'land.auditDesc': {'id': 'Data terenkripsi, setiap perubahan tercatat di riwayat audit.', 'en': 'Encrypted data, every change recorded in the audit history.'},
    'land.feedbackAdmin': {'id': 'Feedback Admin', 'en': 'Admin Feedback'},
    'land.feedbackAdminDesc': {'id': 'Tanggapan dan solusi langsung dari admin pada setiap aduan.', 'en': 'Direct responses and solutions from admin for each complaint.'},
    'land.evidence': {'id': 'Bukti Foto', 'en': 'Photo Evidence'},
    'land.evidenceDesc': {'id': 'Upload beberapa foto kerusakan sebagai bukti pendukung.', 'en': 'Upload several damage photos as supporting evidence.'},
    'land.secure': {'id': 'Aman & Transparan', 'en': 'Safe & Transparent'},
    'land.allDevicesDesc': {'id': 'Nyaman di desktop, tablet, maupun ponsel — otomatis menyesuaikan.', 'en': 'Comfortable on desktop, tablet, or phone — adapts automatically.'},
    'land.howWork': {'id': 'Cara Kerja', 'en': 'How it Works'},
    'land.step1': {'id': 'Isi form, pilih kategori dan lokasi kerusakan.', 'en': 'Fill the form, pick a category and the damage location.'},
    'land.step2': {'id': 'Aduan diverifikasi, diprioritaskan, dan ditugaskan.', 'en': 'The complaint is verified, prioritized, and assigned.'},
    'land.step3': {'id': 'Ikuti timeline hingga aduan dinyatakan selesai.', 'en': 'Follow the timeline until the complaint is resolved.'},
    'land.rataRespon': {'id': 'Rata-rata Respon', 'en': 'Avg. response'},
    'land.sebaran': {'id': 'Sebaran perangkat', 'en': 'Device distribution'},
    'land.terkirim': {'id': 'Aduan terkirim', 'en': 'Complaints submitted'},
    'land.selesai': {'id': 'Selesai', 'en': 'Resolved'},
    'land.allDevices': {'id': 'Semua Perangkat', 'en': 'All Devices'},
    'land.footerTag': {'id': 'Dibuat dengan Flutter & Supabase', 'en': 'Built with Flutter & Supabase'},
    'land.banner': {'id': 'Baru: Lacak aduan tanpa login + notifikasi real-time + 2 bahasa (ID/EN)', 'en': 'New: Track complaints without login + real-time notifications + 2 languages (ID/EN)'},
    'land.sponsor': {'id': 'Platform resmi pelaporan kerusakan sarana dan prasarana sekolah. Cepat, terdokumentasi, dan transparan.', 'en': 'The official platform for reporting school facility and infrastructure damage. Fast, documented, and transparent.'},
    'land.deviceAll': {'id': 'Semua Perangkat', 'en': 'All Devices'},
    'land.register': {'id': 'Daftar Siswa', 'en': 'Student Sign up'},
    'land.needAccount': {'id': 'Buat akun siswa, ajukan aduan, dan pantau progresnya secara transparan.', 'en': 'Create a student account, submit complaints, and track progress transparently.'},
  };
}
