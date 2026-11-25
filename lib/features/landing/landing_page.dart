import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme.dart';
import '../../core/tokens.dart';

class LandingPage extends StatelessWidget {
  const LandingPage({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isDesktop = MediaQuery.of(context).size.width >= AppBreakpoint.tablet;
    return Scaffold(
      body: SingleChildScrollView(
        child: Column(
          children: [
            _TopBar(isDesktop: isDesktop),
            _Hero(isDark: isDark, isDesktop: isDesktop),
            _Features(isDesktop: isDesktop),
            _HowItWorks(isDesktop: isDesktop),
            _Stats(isDark: isDark),
            _Cta(isDark: isDark),
            _Footer(isDesktop: isDesktop),
          ],
        ),
      ),
    );
  }
}

class _TopBar extends StatelessWidget {
  final bool isDesktop;
  const _TopBar({required this.isDesktop});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: isDesktop ? 48 : 20, vertical: 16),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(color: AppColors.primary.withOpacity(0.12), borderRadius: AppRadius.rMd),
            child: const Icon(Icons.school_rounded, color: AppColors.primary, size: 22),
          ),
          const SizedBox(width: 10),
          Text('Pengaduan Sekolah', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
          const Spacer(),
          if (isDesktop) ...[
            TextButton(onPressed: () => context.push('/login'), child: const Text('Masuk')),
            const SizedBox(width: 8),
            FilledButton(onPressed: () => context.push('/register'), child: const Text('Daftar Siswa')),
          ] else
            TextButton(onPressed: () => context.push('/login'), child: const Text('Masuk')),
        ],
      ),
    );
  }
}

class _Hero extends StatelessWidget {
  final bool isDark;
  final bool isDesktop;
  const _Hero({required this.isDark, required this.isDesktop});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(horizontal: isDesktop ? 48 : 20, vertical: isDesktop ? 72 : 40),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: isDark
              ? [const Color(0xFF0F172A), const Color(0xFF1E293B)]
              : [const Color(0xFFEEF2FF), const Color(0xFFE0F2FE), const Color(0xFFF8FAFC)],
        ),
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1100),
          child: isDesktop ? _desktop(context) : _mobile(context),
        ),
      ),
    );
  }

  Widget _desktop(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(child: _copy(context)),
        const SizedBox(width: 48),
        Expanded(child: _visual(context)),
      ],
    );
  }

  Widget _mobile(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _copy(context),
        const SizedBox(height: 32),
        _visual(context),
      ],
    );
  }

  Widget _copy(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: AppColors.primary.withOpacity(0.12),
            borderRadius: AppRadius.rPill,
          ),
          child: const Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(Icons.bolt_rounded, size: 14, color: AppColors.primary),
            SizedBox(width: 6),
            Text('Platform Digital Sekolah', style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.w700, fontSize: 12)),
          ]),
        ),
        const SizedBox(height: 20),
        Text(
          'Sampaikan Aduan,\nPantau Perbaikan\nSecara Real-time',
          style: Theme.of(context).textTheme.displaySmall?.copyWith(fontWeight: FontWeight.w800, height: 1.12, letterSpacing: -1),
        ),
        const SizedBox(height: 16),
        Text(
          'Laporkan kerusakan sarana sekolah dalam hitungan detik. Admin menindaklanjuti dengan transparan, terukur, dan terdokumentasi.',
          style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                color: Theme.of(context).colorScheme.onSurface.withOpacity(0.65),
                height: 1.6,
              ),
        ),
        const SizedBox(height: 28),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            FilledButton.icon(
              onPressed: () => context.push('/register'),
              icon: const Icon(Icons.add_circle_outline),
              label: const Text('Buat Aduan'),
            ),
            OutlinedButton.icon(
              onPressed: () => context.push('/login'),
              icon: const Icon(Icons.login_rounded),
              label: const Text('Masuk'),
            ),
          ],
        ),
      ],
    );
  }

  Widget _visual(BuildContext context) {
    final cards = [
      (Icons.flash_on_rounded, 'Aduan terkirim', 'Proyektor Ruang 3B', AppColors.primary),
      (Icons.engineering_rounded, 'Sedang diperbaiki', 'AC Laboratorium 2', AppColors.warning),
      (Icons.check_circle_rounded, 'Selesai', 'Lampu Koridor Lt.2', AppColors.success),
    ];
    return Column(
      children: [
        for (var i = 0; i < cards.length; i++)
          AnimatedContainer(
            duration: AppMotion.slow,
            margin: const EdgeInsets.only(bottom: 12),
            transform: Matrix4.translationValues(i * 8.0, 0, 0),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Theme.of(context).cardTheme.color,
              borderRadius: AppRadius.rLg,
              border: Border.all(color: Theme.of(context).dividerTheme.color ?? AppColors.borderLight),
              boxShadow: AppShadow.raised,
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(color: cards[i].$4.withOpacity(0.12), borderRadius: AppRadius.rMd),
                  child: Icon(cards[i].$1, color: cards[i].$4, size: 20),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(cards[i].$2, style: Theme.of(context).textTheme.bodySmall?.copyWith(color: cards[i].$4, fontWeight: FontWeight.w600)),
                      const SizedBox(height: 2),
                      Text(cards[i].$3, style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
                    ],
                  ),
                ),
                Icon(Icons.chevron_right_rounded, color: Theme.of(context).colorScheme.onSurface.withOpacity(0.3)),
              ],
            ),
          ),
      ],
    );
  }
}

