import 'package:flutter/material.dart';
import 'package:habisin_mobile/features/auth/screens/login_screen.dart';
import 'package:habisin_mobile/features/auth/services/auth_service.dart';
import 'package:habisin_mobile/features/planner/models/weekly_plan.dart';
import 'package:habisin_mobile/features/planner/screens/recipe_picker.dart';
import 'package:habisin_mobile/features/planner/services/planner_api.dart';
import 'package:habisin_mobile/features/planner/services/recipe_catalog.dart';
import 'package:habisin_mobile/features/planner/widgets/meal_card.dart';
import 'package:habisin_mobile/features/planner/widgets/week_strip.dart';
import 'package:habisin_mobile/features/planner/widgets/week_summary.dart';
import 'package:habisin_mobile/shared/config/api_config.dart';
import 'package:habisin_mobile/shared/models/recipe.dart';

class PlannerScreen extends StatefulWidget {
  const PlannerScreen({
    super.key,
    required this.weeks,
    this.recipeToSchedule,
    this.onFinishScheduling,
  });

  // Guest plans belong to the current app session.
  final Map<DateTime, WeeklyPlan> weeks;
  final MealRecipe? recipeToSchedule;
  final VoidCallback? onFinishScheduling;

  @override
  State<PlannerScreen> createState() => _PlannerScreenState();
}

class _PlannerScreenState extends State<PlannerScreen> {
  final auth = AuthService.instance;
  final api = PlannerApi();
  final scroll = ScrollController();
  late DateTime monday;
  late int day;
  List<MealRecipe> recipes = sampleRecipes;
  WeeklyPlan? remoteWeek;
  PlannerApiException? weekError;
  bool fetchingWeek = false;
  bool saving = false;
  bool fetchingCatalog = false;
  bool catalogFailed = false;
  bool catalogFromCache = false;
  int weekRequest = 0;
  int catalogRequest = 0;
  ScaffoldFeatureController<SnackBar, SnackBarClosedReason>? mealFeedback;

  WeeklyPlan? get plan => auth.isLoggedIn
      ? remoteWeek
      : widget.weeks.putIfAbsent(monday, WeeklyPlan.new);

  @override
  void initState() {
    super.initState();
    final today = DateTime.now();
    day = today.weekday - 1;
    monday = dayOffset(today, -day);
    auth.addListener(sessionChanged);
    sessionChanged();
  }

