import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import '../theme/trivo_theme.dart';

/// Full 3-pillar Trivo medal directly mirroring the app logo (`trivo_mark.png`):
/// - Vertical arm (0°): Cuerpo (Magenta)
/// - Diagonal arm (-60°): Mente (Cyan/Blue)
/// - Diagonal arm (+60°): Espíritu (Emerald Green)
/// - Silver medal (`unlocked: false`): outer rims, inner trims, and center star
///   in brushed metallic chrome SILVER.
/// - Gold medal (`unlocked: true`): EVERY metallic element (all 3 pillar rims,
///   all inner lobe trims, and the center 6-point star) replaced with rich GOLD.
class TrivoGoldMedal extends StatelessWidget {
  const TrivoGoldMedal({
    super.key,
    required this.unlocked,
    this.size = 78,
    this.progress,
    this.shimmerProgress,
  });

  final bool unlocked;
  final double size;

  /// Optional 0.0..1.0 fill for partial progress before earning full medal.
  final double? progress;

  /// Optional 0.0..1.0 diagonal metallic sheen sweep (used in celebration modal).
  final double? shimmerProgress;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final glowColor =
        unlocked ? const Color(0xFFF5C542) : const Color(0xFF94A3B8);
    final effectiveProgress = (progress ?? (unlocked ? 1.0 : 0.0)).clamp(0.0, 1.0);

    return AnimatedContainer(
      duration: const Duration(milliseconds: 400),
      width: size,
      height: size,
      decoration: (unlocked || effectiveProgress >= 0.99)
          ? BoxDecoration(
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: glowColor.withValues(alpha: unlocked ? 0.38 : 0.22),
                  blurRadius: size * 0.24,
                  spreadRadius: size * 0.02,
                ),
              ],
            )
          : null,
      child: CustomPaint(
        size: Size.square(size),
        painter: _FullTrivoMedalPainter(
          unlocked: unlocked,
          progress: effectiveProgress,
          isDark: isDark,
          shimmerProgress: shimmerProgress,
        ),
      ),
    );
  }
}

class _FullTrivoMedalPainter extends CustomPainter {
  _FullTrivoMedalPainter({
    required this.unlocked,
    required this.progress,
    required this.isDark,
    this.shimmerProgress,
  });

  final bool unlocked;
  final double progress;
  final bool isDark;
  final double? shimmerProgress;

