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
      expect(find.text('Recipes'), findsNWidgets(2));
      await tap(find.text('Planner'));
      expect(find.byType(BackButton), findsNothing);
      await tap(find.text('Mon'));
      await tap(find.byTooltip('Add Breakfast'));
      expect(find.byTooltip('Close recipe picker'), findsOneWidget);
      final confirmation = find.widgetWithText(
        FilledButton,
        'Add to breakfast',
      );
      expect(tester.widget<FilledButton>(confirmation).onPressed, isNull);

      await tester.enterText(find.byType(TextField), 'spinach');
      await tester.pump(const Duration(milliseconds: 180));
      await tester.pumpAndSettle();
      expect(find.text('Chicken Carrot Potato Soup'), findsNothing);
      await tap(find.text('Spinach Cheese Omelet'));
      await tap(confirmation);
      expect(find.text('Spinach Cheese Omelet'), findsOneWidget);
      expect(find.text('1 of 21 meals'), findsOneWidget);
      expect(find.text('bayam'), findsOneWidget);

      await tap(find.byTooltip('Next week'));
      expect(find.text('0 of 21 meals'), findsOneWidget);
      expect(find.text('Spinach Cheese Omelet'), findsNothing);
      await tap(find.byTooltip('Previous week'));
      await tap(find.text('Mon'));
      expect(find.text('Spinach Cheese Omelet'), findsOneWidget);

      await tap(find.byTooltip('Replace Breakfast'));
      await tap(find.text('Leftover Veggie Fried Rice'));
      await tap(confirmation);
      expect(find.text('Leftover Veggie Fried Rice'), findsOneWidget);
      expect(find.text('1 of 21 meals'), findsOneWidget);
      expect(find.text('bayam'), findsNothing);
      await tap(find.byTooltip('Remove Breakfast'));
      expect(find.byTooltip('Add Breakfast'), findsOneWidget);
      expect(find.text('0 of 21 meals'), findsOneWidget);
      expect(find.text('Leftover Veggie Fried Rice'), findsNothing);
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
        matching: find.text('Recipes'),
      ),
      findsOneWidget,
    );
    expect(find.byTooltip('Log in'), findsOneWidget);
    expect(find.byTooltip('Open navigation menu'), findsNothing);
    expect(find.byType(Drawer), findsNothing);
  });

  testWidgets('Fridge tab opens the fridge screen', (tester) async {
    await tester.pumpWidget(const MyApp());
    await tester.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text('Fridge'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Your fridge is empty'), findsOneWidget);
    expect(find.byType(NavigationBar), findsOneWidget);
  });
}
