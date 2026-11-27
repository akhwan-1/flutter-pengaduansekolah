import 'package:material_ui/material_ui.dart';
import '../../core/l10n/l10n.dart';

/// Pemilih bahasa (ID/EN) untuk top bar & landing.
class LocaleToggle extends StatelessWidget {
  final bool filled;
  final bool showLabel;
  const LocaleToggle({super.key, this.filled = false, this.showLabel = false});

  @override
  Widget build(BuildContext context) {
    final c = LocaleController.instance;
    return ListenableBuilder(
      listenable: c,
      builder: (context, _) {
        final isEn = c.isEn;
        final l = L10n(c.code);
        final tooltip = l('util.language');

        if (showLabel) {
          return TextButton.icon(
            onPressed: () => c.toggle(),
            icon: const Icon(Icons.translate_rounded, size: 18),
            label: Text(isEn ? 'EN' : 'ID'),
          );
        }
        if (filled) {
          return IconButton.filledTonal(
            onPressed: () => c.toggle(),
            tooltip: tooltip,
            icon: const Icon(Icons.translate_rounded, size: 20),
          );
        }
        return IconButton(
          onPressed: () => c.toggle(),
          tooltip: tooltip,
          icon: Text(
            isEn ? 'EN' : 'ID',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w800,
              color: Theme.of(context).colorScheme.onSurface,
            ),
          ),
        );
      },
    );
  }
}
