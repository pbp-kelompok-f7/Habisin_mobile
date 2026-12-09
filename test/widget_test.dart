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
      expect(find.text('Resep'), findsNWidgets(2));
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

  testWidgets('Home screen shows the Resep header without an app bar', (
    tester,
  ) async {
    await tester.pumpWidget(const MyApp());
    expect(find.byType(AppBar), findsNothing);
    expect(
      find.descendant(
        of: find.byType(ListView),
        matching: find.text('Resep'),
      ),
      findsOneWidget,
    );
    expect(find.byTooltip('Masuk'), findsOneWidget);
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
