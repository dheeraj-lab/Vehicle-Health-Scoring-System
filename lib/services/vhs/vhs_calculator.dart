import 'dart:math';
import '../../models/vehicle_profile.dart';
import '../../models/obd_data.dart';
import '../ml/ml_inference_service.dart';

/// Subsystem-level mechanical wear & health breakdown showing exact cause-and-effect
/// from OBD telemetry, Driving Behavior, Odometer intensity, and Physical Inspection.
class SubsystemHealthReport {
  final double engineAndCoolingHealth; // 0-100
  final double clutchAndGearboxHealth; // 0-100
  final double brakesAndTyresHealth;   // 0-100
  final double suspensionAndMountsHealth; // 0-100
  final double bodyAndStructureHealth; // 0-100
  final double cabinAndElectricalsHealth; // 0-100
  final double mileageEfficiencyRatio; // Actual vs OEM Claimed (e.g. 0.92 = 92% of ARAI)
  final List<String> findings; // Specific diagnostic insights

  const SubsystemHealthReport({
    required this.engineAndCoolingHealth,
    required this.clutchAndGearboxHealth,
    required this.brakesAndTyresHealth,
    required this.suspensionAndMountsHealth,
    required this.bodyAndStructureHealth,
    required this.cabinAndElectricalsHealth,
    required this.mileageEfficiencyRatio,
    required this.findings,
  });
}

/// Complete transparent INR Resale Valuation Report anchored to exact vehicle OEM/Purchase price
class DetailedValuationReport {
  final double anchorNewPriceInr;
  final double exactAgeYears;
  final double standardAgeDepreciatedInr;
  final double mintConditionBenchmarkInr;

  // Itemized INR adjustments (+ bonus / - deduction)
  final double odometerAdjustmentInr;
  final double ownershipAdjustmentInr;
  final double engineObdAdjustmentInr;
  final double structuralAdjustmentInr;
  final double exteriorPaintAdjustmentInr;
  final double interiorCabinAdjustmentInr;
  final double tyresBatteryServiceAdjustmentInr;
  final double drivingCareAdjustmentInr;

  final double fairPrivateResaleInr;
  final double dealerTradeInInr;
  final double vhsScoreUsed;

  const DetailedValuationReport({
    required this.anchorNewPriceInr,
    required this.exactAgeYears,
    required this.standardAgeDepreciatedInr,
    required this.mintConditionBenchmarkInr,
    required this.odometerAdjustmentInr,
    required this.ownershipAdjustmentInr,
    required this.engineObdAdjustmentInr,
    required this.structuralAdjustmentInr,
    required this.exteriorPaintAdjustmentInr,
    required this.interiorCabinAdjustmentInr,
    required this.tyresBatteryServiceAdjustmentInr,
    required this.drivingCareAdjustmentInr,
    required this.fairPrivateResaleInr,
    required this.dealerTradeInInr,
    required this.vhsScoreUsed,
  });
}

/// Production 8-Factor Vehicle Health Score (VHS) & Indian Market Valuation Engine.
///
/// Works seamlessly at ANY stage of vehicle life (New, 3 months old, 3 years old, or 10+ years old):
///   1. Engine & OBD ML Health        (28%)
///   2. Driving Behavior & Wear ML    (18%)
///   3. Mileage vs OEM Claimed Ratio  (10%)
///   4. Structural & Chassis Integrity(14%)
///   5. Exterior Dent & Paint Zones   (10%)
///   6. Interior Cabin, Seats & AC    (8%)
///   7. Tyres, Battery & Service      (7%)
///   8. Vibration & Engine Mounts     (5%)
class VHSCalculator {
  // ── 8-Factor Weights (Sum = 1.00) ──
  static const double _wObdEngine = 0.28;
  static const double _wDriving = 0.18;
  static const double _wMileageEff = 0.10;
  static const double _wStructural = 0.14;
  static const double _wExterior = 0.10;
  static const double _wInterior = 0.08;
  static const double _wComponent = 0.07;
  static const double _wVibration = 0.05;

  // ── Stored Factor Scores (0-100) ──
  double vehicleAgeScore = 100.0;
  double mileageScore = 100.0;
  double obdHealthScore = 100.0;
  double _rawDrivingScore = 90.0;
  double drivingBehaviorScore = 90.0;
  double mileageEfficiencyScore = 92.0;
  double structuralScore = 100.0;
  double exteriorScore = 100.0;
  double interiorScore = 100.0;
  double componentWearScore = 100.0;
  double vibrationScore = 100.0;

  // ── Age-Adaptive Multi-Modal Fusion & Anti-Gaming State ──
  int liveDrivingWeightPct = 18;
  String? historicalWearAlert;
  double _directTamperingPenalty = 0.0;

