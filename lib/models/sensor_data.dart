import 'package:flutter/foundation.dart';
import 'dart:math';

/// Data class representing physical smartphone sensors (accelerometer, gyroscope, GPS)
@immutable
class SensorData {
  final double accelX;     // Accelerometer X (m/s²)
  final double accelY;     // Accelerometer Y (m/s²)
  final double accelZ;     // Accelerometer Z (m/s²)
  final double gyroX;      // Gyroscope X (rad/s)
  final double gyroY;      // Gyroscope Y (rad/s)
  final double gyroZ;      // Gyroscope Z (rad/s)
  final double gpsSpeed;   // GPS speed in km/h
  final double latitude;   // GPS Latitude
  final double longitude;  // GPS Longitude
  final DateTime timestamp;

  const SensorData({
    required this.accelX,
    required this.accelY,
    required this.accelZ,
    required this.gyroX,
    required this.gyroY,
    required this.gyroZ,
    required this.gpsSpeed,
    required this.latitude,
    required this.longitude,
    required this.timestamp,
  });

  /// Total acceleration G-Force magnitude
  double get totalGForce {
    final magnitude = sqrt(accelX * accelX + accelY * accelY + accelZ * accelZ);
    return magnitude / 9.81; // Convert m/s² to G
  }

  factory SensorData.initial() {
    return SensorData(
      accelX: 0.0,
      accelY: 0.0,
      accelZ: 9.81,
      gyroX: 0.0,
      gyroY: 0.0,
      gyroZ: 0.0,
      gpsSpeed: 0.0,
      latitude: 0.0,
      longitude: 0.0,
      timestamp: DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'accelX': accelX,
      'accelY': accelY,
      'accelZ': accelZ,
      'gyroX': gyroX,
      'gyroY': gyroY,
      'gyroZ': gyroZ,
      'gpsSpeed': gpsSpeed,
      'latitude': latitude,
      'longitude': longitude,
      'timestamp': timestamp.toIso8601String(),
    };
  }

  factory SensorData.fromJson(Map<String, dynamic> json) {
    return SensorData(
      accelX: (json['accelX'] as num).toDouble(),
      accelY: (json['accelY'] as num).toDouble(),
      accelZ: (json['accelZ'] as num).toDouble(),
      gyroX: (json['gyroX'] as num).toDouble(),
      gyroY: (json['gyroY'] as num).toDouble(),
      gyroZ: (json['gyroZ'] as num).toDouble(),
      gpsSpeed: (json['gpsSpeed'] as num).toDouble(),
      latitude: (json['latitude'] as num).toDouble(),
      longitude: (json['longitude'] as num).toDouble(),
      timestamp: DateTime.parse(json['timestamp']),
    );
  }

  SensorData copyWith({
    double? accelX,
    double? accelY,
    double? accelZ,
    double? gyroX,
    double? gyroY,
    double? gyroZ,
    double? gpsSpeed,
    double? latitude,
    double? longitude,
    DateTime? timestamp,
  }) {
    return SensorData(
      accelX: accelX ?? this.accelX,
      accelY: accelY ?? this.accelY,
      accelZ: accelZ ?? this.accelZ,
      gyroX: gyroX ?? this.gyroX,
      gyroY: gyroY ?? this.gyroY,
      gyroZ: gyroZ ?? this.gyroZ,
      gpsSpeed: gpsSpeed ?? this.gpsSpeed,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      timestamp: timestamp ?? this.timestamp,
    );
  }
}
