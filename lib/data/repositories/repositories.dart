import '../../core/supabase_client.dart';
import '../../core/constants.dart';
import '../models/models.dart';

class AuthRepository {
  Future<void> signInSiswa(String nis, String password) async {
    if (nis.trim().isEmpty || password.isEmpty) throw Exception('NIS dan password wajib diisi');
    final email = '${nis.trim()}@siswa.app';
    await supabase.auth.signInWithPassword(email: email, password: password);
  }

  Future<void> signInAdmin(String username, String password) async {
    if (username.trim().isEmpty || password.isEmpty) throw Exception('Username dan password wajib diisi');
    final email = '${username.trim()}@admin.app';
    await supabase.auth.signInWithPassword(email: email, password: password);
  }

  Future<void> registerSiswa({
    required String nis,
    required String nama,
    required String kelas,
    required String password,
  }) async {
    if (nis.trim().isEmpty || nama.trim().isEmpty || kelas.trim().isEmpty) {
      throw Exception('NIS, nama, dan kelas wajib diisi');
    }
    if (password.length < 6) throw Exception('Password minimal 6 karakter');
    final res = await supabase.functions.invoke('register-student', body: {
      'nis': nis.trim(),
      'nama': nama.trim(),
      'kelas': kelas.trim(),
      'password': password,
    });
    if (res.status != 200) {
      final data = res.data;
      final msg = (data is Map && data['error'] != null) ? data['error'].toString() : 'Registrasi gagal';
      throw Exception(msg);
    }
  }

  Future<Map<String, dynamic>?> getProfile(String uid) async {
    final res = await supabase
        .from('profiles')
        .select('*, siswa(nama, kelas)')
        .eq('id', uid)
        .maybeSingle();
    if (res == null) return res;
    final m = Map<String, dynamic>.from(res);
    final siswa = m['siswa'];
    if (siswa is Map) {
      m['nama'] = m['nama'] ?? siswa['nama'];
      m['kelas'] = m['kelas'] ?? siswa['kelas'];
    }
    return m;
  }

  Future<void> signInPetugas(String username, String password) async {
    if (username.trim().isEmpty || password.isEmpty) throw Exception('Username dan password wajib diisi');
    final email = '${username.trim()}@petugas.app';
    await supabase.auth.signInWithPassword(email: email, password: password);
  }

  Future<void> setAccountStatus(String uid, String status) async {
    await supabase.rpc('set_account_status', params: {'p_uid': uid, 'p_status': status});
  }

  Future<void> createPetugasAccount({required String username, required String nama, required String password}) async {
    final res = await supabase.functions.invoke('create-staff-account', body: {
      'username': username.trim(),
      'nama': nama.trim(),
      'password': password,
      'role': 'petugas',
    });
    if (res.status != 200) {
      final data = res.data;
      final msg = (data is Map && data['error'] != null) ? data['error'].toString() : 'Gagal membuat akun petugas';
      throw Exception(msg);
    }
  }

  Future<List<Kategori>> getPetugasKategori({String? petugasId}) async {
    final res = await supabase.rpc('get_petugas_kategori', params: {'p_petugas': petugasId});
    return (res as List).map((e) {
      final m = Map<String, dynamic>.from(e as Map);
      return Kategori(id: m['id_kategori'] as int, ket: m['ket_kategori'] as String);
    }).toList();
  }

  Future<void> setPetugasKategori(List<int> ids) async {
    await supabase.rpc('set_petugas_kategori', params: {'p_ids': ids});
  }

  Future<void> setPetugasMultiKategori(String uid, bool allowed) async {
    await supabase.rpc('set_petugas_multi_kategori', params: {'p_uid': uid, 'p_allowed': allowed});
  }

  Future<void> signOut() => supabase.auth.signOut();

  Future<void> approveSiswa(String uid) async {
    await supabase.rpc('approve_siswa', params: {'p_uid': uid});
  }

  Future<void> rejectSiswa(String uid) async {
    await supabase.rpc('reject_siswa', params: {'p_uid': uid});
  }
}

class KategoriRepository {
  static List<Kategori>? _cache;
  Future<List<Kategori>> list() async {
    if (_cache != null) return _cache!;
    final res = await supabase.from('kategori').select().order('id_kategori');
    _cache = (res as List).map((e) => Kategori.fromMap(e)).toList();
    return _cache!;
  }

  static void invalidate() => _cache = null;

  Future<void> create(String ket) async {
    await supabase.from('kategori').insert({'ket_kategori': ket});
    invalidate();
  }

  Future<void> update(int id, String ket) async {
    await supabase.from('kategori').update({'ket_kategori': ket}).eq('id_kategori', id);
    invalidate();
  }

