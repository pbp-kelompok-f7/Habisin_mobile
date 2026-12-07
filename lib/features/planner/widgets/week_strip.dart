import 'package:flutter/material.dart';

const dayNames = [
  'Senin',
  'Selasa',
  'Rabu',
  'Kamis',
  'Jumat',
  'Sabtu',
  'Minggu',
];
const _months = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'Mei',
  'Jun',
  'Jul',
  'Agu',
  'Sep',
  'Okt',
  'Nov',
  'Des',
];

DateTime dayOffset(DateTime date, int offset) =>
    DateTime(date.year, date.month, date.day + offset);

String shortDate(DateTime date) => '${date.day} ${_months[date.month - 1]}';

class WeekStrip extends StatelessWidget {
  const WeekStrip({
    super.key,
    required this.monday,
    required this.day,
    required this.onDay,
    required this.onWeek,
  });

  final DateTime monday;
  final int day;
  final ValueChanged<int> onDay;
  final ValueChanged<int>? onWeek;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final today = DateTime.now();
    final sunday = dayOffset(monday, 6);
    final start = monday.year == sunday.year
        ? shortDate(monday)
        : '${shortDate(monday)} ${monday.year}';
    final weekControls = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          tooltip: 'Minggu sebelumnya',
          onPressed: onWeek == null ? null : () => onWeek!(-1),
          icon: const Icon(Icons.chevron_left),
        ),
        Flexible(
          child: Text(
            '$start – ${shortDate(sunday)} ${sunday.year}',
            style: TextStyle(
              color: colors.onSurfaceVariant,
              fontWeight: FontWeight.w600,
            ),
            textAlign: TextAlign.center,
          ),
        ),
        IconButton(
          tooltip: 'Minggu berikutnya',
          onPressed: onWeek == null ? null : () => onWeek!(1),
          icon: const Icon(Icons.chevron_right),
        ),
      ],
    );
    final days = Wrap(
      spacing: 7,
      runSpacing: 4,
      children: [
        for (var index = 0; index < dayNames.length; index++)
          _DayButton(
            label: dayNames[index],
            date: dayOffset(monday, index),
            selected: day == index,
            today: DateUtils.isSameDay(dayOffset(monday, index), today),
            onTap: () => onDay(index),
          ),
      ],
    );
    return LayoutBuilder(
      builder: (context, bounds) {
        final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
        if (bounds.maxWidth < 820 * scale) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [weekControls, const SizedBox(height: 4), days],
          );
        }
        return Row(
          children: [
            Expanded(child: days),
            const SizedBox(width: 12),
            weekControls,
          ],
        );
      },
    );
  }
}

class _DayButton extends StatelessWidget {
  const _DayButton({
    required this.label,
    required this.date,
    required this.selected,
    required this.today,
    required this.onTap,
  });

  final String label;
  final DateTime date;
  final bool selected;
  final bool today;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Semantics(
      selected: selected,
      label: '$label, ${shortDate(date)}${today ? ", hari ini" : ""}',
      button: true,
      onTap: onTap,
      child: ExcludeSemantics(
        child: OutlinedButton(
          onPressed: onTap,
          style: OutlinedButton.styleFrom(
            backgroundColor: selected ? colors.primary : Colors.white,
            foregroundColor: selected ? colors.onPrimary : colors.onSurface,
            side: BorderSide(
              color: selected ? colors.primary : colors.outlineVariant,
            ),
            shape: const StadiumBorder(),
            minimumSize: const Size(48, 42),
            tapTargetSize: MaterialTapTargetSize.padded,
            padding: const EdgeInsets.symmetric(horizontal: 14),
          ),
          child: Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(label.substring(0, 3)),
              if (today)
                const Text(
                  ' · hari ini',
                  style: TextStyle(fontWeight: FontWeight.w400),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
