import 'dart:math';
import '../../models/obd_data.dart';
import '../../models/sensor_data.dart';
import 'driving_behaviour_classifier.dart';
import 'vehicle_condition_classifier.dart';

/// Class probability outputs from the driving behaviour Random Forest ensemble
class DrivingMLResult {
  final double probNormal;
  final double probAggressive;
  final double probRisky;
  final String predictedClass;
  final double confidence;

  const DrivingMLResult({
    required this.probNormal,
    required this.probAggressive,
    required this.probRisky,
    required this.predictedClass,
    required this.confidence,
  });

  /// Continuous ML Driving Score (0 - 100) weighted by full ensemble probabilities
  double get continuousScore =>
      ((probNormal * 98.0) + (probAggressive * 66.0) + (probRisky * 32.0)).clamp(0.0, 100.0);
}

/// Class probability outputs from the Dual-Head Engine/OBD Random Forest ensemble
class VehicleMLResult {
  final double probNormal;
  final double probNeedsAttention;
  final String predictedClass;
  final double confidence;

  const VehicleMLResult({
    required this.probNormal,
    required this.probNeedsAttention,
    required this.predictedClass,
    required this.confidence,
  });

  /// Continuous ML Mechanical Health Score (0 - 100) weighted by ensemble probabilities
  double get continuousScore =>
      ((probNormal * 97.0) + (probNeedsAttention * 35.0)).clamp(0.0, 100.0);
}

/// High-Accuracy On-Device ML Inference Engine:
/// - Driving Behaviour Random Forest Ensemble (14 time-domain & percentile features)
/// - Dual-Head Live ELM327 OBD-II + Engine Pressure Random Forest Ensemble
class MLInferenceService {
  bool _isDrivingModelLoaded = true;
  bool _isVehicleModelLoaded = true;

  bool get isDrivingModelLoaded => _isDrivingModelLoaded;
  bool get isVehicleModelLoaded => _isVehicleModelLoaded;

  // 5-second sliding window buffer for 10Hz sensor data (50 samples)
  final List<SensorData> _sensorBuffer = [];
  static const int _maxBufferSize = 50;

  Future<void> loadModels() async {
    _isDrivingModelLoaded = true;
    _isVehicleModelLoaded = true;
  }

  void resetBuffer() {
    _sensorBuffer.clear();
  }

  double _percentile(List<double> sorted, double p) {
    if (sorted.isEmpty) return 0.0;
    if (sorted.length == 1) return sorted.first;
    final pos = (p / 100.0) * (sorted.length - 1);
    final lower = pos.floor();
    final upper = pos.ceil();
    if (lower == upper) return sorted[lower];
    final weight = pos - lower;
    return sorted[lower] * (1.0 - weight) + sorted[upper] * weight;
  }

