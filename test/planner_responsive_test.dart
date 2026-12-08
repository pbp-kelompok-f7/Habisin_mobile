import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:habisin_mobile/features/planner/widgets/meal_card.dart';
import 'package:habisin_mobile/features/planner/widgets/week_summary.dart';
import 'package:habisin_mobile/main.dart';

Future<void> openPlanner(WidgetTester tester, Size size) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(const MyApp());
  await tester.tap(find.text('Rencana'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('phone can select a meal above the open search keyboard', (
    tester,
  ) async {
    const size = Size(390, 844);
    const keyboardHeight = 300.0;
    await openPlanner(tester, size);
    final cards = find.byType(MealCard);
    final summary = find.byType(WeekSummary);
    expect(
      tester.getRect(summary).top,
      greaterThan(tester.getRect(cards.last).bottom),
    );

    final addBreakfast = find.byTooltip('Tambah Sarapan');
    await tester.ensureVisible(addBreakfast);
    await tester.tap(addBreakfast);
    await tester.pumpAndSettle();

    final field = find.byType(TextField);
    await tester.tap(field);
    tester.view.viewInsets = const FakeViewPadding(bottom: keyboardHeight);
    await tester.enterText(field, 'bayam');
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpAndSettle();

    final recipe = find.text('Omelet Bayam Keju');
    expect(tester.testTextInput.isVisible, isTrue);
    expect(recipe.hitTestable(), findsOneWidget);
    expect(
      tester.getRect(recipe).bottom,
      lessThan(size.height - keyboardHeight),
    );
    await tester.tap(recipe);
    await tester.pump();
    final confirm = find.text('Tambahkan ke sarapan');
    expect(confirm.hitTestable(), findsOneWidget);
    expect(
      tester.getRect(confirm).bottom,
      lessThan(size.height - keyboardHeight),
    );
    await tester.tap(confirm);
    tester.view.resetViewInsets();
    await tester.pumpAndSettle();

    expect(find.descendant(of: cards.first, matching: recipe), findsOneWidget);
    expect(find.text('1 dari 21 waktu makan'), findsOneWidget);
  });

  testWidgets('tablet shows the weekly summary beside the meal slots', (
    tester,
  ) async {
    await openPlanner(tester, const Size(1024, 768));
    final cards = find.byType(MealCard);
    final summary = tester.getRect(find.byType(WeekSummary));
    expect(cards, findsNWidgets(3));
    for (final card in cards.evaluate()) {
      final bounds = tester.getRect(find.byWidget(card.widget));
      expect(bounds.right, lessThan(summary.left));
    }
    expect(tester.getRect(cards.first).top, closeTo(summary.top, 1));
    expect(find.text('Progres minggu ini').hitTestable(), findsOneWidget);
  });
}
