import 'package:material_ui/material_ui.dart';
import 'package:habisin_mobile/features/bookmarks/models/bookmarks_store.dart';
import 'package:habisin_mobile/features/bookmarks/screens/bookmarks_screen.dart';
import 'package:habisin_mobile/shared/models/recipe.dart';

Future<void> showSaveToCategorySheet(
  BuildContext context, {
  required BookmarksStore store,
  required MealRecipe recipe,
}) {
  final session = store.session;
  store.load(refresh: true);
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    backgroundColor: Theme.of(context).colorScheme.surface,
    builder: (context) => ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        if (session != store.session) {
          return const SafeArea(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Text('Your account changed. Reopen bookmarks.'),
            ),
          );
        }
        if (store.loading || !store.ready) {
          return SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: store.loadError == null
                  ? const LinearProgressIndicator()
                  : Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(store.loadError!),
                        TextButton(
                          onPressed: () => store.load(refresh: true),
                          child: const Text('Try again'),
                        ),
                      ],
                    ),
            ),
          );
        }
        return SaveToCategorySheet(store: store, recipe: recipe);
      },
    ),
  );
}

class SaveToCategorySheet extends StatefulWidget {
  const SaveToCategorySheet({
    super.key,
    required this.store,
    required this.recipe,
  });

  final BookmarksStore store;
  final MealRecipe recipe;

  @override
  State<SaveToCategorySheet> createState() => _SaveToCategorySheetState();
}

class _SaveToCategorySheetState extends State<SaveToCategorySheet> {
  late final Set<BookmarkCategory> chosen = {
    for (final category in widget.store.categories)
      if (category.contains(widget.recipe)) category,
  };
  String? error;

  void toggle(BookmarkCategory category) {
    setState(() {
      if (!chosen.remove(category)) chosen.add(category);
    });
  }

  Future<void> createCategory() async {
    final session = widget.store.session;
    final name = await showDialog<String>(
      context: context,
      builder: (_) =>
          CategoryNameDialog(title: 'New list', store: widget.store),
    );
    if (!mounted || name == null || session != widget.store.session) return;
    try {
      final category = await widget.store.create(name);
      if (mounted) {
        setState(() {
          chosen.add(category);
          error = null;
        });
      }
    } on Exception catch (failure) {
      if (mounted) setState(() => error = failure.toString());
    }
  }

  Future<void> save() async {
    try {
      await widget.store.saveTo(widget.recipe, chosen);
      if (mounted) Navigator.pop(context);
    } on Exception catch (failure) {
      if (mounted) setState(() => error = failure.toString());
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final saveLabel = chosen.isEmpty
        ? 'Save'
        : 'Save to ${chosen.length} ${chosen.length == 1 ? 'list' : 'lists'}';
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Save to...',
                    style: TextStyle(
                      color: colors.onSurface,
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                IconButton.filled(
                  tooltip: 'Close',
                  onPressed: () => Navigator.pop(context),
                  style: IconButton.styleFrom(
                    backgroundColor: colors.secondary,
                    foregroundColor: colors.onSecondary,
                  ),
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              'Choose one or more lists for "${widget.recipe.name}".',
              style: TextStyle(color: colors.onSurfaceVariant),
            ),
            const SizedBox(height: 8),
            Flexible(
              child: ListView(
                shrinkWrap: true,
                children: [
                  for (final category in widget.store.categories)
                    _CategoryOption(
                      category: category,
                      checked: chosen.contains(category),
                      onTap: widget.store.saving
                          ? null
                          : () => toggle(category),
                    ),
                ],
              ),
            ),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: widget.store.saving ? null : createCategory,
                style: TextButton.styleFrom(
                  foregroundColor: colors.onSurface,
                  padding: EdgeInsets.zero,
                  textStyle: const TextStyle(fontWeight: FontWeight.w700),
                ),
                icon: const Icon(Icons.add),
                label: const Text('New list'),
              ),
            ),
            const SizedBox(height: 16),
            if (error != null)
              Text(error!, style: TextStyle(color: colors.error)),
            FilledButton(
              onPressed: widget.store.saving ? null : save,
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(54),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                textStyle: const TextStyle(fontWeight: FontWeight.w800),
              ),
              child: Text(widget.store.saving ? 'Saving…' : saveLabel),
            ),
          ],
        ),
      ),
    );
  }
}

class _CategoryOption extends StatelessWidget {
  const _CategoryOption({
    required this.category,
    required this.checked,
    required this.onTap,
  });

  final BookmarkCategory category;
  final bool checked;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return CheckboxListTile(
      value: checked,
      onChanged: onTap == null ? null : (_) => onTap!(),
      contentPadding: EdgeInsets.zero,
      controlAffinity: ListTileControlAffinity.leading,
      activeColor: colors.primary,
      title: Text(
        category.name,
        style: TextStyle(color: colors.onSurface, fontSize: 16),
      ),
      secondary: Text(
        '${category.recipes.length} ${category.recipes.length == 1 ? 'recipe' : 'recipes'}',
        style: TextStyle(color: colors.onSurfaceVariant, fontSize: 12),
      ),
    );
  }
}