  @override
  void didUpdateWidget(PlannerScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.recipeToSchedule != null &&
        widget.recipeToSchedule != oldWidget.recipeToSchedule) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && scroll.hasClients) scroll.jumpTo(0);
      });
    }
  }

  @override
  void dispose() {
    auth.removeListener(sessionChanged);
    scroll.dispose();
    super.dispose();
  }

  void sessionChanged() {
    // Ignore pending responses belonging to the previous account.
    dismissMealFeedback();
    weekRequest++;
    catalogRequest++;
    setState(() {
      remoteWeek = null;
      weekError = null;
      fetchingWeek = false;
      saving = false;
      fetchingCatalog = false;
      catalogFailed = false;
      catalogFromCache = false;
      recipes = auth.isLoggedIn ? [] : sampleRecipes;
    });
    if (auth.isLoggedIn || ApiConfig.configuredBaseUrl.trim().isNotEmpty) {
      loadCatalog();
    }
    if (auth.isLoggedIn) loadWeek();
  }

  Future<void> loadCatalog() async {
    final request = ++catalogRequest;
    setState(() {
      fetchingCatalog = true;
      catalogFailed = false;
    });
    try {
      final result = await loadPlannerCatalog();
      if (mounted && request == catalogRequest) {
        setState(() {
          recipes = result.recipes;
          catalogFromCache = result.fromCache;
        });
      }
    } on Exception {
      if (mounted && request == catalogRequest) {
        setState(() {
          catalogFailed = true;
          catalogFromCache = false;
          recipes = auth.isLoggedIn ? [] : sampleRecipes;
        });
      }
    } finally {
      if (mounted && request == catalogRequest) {
        setState(() => fetchingCatalog = false);
      }
    }
  }

  Future<void> loadWeek() async {
    dismissMealFeedback();
    final request = ++weekRequest;
    setState(() {
      fetchingWeek = true;
      weekError = null;
    });
    try {
      final result = await api.loadWeek(monday);
      if (mounted && request == weekRequest) {
        setState(() => remoteWeek = result);
      }
    } on PlannerApiException catch (error) {
      if (mounted && request == weekRequest) setState(() => weekError = error);
    } finally {
      if (mounted && request == weekRequest) {
        setState(() => fetchingWeek = false);
      }
    }
  }

  void changeWeek(int direction) {
    dismissMealFeedback();
    weekRequest++;
    setState(() {
      monday = dayOffset(monday, 7 * direction);
      remoteWeek = null;
      weekError = null;
    });
    if (auth.isLoggedIn) loadWeek();
  }

  Future<void> scheduleRecipe(MealSlot slot, MealRecipe incoming) async {
    final request = weekRequest;
    final selectedDay = day;
    final previous = plan?.mealFor(selectedDay, slot);
    if (previous != null) {
      final replace = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          scrollable: true,
          title: const Text('Ganti menu?'),
          content: Text(
            '${dayNames[selectedDay]}, ${shortDate(dayOffset(monday, selectedDay))} · ${slot.label}\n'
            'Ganti ${previous.name} dengan ${incoming.name}?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Ganti menu'),
            ),
          ],
        ),
      );
      if (!mounted ||
          replace != true ||
          request != weekRequest ||
          widget.recipeToSchedule != incoming) {
        return;
      }
    }
    final saved = await saveSelection(selectedDay, slot, incoming);
    if (mounted && saved && widget.recipeToSchedule == incoming) {
      widget.onFinishScheduling?.call();
    }
  }

  Future<bool> saveSelection(
    int selectedDay,
    MealSlot slot,
    MealRecipe recipe,
  ) async {
    final empty = plan?.mealFor(selectedDay, slot) == null;
    if (!await updateMeal(selectedDay, slot, recipe) || !mounted) return false;
    final savedWeek = monday;
    final version = weekRequest;
    final stored = plan?.mealFor(selectedDay, slot);
    dismissMealFeedback();
    final feedback = ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: const Color(0xFF103D32),
        behavior: SnackBarBehavior.floating,
        content: Row(
          children: [
            const Icon(Icons.check_circle, color: Color(0xFFFFBE65), size: 22),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                '${recipe.name} ditambahkan ke ${slot.label.toLowerCase()} hari ${dayNames[selectedDay]}.',
                style: const TextStyle(color: Colors.white),
              ),
            ),
          ],
        ),
        action: empty && stored != null
            ? SnackBarAction(
                label: 'Urungkan',
                textColor: const Color(0xFFFFBE65),
                onPressed: () {
                  if (mounted &&
                      version == weekRequest &&
                      monday == savedWeek &&
                      day == selectedDay &&
                      identical(plan?.mealFor(selectedDay, slot), stored)) {
                    updateMeal(selectedDay, slot, null);
                  }
                },
              )
            : null,
      ),
    );
    mealFeedback = feedback;
    feedback.closed.then((_) {
      if (identical(mealFeedback, feedback)) mealFeedback = null;
    });
    return true;
  }

  void dismissMealFeedback() {
    mealFeedback?.close();
    mealFeedback = null;
  }

  Future<void> chooseMeal(MealSlot slot) async {
    final incoming = widget.recipeToSchedule;
    if (incoming != null) {
      await scheduleRecipe(slot, incoming);
      return;
    }
    final request = weekRequest;
    final selectedDay = day;
    final recipe = await RecipePicker.showForSlot(
      context,
      recipes: recipes,
      dayLabel:
          '${dayNames[selectedDay].substring(0, 3)}, ${shortDate(dayOffset(monday, selectedDay))}',
      slotLabel: slot.label,
    );
    if (!mounted || recipe == null || request != weekRequest) return;
    await saveSelection(selectedDay, slot, recipe);
  }

  Future<bool> updateMeal(
    int selectedDay,
    MealSlot slot,
    MealRecipe? recipe,
  ) async {
    dismissMealFeedback();
    if (!auth.isLoggedIn) {
      weekRequest++;
      setState(() {
        final guestWeek = widget.weeks.putIfAbsent(monday, WeeklyPlan.new);
        if (recipe == null) {
          guestWeek.remove(selectedDay, slot);
        } else {
          guestWeek.assign(selectedDay, slot, recipe);
        }
      });
      return true;
    }
    if (saving || fetchingWeek || weekError != null || remoteWeek == null) {
      return false;
    }
    final request = ++weekRequest;
    final date = dayOffset(monday, selectedDay);
    setState(() => saving = true);
    try {
      final result = recipe == null
          ? await api.removeMeal(date, slot)
          : await api.setMeal(date, slot, recipe);
      if (mounted && request == weekRequest) {
        setState(() => remoteWeek = result);
        return true;
      }
    } on PlannerApiException catch (error) {
      if (mounted && request == weekRequest) setState(() => weekError = error);
    } finally {
      if (mounted && request == weekRequest) setState(() => saving = false);
    }
    return false;
  }

  Future<void> signIn() async {
    final token = auth.token;
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => const LoginScreen(returnOnSuccess: true),
      ),
    );
    // Django may reissue the same token when signing in again.
    if (mounted && token != null && token == auth.token && weekError != null) {
      loadWeek();
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme.copyWith(
      surface: const Color(0xFFF8EDDD),
      primary: const Color(0xFF304B3D),
      onSurface: const Color(0xFF0B332E),
      onSurfaceVariant: const Color(0xFF4C665B),
      secondary: const Color(0xFFF7DFBA),
      outlineVariant: const Color(0xFFD9D9D9),
    );
    final current = plan;
    final editable =
        current != null && weekError == null && !fetchingWeek && !saving;
    final canChooseMeal =
        editable &&
        (widget.recipeToSchedule != null ||
            !auth.isLoggedIn ||
            !fetchingCatalog);
    final selected = dayOffset(monday, day);
    final today = DateUtils.isSameDay(selected, DateTime.now());
    final count = current?.countFor(day);
    return Theme(
      data: Theme.of(context).copyWith(colorScheme: colors),
      child: Scaffold(
        backgroundColor: colors.surface,
        body: SafeArea(
          child: SingleChildScrollView(
            controller: scroll,
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1204),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Semantics(
                            header: true,
                            child: Text(
                              'Rencana Makan',
                              style: TextStyle(
                                fontSize: 27,
                                height: 1.15,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.7,
                                color: colors.onSurface,
                              ),
                            ),
                          ),
                        ),
                        if (auth.isLoggedIn &&
                            remoteWeek != null &&
                            weekError == null)
                          IconButton(
                            tooltip: 'Perbarui jadwal',
                            onPressed: fetchingWeek || saving ? null : loadWeek,
                            icon: const Icon(Icons.refresh, size: 21),
                          ),
                        if (auth.isLoggedIn)
                          PopupMenuButton<String>(
                            tooltip: 'Akun',
                            icon: CircleAvatar(
                              radius: 19,
                              backgroundColor: colors.secondary,
                              foregroundColor: colors.primary,
                              child: const Icon(Icons.person_outline),
                            ),
                            onSelected: (_) => auth.logout(),
                            itemBuilder: (_) => [
                              const PopupMenuItem(
                                value: 'logout',
                                child: Text('Keluar'),
                              ),
                            ],
                          )
                        else
                          IconButton(
                            tooltip: 'Masuk untuk menyimpan',
                            onPressed: signIn,
                            icon: CircleAvatar(
                              radius: 19,
                              backgroundColor: colors.secondary,
                              foregroundColor: colors.primary,
                              child: const Icon(Icons.person_outline),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    if (widget.recipeToSchedule case final recipe?)
                      Card(
                        color: colors.secondary,
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                recipe.name,
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                              const Text(
                                'Pilih hari dan waktu makan untuk resep ini.',
                              ),
                              TextButton(
                                onPressed: saving
                                    ? null
                                    : widget.onFinishScheduling,
                                child: const Text('Batal'),
                              ),
                            ],
                          ),
                        ),
                      ),
                    WeekStrip(
                      monday: monday,
                      day: day,
                      onDay: (value) {
                        if (value == day) return;
                        dismissMealFeedback();
                        setState(() => day = value);
                      },
                      onWeek: saving ? null : changeWeek,
                      countFor: current?.countFor,
                    ),
                    const SizedBox(height: 17),
                    Semantics(
                      header: true,
                      child: Text(
                        '${today ? "Hari ini · " : ""}${dayNames[day]}, ${shortDate(selected)}',
                        style: TextStyle(
                          color: colors.onSurface,
                          fontSize: 19,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    if (count != null)
                      Text(
                        '$count dari 3 waktu makan terisi${count == 3 ? " · lengkap" : ""}',
                        style: TextStyle(
                          color: colors.onSurfaceVariant,
                          fontSize: 13,
                        ),
                      ),
                    const SizedBox(height: 13),
                    if (fetchingWeek || saving || fetchingCatalog)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: LinearProgressIndicator(
                          semanticsLabel: saving
                              ? 'Menyimpan menu'
                              : 'Memuat planner',
                        ),
                      ),
                    if (catalogFailed)
                      _RetryMessage(
                        message: auth.isLoggedIn
                            ? 'Katalog resep belum bisa dimuat.'
                            : 'Katalog offline. Resep contoh tersedia.',
                        action: 'Coba lagi',
                        onPressed: loadCatalog,
                      ),
                    if (catalogFromCache && !fetchingCatalog)
                      _RetryMessage(
                        message:
                            'Menampilkan katalog yang tersimpan di perangkat.',
                        action: 'Perbarui katalog',
                        onPressed: loadCatalog,
                      ),
                    if (weekError case final error?)
                      _RetryMessage(
                        message: error.message,
                        action: error.requiresLogin
                            ? 'Masuk lagi'
                            : 'Muat ulang minggu',
                        onPressed: error.requiresLogin ? signIn : loadWeek,
                      ),
                    if (weekError != null &&
                        recipes.isNotEmpty &&
                        auth.isLoggedIn)
                      Align(
                        alignment: Alignment.centerLeft,
                        child: OutlinedButton.icon(
                          icon: const Icon(Icons.menu_book_outlined),
                          label: const Text('Lihat katalog resep'),
                          onPressed: () => Navigator.of(context).push<void>(
                            MaterialPageRoute(
                              builder: (_) =>
                                  RecipePicker.catalog(recipes: recipes),
                            ),
                          ),
                        ),
                      ),
                    if (current != null)
                      LayoutBuilder(
                        builder: (context, bounds) {
                          final meals = Column(
                            children: [
                              for (final slot in MealSlot.values)
                                Padding(
                                  padding: const EdgeInsets.only(bottom: 12),
                                  child: MealCard(
                                    slot: slot,
                                    recipe: current.mealFor(day, slot),
                                    scheduling: widget.recipeToSchedule != null,
                                    onChoose: canChooseMeal
                                        ? () => chooseMeal(slot)
                                        : null,
                                    onRemove: editable
                                        ? () => updateMeal(day, slot, null)
                                        : null,
                                  ),
                                ),
                            ],
                          );
                          final summary = WeekSummary(
                            plan: current,
                            selectedDay: day,
                          );
                          if (bounds.maxWidth < 730) {
                            return Column(children: [meals, summary]);
                          }
                          return Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(flex: 58, child: meals),
                              const SizedBox(width: 16),
                              Expanded(flex: 41, child: summary),
                            ],
                          );
                        },
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _RetryMessage extends StatelessWidget {
  const _RetryMessage({
    required this.message,
    required this.action,
    required this.onPressed,
  });
  final String message;
  final String action;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => Wrap(
    crossAxisAlignment: WrapCrossAlignment.center,
    spacing: 8,
    children: [
      Text(message),
      TextButton(onPressed: onPressed, child: Text(action)),
    ],
  );
}
