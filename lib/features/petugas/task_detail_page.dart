import 'package:material_ui/material_ui.dart';
import '../../core/l10n/l10n.dart';
import '../../core/constants.dart';
import '../../core/theme.dart';
import '../../core/tokens.dart';
import '../../core/errors.dart';
import '../../core/supabase_client.dart';
import '../../data/repositories/repositories.dart';
import '../../data/models/models.dart';
import '../../shared/widgets/components.dart';
import '../../shared/widgets/thread_section.dart';

class PetugasTaskDetailPage extends StatefulWidget {
  final int id;
  const PetugasTaskDetailPage({super.key, required this.id});
  @override
  State<PetugasTaskDetailPage> createState() => _PetugasTaskDetailPageState();
}

class _PetugasTaskDetailPageState extends State<PetugasTaskDetailPage> {
  final _repo = AspirasiRepository();
  Aspirasi? _a;
  List<AspirasiBukti> _bukti = [];
  List<AuditLog> _audit = [];
  List<Map<String, dynamic>> _bantuan = [];
  List<Map<String, dynamic>> _petugasList = [];
  bool _loading = true;
  bool _saving = false;
  String _status = AppConstants.statusMenunggu;
  int _progress = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final a = await _repo.getById(widget.id);
      final bRes = await supabase.from('aspirasi_bukti').select().eq('id_aspirasi', widget.id).order('created_at');
      final aRes = await supabase.from('audit_log').select().eq('entity', 'aspirasi').eq('entity_id', widget.id).order('created_at');
      List<Map<String, dynamic>> bantuan = const [];
      List<Map<String, dynamic>> petugasList = const [];
      try {
        final br = await supabase.from('aspirasi_bantuan').select('*, petugas:petugas_id(nis, siswa(nama))').eq('id_aspirasi', widget.id).order('created_at');
        bantuan = List<Map<String, dynamic>>.from((br as List?) ?? const []);
      } catch (_) {}
      try {
        final pr = await supabase.from('profiles').select('id, nis, siswa(nama)').eq('role', 'petugas').eq('account_status', 'active');
        petugasList = List<Map<String, dynamic>>.from((pr as List?) ?? const []);
      } catch (_) {}
      if (mounted) {
        setState(() {
           _a = a;
           _bukti = (bRes as List).map((e) => AspirasiBukti.fromMap(Map<String, dynamic>.from(e))).toList();
           _audit = (aRes as List).map((e) => AuditLog.fromMap(Map<String, dynamic>.from(e))).toList();
           _bantuan = bantuan;
           _petugasList = petugasList;
          if (a != null) {
            _status = a.status;
            _progress = a.progress;
          }
          _loading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    try {
      await _repo.updateByPetugas(widget.id, _status, _progress, null);
      await _load();
      if (mounted) Toast.show(context, 'Perubahan tersimpan');
    } catch (e) {
      if (mounted) Toast.show(context, friendlyError(e), error: true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  String _date(DateTime d) => '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';

  Widget _bantuanCard(BuildContext context) {
    final isPrimary = _a?.assignedTo == supabase.auth.currentUser?.id;
    final myPending = _bantuan.where((b) => b['petugas_id'] == supabase.auth.currentUser?.id && b['status'] == 'menunggu').toList();
    return SectionCard(
      title: 'Tim Bantuan',
      trailing: isPrimary
          ? TextButton.icon(
              onPressed: _requestHelp,
              icon: const Icon(Icons.person_add_alt_1_rounded, size: 16),
              label: const Text('Minta Bantuan'),
            )
          : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (myPending.isNotEmpty)
            ...myPending.map((b) => Container(
                  margin: const EdgeInsets.only(bottom: AppSpacing.md),
                  padding: const EdgeInsets.all(AppSpacing.md),
                  decoration: BoxDecoration(color: AppColors.warning.withValues(alpha: 0.08), borderRadius: AppRadius.rMd, border: Border.all(color: AppColors.warning.withValues(alpha: 0.3))),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('Anda diminta membantu aduan ini', style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.warning)),
                    const SizedBox(height: 8),
                    Row(children: [
                      FilledButton(onPressed: () async { await _repo.respondPetugasBantuan(b['id'] as int, true); await _load(); }, child: const Text('Terima')),
                      const SizedBox(width: 8),
                      OutlinedButton(onPressed: () async { await _repo.respondPetugasBantuan(b['id'] as int, false); await _load(); }, child: const Text('Tolak')),
                    ]),
                  ]),
                )),
          if (_bantuan.isEmpty)
            Text('Belum ada bantuan', style: AppText.muted(context))
          else
            ..._bantuan.map((b) {
              final petugas = b['petugas'] as Map<String, dynamic>?;
              final siswa = petugas?['siswa'] as Map<String, dynamic>?;
              final nama = siswa?['nama'] as String? ?? petugas?['nis'] as String? ?? '-';
              final status = b['status'] as String? ?? '-';
              return Container(
                margin: const EdgeInsets.only(bottom: AppSpacing.sm),
                padding: const EdgeInsets.all(AppSpacing.sm),
                decoration: BoxDecoration(color: Theme.of(context).colorScheme.surfaceContainerHighest, borderRadius: AppRadius.rMd),
                child: Row(children: [
                  Expanded(child: Text('$nama — $status', style: Theme.of(context).textTheme.bodySmall)),
                  if (status == 'diterima' && (isPrimary || b['petugas_id'] == supabase.auth.currentUser?.id))
                    TextButton(onPressed: () async { await _repo.endPetugasBantuan(b['id'] as int); await _load(); }, child: const Text('Akhiri')),
                ]),
              );
            }),
        ],
      ),
    );
  }