  /// Factor – Vehicle Age Score (0-100) using exact fractional age
  double computeAgeScore(VehicleProfile profile) {
    final age = profile.exactAgeYears;
    vehicleAgeScore = (100.0 - age * 4.2).clamp(35.0, 100.0);
    return vehicleAgeScore;
  }

  /// Factor – Odometer Usage Intensity Score (0-100)
  /// Compares km/year against healthy Indian baseline (11,000 km/yr car, 8,000 km/yr 2W)
  double computeMileageScore(VehicleProfile profile) {
    final totalPenalty = (profile.currentOdometerKm / 1000.0) * 0.75;
    final expectedAnnual = profile.isTwoWheeler ? 8000.0 : 11000.0;
    final intensityRatio = profile.avgKmPerYear / expectedAnnual;
    double intensityPenalty = 0.0;
    if (intensityRatio > 1.35) {
      intensityPenalty = ((intensityRatio - 1.35) * 18.0).clamp(0.0, 22.0);
    }
    mileageScore = (100.0 - totalPenalty - intensityPenalty).clamp(30.0, 100.0);
    return mileageScore;
  }

  /// Factor 1 – OBD & ML Engine Health Score (0-100)
  double computeOBDScore({
    required OBDData obdData,
    required VehicleProfile profile,
    VehicleMLResult? mlResult,
  }) {
    double score = mlResult != null ? mlResult.continuousScore : 94.0;

    // Active DTC fault codes penalty (-14 first code, -9 subsequent, max -45)
    if (obdData.faultCodes.isNotEmpty) {
      final faultPenalty = (14.0 + (obdData.faultCodes.length - 1) * 9.0).clamp(14.0, 45.0);
      score -= faultPenalty;
    }

    // Anti-cheat: codes cleared suspiciously recently (<35 km ago)
    if (obdData.codesRecentlyClearedSuspicious) {
      score -= 8.0;
    }

    // Coolant thermal health (Optimal warm operating window: 78-98°C)
    if (obdData.coolantTemp >= 106) {
      score -= 22.0; // Severe overheating
    } else if (obdData.coolantTemp >= 101) {
      score -= 10.0;
    } else if (obdData.rpm > 2800 && obdData.coolantTemp < 55) {
      score -= 8.0; // Cold engine high-RPM revving stress!
    }

    // Rated Max RPM ratio (uses exact OEM redline from OemDatabase!)
    final maxRpm = profile.maxRpm > 0 ? profile.maxRpm.toDouble() : _maxExpectedRpm(profile);
    final rpmRatio = obdData.rpm / maxRpm;
    if (rpmRatio > 0.90) {
      score -= 10.0;
    } else if (rpmRatio > 0.78) {
      score -= 4.0;
    }

    // Short-Term Fuel Trim anomaly (Injector clog / vacuum leak / O2 drift)
    if (obdData.shortTermFuelTrim.abs() > 18.0) {
      score -= 12.0;
    } else if (obdData.shortTermFuelTrim.abs() > 11.0) {
      score -= 5.0;
    }

    // Battery / Alternator health while engine running (Normal: 13.4V - 14.6V)
    if (obdData.rpm > 500 && (obdData.batteryVoltage < 12.7 || obdData.batteryVoltage > 15.0)) {
      score -= 8.0;
    }

    // Clutch slip signature penalty
    if (obdData.hasClutchSlipSignature) {
      score -= 12.0;
    }

    // Optional oil pressure check if hardware reports it (>0.1 bar)
    if (obdData.lubOilPressure > 0.1 && obdData.lubOilPressure < 1.4) {
      score -= 12.0;
    }

    obdHealthScore = score.clamp(5.0, 100.0);
    return obdHealthScore;
  }

  /// Factor 2 – Driving Behavior Score with Mid-Life Bayesian Calibration
  /// If user onboarded mid-life and has few trips, blends observed driving behavior
  /// with historical usage care inferred from service history & annual km intensity.
  double setDrivingScore(double liveOrTripScore, {DrivingMLResult? mlResult, VehicleProfile? profile, int tripCount = 5}) {
    double rawBehavior = liveOrTripScore;
    if (mlResult != null) {
      // Fuse physics event analyzer (55%) + 14-feature Random Forest ML ensemble (45%)
      rawBehavior = (liveOrTripScore * 0.55) + (mlResult.continuousScore * 0.45);
    }

    if (profile != null && tripCount < 5) {
      // Mid-life prior based on service discipline, accident history & annual km intensity
      double prior = 84.0;
      if (profile.serviceHistory == 'authorized') prior += 6.0;
      if (profile.serviceHistory == 'irregular') prior -= 12.0;
      if (profile.accidentHistory == 'minor') prior -= 7.0;
      if (profile.accidentHistory == 'major') prior -= 18.0;
      if (profile.avgKmPerYear > 20000) prior -= 6.0;
      prior = prior.clamp(40.0, 95.0);

      final confidence = (tripCount / 5.0).clamp(0.25, 1.0);
      rawBehavior = (rawBehavior * confidence) + (prior * (1.0 - confidence));
    }

    _rawDrivingScore = rawBehavior.clamp(10.0, 100.0);
    drivingBehaviorScore = _rawDrivingScore;
    return drivingBehaviorScore;
  }

