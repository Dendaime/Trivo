import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import '../theme/trivo_theme.dart';

/// Animated 3-pillar metallic asterisk gauge directly echoing the Trivo logo:
/// - Vertical pillar: Cuerpo (Magenta)
/// - Upper-left / lower-right diagonal: Mente (Cyan/Blue)
/// - Upper-right / lower-left diagonal: Espíritu (Emerald Green)
/// - Center chrome 6-point star that fills progressively from bottom to top
///   as goals across the 3 dimensions are completed (no percentage label).
class TrivoAsteriskGauge extends StatelessWidget {
  const TrivoAsteriskGauge({
    super.key,
    required this.bodyScore,
    required this.mindScore,
    required this.spiritScore,
    this.goldMedalUnlocked = false,
    this.size = 186,
  });

  final double bodyScore;
  final double mindScore;
  final double spiritScore;
  final bool goldMedalUnlocked;
  final double size;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.0, end: 1.0),
      duration: const Duration(milliseconds: 650),
      curve: Curves.easeOutCubic,
      builder: (context, anim, _) {
        final bodyP = (bodyScore * anim).clamp(0.0, 1.0);
        final mindP = (mindScore * anim).clamp(0.0, 1.0);
        final spiritP = (spiritScore * anim).clamp(0.0, 1.0);
        final overallP = ((bodyP + mindP + spiritP) / 3.0).clamp(0.0, 1.0);

        return SizedBox(
          width: size,
          height: size,
          child: CustomPaint(
            size: Size.square(size),
            painter: _TrivoAsteriskPainter(
              bodyProgress: bodyP,
              mindProgress: mindP,
              spiritProgress: spiritP,
              overallProgress: overallP,
              goldMedalUnlocked: goldMedalUnlocked,
              isDark: isDark,
            ),
          ),
        );
      },
    );
  }
}

class _TrivoAsteriskPainter extends CustomPainter {
  _TrivoAsteriskPainter({
    required this.bodyProgress,
    required this.mindProgress,
    required this.spiritProgress,
    required this.overallProgress,
    required this.goldMedalUnlocked,
    required this.isDark,
  });

  final double bodyProgress;
  final double mindProgress;
  final double spiritProgress;
  final double overallProgress;
  final bool goldMedalUnlocked;
  final bool isDark;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width * 0.46;
    final pillarWidth = size.width * 0.19;

    // 3 overlapping rounded pillars at 0°, -60° (Mente), +60° (Espíritu)
    _drawPillar(
      canvas,
      center: center,
      angleRad: 0,
      length: radius,
      width: pillarWidth,
      progress: bodyProgress,
      colors: const [TrivoColors.bodyBright, TrivoColors.bodyPrimary, TrivoColors.bodyDeep],
    );
    _drawPillar(
      canvas,
      center: center,
      angleRad: -math.pi / 3,
      length: radius,
      width: pillarWidth,
      progress: mindProgress,
      colors: const [TrivoColors.mindBright, TrivoColors.mindPrimary, TrivoColors.mindDeep],
    );
    _drawPillar(
      canvas,
      center: center,
      angleRad: math.pi / 3,
      length: radius,
      width: pillarWidth,
      progress: spiritProgress,
      colors: const [TrivoColors.spiritBright, TrivoColors.spiritPrimary, TrivoColors.spiritDeep],
    );

