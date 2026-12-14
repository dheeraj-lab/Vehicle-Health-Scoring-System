import 'package:flutter_test/flutter_test.dart';
import 'package:vhs_mobile_app/models/sensor_data.dart';
import 'package:vhs_mobile_app/models/obd_data.dart';
import 'package:vhs_mobile_app/services/ml/ml_inference_service.dart';

void main() {
  late MLInferenceService mlService;

  setUp(() {
    mlService = MLInferenceService();
  });

  group('MLInferenceService - Driving Behaviour Model', () {
    test('steady driving yields Normal classification', () {
      final sensor = SensorData(
        accelX: 0.0, accelY: 0.0, accelZ: 9.81,
        gyroX: 0.0, gyroY: 0.0, gyroZ: 0.0,
        gpsSpeed: 45.0, latitude: 0, longitude: 0,
        timestamp: DateTime.now(),
      );

      // Fill buffer (5 samples needed)
      for(int i=0; i<5; i++) {
        mlService.evaluateDrivingBehavior(sensor);
      }

      final result = mlService.evaluateDrivingBehavior(sensor);
      expect(result.predictedClass, 'Normal');
    });

    test('high g-force (extreme stddev) yields Risky or Aggressive classification', () {
      // We simulate erratic readings to trigger aggressive/risky paths
      for(int i=0; i<6; i++) {
        final sensor = SensorData(
          accelX: i.toDouble() * 5.0, 
          accelY: i.toDouble() * 2.5, 
          accelZ: 9.81,
          gyroX: 0.0, gyroY: 0.0, gyroZ: 0.0,
          gpsSpeed: 80.0, latitude: 0, longitude: 0,
          timestamp: DateTime.now(),
        );
        mlService.evaluateDrivingBehavior(sensor);
      }

      final sensor = SensorData(
          accelX: 15.0, accelY: 10.0, accelZ: 9.81,
          gyroX: 0.0, gyroY: 0.0, gyroZ: 0.0,
          gpsSpeed: 80.0, latitude: 0, longitude: 0,
          timestamp: DateTime.now(),
      );
      final result = mlService.evaluateDrivingBehavior(sensor);
      // The tree will likely classify this as Risky or Aggressive
      expect(result.predictedClass, isNot('Normal'));
    });
  });

  group('MLInferenceService - Vehicle Condition Model', () {
    test('normal obd values yield Normal classification', () {
      final obd = OBDData(
        rpm: 746,
        coolantTemp: 78.35,
        fuelPressure: 6.20,
        lubOilPressure: 3.16,
        coolantPressure: 2.17,
        lubOilTemp: 76.82,
        vehicleSpeed: 60,
        throttlePos: 20,
        faultCodes: const [],
        timestamp: DateTime.now(),
      );

      final result = mlService.evaluateVehicleCondition(obd);
      expect(result.predictedClass, 'Normal');
    });

    test('extreme extreme obd values yield Needs Attention classification', () {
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

      final result = mlService.evaluateVehicleCondition(obd);
      expect(result.predictedClass, 'NeedsAttention');
    });
  });
}
