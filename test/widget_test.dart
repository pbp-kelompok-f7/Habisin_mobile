import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:habisin_mobile/main.dart';

void main() {
  testWidgets(
    'Plan breakfast, browse another week, then change and remove it',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(430, 950));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      Future<void> tap(Finder target) async {
        await tester.ensureVisible(target);
        await tester.pumpAndSettle();
        await tester.tap(target);
        await tester.pumpAndSettle();
      }

      await tester.pumpWidget(const MyApp());
      expect(find.text('Habisin'), findsOneWidget);
      await tap(find.text('Rencana'));
      expect(find.byType(BackButton), findsNothing);
      await tap(find.text('Sen'));
      await tap(find.byTooltip('Tambah Sarapan'));
      expect(find.byTooltip('Tutup pilihan resep'), findsOneWidget);
      final confirmation = find.widgetWithText(
        FilledButton,
        'Tambahkan ke sarapan',
      );
      expect(tester.widget<FilledButton>(confirmation).onPressed, isNull);

      await tester.enterText(find.byType(TextField), 'bayam');
      await tester.pump(const Duration(milliseconds: 180));
      await tester.pumpAndSettle();
      expect(find.text('Sup Ayam Wortel Kentang'), findsNothing);
      await tap(find.text('Omelet Bayam Keju'));
      await tap(confirmation);
      expect(find.text('Omelet Bayam Keju'), findsOneWidget);
      expect(find.text('1 dari 21 waktu makan'), findsOneWidget);
      expect(find.text('bayam'), findsOneWidget);

      await tap(find.byTooltip('Minggu berikutnya'));
      expect(find.text('0 dari 21 waktu makan'), findsOneWidget);
      expect(find.text('Omelet Bayam Keju'), findsNothing);
      await tap(find.byTooltip('Minggu sebelumnya'));
      await tap(find.text('Sen'));
      expect(find.text('Omelet Bayam Keju'), findsOneWidget);

      await tap(find.byTooltip('Ganti Sarapan'));
      await tap(find.text('Nasi Goreng Sisa Sayur'));
      await tap(confirmation);
      expect(find.text('Nasi Goreng Sisa Sayur'), findsOneWidget);
      expect(find.text('1 dari 21 waktu makan'), findsOneWidget);
      expect(find.text('bayam'), findsNothing);
      await tap(find.byTooltip('Hapus Sarapan'));
      expect(find.byTooltip('Tambah Sarapan'), findsOneWidget);
      expect(find.text('0 dari 21 waktu makan'), findsOneWidget);
      expect(find.text('Nasi Goreng Sisa Sayur'), findsNothing);
    },
  );

  testWidgets('Home screen shows the Habisin top bar without a drawer', (
    tester,
  ) async {
    await tester.pumpWidget(const MyApp());
    expect(
      find.descendant(of: find.byType(AppBar), matching: find.text('Habisin')),
      findsOneWidget,
    );
    expect(find.text('Selamat Datang!'), findsOneWidget);
    expect(find.byTooltip('Open navigation menu'), findsNothing);
    expect(find.byType(Drawer), findsNothing);
  });

  testWidgets('Fridge tab opens the fridge screen', (tester) async {
    await tester.pumpWidget(const MyApp());
    await tester.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text('Kulkas'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Your fridge is empty'), findsOneWidget);
    expect(find.byType(NavigationBar), findsOneWidget);
  });
}
