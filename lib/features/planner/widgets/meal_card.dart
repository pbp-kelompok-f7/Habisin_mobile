import 'package:flutter/material.dart';
import 'package:habisin_mobile/features/planner/models/weekly_plan.dart';
import 'package:habisin_mobile/shared/models/recipe.dart';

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
    final emptyLabel = scheduling
        ? 'Jadwalkan di sini'
        : '+ Tambah menu ${slot.label.toLowerCase()}';
    final label = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(slot.label, style: TextStyle(color: colors.onSurfaceVariant)),
        const SizedBox(height: 3),
        Text(
          meal?.name ?? emptyLabel,
          style: TextStyle(
            fontSize: 18,
            height: 1.3,
            fontWeight: FontWeight.w700,
            color: colors.onSurfaceVariant,
          ),
        ),
      ],
    );

    return Material(
      color: meal == null ? colors.surface : Colors.white,
      elevation: 2,
      shadowColor: const Color(0x55463729),
      shape: RoundedRectangleBorder(
        side: BorderSide(color: colors.outlineVariant),
        borderRadius: BorderRadius.circular(16),
      ),
      clipBehavior: Clip.antiAlias,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 84),
        child: meal == null
            ? Tooltip(
                message: scheduling
                    ? 'Jadwalkan ${slot.label}'
                    : 'Tambah ${slot.label}',
                child: InkWell(
                  onTap: onChoose,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 22,
                      vertical: 16,
                    ),
                    child: Align(alignment: Alignment.centerLeft, child: label),
                  ),
                ),
              )
            : Padding(
                padding: const EdgeInsets.fromLTRB(22, 12, 12, 12),
                child: LayoutBuilder(
                  builder: (context, bounds) {
                    final actions = Wrap(
                      spacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Tooltip(
                          message: 'Ganti ${slot.label}',
                          child: OutlinedButton(
                            onPressed: onChoose,
                            style: OutlinedButton.styleFrom(
                              foregroundColor: colors.onSurface,
                              side: BorderSide(color: colors.outlineVariant),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(9),
                              ),
                              minimumSize: const Size(66, 36),
                              tapTargetSize: MaterialTapTargetSize.padded,
                            ),
                            child: Text(
                              scheduling ? 'Ganti dengan resep ini' : 'Ganti',
                            ),
                          ),
                        ),
                        if (!scheduling)
                          IconButton.outlined(
                            tooltip: 'Hapus ${slot.label}',
                            onPressed: onRemove,
                            icon: const Icon(Icons.close, size: 18),
                            style: IconButton.styleFrom(
                              foregroundColor: colors.onSurface,
                              side: BorderSide(color: colors.outlineVariant),
                              minimumSize: const Size(36, 36),
                              tapTargetSize: MaterialTapTargetSize.padded,
                            ),
                          ),
                      ],
                    );
                    final scale =
                        MediaQuery.textScalerOf(context).scale(16) / 16;
                    if (scheduling || bounds.maxWidth < 290 * scale) {
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [label, const SizedBox(height: 4), actions],
                      );
                    }
                    return Row(
                      children: [
                        Expanded(child: label),
                        const SizedBox(width: 8),
                        actions,
                      ],
                    );
                  },
                ),
              ),
      ),
    );
  }
}
