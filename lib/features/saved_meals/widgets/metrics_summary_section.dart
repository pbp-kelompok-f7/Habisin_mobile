import 'package:flutter/material.dart';

import '../models/saved_meal.dart';

/// Displays the 3 summary cards matching the web dashboard:
/// Portions saved (with kg rescued), Recipes completed, and Protein & calories saved.
class MetricsSummarySection extends StatelessWidget {
  final SavedMealsMetrics metrics;

  const MetricsSummarySection({
    super.key,
    required this.metrics,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth >= 600;
        final portionsCard = _MetricCard(
          title: 'Portions saved',
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Text(
                '${metrics.totalPortions}',
                style: TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.w800,
                  color: colors.onSurface,
                  height: 1.0,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  '\u00b1 ${formatWeightKg(metrics.totalWeight)} of ingredients saved',
                  style: TextStyle(
                    fontSize: 12,
                    height: 1.25,
                    color: colors.onSurfaceVariant,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        );

        final recipesCard = _MetricCard(
          title: 'Recipes completed',
          child: Text(
            '${metrics.recipesFinished}',
            style: TextStyle(
              fontSize: 32,
              fontWeight: FontWeight.w800,
              color: colors.onSurface,
              height: 1.0,
            ),
          ),
        );

        final nutritionCard = _MetricCard(
          title: 'Protein & calories saved',
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '${metrics.totalProtein}g',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                    color: colors.onSurface,
                    height: 1.1,
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  '${metrics.totalCalories}kcal',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                    color: colors.onSurface,
                    height: 1.1,
                  ),
                ),
              ],
            ),
          ),
        );

        if (isWide) {
          return IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: portionsCard),
                const SizedBox(width: 10),
                Expanded(child: recipesCard),
                const SizedBox(width: 10),
                Expanded(child: nutritionCard),
              ],
            ),
          );
        }

        return Column(
          children: [
            portionsCard,
            const SizedBox(height: 10),
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(child: recipesCard),
                  const SizedBox(width: 10),
                  Expanded(child: nutritionCard),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

class _MetricCard extends StatelessWidget {
  final String title;
  final Widget child;

  const _MetricCard({
    required this.title,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: colors.outlineVariant.withValues(alpha: 0.7),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            title,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: colors.onSurface,
            ),
          ),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }
}
