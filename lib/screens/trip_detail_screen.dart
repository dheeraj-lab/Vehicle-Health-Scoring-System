import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../core/constants/app_colors.dart';
import '../models/trip_record.dart';

class TripDetailScreen extends StatelessWidget {
  final TripRecord trip;
  final VoidCallback onBackPressed;

  const TripDetailScreen({
    Key? key,
    required this.trip,
    required this.onBackPressed,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final scoreColor = AppColors.getScoreColor(trip.finalVHSScore);
    final dateStr = DateFormat('EEEE, MMMM dd, yyyy • hh:mm a').format(trip.startTime);

    return Scaffold(
      appBar: AppBar(
        title: const Text('TRIP DETAILS'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: onBackPressed,
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Hero Summary Card
              Card(
                color: AppColors.cardBgLight,
                child: Padding(
                  padding: const EdgeInsets.all(20.0),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                dateStr,
                                style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '${trip.distanceKm} km trip',
                                style: const TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                            ],
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                            decoration: BoxDecoration(
                              color: scoreColor.withOpacity(0.2),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: scoreColor, width: 1.5),
                            ),
                            child: Column(
                              children: [
                                Text(
                                  '${trip.finalVHSScore.round()}',
                                  style: TextStyle(
                                    fontSize: 24,
                                    fontWeight: FontWeight.bold,
                                    color: scoreColor,
                                  ),
                                ),
                                const Text(
                                  'VHS SCORE',
                                  style: TextStyle(fontSize: 9, color: AppColors.textSecondary),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      const Divider(color: AppColors.dividerColor),
                      const SizedBox(height: 8),
                      // OBD mode indicator row
                      _buildOBDModeBadge(trip.obdMode),
                      const SizedBox(height: 12),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        children: [
                          _buildDetailMetric('Duration', trip.formattedDuration, Icons.timer_outlined),
                          _buildDetailMetric('Weight', '${trip.weight.toStringAsFixed(2)}x', Icons.balance),
                          _buildDetailMetric('Max RPM', '${trip.maxRpm.round()} RPM', Icons.speed),
                          _buildDetailMetric('Max G-Force', '${trip.maxGForce} G', Icons.compress),
                        ],
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 24),

              if (trip.isRejected || trip.isLowConfidence)
                Container(
                  margin: const EdgeInsets.only(bottom: 16),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: trip.isRejected ? AppColors.dangerCrimson.withOpacity(0.12) : AppColors.warningAmber.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: trip.isRejected ? AppColors.dangerCrimson : AppColors.warningAmber),
                  ),
                  child: Row(
                    children: [
                      Icon(trip.isRejected ? Icons.error : Icons.warning, 
                        color: trip.isRejected ? AppColors.dangerCrimson : AppColors.warningAmber, size: 20),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          trip.isRejected 
                            ? 'TRIP REJECTED: Cross-sensor validation failed (GPS vs OBD speed mismatch).'
                            : 'FLAGGED / LOW CONFIDENCE: This trip\'s data is unusual or too short.',
                          style: TextStyle(
                              color: trip.isRejected ? AppColors.dangerCrimson : AppColors.warningAmber,
                              fontSize: 12,
                              fontWeight: FontWeight.bold),
                        ),
                      ),
                    ],
                  ),
                ),

              // Factor Breakdown Cards
              const Text(
                'FACTOR ANALYSIS BREAKDOWN',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textMuted,
                  letterSpacing: 1.0,
                ),
              ),
              const SizedBox(height: 8),

              Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  SizedBox(
                    width: (MediaQuery.of(context).size.width - 44) / 2,
                    child: _buildFactorScoreTile(
                      'Driving Behaviour',
                      trip.avgDrivingScore,
                      trip.primaryDrivingClass,
                      Icons.directions_car,
                    ),
                  ),
                  SizedBox(
                    width: (MediaQuery.of(context).size.width - 44) / 2,
                    child: _buildFactorScoreTile(
                      'Vehicle Condition',
                      trip.avgVehicleScore,
                      trip.primaryVehicleClass,
                      Icons.build,
                    ),
                  ),
                  // If we wanted to store avgComponentScore in TripRecord we could display it here.
                  // For now, we rely on the global SettingsProvider for component score.
                  // It's acceptable to omit component score from historical trip details if it's dynamic.
                ],
              ),

              const SizedBox(height: 24),

