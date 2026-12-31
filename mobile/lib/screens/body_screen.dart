import 'package:material_ui/material_ui.dart';
import '../models/body_metric.dart';
import '../state/trivo_controller.dart';
import '../theme/trivo_theme.dart';
import '../widgets/chrome_card.dart';

/// Cuerpo (Body - Red/Magenta) screen connected to Apple Health (HealthKit)
/// as the hub for Xiaomi Home / Zepp Life and Fitia, plus manual entry fallback.
class BodyScreen extends StatelessWidget {
  const BodyScreen({super.key, required this.controller});

  final TrivoController controller;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final todayMetric = controller.todayBodyMetric;
    final latestWeightMetric = controller.latestBodyWithWeight;
    final history = controller.bodyLast7Days;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
      children: [
        Row(
          children: [
            const PillarBadge(
              label: 'Cuerpo · Apple Salud',
              color: TrivoColors.bodyPrimary,
              icon: Icons.favorite_rounded,
            ),
            const Spacer(),
            FilledButton.icon(
              onPressed: () => _openManualEntrySheet(context, todayMetric),
              icon: const Icon(Icons.edit_rounded, size: 16),
              label: const Text('Registrar'),
              style: FilledButton.styleFrom(
                backgroundColor: TrivoColors.bodyPrimary,
                foregroundColor: Colors.white,
                visualDensity: VisualDensity.compact,
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),

        // Apple HealthKit Hub Card
        ChromeCard(
          accentColor: TrivoColors.bodyPrimary,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      gradient: TrivoColors.bodyGradient,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.monitor_heart_rounded,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Hub Apple Health (HealthKit)',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          'Xiaomi Home / Zepp Life + Fitia → Apple Salud → Trivo',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: theme.colorScheme.onSurface
                                .withValues(alpha: 0.62),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  FilledButton.icon(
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
                            width: 15,
                            height: 15,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.sync_rounded, size: 18),
                    label: Text(
                      controller.isHealthKitSupported
                          ? 'Sincronizar Apple Salud'
                          : 'Probar HealthKit (iOS)',
                    ),
                    style: FilledButton.styleFrom(
                      backgroundColor: TrivoColors.bodyPrimary,
                      foregroundColor: Colors.white,
                    ),
                  ),
                  if (!controller.isHealthKitSupported || !todayMetric.hasAnyData)
                    OutlinedButton.icon(
                      onPressed: () async {
                        await controller.loadSampleBodyMetrics();
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text(
                                'Datos de ejemplo de 7 días cargados.',
                              ),
                            ),
                          );
                        }
                      },
                      icon: const Icon(Icons.auto_graph_rounded, size: 17),
                      label: const Text('Cargar ejemplo 7d'),
                    ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Biometric metrics grid
        GridView.count(
          crossAxisCount: 2,
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          childAspectRatio: 1.48,
          children: [
            _BiometricCard(
              icon: Icons.monitor_weight_outlined,
              label: 'Peso',
              value: latestWeightMetric?.weightKg != null
                  ? '${latestWeightMetric!.weightKg!.toStringAsFixed(1)} kg'
                  : '--',
              caption: latestWeightMetric?.bodyFatPct != null
                  ? 'Grasa ${latestWeightMetric!.bodyFatPct!.toStringAsFixed(1)}% · IMC ${latestWeightMetric.bmi?.toStringAsFixed(1) ?? '--'}'
                  : 'Balanza Xiaomi / Zepp Life',
            ),
            _BiometricCard(
              icon: Icons.directions_walk_rounded,
              label: 'Pasos hoy',
              value: todayMetric.steps > 0 ? '${todayMetric.steps}' : '--',
              caption: 'Meta: ${controller.settings.dailyStepGoal} pasos',
              progress: (todayMetric.steps / controller.settings.dailyStepGoal)
                  .clamp(0.0, 1.0),
            ),
            _BiometricCard(
              icon: Icons.local_fire_department_rounded,
              label: 'Calorías quemadas',
              value: todayMetric.caloriesBurned > 0
                  ? '${todayMetric.caloriesBurned} kcal'
                  : '--',
              caption: 'Meta: ${controller.settings.dailyBurnGoal} kcal',
              progress:
                  (todayMetric.caloriesBurned / controller.settings.dailyBurnGoal)
                      .clamp(0.0, 1.0),
            ),
            _BiometricCard(
              icon: Icons.restaurant_rounded,
              label: 'Calorías consumidas',
              value: todayMetric.caloriesConsumed > 0
                  ? '${todayMetric.caloriesConsumed} kcal'
                  : '--',
              caption: 'Sincronizado desde Fitia',
            ),
          ],
        ),
        const SizedBox(height: 12),

        // Workouts bar
        ChromeCard(
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: TrivoColors.bodyPrimary.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.fitness_center_rounded,
                  color: TrivoColors.bodyPrimary,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Entrenamientos de hoy',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      todayMetric.workoutsCount > 0
                          ? '${todayMetric.workoutsCount} sesión(es) · ${todayMetric.workoutMinutes} min totales'
                          : 'Sin sesiones registradas todavía hoy',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurface
                            .withValues(alpha: 0.62),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Nutrición · Fitia (Read-only integration card)
        _FitiaNutritionCard(
          metric: todayMetric,
          onSyncFitia: () async {
            final res = await controller.syncFitiaNutrition();
            if (context.mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text(res.message)),
              );
            }
          },
        ),
        const SizedBox(height: 16),

        // 7-day Steps & Weight Trend Card
        ChromeCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Actividad últimos 7 días',
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Pasos diarios respecto a tu objetivo (${controller.settings.dailyStepGoal})',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.58),
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                height: 126,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: history.map((m) {
                    final ratio = controller.settings.dailyStepGoal > 0
                        ? (m.steps / controller.settings.dailyStepGoal)
                            .clamp(0.06, 1.0)
                        : 0.06;
                    final isToday = m.dateKey == controller.todayKey;
                    final dayNum = m.dateKey.split('-').last;
                    return Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            if (m.weightKg != null)
                              Text(
                                m.weightKg!.toStringAsFixed(1),
                                style: theme.textTheme.labelSmall?.copyWith(
                                  fontSize: 10,
                                  color: theme.colorScheme.onSurface
                                      .withValues(alpha: 0.62),
                                ),
                              ),
                            const SizedBox(height: 4),
                            Expanded(
                              child: Align(
                                alignment: Alignment.bottomCenter,
                                child: FractionallySizedBox(
                                  heightFactor: m.steps > 0 ? ratio : 0.08,
                                  child: Container(
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(8),
                                      gradient: m.steps > 0
                                          ? TrivoColors.bodyGradient
                                          : null,
                                      color: m.steps > 0
                                          ? null
                                          : theme.colorScheme.outline
                                              .withValues(alpha: 0.25),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              dayNum,
                              style: theme.textTheme.labelSmall?.copyWith(
                                fontWeight: isToday
                                    ? FontWeight.w800
                                    : FontWeight.w500,
                                color: isToday
                                    ? TrivoColors.bodyPrimary
                                    : theme.colorScheme.onSurface
                                        .withValues(alpha: 0.6),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Future<void> _openManualEntrySheet(
    BuildContext context,
    BodyDailyMetric current,
  ) async {
    final weightCtrl = TextEditingController(
      text: current.weightKg?.toStringAsFixed(1) ?? '',
    );
    final fatCtrl = TextEditingController(
      text: current.bodyFatPct?.toStringAsFixed(1) ?? '',
    );
    final bmiCtrl = TextEditingController(
      text: current.bmi?.toStringAsFixed(1) ?? '',
    );
    final stepsCtrl = TextEditingController(
      text: current.steps > 0 ? '${current.steps}' : '',
    );
    final burnedCtrl = TextEditingController(
      text: current.caloriesBurned > 0 ? '${current.caloriesBurned}' : '',
    );
    final consumedCtrl = TextEditingController(
      text: current.caloriesConsumed > 0 ? '${current.caloriesConsumed}' : '',
    );
    final workoutMinCtrl = TextEditingController(
      text: current.workoutMinutes > 0 ? '${current.workoutMinutes}' : '',
    );

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) {
        return Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            4,
            20,
            MediaQuery.of(ctx).viewInsets.bottom + 24,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Registrar métricas de hoy',
                  style: Theme.of(ctx).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: weightCtrl,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: const InputDecoration(
                          labelText: 'Peso (kg)',
                          hintText: '75.8',
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: fatCtrl,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: const InputDecoration(
                          labelText: 'Grasa (%)',
                          hintText: '17.2',
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: bmiCtrl,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: const InputDecoration(
                          labelText: 'IMC',
                          hintText: '24.4',
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: stepsCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Pasos',
                          hintText: '8500',
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: burnedCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Kcal quemadas',
                          hintText: '480',
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: consumedCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Kcal consumidas',
                          hintText: '2100',
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: workoutMinCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Minutos de entrenamiento',
                    hintText: '45',
                  ),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: () async {
                      final workoutMins =
                          int.tryParse(workoutMinCtrl.text.trim()) ?? 0;
                      await controller.saveManualBodyMetric(
                        BodyDailyMetric(
                          dateKey: controller.todayKey,
                          weightKg: double.tryParse(
                            weightCtrl.text.trim().replaceAll(',', '.'),
                          ),
                          bodyFatPct: double.tryParse(
                            fatCtrl.text.trim().replaceAll(',', '.'),
                          ),
                          bmi: double.tryParse(
                            bmiCtrl.text.trim().replaceAll(',', '.'),
                          ),
                          steps: int.tryParse(stepsCtrl.text.trim()) ?? 0,
                          caloriesBurned:
                              int.tryParse(burnedCtrl.text.trim()) ?? 0,
                          caloriesConsumed:
                              int.tryParse(consumedCtrl.text.trim()) ?? 0,
                          workoutMinutes: workoutMins,
                          workoutsCount: workoutMins > 0 ? 1 : 0,
                          source: 'manual',
                          updatedAt: controller.today,
                        ),
                      );
                      if (ctx.mounted) Navigator.of(ctx).pop();
                    },
                    style: FilledButton.styleFrom(
                      backgroundColor: TrivoColors.bodyPrimary,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    child: const Text(
                      'Guardar métricas',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _BiometricCard extends StatelessWidget {
  const _BiometricCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.caption,
    this.progress,
  });

  final IconData icon;
  final String label;
  final String value;
  final String caption;
  final double? progress;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ChromeCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 17, color: TrivoColors.bodyPrimary),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.65),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const Spacer(),
          Text(
            value,
            style: theme.textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w800,
              letterSpacing: -0.4,
            ),
          ),
          if (progress != null) ...[
            const SizedBox(height: 6),
            ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: LinearProgressIndicator(
                value: progress,
                minHeight: 5,
                backgroundColor:
                    TrivoColors.bodyPrimary.withValues(alpha: 0.14),
                valueColor:
                    const AlwaysStoppedAnimation<Color>(TrivoColors.bodyPrimary),
              ),
            ),
          ],
          const SizedBox(height: 4),
          Text(
            caption,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.labelSmall?.copyWith(
              color: theme.colorScheme.onSurface.withValues(alpha: 0.56),
            ),
          ),
        ],
      ),
    );
  }
}

class _FitiaNutritionCard extends StatelessWidget {
  const _FitiaNutritionCard({
    required this.metric,
    required this.onSyncFitia,
  });

  final BodyDailyMetric metric;
  final VoidCallback onSyncFitia;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final goal = metric.caloriesGoal;
    final consumed = metric.caloriesConsumed;
    final remaining = metric.caloriesRemaining;
    final isOver = remaining != null && remaining < 0;
    final kcalRatio =
        (goal != null && goal > 0) ? (consumed / goal).clamp(0.0, 1.0) : 0.0;

    return ChromeCard(
      accentColor: TrivoColors.bodyPrimary,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const PillarBadge(
                label: 'Nutrición · Fitia',
                color: TrivoColors.bodyPrimary,
                icon: Icons.pie_chart_outline_rounded,
              ),
              const Spacer(),
              TextButton.icon(
                onPressed: onSyncFitia,
                icon: const Icon(Icons.sync_rounded, size: 16),
                label: const Text('Fitia'),
                style: TextButton.styleFrom(
                  foregroundColor: TrivoColors.bodyPrimary,
                  visualDensity: VisualDensity.compact,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (!metric.hasNutritionData)
            Text(
              'Cargá tus comidas en Fitia como siempre y sincronizá acá para ver tus calorías disponibles y macros del día.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurface.withValues(alpha: 0.65),
              ),
            )
          else ...[
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        goal != null
                            ? '$consumed / $goal kcal'
                            : '$consumed kcal consumidas',
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.3,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Registrado en Fitia (solo lectura)',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: theme.colorScheme.onSurface
                              .withValues(alpha: 0.56),
                        ),
                      ),
                    ],
                  ),
                ),
                if (remaining != null)
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: (isOver
                              ? Colors.orange
                              : TrivoColors.spiritPrimary)
                          .withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      isOver
                          ? '+${remaining.abs()} kcal exceso'
                          : '$remaining kcal disp.',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: isOver
                            ? Colors.orange
                            : TrivoColors.spiritPrimary,
                      ),
                    ),
                  ),
              ],
            ),
            if (goal != null && goal > 0) ...[
              const SizedBox(height: 10),
              ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: LinearProgressIndicator(
                  value: kcalRatio,
                  minHeight: 8,
                  backgroundColor:
                      TrivoColors.bodyPrimary.withValues(alpha: 0.14),
                  valueColor: AlwaysStoppedAnimation<Color>(
                    isOver ? Colors.orange : TrivoColors.bodyPrimary,
                  ),
                ),
              ),
            ],
            if (metric.proteinG != null ||
                metric.carbsG != null ||
                metric.fatG != null) ...[
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: _MacroColumn(
                      label: 'Proteína',
                      value: metric.proteinG,
                      goal: metric.proteinGoalG,
                      color: TrivoColors.bodyPrimary,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _MacroColumn(
                      label: 'Carbos',
                      value: metric.carbsG,
                      goal: metric.carbsGoalG,
                      color: TrivoColors.mindPrimary,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _MacroColumn(
                      label: 'Grasas',
                      value: metric.fatG,
                      goal: metric.fatGoalG,
                      color: TrivoColors.spiritPrimary,
                    ),
                  ),
                ],
              ),
            ],
          ],
        ],
      ),
    );
  }
}

class _MacroColumn extends StatelessWidget {
  const _MacroColumn({
    required this.label,
    required this.value,
    required this.goal,
    required this.color,
  });

  final String label;
  final double? value;
  final double? goal;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final v = value ?? 0;
    final ratio = (goal != null && goal! > 0) ? (v / goal!).clamp(0.0, 1.0) : 0.0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: theme.textTheme.labelSmall?.copyWith(
            color: theme.colorScheme.onSurface.withValues(alpha: 0.62),
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          goal != null
              ? '${v.round()}/${goal!.round()}g'
              : '${v.round()}g',
          style: theme.textTheme.labelLarge?.copyWith(
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 5),
        ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: LinearProgressIndicator(
            value: ratio,
            minHeight: 5,
            backgroundColor: color.withValues(alpha: 0.14),
            valueColor: AlwaysStoppedAnimation<Color>(color),
          ),
        ),
      ],
    );
  }
}
