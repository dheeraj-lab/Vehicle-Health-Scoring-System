import 'package:flutter/foundation.dart';

/// Timeline data point for trip score evolution
class ScoreTimelinePoint {
  final int elapsedSeconds;
  final double score;

  const ScoreTimelinePoint({
    required this.elapsedSeconds,
    required this.score,
  });

  Map<String, dynamic> toJson() => {
        'elapsedSeconds': elapsedSeconds,
        'score': score,
      };

  factory ScoreTimelinePoint.fromJson(Map<String, dynamic> json) =>
      ScoreTimelinePoint(
        elapsedSeconds: json['elapsedSeconds'] as int,
        score: (json['score'] as num).toDouble(),
      );
}

/// Model representing a saved trip session
@immutable
class TripRecord {
  final String id;
  final DateTime startTime;
  final DateTime endTime;
  final int durationSeconds;
  final double distanceKm;
  final double finalVHSScore;
  final double bhsScore;          // Behavior Health Score (driving only)
  final double avgDrivingScore;
  final double avgVehicleScore;
  final String primaryDrivingClass;
  final String primaryVehicleClass;
  final double maxRpm;
  final double maxGForce;
  final List<String> detectedFaults;
  final List<ScoreTimelinePoint> scoreTimeline;
  final bool isSimulated;
  final String obdMode; // 'liveObd' | 'obdUnavailable'
  final double? startLat;
  final double? startLng;
  final double? endLat;
  final double? endLng;
  final bool isRejected;
  final String rejectionReason;   // Why this trip was rejected (empty if valid)
  final String vehicleId;         // Brand+Model+Variant for identification
  final double vibrationScore;    // 0-100 vibration health
  final int harshBrakingCount;
  final int harshAccelCount;
  final int sharpCornerCount;
  final String vibrationLevel;    // Low | Medium | High (dominant during trip)

  const TripRecord({
    required this.id,
    required this.startTime,
    required this.endTime,
    required this.durationSeconds,
    required this.distanceKm,
    required this.finalVHSScore,
    this.bhsScore = 0.0,
    required this.avgDrivingScore,
    required this.avgVehicleScore,
    required this.primaryDrivingClass,
    required this.primaryVehicleClass,
    required this.maxRpm,
    required this.maxGForce,
    required this.detectedFaults,
    required this.scoreTimeline,
    this.isSimulated = false,
    this.obdMode = 'liveObd',
    this.startLat,
    this.startLng,
    this.endLat,
    this.endLng,
    this.isRejected = false,
    this.rejectionReason = '',
    this.vehicleId = '',
    this.vibrationScore = 100.0,
    this.harshBrakingCount = 0,
    this.harshAccelCount = 0,
    this.sharpCornerCount = 0,
    this.vibrationLevel = 'Low',
  });

  String get formattedDuration {
    final minutes = durationSeconds ~/ 60;
    final seconds = durationSeconds % 60;
    return '${minutes}m ${seconds}s';
  }

  /// Minimum valid trip = 2 minutes (120 seconds)
  static const int minValidDurationSeconds = 120;

  /// Anti-gaming weight: trips < 5 min get partial credit, 5+ min get full weight 1.0
  /// Rejected trips get 0 weight.
  double get weight {
    if (isRejected) return 0.0;
    final durationMinutes = durationSeconds / 60.0;
    return (durationMinutes / 5.0).clamp(0.0, 1.0);
  }

  /// Whether this trip has low confidence (weight < 0.3)
  bool get isLowConfidence => weight < 0.3;

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'startTime': startTime.toIso8601String(),
      'endTime': endTime.toIso8601String(),
      'durationSeconds': durationSeconds,
      'distanceKm': distanceKm,
      'finalVHSScore': finalVHSScore,
      'bhsScore': bhsScore,
      'avgDrivingScore': avgDrivingScore,
      'avgVehicleScore': avgVehicleScore,
      'primaryDrivingClass': primaryDrivingClass,
      'primaryVehicleClass': primaryVehicleClass,
      'maxRpm': maxRpm,
      'maxGForce': maxGForce,
      'detectedFaults': detectedFaults,
      'scoreTimeline': scoreTimeline.map((p) => p.toJson()).toList(),
      'isSimulated': isSimulated,
      'obdMode': obdMode,
      'startLat': startLat,
      'startLng': startLng,
      'endLat': endLat,
      'endLng': endLng,
      'isRejected': isRejected,
      'rejectionReason': rejectionReason,
      'vehicleId': vehicleId,
      'vibrationScore': vibrationScore,
      'harshBrakingCount': harshBrakingCount,
      'harshAccelCount': harshAccelCount,
      'sharpCornerCount': sharpCornerCount,
      'vibrationLevel': vibrationLevel,
    };
  }

  factory TripRecord.fromJson(Map<String, dynamic> json) {
    return TripRecord(
      id: json['id'] as String,
      startTime: DateTime.parse(json['startTime']),
      endTime: DateTime.parse(json['endTime']),
      durationSeconds: json['durationSeconds'] as int,
      distanceKm: (json['distanceKm'] as num).toDouble(),
      finalVHSScore: (json['finalVHSScore'] as num).toDouble(),
      bhsScore: (json['bhsScore'] as num? ?? 0.0).toDouble(),
      avgDrivingScore: (json['avgDrivingScore'] as num).toDouble(),
      avgVehicleScore: (json['avgVehicleScore'] as num).toDouble(),
      primaryDrivingClass: json['primaryDrivingClass'] as String,
      primaryVehicleClass: json['primaryVehicleClass'] as String,
      maxRpm: (json['maxRpm'] as num).toDouble(),
      maxGForce: (json['maxGForce'] as num).toDouble(),
      detectedFaults: List<String>.from(json['detectedFaults'] ?? []),
      scoreTimeline: (json['scoreTimeline'] as List? ?? [])
          .map((item) => ScoreTimelinePoint.fromJson(item))
          .toList(),
      isSimulated: json['isSimulated'] ?? false,
      obdMode: json['obdMode'] as String? ?? 'liveObd',
      startLat: json['startLat'] as double?,
      startLng: json['startLng'] as double?,
      endLat: json['endLat'] as double?,
      endLng: json['endLng'] as double?,
      isRejected: json['isRejected'] ?? false,
      rejectionReason: json['rejectionReason'] as String? ?? '',
      vehicleId: json['vehicleId'] as String? ?? '',
      vibrationScore: (json['vibrationScore'] as num? ?? 100.0).toDouble(),
      harshBrakingCount: json['harshBrakingCount'] as int? ?? 0,
      harshAccelCount: json['harshAccelCount'] as int? ?? 0,
      sharpCornerCount: json['sharpCornerCount'] as int? ?? 0,
      vibrationLevel: json['vibrationLevel'] as String? ?? 'Low',
    );
  }
}
