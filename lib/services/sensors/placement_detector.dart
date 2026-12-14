import 'dart:async';
import 'dart:math';
import 'package:flutter/services.dart';
import 'package:sensors_plus/sensors_plus.dart';

/// Detects whether the phone is hand-held/unstable or resting stably on a vehicle surface
/// (dashboard, seat, or console at ANY tilt angle).
///
/// Reference Orientation Auto-Calibration (Nericell / Mohan 2008, Wahlström et al. 2017):
/// - Stillness for 3.0s (|gyro| < 0.25 rad/s, accel-mag variance < 0.15, |a| in 8.8..10.8 m/s²)
///   locks reference gravity vector g_ref = (gx, gy, gz) and unit vector u_g.
/// - Tilt-compensated dynamic linear acceleration: a_dyn = a - g_ref,
///   horizontal plane component: a_horiz = a_dyn - (a_dyn · u_g) * u_g.
/// - Pickup / instability triggers HapticFeedback.heavyImpact() rate-limited every 4.0s
///   and auto-clears once resting still for 3.0s.
enum PhonePlacement { handheld, dashboard, unknown }

class TiltCompensatedAccel {
  final double dynX;
  final double dynY;
  final double dynZ;
  final double horizX;
  final double horizY;
  final double horizZ;
  final double horizMag;
  final double verticalMag;

  const TiltCompensatedAccel({
    required this.dynX,
    required this.dynY,
    required this.dynZ,
    required this.horizX,
    required this.horizY,
    required this.horizZ,
    required this.horizMag,
    required this.verticalMag,
  });
}

class PlacementDetector {
  static const int _stillSamplesRequired = 30; // 3.0s at 10 Hz
  static const double _stillVarianceThreshold = 0.15; // (m/s²)²
  static const double _stillGyroThreshold = 0.25; // rad/s
  static const double _pickupGyroThreshold = 1.0; // rad/s
  static const int _pickupGyroSamplesRequired = 5; // 0.5s at 10 Hz
  static const double _unstableStdThreshold = 0.8; // m/s²
  static const double _gravityDriftCosThreshold = 0.9659; // cos(15°)
  static const Duration _hapticCooldown = Duration(seconds: 10);
  static const int _maxNudgesPerEpisode = 2;

  final List<List<double>> _accelWindow = [];
  final List<double> _magWindow = [];

  int _stillSamples = 0;
  int _highGyroSamples = 0;
  int _driftSamples = 0;
  double _latestGyroMag = 0.0;
  bool _isOrientationLocked = false;
  bool _testingOverride = false;
  bool _isVehicleMoving = false;
  int _nudgeCount = 0;

  // Locked reference gravity vector g_ref and unit vector u_g
  List<double>? _gRef;
  List<double>? _uG;

  // Smoothed gravity estimate for slow orientation-drift detection
  double _lpGx = 0.0;
  double _lpGy = 0.0;
  double _lpGz = 9.81;
  bool _lpInit = false;

  DateTime? _lastHapticTime;
  PhonePlacement _currentPlacement = PhonePlacement.unknown;

  final StreamController<PhonePlacement> _placementController =
      StreamController<PhonePlacement>.broadcast();

  StreamSubscription<AccelerometerEvent>? _accelSub;
  StreamSubscription<GyroscopeEvent>? _gyroSub;

  Stream<PhonePlacement> get placementStream => _placementController.stream;
  PhonePlacement get currentPlacement => _currentPlacement;
  bool get isOnDashboard => _currentPlacement == PhonePlacement.dashboard;
  bool get isOrientationLocked => _isOrientationLocked;
  List<double>? get referenceGravity => _gRef != null ? List.unmodifiable(_gRef!) : null;
  double get latestGyroMag => _latestGyroMag;
  bool get isVehicleMoving => _isVehicleMoving;

  /// Updates whether the vehicle is actively moving (>= 5 km/h & running).
  /// Suppresses all haptic warnings & pickup alerts whenever the car is stopped/armed/paused.
  void setVehicleMoving(bool isMoving) {
    if (_isVehicleMoving == isMoving) return;
    _isVehicleMoving = isMoving;
    if (!isMoving) {
      _nudgeCount = 0;
      if (!_isOrientationLocked && _currentPlacement == PhonePlacement.handheld) {
        _emitPlacement(PhonePlacement.unknown);
      }
    }
  }