  Future<void> delete(int id) async {
    await supabase.from('kategori').delete().eq('id_kategori', id);
    invalidate();
  }
}

class AspirasiRepository {
  Future<void> create({
    required String nis,
    required int idKategori,
    required String lokasi,
    required String keterangan,
    String? solusiDiharapkan,
  }) async {
    await supabase.from('aspirasi').insert({
      'nis': nis,
      'id_kategori': idKategori,
      'lokasi': lokasi,
      'keterangan': keterangan,
      'solusi_diharapkan': solusiDiharapkan,
      'status': AppConstants.statusMenunggu,
      'progress': 0,
    });
  }

  Future<List<Aspirasi>> listBySiswa(String nis) async {
    final res = await supabase
        .from('aspirasi')
        .select('*, siswa(nama), kategori(ket_kategori)')
        .eq('nis', nis)
        .order('created_at', ascending: false);
    return (res as List).map((e) => Aspirasi.fromMap(e)).toList();
  }

  Future<List<Aspirasi>> listAll({
    String? nis,
    int? idKategori,
    DateTime? start,
    DateTime? end,
  }) async {
    var q = supabase.from('aspirasi').select('*, siswa(nama), kategori(ket_kategori)');
    if (nis != null && nis.isNotEmpty) q = q.eq('nis', nis);
    if (idKategori != null) q = q.eq('id_kategori', idKategori);
    if (start != null) q = q.gte('created_at', start.toIso8601String());
    if (end != null) q = q.lte('created_at', end.toIso8601String());
    final res = await q.order('created_at', ascending: false).limit(500);
    return (res as List).map((e) => Aspirasi.fromMap(e)).toList();
  }

  Future<Aspirasi?> getById(int id) async {
    final res = await supabase
        .from('aspirasi')
        .select('*, siswa(nama), kategori(ket_kategori)')
        .eq('id_aspirasi', id)
        .maybeSingle();
    if (res == null) return null;
    return Aspirasi.fromMap(res);
  }

  Future<void> updateStatus(int id, String status, int progress) async {
    await supabase.from('aspirasi').update({
      'status': status,
      'progress': progress,
      'updated_at': DateTime.now().toIso8601String(),
    }).eq('id_aspirasi', id);
  }

  Future<void> assign(int id, String teknisiId, String? catatan) async {
    await supabase.rpc('assign_aspirasi', params: {'p_id_aspirasi': id, 'p_teknisi_id': teknisiId, 'p_catatan': catatan});
  }

  Future<void> setPrioritasSla(int id, String prioritas, DateTime? deadline) async {
    await supabase.rpc('set_prioritas_sla', params: {'p_id_aspirasi': id, 'p_prioritas': prioritas, 'p_sla_deadline': deadline?.toIso8601String()});
  }

  Future<Map<String, dynamic>> getAnalytics() async {
    final res = await supabase.rpc('get_analytics');
    return Map<String, dynamic>.from(res as Map);
  }

  Future<List<Map<String, dynamic>>> getDailyCounts() async {
    final res = await supabase.rpc('get_daily_counts');
    return (res as List).map((e) => Map<String, dynamic>.from(e as Map)).toList();
  }

  Future<Map<String, dynamic>> getAdminDashboardMetrics() async {
    final res = await supabase.rpc('get_admin_dashboard_metrics');
    return Map<String, dynamic>.from(res as Map);
  }

  Future<List<Aspirasi>> listAssigned() async {
    final res = await supabase.rpc('get_assigned_aspirasi');
    return (res as List).map((e) {
      final m = Map<String, dynamic>.from(e as Map);
      return Aspirasi(
        id: m['id_aspirasi'] as int,
        nis: (m['nis'] as String?) ?? '',
        idKategori: m['id_kategori'] as int,
        lokasi: m['lokasi'] as String,
        keterangan: m['keterangan'] as String,
        solusiDiharapkan: m['solusi_diharapkan'] as String?,
        status: m['status'] as String,
        progress: (m['progress'] as num?)?.toInt() ?? 0,
        prioritas: m['prioritas'] as String? ?? 'normal',
        slaDeadline: m['sla_deadline'] != null ? DateTime.parse(m['sla_deadline'] as String) : null,
        assignedTo: m['assigned_to'] as String?,
        createdAt: DateTime.parse(m['created_at'] as String),
        updatedAt: m['updated_at'] != null ? DateTime.parse(m['updated_at'] as String) : null,
        trackingCode: m['tracking_code'] as String?,
        namaKategori: m['ket_kategori'] as String?,
        isHelper: (m['is_helper'] as bool?) ?? false,
        bantuanStatus: m['bantuan_status'] as String?,
      );
    }).toList();
  }

