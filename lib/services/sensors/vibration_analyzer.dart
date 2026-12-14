import 'dart:async';
import 'dart:math';
import 'package:sensors_plus/sensors_plus.dart';
import 'placement_detector.dart';

/// Vibration level categories
enum VibrationLevel { low, medium, high }

/// Real-time vibration analysis using accelerometer Z-axis RMS.
/// High vibration can indicate bad roads, suspension issues, or engine problems.
class VibrationAnalyzer {
  // RMS thresholds (m/s²)
  static const double _lowThreshold = 0.5;
  static const double _highThreshold = 2.0;

  // Rolling window for RMS calculation
  static const int _windowSize = 30; // 3 sec at 10 Hz
  final List<double> _zSamples = [];

  double _currentRms = 0.0;
  VibrationLevel _currentLevel = VibrationLevel.low;
  double _vibrationScore = 100.0; // Starts perfect, degrades with high vibration

  final PlacementDetector _placementDetector;
  StreamSubscription<AccelerometerEvent>? _accelSub;

  final StreamController<VibrationLevel> _levelController =
      StreamController<VibrationLevel>.broadcast();

  Stream<VibrationLevel> get levelStream => _levelController.stream;
  VibrationLevel get currentLevel => _currentLevel;
  double get currentRms => _currentRms;
  double get vibrationScore => _vibrationScore.clamp(0.0, 100.0);

  VibrationAnalyzer({required PlacementDetector placementDetector})
      : _placementDetector = placementDetector;

  void start() {
    _accelSub = accelerometerEventStream(
      samplingPeriod: const Duration(milliseconds: 100),
    ).listen(_onAccelEvent);
  }

  void stop() {
    _accelSub?.cancel();
  }

  void dispose() {
    stop();
    _levelController.close();
  }

  void reset() {
    _zSamples.clear();
    _currentRms = 0.0;
    _currentLevel = VibrationLevel.low;
    _vibrationScore = 100.0;
  }

  void _onAccelEvent(AccelerometerEvent event) {
    if (!_placementDetector.isOnDashboard) return;

    // Use Z-axis (perpendicular to road) for road vibration
    _zSamples.add(event.z);
    if (_zSamples.length > _windowSize) _zSamples.removeAt(0);

    if (_zSamples.length < 5) return;

    // Calculate RMS
    final sumSq = _zSamples.map((v) => v * v).reduce((a, b) => a + b);
    _currentRms = sqrt(sumSq / _zSamples.length);

    VibrationLevel newLevel;
    if (_currentRms < _lowThreshold) {
      newLevel = VibrationLevel.low;
    } else if (_currentRms < _highThreshold) {
      newLevel = VibrationLevel.medium;
      _vibrationScore -= 0.02; // Gradual deduction for medium vibration
    } else {
      newLevel = VibrationLevel.high;
      _vibrationScore -= 0.05; // Faster deduction for high vibration
    }

    if (newLevel != _currentLevel) {
      _currentLevel = newLevel;
      if (!_levelController.isClosed) {
        _levelController.add(_currentLevel);
      }
    }
  }

  String get levelLabel {
    switch (_currentLevel) {
      case VibrationLevel.low:
        return 'Low';
      case VibrationLevel.medium:
        return 'Medium';
      case VibrationLevel.high:
        return 'High';
    }
  }
}
