import 'package:material_ui/material_ui.dart';
import '../../core/theme.dart';

/// Variasi visual mark aplikasi.
enum LogoTone {
  /// Gradien indigo → cyan untuk permukaan terang/gelap netral.
  brand,

  /// Glyph putih polos, dipakai di atas sidebar bergradien.
  white,

  /// Gradien slate untuk panel admin.
  admin,
}

/// Ikon merek aplikasi: gelembung laporan berisi centang.
///
/// Digambar sepenuhnya dengan [CustomPainter] sehingga tetap tajam di semua
/// ukuran tanpa perlu file aset.
class LogoMark extends StatelessWidget {
  final double size;
  final LogoTone tone;

  /// Latar penuh tanpa sudut membulat (untuk ikon maskable / PWA).
  final bool fullBleed;

  const LogoMark({
    super.key,
    this.size = 32,
    this.tone = LogoTone.brand,
    this.fullBleed = false,
  });

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: CustomPaint(
        size: Size.square(size),
        painter: _LogoPainter(tone, fullBleed),
      ),
    );
  }
}

/// Mark + wordmark, dipakai di sidebar, top bar, landing, auth, dan footer.
class AppLogo extends StatelessWidget {
  final double markSize;
  final LogoTone tone;
  final String label;
  final String? tagline;
  final Color? textColor;
  final Color? taglineColor;
  final double spacing;

  const AppLogo({
    super.key,
    this.markSize = 32,
    this.tone = LogoTone.brand,
    this.label = 'Pengaduan Sekolah',
    this.tagline,
    this.textColor,
    this.taglineColor,
    this.spacing = 10,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final effectiveTextColor = textColor ?? (isDark ? Colors.white : const Color(0xFF0F172A));
    final taglineStyle = Theme.of(context).textTheme.bodySmall;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        LogoMark(size: markSize, tone: tone),
        SizedBox(width: spacing),
        Flexible(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                   color: effectiveTextColor,
                  fontWeight: FontWeight.w800,
                  fontSize: markSize * 0.52,
                  height: 1.15,
                  letterSpacing: -0.3,
                ),
              ),
              if (tagline != null)
                Text(
                  tagline!,
                  overflow: TextOverflow.ellipsis,
                  style: (taglineStyle ?? const TextStyle()).copyWith(
                    color: taglineColor ?? AppColors.textMutedLight,
                    fontSize: markSize * 0.36,
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _LogoPainter extends CustomPainter {
  final LogoTone tone;
  final bool fullBleed;
  const _LogoPainter(this.tone, this.fullBleed);

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.shortestSide;
    final box = Offset.zero & Size.square(s);

    if (tone != LogoTone.white) {
      final radius = fullBleed ? Radius.zero : Radius.circular(s * 0.24);
      final rrect = RRect.fromRectAndRadius(box, radius);
      final bg = Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF2563EB), Color(0xFF1D4ED8), Color(0xFF1E40AF)],
        ).createShader(box);
      if (tone == LogoTone.admin) {
        bg.shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF475569), Color(0xFF1E293B), Color(0xFF0F172A)],
        ).createShader(box);
      }
      canvas.drawRRect(rrect, bg);
      // kilau halus di sepertiga atas agar terasa "produk", bukan kotak datar
      final gloss = Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Colors.white.withValues(alpha: 0.18), Colors.white.withValues(alpha: 0)],
        ).createShader(Rect.fromLTWH(0, 0, s, s * 0.55));
      canvas.drawRRect(rrect, gloss);
    }

    // Skala glyph agar aman di dalam zona aman ikon maskable (80%).
    final k = fullBleed ? 0.78 : 1.0;
    final c = Offset(s / 2, s / 2);
    canvas.save();
    canvas.translate(c.dx, c.dy);
    canvas.scale(k);
    canvas.translate(-c.dx, -c.dy);

    // Gelembung percakapan
    final bubble = RRect.fromRectAndRadius(
      Rect.fromLTWH(s * 0.15, s * 0.17, s * 0.70, s * 0.47),
      Radius.circular(s * 0.13),
    );
    // Ekor menyatu dengan tepi bawah gelembung (tanpa sambungan terlihat).
    final tail = Path()
      ..moveTo(s * 0.30, s * 0.64)
      ..lineTo(s * 0.50, s * 0.64)
      ..lineTo(s * 0.26, s * 0.82)
      ..close();
    final bubblePath = Path()
      ..addRRect(bubble)
      ..addPath(tail, Offset.zero);
    canvas.drawPath(
      bubblePath,
      Paint()..color = const Color(0xFFFFFFFF),
    );

    // Centang di dalam gelembung
    final check = Path()
      ..moveTo(s * 0.33, s * 0.41)
      ..lineTo(s * 0.45, s * 0.53)
      ..lineTo(s * 0.69, s * 0.27);
    canvas.drawPath(
      check,
      Paint()
        ..color = tone == LogoTone.admin
            ? const Color(0xFF22D3EE)
            : const Color(0xFF1D4ED8)
        ..style = PaintingStyle.stroke
        ..strokeWidth = s * 0.075
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(_LogoPainter old) => old.tone != tone || old.fullBleed != fullBleed;
}