  /// Evaluate driving behavior from live 5-second sliding window of phone IMU data
  DrivingMLResult evaluateDrivingBehavior(SensorData sensor) {
    _sensorBuffer.add(sensor);
    if (_sensorBuffer.length > _maxBufferSize) {
      _sensorBuffer.removeAt(0);
    }

    if (_sensorBuffer.length < 5) {
      return const DrivingMLResult(
        probNormal: 1.0,
        probAggressive: 0.0,
        probRisky: 0.0,
        predictedClass: 'Normal',
        confidence: 1.0,
      );
    }

    final List<double> accelMags = [];
    final List<double> gyroMags = [];

    for (final s in _sensorBuffer) {
      accelMags.add(sqrt(s.accelX * s.accelX + s.accelY * s.accelY + s.accelZ * s.accelZ));
      gyroMags.add(sqrt(s.gyroX * s.gyroX + s.gyroY * s.gyroY + s.gyroZ * s.gyroZ));
    }

    double mean(List<double> arr) => arr.reduce((a, b) => a + b) / arr.length;
    double stdDev(List<double> arr, double m) {
      if (arr.length <= 1) return 0.0;
      double sum = 0.0;
      for (final val in arr) {
        sum += (val - m) * (val - m);
      }
      return sqrt(sum / (arr.length - 1));
    }

    final sortedAccel = List<double>.from(accelMags)..sort();
    final aMean = mean(accelMags);
    final aStd = stdDev(accelMags, aMean);
    final aMax = sortedAccel.last;
    final aMin = sortedAccel.first;
    final aP90 = _percentile(sortedAccel, 90.0);
    final aP10 = _percentile(sortedAccel, 10.0);
    final aIqr = _percentile(sortedAccel, 75.0) - _percentile(sortedAccel, 25.0);

    double sqSum = 0.0;
    double absDevSum = 0.0;
    for (final v in accelMags) {
      sqSum += v * v;
      absDevSum += (v - aMean).abs();
    }
    final aRms = sqrt(sqSum / accelMags.length);
    final aCrest = aMax / (aRms + 1e-6);
    final aMad = absDevSum / accelMags.length;

    final gMean = mean(gyroMags);
    final gStd = stdDev(gyroMags, gMean);
    final gMax = gyroMags.reduce(max);
    final gMin = gyroMags.reduce(min);

    final features = <String, double>{
      'accel_mean': aMean,
      'accel_std': aStd,
      'accel_max': aMax,
      'accel_min': aMin,
      'accel_range': aMax - aMin,
      'accel_iqr': aIqr,
      'accel_p90': aP90,
      'accel_p10': aP10,
      'accel_rms': aRms,
      'accel_crest': aCrest,
      'accel_mad': aMad,
      'gyro_mean': gMean,
      'gyro_std': gStd,
      'gyro_max': gMax,
      'gyro_min': gMin,
    };

    return evaluateDrivingFeatureMap(features);
  }

  /// Direct evaluation on pre-computed feature map (used by Smart Calibration & Test Lab)
  DrivingMLResult evaluateDrivingFeatureMap(Map<String, double> features) {
    final prediction = DrivingBehaviourClassifier.predict(features);
    return DrivingMLResult(
      probNormal: prediction.probNormal,
      probAggressive: prediction.probAggressive,
      probRisky: prediction.probRisky,
      predictedClass: prediction.label,
      confidence: prediction.confidence,
    );
  }

  /// Evaluate engine & powertrain condition from live ELM327 OBD-II telemetry
  VehicleMLResult evaluateVehicleCondition(OBDData obd) {
    final features = <String, double>{
      'engine_rpm': obd.rpm,
      'coolant_temp': obd.coolantTemp,
      'engine_load': obd.engineLoad,
      'throttle_pos': obd.throttlePos,
      'vehicle_speed': obd.vehicleSpeed,
      'stft_bank1': obd.shortTermFuelTrim,
      'lub_oil_pressure': obd.lubOilPressure,
      'fuel_pressure': obd.fuelPressure,
      'coolant_pressure': obd.coolantPressure,
      'lub_oil_temp': obd.lubOilTemp,
    };

    final prediction = VehicleConditionClassifier.predict(features);

    // If active Diagnostic Trouble Codes exist on ECU, blend fault certainty directly
    double pAttn = prediction.probNeedsAttention;
    double pNorm = prediction.probNormal;
    if (obd.faultCodes.isNotEmpty) {
      final dtcBoost = (obd.faultCodes.length * 0.30).clamp(0.30, 0.85);
      pAttn = max(pAttn, dtcBoost).clamp(0.0, 0.99);
      pNorm = 1.0 - pAttn;
    }

    final isAttn = pAttn >= pNorm;
    return VehicleMLResult(
      probNormal: pNorm,
      probNeedsAttention: pAttn,
      predictedClass: isAttn ? 'NeedsAttention' : 'Normal',
      confidence: isAttn ? pAttn : pNorm,
    );
  }
}
