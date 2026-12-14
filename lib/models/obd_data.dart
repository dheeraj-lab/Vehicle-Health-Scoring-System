import 'package:flutter/foundation.dart';

/// Data class representing engine & ECU telemetry read from ELM327 OBD-II
@immutable
class OBDData {
  final double rpm;             // PID 01 0C: Engine speed in RPM
  final double coolantTemp;     // PID 01 05: Coolant temperature in °C
  final double engineLoad;      // PID 01 04: Calculated engine load (0 - 100%)
  final double throttlePos;     // PID 01 11: Throttle position percentage (0 - 100%)
  final double vehicleSpeed;    // PID 01 0D: Vehicle speed from ECU in km/h
  final double intakeAirTemp;   // PID 01 0F: Intake air temp in °C
  final double shortTermFuelTrim; // PID 01 06: STFT Bank 1 (-100% to +99%)
  final double mafRate;         // PID 01 10: Mass Air Flow (g/s)
  final double batteryVoltage;  // ATRV / PID 01 42: Battery/Alternator voltage (V)
  final double distanceSinceCodesClearedKm; // PID 01 31: Anti-cheat cleared-DTC distance

  // Legacy / Extended pressure channels (0.0 when not supported by consumer ECU)
  final double fuelPressure;
  final double lubOilPressure;
  final double coolantPressure;
  final double lubOilTemp;

  final List<String> faultCodes; // Mode 03 / Mode 07 Active + Pending DTCs
  final DateTime timestamp;
  final bool isSimulated;

  const OBDData({
    required this.rpm,
    required this.coolantTemp,
    this.engineLoad = 22.0,
    required this.fuelPressure,
    required this.vehicleSpeed,
    required this.throttlePos,
    this.intakeAirTemp = 34.0,
    this.shortTermFuelTrim = 0.0,
    this.mafRate = 2.4,
    this.batteryVoltage = 13.8,
    this.distanceSinceCodesClearedKm = 2500.0,
    required this.lubOilPressure,
    required this.coolantPressure,
    required this.lubOilTemp,
    required this.faultCodes,
    required this.timestamp,
    this.isSimulated = false,
  });

  /// Estimate instantaneous fuel efficiency (km/l) from Speed & MAF (or Load+RPM+CC)
  double estimateInstantMileageKmpl({int engineCC = 1200, String fuelType = 'petrol'}) {
    if (fuelType == 'electric') return 0.0;
    if (vehicleSpeed < 5.0 || rpm < 300) return 0.0;

    // Stoichiometric air-fuel ratio & fuel density (g/L)
    final double afr = fuelType == 'diesel' ? 14.5 : (fuelType == 'cng' ? 17.2 : 14.7);
    final double density = fuelType == 'diesel' ? 835.0 : 745.0;

    // Effective MAF (g/s): use real MAF if >0.3, else volumetric estimate from RPM, CC & Engine Load
    final double effectiveMaf = mafRate > 0.3
        ? mafRate
        : ((rpm / 60.0) * (engineCC / 2000.0) * (engineLoad / 100.0) * 1.18).clamp(0.4, 65.0);

    final double fuelLitersPerHour = (effectiveMaf * 3600.0) / (afr * density);
    if (fuelLitersPerHour <= 0.05) return 0.0;
    return (vehicleSpeed / fuelLitersPerHour).clamp(2.0, 65.0);
  }

  /// Detects potential clutch slip (high RPM + high throttle/load at disproportionately low speed in gear)
  bool get hasClutchSlipSignature =>
      vehicleSpeed > 18.0 && vehicleSpeed < 55.0 && rpm > 3600.0 && throttlePos > 45.0 && (rpm / (vehicleSpeed + 1.0)) > 115.0;

  /// Detects if Check Engine codes were suspiciously cleared very recently (< 35 km ago)
  bool get codesRecentlyClearedSuspicious => distanceSinceCodesClearedKm > 0 && distanceSinceCodesClearedKm < 35.0;

  factory OBDData.initial() {
    return OBDData(
      rpm: 0.0,
      coolantTemp: 35.0,
      engineLoad: 0.0,
      fuelPressure: 0.0,
      vehicleSpeed: 0.0,
      throttlePos: 0.0,
      intakeAirTemp: 32.0,
      shortTermFuelTrim: 0.0,
      mafRate: 0.0,
      batteryVoltage: 12.6,
      distanceSinceCodesClearedKm: 1200.0,
      lubOilPressure: 0.0,
      coolantPressure: 0.0,
      lubOilTemp: 35.0,
      faultCodes: const [],
      timestamp: DateTime.now(),
      isSimulated: false,
    );
  }

