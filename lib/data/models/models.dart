class Siswa {
  final String nis;
  final String nama;
  final String kelas;
  Siswa({required this.nis, required this.nama, required this.kelas});
  factory Siswa.fromMap(Map<String, dynamic> m) =>
      Siswa(nis: m['nis'], nama: m['nama'], kelas: m['kelas']);
  Map<String, dynamic> toMap() => {'nis': nis, 'nama': nama, 'kelas': kelas};
}

class Kategori {
  final int id;
  final String ket;
  Kategori({required this.id, required this.ket});
  factory Kategori.fromMap(Map<String, dynamic> m) =>
      Kategori(id: m['id_kategori'], ket: m['ket_kategori']);
}

class Aspirasi {
  final int id;
  final String nis;
  final int idKategori;
  final String lokasi;
  final String keterangan;
  final String? solusiDiharapkan;
  final String status;
  final int progress;
  final String prioritas;
  final DateTime? slaDeadline;
  final String? assignedTo;
  final DateTime createdAt;
  final DateTime? updatedAt;
  final DateTime? firstResponseAt;
  final String? trackingCode;
  String? namaSiswa;
  String? namaKategori;
  bool isHelper;
  String? bantuanStatus;
  Aspirasi({
    required this.id,
    required this.nis,
    required this.idKategori,
    required this.lokasi,
    required this.keterangan,
    this.solusiDiharapkan,
    required this.status,
    required this.progress,
    this.prioritas = 'normal',
    this.slaDeadline,
    this.assignedTo,
    required this.createdAt,
    this.updatedAt,
    this.firstResponseAt,
    this.trackingCode,
    this.namaSiswa,
    this.namaKategori,
    this.isHelper = false,
    this.bantuanStatus,
  });
  factory Aspirasi.fromMap(Map<String, dynamic> m) => Aspirasi(
        id: m['id_aspirasi'],
        nis: (m['nis'] as String?) ?? '',
        idKategori: m['id_kategori'],
        lokasi: m['lokasi'],
        keterangan: m['keterangan'],
        solusiDiharapkan: m['solusi_diharapkan'],
        status: m['status'],
        progress: m['progress'] ?? 0,
        prioritas: m['prioritas'] ?? 'normal',
        slaDeadline: m['sla_deadline'] != null ? DateTime.parse(m['sla_deadline']) : null,
        assignedTo: m['assigned_to'] as String?,
        createdAt: DateTime.parse(m['created_at']),
        updatedAt: m['updated_at'] != null ? DateTime.parse(m['updated_at']) : null,
        firstResponseAt: m['first_response_at'] != null ? DateTime.parse(m['first_response_at']) : null,
        trackingCode: m['tracking_code'] as String?,
        namaSiswa: m['siswa']?['nama'],
        namaKategori: m['kategori']?['ket_kategori'],
      );
}

class UmpanBalik {
  final int id;
  final int idAspirasi;
  final String adminId;
  final String isi;
  final String pengirim;
  final bool dibaca;
  final DateTime createdAt;
  UmpanBalik({
    required this.id,
    required this.idAspirasi,
    this.adminId = '',
    required this.isi,
    this.pengirim = 'admin',
    this.dibaca = false,
    required this.createdAt,
  });
  factory UmpanBalik.fromMap(Map<String, dynamic> m) => UmpanBalik(
        id: m['id'],
        idAspirasi: m['id_aspirasi'],
        adminId: m['admin_id'] ?? '',
        isi: m['isi'],
        pengirim: m['pengirim'] ?? 'admin',
        dibaca: m['dibaca'] ?? false,
        createdAt: DateTime.parse(m['created_at']),
      );
}
class AspirasiBukti {
  final int id;
  final int idAspirasi;
  final String url;
  final DateTime createdAt;
  AspirasiBukti({required this.id, required this.idAspirasi, required this.url, required this.createdAt});
  factory AspirasiBukti.fromMap(Map<String, dynamic> m) => AspirasiBukti(
        id: m['id'] as int,
        idAspirasi: m['id_aspirasi'] as int,
        url: m['url'] as String,
        createdAt: DateTime.parse(m['created_at'] as String),
      );
}

class Notifikasi {
  final int id;
  final String nis;
  final String judul;
  final String isi;
  final bool dibaca;
  final String tipe;
  final int? aspirasiId;
  final DateTime createdAt;
  Notifikasi({
    required this.id,
    required this.nis,
    required this.judul,
    required this.isi,
    required this.dibaca,
    this.tipe = 'status',
    this.aspirasiId,
    required this.createdAt,
  });
  factory Notifikasi.fromMap(Map<String, dynamic> m) => Notifikasi(
        id: m['id'] as int,
        nis: (m['nis'] as String?) ?? '',
        judul: m['judul'] as String,
        isi: m['isi'] as String,
        dibaca: m['dibaca'] as bool,
        tipe: (m['tipe'] as String?) ?? 'status',
        aspirasiId: m['aspirasi_id'] as int?,
        createdAt: DateTime.parse(m['created_at'] as String),
      );
}

class AuditLog {
  final int id;
  final String entity;
  final int entityId;
  final String action;
  final String? actor;
  final Map<String, dynamic>? detail;
  final DateTime createdAt;
  AuditLog({required this.id, required this.entity, required this.entityId, required this.action, this.actor, this.detail, required this.createdAt});
  factory AuditLog.fromMap(Map<String, dynamic> m) => AuditLog(
        id: (m['id'] as num?)?.toInt() ?? 0,
        entity: (m['entity'] as String?) ?? '',
        entityId: (m['entity_id'] as num?)?.toInt() ?? 0,
        action: (m['action'] as String?) ?? '',
        actor: m['actor'] as String?,
        detail: m['detail'] == null ? null : Map<String, dynamic>.from(m['detail'] as Map),
        createdAt: DateTime.parse(m['created_at'].toString()),
      );
}
