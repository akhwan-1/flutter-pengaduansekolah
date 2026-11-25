import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../data/repositories/repositories.dart';
import '../../data/models/models.dart';
import '../auth/auth_provider.dart';
import '../../core/theme.dart';
import '../../core/tokens.dart';
import '../../shared/widgets/components.dart';

class DetailSiswaPage extends StatefulWidget {
  final int id;
  const DetailSiswaPage({super.key, required this.id});
  @override
  State<DetailSiswaPage> createState() => _DetailSiswaPageState();
}

class _DetailSiswaPageState extends State<DetailSiswaPage> {
  final _repo = SiswaRepository();
  final _buktiRepo = BuktiRepository();
  Aspirasi? _a;
  List<UmpanBalik> _fbs = [];
  List<AspirasiBukti> _bukti = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final nis = context.read<AuthProvider>().profile?['nis'] as String? ?? '';
    final results = await Future.wait([
      _repo.getAspirasiByNis(nis),
      _repo.getFeedback(widget.id, nis),
      _buktiRepo.getByAspirasi(widget.id, nis),
    ]);
    final list = results[0] as List<Aspirasi>;
    Aspirasi? a;
    try { a = list.firstWhere((e) => e.id == widget.id); } catch (_) { a = null; }
    if (mounted) setState(() { _a = a; _fbs = results[1] as List<UmpanBalik>; _bukti = results[2] as List<AspirasiBukti>; _loading = false; });
  }

  String _date(DateTime d) => '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    final a = _a;
    if (a == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Detail Aduan')),
        body: const EmptyState(title: 'Data tidak ditemukan', subtitle: 'Aduan ini mungkin sudah dihapus', icon: Icons.search_off),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text('Aduan #${a.id}'),
        leading: IconButton(icon: const Icon(Icons.arrow_back_rounded), tooltip: 'Kembali', onPressed: () => context.pop()),
      ),
      body: AppPage(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Header card
            Container(
              decoration: BoxDecoration(
                color: Theme.of(context).cardTheme.color,
                borderRadius: AppRadius.rXl,
                border: Border.all(color: Theme.of(context).dividerTheme.color ?? AppColors.borderLight),
                boxShadow: AppShadow.card,
              ),
              padding: const EdgeInsets.all(AppSpacing.xl),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(a.keterangan,
                            style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800, height: 1.3)),
                      ),
                      const SizedBox(width: 12),
                      StatusBadge(status: a.status),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Wrap(spacing: AppSpacing.xl, runSpacing: AppSpacing.sm, children: [
                    _meta(context, Icons.category_outlined, 'Kategori', a.namaKategori ?? '-'),
                    _meta(context, Icons.place_outlined, 'Lokasi', a.lokasi),
                    _meta(context, Icons.calendar_today_outlined, 'Dibuat', _date(a.createdAt)),
                    if (a.solusiDiharapkan != null) _meta(context, Icons.lightbulb_outline, 'Solusi diharapkan', a.solusiDiharapkan!),
                  ]),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.lg),

            // Progress + timeline
            LayoutBuilder(
              builder: (context, c) {
                final twoCol = c.maxWidth >= 800;
                final progressCard = SectionCard(
                  title: 'Progres',
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: ClipRRect(
                              borderRadius: AppRadius.rPill,
                              child: LinearProgressIndicator(
                                value: a.progress / 100,
                                minHeight: 10,
                                backgroundColor: Theme.of(context).colorScheme.surfaceContainerHighest,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Text('${a.progress}%', style: const TextStyle(fontWeight: FontWeight.w800, color: AppColors.primary)),
                        ],
                      ),
                    ],
                  ),
                );
                final timelineCard = SectionCard(title: 'Status Aduan', child: StatusTimeline(status: a.status));

                if (twoCol) {
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: progressCard),
                      const SizedBox(width: AppSpacing.lg),
                      Expanded(child: timelineCard),
                    ],
                  );
                }
                return Column(children: [progressCard, const SizedBox(height: AppSpacing.lg), timelineCard]);
              },
            ),
            const SizedBox(height: AppSpacing.lg),

            // Evidence
            if (_bukti.isNotEmpty) ...[
              SectionCard(
                title: 'Bukti Foto',
                trailing: Text('${_bukti.length} foto', style: AppText.muted(context, base: Theme.of(context).textTheme.bodySmall)),
                child: EvidenceGallery(urls: _bukti.map((b) => b.url).toList()),
              ),
              const SizedBox(height: AppSpacing.lg),
            ],

            // Feedback
            SectionCard(
              title: 'Umpan Balik Admin',
              child: _fbs.isEmpty
                  ? const EmptyState(title: 'Belum ada feedback', subtitle: 'Admin akan memberikan tanggapan', icon: Icons.chat_bubble_outline)
                  : Column(
                      children: _fbs.map((f) => Container(
                        width: double.infinity,
                        margin: const EdgeInsets.only(bottom: AppSpacing.md),
                        padding: const EdgeInsets.all(AppSpacing.lg),
                        decoration: BoxDecoration(
                          color: AppColors.primary.withOpacity(0.05),
                          borderRadius: AppRadius.rMd,
                          border: Border.all(color: AppColors.primary.withOpacity(0.15)),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(children: [
                              const Icon(Icons.admin_panel_settings_rounded, size: 16, color: AppColors.primary),
                              const SizedBox(width: 6),
                              Text('Admin • ${_date(f.createdAt)}', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.primary)),
                            ]),
                            const SizedBox(height: 8),
                            Text(f.isi, style: const TextStyle(height: 1.5)),
                          ],
                        ),
                      )).toList(),
                    ),
            ),
            const SizedBox(height: AppSpacing.xxl),
          ],
        ),
      ),
    );
  }

  Widget _meta(BuildContext context, IconData icon, String label, String value) {
    return Row(mainAxisSize: MainAxisSize.min, children: [
      Icon(icon, size: 15, color: AppColors.textMutedLight),
      const SizedBox(width: 6),
      Text('$label: ', style: AppText.muted(context, base: Theme.of(context).textTheme.bodySmall)),
      Flexible(
        child: Text(value, maxLines: 2, overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w600)),
      ),
    ]);
  }
}
