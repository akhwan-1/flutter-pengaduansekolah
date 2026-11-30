import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../core/l10n/l10n.dart';
import '../../core/errors.dart';
import '../../core/theme.dart';
import '../../core/tokens.dart';
import '../../data/models/models.dart';
import '../../data/repositories/repositories.dart';
import '../../shared/widgets/components.dart';
import '../auth/auth_provider.dart';

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  Future<void> _logout(BuildContext context) async {
    final auth = context.read<AuthProvider>();
    await auth.signOut();
    if (context.mounted) context.go('/login');
  }

  @override
  Widget build(BuildContext context) {
    final controller = ThemeController.instance;
    final current = controller.mode;

    return AppPage(
      maxWidth: 760,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
           PageHeader(title: context.tr('set.title'), subtitle: context.tr('set.profile')),

           if (context.watch<AuthProvider>().role == 'petugas') ...[
             _PetugasIdentityCard(),
             const SizedBox(height: AppSpacing.lg),
           ],

           // Appearance
          SectionCard(
            title: context.tr('set.theme'),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(context.tr('set.themeMode'), style: AppText.muted(context)),
                const SizedBox(height: 12),
                LayoutBuilder(
                  builder: (context, c) {
                    final wide = c.maxWidth >= 520;
                    final options = [
                      (ThemeMode.system, Icons.brightness_auto_outlined, context.tr('set.followSystem')),
                      (ThemeMode.light, Icons.light_mode_outlined, context.tr('set.light')),
                      (ThemeMode.dark, Icons.dark_mode_outlined, context.tr('set.dark')),
                    ];
                    Widget tile((ThemeMode, IconData, String) o) {
                      final sel = current == o.$1;
                      final border = sel
                          ? AppColors.primary
                          : Theme.of(context).dividerTheme.color ?? AppColors.borderLight;
                      return Expanded(
                        child: Padding(
                          padding: wide
                              ? const EdgeInsets.only(right: 12)
                              : const EdgeInsets.only(bottom: 10),
                          child: Material(
                            color: sel ? AppColors.primary.withValues(alpha: 0.08) : Theme.of(context).cardTheme.color,
                            shape: RoundedRectangleBorder(
                              borderRadius: AppRadius.rMd,
                              side: BorderSide(color: border, width: sel ? 1.5 : 1),
                            ),
                            child: InkWell(
                              onTap: () => controller.set(o.$1),
                              borderRadius: AppRadius.rMd,
                              child: Padding(
                                padding: const EdgeInsets.symmetric(vertical: 18),
                                child: Column(
                                  children: [
                                    Icon(o.$2, color: sel ? AppColors.primary : AppText.muted(context).color, size: 26),
                                    const SizedBox(height: 8),
                                    Text(
                                      o.$3,
                                      style: TextStyle(
                                        fontWeight: sel ? FontWeight.w700 : FontWeight.w500,
                                        color: sel ? AppColors.primary : null,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      );
                    }

                    if (wide) {
                      return Row(children: options.map(tile).toList());
                    }
                    return Column(children: options.map(tile).toList());
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),

          // About
          SectionCard(
            title: context.tr('set.appName'),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                InfoRow(label: context.tr('set.application'), value: context.tr('set.appName')),
                const InfoRow(label: 'Versi', value: '1.0.0'),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),

           if (context.read<AuthProvider>().role == 'admin') ...[
             const _AuditSection(),
             const SizedBox(height: AppSpacing.lg),
           ],

          // Account
          SectionCard(
            title: context.tr('util.accountMenu'),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  context.tr('set.logoutDesc'),
                  style: AppText.muted(context),
                ),
                const SizedBox(height: AppSpacing.lg),
                SizedBox(
                  height: 48,
                  child: OutlinedButton.icon(
                    onPressed: () => _logout(context),
                    icon: const Icon(Icons.logout_rounded),
                    label: Text(context.tr('set.logout')),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.danger,
                      side: BorderSide(color: AppColors.danger.withValues(alpha: 0.4)),
                    ),
                  ),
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

class _PetugasIdentityCard extends StatefulWidget {
  const _PetugasIdentityCard();
  @override
  State<_PetugasIdentityCard> createState() => _PetugasIdentityCardState();
}

class _PetugasIdentityCardState extends State<_PetugasIdentityCard> {
  final _authRepo = AuthRepository();
  final _aspRepo = AspirasiRepository();
  List<Kategori> _kats = [];
  Map<String, dynamic> _metrics = const {};
  bool _loading = true;

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    try {
      final kats = await _authRepo.getPetugasKategori();
      final m = await _aspRepo.getPetugasDashboardMetrics();
      if (mounted) setState(() { _kats = kats; _metrics = m; _loading = false; });
    } catch (_) { if (mounted) setState(() => _loading = false); }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final p = auth.profile ?? const <String, dynamic>{};
    final nama = (p['nama'] as String?) ?? '-';
    return SectionCard(
      title: context.tr('prof.title'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(nama, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
          const SizedBox(height: 4),
          Text('Petugas', style: AppText.muted(context)),
          const SizedBox(height: AppSpacing.md),
          if (_loading)
            const Padding(padding: EdgeInsets.symmetric(vertical: 8), child: Center(child: CircularProgressIndicator()))
          else ...[
            Wrap(
              spacing: 8, runSpacing: 8,
              children: _kats.isEmpty
                  ? [Chip(label: Text(context.tr('common.none')))]
                  : _kats.map((k) => Chip(label: Text(k.ket))).toList(),
            ),
            const SizedBox(height: AppSpacing.md),
            Wrap(
              spacing: AppSpacing.lg, runSpacing: AppSpacing.sm,
              children: [
                _stat(context, 'Ditugaskan', _metrics['assigned']),
                _stat(context, 'Diproses', _metrics['proses']),
                _stat(context, 'Selesai', _metrics['selesai']),
                _stat(context, 'Lewat SLA', _metrics['overdue']),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _stat(BuildContext context, String label, Object? v) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text('${v ?? 0}', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16, color: AppColors.primary)),
        Text(label, style: AppText.caption(context)),
      ],
    );
  }
}

class _AuditSection extends StatefulWidget {
  const _AuditSection();
  @override
  State<_AuditSection> createState() => _AuditSectionState();
}

class _AuditSectionState extends State<_AuditSection> {
  final _repo = AuditRepository();
  List<AuditLog> _items = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() { _loading = true; _error = null; });
    try {
      final items = await _repo.recent(limit: 20);
      if (mounted) setState(() { _items = items; _loading = false; });
    } catch (e) {
      if (mounted) setState(() { _error = friendlyError(e); _loading = false; });
    }
  }

  String _time(DateTime d) {
    String two(int v) => v.toString().padLeft(2, '0');
    return '${two(d.day)}/${two(d.month)} ${two(d.hour)}:${two(d.minute)}';
  }

  @override
  Widget build(BuildContext context) {
    return SectionCard(
      title: context.tr('set.activity'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(child: Text(context.tr('set.changeLog'), style: AppText.muted(context))),
              IconButton(
                onPressed: _loading ? null : _load,
                icon: const Icon(Icons.refresh_rounded, size: 20),
                tooltip: context.tr('common.reload'),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          if (_loading)
            const Padding(padding: EdgeInsets.symmetric(vertical: 16), child: Center(child: CircularProgressIndicator()))
          else if (_error != null)
            Text(_error!, style: const TextStyle(color: AppColors.danger, fontSize: 13))
          else if (_items.isEmpty)
            Text(context.tr('set.noActivity'), style: AppText.muted(context))
          else
            ..._items.map((e) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        e.action == 'delete' ? Icons.delete_outline : Icons.edit_outlined,
                        size: 16,
                        color: AppText.muted(context).color,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${e.action.toUpperCase()} ${e.entity} #${e.entityId}',
                              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                            ),
                            Text(
                              '${e.actor ?? 'system'} • ${_time(e.createdAt.toLocal())}',
                              style: AppText.muted(context, base: Theme.of(context).textTheme.bodySmall),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                )),
        ],
      ),
    );
  }
}
