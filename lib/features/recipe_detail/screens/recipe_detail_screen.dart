import 'package:flutter/material.dart';
import 'package:habisin_mobile/features/bookmarks/models/bookmarks_store.dart';
import 'package:habisin_mobile/features/discovery/models/discovery.dart';
import 'package:habisin_mobile/features/discovery/widgets/save_to_category_sheet.dart';
import 'package:habisin_mobile/features/recipe_detail/models/recipe_detail.dart';

const _warning = Color(0xFFF0997B);

class RecipeDetailScreen extends StatefulWidget {
  const RecipeDetailScreen({
    super.key,
    required this.match,
    required this.detail,
    required this.bookmarks,
    this.onPlan,
    this.onOpenSavedMeals,
  });

  final RecipeMatch match;
  final RecipeDetail detail;
  final BookmarksStore bookmarks;
  final VoidCallback? onPlan;
  final VoidCallback? onOpenSavedMeals;

  @override
  State<RecipeDetailScreen> createState() => _RecipeDetailScreenState();
}

class _RecipeDetailScreenState extends State<RecipeDetailScreen> {
  bool cooking = false;

  @override
  void initState() {
    super.initState();
    widget.bookmarks.addListener(_refresh);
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

  void cook() {
    setState(() => cooking = true);
    final colors = Theme.of(context).colorScheme;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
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
                  'Ditambahkan ke Masakan Tersimpan. Tandai sudah dimasak setelah selesai.',
                ),
              ),
            ],
          ),
          action: SnackBarAction(
            label: 'Urungkan',
            textColor: _warning,
            onPressed: () => setState(() => cooking = false),
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final match = widget.match;
    final detail = widget.detail;
    final recipe = match.recipe;
    final saved = widget.bookmarks.isSaved(recipe);
    final metaStyle = TextStyle(color: colors.onSurfaceVariant, fontSize: 14);
    return Scaffold(
      backgroundColor: colors.surface,
      appBar: AppBar(
        backgroundColor: colors.surface,
        foregroundColor: colors.onSurface,
        surfaceTintColor: Colors.transparent,
        centerTitle: true,
        title: const Text(
          'Resep',
          style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
        ),
        leading: Padding(
          padding: const EdgeInsets.only(left: 8),
          child: _CircleButton(
            tooltip: 'Kembali',
            icon: Icons.chevron_left,
            onPressed: () => Navigator.maybePop(context),
          ),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: _CircleButton(
              tooltip: 'Simpan ke daftar',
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
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
            children: [
              _HeroImage(asset: detail.imageAsset),
              const SizedBox(height: 18),
              Wrap(
                spacing: 8,
                children: [
                  _Tag(match.entry.mealType.label),
                  _Tag(detail.cuisine),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                recipe.name,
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
                    Icons.schedule,
                    '${recipe.minutes ?? '-'} menit',
                    metaStyle,
                  ),
                  _Meta(
                    Icons.people_outline,
                    '${match.entry.servings} porsi',
                    metaStyle,
                  ),
                  _Meta(
                    Icons.local_fire_department_outlined,
                    '${detail.calories} kkal',
                    metaStyle,
                  ),
                ],
              ),
              const SizedBox(height: 20),
              _FridgeProgress(match: match),
              const SizedBox(height: 24),
              const _SectionTitle('Bahan'),
              const SizedBox(height: 8),
              for (final name in recipe.ingredients)
                _IngredientRow(
                  name: name,
                  amount: detail.amounts[name] ?? '',
                  missing: match.missing.contains(name),
                ),
              const SizedBox(height: 20),
              const _SectionTitle('Langkah'),
              const SizedBox(height: 12),
              for (final (index, step) in detail.steps.indexed)
                _StepRow(number: index + 1, text: step),
            ],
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

class _HeroImage extends StatelessWidget {
  const _HeroImage({this.asset});

  final String? asset;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final image = asset == null
        ? ColoredBox(
            color: colors.primary,
            child: Icon(
              Icons.restaurant_outlined,
              size: 48,
              color: colors.onPrimary.withValues(alpha: 0.5),
            ),
          )
        : Image.asset(asset!, fit: BoxFit.cover);
    return ExcludeSemantics(
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: AspectRatio(aspectRatio: 16 / 10, child: image),
      ),
    );
  }
}

class _Tag extends StatelessWidget {
  const _Tag(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: colors.secondary,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: colors.onSecondary,
          fontSize: 12,
          fontWeight: FontWeight.w700,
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
  const _FridgeProgress({required this.match});

  final RecipeMatch match;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final missing = match.missing.map(_capitalize).join(', ');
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
                  '${match.have} dari ${match.total} bahan ada di kulkasmu',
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
              value: match.total == 0 ? 0 : match.have / match.total,
              minHeight: 8,
              color: colors.primary,
              backgroundColor: colors.outlineVariant,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            match.complete
                ? 'Semua bahan siap dimasak!'
                : 'Kurang ${match.missing.length} lagi: $missing',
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
                '+ Kurang',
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
                  label: const Text('Rencanakan'),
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
                          'Lihat di Tersimpan',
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
                        label: const Text('Masak resep ini'),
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
