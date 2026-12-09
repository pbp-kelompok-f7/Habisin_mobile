import 'package:material_ui/material_ui.dart';
import 'package:habisin_mobile/features/fridge/models/fridge_item.dart';
import 'package:habisin_mobile/features/fridge/services/fridge_service.dart';
import 'package:habisin_mobile/shared/widgets/screen_header.dart';

class _C {
  static const green = Color(0xFF2E503E);
  static const card = Colors.white;
  static const chip = Color(0xFFF8D9A8);
  static const danger = Color(0xFFBA1A1A);
  static const muted = Color(0xFF6E7F73);
  static const outline = Color(0xFFE6D3BA);
  static const dangerBg = Color(0xFFF9C7C7);
  static const accent = Color(0xFFF6A04D);
  static const warning = Color(0xFF9A5B00);
  static const warningBg = Color(0xFFFFE7C2);
}

const _units = ['kg', 'g', 'L', 'ml', 'pcs'];

const _months = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
];

String _formatDate(DateTime d) => '${d.day} ${_months[d.month - 1]} ${d.year}';

double _stepFor(String unit) => switch (unit) {
  'kg' || 'L' || 'l' => 0.5,
  'g' || 'ml' => 50,
  _ => 1,
};

String _fmt(double v) =>
    v == v.roundToDouble() ? v.toInt().toString() : v.toString();

String _qtyLabel(FridgeItem item) => '${_fmt(item.quantity)} ${item.unit}';

IconData _spaceIcon(FridgeSpace s) => switch (s) {
  FridgeSpace.fridge => Icons.kitchen_outlined,
  FridgeSpace.freezer => Icons.ac_unit,
  FridgeSpace.pantry => Icons.inventory_2_outlined,
};

FridgeItem _copy(
  FridgeItem i, {
  double? quantity,
  FridgeSpace? space,
  DateTime? expiry,
  bool clearExpiry = false,
}) => FridgeItem(
  id: i.id,
  name: i.name,
  quantity: quantity ?? i.quantity,
  unit: i.unit,
  space: space ?? i.space,
  expiry: clearExpiry ? null : (expiry ?? i.expiry),
);

class FridgeScreen extends StatefulWidget {
  const FridgeScreen({super.key});

  @override
  State<FridgeScreen> createState() => _FridgeScreenState();
}

class _FridgeScreenState extends State<FridgeScreen> {
  final _service = FridgeService.instance;
  final _searchCtrl = TextEditingController();

  FridgeSpace space = FridgeSpace.fridge;
  String query = '';
  bool ascending = true;

