import 'dart:async';

import 'package:flutter/material.dart';
import 'package:habisin_mobile/features/auth/screens/login_screen.dart';
import 'package:habisin_mobile/features/auth/services/auth_service.dart';
import 'package:habisin_mobile/features/bookmarks/models/bookmarks_store.dart';
import 'package:habisin_mobile/features/discovery/models/discovery.dart';
import 'package:habisin_mobile/features/discovery/services/discovery_api.dart';
import 'package:habisin_mobile/features/discovery/widgets/discovery_recipe_card.dart';
import 'package:habisin_mobile/features/discovery/widgets/fridge_ingredients_card.dart';
import 'package:habisin_mobile/features/discovery/widgets/save_to_category_sheet.dart';
import 'package:habisin_mobile/features/recipe_detail/screens/recipe_detail_screen.dart';
import 'package:habisin_mobile/shared/models/recipe.dart';

class MyHomePage extends StatefulWidget {
  const MyHomePage({
    super.key,
    required this.bookmarks,
    this.api,
    this.onOpenFridge,
    this.onPlanRecipe,
    this.onOpenSavedMeals,
  });

  final BookmarksStore bookmarks;
  final DiscoveryApi? api;
  final VoidCallback? onOpenFridge;
  final ValueChanged<MealRecipe>? onPlanRecipe;
  final VoidCallback? onOpenSavedMeals;

  @override
  State<MyHomePage> createState() => _MyHomePageState();
}

class _MyHomePageState extends State<MyHomePage> {
  final _search = TextEditingController();
  Timer? _searchTimer;
  late final DiscoveryApi api = widget.api ?? DiscoveryApi();
  late List<FridgeIngredient> fridge = _initialFridge();
  final selected = <String>{};
  Set<String>? _guestSearchIngredients;
  String query = '';
  Future<RecipePage>? _recipesFuture;
  bool _loadingMore = false;

  bool get _hasCriteria => query.isNotEmpty || selected.isNotEmpty;

  @override
  void initState() {
    super.initState();
    widget.bookmarks.addListener(_refresh);
    AuthService.instance.addListener(_onAuthChanged);
    _recipesFuture = _firstPage();
  }

  @override
  void dispose() {
    _searchTimer?.cancel();
    widget.bookmarks.removeListener(_refresh);
    AuthService.instance.removeListener(_onAuthChanged);
    _search.dispose();
    super.dispose();
  }

  void _refresh() => setState(() {});

  List<FridgeIngredient> _initialFridge() =>
      AuthService.instance.isLoggedIn ? sampleFridge() : [];

  void _onAuthChanged() {
    final retained = AuthService.instance.isLoggedIn
        ? _guestSearchIngredients
        : null;
    _guestSearchIngredients = null;
    update(() {
      fridge = _initialFridge();
      selected.clear();
      if (retained != null) {
        selected.addAll(retained);
        final known = fridge.map((ingredient) => ingredient.name).toSet();
        fridge.addAll(
          retained
              .where((name) => !known.contains(name))
              .map(FridgeIngredient.new),
        );
      }
    });
  }

  Future<RecipePage>? _firstPage() {
    if (!_hasCriteria) return null;
    return api.getRecipes(query: query, ingredients: selected);
  }

  Future<void> _reload() async {
    final future = _firstPage();
    setState(() {
      _loadingMore = false;
      _recipesFuture = future;
    });
    await future?.then((_) {}, onError: (_) {});
  }

  void loadMore(RecipePage current) {
    final next = api
        .getRecipes(query: query, ingredients: selected, page: current.page + 1)
        .then(current.append);
    setState(() {
      _loadingMore = true;
      _recipesFuture = next;
    });
  }

  void update(VoidCallback change) {
    setState(change);
    _reload();
  }

  void applySearch() {
    final text = _search.text.trim();
    if (text != query) update(() => query = text);
  }

  void scheduleSearch(String text) {
    _searchTimer?.cancel();
    if (text.trim().isEmpty) {
      applySearch();
    } else {
      _searchTimer = Timer(const Duration(milliseconds: 450), applySearch);
    }
  }

  void runSearch() {
    _searchTimer?.cancel();
    FocusScope.of(context).unfocus();
    applySearch();
  }

  void toggleIngredient(String name) {
    update(() {
      if (!selected.remove(name)) selected.add(name);
    });
  }

  void clearFilters() {
    _searchTimer?.cancel();
    _search.clear();
    update(() {
      query = '';
      selected.clear();
    });
  }

  void openDetail(DiscoveryRecipe recipe) {
    final onPlanRecipe = widget.onPlanRecipe;
    Navigator.of(context, rootNavigator: true).push<void>(
      MaterialPageRoute(
        builder: (_) => RecipeDetailScreen(
          recipe: recipe,
          api: api,
          bookmarks: widget.bookmarks,
          onPlan: onPlanRecipe == null
              ? null
              : () => onPlanRecipe(recipe.toPlannerRecipe()),
          onOpenSavedMeals: widget.onOpenSavedMeals,
        ),
      ),
    );
  }