  /// Factor 3 – Real Mileage vs OEM Claimed ARAI Baseline (0-100)
  /// Note: Real-world Indian mixed traffic averages ~82% of ARAI lab claim when healthy!
  double computeMileageEfficiencyScore(VehicleProfile profile, {OBDData? liveObd}) {
    if (profile.fuelType == 'electric' || profile.oemMileage <= 0) {
      mileageEfficiencyScore = 94.0;
      return mileageEfficiencyScore;
    }

    double actualKmpl = profile.observedMileageKmpl;
    if (liveObd != null) {
      final est = liveObd.estimateInstantMileageKmpl(
        engineCC: profile.engineCC,
        fuelType: profile.fuelType,
      );
      // Guard against unrealistic default-MAF instant readings (>35 km/l or >135% OEM) overriding known observed mileage
      final bool isRealisticEst = est > 2.0 &&
          est <= 35.0 &&
          (profile.oemMileage <= 0 || est <= profile.oemMileage * 1.35);
      if (isRealisticEst) {
        actualKmpl = actualKmpl > 0 ? (actualKmpl * 0.7 + est * 0.3) : est;
      }
    }

    if (actualKmpl <= 0) {
      // Uncalibrated mid-life fallback inferred from age & service discipline
      final base = profile.serviceHistory == 'irregular' ? 76.0 : 88.0;
      mileageEfficiencyScore = (base - profile.exactAgeYears * 1.2).clamp(55.0, 94.0);
      return mileageEfficiencyScore;
    }

    // Healthy real-world target = 82% of ARAI lab claim
    final healthyRealTarget = profile.oemMileage * 0.82;
    final ratio = actualKmpl / healthyRealTarget;
    if (ratio >= 0.98) {
      mileageEfficiencyScore = (94.0 + (ratio - 0.98) * 30.0).clamp(94.0, 100.0);
    } else if (ratio >= 0.80) {
      mileageEfficiencyScore = 72.0 + ((ratio - 0.80) / 0.18) * 22.0;
    } else {
      mileageEfficiencyScore = (ratio * 85.0).clamp(25.0, 72.0);
    }
    return mileageEfficiencyScore;
  }

  /// Factor 4 – Structural & Chassis Integrity Score (0-100)
  double computeStructuralScore(VehicleProfile profile) {
    double s = 100.0;
    if (profile.structuralStatus == 'minor_repair') s -= 28.0;
    if (profile.structuralStatus == 'major_damage') s -= 60.0;
    if (profile.floodOrRustDamage) s -= 40.0;
    if (profile.accidentHistory == 'minor') s -= 8.0;
    if (profile.accidentHistory == 'major') s -= 25.0;
    structuralScore = s.clamp(10.0, 100.0);
    return structuralScore;
  }

  /// Factor 5 – Exterior Dent, Scratch & Paint Originality Score (0-100)
  double computeExteriorScore(VehicleProfile profile) {
    if (profile.exteriorZones.isEmpty) {
      exteriorScore = 95.0;
      return exteriorScore;
    }
    double sum = 0.0;
    for (final state in profile.exteriorZones.values) {
      switch (state) {
        case 'original':
          sum += 100.0;
          break;
        case 'scratch':
          sum += 84.0;
          break;
        case 'dent':
          sum += 68.0;
          break;
        case 'repainted':
          sum += 62.0;
          break;
        case 'replaced':
          sum += 42.0;
          break;
        default:
          sum += 90.0;
      }
    }
    double avg = sum / profile.exteriorZones.length;
    if (profile.glassCondition == 'chipped') avg -= 5.0;
    if (profile.glassCondition == 'cracked') avg -= 14.0;
    exteriorScore = avg.clamp(20.0, 100.0);
    return exteriorScore;
  }

  /// Factor 6 – Interior Cabin, Seats (Torn/Clean), Dashboard & AC Score (0-100)
  double computeInteriorScore(VehicleProfile profile) {
    double s = 100.0;
    // Seats / Upholstery
    if (profile.seatCondition == 'normal_wear') s -= 7.0;
    if (profile.seatCondition == 'stained') s -= 16.0;
    if (profile.seatCondition == 'torn') s -= 28.0;

    // Dashboard & Trim
    if (profile.dashboardTrimCondition == 'scratched') s -= 6.0;
    if (profile.dashboardTrimCondition == 'cracked') s -= 15.0;

    // AC Cooling (cars only)
    if (!profile.isTwoWheeler) {
      if (profile.acCondition == 'weak') s -= 14.0;
      if (profile.acCondition == 'not_working') s -= 28.0;
    }

    // Electricals / Power windows / Infotainment / Warning lamps
    if (profile.electricalsCondition == 'minor_fault') s -= 10.0;
    if (profile.electricalsCondition == 'major_fault') s -= 24.0;

    interiorScore = s.clamp(15.0, 100.0);
    return interiorScore;
  }