  /// Locks placement immediately for Testing Mode (desktop/simulator without phone tilt)
  void setTestingLocked(bool enabled) {
    _testingOverride = enabled;
    if (enabled) {
      _gRef = [0.0, 0.0, 9.81];
      _uG = [0.0, 0.0, 1.0];
      _isOrientationLocked = true;
      _emitPlacement(PhonePlacement.dashboard);
    }
  }

  void start() {
    if (_testingOverride) {
      _emitPlacement(PhonePlacement.dashboard);
      return;
    }
    _accelSub?.cancel();
    _gyroSub?.cancel();
    _accelSub = accelerometerEventStream(
      samplingPeriod: const Duration(milliseconds: 100),
    ).listen(_onAccelEvent);
    _gyroSub = gyroscopeEventStream(
      samplingPeriod: const Duration(milliseconds: 100),
    ).listen(_onGyroEvent);
  }

  void stop() {
    _accelSub?.cancel();
    _accelSub = null;
    _gyroSub?.cancel();
    _gyroSub = null;
    _accelWindow.clear();
    _magWindow.clear();
    _stillSamples = 0;
    _highGyroSamples = 0;
    _driftSamples = 0;
    _lpInit = false;
    if (!_testingOverride) {
      _isOrientationLocked = false;
      _gRef = null;
      _uG = null;
    }
  }

  void dispose() {
    stop();
    _placementController.close();
  }

  /// Computes tilt-compensated dynamic linear acceleration a_dyn = a - g_ref
  /// and horizontal vehicle-plane component a_horiz = a_dyn - (a_dyn · u_g) * u_g.
  TiltCompensatedAccel? computeTiltCompensated(double ax, double ay, double az) {
    if (!_isOrientationLocked || _gRef == null || _uG == null) return null;
    final dynX = ax - _gRef![0];
    final dynY = ay - _gRef![1];
    final dynZ = az - _gRef![2];

    final dotVertical = dynX * _uG![0] + dynY * _uG![1] + dynZ * _uG![2];
    final horizX = dynX - dotVertical * _uG![0];
    final horizY = dynY - dotVertical * _uG![1];
    final horizZ = dynZ - dotVertical * _uG![2];
    final horizMag = sqrt(horizX * horizX + horizY * horizY + horizZ * horizZ);

    return TiltCompensatedAccel(
      dynX: dynX,
      dynY: dynY,
      dynZ: dynZ,
      horizX: horizX,
      horizY: horizY,
      horizZ: horizZ,
      horizMag: horizMag,
      verticalMag: dotVertical,
    );
  }

  void _onGyroEvent(GyroscopeEvent event) {
    if (_testingOverride) return;
    _latestGyroMag = sqrt(event.x * event.x + event.y * event.y + event.z * event.z);
    if (_latestGyroMag > _pickupGyroThreshold) {
      _highGyroSamples++;
      if (_highGyroSamples >= _pickupGyroSamplesRequired) {
        _triggerInstability();
      }
    } else {
      _highGyroSamples = 0;
    }
  }

