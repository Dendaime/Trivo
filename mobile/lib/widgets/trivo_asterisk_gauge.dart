import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import '../theme/trivo_theme.dart';

/// Animated 3-pillar metallic asterisk gauge directly echoing the Trivo logo:
/// - Vertical pillar: Cuerpo (Magenta)
/// - Upper-left / lower-right diagonal: Mente (Cyan/Blue)
/// - Upper-right / lower-left diagonal: Espíritu (Emerald Green)
/// - Center chrome 6-point star with overall daily balance percentage.
class TrivoAsteriskGauge extends StatelessWidget {
  const TrivoAsteriskGauge({
    super.key,
    required this.bodyScore,
    required this.mindScore,
    required this.spiritScore,
    this.size = 186,
  });

  final double bodyScore;
  final double mindScore;
  final double spiritScore;
  final double size;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final overallPct = (((bodyScore + mindScore + spiritScore) / 3.0) * 100).round();

    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.0, end: 1.0),
      duration: const Duration(milliseconds: 650),
      curve: Curves.easeOutCubic,
      builder: (context, anim, _) {
        return SizedBox(
          width: size,
          height: size,
          child: Stack(
            alignment: Alignment.center,
            children: [
              CustomPaint(
                size: Size.square(size),
                painter: _TrivoAsteriskPainter(
                  bodyProgress: (bodyScore * anim).clamp(0.0, 1.0),
                  mindProgress: (mindScore * anim).clamp(0.0, 1.0),
                  spiritProgress: (spiritScore * anim).clamp(0.0, 1.0),
                  isDark: isDark,
                ),
              ),
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '$overallPct%',
                    style: TextStyle(
                      fontSize: size * 0.125,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.5,
                      color: isDark ? const Color(0xFF0F172A) : const Color(0xFF1E293B),
                    ),
                  ),
                ],
              ),
            ],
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
    required this.isDark,
  });

  final double bodyProgress;
  final double mindProgress;
  final double spiritProgress;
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

    // Metallic 6-point center star hub
    _drawChromeStarHub(canvas, center, size.width * 0.215);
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

    // Metallic chrome rim
    final rimPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: isDark
            ? const [Color(0xFFE2E8F0), Color(0xFF7B8798), Color(0xFFCBD5E1)]
            : const [Color(0xFFFFFFFF), Color(0xFF94A3B8), Color(0xFFE2E8F0)],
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
      ..strokeWidth = 1.1
      ..color = isDark
          ? const Color(0xFF475569)
          : const Color(0xFF64748B).withValues(alpha: 0.55);
    canvas.drawRRect(outerRRect, outlinePaint);

    canvas.restore();
  }

  void _drawChromeStarHub(Canvas canvas, Offset center, double outerR) {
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
    final fillPaint = Paint()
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

    canvas.drawShadow(path, Colors.black.withValues(alpha: 0.35), 4, false);
    canvas.drawPath(path, fillPaint);

    final borderPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..color = isDark ? const Color(0xFF334155) : const Color(0xFF64748B);
    canvas.drawPath(path, borderPaint);
  }

  @override
  bool shouldRepaint(covariant _TrivoAsteriskPainter oldDelegate) {
    return oldDelegate.bodyProgress != bodyProgress ||
        oldDelegate.mindProgress != mindProgress ||
        oldDelegate.spiritProgress != spiritProgress ||
        oldDelegate.isDark != isDark;
  }
}
