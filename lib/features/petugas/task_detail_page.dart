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

class PetugasTaskDetailPage extends StatefulWidget {
  final int id;
  const PetugasTaskDetailPage({super.key, required this.id});
  @override
  State<PetugasTaskDetailPage> createState() => _PetugasTaskDetailPageState();
}

class _PetugasTaskDetailPageState extends State<PetugasTaskDetailPage> {
  final _repo = AspirasiRepository();
  Aspirasi? _a;
  List<UmpanBalik> _fbs = [];
  List<AspirasiBukti> _bukti = [];
  List<AuditLog> _audit = [];
  bool _loading = true;
  bool _saving = false;
  String _status = AppConstants.statusMenunggu;
  int _progress = 0;
  final _feedback = TextEditingController();

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _feedback.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final a = await _repo.getById(widget.id);
      final fbRes = await supabase.from('umpan_balik').select().eq('id_aspirasi', widget.id).order('created_at');
      final bRes = await supabase.from('aspirasi_bukti').select().eq('id_aspirasi', widget.id).order('created_at');
      final aRes = await supabase.from('audit_log').select().eq('entity', 'aspirasi').eq('entity_id', widget.id).order('created_at');
      if (mounted) {
        setState(() {
          _a = a;
          _fbs = (fbRes as List).map((e) => UmpanBalik.fromMap(Map<String, dynamic>.from(e))).toList();
          _bukti = (bRes as List).map((e) => AspirasiBukti.fromMap(Map<String, dynamic>.from(e))).toList();
          _audit = (aRes as List).map((e) => AuditLog.fromMap(Map<String, dynamic>.from(e))).toList();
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
      await _repo.updateByPetugas(widget.id, _status, _progress, _feedback.text.trim().isEmpty ? null : _feedback.text.trim());
      _feedback.clear();
      await _load();
      if (mounted) Toast.show(context, 'Perubahan tersimpan');
    } catch (e) {
      if (mounted) Toast.show(context, friendlyError(e), error: true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  String _date(DateTime d) => '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';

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
          PageHeader(title: 'Detail Tugas #${a.trackingCode ?? a.id}', subtitle: '${a.namaSiswa ?? a.nis} • ${a.namaKategori ?? '-'} • ${a.lokasi}', actions: [StatusBadge(status: a.status)]),
          LayoutBuilder(builder: (context, c) {
            final twoCol = c.maxWidth >= 1000;
            final left = Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              SectionCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(a.keterangan, style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800, height: 1.3)),
                const SizedBox(height: AppSpacing.xl),
                InfoRow(label: context.tr('det.student'), value: a.namaSiswa ?? a.nis),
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
              SectionCard(title: 'Riwayat Feedback', child: _fbs.isEmpty
                  ? EmptyState(title: context.tr('common.noFeedback'), icon: Icons.chat_bubble_outline)
                  : Column(children: _fbs.map((f) => Container(
                      width: double.infinity,
                      margin: const EdgeInsets.only(bottom: AppSpacing.md),
                      padding: const EdgeInsets.all(AppSpacing.lg),
                      decoration: BoxDecoration(color: AppColors.primary.withValues(alpha: 0.05), borderRadius: AppRadius.rMd, border: Border.all(color: AppColors.primary.withValues(alpha: 0.15))),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text('${f.pengirim} - ${_date(f.createdAt)}', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.primary)),
                        const SizedBox(height: 6),
                        Text(f.isi, style: const TextStyle(height: 1.5)),
                      ]),
                    )).toList())),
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
                TextField(controller: _feedback, maxLines: 3, decoration: InputDecoration(labelText: 'Feedback / catatan petugas', hintText: 'Tulis catatan pekerjaan...')),
                const SizedBox(height: AppSpacing.lg),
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