  Future<void> addIngredient() async {
    final name = await showDialog<String>(
      context: context,
      builder: (_) => const _AddIngredientDialog(),
    );
    if (!mounted || name == null) return;
    final exists = fridge.any((item) => item.name == name);
    update(() {
      if (!exists) fridge.add(FridgeIngredient(name));
      selected.add(name);
    });
  }

  Future<void> _signInForSearch() async {
    final auth = AuthService.instance;
    final token = auth.token;
    final profile = auth.profile;
    _guestSearchIngredients = token == null ? Set.of(selected) : null;
    await Navigator.of(context, rootNavigator: true).push<void>(
      MaterialPageRoute(
        builder: (_) => const LoginScreen(returnOnSuccess: true),
      ),
    );
    _guestSearchIngredients = null;
    // A successful login can refresh the profile while reissuing the same token.
    // A changed token already triggers _onAuthChanged and reloads the search.
    if (mounted &&
        token != null &&
        auth.token == token &&
        !identical(auth.profile, profile)) {
      await _reload();
    }
  }

  Widget _results() {
    if (_recipesFuture == null) {
      return const _Notice(
        icon: Icons.search,
        title: 'Mulai cari resep',
        message: 'Ketik nama resep atau bahan, atau pilih bahan dari kulkasmu.',
      );
    }
    return FutureBuilder<RecipePage>(
      future: _recipesFuture,
      builder: (context, snapshot) {
        final waiting = snapshot.connectionState == ConnectionState.waiting;
        if (waiting && !_loadingMore) {
          return const Padding(
            padding: EdgeInsets.all(32),
            child: Center(child: CircularProgressIndicator()),
          );
        }
        if (snapshot.hasError) {
          final error = snapshot.error;
          if (error is ApiException &&
              (error.statusCode == 401 || error.statusCode == 403)) {
            final action = AuthService.instance.isLoggedIn
                ? 'Masuk lagi'
                : 'Masuk';
            return _Notice(
              icon: Icons.lock_outline,
              title: '$action untuk mencari resep',
              message: 'Pencarianmu akan dilanjutkan setelah masuk.',
              actions: [
                FilledButton.icon(
                  onPressed: _signInForSearch,
                  icon: const Icon(Icons.login),
                  label: Text(action),
                ),
              ],
            );
          }
          return _Notice(
            icon: Icons.cloud_off_outlined,
            title: 'Gagal memuat resep',
            message: describeError(snapshot.error),
            actions: [
              FilledButton.icon(
                onPressed: _reload,
                icon: const Icon(Icons.refresh),
                label: const Text('Coba lagi'),
              ),
            ],
          );
        }
        final page = snapshot.data;
        if (page == null || page.recipes.isEmpty) return _noResults();
        return _RecipeList(
          page: page,
          loadingMore: waiting,
          bookmarks: widget.bookmarks,
          onOpen: openDetail,
          onLoadMore: () => loadMore(page),
          onOpenFridge: widget.onOpenFridge,
        );
      },
    );
  }

