import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme.dart';
import '../../core/tokens.dart';
import '../../core/l10n/l10n.dart';
import '../../data/repositories/repositories.dart';
import '../../shared/widgets/logo.dart';
import '../../shared/widgets/theme_toggle.dart';
import '../../shared/widgets/locale_toggle.dart';

class LandingPage extends StatefulWidget {
  const LandingPage({super.key});

  @override
  State<LandingPage> createState() => _LandingPageState();
}

class _LandingPageState extends State<LandingPage> {
  bool _scrolled = false;
  final _featuresKey = GlobalKey();
  final _howKey = GlobalKey();

  void _jump(GlobalKey key) {
    final ctx = key.currentContext;
    if (ctx == null) return;
    Scrollable.ensureVisible(
      ctx,
      duration: AppMotion.normal,
      curve: AppMotion.curve,
      alignment: 0.06,
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isDesktop = MediaQuery.of(context).size.width >= AppBreakpoint.tablet;

    return Scaffold(
      body: NotificationListener<ScrollNotification>(
        onNotification: (n) {
          final v = n.metrics.pixels > 8;
          if (v != _scrolled && mounted) setState(() => _scrolled = v);
          return false;
        },
        child: SingleChildScrollView(
      child: Column(
        children: [
          // Banner pembaruan (visible marker of new build)
          Container(
            width: double.infinity,
            color: AppColors.primary,
            padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
            child: const Center(
              child: Text(
                'Baru: Lacak aduan tanpa login + notifikasi real-time + 2 bahasa (ID/EN)',
                style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 12),
              ),
            ),
          ),
          _TopBar(
                scrolled: _scrolled,
                isDesktop: isDesktop,
                onFitur: () => _jump(_featuresKey),
                onCara: () => _jump(_howKey),
              ),
              _Hero(isDark: isDark, isDesktop: isDesktop),
              _Features(isDesktop: isDesktop, sectionKey: _featuresKey),
              _HowItWorks(isDesktop: isDesktop, sectionKey: _howKey),
              _Stats(isDark: isDark, isDesktop: isDesktop),
              const _Cta(),
              _Footer(
                onFitur: () => _jump(_featuresKey),
                onCara: () => _jump(_howKey),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------- top bar

class _TopBar extends StatelessWidget {
  final bool scrolled;
  final bool isDesktop;
  final VoidCallback onFitur;
  final VoidCallback onCara;

  const _TopBar({
    required this.scrolled,
    required this.isDesktop,
    required this.onFitur,
    required this.onCara,
  });

  @override
  Widget build(BuildContext context) {
    final card = Theme.of(context).cardTheme.color ?? AppColors.cardLight;
    final border = Theme.of(context).dividerTheme.color ?? AppColors.borderLight;

    return AnimatedContainer(
      duration: AppMotion.normal,
      curve: AppMotion.curve,
      padding: EdgeInsets.symmetric(horizontal: isDesktop ? 48 : 20, vertical: scrolled ? 8 : 16),
      decoration: BoxDecoration(
        color: scrolled ? card : Colors.transparent,
        boxShadow: scrolled ? AppShadow.cardFor(context) : null,
        border: Border(bottom: BorderSide(color: scrolled ? border : Colors.transparent)),
      ),
      child: Row(
        children: [
          const AppLogo(markSize: 30),
          if (isDesktop) ...[
            const SizedBox(width: 36),
            _NavLink(label: context.tr('landing.navFeatures'), onTap: onFitur),
            const SizedBox(width: 20),
            _NavLink(label: context.tr('landing.navHow'), onTap: onCara),
            const SizedBox(width: 20),
            _NavLink(label: context.tr('landing.navTrack'), onTap: () => context.go('/lacak')),
          ],
          const Spacer(),
          const LocaleToggle(),
          const ThemeToggle(),
          const SizedBox(width: 4),
          if (isDesktop) ...[
            TextButton(onPressed: () => context.push('/login'), child: Text(context.tr('landing.ctaLogin'))),
            const SizedBox(width: 8),
            FilledButton(onPressed: () => context.push('/register'), child: Text(context.tr('landing.ctaRegister'))),
          ] else
            TextButton(onPressed: () => context.push('/login'), child: Text(context.tr('landing.ctaLogin'))),
        ],
      ),
    );
  }
}

class _NavLink extends StatefulWidget {
  final String label;
  final VoidCallback onTap;
  const _NavLink({required this.label, required this.onTap});

  @override
  State<_NavLink> createState() => _NavLinkState();
}

class _NavLinkState extends State<_NavLink> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: AppRadius.rSm,
      onHover: (v) => setState(() => _hover = v),
      onTap: widget.onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        child: Text(
          widget.label,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: _hover ? AppColors.primary : AppText.muted(context).color,
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------- hero

class _Hero extends StatelessWidget {
  final bool isDark;
  final bool isDesktop;
  const _Hero({required this.isDark, required this.isDesktop});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(horizontal: isDesktop ? 48 : 20, vertical: isDesktop ? 72 : 48),
      decoration: BoxDecoration(gradient: isDark ? AppGradients.heroDark : AppGradients.heroLight),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1100),
          child: isDesktop
              ? Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(child: _copy(context)),
                    const SizedBox(width: 48),
                    const Expanded(child: _AppPreview()),
                  ],
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _copy(context),
                    const SizedBox(height: 36),
                    const _AppPreview(),
                  ],
                ),
        ),
      ),
    );
  }

  Widget _copy(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: AppColors.primary.withValues(alpha: 0.12),
            borderRadius: AppRadius.rPill,
          ),
          child: const Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(Icons.bolt_rounded, size: 14, color: AppColors.primary),
            SizedBox(width: 6),
            Text('Platform Digital Sekolah',
                style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.w700, fontSize: 12)),
          ]),
        ),
        const SizedBox(height: 20),
        Text(
          'Sampaikan Aduan,\nPantau Perbaikan\nSecara Real-time',
          style: Theme.of(context).textTheme.displaySmall?.copyWith(
                fontWeight: FontWeight.w800,
                height: 1.12,
                letterSpacing: -1,
              ),
        ),
        const SizedBox(height: 16),
        Text(
          'Laporkan kerusakan sarana sekolah dalam hitungan detik. Admin menindaklanjuti dengan transparan, terukur, dan terdokumentasi.',
          style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.65),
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
              onPressed: () => context.go('/lacak'),
              icon: const Icon(Icons.qr_code_rounded),
              label: const Text('Lacak Aduan'),
            ),
            OutlinedButton.icon(
              onPressed: () => context.push('/login'),
              icon: const Icon(Icons.login_rounded),
              label: const Text('Masuk'),
            ),
          ],
        ),
        const SizedBox(height: 24),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: const [
            _TrustPill(Icons.verified_user_outlined, 'Gratis untuk siswa'),
            _TrustPill(Icons.bolt_rounded, 'Respon real-time'),
            _TrustPill(Icons.history_rounded, 'Riwayat audit'),
            _TrustPill(Icons.photo_camera_outlined, 'Bukti foto'),
          ],
        ),
      ],
    );
  }
}