  OBDData copyWith({
    double? rpm,
    double? coolantTemp,
    double? engineLoad,
    double? fuelPressure,
    double? vehicleSpeed,
    double? throttlePos,
    double? intakeAirTemp,
    double? shortTermFuelTrim,
    double? mafRate,
    double? batteryVoltage,
    double? distanceSinceCodesClearedKm,
    double? lubOilPressure,
    double? coolantPressure,
    double? lubOilTemp,
    List<String>? faultCodes,
    DateTime? timestamp,
    bool? isSimulated,
  }) {
    return OBDData(
      rpm: rpm ?? this.rpm,
      coolantTemp: coolantTemp ?? this.coolantTemp,
      engineLoad: engineLoad ?? this.engineLoad,
      fuelPressure: fuelPressure ?? this.fuelPressure,
      vehicleSpeed: vehicleSpeed ?? this.vehicleSpeed,
      throttlePos: throttlePos ?? this.throttlePos,
      intakeAirTemp: intakeAirTemp ?? this.intakeAirTemp,
      shortTermFuelTrim: shortTermFuelTrim ?? this.shortTermFuelTrim,
      mafRate: mafRate ?? this.mafRate,
      batteryVoltage: batteryVoltage ?? this.batteryVoltage,
      distanceSinceCodesClearedKm: distanceSinceCodesClearedKm ?? this.distanceSinceCodesClearedKm,
      lubOilPressure: lubOilPressure ?? this.lubOilPressure,
      coolantPressure: coolantPressure ?? this.coolantPressure,
      lubOilTemp: lubOilTemp ?? this.lubOilTemp,
      faultCodes: faultCodes ?? this.faultCodes,
      timestamp: timestamp ?? this.timestamp,
      isSimulated: isSimulated ?? this.isSimulated,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'rpm': rpm,
      'coolantTemp': coolantTemp,
      'engineLoad': engineLoad,
      'fuelPressure': fuelPressure,
      'vehicleSpeed': vehicleSpeed,
      'throttlePos': throttlePos,
      'intakeAirTemp': intakeAirTemp,
      'shortTermFuelTrim': shortTermFuelTrim,
      'mafRate': mafRate,
      'batteryVoltage': batteryVoltage,
      'distanceSinceCodesClearedKm': distanceSinceCodesClearedKm,
      'lubOilPressure': lubOilPressure,
      'coolantPressure': coolantPressure,
      'lubOilTemp': lubOilTemp,
      'faultCodes': faultCodes,
      'timestamp': timestamp.toIso8601String(),
      'isSimulated': isSimulated,
    };
  }

  factory OBDData.fromJson(Map<String, dynamic> json) {
    return OBDData(
      rpm: (json['rpm'] as num).toDouble(),
      coolantTemp: (json['coolantTemp'] as num).toDouble(),
      engineLoad: (json['engineLoad'] as num?)?.toDouble() ?? 22.0,
      fuelPressure: (json['fuelPressure'] as num?)?.toDouble() ?? 0.0,
      vehicleSpeed: (json['vehicleSpeed'] as num).toDouble(),
      throttlePos: (json['throttlePos'] as num).toDouble(),
      intakeAirTemp: (json['intakeAirTemp'] as num?)?.toDouble() ?? 34.0,
      shortTermFuelTrim: (json['shortTermFuelTrim'] as num?)?.toDouble() ?? 0.0,
      mafRate: (json['mafRate'] as num?)?.toDouble() ?? 0.0,
      batteryVoltage: (json['batteryVoltage'] as num?)?.toDouble() ?? 13.8,
      distanceSinceCodesClearedKm: (json['distanceSinceCodesClearedKm'] as num?)?.toDouble() ?? 1200.0,
      lubOilPressure: (json['lubOilPressure'] as num?)?.toDouble() ?? 0.0,
      coolantPressure: (json['coolantPressure'] as num?)?.toDouble() ?? 0.0,
      lubOilTemp: (json['lubOilTemp'] as num?)?.toDouble() ?? 0.0,
      faultCodes: List<String>.from(json['faultCodes'] ?? []),
      timestamp: DateTime.parse(json['timestamp']),
      isSimulated: json['isSimulated'] ?? false,
    );
  }
}
