import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../core/theme.dart';
import '../../core/tokens.dart';
import '../../core/constants.dart';
import '../../shared/widgets/components.dart';
import 'auth_provider.dart';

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
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final width = MediaQuery.of(context).size.width;
    final isDesktop = width >= AppBreakpoint.tablet;

    return Scaffold(
      body: isDesktop
          ? Row(
              children: [
                Expanded(flex: 5, child: _BrandPanel(isDark: isDark, title: 'Masuk', subtitle: 'Akses akun siswa atau admin untuk mengelola dan memantau aduan.')),
                Expanded(flex: 4, child: _form(context, auth)),
              ],
            )
          : _form(context, auth, withBrand: true),
    );
  }

  Widget _form(BuildContext context, AuthProvider auth, {bool withBrand = false}) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (withBrand) ...[
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(colors: [Color(0xFF4F46E5), Color(0xFF6366F1)]),
                    borderRadius: AppRadius.rXl,
                  ),
                  child: const Row(children: [
                    Icon(Icons.school_rounded, color: Colors.white),
                    SizedBox(width: 10),
                    Expanded(child: Text('Pengaduan Sarana Sekolah', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700))),
                  ]),
                ),
                const SizedBox(height: 28),
              ],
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
                      ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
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
              TextButton(onPressed: () => context.go('/'), child: const Text('← Kembali ke beranda')),
            ],
          ),
        ),
      ),
    );
  }
}

class _BrandPanel extends StatelessWidget {
  final bool isDark;
  final String title;
  final String subtitle;
  const _BrandPanel({required this.isDark, required this.title, required this.subtitle});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: isDark
              ? [const Color(0xFF0F172A), const Color(0xFF1E293B)]
              : [const Color(0xFF4F46E5), const Color(0xFF6366F1)],
        ),
      ),
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(56),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(color: Colors.white.withOpacity(0.15), borderRadius: AppRadius.rLg),
                child: const Icon(Icons.school_rounded, color: Colors.white, size: 34),
              ),
              const SizedBox(height: 24),
              Text(title, style: Theme.of(context).textTheme.displaySmall?.copyWith(color: Colors.white, fontWeight: FontWeight.w800, letterSpacing: -1)),
              const SizedBox(height: 12),
              Text(subtitle, style: Theme.of(context).textTheme.bodyLarge?.copyWith(color: Colors.white70, height: 1.6)),
              const SizedBox(height: 32),
              const Wrap(spacing: 10, runSpacing: 10, children: [
                _Pill(Icons.verified_user_rounded, 'Aman'),
                _Pill(Icons.bolt_rounded, 'Real-time'),
                _Pill(Icons.devices_rounded, 'Responsif'),
              ]),
            ],
          ),
        ),
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  final IconData icon;
  final String label;
  const _Pill(this.icon, this.label);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(color: Colors.white.withOpacity(0.14), borderRadius: AppRadius.rPill),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, size: 14, color: Colors.white),
        const SizedBox(width: 6),
        Text(label, style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600)),
      ]),
    );
  }
}
