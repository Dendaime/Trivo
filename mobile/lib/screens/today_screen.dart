import 'package:material_ui/material_ui.dart';
import '../state/trivo_controller.dart';
import '../theme/trivo_theme.dart';
import '../widgets/achievement_calendar_sheet.dart';
import '../widgets/chrome_card.dart';
import '../widgets/day_navigator_bar.dart';
import '../widgets/trivo_asterisk_gauge.dart';

/// Main daily screen ("Hoy") unifying Cuerpo, Mente, and Espíritu in one frictionless view.
class TodayScreen extends StatelessWidget {
  const TodayScreen({
    super.key,
    required this.controller,
    required this.onNavigateTab,
  });

  final TrivoController controller;
  final ValueChanged<int> onNavigateTab;

  String _headingForSelectedDate() {
    if (controller.isSelectedDateToday) return 'Tu equilibrio de hoy';
    final d = controller.selectedDate;
    final t = DateTime(
      controller.today.year,
      controller.today.month,
      controller.today.day,
    );
    final diff = d.difference(t).inDays;
    if (diff == -1) return 'Tu equilibrio de ayer';
    if (diff == 1) return 'Plan de mañana';
    if (diff < 0) return 'Resumen del día';
    return 'Planificación del día';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final selectedKey = controller.selectedDateKey;
    final bodyMetric = controller.selectedBodyMetric;
    final activeMind = controller.activeMindGoals;
    final activeSpirit = controller.activeSpiritItems;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
      children: [
        DayNavigatorBar(controller: controller),
        const SizedBox(height: 12),
        // Heading & streak pill
        Row(
          children: [
            Expanded(
              child: Text(
                _headingForSelectedDate(),
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.4,
                ),
              ),
            ),
            if (controller.mindCurrentStreak > 0)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
                decoration: BoxDecoration(
                  color: TrivoColors.mindPrimary.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: TrivoColors.mindPrimary.withValues(alpha: 0.35),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.local_fire_department_rounded,
                      size: 16,
                      color: TrivoColors.mindPrimary,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      '${controller.mindCurrentStreak}d',
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 13,
                        color: TrivoColors.mindPrimary,
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
        const SizedBox(height: 14),

        // Hero Card: Trivo 3-Pillar Asterisk Balance Gauge
        ChromeCard(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
          child: Row(
            children: [
              TrivoAsteriskGauge(
                bodyScore: controller.selectedBodyScore,
                mindScore: controller.selectedMindScore,
                spiritScore: controller.selectedSpiritScore,
                goldMedalUnlocked: controller.selectedGoldMedalUnlocked,
                size: 152,
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _MiniPillarBar(
                      label: 'Cuerpo',
                      score: controller.selectedBodyScore,
                      color: controller.selectedGoldMedalUnlocked
                          ? const Color(0xFFD49B1A)
                          : TrivoColors.bodyPrimary,
                      detail:
                          '${controller.selectedBodyCompletedCount}/3 parámetros',
                      onTap: () => onNavigateTab(1),
                    ),
                    const SizedBox(height: 12),
                    _MiniPillarBar(
                      label: 'Mente',
                      score: controller.selectedMindScore,
                      color: TrivoColors.mindPrimary,
                      detail:
                          '${controller.selectedMindCompletedCount}/${activeMind.length} metas',
                      onTap: () => onNavigateTab(2),
                    ),
                    const SizedBox(height: 12),
                    _MiniPillarBar(
                      label: 'Espíritu',
                      score: controller.selectedSpiritScore,
                      color: TrivoColors.spiritPrimary,
                      detail:
                          '${controller.selectedSpiritCompletedCount}/${activeSpirit.length} metas',
                      onTap: () => onNavigateTab(3),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // Streak buttons (Cuerpo / Mente / Espíritu) + Calendar button
        Row(
          children: [
            Expanded(
              child: _StreakChipButton(
                label: 'Cuerpo',
                days: controller.bodyCurrentStreak,
                color: controller.selectedBodyGoldUnlocked
                    ? const Color(0xFFD49B1A)
                    : TrivoColors.bodyPrimary,
                icon: Icons.favorite_rounded,
                onTap: () => onNavigateTab(1),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _StreakChipButton(
                label: 'Mente',
                days: controller.mindCurrentStreak,
                color: TrivoColors.mindPrimary,
                icon: Icons.bolt_rounded,
                onTap: () => onNavigateTab(2),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _StreakChipButton(
                label: 'Espíritu',
                days: controller.spiritCurrentStreak,
                color: TrivoColors.spiritPrimary,
                icon: Icons.auto_awesome_rounded,
                onTap: () => onNavigateTab(3),
              ),
            ),
            const SizedBox(width: 8),
            Material(
              color: theme.colorScheme.surface,
              borderRadius: BorderRadius.circular(16),
              child: InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: () {
                  showModalBottomSheet<void>(
                    context: context,
                    isScrollControlled: true,
                    showDragHandle: true,
                    builder: (_) =>
                        AchievementCalendarSheet(controller: controller),
                  );
                },
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: theme.colorScheme.outline.withValues(alpha: 0.7),
                      width: 1.1,
                    ),
                  ),
                  child: const Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.calendar_month_rounded, size: 19),
                      SizedBox(height: 2),
                      Text(
                        'Logros',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),

        // 1. CUERPO QUICK CARD (3 daily parameters + gold medal indicator)
        ChromeCard(
          accentColor: controller.selectedBodyGoldUnlocked
              ? const Color(0xFFF5C542)
              : TrivoColors.bodyPrimary,
          onTap: () => onNavigateTab(1),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const PillarBadge(
                    label: 'Cuerpo',
                    color: TrivoColors.bodyPrimary,
                    icon: Icons.favorite_rounded,
                  ),
                  const Spacer(),
                  TextButton.icon(
                    onPressed: controller.isSyncingHealth
                        ? null
                        : () async {
                            final res = await controller.syncAppleHealth();
                            await controller.syncFitiaNutrition(
                              dateKey: selectedKey,
                              silent: true,
                            );
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text(res.message)),
                              );
                            }
                          },
                    icon: controller.isSyncingHealth
                        ? const SizedBox(
                            width: 14,
                            height: 14,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.sync_rounded, size: 17),
                    label: const Text('Salud'),
                    style: TextButton.styleFrom(
                      foregroundColor: TrivoColors.bodyPrimary,
                      visualDensity: VisualDensity.compact,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: _QuickStatTile(
                      label: 'Fitia',
                      value: (bodyMetric.caloriesGoal != null &&
                              bodyMetric.caloriesGoal! > 0)
                          ? '${bodyMetric.caloriesConsumed} / ${bodyMetric.caloriesGoal}'
                          : bodyMetric.caloriesConsumed > 0
                              ? '${bodyMetric.caloriesConsumed}'
                              : '--',
                    ),
                  ),
                  Expanded(
                    child: _QuickStatTile(
                      label: 'Actividad',
                      value: bodyMetric.isActivityCompleted ? 'OK' : '--',
                    ),
                  ),
                  Expanded(
                    child: _QuickStatTile(
                      label: 'Pasos reloj',
                      value: bodyMetric.watchSteps > 0
                          ? '${bodyMetric.watchSteps}'
                          : '--',
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // 2. MENTE QUICK GOALS CARD
        ChromeCard(
          accentColor: TrivoColors.mindPrimary,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  PillarBadge(
                    label: controller.isSelectedDateToday
                        ? 'Mente · Metas de hoy'
                        : 'Mente · Metas del día',
                    color: TrivoColors.mindPrimary,
                    icon: Icons.bolt_rounded,
                  ),
                  const Spacer(),
                  TextButton(
                    onPressed: () => onNavigateTab(2),
                    style: TextButton.styleFrom(
                      foregroundColor: TrivoColors.mindPrimary,
                      visualDensity: VisualDensity.compact,
                    ),
                    child: const Text('Ver todo'),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              if (activeMind.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Text(
                    'Cargá al menos 3 metas diarias en la pestaña Mente.',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurface.withValues(alpha: 0.65),
                    ),
                  ),
                )
              else ...[
                ...activeMind.take(5).map((goal) {
                  final done =
                      controller.isGoalCompletedOn(goal.id, selectedKey);
                  return _QuickGoalRow(
                    title: goal.title,
                    category: goal.category,
                    done: done,
                    accentColor: TrivoColors.mindPrimary,
                    onTap: () =>
                        controller.toggleMindGoalOn(goal.id, selectedKey),
                  );
                }),
                if (controller.mindMissingMinimum > 0)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      'Mínimo sugerido: 3 metas (faltan ${controller.mindMissingMinimum}).',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: TrivoColors.mindPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 14),

        // 3. ESPÍRITU QUICK GOALS CARD (UNIFIED WITH MENTE)
        ChromeCard(
          accentColor: TrivoColors.spiritPrimary,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  PillarBadge(
                    label: controller.isSelectedDateToday
                        ? 'Espíritu · Metas de hoy'
                        : 'Espíritu · Metas del día',
                    color: TrivoColors.spiritPrimary,
                    icon: Icons.auto_awesome_rounded,
                  ),
                  const Spacer(),
                  TextButton(
                    onPressed: () => onNavigateTab(3),
                    style: TextButton.styleFrom(
                      foregroundColor: TrivoColors.spiritPrimary,
                      visualDensity: VisualDensity.compact,
                    ),
                    child: const Text('Ver todo'),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              if (activeSpirit.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Text(
                    'Cargá al menos 3 metas diarias en la pestaña Espíritu.',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurface.withValues(alpha: 0.65),
                    ),
                  ),
                )
              else ...[
                ...activeSpirit.take(5).map((item) {
                  final done =
                      controller.isSpiritCompletedOn(item.id, selectedKey);
                  return _QuickGoalRow(
                    title: item.title,
                    category: item.category,
                    done: done,
                    accentColor: TrivoColors.spiritPrimary,
                    onTap: () =>
                        controller.toggleSpiritItemOn(item.id, selectedKey),
                  );
                }),
                if (controller.spiritMissingMinimum > 0)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      'Mínimo sugerido: 3 metas (faltan ${controller.spiritMissingMinimum}).',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: TrivoColors.spiritPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _QuickGoalRow extends StatelessWidget {
  const _QuickGoalRow({
    required this.title,
    required this.category,
    required this.done,
    required this.accentColor,
    required this.onTap,
  });

  final String title;
  final String category;
  final bool done;
  final Color accentColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 7),
        child: Row(
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: 24,
              height: 24,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: done ? accentColor : Colors.transparent,
                border: Border.all(
                  color: done ? accentColor : theme.colorScheme.outline,
                  width: 1.8,
                ),
              ),
              child: done
                  ? const Icon(
                      Icons.check_rounded,
                      size: 16,
                      color: Colors.white,
                    )
                  : null,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                title,
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                  decoration: done ? TextDecoration.lineThrough : null,
                  color: done
                      ? theme.colorScheme.onSurface.withValues(alpha: 0.45)
                      : null,
                ),
              ),
            ),
            Text(
              category,
              style: theme.textTheme.labelSmall?.copyWith(
                color: theme.colorScheme.onSurface.withValues(alpha: 0.52),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MiniPillarBar extends StatelessWidget {
  const _MiniPillarBar({
    required this.label,
    required this.score,
    required this.color,
    required this.detail,
    required this.onTap,
  });

  final String label;
  final double score;
  final Color color;
  final String detail;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(color: color, shape: BoxShape.circle),
              ),
              const SizedBox(width: 6),
              Text(
                label,
                style: theme.textTheme.labelMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const Spacer(),
              Text(
                '${(score * 100).round()}%',
                style: theme.textTheme.labelSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: color,
                ),
              ),
            ],
          ),
          const SizedBox(height: 5),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              value: score,
              minHeight: 6,
              backgroundColor: color.withValues(alpha: 0.14),
              valueColor: AlwaysStoppedAnimation<Color>(color),
            ),
          ),
          const SizedBox(height: 3),
          Text(
            detail,
            style: theme.textTheme.labelSmall?.copyWith(
              color: theme.colorScheme.onSurface.withValues(alpha: 0.56),
            ),
          ),
        ],
      ),
    );
  }
}

class _QuickStatTile extends StatelessWidget {
  const _QuickStatTile({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: theme.textTheme.labelSmall?.copyWith(
            color: theme.colorScheme.onSurface.withValues(alpha: 0.58),
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    );
  }
}

class _StreakChipButton extends StatelessWidget {
  const _StreakChipButton({
    required this.label,
    required this.days,
    required this.color,
    required this.icon,
    required this.onTap,
  });

  final String label;
  final int days;
  final Color color;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Material(
      color: color.withValues(alpha: isDark ? 0.14 : 0.09),
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: color.withValues(alpha: 0.35),
              width: 1.0,
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(icon, size: 13, color: color),
                  const SizedBox(width: 3),
                  Text(
                    '${days}d',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w900,
                      color: color,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 2),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                  color: Theme.of(context)
                      .colorScheme
                      .onSurface
                      .withValues(alpha: 0.72),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
