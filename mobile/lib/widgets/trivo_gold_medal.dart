import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';

/// Metallic 6-point star medal matching the center hub of the Trivo logo.
/// - Silver chrome when locked (< 3/3 parameters completed)
/// - Brushed metallic GOLD when unlocked (3/3 Cuerpo parameters completed)
class TrivoGoldMedal extends StatelessWidget {
  const TrivoGoldMedal({
    super.key,
    required this.unlocked,
    this.size = 76,
    this.progress,
  });

  final bool unlocked;
  final double size;

  /// Optional 0.0..1.0 fill for silver state before unlocking gold.
  final double? progress;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 400),
      width: size,
      height: size,
      decoration: unlocked
          ? BoxDecoration(
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFFF5C542).withValues(alpha: 0.42),
                  blurRadius: 18,
                  spreadRadius: 2,
                ),
              ],
            )
          : null,
      child: CustomPaint(
        size: Size.square(size),
        painter: _MedalStarPainter(
          unlocked: unlocked,
          progress: progress ?? (unlocked ? 1.0 : 0.0),
          isDark: isDark,
        ),
      ),
    );
  }
}

class _MedalStarPainter extends CustomPainter {
  _MedalStarPainter({
    required this.unlocked,
    required this.progress,
    required this.isDark,
  });

  final bool unlocked;
  final double progress;
  final bool isDark;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final outerR = size.width * 0.44;
    final innerR = outerR * 0.62;
    final path = Path();
    const points = 6;

    for (var i = 0; i < points * 2; i++) {
      final r = i.isEven ? outerR : innerR;
      final angle = -math.pi / 2 + (math.pi / points) * i;
      final pt = Offset(
        center.dx + r * math.cos(angle),
        center.dy + r * math.sin(angle),
      );
      if (i == 0) {
        path.moveTo(pt.dx, pt.dy);
      } else {
        path.lineTo(pt.dx, pt.dy);
      }
    }
    path.close();

    final bounds = Rect.fromCircle(center: center, radius: outerR);

    canvas.drawShadow(
      path,
      unlocked
          ? const Color(0xFFB8860B).withValues(alpha: 0.5)
          : Colors.black.withValues(alpha: 0.35),
      unlocked ? 6 : 4,
      false,
    );

    if (unlocked) {
      final goldFill = Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFFFFF6C2),
            Color(0xFFF6C445),
            Color(0xFFB8820E),
            Color(0xFFFFDF73),
          ],
        ).createShader(bounds);
      canvas.drawPath(path, goldFill);

      final goldBorder = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0
        ..color = const Color(0xFF9A6B06);
      canvas.drawPath(path, goldBorder);
      return;
    }

    // Recessed silver star base
    final emptyPaint = Paint()
      ..color = isDark ? const Color(0xFF1A2232) : const Color(0xFFE2E8F0);
    canvas.drawPath(path, emptyPaint);

    // Partial silver chrome fill
    final clamped = progress.clamp(0.0, 1.0);
    if (clamped > 0.01) {
      final fillHeight = bounds.height * clamped;
      final fillRect = Rect.fromLTWH(
        bounds.left,
        bounds.bottom - fillHeight,
        bounds.width,
        fillHeight,
      );
      canvas.save();
      canvas.clipPath(path);
      final silverFill = Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFFFFFFFF),
            Color(0xFFDDE3EC),
            Color(0xFF9EA8B8),
            Color(0xFFF1F5F9),
          ],
        ).createShader(bounds);
      canvas.drawRect(fillRect, silverFill);
      canvas.restore();
    }

    final silverBorder = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.7
      ..color = isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B);
    canvas.drawPath(path, silverBorder);
  }

  @override
  bool shouldRepaint(covariant _MedalStarPainter oldDelegate) {
    return oldDelegate.unlocked != unlocked ||
        oldDelegate.progress != progress ||
        oldDelegate.isDark != isDark;
  }
}
