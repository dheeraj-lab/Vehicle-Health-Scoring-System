import 'package:flutter_test/flutter_test.dart';
import 'package:vhs_mobile_app/models/sensor_data.dart';
import 'package:vhs_mobile_app/models/obd_data.dart';
import 'package:vhs_mobile_app/services/ml/ml_inference_service.dart';
import 'package:vhs_mobile_app/services/vhs/vhs_calculator_service.dart';

void main() {
  late MLInferenceService mlService;
  late VHSCalculatorService vhsCalculator;

  setUp(() {
    mlService = MLInferenceService();
    vhsCalculator = VHSCalculatorService(mlService);
  });

  group('VHSCalculatorService', () {
    test('Normal telemetry yields high VHS score', () {
      final sensor = SensorData(
        accelX: 0.0, accelY: 0.0, accelZ: 9.81,
        gyroX: 0.0, gyroY: 0.0, gyroZ: 0.0,
        gpsSpeed: 45.0, latitude: 0, longitude: 0,
        timestamp: DateTime.now(),
      );

      for(int i=0; i<6; i++) {
        mlService.evaluateDrivingBehavior(sensor);
      }

      final obd = OBDData.initial(); // Uses new median defaults

      final score = vhsCalculator.calculateScore(obd, sensor);

      expect(score.drivingClassification, 'Normal');
      expect(score.vehicleClassification, 'Normal');
      
      // With Normal and 1.0 confidence, scores should be top of bands
      expect(score.drivingFactorScore, greaterThanOrEqualTo(90.0));
      expect(score.vehicleFactorScore, greaterThanOrEqualTo(80.0));
      expect(score.overallScore, greaterThanOrEqualTo(85.0));
    });

    test('Needs Attention classification heavily reduces score', () {
      final sensor = SensorData(
        accelX: 0.0, accelY: 0.0, accelZ: 9.81,
        gyroX: 0.0, gyroY: 0.0, gyroZ: 0.0,
        gpsSpeed: 45.0, latitude: 0, longitude: 0,
        timestamp: DateTime.now(),
      );

      for(int i=0; i<6; i++) {
        mlService.evaluateDrivingBehavior(sensor);
      }

      // Extreme values to trigger NeedsAttention
      final obd = OBDData(
        rpm: 1400,
        coolantTemp: 95.0,
        fuelPressure: 2.0,
        lubOilPressure: 1.5,
        coolantPressure: 5.0,
        lubOilTemp: 90.0,
        vehicleSpeed: 60,
        throttlePos: 20,
        faultCodes: const [],
        timestamp: DateTime.now(),
      );

      final score = vhsCalculator.calculateScore(obd, sensor);

      expect(score.vehicleClassification, 'NeedsAttention');
      expect(score.vehicleFactorScore, lessThanOrEqualTo(60.0)); // 30-60 band
      expect(score.overallScore, lessThan(85.0));
    });
  });
}
