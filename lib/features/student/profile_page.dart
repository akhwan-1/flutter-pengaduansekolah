import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../core/l10n/l10n.dart';
import '../../core/theme.dart';
import '../../core/tokens.dart';
import '../../core/supabase_client.dart';
import '../../core/errors.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../data/repositories/repositories.dart';
import '../../data/models/models.dart';
import '../../shared/widgets/components.dart';
import '../auth/auth_provider.dart';

class StudentProfilePage extends StatefulWidget {
  const StudentProfilePage({super.key});
  @override
  State<StudentProfilePage> createState() => _StudentProfilePageState();
}

class _StudentProfilePageState extends State<StudentProfilePage> {
  final _siswaRepo = SiswaRepository();
  List<Aspirasi> _items = const [];
  bool _loading = true;
  bool _changingPw = false;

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
      final list = await _siswaRepo.getAspirasiByNis(nis);
      if (mounted) setState(() { _items = list; _loading = false; });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  int _count(String status) => _items.where((a) => a.status == status).length;
  int get _aktif => _items.where((a) => a.status == 'Menunggu' || a.status == 'Disetujui' || a.status == 'Proses').length;

  Future<void> _changePassword() async {
    final ctrl = TextEditingController();
    final ctrl2 = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Ganti Password'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: ctrl, obscureText: true, decoration: const InputDecoration(labelText: 'Password baru')),
            const SizedBox(height: 10),
            TextField(controller: ctrl2, obscureText: true, decoration: const InputDecoration(labelText: 'Ulangi password')),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(context.tr('util.cancel'))),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: Text(context.tr('util.save'))),
        ],
      ),
    );
    if (ok != true) return;
    final p1 = ctrl.text.trim();
    final p2 = ctrl2.text.trim();
    if (p1.length < 6) { _toast('Password minimal 6 karakter', error: true); return; }
    if (p1 != p2) { _toast('Password tidak cocok', error: true); return; }
    setState(() => _changingPw = true);
    try {
      await supabase.auth.updateUser(UserAttributes(password: p1));
      _toast('Password berhasil diubah');
    } catch (e) {
      _toast(friendlyError(e), error: true);
    } finally {
      if (mounted) setState(() => _changingPw = false);
    }
  }

  void _toast(String msg, {bool error = false}) {
    if (!mounted) return;
    Toast.show(context, msg, error: error);
  }

  Future<void> _logout(BuildContext context) async {
    final auth = context.read<AuthProvider>();
    await auth.signOut();
    if (context.mounted) context.go('/login');
  }

  String _fmtDate(DateTime? d) {
    if (d == null) return '-';
    return '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final p = auth.profile ?? {};
    final nama = (p['nama'] as String?) ?? '-';
    final nis = (p['nis'] as String?) ?? '-';
    final kelas = (p['kelas'] as String?) ?? '-';
    final status = p['account_status'] as String?;
    final statusColor = _statusColor(status);
    final createdAt = p['created_at'] != null ? DateTime.tryParse(p['created_at'].toString()) : null;
    final approvedAt = p['approved_at'] != null ? DateTime.tryParse(p['approved_at'].toString()) : null;
    final email = supabase.auth.currentUser?.email ?? '$nis@siswa.app';

    return AppPage(
      maxWidth: 720,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PageHeader(title: context.tr('prof.title'), subtitle: context.tr('prof.name')),
          SectionCard(
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.all(3),
                  decoration: BoxDecoration(gradient: AppGradients.ring, shape: BoxShape.circle),
                  child: CircleAvatar(
                    radius: 44,
                    backgroundColor: AppColors.primary.withValues(alpha: 0.12),
                    child: Text(nama.isNotEmpty ? nama[0].toUpperCase() : '?',
                        style: const TextStyle(fontSize: 32, fontWeight: FontWeight.w800, color: AppColors.primary)),
                  ),
                ),
                const SizedBox(height: 16),
                Text(nama, style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
                const SizedBox(height: 6),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                  decoration: BoxDecoration(color: statusColor.withValues(alpha: 0.10), borderRadius: AppRadius.rPill, border: Border.all(color: statusColor.withValues(alpha: 0.35))),
                  child: Text(_statusLabel(context, status), style: TextStyle(color: statusColor, fontWeight: FontWeight.w700, fontSize: 12)),
                ),
                const SizedBox(height: AppSpacing.xl),
                const Divider(),
                const SizedBox(height: AppSpacing.lg),
                InfoRow(label: context.tr('det.nis'), value: nis),
                InfoRow(label: context.tr('reg.kelas'), value: kelas),
                InfoRow(label: 'Email', value: email),
                InfoRow(label: 'Role', value: context.tr('det.student')),
                InfoRow(label: 'Status', value: _statusLabel(context, status)),
                InfoRow(label: 'Terdaftar', value: _fmtDate(createdAt)),
                InfoRow(label: 'Disetujui', value: _fmtDate(approvedAt)),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),

          // Statistics
          SectionCard(
            title: 'Statistik Aduan',
            child: _loading
                ? const Padding(padding: EdgeInsets.symmetric(vertical: 12), child: Center(child: CircularProgressIndicator()))
                : Wrap(
                    spacing: AppSpacing.xl, runSpacing: AppSpacing.md,
                    children: [
                      _stat(context, 'Total', _items.length),
                      _stat(context, 'Aktif', _aktif),
                      _stat(context, 'Selesai', _count('Selesai')),
                      _stat(context, 'Ditolak', _count('Ditolak')),
                    ],
                  ),
          ),
          const SizedBox(height: AppSpacing.lg),

          // Recent complaints
          SectionCard(
            title: 'Riwayat Aduan Terbaru',
            child: _loading
                ? const Padding(padding: EdgeInsets.symmetric(vertical: 12), child: Center(child: CircularProgressIndicator()))
                : _items.isEmpty
                    ? EmptyState(title: context.tr('common.noData'), icon: Icons.inbox_outlined)
                    : Column(
                        children: _items.take(5).map((a) => ListTile(
                              contentPadding: EdgeInsets.zero,
                              title: Text(a.keterangan, maxLines: 1, overflow: TextOverflow.ellipsis),
                              subtitle: Text('${a.namaKategori ?? '-'} • ${a.lokasi}', style: AppText.caption(context)),
                              trailing: StatusBadge(status: a.status),
                              onTap: () => context.push('/app/complaints/${a.id}?nis=${Uri.encodeComponent(nis)}'),
                            )).toList(),
                      ),
          ),
          const SizedBox(height: AppSpacing.lg),

          // Account actions
          SectionCard(
            title: context.tr('util.accountMenu'),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  height: 48,
                  child: OutlinedButton.icon(
                    onPressed: _changingPw ? null : _changePassword,
                    icon: _changingPw
                        ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                        : const Icon(Icons.lock_reset_rounded),
                    label: const Text('Ganti Password'),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                SizedBox(
                  height: 48,
                  child: OutlinedButton.icon(
                    onPressed: () => _logout(context),
                    icon: const Icon(Icons.logout_rounded),
                    label: Text(context.tr('set.logout')),
                    style: OutlinedButton.styleFrom(foregroundColor: AppColors.danger, side: BorderSide(color: AppColors.danger.withValues(alpha: 0.4))),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          Center(
            child: Text('${context.tr('set.appName')} • v1.0', style: AppText.muted(context, base: Theme.of(context).textTheme.bodySmall)),
          ),
        ],
      ),
    );
  }

  Color _statusColor(String? s) {
    switch (s) {
      case 'active': return AppColors.success;
      case 'pending': return AppColors.warning;
      default: return AppColors.danger;
    }
  }

  String _statusLabel(BuildContext context, String? s) {
    switch (s) {
      case 'active': return context.tr('usr.active');
      case 'pending': return context.tr('usr.pendingApproval');
      case 'disabled': return context.tr('usr.disabled');
      default: return s ?? '-';
    }
  }

  Widget _stat(BuildContext context, String label, int v) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text('$v', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 18, color: AppColors.primary)),
        Text(label, style: AppText.caption(context)),
      ],
    );
  }
}
