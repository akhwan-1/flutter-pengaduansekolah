import 'package:material_ui/material_ui.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../core/l10n/l10n.dart';
import '../../core/constants.dart';
import '../../core/theme.dart';
import '../../core/tokens.dart';
import '../../data/repositories/repositories.dart';
import '../../data/models/models.dart';
import '../../shared/widgets/components.dart';
import '../auth/auth_provider.dart';

class AdminDashboard extends StatefulWidget {
  const AdminDashboard({super.key});
  @override
  State<AdminDashboard> createState() => _AdminDashboardState();
}

class _AdminDashboardState extends State<AdminDashboard> {
  final _repo = AspirasiRepository();
  List<Aspirasi> _items = [];
  Map<String, dynamic> _m = {};
  List<Map<String, dynamic>> _daily = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final data = await _repo.listAll();
      Map<String, dynamic> metrics = {};
      try { metrics = await _repo.getAdminDashboardMetrics(); } catch (_) {}
      List<Map<String, dynamic>> daily = [];
      try { daily = await _repo.getDailyCounts(); } catch (_) {}
      if (mounted) setState(() { _items = data; _m = metrics; _daily = daily; _loading = false; });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final total = (_m['total'] as num?)?.toInt() ?? _items.length;
    final menunggu = (_m['menunggu'] as num?)?.toInt() ?? _items.where((e) => e.status == AppConstants.statusMenunggu).length;
    final proses = (_m['proses'] as num?)?.toInt() ?? _items.where((e) => e.status == AppConstants.statusProses).length;
    final selesai = (_m['selesai'] as num?)?.toInt() ?? _items.where((e) => e.status == AppConstants.statusSelesai).length;
    final overdue = (_m['overdue'] as num?)?.toInt() ?? 0;
    final avgHours = (_m['avg_resolution_hours'] as num?)?.toDouble() ?? 0.0;
    final muted = AppText.muted(context).color ?? AppColors.textMutedLight;

