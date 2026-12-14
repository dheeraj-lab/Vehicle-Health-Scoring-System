import 'package:flutter_test/flutter_test.dart';
import 'package:vhs_mobile_app/models/obd_data.dart';
import 'package:vhs_mobile_app/models/trip_record.dart';
import 'package:vhs_mobile_app/models/vehicle_profile.dart';
import 'package:vhs_mobile_app/services/ai/vhs_ai_advisor.dart';
import 'package:vhs_mobile_app/services/ml/ml_inference_service.dart';
import 'package:vhs_mobile_app/services/obd/simulated_obd_service.dart';
import 'package:vhs_mobile_app/services/rto_lookup_service.dart';
import 'package:vhs_mobile_app/services/sensors/driving_behavior_analyzer.dart';
import 'package:vhs_mobile_app/services/sensors/placement_detector.dart';
import 'package:vhs_mobile_app/services/valuation/indian_valuation_engine.dart';
import 'package:vhs_mobile_app/services/vhs/vhs_calculator.dart';

void main() {
  final now = DateTime.now();

  VehicleProfile buildHealthy2022Brezza() {
    return VehicleProfile(
      registrationNumber: 'RJ14 CV 2023',
      brand: 'Maruti Suzuki',
      model: 'Brezza',
      variant: 'ZXI',
      type: 'suv',
      fuelType: 'petrol',
      engineCC: 1462,
      maxRpm: 6000,
      resaleRetention: 1.06,
      registrationYear: 2022,
      registrationMonth: 6,
      oemPrice: 1114000,
      oemMileage: 19.89,
      observedMileageKmpl: 16.5, // ~83% of ARAI (realistic healthy Indian mixed)
      ownershipSerial: 1,
      currentOdometerKm: 25000,
      serviceHistory: 'authorized',
      insuranceStatus: 'comprehensive',
      accidentHistory: 'none',
      structuralStatus: 'intact',
      floodOrRustDamage: false,
      glassCondition: 'intact',
      seatCondition: 'mint',
      dashboardTrimCondition: 'intact',
      acCondition: 'chilled',
      electricalsCondition: 'all_working',
      tireDotCodes: const {'FL': '1822', 'FR': '1822', 'RL': '1822', 'RR': '1822'},
      tyreTreadCondition: 'above_75',
      batteryAgeMonths: 20,
      inspectionCompleted: true,
    );
  }

  group('Real-World Production Verification Suite (Scenarios A - F)', () {
    test('Scenario A: Healthy 2022 Brezza + Normal Indian Traffic', () async {
      final profile = buildHealthy2022Brezza();
      final placement = PlacementDetector();
      final analyzer = DrivingBehaviorAnalyzer(placementDetector: placement);
      final simObd = SimulatedOBDService();
      final ml = MLInferenceService();
      final calc = VHSCalculator();
      final advisor = VhsAiAdvisor();

      // 2 isolated harsh brakes over 10 min active driving
      analyzer.updateActiveDuration(600);
      analyzer.recordSimulatedEvent(DrivingEvent.harshBraking);
      analyzer.recordSimulatedEvent(DrivingEvent.harshBraking);
      final driveSummary = analyzer.summary;

      // Connect SimulatedOBDService and capture healthy reading
      await simObd.connect();
      await Future.delayed(const Duration(milliseconds: 600));
      final simHealthyObd = simObd.currentData;
      await simObd.disconnect();
      simObd.dispose();

      // Also evaluate a deterministic healthy warm-cruise OBD snapshot for comparison
      final warmCruiseObd = OBDData(
        rpm: 1850,
        coolantTemp: 88.0,
        engineLoad: 28.0,
        throttlePos: 22.0,
        vehicleSpeed: 52.0,
        shortTermFuelTrim: 1.5,
        mafRate: 6.2,
        batteryVoltage: 14.1,
        distanceSinceCodesClearedKm: 4200.0,
        fuelPressure: 6.2,
        lubOilPressure: 3.2,
        coolantPressure: 2.2,
        lubOilTemp: 86.0,
        faultCodes: const [],
        timestamp: now,
        isSimulated: true,
      );

      final mlSim = ml.evaluateVehicleCondition(simHealthyObd);
      final mlCruise = ml.evaluateVehicleCondition(warmCruiseObd);

      final obdScoreSim = calc.computeOBDScore(
        obdData: simHealthyObd,
        profile: profile,
        mlResult: mlSim,
      );
      final obdScoreCruise = calc.computeOBDScore(
        obdData: warmCruiseObd,
        profile: profile,
        mlResult: mlCruise,
      );

      // Use warmCruiseObd (or simHealthyObd) — compute both and print both!
      calc.computeOBDScore(obdData: simHealthyObd, profile: profile, mlResult: mlSim);
      calc.setDrivingScore(driveSummary.behaviorScore, profile: profile, tripCount: 5);
      calc.setVibrationScore(92.0);
      final vhsWithSim = calc.computeFinalVHS(profile, liveObd: simHealthyObd);

      final calcCruise = VHSCalculator();
      calcCruise.computeOBDScore(obdData: warmCruiseObd, profile: profile, mlResult: mlCruise);
      calcCruise.setDrivingScore(driveSummary.behaviorScore, profile: profile, tripCount: 5);
      calcCruise.setVibrationScore(92.0);
      final vhsWithCruise = calcCruise.computeFinalVHS(profile, liveObd: warmCruiseObd);

      final valReport = IndianValuationEngine.compute(
        profile: profile,
        vhsScore: vhsWithCruise,
        hasTrips: true,
        tripCount: 5,
        totalTripKm: 42.0,
        maxCoolantTemp: 88.0,
        isSimulated: false,
        totalDurationMinutes: 65.0,
      );

      final trip = TripRecord(
        id: 'trip-a',
        startTime: now.subtract(const Duration(minutes: 10)),
        endTime: now,
        durationSeconds: 600,
        distanceKm: 8.5,
        finalVHSScore: vhsWithCruise,
        bhsScore: driveSummary.behaviorScore,
        avgDrivingScore: driveSummary.behaviorScore,
        avgVehicleScore: obdScoreCruise,
        primaryDrivingClass: driveSummary.drivingClassification,
        primaryVehicleClass: mlCruise.predictedClass,
        maxRpm: 2450,
        maxGForce: driveSummary.maxGForce,
        detectedFaults: const [],
        scoreTimeline: const [],
        harshBrakingCount: driveSummary.harshBrakingCount,
        harshAccelCount: driveSummary.harshAccelCount,
        sharpCornerCount: driveSummary.sharpCornerCount,
      );

      final aiFaults = advisor.answerOffline('Any car faults?', valReport, latestTrip: trip, currentObd: warmCruiseObd);
      final aiPrice = advisor.answerOffline('What is the fair resale price?', valReport, latestTrip: trip, currentObd: warmCruiseObd);

      print('=== SCENARIO A: Healthy 2022 Brezza + Normal Indian Traffic ===');
      print('Exact Age: ${profile.exactAgeYears.toStringAsFixed(2)} yrs | Avg km/yr: ${profile.avgKmPerYear.round()}');
      print('Driving Score (2 isolated harsh brakes / 10m): ${driveSummary.behaviorScore.toStringAsFixed(2)} (${driveSummary.drivingClassification}) | weightedRate/10m: ${analyzer.weightedRatePer10Min.toStringAsFixed(3)}');
      print('SimOBD Healthy Snapshot: rpm=${simHealthyObd.rpm.toStringAsFixed(0)}, temp=${simHealthyObd.coolantTemp.toStringAsFixed(1)}C, speed=${simHealthyObd.vehicleSpeed.toStringAsFixed(1)}, throttle=${simHealthyObd.throttlePos.toStringAsFixed(1)}');
      print('ML (SimOBD): class=${mlSim.predictedClass}, probNorm=${mlSim.probNormal.toStringAsFixed(3)}, contScore=${mlSim.continuousScore.toStringAsFixed(2)} -> OBD Score=$obdScoreSim -> Final VHS=${vhsWithSim.toStringAsFixed(2)}');
      print('ML (WarmCruise): class=${mlCruise.predictedClass}, probNorm=${mlCruise.probNormal.toStringAsFixed(3)}, contScore=${mlCruise.continuousScore.toStringAsFixed(2)} -> OBD Score=$obdScoreCruise -> Final VHS=${vhsWithCruise.toStringAsFixed(2)}');
      print('Live Driving Weight %: ${calcCruise.liveDrivingWeightPct}% | Anti-gaming alert: ${calcCruise.historicalWearAlert}');
      print('IRDAI IDV (${valReport.irdaiDepreciationPercent}% dep): ${IndianValuationReport.formatInr(valReport.irdaiIdvInr)} (INR ${valReport.irdaiIdvInr.round()})');
      print('VHS Fair Market Value: ${IndianValuationReport.formatInr(valReport.vhsFairMarketValueInr)} (INR ${valReport.vhsFairMarketValueInr.round()}) | Delta: ${IndianValuationReport.formatSignedInr(valReport.differenceInr)} (${valReport.differencePercent.toStringAsFixed(1)}%)');
      print('Verdict: ${valReport.buySellVerdict} | Tier: ${valReport.tierLabel} (${valReport.dataConfidencePercent}%)');
      print('AI Faults Response:\n$aiFaults');
      print('AI Price Response:\n$aiPrice');

      expect(driveSummary.behaviorScore, inInclusiveRange(90.0, 99.0));
      expect(obdScoreCruise, greaterThanOrEqualTo(80.0));
      expect(vhsWithCruise, greaterThanOrEqualTo(82.0));
      expect(valReport.differenceInr, greaterThan(0.0));
      expect(aiFaults, contains('0 detected'));
      expect(aiPrice, contains('VHS Fair Market Value'));

      analyzer.dispose();
    });

    test('Scenario B: Burst Reckless Driving + Recovery', () {
      final placement = PlacementDetector();
      final analyzer = DrivingBehaviorAnalyzer(placementDetector: placement);

      final initialScore = analyzer.summary.behaviorScore;

      // 15 rapid events in 60s (5 harsh brakes, 5 harsh accels, 5 sharp corners)
      analyzer.updateActiveDuration(60);
      for (int i = 0; i < 5; i++) {
        analyzer.recordSimulatedEvent(DrivingEvent.harshBraking);
        analyzer.recordSimulatedEvent(DrivingEvent.harshAcceleration);
        analyzer.recordSimulatedEvent(DrivingEvent.sharpCorner);
      }
      final burstSummary = analyzer.summary;
      final burstRate = analyzer.weightedRatePer10Min;

      // Advance 10 clean minutes (total 11 min = 660s)
      analyzer.updateActiveDuration(660);
      final recoveredSummary = analyzer.summary;
      final recoveredRate = analyzer.weightedRatePer10Min;

      // Also check after 20 clean minutes (total 21 min = 1260s)
      analyzer.updateActiveDuration(1260);
      final recovered20Summary = analyzer.summary;

      print('\n=== SCENARIO B: Burst Reckless Driving + Recovery ===');
      print('Initial Score: ${initialScore.toStringAsFixed(2)}');
      print('After 15 burst events in 60s: Score=${burstSummary.behaviorScore.toStringAsFixed(2)} (${burstSummary.drivingClassification}), rate/10m=${burstRate.toStringAsFixed(2)}');
      print('After +10 clean min (660s): Score=${recoveredSummary.behaviorScore.toStringAsFixed(2)} (${recoveredSummary.drivingClassification}), rate/10m=${recoveredRate.toStringAsFixed(2)}');
      print('After +20 clean min (1260s): Score=${recovered20Summary.behaviorScore.toStringAsFixed(2)} (${recovered20Summary.drivingClassification})');

      expect(burstSummary.behaviorScore, greaterThanOrEqualTo(15.0));
      expect(burstSummary.behaviorScore, inInclusiveRange(20.0, 45.0));
      expect(burstSummary.drivingClassification, 'Risky');
      expect(recoveredSummary.behaviorScore, greaterThan(burstSummary.behaviorScore));

      analyzer.dispose();
    });

    test('Scenario C: Engine Overheat P0217 + Misfire P0300', () async {
      final profile = buildHealthy2022Brezza();
      final simObd = SimulatedOBDService();
      final ml = MLInferenceService();
      final calcSim = VHSCalculator();
      final calcHot = VHSCalculator();
      final advisor = VhsAiAdvisor();

      await simObd.connect();
      simObd.injectFaultCode('P0217');
      simObd.injectFaultCode('P0300');
      final rawSimFaultObd = simObd.currentData;
      await simObd.disconnect();
      simObd.dispose();

      // Also test with explicit 112C overheat coolant temp on top of injected faults
      final overheatObd = rawSimFaultObd.copyWith(coolantTemp: 112.0);

      final mlRawSim = ml.evaluateVehicleCondition(rawSimFaultObd);
      final obdScoreRawSim = calcSim.computeOBDScore(obdData: rawSimFaultObd, profile: profile, mlResult: mlRawSim);
      calcSim.setDrivingScore(92.0, profile: profile, tripCount: 5);
      final vhsRawSim = calcSim.computeFinalVHS(profile, liveObd: rawSimFaultObd);

      final mlHot = ml.evaluateVehicleCondition(overheatObd);
      final obdScoreHot = calcHot.computeOBDScore(obdData: overheatObd, profile: profile, mlResult: mlHot);
      calcHot.setDrivingScore(92.0, profile: profile, tripCount: 5);
      final vhsHot = calcHot.computeFinalVHS(profile, liveObd: overheatObd);

      final valReport = IndianValuationEngine.compute(
        profile: profile,
        vhsScore: vhsHot,
        hasTrips: true,
        tripCount: 3,
        totalTripKm: 18.0,
        maxCoolantTemp: 112.0,
        isSimulated: true,
        totalDurationMinutes: 30.0,
      );

      final trip = TripRecord(
        id: 'trip-c',
        startTime: now.subtract(const Duration(minutes: 15)),
        endTime: now,
        durationSeconds: 900,
        distanceKm: 9.0,
        finalVHSScore: vhsHot,
        bhsScore: 92.0,
        avgDrivingScore: 92.0,
        avgVehicleScore: obdScoreHot,
        primaryDrivingClass: 'Smooth',
        primaryVehicleClass: mlHot.predictedClass,
        maxRpm: 2800,
        maxGForce: 0.35,
        detectedFaults: overheatObd.faultCodes,
        scoreTimeline: const [],
        isSimulated: true,
      );

      final aiFaults = advisor.answerOffline('Any car faults?', valReport, latestTrip: trip, currentObd: overheatObd);

      print('\n=== SCENARIO C: Engine Overheat P0217 + Misfire P0300 ===');
      print('Raw SimulatedOBDService after inject P0217+P0300: temp=${rawSimFaultObd.coolantTemp.toStringAsFixed(1)}C, codes=${rawSimFaultObd.faultCodes}');
      print('  -> ML=${mlRawSim.predictedClass} (${mlRawSim.continuousScore.toStringAsFixed(1)}), OBD Score=${obdScoreRawSim.toStringAsFixed(2)}, VHS=${vhsRawSim.toStringAsFixed(2)}');
      print('With 112C Overheat Coolant + P0217 + P0300:');
      print('  -> ML=${mlHot.predictedClass} (probAttn=${mlHot.probNeedsAttention.toStringAsFixed(3)}, cont=${mlHot.continuousScore.toStringAsFixed(1)}), OBD Score=${obdScoreHot.toStringAsFixed(2)}, VHS=${vhsHot.toStringAsFixed(2)}');
      print('IRDAI IDV: ${IndianValuationReport.formatInr(valReport.irdaiIdvInr)} vs VHS FMV: ${IndianValuationReport.formatInr(valReport.vhsFairMarketValueInr)} | Delta: ${IndianValuationReport.formatSignedInr(valReport.differenceInr)} (${valReport.differencePercent.toStringAsFixed(1)}%)');
      print('Verdict: ${valReport.buySellVerdict}');
      print('AI Faults Response:\n$aiFaults');

      expect(obdScoreHot, lessThan(40.0));
      expect(vhsHot, lessThan(75.0));
      expect(valReport.differenceInr, lessThan(0.0));
      expect(aiFaults, contains('P0217'));
      expect(aiFaults, contains('P0300'));
    });

    test('Scenario D1: Anti-Gaming - DTC-Clear Tampering (12 km ago)', () {
      final ml = MLInferenceService();
      final profileD1 = buildHealthy2022Brezza();
      final cleanObd = OBDData(
        rpm: 1850,
        coolantTemp: 88.0,
        engineLoad: 28.0,
        throttlePos: 22.0,
        vehicleSpeed: 52.0,
        shortTermFuelTrim: 1.5,
        batteryVoltage: 14.1,
        distanceSinceCodesClearedKm: 2500.0,
        fuelPressure: 6.2,
        lubOilPressure: 3.2,
        coolantPressure: 2.2,
        lubOilTemp: 86.0,
        faultCodes: const [],
        timestamp: now,
      );
      final tamperedObd = cleanObd.copyWith(distanceSinceCodesClearedKm: 12.0);
      final mlD1 = ml.evaluateVehicleCondition(cleanObd);

      final calcClean = VHSCalculator();
      calcClean.computeOBDScore(obdData: cleanObd, profile: profileD1, mlResult: mlD1);
      calcClean.setDrivingScore(95.0, profile: profileD1, tripCount: 5);
      final vhsClean = calcClean.computeFinalVHS(profileD1, liveObd: cleanObd);

      final calcTampered = VHSCalculator();
      calcTampered.computeOBDScore(obdData: tamperedObd, profile: profileD1, mlResult: mlD1);
      calcTampered.setDrivingScore(95.0, profile: profileD1, tripCount: 5);
      final vhsTampered = calcTampered.computeFinalVHS(profileD1, liveObd: tamperedObd);

      print('\n=== SCENARIO D1: DTC-Clear Tampering (12 km ago) ===');
      print('Clean Baseline (2500 km): OBD=${calcClean.obdHealthScore.toStringAsFixed(2)}, Driving=${calcClean.drivingBehaviorScore.toStringAsFixed(2)}, VHS=${vhsClean.toStringAsFixed(2)}, Alert=${calcClean.historicalWearAlert}');
      print('Tampered (12 km):         OBD=${calcTampered.obdHealthScore.toStringAsFixed(2)}, Driving=${calcTampered.drivingBehaviorScore.toStringAsFixed(2)}, VHS=${vhsTampered.toStringAsFixed(2)}, Alert=${calcTampered.historicalWearAlert}');
      print('VHS Drop: ${(vhsTampered - vhsClean).toStringAsFixed(2)} pts');

      expect(tamperedObd.codesRecentlyClearedSuspicious, isTrue);
      expect(calcTampered.historicalWearAlert, isNotNull);
      expect(calcTampered.historicalWearAlert, contains('12 km ago'));
      expect(vhsTampered, lessThan(vhsClean));
    });

    test('Scenario D2: Anti-Gaming - 5-Yr Odometer Rollback + Smooth Seller (98/100)', () {
      final ml = MLInferenceService();
      final cleanObd = OBDData(
        rpm: 1850,
        coolantTemp: 88.0,
        engineLoad: 28.0,
        throttlePos: 22.0,
        vehicleSpeed: 52.0,
        shortTermFuelTrim: 1.5,
        batteryVoltage: 14.1,
        distanceSinceCodesClearedKm: 2500.0,
        fuelPressure: 6.2,
        lubOilPressure: 3.2,
        coolantPressure: 2.2,
        lubOilTemp: 86.0,
        faultCodes: const [],
        timestamp: now,
      );
      final mlD1 = ml.evaluateVehicleCondition(cleanObd);

      final profileD2 = VehicleProfile(
        registrationNumber: 'MH12 AB 4455',
        brand: 'Hyundai',
        model: 'Creta',
        variant: 'SX Petrol',
        type: 'suv',
        fuelType: 'petrol',
        engineCC: 1497,
        maxRpm: 6500,
        resaleRetention: 1.05,
        registrationYear: now.year - 5,
        registrationMonth: now.month,
        oemPrice: 1527000,
        oemMileage: 17.40,
        observedMileageKmpl: 17.40 * 0.65, // 65% of OEM = 11.31 km/l
        ownershipSerial: 2,
        currentOdometerKm: 6500, // Suspiciously low for 5-yr-old worn car!
        serviceHistory: 'irregular',
        insuranceStatus: 'comprehensive',
        accidentHistory: 'none',
        structuralStatus: 'intact',
        seatCondition: 'torn',
        tyreTreadCondition: 'below_25',
        batteryAgeMonths: 44,
        inspectionCompleted: true,
      );

      final calcD2WithObd = VHSCalculator();
      calcD2WithObd.computeOBDScore(obdData: cleanObd, profile: profileD2, mlResult: mlD1);
      calcD2WithObd.setDrivingScore(98.0, profile: profileD2, tripCount: 5); // Seller drives super smoothly!
      final vhsD2WithObd = calcD2WithObd.computeFinalVHS(profileD2, liveObd: cleanObd);

      final calcD2NoLiveMaf = VHSCalculator();
      calcD2NoLiveMaf.computeOBDScore(obdData: cleanObd, profile: profileD2, mlResult: mlD1);
      calcD2NoLiveMaf.setDrivingScore(98.0, profile: profileD2, tripCount: 5);
      final vhsD2NoLiveMaf = calcD2NoLiveMaf.computeFinalVHS(profileD2, liveObd: null);

      print('\n=== SCENARIO D2: 5-Yr Odometer Rollback + Smooth Seller (98/100) ===');
      print('Exact Age: ${profileD2.exactAgeYears.toStringAsFixed(2)} yrs | Odo: ${profileD2.currentOdometerKm} km | Obs Mileage: ${profileD2.observedMileageKmpl.toStringAsFixed(2)} km/l (65% OEM)');
      print('Live Driving Weight %: ${calcD2WithObd.liveDrivingWeightPct}%');
      print('Blended Driving Score (from 98 raw): ${calcD2WithObd.drivingBehaviorScore.toStringAsFixed(2)}');
      print('With liveObd (default mafRate=2.4): MileageEff=${calcD2WithObd.mileageEfficiencyScore.toStringAsFixed(1)}, Final VHS=${vhsD2WithObd.toStringAsFixed(2)}');
      print('Without liveObd (profile mileage only): MileageEff=${calcD2NoLiveMaf.mileageEfficiencyScore.toStringAsFixed(1)}, Final VHS=${vhsD2NoLiveMaf.toStringAsFixed(2)}');
      print('Other Factors -> OBD: ${calcD2NoLiveMaf.obdHealthScore.toStringAsFixed(1)}, Interior: ${calcD2NoLiveMaf.interiorScore.toStringAsFixed(1)}, Component: ${calcD2NoLiveMaf.componentWearScore.toStringAsFixed(1)}');
      print('Historical Wear Alert: ${calcD2WithObd.historicalWearAlert}');

      expect(calcD2WithObd.liveDrivingWeightPct, 15);
      expect(calcD2WithObd.historicalWearAlert, isNotNull);
      expect(calcD2WithObd.historicalWearAlert, contains('Suspected odometer rollback'));
      expect(vhsD2NoLiveMaf, lessThanOrEqualTo(75.0));
    });

    test('Scenario D3: 9-Yr Delhi-NCR Diesel ELV Penalty (DL8C AX 7781)', () {
      final profileD3Ncr = VehicleProfile(
        registrationNumber: 'DL8C AX 7781',
        brand: 'Hyundai',
        model: 'Creta',
        variant: 'SX (O) Diesel',
        type: 'suv',
        fuelType: 'diesel',
        engineCC: 1493,
        maxRpm: 4200,
        resaleRetention: 1.05,
        registrationYear: now.year - 9,
        registrationMonth: now.month,
        oemPrice: 1900000,
        oemMileage: 21.80,
        observedMileageKmpl: 17.5,
        ownershipSerial: 1,
        currentOdometerKm: 98000,
        serviceHistory: 'authorized',
        insuranceStatus: 'comprehensive',
        accidentHistory: 'none',
      );
      final profileD3NonNcr = profileD3Ncr.copyWith(registrationNumber: 'RJ14 AX 7781');

      final reportNcr = IndianValuationEngine.compute(
        profile: profileD3Ncr,
        vhsScore: 76.0,
        hasTrips: true,
        tripCount: 4,
        totalTripKm: 35.0,
        maxCoolantTemp: 86.0,
        isSimulated: false,
        totalDurationMinutes: 45.0,
      );
      final reportNonNcr = IndianValuationEngine.compute(
        profile: profileD3NonNcr,
        vhsScore: 76.0,
        hasTrips: true,
        tripCount: 4,
        totalTripKm: 35.0,
        maxCoolantTemp: 86.0,
        isSimulated: false,
        totalDurationMinutes: 45.0,
      );

      final ncrRegFactor = reportNcr.factors.firstWhere((f) => f.label.contains('Delhi-NCR'));
      final nonNcrRegFactor = reportNonNcr.factors.firstWhere((f) => f.label.contains('Emission'));

      print('\n=== SCENARIO D3: 9-Yr Delhi-NCR Diesel (DL8C AX 7781) ===');
      print('isNcr: ${reportNcr.isNcr} | Emission: ${reportNcr.emissionNorm} | Remaining Legal Yrs: ${reportNcr.remainingLegalYears.toStringAsFixed(1)}');
      print('IRDAI IDV (${reportNcr.irdaiDepreciationPercent}% dep): ${IndianValuationReport.formatInr(reportNcr.irdaiIdvInr)}');
      print('NCR Diesel FMV:     ${IndianValuationReport.formatInr(reportNcr.vhsFairMarketValueInr)} | Reg Factor: ${IndianValuationReport.formatSignedInr(ncrRegFactor.impactInr)} (${ncrRegFactor.explanation}) | Verdict: ${reportNcr.buySellVerdict}');
      print('Non-NCR Diesel FMV: ${IndianValuationReport.formatInr(reportNonNcr.vhsFairMarketValueInr)} | Reg Factor: ${IndianValuationReport.formatSignedInr(nonNcrRegFactor.impactInr)} | Verdict: ${reportNonNcr.buySellVerdict}');
      print('Pure NCR ELV Penalty Delta: ${IndianValuationReport.formatSignedInr(reportNcr.vhsFairMarketValueInr - reportNonNcr.vhsFairMarketValueInr)}');

      expect(reportNcr.isNcr, isTrue);
      expect(reportNcr.emissionNorm, 'BS4');
      expect(reportNcr.remainingLegalYears, lessThanOrEqualTo(1.5));
      expect(ncrRegFactor.impactInr, lessThan(nonNcrRegFactor.impactInr));
      expect(reportNcr.vhsFairMarketValueInr, lessThan(reportNonNcr.vhsFairMarketValueInr));
      expect(reportNcr.buySellVerdict, 'High Risk / Avoid');
    });

    test('Scenario E: Ask AI Guardrails (Gibberish + 5 Grounded Intents)', () {
      final profile = buildHealthy2022Brezza();
      final advisor = VhsAiAdvisor();
      final valReport = IndianValuationEngine.compute(
        profile: profile,
        vhsScore: 91.2,
        hasTrips: true,
        tripCount: 5,
        totalTripKm: 42.0,
        maxCoolantTemp: 88.0,
        isSimulated: false,
        totalDurationMinutes: 65.0,
      );
      final trip = TripRecord(
        id: 'trip-e',
        startTime: now.subtract(const Duration(minutes: 12)),
        endTime: now,
        durationSeconds: 720,
        distanceKm: 10.4,
        finalVHSScore: 91.2,
        bhsScore: 94.5,
        avgDrivingScore: 94.5,
        avgVehicleScore: 95.0,
        primaryDrivingClass: 'Smooth',
        primaryVehicleClass: 'Normal',
        maxRpm: 2600,
        maxGForce: 0.42,
        detectedFaults: const [],
        scoreTimeline: const [],
        harshBrakingCount: 2,
        harshAccelCount: 0,
        sharpCornerCount: 1,
      );
      final obd = OBDData(
        rpm: 1800,
        coolantTemp: 88.0,
        fuelPressure: 6.2,
        vehicleSpeed: 50.0,
        throttlePos: 20.0,
        lubOilPressure: 3.2,
        coolantPressure: 2.2,
        lubOilTemp: 86.0,
        faultCodes: const [],
        timestamp: now,
      );

      final rGib1 = advisor.answerOffline('fua', valReport, latestTrip: trip, currentObd: obd);
      final rGib2 = advisor.answerOffline('faef', valReport, latestTrip: trip, currentObd: obd);
      final rPrice = advisor.answerOffline('What is the fair resale price?', valReport, latestTrip: trip, currentObd: obd);
      final rIdv = advisor.answerOffline('Compare IRDAI IDV vs VHS difference', valReport, latestTrip: trip, currentObd: obd);
      final rFaults = advisor.answerOffline('Any car faults?', valReport, latestTrip: trip, currentObd: obd);
      final rDriving = advisor.answerOffline('How did I drive today?', valReport, latestTrip: trip, currentObd: obd);
      final rInsurance = advisor.answerOffline('How does insurance NCB affect value?', valReport, latestTrip: trip, currentObd: obd);

      print('\n=== SCENARIO E: Ask AI Guardrails ===');
      print('Gibberish "fua" -> ${rGib1.split('\n').first}');
      print('Gibberish "faef" -> ${rGib2.split('\n').first}');
      print('Intent 1 (Price) -> ${rPrice.split('\n').take(2).join(' | ')}');
      print('Intent 2 (IDV vs VHS) -> ${rIdv.split('\n').take(3).join(' | ')}');
      print('Intent 3 (Faults) -> ${rFaults.split('\n').take(2).join(' | ')}');
      print('Intent 4 (Driving) -> ${rDriving.split('\n').take(3).join(' | ')}');
      print('Intent 5 (Insurance) -> ${rInsurance.split('\n').take(3).join(' | ')}');

      expect(rGib1.toLowerCase(), contains("didn't understand"));
      expect(rGib1, isNot(contains('VHS Fair Market Value')));
      expect(rGib2.toLowerCase(), contains("didn't understand"));
      expect(rGib2, isNot(contains('VHS Fair Market Value')));

      expect(rPrice, contains('Fair Resale Estimate'));
      expect(rPrice, contains('VHS Fair Market Value'));
      expect(rIdv, contains('IRDAI IDV vs VHS Fair Market Value'));
      expect(rFaults, contains('Active OBD-II Faults: 0 detected'));
      expect(rDriving, contains('Latest Trip Driving Review'));
      expect(rDriving, contains('94.5/100'));
      expect(rInsurance, contains('Insurance & Claim Impact'));
      expect(rInsurance, contains('COMPREHENSIVE'));
    });

    test('Scenario F: Offline RTO Decoder', () {
      final rj = RtoLookupService.decodeOffline('RJ14 CV 2023');
      final bh = RtoLookupService.decodeOffline('22BH1234AA');
      final inv1 = RtoLookupService.decodeOffline('INVALID123');
      final inv2 = RtoLookupService.decodeOffline('12345');
      final inv3 = RtoLookupService.decodeOffline('');

      print('\n=== SCENARIO F: Offline RTO Decoder ===');
      print('RJ14 CV 2023 -> valid=${rj.isValidFormat}, norm=${rj.normalizedReg}, loc="${rj.rtoLocation}", yr=${rj.registrationYear}');
      print('22BH1234AA   -> valid=${bh.isValidFormat}, norm=${bh.normalizedReg}, loc="${bh.rtoLocation}", yr=${bh.registrationYear}');
      print('INVALID123   -> valid=${inv1.isValidFormat}, loc="${inv1.rtoLocation}", src="${inv1.sourceLabel}"');
      print('12345        -> valid=${inv2.isValidFormat}, loc="${inv2.rtoLocation}", src="${inv2.sourceLabel}"');
      print('""           -> valid=${inv3.isValidFormat}, loc="${inv3.rtoLocation}", src="${inv3.sourceLabel}"');

      expect(rj.isValidFormat, isTrue);
      expect(rj.normalizedReg, 'RJ14CV2023');
      expect(rj.rtoLocation, 'Jaipur, Rajasthan');

      expect(bh.isValidFormat, isTrue);
      expect(bh.normalizedReg, '22BH1234AA');
      expect(bh.rtoLocation, contains('BH'));
      expect(bh.registrationYear, 2022);

      expect(inv1.isValidFormat, isFalse);
      expect(inv2.isValidFormat, isFalse);
      expect(inv3.isValidFormat, isFalse);
    });
  });
}
