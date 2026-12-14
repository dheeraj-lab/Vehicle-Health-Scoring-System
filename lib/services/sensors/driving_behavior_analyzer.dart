import 'dart:async';
import 'dart:math';
import 'package:sensors_plus/sensors_plus.dart';
import 'placement_detector.dart';

/// Detected driving event types
enum DrivingEvent {
  harshBraking,
  harshAcceleration,
  sharpCorner,
  smoothDriving,
}

class _TimedDrivingEvent {
  final DrivingEvent type;
  final DateTime timestamp;
  final double baseSeverity;
  final double appliedWeight;

  const _TimedDrivingEvent({
    required this.type,
    required this.timestamp,
    required this.baseSeverity,
    required this.appliedWeight,
  });

  double get weightedSeverity => baseSeverity * appliedWeight;
}

/// Summary of all driving events in a trip
class DrivingBehaviorSummary {
  final int harshBrakingCount;
  final int harshAccelCount;
  final int sharpCornerCount;
  final double maxGForce;        // in g (9.8 m/s²)
  final double avgLateralG;
  final double behaviorScore;    // 15-100 (exponential decay, never absurdly hits 0)

  const DrivingBehaviorSummary({
    required this.harshBrakingCount,
    required this.harshAccelCount,
    required this.sharpCornerCount,
    required this.maxGForce,
    required this.avgLateralG,
    required this.behaviorScore,
  });

  String get drivingClassification {
    if (behaviorScore >= 85) return 'Smooth';
    if (behaviorScore >= 65) return 'Normal';
    if (behaviorScore >= 45) return 'Aggressive';
    return 'Risky';
  }
}

/// Analyzes real-time tilt-compensated accelerometer + gyroscope data to classify driving behavior.
///
/// Uses a **Rate-Normalized + Burst-Aware Exponential Decay** scoring model:
/// - Isolated events (<= 2 events in a 5-min sliding window) get 0.4x Indian traffic/speed-breaker tolerance.
/// - Burst events (>= 3 events within any 60-second sliding window) get 1.5x escalating reckless weight.
/// - Normalized per 10 min of active driving: `score = 15.0 + 85.0 * exp(-k * weightedRatePer10Min)`,
///   clamped to `[15.0, 100.0]` so it never absurdly hits 0 and recovers smoothly during clean driving.
class DrivingBehaviorAnalyzer {
  // Thresholds (m/s² and rad/s) — aligned with telematics literature (Wahlström et al. 2017)
  static const double _harshBrakeThreshold = 3.5;     // ~0.36g
  static const double _harshAccelThreshold = 3.0;     // ~0.31g
  static const double _sharpCornerThreshold = 3.5;    // ~0.36g lateral
  static const double _sharpTurnGyroThreshold = 0.55; // rad/s (~31 deg/s)
  static const double _swerveGyroThreshold = 1.5;     // rad/s – sudden swerve

  // Exponential decay parameters
  static const double _minScoreFloor = 15.0;
  static const double _scoreSpan = 85.0;
  static const double _decayK = 0.032;
  static const double _isolatedTrafficWeight = 0.4;
  static const double _normalWeight = 1.0;
  static const double _burstRecklessWeight = 1.5;

  int _harshBrakingCount = 0;
  int _harshAccelCount = 0;
  int _sharpCornerCount = 0;
  double _maxGForce = 0;
  final List<double> _lateralGSamples = [];
  final List<_TimedDrivingEvent> _events = [];

  double _activeDrivingMinutes = 0.0;
  double _score = 100.0;

  // Cool-down: prevent counting same real-sensor event twice within 2 seconds
  DateTime? _lastBrakeEvent;
  DateTime? _lastAccelEvent;
  DateTime? _lastCornerEvent;
  DateTime? _lastSwerveEvent;

  final PlacementDetector _placementDetector;
  StreamSubscription<AccelerometerEvent>? _rawAccelSub;
  StreamSubscription<GyroscopeEvent>? _gyroSub;

