import 'package:material_ui/material_ui.dart';
import '../services/health_service.dart';
import '../state/trivo_controller.dart';
import '../theme/trivo_theme.dart';
import 'chrome_card.dart';
import 'medal_celebration_dialog.dart';
import 'trivo_gold_medal.dart';

/// Interactive monthly achievement calendar tracking Cuerpo medals (Silver/Gold)
/// and daily Mente / Espíritu goal completions.
class AchievementCalendarSheet extends StatefulWidget {
  const AchievementCalendarSheet({super.key, required this.controller});

  final TrivoController controller;

  @override
  State<AchievementCalendarSheet> createState() =>
      _AchievementCalendarSheetState();
}

class _AchievementCalendarSheetState extends State<AchievementCalendarSheet> {
  late DateTime _visibleMonth;
  late String _selectedDateKey;

  @override
  void initState() {
    super.initState();
    final t = widget.controller.today;
    _visibleMonth = DateTime(t.year, t.month, 1);
    _selectedDateKey = widget.controller.todayKey;
  }

  void _changeMonth(int delta) {
    setState(() {
      _visibleMonth =
          DateTime(_visibleMonth.year, _visibleMonth.month + delta, 1);
    });
  }

  String _monthTitle(DateTime dt) {
    const months = [
      'Enero',
      'Febrero',
      'Marzo',
      'Abril',
      'Mayo',
      'Junio',
      'Julio',
      'Agosto',
      'Septiembre',
      'Octubre',
      'Noviembre',
      'Diciembre',
    ];
    return '${months[dt.month - 1]} ${dt.year}';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final c = widget.controller;

    final firstWeekday = _visibleMonth.weekday; // 1=Mon .. 7=Sun
    final leadingBlanks = firstWeekday - 1;
    final daysInMonth =
        DateTime(_visibleMonth.year, _visibleMonth.month + 1, 0).day;
    final totalCells = leadingBlanks + daysInMonth;

    final selectedMetric = c.bodyMetricForDate(_selectedDateKey);
    final selectedStepGoal = c.stepGoalForDate(_selectedDateKey);
    final selectedBodyDone = c.bodyCompletedCountForDate(_selectedDateKey);
    final selectedGold = c.isGoldMedalOnDate(_selectedDateKey);
    final selectedSilver = !selectedGold && c.isSilverMedalOnDate(_selectedDateKey);
    final selectedMindDone = c.mindCompletedCountForDate(_selectedDateKey);
    final selectedSpiritDone = c.spiritCompletedCountForDate(_selectedDateKey);
    final mindTotal = c.mindGoalsForDate(_selectedDateKey).length;
    final spiritTotal = c.spiritItemsForDate(_selectedDateKey).length;

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header + Month switcher
            Row(
              children: [
                Text(
                  'Calendario de logros',
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const Spacer(),
                IconButton(
                  tooltip: 'Mes anterior',
                  onPressed: () => _changeMonth(-1),
                  icon: const Icon(Icons.chevron_left_rounded),
                ),
                IconButton(
                  tooltip: 'Mes siguiente',
                  onPressed: () => _changeMonth(1),
                  icon: const Icon(Icons.chevron_right_rounded),
                ),
              ],
            ),
            Text(
              _monthTitle(_visibleMonth),
              style: theme.textTheme.titleSmall?.copyWith(
                color: theme.colorScheme.onSurface.withValues(alpha: 0.72),
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 12),

            // Legend
            Wrap(
              spacing: 12,
              runSpacing: 6,
              children: const [
                _LegendItem(color: Color(0xFFF5C542), label: 'Oro (3/3)'),
                _LegendItem(color: Color(0xFF94A3B8), label: 'Plata (2/3)'),
                _LegendItem(color: TrivoColors.mindPrimary, label: 'Mente'),
                _LegendItem(color: TrivoColors.spiritPrimary, label: 'Espíritu'),
              ],
            ),
            const SizedBox(height: 14),

            // Weekday labels
            Row(
              children: const ['L', 'M', 'X', 'J', 'V', 'S', 'D']
                  .map(
                    (d) => Expanded(
                      child: Center(
                        child: Text(
                          d,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF94A3B8),
                          ),
                        ),
                      ),
                    ),
                  )
                  .toList(),
            ),
            const SizedBox(height: 8),

            // Days grid
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: totalCells,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 7,
                mainAxisSpacing: 6,
                crossAxisSpacing: 6,
                childAspectRatio: 0.92,
              ),
              itemBuilder: (ctx, index) {
                if (index < leadingBlanks) {
                  return const SizedBox.shrink();
                }
                final dayNum = index - leadingBlanks + 1;
                final dayDate =
                    DateTime(_visibleMonth.year, _visibleMonth.month, dayNum);
                final key = HealthKitService.formatDateKey(dayDate);
                final isToday = key == c.todayKey;
                final isSelected = key == _selectedDateKey;
                final isGold = c.isGoldMedalOnDate(key);
                final isSilver = !isGold && c.isSilverMedalOnDate(key);
                final mindDone = c.mindCompletedCountForDate(key) > 0;
                final spiritDone = c.spiritCompletedCountForDate(key) > 0;

                Color borderColor = theme.colorScheme.outline
                    .withValues(alpha: isToday ? 0.85 : 0.20);
                Color? bgColor;
                if (isGold) {
                  borderColor = const Color(0xFFF5C542);
                  bgColor = const Color(0xFFF5C542).withValues(alpha: 0.16);
                } else if (isSilver) {
                  borderColor = const Color(0xFF94A3B8);
                  bgColor = const Color(0xFF94A3B8).withValues(alpha: 0.14);
                }
                if (isSelected) {
                  borderColor = isGold
                      ? const Color(0xFFD49B1A)
                      : TrivoColors.mindPrimary;
                }

                return InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () => setState(() => _selectedDateKey = key),
                  child: Container(
                    decoration: BoxDecoration(
                      color: bgColor,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: borderColor,
                        width: isSelected ? 2.0 : 1.0,
                      ),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          '$dayNum',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: isToday || isGold || isSilver
                                ? FontWeight.w800
                                : FontWeight.w600,
                            color: isGold
                                ? const Color(0xFFD49B1A)
                                : theme.colorScheme.onSurface,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            if (isGold || isSilver)
                              Icon(
                                Icons.star_rounded,
                                size: 10,
                                color: isGold
                                    ? const Color(0xFFF5C542)
                                    : const Color(0xFF94A3B8),
                              ),
                            if (mindDone)
                              Container(
                                width: 5,
                                height: 5,
                                margin: const EdgeInsets.only(left: 2),
                                decoration: const BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: TrivoColors.mindPrimary,
                                ),
                              ),
                            if (spiritDone)
                              Container(
                                width: 5,
                                height: 5,
                                margin: const EdgeInsets.only(left: 2),
                                decoration: const BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: TrivoColors.spiritPrimary,
                                ),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: 16),

