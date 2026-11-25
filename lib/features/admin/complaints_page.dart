import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import '../../core/constants.dart';
import '../../core/theme.dart';
import '../../core/tokens.dart';
import '../../data/repositories/repositories.dart';
import '../../data/models/models.dart';
import '../../shared/widgets/components.dart';

class ComplaintsPage extends StatefulWidget {
  const ComplaintsPage({super.key});
  @override
  State<ComplaintsPage> createState() => _ComplaintsPageState();
}

class _ComplaintsPageState extends State<ComplaintsPage> {
  final _repo = AspirasiRepository();
  final _katRepo = KategoriRepository();
  List<Aspirasi> _items = [];
  List<Kategori> _kats = [];
  bool _loading = true;
  String? _filterNis;
  int? _filterKat;
  String _statusFilter = 'Semua';
  final _nisCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _katRepo.list().then((v) { if (mounted) setState(() => _kats = v); });
    _load();
  }

  @override
  void dispose() {
    _nisCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final data = await _repo.listAll(nis: _filterNis, idKategori: _filterKat);
      if (mounted) setState(() { _items = data; _loading = false; });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  List<Aspirasi> get _filtered {
    if (_statusFilter == 'Semua') return _items;
    return _items.where((a) => a.status == _statusFilter).toList();
  }

  void _openDetail(int id) {
    context.push('/admin/complaints/$id').then((_) => _load());
  }

  @override
  Widget build(BuildContext context) {
    final isDesktop = MediaQuery.of(context).size.width >= AppBreakpoint.tablet;

    return AppPage(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PageHeader(
            title: 'Kelola Aduan',
            subtitle: 'Filter, prioritaskan, dan tindak lanjuti aduan masuk',
            actions: [
              IconButton.filledTonal(
                onPressed: _load,
                icon: const Icon(Icons.refresh_rounded),
                tooltip: 'Muat ulang',
              ),
            ],
          ),

          // Filter bar
          Container(
            decoration: BoxDecoration(
              color: Theme.of(context).cardTheme.color,
              borderRadius: AppRadius.rLg,
              border: Border.all(color: Theme.of(context).dividerTheme.color ?? AppColors.borderLight),
              boxShadow: AppShadow.card,
            ),
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Wrap(
              spacing: AppSpacing.md,
              runSpacing: AppSpacing.md,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                SizedBox(
                  width: 180,
                  child: TextField(
                    controller: _nisCtrl,
                    onSubmitted: (_) => setState(() => _filterNis = _nisCtrl.text.trim()),
                    decoration: const InputDecoration(labelText: 'NIS', prefixIcon: Icon(Icons.badge_outlined, size: 20)),
                  ),
                ),
                SizedBox(
                  height: 46,
                  child: DropdownButtonFormField<int?>(
                    value: _filterKat,
                    decoration: const InputDecoration(labelText: 'Kategori', isDense: true),
                    items: [
                      const DropdownMenuItem<int?>(value: null, child: Text('Semua')),
                      ..._kats.map((k) => DropdownMenuItem<int?>(value: k.id, child: Text(k.ket))),
                    ],
                    onChanged: (v) => setState(() => _filterKat = v),
                  ),
                ),
                SizedBox(
                  height: 46,
                  child: FilledButton.icon(
                    onPressed: _load,
                    icon: const Icon(Icons.filter_list_rounded, size: 20),
                    label: const Text('Filter'),
                  ),
                ),
                if (_filterNis != null || _filterKat != null)
                  TextButton(
                    onPressed: () {
                      _nisCtrl.clear();
                      setState(() { _filterNis = null; _filterKat = null; });
                      _load();
                    },
                    child: const Text('Reset'),
                  ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),

          // Status tabs
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: ['Semua', AppConstants.statusMenunggu, AppConstants.statusProses, AppConstants.statusSelesai, AppConstants.statusDitolak].map((f) {
              final sel = _statusFilter == f;
              final count = f == 'Semua' ? _items.length : _items.where((a) => a.status == f).length;
              return ChoiceChip(
                label: Text('$f ($count)'),
                selected: sel,
                selectedColor: AppColors.primary.withOpacity(0.15),
                labelStyle: TextStyle(fontWeight: sel ? FontWeight.w700 : FontWeight.w500, color: sel ? AppColors.primary : null),
                onSelected: (_) => setState(() => _statusFilter = f),
              );
            }).toList(),
          ),
          const SizedBox(height: AppSpacing.lg),

          if (_loading)
            const SectionCard(child: LoadingSkeleton(lines: 8, height: 40))
          else if (_filtered.isEmpty)
            const SectionCard(child: EmptyState(title: 'Tidak ada aduan', subtitle: 'Coba ubah filter', icon: Icons.search_off))
          else if (isDesktop)
            _table(context)
          else
            _cards(context),
          const SizedBox(height: AppSpacing.xxl),
        ],
      ),
    );
  }

  Widget _table(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).cardTheme.color,
        borderRadius: AppRadius.rLg,
        border: Border.all(color: Theme.of(context).dividerTheme.color ?? AppColors.borderLight),
        boxShadow: AppShadow.card,
      ),
      clipBehavior: Clip.antiAlias,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: DataTable(
          columnSpacing: 28,
          headingRowHeight: 52,
          dataRowMinHeight: 56,
          dataRowMaxHeight: 56,
          columns: const [
            DataColumn(label: Text('ID', style: TextStyle(fontWeight: FontWeight.w700))),
            DataColumn(label: Text('Siswa', style: TextStyle(fontWeight: FontWeight.w700))),
            DataColumn(label: Text('Kategori', style: TextStyle(fontWeight: FontWeight.w700))),
            DataColumn(label: Text('Lokasi', style: TextStyle(fontWeight: FontWeight.w700))),
            DataColumn(label: Text('Status', style: TextStyle(fontWeight: FontWeight.w700))),
            DataColumn(label: Text('Progres', style: TextStyle(fontWeight: FontWeight.w700))),
            DataColumn(label: Text('Aksi', style: TextStyle(fontWeight: FontWeight.w700))),
          ],
          rows: _filtered.map((a) {
            return DataRow(
              cells: [
                DataCell(Text('#${a.id}', style: const TextStyle(fontWeight: FontWeight.w600))),
                DataCell(Text(a.namaSiswa ?? a.nis)),
                DataCell(Text(a.namaKategori ?? '-')),
                DataCell(SizedBox(width: 140, child: Text(a.lokasi, maxLines: 1, overflow: TextOverflow.ellipsis))),
                DataCell(StatusBadge(status: a.status)),
                DataCell(SizedBox(width: 110, child: Row(children: [
                  Expanded(
                    child: ClipRRect(
                      borderRadius: AppRadius.rPill,
                      child: LinearProgressIndicator(value: a.progress / 100, minHeight: 6),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text('${a.progress}%', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                ]))),
                DataCell(TextButton.icon(
                  onPressed: () => _openDetail(a.id),
                  icon: const Icon(Icons.open_in_new_rounded, size: 16),
                  label: const Text('Detail'),
                )),
              ],
            );
          }).toList(),
        ),
      ),
    );
  }

  Widget _cards(BuildContext context) {
    return Column(
      children: _filtered.map((a) {
        return Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.md),
          child: GestureDetector(
            onTap: () => _openDetail(a.id),
            child: Container(
              decoration: BoxDecoration(
                color: Theme.of(context).cardTheme.color,
                borderRadius: AppRadius.rLg,
                border: Border.all(color: Theme.of(context).dividerTheme.color ?? AppColors.borderLight),
                boxShadow: AppShadow.card,
              ),
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(children: [
                    Text('#${a.id}', style: const TextStyle(fontWeight: FontWeight.w800, color: AppColors.primary)),
                    const Spacer(),
                    StatusBadge(status: a.status),
                  ]),
                  const SizedBox(height: 8),
                  Text(a.keterangan, maxLines: 2, overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600)),
                  const SizedBox(height: 4),
                  Text('${a.namaSiswa ?? a.nis} • ${a.namaKategori ?? '-'} • ${a.lokasi}',
                      maxLines: 1, overflow: TextOverflow.ellipsis,
                      style: AppText.muted(context, base: Theme.of(context).textTheme.bodySmall)),
                  const SizedBox(height: 12),
                  Row(children: [
                    Expanded(
                      child: ClipRRect(
                        borderRadius: AppRadius.rPill,
                        child: LinearProgressIndicator(value: a.progress / 100, minHeight: 6),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text('${a.progress}%', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                    const SizedBox(width: 8),
                    Icon(Icons.chevron_right_rounded, size: 20, color: Theme.of(context).colorScheme.onSurface.withOpacity(0.3)),
                  ]),
                ],
              ),
            ),
          ),
        );
      }).toList(),
    );
  }
}