  /// Factor 7 – Tyres (DOT Age + Tread), Battery & Service Discipline Score (0-100)
  double computeComponentScore(VehicleProfile profile) {
    double score = 100.0;

    // Tyre tread condition
    switch (profile.tyreTreadCondition) {
      case 'above_75':
        break;
      case '50_to_75':
        score -= 8.0;
        break;
      case '25_to_50':
        score -= 20.0;
        break;
      case 'below_25':
        score -= 35.0;
        break;
    }

    // Tyre DOT manufacturing age check
    final currentYear = DateTime.now().year;
    int validDots = 0;
    for (final code in profile.tireDotCodes.values) {
      if (code.trim().length == 4) {
        validDots++;
        final yr = int.tryParse('20${code.trim().substring(2, 4)}') ?? currentYear;
        final tyreAge = currentYear - yr;
        if (tyreAge > 5) {
          score -= 5.0;
        }
      }
    }
    if (validDots == 0 && profile.tireDotCodes.isEmpty) {
      score -= 6.0; // Mild deduction if DOT unverified
    }

    // Battery age (> 36 months = aging lead-acid battery)
    if (profile.batteryAgeMonths > 42) {
      score -= 12.0;
    } else if (profile.batteryAgeMonths > 30) {
      score -= 5.0;
    }

    // Service & Insurance discipline
    if (profile.serviceHistory == 'local') score -= 5.0;
    if (profile.serviceHistory == 'irregular') score -= 18.0;
    if (profile.insuranceStatus == 'expired') score -= 8.0;

    componentWearScore = score.clamp(15.0, 100.0);
    return componentWearScore;
  }

  /// Factor 8 – Chassis & Engine Mount Vibration Score (0-100)
  double setVibrationScore(double score) {
    vibrationScore = score.clamp(0.0, 100.0);
    return vibrationScore;
  }

  /// Evaluates unforgeable historical wear & anti-gaming fingerprints that 3 smooth test trips cannot hide.
  /// Returns historicalWearProxy (25-96), updates [historicalWearAlert], and sets [_directTamperingPenalty].
  double _evaluateHistoricalAbuse(VehicleProfile profile, {OBDData? liveObd}) {
    double proxy = 90.0;
    double directPenalty = 0.0;
    final flags = <String>[];

    // a) Wear-to-KM anomaly: low odometer (< 35,000 km) yet heavy physical/service wear
    if (profile.currentOdometerKm < 35000 &&
        (profile.tyreTreadCondition == 'below_25' ||
            profile.seatCondition == 'torn' ||
            profile.serviceHistory == 'irregular')) {
      proxy -= 24.0;
      directPenalty += 8.0;
      flags.add('Wear-to-KM anomaly (heavy wear despite <35k km)');
    }

    // b) Mileage degradation: observed real mileage < 78% of OEM claim
    if (profile.oemMileage > 0 &&
        profile.observedMileageKmpl > 0 &&
        profile.observedMileageKmpl < 0.78 * profile.oemMileage) {
      proxy -= 18.0;
      directPenalty += 8.0;
      flags.add(
          'Mileage drop (${profile.observedMileageKmpl.toStringAsFixed(1)} vs ${profile.oemMileage.toStringAsFixed(0)} km/l OEM)');
    }

    // c) OBD DTC-clear tampering: codes wiped < 50 km ago
    if (liveObd != null &&
        liveObd.distanceSinceCodesClearedKm > 0 &&
        liveObd.distanceSinceCodesClearedKm < 50.0) {
      proxy -= 22.0;
      directPenalty += 12.0;
      flags.add('OBD codes cleared ${liveObd.distanceSinceCodesClearedKm.round()} km ago');
    }

    // d) Odometer Rollback Suspicion: >= 4 yr old car with < 8,000 km yet visible wear
    if (profile.exactAgeYears >= 4.0 &&
        profile.currentOdometerKm > 0 &&
        profile.currentOdometerKm < 8000 &&
        (profile.tyreTreadCondition == 'below_25' ||
            profile.tyreTreadCondition == '25_to_50' ||
            profile.seatCondition == 'torn' ||
            profile.serviceHistory == 'irregular')) {
      proxy -= 12.0;
      directPenalty += 12.0;
      flags.add('Suspected odometer rollback (very low km for age vs wear)');
    }

    // Standard historical care signals
    if (profile.serviceHistory == 'authorized') proxy += 5.0;
    if (profile.serviceHistory == 'irregular') proxy -= 10.0;
    if (profile.accidentHistory == 'minor') proxy -= 8.0;
    if (profile.accidentHistory == 'major') proxy -= 20.0;
    if (profile.structuralStatus != 'intact') proxy -= 12.0;
    if (profile.tyreTreadCondition == 'below_25') proxy -= 10.0;
    if (profile.avgKmPerYear > 20000) proxy -= 6.0;

    _directTamperingPenalty = directPenalty.clamp(0.0, 28.0);
    historicalWearAlert = flags.isEmpty ? null : 'Anti-gaming alert: ${flags.join(' • ')}';
    return proxy.clamp(25.0, 96.0);
  }

