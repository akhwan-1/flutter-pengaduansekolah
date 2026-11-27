import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../../core/theme.dart';
import '../../core/tokens.dart';
import '../../features/auth/auth_provider.dart';
import 'theme_toggle.dart';

/// Tombol kembali (untuk halaman detail/form) di dalam top bar.
class ShellBackButton extends StatelessWidget {
  final VoidCallback? onBack;
  const ShellBackButton({super.key, this.onBack});

  @override
  Widget build(BuildContext context) {
    return IconButton(
      onPressed: onBack ?? () => context.pop(),
      tooltip: 'Kembali',
      icon: const Icon(Icons.arrow_back_rounded, size: 20),
    );
  }
}

/// Bar atas konten: memisahkan utilitas global (tema, akun) dari judul halaman
/// yang ditampilkan oleh [PageHeader] di dalam konten.
class ShellTopBar extends StatelessWidget implements PreferredSizeWidget {
  final Widget? leading;
  final List<Widget> actions;
  final double height;

  const ShellTopBar({
    super.key,
    this.leading,
    this.actions = const [],
    this.height = 56,
  });

  @override
  Size get preferredSize => Size.fromHeight(height);

  @override
  Widget build(BuildContext context) {
    final bg = Theme.of(context).cardTheme.color ?? AppColors.cardLight;
    final border = Theme.of(context).dividerTheme.color ?? AppColors.borderLight;

    return Material(
      color: bg,
      child: Container(
        height: height,
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
        decoration: BoxDecoration(border: Border(bottom: BorderSide(color: border))),
        child: Row(
          children: [
            if (leading != null) leading!,
            const Spacer(),
            for (final a in actions) a,
            const SizedBox(width: AppSpacing.sm),
          ],
        ),
      ),
    );
  }
}

/// Avatar bulat bergradien merek dengan inisial pengguna.
class _InitialAvatar extends StatelessWidget {
  final double radius;
  final String initial;
  final double fontSize;
  const _InitialAvatar({required this.radius, required this.initial, required this.fontSize});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: radius * 2,
      height: radius * 2,
      alignment: Alignment.center,
      decoration: const BoxDecoration(gradient: AppGradients.brand, shape: BoxShape.circle),
      child: Text(
        initial,
        style: TextStyle(color: Colors.white, fontSize: fontSize, fontWeight: FontWeight.w700),
      ),
    );
  }
}

/// Menu akun di top bar: avatar bergradien, nama & peran nyata, plus aksi keluar.
class AccountMenu extends StatelessWidget {
  final String profileRoute;
  final String profileLabel;
  final IconData profileIcon;

  const AccountMenu({
    super.key,
    this.profileRoute = '/app/profile',
    this.profileLabel = 'Profil Saya',
    this.profileIcon = Icons.person_outline_rounded,
  });

  String _name(AuthProvider auth) {
    final p = auth.profile ?? const <String, dynamic>{};
    final nama = (p['nama'] as String?)?.trim();
    if (nama != null && nama.isNotEmpty) return nama;
    final username = (p['username'] as String?)?.trim();
    if (username != null && username.isNotEmpty) return username;
    return auth.role == 'admin' ? 'Administrator' : 'Siswa';
  }

  String _role(AuthProvider auth) {
    final p = auth.profile ?? const <String, dynamic>{};
    final kelas = p['kelas'] as String?;
    if (auth.role == 'admin') return 'Administrator';
    return (kelas != null && kelas.isNotEmpty) ? 'Kelas $kelas' : 'Siswa';
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final name = _name(auth);
    final initial = name.isNotEmpty ? name[0].toUpperCase() : '?';

    return PopupMenuButton<String>(
      tooltip: 'Menu akun',
      onSelected: (v) async {
        if (v == 'logout') {
          await context.read<AuthProvider>().signOut();
          if (context.mounted) context.go('/');
        } else if (context.mounted) {
          context.go(v);
        }
      },
      shape: RoundedRectangleBorder(
        borderRadius: AppRadius.rMd,
        side: BorderSide(color: Theme.of(context).dividerTheme.color ?? AppColors.borderLight),
      ),
      itemBuilder: (_) => [
        PopupMenuItem<String>(
          enabled: false,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          child: Row(
            children: [
              _InitialAvatar(radius: 16, initial: initial, fontSize: 13),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                    Text(_role(auth), style: AppText.caption(context)),
                  ],
                ),
              ),
            ],
          ),
        ),
        const PopupMenuDivider(height: 1),
        PopupMenuItem<String>(
          value: profileRoute,
          child: Row(children: [Icon(profileIcon, size: 18), const SizedBox(width: 10), Text(profileLabel)]),
        ),
        const PopupMenuItem<String>(
          value: 'logout',
          child: Row(children: [
            Icon(Icons.logout_rounded, size: 18, color: AppColors.danger),
            SizedBox(width: 10),
            Text('Keluar', style: TextStyle(color: AppColors.danger)),
          ]),
        ),
      ],
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: AppRadius.rPill,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _InitialAvatar(radius: 14, initial: initial, fontSize: 12),
                const SizedBox(width: 8),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 140),
                  child: Text(
                    name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                  ),
                ),
                const Icon(Icons.keyboard_arrow_down_rounded, size: 18),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Utilitas kanan standar kedua shell: ganti tema + menu akun.
List<Widget> shellActions(BuildContext context, {String profileRoute = '/app/profile'}) => [
      const ThemeToggle(),
      AccountMenu(profileRoute: profileRoute),
    ];
