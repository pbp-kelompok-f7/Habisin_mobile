import 'package:flutter/material.dart';

import '../models/saved_meal.dart';
import '../widgets/history_meal_card.dart';
import '../widgets/meal_filter_bar.dart';
import '../widgets/metrics_summary_section.dart';
import '../widgets/saved_meal_card.dart';
import '../widgets/saved_meals_sheets.dart';
import '../widgets/saved_meals_tab_switcher.dart';

/// Main Saved Meals & History page (`Masakan Tersimpan`).
///
/// Switches in-place between `Tersimpan` and `Riwayat` so marking a meal as
/// cooked, editing notes, or deleting/undoing history updates the impact
/// metrics immediately without losing session state.
class SavedMealsPage extends StatefulWidget {
  final SavedMealsTab initialTab;
  final VoidCallback? onOpenSaved;
  final VoidCallback? onOpenHistory;
  final List<SavedMeal>? initialSavedMeals;
  final List<SavedMeal>? initialHistoryMeals;

  const SavedMealsPage({
    super.key,
    this.initialTab = SavedMealsTab.saved,
    this.onOpenSaved,
    this.onOpenHistory,
    this.initialSavedMeals,
    this.initialHistoryMeals,
  });

  @override
  State<SavedMealsPage> createState() => _SavedMealsPageState();
}

class _SavedMealsPageState extends State<SavedMealsPage> {
  final TextEditingController _savedSearchController = TextEditingController();
  final TextEditingController _historySearchController =
      TextEditingController();

  late SavedMealsTab _activeTab;
  late List<SavedMeal> _savedMeals;
  late List<SavedMeal> _historyMeals;
  String _savedQuery = '';
  String _historyQuery = '';
  int _nextManualId = 1000;

  @override
  void initState() {
    super.initState();
    _activeTab = widget.initialTab;
    _savedMeals = List<SavedMeal>.from(
      widget.initialSavedMeals ?? SavedMealsSampleData.initialSavedMeals(),
    );
    _historyMeals = List<SavedMeal>.from(
      widget.initialHistoryMeals ?? SavedMealsSampleData.initialHistoryMeals(),
    );
  }

  @override
  void dispose() {
    _savedSearchController.dispose();
    _historySearchController.dispose();
    super.dispose();
  }

  void _selectSavedTab() {
    if (widget.onOpenSaved != null) {
      widget.onOpenSaved!();
      return;
    }
    setState(() => _activeTab = SavedMealsTab.saved);
  }

  void _selectHistoryTab() {
    if (widget.onOpenHistory != null) {
      widget.onOpenHistory!();
      return;
    }
    setState(() => _activeTab = SavedMealsTab.history);
  }

  Future<void> _openAddMealSheet() async {
    final result = await showModalBottomSheet<AddSavedMealResult>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => const AddSavedMealBottomSheet(),
    );
    if (result == null || !mounted) return;

    final newMeal = SavedMeal(
      id: _nextManualId++,
      recipeName: result.recipeName,
      ingredients: result.ingredients,
      cookingTimeMinutes: result.cookingTimeMinutes,
      portionsSaved: result.portionsSaved,
      ingredientsSavedKg:
          double.parse((result.portionsSaved * 0.2).toStringAsFixed(1)),
      caloriesKcal: result.caloriesKcal,
      proteinGrams: (result.portionsSaved * 10).clamp(5, 999),
      status: SavedMealStatus.saved,
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );

    setState(() {
      _savedMeals.insert(0, newMeal);
    });

