import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import '../../core/l10n/l10n.dart';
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
            title: context.tr('cmp.title'),
            subtitle: context.tr('cmp.subtitle'),
            actions: [
              IconButton.filledTonal(
                onPressed: _load,
                icon: const Icon(Icons.refresh_rounded),
                tooltip: context.tr('common.reload'),
              ),
            ],
          ),

          // Filter bar
          SectionCard(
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
                    decoration: InputDecoration(labelText: context.tr('auth.nis'), prefixIcon: const Icon(Icons.badge_outlined, size: 20)),
                  ),
                ),
                SizedBox(
                  height: 46,
                  child: DropdownButtonFormField<int?>(
                    initialValue: _filterKat,
                    decoration: InputDecoration(labelText: context.tr('util.category'), isDense: true),
                    items: [
                      DropdownMenuItem<int?>(value: null, child: Text(context.tr('stt.all'))),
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
                    label: Text(context.tr('util.filter')),
                  ),
                ),
                if (_filterNis != null || _filterKat != null)
                  TextButton(
                    onPressed: () {
                      _nisCtrl.clear();
                      setState(() { _filterNis = null; _filterKat = null; });
                      _load();
                    },
                    child: Text(context.tr('cmp.reset')),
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
                label: Text('${f == 'Semua' ? context.tr('stt.all') : context.l10n.statusLabel(f)} ($count)'),
                selected: sel,
                selectedColor: AppColors.primary.withValues(alpha: 0.15),
                labelStyle: TextStyle(fontWeight: sel ? FontWeight.w700 : FontWeight.w500, color: sel ? AppColors.primary : null),
                onSelected: (_) => setState(() => _statusFilter = f),
              );
            }).toList(),
          ),
          const SizedBox(height: AppSpacing.lg),

          if (_loading)
            const SectionCard(child: LoadingSkeleton(lines: 8, height: 40))
          else if (_filtered.isEmpty)
            SectionCard(child: EmptyState(title: context.tr('cmp.empty'), subtitle: context.tr('cmp.emptySub'), icon: Icons.search_off))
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
    const minTableWidth = 980.0;
    return SectionCard(
      padding: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: LayoutBuilder(
        builder: (context, c) {
          final needScroll = c.maxWidth < minTableWidth;
          final table = SizedBox(
            width: needScroll ? minTableWidth : double.infinity,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  height: 52,
                  color: Theme.of(context).colorScheme.surfaceContainerHighest,
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: Row(
                    children: [
                      _head(context, context.tr('util.id'), 1),
                      _head(context, context.tr('util.student'), 3),
                      _head(context, context.tr('util.category'), 2),
                      _head(context, context.tr('util.location'), 3),
                      _head(context, context.tr('util.status'), 2),
                      _head(context, context.tr('util.progress'), 2),
                      _head(context, context.tr('util.actions'), 2, alignEnd: true),
                    ],
                  ),
                ),
                const Divider(height: 1),
                for (final a in _filtered) ...[
                  InkWell(
                    onTap: () => _openDetail(a.id),
                    child: Container(
                      height: 56,
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      child: Row(
                        children: [
                          _cell(Text(a.trackingCode ?? '#${a.id}', style: const TextStyle(fontWeight: FontWeight.w700)), 1),
                          _cell(Text(a.namaSiswa ?? a.nis, maxLines: 1, overflow: TextOverflow.ellipsis), 3),
                          _cell(Text(a.namaKategori ?? '-', maxLines: 1, overflow: TextOverflow.ellipsis), 2),
                          _cell(Text(a.lokasi, maxLines: 1, overflow: TextOverflow.ellipsis), 3),
                          _cell(StatusBadge(status: a.status), 2),
                          _cell(
                            Row(
                              children: [
                                Expanded(
                                  child: ClipRRect(
                                    borderRadius: AppRadius.rPill,
                                    child: LinearProgressIndicator(value: a.progress / 100, minHeight: 6),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Text('${a.progress}%', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                              ],
                            ),
                            2,
                          ),
                          Expanded(
                            flex: 2,
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 8),
                              child: Align(
                                alignment: Alignment.centerRight,
                                child: TextButton.icon(
                                  onPressed: () => _openDetail(a.id),
                                  icon: const Icon(Icons.open_in_new_rounded, size: 16),
                                  label: Text(context.tr('util.details')),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const Divider(height: 1),
                ],
              ],
            ),
          );
          return needScroll
              ? SingleChildScrollView(scrollDirection: Axis.horizontal, child: table)
              : table;
        },
      ),
    );
  }

  Widget _head(BuildContext context, String label, int flex, {bool alignEnd = false}) {
    return Expanded(
      flex: flex,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8),
        child: Text(label, style: AppText.label(context, strong: true), textAlign: alignEnd ? TextAlign.right : TextAlign.left),
      ),
    );
  }

  Widget _cell(Widget child, int flex) {
    return Expanded(
      flex: flex,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8),
        child: child,
      ),
    );
  }

  Widget _cards(BuildContext context) {
    return Column(
      children: _filtered.map((a) {
        return Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.md),
          child: HoverCard(
            onTap: () => _openDetail(a.id),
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
                  Icon(Icons.chevron_right_rounded, size: 20, color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.3)),
                ]),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }
}
