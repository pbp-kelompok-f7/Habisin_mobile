import 'package:flutter/material.dart';
import 'package:habisin_mobile/features/bookmarks/models/bookmarks_store.dart';
import 'package:habisin_mobile/features/bookmarks/screens/bookmarks_screen.dart';
import 'package:habisin_mobile/shared/models/recipe.dart';

Future<void> showSaveToCategorySheet(
  BuildContext context, {
  required BookmarksStore store,
  required MealRecipe recipe,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    backgroundColor: Theme.of(context).colorScheme.surface,
    builder: (_) => SaveToCategorySheet(store: store, recipe: recipe),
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

  void toggle(BookmarkCategory category) {
    setState(() {
      if (!chosen.remove(category)) chosen.add(category);
    });
  }

  Future<void> createCategory() async {
    final name = await showDialog<String>(
      context: context,
      builder: (_) =>
          CategoryNameDialog(title: 'Daftar baru', store: widget.store),
    );
    if (!mounted || name == null) return;
    setState(() => chosen.add(widget.store.create(name)));
  }

  void save() {
    widget.store.saveTo(widget.recipe, chosen);
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final saveLabel = chosen.isEmpty
        ? 'Simpan'
        : 'Simpan ke ${chosen.length} daftar';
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
                    'Simpan ke...',
                    style: TextStyle(
                      color: colors.onSurface,
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                IconButton.filled(
                  tooltip: 'Tutup',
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
              'Pilih satu atau beberapa daftar untuk "${widget.recipe.name}".',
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
                      onTap: () => toggle(category),
                    ),
                ],
              ),
            ),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: createCategory,
                style: TextButton.styleFrom(
                  foregroundColor: colors.onSurface,
                  padding: EdgeInsets.zero,
                  textStyle: const TextStyle(fontWeight: FontWeight.w700),
                ),
                icon: const Icon(Icons.add),
                label: const Text('Daftar baru'),
              ),
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: save,
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(54),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                textStyle: const TextStyle(fontWeight: FontWeight.w800),
              ),
              child: Text(saveLabel),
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
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return CheckboxListTile(
      value: checked,
      onChanged: (_) => onTap(),
      contentPadding: EdgeInsets.zero,
      controlAffinity: ListTileControlAffinity.leading,
      activeColor: colors.primary,
      title: Text(
        category.name,
        style: TextStyle(color: colors.onSurface, fontSize: 16),
      ),
      secondary: Text(
        '${category.recipes.length} resep',
        style: TextStyle(color: colors.onSurfaceVariant, fontSize: 12),
      ),
    );
  }
}
