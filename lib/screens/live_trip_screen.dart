import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/constants/app_colors.dart';
import '../providers/history_provider.dart';
import '../providers/trip_provider.dart';
import '../models/trip_record.dart';
import '../services/sensors/placement_detector.dart';
import '../services/sensors/vibration_analyzer.dart';
import '../widgets/vhs_hero_gauge.dart';
import '../widgets/live_telemetry_tile.dart';
import '../widgets/obd_state_badge.dart';

class LiveTripScreen extends StatefulWidget {
  final Function(TripRecord) onTripCompleted;
  final VoidCallback onTripDiscarded;

  const LiveTripScreen({
    super.key,
    required this.onTripCompleted,
    required this.onTripDiscarded,
  });

  @override
  State<LiveTripScreen> createState() => _LiveTripScreenState();
}

class _LiveTripScreenState extends State<LiveTripScreen> {
  StreamSubscription<TripRecord>? _autoSavedSub;
  StreamSubscription<TripRecord>? _segmentSavedSub;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_autoSavedSub == null) {
      final tripProvider = Provider.of<TripProvider>(context, listen: false);
      _autoSavedSub = tripProvider.autoSavedTripStream.listen((savedTrip) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              tripProvider.lastAutoEventNotice ?? 'Trip auto-saved automatically',
            ),
            backgroundColor: AppColors.accentMint,
            duration: const Duration(seconds: 3),
          ),
        );
        widget.onTripCompleted(savedTrip);
      });
      _segmentSavedSub = tripProvider.segmentSavedStream.listen((savedSegment) {
        if (!mounted) return;
        Provider.of<HistoryProvider>(context, listen: false).loadTrips();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              tripProvider.lastAutoEventNotice ??
                  'Segment #${tripProvider.segmentNumber - 1} auto-saved! Continuing seamlessly...',
            ),
            backgroundColor: AppColors.secondaryTeal,
            duration: const Duration(seconds: 3),
          ),
        );
      });
    }
  }

  @override
  void dispose() {
    _autoSavedSub?.cancel();
    _segmentSavedSub?.cancel();
    super.dispose();
  }

  /// Stop Trip Warning dialog — warns if trip is too short
  Future<bool?> _showStopWarningDialog(BuildContext context, TripProvider tripProvider) {
    final isValid = tripProvider.hasMetMinimumDuration;
    final elapsed = tripProvider.elapsedSeconds;
    final minSec = tripProvider.minimumValidSeconds;

    if (isValid) {
      return showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          backgroundColor: AppColors.cardBgLight,
          title: const Text('End Trip?', style: TextStyle(color: AppColors.textPrimary)),
          content: const Text(
            'Are you sure you want to end this trip? Your Vehicle Health Score will be calculated and saved.',
            style: TextStyle(color: AppColors.textSecondary, height: 1.5),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('Cancel', style: TextStyle(color: AppColors.textSecondary)),
            ),
            ElevatedButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              style: ElevatedButton.styleFrom(backgroundColor: AppColors.dangerCrimson),
              child: const Text('End Trip'),
            ),
          ],
        ),
      );
    }

    return showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.cardBgLight,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Row(
          children: [
            Icon(Icons.warning_amber_rounded, color: AppColors.warningAmber, size: 24),
            SizedBox(width: 10),
            Text(
              'Trip Too Short',
              style: TextStyle(
                  color: AppColors.textPrimary, fontWeight: FontWeight.bold, fontSize: 16),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.warningAmber.withOpacity(0.1),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppColors.warningAmber.withOpacity(0.4)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.timer_off, color: AppColors.warningAmber, size: 18),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Active driving: ${elapsed}s, Distance: ${tripProvider.accumulatedDistanceKm.toStringAsFixed(2)} km.\n'
                      'Valid trips require at least ${minSec}s AND movement.\n\n'
                      'If you stop now, this micro-trip will be DISCARDED.',
                      style: const TextStyle(
                          color: AppColors.textSecondary, fontSize: 12, height: 1.5),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => Navigator.of(ctx).pop(false),
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: AppColors.divider),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: const Text('Keep Going',
                      style: TextStyle(color: AppColors.textSecondary)),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: ElevatedButton(
                  onPressed: () => Navigator.of(ctx).pop(true),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.warningAmber,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: const Text('Discard Trip'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tripProvider = Provider.of<TripProvider>(context);
    final obd = tripProvider.currentObd;
    final sensor = tripProvider.currentSensor;
    final score = tripProvider.currentVHS;
    final placement = tripProvider.currentPlacement;
    final vibLevel = tripProvider.vibrationAnalyzer.currentLevel;

    return Scaffold(
      appBar: AppBar(
        title: const Text('LIVE TRIP TRACKING'),
        automaticallyImplyLeading: false,
        actions: const [
          Padding(
            padding: EdgeInsets.only(right: 16.0),
            child: OBDStateBadge(compact: true),
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            children: [
              // ── Hands-Free Trip State Status Banner ──
              if (tripProvider.isTripRunning) ...[
                _HandsFreeStateBanner(tripProvider: tripProvider),
                const SizedBox(height: 10),
              ],

              // ── Testing Purpose Banner + Driving Event & Fault Simulators ──
              if (tripProvider.isTestingMode) ...[
                Container(
                  width: double.infinity,
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.warningAmber.withOpacity(0.14),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.warningAmber.withOpacity(0.7)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(
                        children: [
                          Icon(Icons.science_rounded, color: AppColors.warningAmber, size: 18),
                          SizedBox(width: 8),
                          Text(
                            'FOR TESTING PURPOSE • SIMULATED DATA',
                            style: TextStyle(
                              color: AppColors.warningAmber,
                              fontWeight: FontWeight.bold,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      // Driving Event & Lifecycle Simulation Chips
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          ActionChip(
                            label: const Text('Harsh Brake', style: TextStyle(fontSize: 11)),
                            backgroundColor: AppColors.dangerCrimson.withOpacity(0.2),
                            labelStyle: const TextStyle(color: AppColors.dangerCrimson),
                            onPressed: tripProvider.isDriving
                                ? () => tripProvider.simulateDrivingEvent('harsh_brake')
                                : null,
                          ),
                          ActionChip(
                            label: const Text('Hard Accel', style: TextStyle(fontSize: 11)),
                            backgroundColor: AppColors.warningAmber.withOpacity(0.22),
                            labelStyle: const TextStyle(color: AppColors.warningAmber),
                            onPressed: tripProvider.isDriving
                                ? () => tripProvider.simulateDrivingEvent('harsh_accel')
                                : null,
                          ),
                          ActionChip(
                            label: const Text('Sharp Turn', style: TextStyle(fontSize: 11)),
                            backgroundColor: Colors.orangeAccent.withOpacity(0.2),
                            labelStyle: const TextStyle(color: Colors.orangeAccent),
                            onPressed: tripProvider.isDriving
                                ? () => tripProvider.simulateDrivingEvent('sharp_turn')
                                : null,
                          ),
                          ActionChip(
                            label: Text(
                              tripProvider.isPausedAtStop ? 'Resume Drive' : 'Traffic Stop',
                              style: const TextStyle(fontSize: 11),
                            ),
                            backgroundColor: AppColors.secondaryTeal.withOpacity(0.35),
                            labelStyle: const TextStyle(color: AppColors.textPrimary),
                            onPressed: tripProvider.isTripRunning
                                ? () => tripProvider.simulateTrafficStop()
                                : null,
                          ),
                          ActionChip(
                            label: const Text('Engine OFF', style: TextStyle(fontSize: 11)),
                            backgroundColor: AppColors.accentMint.withOpacity(0.18),
                            labelStyle: const TextStyle(color: AppColors.accentMint),
                            onPressed: tripProvider.isTripRunning
                                ? () async {
                                    final saved = await tripProvider.simulateEngineOff();
                                    if (saved == null && context.mounted) {
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        const SnackBar(
                                          content: Text(
                                              'Micro-trip discarded (<10s) on simulated Engine OFF'),
                                          backgroundColor: AppColors.warningAmber,
                                        ),
                                      );
                                      widget.onTripDiscarded();
                                    }
                                  }
                                : null,
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      // OBD Fault Injection Chips
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          ActionChip(
                            label:
                                const Text('Inject Overheat (P0217)', style: TextStyle(fontSize: 11)),
                            backgroundColor: AppColors.dangerCrimson.withOpacity(0.16),
                            labelStyle: const TextStyle(color: AppColors.dangerCrimson),
                            onPressed: () => tripProvider.injectTestFault('P0217'),
                          ),
                          ActionChip(
                            label:
                                const Text('Inject Misfire (P0300)', style: TextStyle(fontSize: 11)),
                            backgroundColor: AppColors.warningAmber.withOpacity(0.16),
                            labelStyle: const TextStyle(color: AppColors.warningAmber),
                            onPressed: () => tripProvider.injectTestFault('P0300'),
                          ),
                          ActionChip(
                            label: const Text('Clear Faults', style: TextStyle(fontSize: 11)),
                            backgroundColor: AppColors.accentMint.withOpacity(0.15),
                            labelStyle: const TextStyle(color: AppColors.accentMint),
                            onPressed: () => tripProvider.clearTestFaults(),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],

              // ── Phone Orientation & Placement Banner ──
              _PlacementBanner(
                placement: placement,
                isOrientationLocked: tripProvider.isOrientationLocked,
              ),
              const SizedBox(height: 10),

              // ── Trip Stats Header Bar ──
              Card(
                color: AppColors.cardBgLight,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _StatPill(
                        label: tripProvider.isPausedAtStop ? 'DURATION (PAUSED)' : 'DURATION',
                        value: tripProvider.formattedDuration,
                        color: tripProvider.isPausedAtStop
                            ? AppColors.warningAmber
                            : (tripProvider.hasMetMinimumDuration
                                ? AppColors.accentMint
                                : AppColors.warningAmber),
                      ),
                      Container(width: 1, height: 30, color: AppColors.divider),
                      _StatPill(
                        label: 'DISTANCE',
                        value: '${tripProvider.accumulatedDistanceKm.toStringAsFixed(2)} km',
                        color: AppColors.accentMint,
                      ),
                      Container(width: 1, height: 30, color: AppColors.divider),
                      _StatPill(
                        label: 'VIBRATION',
                        value: vibLevel == VibrationLevel.high
                            ? 'High ⚠️'
                            : vibLevel == VibrationLevel.medium
                                ? 'Medium'
                                : 'Low ✅',
                        color: vibLevel == VibrationLevel.high
                            ? Colors.redAccent
                            : vibLevel == VibrationLevel.medium
                                ? AppColors.warningAmber
                                : AppColors.accentMint,
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 12),

              // ── Minimum Duration Warning ──
              if (tripProvider.isDriving && !tripProvider.hasMetMinimumDuration)
                Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  decoration: BoxDecoration(
                    color: AppColors.warningAmber.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppColors.warningAmber.withOpacity(0.4)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.timer, color: AppColors.warningAmber, size: 16),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Minimum ${tripProvider.minimumValidSeconds}s needed for a valid trip '
                          '(${tripProvider.elapsedSeconds}s / ${tripProvider.minimumValidSeconds}s)',
                          style: const TextStyle(color: AppColors.warningAmber, fontSize: 12),
                        ),
                      ),
                    ],
                  ),
                ),

              // ── Live Score Gauge ──
              VHSHeroGauge(
                score: score.overallScore,
                size: 200,
                label: 'LIVE RUNNING VHS SCORE',
              ),

              const SizedBox(height: 16),

              // ── Driving Events Row ──
              _DrivingEventsRow(tripProvider: tripProvider),

              const SizedBox(height: 16),

              // ── Telemetry Grid Header ──
              const Row(
                children: [
                  Text(
                    'LIVE OBD TELEMETRY',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textSecondary,
                      letterSpacing: 1.0,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),

              // ── Active Fault Code Alert ──
              if (obd.faultCodes.isNotEmpty)
                Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.redAccent.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.redAccent),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.warning_amber_rounded, color: Colors.redAccent),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'MECHANICAL FAULT DETECTED',
                              style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.redAccent),
                            ),
                            Text(
                              obd.faultCodes.join(', '),
                              style: const TextStyle(fontSize: 12, color: AppColors.textPrimary),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

              // ── OBD Telemetry Grid ──
              Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: LiveTelemetryTile(
                          label: 'ENGINE RPM',
                          value: obd.rpm.round().toString(),
                          unit: 'RPM',
                          icon: Icons.speed,
                          isWarning: obd.rpm > 4500,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: LiveTelemetryTile(
                          label: 'COOLANT TEMP',
                          value: obd.coolantTemp.round().toString(),
                          unit: '°C',
                          icon: Icons.thermostat,
                          color: AppColors.warningAmber,
                          isWarning: obd.coolantTemp > 98,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: LiveTelemetryTile(
                          label: 'G-FORCE',
                          value: sensor.totalGForce.toStringAsFixed(2),
                          unit: 'G',
                          icon: Icons.compress,
                          color: AppColors.accentMint,
                          isWarning: sensor.totalGForce > 1.4,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: LiveTelemetryTile(
                          label: 'FUEL PRESSURE',
                          value: obd.fuelPressure.round().toString(),
                          unit: 'kPa',
                          icon: Icons.local_gas_station,
                          color: Colors.lightBlue,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: LiveTelemetryTile(
                          label: 'OIL PRESSURE',
                          value: obd.lubOilPressure.toStringAsFixed(2),
                          unit: 'bar',
                          icon: Icons.water_drop,
                          color: Colors.orange,
                          isWarning: obd.lubOilPressure < 1.5,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: LiveTelemetryTile(
                          label: 'VEHICLE SPEED',
                          value: obd.vehicleSpeed.round().toString(),
                          unit: 'km/h',
                          icon: Icons.speed_rounded,
                          color: Colors.purpleAccent,
                        ),
                      ),
                    ],
                  ),
                ],
              ),

              const SizedBox(height: 28),

              // ── END TRIP Button ──
              SizedBox(
                width: double.infinity,
                height: 54,
                child: ElevatedButton.icon(
                  onPressed: () async {
                    final confirmed = await _showStopWarningDialog(context, tripProvider);
                    if (confirmed != true) return;

                    final savedTrip = await tripProvider.stopTrip();
                    if (savedTrip != null) {
                      if (context.mounted) widget.onTripCompleted(savedTrip);
                    } else {
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Trip discarded (Too short or stationary)'),
                            backgroundColor: AppColors.warningAmber,
                            duration: Duration(seconds: 3),
                          ),
                        );
                        widget.onTripDiscarded();
                      }
                    }
                  },
                  icon: const Icon(Icons.stop_rounded, size: 26),
                  label: const Text('END TRIP',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.redAccent,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  ),
                ),
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Hands-Free Trip State Banner ──────────────────────────────────────────────

class _HandsFreeStateBanner extends StatelessWidget {
  final TripProvider tripProvider;

  const _HandsFreeStateBanner({required this.tripProvider});

  @override
  Widget build(BuildContext context) {
    final Color color;
    final IconData icon;
    final String subtitle;

    final String segmentInfo = tripProvider.isTestingMode
        ? 'Segment #${tripProvider.segmentNumber} • Auto-saves at 90s'
        : 'Segment #${tripProvider.segmentNumber} • Auto-saves at 15 min / 10 km';

    if (tripProvider.isArmed) {
      color = const Color(0xFF3498DB);
      icon = Icons.sensors_rounded;
      subtitle = 'OBD connected • Duration stays 00:00 until car moves ≥ 5 km/h';
    } else if (tripProvider.isPausedAtStop) {
      color = AppColors.warningAmber;
      icon = Icons.pause_circle_filled_rounded;
      subtitle =
          'Traffic / short stop (${tripProvider.stopDwellSeconds}s) • $segmentInfo';
    } else {
      color = AppColors.accentMint;
      icon = Icons.directions_car_filled_rounded;
      subtitle = tripProvider.lastAutoEventNotice ?? segmentInfo;
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: color.withOpacity(0.14),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withOpacity(0.55)),
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        tripProvider.tripStateLabel.toUpperCase(),
                        style: TextStyle(
                          color: color,
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                      decoration: BoxDecoration(
                        color: color.withOpacity(0.2),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        'SEG #${tripProvider.segmentNumber}',
                        style: TextStyle(
                          color: color,
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: const TextStyle(color: AppColors.textSecondary, fontSize: 11),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ── Placement & Orientation Lock Banner ───────────────────────────────────────

class _PlacementBanner extends StatelessWidget {
  final PhonePlacement placement;
  final bool isOrientationLocked;

  const _PlacementBanner({
    required this.placement,
    required this.isOrientationLocked,
  });

  @override
  Widget build(BuildContext context) {
    final bool isStableLocked = placement == PhonePlacement.dashboard && isOrientationLocked;
    final bool isHandheld = placement == PhonePlacement.handheld;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 400),
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
      decoration: BoxDecoration(
        color: isStableLocked
            ? AppColors.accentMint.withOpacity(0.1)
            : isHandheld
                ? AppColors.dangerCrimson.withOpacity(0.14)
                : Colors.grey.withOpacity(0.06),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: isStableLocked
              ? AppColors.accentMint.withOpacity(0.45)
              : isHandheld
                  ? AppColors.dangerCrimson.withOpacity(0.6)
                  : AppColors.divider,
        ),
      ),
      child: Row(
        children: [
          Icon(
            isStableLocked
                ? Icons.screen_lock_rotation_rounded
                : isHandheld
                    ? Icons.vibration_rounded
                    : Icons.explore_outlined,
            size: 17,
            color: isStableLocked
                ? AppColors.accentMint
                : isHandheld
                    ? AppColors.dangerCrimson
                    : AppColors.textSecondary,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              isStableLocked
                  ? 'Phone Stable (Orientation Locked) — Tilt-compensated scoring ACTIVE'
                  : isHandheld
                      ? 'Phone Unstable / Hand-Held (Haptic Alert) — Place on seat/dash for 3s to auto-lock'
                      : 'Calibrating reference orientation (keep phone still for 3s)...',
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: isHandheld ? FontWeight.w600 : FontWeight.normal,
                color: isStableLocked
                    ? AppColors.accentMint
                    : isHandheld
                        ? AppColors.dangerCrimson
                        : AppColors.textSecondary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Driving Events Row ──────────────────────────────────────────────────────

class _DrivingEventsRow extends StatelessWidget {
  final TripProvider tripProvider;

  const _DrivingEventsRow({required this.tripProvider});

  @override
  Widget build(BuildContext context) {
    final summary = tripProvider.behaviorAnalyzer.summary;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.cardBgLight,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.divider),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('DRIVING EVENTS',
              style: TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1)),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _EventChip(
                icon: '🛑',
                label: 'Harsh Brakes',
                count: summary.harshBrakingCount,
                danger: summary.harshBrakingCount > 3,
              ),
              _EventChip(
                icon: '🏎️',
                label: 'Hard Accel',
                count: summary.harshAccelCount,
                danger: summary.harshAccelCount > 3,
              ),
              _EventChip(
                icon: '↩️',
                label: 'Sharp Turns',
                count: summary.sharpCornerCount,
                danger: summary.sharpCornerCount > 4,
              ),
              _EventChip(
                icon: '🎯',
                label: 'Score',
                count: null,
                scoreText: '${summary.behaviorScore.round()}',
                danger: summary.behaviorScore < 60,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _EventChip extends StatelessWidget {
  final String icon;
  final String label;
  final int? count;
  final String? scoreText;
  final bool danger;

  const _EventChip({
    required this.icon,
    required this.label,
    this.count,
    this.scoreText,
    this.danger = false,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(icon, style: const TextStyle(fontSize: 20)),
        const SizedBox(height: 4),
        Text(
          scoreText ?? '${count ?? 0}',
          style: TextStyle(
            color: danger ? Colors.redAccent : AppColors.textPrimary,
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
        Text(label, style: const TextStyle(color: AppColors.textSecondary, fontSize: 10)),
      ],
    );
  }
}

class _StatPill extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _StatPill({required this.label, required this.value, required this.color});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(label,
            style: const TextStyle(
                fontSize: 9, color: AppColors.textSecondary, letterSpacing: 0.5)),
        const SizedBox(height: 4),
        Text(value,
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: color)),
      ],
    );
  }
}