  @override
  void initState() {
    super.initState();
    _service.fetchAll();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  void _showError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          duration: const Duration(seconds: 3),
          behavior: SnackBarBehavior.floating,
          backgroundColor: _C.danger,
          margin: const EdgeInsets.fromLTRB(20, 0, 20, 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          content: Text(
            message,
            style: const TextStyle(color: Colors.white, fontSize: 14),
          ),
        ),
      );
  }

  void removeItem(FridgeItem item) {
    _service.remove(item.id);
    final messenger = ScaffoldMessenger.of(context);
    messenger
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: _C.green,
          margin: const EdgeInsets.fromLTRB(20, 0, 20, 12),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          duration: const Duration(seconds: 3),
          content: Row(
            children: [
              Container(
                width: 28,
                height: 28,
                decoration: const BoxDecoration(
                  color: _C.accent,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.delete_outline,
                  size: 16,
                  color: _C.green,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  '${item.name} removed from ${item.space.label}.',
                  style: const TextStyle(color: Colors.white, fontSize: 14),
                ),
              ),
              TextButton(
                onPressed: () async {
                  messenger.hideCurrentSnackBar();
                  try {
                    await _service.restore(item);
                  } catch (e) {
                    _showError(e.toString().replaceFirst('Exception: ', ''));
                  }
                },
                child: const Text(
                  'Undo',
                  style: TextStyle(
                    color: _C.accent,
                    fontWeight: FontWeight.w800,
                    fontSize: 15,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
  }

  Future<void> addItem() async {
    final added = await showModalBottomSheet<FridgeSpace>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: _C.green.withValues(alpha: 0.55),
      builder: (_) => AddItemSheet(space: space),
    );
    if (added != null && mounted) setState(() => space = added);
  }

  Future<void> editItem(FridgeItem item) async {
    final removed = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: _C.green.withValues(alpha: 0.55),
      builder: (_) => _EditItemSheet(item: item),
    );
    if (removed == true && mounted) removeItem(item);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: screenBackground,
      floatingActionButton: ListenableBuilder(
        listenable: _service,
        builder: (context, _) =>
            (_service.isLoading || _service.countIn(space) == 0)
            ? const SizedBox.shrink()
            : FloatingActionButton.extended(
                onPressed: addItem,
                backgroundColor: _C.green,
                foregroundColor: Colors.white,
                elevation: 4,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(28),
                ),
                icon: const Icon(Icons.add),
                label: const Text(
                  'Add item',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: ListenableBuilder(
              listenable: _service,
              builder: (context, _) {
                final total = _service.countIn(space);
                final list = _service.itemsIn(
                  space,
                  query: query,
                  ascending: ascending,
                );
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Padding(
                      padding: EdgeInsets.fromLTRB(20, 18, 20, 16),
                      child: ScreenHeader(title: 'Fridge'),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
                      child: _Segmented<FridgeSpace>(
                        values: FridgeSpace.values,
                        selected: space,
                        labelOf: (s) => s.label,
                        onChanged: (s) => setState(() {
                          space = s;
                          query = '';
                          _searchCtrl.clear();
                        }),
                      ),
                    ),
                    Expanded(
                      child: _service.isLoading
                          ? const Center(
                              child: CircularProgressIndicator(color: _C.green),
                            )
                          : _service.errorMessage != null && total == 0
                          ? _ErrorState(
                              message: _service.errorMessage!,
                              onRetry: _service.fetchAll,
                            )
                          : total == 0
                          ? _EmptyState(space: space, onAdd: addItem)
                          : _buildList(list, total),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildList(List<FridgeItem> list, int total) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: TextField(
            controller: _searchCtrl,
            onChanged: (v) => setState(() => query = v),
            style: const TextStyle(color: _C.green, fontSize: 16),
            decoration: InputDecoration(
              hintText: 'Search ingredients',
              hintStyle: const TextStyle(color: _C.muted),
              prefixIcon: const Icon(Icons.search, color: _C.muted),
              filled: true,
              fillColor: _C.card,
              contentPadding: const EdgeInsets.symmetric(vertical: 16),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(28),
                borderSide: const BorderSide(color: _C.outline, width: 1.5),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(28),
                borderSide: const BorderSide(color: _C.green, width: 1.5),
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '$total ${total == 1 ? 'item' : 'items'} in ${space.label}',
                style: const TextStyle(
                  color: _C.green,
                  fontWeight: FontWeight.w600,
                  fontSize: 14,
                ),
              ),
              InkWell(
                onTap: () => setState(() => ascending = !ascending),
                borderRadius: BorderRadius.circular(8),
                child: Padding(
                  padding: const EdgeInsets.all(4),
                  child: Text(
                    ascending ? 'A–Z' : 'Z–A',
                    style: const TextStyle(color: _C.muted, fontSize: 14),
                  ),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: list.isEmpty
              ? Center(
                  child: Text(
                    'No ingredient matches "$query".',
                    style: const TextStyle(color: _C.muted, fontSize: 15),
                  ),
                )
              : RefreshIndicator(
                  color: _C.green,
                  onRefresh: _service.fetchAll,
                  child: ListView.separated(
                    padding: const EdgeInsets.fromLTRB(20, 4, 20, 100),
                    itemCount: list.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 12),
                    itemBuilder: (_, i) => _ItemCard(
                      item: list[i],
                      onEdit: () => editItem(list[i]),
                      onDelete: () => removeItem(list[i]),
                    ),
                  ),
                ),
        ),
      ],
    );
  }
}

class _ErrorState extends StatelessWidget {
  const _ErrorState({required this.message, required this.onRetry});
  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(36, 0, 36, 80),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.cloud_off_outlined, size: 48, color: _C.muted),
            const SizedBox(height: 16),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(color: _C.muted, fontSize: 15),
            ),
            const SizedBox(height: 20),
            FilledButton(
              onPressed: onRetry,
              style: FilledButton.styleFrom(
                backgroundColor: _C.green,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(18),
                ),
              ),
              child: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.space, required this.onAdd});
  final FridgeSpace space;
  final VoidCallback onAdd;

  String get description => switch (space) {
    FridgeSpace.fridge =>
      'Add fresh ingredients so recipes can use them before they spoil.',
    FridgeSpace.freezer => 'Add frozen meat, fish or leftovers so recipes can use them before they get freezer burn.',
    FridgeSpace.pantry => 'Add rice, pasta, spices and canned goods so recipes know what you already have.',
  };

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(36, 0, 36, 80),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 96,
              height: 96,
              decoration: const BoxDecoration(
                color: _C.chip,
                shape: BoxShape.circle,
              ),
              child: Icon(_spaceIcon(space), size: 40, color: _C.green),
            ),
            const SizedBox(height: 24),
            Text(
              'Your ${space.label.toLowerCase()} is empty',
              style: const TextStyle(
                color: _C.green,
                fontWeight: FontWeight.w800,
                fontSize: 19,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              description,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: _C.muted,
                fontSize: 16,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: onAdd,
              style: FilledButton.styleFrom(
                backgroundColor: _C.green,
                foregroundColor: Colors.white,
                minimumSize: const Size(0, 52),
                padding: const EdgeInsets.symmetric(horizontal: 28),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(18),
                ),
              ),
              icon: const Icon(Icons.add, size: 20),
              label: Text(
                'Add to ${space.label}',
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 16,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ExpiryBadge extends StatelessWidget {
  const _ExpiryBadge({required this.item});
  final FridgeItem item;

  @override
  Widget build(BuildContext context) {
    final days = item.daysLeft;
    if (days == null) return const SizedBox.shrink();

    final Color fg;
    final Color bg;
    final IconData icon;
    final String label;

    if (item.isExpired) {
      fg = _C.danger;
      bg = _C.dangerBg;
      icon = Icons.error_outline;
      label = days == -1 ? 'Expired 1d ago' : 'Expired ${-days}d ago';
    } else if (item.isExpiringSoon) {
      fg = _C.warning;
      bg = _C.warningBg;
      icon = Icons.schedule;
      label = switch (days) {
        0 => 'Expires today',
        1 => 'Expires tomorrow',
        _ => 'Expires in ${days}d',
      };
    } else {
      fg = _C.muted;
      bg = _C.chip.withValues(alpha: 0.45);
      icon = Icons.event_outlined;
      label = 'Exp ${_formatDate(item.expiry!)}';
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: fg),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              color: fg,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _ItemCard extends StatelessWidget {
  const _ItemCard({
    required this.item,
    required this.onEdit,
    required this.onDelete,
  });

  final FridgeItem item;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _C.card,
        borderRadius: BorderRadius.circular(22),
        border: item.isExpired
            ? Border.all(color: _C.danger.withValues(alpha: 0.45), width: 1.5)
            : item.isExpiringSoon
            ? Border.all(color: _C.warning.withValues(alpha: 0.45), width: 1.5)
            : null,
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: const BoxDecoration(
              color: _C.chip,
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.eco_outlined, color: _C.green, size: 22),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: _C.green,
                    fontWeight: FontWeight.w800,
                    fontSize: 17,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  _qtyLabel(item),
                  style: const TextStyle(color: _C.muted, fontSize: 14),
                ),
                if (item.expiry != null) ...[
                  const SizedBox(height: 6),
                  _ExpiryBadge(item: item),
                ],
              ],
            ),
          ),
          _RoundIconButton(
            icon: Icons.edit_outlined,
            color: _C.green,
            background: _C.card,
            border: _C.outline,
            tooltip: 'Edit ${item.name}',
            onTap: onEdit,
          ),
          const SizedBox(width: 8),
          _RoundIconButton(
            icon: Icons.delete_outline,
            color: _C.danger,
            background: _C.dangerBg,
            tooltip: 'Remove ${item.name}',
            onTap: onDelete,
          ),
        ],
      ),
    );
  }
}