  /// Compute complete Age-Adaptive 8-Factor Vehicle Health Score (0-100)
  double computeFinalVHS(VehicleProfile profile, {OBDData? liveObd}) {
    computeAgeScore(profile);
    computeMileageScore(profile);
    computeMileageEfficiencyScore(profile, liveObd: liveObd);
    computeStructuralScore(profile);
    computeExteriorScore(profile);
    computeInteriorScore(profile);
    computeComponentScore(profile);

    // 1. Evaluate unforgeable historical wear proxy & anti-gaming alerts
    final historicalWearProxy = _evaluateHistoricalAbuse(profile, liveObd: liveObd);

    // 2. Anti-Gaming Blend for mid-life/used cars (age >= 2 yrs):
    //    3 artificially smooth trips can NEVER mask years of rough abuse.
    if (profile.exactAgeYears >= 2.0) {
      drivingBehaviorScore =
          ((0.65 * _rawDrivingScore) + (0.35 * historicalWearProxy)).clamp(10.0, 100.0);
    } else {
      drivingBehaviorScore = _rawDrivingScore.clamp(10.0, 100.0);
    }

    // 3. Age-Adaptive Weighting:
    //    New car (<=1 yr & <10k km): 25% Live Driving / 75% Historical+OBD+Physical
    //    Mid-life / Used car: smoothly shrinks down to 15% Live Driving / 85% Unforgeable
    double adaptiveDrivingWeight;
    if (profile.exactAgeYears <= 1.0 && profile.currentOdometerKm < 10000) {
      adaptiveDrivingWeight = 0.25;
    } else {
      final ageT = ((profile.exactAgeYears - 1.0) / 2.0).clamp(0.0, 1.0);
      final odoT = ((profile.currentOdometerKm - 10000.0) / 15000.0).clamp(0.0, 1.0);
      final maturity = max(ageT, odoT);
      adaptiveDrivingWeight = 0.25 - (0.10 * maturity); // 0.25 -> 0.15
    }
    liveDrivingWeightPct = (adaptiveDrivingWeight * 100).round();

    // Scale remaining 7 unforgeable factor weights (base sum = 1.0 - _wDriving = 0.82) to sum to (1.0 - adaptiveDrivingWeight)
    const double baseOtherSum = 1.0 - _wDriving;
    final double otherScale = (1.0 - adaptiveDrivingWeight) / baseOtherSum;

    final raw = (obdHealthScore * _wObdEngine * otherScale) +
        (drivingBehaviorScore * adaptiveDrivingWeight) +
        (mileageEfficiencyScore * _wMileageEff * otherScale) +
        (structuralScore * _wStructural * otherScale) +
        (exteriorScore * _wExterior * otherScale) +
        (interiorScore * _wInterior * otherScale) +
        (componentWearScore * _wComponent * otherScale) +
        (vibrationScore * _wVibration * otherScale);

    // Subtle natural mechanical aging cap + direct anti-gaming tampering penalty
    final ageDrag = (100.0 - vehicleAgeScore) * 0.08 + (100.0 - mileageScore) * 0.06;
    double finalScore = raw - ageDrag - _directTamperingPenalty;

    // Critical Engine Veto: severe overheating (>106°C) or critical DTCs (OBD <= 30)
    // cannot be masked into a "Fair" score by shiny paint/interior.
    if (obdHealthScore <= 30.0) {
      final double criticalCap = min(52.0, obdHealthScore + 42.0);
      finalScore = min(finalScore, criticalCap);
    }

    return finalScore.clamp(5.0, 100.0);
  }

