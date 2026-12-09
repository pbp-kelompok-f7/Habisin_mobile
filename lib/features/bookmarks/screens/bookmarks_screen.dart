import 'package:material_ui/material_ui.dart';
import 'package:habisin_mobile/features/auth/services/auth_service.dart';
import 'package:habisin_mobile/features/bookmarks/models/bookmarks_store.dart';
import 'package:habisin_mobile/features/bookmarks/widgets/bookmark_card.dart';
import 'package:habisin_mobile/features/discovery/models/discovery.dart';
import 'package:habisin_mobile/features/discovery/services/discovery_api.dart';
import 'package:habisin_mobile/features/recipe_detail/screens/recipe_detail_screen.dart';
import 'package:habisin_mobile/shared/models/recipe.dart';
import 'package:habisin_mobile/shared/widgets/screen_header.dart';

class BookmarksScreen extends StatefulWidget {
  const BookmarksScreen({
    super.key,
    required this.store,
    this.api,
    this.onPlanRecipe,
    this.onOpenSavedMeals,
  });

  // Owned by the shell so switching tabs keeps this session's bookmarks.
  final BookmarksStore store;
  final DiscoveryApi? api;
  final ValueChanged<MealRecipe>? onPlanRecipe;
  final VoidCallback? onOpenSavedMeals;

  @override
  State<BookmarksScreen> createState() => _BookmarksScreenState();
}

class _BookmarksScreenState extends State<BookmarksScreen> {
  final _search = TextEditingController();
  final _guestAll = BookmarkCategory('All');
  BookmarkCategory? selected;
  String query = '';

  late final DiscoveryApi api = widget.api ?? DiscoveryApi();

  BookmarksStore get store => widget.store;

  @override
  void initState() {
    super.initState();
    if (store.categories.isNotEmpty) selected = store.categories.first;
    store.addListener(_refresh);
    AuthService.instance.addListener(_refresh);
  }

  @override
  void dispose() {
    store.removeListener(_refresh);
    AuthService.instance.removeListener(_refresh);
    _search.dispose();
    super.dispose();
  }

  void _refresh() {
    if (!store.categories.contains(selected)) {
      final id = selected?.id;
      selected =
          store.categories
              .where((category) => id != null && category.id == id)
              .firstOrNull ??
          store.categories.firstOrNull;
      query = '';
      _search.clear();
    }
    setState(() {});
  }

