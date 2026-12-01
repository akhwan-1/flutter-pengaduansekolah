import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import '../../core/l10n/l10n.dart';
import '../../core/constants.dart';
import '../../core/theme.dart';
import '../../core/tokens.dart';
import '../../data/repositories/repositories.dart';
import '../../data/models/models.dart';
import '../../shared/widgets/components.dart';

class PetugasTasksPage extends StatefulWidget {
  const PetugasTasksPage({super.key});
  @override
  State<PetugasTasksPage> createState() => _PetugasTasksPageState();
}

class _PetugasTasksPageState extends State<PetugasTasksPage> {
  final _repo = AspirasiRepository();
  List<Aspirasi> _items = [];
  bool _loading = true;
  String _statusFilter = 'Semua';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final data = await _repo.listAssigned();
      if (mounted) setState(() { _items = data; _loading = false; });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  List<Aspirasi> get _filtered {
    if (_statusFilter == 'Semua') return _items;
    return _items.where((a) => a.status == _statusFilter).toList();
  }

  @override
  Widget build(BuildContext context) {
    return AppPage(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PageHeader(
            title: 'Tugas Saya',
            subtitle: 'Aduan yang ditugaskan kepada Anda',
            actions: [
              IconButton.filledTonal(onPressed: _load, icon: const Icon(Icons.refresh_rounded), tooltip: context.tr('common.reload')),
            ],
          ),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: ['Semua', AppConstants.statusMenunggu, AppConstants.statusDisetujui, AppConstants.statusProses, AppConstants.statusSelesai].map((f) {
              final sel = _statusFilter == f;
              final count = f == 'Semua' ? _items.length : _items.where((a) => a.status == f).length;
              return ChoiceChip(
                label: Text('$f ($count)'),
                selected: sel,
                selectedColor: AppColors.primary.withValues(alpha: 0.15),
                onSelected: (_) => setState(() => _statusFilter = f),
              );
            }).toList(),
          ),
          const SizedBox(height: AppSpacing.lg),
          if (_loading)
            const SectionCard(child: LoadingSkeleton(lines: 8, height: 40))
          else if (_filtered.isEmpty)
            SectionCard(child: EmptyState(title: 'Belum ada tugas', icon: Icons.assignment_outlined))
          else
            Column(
              children: _filtered.map((a) => Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.md),
                child: HoverCard(
                  onTap: () => context.push('/petugas/tasks/${a.id}').then((_) => _load()),
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(children: [
                         Text(a.trackingCode ?? '#${a.id}', style: const TextStyle(fontWeight: FontWeight.w800, color: AppColors.primary)),
                         if (a.isHelper) ...[
                           const SizedBox(width: 8),
                           Container(
                             padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                             decoration: BoxDecoration(color: AppColors.warning.withValues(alpha: 0.15), borderRadius: AppRadius.rPill),
                             child: Text(a.bantuanStatus == 'menunggu' ? 'Diminta bantuan' : 'Membantu', style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: AppColors.warning)),
                           ),
                         ],
                         const Spacer(),
                        StatusBadge(status: a.status),
                      ]),
                      const SizedBox(height: 8),
                      Text(a.keterangan, maxLines: 2, overflow: TextOverflow.ellipsis, style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600)),
                      const SizedBox(height: 4),
                       Text('${a.namaSiswa ?? (a.nis.isEmpty ? '-' : a.nis)} • ${a.namaKategori ?? '-'} • ${a.lokasi}', maxLines: 1, overflow: TextOverflow.ellipsis, style: AppText.muted(context, base: Theme.of(context).textTheme.bodySmall)),
                      const SizedBox(height: 12),
                      Row(children: [
                        Expanded(child: ClipRRect(borderRadius: AppRadius.rPill, child: LinearProgressIndicator(value: a.progress / 100, minHeight: 6))),
                        const SizedBox(width: 8),
                        Text('${a.progress}%', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                      ]),
                    ],
                  ),
                ),
              )).toList(),
            ),
          const SizedBox(height: AppSpacing.xxl),
        ],
      ),
    );
  }
}