class _RoundIconButton extends StatelessWidget {
  const _RoundIconButton({
    required this.icon,
    required this.color,
    required this.background,
    required this.tooltip,
    required this.onTap,
    this.border,
  });

  final IconData icon;
  final Color color;
  final Color background;
  final Color? border;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: background,
        shape: CircleBorder(
          side: border == null
              ? BorderSide.none
              : BorderSide(color: border!, width: 1.5),
        ),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: SizedBox(
            width: 44,
            height: 44,
            child: Icon(icon, color: color, size: 20),
          ),
        ),
      ),
    );
  }
}

class _Segmented<T> extends StatelessWidget {
  const _Segmented({
    required this.values,
    required this.selected,
    required this.labelOf,
    required this.onChanged,
  });

  final List<T> values;
  final T selected;
  final String Function(T) labelOf;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: _C.chip,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          for (final v in values)
            Expanded(
              child: Semantics(
                button: true,
                selected: v == selected,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => onChanged(v),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    height: 44,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: v == selected ? _C.card : Colors.transparent,
                      borderRadius: BorderRadius.circular(14),
                      boxShadow: v == selected
                          ? [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.08),
                                blurRadius: 6,
                                offset: const Offset(0, 2),
                              ),
                            ]
                          : null,
                    ),
                    child: Text(
                      labelOf(v),
                      style: TextStyle(
                        color: v == selected ? _C.green : _C.muted,
                        fontWeight: v == selected
                            ? FontWeight.w700
                            : FontWeight.w500,
                        fontSize: 15,
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _SheetScaffold extends StatelessWidget {
  const _SheetScaffold({
    required this.title,
    required this.child,
    this.subtitle,
  });

  final String title;
  final String? subtitle;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: Center(
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: Container(
            decoration: const BoxDecoration(
              color: _C.card,
              borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
            ),
            child: SafeArea(
              top: false,
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 10, 20, 16),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: _C.outline,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            title,
                            style: const TextStyle(
                              color: _C.green,
                              fontWeight: FontWeight.w800,
                              fontSize: 20,
                            ),
                          ),
                        ),
                        Material(
                          color: _C.chip,
                          shape: const CircleBorder(),
                          child: InkWell(
                            customBorder: const CircleBorder(),
                            onTap: () => Navigator.of(context).pop(),
                            child: const SizedBox(
                              width: 44,
                              height: 44,
                              child: Icon(Icons.close, color: _C.green),
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (subtitle != null) ...[
                      const SizedBox(height: 4),
                      Text(
                        subtitle!,
                        style: const TextStyle(color: _C.muted, fontSize: 14),
                      ),
                    ],
                    const SizedBox(height: 16),
                    child,
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _FieldLabel extends StatelessWidget {
  const _FieldLabel(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Text(
      text,
      style: const TextStyle(
        color: _C.green,
        fontWeight: FontWeight.w600,
        fontSize: 14,
      ),
    ),
  );
}

class _ExpiryPickerField extends StatelessWidget {
  const _ExpiryPickerField({required this.value, required this.onChanged});

  final DateTime? value;
  final ValueChanged<DateTime?> onChanged;

  Future<void> _pickDate(BuildContext context) async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final picked = await showDatePicker(
      context: context,
      initialDate: value ?? today.add(const Duration(days: 3)),
      firstDate: DateTime(2020),
      lastDate: DateTime(now.year + 10),
      builder: (context, child) => Theme(
        data: Theme.of(context).copyWith(
          colorScheme: const ColorScheme.light(
            primary: _C.green,
            onPrimary: Colors.white,
            surface: _C.card,
            onSurface: _C.green,
          ),
        ),
        child: child!,
      ),
    );
    if (picked != null) onChanged(picked);
  }

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () => _pickDate(context),
      borderRadius: BorderRadius.circular(16),
      child: Container(
        height: 56,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        decoration: BoxDecoration(
          color: _C.card,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: _C.outline, width: 1.5),
        ),
        child: Row(
          children: [
            Icon(
              Icons.calendar_today_outlined,
              size: 20,
              color: value == null ? _C.muted : _C.green,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                value == null
                    ? 'No expiry date (optional)'
                    : _formatDate(value!),
                style: TextStyle(
                  color: value == null ? _C.muted : _C.green,
                  fontSize: 16,
                  fontWeight: value == null ? FontWeight.w400 : FontWeight.w600,
                ),
              ),
            ),
            if (value != null)
              IconButton(
                tooltip: 'Clear expiry date',
                icon: const Icon(Icons.close, size: 18, color: _C.muted),
                onPressed: () => onChanged(null),
              ),
          ],
        ),
      ),
    );
  }
}

class AddItemSheet extends StatefulWidget {
  const AddItemSheet({super.key, required this.space});
  final FridgeSpace space;

  @override
  State<AddItemSheet> createState() => _AddItemSheetState();
}

class _AddItemSheetState extends State<AddItemSheet> {
  final nameCtrl = TextEditingController();
  final qtyCtrl = TextEditingController(text: '1');
  String unit = 'pcs';
  late FridgeSpace space = widget.space;
  DateTime? expiry;
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    nameCtrl.dispose();
    qtyCtrl.dispose();
    super.dispose();
  }

  double? get quantity =>
      double.tryParse(qtyCtrl.text.trim().replaceAll(',', '.'));

  bool get valid => nameCtrl.text.trim().isNotEmpty && (quantity ?? 0) > 0;

  Future<void> save() async {
    if (!valid || _saving) return;
    setState(() {
      _saving = true;
      _error = null;
    });

    try {
      await FridgeService.instance.add(
        FridgeItem(
          id: '',
          name: nameCtrl.text.trim(),
          quantity: quantity!,
          unit: unit,
          space: space,
          expiry: expiry,
        ),
      );
      if (mounted) Navigator.of(context).pop(space);
    } catch (e) {
      if (mounted) {
        setState(() {
          _saving = false;
          _error = e.toString().replaceFirst('Exception: ', '');
        });
      }
    }
  }

  InputDecoration decoration({String? hint}) => InputDecoration(
    hintText: hint,
    hintStyle: const TextStyle(color: _C.muted),
    filled: true,
    fillColor: _C.card,
    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: const BorderSide(color: _C.outline, width: 1.5),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: const BorderSide(color: _C.green, width: 1.5),
    ),
  );

  @override
  Widget build(BuildContext context) {
    return _SheetScaffold(
      title: 'Add to your ${space.label.toLowerCase()}',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _FieldLabel('Ingredient'),
          TextField(
            controller: nameCtrl,
            autofocus: true,
            textCapitalization: TextCapitalization.sentences,
            textInputAction: TextInputAction.next,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(color: _C.green, fontSize: 16),
            decoration: decoration(hint: 'e.g. Celery'),
          ),
          const SizedBox(height: 16),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: 96,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const _FieldLabel('Amount'),
                    TextField(
                      controller: qtyCtrl,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      onChanged: (_) => setState(() {}),
                      style: const TextStyle(color: _C.green, fontSize: 16),
                      decoration: decoration(),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const _FieldLabel('Unit'),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final u in _units)
                          _UnitChip(
                            label: u,
                            selected: u == unit,
                            onTap: () => setState(() => unit = u),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          const _FieldLabel('Stored in'),
          _Segmented<FridgeSpace>(
            values: FridgeSpace.values,
            selected: space,
            labelOf: (s) => s.label,
            onChanged: (s) => setState(() => space = s),
          ),
          const SizedBox(height: 16),
          const _FieldLabel('Expiry date'),
          _ExpiryPickerField(
            value: expiry,
            onChanged: (d) => setState(() => expiry = d),
          ),
          if (_error != null) ...[
            const SizedBox(height: 12),
            Text(
              _error!,
              style: const TextStyle(color: _C.danger, fontSize: 13),
            ),
          ],
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: (valid && !_saving) ? save : null,
              style: FilledButton.styleFrom(
                backgroundColor: _C.green,
                foregroundColor: Colors.white,
                disabledBackgroundColor: _C.green.withValues(alpha: 0.35),
                disabledForegroundColor: Colors.white,
                minimumSize: const Size.fromHeight(54),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(18),
                ),
              ),
              child: _saving
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.5,
                        color: Colors.white,
                      ),
                    )
                  : Text(
                      'Add to ${space.label}',
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 16,
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

class _UnitChip extends StatelessWidget {
  const _UnitChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          height: 36,
          constraints: const BoxConstraints(minWidth: 36),
          padding: const EdgeInsets.symmetric(horizontal: 12),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected ? _C.green : _C.card,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: selected ? _C.green : _C.outline),
          ),
          child: Text(
            label,
            style: TextStyle(
              color: selected ? Colors.white : _C.green,
              fontWeight: FontWeight.w600,
              fontSize: 14,
            ),
          ),
        ),
      ),
    );
  }
}

