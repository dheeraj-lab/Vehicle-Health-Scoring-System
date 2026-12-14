import 'dart:math';
import 'package:flutter/material.dart';
import '../models/trip_record.dart';
import '../services/storage/trip_repository.dart';
import '../services/vhs/weekly_score_aggregator.dart';


/// Provider for trip history list and trip detail views
class HistoryProvider extends ChangeNotifier {
  final TripRepository tripRepository;
  List<TripRecord> _trips = [];
  bool _isLoading = false;
  TripRecord? _selectedTrip;

  HistoryProvider({required this.tripRepository}) {
    loadTrips();
  }

  List<TripRecord> get trips => _trips;
  bool get isLoading => _isLoading;
  TripRecord? get selectedTrip => _selectedTrip;

  /// Feature 6: Recency-weighted scoring (EMA)
  double get overallAverageScore {
    if (_trips.isEmpty) return 0.0;
    double ema = _trips.last.finalVHSScore;
    for (int i = _trips.length - 2; i >= 0; i--) {
      final trip = _trips[i];
      if (trip.weight > 0) {
        double effectiveAlpha = 0.15 * trip.weight;
        ema = effectiveAlpha * trip.finalVHSScore + (1 - effectiveAlpha) * ema;
      }
    }
    return ema;
  }

  /// Weekly BHS (Behavior Health Score) — last 7 days valid trips
  double? get weeklyBHS => WeeklyScoreAggregator.weeklyBHS(_trips);

  /// All-time VHS weighted average
  double? get allTimeVHS => WeeklyScoreAggregator.allTimeVHS(_trips);

  /// Score trend: improving / declining / stable
  ScoreTrend get scoreTrend => WeeklyScoreAggregator.computeTrend(_trips);

  /// Weekly stats
  double get weeklyDistanceKm => WeeklyScoreAggregator.weeklyDistanceKm(_trips);
  int get weeklyDriveTimeMinutes => WeeklyScoreAggregator.weeklyDriveTimeMinutes(_trips);
  int get weeklyTripCount => WeeklyScoreAggregator.tripsForCurrentWeek(_trips).length;


  /// Feature 3: Outlier/consistency flagging
  /// Compares trip against historical mean/std to detect statistically unusual "too good" trips.
  bool isOutlier(TripRecord trip) {
    if (_trips.length < 5) return false;
    final validTrips = _trips.where((t) => t.id != trip.id && t.weight > 0).toList();
    if (validTrips.length < 3) return false;
    
    final mean = validTrips.fold<double>(0.0, (s, t) => s + t.finalVHSScore) / validTrips.length;
    final variance = validTrips.fold<double>(0.0, (s, t) => s + pow(t.finalVHSScore - mean, 2)) / validTrips.length;
    final stdDev = sqrt(variance);
    
    // Flag if score is unusually high (e.g., trying to game a high score)
    return trip.finalVHSScore > (mean + 1.5 * stdDev) && trip.finalVHSScore > 85.0;
  }

  /// C2: Detected Home Region based on latest trip coordinates (mock clustering)
  String get detectedHomeRegion {
    if (_trips.isEmpty) return 'Unknown Region';
    // Simplified: check latest valid coordinates
    final tripWithCoords = _trips.cast<TripRecord?>().firstWhere((t) => t != null && t.startLat != null, orElse: () => null);
    if (tripWithCoords != null) {
      if (tripWithCoords.startLat! > 18.0 && tripWithCoords.startLat! < 20.0) return 'Coastal/Humid';
      if (tripWithCoords.startLat! > 25.0) return 'Hot/Arid';
    }
    return 'Moderate'; // default
  }

  /// C2: Environmental wear multiplier based on region
  double get environmentalMultiplier {
    final region = detectedHomeRegion;
    if (region == 'Coastal/Humid') return 1.15;
    if (region == 'Hot/Arid') return 1.10;
    return 1.0;
  }

  /// Simple flat mean — kept for comparison
  double get simpleMeanScore {
    if (_trips.isEmpty) return 0.0;
    return _trips.fold<double>(0.0, (sum, t) => sum + t.finalVHSScore) / _trips.length;
  }

  int get totalTripsCount => _trips.length;

  /// Total minutes driven across all trips
  double get totalMinutesDriven =>
      _trips.fold<double>(0.0, (sum, t) => sum + t.durationSeconds / 60.0);

  /// B1: Data-sufficiency confidence check
  bool get hasEnoughData => _trips.length >= 3 && totalMinutesDriven >= 20.0;

  String get confidenceMessage {
    if (hasEnoughData) return '';
    final tripsNeeded = _trips.length < 3 ? 3 - _trips.length : 0;
    final minsNeeded = totalMinutesDriven < 20 ? (20 - totalMinutesDriven).ceil() : 0;
    if (tripsNeeded > 0) {
      return 'Based on ${_trips.length} trip${_trips.length == 1 ? '' : 's'} — accuracy improves with more data';
    }
    return 'Based on ${totalMinutesDriven.toStringAsFixed(0)} min driven — ${minsNeeded}+ more mins needed';
  }

  /// B2: Estimated annual km (requires at least 7 days of data)
  String get estimatedAnnualKm {
    if (_trips.isEmpty) return 'Insufficient data';
    if (_trips.length < 3) return 'Insufficient data';
    // Span from oldest to newest trip
    final oldest = _trips.last.startTime;
    final newest = _trips.first.endTime;
    final spanDays = newest.difference(oldest).inDays;
    if (spanDays < 1) return 'Insufficient data';
    final totalKm = _trips.fold<double>(0.0, (s, t) => s + t.distanceKm);
    final dailyKm = totalKm / spanDays;
    final annualKm = (dailyKm * 365).round();
    return '~${_formatKm(annualKm)} km/year';
  }

  String _formatKm(int km) {
    if (km >= 1000) {
      return '${(km / 1000).toStringAsFixed(1)}k';
    }
    return km.toString();
  }

  Future<void> loadTrips() async {
    _isLoading = true;
    notifyListeners();
    _trips = await tripRepository.getAllTrips();
    _isLoading = false;
    notifyListeners();
  }

  void selectTrip(TripRecord trip) {
    _selectedTrip = trip;
    notifyListeners();
  }

  Future<void> deleteTrip(String id) async {
    await tripRepository.deleteTrip(id);
    if (_selectedTrip?.id == id) _selectedTrip = null;
    await loadTrips();
  }

  Future<void> clearAll() async {
    await tripRepository.clearAll();
    _trips = [];
    _selectedTrip = null;
    notifyListeners();
  }
}
