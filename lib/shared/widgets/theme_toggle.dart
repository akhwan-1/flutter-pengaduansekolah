import 'package:material_ui/material_ui.dart';
import '../../core/theme.dart';

/// Tombol ganti mode terang/gelap yang bisa dipasang di mana pun.
class ThemeToggle extends StatelessWidget {
  final bool filled;
  final String? tooltip;

  const ThemeToggle({super.key, this.filled = false, this.tooltip});

  @override
  Widget build(BuildContext context) {
    final controller = ThemeController.instance;
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final isDark = Theme.of(context).brightness == Brightness.dark;
        final icon = isDark ? Icons.light_mode_rounded : Icons.dark_mode_rounded;
        final label = tooltip ?? (isDark ? 'Mode terang' : 'Mode gelap');
        final child = Icon(icon, size: 20);

        if (filled) {
          return IconButton.filledTonal(
            onPressed: () => controller.set(isDark ? ThemeMode.light : ThemeMode.dark),
            tooltip: label,
            icon: child,
          );
        }
        return IconButton(
          onPressed: () => controller.set(isDark ? ThemeMode.light : ThemeMode.dark),
          tooltip: label,
          icon: child,
        );
      },
    );
  }
}