class _TrustPill extends StatelessWidget {
  final IconData icon;
  final String label;
  const _TrustPill(this.icon, this.label);

  @override
  Widget build(BuildContext context) {
    final fg = Theme.of(context).colorScheme.onSurface;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Theme.of(context).cardTheme.color,
        borderRadius: AppRadius.rPill,
        border: Border.all(color: Theme.of(context).dividerTheme.color ?? AppColors.borderLight),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, size: 13, color: AppColors.primary),
        const SizedBox(width: 6),
        Text(label, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: fg.withValues(alpha: 0.75))),
      ]),
    );
  }
}

// ------------------------------------------------- mock aplikasi di hero

class _AppPreview extends StatelessWidget {
  const _AppPreview();

  static const _cards = [
    (Icons.flash_on_rounded, 'Aduan terkirim', 'Proyektor Ruang 3B', AppColors.primary),
    (Icons.engineering_rounded, 'Sedang diperbaiki', 'AC Laboratorium 2', AppColors.warning),
    (Icons.check_circle_rounded, 'Selesai', 'Lampu Koridor Lt.2', AppColors.success),
  ];

  @override
  Widget build(BuildContext context) {
    final card = Theme.of(context).cardTheme.color ?? AppColors.cardLight;
    final border = Theme.of(context).dividerTheme.color ?? AppColors.borderLight;
    final chrome = Theme.of(context).colorScheme.surfaceContainerHighest;

    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: card,
        borderRadius: AppRadius.rXl,
        border: Border.all(color: border),
        boxShadow: AppShadow.raisedFor(context),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Bilah jendela ala browser
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            color: chrome,
            child: Row(
              children: [
                _dot(const Color(0xFFEF4444)),
                const SizedBox(width: 6),
                _dot(const Color(0xFFF59E0B)),
                const SizedBox(width: 6),
                _dot(const Color(0xFF22C55E)),
                const SizedBox(width: 12),
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(color: card, borderRadius: AppRadius.rPill),
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      const Icon(Icons.lock_rounded, size: 11, color: AppColors.success),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          'sekolah.sch.id/aduan',
                          overflow: TextOverflow.ellipsis,
                          style: AppText.caption(context),
                        ),
                      ),
                    ]),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(AppSpacing.xl),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text('Aduan Terbaru',
                          style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
                    ),
                    Text('Hari ini', style: AppText.caption(context)),
                  ],
                ),
                const SizedBox(height: AppSpacing.lg),
                for (var i = 0; i < _cards.length; i++)
                  _stagger(i, _previewCard(context, i)),
                const SizedBox(height: AppSpacing.lg),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(child: Text('Rata-rata respon', style: AppText.caption(context))),
                        Text('3,2 jam',
                            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.success,
                                )),
                      ],
                    ),
                    const SizedBox(height: 6),
                    ClipRRect(
                      borderRadius: AppRadius.rPill,
                      child: LinearProgressIndicator(
                        value: 0.78,
                        minHeight: 6,
                        backgroundColor: chrome,
                        valueColor: const AlwaysStoppedAnimation(AppColors.success),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _dot(Color c) => Container(
        width: 10,
        height: 10,
        decoration: BoxDecoration(color: c, shape: BoxShape.circle),
      );

  /// Kartu masuk berurutan (stagger) agar hero terasa hidup.
  Widget _stagger(int i, Widget child) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 900),
      curve: Interval(i * 0.16, i * 0.16 + 0.5, curve: Curves.easeOutCubic),
      builder: (_, v, child) => Opacity(
        opacity: v.clamp(0.0, 1.0),
        child: Transform.translate(offset: Offset(0, (1 - v) * 14), child: child),
      ),
      child: child,
    );
  }

  Widget _previewCard(BuildContext context, int i) {
    final card = Theme.of(context).cardTheme.color ?? AppColors.cardLight;
    final border = Theme.of(context).dividerTheme.color ?? AppColors.borderLight;
    final (icon, status, title, color) = _cards[i];

    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.md),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: card,
        borderRadius: AppRadius.rMd,
        border: Border.all(color: border),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: AppRadius.rSm),
            child: Icon(icon, color: color, size: 18),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(status,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(color: color, fontWeight: FontWeight.w700)),
                const SizedBox(height: 2),
                Text(title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
              ],
            ),
          ),
          Icon(Icons.chevron_right_rounded,
              size: 18, color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.3)),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------- fitur