  Future<Map<String, dynamic>> getPetugasDashboardMetrics() async {
    final res = await supabase.rpc('get_petugas_dashboard_metrics');
    return Map<String, dynamic>.from(res as Map);
  }

  Future<int> requestPetugasBantuan(int id, String petugasUid, String? catatan) async {
    final res = await supabase.rpc('request_petugas_bantuan', params: {
      'p_id': id,
      'p_petugas': petugasUid,
      'p_catatan': catatan,
    });
    return (res as num).toInt();
  }

  Future<void> respondPetugasBantuan(int bantuanId, bool accept) async {
    await supabase.rpc('respond_petugas_bantuan', params: {'p_bantuan_id': bantuanId, 'p_accept': accept});
  }

  Future<void> endPetugasBantuan(int bantuanId) async {
    await supabase.rpc('end_petugas_bantuan', params: {'p_bantuan_id': bantuanId});
  }

  Future<void> updateByPetugas(int id, String status, int progress, String? feedback) async {
    await supabase.rpc('update_aspirasi_by_petugas', params: {
      'p_id': id,
      'p_status': status,
      'p_progress': progress,
      'p_feedback': feedback,
    });
  }
}

class FeedbackRepository {
  Future<List<UmpanBalik>> listByAspirasi(int idAspirasi, {String nis = ''}) async {
    final res = await supabase.rpc('get_feedback_by_aspirasi', params: {'p_id_aspirasi': idAspirasi, 'p_nis': nis.trim()});
    return (res as List).map((e) {
      final m = Map<String, dynamic>.from(e as Map);
      return UmpanBalik(
        id: m['id'] as int,
        idAspirasi: idAspirasi,
        adminId: '',
        isi: m['isi'] as String,
        pengirim: m['pengirim'] as String? ?? 'admin',
        dibaca: m['dibaca'] as bool? ?? false,
        createdAt: DateTime.parse(m['created_at'] as String),
      );
    }).toList();
  }

  Future<void> create(int idAspirasi, String isi) async {
    final uid = supabase.auth.currentUser!.id;
    await supabase.from('umpan_balik').insert({
      'id_aspirasi': idAspirasi,
      'admin_id': uid,
      'isi': isi,
      'pengirim': 'admin',
    });
  }

  Future<void> reply(int idAspirasi, String isi, {required String pengirim}) async {
    await supabase.from('umpan_balik').insert({
      'id_aspirasi': idAspirasi,
      'admin_id': supabase.auth.currentUser!.id,
      'isi': isi,
      'pengirim': pengirim,
    });
  }
}

class SiswaRepository {
  Future<Map<String, dynamic>?> verifySiswa(String nis) async {
    final res = await supabase.rpc('verify_siswa', params: {'p_nis': nis.trim()});
    final list = res as List;
    if (list.isEmpty) return null;
    return Map<String, dynamic>.from(list.first as Map);
  }

  Future<List<Kategori>> getKategori() async {
    final res = await supabase.rpc('get_kategori');
    return (res as List).map((e) => Kategori(id: e['id_kategori'] as int, ket: e['ket_kategori'] as String)).toList();
  }

  Future<int> submitAspirasi({
    required String nis,
    required int idKategori,
    required String lokasi,
    required String keterangan,
    String? solusiDiharapkan,
    List<String>? bukti,
  }) async {
    final res = await supabase.rpc('submit_aspirasi', params: {
      'p_nis': nis.trim(),
      'p_id_kategori': idKategori,
      'p_lokasi': lokasi.trim(),
      'p_keterangan': keterangan.trim(),
      'p_solusi_diharapkan': solusiDiharapkan,
      'p_bukti': bukti,
    });
    return (res as num).toInt();
  }

  Future<List<Aspirasi>> getAspirasiByNis(String nis) async {
    final res = await supabase.rpc('get_aspirasi_by_nis', params: {'p_nis': nis.trim()});
    return (res as List).map((e) {
      final m = Map<String, dynamic>.from(e as Map);
      return Aspirasi(
        id: m['id_aspirasi'] as int,
        nis: m['nis'] as String,
        idKategori: m['id_kategori'] as int,
        lokasi: m['lokasi'] as String,
        keterangan: m['keterangan'] as String,
        solusiDiharapkan: m['solusi_diharapkan'] as String?,
        status: m['status'] as String,
        progress: (m['progress'] as num?)?.toInt() ?? 0,
        prioritas: m['prioritas'] as String? ?? 'normal',
        slaDeadline: m['sla_deadline'] != null ? DateTime.parse(m['sla_deadline'] as String) : null,
        assignedTo: m['assigned_to'] as String?,
        createdAt: DateTime.parse(m['created_at'] as String),
        updatedAt: m['updated_at'] != null ? DateTime.parse(m['updated_at'] as String) : null,
        trackingCode: m['tracking_code'] as String?,
        namaKategori: m['ket_kategori'] as String?,
      );
    }).toList();
  }

