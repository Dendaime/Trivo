import 'package:material_ui/material_ui.dart';
import '../models/body_metric.dart';
import '../state/trivo_controller.dart';
import '../theme/trivo_theme.dart';
import '../widgets/chrome_card.dart';
import '../widgets/trivo_gold_medal.dart';

/// Cuerpo (Body - Red/Magenta) focused on the 3 mandatory daily parameters:
/// 1. Fitia: staying within Fitia's ±10% calorie deficit range.
/// 2. Actividad: logging a workout from Huawei Health (e.g. stationary bike).
/// 3. Pasos: > 11,000 steps recorded strictly by the Huawei watch (NOT iPhone).
///
/// 2/3 completed = 100% Cuerpo goal.
/// 3/3 completed = 100% + unlocks the metallic GOLD Trivo medal!
class BodyScreen extends StatelessWidget {
  const BodyScreen({super.key, required this.controller});

  final TrivoController controller;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final today = controller.todayBodyMetric;
    final stepGoal = controller.settings.dailyStepGoal;
    final completed = today.completedPillarsCount(stepGoal: stepGoal);
    final goldUnlocked = today.isGoldMedalUnlocked(stepGoal: stepGoal);
    final pct = (today.progressScore(stepGoal: stepGoal) * 100).round();

    final fitiaOk = today.isFitiaInRange;
    final activityOk = today.isActivityCompleted;
    final stepsOk = today.isStepsCompleted(stepGoal: stepGoal);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
      children: [
        Row(
          children: [
            const PillarBadge(
              label: 'Cuerpo · Metas diarias',
              color: TrivoColors.bodyPrimary,
              icon: Icons.favorite_rounded,
            ),
            const Spacer(),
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
                      width: 14,
                      height: 14,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.sync_rounded, size: 17),
              label: const Text('Sincronizar'),
              style: FilledButton.styleFrom(
                backgroundColor: TrivoColors.bodyPrimary,
                foregroundColor: Colors.white,
                visualDensity: VisualDensity.compact,
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),

        // 1. HERO MEDAL CARD (2/3 = 100%, 3/3 = GOLD MEDAL)
        ChromeCard(
          accentColor:
              goldUnlocked ? const Color(0xFFF5C542) : TrivoColors.bodyPrimary,
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 18),
          child: Row(
            children: [
              TrivoGoldMedal(
                unlocked: goldUnlocked,
                progress: completed / 3.0,
                size: 78,
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      goldUnlocked
                          ? '¡Medalla dorada desbloqueada!'
                          : completed == 2
                              ? '100% cumplido · Falta 1 para oro'
                              : '$pct% · $completed de 3 parámetros',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: goldUnlocked
                            ? const Color(0xFFD49B1A)
                            : null,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '2 de 3 garantizan el 100% de Cuerpo. 3 de 3 desbloquean la medalla dorada.',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurface
                            .withValues(alpha: 0.65),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        _MiniStatusPill(label: 'Fitia', done: fitiaOk),
                        _MiniStatusPill(label: 'Actividad', done: activityOk),
                        _MiniStatusPill(label: 'Pasos', done: stepsOk),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // 2. PARAMETER 1: FITIA (Deficit ±10% range bar)
        _FitiaPillarCard(
          metric: today,
          isOk: fitiaOk,
          onSyncFitia: () async {
            final res = await controller.syncFitiaNutrition();
            if (context.mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text(res.message)),
              );
            }
          },
          onToggleManual: (val) => controller.setTodayFitiaOverride(val),
          onEditValues: () => _openFitiaSheet(context, today),
        ),
        const SizedBox(height: 14),

        // 3. PARAMETER 2: ACTIVIDAD (Huawei Health -> Apple Health)
        _ActivityPillarCard(
          metric: today,
          isOk: activityOk,
          onEditActivity: () => _openActivitySheet(context, today),
        ),
        const SizedBox(height: 14),

        // 4. PARAMETER 3: PASOS DEL RELOJ (> 11,000 Huawei watch steps, NOT iPhone)
        _WatchStepsPillarCard(
          metric: today,
          stepGoal: stepGoal,
          preferredSource: controller.settings.preferredStepSource,
          isOk: stepsOk,
          onEditSteps: () => _openStepsSheet(context, today, stepGoal),
        ),
        const SizedBox(height: 14),

        // 5. DIAGNOSTICS: Apple Health sources detected (to verify Huawei Health sharing)
        ChromeCard(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          child: Material(
            color: Colors.transparent,
            child: ExpansionTile(
              tilePadding: EdgeInsets.zero,
              childrenPadding: const EdgeInsets.only(bottom: 10),
            leading: Icon(
              Icons.sensors_rounded,
              size: 20,
              color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
            ),
            title: Text(
              'Fuentes detectadas en Apple Salud',
              style: theme.textTheme.labelLarge?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            subtitle: Text(
              'Filtro actual de reloj: "${controller.settings.preferredStepSource}"',
              style: theme.textTheme.labelSmall?.copyWith(
                color: theme.colorScheme.onSurface.withValues(alpha: 0.58),
              ),
            ),
            children: [
              if (today.detectedSources.isEmpty)
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Tocá "Sincronizar" arriba para detectar si Salud de Huawei comparte pasos y entrenamientos con Apple Salud.',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color:
                          theme.colorScheme.onSurface.withValues(alpha: 0.65),
                    ),
                  ),
                )
              else ...[
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Tocá la fuente que corresponde a tu reloj Huawei:',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color:
                          theme.colorScheme.onSurface.withValues(alpha: 0.65),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Align(
                  alignment: Alignment.centerLeft,
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: today.detectedSources.map((src) {
                      final selected = src.toLowerCase().contains(
                            controller.settings.preferredStepSource
                                .toLowerCase(),
                          );
                      return ChoiceChip(
                        label: Text(src),
                        selected: selected,
                        onSelected: (_) =>
                            controller.setPreferredStepSource(src),
                      );
                    }).toList(),
                  ),
                ),
              ],
            ],
          ),
          ),
        ),
      ],
    );
  }

  Future<void> _openFitiaSheet(
    BuildContext context,
    BodyDailyMetric current,
  ) async {
    final consumedCtrl = TextEditingController(
      text: current.caloriesConsumed > 0 ? '${current.caloriesConsumed}' : '',
    );
    final goalCtrl = TextEditingController(
      text: current.caloriesGoal != null ? '${current.caloriesGoal}' : '',
    );

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          4,
          20,
          MediaQuery.of(ctx).viewInsets.bottom + 24,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Fitia · Déficit calórico de hoy',
              style: Theme.of(ctx).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
            ),
            const SizedBox(height: 6),
            Text(
              'Se considera éxito cuando tus kcal consumidas quedan dentro del rango ±10% de tu meta.',
              style: Theme.of(ctx).textTheme.bodySmall?.copyWith(
                    color: Theme.of(ctx)
                        .colorScheme
                        .onSurface
                        .withValues(alpha: 0.65),
                  ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: consumedCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Kcal consumidas',
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    controller: goalCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Meta Fitia (kcal)',
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: () async {
                  final consumed =
                      int.tryParse(consumedCtrl.text.trim()) ?? 0;
                  final goal = int.tryParse(goalCtrl.text.trim());
                  await controller.saveTodayFitiaCalories(
                    consumed: consumed,
                    goal: goal,
                  );
                  if (ctx.mounted) Navigator.of(ctx).pop();
                },
                style: FilledButton.styleFrom(
                  backgroundColor: TrivoColors.bodyPrimary,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                child: const Text(
                  'Guardar',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _openActivitySheet(
    BuildContext context,
    BodyDailyMetric current,
  ) async {
    final nameCtrl = TextEditingController(text: current.activityName ?? '');
    final minCtrl = TextEditingController(
      text: current.workoutMinutes > 0 ? '${current.workoutMinutes}' : '',
    );

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          4,
          20,
          MediaQuery.of(ctx).viewInsets.bottom + 24,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Registrar actividad de hoy',
              style: Theme.of(ctx).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: nameCtrl,
              autofocus: true,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Actividad',
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: minCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Duración (minutos)',
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                if (current.isActivityCompleted)
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () async {
                        await controller.saveTodayActivity(
                          activityName: null,
                          minutes: 0,
                        );
                        if (ctx.mounted) Navigator.of(ctx).pop();
                      },
                      child: const Text('Quitar'),
                    ),
                  ),
                if (current.isActivityCompleted) const SizedBox(width: 10),
                Expanded(
                  child: FilledButton(
                    onPressed: () async {
                      final mins = int.tryParse(minCtrl.text.trim()) ?? 0;
                      await controller.saveTodayActivity(
                        activityName: nameCtrl.text,
                        minutes: mins,
                      );
                      if (ctx.mounted) Navigator.of(ctx).pop();
                    },
                    style: FilledButton.styleFrom(
                      backgroundColor: TrivoColors.bodyPrimary,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    child: const Text(
                      'Guardar',
                      style: TextStyle(fontWeight: FontWeight.w700),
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

  Future<void> _openStepsSheet(
    BuildContext context,
    BodyDailyMetric current,
    int stepGoal,
  ) async {
    final stepsCtrl = TextEditingController(
      text: current.watchSteps > 0 ? '${current.watchSteps}' : '',
    );

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          4,
          20,
          MediaQuery.of(ctx).viewInsets.bottom + 24,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Pasos del reloj Huawei hoy',
              style: Theme.of(ctx).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
            ),
            const SizedBox(height: 6),
            Text(
              'Meta diaria: superar $stepGoal pasos registrados por el reloj (sin contar los del iPhone).',
              style: Theme.of(ctx).textTheme.bodySmall?.copyWith(
                    color: Theme.of(ctx)
                        .colorScheme
                        .onSurface
                        .withValues(alpha: 0.65),
                  ),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: stepsCtrl,
              autofocus: true,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Pasos del reloj',
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: () async {
                  final steps = int.tryParse(stepsCtrl.text.trim()) ?? 0;
                  await controller.saveTodayWatchSteps(steps);
                  if (ctx.mounted) Navigator.of(ctx).pop();
                },
                style: FilledButton.styleFrom(
                  backgroundColor: TrivoColors.bodyPrimary,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                child: const Text(
                  'Guardar pasos',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MiniStatusPill extends StatelessWidget {
  const _MiniStatusPill({required this.label, required this.done});

  final String label;
  final bool done;

  @override
  Widget build(BuildContext context) {
    final color = done ? TrivoColors.spiritPrimary : TrivoColors.bodyPrimary;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: done ? 0.16 : 0.10),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: done ? 0.5 : 0.25)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            done ? Icons.check_circle_rounded : Icons.radio_button_unchecked,
            size: 13,
            color: color,
          ),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

class _FitiaPillarCard extends StatelessWidget {
  const _FitiaPillarCard({
    required this.metric,
    required this.isOk,
    required this.onSyncFitia,
    required this.onToggleManual,
    required this.onEditValues,
  });

  final BodyDailyMetric metric;
  final bool isOk;
  final VoidCallback onSyncFitia;
  final ValueChanged<bool?> onToggleManual;
  final VoidCallback onEditValues;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final goal = metric.caloriesGoal;
    final minG = metric.caloriesMinGoal;
    final maxG = metric.caloriesMaxGoal;
    final consumed = metric.caloriesConsumed;
    final hasRange = goal != null && minG != null && maxG != null && goal > 0;
    final outOfRange =
        hasRange && consumed > 0 && (consumed < minG || consumed > maxG);
    final barColor = isOk
        ? TrivoColors.spiritPrimary
        : (outOfRange ? const Color(0xFFF59E0B) : TrivoColors.bodyPrimary);

    return ChromeCard(
      accentColor: isOk ? TrivoColors.spiritPrimary : TrivoColors.bodyPrimary,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _PillarStatusIcon(done: isOk),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '1. Fitia · Déficit calórico',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      isOk
                          ? 'Cumplido · Dentro del rango objetivo'
                          : outOfRange
                              ? 'Fuera del rango ±10% de tu plan'
                              : 'Pendiente de registro o sincronización',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: barColor,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Sincronizar Fitia',
                onPressed: onSyncFitia,
                icon: const Icon(Icons.sync_rounded, size: 19),
              ),
              IconButton(
                tooltip: 'Editar calorías',
                onPressed: onEditValues,
                icon: const Icon(Icons.edit_outlined, size: 19),
              ),
            ],
          ),
          if (hasRange) ...[
            const SizedBox(height: 14),
            Center(
              child: Text(
                '$consumed / $goal kcal',
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.3,
                ),
              ),
            ),
            const SizedBox(height: 10),
            _FitiaRangeBar(
              consumed: consumed,
              minGoal: minG,
              maxGoal: maxG,
              goal: goal,
              barColor: barColor,
            ),
            const SizedBox(height: 4),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Mín: $minG',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.58),
                  ),
                ),
                Text(
                  'Máx: $maxG',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.58),
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            children: [
              ChoiceChip(
                label: const Text('Dentro del rango'),
                selected: metric.fitiaSuccessOverride == true,
                selectedColor:
                    TrivoColors.spiritPrimary.withValues(alpha: 0.2),
                onSelected: (v) => onToggleManual(v ? true : null),
              ),
              ChoiceChip(
                label: const Text('Fuera del rango'),
                selected: metric.fitiaSuccessOverride == false,
                selectedColor: const Color(0xFFF59E0B).withValues(alpha: 0.2),
                onSelected: (v) => onToggleManual(v ? false : null),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Horizontal range bar modeled directly on Fitia's deficit display,
/// with vertical markers at -10% (min) and +10% (max).
class _FitiaRangeBar extends StatelessWidget {
  const _FitiaRangeBar({
    required this.consumed,
    required this.minGoal,
    required this.maxGoal,
    required this.goal,
    required this.barColor,
  });

  final int consumed;
  final int minGoal;
  final int maxGoal;
  final int goal;
  final Color barColor;

  @override
  Widget build(BuildContext context) {
    final maxScale = goal * 1.35;
    final fillRatio = (consumed / maxScale).clamp(0.0, 1.0);
    final minPos = (minGoal / maxScale).clamp(0.05, 0.90);
    final maxPos = (maxGoal / maxScale).clamp(0.10, 0.95);
    final trackColor =
        Theme.of(context).colorScheme.outline.withValues(alpha: 0.26);

    return LayoutBuilder(
      builder: (context, constraints) {
        final w = constraints.maxWidth;
        return SizedBox(
          height: 22,
          child: Stack(
            alignment: Alignment.centerLeft,
            children: [
              Container(
                height: 8,
                width: w,
                decoration: BoxDecoration(
                  color: trackColor,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
              Container(
                height: 8,
                width: w * fillRatio,
                decoration: BoxDecoration(
                  color: barColor,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
              Positioned(
                left: w * minPos - 1.5,
                child: Container(
                  width: 3,
                  height: 18,
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFE5A0),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              Positioned(
                left: w * maxPos - 1.5,
                child: Container(
                  width: 3,
                  height: 18,
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFE5A0),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _ActivityPillarCard extends StatelessWidget {
  const _ActivityPillarCard({
    required this.metric,
    required this.isOk,
    required this.onEditActivity,
  });

  final BodyDailyMetric metric;
  final bool isOk;
  final VoidCallback onEditActivity;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = isOk ? TrivoColors.spiritPrimary : TrivoColors.bodyPrimary;
    return ChromeCard(
      accentColor: color,
      onTap: onEditActivity,
      child: Row(
        children: [
          _PillarStatusIcon(done: isOk),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '2. Actividad · Salud de Huawei',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  isOk
                      ? [
                          metric.activityName ?? 'Actividad registrada',
                          if (metric.workoutMinutes > 0)
                            '${metric.workoutMinutes} min',
                          if (metric.activitySource != null)
                            '(${metric.activitySource})',
                        ].join(' · ')
                      : 'Sin actividad registrada hoy en Apple Salud / Huawei.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: isOk
                        ? TrivoColors.spiritPrimary
                        : theme.colorScheme.onSurface.withValues(alpha: 0.62),
                    fontWeight: isOk ? FontWeight.w600 : FontWeight.w400,
                  ),
                ),
              ],
            ),
          ),
          const Icon(Icons.edit_outlined, size: 19),
        ],
      ),
    );
  }
}

class _WatchStepsPillarCard extends StatelessWidget {
  const _WatchStepsPillarCard({
    required this.metric,
    required this.stepGoal,
    required this.preferredSource,
    required this.isOk,
    required this.onEditSteps,
  });

  final BodyDailyMetric metric;
  final int stepGoal;
  final String preferredSource;
  final bool isOk;
  final VoidCallback onEditSteps;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = isOk ? TrivoColors.spiritPrimary : TrivoColors.bodyPrimary;
    final ratio =
        stepGoal > 0 ? (metric.watchSteps / stepGoal).clamp(0.0, 1.0) : 0.0;

    return ChromeCard(
      accentColor: color,
      onTap: onEditSteps,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _PillarStatusIcon(done: isOk),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '3. Pasos del reloj (> $stepGoal)',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      '${metric.watchSteps} pasos'
                      '${metric.watchStepSource != null ? ' · ${metric.watchStepSource}' : ' · Esperando fuente "$preferredSource"'}',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: isOk
                            ? TrivoColors.spiritPrimary
                            : theme.colorScheme.onSurface
                                .withValues(alpha: 0.62),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.edit_outlined, size: 19),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              value: ratio,
              minHeight: 7,
              backgroundColor: color.withValues(alpha: 0.14),
              valueColor: AlwaysStoppedAnimation<Color>(color),
            ),
          ),
          if (metric.steps > 0 && metric.steps != metric.watchSteps) ...[
            const SizedBox(height: 6),
            Text(
              'Apple Salud total (incluye iPhone, no cuenta para la meta): ${metric.steps} pasos',
              style: theme.textTheme.labelSmall?.copyWith(
                color: theme.colorScheme.onSurface.withValues(alpha: 0.50),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _PillarStatusIcon extends StatelessWidget {
  const _PillarStatusIcon({required this.done});

  final bool done;

  @override
  Widget build(BuildContext context) {
    final color = done ? TrivoColors.spiritPrimary : TrivoColors.bodyPrimary;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      width: 28,
      height: 28,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: done ? color : Colors.transparent,
        border: Border.all(
          color: done ? color : Theme.of(context).colorScheme.outline,
          width: 1.8,
        ),
      ),
      child: done
          ? const Icon(Icons.check_rounded, size: 18, color: Colors.white)
          : null,
    );
  }
}