  void showFailure(Exception error) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          duration: const Duration(seconds: 3),
          content: Text(error.toString()),
        ),
      );
  }

  void select(BookmarkCategory category) {
    _search.clear();
    setState(() {
      selected = category;
      query = '';
    });
  }

  void clearSearch() {
    _search.clear();
    setState(() => query = '');
  }

  bool matches(MealRecipe recipe) {
    final terms = query.trim().toLowerCase().split(RegExp(r'\s+'));
    final searchable = [
      recipe.name,
      ...recipe.ingredients,
    ].join(' ').toLowerCase();
    return terms.every(searchable.contains);
  }

  void openDetail(MealRecipe saved) {
    final recipe = DiscoveryRecipe(
      id: saved.id,
      name: saved.name,
      image: saved.imageUrl ?? '',
      ingredients: saved.ingredients,
      bookmarked: true,
    );
    final onPlanRecipe = widget.onPlanRecipe;
    Navigator.of(context, rootNavigator: true).push<void>(
      MaterialPageRoute(
        builder: (_) => RecipeDetailScreen(
          recipe: recipe,
          api: api,
          bookmarks: store,
          onPlan: onPlanRecipe == null
              ? null
              : () => onPlanRecipe(recipe.toPlannerRecipe()),
          onOpenSavedMeals: widget.onOpenSavedMeals,
        ),
      ),
    );
  }

  Future<String?> askName({required String title, BookmarkCategory? editing}) {
    return showDialog<String>(
      context: context,
      builder: (_) =>
          CategoryNameDialog(title: title, store: store, editing: editing),
    );
  }

  Future<void> createCategory() async {
    final session = store.session;
    final name = await askName(title: 'New category');
    if (!mounted || name == null || session != store.session) return;
    try {
      final category = await store.create(name);
      if (mounted) select(category);
    } on Exception catch (error) {
      showFailure(error);
    }
  }

  Future<void> renameCategory(BookmarkCategory category) async {
    final name = await askName(title: 'Rename category', editing: category);
    if (!mounted || name == null) return;
    try {
      await store.rename(category, name);
    } on Exception catch (error) {
      showFailure(error);
    }
  }

  Future<void> deleteCategory(BookmarkCategory category) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Delete "${category.name}"?'),
        content: Text(
          category.recipes.isEmpty
              ? 'This category will be deleted.'
              : 'This category and its ${category.recipes.length} ${category.recipes.length == 1 ? 'recipe' : 'recipes'} '
                    'will be removed from bookmarks.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
            ),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (!mounted || confirmed != true) return;
    try {
      await store.delete(category);
    } on Exception catch (error) {
      showFailure(error);
    }
  }

  Future<void> removeRecipe(
    BookmarkCategory category,
    MealRecipe recipe,
  ) async {
    try {
      await store.removeRecipe(category, recipe);
    } on Exception catch (error) {
      showFailure(error);
      return;
    }
    if (!mounted || !store.categories.contains(category)) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          duration: const Duration(seconds: 3),
          persist: false,
          content: Text('${recipe.name} removed from ${category.name}.'),
          action: SnackBarAction(
            label: 'Undo',
            onPressed: () async {
              if (!mounted || !store.categories.contains(category)) return;
              try {
                await store.saveTo(recipe, {
                  for (final candidate in store.categories)
                    if (candidate == category || candidate.contains(recipe))
                      candidate,
                });
              } on Exception catch (error) {
                showFailure(error);
              }
            },
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final loggedIn = AuthService.instance.isLoggedIn;
    final category = loggedIn ? selected : null;
    return Scaffold(
      backgroundColor: screenBackground,
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 680),
            child: ListView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 32),
              children: [
                const ScreenHeader(title: 'Bookmarks'),
                const SizedBox(height: 4),
                const SizedBox(height: 16),
                if (loggedIn && store.loading)
                  const LinearProgressIndicator()
                else if (loggedIn && store.loadError != null) ...[
                  Text(store.loadError!),
                  TextButton(
                    onPressed: () => store.load(refresh: true),
                    child: const Text('Try again'),
                  ),
                ] else ...[
                  AbsorbPointer(
                    absorbing: store.saving,
                    child: _CategoriesCard(
                      categories: loggedIn ? store.categories : [_guestAll],
                      selected: loggedIn ? category : _guestAll,
                      onSelect: loggedIn ? select : (_) {},
                      onCreate: loggedIn ? createCategory : null,
                    ),
                  ),
                  const SizedBox(height: 26),
                  if (category != null)
                    AbsorbPointer(
                      absorbing: store.saving,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: _categoryContent(category, colors),
                      ),
                    ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _categoryContent(BookmarkCategory category, ColorScheme colors) {
    final recipes = category.recipes.where(matches).toList();
    final count = category.recipes.length;
    return [
      Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Semantics(
                  header: true,
                  child: Text(
                    category.name,
                    style: TextStyle(
                      color: colors.onSurface,
                      fontSize: 26,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                Text(
                  '$count saved ${count == 1 ? 'recipe' : 'recipes'}',
                  style: TextStyle(color: colors.onSurfaceVariant),
                ),
              ],
            ),
          ),
          IconButton.outlined(
            tooltip: 'Rename category',
            onPressed: category.isDefault
                ? null
                : () => renameCategory(category),
            style: IconButton.styleFrom(
              backgroundColor: Colors.white,
              side: BorderSide(color: colors.outlineVariant),
            ),
            icon: Icon(Icons.edit_outlined, color: colors.onSurface),
          ),
          const SizedBox(width: 8),
          IconButton.outlined(
            tooltip: 'Delete category',
            onPressed: category.isDefault
                ? null
                : () => deleteCategory(category),
            style: IconButton.styleFrom(
              backgroundColor: Colors.white,
              side: BorderSide(color: colors.outlineVariant),
            ),
            icon: Icon(Icons.delete_outline, color: colors.error),
          ),
        ],
      ),
      const SizedBox(height: 16),
      if (count > 0) ...[
        TextField(
          controller: _search,
          textInputAction: TextInputAction.search,
          onSubmitted: (_) => FocusScope.of(context).unfocus(),
          onChanged: (value) => setState(() => query = value),
          decoration: InputDecoration(
            hintText: 'Search in ${category.name}',
            prefixIcon: const Icon(Icons.search),
            suffixIcon: query.isEmpty
                ? null
                : IconButton(
                    tooltip: 'Clear search',
                    onPressed: clearSearch,
                    icon: const Icon(Icons.close),
                  ),
            filled: true,
            fillColor: Colors.white,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: BorderSide(color: colors.outlineVariant),
            ),
          ),
        ),
        const SizedBox(height: 16),
      ],
      if (count == 0)
        _EmptyState(
          icon: Icons.bookmark_border,
          message: 'No recipes in this category yet.',
        )
      else if (recipes.isEmpty)
        _EmptyState(
          icon: Icons.search_off,
          message: 'No matching recipes.',
          action: TextButton(
            onPressed: clearSearch,
            child: const Text('Show all recipes'),
          ),
        ),
      for (final recipe in recipes)
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: BookmarkCard(
            recipe: recipe,
            removeLabel: 'Remove ${recipe.name} from ${category.name}',
            onRemove: () => removeRecipe(category, recipe),
            onTap: () => openDetail(recipe),
          ),
        ),
    ];
  }
}

