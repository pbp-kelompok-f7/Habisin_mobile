import 'package:material_ui/material_ui.dart';
import 'package:habisin_mobile/features/auth/services/auth_service.dart';
import 'package:habisin_mobile/features/bookmarks/models/bookmarks_store.dart';
import 'package:habisin_mobile/features/comments/widgets/recipe_comments_section.dart';
import 'package:habisin_mobile/features/discovery/models/discovery.dart';
import 'package:habisin_mobile/features/discovery/services/discovery_api.dart';
import 'package:habisin_mobile/features/discovery/widgets/save_to_category_sheet.dart';
import 'package:habisin_mobile/features/recipe_detail/models/recipe_detail.dart';
import 'package:habisin_mobile/features/saved_meals/models/saved_meal.dart';
import 'package:habisin_mobile/features/saved_meals/services/saved_meals_api.dart';
import 'package:http/http.dart' as http;

const _warning = Color(0xFFF0997B);

class RecipeDetailScreen extends StatefulWidget {
  const RecipeDetailScreen({
    super.key,
    required this.recipe,
    required this.api,
    required this.bookmarks,
    this.commentsClient,
    this.onPlan,
    this.onOpenSavedMeals,
  });

  final DiscoveryRecipe recipe;
  final DiscoveryApi api;
  final BookmarksStore bookmarks;
  final http.Client? commentsClient;
  final VoidCallback? onPlan;
  final VoidCallback? onOpenSavedMeals;

  @override
  State<RecipeDetailScreen> createState() => _RecipeDetailScreenState();
}

class _RecipeDetailScreenState extends State<RecipeDetailScreen> {
  static const _defaultPlaceholderImage = 'photo-1547592180-85f173990554';

  bool cooking = false;
  bool _savingCook = false;
  SavedMeal? _cookedMeal;
  bool _cookedCreated = false;
  late Future<RecipeDetail> _detailFuture;

  @override
  void initState() {
    super.initState();
    widget.bookmarks.addListener(_refresh);
    _detailFuture = widget.api.getRecipeDetail(widget.recipe.id);
  }

  void _reload() {
    setState(() {
      _detailFuture = widget.api.getRecipeDetail(widget.recipe.id);
    });
  }

  @override
  void dispose() {
    widget.bookmarks.removeListener(_refresh);
    super.dispose();
  }

  void _refresh() => setState(() {});

  VoidCallback? leaveTo(VoidCallback? destination) {
    if (destination == null) return null;
    return () {
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      Navigator.pop(context);
      destination();
    };
  }