  Widget _noResults() {
    final colors = Theme.of(context).colorScheme;
    return _Notice(
      icon: Icons.search_off,
      title: 'Belum ada resep yang cocok',
      message: 'Coba bahan lain dari kulkas atau kata kunci lain.',
      actions: [
        FilledButton(
          onPressed: clearFilters,
          child: const Text('Hapus filter'),
        ),
        if (widget.onOpenFridge != null)
          OutlinedButton(
            onPressed: widget.onOpenFridge,
            style: OutlinedButton.styleFrom(
              backgroundColor: Colors.white,
              foregroundColor: colors.onSurface,
              side: BorderSide(color: colors.outlineVariant),
            ),
            child: const Text('Perbarui kulkas'),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Scaffold(
      backgroundColor: colors.surface,
      appBar: AppBar(title: const Text('Habisin')),
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 680),
            child: RefreshIndicator(
              onRefresh: _reload,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                padding: const EdgeInsets.fromLTRB(18, 20, 18, 32),
                children: [
                  Text(
                    'Selamat Datang!',
                    style: TextStyle(
                      color: colors.onSurface,
                      fontSize: 28,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Temukan resep dari bahan yang sudah ada di kulkasmu.',
                    style: TextStyle(color: colors.onSurfaceVariant),
                  ),
                  const SizedBox(height: 16),
                  _SearchField(
                    controller: _search,
                    onChanged: scheduleSearch,
                    onSearch: runSearch,
                  ),
                  const SizedBox(height: 16),
                  FridgeIngredientsCard(
                    fridge: fridge,
                    selected: selected,
                    onToggle: toggleIngredient,
                    onAdd: addIngredient,
                    onManage: widget.onOpenFridge,
                  ),
                  const SizedBox(height: 20),
                  const _MatchesHeader(),
                  const SizedBox(height: 14),
                  _results(),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _RecipeList extends StatelessWidget {
  const _RecipeList({
    required this.page,
    required this.loadingMore,
    required this.bookmarks,
    required this.onOpen,
    required this.onLoadMore,
    this.onOpenFridge,
  });

  final RecipePage page;
  final bool loadingMore;
  final BookmarksStore bookmarks;
  final ValueChanged<DiscoveryRecipe> onOpen;
  final VoidCallback onLoadMore;
  final VoidCallback? onOpenFridge;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final recipe in page.recipes)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: DiscoveryRecipeCard(
              recipe: recipe,
              saved: bookmarks.isSaved(
                recipe.toMealRecipe(),
                initial: recipe.bookmarked,
              ),
              onTap: () => onOpen(recipe),
              onSave: () => showSaveToCategorySheet(
                context,
                store: bookmarks,
                recipe: recipe.toMealRecipe(),
              ),
            ),
          ),
        if (onOpenFridge != null) _CantFindCard(onTap: onOpenFridge!),
        if (page.hasNext) ...[
          const SizedBox(height: 16),
          Center(
            child: OutlinedButton(
              onPressed: loadingMore ? null : onLoadMore,
              style: OutlinedButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: colors.onSurface,
                side: BorderSide(color: colors.outlineVariant),
              ),
              child: loadingMore
                  ? const SizedBox.square(
                      dimension: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Muat lebih banyak'),
            ),
          ),
        ],
      ],
    );
  }
}

class _SearchField extends StatelessWidget {
  const _SearchField({
    required this.controller,
    required this.onChanged,
    required this.onSearch,
  });

  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final VoidCallback onSearch;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(999),
      borderSide: BorderSide(color: colors.outlineVariant),
    );
    return TextField(
      controller: controller,
      textInputAction: TextInputAction.search,
      onChanged: onChanged,
      onSubmitted: (_) => onSearch(),
      decoration: InputDecoration(
        hintText: 'Cari resep atau bahan',
        prefixIcon: IconButton(
          tooltip: 'Cari resep',
          icon: const Icon(Icons.search),
          onPressed: onSearch,
        ),
        filled: true,
        fillColor: Colors.white,
        border: border,
        enabledBorder: border,
      ),
    );
  }
}

class _MatchesHeader extends StatelessWidget {
  const _MatchesHeader();

  @override
  Widget build(BuildContext context) {
    return Semantics(
      header: true,
      child: Text(
        'Cocok dengan kulkasmu',
        style: TextStyle(
          color: Theme.of(context).colorScheme.onSurface,
          fontSize: 22,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}

class _Notice extends StatelessWidget {
  const _Notice({
    required this.icon,
    required this.title,
    required this.message,
    this.actions = const [],
  });

  final IconData icon;
  final String title;
  final String message;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 28),
      decoration: BoxDecoration(
        color: colors.secondary,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: colors.primary,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(icon, color: colors.onPrimary),
          ),
          const SizedBox(height: 14),
          Text(
            title,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: colors.onSurface,
              fontSize: 18,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            message,
            textAlign: TextAlign.center,
            style: TextStyle(color: colors.onSurfaceVariant),
          ),
          if (actions.isNotEmpty) ...[
            const SizedBox(height: 16),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              alignment: WrapAlignment.center,
              children: actions,
            ),
          ],
        ],
      ),
    );
  }
}

class _CantFindCard extends StatelessWidget {
  const _CantFindCard({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.secondary,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: colors.primary,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(Icons.kitchen_outlined, color: colors.onPrimary),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Belum ketemu yang pas?',
                  style: TextStyle(
                    color: colors.onSurface,
                    fontWeight: FontWeight.w800,
                    fontSize: 16,
                  ),
                ),
                Text(
                  'Tambahkan bahan lain ke kulkasmu!',
                  style: TextStyle(
                    color: colors.onSurfaceVariant,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
          IconButton.filled(
            tooltip: 'Buka kulkas',
            onPressed: onTap,
            icon: const Icon(Icons.arrow_forward),
          ),
        ],
      ),
    );
  }
}

class _AddIngredientDialog extends StatefulWidget {
  const _AddIngredientDialog();

  @override
  State<_AddIngredientDialog> createState() => _AddIngredientDialogState();
}

class _AddIngredientDialogState extends State<_AddIngredientDialog> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void submit() {
    final name = _controller.text.trim().toLowerCase();
    if (name.isEmpty) return;
    Navigator.pop(context, name);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Tambah bahan'),
      content: TextField(
        controller: _controller,
        autofocus: true,
        textInputAction: TextInputAction.done,
        onSubmitted: (_) => submit(),
        decoration: const InputDecoration(labelText: 'Nama bahan'),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Batal'),
        ),
        FilledButton(onPressed: submit, child: const Text('Tambah')),
      ],
    );
  }
}
