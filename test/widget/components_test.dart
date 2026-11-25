import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:learning_flutter/core/constants.dart';
import 'package:learning_flutter/core/theme.dart';
import 'package:learning_flutter/shared/widgets/components.dart';

Future<void> pumpApp(WidgetTester tester, Widget child) async {
  await tester.pumpWidget(MaterialApp(
    theme: AppTheme.light(),
    home: Scaffold(body: child),
  ));
}

void main() {
  testWidgets('StatusBadge menampilkan label status', (tester) async {
    await pumpApp(tester, const StatusBadge(status: AppConstants.statusProses));
    expect(find.text(AppConstants.statusProses), findsOneWidget);
  });

  testWidgets('StatusBadge untuk status selesai juga tampil', (tester) async {
    await pumpApp(tester, const StatusBadge(status: AppConstants.statusSelesai));
    expect(find.text(AppConstants.statusSelesai), findsOneWidget);
  });

  testWidgets('StatCard menampilkan label dan nilai', (tester) async {
    await pumpApp(
      tester,
      const SizedBox(
        width: 360,
        child: StatCard(
          label: 'Total Aduan',
          value: '42',
          color: Color(0xFF2563EB),
          hint: '+3 hari ini',
        ),
      ),
    );
    expect(find.text('42'), findsOneWidget);
    expect(find.text('Total Aduan'), findsOneWidget);
    expect(find.text('+3 hari ini'), findsOneWidget);
  });

  testWidgets('EmptyState menampilkan judul, subtitle, dan aksi', (tester) async {
    await pumpApp(
      tester,
      const EmptyState(
        title: 'Belum ada aduan',
        subtitle: 'Aduan pertamamu akan muncul di sini',
        action: Text('Buat Aduan'),
      ),
    );
    expect(find.text('Belum ada aduan'), findsOneWidget);
    expect(find.text('Aduan pertamamu akan muncul di sini'), findsOneWidget);
    expect(find.text('Buat Aduan'), findsOneWidget);
  });

  testWidgets('LoadingSkeleton merender sejumlah baris', (tester) async {
    await pumpApp(tester, const LoadingSkeleton(lines: 4));
    expect(find.byType(LoadingSkeleton), findsOneWidget);
  });
}
