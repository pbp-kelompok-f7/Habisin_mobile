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
    this.countFor,
  });

  final DateTime monday;
  final int day;
  final ValueChanged<int> onDay;
  final ValueChanged<int>? onWeek;
  final int Function(int)? countFor;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final today = DateTime.now();
    final sunday = dayOffset(monday, 6);
    final start = monday.year == sunday.year
        ? shortDate(monday)
        : '${shortDate(monday)} ${monday.year}';
    final inCurrentWeek = DateUtils.isSameDay(
      monday,
      dayOffset(today, 1 - today.weekday),
    );
    final arrowStyle = IconButton.styleFrom(
      backgroundColor: Colors.white,
      side: BorderSide(color: colors.outlineVariant),
      visualDensity: VisualDensity.compact,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    inCurrentWeek ? 'Minggu ini' : 'Pekan yang dipilih',
                    style: TextStyle(
                      fontSize: 12,
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                  Text(
                    '$start – ${shortDate(sunday)} ${sunday.year}',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: colors.onSurface,
                    ),
                  ),
                ],
              ),
            ),
            IconButton(
              tooltip: 'Minggu sebelumnya',
              style: arrowStyle,
              onPressed: onWeek == null ? null : () => onWeek!(-1),
              icon: const Icon(Icons.chevron_left, size: 20),
            ),
            const SizedBox(width: 6),
            IconButton(
              tooltip: 'Minggu berikutnya',
              style: arrowStyle,
              onPressed: onWeek == null ? null : () => onWeek!(1),
              icon: const Icon(Icons.chevron_right, size: 20),
            ),
          ],
        ),
        const SizedBox(height: 12),
        LayoutBuilder(
          builder: (context, bounds) {
            final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
            final width = ((bounds.maxWidth - 6 * 5) / 7).clamp(
              40.0 * scale,
              80.0 * scale,
            );
            return Wrap(
              spacing: 5,
              runSpacing: 5,
              children: [
                for (var index = 0; index < dayNames.length; index++)
                  SizedBox(
                    width: width,
                    child: _DayButton(
                      label: dayNames[index],
                      date: dayOffset(monday, index),
                      selected: day == index,
                      count: countFor?.call(index),
                      today: DateUtils.isSameDay(
                        dayOffset(monday, index),
                        today,
                      ),
                      onTap: () => onDay(index),
                    ),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }
}

class _DayButton extends StatelessWidget {
  const _DayButton({
    required this.label,
    required this.date,
    required this.selected,
    required this.count,
    required this.today,
    required this.onTap,
  });

  final String label;
  final DateTime date;
  final bool selected;
  final int? count;
  final bool today;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final foreground = selected ? colors.onPrimary : colors.onSurface;
    final filled = count;
    return Semantics(
      selected: selected,
      button: true,
      onTap: onTap,
      label:
          '$label, ${shortDate(date)}${today ? ", hari ini" : ""}${filled == null ? "" : ", $filled dari 3 waktu makan"}',
      child: ExcludeSemantics(
        child: Material(
          color: selected ? colors.primary : Colors.white,
          shape: StadiumBorder(
            side: BorderSide(
              color: selected ? colors.primary : colors.outlineVariant,
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    label.substring(0, 3),
                    style: TextStyle(fontSize: 11, color: foreground),
                  ),
                  Text(
                    '${date.day}',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      color: foreground,
                    ),
                  ),
                  const SizedBox(height: 4),
                  if (filled != null)
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        for (var i = 0; i < 3; i++)
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 1),
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: i < filled
                                    ? (selected
                                          ? colors.secondary
                                          : colors.primary)
                                    : (selected
                                          ? Colors.white30
                                          : colors.outlineVariant),
                              ),
                              child: const SizedBox.square(dimension: 4),
                            ),
                          ),
                      ],
                    )
                  else
                    const SizedBox(height: 4),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
