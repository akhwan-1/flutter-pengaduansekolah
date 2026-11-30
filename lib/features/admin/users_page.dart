import 'package:material_ui/material_ui.dart';
import '../../core/l10n/l10n.dart';
import '../../core/theme.dart';
import '../../core/errors.dart';
import '../../core/tokens.dart';
import '../../core/supabase_client.dart';
import '../../data/repositories/repositories.dart';
import '../../shared/widgets/components.dart';

class UsersPage extends StatefulWidget {
  const UsersPage({super.key});
  @override
  State<UsersPage> createState() => _UsersPageState();
}

class _UsersPageState extends State<UsersPage> {
  final _repo = AuthRepository();
  List<Map<String, dynamic>> _users = [];
  bool _loading = true;
  String _query = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final res = await supabase
        .from('profiles')
        .select('id,nis,role,account_status,allow_multi_kategori,created_at,siswa(nama,kelas)')
        .order('created_at', ascending: false);
    final list = List<Map<String, dynamic>>.from(res as List);
    for (final u in list) {
      final s = u['siswa'];
      if (s is Map) {
        u['nama'] = (u['nama'] as String?) ?? s['nama'] as String?;
        u['kelas'] = (u['kelas'] as String?) ?? s['kelas'] as String?;
      }
    }
    if (mounted) setState(() { _users = list; _loading = false; });
  }

  Future<void> _approve(String uid) async {
    try {
      await _repo.approveSiswa(uid);
      await _load();
      if (mounted) Toast.show(context, context.tr('usr.approved'));
    } catch (e) {
      if (mounted) Toast.show(context, friendlyError(e), error: true);
    }
  }

  Future<void> _reject(String uid) async {
    try {
      await _repo.rejectSiswa(uid);
      await _load();
      if (mounted) Toast.show(context, context.tr('usr.rejected'));
    } catch (e) {
      if (mounted) Toast.show(context, friendlyError(e), error: true);
    }
  }

  Future<void> _toggleMulti(String uid, bool current) async {
    try {
      await _repo.setPetugasMultiKategori(uid, !current);
      await _load();
    } catch (e) {
      if (mounted) Toast.show(context, friendlyError(e), error: true);
    }
  }

  Future<void> _showCreatePetugas() async {
    final userCtrl = TextEditingController();
    final namaCtrl = TextEditingController();
    final passCtrl = TextEditingController();
    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Tambah Petugas'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: userCtrl, decoration: const InputDecoration(labelText: 'Username')),
            const SizedBox(height: 8),
            TextField(controller: namaCtrl, decoration: const InputDecoration(labelText: 'Nama')),
            const SizedBox(height: 8),
            TextField(controller: passCtrl, obscureText: true, decoration: const InputDecoration(labelText: 'Password')),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
          FilledButton(onPressed: () async {
            try {
              await _repo.createPetugasAccount(username: userCtrl.text, nama: namaCtrl.text, password: passCtrl.text);
              if (ctx.mounted) Navigator.pop(ctx);
              await _load();
              if (mounted) Toast.show(context, 'Akun petugas dibuat');
            } catch (e) {
              if (mounted) Toast.show(context, friendlyError(e), error: true);
            }
          }, child: const Text('Simpan')),
        ],
      ),
    );
  }

  List<Map<String, dynamic>> get _filtered {
    if (_query.isEmpty) return _users;
    final q = _query.toLowerCase();
    return _users.where((u) => '${u['nama'] ?? ''}'.toLowerCase().contains(q) || '${u['nis'] ?? ''}'.toLowerCase().contains(q) || '${u['role']}'.toLowerCase().contains(q)).toList();
  }

  List<Map<String, dynamic>> get _pending => _filtered.where((u) => u['account_status'] == 'pending').toList();
  List<Map<String, dynamic>> get _others => _filtered.where((u) => u['account_status'] != 'pending').toList();

  @override
  Widget build(BuildContext context) {
    return AppPage(
      maxWidth: 900,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PageHeader(
            title: context.tr('usr.title'),
            subtitle: context.tr('usr.subtitle'),
           actions: [
             FilledButton.icon(onPressed: _showCreatePetugas, icon: const Icon(Icons.person_add_rounded, size: 18), label: const Text('Tambah Petugas')),
             IconButton.filledTonal(onPressed: _load, icon: const Icon(Icons.refresh_rounded), tooltip: context.tr('common.reload')),
           ],
          ),
          SectionCard(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: TextField(
              onChanged: (v) => setState(() => _query = v.trim()),
               decoration: InputDecoration(
                 labelText: context.tr('usr.searchHint'),
                 prefixIcon: const Icon(Icons.search_rounded),
               ),
            ),
          ),
          const SizedBox(height: AppSpacing.xl),

          if (_loading)
            const SectionCard(child: LoadingSkeleton(lines: 6, height: 56))
          else if (_users.isEmpty)
            SectionCard(child: EmptyState(title: context.tr('usr.empty'), icon: Icons.people_outline))
          else ...[
            if (_pending.isNotEmpty) ...[
              Row(children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(color: AppColors.warning.withValues(alpha: 0.12), borderRadius: AppRadius.rPill),
                  child: Text('${context.tr('usr.pending')} (${_pending.length})',
                      style: const TextStyle(color: AppColors.warning, fontWeight: FontWeight.w700, fontSize: 13)),
                ),
              ]),
              const SizedBox(height: AppSpacing.md),
              ..._pending.map((u) => Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.md),
                child: _pendingCard(context, u),
              )),
              const SizedBox(height: AppSpacing.lg),
            ],
            Row(children: [
              Text('${context.tr('usr.all')} (${_others.length})', style: AppText.sectionTitle(context)),
            ]),
            const SizedBox(height: AppSpacing.md),
            if (_others.isEmpty)
              SectionCard(child: EmptyState(title: context.tr('usr.emptyOther'), icon: Icons.search_off))
            else
              SectionCard(
                padding: EdgeInsets.zero,
                clipBehavior: Clip.antiAlias,
                child: Column(
                  children: [
                    for (var i = 0; i < _others.length; i++) _userRow(context, _others[i], i),
                  ],
                ),
              ),
          ],
          const SizedBox(height: AppSpacing.xxl),
        ],
      ),
    );
  }

  Widget _statusChip(BuildContext context, String status) {
    Color color;
    String label;
    switch (status) {
      case 'active':
        color = AppColors.success;
        label = context.tr('usr.active');
        break;
      case 'pending':
        color = AppColors.warning;
        label = context.tr('usr.pendingStatus');
        break;
      default:
        color = AppColors.danger;
        label = context.tr('usr.disabled');
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(color: color.withValues(alpha: 0.10), borderRadius: AppRadius.rPill, border: Border.all(color: color.withValues(alpha: 0.35))),
      child: Text(label, style: TextStyle(color: color, fontWeight: FontWeight.w700, fontSize: 12)),
    );
  }

  String _displayName(Map<String, dynamic> u) {
    final role = u['role'] as String? ?? '';
    final nama = (u['nama'] as String?)?.trim();
    if (nama != null && nama.isNotEmpty) return nama;
    if (role == 'admin') return 'Administrator';
    final nis = u['nis'] as String?;
    if (nis != null && nis.isNotEmpty) return nis;
    return '-';
  }

  Widget _pendingCard(BuildContext context, Map<String, dynamic> u) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.warning.withValues(alpha: 0.05),
        borderRadius: AppRadius.rLg,
        border: Border.all(color: AppColors.warning.withValues(alpha: 0.35)),
      ),
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Wrap(
        spacing: AppSpacing.lg,
        runSpacing: AppSpacing.md,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Container(
            width: 42,
            height: 42,
            alignment: Alignment.center,
            decoration: BoxDecoration(color: AppColors.warning.withValues(alpha: 0.15), borderRadius: AppRadius.rMd),
            child: const Icon(Icons.hourglass_top_rounded, color: AppColors.warning, size: 22),
          ),
          SizedBox(
            width: 220,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(_displayName(u), style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800)),
                const SizedBox(height: 2),
                Text('${context.tr('usr.roleLabel')}: ${u['role']}', style: AppText.muted(context, base: Theme.of(context).textTheme.bodySmall)),
              ],
            ),
          ),
          Row(mainAxisSize: MainAxisSize.min, children: [
            FilledButton.icon(
              onPressed: () => _approve(u['id'] as String),
              icon: const Icon(Icons.check_rounded, size: 18),
              label: Text(context.tr('usr.approve')),
              style: FilledButton.styleFrom(backgroundColor: AppColors.success),
            ),
            const SizedBox(width: 8),
            OutlinedButton.icon(
              onPressed: () => _reject(u['id'] as String),
              icon: const Icon(Icons.close_rounded, size: 18),
              label: Text(context.tr('usr.reject')),
              style: OutlinedButton.styleFrom(foregroundColor: AppColors.danger, side: BorderSide(color: AppColors.danger.withValues(alpha: 0.4))),
            ),
          ]),
        ],
      ),
    );
  }

  Widget _userRow(BuildContext context, Map<String, dynamic> u, int index) {
    final status = u['account_status'] as String? ?? 'active';
    final role = u['role'] as String? ?? '-';
    return Container(
      decoration: BoxDecoration(
        border: index == 0 ? null : Border(top: BorderSide(color: Theme.of(context).dividerTheme.color ?? AppColors.borderLight)),
      ),
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg, vertical: AppSpacing.md),
      child: Row(
        children: [
          CircleAvatar(
            radius: 18,
            backgroundColor: role == 'admin' ? AppColors.primary.withValues(alpha: 0.15) : AppColors.accentInk.withValues(alpha: 0.15),
            child: Icon(
              role == 'admin' ? Icons.admin_panel_settings_outlined : Icons.person_outline,
              size: 18,
              color: role == 'admin' ? AppColors.primary : AppColors.accentInk,
            ),
          ),
          const SizedBox(width: 12),
           Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(_displayName(u), style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
                const SizedBox(height: 2),
                Text('${context.tr('usr.roleLabel')}: $role', style: AppText.muted(context, base: Theme.of(context).textTheme.bodySmall)),
              ],
            ),
          ),
          if (role == 'petugas') ...[
            Row(mainAxisSize: MainAxisSize.min, children: [
              Text('Multi', style: AppText.muted(context, base: Theme.of(context).textTheme.bodySmall)),
              Switch(
                value: u['allow_multi_kategori'] == true,
                onChanged: (v) => _toggleMulti(u['id'] as String, u['allow_multi_kategori'] == true),
              ),
            ]),
            const SizedBox(width: 8),
          ],
          _statusChip(context, status),
        ],
      ),
    );
  }
}
