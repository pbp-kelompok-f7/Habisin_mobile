import 'package:material_ui/material_ui.dart';

/// Identifies which tab in the Saved Meals & History module is active.
enum SavedMealsTab { saved, history }

/// Full-width segmented tab switcher between `Tersimpan` and `Riwayat`.
class SavedMealsTabSwitcher extends StatelessWidget {
  final SavedMealsTab activeTab;
  final VoidCallback? onSelectSaved;
  final VoidCallback? onSelectHistory;

  const SavedMealsTabSwitcher({
    super.key,
    required this.activeTab,
    this.onSelectSaved,
    this.onSelectHistory,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: const Color(0xFFEDE2CE),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Expanded(
            child: _SegmentButton(
              label: 'Saved',
              isActive: activeTab == SavedMealsTab.saved,
              onTap: activeTab == SavedMealsTab.saved ? null : onSelectSaved,
            ),
          ),
          const SizedBox(width: 4),
          Expanded(
            child: _SegmentButton(
              label: 'History',
              isActive: activeTab == SavedMealsTab.history,
              onTap: activeTab == SavedMealsTab.history
                  ? null
                  : onSelectHistory,
            ),
          ),
        ],
      ),
    );
  }
}

class _SegmentButton extends StatelessWidget {
  final String label;
  final bool isActive;
  final VoidCallback? onTap;

  const _SegmentButton({
    required this.label,
    required this.isActive,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Material(
      color: isActive ? Colors.white : Colors.transparent,
      elevation: isActive ? 0.5 : 0,
      shadowColor: Colors.black.withValues(alpha: 0.08),
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Center(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: isActive ? FontWeight.w700 : FontWeight.w600,
                color: isActive ? colors.onSurface : colors.onSurfaceVariant,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
