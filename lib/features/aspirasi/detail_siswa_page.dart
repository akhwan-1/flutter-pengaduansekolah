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
  final _feedbackRepo = FeedbackRepository();
  final _replyCtrl = TextEditingController();
  Aspirasi? _a;
  List<UmpanBalik> _fbs = [];
  List<AspirasiBukti> _bukti = [];
  bool _loading = true;
  bool _sending = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _replyCtrl.dispose();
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
      List<UmpanBalik> fbs = const <UmpanBalik>[];
      List<AspirasiBukti> bukti = const <AspirasiBukti>[];
      try { fbs = await _siswaRepo.getFeedback(widget.id, nis); } catch (_) {}
      try { bukti = await _buktiRepo.getByAspirasi(widget.id, nis); } catch (_) {}
      if (mounted) setState(() { _a = a; _fbs = fbs; _bukti = bukti; _loading = false; _error = null; });
    } catch (e) {
      if (mounted) setState(() { _loading = false; _error = e.toString(); });
    }
  }

  Future<void> _sendReply() async {
    final text = _replyCtrl.text.trim();
    if (text.isEmpty) return;
    String nis = context.read<AuthProvider>().profile?['nis'] as String? ?? '';
    try { nis = GoRouterState.of(context).uri.queryParameters['nis'] ?? nis; } catch (_) {}
    setState(() => _sending = true);
    try {
      await _feedbackRepo.reply(widget.id, text, pengirim: 'siswa');
      _replyCtrl.clear();
      final fbs = await _siswaRepo.getFeedback(widget.id, nis);
      if (mounted) setState(() => _fbs = fbs);
    } catch (e) {
      if (mounted) Toast.show(context, e.toString(), error: true);
    } finally {
      if (mounted) setState(() => _sending = false);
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
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (_fbs.isEmpty)
                  EmptyState(title: context.tr('adet.noFeedback'), subtitle: context.tr('det.adminWillReply'), icon: Icons.chat_bubble_outline)
                else
                  ..._fbs.map((f) {
                    final isAdmin = f.pengirim == 'admin';
                    return Align(
                      alignment: isAdmin ? Alignment.centerLeft : Alignment.centerRight,
                      child: Container(
                        constraints: const BoxConstraints(maxWidth: 420),
                        margin: const EdgeInsets.only(bottom: AppSpacing.md),
                        padding: const EdgeInsets.all(AppSpacing.md),
                        decoration: BoxDecoration(
                          color: isAdmin ? AppColors.primary.withValues(alpha: 0.08) : AppColors.scaffoldLight,
                          borderRadius: AppRadius.rMd,
                          border: Border.all(color: isAdmin ? AppColors.primary.withValues(alpha: 0.2) : (Theme.of(context).dividerTheme.color ?? AppColors.borderLight)),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('${isAdmin ? context.tr('det.byAdmin') : context.tr('det.byYou')} • ${_date(f.createdAt)}',
                                style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: isAdmin ? AppColors.primary : (Theme.of(context).textTheme.bodySmall?.color ?? AppColors.textMutedLight))),
                            const SizedBox(height: 4),
                            Text(f.isi, style: const TextStyle(height: 1.5)),
                          ],
                        ),
                      ),
                    );
                  }),
                const SizedBox(height: AppSpacing.sm),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _replyCtrl,
                        minLines: 1,
                        maxLines: 3,
                        decoration: InputDecoration(hintText: context.tr('det.replyPlaceholder')),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    FilledButton(
                      onPressed: _sending ? null : _sendReply,
                      child: _sending
                          ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                          : const Icon(Icons.send_rounded, size: 18),
                    ),
                  ],
                ),
              ],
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
