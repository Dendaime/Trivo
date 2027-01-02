import 'package:material_ui/material_ui.dart';
import '../models/mind_goal.dart';
import '../state/trivo_controller.dart';
import '../theme/trivo_theme.dart';
import '../widgets/category_selector_bar.dart';
import '../widgets/chrome_card.dart';
import '../widgets/day_navigator_bar.dart';

/// Mente (Mind - Blue/Cyan) screen focused on daily concrete victories
/// (minimum 3 recommended), streak tracking, and 7-day weekly fulfillment.
class MindScreen extends StatelessWidget {
  const MindScreen({super.key, required this.controller});

  final TrivoController controller;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final selectedKey = controller.selectedDateKey;
    final goals = controller.activeMindGoals;
    final completedCount = controller.selectedMindCompletedCount;
    final weekly = controller.mindLast7Days;
    final missing = controller.mindMissingMinimum;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
      children: [
        DayNavigatorBar(
          controller: controller,
          accentColor: TrivoColors.mindPrimary,
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            PillarBadge(
              label: controller.isSelectedDateToday
                  ? 'Mente · Victorias del día'
                  : 'Mente · Plan del día',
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

        // Minimum 3 goals banner
        if (missing > 0) ...[
          ChromeCard(
            accentColor: TrivoColors.mindPrimary,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(
              children: [
                const Icon(
                  Icons.info_outline_rounded,
                  color: TrivoColors.mindPrimary,
                  size: 20,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    missing == TrivoController.minDailyGoals
                        ? 'Agregá al menos 3 ítems en Mente para empezar.'
                        : 'Te ${missing == 1 ? 'falta 1 ítem' : 'faltan $missing ítems'} para completar el mínimo de 3 en Mente.',
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: () => _openGoalDialog(context),
                  style: TextButton.styleFrom(
                    foregroundColor: TrivoColors.mindPrimary,
                    visualDensity: VisualDensity.compact,
                  ),
                  child: const Text('Agregar'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
        ],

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
                      '$completedCount de ${goals.length} completadas',
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      goals.length <= 5
                          ? 'Mínimo 3 metas concretas para mantener foco diario.'
                          : 'Sugerencia: mantené entre 3 y 5 metas activas para evitar saturación.',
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

        // Daily checklist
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
                  'Sin metas cargadas todavía',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Tocá "Nueva" para definir tus primeras 3 metas diarias de Mente.',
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
            final done = controller.isGoalCompletedOn(goal.id, selectedKey);
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: ChromeCard(
                accentColor: done ? TrivoColors.mindPrimary : null,
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                onTap: () => controller.toggleMindGoalOn(goal.id, selectedKey),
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
                                  heightFactor: day.ratio > 0
                                      ? day.ratio.clamp(0.12, 1.0)
                                      : 0.08,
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
      ],
    );
  }

  Future<void> _openGoalDialog(
    BuildContext context, {
    MindDailyGoal? existing,
  }) async {
    final titleCtrl = TextEditingController(text: existing?.title ?? '');
    final initialCat = existing?.category ??
        (controller.settings.mindCategories.isNotEmpty
            ? controller.settings.mindCategories.first
            : 'General');
    var selectedCategory = initialCat;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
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
                        ? 'Nueva meta en Mente'
                        : 'Editar meta en Mente',
                    style: Theme.of(ctx).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: titleCtrl,
                    autofocus: true,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: const InputDecoration(
                      labelText: 'Meta diaria',
                    ),
                  ),
                  const SizedBox(height: 14),
                  CategorySelectorBar(
                    categories: controller.settings.mindCategories,
                    selectedCategory: selectedCategory,
                    accentColor: TrivoColors.mindPrimary,
                    onSelected: (cat) =>
                        setModalState(() => selectedCategory = cat),
                    onCreateCategory: (newCat) async {
                      await controller.addMindCategory(newCat);
                      if (ctx.mounted) {
                        setModalState(() => selectedCategory = newCat);
                      }
                    },
                  ),
                  const SizedBox(height: 18),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: () async {
                        if (titleCtrl.text.trim().isEmpty) return;
                        if (existing == null) {
                          await controller.addMindGoal(
                            title: titleCtrl.text,
                            category: selectedCategory,
                            dateKey: controller.selectedDateKey,
                          );
                        } else {
                          await controller.updateMindGoal(
                            id: existing.id,
                            title: titleCtrl.text,
                            category: selectedCategory,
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
                        existing == null ? 'Agregar meta' : 'Guardar cambios',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}