              // Score Timeline Chart Visualizer
              const Text(
                'SCORE OVER TIME',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textMuted,
                  letterSpacing: 1.0,
                ),
              ),
              const SizedBox(height: 8),

              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: SizedBox(
                    height: 160,
                    child: CustomPaint(
                      painter: _TimelineChartPainter(timeline: trip.scoreTimeline),
                      child: Container(),
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 24),

              // Detected Diagnostic Trouble Codes Log
              if (trip.detectedFaults.isNotEmpty) ...[
                const Text(
                  'DETECTED VEHICLE FAULTS',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: AppColors.dangerCrimson,
                    letterSpacing: 1.0,
                  ),
                ),
                const SizedBox(height: 8),
                Card(
                  color: AppColors.dangerCrimson.withOpacity(0.12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                    side: const BorderSide(color: AppColors.dangerCrimson),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(14.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: trip.detectedFaults
                          .map(
                            (fault) => Padding(
                              padding: const EdgeInsets.symmetric(vertical: 4.0),
                              child: Row(
                                children: [
                                  const Icon(Icons.error_outline, color: AppColors.dangerCrimson, size: 18),
                                  const SizedBox(width: 8),
                                  Text(
                                    fault,
                                    style: const TextStyle(
                                      color: AppColors.textPrimary,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 13,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          )
                          .toList(),
                    ),
                  ),
                ),
              ],

              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDetailMetric(String label, String value, IconData icon) {
    return Column(
      children: [
        Icon(icon, size: 20, color: AppColors.secondaryTeal),
        const SizedBox(height: 4),
        Text(value, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: AppColors.textPrimary)),
        Text(label, style: const TextStyle(fontSize: 10, color: AppColors.textMuted)),
      ],
    );
  }

  Widget _buildOBDModeBadge(String mode) {
    Color color;
    String label;
    IconData icon;
    switch (mode) {
      case 'liveObd':
        color = const Color(0xFF22C55E);
        label = '● LIVE OBD — Real vehicle data';
        icon = Icons.bluetooth_connected;
        break;
      case 'obdUnavailable':
        color = AppColors.textMuted;
        label = 'OBD Unavailable — Partial score (driving only)';
        icon = Icons.bluetooth_disabled;
        break;
      default:
        color = AppColors.warningAmber;
        label = 'Simulated OBD Mode — Demo data';
        icon = Icons.science_outlined;
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: color),
          const SizedBox(width: 6),
          Text(label,
              style: TextStyle(fontSize: 11, color: color, fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }

  Widget _buildFactorScoreTile(String label, double score, String classification, IconData icon) {
    final statusColor = AppColors.getClassificationColor(classification);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: 18, color: AppColors.secondaryTeal),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    label,
                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              '${score.round()}',
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: statusColor),
            ),
            const SizedBox(height: 4),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: statusColor.withOpacity(0.18),
                borderRadius: BorderRadius.circular(4),
              ),
              child: Text(
                classification.toUpperCase(),
                style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: statusColor),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TimelineChartPainter extends CustomPainter {
  final List<ScoreTimelinePoint> timeline;

  _TimelineChartPainter({required this.timeline});

  @override
  void paint(Canvas canvas, Size size) {
    if (timeline.isEmpty) return;

    final linePaint = Paint()
      ..color = AppColors.accentMint
      ..strokeWidth = 3
      ..style = PaintingStyle.stroke;

    final dotPaint = Paint()..color = AppColors.textPrimary;

    final gridPaint = Paint()
      ..color = AppColors.dividerColor.withOpacity(0.5)
      ..strokeWidth = 1;

    // Draw horizontal score grid lines (50, 75, 100)
    canvas.drawLine(Offset(0, size.height * 0.0), Offset(size.width, size.height * 0.0), gridPaint);
    canvas.drawLine(Offset(0, size.height * 0.5), Offset(size.width, size.height * 0.5), gridPaint);
    canvas.drawLine(Offset(0, size.height * 1.0), Offset(size.width, size.height * 1.0), gridPaint);

    final path = Path();
    final points = <Offset>[];

    final maxTime = timeline.last.elapsedSeconds == 0 ? 1 : timeline.last.elapsedSeconds;

    for (int i = 0; i < timeline.length; i++) {
      final p = timeline[i];
      final x = (p.elapsedSeconds / maxTime) * size.width;
      // Y axis: 100 at top (0), 0 at bottom (size.height)
      final y = size.height - ((p.score / 100.0) * size.height);
      final pt = Offset(x, y.clamp(0.0, size.height));
      points.add(pt);

      if (i == 0) {
        path.moveTo(pt.dx, pt.dy);
      } else {
        path.lineTo(pt.dx, pt.dy);
      }
    }

    canvas.drawPath(path, linePaint);

    for (final pt in points) {
      canvas.drawCircle(pt, 4, dotPaint);
      canvas.drawCircle(pt, 2, Paint()..color = AppColors.primaryNavyDark);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}
