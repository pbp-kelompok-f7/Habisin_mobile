import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:habisin_mobile/features/auth/services/auth_service.dart';
import 'package:habisin_mobile/features/discovery/models/discovery.dart';
import 'package:habisin_mobile/features/discovery/services/discovery_api.dart';
import 'package:habisin_mobile/features/planner/services/recipe_catalog.dart';
import 'package:habisin_mobile/shared/models/recipe.dart';
import 'package:habisin_mobile/shared/widgets/recipe_thumbnail.dart';
import 'package:http/http.dart' as http;

class RecipePicker extends StatefulWidget {
  const RecipePicker({
    super.key,
    required this.recipes,
    required this.slotLabel,
    required String this.dayLabel,
  });

  const RecipePicker.catalog({super.key, required this.recipes})
    : slotLabel = 'Recipe catalog',
      dayLabel = null;

  static Future<MealRecipe?> showForSlot(
    BuildContext context, {
    required List<MealRecipe> recipes,
    required String dayLabel,
    required String slotLabel,
  }) {
    return showModalBottomSheet<MealRecipe>(
      context: context,
      useRootNavigator: true,
      useSafeArea: true,
      isScrollControlled: true,
      constraints: const BoxConstraints(maxWidth: 640),
      barrierColor: const Color(0x9950614A),
      backgroundColor: const Color(0xFFFFFCF6),
      clipBehavior: Clip.antiAlias,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (context) {
        final keyboard = MediaQuery.viewInsetsOf(context).bottom;
        return Padding(
          padding: EdgeInsets.only(bottom: keyboard),
          child: FractionallySizedBox(
            heightFactor: keyboard > 0 ? 1 : .74,
            child: RecipePicker(
              recipes: recipes,
              dayLabel: dayLabel,
              slotLabel: slotLabel,
            ),
          ),
        );
      },
    );
  }

  final List<MealRecipe> recipes;
  final String slotLabel;
  final String? dayLabel;

  @override
  State<RecipePicker> createState() => _RecipePickerState();
}

class _RecipePickerState extends State<RecipePicker> {
  final _controller = TextEditingController();
  final _client = http.Client();
  late final _discovery = DiscoveryApi(client: _client);
  Timer? _debounce;
  String _query = '';
  MealRecipe? _selected;
  bool _showSaved = false;
  Future<List<MealRecipe>>? _savedRecipes;
  RecipePage? _page;
  bool _searching = false;
  String? _searchError;
  int _searchVersion = 0;

  @override
  void initState() {
    super.initState();
    AuthService.instance.addListener(_sessionChanged);
  }

  void _sessionChanged() {
    _debounce?.cancel();
    _controller.clear();
    setState(() {
      _query = '';
      _selected = null;
      _savedRecipes = null;
      _showSaved = false;
      _resetSearch();
    });
  }

  @override
  void dispose() {
    AuthService.instance.removeListener(_sessionChanged);
    _debounce?.cancel();
    _controller.dispose();
    _client.close();
    super.dispose();
  }

  void _resetSearch() {
    _searchVersion++;
    _page = null;
    _searching = false;
    _searchError = null;
  }

  Future<void> _searchCatalog() async {
    if (_showSaved || _query.isEmpty || !AuthService.instance.isLoggedIn) {
      return;
    }
    final version = ++_searchVersion;
    final previous = _page;
    setState(() {
      _searching = true;
      _searchError = null;
    });
    try {
      final page = await _discovery.getRecipes(
        query: _query,
        page: (previous?.page ?? 0) + 1,
      );
      if (mounted && version == _searchVersion) {
        setState(() => _page = previous?.append(page) ?? page);
      }
    } catch (error) {
      if (mounted && version == _searchVersion) {
        setState(() => _searchError = describeError(error));
      }
    } finally {
      if (mounted && version == _searchVersion) {
        setState(() => _searching = false);
      }
    }
  }

