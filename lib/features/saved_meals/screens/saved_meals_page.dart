import 'dart:async';

import 'package:flutter/material.dart';
import 'package:habisin_mobile/features/auth/services/auth_service.dart';
import 'package:habisin_mobile/shared/widgets/screen_header.dart';

import '../models/saved_meal.dart';
import '../services/saved_meals_api.dart';
import '../widgets/history_meal_card.dart';
import '../widgets/meal_filter_bar.dart';
import '../widgets/metrics_summary_section.dart';
import '../widgets/saved_meal_card.dart';
import '../widgets/saved_meals_sheets.dart';
import '../widgets/saved_meals_tab_switcher.dart';

/// Main Saved Meals & History page (`Saved Meals`).
///
/// Switches in-place between `Saved` and `History` so marking a meal as
/// cooked, editing notes, or deleting/undoing history updates the impact
/// metrics immediately without losing session state.
class SavedMealsPage extends StatefulWidget {
  final SavedMealsTab initialTab;
  final VoidCallback? onOpenSaved;
  final VoidCallback? onOpenHistory;
  final List<SavedMeal>? initialSavedMeals;
  final List<SavedMeal>? initialHistoryMeals;
  final SavedMealsApi? api;

  const SavedMealsPage({
    super.key,
    this.initialTab = SavedMealsTab.saved,
    this.onOpenSaved,
    this.onOpenHistory,
    this.initialSavedMeals,
    this.initialHistoryMeals,
    this.api,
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
  SavedMealsApi? _api;
  SavedMealsMetrics? _serverMetrics;
  bool _isLoading = false;
  String? _loadError;
  String _savedQuery = '';
  String _historyQuery = '';
  int _nextManualId = 1000;

  bool get _hasInitialInjectedData =>
      widget.initialSavedMeals != null || widget.initialHistoryMeals != null;

  bool get _isRemoteMode =>
      widget.api != null ||
      (!_hasInitialInjectedData && AuthService.instance.isLoggedIn);

  SavedMealsApi get _resolvedApi => _api ??= (widget.api ?? SavedMealsApi());

  @override
  void initState() {
    super.initState();
    _activeTab = widget.initialTab;
    SavedMealsSync.instance.addListener(_onSyncEvent);
    if (widget.api == null && !_hasInitialInjectedData) {
      AuthService.instance.addListener(_onAuthChanged);
    }

    if (_isRemoteMode) {
      _savedMeals = <SavedMeal>[];
      _historyMeals = <SavedMeal>[];
      unawaited(_loadOverview());
    } else {
      _savedMeals = List<SavedMeal>.from(
        widget.initialSavedMeals ?? SavedMealsSampleData.initialSavedMeals(),
      );
      _historyMeals = List<SavedMeal>.from(
        widget.initialHistoryMeals ??
            SavedMealsSampleData.initialHistoryMeals(),
      );
    }
  }

  @override
  void dispose() {
    SavedMealsSync.instance.removeListener(_onSyncEvent);
    if (widget.api == null && !_hasInitialInjectedData) {
      AuthService.instance.removeListener(_onAuthChanged);
    }
    _savedSearchController.dispose();
    _historySearchController.dispose();
    super.dispose();
  }

  void _onSyncEvent() {
    if (!mounted) return;
    final sync = SavedMealsSync.instance;
    final added = sync.lastAdded;
    final removedId = sync.lastRemovedId;

    if (added != null) {
      setState(() {
        _savedMeals.removeWhere(
          (item) =>
              item.id == added.id ||
              (added.recipeId != null && item.recipeId == added.recipeId),
        );
        _savedMeals.insert(0, added);
      });
      if (_isRemoteMode && sync.refreshRequested) {
        unawaited(_loadOverview());
      }
      return;
    }

    if (removedId != null) {
      setState(() {
        _savedMeals.removeWhere((item) => item.id == removedId);
      });
      if (_isRemoteMode && sync.refreshRequested) {
        unawaited(_loadOverview());
      }
    }
  }

  void _onAuthChanged() {
    if (!mounted) return;
    if (AuthService.instance.isLoggedIn) {
      setState(() {
        _savedMeals = <SavedMeal>[];
        _historyMeals = <SavedMeal>[];
        _serverMetrics = null;
      });
      unawaited(_loadOverview());
    } else {
      setState(() {
        _isLoading = false;
        _loadError = null;
        _serverMetrics = null;
        _savedMeals = List<SavedMeal>.from(
          SavedMealsSampleData.initialSavedMeals(),
        );
        _historyMeals = List<SavedMeal>.from(
          SavedMealsSampleData.initialHistoryMeals(),
        );
      });
    }
  }

  Future<void> _loadOverview() async {
    if (!mounted) return;
    setState(() {
      _isLoading = true;
      _loadError = null;
    });

    try {
      final overview = await _resolvedApi.fetchOverview();
      if (!mounted) return;
      setState(() {
        _savedMeals = List<SavedMeal>.from(overview.savedMeals);
        _historyMeals = List<SavedMeal>.from(overview.historyMeals);
        _serverMetrics = overview.metrics;
        _isLoading = false;
        _loadError = null;
      });
    } on Exception catch (error) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _loadError = error.toString();
      });
    }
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

