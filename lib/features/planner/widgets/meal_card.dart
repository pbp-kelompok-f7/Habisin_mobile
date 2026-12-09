import 'package:material_ui/material_ui.dart';
import 'package:habisin_mobile/features/planner/models/weekly_plan.dart';
import 'package:habisin_mobile/shared/models/recipe.dart';
import 'package:habisin_mobile/shared/widgets/recipe_thumbnail.dart';

class MealCard extends StatelessWidget {
  const MealCard({
    super.key,
    required this.slot,
    required this.recipe,
    required this.onChoose,
    required this.onRemove,
    this.scheduling = false,
  });

  final MealSlot slot;
  final MealRecipe? recipe;
  final VoidCallback? onChoose;
  final VoidCallback? onRemove;
  final bool scheduling;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final meal = recipe;
    final label = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          slot.label.toUpperCase(),
          style: TextStyle(
            fontSize: 10,
            letterSpacing: 1.05,
            fontWeight: FontWeight.w700,
            color: colors.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          meal?.name ??
              (scheduling
                  ? 'Schedule here'
                  : 'Add ${slot.label.toLowerCase()}'),
          style: TextStyle(
            fontSize: 16,
            height: 1.22,
            fontWeight: FontWeight.w700,
            color: colors.onSurface,
          ),
        ),
        if (meal?.minutes case final minutes?)
          Padding(
            padding: const EdgeInsets.only(top: 3),
            child: Text(
              '$minutes min',
              style: TextStyle(fontSize: 12, color: colors.onSurfaceVariant),
            ),
          ),
      ],
    );
    final radius = BorderRadius.circular(14);
    if (meal == null) {
      return CustomPaint(
        foregroundPainter: _EmptySlotOutline(colors.outline),
        child: Material(
          color: colors.surface,
          borderRadius: radius,
          clipBehavior: Clip.antiAlias,
          child: Tooltip(
            message: scheduling
                ? 'Schedule ${slot.label}'
                : 'Add ${slot.label}',
            child: InkWell(
              onTap: onChoose,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 14,
                ),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 20,
                      backgroundColor: colors.secondary,
                      foregroundColor: colors.onSurface,
                      child: const Icon(Icons.add, size: 21),
                    ),
                    const SizedBox(width: 12),
                    Expanded(child: label),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    }

    return Material(
      color: Colors.white,
      elevation: 1,
      shadowColor: const Color(0x33463729),
      shape: RoundedRectangleBorder(
        borderRadius: radius,
        side: BorderSide(color: colors.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
        child: LayoutBuilder(
          builder: (context, bounds) {
            final photoAndLabel = Row(
              children: [
                RecipeThumbnail(recipe: meal, size: 54),
                const SizedBox(width: 12),
                Expanded(child: label),
              ],
            );
            final iconStyle = IconButton.styleFrom(
              foregroundColor: colors.primary,
              side: BorderSide(color: colors.outlineVariant),
              visualDensity: VisualDensity.compact,
            );
            final actions = Wrap(
              spacing: 4,
              children: [
                if (scheduling)
                  Tooltip(
                    message: 'Replace ${slot.label}',
                    child: OutlinedButton(
                      onPressed: onChoose,
                      child: const Text('Replace with this recipe'),
                    ),
                  )
                else ...[
                  IconButton.outlined(
                    tooltip: 'Replace ${slot.label}',
                    onPressed: onChoose,
                    style: iconStyle,
                    icon: const Icon(Icons.autorenew, size: 19),
                  ),
                  IconButton.outlined(
                    tooltip: 'Remove ${slot.label}',
                    onPressed: onRemove,
                    style: iconStyle,
                    icon: const Icon(Icons.close, size: 19),
                  ),
                ],
              ],
            );
            final scale = MediaQuery.textScalerOf(context).scale(16) / 16;
            if (scheduling || bounds.maxWidth < 250 * scale) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [photoAndLabel, const SizedBox(height: 8), actions],
              );
            }
            return Row(
              children: [
                Expanded(child: photoAndLabel),
                const SizedBox(width: 4),
                actions,
              ],
            );
          },
        ),
      ),
    );
  }
}

class _EmptySlotOutline extends CustomPainter {
  const _EmptySlotOutline(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final outline = Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          (Offset.zero & size).deflate(0.5),
          const Radius.circular(14),
        ),
      );
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    for (final contour in outline.computeMetrics()) {
      for (double start = 0; start < contour.length; start += 8) {
        canvas.drawPath(contour.extractPath(start, start + 4), paint);
      }
    }
  }

  @override
  bool shouldRepaint(_EmptySlotOutline oldDelegate) =>
      oldDelegate.color != color;
}
