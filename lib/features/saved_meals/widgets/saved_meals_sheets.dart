import 'package:flutter/material.dart';

import '../models/saved_meal.dart';

const int _maxNoteLength = 300;

/// Result returned when confirming a saved meal has been cooked.
typedef MarkCookedResult = ({int portions, String notes});

/// Result returned when adding a new manual saved meal.
typedef AddSavedMealResult = ({
  String recipeName,
  String ingredients,
  int cookingTimeMinutes,
  int portionsSaved,
  int caloriesKcal,
});

/// Frame 2: Modal bottom sheet for marking a saved meal as cooked.
class MarkCookedBottomSheet extends StatefulWidget {
  final SavedMeal meal;

  const MarkCookedBottomSheet({
    super.key,
    required this.meal,
  });

  @override
  State<MarkCookedBottomSheet> createState() => _MarkCookedBottomSheetState();
}

class _MarkCookedBottomSheetState extends State<MarkCookedBottomSheet> {
  late int _portions;
  late final TextEditingController _notesController;

  @override
  void initState() {
    super.initState();
    _portions = widget.meal.portionsSaved < 1 ? 1 : widget.meal.portionsSaved;
    _notesController = TextEditingController(text: widget.meal.notes);
    _notesController.addListener(_onNotesChanged);
  }

  @override
  void dispose() {
    _notesController.removeListener(_onNotesChanged);
    _notesController.dispose();
    super.dispose();
  }

  void _onNotesChanged() => setState(() {});

  void _decrement() {
    if (_portions > 1) {
      setState(() => _portions--);
    }
  }

  void _increment() {
    if (_portions < 99) {
      setState(() => _portions++);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final estimatedKg = double.parse((_portions * 0.2).toStringAsFixed(1));
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(20, 20, 20, 20 + bottomInset),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(
                    'Sudah masak ${widget.meal.recipeName}?',
                    style: TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.w800,
                      color: colors.onSurface,
                      height: 1.25,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                _SheetCloseButton(onPressed: () => Navigator.pop(context)),
              ],
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Porsi yang dimasak',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: colors.onSurface,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '\u2248 ${formatWeightKg(estimatedKg)} makanan terselamatkan',
                        style: TextStyle(
                          fontSize: 12.5,
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                _PortionStepper(
                  value: _portions,
                  onDecrement: _portions > 1 ? _decrement : null,
                  onIncrement: _increment,
                ),
              ],
            ),
            const SizedBox(height: 18),
            Text(
              'Catatan (opsional)',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: colors.onSurface,
              ),
            ),
            const SizedBox(height: 8),
            _NoteTextField(
              controller: _notesController,
              hintText: 'Enak banget, bakal bikin lagi!',
            ),
            const SizedBox(height: 18),
            FilledButton.icon(
              onPressed: () => Navigator.pop<MarkCookedResult>(
                context,
                (
                  portions: _portions,
                  notes: _notesController.text.trim(),
                ),
              ),
              style: FilledButton.styleFrom(
                backgroundColor: colors.primary,
                foregroundColor: colors.onPrimary,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
              icon: const Icon(Icons.check, size: 18),
              label: const Text(
                'Simpan ke Riwayat',
                style: TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Frame 4: Modal bottom sheet for editing personal notes on a history meal.
class EditNoteBottomSheet extends StatefulWidget {
  final SavedMeal meal;

  const EditNoteBottomSheet({
    super.key,
    required this.meal,
  });

  @override
  State<EditNoteBottomSheet> createState() => _EditNoteBottomSheetState();
}

class _EditNoteBottomSheetState extends State<EditNoteBottomSheet> {
  late final TextEditingController _notesController;

  @override
  void initState() {
    super.initState();
    _notesController = TextEditingController(text: widget.meal.notes);
    _notesController.addListener(_onNotesChanged);
  }

  @override
  void dispose() {
    _notesController.removeListener(_onNotesChanged);
    _notesController.dispose();
    super.dispose();
  }

  void _onNotesChanged() => setState(() {});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final shortDate = formatShortCookedDate(
      widget.meal.updatedAt ?? widget.meal.createdAt,
    );
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(20, 20, 20, 20 + bottomInset),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: Text(
                    'Ubah catatan',
                    style: TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.w800,
                      color: colors.onSurface,
                    ),
                  ),
                ),
                _SheetCloseButton(onPressed: () => Navigator.pop(context)),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              '${widget.meal.recipeName} \u00b7 dimasak $shortDate',
              style: TextStyle(
                fontSize: 13,
                color: colors.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Catatan',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: colors.onSurface,
              ),
            ),
            const SizedBox(height: 8),
            _NoteTextField(
              controller: _notesController,
              hintText: 'Tulis catatan masakanmu...',
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                OutlinedButton(
                  onPressed: () => Navigator.pop(context),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: colors.onSurface,
                    side: BorderSide(color: colors.outlineVariant),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 13,
                    ),
                  ),
                  child: const Text(
                    'Batal',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                FilledButton(
                  onPressed: () => Navigator.pop<String>(
                    context,
                    _notesController.text.trim(),
                  ),
                  style: FilledButton.styleFrom(
                    backgroundColor: colors.primary,
                    foregroundColor: colors.onPrimary,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 22,
                      vertical: 13,
                    ),
                  ),
                  child: const Text(
                    'Simpan catatan',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Modal bottom sheet triggered by the `+` button on the `Tersimpan` tab.
class AddSavedMealBottomSheet extends StatefulWidget {
  const AddSavedMealBottomSheet({super.key});

  @override
  State<AddSavedMealBottomSheet> createState() =>
      _AddSavedMealBottomSheetState();
}

class _AddSavedMealBottomSheetState extends State<AddSavedMealBottomSheet> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _ingredientsController = TextEditingController();
  final _minutesController = TextEditingController(text: '30');
  final _caloriesController = TextEditingController(text: '350');
  int _portions = 2;

  @override
  void dispose() {
    _nameController.dispose();
    _ingredientsController.dispose();
    _minutesController.dispose();
    _caloriesController.dispose();
    super.dispose();
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final minutes = int.tryParse(_minutesController.text.trim()) ?? 30;
    final calories = int.tryParse(_caloriesController.text.trim()) ?? 350;
    Navigator.pop<AddSavedMealResult>(
      context,
      (
        recipeName: _nameController.text.trim(),
        ingredients: _ingredientsController.text.trim(),
        cookingTimeMinutes: minutes < 1 ? 1 : minutes,
        portionsSaved: _portions,
        caloriesKcal: calories < 10 ? 10 : calories,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    InputDecoration fieldDecoration(String label, {String? hint}) {
      return InputDecoration(
        labelText: label,
        hintText: hint,
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: colors.outlineVariant),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: colors.outlineVariant),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: colors.primary, width: 1.5),
        ),
      );
    }

    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(20, 20, 20, 20 + bottomInset),
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Tambah masakan tersimpan',
                      style: TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.w800,
                        color: colors.onSurface,
                      ),
                    ),
                  ),
                  _SheetCloseButton(onPressed: () => Navigator.pop(context)),
                ],
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _nameController,
                textCapitalization: TextCapitalization.words,
                decoration: fieldDecoration(
                  'Nama masakan',
                  hint: 'Contoh: Nasi Goreng Sisa Sayur',
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Nama masakan wajib diisi';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _ingredientsController,
                decoration: fieldDecoration(
                  'Bahan-bahan (opsional)',
                  hint: 'Contoh: Nasi, Telur, Wortel',
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _minutesController,
                      keyboardType: TextInputType.number,
                      decoration: fieldDecoration('Waktu (menit)'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                      controller: _caloriesController,
                      keyboardType: TextInputType.number,
                      decoration: fieldDecoration('Kalori (kkal)'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Jumlah porsi',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: colors.onSurface,
                      ),
                    ),
                  ),
                  _PortionStepper(
                    value: _portions,
                    onDecrement:
                        _portions > 1 ? () => setState(() => _portions--) : null,
                    onIncrement: () {
                      if (_portions < 99) setState(() => _portions++);
                    },
                  ),
                ],
              ),
              const SizedBox(height: 18),
              FilledButton(
                onPressed: _submit,
                style: FilledButton.styleFrom(
                  backgroundColor: colors.primary,
                  foregroundColor: colors.onPrimary,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                child: const Text(
                  'Simpan masakan',
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SheetCloseButton extends StatelessWidget {
  final VoidCallback onPressed;

  const _SheetCloseButton({required this.onPressed});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return SizedBox(
      width: 34,
      height: 34,
      child: IconButton(
        tooltip: 'Tutup',
        onPressed: onPressed,
        padding: EdgeInsets.zero,
        style: IconButton.styleFrom(
          backgroundColor: const Color(0xFFF6E6C9),
          foregroundColor: colors.onSurface,
        ),
        icon: const Icon(Icons.close, size: 18),
      ),
    );
  }
}

class _PortionStepper extends StatelessWidget {
  final int value;
  final VoidCallback? onDecrement;
  final VoidCallback onIncrement;

  const _PortionStepper({
    required this.value,
    required this.onDecrement,
    required this.onIncrement,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _StepperIconButton(
          tooltip: 'Kurangi porsi',
          icon: Icons.remove,
          onPressed: onDecrement,
        ),
        SizedBox(
          width: 36,
          child: Text(
            '$value',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: colors.onSurface,
            ),
          ),
        ),
        _StepperIconButton(
          tooltip: 'Tambah porsi',
          icon: Icons.add,
          onPressed: onIncrement,
        ),
      ],
    );
  }
}

