import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../core/l10n/l10n.dart';
import '../../core/constants.dart';
import '../../core/theme.dart';
import '../../core/tokens.dart';
import '../../data/models/models.dart';
import '../../data/repositories/repositories.dart';
import '../../shared/widgets/components.dart';
import '../auth/auth_provider.dart';

class StudentHomePage extends StatefulWidget {
  const StudentHomePage({super.key});
  @override
  State<StudentHomePage> createState() => _StudentHomePageState();
}

class _StudentHomePageState extends State<StudentHomePage> {
  final _repo = SiswaRepository();
  List<Aspirasi> _items = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final nis = context.read<AuthProvider>().profile?['nis'] as String?;
    if (nis == null || nis.isEmpty) {
      if (mounted) setState(() => _loading = false);
      return;
    }
    try {
      final data = await _repo.getAspirasiByNis(nis);
      if (mounted) setState(() { _items = data; _loading = false; });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final profile = auth.profile ?? {};
    final nama = (profile['nama'] as String?) ?? (profile['nis'] as String?) ?? 'Siswa';
    final kelas = profile['kelas'] as String?;
    final isDesktop = MediaQuery.of(context).size.width >= AppBreakpoint.tablet;

    final total = _items.length;
    final menunggu = _items.where((e) => e.status == AppConstants.statusMenunggu).length;
    final proses = _items.where((e) => e.status == AppConstants.statusProses || e.status == AppConstants.statusDisetujui).length;
    final selesai = _items.where((e) => e.status == AppConstants.statusSelesai).length;

    return AppPage(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          PageHeader(
            title: '${context.tr('home.hello')}, $nama',
            subtitle: kelas != null ? '${context.tr('reg.kelas')} $kelas - ${context.tr('home.subtitle')}' : context.tr('home.subtitle'),
          ),

          // Hero CTA
          Container(
            width: double.infinity,
            padding: EdgeInsets.all(isDesktop ? 32 : 24),
            decoration: BoxDecoration(
              gradient: AppGradients.brandDeep,
              borderRadius: AppRadius.rXl,
              boxShadow: AppShadow.raised,
            ),
            child: isDesktop
                ? Row(children: [
                    Expanded(child: _heroCopy(context)),
                    const SizedBox(width: 24),
                    FilledButton.icon(
                      style: FilledButton.styleFrom(backgroundColor: Colors.white, foregroundColor: AppColors.primary, padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16)),
                      onPressed: () => context.go('/app/complaints/new'),
                      icon: const Icon(Icons.add_circle_outline),
                      label: Text(context.tr('home.newComplaint')),
                    ),
                  ])
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _heroCopy(context),
                      const SizedBox(height: 20),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton.icon(
                          style: FilledButton.styleFrom(backgroundColor: Colors.white, foregroundColor: AppColors.primary, padding: const EdgeInsets.symmetric(vertical: 16)),
                          onPressed: () => context.go('/app/complaints/new'),
                          icon: const Icon(Icons.add_circle_outline),
                          label: Text(context.tr('home.newComplaint')),
                        ),
                      ),
                    ],
                  ),
          ),
          const SizedBox(height: AppSpacing.xl),

          // Stats
          ResponsiveGrid(
            minTileWidth: 190,
            children: [
              StatCard(label: context.tr('home.total'), value: '$total', icon: Icons.assignment_outlined, color: AppColors.primary),
              StatCard(
                label: context.tr('dash.pending'),
                value: '$menunggu',
                icon: Icons.schedule_rounded,
                color: AppText.muted(context).color ?? AppColors.textMutedLight,
              ),
              StatCard(label: context.tr('dash.progress'), value: '$proses', icon: Icons.engineering_outlined, color: AppColors.warning),
              StatCard(label: context.tr('dash.resolved'), value: '$selesai', icon: Icons.check_circle_outline, color: AppColors.success),
            ],
          ),
          const SizedBox(height: AppSpacing.xl),

          // Quick actions
          Text(context.tr('home.quickMenu'), style: AppText.sectionTitle(context)),
          const SizedBox(height: AppSpacing.lg),
          Wrap(
            spacing: AppSpacing.lg,
            runSpacing: AppSpacing.lg,
            children: [
              SizedBox(
                width: 260,
                child: HoverCard(
                  onTap: () => context.go('/app/complaints'),
                  child: _actionContent(context, Icons.assignment_outlined, context.tr('nav.mine'), context.tr('home.viewStatus')),
                ),
              ),
              SizedBox(
                width: 260,
                child: HoverCard(
                  onTap: () => context.go('/app/profile'),
                  child: _actionContent(context, Icons.person_outline, context.tr('nav.profile'), context.tr('home.manageAccount')),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xl),

          // Recent
          Row(
            children: [
              Expanded(child: Text(context.tr('dash.recent'), style: AppText.sectionTitle(context))),
              TextButton(onPressed: () => context.go('/app/complaints'), child: Text(context.tr('common.viewAll'))),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          if (_loading)
            const SectionCard(child: LoadingSkeleton(lines: 4))
          else if (_items.isEmpty)
            SectionCard(
              child: EmptyState(
                title: context.tr('home.empty'),
                subtitle: context.tr('home.emptySub'),
                icon: Icons.inbox_outlined,
              ),
            )
          else
            SectionCard(
              padding: const EdgeInsets.all(AppSpacing.sm),
              child: Column(
                children: [
                  for (final a in _items.take(3)) _complaintTile(context, a),
                ],
              ),
            ),
          const SizedBox(height: AppSpacing.xxl),
        ],
      ),
    );
  }

  Widget _heroCopy(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(context.tr('home.broken'), style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w800)),
        const SizedBox(height: 8),
        Text(
          context.tr('home.tagline'),
          style: TextStyle(color: Colors.white.withValues(alpha: 0.85), height: 1.5),
        ),
      ],
    );
  }

  Widget _actionContent(BuildContext context, IconData icon, String title, String subtitle) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(gradient: AppGradients.brand, borderRadius: AppRadius.rMd),
          child: Icon(icon, color: Colors.white),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
              const SizedBox(height: 2),
              Text(subtitle, style: AppText.muted(context, base: Theme.of(context).textTheme.bodySmall)),
            ],
          ),
        ),
        Icon(Icons.chevron_right_rounded, color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.3)),
      ],
    );
  }

  Widget _complaintTile(BuildContext context, Aspirasi a) {
    return InkWell(
      onTap: () => context.push('/app/complaints/${a.id}'),
      borderRadius: AppRadius.rMd,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(color: AppColors.primary.withValues(alpha: 0.10), borderRadius: AppRadius.rMd),
              child: const Icon(Icons.report_gmailerrorred_outlined, color: AppColors.primary, size: 20),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(a.keterangan, maxLines: 1, overflow: TextOverflow.ellipsis, style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600)),
                  const SizedBox(height: 3),
                  Text('${a.namaKategori ?? '-'} • ${a.lokasi}', maxLines: 1, overflow: TextOverflow.ellipsis, style: AppText.muted(context, base: Theme.of(context).textTheme.bodySmall)),
                ],
              ),
            ),
            const SizedBox(width: 8),
            StatusBadge(status: a.status),
            const SizedBox(width: 4),
            Icon(Icons.chevron_right_rounded, color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.3)),
          ],
        ),
      ),
    );
  }
}