  /// Subsystem-level cause-and-effect diagnostic report
  SubsystemHealthReport buildSubsystemReport({
    required VehicleProfile profile,
    OBDData? obd,
    int harshBrakeCount = 0,
    int harshAccelCount = 0,
    int sharpCornerCount = 0,
  }) {
    computeFinalVHS(profile, liveObd: obd);
    final findings = <String>[];

    // 1. Engine & Cooling
    final engHealth = (obdHealthScore * 0.75 + mileageEfficiencyScore * 0.25).clamp(10.0, 100.0);
    if (obd != null && obd.faultCodes.isNotEmpty) {
      findings.add('Active ECU Trouble Codes detected: ${obd.faultCodes.join(", ")}');
    }
    if (obd != null && obd.coolantTemp > 102) {
      findings.add('Engine running hot (${obd.coolantTemp.toStringAsFixed(0)}°C) — inspect radiator, thermostat & coolant.');
    }

    // 2. Clutch & Gearbox (impacted by aggressive launches, clutch slip ratio, high city km)
    double clutch = 96.0 - (profile.currentOdometerKm / 10000.0) * 3.2 - (harshAccelCount * 1.8);
    if (drivingBehaviorScore < 70) clutch -= (70 - drivingBehaviorScore) * 0.35;
    if (obd != null && obd.hasClutchSlipSignature) {
      clutch -= 22.0;
      findings.add('High RPM-to-Speed slip detected — Clutch plate wear likely within next 3,000–5,000 km.');
    }
    clutch = clutch.clamp(20.0, 100.0);

    // 3. Brakes & Tyres (impacted by harsh braking + tyre tread/DOT)
    double brakes = componentWearScore * 0.65 + (100.0 - harshBrakeCount * 2.5).clamp(40.0, 100.0) * 0.35;
    if (harshBrakeCount >= 4 || drivingBehaviorScore < 65) {
      findings.add('Frequent harsh braking increases brake pad & front tyre wear by ~28%.');
    }
    if (profile.tyreTreadCondition == 'below_25' || profile.tyreTreadCondition == '25_to_50') {
      findings.add('Tyre tread depth is worn — replacement needed soon (impacts braking distance & resale).');
    }

    // 4. Suspension & Engine Mounts (impacted by road vibration + sharp corners + structural)
    double susp = (vibrationScore * 0.55 + structuralScore * 0.30 + (100.0 - sharpCornerCount * 2.0).clamp(50.0, 100.0) * 0.15)
        .clamp(20.0, 100.0);
    if (vibrationScore < 72) {
      findings.add('Elevated chassis/dashboard vibration — check engine mounts, strut bushes & wheel balancing.');
    }

    // 5. Real vs Claimed Mileage ratio
    double effRatio = 0.85;
    if (profile.oemMileage > 0 && profile.observedMileageKmpl > 0) {
      effRatio = (profile.observedMileageKmpl / profile.oemMileage).clamp(0.30, 1.15);
      if (effRatio < 0.65) {
        findings.add(
            'Real mileage (${profile.observedMileageKmpl.toStringAsFixed(1)} km/l) is well below OEM baseline (${profile.oemMileage} km/l) — check injectors, spark plugs & air filter.');
      }
    }

    // 6. Physical body & interior findings
    final damagedPanels = profile.exteriorZones.values.where((v) => v != 'original').length;
    if (damagedPanels > 0) {
      findings.add('$damagedPanels exterior zone(s) have scratch/dent/repaint history.');
    }
    if (profile.seatCondition == 'torn' || profile.acCondition != 'chilled') {
      findings.add('Cabin attention needed: Seats (${profile.seatCondition.replaceAll("_", " ")}) • AC (${profile.acCondition.replaceAll("_", " ")}).');
    }
    if (findings.isEmpty) {
      findings.add('All mechanical, structural, exterior & cabin parameters are in healthy range.');
    }

    return SubsystemHealthReport(
      engineAndCoolingHealth: engHealth,
      clutchAndGearboxHealth: clutch,
      brakesAndTyresHealth: brakes.clamp(15.0, 100.0),
      suspensionAndMountsHealth: susp,
      bodyAndStructureHealth: (structuralScore * 0.6 + exteriorScore * 0.4).clamp(15.0, 100.0),
      cabinAndElectricalsHealth: interiorScore,
      mileageEfficiencyRatio: effRatio,
      findings: findings,
    );
  }