    _showFloatingBanner(
      message: '\u201c${newMeal.recipeName}\u201d ditambahkan ke Tersimpan.',
    );
  }

  Future<void> _openMarkCookedSheet(SavedMeal meal) async {
    final result = await showModalBottomSheet<MarkCookedResult>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => MarkCookedBottomSheet(meal: meal),
    );
    if (result == null || !mounted) return;

    final portions = result.portions < 1 ? 1 : result.portions;
    final oldPortions = meal.portionsSaved < 1 ? 1 : meal.portionsSaved;
    final scaledWeight = double.parse((portions * 0.2).toStringAsFixed(1));
    final scaledCalories =
        ((meal.caloriesKcal / oldPortions) * portions).round().clamp(10, 99999);
    final scaledProtein =
        ((meal.proteinGrams / oldPortions) * portions).round().clamp(0, 99999);

    final cookedMeal = meal.copyWith(
      status: SavedMealStatus.history,
      portionsSaved: portions,
      ingredientsSavedKg: scaledWeight,
      caloriesKcal: scaledCalories,
      proteinGrams: scaledProtein,
      notes: result.notes,
      updatedAt: DateTime.now(),
    );

    setState(() {
      _savedMeals.removeWhere((item) => item.id == meal.id);
      _historyMeals.insert(0, cookedMeal);
    });

    _showFloatingBanner(
      message: '\u201c${meal.recipeName}\u201d disimpan ke Riwayat.',
    );
  }

  Future<void> _openEditNoteSheet(SavedMeal meal) async {
    final updatedNotes = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => EditNoteBottomSheet(meal: meal),
    );
    if (updatedNotes == null || !mounted) return;

    setState(() {
      final index = _historyMeals.indexWhere((item) => item.id == meal.id);
      if (index != -1) {
        _historyMeals[index] = meal.copyWith(notes: updatedNotes);
      }
    });
  }

  void _handleDeleteHistory(SavedMeal meal) {
    final removedIndex = _historyMeals.indexWhere((item) => item.id == meal.id);
    if (removedIndex == -1) return;

    setState(() {
      _historyMeals.removeAt(removedIndex);
    });

    _showFloatingBanner(
      message: '\u201c${meal.recipeName}\u201d dihapus dari Riwayat.',
      actionLabel: 'Urungkan',
      onAction: () {
        if (!mounted) return;
        setState(() {
          final targetIndex = removedIndex.clamp(0, _historyMeals.length);
          _historyMeals.insert(targetIndex, meal);
        });
      },
    );
  }

  void _showFloatingBanner({
    required String message,
    String? actionLabel,
    VoidCallback? onAction,
  }) {
    final colors = Theme.of(context).colorScheme;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: colors.onSurface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          content: Row(
            children: [
              Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: const Color(0xFFE08B3A),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(
                  Icons.inventory_2_outlined,
                  size: 16,
                  color: Colors.white,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  message,
                  style: const TextStyle(
                    fontSize: 13,
                    color: Colors.white,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
          action: actionLabel != null && onAction != null
              ? SnackBarAction(
                  label: actionLabel,
                  textColor: colors.secondary,
                  onPressed: onAction,
                )
              : null,
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final metrics = SavedMealsMetrics.fromHistoryMeals(_historyMeals);
    final isSavedTab = _activeTab == SavedMealsTab.saved;
    final visibleMeals = isSavedTab
        ? filterMeals(_savedMeals, query: _savedQuery)
        : filterMeals(_historyMeals, query: _historyQuery);
    final activeController =
        isSavedTab ? _savedSearchController : _historySearchController;
    final activeQuery = isSavedTab ? _savedQuery : _historyQuery;

    return Scaffold(
      backgroundColor: colors.surface,
      appBar: AppBar(title: const Text('Habisin')),
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 680),
            child: ListView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: const EdgeInsets.fromLTRB(18, 16, 18, 32),
              children: [
                Text(
                  'Masakan Tersimpan',
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w800,
                    color: colors.onSurface,
                  ),
                ),
                const SizedBox(height: 16),
                MetricsSummarySection(metrics: metrics),
                const SizedBox(height: 16),
                SavedMealsTabSwitcher(
                  activeTab: _activeTab,
                  onSelectSaved: _selectSavedTab,
                  onSelectHistory: _selectHistoryTab,
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: activeController,
                        textInputAction: TextInputAction.search,
                        onSubmitted: (_) => FocusScope.of(context).unfocus(),
                        onChanged: (value) => setState(() {
                          if (isSavedTab) {
                            _savedQuery = value;
                          } else {
                            _historyQuery = value;
                          }
                        }),
                        decoration: InputDecoration(
                          hintText: isSavedTab
                              ? 'Cari masakan tersimpan'
                              : 'Cari riwayat',
                          hintStyle: TextStyle(
                            fontSize: 14,
                            color: colors.onSurfaceVariant,
                          ),
                          prefixIcon: Icon(
                            Icons.search,
                            size: 20,
                            color: colors.onSurfaceVariant,
                          ),
                          suffixIcon: activeQuery.isEmpty
                              ? null
                              : IconButton(
                                  tooltip: 'Hapus pencarian',
                                  onPressed: () {
                                    activeController.clear();
                                    setState(() {
                                      if (isSavedTab) {
                                        _savedQuery = '';
                                      } else {
                                        _historyQuery = '';
                                      }
                                    });
                                  },
                                  icon: const Icon(Icons.close, size: 18),
                                ),
                          isDense: true,
                          filled: true,
                          fillColor: Colors.white,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 12,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(999),
                            borderSide: BorderSide(
                              color: colors.outlineVariant.withValues(
                                alpha: 0.7,
                              ),
                            ),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(999),
                            borderSide: BorderSide(
                              color: colors.outlineVariant.withValues(
                                alpha: 0.7,
                              ),
                            ),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(999),
                            borderSide: BorderSide(
                              color: colors.primary,
                              width: 1.5,
                            ),
                          ),
                        ),
                      ),
                    ),
                    if (isSavedTab) ...[
                      const SizedBox(width: 10),
                      SizedBox(
                        width: 44,
                        height: 44,
                        child: IconButton(
                          tooltip: 'Tambah masakan',
                          onPressed: _openAddMealSheet,
                          style: IconButton.styleFrom(
                            backgroundColor: colors.primary,
                            foregroundColor: colors.onPrimary,
                            shape: const CircleBorder(),
                          ),
                          icon: const Icon(Icons.add, size: 22),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 16),
                if (visibleMeals.isEmpty)
                  _EmptyMealsCard(
                    message: activeQuery.trim().isNotEmpty
                        ? 'Tidak ada masakan yang cocok.'
                        : isSavedTab
                            ? 'Belum ada masakan tersimpan.'
                            : 'Belum ada riwayat masakan.',
                  )
                else if (isSavedTab)
                  ...visibleMeals.map(
                    (meal) => Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: SavedMealCard(
                        meal: meal,
                        onMarkDone: () => _openMarkCookedSheet(meal),
                      ),
                    ),
                  )
                else
                  ...visibleMeals.map(
                    (meal) => Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: HistoryMealCard(
                        meal: meal,
                        onEdit: () => _openEditNoteSheet(meal),
                        onDelete: () => _handleDeleteHistory(meal),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _EmptyMealsCard extends StatelessWidget {
  final String message;

  const _EmptyMealsCard({required this.message});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 36, horizontal: 20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: colors.outlineVariant.withValues(alpha: 0.7),
        ),
      ),
      child: Center(
        child: Text(
          message,
          style: TextStyle(
            fontSize: 14,
            color: colors.onSurfaceVariant,
          ),
        ),
      ),
    );
  }
}
