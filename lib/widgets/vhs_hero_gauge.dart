import 'dart:math';
import 'package:flutter/material.dart';
import '../core/constants/app_colors.dart';

/// Minimalist instrument-cluster circular gauge for VHS Score (0 - 100)
class VHSHeroGauge extends StatelessWidget {
  final double score;
  final double size;
  final String label;

  const VHSHeroGauge({
    super.key,
    required this.score,
    this.size = 240,
    this.label = 'VEHICLE HEALTH SCORE',
  });

  @override
  Widget build(BuildContext context) {
    final clampedScore = score.clamp(0.0, 100.0);
    final scoreColor = AppColors.getScoreColor(clampedScore);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          width: size,
          height: size,
          child: CustomPaint(
            painter: _GaugePainter(
              score: clampedScore,
              scoreColor: scoreColor,
            ),
            child: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    clampedScore.round().toString(),
                    style: TextStyle(
                      fontSize: size * 0.30,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                      letterSpacing: -2.0,
                      height: 1.0,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'OF 100',
                    style: TextStyle(
                      fontSize: size * 0.052,
                      fontWeight: FontWeight.w500,
                      color: AppColors.textMuted,
                      letterSpacing: 1.8,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: scoreColor.withOpacity(0.10),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: scoreColor.withOpacity(0.32),
                        width: 1,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 6,
                          height: 6,
                          decoration: BoxDecoration(
                            color: scoreColor,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          _getScoreRatingText(clampedScore),
                          style: TextStyle(
                            fontSize: size * 0.045,
                            fontWeight: FontWeight.w600,
                            color: scoreColor,
                            letterSpacing: 1.1,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: const TextStyle(
            color: AppColors.textMuted,
            fontSize: 11,
            fontWeight: FontWeight.w600,
            letterSpacing: 1.8,
          ),
        ),
      ],
    );
  }

  String _getScoreRatingText(double score) {
    if (score >= 90) return 'EXCELLENT';
    if (score >= 80) return 'GOOD';
    if (score >= 65) return 'FAIR';
    if (score >= 50) return 'ATTENTION';
    return 'CRITICAL';
  }
}

class _GaugePainter extends CustomPainter {
  final double score;
  final Color scoreColor;

  _GaugePainter({required this.score, required this.scoreColor});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = min(size.width, size.height) / 2 - 14;

    const startAngle = 135 * (pi / 180);
    const sweepAngle = 270 * (pi / 180);
    const strokeWidth = 8.0;

    final arcRect = Rect.fromCircle(center: center, radius: radius);

    // 1. Subtle inner hairline guide ring
    final innerGuidePaint = Paint()
      ..color = AppColors.dividerColor.withOpacity(0.55)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;

    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius - 14),
      startAngle,
      sweepAngle,
      false,
      innerGuidePaint,
    );

    // 2. Recessed track background arc
    final trackPaint = Paint()
      ..color = AppColors.gaugeTrack
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = strokeWidth;

    canvas.drawArc(arcRect, startAngle, sweepAngle, false, trackPaint);

    // 3. Active score arc with subtle electric glow
    final currentSweep = sweepAngle * (score / 100.0);

    if (currentSweep > 0) {
      final glowPaint = Paint()
        ..color = scoreColor.withOpacity(0.32)
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = strokeWidth + 5
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8);

      canvas.drawArc(arcRect, startAngle, currentSweep, false, glowPaint);

      final activePaint = Paint()
        ..color = scoreColor
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = strokeWidth;

      canvas.drawArc(arcRect, startAngle, currentSweep, false, activePaint);

      // 4. Crisp tip indicator dot at the leading edge
      final tipAngle = startAngle + currentSweep;
      final tipCenter = Offset(
        center.dx + radius * cos(tipAngle),
        center.dy + radius * sin(tipAngle),
      );

      canvas.drawCircle(
        tipCenter,
        5.5,
        Paint()..color = AppColors.textPrimary,
      );
      canvas.drawCircle(
        tipCenter,
        2.5,
        Paint()..color = scoreColor,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _GaugePainter oldDelegate) {
    return oldDelegate.score != score || oldDelegate.scoreColor != scoreColor;
  }
}
