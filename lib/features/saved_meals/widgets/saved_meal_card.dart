import 'package:material_ui/material_ui.dart';
import 'package:habisin_mobile/shared/config/api_config.dart';

import '../models/saved_meal.dart';

/// Card widget representing a meal with status `SAVED` (`Tersimpan`).
class SavedMealCard extends StatelessWidget {
  final SavedMeal meal;
  final VoidCallback? onMarkDone;
  final VoidCallback? onDelete;

  const SavedMealCard({
    super.key,
    required this.meal,
    this.onMarkDone,
    this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: colors.outlineVariant.withValues(alpha: 0.7)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              _MealThumbnail(imageUrl: meal.imageUrl),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      meal.recipeName,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w700,
                        color: colors.onSurface,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 10,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        _MetaItem(
                          icon: Icons.schedule,
                          label: '${meal.cookingTimeMinutes} min',
                        ),
                        _MetaItem(
                          icon: Icons.people_outline,
                          label:
                              '${meal.portionsSaved} ${meal.portionsSaved == 1 ? 'serving' : 'servings'}',
                        ),
                        _MetaItem(
                          icon: Icons.local_fire_department_outlined,
                          label: '${meal.caloriesKcal} kcal',
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: onMarkDone,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: colors.onSurface,
                    backgroundColor: Colors.white,
                    side: BorderSide(color: colors.outlineVariant),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 11),
                  ),
                  icon: const Icon(Icons.check, size: 17),
                  label: const Text(
                    'Mark as cooked',
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
              if (onDelete != null) ...[
                const SizedBox(width: 10),
                SizedBox(
                  width: 42,
                  height: 42,
                  child: IconButton(
                    tooltip: 'Delete saved meal',
                    onPressed: onDelete,
                    style: IconButton.styleFrom(
                      backgroundColor: const Color(0xFFFDECEC),
                      foregroundColor: colors.error,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    icon: const Icon(Icons.delete_outline, size: 19),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class _MetaItem extends StatelessWidget {
  final IconData icon;
  final String label;

  const _MetaItem({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 13.5, color: colors.onSurfaceVariant),
        const SizedBox(width: 3),
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            color: colors.onSurfaceVariant,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }
}

class _MealThumbnail extends StatelessWidget {
  final String imageUrl;

  const _MealThumbnail({required this.imageUrl});

  String? _resolveNetworkUrl(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty || trimmed.startsWith('assets/')) return null;
    if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
      return trimmed;
    }
    return ApiConfig.endpoint(trimmed).toString();
  }

  @override
  Widget build(BuildContext context) {
    final trimmed = imageUrl.trim();
    final networkUrl = _resolveNetworkUrl(trimmed);
    Widget child;
    if (trimmed.startsWith('assets/')) {
      child = Image.asset(
        trimmed,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => const _ThumbnailFallback(),
      );
    } else if (networkUrl != null) {
      child = Image.network(
        networkUrl,
        fit: BoxFit.cover,
        loadingBuilder: (context, imageChild, loadingProgress) {
          if (loadingProgress == null) return imageChild;
          return const _ThumbnailFallback();
        },
        errorBuilder: (_, _, _) => const _ThumbnailFallback(),
      );
    } else {
      child = const _ThumbnailFallback();
    }

    return ExcludeSemantics(
      child: ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: SizedBox.square(dimension: 62, child: child),
      ),
    );
  }
}

class _ThumbnailFallback extends StatelessWidget {
  const _ThumbnailFallback();

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      color: colors.secondary.withValues(alpha: 0.55),
      child: Center(
        child: Icon(
          Icons.restaurant_menu_rounded,
          size: 26,
          color: colors.primary,
        ),
      ),
    );
  }
}
