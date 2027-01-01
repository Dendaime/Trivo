import 'package:material_ui/material_ui.dart';
import '../state/trivo_controller.dart';
import '../theme/trivo_theme.dart';
import '../widgets/chrome_card.dart';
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

  String _spanishTodayHeader(DateTime dt) {
    const weekdays = [
      'Lunes',
      'Martes',
      'Miércoles',
      'Jueves',
      'Viernes',
      'Sábado',
      'Domingo',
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
    return '${weekdays[dt.weekday - 1]} ${dt.day} ${months[dt.month - 1]}';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final bodyToday = controller.todayBodyMetric;
    final latestWeight = controller.latestBodyWithWeight?.weightKg;
    final activeMind = controller.activeMindGoals;
    final activeSpirit = controller.activeSpiritItems;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
      children: [
        // Date & daily closure subtitle
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _spanishTodayHeader(controller.today),
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: theme.colorScheme.onSurface.withValues(alpha: 0.62),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Tu equilibrio de hoy',
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.4,
                    ),
                  ),
                ],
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
        const SizedBox(height: 16),

        // Hero Card: Trivo 3-Pillar Asterisk Balance Gauge
        ChromeCard(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
          child: Row(
            children: [
              TrivoAsteriskGauge(
                bodyScore: controller.todayBodyScore,
                mindScore: controller.todayMindScore,
                spiritScore: controller.todaySpiritScore,
                size: 152,
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _MiniPillarBar(
                      label: 'Cuerpo',
                      score: controller.todayBodyScore,
                      color: TrivoColors.bodyPrimary,
                      detail: bodyToday.hasAnyData
                          ? '${bodyToday.steps} pasos'
                          : 'Sin sincronizar',
                      onTap: () => onNavigateTab(1),
                    ),
                    const SizedBox(height: 12),
                    _MiniPillarBar(
                      label: 'Mente',
                      score: controller.todayMindScore,
                      color: TrivoColors.mindPrimary,
                      detail:
                          '${controller.todayMindCompletedCount}/${activeMind.length} metas',
                      onTap: () => onNavigateTab(2),
                    ),
                    const SizedBox(height: 12),
                    _MiniPillarBar(
                      label: 'Espíritu',
                      score: controller.todaySpiritScore,
                      color: TrivoColors.spiritPrimary,
                      detail:
                          '${controller.todaySpiritCompletedCount}/${activeSpirit.length} metas',
                      onTap: () => onNavigateTab(3),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),

        // 1. CUERPO QUICK CARD
        ChromeCard(
          accentColor: TrivoColors.bodyPrimary,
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
                    label: const Text('Apple Salud'),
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
                      label: 'Peso',
                      value: latestWeight != null
                          ? '${latestWeight.toStringAsFixed(1)} kg'
                          : '--',
                    ),
                  ),
                  Expanded(
                    child: _QuickStatTile(
                      label: 'Pasos',
                      value: bodyToday.steps > 0 ? '${bodyToday.steps}' : '--',
                    ),
                  ),
                  Expanded(
                    child: _QuickStatTile(
                      label: 'Kcal activas',
                      value: bodyToday.caloriesBurned > 0
                          ? '${bodyToday.caloriesBurned}'
                          : '--',
                    ),
                  ),
                  if (bodyToday.caloriesRemaining != null)
                    Expanded(
                      child: _QuickStatTile(
                        label: 'Kcal disp.',
                        value: '${bodyToday.caloriesRemaining}',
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
                  const PillarBadge(
                    label: 'Mente · Metas de hoy',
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
                  final done = controller.isGoalCompletedToday(goal.id);
                  return _QuickGoalRow(
                    title: goal.title,
                    category: goal.category,
                    done: done,
                    accentColor: TrivoColors.mindPrimary,
                    onTap: () => controller.toggleMindGoalToday(goal.id),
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
                  const PillarBadge(
                    label: 'Espíritu · Metas de hoy',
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
                  final done = controller.isSpiritCompletedToday(item.id);
                  return _QuickGoalRow(
                    title: item.title,
                    category: item.category,
                    done: done,
                    accentColor: TrivoColors.spiritPrimary,
                    onTap: () => controller.toggleSpiritItemToday(item.id),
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
