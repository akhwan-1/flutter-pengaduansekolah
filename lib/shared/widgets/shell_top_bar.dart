import 'dart:async';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../../core/l10n/l10n.dart';
import '../../core/theme.dart';
import '../../core/tokens.dart';
import '../../data/models/models.dart';
import '../../data/repositories/repositories.dart';
import '../../features/auth/auth_provider.dart';
import 'theme_toggle.dart';
import 'locale_toggle.dart';

/// Tombol kembali (untuk halaman detail/form) di dalam top bar.
class ShellBackButton extends StatelessWidget {
  final VoidCallback? onBack;
  const ShellBackButton({super.key, this.onBack});

  @override
  Widget build(BuildContext context) {
    final canPop = GoRouter.of(context).canPop();
    if (!canPop && onBack == null) return const SizedBox.shrink();
    return IconButton(
      onPressed: onBack ?? () {
        if (GoRouter.of(context).canPop()) {
          context.pop();
        } else {
          context.go('/');
        }
      },
      tooltip: context.tr('util.back'),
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
            ?leading,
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
  final String? profileLabel;
  final IconData profileIcon;

  const AccountMenu({
    super.key,
    this.profileRoute = '/app/profile',
    this.profileLabel,
    this.profileIcon = Icons.person_outline_rounded,
  });

  String _name(BuildContext context, AuthProvider auth) {
    final p = auth.profile ?? const <String, dynamic>{};
    final nama = (p['nama'] as String?)?.trim();
    if (nama != null && nama.isNotEmpty) return nama;
    final username = (p['username'] as String?)?.trim();
    if (username != null && username.isNotEmpty) return username;
    return auth.role == 'admin' ? context.tr('util.administrator') : context.tr('util.student');
  }

  String _role(BuildContext context, AuthProvider auth) {
    final p = auth.profile ?? const <String, dynamic>{};
    final kelas = p['kelas'] as String?;
    if (auth.role == 'admin') return context.tr('util.administrator');
    return (kelas != null && kelas.isNotEmpty) ? '${context.tr('reg.kelas')} $kelas' : context.tr('util.student');
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final name = _name(context, auth);
    final initial = name.isNotEmpty ? name[0].toUpperCase() : '?';
    final profileText = profileLabel ?? context.tr('util.myProfile');

    return PopupMenuButton<String>(
      tooltip: context.tr('util.accountMenu'),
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
                    Text(_role(context, auth), style: AppText.caption(context)),
                  ],
                ),
              ),
            ],
          ),
        ),
        const PopupMenuDivider(height: 1),
        PopupMenuItem<String>(
          value: profileRoute,
          child: Row(children: [Icon(profileIcon, size: 18), const SizedBox(width: 10), Text(profileText)]),
        ),
        PopupMenuItem<String>(
          value: 'logout',
          child: Row(children: [
            const Icon(Icons.logout_rounded, size: 18, color: AppColors.danger),
            const SizedBox(width: 10),
            Text(context.tr('util.logout'), style: const TextStyle(color: AppColors.danger)),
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

/// Bell notifikasi global (dipakai di top bar kedua shell).
class NotificationBell extends StatefulWidget {
  final String profileRoute;
  const NotificationBell({super.key, this.profileRoute = '/app/complaints'});

  @override
  State<NotificationBell> createState() => _NotificationBellState();
}

class _NotificationBellState extends State<NotificationBell> {
  final _repo = NotifikasiRepository();
  List<Notifikasi> _items = const [];
  Timer? _timer;

  String? get _nis => context.read<AuthProvider>().profile?['nis'] as String?;
  String get _role => context.read<AuthProvider>().role;

  @override
  void initState() {
    super.initState();
    _load();
    _timer = Timer.periodic(const Duration(seconds: 30), (_) => _load());
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    final nis = _nis;
    final role = _role;
    if ((nis == null || nis.isEmpty) && role != 'admin') return;
    try {
      final list = await _repo.list((nis == null || nis.isEmpty) ? null : nis);
      if (mounted) setState(() => _items = list);
    } catch (_) {}
  }

  int get _unread => _items.where((n) => !n.dibaca).length;

  @override
  Widget build(BuildContext context) {
    final nis = _nis;
    final role = _role;
    if ((nis == null || nis.isEmpty) && role != 'admin') return const SizedBox.shrink();
    return PopupMenuButton<int>(
      tooltip: context.tr('util.notifications'),
       onSelected: (id) async {
         if (id == -1) {
           await _repo.markAllRead((nis == null || nis.isEmpty) ? null : nis);
           _load();
           return;
         }
         final n = _items.where((e) => e.id == id).cast<Notifikasi?>().firstWhere((e) => true, orElse: () => null);
        await _repo.markRead(id, (nis == null || nis.isEmpty) ? null : nis);
        if (context.mounted) {
          final aid = n?.aspirasiId;
          String route;
          if (role == 'admin') {
            route = aid != null ? '/admin/complaints/$aid' : '/admin/complaints';
          } else if (role == 'petugas') {
            route = aid != null ? '/petugas/tasks/$aid' : '/petugas/tasks';
          } else {
            final enc = Uri.encodeComponent(nis ?? '');
            route = aid != null ? '/app/complaints/$aid?nis=$enc' : '/app/complaints';
          }
          context.go(route);
        }
        _load();
      },
       itemBuilder: (_) {
         final items = <PopupMenuEntry<int>>[];
         if (_items.isNotEmpty) {
           items.add(PopupMenuItem<int>(
             value: -1,
             child: Row(
               children: [
                 const Icon(Icons.done_all_rounded, size: 16, color: AppColors.primary),
                 const SizedBox(width: 8),
                 Text(context.tr('notif.markAll'), style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13, color: AppColors.primary)),
               ],
             ),
           ));
           items.add(const PopupMenuDivider());
         }
         if (_items.isEmpty) {
           items.add(PopupMenuItem<int>(
             enabled: false,
             child: Text(context.tr('common.noNotifications')),
           ));
         } else {
           items.addAll(_items.take(8).map((n) {
             return PopupMenuItem<int>(
               value: n.id,
               child: Row(
                 crossAxisAlignment: CrossAxisAlignment.start,
                 children: [
                   Icon(n.dibaca ? Icons.notifications_none : Icons.notifications_active, size: 16, color: n.dibaca ? null : AppColors.primary),
                   const SizedBox(width: 8),
                   Expanded(
                     child: Column(
                       crossAxisAlignment: CrossAxisAlignment.start,
                       mainAxisSize: MainAxisSize.min,
                       children: [
                         Text(n.judul, style: TextStyle(fontWeight: n.dibaca ? FontWeight.w500 : FontWeight.w700, fontSize: 13)),
                         Text(n.isi, style: AppText.caption(context), maxLines: 2, overflow: TextOverflow.ellipsis),
                       ],
                     ),
                   ),
                 ],
               ),
             );
           }).toList());
         }
         return items;
       },
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          const Padding(
            padding: EdgeInsets.all(8),
            child: Icon(Icons.notifications_outlined, size: 20),
          ),
          if (_unread > 0)
            Positioned(
              right: 6,
              top: 6,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                decoration: BoxDecoration(color: AppColors.danger, borderRadius: AppRadius.rPill),
                child: Text('$_unread', style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w800)),
              ),
            ),
        ],
      ),
    );
  }
}

/// Utilitas kanan standar kedua shell: notifikasi + tema + bahasa + menu akun.
List<Widget> shellActions(BuildContext context, {String profileRoute = '/app/profile'}) => [
      NotificationBell(profileRoute: profileRoute),
      const ThemeToggle(),
      const LocaleToggle(),
      AccountMenu(profileRoute: profileRoute),
    ];