    // Metallic 6-point center star hub filling progressively with overall progress
    _drawChromeStarHub(canvas, center, size.width * 0.215, overallProgress);
  }

  void _drawPillar(
    Canvas canvas, {
    required Offset center,
    required double angleRad,
    required double length,
    required double width,
    required double progress,
    required List<Color> colors,
  }) {
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(angleRad);

    final outerRect = Rect.fromCenter(
      center: Offset.zero,
      width: width,
      height: length * 2,
    );
    final outerRRect = RRect.fromRectAndRadius(outerRect, Radius.circular(width / 2));

    // Metallic rim (silver chrome, or full GOLD when goldMedalUnlocked is true)
    final rimPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: goldMedalUnlocked
            ? const [
                Color(0xFFFFF6C2),
                Color(0xFFF6C445),
                Color(0xFFB8820E),
                Color(0xFFFFDF73),
              ]
            : (isDark
                ? const [Color(0xFFE2E8F0), Color(0xFF7B8798), Color(0xFFCBD5E1)]
                : const [Color(0xFFFFFFFF), Color(0xFF94A3B8), Color(0xFFE2E8F0)]),
      ).createShader(outerRect);
    canvas.drawRRect(outerRRect, rimPaint);

    // Inner track background
    final inset = width * 0.13;
    final innerRect = outerRect.deflate(inset);
    final innerRRect = RRect.fromRectAndRadius(
      innerRect,
      Radius.circular((width - inset * 2) / 2),
    );

    final trackPaint = Paint()
      ..color = isDark
          ? const Color(0xFF161C28)
          : const Color(0xFFE8EEF5);
    canvas.drawRRect(innerRRect, trackPaint);

    // Subtle tinted base so each pillar's identity is always legible even at 0%
    final ghostPaint = Paint()..color = colors[1].withValues(alpha: isDark ? 0.18 : 0.14);
    canvas.drawRRect(innerRRect, ghostPaint);

    // Active progress fill growing symmetrically from center outward
    if (progress > 0.01) {
      final minFillHalf = (innerRect.height * 0.22);
      final fillHalf = minFillHalf + (innerRect.height / 2 - minFillHalf) * progress;
      final fillRect = Rect.fromCenter(
        center: Offset.zero,
        width: innerRect.width,
        height: fillHalf * 2,
      );

      canvas.save();
      canvas.clipRRect(innerRRect);
      final fillPaint = Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: colors,
        ).createShader(innerRect);
      canvas.drawRRect(
        RRect.fromRectAndRadius(fillRect, Radius.circular(innerRect.width / 2)),
        fillPaint,
      );

      // Subtle glossy highlight along one edge
      final glossPaint = Paint()
        ..color = Colors.white.withValues(alpha: 0.18);
      canvas.drawRect(
        Rect.fromLTWH(
          innerRect.left + 1.5,
          fillRect.top,
          innerRect.width * 0.34,
          fillRect.height,
        ),
        glossPaint,
      );
      canvas.restore();
    }

    // Crisp outer border
    final outlinePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = goldMedalUnlocked ? 1.3 : 1.1
      ..color = goldMedalUnlocked
          ? const Color(0xFF9A6B06).withValues(alpha: 0.78)
          : (isDark
              ? const Color(0xFF475569)
              : const Color(0xFF64748B).withValues(alpha: 0.55));
    canvas.drawRRect(outerRRect, outlinePaint);

    canvas.restore();
  }

  void _drawChromeStarHub(
    Canvas canvas,
    Offset center,
    double outerR,
    double progress,
  ) {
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

    // Subtle elevation shadow
    canvas.drawShadow(path, Colors.black.withValues(alpha: 0.35), 4, false);

    // Unfilled recessed star track
    final emptyPaint = Paint()
      ..color = isDark ? const Color(0xFF1A2232) : const Color(0xFFE2E8F0);
    canvas.drawPath(path, emptyPaint);

    // Progressive brushed-chrome fill rising from bottom to top
    if (progress > 0.005) {
      final fillHeight = bounds.height * progress;
      final fillRect = Rect.fromLTWH(
        bounds.left,
        bounds.bottom - fillHeight,
        bounds.width,
        fillHeight,
      );

      canvas.save();
      canvas.clipPath(path);
      final fillPaint = Paint()
        ..shader = (goldMedalUnlocked
                ? const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      Color(0xFFFFF6C2),
                      Color(0xFFF6C445),
                      Color(0xFFB8820E),
                      Color(0xFFFFDF73),
                    ],
                  )
                : const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      Color(0xFFFFFFFF),
                      Color(0xFFDDE3EC),
                      Color(0xFF9EA8B8),
                      Color(0xFFF1F5F9),
                    ],
                  ))
            .createShader(bounds);
      canvas.drawRect(fillRect, fillPaint);

      // Subtle glossy highlight across upper-left facet of the filled portion
      final glossPaint = Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.white.withValues(alpha: 0.38),
            Colors.white.withValues(alpha: 0.0),
          ],
        ).createShader(bounds);
      canvas.drawRect(
        Rect.fromLTWH(
          bounds.left,
          fillRect.top,
          bounds.width * 0.55,
          fillHeight,
        ),
        glossPaint,
      );

      // Thin meniscus line when partially filled
      if (progress < 0.995) {
        final linePaint = Paint()
          ..color = Colors.white.withValues(alpha: 0.75)
          ..strokeWidth = 1.2;
        canvas.drawLine(
          Offset(bounds.left, fillRect.top),
          Offset(bounds.right, fillRect.top),
          linePaint,
        );
      }
      canvas.restore();
    }

    // Metallic border frame
    final borderPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = goldMedalUnlocked ? 2.0 : 1.6
      ..color = goldMedalUnlocked
          ? const Color(0xFF9A6B06)
          : (isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B));
    canvas.drawPath(path, borderPaint);
  }

  @override
  bool shouldRepaint(covariant _TrivoAsteriskPainter oldDelegate) {
    return oldDelegate.bodyProgress != bodyProgress ||
        oldDelegate.mindProgress != mindProgress ||
        oldDelegate.spiritProgress != spiritProgress ||
        oldDelegate.overallProgress != overallProgress ||
        oldDelegate.goldMedalUnlocked != goldMedalUnlocked ||
        oldDelegate.isDark != isDark;
  }
}