class _StepperIconButton extends StatelessWidget {
  final String tooltip;
  final IconData icon;
  final VoidCallback? onPressed;

  const _StepperIconButton({
    required this.tooltip,
    required this.icon,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return SizedBox(
      width: 34,
      height: 34,
      child: IconButton(
        tooltip: tooltip,
        onPressed: onPressed,
        padding: EdgeInsets.zero,
        style: IconButton.styleFrom(
          backgroundColor: Colors.white,
          foregroundColor: colors.onSurface,
          disabledForegroundColor: colors.onSurfaceVariant.withValues(alpha: 0.4),
          side: BorderSide(color: colors.outlineVariant),
        ),
        icon: Icon(icon, size: 18),
      ),
    );
  }
}

class _NoteTextField extends StatelessWidget {
  final TextEditingController controller;
  final String hintText;

  const _NoteTextField({
    required this.controller,
    required this.hintText,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: controller,
          maxLines: 3,
          maxLength: _maxNoteLength,
          decoration: InputDecoration(
            hintText: hintText,
            hintStyle: TextStyle(
              color: colors.onSurfaceVariant.withValues(alpha: 0.65),
            ),
            counterText: '',
            filled: true,
            fillColor: Colors.white,
            contentPadding: const EdgeInsets.all(14),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: colors.outlineVariant),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: colors.outlineVariant),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: colors.primary, width: 1.5),
            ),
          ),
        ),
        const SizedBox(height: 6),
        Align(
          alignment: Alignment.centerRight,
          child: Text(
            '${controller.text.length} / $_maxNoteLength',
            style: TextStyle(
              fontSize: 12,
              color: colors.onSurfaceVariant,
            ),
          ),
        ),
      ],
    );
  }
}
