import 'package:material_ui/material_ui.dart';
import '../../core/l10n/l10n.dart';
import '../../core/theme.dart';
import '../../core/tokens.dart';
import '../../data/models/models.dart';
import '../../data/repositories/repositories.dart';
import '../../shared/widgets/components.dart';

class KategoriPage extends StatefulWidget {
  const KategoriPage({super.key});
  @override
  State<KategoriPage> createState() => _KategoriPageState();
}

class _KategoriPageState extends State<KategoriPage> {
  final _repo = KategoriRepository();
  List<Kategori> _items = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final data = await _repo.list();
    if (mounted) setState(() { _items = data; _loading = false; });
  }

  Future<void> _addOrEdit({Kategori? k}) async {
    final ctrl = TextEditingController(text: k?.ket ?? '');
    final res = await showDialog<String>(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: AppRadius.rLg),
        title: Text(k == null ? context.tr('kat.addTitle') : context.tr('kat.editTitle')),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          decoration: InputDecoration(labelText: context.tr('kat.nameHint'), hintText: context.tr('kat.hint')),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: Text(context.tr('util.cancel'))),
          FilledButton(onPressed: () => Navigator.pop(context, ctrl.text.trim()), child: Text(context.tr('util.save'))),
        ],
      ),
    );
    if (res == null || res.isEmpty) return;
    if (k == null) {
      await _repo.create(res);
    } else {
      await _repo.update(k.id, res);
    }
    await _load();
      if (mounted) Toast.show(context, k == null ? context.tr('kat.added') : context.tr('kat.updated'));
  }

  Future<void> _delete(Kategori k) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: AppRadius.rLg),
        icon: const Icon(Icons.delete_outline, color: AppColors.danger),
        title: Text(context.tr('kat.deleteTitle')),
        content: Text(context.tr('kat.deleteMsg').replaceAll('%s', k.ket)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(context.tr('util.cancel'))),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.danger),
            onPressed: () => Navigator.pop(context, true),
            child: Text(context.tr('util.delete')),
          ),
        ],
      ),
    );
    if (ok != true) return;
    await _repo.delete(k.id);
    await _load();
    if (mounted) Toast.show(context, context.tr('kat.deleted'));
  }

  @override
  Widget build(BuildContext context) {
    return AppPage(
      maxWidth: 800,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PageHeader(
            title: context.tr('page.categories'),
            subtitle: context.tr('kat.title'),
            actions: [
              FilledButton.icon(
                onPressed: () => _addOrEdit(),
                icon: const Icon(Icons.add_rounded),
                label: Text(context.tr('kat.add')),
              ),
            ],
          ),
          if (_loading)
            const SectionCard(child: LoadingSkeleton(lines: 5, height: 48))
          else if (_items.isEmpty)
            SectionCard(
              child: EmptyState(
                title: context.tr('kat.empty'),
                subtitle: context.tr('kat.emptyFirst'),
                icon: Icons.category_outlined,
              ),
            )
          else
            SectionCard(
              padding: EdgeInsets.zero,
              clipBehavior: Clip.antiAlias,
              child: Column(
                children: [
                  for (var i = 0; i < _items.length; i++) _row(context, _items[i], i),
                ],
              ),
            ),
          const SizedBox(height: AppSpacing.xxl),
        ],
      ),
    );
  }

  Widget _row(BuildContext context, Kategori k, int index) {
    return Container(
      decoration: BoxDecoration(
        border: index == 0 ? null : Border(top: BorderSide(color: Theme.of(context).dividerTheme.color ?? AppColors.borderLight)),
      ),
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg, vertical: AppSpacing.md),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.10),
              borderRadius: AppRadius.rMd,
            ),
            child: Text(
              k.ket.substring(0, 1).toUpperCase(),
              style: const TextStyle(fontWeight: FontWeight.w800, color: AppColors.primary),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(k.ket, style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
                const SizedBox(height: 2),
                Text(k.ket, style: AppText.muted(context, base: Theme.of(context).textTheme.bodySmall)),
              ],
            ),
          ),
          IconButton(
            onPressed: () => _addOrEdit(k: k),
            icon: const Icon(Icons.edit_outlined, size: 20),
            tooltip: context.tr('kat.edit'),
          ),
          IconButton(
            onPressed: () => _delete(k),
            icon: const Icon(Icons.delete_outline, size: 20, color: AppColors.danger),
            tooltip: context.tr('kat.delete'),
          ),
        ],
      ),
    );
  }
}
