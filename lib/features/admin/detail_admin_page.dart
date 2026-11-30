import 'package:material_ui/material_ui.dart';
import '../../core/l10n/l10n.dart';
import '../../core/constants.dart';
import '../../core/errors.dart';
import '../../core/theme.dart';
import '../../core/tokens.dart';
import '../../data/repositories/repositories.dart';
import '../../data/models/models.dart';
import '../../shared/widgets/components.dart';
import '../../core/supabase_client.dart';

class DetailAdminPage extends StatefulWidget {
  final int id;
  const DetailAdminPage({super.key, required this.id});
  @override
  State<DetailAdminPage> createState() => _DetailAdminPageState();
}

class _DetailAdminPageState extends State<DetailAdminPage> {
  final _aspRepo = AspirasiRepository();
  final _fbRepo = FeedbackRepository();
  final _buktiRepo = BuktiRepository();
  final _auditRepo = AuditRepository();
  Aspirasi? _a;
  List<UmpanBalik> _fbs = [];
  List<AspirasiBukti> _bukti = [];
  List<AuditLog> _audit = [];
  bool _loading = true;
  bool _saving = false;
  String _status = AppConstants.statusMenunggu;
  int _progress = 0;
  String _prioritas = 'normal';
  DateTime? _slaDeadline;
  String? _selectedTeknisi;
  List<Map<String, dynamic>> _teknisi = [];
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
      final a = await _aspRepo.getById(widget.id);
      List<UmpanBalik> fbs = const <UmpanBalik>[];
      List<AspirasiBukti> bukti = const <AspirasiBukti>[];
      List<AuditLog> audit = const <AuditLog>[];
      List<Map<String, dynamic>> teknisi = const <Map<String, dynamic>>[];
      try { fbs = await _fbRepo.listByAspirasi(widget.id); } catch (_) {}
      try { bukti = await _buktiRepo.getAdmin(widget.id); } catch (_) {}
      try { audit = await _auditRepo.list('aspirasi', widget.id); } catch (_) {}
      try {
        final rows = await supabase.from('profiles').select('id, nis, role, siswa(nama)').inFilter('role', ['admin', 'petugas']);
        teknisi = List<Map<String, dynamic>>.from((rows as List?) ?? const []);
        for (final t in teknisi) {
          final s = t['siswa'];
          if (s is Map) t['nama'] = (t['nama'] as String?) ?? s['nama'] as String?;
        }
      } catch (_) {}
      if (mounted) {
        setState(() {
          _a = a;
          _fbs = fbs;
          _bukti = bukti;
          _audit = audit;
          _teknisi = teknisi;
          if (a != null) {
            _status = a.status;
            _progress = a.progress;
            _prioritas = a.prioritas;
            _slaDeadline = a.slaDeadline;
            _selectedTeknisi = a.assignedTo;
          }
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() { _loading = false; });
    }
  }

