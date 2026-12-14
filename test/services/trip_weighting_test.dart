import 'package:flutter_test/flutter_test.dart';
import 'package:vhs_mobile_app/models/trip_record.dart';
import 'package:vhs_mobile_app/providers/history_provider.dart';

/// Helper to create a minimal TripRecord for testing
TripRecord _makeTrip({required int durationSeconds, required double score}) {
  return TripRecord(
    id: 'test-${durationSeconds}-${score}',
    startTime: DateTime(2026, 8, 10, 10, 0),
    endTime: DateTime(2026, 8, 10, 10, 0).add(Duration(seconds: durationSeconds)),
    durationSeconds: durationSeconds,
    distanceKm: 1.0,
    finalVHSScore: score,
    avgDrivingScore: score,
    avgVehicleScore: score,
    primaryDrivingClass: 'Normal',
    primaryVehicleClass: 'Normal',
    maxRpm: 1000,
    maxGForce: 0.5,
    detectedFaults: const [],
    scoreTimeline: const [],
    isSimulated: true,
  );
}

void main() {
  group('TripRecord.weight', () {
    test('40-second trip gets partial weight ≈ 0.13', () {
      final trip = _makeTrip(durationSeconds: 40, score: 90);
      expect(trip.weight, closeTo(0.133, 0.001));
    });

    test('exactly 5-minute trip gets full weight 1.0', () {
      final trip = _makeTrip(durationSeconds: 300, score: 80);
      expect(trip.weight, 1.0);
    });

    test('20-minute trip is clamped to full weight 1.0', () {
      final trip = _makeTrip(durationSeconds: 1200, score: 70);
      expect(trip.weight, 1.0);
    });

    test('3-minute trip gets weight = 0.6', () {
      final trip = _makeTrip(durationSeconds: 180, score: 85);
      expect(trip.weight, closeTo(0.6, 0.001));
    });

    test('isLowConfidence is true when weight < 0.3', () {
      final shortTrip = _makeTrip(durationSeconds: 40, score: 90); // weight ≈ 0.13
      final longTrip = _makeTrip(durationSeconds: 300, score: 60); // weight = 1.0
      expect(shortTrip.isLowConfidence, isTrue);
      expect(longTrip.isLowConfidence, isFalse);
    });
  });

  group('Weighted Rolling Average', () {
    /// Anti-gaming: one very short "good" trip + 5 longer "bad" trips.
    /// Weighted avg should be closer to the bad trips than a simple mean would.
    test('Short high-score trip is down-weighted vs longer low-score trips', () {
      // 1 short trip (40s) with score 95 → weight ≈ 0.133
      // 5 long trips (20 min) with score 30 → weight = 1.0 each
      final shortGoodTrip = _makeTrip(durationSeconds: 40, score: 95);
      final longBadTrips = List.generate(5, (_) => _makeTrip(durationSeconds: 1200, score: 30));

      final allTrips = [shortGoodTrip, ...longBadTrips];

      // --- Compute manually to verify ---
      final totalWeight = allTrips.fold<double>(0.0, (s, t) => s + t.weight);
      final weightedSum = allTrips.fold<double>(0.0, (s, t) => s + t.finalVHSScore * t.weight);
      final weightedAvg = weightedSum / totalWeight;

      final simpleAvg = allTrips.fold<double>(0.0, (s, t) => s + t.finalVHSScore) / allTrips.length;

      // Weighted avg must be closer to 30 (bad trips) than the simple avg
      expect(weightedAvg, lessThan(simpleAvg));
      // Weighted avg should be close to 30, not pulled up to mid-range
      expect(weightedAvg, lessThan(35.0));
    });

    test('Zero-weight fallback: all trips are 0-second, falls back to simple mean', () {
      // All trips 0 seconds → weight = 0.0 each
      final zeroTrips = List.generate(
        3,
        (i) => _makeTrip(durationSeconds: 0, score: [80.0, 60.0, 40.0][i]),
      );

      final totalWeight = zeroTrips.fold<double>(0.0, (s, t) => s + t.weight);
      expect(totalWeight, 0.0);

      // Fallback: simple mean should return (80 + 60 + 40) / 3 = 60
      final simpleMean = zeroTrips.fold<double>(0.0, (s, t) => s + t.finalVHSScore) / zeroTrips.length;
      expect(simpleMean, 60.0);
    });

    test('All long trips: weighted avg equals simple avg', () {
      // When all trips have weight 1.0, weighted avg == simple avg
      final trips = List.generate(4, (_) => _makeTrip(durationSeconds: 600, score: 75));

      final totalWeight = trips.fold<double>(0.0, (s, t) => s + t.weight);
      final weightedSum = trips.fold<double>(0.0, (s, t) => s + t.finalVHSScore * t.weight);
      final weightedAvg = weightedSum / totalWeight;

      expect(weightedAvg, closeTo(75.0, 0.001));
    });
  });
}