  Future<void> cook() async {
    if (_savingCook) return;
    final colors = Theme.of(context).colorScheme;
    final recipeImage = widget.recipe.image.trim();
    final parsedId = int.tryParse(widget.recipe.id);

    final optimisticMeal = SavedMeal(
      id: parsedId ?? DateTime.now().millisecondsSinceEpoch,
      recipeId: parsedId,
      recipeName: widget.recipe.name,
      imageUrl: recipeImage,
      ingredients: widget.recipe.ingredients.join(', '),
      status: SavedMealStatus.saved,
    );

    _cookedMeal = optimisticMeal;
    _cookedCreated = true;
    SavedMealsSync.instance.notifyAdded(optimisticMeal);
    setState(() => cooking = true);

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          duration: const Duration(seconds: 3),
          persist: false,
          behavior: SnackBarBehavior.floating,
          backgroundColor: colors.onSurface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          content: Row(
            children: [
              const CircleAvatar(
                radius: 13,
                backgroundColor: _warning,
                child: Icon(Icons.check, size: 16, color: Colors.white),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Text(
                  'Added to Saved Meals. Mark it as cooked when you\'re done.',
                ),
              ),
            ],
          ),
          action: SnackBarAction(
            label: 'Undo',
            textColor: _warning,
            onPressed: _undoCook,
          ),
        ),
      );

    if (!AuthService.instance.isLoggedIn) return;

    _savingCook = true;
    try {
      final api = SavedMealsApi();
      SavedMeal savedMeal;
      bool created;
      if (parsedId != null) {
        final result = await api.addFromRecipe(parsedId);
        savedMeal = result.meal;
        created = result.created;
      } else {
        final result = await api.createSavedMeal(
          recipeName: widget.recipe.name,
          ingredients: widget.recipe.ingredients.join(', '),
          imageUrl: recipeImage,
        );
        savedMeal = result.meal;
        created = true;
      }
      if ((savedMeal.imageUrl.trim().isEmpty ||
              savedMeal.imageUrl.contains(_defaultPlaceholderImage)) &&
          recipeImage.isNotEmpty) {
        savedMeal = savedMeal.copyWith(imageUrl: recipeImage);
      }
      if (!cooking) return;
      _cookedMeal = savedMeal;
      _cookedCreated = created;
      SavedMealsSync.instance.notifyAdded(savedMeal, shouldRefresh: true);
    } on Exception {
      // Keep the optimistic local saved meal when the backend is unavailable.
    } finally {
      _savingCook = false;
    }
  }

  Future<void> _undoCook() async {
    final meal = _cookedMeal;
    final wasCreated = _cookedCreated;
    _cookedMeal = null;
    _cookedCreated = false;
    if (mounted) {
      setState(() => cooking = false);
    }
    if (meal == null) return;
    if (AuthService.instance.isLoggedIn) {
      if (wasCreated) {
        try {
          await SavedMealsApi().deleteSavedMeal(meal.id);
        } on Exception {
          // Ignore undo network error; refresh sync below will reconcile.
        }
      }
      SavedMealsSync.instance.notifyRemoved(meal.id, shouldRefresh: true);
    } else {
      SavedMealsSync.instance.notifyRemoved(meal.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final recipe = widget.recipe.toMealRecipe();
    final saved = widget.bookmarks.isSaved(
      recipe,
      initial: widget.recipe.bookmarked,
    );
    return Scaffold(
      backgroundColor: colors.surface,
      appBar: AppBar(
        backgroundColor: colors.surface,
        foregroundColor: colors.onSurface,
        surfaceTintColor: Colors.transparent,
        centerTitle: true,
        title: const Text(
          'Recipe',
          style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
        ),
        leading: Padding(
          padding: const EdgeInsets.only(left: 8),
          child: _CircleButton(
            tooltip: 'Back',
            icon: Icons.chevron_left,
            onPressed: () => Navigator.maybePop(context),
          ),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: _CircleButton(
              tooltip: 'Save to list',
              icon: saved ? Icons.bookmark : Icons.bookmark_border,
              filled: saved,
              onPressed: () => showSaveToCategorySheet(
                context,
                store: widget.bookmarks,
                recipe: recipe,
              ),
            ),
          ),
        ],
      ),
      body: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 680),
          child: FutureBuilder<RecipeDetail>(
            future: _detailFuture,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }
              if (snapshot.hasError) {
                return _LoadError(
                  message: describeError(snapshot.error),
                  onRetry: _reload,
                );
              }
              return _DetailBody(
                detail: snapshot.data!,
                commentsBaseUrl: widget.api.baseUrl,
                commentsClient: widget.commentsClient,
              );
            },
          ),
        ),
      ),
      bottomNavigationBar: _BottomActions(
        cooking: cooking,
        onPlan: leaveTo(widget.onPlan),
        onCook: cook,
        onOpenSavedMeals: leaveTo(widget.onOpenSavedMeals),
      ),
    );
  }
}

class _CircleButton extends StatelessWidget {
  const _CircleButton({
    required this.tooltip,
    required this.icon,
    required this.onPressed,
    this.filled = false,
  });

  final String tooltip;
  final IconData icon;
  final VoidCallback onPressed;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return IconButton(
      tooltip: tooltip,
      onPressed: onPressed,
      style: IconButton.styleFrom(
        backgroundColor: filled ? colors.primary : Colors.white,
        foregroundColor: filled ? colors.onPrimary : colors.onSurface,
        side: BorderSide(
          color: filled ? colors.primary : colors.outlineVariant,
        ),
      ),
      icon: Icon(icon),
    );
  }
}

class _DetailBody extends StatelessWidget {
  const _DetailBody({
    required this.detail,
    this.commentsBaseUrl,
    this.commentsClient,
  });

  final RecipeDetail detail;
  final String? commentsBaseUrl;
  final http.Client? commentsClient;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final metaStyle = TextStyle(color: colors.onSurfaceVariant, fontSize: 14);
    final fridge = detail.fridge;
    final recipeId = int.tryParse(detail.id);
    return ListView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
      children: [
        _HeroImage(url: detail.image),
        const SizedBox(height: 18),
        Text(
          detail.name,
          style: TextStyle(
            color: colors.onSurface,
            fontSize: 24,
            fontWeight: FontWeight.w800,
            height: 1.2,
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 16,
          runSpacing: 4,
          children: [
            _Meta(
              Icons.shopping_basket_outlined,
              '${detail.ingredientMeasures.length} ${detail.ingredientMeasures.length == 1 ? 'ingredient' : 'ingredients'}',
              metaStyle,
            ),
            _Meta(
              Icons.format_list_numbered,
              '${detail.instructions.length} ${detail.instructions.length == 1 ? 'step' : 'steps'}',
              metaStyle,
            ),
          ],
        ),
        if (fridge != null) ...[
          const SizedBox(height: 20),
          _FridgeProgress(fridge: fridge),
        ],
        const SizedBox(height: 24),
        const _SectionTitle('Ingredients'),
        const SizedBox(height: 8),
        for (final item in detail.ingredientMeasures)
          _IngredientRow(
            name: item.name,
            amount: item.measure,
            missing: detail.isMissing(item.name),
          ),
        const SizedBox(height: 20),
        const _SectionTitle('Steps'),
        const SizedBox(height: 12),
        for (final (index, step) in detail.instructions.indexed)
          _StepRow(number: index + 1, text: step),
        if (recipeId != null) ...[
          const SizedBox(height: 24),
          RecipeCommentsSection(
            recipeId: recipeId,
            baseUrl: commentsBaseUrl,
            client: commentsClient,
          ),
        ],
      ],
    );
  }
}

