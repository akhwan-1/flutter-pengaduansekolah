import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import '../../data/repositories/repositories.dart';
import '../../data/models/models.dart';
import '../auth/auth_provider.dart';
import '../../core/l10n/l10n.dart';
import '../../core/theme.dart';
import '../../core/tokens.dart';
import '../../shared/widgets/components.dart';
import '../../shared/widgets/thread_section.dart';

class DetailSiswaPage extends StatefulWidget {
  final int id;
  const DetailSiswaPage({super.key, required this.id});
  @override
  State<DetailSiswaPage> createState() => _DetailSiswaPageState();
}

class _DetailSiswaPageState extends State<DetailSiswaPage> {
  final _aspRepo = AspirasiRepository();
  final _siswaRepo = SiswaRepository();
  final _buktiRepo = BuktiRepository();
  Aspirasi? _a;
  List<AspirasiBukti> _bukti = [];
  bool _loading = true;
  String? _error;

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
    String nis = context.read<AuthProvider>().profile?['nis'] as String? ?? '';
    try { nis = GoRouterState.of(context).uri.queryParameters['nis'] ?? nis; } catch (_) {}
    if (nis.isEmpty) {
      try { nis = GoRouterState.of(context).uri.queryParameters['nis'] ?? ''; } catch (_) {}
    }
    try {
      Aspirasi? a = await _aspRepo.getById(widget.id);
      if (a == null && nis.isNotEmpty) {
        final list = await _siswaRepo.getAspirasiByNis(nis);
        try { a = list.firstWhere((e) => e.id == widget.id); } catch (_) { a = null; }
      }
          List<AspirasiBukti> bukti = const <AspirasiBukti>[];
      try { bukti = await _buktiRepo.getByAspirasi(widget.id, nis); } catch (_) {}
      if (mounted) setState(() { _a = a; _bukti = bukti; _loading = false; _error = null; });
    } catch (e) {
      if (mounted) setState(() { _loading = false; _error = e.toString(); });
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
            PageHeader(title: context.tr('det.title')),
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
            PageHeader(title: context.tr('det.title')),
            SectionCard(
              child: EmptyState(
                title: context.tr('common.notFound'),
                subtitle: _error ?? '${context.tr('det.deleted')} (ID ${widget.id})',
                icon: Icons.search_off,
                action: OutlinedButton(onPressed: _load, child: Text(context.tr('common.reload'))),
              ),
            ),
          ],
        ),
      );
    }

    return AppPage(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PageHeader(
            title: '${context.tr('det.title')} #${a.trackingCode ?? a.id}',
            subtitle: '${a.namaKategori ?? '-'} • ${a.lokasi}',
          ),

          SectionCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(a.keterangan,
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800, height: 1.3)),
                const SizedBox(height: AppSpacing.lg),
                Wrap(spacing: AppSpacing.xl, runSpacing: AppSpacing.sm, children: [
                  _meta(context, Icons.category_outlined, context.tr('det.category'), a.namaKategori ?? '-'),
                  _meta(context, Icons.place_outlined, context.tr('det.location'), a.lokasi),
                  _meta(context, Icons.calendar_today_outlined, context.tr('util.date'), _date(a.createdAt)),
                  if (a.trackingCode != null) _meta(context, Icons.qr_code_rounded, context.tr('common.trackingCode'), a.trackingCode!),
                  if (a.slaDeadline != null) _meta(context, Icons.flag_outlined, context.tr('common.slaDue'), _date(a.slaDeadline!)),
                  if (a.solusiDiharapkan != null) _meta(context, Icons.lightbulb_outline, context.tr('common.expectedSolution'), a.solusiDiharapkan!),
                ]),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),

          LayoutBuilder(
            builder: (context, c) {
              final twoCol = c.maxWidth >= 800;
              final progressCard = SectionCard(
                title: context.tr('util.progress'),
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
               final timelineCard = SectionCard(title: context.tr('det.status'), child: StatusTimeline(status: a.status));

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

          if (_bukti.isNotEmpty) ...[
            SectionCard(
              title: context.tr('common.evidence'),
              trailing: Text('${_bukti.length} foto', style: AppText.muted(context, base: Theme.of(context).textTheme.bodySmall)),
              child: EvidenceGallery(urls: _bukti.map((b) => b.url).toList()),
            ),
            const SizedBox(height: AppSpacing.lg),
          ],

          SectionCard(
            title: context.tr('det.thread'),
            child: ThreadSection(
              aspirasiId: widget.id,
              nis: (context.read<AuthProvider>().profile?['nis'] as String? ?? '').isNotEmpty
                  ? (context.read<AuthProvider>().profile?['nis'] as String)
                  : (GoRouterState.of(context).uri.queryParameters['nis'] ?? ''),
              ownPengirim: 'siswa',
              replyPengirim: 'siswa',
            ),
          ),
          const SizedBox(height: AppSpacing.xxl),
        ],
      ),
    );
  }

  Widget _meta(BuildContext context, IconData icon, String label, String value) {
    return Row(mainAxisSize: MainAxisSize.min, children: [
      Icon(icon, size: 15, color: AppText.muted(context).color),
      const SizedBox(width: 6),
      Text('$label: ', style: AppText.muted(context, base: Theme.of(context).textTheme.bodySmall)),
      Flexible(
        child: Text(value, maxLines: 2, overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w600)),
      ),
    ]);
  }
}
