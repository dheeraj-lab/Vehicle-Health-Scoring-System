import 'package:flutter_test/flutter_test.dart';
import 'package:vhs_mobile_app/models/vhs_score.dart';

void main() {
  group('VHSScore Model Tests', () {
    test('initial factory creates neutral state', () {
      final score = VHSScore.initial();
      
      expect(score.overallScore, 92.0);
      expect(score.drivingFactorScore, 95.0);
      expect(score.vehicleFactorScore, 89.0);
      expect(score.drivingClassification, 'Normal');
      expect(score.vehicleClassification, 'Normal');
      expect(score.timestamp, isNotNull);
    });

    test('toJson and fromJson work correctly', () {
      final original = VHSScore(
        overallScore: 85.5,
        drivingFactorScore: 80.0,
        vehicleFactorScore: 90.0,
        drivingClassification: 'Aggressive',
        vehicleClassification: 'Normal',
        timestamp: DateTime(2026, 8, 10, 10, 30),
      );

      final json = original.toJson();
      final decoded = VHSScore.fromJson(json);

      expect(decoded.overallScore, 85.5);
      expect(decoded.drivingFactorScore, 80.0);
      expect(decoded.vehicleFactorScore, 90.0);
      expect(decoded.drivingClassification, 'Aggressive');
      expect(decoded.vehicleClassification, 'Normal');
      expect(decoded.timestamp, DateTime(2026, 8, 10, 10, 30));
    });
  });
}