  final StreamController<DrivingEvent> _eventController =
      StreamController<DrivingEvent>.broadcast();

  Stream<DrivingEvent> get eventStream => _eventController.stream;

  DrivingBehaviorAnalyzer({required PlacementDetector placementDetector})
      : _placementDetector = placementDetector;

  void start() {
    _rawAccelSub?.cancel();
    _gyroSub?.cancel();

    _rawAccelSub = accelerometerEventStream(
      samplingPeriod: const Duration(milliseconds: 100),
    ).listen(_onRawAccelEvent);

    _gyroSub = gyroscopeEventStream(
      samplingPeriod: const Duration(milliseconds: 100),
    ).listen(_onGyroEvent);
  }

  void stop() {
    _rawAccelSub?.cancel();
    _rawAccelSub = null;
    _gyroSub?.cancel();
    _gyroSub = null;
  }

  void dispose() {
    stop();
    _eventController.close();
  }

  void reset() {
    _harshBrakingCount = 0;
    _harshAccelCount = 0;
    _sharpCornerCount = 0;
    _maxGForce = 0;
    _lateralGSamples.clear();
    _events.clear();
    _activeDrivingMinutes = 0.0;
    _score = 100.0;
    _lastBrakeEvent = null;
    _lastAccelEvent = null;
    _lastCornerEvent = null;
    _lastSwerveEvent = null;
  }

  /// Updates active driving elapsed time so ratePer10Min normalizes and recovers smoothly during clean driving
  void updateActiveDuration(int elapsedSeconds) {
    _activeDrivingMinutes = elapsedSeconds / 60.0;
    _recomputeScore();
  }

  double get weightedRatePer10Min {
    if (_events.isEmpty) return 0.0;
    final double weightedSum =
        _events.fold<double>(0.0, (sum, e) => sum + e.weightedSeverity);
    // 5-minute Bayesian prior window prevents early 1-minute trips from over-extrapolating 10x
    final double effectiveMinutes = max(_activeDrivingMinutes, 5.0);
    return (weightedSum / effectiveMinutes) * 10.0;
  }

  void _recordTimestampedEvent(DrivingEvent type, double baseSeverity) {
    final now = DateTime.now();

    // Count events in sliding 60-second window (including this event)
    final int eventsIn60s = _events
            .where((e) => now.difference(e.timestamp).inSeconds <= 60)
            .length +
        1;
    // Count events in sliding 5-minute window (including this event)
    final int eventsIn5Min = _events
            .where((e) => now.difference(e.timestamp).inSeconds <= 300)
            .length +
        1;

    final double weight;
    if (eventsIn60s >= 3) {
      weight = _burstRecklessWeight; // Continuous/burst reckless driving (1.5x)
    } else if (eventsIn5Min <= 2) {
      weight = _isolatedTrafficWeight; // Isolated speed-breaker / Indian traffic tolerance (0.4x)
    } else {
      weight = _normalWeight;
    }

    _events.add(_TimedDrivingEvent(
      type: type,
      timestamp: now,
      baseSeverity: baseSeverity,
      appliedWeight: weight,
    ));

    _recomputeScore();

    if (type != DrivingEvent.smoothDriving && !_eventController.isClosed) {
      _eventController.add(type);
    }
  }

  void _recomputeScore() {
    if (_events.isEmpty) {
      _score = 100.0;
      return;
    }
    final rate = weightedRatePer10Min;
    _score = (_minScoreFloor + _scoreSpan * exp(-_decayK * rate))
        .clamp(_minScoreFloor, 100.0);
  }

  /// Alias for Testing Mode simulation
  void simulateEvent(DrivingEvent event) => recordSimulatedEvent(event);

