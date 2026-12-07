import 'package:flutter/material.dart';
import 'package:habisin_mobile/features/planner/models/weekly_plan.dart';
import 'package:habisin_mobile/features/planner/widgets/week_strip.dart';

class WeekSummary extends StatelessWidget {
  const WeekSummary({super.key, required this.plan, this.selectedDay});

  final WeeklyPlan plan;
  final int? selectedDay;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final ingredients = plan.ingredients;
    final cardDecoration = BoxDecoration(
      color: Colors.white,
      border: Border.all(color: colors.outlineVariant),
      borderRadius: BorderRadius.circular(16),
    );
    final titleStyle = Theme.of(context).textTheme.titleMedium
        ?.copyWith(color: colors.onSurface, fontWeight: FontWeight.w700);
    final bodyStyle = Theme.of(context).textTheme.bodyMedium
        ?.copyWith(color: colors.onSurfaceVariant);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          decoration: cardDecoration,
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Bahan yang perlu dibeli', style: titleStyle),
              const SizedBox(height: 10),
              if (ingredients.isEmpty)
                Text(
                  plan.total == 0
                      ? 'Pilih menu untuk melihat daftar bahan.'
                      : 'Resep yang dipilih belum mencantumkan bahan.',
                  style: bodyStyle,
                )
              else ...[
                Wrap(
                  spacing: 7,
                  runSpacing: 6,
                  children: [
                    for (final ingredient in ingredients)
                      DecoratedBox(
                        decoration: BoxDecoration(
                          color: colors.secondary,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          child: Text(
                            ingredient,
                            style: const TextStyle(
                              color: Color(0xFF744C29),
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 9),
                Text(
                  'Bahan dari menu yang dipilih minggu ini.',
                  style: bodyStyle,
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 12),
        Container(
          decoration: cardDecoration,
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Progres minggu ini', style: titleStyle),
              const SizedBox(height: 2),
              Text.rich(
                TextSpan(
                  children: [
                    TextSpan(
                      text: '${plan.total}',
                      style: TextStyle(
                        color: colors.onSurface,
                        fontSize: 34,
                        height: 1.2,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const TextSpan(text: ' dari 21 waktu makan'),
                  ],
                ),
                style: TextStyle(
                  color: colors.onSurfaceVariant,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (var i = 0; i < dayNames.length; i++)
                    Container(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        border: Border.all(color: colors.outlineVariant),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 4,
                      ),
                      child: Text(
                        '${dayNames[i].substring(0, 3)} ${plan.countFor(i)}/3',
                        semanticsLabel:
                            '${dayNames[i]}, ${plan.countFor(i)} dari 3 waktu makan',
                        style: TextStyle(
                          color: colors.onSurface,
                          fontSize: 12,
                          fontWeight: i == selectedDay
                              ? FontWeight.w700
                              : FontWeight.w500,
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}
