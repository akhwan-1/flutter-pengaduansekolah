import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import '../../core/l10n/l10n.dart';
import '../../core/theme.dart';
import '../../core/tokens.dart';
import '../../data/repositories/repositories.dart';
import '../../shared/widgets/components.dart';

class PetugasDashboard extends StatefulWidget {
  const PetugasDashboard({super.key});
  @override
  State<PetugasDashboard> createState() => _PetugasDashboardState();
}

class _PetugasDashboardState extends State<PetugasDashboard> {
  final _repo = AspirasiRepository();
  Map<String, dynamic> _m = {};
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final m = await _repo.getPetugasDashboardMetrics();
      if (mounted) setState(() { _m = m; _loading = false; });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final assigned = (_m['assigned'] as num?)?.toInt() ?? 0;
    final proses = (_m['proses'] as num?)?.toInt() ?? 0;
    final selesai = (_m['selesai'] as num?)?.toInt() ?? 0;
    final overdue = (_m['overdue'] as num?)?.toInt() ?? 0;
    return AppPage(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PageHeader(
            title: 'Dashboard Petugas',
            subtitle: 'Ringkasan tugas yang ditugaskan kepada Anda',
            actions: [
              IconButton.filledTonal(onPressed: _load, icon: const Icon(Icons.refresh_rounded), tooltip: context.tr('common.reload')),
            ],
          ),
          ResponsiveGrid(
            minTileWidth: 200,
            children: [
              StatCard(label: 'Ditugaskan', value: '$assigned', icon: Icons.assignment_outlined, color: AppColors.primary),
              StatCard(label: 'Diproses', value: '$proses', icon: Icons.engineering_outlined, color: AppColors.warning),
              StatCard(label: 'Selesai', value: '$selesai', icon: Icons.check_circle_outline, color: AppColors.success),
              StatCard(label: 'Lewat SLA', value: '$overdue', icon: Icons.warning_amber_rounded, color: overdue > 0 ? AppColors.danger : AppColors.success),
            ],
          ),
          const SizedBox(height: AppSpacing.xl),
          SectionCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Aksi Cepat', style: AppText.sectionTitle(context)),
                const SizedBox(height: AppSpacing.lg),
                Wrap(
                  spacing: AppSpacing.md,
                  runSpacing: AppSpacing.md,
                  children: [
                    FilledButton.icon(onPressed: () => context.go('/petugas/tasks'), icon: const Icon(Icons.list_alt_rounded), label: const Text('Lihat Tugas')),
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
}