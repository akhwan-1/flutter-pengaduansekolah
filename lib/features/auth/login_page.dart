import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../core/theme.dart';
import '../../core/tokens.dart';
import '../../core/constants.dart';
import '../../shared/widgets/components.dart';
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

  @override
  void dispose() {
    _user.dispose();
    _pass.dispose();
    super.dispose();
  }

  Future<void> _submit(AuthProvider auth) async {
    var ok = await auth.signInAdmin(_user.text.trim(), _pass.text);
    if (ok && mounted && auth.role == AppConstants.roleAdmin) {
      context.go('/admin');
      return;
    }
    ok = await auth.signInSiswa(_user.text.trim(), _pass.text);
    if (!mounted) return;
    if (ok) {
      if (auth.role == AppConstants.roleSiswa && auth.profile?['account_status'] == 'active') {
        context.go('/app');
      } else {
        Toast.show(context, auth.error ?? 'Akun belum aktif, menunggu approval admin', error: true);
      }
    } else {
      Toast.show(context, auth.error ?? 'Login gagal', error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    return AuthShell(
      title: 'Masuk',
      subtitle: 'Akses akun siswa atau admin untuk mengelola dan memantau aduan.',
      formMaxWidth: 440,
      highlights: const [
        Wrap(spacing: 10, runSpacing: 10, children: [
          BrandPill(Icons.verified_user_rounded, 'Aman'),
          BrandPill(Icons.bolt_rounded, 'Real-time'),
          BrandPill(Icons.devices_rounded, 'Responsif'),
        ]),
      ],
      children: [
        Text('Selamat Datang Kembali', style: AppText.pageTitle(context)),
        const SizedBox(height: 6),
        Text('Masuk untuk melanjutkan.', style: AppText.muted(context)),
        const SizedBox(height: 24),
        TextField(
          controller: _user,
          textInputAction: TextInputAction.next,
          decoration: const InputDecoration(labelText: 'NIS / Username', prefixIcon: Icon(Icons.person_outline)),
        ),
        const SizedBox(height: 14),
        TextField(
          controller: _pass,
          obscureText: _obscure,
          onSubmitted: (_) => _submit(auth),
          decoration: InputDecoration(
            labelText: 'Password',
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
              color: AppColors.danger.withOpacity(0.08),
              borderRadius: AppRadius.rMd,
              border: Border.all(color: AppColors.danger.withOpacity(0.3)),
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
                : const Text('Masuk'),
          ),
        ),
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text('Belum punya akun?', style: AppText.muted(context)),
            TextButton(onPressed: () => context.go('/register'), child: const Text('Daftar Siswa')),
          ],
        ),
      ],
    );
  }
}