class _Features extends StatelessWidget {
  final bool isDesktop;
  const _Features({required this.isDesktop});

  @override
  Widget build(BuildContext context) {
    final items = [
      (Icons.flash_on_rounded, 'Aduan Cepat', 'Form sederhana dengan verifikasi NIS otomatis, kirim dalam hitungan detik.'),
      (Icons.timeline_rounded, 'Tracking Real-time', 'Lihat progres dari Menunggu hingga Selesai lewat timeline visual.'),
      (Icons.chat_bubble_outline_rounded, 'Feedback Admin', 'Tanggapan dan solusi langsung dari admin pada setiap aduan.'),
      (Icons.photo_library_outlined, 'Bukti Foto', 'Upload beberapa foto kerusakan sebagai bukti pendukung.'),
      (Icons.shield_rounded, 'Aman & Transparan', 'Data terenkripsi, setiap perubahan tercatat di riwayat audit.'),
      (Icons.devices_rounded, 'Semua Perangkat', 'Nyaman di desktop, tablet, maupun ponsel — otomatis menyesuaikan.'),
    ];
    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(horizontal: isDesktop ? 48 : 20, vertical: 56),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1100),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Kenapa Platform Ini?', style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800)),
              const SizedBox(height: 6),
              Text('Semua yang dibutuhkan untuk mengelola aduan sarana sekolah.', style: AppText.muted(context)),
              const SizedBox(height: 28),
              LayoutBuilder(
                builder: (ctx, c) {
                  final cross = c.maxWidth >= 800 ? 3 : (c.maxWidth >= 520 ? 2 : 1);
                  return GridView.count(
                    crossAxisCount: cross,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    mainAxisSpacing: 16,
                    crossAxisSpacing: 16,
                    childAspectRatio: cross == 1 ? 1.7 : 1.5,
                    children: items
                        .map((e) => Container(
                              padding: const EdgeInsets.all(20),
                              decoration: BoxDecoration(
                                color: Theme.of(context).cardTheme.color,
                                borderRadius: AppRadius.rLg,
                                border: Border.all(color: Theme.of(context).dividerTheme.color ?? AppColors.borderLight),
                                boxShadow: AppShadow.card,
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Container(
                                    padding: const EdgeInsets.all(10),
                                    decoration: BoxDecoration(color: AppColors.primary.withOpacity(0.10), borderRadius: AppRadius.rMd),
                                    child: Icon(e.$1, color: AppColors.primary, size: 22),
                                  ),
                                  const SizedBox(height: 12),
                                  Text(e.$2, style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
                                  const SizedBox(height: 4),
                                  Text(e.$3, style: Theme.of(context).textTheme.bodySmall?.copyWith(height: 1.4), maxLines: 3, overflow: TextOverflow.ellipsis),
                                ],
                              ),
                            ))
                        .toList(),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HowItWorks extends StatelessWidget {
  final bool isDesktop;
  const _HowItWorks({required this.isDesktop});

  @override
  Widget build(BuildContext context) {
    final steps = [
      ('1', 'Buat Aduan', 'Isi form, pilih kategori dan lokasi kerusakan.'),
      ('2', 'Admin Menindak', 'Aduan diverifikasi, diprioritaskan, dan ditugaskan.'),
      ('3', 'Pantau Progres', 'Ikuti timeline hingga aduan dinyatakan selesai.'),
    ];
    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(horizontal: isDesktop ? 48 : 20, vertical: 56),
      color: Theme.of(context).colorScheme.surface,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1100),
          child: Column(
            children: [
              Text('Cara Kerja', style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800)),
              const SizedBox(height: 28),
              Wrap(
                spacing: 24,
                runSpacing: 24,
                alignment: WrapAlignment.center,
                children: steps
                    .map((s) => SizedBox(
                          width: isDesktop ? 300 : double.infinity,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                width: 44,
                                height: 44,
                                alignment: Alignment.center,
                                decoration: const BoxDecoration(color: AppColors.primary, shape: BoxShape.circle),
                                child: Text(s.$1, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 18)),
                              ),
                              const SizedBox(height: 14),
                              Text(s.$2, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
                              const SizedBox(height: 6),
                              Text(s.$3, style: AppText.muted(context)),
                            ],
                          ),
                        ))
                    .toList(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Stats extends StatelessWidget {
  final bool isDark;
  const _Stats({required this.isDark});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(horizontal: 48, vertical: 48),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: isDark
              ? [const Color(0xFF111827), const Color(0xFF1E293B)]
              : [const Color(0xFF4F46E5), const Color(0xFF6366F1)],
        ),
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 900),
          child: Wrap(
            spacing: 48,
            runSpacing: 32,
            alignment: WrapAlignment.spaceAround,
            children: [
              _stat(context, '500+', 'Aduan Diproses'),
              _stat(context, '< 24 Jam', 'Rata-rata Respon'),
              _stat(context, '98%', 'Tingkat Kepuasan'),
            ],
          ),
        ),
      ),
    );
  }

  Widget _stat(BuildContext context, String value, String label) {
    return Column(
      children: [
        Text(value, style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w800, color: Colors.white)),
        const SizedBox(height: 6),
        Text(label, style: const TextStyle(color: Colors.white70)),
      ],
    );
  }
}