  LinearGradient _metalGradient(Rect bounds) {
    if (unlocked) {
      return const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          Color(0xFFFFF7C2),
          Color(0xFFF6C445),
          Color(0xFFB8820E),
          Color(0xFFFFE07A),
          Color(0xFFC89114),
        ],
        stops: [0.0, 0.28, 0.55, 0.78, 1.0],
      );
    }
    return const LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [
        Color(0xFFFFFFFF),
        Color(0xFFDCE3EC),
        Color(0xFF8C97A8),
        Color(0xFFF1F5F9),
        Color(0xFF94A3B8),
      ],
      stops: [0.0, 0.28, 0.55, 0.78, 1.0],
    );
  }

  Color _metalBorderColor() {
    if (unlocked) return const Color(0xFF8A5E04);
    return isDark ? const Color(0xFF64748B) : const Color(0xFF5B6778);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final bounds = Offset.zero & size;
    final metalGrad = _metalGradient(bounds);
    final borderColor = _metalBorderColor();
    final outerR = size.width * 0.455;
    final armWidth = size.width * 0.205;
    final lobeInnerDist = size.width * 0.14;

    // 1. Subtle drop shadow for the whole 3-pillar silhouette
    final silhouettePath = Path();
    for (final angle in [0.0, -math.pi / 3, math.pi / 3]) {
      final armRect = RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset.zero, width: armWidth, height: outerR * 2),
        Radius.circular(armWidth / 2),
      );
      final armPath = Path()..addRRect(armRect);
      final m = Matrix4.identity()
        ..translateByDouble(center.dx, center.dy, 0, 1)
        ..rotateZ(angle);
      silhouettePath.addPath(armPath.transform(m.storage), Offset.zero);
    }
    canvas.drawShadow(
      silhouettePath,
      unlocked
          ? const Color(0xFFB8860B).withValues(alpha: 0.48)
          : Colors.black.withValues(alpha: 0.30),
      size.width * 0.055,
      false,
    );

    // 2. Outer metallic arms (ALL silver for Silver medal, ALL gold for Gold medal)
    final metalPaint = Paint()..shader = metalGrad.createShader(bounds);
    final borderPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = (size.width * 0.012).clamp(0.8, 1.8)
      ..color = borderColor;

    canvas.drawPath(silhouettePath, metalPaint);
    canvas.drawPath(silhouettePath, borderPaint);

    // 3. Draw the 6 glossy colored gem capsules (3 pillars: Cuerpo, Mente, Espíritu)
    //    ordered symmetrically to echo `trivo_mark.png`.
    final pillars = [
      (
        angle: 0.0,
        colors: const [
          TrivoColors.bodyBright,
          TrivoColors.bodyPrimary,
          TrivoColors.bodyDeep,
        ],
      ),
      (
        angle: -math.pi / 3,
        colors: const [
          TrivoColors.mindBright,
          TrivoColors.mindPrimary,
          TrivoColors.mindDeep,
        ],
      ),
      (
        angle: math.pi / 3,
        colors: const [
          TrivoColors.spiritBright,
          TrivoColors.spiritPrimary,
          TrivoColors.spiritDeep,
        ],
      ),
    ];

    final lobeWidth = armWidth * 0.72;
    final lobeOuter = outerR * 0.90;
    for (var pIdx = 0; pIdx < pillars.length; pIdx++) {
      final pillar = pillars[pIdx];
      // Show pillar fill progressively when progress < 1 (e.g. 0/3, 1/3, 2/3, 3/3)
      final pillarFilled = progress >= ((pIdx + 1) / 3.0) - 0.01 ||
          progress >= 0.99 ||
          unlocked;
      for (final dir in [-1.0, 1.0]) {
        _drawLobe(
          canvas,
          center: center,
          angleRad: pillar.angle,
          direction: dir,
          innerDist: lobeInnerDist,
          outerDist: lobeOuter,
          width: lobeWidth,
          colors: pillar.colors,
          filled: pillarFilled,
          metalBorder: metalGrad,
          rimStroke: (size.width * 0.011).clamp(0.7, 1.5),
          rimBounds: bounds,
        );
      }
    }

    // 4. Center 6-point metallic star hub
    _drawCenterStar(
      canvas,
      center: center,
      outerR: size.width * 0.21,
      bounds: bounds,
      metalGrad: metalGrad,
      borderColor: borderColor,
      strokeWidth: (size.width * 0.014).clamp(0.9, 2.1),
    );

    // 5. Optional diagonal metallic sheen sweep during celebration animation
    final shimmer = shimmerProgress;
    if (shimmer != null && shimmer > 0.0 && shimmer < 1.0) {
      canvas.save();
      canvas.clipPath(silhouettePath);
      final bandWidth = size.width * 0.32;
      final offsetX = -bandWidth + (size.width + bandWidth * 2) * shimmer;
      final sheenRect = Rect.fromLTWH(offsetX, 0, bandWidth, size.height);
      final sheenPaint = Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Colors.white.withValues(alpha: 0.0),
            Colors.white.withValues(alpha: unlocked ? 0.55 : 0.45),
            Colors.white.withValues(alpha: 0.0),
          ],
        ).createShader(sheenRect);
      canvas.drawRect(sheenRect, sheenPaint);
      canvas.restore();
    }
  }

  void _drawLobe(
    Canvas canvas, {
    required Offset center,
    required double angleRad,
    required double direction,
    required double innerDist,
    required double outerDist,
    required double width,
    required List<Color> colors,
    required bool filled,
    required LinearGradient metalBorder,
    required double rimStroke,
    required Rect rimBounds,
  }) {
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(angleRad);
    if (direction < 0) {
      canvas.scale(1, -1);
    }

    final halfW = width / 2;
    final tipY = innerDist * 0.90;
    final shoulderY = innerDist + halfW * 0.55;
    final capCenterY = outerDist - halfW;

    // Rounded outer cap + chevron inner tip pointing toward the center star.
    final path = Path()
      ..moveTo(0, tipY)
      ..lineTo(halfW, shoulderY)
      ..lineTo(halfW, capCenterY)
      ..arcTo(
        Rect.fromCircle(center: Offset(0, capCenterY), radius: halfW),
        0,
        math.pi,
        false,
      )
      ..lineTo(-halfW, shoulderY)
      ..close();

    final lobeRect = Rect.fromLTRB(-halfW, tipY, halfW, outerDist);

    if (filled) {
      final fillPaint = Paint()
        ..shader = LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: [colors[0], colors[1], colors[2]],
        ).createShader(lobeRect);
      canvas.drawPath(path, fillPaint);

      // Glossy reflection along left half of each lobe (matching logo)
      canvas.save();
      canvas.clipPath(path);
      final glossPaint = Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.white.withValues(alpha: 0.34),
            Colors.white.withValues(alpha: 0.06),
          ],
        ).createShader(lobeRect);
      canvas.drawRect(
        Rect.fromLTWH(-halfW, tipY, halfW * 0.92, lobeRect.height),
        glossPaint,
      );
      canvas.restore();
    } else {
      final emptyPaint = Paint()
        ..color = isDark
            ? const Color(0xFF1E293B).withValues(alpha: 0.85)
            : const Color(0xFFE2E8F0);
      canvas.drawPath(path, emptyPaint);

      final tintPaint = Paint()
        ..color = colors[1].withValues(alpha: isDark ? 0.22 : 0.16);
      canvas.drawPath(path, tintPaint);
    }

    // Inner thin metallic trim line (silver for Silver, gold for Gold)
    final trimPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = rimStroke
      ..shader = metalBorder.createShader(
        Rect.fromCenter(center: Offset.zero, width: rimBounds.width, height: rimBounds.height),
      );
    canvas.drawPath(path, trimPaint);

    canvas.restore();
  }

  void _drawCenterStar(
    Canvas canvas, {
    required Offset center,
    required double outerR,
    required Rect bounds,
    required LinearGradient metalGrad,
    required Color borderColor,
    required double strokeWidth,
  }) {
    final innerR = outerR * 0.58;
    final starPath = Path();
    const points = 6;
    for (var i = 0; i < points * 2; i++) {
      final r = i.isEven ? outerR : innerR;
      final angle = -math.pi / 2 + (math.pi / points) * i;
      final pt = Offset(
        center.dx + r * math.cos(angle),
        center.dy + r * math.sin(angle),
      );
      if (i == 0) {
        starPath.moveTo(pt.dx, pt.dy);
      } else {
        starPath.lineTo(pt.dx, pt.dy);
      }
    }
    starPath.close();

    final starBounds = Rect.fromCircle(center: center, radius: outerR);

    // Metallic fill (silver or gold)
    final starFill = Paint()..shader = metalGrad.createShader(starBounds);
    canvas.drawPath(starPath, starFill);

    // Glossy facet highlight on upper-left half of center star
    canvas.save();
    canvas.clipPath(starPath);
    final bevelPath = Path()
      ..moveTo(starBounds.left, starBounds.top)
      ..lineTo(starBounds.right, starBounds.top)
      ..quadraticBezierTo(
        center.dx,
        center.dy * 1.02,
        starBounds.left,
        starBounds.bottom,
      )
      ..close();
    final bevelPaint = Paint()
      ..color = Colors.white.withValues(alpha: unlocked ? 0.28 : 0.35);
    canvas.drawPath(bevelPath, bevelPaint);
    canvas.restore();

    final starBorder = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..color = borderColor;
    canvas.drawPath(starPath, starBorder);
  }

  @override
  bool shouldRepaint(covariant _FullTrivoMedalPainter oldDelegate) {
    return oldDelegate.unlocked != unlocked ||
        oldDelegate.progress != progress ||
        oldDelegate.isDark != isDark ||
        oldDelegate.shimmerProgress != shimmerProgress;
  }
}