  void _onAccelEvent(AccelerometerEvent event) {
    if (_testingOverride) return;

    final mag = sqrt(event.x * event.x + event.y * event.y + event.z * event.z);
    _accelWindow.add([event.x, event.y, event.z]);
    _magWindow.add(mag);
    if (_accelWindow.length > _stillSamplesRequired) {
      _accelWindow.removeAt(0);
      _magWindow.removeAt(0);
    }

    // Low-pass filter gravity vector for drift angle detection
    if (!_lpInit) {
      _lpGx = event.x;
      _lpGy = event.y;
      _lpGz = event.z;
      _lpInit = true;
    } else {
      const alpha = 0.08;
      _lpGx = alpha * event.x + (1 - alpha) * _lpGx;
      _lpGy = alpha * event.y + (1 - alpha) * _lpGy;
      _lpGz = alpha * event.z + (1 - alpha) * _lpGz;
    }

    // Check gravity drift angle (> 15°) if currently locked
    if (_isOrientationLocked && _uG != null) {
      final lpMag = sqrt(_lpGx * _lpGx + _lpGy * _lpGy + _lpGz * _lpGz);
      if (lpMag > 1.0) {
        final cosAngle = ((_lpGx * _uG![0] + _lpGy * _uG![1] + _lpGz * _uG![2]) / lpMag)
            .clamp(-1.0, 1.0);
        if (cosAngle < _gravityDriftCosThreshold) {
          _driftSamples++;
          if (_driftSamples >= 10) {
            // Sustained >15° orientation change for 1.0s → phone was moved/picked up
            _triggerInstability();
            return;
          }
        } else {
          _driftSamples = 0;
        }
      }
    }

    if (_magWindow.length < 10) return;

    // Use the recent 1.0s slice (last 10 samples) for live stillness/instability checks
    // so after a mid-trip slide (>15° shift), the detector recovers cleanly and re-locks
    // the new resting g_ref after 3.0s without getting stuck in warning state.
    final recentMags = _magWindow.sublist(_magWindow.length - 10);
    final variance = _computeVariance(recentMags);
    final stdDev = sqrt(variance);
    final meanMag = recentMags.reduce((a, b) => a + b) / recentMags.length;

    // Stationary/pickup instability check when unlocked
    if (!_isOrientationLocked && stdDev > _unstableStdThreshold) {
      _stillSamples = 0;
      _triggerInstability();
      return;
    }

    // Stillness criteria for locking g_ref (works at any resting tilt angle, including post-slide)
    final bool isStillSample = _latestGyroMag < _stillGyroThreshold &&
        variance < _stillVarianceThreshold &&
        meanMag >= 8.8 &&
        meanMag <= 10.8;

    if (isStillSample) {
      _stillSamples++;
      if (_stillSamples >= _stillSamplesRequired && !_isOrientationLocked) {
        _lockReferenceGravity();
      }
    } else if (!_isOrientationLocked) {
      _stillSamples = 0;
      if (_isVehicleMoving && _currentPlacement != PhonePlacement.handheld) {
        _triggerInstability();
      }
    }
  }

  void _lockReferenceGravity() {
    if (_accelWindow.isEmpty) return;
    double sx = 0, sy = 0, sz = 0;
    for (final v in _accelWindow) {
      sx += v[0];
      sy += v[1];
      sz += v[2];
    }
    final n = _accelWindow.length.toDouble();
    final gx = sx / n;
    final gy = sy / n;
    final gz = sz / n;
    final gMag = sqrt(gx * gx + gy * gy + gz * gz);
    if (gMag < 1.0) return;

    _gRef = [gx, gy, gz];
    _uG = [gx / gMag, gy / gMag, gz / gMag];
    // Sync low-pass gravity tracker to newly locked angle so drift detection starts fresh
    _lpGx = gx;
    _lpGy = gy;
    _lpGz = gz;
    _isOrientationLocked = true;
    _driftSamples = 0;
    _nudgeCount = 0;
    _emitPlacement(PhonePlacement.dashboard);
  }

  void _triggerInstability() {
    _isOrientationLocked = false;
    _gRef = null;
    _uG = null;
    _stillSamples = 0;
    _driftSamples = 0;

    // Suppress ALL haptic warnings & pickup alerts when car is stopped / armed / paused
    if (!_isVehicleMoving) {
      _nudgeCount = 0;
      _emitPlacement(PhonePlacement.unknown);
      return;
    }

    _emitPlacement(PhonePlacement.handheld);

    // While moving: cap to max 2 gentle nudges (>= 10s apart) per pickup episode, then silent banner only
    if (_nudgeCount >= _maxNudgesPerEpisode) return;

    final now = DateTime.now();
    if (_lastHapticTime == null || now.difference(_lastHapticTime!) >= _hapticCooldown) {
      _lastHapticTime = now;
      _nudgeCount++;
      try {
        HapticFeedback.heavyImpact();
      } catch (_) {}
    }
  }

  void _emitPlacement(PhonePlacement next) {
    if (next != _currentPlacement) {
      _currentPlacement = next;
      if (!_placementController.isClosed) {
        _placementController.add(_currentPlacement);
      }
    }
  }

  double _computeVariance(List<double> values) {
    if (values.isEmpty) return 0;
    final mean = values.reduce((a, b) => a + b) / values.length;
    final sumSq = values.map((v) => pow(v - mean, 2)).reduce((a, b) => a + b);
    return sumSq / values.length;
  }
}
