class AppConstants {
  static const String roleSiswa = 'siswa';
  static const String roleAdmin = 'admin';
  static const String rolePetugas = 'petugas';

  static const String statusMenunggu = 'Menunggu';
  static const String statusDisetujui = 'Disetujui';
  static const String statusDitolak = 'Ditolak';
  static const String statusProses = 'Proses';
  static const String statusSelesai = 'Selesai';

  static int progressForStatus(String status) {
    switch (status) {
      case statusDisetujui:
        return 25;
      case statusProses:
        return 50;
      case statusSelesai:
        return 100;
      default:
        return 0;
    }
  }
}