  Future<void> _requestHelp() async {
    final candidates = _petugasList.where((p) => p['id'] != supabase.auth.currentUser?.id).toList();
    if (candidates.isEmpty) {
      if (mounted) Toast.show(context, 'Tidak ada petugas lain', error: true);
      return;
    }
    String? selected = candidates.first['id'] as String?;
    final ctrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => StatefulBuilder(builder: (ctx, setSt) => AlertDialog(
        title: const Text('Minta Bantuan'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          DropdownButtonFormField<String>(
            initialValue: selected,
            items: candidates.map((p) {
              final s = p['siswa'] as Map<String, dynamic>?;
              final nama = s?['nama'] as String? ?? p['nis'] as String? ?? '-';
              return DropdownMenuItem(value: p['id'] as String, child: Text(nama));
            }).toList(),
            onChanged: (v) => setSt(() => selected = v),
            decoration: const InputDecoration(labelText: 'Pilih petugas'),
          ),
          const SizedBox(height: 12),
          TextField(controller: ctrl, decoration: const InputDecoration(labelText: 'Catatan (opsional)'), maxLines: 2),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(context.tr('util.cancel'))),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text(context.tr('util.save'))),
        ],
      )),
    );
    if (ok == true && selected != null) {
      try {
        await _repo.requestPetugasBantuan(widget.id, selected!, ctrl.text.trim().isEmpty ? null : ctrl.text.trim());
        await _load();
        if (mounted) Toast.show(context, 'Permintaan bantuan terkirim');
      } catch (e) {
        if (mounted) Toast.show(context, friendlyError(e), error: true);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return AppPage(child: Column(children: [PageHeader(title: 'Detail Tugas'), SectionCard(child: LoadingSkeleton(lines: 6, height: 48))]));
    }
    final a = _a;
    if (a == null) {
      return AppPage(child: Column(children: [PageHeader(title: 'Detail Tugas'), SectionCard(child: EmptyState(title: context.tr('common.notFound'), icon: Icons.search_off))]));
    }
    return AppPage(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PageHeader(title: 'Detail Tugas #${a.trackingCode ?? a.id}', subtitle: '${a.namaSiswa ?? (a.nis.isEmpty ? '-' : a.nis)} • ${a.namaKategori ?? '-'} • ${a.lokasi}', actions: [StatusBadge(status: a.status)]),
          LayoutBuilder(builder: (context, c) {
            final twoCol = c.maxWidth >= 1000;
            final left = Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              SectionCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(a.keterangan, style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800, height: 1.3)),
                const SizedBox(height: AppSpacing.xl),
                InfoRow(label: context.tr('det.student'), value: a.namaSiswa ?? (a.nis.isEmpty ? '-' : a.nis)),
                InfoRow(label: context.tr('det.category'), value: a.namaKategori ?? '-'),
                InfoRow(label: context.tr('det.location'), value: a.lokasi),
                InfoRow(label: context.tr('util.priority'), value: a.prioritas),
                InfoRow(label: context.tr('util.date'), value: _date(a.createdAt)),
                if (a.solusiDiharapkan != null) InfoRow(label: context.tr('common.expectedSolution'), value: a.solusiDiharapkan!),
              ])),
              const SizedBox(height: AppSpacing.lg),
              if (_bukti.isNotEmpty) ...[
                SectionCard(title: context.tr('common.evidence'), child: EvidenceGallery(urls: _bukti.map((b) => b.url).toList())),
                const SizedBox(height: AppSpacing.lg),
              ],
              SectionCard(title: context.tr('det.thread'), child: ThreadSection(
                aspirasiId: widget.id,
                ownPengirim: 'petugas',
                replyPengirim: 'petugas',
                canReply: true,
              )),
              const SizedBox(height: AppSpacing.lg),
              _bantuanCard(context),
            ]);
            final right = Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              SectionCard(title: 'Status & Progres', child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Wrap(spacing: 8, runSpacing: 8, children: [
                  AppConstants.statusMenunggu, AppConstants.statusDisetujui, AppConstants.statusProses, AppConstants.statusSelesai
                ].map((s) {
                  final sel = _status == s;
                  return ChoiceChip(label: Text(s), selected: sel, selectedColor: AppColors.primary.withValues(alpha: 0.15), onSelected: (_) => setState(() { _status = s; _progress = AppConstants.progressForStatus(s); }));
                }).toList()),
                const SizedBox(height: AppSpacing.lg),
                Row(children: [Text(context.tr('util.progress'), style: const TextStyle(fontWeight: FontWeight.w600)), const Spacer(), Text('$_progress%', style: const TextStyle(fontWeight: FontWeight.w800, color: AppColors.primary))]),
                Slider(value: _progress.toDouble(), min: 0, max: 100, divisions: 20, label: '$_progress%', onChanged: (v) => setState(() => _progress = v.round())),
                const SizedBox(height: AppSpacing.sm),
                SizedBox(height: 46, child: FilledButton.icon(onPressed: _saving ? null : _save, icon: _saving ? const SizedBox(height: 18, width: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : const Icon(Icons.save_rounded), label: Text(context.tr('adet.saveChanges')))),
              ])),
              const SizedBox(height: AppSpacing.lg),
              SectionCard(title: 'Prioritas & SLA', child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Prioritas: ${a.prioritas}', style: AppText.muted(context)),
                const SizedBox(height: AppSpacing.sm),
                Text(a.slaDeadline == null ? context.tr('adet.slaNotSet') : 'SLA: ${_date(a.slaDeadline!)}', style: AppText.muted(context)),
              ])),
              if (_audit.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.lg),
                SectionCard(title: context.tr('adet.historyChanges'), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: _audit.map((log) => Padding(padding: const EdgeInsets.only(bottom: AppSpacing.sm), child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Container(width: 8, height: 8, margin: const EdgeInsets.only(top: 6, right: 10), decoration: const BoxDecoration(color: AppColors.primary, shape: BoxShape.circle)),
                  Expanded(child: Text('${log.action} - ${log.createdAt.toLocal()}', style: AppText.muted(context, base: Theme.of(context).textTheme.bodySmall))),
                ]))).toList())),
              ],
            ]);
            if (twoCol) return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [Expanded(flex: 5, child: left), const SizedBox(width: AppSpacing.lg), Expanded(flex: 4, child: right)]);
            return Column(children: [left, const SizedBox(height: AppSpacing.lg), right]);
          }),
        ],
      ),
    );
  }
}