class _HoverLift extends StatefulWidget {
  final Widget child;
  const _HoverLift({required this.child});

  @override
  State<_HoverLift> createState() => _HoverLiftState();
}

class _HoverLiftState extends State<_HoverLift> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: AnimatedContainer(
        duration: AppMotion.normal,
        curve: AppMotion.curve,
        transform: Matrix4.translationValues(0, _hover ? -4 : 0, 0),
        decoration: BoxDecoration(
          boxShadow: _hover ? AppShadow.raisedFor(context) : AppShadow.cardFor(context),
        ),
        child: widget.child,
      ),
    );
  }
}

class _Features extends StatelessWidget {
  final bool isDesktop;
  final GlobalKey sectionKey;
  const _Features({required this.isDesktop, required this.sectionKey});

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
            key: sectionKey,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _SectionHeader(
                title: 'Kenapa Platform Ini?',
                subtitle: 'Semua yang dibutuhkan untuk mengelola aduan sarana sekolah.',
              ),
              const SizedBox(height: 32),
              LayoutBuilder(
                builder: (ctx, c) {
                  final cross = c.maxWidth >= 800 ? 3 : (c.maxWidth >= 520 ? 2 : 1);
                  return GridView.count(
                    crossAxisCount: cross,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    mainAxisSpacing: 16,
                    crossAxisSpacing: 16,
                    childAspectRatio: cross == 1 ? 1.85 : 1.55,
                    children: items
                        .map(
                          (e) => _HoverLift(
                            child: Container(
                              padding: const EdgeInsets.all(20),
                              decoration: BoxDecoration(
                                color: Theme.of(context).cardTheme.color,
                                borderRadius: AppRadius.rLg,
                                border: Border.all(
                                    color: Theme.of(context).dividerTheme.color ?? AppColors.borderLight),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Container(
                                    padding: const EdgeInsets.all(10),
                                    decoration: BoxDecoration(
                                      gradient: AppGradients.brand,
                                      borderRadius: AppRadius.rMd,
                                    ),
                                    child: Icon(e.$1, color: Colors.white, size: 22),
                                  ),
                                  const SizedBox(height: 12),
                                  Text(e.$2,
                                      style: Theme.of(context)
                                          .textTheme
                                          .titleSmall
                                          ?.copyWith(fontWeight: FontWeight.w700)),
                                  const SizedBox(height: 4),
                                  Text(e.$3,
                                      maxLines: 3,
                                      overflow: TextOverflow.ellipsis,
                                      style: Theme.of(context).textTheme.bodySmall?.copyWith(height: 1.4)),
                                ],
                              ),
                            ),
                          ),
                        )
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

class _SectionHeader extends StatelessWidget {
  final String title;
  final String subtitle;
  const _SectionHeader({required this.title, required this.subtitle});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(title,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800)),
        const SizedBox(height: 8),
        Text(subtitle, textAlign: TextAlign.center, style: AppText.muted(context)),
      ],
    );
  }
}