class _Cta extends StatelessWidget {
  final bool isDark;
  const _Cta({required this.isDark});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(horizontal: isDesktop(context) ? 48 : 20, vertical: 64),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: Container(
            padding: EdgeInsets.all(isDesktop(context) ? 48 : 28),
            decoration: BoxDecoration(
              color: isDark ? AppColors.cardDark : Colors.white,
              borderRadius: AppRadius.rXxl,
              border: Border.all(color: Theme.of(context).dividerTheme.color ?? AppColors.borderLight),
              boxShadow: AppShadow.raised,
            ),
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(color: AppColors.primary.withOpacity(0.10), borderRadius: AppRadius.rLg),
                  child: const Icon(Icons.campaign_rounded, color: AppColors.primary, size: 32),
                ),
                const SizedBox(height: 20),
                Text('Siap Melaporkan Kerusakan?', style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800), textAlign: TextAlign.center),
                const SizedBox(height: 10),
                Text(
                  'Buat akun siswa, ajukan aduan, dan pantau progresnya secara transparan.',
                  style: AppText.muted(context),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 24),
                FilledButton.icon(
                  onPressed: () => context.push('/register'),
                  icon: const Icon(Icons.arrow_forward_rounded),
                  label: const Text('Mulai Sekarang'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  bool isDesktop(BuildContext c) => MediaQuery.of(c).size.width >= AppBreakpoint.tablet;
}

class _Footer extends StatelessWidget {
  final bool isDesktop;
  const _Footer({required this.isDesktop});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(horizontal: isDesktop ? 48 : 20, vertical: 28),
      decoration: BoxDecoration(
        color: Theme.of(context).brightness == Brightness.dark ? const Color(0xFF0B1220) : const Color(0xFF0F172A),
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1100),
          child: Wrap(
            spacing: 16,
            runSpacing: 12,
            alignment: WrapAlignment.spaceBetween,
            children: const [
              Row(mainAxisSize: MainAxisSize.min, children: [
                Icon(Icons.school_rounded, color: Colors.white, size: 20),
                SizedBox(width: 8),
                Text('Pengaduan Sarana Sekolah', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
              ]),
              Text('© 2026 Sekolah • Dibuat dengan Flutter & Supabase', style: TextStyle(color: Colors.white54, fontSize: 12)),
            ],
          ),
        ),
      ),
    );
  }
}
