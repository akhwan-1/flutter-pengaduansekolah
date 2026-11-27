import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:learning_flutter/shared/widgets/logo.dart';

/// Generator ikon PWA/favicon dari [LogoMark].
///
/// Jalankan sekali bila logo berubah:
/// `flutter test test/generate_icons_test.dart --dart-define=GENERATE_ICONS=true`
const bool _enabled = String.fromEnvironment('GENERATE_ICONS') == 'true';

const _icons = <(int, String, bool)>[
  (64, 'web/favicon.png', false),
  (192, 'web/icons/Icon-192.png', false),
  (512, 'web/icons/Icon-512.png', false),
  (192, 'web/icons/Icon-maskable-192.png', true),
  (512, 'web/icons/Icon-maskable-512.png', true),
];

Future<void> _writeIcon(WidgetTester tester, int px, String path, bool maskable) async {
  final key = UniqueKey();
  await tester.pumpWidget(
    Center(
      child: RepaintBoundary(
        key: key,
        child: LogoMark(size: px.toDouble(), tone: LogoTone.brand, fullBleed: maskable),
      ),
    ),
  );
  await tester.pump();

  final boundary = tester.renderObject<RenderRepaintBoundary>(find.byKey(key));
  expect(boundary.size.width, px.toDouble(), reason: 'lebar render $path');

  final bytes = await tester.runAsync(() async {
    final image = await boundary.toImage(pixelRatio: 1);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    return data!.buffer.asUint8List();
  });
  File(path)
    ..createSync(recursive: true)
    ..writeAsBytesSync(bytes!);
  debugPrint('icon -> $path (${File(path).lengthSync()} bytes)');
}

void main() {
  testWidgets('generate ikon PWA & favicon', (tester) async {
    if (!_enabled) return;
    for (final (px, path, maskable) in _icons) {
      await _writeIcon(tester, px, path, maskable);
    }
  }, skip: !_enabled, timeout: const Timeout(Duration(minutes: 3)));
}
