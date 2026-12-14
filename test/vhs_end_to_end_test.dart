import 'package:flutter_test/flutter_test.dart';
import 'package:vhs_mobile_app/data/oem_database.dart';
import 'package:vhs_mobile_app/models/obd_data.dart';
import 'package:vhs_mobile_app/models/vehicle_profile.dart';
import 'package:vhs_mobile_app/services/ml/ml_inference_service.dart';
import 'package:vhs_mobile_app/services/obd/real_obd_service.dart';
import 'package:vhs_mobile_app/services/vhs/vhs_calculator.dart';

void main() {
  group('1. ELM327 OBD-II Hex PID & DTC Protocol Parser', () {
    test('Decodes RPM, Coolant, Speed, Fuel Trim, Voltage & Mode 03 DTCs accurately', () {
      expect(RealOBDService.parseRpm('41 0C 0F A0'), closeTo(1000.0, 0.1));
      expect(RealOBDService.parseTempC('41 05 82', '4105'), closeTo(90.0, 0.1));
      expect(RealOBDService.parseSingleByte('41 0D 3C', '410D'), closeTo(60.0, 0.1));
      expect(RealOBDService.parseFuelTrim('41 06 80', '4106'), closeTo(0.0, 0.1));
      expect(RealOBDService.parseVoltage('14.1V'), closeTo(14.1, 0.01));
      expect(RealOBDService.parseDtcResponse('43 03 00 04 20 00 00'), equals(['P0300', 'P0420']));
    });
  });

  group('2. High-Accuracy On-Device ML Ensembles (Driving 87.94% + OBD Engine 96.19%)', () {
    final ml = MLInferenceService();

    test('Driving ExtraTrees distinguishes Smooth/Normal from Risky harsh maneuvers', () {
      final calm = ml.evaluateDrivingFeatureMap({
        'accel_mean': 9.81,
        'accel_std': 0.12,
        'accel_max': 10.05,
        'accel_min': 9.58,
        'accel_range': 0.47,
        'accel_iqr': 0.16,
        'accel_p90': 9.96,
        'accel_p10': 9.66,
        'accel_crest': 1.02,
        'accel_mad': 0.09,
        'gyro_mean': 0.02,
        'gyro_std': 0.01,
        'gyro_max': 0.04,
        'gyro_min': 0.002,
      });

      final risky = ml.evaluateDrivingFeatureMap({
        'accel_mean': 10.30,
        'accel_std': 1.45,
        'accel_max': 16.20,
        'accel_min': 5.60,
        'accel_range': 10.60,
        'accel_iqr': 1.95,
        'accel_p90': 12.60,
        'accel_p10': 8.00,
        'accel_crest': 1.56,
        'accel_mad': 1.15,
        'gyro_mean': 0.72,
        'gyro_std': 0.48,
        'gyro_max': 1.85,
        'gyro_min': 0.08,
      });

      expect(calm.predictedClass, equals('Normal'));
      expect(risky.predictedClass, equals('Risky'));
      expect(calm.continuousScore, greaterThan(risky.continuousScore + 35.0));
    });

    test('Dual-Head Engine OBD Random Forest flags overheating + misfire DTC accurately', () {
      final healthyObd = OBDData(
        rpm: 850,
        coolantTemp: 88,
        engineLoad: 22,
        fuelPressure: 310,
        vehicleSpeed: 45,
        throttlePos: 16,
        shortTermFuelTrim: 1.0,
        batteryVoltage: 14.1,
        lubOilPressure: 0,
        coolantPressure: 0,
        lubOilTemp: 90,
        faultCodes: const [],
        timestamp: DateTime.now(),
      );

      final faultyObd = healthyObd.copyWith(
        rpm: 3900,
        coolantTemp: 109,
        engineLoad: 85,
        shortTermFuelTrim: 23.0,
        faultCodes: const ['P0300'],
      );

      final resHealthy = ml.evaluateVehicleCondition(healthyObd);
      final resFaulty = ml.evaluateVehicleCondition(faultyObd);

      expect(resFaulty.predictedClass, equals('NeedsAttention'));
      expect(resHealthy.continuousScore, greaterThan(resFaulty.continuousScore));
    });
  });

  group('3. 8-Factor Mid-Life VHS, 360° Physical Inspection & Indian Resale Valuation', () {
    test('Swift vs BMW stays strictly anchored to own OEM baseline & rewards mint condition', () {
      final yr = DateTime.now().year;
      final swiftOem = OemDatabase.findMatch('Maruti Suzuki', 'Swift', 'VXI')!;
      final bmwOem = OemDatabase.findMatch('BMW', '3 Series Gran Limousine')!;

      final mintSwift = VehicleProfile(
        registrationNumber: 'RJ14 SW 1111',
        brand: swiftOem.brand,
        model: swiftOem.model,
        variant: swiftOem.variant,
        type: swiftOem.type,
        fuelType: swiftOem.fuelType,
        engineCC: swiftOem.engineCC,
        maxRpm: swiftOem.maxRpm,
        resaleRetention: swiftOem.resaleRetention,
        oemPrice: swiftOem.oemPrice,
        oemMileage: swiftOem.oemMileage,
        observedMileageKmpl: 21.0,
        registrationYear: yr - 3,
        registrationMonth: 6,
        ownershipSerial: 1,
        currentOdometerKm: 22000,
        serviceHistory: 'authorized',
      );

      final abusedSwift = mintSwift.copyWith(
        ownershipSerial: 2,
        currentOdometerKm: 78000,
        observedMileageKmpl: 12.0,
        serviceHistory: 'irregular',
        structuralStatus: 'minor_repair',
        exteriorZones: const {
          'front_bumper': 'replaced',
          'bonnet': 'repainted',
          'roof': 'original',
          'rear_bumper': 'dent',
          'left_front': 'repainted',
          'left_rear': 'scratch',
          'right_front': 'original',
          'right_rear': 'original',
        },
        seatCondition: 'torn',
        acCondition: 'weak',
        tyreTreadCondition: 'below_25',
      );

      final bmwProfile = VehicleProfile(
        registrationNumber: 'DL1C BM 9999',
        brand: bmwOem.brand,
        model: bmwOem.model,
        variant: bmwOem.variant,
        type: bmwOem.type,
        fuelType: bmwOem.fuelType,
        engineCC: bmwOem.engineCC,
        maxRpm: bmwOem.maxRpm,
        resaleRetention: bmwOem.resaleRetention,
        oemPrice: bmwOem.oemPrice,
        oemMileage: bmwOem.oemMileage,
        registrationYear: yr - 3,
        currentOdometerKm: 25000,
      );

      final calcMint = VHSCalculator()
        ..obdHealthScore = 96.0
        ..setDrivingScore(94.0, profile: mintSwift, tripCount: 6);
      final vhsMint = calcMint.computeFinalVHS(mintSwift);
      final valMint = calcMint.computeDetailedValuation(mintSwift, vhsMint);

      final calcAbused = VHSCalculator()
        ..obdHealthScore = 58.0
        ..setDrivingScore(48.0, profile: abusedSwift, tripCount: 6);
      final vhsAbused = calcAbused.computeFinalVHS(abusedSwift);
      final valAbused = calcAbused.computeDetailedValuation(abusedSwift, vhsAbused);

      final calcBmw = VHSCalculator();
      final vhsBmw = calcBmw.computeFinalVHS(bmwProfile);
      final valBmw = calcBmw.computeDetailedValuation(bmwProfile, vhsBmw);

      // Swift never approaches BMW price, and Mint Swift beats Abused Swift significantly!
      expect(vhsMint, greaterThan(85.0));
      expect(vhsAbused, lessThan(65.0));
      expect(valMint.fairPrivateResaleInr, greaterThan(valAbused.fairPrivateResaleInr + 120000));
      expect(valMint.fairPrivateResaleInr, lessThan(swiftOem.oemPrice));
      expect(valBmw.fairPrivateResaleInr, greaterThan(valMint.fairPrivateResaleInr * 4.5));

      // Subsystem report detects clutch slip when high RPM + low speed
      final slipObd = OBDData.initial().copyWith(
        rpm: 4200,
        vehicleSpeed: 26,
        throttlePos: 60,
        engineLoad: 75,
        coolantTemp: 105,
      );
      final sub = calcAbused.buildSubsystemReport(profile: abusedSwift, obd: slipObd, harshBrakeCount: 5);
      expect(sub.clutchAndGearboxHealth, lessThan(70.0));
      expect(sub.findings.any((f) => f.contains('Clutch plate')), isTrue);
    });
  });
}
