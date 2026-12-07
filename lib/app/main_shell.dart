import 'package:flutter/material.dart';
import 'package:habisin_mobile/features/fridge/screens/fridge_screen.dart';
import 'package:habisin_mobile/features/planner/models/weekly_plan.dart';
import 'package:habisin_mobile/features/home/home_screen.dart';
import 'package:habisin_mobile/features/planner/screens/planner_screen.dart';
import 'package:habisin_mobile/features/saved_meals/screens/saved_meals_page.dart';

const _fridgeTab = 0;
const _recipesTab = 2;
const _plannerTab = 3;
const _savedMealsTab = 4;

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  final weeks = <DateTime, WeeklyPlan>{};
  final _homeKey = GlobalKey<NavigatorState>();
  final _plannerKey = GlobalKey<NavigatorState>();
  final _savedMealsKey = GlobalKey<NavigatorState>();
  final _fridgeKey = GlobalKey<NavigatorState>();
  int tab = _recipesTab;

  void selectTab(int index) {
    setState(() {
      if (index == _fridgeTab ||
          index == _recipesTab ||
          index == _savedMealsTab) {
        tab = index;
      } else {
        tab = _plannerTab;
      }
    });
  }

  Widget tabNavigator(GlobalKey<NavigatorState> key, Widget root) {
    return NavigatorPopHandler(
      onPopWithResult: (_) => key.currentState!.maybePop(),
      child: Navigator(
        key: key,
        onGenerateRoute: (_) => MaterialPageRoute(builder: (_) => root),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final stackIndex = switch (tab) {
      _recipesTab => 0,
      _savedMealsTab => 2,
      _fridgeTab => 3,
      _ => 1,
    };

    return Scaffold(
      body: IndexedStack(
        index: stackIndex,
        children: [
          tabNavigator(_homeKey, const MyHomePage()),
          tabNavigator(_plannerKey, PlannerScreen(weeks: weeks)),
          tabNavigator(_savedMealsKey, const SavedMealsPage()),
          tabNavigator(_fridgeKey, const FridgeScreen()),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: tab,
        onDestinationSelected: selectTab,
        backgroundColor: colors.surface,
        indicatorColor: colors.primary,
        destinations: [
          for (final (icon, label) in [
            (Icons.kitchen_outlined, 'Fridge'),
            (Icons.bookmark_border, 'Bookmarks'),
            (Icons.rice_bowl_outlined, 'Recipes'),
            (Icons.calendar_month_outlined, 'Planner'),
            (Icons.assignment_turned_in_outlined, 'Saved Meals'),
          ])
            NavigationDestination(
              icon: Icon(icon),
              selectedIcon: Icon(icon, color: colors.onPrimary),
              label: label,
            ),
        ],
      ),
    );
  }
}