  Future<void> _saveStatus() async {
    setState(() => _saving = true);
    try {
      await _aspRepo.updateStatus(widget.id, _status, _progress);
      if (_feedback.text.trim().isNotEmpty) {
        await _fbRepo.create(widget.id, _feedback.text.trim());
        _feedback.clear();
      }
      await _load();
      if (mounted) Toast.show(context, context.tr('adet.saved'));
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
        return AppPage(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            PageHeader(title: context.tr('adet.title')),
            SectionCard(child: LoadingSkeleton(lines: 6, height: 48)),
          ],
        ),
      );
    }
    final a = _a;
    if (a == null) {
      return AppPage(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            PageHeader(title: context.tr('adet.title')),
            SectionCard(child: EmptyState(title: context.tr('common.notFound'), icon: Icons.search_off)),
          ],
        ),
      );
    }

    return AppPage(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PageHeader(
            title: '${context.tr('adet.title')} #${a.trackingCode ?? a.id}',
            subtitle: '${a.namaSiswa ?? a.nis} • ${a.namaKategori ?? '-'} • ${a.lokasi}',
            actions: [StatusBadge(status: a.status)],
          ),
          LayoutBuilder(
            builder: (context, c) {
              final twoCol = c.maxWidth >= 1000;
              final left = Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _infoCard(context, a),
                  const SizedBox(height: AppSpacing.lg),
                  if (_bukti.isNotEmpty) ...[
                    _buktiCard(context),
                    const SizedBox(height: AppSpacing.lg),
                  ],
                  _feedbackCard(context),
                ],
              );
              final right = Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _statusCard(context),
                  const SizedBox(height: AppSpacing.lg),
                  _slaCard(context),
                  const SizedBox(height: AppSpacing.lg),
                  _assignCard(context),
                  if (_audit.isNotEmpty) ...[
                    const SizedBox(height: AppSpacing.lg),
                    _auditCard(context),
                  ],
                ],
              );
              if (twoCol) {
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(flex: 5, child: left),
                    const SizedBox(width: AppSpacing.lg),
                    Expanded(flex: 4, child: right),
                  ],
                );
              }
              return Column(children: [left, const SizedBox(height: AppSpacing.lg), right]);
            },
          ),
        ],
      ),
    );
  }

  Widget _infoCard(BuildContext context, Aspirasi a) {
    return SectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(a.keterangan, style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800, height: 1.3)),
          const SizedBox(height: AppSpacing.xl),
          InfoRow(label: context.tr('det.student'), value: a.namaSiswa ?? a.nis),
          InfoRow(label: context.tr('det.category'), value: a.namaKategori ?? '-'),
          InfoRow(label: context.tr('det.location'), value: a.lokasi),
          InfoRow(label: context.tr('det.priority'), value: a.prioritas),
          InfoRow(label: context.tr('util.date'), value: _date(a.createdAt)),
          if (a.solusiDiharapkan != null) InfoRow(label: context.tr('common.expectedSolution'), value: a.solusiDiharapkan!),
        ],
      ),
    );
  }

  Widget _buktiCard(BuildContext context) {
    return SectionCard(
      title: context.tr('common.evidence'),
      child: EvidenceGallery(urls: _bukti.map((b) => b.url).toList()),
    );
  }

  Widget _feedbackCard(BuildContext context) {
    return SectionCard(
      title: context.tr('adet.historyFeedback'),
      child: _fbs.isEmpty
          ? EmptyState(title: context.tr('adet.noFeedback'), icon: Icons.chat_bubble_outline)
          : Column(
              children: _fbs.map((f) => Container(
                width: double.infinity,
                margin: const EdgeInsets.only(bottom: AppSpacing.md),
                padding: const EdgeInsets.all(AppSpacing.lg),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.05),
                  borderRadius: AppRadius.rMd,
                  border: Border.all(color: AppColors.primary.withValues(alpha: 0.15)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('${context.tr('det.byAdmin')} - ${_date(f.createdAt)}', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.primary)),
                    const SizedBox(height: 6),
                    Text(f.isi, style: const TextStyle(height: 1.5)),
                  ],
                ),
              )).toList(),
            ),
    );
  }

  Widget _statusCard(BuildContext context) {
    return SectionCard(
      title: context.tr('adet.statusProgress'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              AppConstants.statusMenunggu,
              AppConstants.statusDisetujui,
              AppConstants.statusDitolak,
              AppConstants.statusProses,
              AppConstants.statusSelesai,
            ].map((s) {
              final sel = _status == s;
              return ChoiceChip(
                label: Text(s),
                selected: sel,
                selectedColor: AppColors.primary.withValues(alpha: 0.15),
                labelStyle: TextStyle(fontWeight: sel ? FontWeight.w700 : FontWeight.w500, color: sel ? AppColors.primary : null),
                onSelected: (_) => setState(() {
                  _status = s;
                  _progress = AppConstants.progressForStatus(s);
                }),
              );
            }).toList(),
          ),
          const SizedBox(height: AppSpacing.lg),
          Row(
            children: [
              Text(context.tr('util.progress'), style: TextStyle(fontWeight: FontWeight.w600)),
              const Spacer(),
              Text('$_progress%', style: const TextStyle(fontWeight: FontWeight.w800, color: AppColors.primary)),
            ],
          ),
          Slider(
            value: _progress.toDouble(),
            min: 0,
            max: 100,
            divisions: 20,
            label: '$_progress%',
            onChanged: (v) => setState(() => _progress = v.round()),
          ),
          const SizedBox(height: AppSpacing.sm),
          TextField(
            controller: _feedback,
            maxLines: 3,
            decoration: InputDecoration(
              labelText: context.tr('adet.feedbackSol'),
              hintText: context.tr('adet.replyPlaceholder'),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          SizedBox(
            height: 46,
            child: FilledButton.icon(
              onPressed: _saving ? null : _saveStatus,
              icon: _saving
                  ? const SizedBox(height: 18, width: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                  : const Icon(Icons.save_rounded),
              label: Text(context.tr('adet.saveChanges')),
            ),
          ),
        ],
      ),
    );
  }

  Widget _slaCard(BuildContext context) {
    return SectionCard(
      title: context.tr('adet.prioritySla'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          DropdownButtonFormField<String>(
            initialValue: _prioritas,
            decoration: InputDecoration(labelText: context.tr('det.priority')),
            items: const ['rendah', 'normal', 'tinggi'].map((p) => DropdownMenuItem(value: p, child: Text(p))).toList(),
            onChanged: (v) => setState(() => _prioritas = v!),
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              Expanded(
                child: Text(
                  _slaDeadline == null ? context.tr('adet.slaNotSet') : 'SLA: ${_date(_slaDeadline!)}',
                  style: AppText.muted(context),
                ),
              ),
              TextButton.icon(
                onPressed: () async {
                  final d = await showDatePicker(
                    context: context,
                    initialDate: _slaDeadline ?? DateTime.now().add(const Duration(days: 3)),
                    firstDate: DateTime.now(),
                    lastDate: DateTime(2100),
                  );
                  if (d != null) setState(() => _slaDeadline = d);
                },
                icon: const Icon(Icons.event_rounded, size: 18),
                label: Text(context.tr('adet.setDate')),
              ),
            ],
          ),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton(
              onPressed: () async {
                try {
                  await _aspRepo.setPrioritasSla(widget.id, _prioritas, _slaDeadline);
                  await _load();
                  if (!context.mounted) return;
                  Toast.show(context, context.tr('adet.prioritySlaSaved'));
                } catch (e) {
                  if (!context.mounted) return;
                  Toast.show(context, friendlyError(e), error: true);
                }
              },
              child: Text(context.tr('adet.savePriority')),
            ),
          ),
        ],
      ),
    );
  }

  Widget _assignCard(BuildContext context) {
    return SectionCard(
      title: context.tr('adet.assign'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          DropdownButtonFormField<String>(
            initialValue: _selectedTeknisi,
            decoration: InputDecoration(labelText: context.tr('adet.assign')),
             items: _teknisi
                 .map((t) => DropdownMenuItem(value: t['id'] as String, child: Text('${(t['nama'] as String?)?.trim().isNotEmpty == true ? t['nama'] : (t['nis'] ?? 'Admin')} (${t['role']})')))
                .toList(),
            onChanged: (v) => setState(() => _selectedTeknisi = v),
          ),
          const SizedBox(height: AppSpacing.md),
          SizedBox(
            width: double.infinity,
            child: FilledButton.tonalIcon(
              onPressed: _selectedTeknisi == null
                  ? null
                  : () async {
                      try {
                        await _aspRepo.assign(widget.id, _selectedTeknisi!, null);
                        await _load();
                        if (!context.mounted) return;
                        Toast.show(context, context.tr('adet.assigned'));
                      } catch (e) {
                        if (!context.mounted) return;
                        Toast.show(context, friendlyError(e), error: true);
                      }
                    },
              icon: const Icon(Icons.person_add_alt_1_rounded),
              label: Text(context.tr('adet.assign')),
            ),
          ),
        ],
      ),
    );
  }

  Widget _auditCard(BuildContext context) {
    return SectionCard(
      title: context.tr('adet.historyChanges'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ..._audit.map((log) => Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.sm),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 8,
                  height: 8,
                  margin: const EdgeInsets.only(top: 6, right: 10),
                  decoration: const BoxDecoration(color: AppColors.primary, shape: BoxShape.circle),
                ),
                Expanded(
                  child: Text(
                    '${log.action} oleh ${log.actor != null ? context.tr('det.byAdmin') : context.tr('common.system')}  -  ${log.createdAt.toLocal()}',
                    style: AppText.muted(context, base: Theme.of(context).textTheme.bodySmall),
                  ),
                ),
              ],
            ),
          )),
        ],
      ),
    );
  }
}
