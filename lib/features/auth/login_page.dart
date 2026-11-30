import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../core/l10n/l10n.dart';
import '../../core/theme.dart';
import '../../core/tokens.dart';
import '../../core/constants.dart';
import '../../shared/widgets/components.dart';
import '../../shared/widgets/locale_toggle.dart';
import 'auth_provider.dart';
import 'auth_shell.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});
  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _user = TextEditingController();
  final _pass = TextEditingController();
  bool _obscure = true;
  String _role = AppConstants.roleSiswa;

  @override
  void dispose() {
    _user.dispose();
    _pass.dispose();
    super.dispose();
  }

  /// Satu percobaan per tekan tombol — tidak ada fallback ke role lain.
  Future<void> _submit(AuthProvider auth) async {
    final ok = await auth.signIn(
      role: _role,
      id: _user.text.trim(),
      password: _pass.text,
    );
    if (!mounted || !ok) return;
    if (auth.role == AppConstants.roleAdmin) {
      context.go('/admin');
    } else if (auth.role == AppConstants.rolePetugas) {
      context.go('/petugas');
    } else if (auth.profile?['account_status'] == 'active') {
      context.go('/app');
    } else {
      Toast.show(context, auth.error ?? context.tr('auth.pending'), error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final l = context.l10n;
    final isSiswa = _role == AppConstants.roleSiswa;

    return AuthShell(
      title: l('auth.login'),
      subtitle: l('auth.pageSubtitle'),
      formMaxWidth: 440,
      trailing: const LocaleToggle(showLabel: true),
      highlights: const [
        Wrap(spacing: 10, runSpacing: 10, children: [
          BrandPill(Icons.verified_user_rounded, 'Aman'),
          BrandPill(Icons.bolt_rounded, 'Real-time'),
          BrandPill(Icons.devices_rounded, 'Responsif'),
        ]),
      ],
      children: [
        Text(l('auth.welcomeBack'), style: AppText.pageTitle(context)),
        const SizedBox(height: 6),
        Text(l('auth.loginSubtitle'), style: AppText.muted(context)),
        const SizedBox(height: 20),
        _RoleToggle(
          value: _role,
          studentLabel: l('auth.tabSiswa'),
          adminLabel: l('auth.tabAdmin'),
          onChanged: auth.loading
              ? null
              : (v) => setState(() {
                    _role = v;
                    auth.clearError();
                  }),
        ),
        const SizedBox(height: 18),
        TextField(
          controller: _user,
          textInputAction: TextInputAction.next,
          decoration: InputDecoration(
            labelText: isSiswa ? l('auth.nis') : l('auth.username'),
            prefixIcon: Icon(isSiswa ? Icons.badge_outlined : Icons.person_outline),
          ),
        ),
        const SizedBox(height: 14),
        TextField(
          controller: _pass,
          obscureText: _obscure,
          onSubmitted: (_) => _submit(auth),
          decoration: InputDecoration(
            labelText: l('auth.password'),
            prefixIcon: const Icon(Icons.lock_outline),
            suffixIcon: IconButton(
              icon: Icon(_obscure ? Icons.visibility_off_outlined : Icons.visibility_outlined),
              tooltip: _obscure ? 'Tampilkan password' : 'Sembunyikan password',
              onPressed: () => setState(() => _obscure = !_obscure),
            ),
          ),
        ),
        if (auth.error != null) ...[
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.danger.withValues(alpha: 0.08),
              borderRadius: AppRadius.rMd,
              border: Border.all(color: AppColors.danger.withValues(alpha: 0.3)),
            ),
            child: Row(children: [
              const Icon(Icons.error_outline, size: 18, color: AppColors.danger),
              const SizedBox(width: 8),
              Expanded(child: Text(auth.error!, style: const TextStyle(color: AppColors.danger, fontSize: 13))),
            ]),
          ),
        ],
        const SizedBox(height: 24),
        SizedBox(
          height: 52,
          child: FilledButton(
            onPressed: auth.loading ? null : () => _submit(auth),
            child: auth.loading
                ? const SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                : Text(l('auth.login')),
          ),
        ),
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(l('auth.noAccount'), style: AppText.muted(context)),
            TextButton(onPressed: () => context.go('/register'), child: Text(l('auth.registerStudent'))),
          ],
        ),
      ],
    );
  }
}

/// Pill toggle Siswa / Admin di atas form.
class _RoleToggle extends StatelessWidget {
  final String value;
  final String studentLabel;
  final String adminLabel;
  final String petugasLabel;
  final ValueChanged<String>? onChanged;
  const _RoleToggle({
    required this.value,
    required this.studentLabel,
    required this.adminLabel,
    this.petugasLabel = 'Petugas',
    this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: isDark ? AppColors.cardDark : AppColors.scaffoldLight,
        borderRadius: AppRadius.rPill,
        border: Border.all(color: Theme.of(context).dividerTheme.color ?? AppColors.borderLight),
      ),
      child: Row(
        children: [
          _pill(context, AppConstants.roleSiswa, studentLabel, Icons.school_outlined),
          _pill(context, AppConstants.rolePetugas, petugasLabel, Icons.engineering_outlined),
          _pill(context, AppConstants.roleAdmin, adminLabel, Icons.shield_outlined),
        ],
      ),
    );
  }

  Widget _pill(BuildContext context, String role, String label, IconData icon) {
    final selected = value == role;
    return Expanded(
      child: AnimatedContainer(
        duration: AppMotion.fast,
        curve: AppMotion.curve,
        decoration: BoxDecoration(
          color: selected ? AppColors.primary : Colors.transparent,
          borderRadius: AppRadius.rPill,
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: AppRadius.rPill,
            onTap: onChanged == null ? null : () => onChanged!(role),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(icon, size: 16, color: selected ? Colors.white : AppText.muted(context).color),
                  const SizedBox(width: 6),
                  Text(
                    label,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                      color: selected ? Colors.white : AppText.muted(context).color,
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
}
