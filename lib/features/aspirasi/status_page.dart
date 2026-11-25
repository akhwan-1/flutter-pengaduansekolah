import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../core/constants.dart';
import '../../core/errors.dart';
import '../../core/theme.dart';
import '../../core/tokens.dart';
import '../../data/repositories/repositories.dart';
import '../../data/models/models.dart';
import '../../shared/widgets/components.dart';
import '../auth/auth_provider.dart';

class StatusPage extends StatefulWidget {
  const StatusPage({super.key});
  @override
  State<StatusPage> createState() => _StatusPageState();
}

class _StatusPageState extends State<StatusPage> {
  final _repo = SiswaRepository();
  final _notifRepo = NotifikasiRepository();
  final _nisCtrl = TextEditingController();
  List<Aspirasi> _items = [];
  List<Notifikasi> _notifs = [];
  bool _loading = false;
  bool _searched = false;
  String? _error;
  String _filter = 'Semua';

  @override
  void initState() {
    super.initState();
    final nis = context.read<AuthProvider>().profile?['nis'] as String?;
    if (nis != null && nis.isNotEmpty) {
      _nisCtrl.text = nis;
      _search();
    }
  }

  @override
  void dispose() {
    _nisCtrl.dispose();
    super.dispose();
  }

  Future<void> _search() async {
    final nis = _nisCtrl.text.trim();
    if (nis.isEmpty) return;
    setState(() { _loading = true; _error = null; _searched = true; });
    try {
      final siswa = await _repo.verifySiswa(nis);
      if (siswa == null) {
        setState(() { _error = 'NIS tidak terdaftar'; _items = []; _loading = false; });
        return;
      }
      final results = await Future.wait([
        _repo.getAspirasiByNis(nis),
        _notifRepo.list(nis),
      ]);
      setState(() { _items = results[0] as List<Aspirasi>; _notifs = results[1] as List<Notifikasi>; _loading = false; });
    } catch (e) {
      setState(() { _error = friendlyError(e); _loading = false; });
    }
  }

