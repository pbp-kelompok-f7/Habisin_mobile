import 'dart:async';

import 'package:flutter/material.dart';
import 'package:habisin_mobile/features/auth/services/auth_service.dart';
import 'package:habisin_mobile/features/planner/services/recipe_catalog.dart';
import 'package:habisin_mobile/shared/models/recipe.dart';
import 'package:habisin_mobile/shared/widgets/recipe_thumbnail.dart';

class RecipePicker extends StatefulWidget {
  const RecipePicker({
    super.key,
    required this.recipes,
    required this.slotLabel,
    required String this.dayLabel,
  });

  const RecipePicker.catalog({super.key, required this.recipes})
    : slotLabel = 'Katalog resep',
      dayLabel = null;

  final List<MealRecipe> recipes;
  final String slotLabel;
  final String? dayLabel;

  @override
  State<RecipePicker> createState() => _RecipePickerState();
}

class _RecipePickerState extends State<RecipePicker> {
  final _controller = TextEditingController();
  Timer? _debounce;
  String _query = '';
  bool _showSaved = false;
  Future<List<MealRecipe>>? _savedRecipes;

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
      _savedRecipes = null;
      _showSaved = false;
    });
  }

  @override
  void dispose() {
    AuthService.instance.removeListener(_sessionChanged);
    _debounce?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _applyQuery(String value) {
    _debounce?.cancel();
    final query = value.trim().toLowerCase();
    if (query != _query) setState(() => _query = query);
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
    final recipes = _query.isEmpty
        ? source
        : source.where((recipe) {
            final searchable = [
              recipe.name,
              ...recipe.ingredients,
            ].join(' ').toLowerCase();
            return terms.every(searchable.contains);
          }).toList();
    return Scaffold(
      backgroundColor: colors.surface,
      appBar: AppBar(title: const Text('Habisin')),
      body: SafeArea(
        top: false,
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 680),
            child: ListView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
              children: [
                if (widget.dayLabel case final day?)
                  Text(
                    day,
                    style: Theme.of(context).textTheme.bodyLarge
                        ?.copyWith(color: colors.onSurfaceVariant),
                  ),
                Semantics(
                  header: true,
                  child: Text(
                    widget.slotLabel,
                    style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                      color: colors.onSurface,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const SizedBox(height: 22),
                if (widget.dayLabel != null &&
                    AuthService.instance.isLoggedIn) ...[
                  SegmentedButton<bool>(
                    showSelectedIcon: false,
                    segments: const [
                      ButtonSegment(value: false, label: Text('Katalog')),
                      ButtonSegment(
                        value: true,
                        label: Text('Resep tersimpan'),
                      ),
                    ],
                    selected: {_showSaved},
                    onSelectionChanged: (selection) =>
                        setState(() => _showSaved = selection.single),
                  ),
                  const SizedBox(height: 16),
                ],
                TextField(
                  controller: _controller,
                  textInputAction: TextInputAction.search,
                  onSubmitted: (value) {
                    _applyQuery(value);
                    FocusScope.of(context).unfocus();
                  },
                  onChanged: _scheduleSearch,
                  decoration: InputDecoration(
                    labelText: 'Cari resep atau bahan',
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: ValueListenableBuilder<TextEditingValue>(
                      valueListenable: _controller,
                      builder: (context, value, _) => value.text.isEmpty
                          ? const SizedBox.shrink()
                          : IconButton(
                              tooltip: 'Hapus pencarian',
                              onPressed: _clearSearch,
                              icon: const Icon(Icons.close),
                            ),
                    ),
                    filled: true,
                    fillColor: Colors.white,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                if (_showSaved && saved.connectionState != ConnectionState.done)
                  const LinearProgressIndicator(
                    semanticsLabel: 'Memuat resep tersimpan',
                  )
                else if (_showSaved && saved.hasError)
                  Column(
                    children: [
                      const Text('Resep tersimpan belum bisa dimuat.'),
                      TextButton(
                        onPressed: () => setState(() => _savedRecipes = null),
                        child: const Text('Coba lagi'),
                      ),
                    ],
                  )
                else ...[
                  if (_query.isNotEmpty && recipes.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Semantics(
                        liveRegion: true,
                        label: '${recipes.length} resep ditemukan',
                        excludeSemantics: true,
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: AnimatedSwitcher(
                            duration: MediaQuery.disableAnimationsOf(context)
                                ? Duration.zero
                                : const Duration(milliseconds: 140),
                            child: Text(
                              '${recipes.length} resep ditemukan',
                              key: ValueKey(recipes.length),
                              style: Theme.of(context).textTheme.bodyMedium
                                  ?.copyWith(color: colors.onSurfaceVariant),
                            ),
                          ),
                        ),
                      ),
                    ),
                  if (recipes.isEmpty)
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
                                ? 'Belum ada resep tersimpan di akun ini.'
                                : _query.isEmpty
                                ? 'Belum ada resep yang tersedia.'
                                : 'Tidak ada resep yang cocok.',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: colors.onSurface),
                          ),
                          if (_query.isNotEmpty && source.isNotEmpty)
                            TextButton(
                              onPressed: _clearSearch,
                              child: const Text('Tampilkan semua resep'),
                            ),
                        ],
                      ),
                    ),
                  for (final recipe in recipes)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: _RecipeOption(
                        recipe: recipe,
                        onTap: widget.dayLabel == null
                            ? null
                            : () => Navigator.pop<MealRecipe>(context, recipe),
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
}

class _RecipeOption extends StatelessWidget {
  const _RecipeOption({required this.recipe, required this.onTap});

  final MealRecipe recipe;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final content = Padding(
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          RecipeThumbnail(recipe: recipe),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  recipe.name,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: colors.onSurface,
                    height: 1.2,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 5),
                if (recipe.minutes != null)
                  Text(
                    '${recipe.minutes} menit',
                    style: TextStyle(color: colors.onSurfaceVariant),
                  ),
                if (recipe.ingredients.isNotEmpty)
                  Text(
                    recipe.ingredients.join(', '),
                    style: Theme.of(context).textTheme.bodySmall
                        ?.copyWith(color: colors.onSurfaceVariant),
                  ),
              ],
            ),
          ),
          if (onTap != null) ...[
            const SizedBox(width: 6),
            Icon(Icons.add_circle_outline, color: colors.onSurface, size: 20),
          ],
        ],
      ),
    );

    return Material(
      color: Colors.white,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: colors.outlineVariant),
      ),
      child: onTap == null
          ? content
          : Semantics(
              button: true,
              child: InkWell(onTap: onTap, child: content),
            ),
    );
  }
}