class _EditItemSheet extends StatefulWidget {
  const _EditItemSheet({required this.item});
  final FridgeItem item;

  @override
  State<_EditItemSheet> createState() => _EditItemSheetState();
}

class _EditItemSheetState extends State<_EditItemSheet> {
  late double quantity = widget.item.quantity;
  late FridgeSpace space = widget.item.space;
  late DateTime? expiry = widget.item.expiry;
  bool _saving = false;
  String? _error;

  double get step => _stepFor(widget.item.unit);

  void change(double delta) {
    final next = ((quantity + delta) * 100).round() / 100;
    if (next < step) return;
    setState(() => quantity = next);
  }

  Future<void> save() async {
    if (_saving) return;
    setState(() {
      _saving = true;
      _error = null;
    });

    try {
      await FridgeService.instance.update(
        _copy(
          widget.item,
          quantity: quantity,
          space: space,
          expiry: expiry,
          clearExpiry: expiry == null,
        ),
      );
      if (mounted) Navigator.of(context).pop(false);
    } catch (e) {
      if (mounted) {
        setState(() {
          _saving = false;
          _error = e.toString().replaceFirst('Exception: ', '');
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    return _SheetScaffold(
      title: item.name,
      subtitle: item.space.label,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: _C.chip.withValues(alpha: 0.6),
              borderRadius: BorderRadius.circular(18),
            ),
            child: Row(
              children: [
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Amount',
                        style: TextStyle(
                          color: _C.green,
                          fontWeight: FontWeight.w700,
                          fontSize: 15,
                        ),
                      ),
                      SizedBox(height: 2),
                      Text(
                        'Used some? Lower it.',
                        style: TextStyle(color: _C.muted, fontSize: 12),
                      ),
                    ],
                  ),
                ),
                _StepButton(
                  icon: Icons.remove,
                  onTap: quantity - step < step ? null : () => change(-step),
                ),
                SizedBox(
                  width: 84,
                  child: Text(
                    '${_fmt(quantity)} ${item.unit}',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: _C.green,
                      fontWeight: FontWeight.w800,
                      fontSize: 18,
                    ),
                  ),
                ),
                _StepButton(icon: Icons.add, onTap: () => change(step)),
              ],
            ),
          ),
          const SizedBox(height: 20),
          const _FieldLabel('Move to'),
          _Segmented<FridgeSpace>(
            values: FridgeSpace.values,
            selected: space,
            labelOf: (s) => s.label,
            onChanged: (s) => setState(() => space = s),
          ),
          const SizedBox(height: 16),
          const _FieldLabel('Expiry date'),
          _ExpiryPickerField(
            value: expiry,
            onChanged: (d) => setState(() => expiry = d),
          ),
          if (_error != null) ...[
            const SizedBox(height: 12),
            Text(
              _error!,
              style: const TextStyle(color: _C.danger, fontSize: 13),
            ),
          ],
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                flex: 4,
                child: OutlinedButton.icon(
                  onPressed: _saving
                      ? null
                      : () => Navigator.of(context).pop(true),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: _C.danger,
                    minimumSize: const Size.fromHeight(54),
                    side: const BorderSide(color: _C.outline, width: 1.5),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(18),
                    ),
                  ),
                  icon: const Icon(Icons.delete_outline, size: 20),
                  label: const Text(
                    'Remove',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                flex: 5,
                child: FilledButton(
                  onPressed: _saving ? null : save,
                  style: FilledButton.styleFrom(
                    backgroundColor: _C.green,
                    foregroundColor: Colors.white,
                    minimumSize: const Size.fromHeight(54),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(18),
                    ),
                  ),
                  child: _saving
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.5,
                            color: Colors.white,
                          ),
                        )
                      : const Text(
                          'Save',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 16,
                          ),
                        ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _StepButton extends StatelessWidget {
  const _StepButton({required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: _C.card,
      shape: CircleBorder(
        side: BorderSide(
          color: onTap == null ? _C.outline.withValues(alpha: 0.5) : _C.outline,
          width: 1.5,
        ),
      ),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: SizedBox(
          width: 44,
          height: 44,
          child: Icon(
            icon,
            color: onTap == null ? _C.muted.withValues(alpha: 0.4) : _C.green,
          ),
        ),
      ),
    );
  }
}
