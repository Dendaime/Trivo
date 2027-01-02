import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';
import '../config/trivo_config.dart';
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

    return RefreshIndicator(
      color: TrivoColors.bodyPrimary,
      onRefresh: () async {
        final healthRes = await controller.syncAppleHealth();
        final fitiaRes = await controller.syncFitiaNutrition();
        if (context.mounted) {
          final steps = controller.todayBodyMetric.watchSteps;
          final msg = healthRes.success
              ? 'Apple Salud: $steps pasos reloj · ${fitiaRes.success ? "Fitia actualizado" : fitiaRes.message}'
              : healthRes.message;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(msg)),
          );
        }
      },
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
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
              if (controller.isSyncingHealth)
                const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: TrivoColors.bodyPrimary,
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
                                ? '100% en Cuerpo · Falta 1 para oro'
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
                        '2 de 3 garantizan el 100% de Cuerpo. Con Mente y Espíritu al 100% obtenés Plata (2/3) u Oro (3/3).',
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
                          _MiniStatusPill(label: 'Déficit', done: fitiaOk),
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

          // 2. Déficit calórico (Fitia MCP)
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
            onEditValues: () => _openFitiaSheet(context, today),
          ),
          const SizedBox(height: 14),

          // 3. Actividad
          _ActivityPillarCard(
            metric: today,
            isOk: activityOk,
            onEditActivity: () => _openActivitySheet(context, today),
          ),
          const SizedBox(height: 14),

          // 4. Pasos
          _WatchStepsPillarCard(
            metric: today,
            stepGoal: stepGoal,
            preferredSource: controller.settings.preferredStepSource,
            isOk: stepsOk,
            onEditSteps: () => _openStepsSheet(context, today, stepGoal),
          ),
        ],
      ),
    );
  }

  Future<void> _openFitiaOAuth(BuildContext context) async {
    final baseUrl = controller.settings.vercelApiUrl.trim().isNotEmpty
        ? controller.settings.vercelApiUrl.trim()
        : TrivoConfig.apiBaseUrl;
    final cleaned = baseUrl.replaceAll(RegExp(r'/+$'), '');
    final uri = Uri.parse('$cleaned/api/fitia/connect');
    final launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!launched && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No se pudo abrir el inicio de sesión de Fitia.'),
        ),
      );
    }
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
    required this.onEditValues,
  });

  final BodyDailyMetric metric;
  final bool isOk;
  final VoidCallback onSyncFitia;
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
                      'Déficit calórico',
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
              child: Column(
                children: [
                  Text(
                    'kcal',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurface.withValues(alpha: 0.65),
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${_formatThousands(consumed)} / ${_formatThousands(goal)}',
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.4,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            _FitiaArcBar(
              consumed: consumed,
              minGoal: minG,
              maxGoal: maxG,
              goal: goal,
              barColor: barColor,
            ),
          ],
          if (metric.proteinG != null ||
              metric.carbsG != null ||
              metric.fatG != null) ...[
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: _MacroMiniBar(
                    label: 'Proteínas',
                    value: metric.proteinG ?? 0,
                    goal: metric.proteinGoalG,
                    color: (metric.proteinGoalG != null &&
                            (metric.proteinG ?? 0) >= metric.proteinGoalG!)
                        ? const Color(0xFF16C65B)
                        : const Color(0xFFF5B700),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: _MacroMiniBar(
                    label: 'Carbs',
                    value: metric.carbsG ?? 0,
                    goal: metric.carbsGoalG,
                    color: const Color(0xFFF5B700),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: _MacroMiniBar(
                    label: 'Grasas',
                    value: metric.fatG ?? 0,
                    goal: metric.fatGoalG,
                    color: const Color(0xFFF5B700),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

String _formatThousands(int value) {
  final s = value.abs().toString();
  final buf = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    final posFromRight = s.length - i;
    buf.write(s[i]);
    if (posFromRight > 1 && posFromRight % 3 == 1) {
      buf.write('.');
    }
  }
  return value < 0 ? '-${buf.toString()}' : buf.toString();
}

class _MacroMiniBar extends StatelessWidget {
  const _MacroMiniBar({
    required this.label,
    required this.value,
    required this.goal,
    required this.color,
  });

  final String label;
  final double value;
  final double? goal;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final v = value.round();
    final g = (goal != null && goal! > 0) ? goal!.round() : null;
    final ratio = g != null ? (value / goal!).clamp(0.0, 1.0) : 0.0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Text(
          label,
          style: theme.textTheme.labelMedium?.copyWith(
            fontWeight: FontWeight.w500,
            color: theme.colorScheme.onSurface.withValues(alpha: 0.72),
          ),
        ),
        const SizedBox(height: 3),
        RichText(
          text: TextSpan(
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w800,
              color: theme.colorScheme.onSurface,
            ),
            children: [
              TextSpan(text: g != null ? '$v / $g' : '$v'),
              TextSpan(
                text: ' g',
                style: TextStyle(
                  fontWeight: FontWeight.w500,
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.72),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: LinearProgressIndicator(
            value: ratio,
            minHeight: 6,
            backgroundColor:
                theme.colorScheme.outline.withValues(alpha: 0.22),
            valueColor: AlwaysStoppedAnimation<Color>(color),
          ),
        ),
      ],
    );
  }
}

/// Gently curved arc progress bar modeled directly on Fitia's kcal display,
/// with vertical pill markers at -10% (min) and +10% (max) and labels below.
class _FitiaArcBar extends StatelessWidget {
  const _FitiaArcBar({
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
    final theme = Theme.of(context);
    final maxScale = goal * 1.55;
    final fillRatio = (consumed / maxScale).clamp(0.0, 1.0);
    final minT = (minGoal / maxScale).clamp(0.15, 0.80);
    final maxT = (maxGoal / maxScale).clamp(0.25, 0.88);
    final trackColor = theme.colorScheme.outline.withValues(alpha: 0.25);
    final labelStyle = theme.textTheme.labelSmall?.copyWith(
      color: theme.colorScheme.onSurface.withValues(alpha: 0.65),
      fontWeight: FontWeight.w600,
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        final w = constraints.maxWidth;
        const h = 38.0;
        return Column(
          children: [
            SizedBox(
              width: w,
              height: h,
              child: CustomPaint(
                painter: _FitiaArcPainter(
                  fillRatio: fillRatio,
                  minT: minT,
                  maxT: maxT,
                  trackColor: trackColor,
                  barColor: barColor,
                ),
              ),
            ),
            SizedBox(
              width: w,
              height: 18,
              child: Stack(
                children: [
                  Positioned(
                    left: (w * minT - 22).clamp(0.0, w - 44),
                    width: 44,
                    child: Text(
                      _formatThousands(minGoal),
                      textAlign: TextAlign.center,
                      style: labelStyle,
                    ),
                  ),
                  Positioned(
                    left: (w * maxT - 22).clamp(0.0, w - 44),
                    width: 44,
                    child: Text(
                      _formatThousands(maxGoal),
                      textAlign: TextAlign.center,
                      style: labelStyle,
                    ),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

class _FitiaArcPainter extends CustomPainter {
  _FitiaArcPainter({
    required this.fillRatio,
    required this.minT,
    required this.maxT,
    required this.trackColor,
    required this.barColor,
  });

  final double fillRatio;
  final double minT;
  final double maxT;
  final Color trackColor;
  final Color barColor;

  Offset _quadPoint(Offset p0, Offset p1, Offset p2, double t) {
    final u = 1 - t;
    return Offset(
      u * u * p0.dx + 2 * u * t * p1.dx + t * t * p2.dx,
      u * u * p0.dy + 2 * u * t * p1.dy + t * t * p2.dy,
    );
  }

  @override
  void paint(Canvas canvas, Size size) {
    final p0 = Offset(6, size.height - 6);
    final p1 = Offset(size.width / 2, -6);
    final p2 = Offset(size.width - 6, size.height - 6);

    final trackPath = Path()
      ..moveTo(p0.dx, p0.dy)
      ..quadraticBezierTo(p1.dx, p1.dy, p2.dx, p2.dy);

    final trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6.5
      ..strokeCap = StrokeCap.round;

    canvas.drawPath(trackPath, trackPaint);

    if (fillRatio > 0) {
      final metrics = trackPath.computeMetrics().first;
      final fillPath = metrics.extractPath(0, metrics.length * fillRatio);
      final fillPaint = Paint()
        ..color = barColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 6.5
        ..strokeCap = StrokeCap.round;
      canvas.drawPath(fillPath, fillPaint);
    }

    final markerPaint = Paint()
      ..color = const Color(0xFFFFE5A0)
      ..style = PaintingStyle.fill;

    for (final t in [minT, maxT]) {
      final pt = _quadPoint(p0, p1, p2, t);
      final rrect = RRect.fromRectAndRadius(
        Rect.fromCenter(center: pt, width: 4.5, height: 18),
        const Radius.circular(3),
      );
      canvas.drawRRect(rrect, markerPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _FitiaArcPainter old) =>
      old.fillRatio != fillRatio ||
      old.minT != minT ||
      old.maxT != maxT ||
      old.barColor != barColor ||
      old.trackColor != trackColor;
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
                  'Actividad',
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
                      'Pasos',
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