    if (_isRemoteMode) {
      try {
        final created = await _resolvedApi.createSavedMeal(
          recipeName: result.recipeName,
          ingredients: result.ingredients,
          cookingTimeMinutes: result.cookingTimeMinutes,
          portionsSaved: result.portionsSaved,
          caloriesKcal: result.caloriesKcal,
          proteinGrams: (result.portionsSaved * 10).clamp(5, 999),
        );
        if (!mounted) return;
        setState(() {
          _savedMeals.insert(0, created.meal);
          _serverMetrics = created.metrics;
        });
        _showFloatingBanner(
          message: '\u201c${created.meal.recipeName}\u201d added to Saved Meals.',
        );
      } on Exception catch (error) {
        if (!mounted) return;
        _showFloatingBanner(message: error.toString(), isError: true);
      }
      return;
    }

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
      message: '\u201c${newMeal.recipeName}\u201d added to Saved Meals.',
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

    if (_isRemoteMode) {
      try {
        SavedMealMutationResult completed;
        try {
          completed = await _resolvedApi.markMealDone(
            meal.id,
            portionsSaved: portions,
            notes: result.notes,
          );
        } on SavedMealsApiException catch (error) {
          if (error.statusCode != 404) rethrow;
          final resolvedId = await _resolveServerSavedMealId(meal);
          if (resolvedId == null) rethrow;
          completed = await _resolvedApi.markMealDone(
            resolvedId,
            portionsSaved: portions,
            notes: result.notes,
          );
        }
        if (!mounted) return;
        setState(() {
          _savedMeals.removeWhere(
            (item) =>
                item.id == meal.id ||
                item.id == completed.meal.id ||
                (meal.recipeId != null && item.recipeId == meal.recipeId),
          );
          _historyMeals.removeWhere((item) => item.id == completed.meal.id);
          _historyMeals.insert(0, completed.meal);
          _serverMetrics = completed.metrics;
        });
        _showFloatingBanner(
          message: '\u201c${completed.meal.recipeName}\u201d saved to History.',
        );
      } on Exception catch (error) {
        if (!mounted) return;
        _showFloatingBanner(message: error.toString(), isError: true);
      }
      return;
    }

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
      message: '\u201c${meal.recipeName}\u201d saved to History.',
    );
  }

  Future<int?> _resolveServerSavedMealId(SavedMeal meal) async {
    final overview = await _resolvedApi.fetchOverview();
    final targetName = meal.recipeName.trim().toLowerCase();
    for (final candidate in overview.savedMeals) {
      if (meal.recipeId != null && candidate.recipeId == meal.recipeId) {
        return candidate.id;
      }
      if (candidate.recipeName.trim().toLowerCase() == targetName) {
        return candidate.id;
      }
    }
    if (meal.recipeId != null) {
      final created = await _resolvedApi.addFromRecipe(meal.recipeId!);
      return created.meal.id;
    }
    return null;
  }

  Future<void> _handleDeleteSaved(SavedMeal meal) async {
    final removedIndex = _savedMeals.indexWhere((item) => item.id == meal.id);
    if (removedIndex == -1) return;

    if (_isRemoteMode) {
      try {
        DeleteMealResult deleted;
        try {
          deleted = await _resolvedApi.deleteSavedMeal(meal.id);
        } on SavedMealsApiException catch (error) {
          if (error.statusCode != 404) rethrow;
          final resolvedId = await _resolveServerSavedMealId(meal);
          if (resolvedId == null) rethrow;
          deleted = await _resolvedApi.deleteSavedMeal(resolvedId);
        }
        if (!mounted) return;
        setState(() {
          _savedMeals.removeWhere(
            (item) =>
                item.id == meal.id ||
                (meal.recipeId != null && item.recipeId == meal.recipeId),
          );
          _serverMetrics = deleted.metrics;
        });
        _showFloatingBanner(
          message: '\u201c${meal.recipeName}\u201d removed from Saved Meals.',
          actionLabel: 'Undo',
          onAction: () => _restoreDeletedSaved(meal, removedIndex),
        );
      } on Exception catch (error) {
        if (!mounted) return;
        _showFloatingBanner(message: error.toString(), isError: true);
      }
      return;
    }

    setState(() {
      _savedMeals.removeAt(removedIndex);
    });

    _showFloatingBanner(
      message: '\u201c${meal.recipeName}\u201d removed from Saved Meals.',
      actionLabel: 'Undo',
      onAction: () {
        if (!mounted) return;
        setState(() {
          final targetIndex = removedIndex.clamp(0, _savedMeals.length);
          _savedMeals.insert(targetIndex, meal);
        });
      },
    );
  }

  Future<void> _restoreDeletedSaved(SavedMeal meal, int removedIndex) async {
    try {
      SavedMeal restoredMeal;
      SavedMealsMetrics? restoredMetrics;
      if (meal.recipeId != null) {
        final added = await _resolvedApi.addFromRecipe(meal.recipeId!);
        restoredMeal = added.meal;
      } else {
        final created = await _resolvedApi.createSavedMeal(
          recipeName: meal.recipeName,
          ingredients: meal.ingredients,
          cookingTimeMinutes: meal.cookingTimeMinutes,
          portionsSaved: meal.portionsSaved,
          caloriesKcal: meal.caloriesKcal,
          proteinGrams: meal.proteinGrams,
          imageUrl: meal.imageUrl,
          notes: meal.notes,
        );
        restoredMeal = created.meal;
        restoredMetrics = created.metrics;
      }
      if (!mounted) return;
      setState(() {
        final targetIndex = removedIndex.clamp(0, _savedMeals.length);
        _savedMeals.removeWhere((item) => item.id == restoredMeal.id);
        _savedMeals.insert(targetIndex, restoredMeal);
        if (restoredMetrics != null) {
          _serverMetrics = restoredMetrics;
        }
      });
    } on Exception catch (error) {
      if (!mounted) return;
      _showFloatingBanner(message: error.toString(), isError: true);
    }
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

    if (_isRemoteMode) {
      try {
        final updated = await _resolvedApi.updateHistoryNote(
          meal.id,
          updatedNotes,
        );
        if (!mounted) return;
        setState(() {
          final index = _historyMeals.indexWhere((item) => item.id == meal.id);
          if (index != -1) {
            _historyMeals[index] = updated.meal;
          }
          _serverMetrics = updated.metrics;
        });
      } on Exception catch (error) {
        if (!mounted) return;
        _showFloatingBanner(message: error.toString(), isError: true);
      }
      return;
    }

    setState(() {
      final index = _historyMeals.indexWhere((item) => item.id == meal.id);
      if (index != -1) {
        _historyMeals[index] = meal.copyWith(notes: updatedNotes);
      }
    });
  }

  Future<void> _handleDeleteHistory(SavedMeal meal) async {
    final removedIndex = _historyMeals.indexWhere((item) => item.id == meal.id);
    if (removedIndex == -1) return;

    if (_isRemoteMode) {
      try {
        final deleted = await _resolvedApi.deleteHistoryMeal(meal.id);
        if (!mounted) return;
        setState(() {
          _historyMeals.removeWhere((item) => item.id == meal.id);
          _serverMetrics = deleted.metrics;
        });
        _showFloatingBanner(
          message: '\u201c${meal.recipeName}\u201d removed from History.',
          actionLabel: 'Undo',
          onAction: () => _restoreDeletedHistory(meal, removedIndex),
        );
      } on Exception catch (error) {
        if (!mounted) return;
        _showFloatingBanner(message: error.toString(), isError: true);
      }
      return;
    }

    setState(() {
      _historyMeals.removeAt(removedIndex);
    });

    _showFloatingBanner(
      message: '\u201c${meal.recipeName}\u201d removed from History.',
      actionLabel: 'Undo',
      onAction: () {
        if (!mounted) return;
        setState(() {
          final targetIndex = removedIndex.clamp(0, _historyMeals.length);
          _historyMeals.insert(targetIndex, meal);
        });
      },
    );
  }

  Future<void> _restoreDeletedHistory(SavedMeal meal, int removedIndex) async {
    try {
      final created = await _resolvedApi.createSavedMeal(
        recipeName: meal.recipeName,
        recipeId: meal.recipeId,
        ingredients: meal.ingredients,
        cookingTimeMinutes: meal.cookingTimeMinutes,
        portionsSaved: meal.portionsSaved,
        caloriesKcal: meal.caloriesKcal,
        proteinGrams: meal.proteinGrams,
        imageUrl: meal.imageUrl,
        notes: meal.notes,
      );
      final restored = await _resolvedApi.markMealDone(
        created.meal.id,
        portionsSaved: meal.portionsSaved,
        notes: meal.notes,
      );
      if (!mounted) return;
      setState(() {
        final targetIndex = removedIndex.clamp(0, _historyMeals.length);
        _historyMeals.removeWhere((item) => item.id == restored.meal.id);
        _historyMeals.insert(targetIndex, restored.meal);
        _serverMetrics = restored.metrics;
      });
    } on Exception catch (error) {
      if (!mounted) return;
      _showFloatingBanner(message: error.toString(), isError: true);
    }
  }

  void _showFloatingBanner({
    required String message,
    String? actionLabel,
    VoidCallback? onAction,
    bool isError = false,
  }) {
    final colors = Theme.of(context).colorScheme;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          duration: const Duration(seconds: 3),
          persist: false,
          behavior: SnackBarBehavior.floating,
          backgroundColor: isError ? colors.error : colors.onSurface,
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
                  color: isError
                      ? Colors.white.withValues(alpha: 0.2)
                      : const Color(0xFFE08B3A),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(
                  isError ? Icons.error_outline : Icons.inventory_2_outlined,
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
    final metrics =
        _serverMetrics ?? SavedMealsMetrics.fromHistoryMeals(_historyMeals);
    final isSavedTab = _activeTab == SavedMealsTab.saved;
    final visibleMeals = isSavedTab
        ? filterMeals(_savedMeals, query: _savedQuery)
        : filterMeals(_historyMeals, query: _historyQuery);
    final activeController =
        isSavedTab ? _savedSearchController : _historySearchController;
    final activeQuery = isSavedTab ? _savedQuery : _historyQuery;

    return Scaffold(
      backgroundColor: screenBackground,
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 680),
            child: RefreshIndicator(
              onRefresh: _isRemoteMode ? _loadOverview : () async {},
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                padding: const EdgeInsets.fromLTRB(20, 18, 20, 32),
                children: [
                  const ScreenHeader(title: 'Saved Meals'),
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
                                ? 'Search saved meals'
                                : 'Search history',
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
                                    tooltip: 'Clear search',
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
                            tooltip: 'Add meal',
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
                  if (_isLoading && _savedMeals.isEmpty && _historyMeals.isEmpty)
                    const _LoadingMealsCard()
                  else if (_loadError != null && !_isLoading)
                    _ErrorMealsCard(
                      message: _loadError!,
                      onRetry: _loadOverview,
                    )
                  else if (visibleMeals.isEmpty)
                    _EmptyMealsCard(
                      message: activeQuery.trim().isNotEmpty
                          ? 'No matching meals.'
                          : isSavedTab
                              ? 'No saved meals yet.'
                              : 'No cooking history yet.',
                    )
                  else if (isSavedTab)
                    ...visibleMeals.map(
                      (meal) => Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: SavedMealCard(
                          meal: meal,
                          onMarkDone: () => _openMarkCookedSheet(meal),
                          onDelete: () => _handleDeleteSaved(meal),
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
      ),
    );
  }
}

class _LoadingMealsCard extends StatelessWidget {
  const _LoadingMealsCard();

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: colors.outlineVariant.withValues(alpha: 0.7),
        ),
      ),
      child: Center(
        child: CircularProgressIndicator(color: colors.primary),
      ),
    );
  }
}

class _ErrorMealsCard extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const _ErrorMealsCard({
    required this.message,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: colors.outlineVariant.withValues(alpha: 0.7),
        ),
      ),
      child: Column(
        children: [
          Icon(Icons.cloud_off_outlined, size: 32, color: colors.error),
          const SizedBox(height: 10),
          Text(
            message,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13.5,
              color: colors.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 14),
          FilledButton(
            onPressed: onRetry,
            style: FilledButton.styleFrom(
              backgroundColor: colors.primary,
              foregroundColor: colors.onPrimary,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: const Text('Try again'),
          ),
        ],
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
