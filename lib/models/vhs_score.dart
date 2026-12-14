import 'package:flutter/foundation.dart';

/// Vehicle Health Score model holding overall score and factor breakdowns
@immutable
class VHSScore {
  final double overallScore;         // 0 - 100
  final double drivingFactorScore;   // 0 - 100
  final double vehicleFactorScore;   // 0 - 100
  final double? componentFactorScore; // 0 - 100, optional
  final String drivingClassification; // "Normal", "Aggressive", "Risky"
  final String vehicleClassification; // "Normal", "Needs Attention"
  final DateTime timestamp;

  const VHSScore({
    required this.overallScore,
    required this.drivingFactorScore,
    required this.vehicleFactorScore,
    this.componentFactorScore,
    required this.drivingClassification,
    required this.vehicleClassification,
    required this.timestamp,
  });

  factory VHSScore.initial() {
    return VHSScore(
      overallScore: 92.0,
      drivingFactorScore: 95.0,
      vehicleFactorScore: 89.0,
      componentFactorScore: 90.0,
      drivingClassification: 'Normal',
      vehicleClassification: 'Normal',
      timestamp: DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'overallScore': overallScore,
      'drivingFactorScore': drivingFactorScore,
      'vehicleFactorScore': vehicleFactorScore,
      'componentFactorScore': componentFactorScore,
      'drivingClassification': drivingClassification,
      'vehicleClassification': vehicleClassification,
      'timestamp': timestamp.toIso8601String(),
    };
  }

  factory VHSScore.fromJson(Map<String, dynamic> json) {
    return VHSScore(
      overallScore: (json['overallScore'] as num).toDouble(),
      drivingFactorScore: (json['drivingFactorScore'] as num).toDouble(),
      vehicleFactorScore: (json['vehicleFactorScore'] as num).toDouble(),
      componentFactorScore: json['componentFactorScore'] != null ? (json['componentFactorScore'] as num).toDouble() : null,
      drivingClassification: json['drivingClassification'] as String,
      vehicleClassification: json['vehicleClassification'] as String,
      timestamp: DateTime.parse(json['timestamp']),
    );
  }
}
