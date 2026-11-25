import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../core/theme.dart';
import '../../core/tokens.dart';
import '../../shared/widgets/components.dart';
import 'auth_provider.dart';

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

  String _strengthLabel() {
    if (_pass.text.isEmpty) return '';
    if (_strength < 0.4) return 'Lemah';
    if (_strength < 0.7) return 'Sedang';
    return 'Kuat';
  }

  Future<void> _submit(AuthProvider auth) async {
    final ok = await auth.registerSiswa(_nis.text.trim(), _nama.text.trim(), _kelas.text.trim(), _pass.text);
    if (!mounted) return;
    if (ok) {
      Toast.show(context, 'Registrasi berhasil — menunggu approval admin');
      context.go('/login');
    } else {
      Toast.show(context, auth.error ?? 'Registrasi gagal', error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isDesktop = MediaQuery.of(context).size.width >= AppBreakpoint.tablet;

    return Scaffold(
      body: isDesktop
          ? Row(
              children: [
                Expanded(flex: 5, child: _BrandPanel(isDark: isDark)),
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
          constraints: const BoxConstraints(maxWidth: 460),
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
              Text('Buat Akun Siswa', style: AppText.pageTitle(context)),
              const SizedBox(height: 6),
              Text('Daftar untuk melaporkan dan memantau aduan.', style: AppText.muted(context)),
              const SizedBox(height: 24),
              TextField(
                controller: _nis,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(labelText: 'NIS', prefixIcon: Icon(Icons.badge_outlined), helperText: 'Nomor induk siswa'),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: _nama,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(labelText: 'Nama Lengkap', prefixIcon: Icon(Icons.person_outline)),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: _kelas,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(labelText: 'Kelas', prefixIcon: Icon(Icons.class_outlined), hintText: 'cth. XI IPA 2'),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: _pass,
                obscureText: _obscure,
                onChanged: (_) => setState(() {}),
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
              if (_pass.text.isNotEmpty) ...[
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: ClipRRect(
                        borderRadius: AppRadius.rPill,
                        child: LinearProgressIndicator(value: _strength, minHeight: 6, backgroundColor: AppColors.borderLight, valueColor: AlwaysStoppedAnimation(_strengthColor())),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Text(_strengthLabel(), style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: _strengthColor())),
                  ],
                ),
              ],
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.warning.withOpacity(0.08),
                  borderRadius: AppRadius.rMd,
                  border: Border.all(color: AppColors.warning.withOpacity(0.3)),
                ),
                child: const Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Icon(Icons.info_outline, size: 18, color: AppColors.warning),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Akun perlu disetujui admin sebelum bisa dipakai masuk.',
                      style: TextStyle(fontSize: 13, color: AppColors.warning),
                    ),
                  ),
                ]),
              ),
              if (auth.error != null) ...[
                const SizedBox(height: 12),
                Text(auth.error!, style: const TextStyle(color: AppColors.danger)),
              ],
              const SizedBox(height: 20),
              SizedBox(
                height: 52,
                child: FilledButton(
                  onPressed: auth.loading ? null : () => _submit(auth),
                  child: auth.loading
                      ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                      : const Text('Daftar'),
                ),
              ),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text('Sudah punya akun?', style: AppText.muted(context)),
                  TextButton(onPressed: () => context.go('/login'), child: const Text('Masuk')),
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
  const _BrandPanel({required this.isDark});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: isDark
              ? [const Color(0xFF0F172A), const Color(0xFF1E293B)]
              : [const Color(0xFF4F46E5), const Color(0xFF22D3EE)],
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
                child: const Icon(Icons.person_add_rounded, color: Colors.white, size: 34),
              ),
              const SizedBox(height: 24),
              Text('Bergabung', style: Theme.of(context).textTheme.displaySmall?.copyWith(color: Colors.white, fontWeight: FontWeight.w800, letterSpacing: -1)),
              const SizedBox(height: 12),
              Text(
                'Buat akun siswa, ajukan aduan sarana sekolah, dan ikuti progres perbaikannya secara transparan.',
                style: Theme.of(context).textTheme.bodyLarge?.copyWith(color: Colors.white70, height: 1.6),
              ),
              const SizedBox(height: 32),
              const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _Step(icon: Icons.badge_outlined, text: 'Daftar dengan NIS'),
                  _Step(icon: Icons.hourglass_top_rounded, text: 'Menunggu approval admin'),
                  _Step(icon: Icons.rocket_launch_rounded, text: 'Mulai laporkan aduan'),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Step extends StatelessWidget {
  final IconData icon;
  final String text;
  const _Step({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(color: Colors.white.withOpacity(0.15), borderRadius: AppRadius.rPill),
          child: Icon(icon, size: 16, color: Colors.white),
        ),
        const SizedBox(width: 12),
        Text(text, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
      ]),
    );
  }
}