  /// Allows Testing Mode to inject realistic driving events through the exact same timestamped scoring pipeline
  void recordSimulatedEvent(DrivingEvent event) {
    switch (event) {
      case DrivingEvent.harshBraking:
        _harshBrakingCount++;
        if (_maxGForce < 0.55) _maxGForce = 0.55;
        _recordTimestampedEvent(DrivingEvent.harshBraking, 1.2);
        break;
      case DrivingEvent.harshAcceleration:
        _harshAccelCount++;
        if (_maxGForce < 0.48) _maxGForce = 0.48;
        _recordTimestampedEvent(DrivingEvent.harshAcceleration, 0.9);
        break;
      case DrivingEvent.sharpCorner:
        _sharpCornerCount++;
        _lateralGSamples.add(4.2);
        if (_maxGForce < 0.52) _maxGForce = 0.52;
        _recordTimestampedEvent(DrivingEvent.sharpCorner, 1.05);
        break;
      case DrivingEvent.smoothDriving:
        break;
    }
  }

  DrivingBehaviorSummary get summary {
    final avgLateral = _lateralGSamples.isEmpty
        ? 0.0
        : _lateralGSamples.reduce((a, b) => a + b) / _lateralGSamples.length;
    return DrivingBehaviorSummary(
      harshBrakingCount: _harshBrakingCount,
      harshAccelCount: _harshAccelCount,
      sharpCornerCount: _sharpCornerCount,
      maxGForce: _maxGForce,
      avgLateralG: avgLateral,
      behaviorScore: _score.clamp(_minScoreFloor, 100.0),
    );
  }

  void _onRawAccelEvent(AccelerometerEvent event) {
    if (!_placementDetector.isOnDashboard || !_placementDetector.isOrientationLocked) return;

    final comp = _placementDetector.computeTiltCompensated(event.x, event.y, event.z);
    if (comp == null) return;

    final horizG = comp.horizMag / 9.81;
    if (horizG > _maxGForce) _maxGForce = horizG;

    _lateralGSamples.add(comp.horizX.abs());
    if (_lateralGSamples.length > 500) _lateralGSamples.removeAt(0);

    final now = DateTime.now();
    final bool isTurning = _placementDetector.latestGyroMag >= _sharpTurnGyroThreshold;

    if (isTurning && comp.horizMag >= _sharpCornerThreshold) {
      if (_lastCornerEvent == null || now.difference(_lastCornerEvent!).inSeconds >= 2) {
        _sharpCornerCount++;
        _lastCornerEvent = now;
        _recordTimestampedEvent(DrivingEvent.sharpCorner, 1.05);
      }
      return;
    }

    final longitudinal = comp.horizY;
    if (longitudinal < -_harshBrakeThreshold ||
        (!isTurning && comp.horizMag >= _harshBrakeThreshold + 0.6 && longitudinal <= 0)) {
      if (_lastBrakeEvent == null || now.difference(_lastBrakeEvent!).inSeconds >= 2) {
        _harshBrakingCount++;
        _lastBrakeEvent = now;
        _recordTimestampedEvent(DrivingEvent.harshBraking, 1.2);
      }
    } else if (longitudinal > _harshAccelThreshold ||
        (!isTurning && comp.horizMag >= _harshAccelThreshold + 0.6 && longitudinal > 0)) {
      if (_lastAccelEvent == null || now.difference(_lastAccelEvent!).inSeconds >= 2) {
        _harshAccelCount++;
        _lastAccelEvent = now;
        _recordTimestampedEvent(DrivingEvent.harshAcceleration, 0.9);
      }
    }
  }

  void _onGyroEvent(GyroscopeEvent event) {
    if (!_placementDetector.isOnDashboard || !_placementDetector.isOrientationLocked) return;
    final rotationMag = sqrt(event.x * event.x + event.y * event.y + event.z * event.z);
    if (rotationMag > _swerveGyroThreshold) {
      final now = DateTime.now();
      if (_lastSwerveEvent == null || now.difference(_lastSwerveEvent!).inSeconds >= 3) {
        _lastSwerveEvent = now;
        _recordTimestampedEvent(DrivingEvent.sharpCorner, 0.55);
      }
    }
  }
}
