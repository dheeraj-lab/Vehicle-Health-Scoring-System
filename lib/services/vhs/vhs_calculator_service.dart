import '../../models/obd_data.dart';
import '../../models/sensor_data.dart';
import '../../models/vhs_score.dart';
import '../ml/ml_inference_service.dart';

/// Core Vehicle Health Score (VHS) calculation engine
class VHSCalculatorService {
  final MLInferenceService _mlService;

  VHSCalculatorService(this._mlService);

  /// Calculate instantaneous unified Vehicle Health Score (0 - 100)
  VHSScore calculateScore(OBDData obd, SensorData sensor, {double? componentScore}) {
    // 1. Run driving ML inference
    final drivingMl = _mlService.evaluateDrivingBehavior(sensor);
    
    // 2. Run vehicle condition ML inference
    final vehicleMl = _mlService.evaluateVehicleCondition(obd);

    // 3. Compute continuous score for driving behaviour
    // Normal (90-100), Aggressive (60-75), Risky (30-50)
    double drivingScore = 0.0;
    if (drivingMl.predictedClass == 'Normal') {
      drivingScore = 90.0 + (drivingMl.confidence * 10.0);
    } else if (drivingMl.predictedClass == 'Aggressive') {
      drivingScore = 60.0 + (drivingMl.confidence * 15.0);
    } else if (drivingMl.predictedClass == 'Risky') {
      drivingScore = 30.0 + (drivingMl.confidence * 20.0);
    }

    // 4. Compute continuous score for vehicle mechanical condition
    // Normal (80-100), NeedsAttention (30-60)
    double vehicleScore = 0.0;
    if (vehicleMl.predictedClass == 'Normal') {
      vehicleScore = 80.0 + (vehicleMl.confidence * 20.0);
    } else if (vehicleMl.predictedClass == 'NeedsAttention') {
      vehicleScore = 30.0 + (vehicleMl.confidence * 30.0);
    }

    drivingScore = drivingScore.clamp(0.0, 100.0);
    vehicleScore = vehicleScore.clamp(0.0, 100.0);

    // 5. Combine into single VHS score
    double overallScore;
    if (componentScore != null) {
      // Rebalance weighting to 40/40/20 (Driving/Condition/Component)
      overallScore = (drivingScore * 0.4) + (vehicleScore * 0.4) + (componentScore * 0.2);
    } else {
      // 50/50 split
      overallScore = (drivingScore * 0.5) + (vehicleScore * 0.5);
    }

    return VHSScore(
      overallScore: overallScore.clamp(0.0, 100.0),
      drivingFactorScore: drivingScore,
      vehicleFactorScore: vehicleScore,
      componentFactorScore: componentScore,
      drivingClassification: drivingMl.predictedClass,
      vehicleClassification: vehicleMl.predictedClass,
      timestamp: DateTime.now(),
    );
  }
}