// ------------------------------------------------------------ cara kerja

class _HowItWorks extends StatelessWidget {
  final bool isDesktop;
  final GlobalKey sectionKey;
  const _HowItWorks({required this.isDesktop, required this.sectionKey});

  @override
  Widget build(BuildContext context) {
    final steps = [
      ('1', 'Buat Aduan', 'Isi form, pilih kategori dan lokasi kerusakan.'),
      ('2', 'Admin Menindak', 'Aduan diverifikasi, diprioritaskan, dan ditugaskan.'),
      ('3', 'Pantau Progres', 'Ikuti timeline hingga aduan dinyatakan selesai.'),
    ];
    final wide = isDesktop && MediaQuery.of(context).size.width >= AppBreakpoint.desktop;

    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(horizontal: isDesktop ? 48 : 20, vertical: 56),
      color: Theme.of(context).colorScheme.surface,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1100),
          child: Column(
            key: sectionKey,
            children: [
              const _SectionHeader(
                title: 'Cara Kerja',
                subtitle: 'Tiga langkah sederhana dari laporan sampai tuntas.',
              ),
              const SizedBox(height: 36),
              if (wide)
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (var i = 0; i < steps.length; i++) ...[
                      if (i > 0)
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.only(top: 22, left: 8, right: 8),
                            child: Container(
                              height: 2,
                              decoration: BoxDecoration(
                                gradient: AppGradients.brand,
                                borderRadius: AppRadius.rPill,
                              ),
                            ),
                          ),
                        ),
                      Expanded(child: _step(context, steps[i])),
                    ],
                  ],
                )
              else
                Wrap(
                  spacing: 24,
                  runSpacing: 24,
                  alignment: WrapAlignment.center,
                  children: steps
                      .map((s) => SizedBox(width: isDesktop ? 300 : double.infinity, child: _step(context, s)))
                      .toList(),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _step(BuildContext context, (String, String, String) s) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 44,
          height: 44,
          alignment: Alignment.center,
          decoration: const BoxDecoration(gradient: AppGradients.brand, shape: BoxShape.circle),
          child: Text(s.$1, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 18)),
        ),
        const SizedBox(height: 14),
        Text(s.$2, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
        const SizedBox(height: 6),
        Text(s.$3, style: AppText.muted(context)),
      ],
    );
  }
}

// ---------------------------------------------------------------- statistik

class _Stats extends StatefulWidget {
  final bool isDark;
  final bool isDesktop;
  const _Stats({required this.isDark, required this.isDesktop});

  @override
  State<_Stats> createState() => _StatsState();
}

class _StatsState extends State<_Stats> {
  final _repo = LandingStatsRepository();
  Map<String, dynamic>? _data;

  @override
  void initState() {
    super.initState();
    _repo.fetch().then((v) {
      if (mounted) setState(() => _data = v);
    }).catchError((_) {});
  }

  @override
  Widget build(BuildContext context) {
    final d = _data;
    final total = d?['total']?.toString() ?? '-';
    final avg = d?['avg_response_hours']?.toString() ?? '-';
    final rate = d?['resolution_rate']?.toString() ?? '-';
    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(horizontal: widget.isDesktop ? 48 : 20, vertical: 48),
      decoration: BoxDecoration(gradient: widget.isDark ? AppGradients.statsDark : AppGradients.stats),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 900),
          child: Wrap(
            spacing: 48,
            runSpacing: 32,
            alignment: WrapAlignment.spaceAround,
            children: [
              _stat(context, '$total+', 'Aduan Diproses'),
              _stat(context, '< $avg Jam', 'Rata-rata Respon'),
              _stat(context, '$rate%', 'Tingkat Penyelesaian'),
            ],
          ),
        ),
      ),
    );
  }

  Widget _stat(BuildContext context, String value, String label) {
    return Column(
      children: [
        Text(value,
            style: Theme.of(context)
                .textTheme
                .headlineMedium
                ?.copyWith(fontWeight: FontWeight.w800, color: Colors.white)),
        const SizedBox(height: 6),
        Text(label, style: const TextStyle(color: Colors.white70)),
      ],
    );
  }
}

