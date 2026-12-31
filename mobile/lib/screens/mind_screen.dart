import 'package:material_ui/material_ui.dart';
import '../models/mind_goal.dart';
import '../state/trivo_controller.dart';
import '../theme/trivo_theme.dart';
import '../widgets/chrome_card.dart';

/// Mente (Mind - Blue/Cyan) screen focused on 3 to 5 daily concrete victories
/// ("dopamina limpia"), simple streak tracking, and 7-day weekly fulfillment.
class MindScreen extends StatelessWidget {
  const MindScreen({super.key, required this.controller});

  final TrivoController controller;

  static const _templates = [
    ('Ordenar la habitación', 'Entorno'),
    ('Ver 1 video de un curso', 'Aprendizaje'),
    ('Avanzar 30 min en una habilidad', 'Enfoque'),
    ('Leer 15 min sin celular', 'Lectura'),
    ('Planificar las 3 prioridades de mañana', 'Claridad'),
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final goals = controller.activeMindGoals;
    final completedToday = controller.todayMindCompletedCount;
    final weekly = controller.mindLast7Days;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
      children: [
        Row(
          children: [
            const PillarBadge(
              label: 'Mente · Victorias del día',
              color: TrivoColors.mindPrimary,
              icon: Icons.bolt_rounded,
            ),
            const Spacer(),
            FilledButton.icon(
              onPressed: () => _openGoalDialog(context),
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const Text('Nueva'),
              style: FilledButton.styleFrom(
                backgroundColor: TrivoColors.mindPrimary,
                foregroundColor: Colors.white,
                visualDensity: VisualDensity.compact,
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),

        // Daily progress & streak summary
        ChromeCard(
          accentColor: TrivoColors.mindPrimary,
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '$completedToday de ${goals.length} completadas',
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      goals.length <= 5
                          ? 'Dopamina limpia: pocas victorias concretas, cero listas eternas.'
                          : 'Sugerencia: mantené entre 3 y 5 victorias activas para evitar saturación.',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurface
                            .withValues(alpha: 0.65),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  gradient: TrivoColors.mindGradient,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  children: [
                    const Icon(
                      Icons.local_fire_department_rounded,
                      color: Colors.white,
                      size: 22,
                    ),
                    Text(
                      '${controller.mindCurrentStreak}d',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                        fontSize: 16,
                      ),
                    ),
                    const Text(
                      'racha',
                      style: TextStyle(
                        color: Colors.white70,
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // Daily victories checklist
        if (goals.isEmpty)
          ChromeCard(
            child: Column(
              children: [
                const Icon(
                  Icons.check_circle_outline_rounded,
                  size: 36,
                  color: TrivoColors.mindPrimary,
                ),
                const SizedBox(height: 8),
                Text(
                  'Sin victorias definidas aún',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Elegí 3 a 5 metas concretas que te den una sensación real de avance hoy.',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.65),
                  ),
                ),
              ],
            ),
          )
        else
          ...goals.map((goal) {
            final done = controller.isGoalCompletedToday(goal.id);
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: ChromeCard(
                accentColor: done ? TrivoColors.mindPrimary : null,
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                onTap: () => controller.toggleMindGoalToday(goal.id),
                child: Row(
                  children: [
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 220),
                      width: 28,
                      height: 28,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: done ? TrivoColors.mindGradient : null,
                        border: done
                            ? null
                            : Border.all(
                                color: theme.colorScheme.outline,
                                width: 1.8,
                              ),
                      ),
                      child: done
                          ? const Icon(
                              Icons.check_rounded,
                              size: 18,
                              color: Colors.white,
                            )
                          : null,
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            goal.title,
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                              decoration:
                                  done ? TextDecoration.lineThrough : null,
                              color: done
                                  ? theme.colorScheme.onSurface
                                      .withValues(alpha: 0.5)
                                  : null,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            goal.category,
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: TrivoColors.mindPrimary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                    PopupMenuButton<String>(
                      icon: Icon(
                        Icons.more_horiz_rounded,
                        color:
                            theme.colorScheme.onSurface.withValues(alpha: 0.6),
                      ),
                      onSelected: (value) {
                        if (value == 'edit') {
                          _openGoalDialog(context, existing: goal);
                        } else if (value == 'delete') {
                          controller.deleteMindGoal(goal.id);
                        }
                      },
                      itemBuilder: (ctx) => const [
                        PopupMenuItem(value: 'edit', child: Text('Editar')),
                        PopupMenuItem(
                          value: 'delete',
                          child: Text('Eliminar'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          }),
        const SizedBox(height: 8),

        // Weekly 7-day fulfillment summary
        ChromeCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Resumen semanal (7 días)',
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 14),
              SizedBox(
                height: 112,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: weekly.map((day) {
                    const labels = ['L', 'M', 'X', 'J', 'V', 'S', 'D'];
                    final isToday = day.dateKey == controller.todayKey;
                    return Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            Text(
                              '${day.completedCount}/${day.totalCount}',
                              style: theme.textTheme.labelSmall?.copyWith(
                                fontSize: 10,
                                color: theme.colorScheme.onSurface
                                    .withValues(alpha: 0.6),
                              ),
                            ),
                            const SizedBox(height: 4),
                            Expanded(
                              child: Align(
                                alignment: Alignment.bottomCenter,
                                child: FractionallySizedBox(
                                  heightFactor:
                                      day.ratio > 0 ? day.ratio.clamp(0.12, 1.0) : 0.08,
                                  child: Container(
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(8),
                                      gradient: day.ratio > 0
                                          ? TrivoColors.mindGradient
                                          : null,
                                      color: day.ratio > 0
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
                              labels[day.date.weekday - 1],
                              style: theme.textTheme.labelSmall?.copyWith(
                                fontWeight: isToday
                                    ? FontWeight.w800
                                    : FontWeight.w500,
                                color: isToday
                                    ? TrivoColors.mindPrimary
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
        const SizedBox(height: 16),

        // Quick-add clean dopamine templates
        Text(
          'Ideas rápidas de victorias',
          style: theme.textTheme.labelLarge?.copyWith(
            fontWeight: FontWeight.w700,
            color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: _templates.map((tpl) {
            final alreadyExists = goals.any(
              (g) => g.title.toLowerCase() == tpl.$1.toLowerCase(),
            );
            return ActionChip(
              avatar: Icon(
                alreadyExists ? Icons.check_rounded : Icons.add_rounded,
                size: 16,
                color: TrivoColors.mindPrimary,
              ),
              label: Text(tpl.$1),
              onPressed: alreadyExists
                  ? null
                  : () => controller.addMindGoal(
                        title: tpl.$1,
                        category: tpl.$2,
                      ),
            );
          }).toList(),
        ),
      ],
    );
  }

  Future<void> _openGoalDialog(
    BuildContext context, {
    MindDailyGoal? existing,
  }) async {
    final titleCtrl = TextEditingController(text: existing?.title ?? '');
    final catCtrl = TextEditingController(text: existing?.category ?? 'Enfoque');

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
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                existing == null
                    ? 'Nueva victoria diaria'
                    : 'Editar victoria diaria',
                style: Theme.of(ctx).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
              ),
              if (existing == null && controller.activeMindGoals.length >= 5) ...[
                const SizedBox(height: 6),
                Text(
                  'Ya tenés ${controller.activeMindGoals.length} victorias activas. Trivo recomienda mantener entre 3 y 5 para no saturarte.',
                  style: Theme.of(ctx).textTheme.bodySmall?.copyWith(
                        color: TrivoColors.mindPrimary,
                      ),
                ),
              ],
              const SizedBox(height: 14),
              TextField(
                controller: titleCtrl,
                autofocus: true,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  labelText: 'Victoria concreta',
                  hintText: 'Ej.: Ver 1 video de un curso',
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: catCtrl,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  labelText: 'Categoría',
                  hintText: 'Enfoque, Aprendizaje, Entorno...',
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () async {
                    if (titleCtrl.text.trim().isEmpty) return;
                    if (existing == null) {
                      await controller.addMindGoal(
                        title: titleCtrl.text,
                        category: catCtrl.text,
                      );
                    } else {
                      await controller.updateMindGoal(
                        id: existing.id,
                        title: titleCtrl.text,
                        category: catCtrl.text,
                      );
                    }
                    if (ctx.mounted) Navigator.of(ctx).pop();
                  },
                  style: FilledButton.styleFrom(
                    backgroundColor: TrivoColors.mindPrimary,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  child: Text(
                    existing == null ? 'Agregar victoria' : 'Guardar cambios',
                    style: const TextStyle(fontWeight: FontWeight.w700),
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
