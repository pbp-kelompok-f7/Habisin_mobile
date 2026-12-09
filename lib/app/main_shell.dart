import 'package:flutter/material.dart';
import 'package:habisin_mobile/features/auth/services/auth_service.dart';
import 'package:habisin_mobile/features/bookmarks/models/bookmarks_store.dart';
import 'package:habisin_mobile/features/bookmarks/screens/bookmarks_screen.dart';
import 'package:habisin_mobile/features/discovery/services/discovery_api.dart';
import 'package:habisin_mobile/features/fridge/screens/fridge_screen.dart';
import 'package:habisin_mobile/features/planner/models/weekly_plan.dart';
import 'package:habisin_mobile/features/home/home_screen.dart';
import 'package:habisin_mobile/features/planner/screens/planner_screen.dart';
import 'package:habisin_mobile/features/saved_meals/screens/saved_meals_page.dart';
import 'package:habisin_mobile/shared/models/recipe.dart';

const _fridgeTab = 0;
const _recipesTab = 2;
const _plannerTab = 3;
const _savedMealsTab = 4;

class MainShell extends StatefulWidget {
  const MainShell({super.key, this.discoveryApi});

  final DiscoveryApi? discoveryApi;

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  final weeks = <DateTime, WeeklyPlan>{};
  final bookmarks = BookmarksStore.connected();
  final recipeToSchedule = ValueNotifier<MealRecipe?>(null);
  final _navigatorKeys = List.generate(5, (_) => GlobalKey<NavigatorState>());
  int tab = _recipesTab;

  @override
  void initState() {
    super.initState();
    AuthService.instance.addListener(cancelScheduling);
  }

  @override
  void dispose() {
    AuthService.instance.removeListener(cancelScheduling);
    bookmarks.dispose();
    recipeToSchedule.dispose();
    super.dispose();
  }

  void cancelScheduling() => recipeToSchedule.value = null;

  void openPlannerFor(MealRecipe recipe) {
    _navigatorKeys[_plannerTab].currentState?.popUntil(
      (route) => route.isFirst,
    );
    recipeToSchedule.value = recipe;
    setState(() => tab = _plannerTab);
  }

  Widget tabNavigator(int index, Widget root) {
    final key = _navigatorKeys[index];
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
    return Scaffold(
      body: IndexedStack(
        index: tab,
        children: [
          tabNavigator(0, const FridgeScreen()),
          tabNavigator(1, BookmarksScreen(store: bookmarks)),
          tabNavigator(
            2,
            MyHomePage(
              bookmarks: bookmarks,
              api: widget.discoveryApi,
              onOpenFridge: () => setState(() => tab = _fridgeTab),
              onPlanRecipe: openPlannerFor,
              onOpenSavedMeals: () => setState(() => tab = _savedMealsTab),
            ),
          ),
          tabNavigator(
            _plannerTab,
            ValueListenableBuilder<MealRecipe?>(
              valueListenable: recipeToSchedule,
              builder: (context, recipe, _) => PlannerScreen(
                weeks: weeks,
                recipeToSchedule: recipe,
                onFinishScheduling: cancelScheduling,
              ),
            ),
          ),
          tabNavigator(4, const SavedMealsPage()),
        ],
      ),
      bottomNavigationBar: DecoratedBox(
        decoration: const BoxDecoration(
          border: Border(top: BorderSide(color: Color(0xFFD9D2C7))),
        ),
        child: Padding(
          padding: const EdgeInsets.only(top: 1),
          child: NavigationBar(
            height: 64,
            selectedIndex: tab,
            onDestinationSelected: (index) {
              if (index == 1) bookmarks.load(refresh: true);
              if (index != _plannerTab) cancelScheduling();
              setState(() => tab = index);
            },
            backgroundColor: const Color(0xFFF8EDDD),
            elevation: 0,
            indicatorColor: Colors.transparent,
            labelTextStyle: WidgetStateProperty.resolveWith(
              (states) => TextStyle(
                fontSize: 11,
                fontWeight: states.contains(WidgetState.selected)
                    ? FontWeight.w700
                    : FontWeight.w500,
                color: const Color(0xFF304B3D),
              ),
            ),
            destinations: [
              for (final (icon, label) in [
                (Icons.kitchen_outlined, 'Fridge'),
                (Icons.bookmark_border, 'Bookmarks'),
                (Icons.rice_bowl_outlined, 'Recipes'),
                (Icons.calendar_month_outlined, 'Planner'),
                (Icons.assignment_turned_in_outlined, 'Saved Meals'),
              ])
                NavigationDestination(
                  icon: Icon(icon, size: 22, color: colors.onSurfaceVariant),
                  selectedIcon: Container(
                    width: 56,
                    height: 28,
                    alignment: Alignment.center,
                    decoration: const ShapeDecoration(
                      color: Color(0xFF304B3D),
                      shape: StadiumBorder(),
                    ),
                    child: Icon(icon, size: 22, color: colors.onPrimary),
                  ),
                  label: label,
                ),
            ],
          ),
        ),
      ),
    );
  }
}