class _LoadError extends StatelessWidget {
  const _LoadError({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              label: const Text('Try again'),
            ),
          ],
        ),
      ),
    );
  }
}

class _HeroImage extends StatelessWidget {
  const _HeroImage({required this.url});

  final String url;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final placeholder = ColoredBox(
      color: colors.primary,
      child: Icon(
        Icons.restaurant_outlined,
        size: 48,
        color: colors.onPrimary.withValues(alpha: 0.5),
      ),
    );
    return ExcludeSemantics(
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: AspectRatio(
          aspectRatio: 16 / 10,
          child: Image.network(
            url,
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) => placeholder,
          ),
        ),
      ),
    );
  }
}

class _Meta extends StatelessWidget {
  const _Meta(this.icon, this.label, this.style);

  final IconData icon;
  final String label;
  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 18, color: style.color),
        const SizedBox(width: 4),
        Text(label, style: style),
      ],
    );
  }
}

class _FridgeProgress extends StatelessWidget {
  const _FridgeProgress({required this.fridge});

  final FridgeComparison fridge;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final missing = fridge.missing.join(', ');
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: colors.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.kitchen_outlined, size: 20, color: colors.onSurface),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  '${fridge.availableCount} of ${fridge.total} ${fridge.total == 1 ? 'ingredient' : 'ingredients'} are in your fridge',
                  style: TextStyle(
                    color: colors.onSurface,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              value: fridge.total == 0
                  ? 0
                  : fridge.availableCount / fridge.total,
              minHeight: 8,
              color: colors.primary,
              backgroundColor: colors.outlineVariant,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            fridge.complete
                ? 'All ingredients ready to cook!'
                : '${fridge.missing.length} more needed: $missing',
            style: TextStyle(color: colors.onSurfaceVariant, fontSize: 12),
          ),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      header: true,
      child: Text(
        text,
        style: TextStyle(
          color: Theme.of(context).colorScheme.onSurface,
          fontSize: 19,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}

class _IngredientRow extends StatelessWidget {
  const _IngredientRow({
    required this.name,
    required this.amount,
    required this.missing,
  });

  final String name;
  final String amount;
  final bool missing;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Container(
            width: 30,
            height: 30,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: missing ? Colors.transparent : colors.secondary,
              border: missing ? Border.all(color: colors.error) : null,
            ),
            child: Icon(
              missing ? Icons.add : Icons.check,
              size: 16,
              color: missing ? colors.error : colors.onSecondary,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Text(
              _capitalize(name),
              style: TextStyle(color: colors.onSurface, fontSize: 16),
            ),
          ),
          if (missing) ...[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: colors.error),
              ),
              child: Text(
                '+ Missing',
                style: TextStyle(
                  color: colors.error,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(width: 12),
          ],
          Text(amount, style: TextStyle(color: colors.onSurfaceVariant)),
        ],
      ),
    );
  }
}

class _StepRow extends StatelessWidget {
  const _StepRow({required this.number, required this.text});

  final int number;
  final String text;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            radius: 13,
            backgroundColor: colors.primary,
            child: Text(
              '$number',
              style: TextStyle(
                color: colors.onPrimary,
                fontSize: 12,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                color: colors.onSurface,
                fontSize: 16,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _BottomActions extends StatelessWidget {
  const _BottomActions({
    required this.cooking,
    required this.onCook,
    this.onPlan,
    this.onOpenSavedMeals,
  });

  final bool cooking;
  final VoidCallback onCook;
  final VoidCallback? onPlan;
  final VoidCallback? onOpenSavedMeals;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final outlined = OutlinedButton.styleFrom(
      foregroundColor: colors.onSurface,
      backgroundColor: Colors.white,
      side: BorderSide(color: colors.outlineVariant),
      minimumSize: const Size.fromHeight(52),
      textStyle: const TextStyle(fontWeight: FontWeight.w800),
    );
    return Material(
      color: Colors.white,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
          child: Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: onPlan,
                  style: outlined,
                  icon: const Icon(Icons.calendar_month_outlined),
                  label: const Text('Plan'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: cooking
                    ? OutlinedButton.icon(
                        onPressed: onOpenSavedMeals,
                        style: outlined,
                        icon: const Icon(Icons.assignment_turned_in_outlined),
                        label: const Text(
                          'View in Saved Meals',
                          overflow: TextOverflow.ellipsis,
                        ),
                      )
                    : FilledButton.icon(
                        onPressed: onCook,
                        style: FilledButton.styleFrom(
                          minimumSize: const Size.fromHeight(52),
                          textStyle: const TextStyle(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        icon: const Icon(Icons.restaurant),
                        label: const Text('Cook this recipe'),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

String _capitalize(String s) =>
    s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);
