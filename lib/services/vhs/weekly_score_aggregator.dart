import '../../models/trip_record.dart';

/// Weekly and all-time score aggregation for BHS / VHS
class WeeklyScoreAggregator {
  /// Get valid trips within the last 7 days
  static List<TripRecord> tripsForCurrentWeek(List<TripRecord> allTrips) {
    final cutoff = DateTime.now().subtract(const Duration(days: 7));
    return allTrips
        .where((t) => !t.isRejected && t.startTime.isAfter(cutoff))
        .toList();
  }

  /// Compute weighted average BHS for current week
  /// Weight = trip duration in minutes / 60, capped at 1.0
  static double? weeklyBHS(List<TripRecord> allTrips) {
    final weekTrips = tripsForCurrentWeek(allTrips);
    if (weekTrips.isEmpty) return null;

    double weightedSum = 0.0;
    double totalWeight = 0.0;
    for (final trip in weekTrips) {
      final w = trip.weight;
      weightedSum += trip.bhsScore * w;
      totalWeight += w;
    }
    if (totalWeight == 0) return null;
    return (weightedSum / totalWeight).clamp(0.0, 100.0);
  }

  /// Compute weighted average VHS across all valid trips (all-time)
  static double? allTimeVHS(List<TripRecord> allTrips) {
    final valid = allTrips.where((t) => !t.isRejected).toList();
    if (valid.isEmpty) return null;

    double weightedSum = 0.0;
    double totalWeight = 0.0;
    for (final trip in valid) {
      final w = trip.weight;
      weightedSum += trip.finalVHSScore * w;
      totalWeight += w;
    }
    if (totalWeight == 0) return null;
    return (weightedSum / totalWeight).clamp(0.0, 100.0);
  }

  /// Determine if score trend is improving, declining, or stable
  /// Compares last 3 trips vs 3 trips before that
  static ScoreTrend computeTrend(List<TripRecord> allTrips) {
    final valid = allTrips.where((t) => !t.isRejected).toList()
      ..sort((a, b) => b.startTime.compareTo(a.startTime));

    if (valid.length < 4) return ScoreTrend.stable;

    final recent = valid.take(3).map((t) => t.finalVHSScore).toList();
    final older = valid.skip(3).take(3).map((t) => t.finalVHSScore).toList();

    final avgRecent = recent.reduce((a, b) => a + b) / recent.length;
    final avgOlder = older.reduce((a, b) => a + b) / older.length;

    final delta = avgRecent - avgOlder;
    if (delta > 2.5) return ScoreTrend.improving;
    if (delta < -2.5) return ScoreTrend.declining;
    return ScoreTrend.stable;
  }

  /// Total distance driven in current week (km)
  static double weeklyDistanceKm(List<TripRecord> allTrips) {
    return tripsForCurrentWeek(allTrips)
        .fold(0.0, (sum, t) => sum + t.distanceKm);
  }

  /// Total drive time in current week (minutes)
  static int weeklyDriveTimeMinutes(List<TripRecord> allTrips) {
    return tripsForCurrentWeek(allTrips)
        .fold(0, (sum, t) => sum + t.durationSeconds ~/ 60);
  }
}

enum ScoreTrend { improving, declining, stable }

extension ScoreTrendLabel on ScoreTrend {
  String get label {
    switch (this) {
      case ScoreTrend.improving:
        return '↑ Improving';
      case ScoreTrend.declining:
        return '↓ Declining';
      case ScoreTrend.stable:
        return '→ Stable';
    }
  }

  String get emoji {
    switch (this) {
      case ScoreTrend.improving:
        return '📈';
      case ScoreTrend.declining:
        return '📉';
      case ScoreTrend.stable:
        return '📊';
    }
  }
}
