import 'package:flutter/material.dart';
import 'package:habisin_mobile/features/discovery/models/discovery.dart';

class FridgeIngredientsCard extends StatelessWidget {
  const FridgeIngredientsCard({
    super.key,
    required this.fridge,
    required this.selected,
    required this.onToggle,
    required this.onAdd,
    this.onManage,
  });

  final List<FridgeIngredient> fridge;
  final Set<String> selected;
  final ValueChanged<String> onToggle;
  final VoidCallback onAdd;
  final VoidCallback? onManage;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Card(
      margin: EdgeInsets.zero,
      elevation: 0,
      color: Colors.white,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
        side: BorderSide(color: colors.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Cook from your fridge',
                      style: TextStyle(
                        color: colors.onSurface,
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  if (onManage != null)
                    TextButton(
                      onPressed: onManage,
                      style: TextButton.styleFrom(
                        foregroundColor: colors.primary,
                        textStyle: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      child: const Text('Manage'),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 6),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18),
              child: Text.rich(
                TextSpan(
                  text:
                      'Pick ingredients and we\'ll find recipes that use them up. ',
                  style: TextStyle(color: colors.onSurfaceVariant),
                  children: [
                    TextSpan(
                      text: 'Red',
                      style: TextStyle(
                        color: colors.error,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const TextSpan(text: ' = expiring soon.'),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 18),
              child: Row(
                children: [
                  for (final item in fridge)
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: _IngredientChip(
                        item: item,
                        selected: selected.contains(item.name),
                        onTap: () => onToggle(item.name),
                      ),
                    ),
                  ActionChip(
                    onPressed: onAdd,
                    avatar: Icon(Icons.add, size: 18, color: colors.onSurface),
                    label: Text(
                      'Add',
                      style: TextStyle(
                        color: colors.onSurface,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    backgroundColor: Colors.white,
                    shape: StadiumBorder(
                      side: BorderSide(color: colors.outlineVariant),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _IngredientChip extends StatelessWidget {
  const _IngredientChip({
    required this.item,
    required this.selected,
    required this.onTap,
  });

  final FridgeIngredient item;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final days = item.daysLeft;
    final daysColor = switch ((item.expiringSoon, selected)) {
      (true, true) => const Color(0xFFF0997B),
      (true, false) => colors.error,
      (false, true) => colors.onPrimary.withValues(alpha: 0.7),
      (false, false) => colors.onSurfaceVariant,
    };
    return FilterChip(
      selected: selected,
      onSelected: (_) => onTap(),
      showCheckmark: false,
      selectedColor: colors.primary,
      backgroundColor: Colors.white,
      shape: StadiumBorder(
        side: BorderSide(
          color: selected ? colors.primary : colors.outlineVariant,
        ),
      ),
      label: Text.rich(
        TextSpan(
          text: _capitalize(item.name),
          style: TextStyle(
            color: selected ? colors.onPrimary : colors.onSurface,
            fontWeight: FontWeight.w700,
          ),
          children: [
            if (days != null)
              TextSpan(
                text: ' · $days ${days == 1 ? 'day' : 'days'}',
                style: TextStyle(fontSize: 12, color: daysColor),
              ),
          ],
        ),
      ),
    );
  }
}

String _capitalize(String s) =>
    s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);
