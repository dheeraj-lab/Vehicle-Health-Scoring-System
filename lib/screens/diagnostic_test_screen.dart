import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/constants/app_colors.dart';
import '../models/obd_data.dart';
import '../models/vehicle_profile.dart';
import '../models/vhs_score.dart';
import '../providers/settings_provider.dart';
import '../providers/trip_provider.dart';
import '../services/ml/driving_behaviour_classifier.dart';
import '../services/ml/vehicle_condition_classifier.dart';
import '../services/obd/real_obd_service.dart';
import '../services/vhs/vhs_calculator.dart';
import 'vehicle/vehicle_info_form_screen.dart';

/// Intelligent 2-Mode Testing & Calibration Suite:
/// Tab 1: Easy 3-Step Real Car Calibration Test (works even on mid-life 1-10 yr old cars in 2 minutes!)
/// Tab 2: ML & Resale Valuation Verification Lab (test preset Indian car cases + live sliders)
class DiagnosticTestScreen extends StatefulWidget {
  const DiagnosticTestScreen({Key? key}) : super(key: key);

  @override
  State<DiagnosticTestScreen> createState() => _DiagnosticTestScreenState();
}

class _DiagnosticTestScreenState extends State<DiagnosticTestScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  // ── Tab 1: Quick Real-Car 3-Step Check State ──
  bool _scanningObd = false;
  bool _obdChecked = false;
  bool _obdLiveFound = false;
  String _obdScanStatus = 'Ready to scan ELM327 OBD-II & Dashboard Idle Vibration';
  double _manualKnownMileage = 0.0;
  final _knownMileageCtrl = TextEditingController();

  // ── Tab 2: Verification Lab Interactive State ──
  int _selectedPresetIdx = 0;
  late VehicleProfile _labProfile;
  double _labRpm = 820.0;
  double _labCoolant = 88.0;
  double _labLoad = 24.0;
  double _labThrottle = 16.0;
  double _labSpeed = 42.0;
  double _labStft = 1.5;
  double _labVoltage = 14.1;
  String _labDrivingMode = 'Normal'; // Smooth | Normal | Aggressive | Risky
  bool _labInjectP0300 = false;
  bool _labInjectP0420 = false;
  double _labVibrationScore = 94.0;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _applyPreset(0, notify: false);
  }

  @override
  void dispose() {
    _tabController.dispose();
    _knownMileageCtrl.dispose();
    super.dispose();
  }

  void _applyPreset(int idx, {bool notify = true}) {
    _selectedPresetIdx = idx;
    final yrNow = DateTime.now().year;

    if (idx == 0) {
      // Active Garage Car (if exists) or 2023 Maruti Swift VXI Mint
      final saved = context.read<SettingsProvider>().vehicleProfile;
      if (saved != null && saved.brand.isNotEmpty) {
        _labProfile = saved;
      } else {
        _labProfile = VehicleProfile(
          registrationNumber: 'RJ14 CV 2023',
          brand: 'Maruti Suzuki',
          model: 'Swift',
          variant: 'VXI',
          type: 'hatchback',
          fuelType: 'petrol',
          engineCC: 1197,
          maxRpm: 6000,
          resaleRetention: 1.06,
          oemPrice: 729000,
          actualPurchasePrice: 729000,
          oemMileage: 24.80,
          observedMileageKmpl: 20.5,
          registrationYear: yrNow - 2,
          registrationMonth: 4,
          ownershipSerial: 1,
          currentOdometerKm: 16500,
          serviceHistory: 'authorized',
          insuranceStatus: 'comprehensive',
          accidentHistory: 'none',
        );
      }
      _labRpm = 840;
      _labCoolant = 88;
      _labLoad = 23;
      _labThrottle = 15;
      _labSpeed = 45;
      _labStft = 1.2;
      _labVoltage = 14.1;
      _labDrivingMode = 'Smooth';
      _labInjectP0300 = false;
      _labInjectP0420 = false;
      _labVibrationScore = 95;
    } else if (idx == 1) {
      // Mid-Life 5-Yr Creta Diesel — High KM, 2nd Owner, Torn Seat, 2 Repainted Doors, Aggressive
      _labProfile = VehicleProfile(
        registrationNumber: 'DL8C AX 7781',
        brand: 'Hyundai',
        model: 'Creta',
        variant: 'SX (O) Diesel',
        type: 'suv',
        fuelType: 'diesel',
        engineCC: 1493,
        maxRpm: 4200,
        resaleRetention: 1.05,
        oemPrice: 1900000,
        actualPurchasePrice: 1900000,
        oemMileage: 21.80,
        observedMileageKmpl: 14.2,
        registrationYear: yrNow - 5,
        registrationMonth: 3,
        ownershipSerial: 2,
        currentOdometerKm: 82000,
        serviceHistory: 'local',
        insuranceStatus: 'third_party',
        accidentHistory: 'minor',
        exteriorZones: const {
          'front_bumper': 'scratch',
          'bonnet': 'original',
          'roof': 'original',
          'rear_bumper': 'dent',
          'left_front': 'repainted',
          'left_rear': 'repainted',
          'right_front': 'original',
          'right_rear': 'original',
        },
        seatCondition: 'torn',
        acCondition: 'weak',
        tyreTreadCondition: '25_to_50',
        batteryAgeMonths: 40,
      );
      _labRpm = 2450;
      _labCoolant = 95;
      _labLoad = 58;
      _labThrottle = 48;
      _labSpeed = 55;
      _labStft = 8.5;
      _labVoltage = 13.5;
      _labDrivingMode = 'Aggressive';
      _labInjectP0300 = false;
      _labInjectP0420 = false;
      _labVibrationScore = 72;
    } else if (idx == 2) {
      // Faulty Engine + Overheat + Clutch Slip + DTC P0300 (Tata Nexon)
      _labProfile = VehicleProfile(
        registrationNumber: 'MH12 PQ 4490',
        brand: 'Tata',
        model: 'Nexon',
        variant: 'Creative+ Petrol',
        type: 'suv',
        fuelType: 'petrol',
        engineCC: 1199,
        maxRpm: 5800,
        resaleRetention: 1.02,
        oemPrice: 1220000,
        actualPurchasePrice: 1220000,
        oemMileage: 17.44,
        observedMileageKmpl: 9.8,
        registrationYear: yrNow - 4,
        registrationMonth: 7,
        ownershipSerial: 1,
        currentOdometerKm: 56000,
        serviceHistory: 'irregular',
        insuranceStatus: 'comprehensive',
        accidentHistory: 'none',
      );
      _labRpm = 4100;
      _labCoolant = 108;
      _labLoad = 82;
      _labThrottle = 65;
      _labSpeed = 28; // High RPM at low speed -> Clutch slip!
      _labStft = 19.5;
      _labVoltage = 12.4;
      _labDrivingMode = 'Risky';
      _labInjectP0300 = true;
      _labInjectP0420 = true;
      _labVibrationScore = 58;
    } else if (idx == 3) {
      // Luxury Depreciation Comparison: BMW 330Li M Sport (3 yrs old vs Maruti/Toyota)
      _labProfile = VehicleProfile(
        registrationNumber: 'HR26 DK 0007',
        brand: 'BMW',
        model: '3 Series Gran Limousine',
        variant: '330Li M Sport',
        type: 'luxury',
        fuelType: 'petrol',
        engineCC: 1998,
        maxRpm: 6500,
        resaleRetention: 0.84,
        oemPrice: 6060000,
        actualPurchasePrice: 6060000,
        oemMileage: 15.39,
        observedMileageKmpl: 12.1,
        registrationYear: yrNow - 3,
        registrationMonth: 6,
        ownershipSerial: 1,
        currentOdometerKm: 29000,
        serviceHistory: 'authorized',
        insuranceStatus: 'comprehensive',
      );
      _labRpm = 1400;
      _labCoolant = 90;
      _labLoad = 28;
      _labThrottle = 20;
      _labSpeed = 60;
      _labStft = 0.5;
      _labVoltage = 14.2;
      _labDrivingMode = 'Normal';
      _labInjectP0300 = false;
      _labInjectP0420 = false;
      _labVibrationScore = 94;
    }

    if (notify && mounted) setState(() {});
  }

  Map<String, double> _drivingFeaturesForMode(String mode) {
    switch (mode) {
      case 'Smooth':
        return {
          'accel_mean': 9.81,
          'accel_std': 0.14,
          'accel_max': 10.12,
          'accel_min': 9.52,
          'accel_range': 0.60,
          'accel_iqr': 0.18,
          'accel_p90': 9.98,
          'accel_p10': 9.64,
          'accel_crest': 1.03,
          'accel_mad': 0.11,
          'gyro_mean': 0.02,
          'gyro_std': 0.01,
          'gyro_max': 0.05,
          'gyro_min': 0.002,
        };
      case 'Normal':
        return {
          'accel_mean': 9.83,
          'accel_std': 0.28,
          'accel_max': 10.65,
          'accel_min': 9.10,
          'accel_range': 1.55,
          'accel_iqr': 0.36,
          'accel_p90': 10.22,
          'accel_p10': 9.48,
          'accel_crest': 1.08,
          'accel_mad': 0.21,
          'gyro_mean': 0.06,
          'gyro_std': 0.03,
          'gyro_max': 0.14,
          'gyro_min': 0.01,
        };
      case 'Aggressive':
        return {
          'accel_mean': 9.98,
          'accel_std': 0.62,
          'accel_max': 12.40,
          'accel_min': 7.85,
          'accel_range': 4.55,
          'accel_iqr': 0.82,
          'accel_p90': 10.88,
          'accel_p10': 9.05,
          'accel_crest': 1.24,
          'accel_mad': 0.49,
          'gyro_mean': 0.24,
          'gyro_std': 0.15,
          'gyro_max': 0.65,
          'gyro_min': 0.03,
        };
      default: // Risky
        return {
          'accel_mean': 10.25,
          'accel_std': 1.38,
          'accel_max': 15.80,
          'accel_min': 5.90,
          'accel_range': 9.90,
          'accel_iqr': 1.85,
          'accel_p90': 12.40,
          'accel_p10': 8.10,
          'accel_crest': 1.52,
          'accel_mad': 1.08,
          'gyro_mean': 0.68,
          'gyro_std': 0.44,
          'gyro_max': 1.75,
          'gyro_min': 0.08,
        };
    }
  }

  Future<void> _runQuickCarScan(TripProvider tripProvider, VehicleProfile profile) async {
    setState(() {
      _scanningObd = true;
      _obdScanStatus = 'Connecting to ELM327 Bluetooth OBD-II & sampling Idle Vibration...';
    });

    final ok = await tripProvider.obdDataSource.connect();
    await Future.delayed(const Duration(milliseconds: 900));

    if (!mounted) return;
    final parsedKmpl = double.tryParse(_knownMileageCtrl.text.trim()) ?? profile.observedMileageKmpl;
    _manualKnownMileage = parsedKmpl;

    final calc = VHSCalculator();
    if (ok) {
      final liveObd = tripProvider.obdDataSource.currentData;
      final vehMl = tripProvider.mlService.evaluateVehicleCondition(liveObd);
      calc.computeOBDScore(obdData: liveObd, profile: profile, mlResult: vehMl);
      calc.setDrivingScore(88.0, profile: profile, tripCount: 1);
      calc.setVibrationScore(tripProvider.vibrationAnalyzer.vibrationScore);
      final finalScore = calc.computeFinalVHS(
        profile.copyWith(observedMileageKmpl: parsedKmpl),
        liveObd: liveObd,
      );

      tripProvider.applyDiagnosticCalibration(
        calibratedVhs: VHSScore(
          overallScore: double.parse(finalScore.toStringAsFixed(1)),
          drivingFactorScore: double.parse(calc.drivingBehaviorScore.toStringAsFixed(1)),
          vehicleFactorScore: double.parse(calc.obdHealthScore.toStringAsFixed(1)),
          componentFactorScore: double.parse(calc.exteriorScore.toStringAsFixed(1)),
          drivingClassification: VHSCalculator.scoreLabel(calc.drivingBehaviorScore),
          vehicleClassification: vehMl.predictedClass,
          timestamp: DateTime.now(),
        ),
        measuredMileageKmpl: parsedKmpl > 0 ? parsedKmpl : null,
      );
      await tripProvider.obdDataSource.disconnect();
    } else {
      // Mid-Life Physical + Baseline Calibration when OBD dongle isn't plugged in yet
      calc.obdHealthScore = 90.0;
      calc.setDrivingScore(86.0, profile: profile, tripCount: 0);
      calc.setVibrationScore(92.0);
      final finalScore = calc.computeFinalVHS(
        profile.copyWith(observedMileageKmpl: parsedKmpl),
      );
      tripProvider.applyDiagnosticCalibration(
        calibratedVhs: VHSScore(
          overallScore: double.parse(finalScore.toStringAsFixed(1)),
          drivingFactorScore: double.parse(calc.drivingBehaviorScore.toStringAsFixed(1)),
          vehicleFactorScore: double.parse(calc.obdHealthScore.toStringAsFixed(1)),
          componentFactorScore: double.parse(calc.exteriorScore.toStringAsFixed(1)),
          drivingClassification: VHSCalculator.scoreLabel(calc.drivingBehaviorScore),
          vehicleClassification: 'Unscanned (Physical Baseline)',
          timestamp: DateTime.now(),
        ),
        measuredMileageKmpl: parsedKmpl > 0 ? parsedKmpl : null,
      );
    }

    setState(() {
      _scanningObd = false;
      _obdChecked = true;
      _obdLiveFound = ok;
      _obdScanStatus = ok
          ? 'Live ELM327 ECU Scan Complete — Real PIDs & DTCs Verified!'
          : 'No Bluetooth OBD Dongle detected right now — Mid-Life Physical & Usage Calibration Computed! (Plug ELM327 in car anytime for live ECU verification)';
    });
  }

  @override
  Widget build(BuildContext context) {
    final settings = Provider.of<SettingsProvider>(context);
    final tripProvider = Provider.of<TripProvider>(context);
    final activeProfile = settings.vehicleProfile;

    return Scaffold(
      backgroundColor: AppColors.darkBg,
      appBar: AppBar(
        title: const Text('SMART DIAGNOSTIC & VALUATION'),
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: AppColors.accentMint,
          labelColor: AppColors.accentMint,
          unselectedLabelColor: AppColors.textSecondary,
          tabs: const [
            Tab(icon: Icon(Icons.fact_check_outlined, size: 18), text: 'My Car Check'),
            Tab(icon: Icon(Icons.science_outlined, size: 18), text: 'ML & Price Lab'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildRealCarQuickCheckTab(context, tripProvider, activeProfile),
          _buildVerificationLabTab(context, tripProvider),
        ],
      ),
    );
  }

  // ═══════════════════════ TAB 1: EASY 3-STEP REAL CAR CHECK ═══════════════════════
  Widget _buildRealCarQuickCheckTab(
    BuildContext context,
    TripProvider tripProvider,
    VehicleProfile? profile,
  ) {
    if (profile == null || profile.brand.isEmpty) {
      return Center(
        child: ElevatedButton.icon(
          onPressed: () => Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const VehicleInfoFormScreen()),
          ),
          icon: const Icon(Icons.directions_car),
          label: const Text('Set Up Your Vehicle First'),
        ),
      );
    }

    final calc = VHSCalculator();
    calc.obdHealthScore = tripProvider.currentVHS.vehicleFactorScore;
    calc.drivingBehaviorScore = tripProvider.currentVHS.drivingFactorScore;
    final effectiveProfile = _manualKnownMileage > 0
        ? profile.copyWith(observedMileageKmpl: _manualKnownMileage)
        : profile;
    final vhs = calc.computeFinalVHS(effectiveProfile);
    final subReport = calc.buildSubsystemReport(profile: effectiveProfile);
    final valReport = calc.computeDetailedValuation(effectiveProfile, vhs);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Explaining how easy testing works for mid-life cars
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.accentMint.withOpacity(0.1),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.accentMint.withOpacity(0.4)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.bolt, color: AppColors.accentMint, size: 20),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      '2-Minute Smart Calibration (${profile.brand} ${profile.model} • ${profile.exactAgeYears.toStringAsFixed(1)} yrs old)',
                      style: const TextStyle(color: AppColors.accentMint, fontWeight: FontWeight.bold, fontSize: 13.5),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              const Text(
                'Installed the app on an older car? No problem:\n'
                '• Step 1: Plug ELM327 OBD dongle & run 15s Stationary ECU + Idle Mount Scan.\n'
                '• Step 2: Enter observed mileage (or drive 2+ km in Live Trip for auto OBD mileage).\n'
                '• Step 3: Update Dent/Paint & Interior condition anytime for exact INR resale valuation.',
                style: TextStyle(color: AppColors.textSecondary, fontSize: 12, height: 1.45),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Step 1 + 2 Action Card
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.cardBgLight,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.divider),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _knownMileageCtrl,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      style: const TextStyle(color: Colors.white),
                      decoration: InputDecoration(
                        labelText: 'Observed Mileage (km/l)',
                        hintText: profile.observedMileageKmpl > 0
                            ? '${profile.observedMileageKmpl}'
                            : 'OEM Claim: ${profile.oemMileage}',
                        filled: true,
                        fillColor: AppColors.cardBg,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  OutlinedButton.icon(
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const VehicleInfoFormScreen()),
                    ),
                    icon: const Icon(Icons.build_circle_outlined, size: 18, color: AppColors.accentMint),
                    label: const Text('Edit 360°\nBody/Seats',
                        style: TextStyle(color: AppColors.accentMint, fontSize: 11.5)),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.accentMint,
                  foregroundColor: Colors.black,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                onPressed: _scanningObd ? null : () => _runQuickCarScan(tripProvider, profile),
                icon: _scanningObd
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.black),
                      )
                    : const Icon(Icons.radar),
                label: Text(
                  _scanningObd ? 'Scanning OBD-II & Sensors...' : 'Run Quick OBD + Mid-Life Health Calibration',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
              if (_obdChecked) ...[
                const SizedBox(height: 10),
                Text(
                  _obdScanStatus,
                  style: TextStyle(
                    color: _obdLiveFound ? AppColors.accentMint : AppColors.warningAmber,
                    fontSize: 12,
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Certified VHS + Valuation Report
        _buildValuationAndHealthCertificate(
          profile: effectiveProfile,
          vhsScore: vhs,
          calc: calc,
          subReport: subReport,
          valReport: valReport,
        ),
      ],
    );
  }

  // ═══════════════════════ TAB 2: ML & VALUATION VERIFICATION LAB ═══════════════════════
  Widget _buildVerificationLabTab(BuildContext context, TripProvider tripProvider) {
    final dtcs = <String>[
      if (_labInjectP0300) 'P0300',
      if (_labInjectP0420) 'P0420',
    ];
    final testObd = OBDData(
      rpm: _labRpm,
      coolantTemp: _labCoolant,
      engineLoad: _labLoad,
      fuelPressure: 310.0,
      vehicleSpeed: _labSpeed,
      throttlePos: _labThrottle,
      intakeAirTemp: 36.0,
      shortTermFuelTrim: _labStft,
      mafRate: 0.0, // Auto-computed from RPM+CC+Load
      batteryVoltage: _labVoltage,
      distanceSinceCodesClearedKm: 1800.0,
      lubOilPressure: 0.0,
      coolantPressure: 0.0,
      lubOilTemp: _labCoolant + 4.0,
      faultCodes: dtcs,
      timestamp: DateTime.now(),
      isSimulated: false,
    );

    final vehMl = tripProvider.mlService.evaluateVehicleCondition(testObd);
    final drvMl = tripProvider.mlService.evaluateDrivingFeatureMap(_drivingFeaturesForMode(_labDrivingMode));

    final calc = VHSCalculator();
    calc.computeOBDScore(obdData: testObd, profile: _labProfile, mlResult: vehMl);
    calc.setDrivingScore(drvMl.continuousScore, mlResult: drvMl, profile: _labProfile, tripCount: 5);
    calc.setVibrationScore(_labVibrationScore);
    final labVhs = calc.computeFinalVHS(_labProfile, liveObd: testObd);
    final subReport = calc.buildSubsystemReport(
      profile: _labProfile,
      obd: testObd,
      harshBrakeCount: _labDrivingMode == 'Risky' ? 7 : (_labDrivingMode == 'Aggressive' ? 4 : 0),
      harshAccelCount: _labDrivingMode == 'Risky' ? 6 : (_labDrivingMode == 'Aggressive' ? 3 : 0),
    );
    final valReport = calc.computeDetailedValuation(_labProfile, labVhs);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Preset Selector Chips
        const Text(
          'Select Real-World Test Scenario (Proves ML & Valuation Accuracy):',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            _presetChip(0, 'My Car / Swift Mint'),
            _presetChip(1, 'Creta 5Yr (Torn Seat + Repaint)'),
            _presetChip(2, 'Nexon (Overheat + P0300 + Clutch Slip)'),
            _presetChip(3, 'BMW 330Li (Luxury Curve)'),
          ],
        ),
        const SizedBox(height: 14),

        // Live ML Ensemble Output Banner
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.cardBgLight,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.accentMint.withOpacity(0.4)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'LIVE ON-DEVICE ML ENSEMBLE OUTPUTS',
                style: TextStyle(
                    color: AppColors.accentMint, fontSize: 11, fontWeight: FontWeight.bold, letterSpacing: 0.8),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: _mlReadoutBox(
                      title: 'Engine OBD RF (${VehicleConditionClassifier.obdModelAccuracyPercent}%)',
                      prediction: vehMl.predictedClass,
                      confidence: '${(vehMl.confidence * 100).toStringAsFixed(1)}%',
                      isGood: vehMl.predictedClass == 'Normal',
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _mlReadoutBox(
                      title: 'Driving ExtraTrees (${DrivingBehaviourClassifier.modelAccuracyPercent}%)',
                      prediction: drvMl.predictedClass,
                      confidence: '${(drvMl.confidence * 100).toStringAsFixed(1)}%',
                      isGood: drvMl.predictedClass == 'Normal',
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // Interactive Telemetry & Condition Controls
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.cardBgLight,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.divider),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Adjust Telemetry & Physical Factors Live:',
                  style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13)),
              _sliderRow('Engine RPM', '${_labRpm.round()} RPM', _labRpm, 600, 6200,
                  (v) => setState(() => _labRpm = v)),
              _sliderRow('Coolant Temp', '${_labCoolant.round()} °C', _labCoolant, 60, 118,
                  (v) => setState(() => _labCoolant = v)),
              _sliderRow('Engine Load', '${_labLoad.round()} %', _labLoad, 10, 100,
                  (v) => setState(() => _labLoad = v)),
              _sliderRow('Vehicle Speed', '${_labSpeed.round()} km/h', _labSpeed, 0, 130,
                  (v) => setState(() => _labSpeed = v)),
              _sliderRow('Fuel Trim (STFT)', '${_labStft.toStringAsFixed(1)} %', _labStft, -25, 25,
                  (v) => setState(() => _labStft = v)),
              const SizedBox(height: 6),
              Row(
                children: [
                  const Text('Driving Style: ', style: TextStyle(color: AppColors.textSecondary, fontSize: 12)),
                  const SizedBox(width: 8),
                  Expanded(
                    child: SegmentedButton<String>(
                      segments: const [
                        ButtonSegment(value: 'Smooth', label: Text('Smooth', style: TextStyle(fontSize: 10))),
                        ButtonSegment(value: 'Normal', label: Text('Normal', style: TextStyle(fontSize: 10))),
                        ButtonSegment(value: 'Aggressive', label: Text('Aggr.', style: TextStyle(fontSize: 10))),
                        ButtonSegment(value: 'Risky', label: Text('Risky', style: TextStyle(fontSize: 10))),
                      ],
                      selected: {_labDrivingMode},
                      onSelectionChanged: (s) => setState(() => _labDrivingMode = s.first),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children: [
                  FilterChip(
                    label: const Text('Inject P0300 Misfire', style: TextStyle(fontSize: 11)),
                    selected: _labInjectP0300,
                    selectedColor: AppColors.dangerCrimson.withOpacity(0.3),
                    onSelected: (v) => setState(() => _labInjectP0300 = v),
                  ),
                  FilterChip(
                    label: const Text('Inject P0420 Cat Fault', style: TextStyle(fontSize: 11)),
                    selected: _labInjectP0420,
                    selectedColor: AppColors.warningAmber.withOpacity(0.3),
                    onSelected: (v) => setState(() => _labInjectP0420 = v),
                  ),
                  FilterChip(
                    label: const Text('Torn Seat (Fati)', style: TextStyle(fontSize: 11)),
                    selected: _labProfile.seatCondition == 'torn',
                    selectedColor: Colors.orange.withOpacity(0.3),
                    onSelected: (v) => setState(() {
                      _labProfile = _labProfile.copyWith(seatCondition: v ? 'torn' : 'mint');
                    }),
                  ),
                  FilterChip(
                    label: const Text('Major Pillar Hit', style: TextStyle(fontSize: 11)),
                    selected: _labProfile.structuralStatus == 'major_damage',
                    selectedColor: AppColors.dangerCrimson.withOpacity(0.3),
                    onSelected: (v) => setState(() {
                      _labProfile = _labProfile.copyWith(structuralStatus: v ? 'major_damage' : 'intact');
                    }),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Resulting Certificate + Price Breakdown
        _buildValuationAndHealthCertificate(
          profile: _labProfile,
          vhsScore: labVhs,
          calc: calc,
          subReport: subReport,
          valReport: valReport,
          activeDtcs: dtcs,
        ),
      ],
    );
  }

  // ═══════════════════════ SHARED CERTIFICATE & ITEMIZED VALUATION UI ═══════════════════════
  Widget _buildValuationAndHealthCertificate({
    required VehicleProfile profile,
    required double vhsScore,
    required VHSCalculator calc,
    required SubsystemHealthReport subReport,
    required DetailedValuationReport valReport,
    List<String> activeDtcs = const [],
  }) {
    final scoreColor = AppColors.getScoreColor(vhsScore);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // 1. Hero VHS + Resale Value Card
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [scoreColor.withOpacity(0.16), AppColors.cardBgLight],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: scoreColor.withOpacity(0.6), width: 1.5),
          ),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${profile.brand} ${profile.model} ${profile.variant}',
                          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          '${profile.registrationNumber.isNotEmpty ? profile.registrationNumber : "UNREGISTERED"} • ${profile.exactAgeYears.toStringAsFixed(1)} Yrs • ${profile.currentOdometerKm} km • ${profile.ownershipSerial}${_ord(profile.ownershipSerial)} Owner',
                          style: const TextStyle(color: AppColors.textSecondary, fontSize: 11.5),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    decoration: BoxDecoration(
                      color: scoreColor.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: scoreColor),
                    ),
                    child: Column(
                      children: [
                        Text(
                          vhsScore.toStringAsFixed(1),
                          style: TextStyle(color: scoreColor, fontSize: 24, fontWeight: FontWeight.bold),
                        ),
                        Text(
                          VHSCalculator.scoreLabel(vhsScore).toUpperCase(),
                          style: TextStyle(color: scoreColor, fontSize: 9, fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              const Divider(color: AppColors.dividerColor),
              const SizedBox(height: 10),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _priceSummaryCol(
                    'Original OEM/Buy',
                    _fmtLakhs(valReport.anchorNewPriceInr),
                    AppColors.textSecondary,
                  ),
                  _priceSummaryCol(
                    'Fair Private Value',
                    _fmtLakhs(valReport.fairPrivateResaleInr),
                    AppColors.accentMint,
                    big: true,
                  ),
                  _priceSummaryCol(
                    'Dealer Trade-In',
                    _fmtLakhs(valReport.dealerTradeInInr),
                    Colors.amberAccent,
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // 2. Itemized INR Price Adjustment Ledger
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.cardBgLight,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.divider),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('TRANSPARENT RESALE PRICE BREAKDOWN',
                  style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13)),
              const SizedBox(height: 10),
              _ledgerRow('Age & Brand Market Base (${valReport.exactAgeYears.toStringAsFixed(1)} yrs)',
                  valReport.standardAgeDepreciatedInr, isBase: true),
              _ledgerRow('Odometer Usage Adjustment (${profile.currentOdometerKm} km)',
                  valReport.odometerAdjustmentInr),
              _ledgerRow('Ownership Serial (${profile.ownershipSerial}${_ord(profile.ownershipSerial)} Owner)',
                  valReport.ownershipAdjustmentInr),
              _ledgerRow('Engine, OBD & Real Mileage Condition', valReport.engineObdAdjustmentInr),
              _ledgerRow('Chassis & Structural Integrity', valReport.structuralAdjustmentInr),
              _ledgerRow('Exterior Dent, Scratch & Paint Zones', valReport.exteriorPaintAdjustmentInr),
              _ledgerRow('Interior Seats, Trim, AC & Electricals', valReport.interiorCabinAdjustmentInr),
              _ledgerRow('Tyres, Battery, Service & Insurance', valReport.tyresBatteryServiceAdjustmentInr),
              _ledgerRow('Driving Style & Mechanical Care', valReport.drivingCareAdjustmentInr),
              const Divider(color: AppColors.dividerColor, height: 18),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Mint Benchmark (Same Year/Model @ 95 VHS)',
                      style: TextStyle(color: AppColors.textMuted, fontSize: 11.5)),
                  Text(_fmtLakhs(valReport.mintConditionBenchmarkInr),
                      style: const TextStyle(color: AppColors.textSecondary, fontWeight: FontWeight.w600, fontSize: 12)),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // 3. 6-Subsystem Mechanical Wear Bars + Diagnostic Findings
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.cardBgLight,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.divider),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('SUBSYSTEM MECHANICAL WEAR & DIAGNOSTICS',
                  style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13)),
              const SizedBox(height: 12),
              _healthBar('Engine, Injectors & Cooling (OBD ML)', subReport.engineAndCoolingHealth),
              _healthBar('Clutch Plate & Gearbox Wear', subReport.clutchAndGearboxHealth),
              _healthBar('Brake Pads, Discs & Tyres', subReport.brakesAndTyresHealth),
              _healthBar('Suspension, Mounts & Alignment', subReport.suspensionAndMountsHealth),
              _healthBar('Chassis Structure & Exterior Body', subReport.bodyAndStructureHealth),
              _healthBar('Interior Seats, AC & Cabin Electronics', subReport.cabinAndElectricalsHealth),
              const SizedBox(height: 10),
              ...activeDtcs.map((code) => Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Text(
                      '⚠️ $code: ${RealOBDService.explainDtc(code)}',
                      style: const TextStyle(color: AppColors.dangerCrimson, fontSize: 12, fontWeight: FontWeight.w600),
                    ),
                  )),
              ...subReport.findings.map((f) => Padding(
                    padding: const EdgeInsets.only(bottom: 5),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('• ', style: TextStyle(color: AppColors.accentMint)),
                        Expanded(
                          child: Text(f, style: const TextStyle(color: AppColors.textSecondary, fontSize: 12)),
                        ),
                      ],
                    ),
                  )),
            ],
          ),
        ),
        const SizedBox(height: 24),
      ],
    );
  }

  Widget _presetChip(int idx, String label) {
    final selected = _selectedPresetIdx == idx;
    return ChoiceChip(
      label: Text(label, style: TextStyle(fontSize: 11.5, color: selected ? Colors.black : Colors.white)),
      selected: selected,
      selectedColor: AppColors.accentMint,
      backgroundColor: AppColors.cardBgLight,
      onSelected: (_) => _applyPreset(idx),
    );
  }

  Widget _mlReadoutBox({
    required String title,
    required String prediction,
    required String confidence,
    required bool isGood,
  }) {
    final c = isGood ? AppColors.accentMint : AppColors.warningAmber;
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppColors.cardBg,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: c.withOpacity(0.5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(color: AppColors.textMuted, fontSize: 10)),
          const SizedBox(height: 4),
          Text('$prediction ($confidence)',
              style: TextStyle(color: c, fontWeight: FontWeight.bold, fontSize: 13)),
        ],
      ),
    );
  }

  Widget _sliderRow(
    String label,
    String valText,
    double value,
    double minV,
    double maxV,
    ValueChanged<double> onChanged,
  ) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          SizedBox(
            width: 105,
            child: Text(label, style: const TextStyle(color: AppColors.textSecondary, fontSize: 11.5)),
          ),
          Expanded(
            child: SliderTheme(
              data: SliderTheme.of(context).copyWith(
                trackHeight: 3,
                thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6),
              ),
              child: Slider(
                value: value.clamp(minV, maxV),
                min: minV,
                max: maxV,
                activeColor: AppColors.accentMint,
                onChanged: onChanged,
              ),
            ),
          ),
          SizedBox(
            width: 68,
            child: Text(valText,
                textAlign: TextAlign.right,
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 11.5)),
          ),
        ],
      ),
    );
  }

  Widget _priceSummaryCol(String label, String val, Color color, {bool big = false}) {
    return Column(
      children: [
        Text(label, style: const TextStyle(color: AppColors.textMuted, fontSize: 10.5)),
        const SizedBox(height: 4),
        Text(
          val,
          style: TextStyle(
            color: color,
            fontSize: big ? 20 : 14.5,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }

  Widget _ledgerRow(String label, double amountInr, {bool isBase = false}) {
    Color c = AppColors.textSecondary;
    String txt;
    if (isBase) {
      txt = _fmtInrExact(amountInr);
      c = Colors.white;
    } else if (amountInr.abs() < 150) {
      txt = '₹0';
    } else if (amountInr > 0) {
      txt = '+${_fmtInrExact(amountInr)}';
      c = AppColors.accentMint;
    } else {
      txt = '-${_fmtInrExact(amountInr.abs())}';
      c = AppColors.dangerCrimson;
    }
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3.5),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Text(label, style: const TextStyle(color: AppColors.textSecondary, fontSize: 12)),
          ),
          Text(txt, style: TextStyle(color: c, fontWeight: FontWeight.w600, fontSize: 12)),
        ],
      ),
    );
  }

  Widget _healthBar(String label, double pct) {
    final c = AppColors.getScoreColor(pct);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(label, style: const TextStyle(color: Colors.white, fontSize: 12)),
              Text('${pct.round()}%', style: TextStyle(color: c, fontWeight: FontWeight.bold, fontSize: 12)),
            ],
          ),
          const SizedBox(height: 4),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: (pct / 100.0).clamp(0.0, 1.0),
              minHeight: 7,
              backgroundColor: AppColors.cardBg,
              valueColor: AlwaysStoppedAnimation<Color>(c),
            ),
          ),
        ],
      ),
    );
  }

  String _fmtLakhs(double inr) {
    if (inr >= 100000) {
      return '₹${(inr / 100000.0).toStringAsFixed(2)}L';
    }
    return '₹${inr.round()}';
  }

  String _fmtInrExact(double inr) {
    final rounded = inr.round();
    if (rounded >= 100000) {
      return '₹${(rounded / 100000.0).toStringAsFixed(2)}L';
    }
    final s = rounded.toString();
    if (s.length <= 3) return '₹$s';
    return '₹${s.substring(0, s.length - 3)},${s.substring(s.length - 3)}';
  }

  String _ord(int n) {
    if (n == 1) return 'st';
    if (n == 2) return 'nd';
    if (n == 3) return 'rd';
    return 'th';
  }
}
