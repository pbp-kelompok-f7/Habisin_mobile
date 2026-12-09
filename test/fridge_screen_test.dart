import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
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
