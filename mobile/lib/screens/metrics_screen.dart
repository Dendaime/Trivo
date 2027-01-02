import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import '../models/body_metric.dart';
import '../services/health_service.dart';
import '../state/trivo_controller.dart';
import '../theme/trivo_theme.dart';
import '../widgets/chrome_card.dart';

/// Métricas screen for medium/long-term personal tracking beyond daily habits:
/// latest weigh-in, evolution chart, target weight, and next checkup date.
class MetricsScreen extends StatelessWidget {
  const MetricsScreen({super.key, required this.controller});

  final TrivoController controller;

  static const Color _accent = Color(0xFF8B5CF6); // Violet accent distinct from Cuerpo/Mente/Espíritu

  String _formatShortDate(String dateKey) {
    final parts = dateKey.split('-');
    if (parts.length != 3) return dateKey;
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
    final m = int.tryParse(parts[1]) ?? 1;
    final d = int.tryParse(parts[2]) ?? 1;
    return '$d ${months[(m - 1).clamp(0, 11)]}';
  }

  String _formatFullDate(String dateKey) {
    final parts = dateKey.split('-');
    if (parts.length != 3) return dateKey;
    return '${_formatShortDate(dateKey)} ${parts[0]}';
  }

  String _formatKg(double value) {
    return value.toStringAsFixed(value % 1 == 0 ? 0 : 1).replaceAll('.', ',');
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final history = controller.weightHistory; // chronological asc
    final latest = history.isNotEmpty ? history.last : null;
    final previous = history.length >= 2 ? history[history.length - 2] : null;
    final targetWeight = controller.settings.targetWeightKg;
    final checkupKey = controller.settings.weightCheckupDateKey;

    double? deltaLatest;
    if (latest?.weightKg != null && previous?.weightKg != null) {
      deltaLatest = latest!.weightKg! - previous!.weightKg!;
    }

    int? daysToCheckup;
    if (checkupKey != null) {
      final checkupDt = DateTime.tryParse(checkupKey);
      if (checkupDt != null) {
        final todayNorm = DateTime(
          controller.today.year,
          controller.today.month,
          controller.today.day,
        );
        daysToCheckup = DateTime(checkupDt.year, checkupDt.month, checkupDt.day)
            .difference(todayNorm)
            .inDays;
      }
    }

    double? remainingKg;
    double? weeklyPace;
    if (latest?.weightKg != null && targetWeight != null) {
      remainingKg = latest!.weightKg! - targetWeight;
      if (daysToCheckup != null && daysToCheckup > 0) {
        weeklyPace = (remainingKg / (daysToCheckup / 7.0));
      }
    }

    return RefreshIndicator(
      color: _accent,
      onRefresh: () => controller.syncAppleHealth(),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          Row(
            children: [
              const PillarBadge(
                label: 'Métricas · Evolución',
                color: _accent,
                icon: Icons.insights_rounded,
              ),
              const Spacer(),
              FilledButton.icon(
                onPressed: () => _openWeighInSheet(context),
                icon: const Icon(Icons.add_rounded, size: 18),
                label: const Text('Pesaje'),
                style: FilledButton.styleFrom(
                  backgroundColor: _accent,
                  foregroundColor: Colors.white,
                  visualDensity: VisualDensity.compact,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // 1. Latest Weigh-in Hero Card
          ChromeCard(
            accentColor: _accent,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Último pesaje',
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.65),
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                if (latest == null || latest.weightKg == null) ...[
                  Text(
                    'Sin registros aún',
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Tocá "+ Pesaje" para cargar tu peso actual o sincronizá tu balanza con Apple Salud.',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurface.withValues(alpha: 0.65),
                    ),
                  ),
                ] else ...[
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      Text(
                        '${_formatKg(latest.weightKg!)} kg',
                        style: theme.textTheme.displaySmall?.copyWith(
                          fontWeight: FontWeight.w900,
                          letterSpacing: -0.8,
                        ),
                      ),
                      if (deltaLatest != null) ...[
                        const SizedBox(width: 10),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: (deltaLatest <= 0
                                    ? TrivoColors.spiritPrimary
                                    : const Color(0xFFF59E0B))
                                .withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            '${deltaLatest > 0 ? "+" : ""}${_formatKg(deltaLatest)} kg',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              color: deltaLatest <= 0
                                  ? TrivoColors.spiritPrimary
                                  : const Color(0xFFD97706),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 12,
                    runSpacing: 4,
                    children: [
                      Text(
                        'Fecha: ${_formatFullDate(latest.dateKey)}',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurface
                              .withValues(alpha: 0.65),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      if (latest.bodyFatPct != null)
                        Text(
                          'Grasa: ${_formatKg(latest.bodyFatPct!)}%',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurface
                                .withValues(alpha: 0.65),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      if (latest.bmi != null)
                        Text(
                          'IMC: ${_formatKg(latest.bmi!)}',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurface
                                .withValues(alpha: 0.65),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 14),

          // 2. Target Weight & Checkup Date Card
          ChromeCard(
            onTap: () => _openGoalSheet(context),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      'Objetivo y fecha de control',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const Spacer(),
                    const Icon(Icons.edit_outlined, size: 18),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: _MetricInfoBlock(
                        label: 'Peso objetivo',
                        value: targetWeight != null
                            ? '${_formatKg(targetWeight)} kg'
                            : 'Sin definir',
                        subtitle: remainingKg == null
                            ? 'Tocá para configurar'
                            : remainingKg.abs() < 0.05
                                ? '¡Objetivo alcanzado!'
                                : remainingKg > 0
                                    ? 'Faltan ${_formatKg(remainingKg)} kg'
                                    : '${_formatKg(remainingKg.abs())} kg por debajo',
                        accent: _accent,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _MetricInfoBlock(
                        label: 'Fecha de control',
                        value: checkupKey != null
                            ? _formatFullDate(checkupKey)
                            : 'Sin definir',
                        subtitle: daysToCheckup == null
                            ? 'Tocá para elegir fecha'
                            : daysToCheckup == 0
                                ? '¡Es hoy!'
                                : daysToCheckup > 0
                                    ? 'En $daysToCheckup ${daysToCheckup == 1 ? "día" : "días"}'
                                    : 'Hace ${daysToCheckup.abs()} ${daysToCheckup.abs() == 1 ? "día" : "días"}',
                        accent: TrivoColors.mindPrimary,
                      ),
                    ),
                  ],
                ),
                if (weeklyPace != null && remainingKg != null && remainingKg.abs() >= 0.1) ...[
                  const SizedBox(height: 12),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: _accent.withValues(alpha: 0.10),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      'Ritmo estimado hacia tu control: ${weeklyPace > 0 ? "-" : "+"}${_formatKg(weeklyPace.abs())} kg / semana',
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: _accent,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 14),

          // 3. Evolution Line Chart
          ChromeCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      'Evolución de peso',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const Spacer(),
                    if (history.length >= 2) ...[
                      Builder(
                        builder: (_) {
                          final totalDelta =
                              history.last.weightKg! - history.first.weightKg!;
                          return Text(
                            'Total: ${totalDelta > 0 ? "+" : ""}${_formatKg(totalDelta)} kg',
                            style: theme.textTheme.labelSmall?.copyWith(
                              fontWeight: FontWeight.w800,
                              color: totalDelta <= 0
                                  ? TrivoColors.spiritPrimary
                                  : const Color(0xFFD97706),
                            ),
                          );
                        },
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 14),
                if (history.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 28),
                    child: Center(
                      child: Text(
                        'Cargá tu primer pesaje para ver el gráfico de evolución.',
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurface
                              .withValues(alpha: 0.6),
                        ),
                      ),
                    ),
                  )
                else
                  Column(
                    children: [
                      SizedBox(
                        height: 190,
                        width: double.infinity,
                        child: CustomPaint(
                          painter: _WeightEvolutionPainter(
                            points: history,
                            targetWeight: targetWeight,
                            accent: _accent,
                            textColor: theme.colorScheme.onSurface,
                            gridColor: theme.colorScheme.outline
                                .withValues(alpha: 0.22),
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            _formatShortDate(history.first.dateKey),
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: theme.colorScheme.onSurface
                                  .withValues(alpha: 0.55),
                            ),
                          ),
                          if (targetWeight != null)
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  width: 14,
                                  height: 2,
                                  color: TrivoColors.spiritPrimary,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  'Meta ${_formatKg(targetWeight)} kg',
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: TrivoColors.spiritPrimary,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          Text(
                            _formatShortDate(history.last.dateKey),
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: theme.colorScheme.onSurface
                                  .withValues(alpha: 0.55),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // 4. Recent Weigh-ins History List
          if (history.isNotEmpty)
            ChromeCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Últimos pesajes',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 8),
                  ...history.reversed.take(15).toList().asMap().entries.map(
                    (entry) {
                      final idx = entry.key;
                      final item = entry.value;
                      final rev = history.reversed.toList();
                      final prevItem =
                          (idx + 1 < rev.length) ? rev[idx + 1] : null;
                      final diff = (prevItem?.weightKg != null)
                          ? item.weightKg! - prevItem!.weightKg!
                          : null;

                      return InkWell(
                        borderRadius: BorderRadius.circular(10),
                        onTap: () => _openWeighInSheet(
                          context,
                          existing: item,
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            vertical: 9,
                            horizontal: 4,
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      _formatFullDate(item.dateKey),
                                      style: theme.textTheme.bodyMedium
                                          ?.copyWith(
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    Text(
                                      item.source == 'apple_health'
                                          ? 'Apple Salud'
                                          : 'Registro manual',
                                      style:
                                          theme.textTheme.labelSmall?.copyWith(
                                        color: theme.colorScheme.onSurface
                                            .withValues(alpha: 0.55),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              if (diff != null) ...[
                                Text(
                                  '${diff > 0 ? "+" : ""}${_formatKg(diff)} kg',
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    fontWeight: FontWeight.w700,
                                    color: diff <= 0
                                        ? TrivoColors.spiritPrimary
                                        : const Color(0xFFD97706),
                                  ),
                                ),
                                const SizedBox(width: 10),
                              ],
                              Text(
                                '${_formatKg(item.weightKg!)} kg',
                                style: theme.textTheme.titleSmall?.copyWith(
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Future<void> _openWeighInSheet(
    BuildContext context, {
    BodyDailyMetric? existing,
  }) async {
    var selectedDate = existing != null
        ? (DateTime.tryParse(existing.dateKey) ?? controller.today)
        : controller.today;
    final weightCtrl = TextEditingController(
      text: existing?.weightKg != null
          ? existing!.weightKg!.toStringAsFixed(1)
          : '',
    );

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            final dateKey = HealthKitService.formatDateKey(selectedDate);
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
                    existing == null ? 'Registrar pesaje' : 'Editar pesaje',
                    style: Theme.of(ctx).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: weightCtrl,
                    autofocus: true,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(
                      labelText: 'Peso (kg)',
                      hintText: 'Ej. 82.4',
                    ),
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: () async {
                      final picked = await showDatePicker(
                        context: ctx,
                        initialDate: selectedDate,
                        firstDate: DateTime(controller.today.year - 3),
                        lastDate: DateTime(controller.today.year + 1),
                      );
                      if (picked != null) {
                        setModalState(() => selectedDate = picked);
                      }
                    },
                    icon: const Icon(Icons.calendar_today_rounded, size: 16),
                    label: Text('Fecha: ${_formatFullDate(dateKey)}'),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      if (existing != null) ...[
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () async {
                              await controller.saveWeightOn(
                                existing.dateKey,
                                weightKg: null,
                              );
                              if (ctx.mounted) Navigator.of(ctx).pop();
                            },
                            child: const Text('Eliminar'),
                          ),
                        ),
                        const SizedBox(width: 10),
                      ],
                      Expanded(
                        child: FilledButton(
                          onPressed: () async {
                            final parsed = double.tryParse(
                              weightCtrl.text.trim().replaceAll(',', '.'),
                            );
                            if (parsed == null || parsed <= 0) return;
                            await controller.saveWeightOn(
                              dateKey,
                              weightKg: parsed,
                            );
                            if (ctx.mounted) Navigator.of(ctx).pop();
                          },
                          style: FilledButton.styleFrom(
                            backgroundColor: _accent,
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
            );
          },
        );
      },
    );
  }

  Future<void> _openGoalSheet(BuildContext context) async {
    final s = controller.settings;
    final targetCtrl = TextEditingController(
      text: s.targetWeightKg != null
          ? s.targetWeightKg!.toStringAsFixed(1)
          : '',
    );
    String? checkupKey = s.weightCheckupDateKey;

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
                    'Objetivo y control',
                    style: Theme.of(ctx).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: targetCtrl,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(
                      labelText: 'Peso objetivo (kg)',
                      hintText: 'Ej. 78.0',
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () async {
                            final initial = checkupKey != null
                                ? (DateTime.tryParse(checkupKey!) ??
                                    controller.today)
                                : controller.today
                                    .add(const Duration(days: 30));
                            final picked = await showDatePicker(
                              context: ctx,
                              initialDate: initial,
                              firstDate: controller.today
                                  .subtract(const Duration(days: 365)),
                              lastDate: controller.today
                                  .add(const Duration(days: 730)),
                            );
                            if (picked != null) {
                              setModalState(() {
                                checkupKey =
                                    HealthKitService.formatDateKey(picked);
                              });
                            }
                          },
                          icon:
                              const Icon(Icons.event_available_rounded, size: 17),
                          label: Text(
                            checkupKey != null
                                ? 'Control: ${_formatFullDate(checkupKey!)}'
                                : 'Elegir fecha de control',
                          ),
                        ),
                      ),
                      if (checkupKey != null)
                        IconButton(
                          tooltip: 'Quitar fecha',
                          onPressed: () =>
                              setModalState(() => checkupKey = null),
                          icon: const Icon(Icons.close_rounded, size: 18),
                        ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: () async {
                        final raw =
                            targetCtrl.text.trim().replaceAll(',', '.');
                        final parsed = raw.isEmpty ? null : double.tryParse(raw);
                        await controller.saveWeightGoal(
                          targetWeightKg: parsed,
                          clearTargetWeight: parsed == null,
                          checkupDateKey: checkupKey,
                          clearCheckupDate: checkupKey == null,
                        );
                        if (ctx.mounted) Navigator.of(ctx).pop();
                      },
                      style: FilledButton.styleFrom(
                        backgroundColor: _accent,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                      child: const Text(
                        'Guardar objetivo',
                        style: TextStyle(fontWeight: FontWeight.w700),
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

class _MetricInfoBlock extends StatelessWidget {
  const _MetricInfoBlock({
    required this.label,
    required this.value,
    required this.subtitle,
    required this.accent,
  });

  final String label;
  final String value;
  final String subtitle;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: accent.withValues(alpha: 0.22)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: theme.textTheme.labelSmall?.copyWith(
              color: theme.colorScheme.onSurface.withValues(alpha: 0.65),
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            subtitle,
            style: theme.textTheme.labelSmall?.copyWith(
              color: accent,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _WeightEvolutionPainter extends CustomPainter {
  _WeightEvolutionPainter({
    required this.points,
    required this.targetWeight,
    required this.accent,
    required this.textColor,
    required this.gridColor,
  });

  final List<BodyDailyMetric> points;
  final double? targetWeight;
  final Color accent;
  final Color textColor;
  final Color gridColor;

  @override
  void paint(Canvas canvas, Size size) {
    if (points.isEmpty) return;
    const leftPad = 38.0;
    const rightPad = 12.0;
    const topPad = 18.0;
    const bottomPad = 10.0;
    final chartW = size.width - leftPad - rightPad;
    final chartH = size.height - topPad - bottomPad;

    final values = points.map((p) => p.weightKg!).toList();
    if (targetWeight != null) values.add(targetWeight!);
    final rawMin = values.reduce(math.min);
    final rawMax = values.reduce(math.max);
    final spread = math.max(1.5, rawMax - rawMin);
    final minVal = rawMin - spread * 0.18;
    final maxVal = rawMax + spread * 0.18;

    double yFor(double v) {
      final norm = ((v - minVal) / (maxVal - minVal)).clamp(0.0, 1.0);
      return topPad + chartH * (1.0 - norm);
    }

    double xFor(int idx) {
      if (points.length == 1) return leftPad + chartW / 2;
      return leftPad + chartW * (idx / (points.length - 1));
    }

    // Horizontal grid lines + labels (3 lines)
    final gridPaint = Paint()
      ..color = gridColor
      ..strokeWidth = 1.0;

    for (var i = 0; i <= 2; i++) {
      final val = minVal + (maxVal - minVal) * (i / 2);
      final y = yFor(val);
      canvas.drawLine(Offset(leftPad, y), Offset(size.width - rightPad, y), gridPaint);
      final tp = TextPainter(
        text: TextSpan(
          text: val.toStringAsFixed(1),
          style: TextStyle(
            fontSize: 10,
            color: textColor.withValues(alpha: 0.55),
            fontWeight: FontWeight.w600,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(0, y - tp.height / 2));
    }

    // Target weight dashed horizontal line
    if (targetWeight != null) {
      final ty = yFor(targetWeight!);
      final targetPaint = Paint()
        ..color = TrivoColors.spiritPrimary
        ..strokeWidth = 1.6;
      const dashW = 6.0;
      const gapW = 4.0;
      var x = leftPad;
      while (x < size.width - rightPad) {
        canvas.drawLine(
          Offset(x, ty),
          Offset(math.min(x + dashW, size.width - rightPad), ty),
          targetPaint,
        );
        x += dashW + gapW;
      }
    }

    final coords = List.generate(
      points.length,
      (i) => Offset(xFor(i), yFor(points[i].weightKg!)),
    );

    if (coords.length >= 2) {
      final linePath = Path()..moveTo(coords.first.dx, coords.first.dy);
      for (var i = 1; i < coords.length; i++) {
        linePath.lineTo(coords[i].dx, coords[i].dy);
      }

      // Gradient fill area
      final areaPath = Path.from(linePath)
        ..lineTo(coords.last.dx, topPad + chartH)
        ..lineTo(coords.first.dx, topPad + chartH)
        ..close();
      final areaPaint = Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            accent.withValues(alpha: 0.28),
            accent.withValues(alpha: 0.02),
          ],
        ).createShader(Rect.fromLTWH(leftPad, topPad, chartW, chartH));
      canvas.drawPath(areaPath, areaPaint);

      // Line stroke
      final linePaint = Paint()
        ..color = accent
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.6
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round;
      canvas.drawPath(linePath, linePaint);
    }

    // Data point dots + label on first, last (and all if <= 6 points)
    final dotFill = Paint()..color = accent;
    final dotCore = Paint()..color = Colors.white;
    for (var i = 0; i < coords.length; i++) {
      final pt = coords[i];
      canvas.drawCircle(pt, 4.8, dotFill);
      canvas.drawCircle(pt, 2.2, dotCore);

      final showLabel =
          coords.length <= 6 || i == 0 || i == coords.length - 1;
      if (showLabel) {
        final label = points[i].weightKg!.toStringAsFixed(1);
        final tp = TextPainter(
          text: TextSpan(
            text: label,
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w800,
              color: textColor,
            ),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        tp.paint(
          canvas,
          Offset(
            (pt.dx - tp.width / 2).clamp(leftPad, size.width - tp.width),
            pt.dy - tp.height - 6,
          ),
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _WeightEvolutionPainter old) =>
      old.points != points ||
      old.targetWeight != targetWeight ||
      old.accent != accent ||
      old.textColor != textColor;
}