// ---------------------------------------------------------------- cta

class _Cta extends StatelessWidget {
  const _Cta();

  @override
  Widget build(BuildContext context) {
    final isDesktop = MediaQuery.of(context).size.width >= AppBreakpoint.tablet;

    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(horizontal: isDesktop ? 48 : 20, vertical: 64),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: Container(
            padding: EdgeInsets.all(isDesktop ? 48 : 28),
            decoration: BoxDecoration(
              gradient: AppGradients.brand,
              borderRadius: AppRadius.rXxl,
              boxShadow: AppShadow.raisedFor(context),
            ),
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.18), borderRadius: AppRadius.rLg),
                  child: const Icon(Icons.campaign_rounded, color: Colors.white, size: 32),
                ),
                const SizedBox(height: 20),
                Text('Siap Melaporkan Kerusakan?',
                    textAlign: TextAlign.center,
                    style: Theme.of(context)
                        .textTheme
                        .headlineSmall
                        ?.copyWith(fontWeight: FontWeight.w800, color: Colors.white)),
                const SizedBox(height: 10),
                Text(
                  'Buat akun siswa, ajukan aduan, dan pantau progresnya secara transparan.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.white.withValues(alpha: 0.85), height: 1.6),
                ),
                const SizedBox(height: 24),
                FilledButton.icon(
                  onPressed: () => context.push('/register'),
                  style: FilledButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: AppColors.primaryDark,
                  ),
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
}

// ---------------------------------------------------------------- footer

class _Footer extends StatelessWidget {
  final VoidCallback onFitur;
  final VoidCallback onCara;
  const _Footer({required this.onFitur, required this.onCara});

  @override
  Widget build(BuildContext context) {
    final isDesktop = MediaQuery.of(context).size.width >= AppBreakpoint.tablet;
    final linkStyle = TextStyle(color: Colors.white70, fontSize: 13, height: 2);

    Widget col(String title, List<(String, VoidCallback)> links) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(title, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 13)),
          const SizedBox(height: 8),
          for (final l in links)
            InkWell(
              onTap: l.$2,
              borderRadius: AppRadius.rSm,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 3),
                child: Text(l.$1, style: linkStyle),
              ),
            ),
        ],
      );
    }

    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(horizontal: isDesktop ? 48 : 20, vertical: 40),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF0F172A), Color(0xFF0B1220)],
        ),
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1100),
          child: Column(
            children: [
              Wrap(
                spacing: 48,
                runSpacing: 32,
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.start,
                children: [
                  SizedBox(
                    width: isDesktop ? 320 : double.infinity,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const AppLogo(
                          markSize: 32,
                          tone: LogoTone.white,
                          label: 'Pengaduan Sekolah',
                          textColor: Colors.white,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'Platform resmi pelaporan kerusakan sarana dan prasarana sekolah. Cepat, terdokumentasi, dan transparan.',
                          style: TextStyle(color: Colors.white54, fontSize: 13, height: 1.7),
                        ),
                      ],
                    ),
                  ),
                  col('Produk', [
                    ('Fitur', onFitur),
                    ('Cara Kerja', onCara),
                    ('Buat Aduan', () => context.push('/register')),
                  ]),
                  col('Akun', [
                    ('Masuk', () => context.push('/login')),
                    ('Daftar Siswa', () => context.push('/register')),
                  ]),
                  col('Keamanan', [
                    ('Aman & Transparan', onFitur),
                    ('Riwayat Audit', onFitur),
                  ]),
                ],
              ),
              const SizedBox(height: 32),
              Container(height: 1, color: Colors.white12),
              const SizedBox(height: 20),
              Wrap(
                spacing: 16,
                runSpacing: 8,
                alignment: WrapAlignment.spaceBetween,
                children: [
                  const Text('© 2026 Sekolah • Seluruh hak cipta dilindungi',
                      style: TextStyle(color: Colors.white54, fontSize: 12)),
                  Text('Dibuat dengan Flutter & Supabase',
                      style: TextStyle(color: Colors.white38, fontSize: 12)),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
