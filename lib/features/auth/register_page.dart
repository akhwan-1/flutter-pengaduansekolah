import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../core/l10n/l10n.dart';
import '../../core/theme.dart';
import '../../core/tokens.dart';
import '../../shared/widgets/components.dart';
import 'auth_provider.dart';
import 'auth_shell.dart';

class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});
  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final _nis = TextEditingController();
  final _nama = TextEditingController();
  final _kelas = TextEditingController();
  final _pass = TextEditingController();
  bool _obscure = true;

  @override
  void dispose() {
    _nis.dispose();
    _nama.dispose();
    _kelas.dispose();
    _pass.dispose();
    super.dispose();
  }

  double get _strength {
    final p = _pass.text;
    if (p.isEmpty) return 0;
    double s = 0;
    if (p.length >= 6) s += 0.4;
    if (p.length >= 10) s += 0.2;
    if (p.contains(RegExp(r'[A-Z]'))) s += 0.2;
    if (p.contains(RegExp(r'[0-9]'))) s += 0.1;
    if (p.contains(RegExp(r'[^A-Za-z0-9]'))) s += 0.1;
    return s.clamp(0.0, 1.0).toDouble();
  }

  Color _strengthColor() {
    if (_strength < 0.4) return AppColors.danger;
    if (_strength < 0.7) return AppColors.warning;
    return AppColors.success;
  }

  String _strengthLabel(BuildContext context) {
    if (_pass.text.isEmpty) return '';
    if (_strength < 0.4) return context.tr('reg.weak');
    if (_strength < 0.7) return context.tr('reg.medium');
    return context.tr('reg.strong');
  }

  Future<void> _submit(AuthProvider auth) async {
    final ok = await auth.registerSiswa(_nis.text.trim(), _nama.text.trim(), _kelas.text.trim(), _pass.text);
    if (!mounted) return;
    if (ok) {
      Toast.show(context, context.tr('reg.success'));
      context.go('/login');
    } else {
      Toast.show(context, auth.error ?? context.tr('reg.failed'), error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    return AuthShell(
      title: context.tr('reg.join'),
      subtitle: context.tr('reg.joinSub'),
      formMaxWidth: 460,
      highlights: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            BrandStep(icon: Icons.badge_outlined, text: context.tr('reg.step1')),
            BrandStep(icon: Icons.hourglass_top_rounded, text: context.tr('reg.step2')),
            BrandStep(icon: Icons.rocket_launch_rounded, text: context.tr('reg.step3')),
          ],
        ),
      ],
      children: [
        Text(context.tr('reg.createTitle'), style: AppText.pageTitle(context)),
        const SizedBox(height: 6),
        Text(context.tr('reg.createSub'), style: AppText.muted(context)),
        const SizedBox(height: 24),
        TextField(
          controller: _nis,
          textInputAction: TextInputAction.next,
           decoration: InputDecoration(
               labelText: context.tr('reg.nis'), prefixIcon: const Icon(Icons.badge_outlined), helperText: context.tr('reg.nisHelp')),
        ),
        const SizedBox(height: 14),
        TextField(
          controller: _nama,
          textInputAction: TextInputAction.next,
          decoration: InputDecoration(labelText: context.tr('reg.fullName'), prefixIcon: Icon(Icons.person_outline)),
        ),
        const SizedBox(height: 14),
        TextField(
          controller: _kelas,
          textInputAction: TextInputAction.next,
           decoration: InputDecoration(
               labelText: context.tr('reg.kelas'), prefixIcon: const Icon(Icons.class_outlined), hintText: context.tr('reg.kelasHint')),
        ),
        const SizedBox(height: 14),
        TextField(
          controller: _pass,
          obscureText: _obscure,
          onChanged: (_) => setState(() {}),
          onSubmitted: (_) => _submit(auth),
          decoration: InputDecoration(
            labelText: context.tr('auth.password'),
            prefixIcon: const Icon(Icons.lock_outline),
            suffixIcon: IconButton(
              icon: Icon(_obscure ? Icons.visibility_off_outlined : Icons.visibility_outlined),
              tooltip: _obscure ? context.tr('reg.showPw') : context.tr('reg.hidePw'),
              onPressed: () => setState(() => _obscure = !_obscure),
            ),
          ),
        ),
        if (_pass.text.isNotEmpty) ...[
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: ClipRRect(
                  borderRadius: AppRadius.rPill,
                  child: LinearProgressIndicator(
                    value: _strength,
                    minHeight: 6,
                    backgroundColor: Theme.of(context).colorScheme.surfaceContainerHighest,
                    valueColor: AlwaysStoppedAnimation(_strengthColor()),
                  ),
                ),
              ),
              const SizedBox(width: 10),
                  Text(_strengthLabel(context),
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: _strengthColor())),
            ],
          ),
        ],
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppColors.warning.withValues(alpha: 0.08),
            borderRadius: AppRadius.rMd,
            border: Border.all(color: AppColors.warning.withValues(alpha: 0.3)),
          ),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Icon(Icons.info_outline, size: 18, color: AppColors.warning),
            SizedBox(width: 8),
            Expanded(
              child: Text(
                context.tr('reg.pendingNotice'),
                style: TextStyle(fontSize: 13, color: AppColors.warning),
              ),
            ),
          ]),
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
        const SizedBox(height: 20),
        SizedBox(
          height: 52,
          child: FilledButton(
            onPressed: auth.loading ? null : () => _submit(auth),
            child: auth.loading
                ? const SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                : Text(context.tr('reg.submit')),
          ),
        ),
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(context.tr('reg.haveAccount'), style: AppText.muted(context)),
            TextButton(onPressed: () => context.go('/login'), child: Text(context.tr('auth.login'))),
          ],
        ),
      ],
    );
  }
}
