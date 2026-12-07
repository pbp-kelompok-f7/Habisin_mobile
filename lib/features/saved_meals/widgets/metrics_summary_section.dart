import 'package:flutter/material.dart';

import '../models/saved_meal.dart';

/// Displays the 3 impact metric cards side-by-side:
/// rescued portions, rescued food weight (kg), and cooked recipes count.
class MetricsSummarySection extends StatelessWidget {
  final SavedMealsMetrics metrics;

  const MetricsSummarySection({
    super.key,
    required this.metrics,
  });

  @override
  Widget build(BuildContext context) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: _MetricCard(
              value: '${metrics.totalPortions}',
              label: 'Porsi\ndiselamatkan',
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: _MetricCard(
              value: formatWeightKg(metrics.totalWeight),
              label: 'Makanan\nterselamatkan',
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: _MetricCard(
              value: '${metrics.recipesFinished}',
              label: 'Resep dimasak',
            ),
          ),
        ],
      ),
    );
  }
}

class _MetricCard extends StatelessWidget {
  final String value;
  final String label;

  const _MetricCard({
    required this.value,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: colors.outlineVariant.withValues(alpha: 0.7),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                color: colors.onSurface,
                height: 1.1,
              ),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            label,
            style: TextStyle(
              fontSize: 11.5,
              height: 1.25,
              fontWeight: FontWeight.w500,
              color: colors.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}
