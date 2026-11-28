import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../core/l10n/l10n.dart';
import '../../core/theme.dart';
import '../../core/tokens.dart';
import '../../shared/widgets/components.dart';
import '../auth/auth_provider.dart';

class StudentProfilePage extends StatelessWidget {
  const StudentProfilePage({super.key});

  String _statusLabel(BuildContext context, String? s) {
    switch (s) {
      case 'active':
        return context.tr('usr.active');
      case 'pending':
        return context.tr('usr.pendingApproval');
      case 'disabled':
        return context.tr('usr.disabled');
      default:
        return s ?? '-';
    }
  }

  Color _statusColor(String? s) {
    switch (s) {
      case 'active':
        return AppColors.success;
      case 'pending':
        return AppColors.warning;
      default:
        return AppColors.danger;
    }
  }

  Future<void> _logout(BuildContext context) async {
    final auth = context.read<AuthProvider>();
    await auth.signOut();
    if (context.mounted) context.go('/login');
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

    return AppPage(
      maxWidth: 640,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
           PageHeader(title: context.tr('prof.title'), subtitle: context.tr('prof.name')),
          SectionCard(
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.all(3),
                  decoration: BoxDecoration(
                    gradient: AppGradients.ring,
                    shape: BoxShape.circle,
                  ),
                  child: CircleAvatar(
                    radius: 44,
                    backgroundColor: AppColors.primary.withValues(alpha: 0.12),
                    child: Text(
                      nama.isNotEmpty ? nama[0].toUpperCase() : '?',
                      style: const TextStyle(fontSize: 32, fontWeight: FontWeight.w800, color: AppColors.primary),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text(nama, style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
                const SizedBox(height: 6),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                  decoration: BoxDecoration(
                    color: statusColor.withValues(alpha: 0.10),
                    borderRadius: AppRadius.rPill,
                    border: Border.all(color: statusColor.withValues(alpha: 0.35)),
                  ),
                  child: Text(
                    _statusLabel(context, status),
                    style: TextStyle(color: statusColor, fontWeight: FontWeight.w700, fontSize: 12),
                  ),
                ),
                const SizedBox(height: AppSpacing.xl),
                const Divider(),
                const SizedBox(height: AppSpacing.lg),
                InfoRow(label: context.tr('det.nis'), value: nis),
                InfoRow(label: context.tr('reg.kelas'), value: kelas),
                InfoRow(label: context.tr('usr.roleLabel'), value: context.tr('det.student')),
                const SizedBox(height: AppSpacing.xl),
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
            child: Text(
              '${context.tr('set.appName')} • v1.0',
              style: AppText.muted(context, base: Theme.of(context).textTheme.bodySmall),
            ),
          ),
        ],
      ),
    );
  }
}