    return AppPage(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PageHeader(
            title: context.tr('dash.title'),
            subtitle: context.tr('dash.subtitle'),
            actions: [
              IconButton.filledTonal(onPressed: _load, icon: const Icon(Icons.refresh_rounded), tooltip: context.tr('common.reload')),
              IconButton.filledTonal(
                onPressed: () async {
                  await auth.signOut();
                  if (context.mounted) context.go('/login');
                },
                icon: const Icon(Icons.logout_rounded),
                tooltip: context.tr('util.logout'),
              ),
            ],
          ),

          // KPI grid
          ResponsiveGrid(
            minTileWidth: 200,
            children: [
              StatCard(label: context.tr('dash.total'), value: '$total', icon: Icons.inbox_outlined, color: AppColors.primary),
              StatCard(label: context.tr('dash.pending'), value: '$menunggu', icon: Icons.schedule_rounded, color: muted, hint: menunggu > 0 ? context.tr('dash.needReview') : null),
              StatCard(label: context.tr('dash.progress'), value: '$proses', icon: Icons.engineering_outlined, color: AppColors.warning),
              StatCard(label: context.tr('dash.resolved'), value: '$selesai', icon: Icons.check_circle_outline, color: AppColors.success),
              StatCard(label: context.tr('common.overdueSla'), value: '$overdue', icon: Icons.warning_amber_rounded, color: overdue > 0 ? AppColors.danger : AppColors.success, hint: overdue > 0 ? context.tr('common.overdue') : context.tr('common.onTrack')),
              StatCard(label: context.tr('dash.avgResponse'), value: '${avgHours.toStringAsFixed(1)} j', icon: Icons.timer_outlined, color: AppColors.accent),
            ],
          ),
          const SizedBox(height: AppSpacing.xl),

          // Trend 7 hari
          _trendCard(context),
          const SizedBox(height: AppSpacing.xl),

          // Chart + recent
          LayoutBuilder(
            builder: (context, c) {
              final twoCol = c.maxWidth >= 900;
              final chart = _chartCard(context, menunggu, proses, selesai, muted);
              final recent = _recentCard(context);
              if (twoCol) {
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(flex: 4, child: chart),
                    const SizedBox(width: AppSpacing.lg),
                    Expanded(flex: 5, child: recent),
                  ],
                );
              }
              return Column(children: [chart, const SizedBox(height: AppSpacing.lg), recent]);
            },
          ),
          const SizedBox(height: AppSpacing.xl),

          // Quick actions
          Text(context.tr('dash.quick'), style: AppText.sectionTitle(context)),
          const SizedBox(height: AppSpacing.lg),
          ResponsiveGrid(
            minTileWidth: 210,
            children: [
              _quickAction(context, Icons.inbox_outlined, context.tr('dash.manage'), '/admin/complaints'),
              _quickAction(context, Icons.people_outline, context.tr('usr.title'), '/admin/users'),
              _quickAction(context, Icons.category_outlined, context.tr('nav.categories'), '/admin/kategori'),
              _quickAction(context, Icons.settings_outlined, context.tr('set.title'), '/admin/settings'),
            ],
          ),
          const SizedBox(height: AppSpacing.xxl),
        ],
      ),
    );
  }

  Widget _chartCard(BuildContext context, int menunggu, int proses, int selesai, Color muted) {
    final total = menunggu + proses + selesai;
    return SectionCard(
      title: context.tr('dash.dist'),
      child: total == 0
          ? EmptyState(title: context.tr('common.noData'), icon: Icons.pie_chart_outline)
          : SizedBox(
              height: 200,
              child: Row(
                children: [
                  Expanded(
                    child: PieChart(
                      PieChartData(
                        sectionsSpace: 3,
                        centerSpaceRadius: 44,
                        sections: [
                          if (menunggu > 0)
                            PieChartSectionData(value: menunggu.toDouble(), color: muted, title: '$menunggu', radius: 52, titleStyle: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 13)),
                          if (proses > 0)
                            PieChartSectionData(value: proses.toDouble(), color: AppColors.warning, title: '$proses', radius: 52, titleStyle: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 13)),
                          if (selesai > 0)
                            PieChartSectionData(value: selesai.toDouble(), color: AppColors.success, title: '$selesai', radius: 52, titleStyle: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 13)),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _legend(muted, context.tr('dash.pending'), menunggu),
                      _legend(AppColors.warning, context.tr('dash.progress'), proses),
                      _legend(AppColors.success, context.tr('dash.resolved'), selesai),
                    ],
                  ),
                ],
              ),
            ),
    );
  }

  Widget _legend(Color color, String label, int value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Container(width: 12, height: 12, decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(3))),
        const SizedBox(width: 8),
        Text('$label  ', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
        Text('$value', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800)),
      ]),
    );
  }

  Widget _trendCard(BuildContext context) {
    if (_daily.isEmpty) {
      return SectionCard(
        title: context.tr('dash.trend'),
        child: EmptyState(title: context.tr('common.noData'), icon: Icons.bar_chart_rounded),
      );
    }
    final maxY = _daily.map((e) => (e['count'] as num?)?.toDouble() ?? 0).fold<double>(0, (a, b) => a > b ? a : b);
    return SectionCard(
      title: context.tr('dash.trend'),
      child: SizedBox(
        height: 180,
        child: BarChart(
          BarChartData(
            maxY: (maxY + 1).clamp(1, double.infinity),
            gridData: const FlGridData(show: false),
            borderData: FlBorderData(show: false),
            titlesData: FlTitlesData(
              topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
              rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
              leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
              bottomTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  getTitlesWidget: (v, _) {
                    final i = v.toInt();
                    if (i < 0 || i >= _daily.length) return const SizedBox.shrink();
                    final day = _daily[i]['day'].toString();
                    return Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Text(day.length >= 10 ? day.substring(5) : day, style: const TextStyle(fontSize: 10)),
                    );
                  },
                ),
              ),
            ),
            barGroups: List.generate(_daily.length, (i) {
              final c = (_daily[i]['count'] as num?)?.toDouble() ?? 0;
              return BarChartGroupData(x: i, barRods: [
                BarChartRodData(toY: c, color: AppColors.primary, width: 18, borderRadius: const BorderRadius.vertical(top: Radius.circular(4))),
              ]);
            }),
          ),
        ),
      ),
    );
  }

  Widget _recentCard(BuildContext context) {
    final recent = _items.take(5).toList();
    return SectionCard(
      title: context.tr('dash.recent'),
      trailing: TextButton(onPressed: () => context.go('/admin/complaints'), child: Text(context.tr('common.viewAll'))),
      child: _loading
          ? const LoadingSkeleton(lines: 4, height: 44)
          : recent.isEmpty
              ? EmptyState(title: context.tr('dash.noComplaints'), icon: Icons.inbox_outlined)
              : Column(
                  children: recent.map((a) => InkWell(
                    onTap: () => context.push('/admin/complaints/${a.id}').then((_) => _load()),
                    borderRadius: AppRadius.rMd,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
                      child: Row(
                        children: [
                          Container(
                            width: 38,
                            height: 38,
                            decoration: BoxDecoration(color: AppColors.primary.withValues(alpha: 0.08), borderRadius: AppRadius.rMd),
                            child: const Icon(Icons.report_gmailerrorred_outlined, size: 19, color: AppColors.primary),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('#${a.id} • ${a.keterangan}', maxLines: 1, overflow: TextOverflow.ellipsis,
                                    style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600)),
                                const SizedBox(height: 2),
                                Text('${a.namaSiswa ?? (a.nis.isEmpty ? '-' : a.nis)} • ${a.namaKategori ?? '-'}',
                                    maxLines: 1, overflow: TextOverflow.ellipsis,
                                    style: AppText.muted(context, base: Theme.of(context).textTheme.bodySmall)),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          StatusBadge(status: a.status),
                        ],
                      ),
                    ),
                  )).toList(),
                ),
    );
  }

  Widget _quickAction(BuildContext context, IconData icon, String label, String route) {
    return HoverCard(
      onTap: () => context.go(route),
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(gradient: AppGradients.brand, borderRadius: AppRadius.rMd),
            child: Icon(icon, color: Colors.white, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(child: Text(label, style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700))),
          Icon(Icons.chevron_right_rounded, size: 18, color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.3)),
        ],
      ),
    );
  }
}