            // Selected day detail card
            ChromeCard(
              accentColor: selectedGold
                  ? const Color(0xFFF5C542)
                  : (selectedSilver ? const Color(0xFF94A3B8) : null),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        'Resumen del $_selectedDateKey',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const Spacer(),
                      if (selectedGold || selectedSilver)
                        InkWell(
                          borderRadius: BorderRadius.circular(999),
                          onTap: () {
                            MedalCelebrationDialog.show(
                              context,
                              isGold: selectedGold,
                              dateKey: _selectedDateKey,
                            );
                          },
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              TrivoGoldMedal(
                                unlocked: selectedGold,
                                progress: 1.0,
                                size: 26,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                selectedGold ? 'Ver oro' : 'Ver plata',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: selectedGold
                                      ? const Color(0xFFD49B1A)
                                      : const Color(0xFF64748B),
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  _DetailRow(
                    color: TrivoColors.bodyPrimary,
                    label: 'Cuerpo',
                    value: '$selectedBodyDone/3 (meta pasos: $selectedStepGoal)',
                  ),
                  if (selectedMetric != null) ...[
                    const SizedBox(height: 4),
                    Padding(
                      padding: const EdgeInsets.only(left: 16),
                      child: Text(
                        [
                          'Déficit: ${selectedMetric.isFitiaInRange ? "OK" : "No"}'
                              '${selectedMetric.caloriesGoal != null ? " (${selectedMetric.caloriesConsumed}/${selectedMetric.caloriesGoal})" : ""}',
                          'Actividad: ${selectedMetric.isActivityCompleted ? (selectedMetric.activityName ?? "OK") : "No"}',
                          'Pasos: ${selectedMetric.isStepsCompleted(stepGoal: selectedStepGoal) ? "OK" : "No"} (${selectedMetric.watchSteps})',
                        ].join(' · '),
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: theme.colorScheme.onSurface
                              .withValues(alpha: 0.62),
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 6),
                  _DetailRow(
                    color: TrivoColors.mindPrimary,
                    label: 'Mente',
                    value: '$selectedMindDone/$mindTotal metas',
                  ),
                  const SizedBox(height: 6),
                  _DetailRow(
                    color: TrivoColors.spiritPrimary,
                    label: 'Espíritu',
                    value: '$selectedSpiritDone/$spiritTotal metas',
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

class _LegendItem extends StatelessWidget {
  const _LegendItem({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 5),
        Text(
          label,
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
                fontWeight: FontWeight.w600,
              ),
        ),
      ],
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.color,
    required this.label,
    required this.value,
  });

  final Color color;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 8),
        Text(
          label,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                fontWeight: FontWeight.w700,
              ),
        ),
        const Spacer(),
        Text(
          value,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                fontWeight: FontWeight.w600,
              ),
        ),
      ],
    );
  }
}