class _CategoriesCard extends StatelessWidget {
  const _CategoriesCard({
    required this.categories,
    required this.selected,
    required this.onSelect,
    required this.onCreate,
  });

  final List<BookmarkCategory> categories;
  final BookmarkCategory? selected;
  final ValueChanged<BookmarkCategory> onSelect;
  final VoidCallback? onCreate;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Card(
      margin: EdgeInsets.zero,
      elevation: 0,
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
        side: BorderSide(color: colors.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 16, 18, 18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Categories',
                    style: TextStyle(
                      color: colors.onSurface,
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                if (onCreate != null)
                  FilledButton.icon(
                    onPressed: onCreate,
                    icon: const Icon(Icons.add),
                    label: const Text('New'),
                  ),
              ],
            ),
            const SizedBox(height: 14),
            if (categories.isEmpty)
              Text(
                'No categories yet. Create one to start saving recipes.',
                style: TextStyle(color: colors.onSurfaceVariant),
              )
            else
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (final category in categories)
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: _CategoryChip(
                          category: category,
                          selected: category == selected,
                          onTap: () => onSelect(category),
                        ),
                      ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _CategoryChip extends StatelessWidget {
  const _CategoryChip({
    required this.category,
    required this.selected,
    required this.onTap,
  });

  final BookmarkCategory category;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return ChoiceChip(
      selected: selected,
      onSelected: (_) => onTap(),
      showCheckmark: false,
      backgroundColor: Colors.white,
      selectedColor: colors.primary,
      shape: StadiumBorder(
        side: BorderSide(
          color: selected ? colors.primary : colors.outlineVariant,
        ),
      ),
      label: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            category.name,
            style: TextStyle(
              color: selected ? colors.onPrimary : colors.onSurface,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(
              color: colors.secondary,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              '${category.recipes.length}',
              style: TextStyle(
                color: colors.onSecondary,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.icon, required this.message, this.action});

  final IconData icon;
  final String message;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          Icon(icon, size: 36, color: colors.onSurfaceVariant),
          const SizedBox(height: 12),
          Text(
            message,
            textAlign: TextAlign.center,
            style: TextStyle(color: colors.onSurface),
          ),
          ?action,
        ],
      ),
    );
  }
}

class CategoryNameDialog extends StatefulWidget {
  const CategoryNameDialog({
    super.key,
    required this.title,
    required this.store,
    this.editing,
  });

  final String title;
  final BookmarksStore store;
  final BookmarkCategory? editing;

  @override
  State<CategoryNameDialog> createState() => _CategoryNameDialogState();
}

class _CategoryNameDialogState extends State<CategoryNameDialog> {
  late final _controller = TextEditingController(text: widget.editing?.name);
  String? error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void submit() {
    final message = widget.store.validateName(
      _controller.text,
      editing: widget.editing,
    );
    if (message != null) {
      setState(() => error = message);
      return;
    }
    Navigator.pop(context, _controller.text.trim());
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: TextField(
        controller: _controller,
        autofocus: true,
        maxLength: BookmarksStore.maxNameLength,
        textInputAction: TextInputAction.done,
        onSubmitted: (_) => submit(),
        decoration: InputDecoration(
          labelText: 'Category name',
          errorText: error,
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(onPressed: submit, child: const Text('Save')),
      ],
    );
  }
}