  /// Complete Multi-Factor Indian Resale Market Valuation Engine
  DetailedValuationReport computeDetailedValuation(VehicleProfile profile, double vhsScore) {
    final anchor = profile.basePriceAnchor;
    if (anchor <= 0) {
      return DetailedValuationReport(
        anchorNewPriceInr: 0,
        exactAgeYears: profile.exactAgeYears,
        standardAgeDepreciatedInr: 0,
        mintConditionBenchmarkInr: 0,
        odometerAdjustmentInr: 0,
        ownershipAdjustmentInr: 0,
        engineObdAdjustmentInr: 0,
        structuralAdjustmentInr: 0,
        exteriorPaintAdjustmentInr: 0,
        interiorCabinAdjustmentInr: 0,
        tyresBatteryServiceAdjustmentInr: 0,
        drivingCareAdjustmentInr: 0,
        fairPrivateResaleInr: 0,
        dealerTradeInInr: 0,
        vhsScoreUsed: vhsScore,
      );
    }

    final age = profile.exactAgeYears;

    // 1. Continuous Smooth Indian Market Age Depreciation Curve (handles 0.2 yr, 1.5 yr, 6.4 yr smoothly!)
    double depRate;
    if (age <= 1.0) {
      depRate = 0.06 + (age * 0.09); // 0 yr: 6% (drive-out), 1 yr: 15%
    } else if (age <= 5.0) {
      depRate = 0.15 + ((age - 1.0) * 0.0825); // 2 yr: 23.25%, 3 yr: 31.5%, 4 yr: 39.75%, 5 yr: 48%
    } else if (age <= 10.0) {
      depRate = 0.48 + ((age - 5.0) * 0.056); // 10 yr: 76%
    } else {
      depRate = 0.76 + ((age - 10.0) * 0.025);
    }

    // Fuel lifecycle adjustment (Diesel 10-yr NGT aging accelerates depreciation after yr 6)
    if (profile.fuelType == 'diesel' && age > 6.0) {
      depRate += ((age - 6.0) * 0.022).clamp(0.0, 0.10);
    }
    depRate = depRate.clamp(0.05, 0.88);

    // Apply brand/segment Indian resale retention (e.g. Innova/Swift > Luxury BMW)
    double baseVal = anchor * (1.0 - depRate) * profile.resaleRetention.clamp(0.80, 1.10);
    baseVal = min(baseVal, anchor * 0.95);

    // 2. Odometer Deviation vs Expected KM (11,000 km/yr car, 8,000 km/yr bike)
    final expectedKm = max(3000.0, age * (profile.isTwoWheeler ? 8000.0 : 11000.0));
    final kmDiff = profile.currentOdometerKm - expectedKm;
    double odoAdjPct = 0.0;
    if (kmDiff < -4000) {
      // Sparingly driven bonus (up to +5%)
      odoAdjPct = ((-kmDiff / 25000.0) * 0.035).clamp(0.0, 0.05);
    } else if (kmDiff > 4000) {
      // Heavy usage deduction (up to -14%)
      odoAdjPct = -((kmDiff / 20000.0) * 0.045).clamp(0.0, 0.14);
    }
    final odoAdjInr = baseVal * odoAdjPct;

    // 3. Ownership Serial Adjustment
    double ownerPct = 0.0;
    if (profile.ownershipSerial == 2) ownerPct = -0.06;
    if (profile.ownershipSerial >= 3) ownerPct = -0.13;
    final ownerAdjInr = baseVal * ownerPct;

    // 4. Engine, OBD & Real Mileage Health Adjustment (Reward mint engine, penalize faults!)
    computeMileageEfficiencyScore(profile);
    final engineComposite = (obdHealthScore * 0.75) + (mileageEfficiencyScore * 0.25);
    double engPct;
    if (engineComposite >= 90.0) {
      // Mint factory-spec engine commands up to +7% premium!
      engPct = ((engineComposite - 85.0) / 15.0) * 0.07;
    } else if (engineComposite >= 75.0) {
      engPct = ((engineComposite - 80.0) / 20.0) * 0.04;
    } else {
      // Faulty engine / overheating / poor mileage deducts up to -24%
      engPct = -((75.0 - engineComposite) / 70.0) * 0.24;
    }
    final engAdjInr = baseVal * engPct.clamp(-0.25, 0.07);

    // 5. Structural / Chassis / Flood Adjustment
    double structPct = 0.0;
    if (profile.structuralStatus == 'minor_repair') structPct -= 0.11;
    if (profile.structuralStatus == 'major_damage') structPct -= 0.30;
    if (profile.floodOrRustDamage) structPct -= 0.25;
    if (profile.accidentHistory == 'minor') structPct -= 0.04;
    if (profile.accidentHistory == 'major') structPct -= 0.14;
    final structAdjInr = baseVal * structPct.clamp(-0.45, 0.0);

    // 6. Exterior Panel-by-Panel Dent/Scratch/Repaint Cost (scaled realistically to car segment!)
    final panelScale = (anchor / 800000.0).clamp(0.25, 4.5); // 1.0x for ₹8L Swift, 4.5x for ₹60L BMW, 0.25x for bike
    double extInr = 0.0;
    int allOriginalCount = 0;
    for (final state in profile.exteriorZones.values) {
      switch (state) {
        case 'original':
          allOriginalCount++;
          break;
        case 'scratch':
          extInr -= 2200.0 * panelScale;
          break;
        case 'dent':
          extInr -= 4200.0 * panelScale;
          break;
        case 'repainted':
          extInr -= 5000.0 * panelScale;
          break;
        case 'replaced':
          extInr -= 9500.0 * panelScale;
          break;
      }
    }
    if (allOriginalCount == profile.exteriorZones.length && age >= 1.5) {
      extInr += baseVal * 0.025; // +2.5% 100% Original Factory Paint bonus!
    }
    if (profile.glassCondition == 'chipped') extInr -= 1800.0 * panelScale;
    if (profile.glassCondition == 'cracked') extInr -= 6500.0 * panelScale;

    // 7. Interior Seats, Trim, AC & Electricals Repair Cost
    double intInr = 0.0;
    if (profile.seatCondition == 'stained') intInr -= 2500.0 * panelScale;
    if (profile.seatCondition == 'torn') intInr -= 7500.0 * panelScale;
    if (profile.dashboardTrimCondition == 'scratched') intInr -= 2000.0 * panelScale;
    if (profile.dashboardTrimCondition == 'cracked') intInr -= 6500.0 * panelScale;
    if (!profile.isTwoWheeler) {
      if (profile.acCondition == 'weak') intInr -= 4500.0 * panelScale;
      if (profile.acCondition == 'not_working') intInr -= 16000.0 * panelScale;
    }
    if (profile.electricalsCondition == 'minor_fault') intInr -= 3000.0 * panelScale;
    if (profile.electricalsCondition == 'major_fault') intInr -= 12000.0 * panelScale;

    // 8. Tyres, Battery, Service Record & Insurance
    double wearInr = 0.0;
    final setOfTyresCost = profile.isTwoWheeler ? 4200.0 : (18000.0 * panelScale.clamp(0.8, 3.2));
    if (profile.tyreTreadCondition == '50_to_75') wearInr -= setOfTyresCost * 0.20;
    if (profile.tyreTreadCondition == '25_to_50') wearInr -= setOfTyresCost * 0.55;
    if (profile.tyreTreadCondition == 'below_25') wearInr -= setOfTyresCost * 0.90;
    if (profile.batteryAgeMonths > 38) wearInr -= (profile.isTwoWheeler ? 1400.0 : 4800.0 * panelScale.clamp(0.8, 2.5));
    if (profile.serviceHistory == 'authorized') wearInr += baseVal * 0.025; // Authorized service history bonus!
    if (profile.serviceHistory == 'irregular') wearInr -= baseVal * 0.05;
    if (profile.insuranceStatus == 'expired') wearInr -= (profile.isTwoWheeler ? 1800.0 : 9500.0 * panelScale.clamp(0.8, 3.0));

    // 9. Driving Behavior & Overall VHS Care Adjustment
    final carePct = ((drivingBehaviorScore - 78.0) / 100.0) * 0.08 + ((vhsScore - 78.0) / 100.0) * 0.06;
    final careInr = baseVal * carePct.clamp(-0.08, 0.05);

    double finalPrivate = baseVal +
        odoAdjInr +
        ownerAdjInr +
        engAdjInr +
        structAdjInr +
        extInr +
        intInr +
        wearInr +
        careInr;

    // Scrap floor (6% of anchor) and realistic ceiling (96% of anchor for brand new mint)
    finalPrivate = finalPrivate.clamp(anchor * 0.06, anchor * 0.96);
    final mintBenchmark = (baseVal * 1.08).clamp(anchor * 0.10, anchor * 0.96);
    final dealerTradeIn = finalPrivate * 0.925;

    return DetailedValuationReport(
      anchorNewPriceInr: anchor,
      exactAgeYears: age,
      standardAgeDepreciatedInr: baseVal,
      mintConditionBenchmarkInr: mintBenchmark,
      odometerAdjustmentInr: odoAdjInr,
      ownershipAdjustmentInr: ownerAdjInr,
      engineObdAdjustmentInr: engAdjInr,
      structuralAdjustmentInr: structAdjInr,
      exteriorPaintAdjustmentInr: extInr,
      interiorCabinAdjustmentInr: intInr,
      tyresBatteryServiceAdjustmentInr: wearInr,
      drivingCareAdjustmentInr: careInr,
      fairPrivateResaleInr: finalPrivate,
      dealerTradeInInr: dealerTradeIn,
      vhsScoreUsed: vhsScore,
    );
  }

  /// Backwards-compatible single-number valuation helper
  double computeValuation(VehicleProfile profile, double vhsScore) {
    return computeDetailedValuation(profile, vhsScore).fairPrivateResaleInr;
  }

  double get currentBHS => drivingBehaviorScore;

  static String scoreLabel(double score) {
    if (score >= 90) return 'Excellent';
    if (score >= 75) return 'Good';
    if (score >= 55) return 'Fair';
    if (score >= 35) return 'Needs Attention';
    return 'Critical';
  }

  static String scoreColorHex(double score) {
    if (score >= 90) return '#00E676';
    if (score >= 75) return '#69F0AE';
    if (score >= 55) return '#FFCA28';
    if (score >= 35) return '#FFA726';
    return '#EF5350';
  }

  double _maxExpectedRpm(VehicleProfile profile) {
    if (profile.isTwoWheeler) return 9000;
    if (profile.fuelType == 'diesel') return 4400;
    if (profile.engineCC <= 1000) return 6200;
    if (profile.engineCC <= 1500) return 6300;
    return 6000;
  }
}
