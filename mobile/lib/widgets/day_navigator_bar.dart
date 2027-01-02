import 'package:material_ui/material_ui.dart';
import '../state/trivo_controller.dart';

/// Compact previous/next day switcher shared across Hoy, Mente, and Espíritu.
/// Tapping the center date opens a date picker; when viewing another day,
/// a quick "Hoy" chip snaps back to the current date.
class DayNavigatorBar extends StatelessWidget {
  const DayNavigatorBar({
    super.key,
    required this.controller,
    this.accentColor,
  });

  final TrivoController controller;
  final Color? accentColor;

  static String formatRelativeDateLabel(DateTime date, DateTime today) {
    final d = DateTime(date.year, date.month, date.day);
    final t = DateTime(today.year, today.month, today.day);
    final diff = d.difference(t).inDays;

    const weekdays = [
      'Lun',
      'Mar',
      'Mié',
      'Jue',
      'Vie',
      'Sáb',
      'Dom',
    ];
    const months = [
      'ene',
      'feb',
      'mar',
      'abr',
      'may',
      'jun',
      'jul',
      'ago',
      'sep',
      'oct',
      'nov',
      'dic',
    ];
    final shortDate = '${weekdays[d.weekday - 1]} ${d.day} ${months[d.month - 1]}';
    if (diff == 0) return 'Hoy · $shortDate';
    if (diff == -1) return 'Ayer · $shortDate';
    if (diff == 1) return 'Mañana · $shortDate';
    return shortDate;
  }

  Future<void> _pickDate(BuildContext context) async {
    final now = controller.today;
    final picked = await showDatePicker(
      context: context,
      initialDate: controller.selectedDate,
      firstDate: DateTime(now.year - 2, 1, 1),
      lastDate: DateTime(now.year + 2, 12, 31),
    );
    if (picked != null) {
      controller.selectDate(picked);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final accent = accentColor ?? theme.colorScheme.primary;
    final isToday = controller.isSelectedDateToday;
    final label = formatRelativeDateLabel(
      controller.selectedDate,
      controller.today,
    );

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isToday
              ? theme.colorScheme.outline.withValues(alpha: 0.35)
              : accent.withValues(alpha: 0.5),
          width: 1.0,
        ),
      ),
      child: Row(
        children: [
          IconButton(
            tooltip: 'Día anterior',
            visualDensity: VisualDensity.compact,
            onPressed: () => controller.shiftSelectedDate(-1),
            icon: const Icon(Icons.chevron_left_rounded, size: 22),
          ),
          Expanded(
            child: InkWell(
              borderRadius: BorderRadius.circular(10),
              onTap: () => _pickDate(context),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.calendar_today_rounded,
                      size: 13,
                      color: isToday
                          ? theme.colorScheme.onSurface.withValues(alpha: 0.65)
                          : accent,
                    ),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.labelLarge?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: isToday ? null : accent,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (!isToday)
            TextButton(
              onPressed: controller.goToToday,
              style: TextButton.styleFrom(
                foregroundColor: accent,
                visualDensity: VisualDensity.compact,
                padding: const EdgeInsets.symmetric(horizontal: 8),
                minimumSize: const Size(0, 30),
              ),
              child: const Text(
                'Hoy',
                style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12),
              ),
            ),
          IconButton(
            tooltip: 'Día siguiente',
            visualDensity: VisualDensity.compact,
            onPressed: () => controller.shiftSelectedDate(1),
            icon: const Icon(Icons.chevron_right_rounded, size: 22),
          ),
        ],
      ),
    );
  }
}
