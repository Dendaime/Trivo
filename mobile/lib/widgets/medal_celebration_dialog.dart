import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import 'trivo_gold_medal.dart';

/// Full animated celebration modal shown when the user earns the
/// Silver medal (2/3 Cuerpo = 100%) or Gold medal (3/3 Cuerpo).
class MedalCelebrationDialog extends StatefulWidget {
  const MedalCelebrationDialog({
    super.key,
    required this.isGold,
    required this.dateKey,
  });

  final bool isGold;
  final String dateKey;

  static Future<void> show(
    BuildContext context, {
    required bool isGold,
    required String dateKey,
  }) {
    return showDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierColor: Colors.black.withValues(alpha: 0.65),
      builder: (_) => MedalCelebrationDialog(
        isGold: isGold,
        dateKey: dateKey,
      ),
    );
  }

  @override
  State<MedalCelebrationDialog> createState() => _MedalCelebrationDialogState();
}

class _MedalCelebrationDialogState extends State<MedalCelebrationDialog>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _scale;
  late final Animation<double> _burst;
  late final Animation<double> _fade;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    )..forward();

    _scale = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.0, 0.65, curve: Curves.elasticOut),
    );
    _burst = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.05, 0.95, curve: Curves.easeOutCubic),
    );
    _fade = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.25, 0.75, curve: Curves.easeOut),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  String _formatDate(String key) {
    final parts = key.split('-');
    if (parts.length != 3) return key;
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
    return '$d ${months[(m - 1).clamp(0, 11)]} ${parts[0]}';
  }

  @override
  Widget build(BuildContext context) {
    final isGold = widget.isGold;
    final theme = Theme.of(context);
    final accent = isGold ? const Color(0xFFF5C542) : const Color(0xFFB8C4D4);
    final accentText =
        isGold ? const Color(0xFFD49B1A) : const Color(0xFF64748B);

    return Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      insetPadding: const EdgeInsets.symmetric(horizontal: 28),
      child: Container(
        padding: const EdgeInsets.fromLTRB(24, 28, 24, 22),
        decoration: BoxDecoration(
          color: theme.colorScheme.surface,
          borderRadius: BorderRadius.circular(28),
          border: Border.all(
            color: accent.withValues(alpha: 0.75),
            width: 1.8,
          ),
          boxShadow: [
            BoxShadow(
              color: accent.withValues(alpha: 0.35),
              blurRadius: 32,
              spreadRadius: 2,
            ),
          ],
        ),
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, _) {
            final shimmer =
                ((_controller.value - 0.32) / 0.58).clamp(0.0, 1.0);
            return Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(
                  width: 210,
                  height: 210,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      CustomPaint(
                        size: const Size.square(210),
                        painter: _MedalBurstPainter(
                          progress: _burst.value,
                          isGold: isGold,
                        ),
                      ),
                      Transform.scale(
                        scale: _scale.value.clamp(0.0, 1.3),
                        child: TrivoGoldMedal(
                          unlocked: isGold,
                          progress: 1.0,
                          size: 158,
                          shimmerProgress:
                              _controller.value >= 0.32 ? shimmer : null,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                Opacity(
                  opacity: _fade.value,
                  child: Column(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: accent.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          _formatDate(widget.dateKey),
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: accentText,
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        isGold
                            ? '¡Medalla dorada!'
                            : '¡Medalla plateada!',
                        textAlign: TextAlign.center,
                        style: theme.textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.w900,
                          letterSpacing: -0.4,
                          color: isGold ? const Color(0xFFD49B1A) : null,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        isGold
                            ? '100% en Mente, 100% en Espíritu y 3/3 en Cuerpo. ¡Día perfecto!'
                            : '100% en Mente, 100% en Espíritu y 2/3 en Cuerpo (100%). Con 3/3 en Cuerpo desbloqueás el oro.',
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.colorScheme.onSurface
                              .withValues(alpha: 0.72),
                        ),
                      ),
                      const SizedBox(height: 20),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton(
                          onPressed: () => Navigator.of(context).pop(),
                          style: FilledButton.styleFrom(
                            backgroundColor: isGold
                                ? const Color(0xFFD49B1A)
                                : const Color(0xFF475569),
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                          ),
                          child: const Text(
                            '¡Genial!',
                            style: TextStyle(fontWeight: FontWeight.w800),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _MedalBurstPainter extends CustomPainter {
  _MedalBurstPainter({
    required this.progress,
    required this.isGold,
  });

  final double progress;
  final bool isGold;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final maxR = size.width * 0.48;
    final opacity = (1.0 - progress * 0.7).clamp(0.0, 1.0);
    final primary = isGold ? const Color(0xFFF6C445) : const Color(0xFFCBD5E1);
    final secondary =
        isGold ? const Color(0xFFFFF3B0) : const Color(0xFF94A3B8);

    // Expanding glow ring
    final ringPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.0 * (1.0 - progress) + 0.5
      ..color = primary.withValues(alpha: opacity * 0.7);
    canvas.drawCircle(center, maxR * (0.35 + 0.65 * progress), ringPaint);

    // 12 radial shimmer sparkles
    const count = 12;
    for (var i = 0; i < count; i++) {
      final angle = (2 * math.pi / count) * i - math.pi / 2;
      final dist = maxR * (0.38 + (i.isEven ? 0.58 : 0.42) * progress);
      final pt = Offset(
        center.dx + dist * math.cos(angle),
        center.dy + dist * math.sin(angle),
      );
      final dotR = (i.isEven ? 4.5 : 3.0) * (1.0 - progress * 0.45);
      final paint = Paint()
        ..color = (i.isEven ? primary : secondary).withValues(alpha: opacity);
      canvas.drawCircle(pt, dotR, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _MedalBurstPainter oldDelegate) {
    return oldDelegate.progress != progress || oldDelegate.isGold != isGold;
  }
}
