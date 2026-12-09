import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/material.dart';
import 'package:habisin_mobile/features/fridge/screens/fridge_screen.dart';
import 'package:habisin_mobile/features/auth/services/auth_service.dart';
import 'package:habisin_mobile/features/fridge/models/fridge_item.dart';
import 'package:habisin_mobile/features/fridge/services/fridge_service.dart';
import 'package:habisin_mobile/shared/widgets/screen_header.dart';

Widget wrap(Widget child) => MaterialApp(home: child);

Finder get sheetFields => find.descendant(
  of: find.byType(AddItemSheet),
  matching: find.byType(TextField),
);

Finder get addButton => find.descendant(
  of: find.byType(AddItemSheet),
  matching: find.widgetWithText(FilledButton, 'Add to Fridge'),
);

Future<void> addItem(
  WidgetTester tester,
  String name, {
  String qty = '1',
}) async {
  final fab = find.byType(FloatingActionButton);
  if (fab.evaluate().isNotEmpty) {
    await tester.tap(fab);
  } else {
    await tester.tap(find.text('Add to Fridge'));
  }
  await tester.pumpAndSettle();

  await tester.enterText(sheetFields.first, name);
  await tester.enterText(sheetFields.last, qty);
  await tester.ensureVisible(addButton);
  await tester.pump();
  await tester.tap(addButton);
  await tester.pumpAndSettle();
}

void main() {
  setUp(() async {
    AuthService.instance.token = null;
    AuthService.instance.profile = null;
    final fridge = FridgeService.instance;
    for (final space in FridgeSpace.values) {
      for (final item in fridge.itemsIn(space)) {
        await fridge.remove(item.id);
      }
    }
  });

  group('FridgeScreen', () {
    testWidgets('menampilkan empty state saat belum ada item', (tester) async {
      await tester.pumpWidget(wrap(const FridgeScreen()));

      expect(find.text('Your fridge is empty'), findsOneWidget);
      expect(find.text('Add to Fridge'), findsOneWidget);
      expect(find.byType(FloatingActionButton), findsNothing);
    });

    testWidgets('header menampilkan judul Kulkas dan tombol masuk', (
      tester,
    ) async {
      await tester.pumpWidget(wrap(const FridgeScreen()));
      expect(
        find.descendant(
          of: find.byType(ScreenHeader),
          matching: find.text('Fridge'),
        ),
        findsOneWidget,
      );
      expect(find.byTooltip('Log in'), findsOneWidget);
      expect(find.byType(AppBar), findsNothing);
    });

    testWidgets('bisa menambah item lewat bottom sheet', (tester) async {
      await tester.pumpWidget(wrap(const FridgeScreen()));

      await addItem(tester, 'Susu', qty: '2');

      expect(find.text('Susu'), findsOneWidget);
      expect(find.text('2 pcs'), findsOneWidget);
      expect(find.byType(FloatingActionButton), findsOneWidget);
    });

    testWidgets('pencarian memfilter item', (tester) async {
      await tester.pumpWidget(wrap(const FridgeScreen()));
      await addItem(tester, 'Susu');
      await addItem(tester, 'Telur');

      await tester.enterText(find.byType(TextField), 'tel');
      await tester.pump();

      expect(find.text('Telur'), findsOneWidget);
      expect(find.text('Susu'), findsNothing);

      await tester.enterText(find.byType(TextField), 'xyz');
      await tester.pump();
      expect(find.text('No ingredient matches "xyz".'), findsOneWidget);
    });

    testWidgets('tombol hapus menghapus item dan Undo mengembalikannya', (
      tester,
    ) async {
      await tester.pumpWidget(wrap(const FridgeScreen()));
      await addItem(tester, 'Susu');

      await tester.tap(find.byTooltip('Remove Susu'));
      await tester.pumpAndSettle();

      expect(find.text('Susu'), findsNothing);
      expect(find.text('Your fridge is empty'), findsOneWidget);
      await tester.tap(find.text('Undo'));
      await tester.pumpAndSettle();
      expect(find.text('Susu'), findsOneWidget);
    });
  });

  group('AddItemSheet validasi', () {
    testWidgets('nama kosong ditolak', (tester) async {
      await tester.pumpWidget(
        wrap(const Scaffold(body: AddItemSheet(space: FridgeSpace.fridge))),
      );

      expect(tester.widget<FilledButton>(addButton).enabled, isFalse);
      await tester.enterText(sheetFields.first, 'Apel');
      await tester.pump();
      expect(tester.widget<FilledButton>(addButton).enabled, isTrue);
      await tester.enterText(sheetFields.first, '  ');
      await tester.pump();
      expect(tester.widget<FilledButton>(addButton).enabled, isFalse);
    });

    testWidgets('jumlah 0 atau bukan angka ditolak', (tester) async {
      await tester.pumpWidget(
        wrap(const Scaffold(body: AddItemSheet(space: FridgeSpace.fridge))),
      );

      await tester.enterText(sheetFields.first, 'Apel');
      for (final invalid in ['0', 'abc']) {
        await tester.enterText(sheetFields.last, invalid);
        await tester.pump();
        expect(tester.widget<FilledButton>(addButton).enabled, isFalse);
      }
      await tester.enterText(sheetFields.last, '2');
      await tester.pump();
      expect(tester.widget<FilledButton>(addButton).enabled, isTrue);
    });
  });
}