  Future<List<UmpanBalik>> getFeedback(int idAspirasi, String nis) async {
    final res = await supabase.rpc('get_feedback_by_aspirasi', params: {'p_id_aspirasi': idAspirasi, 'p_nis': nis.trim()});
    return (res as List).map((e) {
      final m = Map<String, dynamic>.from(e as Map);
      return UmpanBalik(
        id: m['id'] as int,
        idAspirasi: idAspirasi,
        adminId: '',
        isi: m['isi'] as String,
        pengirim: m['pengirim'] as String? ?? 'admin',
        dibaca: m['dibaca'] as bool? ?? false,
        createdAt: DateTime.parse(m['created_at'] as String),
      );
    }).toList();
  }

  Future<Aspirasi?> getAspirasiById(int id) async {
    final res = await supabase
        .from('aspirasi')
        .select('*, kategori(ket_kategori)')
        .eq('id_aspirasi', id)
        .maybeSingle();
    if (res == null) return null;
    return Aspirasi.fromMap(Map<String, dynamic>.from(res));
  }

  Future<List<Map<String, dynamic>>> findSimilar(int idKategori, String teks) async {
    final res = await supabase.rpc('find_similar_aspirasi', params: {
      'p_id_kategori': idKategori,
      'p_teks': teks,
    });
    return (res as List).map((e) => Map<String, dynamic>.from(e as Map)).toList();
  }
}

class BuktiRepository {
  Future<List<AspirasiBukti>> getByAspirasi(int idAspirasi, String nis) async {
    final res = await supabase.rpc('get_bukti_by_aspirasi', params: {'p_id_aspirasi': idAspirasi, 'p_nis': nis.trim()});
    return (res as List).map((e) {
      final m = Map<String, dynamic>.from(e as Map);
      return AspirasiBukti(id: m['id'] as int, idAspirasi: idAspirasi, url: m['url'] as String, createdAt: DateTime.parse(m['created_at'] as String));
    }).toList();
  }

  Future<List<AspirasiBukti>> getAdmin(int idAspirasi) async {
    final res = await supabase.rpc('get_bukti_admin', params: {'p_id_aspirasi': idAspirasi});
    return (res as List).map((e) {
      final m = Map<String, dynamic>.from(e as Map);
      return AspirasiBukti(id: m['id'] as int, idAspirasi: idAspirasi, url: m['url'] as String, createdAt: DateTime.parse(m['created_at'] as String));
    }).toList();
  }
}

class NotifikasiRepository {
  Future<List<Notifikasi>> list(String? nis) async {
    final res = await supabase.rpc('get_notifikasi', params: {'p_nis': nis?.trim()});
    return (res as List).map((e) => Notifikasi.fromMap(Map<String, dynamic>.from(e as Map))).toList();
  }

  Future<void> markRead(int id, String? nis) async {
    await supabase.rpc('mark_notifikasi_read', params: {'p_id': id, 'p_nis': nis?.trim()});
  }

  Future<void> markAllRead(String? nis) async {
    await supabase.rpc('mark_all_notifikasi_read', params: {'p_nis': nis?.trim()});
  }
}

class AuditRepository {
  Future<List<AuditLog>> list(String entity, int entityId) async {
    final res = await supabase.rpc('get_audit_log', params: {'p_entity': entity, 'p_entity_id': entityId});
    return (res as List).map((e) => AuditLog.fromMap(Map<String, dynamic>.from(e as Map))).toList();
  }

  Future<List<AuditLog>> recent({int limit = 50}) async {
    final res = await supabase.rpc('get_recent_audit', params: {'p_limit': limit});
    return (res as List).map((e) => AuditLog.fromMap(Map<String, dynamic>.from(e as Map))).toList();
  }
}

class PublicTrackingRepository {
  Future<Map<String, dynamic>> track(String kode) async {
    final res = await supabase.rpc('get_public_tracking', params: {'p_kode': kode.trim()});
    return Map<String, dynamic>.from(res as Map);
  }
}

class LandingStatsRepository {
  static Map<String, dynamic>? _cache;
  static DateTime? _cacheAt;
  Future<Map<String, dynamic>> fetch() async {
    if (_cache != null && _cacheAt != null && DateTime.now().difference(_cacheAt!) < const Duration(minutes: 5)) {
      return _cache!;
    }
    final res = await supabase.rpc('get_landing_stats');
    _cache = Map<String, dynamic>.from(res as Map);
    _cacheAt = DateTime.now();
    return _cache!;
  }
}