  void _applyQuery(String value) {
    _debounce?.cancel();
    final query = value.trim().toLowerCase();
    if (query == _query) return;
    setState(() {
      _query = query;
      _selected = null;
      _resetSearch();
    });
    _searchCatalog();
  }

  void _selectSource(Set<bool> selected) {
    _debounce?.cancel();
    setState(() {
      _showSaved = selected.single;
      _selected = null;
      _query = _controller.text.trim().toLowerCase();
      _resetSearch();
    });
    _searchCatalog();
  }

  void _scheduleSearch(String value) {
    _debounce?.cancel();
    if (value.trim().isEmpty) {
      _applyQuery('');
      return;
    }
    _debounce = Timer(
      const Duration(milliseconds: 180),
      () => _applyQuery(value),
    );
  }

  void _clearSearch() {
    _controller.clear();
    _applyQuery('');
  }

  @override
  Widget build(BuildContext context) {
    if (!_showSaved) {
      return _buildPicker(
        context,
        const AsyncSnapshot<List<MealRecipe>>.nothing(),
      );
    }
    return FutureBuilder<List<MealRecipe>>(
      future: _savedRecipes ??= fetchSavedPlannerRecipes(),
      builder: _buildPicker,
    );
  }

  Widget _buildPicker(
    BuildContext context,
    AsyncSnapshot<List<MealRecipe>> saved,
  ) {
    final colors = Theme.of(context).colorScheme;
    final source = _showSaved
        ? saved.data ?? const <MealRecipe>[]
        : widget.recipes;
    final terms = _query.split(RegExp(r'\s+'));
    final localMatches = _query.isEmpty
        ? source
        : source.where((recipe) {
            final searchable = [
              recipe.name,
              ...recipe.ingredients,
            ].join(' ').toLowerCase();
            return terms.every(searchable.contains);
          }).toList();
    final byId = <String, MealRecipe>{};
    for (final recipe in _page?.recipes ?? const <DiscoveryRecipe>[]) {
      final meal = recipe.toPlannerRecipe();
      byId[meal.id] = meal;
    }
    for (final recipe in localMatches) {
      byId.putIfAbsent(recipe.id, () => recipe);
    }
    final recipes = byId.values;
    final resultCount = _page?.hasNext == true
        ? '${recipes.length} ${recipes.length == 1 ? 'recipe' : 'recipes'} shown'
        : '${recipes.length} ${recipes.length == 1 ? 'recipe' : 'recipes'} found';
    final slotPicker = widget.dayLabel != null;
    final matched = {
      for (final item in _page?.recipes ?? const <DiscoveryRecipe>[])
        'mealdb:${item.id}': item,
    };
    final items = ListView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: const EdgeInsets.fromLTRB(18, 10, 18, 12),
      children: [
        if (slotPicker) ...[
          Row(
            children: [
              Expanded(
                child: Semantics(
                  header: true,
                  child: Text(
                    '${widget.slotLabel} · ${widget.dayLabel}',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: const Color(0xFF233B30),
                    ),
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Close recipe picker',
                onPressed: () => Navigator.pop(context),
                style: IconButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                  backgroundColor: const Color(0xFFF0E9DA),
                ),
                icon: const Icon(Icons.close, size: 18),
              ),
            ],
          ),
          if (AuthService.instance.isLoggedIn) ...[
            const SizedBox(height: 12),
            _PickerTabs(
              saved: _showSaved,
              onChanged: (value) => _selectSource({value}),
            ),
          ],
          const SizedBox(height: 14),
        ] else ...[
          Text(
            widget.slotLabel,
            style: Theme.of(context).textTheme.headlineMedium
                ?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 16),
        ],
        TextField(
          controller: _controller,
          maxLength: 100,
          textInputAction: TextInputAction.search,
          onSubmitted: (value) {
            _applyQuery(value);
            FocusScope.of(context).unfocus();
          },
          onChanged: _scheduleSearch,
          decoration: InputDecoration(
            hintText: slotPicker
                ? 'Search recipes'
                : 'Search recipes or ingredients',
            counterText: '',
            isDense: true,
            prefixIcon: const Icon(Icons.search),
            suffixIcon: ValueListenableBuilder<TextEditingValue>(
              valueListenable: _controller,
              builder: (context, value, _) => value.text.isEmpty
                  ? const SizedBox.shrink()
                  : IconButton(
                      tooltip: 'Clear search',
                      onPressed: _clearSearch,
                      icon: const Icon(Icons.close),
                    ),
            ),
            filled: true,
            fillColor: Colors.white,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: Color(0xFFDDD9CA)),
            ),
          ),
        ),
        const SizedBox(height: 14),
        if (_showSaved && saved.connectionState != ConnectionState.done)
          const LinearProgressIndicator(semanticsLabel: 'Loading saved recipes')
        else if (_showSaved && saved.hasError)
          Column(
            children: [
              const Text('Saved recipes could not be loaded.'),
              TextButton(
                onPressed: () => setState(() => _savedRecipes = null),
                child: const Text('Try again'),
              ),
            ],
          )
        else ...[
          if (_searching)
            const LinearProgressIndicator(
              semanticsLabel: 'Searching recipes on the server',
            ),
          if (_searchError case final error?)
            Column(
              children: [
                Text(error, textAlign: TextAlign.center),
                if (recipes.isNotEmpty)
                  Text(
                    _page == null
                        ? 'Showing results from the on-device catalog.'
                        : 'Previous results are still available.',
                  ),
                TextButton(
                  onPressed: _searchCatalog,
                  child: const Text('Try again'),
                ),
              ],
            ),
          if (_query.isNotEmpty && recipes.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Semantics(
                liveRegion: true,
                label: resultCount,
                excludeSemantics: true,
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: AnimatedSwitcher(
                    duration: MediaQuery.disableAnimationsOf(context)
                        ? Duration.zero
                        : const Duration(milliseconds: 140),
                    child: Text(
                      resultCount,
                      key: ValueKey(resultCount),
                      style: Theme.of(context).textTheme.bodyMedium
                          ?.copyWith(color: colors.onSurfaceVariant),
                    ),
                  ),
                ),
              ),
            ),
          if (recipes.isEmpty && !_searching && _searchError == null)
            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  Icon(
                    Icons.search_off,
                    size: 36,
                    color: colors.onSurfaceVariant,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    _showSaved && source.isEmpty
                        ? 'No saved recipes on this account yet.'
                        : _query.isEmpty
                        ? 'No recipes available yet.'
                        : 'No matching recipes.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: colors.onSurface),
                  ),
                  if (_query.isNotEmpty && source.isNotEmpty)
                    TextButton(
                      onPressed: _clearSearch,
                      child: const Text('Show all recipes'),
                    ),
                ],
              ),
            ),
          for (final recipe in recipes)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: _RecipeOption(
                recipe: recipe,
                selected: _selected?.id == recipe.id,
                match: matched[recipe.id],
                catalogPreview:
                    slotPicker &&
                    !_showSaved &&
                    AuthService.instance.isLoggedIn &&
                    !matched.containsKey(recipe.id),
                onTap: slotPicker
                    ? () {
                        FocusScope.of(context).unfocus();
                        setState(() => _selected = recipe);
                      }
                    : null,
              ),
            ),
          if (_page?.hasNext == true && !_searching && _searchError == null)
            TextButton(
              onPressed: _searchCatalog,
              child: const Text('Load more recipes'),
            ),
        ],
      ],
    );
    if (!slotPicker) {
      return Scaffold(
        backgroundColor: colors.surface,
        appBar: AppBar(title: const Text('Habisin')),
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 680),
              child: items,
            ),
          ),
        ),
      );
    }
    return Material(
      color: const Color(0xFFFFFCF6),
      child: SafeArea(
        top: false,
        child: Column(
          children: [
            const SizedBox(height: 10),
            Container(
              width: 38,
              height: 4,
              decoration: BoxDecoration(
                color: const Color(0xFFD1CCBE),
                borderRadius: BorderRadius.circular(4),
              ),
            ),
            Expanded(child: items),
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 4, 18, 12),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: _selected == null
                      ? null
                      : () => Navigator.pop(context, _selected),
                  style: FilledButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      vertical: 15,
                      horizontal: 12,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    backgroundColor: const Color(0xFF304B3D),
                    foregroundColor: Colors.white,
                  ),
                  child: Text(
                    'Add to ${widget.slotLabel.toLowerCase()}',
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PickerTabs extends StatelessWidget {
  const _PickerTabs({required this.saved, required this.onChanged});
  final bool saved;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0xFFF2EDDF),
      borderRadius: BorderRadius.circular(14),
      child: Padding(
        padding: const EdgeInsets.all(4),
        child: Row(
          children: [
            for (final (value, title) in [
              (false, 'Matches fridge'),
              (true, 'Bookmarks'),
            ])
              Expanded(
                child: Semantics(
                  button: true,
                  selected: value == saved,
                  child: Material(
                    color: value == saved ? Colors.white : Colors.transparent,
                    borderRadius: BorderRadius.circular(10),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(10),
                      onTap: () {
                        if (value != saved) onChanged(value);
                      },
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 4,
                          vertical: 10,
                        ),
                        child: Text(
                          title,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontWeight: value == saved
                                ? FontWeight.w700
                                : FontWeight.w500,
                            color: const Color(0xFF304B3D),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _RecipeOption extends StatelessWidget {
  const _RecipeOption({
    required this.recipe,
    required this.onTap,
    required this.selected,
    required this.catalogPreview,
    this.match,
  });

  final MealRecipe recipe;
  final VoidCallback? onTap;
  final bool selected;
  final bool catalogPreview;
  final DiscoveryRecipe? match;

  @override
  Widget build(BuildContext context) {
    const ink = Color(0xFF304B3D);
    final colors = Theme.of(context).colorScheme;
    final metadata = [
      if (catalogPreview) 'Catalog',
      if (recipe.minutes case final minutes?) '$minutes min',
      if (recipe.ingredients.isNotEmpty)
        '${recipe.ingredients.length} ${recipe.ingredients.length == 1 ? 'ingredient' : 'ingredients'}',
    ].join(' · ');
    final content = Padding(
      padding: const EdgeInsets.all(10),
      child: Row(
        children: [
          RecipeThumbnail(recipe: recipe, size: 70),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  recipe.name,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: ink,
                    height: 1.15,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                if (metadata.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      metadata,
                      style: Theme.of(context).textTheme.bodySmall
                          ?.copyWith(color: colors.onSurfaceVariant),
                    ),
                  ),
                if (match != null && match!.total > 0)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: const Color(0xFFF7E7BF),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 2,
                        ),
                        child: Text(
                          '${match!.have}/${match!.total} ${match!.total == 1 ? 'ingredient' : 'ingredients'} in fridge',
                          style: Theme.of(context).textTheme.labelSmall
                              ?.copyWith(color: const Color(0xFF654518)),
                        ),
                      ),
                    ),
                  ),
                if (onTap == null && recipe.ingredients.isNotEmpty)
                  Text(
                    recipe.ingredients.join(', '),
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
              ],
            ),
          ),
          if (onTap != null) ...[
            const SizedBox(width: 8),
            CircleAvatar(
              radius: 15,
              backgroundColor: selected ? ink : const Color(0xFFF2EDDF),
              child: Icon(
                selected ? Icons.check : Icons.add,
                size: 19,
                color: selected ? Colors.white : ink,
              ),
            ),
          ],
        ],
      ),
    );
    return Material(
      color: Colors.white,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: selected ? ink : const Color(0xFFE3DFD3),
          width: selected ? 2 : 1,
        ),
      ),
      child: onTap == null
          ? content
          : Semantics(
              button: true,
              selected: selected,
              child: InkWell(onTap: onTap, child: content),
            ),
    );
  }
}