  void _showNotifications() {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: AppRadius.rLg),
        title: const Text('Notifikasi'),
        content: SizedBox(
          width: 360,
          height: 300,
          child: _notifs.isEmpty
              ? const EmptyState(title: 'Belum ada notifikasi', icon: Icons.notifications_none)
              : ListView.builder(
                  itemCount: _notifs.length,
                  itemBuilder: (_, i) {
                    final n = _notifs[i];
                    return ListTile(
                      shape: RoundedRectangleBorder(borderRadius: AppRadius.rMd),
                      title: Text(n.judul, style: const TextStyle(fontWeight: FontWeight.w600)),
                      subtitle: Text(n.isi, maxLines: 2, overflow: TextOverflow.ellipsis),
                      trailing: n.dibaca ? null : Container(width: 10, height: 10, decoration: const BoxDecoration(color: AppColors.danger, shape: BoxShape.circle)),
                      onTap: () async {
                        await _notifRepo.markRead(n.id, _nisCtrl.text.trim());
                        setState(() => _notifs[i] = Notifikasi(id: n.id, nis: n.nis, judul: n.judul, isi: n.isi, dibaca: true, createdAt: n.createdAt));
                      },
                    );
                  },
                ),
        ),
        actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('Tutup'))],
      ),
    );
  }

  List<Aspirasi> get _filtered {
    if (_filter == 'Semua') return _items;
    return _items.where((a) => a.status == _filter).toList();
  }

  @override
  Widget build(BuildContext context) {
    final unread = _notifs.where((n) => !n.dibaca).length;
    return AppPage(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PageHeader(
            title: 'Aduan Saya',
            subtitle: 'Pantau status dan tanggapan admin',
            actions: [
              if (_notifs.isNotEmpty)
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    IconButton.filledTonal(
                      onPressed: _showNotifications,
                      icon: const Icon(Icons.notifications_outlined),
                    ),
                    if (unread > 0)
                      Positioned(
                        right: 6,
                        top: 6,
                        child: Container(
                          padding: const EdgeInsets.all(4),
                          decoration: const BoxDecoration(color: AppColors.danger, shape: BoxShape.circle),
                          child: Text('$unread', style: const TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.w800)),
                        ),
                      ),
                  ],
                ),
              IconButton.filledTonal(
                onPressed: _search,
                icon: const Icon(Icons.refresh_rounded),
                tooltip: 'Muat ulang',
              ),
            ],
          ),

          // Search card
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
                  width: 260,
                  child: TextField(
                    controller: _nisCtrl,
                    textInputAction: TextInputAction.search,
                    onSubmitted: (_) => _search(),
                    decoration: const InputDecoration(labelText: 'NIS', prefixIcon: Icon(Icons.badge_outlined)),
                  ),
                ),
                SizedBox(
                  height: 46,
                  child: FilledButton.icon(onPressed: _search, icon: const Icon(Icons.search_rounded), label: const Text('Cari')),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),

          // Filter chips
          if (_searched && _error == null && _items.isNotEmpty)
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: ['Semua', AppConstants.statusMenunggu, AppConstants.statusProses, AppConstants.statusSelesai]
                  .map((f) {
                final sel = _filter == f;
                final count = f == 'Semua' ? _items.length : _items.where((a) => a.status == f).length;
                return ChoiceChip(
                  label: Text('$f ($count)'),
                  selected: sel,
                  selectedColor: AppColors.primary.withOpacity(0.15),
                  labelStyle: TextStyle(fontWeight: sel ? FontWeight.w700 : FontWeight.w500, color: sel ? AppColors.primary : null),
                  onSelected: (_) => setState(() => _filter = f),
                );
              }).toList(),
            ),
          const SizedBox(height: AppSpacing.lg),

          // List
          if (_loading)
            const SectionCard(child: LoadingSkeleton(lines: 5, height: 48))
          else if (_error != null)
            SectionCard(child: EmptyState(title: _error!, icon: Icons.error_outline))
          else if (!_searched)
            const SectionCard(child: EmptyState(title: 'Masukkan NIS untuk melihat aduan', icon: Icons.search))
          else if (_filtered.isEmpty)
            const SectionCard(child: EmptyState(title: 'Belum ada aduan', subtitle: 'Aduan yang kamu buat akan muncul di sini', icon: Icons.inbox_outlined))
          else
            Column(
              children: _filtered.map((a) => Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.md),
                child: _complaintCard(context, a),
              )).toList(),
            ),
          const SizedBox(height: AppSpacing.xxl),
        ],
      ),
    );
  }

  Widget _complaintCard(BuildContext context, Aspirasi a) {
    final created = '${a.createdAt.day.toString().padLeft(2, '0')}/${a.createdAt.month.toString().padLeft(2, '0')}/${a.createdAt.year}';
    return GestureDetector(
      onTap: () => context.push('/app/complaints/${a.id}?nis=${_nisCtrl.text.trim()}'),
      child: Container(
        decoration: BoxDecoration(
          color: Theme.of(context).cardTheme.color,
          borderRadius: AppRadius.rLg,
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
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('#${a.id} • ${a.keterangan}', maxLines: 2, overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
                      const SizedBox(height: 4),
                      Text('${a.namaKategori ?? '-'} • ${a.lokasi}', maxLines: 1, overflow: TextOverflow.ellipsis,
                          style: AppText.muted(context, base: Theme.of(context).textTheme.bodySmall)),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                StatusBadge(status: a.status),
              ],
            ),
            const SizedBox(height: AppSpacing.lg),
            Row(
              children: [
                Expanded(
                  child: ClipRRect(
                    borderRadius: AppRadius.rPill,
                    child: LinearProgressIndicator(
                      value: a.progress / 100,
                      minHeight: 7,
                      backgroundColor: Theme.of(context).colorScheme.surfaceContainerHighest,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Text('${a.progress}%', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12, color: AppColors.primary)),
                const SizedBox(width: 12),
                Text(created, style: AppText.muted(context, base: Theme.of(context).textTheme.bodySmall)),
                const SizedBox(width: 4),
                Icon(Icons.chevron_right_rounded, color: Theme.of(context).colorScheme.onSurface.withOpacity(0.3)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
