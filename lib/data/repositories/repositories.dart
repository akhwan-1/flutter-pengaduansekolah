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
    final res = await supabase.from('profiles').select().eq('id', uid).maybeSingle();
    return res;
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
  Future<List<Kategori>> list() async {
    final res = await supabase.from('kategori').select().order('id_kategori');
    return (res as List).map((e) => Kategori.fromMap(e)).toList();
  }

  Future<void> create(String ket) async {
    await supabase.from('kategori').insert({'ket_kategori': ket});
  }

  Future<void> update(int id, String ket) async {
    await supabase.from('kategori').update({'ket_kategori': ket}).eq('id_kategori', id);
  }

  Future<void> delete(int id) async {
    await supabase.from('kategori').delete().eq('id_kategori', id);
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

  Future<Map<String, dynamic>> getAdminDashboardMetrics() async {
    final res = await supabase.rpc('get_admin_dashboard_metrics');
    return Map<String, dynamic>.from(res as Map);
  }
}

class FeedbackRepository {
  Future<List<UmpanBalik>> listByAspirasi(int idAspirasi) async {
    final res = await supabase
        .from('umpan_balik')
        .select()
        .eq('id_aspirasi', idAspirasi)
        .order('created_at');
    return (res as List).map((e) => UmpanBalik.fromMap(e)).toList();
  }

  Future<void> create(int idAspirasi, String isi) async {
    final uid = supabase.auth.currentUser!.id;
    await supabase.from('umpan_balik').insert({
      'id_aspirasi': idAspirasi,
      'admin_id': uid,
      'isi': isi,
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
        namaKategori: m['ket_kategori'] as String?,
      );
    }).toList();
  }

  Future<int> submitAspirasiAnon({
    required int idKategori,
    required String lokasi,
    required String keterangan,
    String? solusiDiharapkan,
    List<String>? bukti,
  }) async {
    final res = await supabase.rpc('submit_aspirasi_anon', params: {
      'p_id_kategori': idKategori,
      'p_lokasi': lokasi.trim(),
      'p_keterangan': keterangan.trim(),
      'p_solusi_diharapkan': solusiDiharapkan,
      'p_bukti': bukti,
    });
    return (res as num).toInt();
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
        createdAt: DateTime.parse(m['created_at'] as String),
      );
    }).toList();
  }
}class BuktiRepository {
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
  Future<List<Notifikasi>> list(String nis) async {
    final res = await supabase.rpc('get_notifikasi', params: {'p_nis': nis.trim()});
    return (res as List).map((e) => Notifikasi.fromMap(Map<String, dynamic>.from(e as Map))).toList();
  }

  Future<void> markRead(int id, String nis) async {
    await supabase.rpc('mark_notifikasi_read', params: {'p_id': id, 'p_nis': nis.trim()});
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
