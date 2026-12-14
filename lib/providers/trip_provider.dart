import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import '../core/config/app_config.dart';
import '../models/obd_data.dart';
import '../models/sensor_data.dart';
import '../models/vhs_score.dart';
import '../models/trip_record.dart';
import '../services/obd/obd_data_source.dart';
import '../services/obd/real_obd_service.dart';
import '../services/obd/simulated_obd_service.dart';
import '../services/sensors/phone_sensor_service.dart';
import '../services/sensors/placement_detector.dart';
import '../services/sensors/driving_behavior_analyzer.dart';
import '../services/sensors/vibration_analyzer.dart';
import '../services/ml/ml_inference_service.dart';
import '../services/vhs/vhs_calculator_service.dart';
import '../services/vhs/vhs_calculator.dart';
import '../services/storage/trip_repository.dart';
import 'settings_provider.dart';

/// Hands-Free Automatic Trip Lifecycle State Machine
/// - idle: no active trip session
/// - armed: OBD connected & listening, waiting for movement (duration stays 00:00)
/// - running: actively driving (speed >= 5 km/h for 3s & RPM >= 300)
/// - pausedStop: traffic light / short stop (speed < 2 km/h for >= 5s; duration pauses)
enum TripState { idle, armed, running, pausedStop }

enum OBDConnectionState { liveObd, obdUnavailable }

/// Provider controlling hands-free automatic trip telemetry, ML ensemble fusion, and 8-factor VHS scoring
class TripProvider extends ChangeNotifier {
  final SettingsProvider settingsProvider;
  final TripRepository tripRepository;

  final RealOBDService _realObdService = RealOBDService();
  final SimulatedOBDService _simulatedObdService = SimulatedOBDService();
  bool _isTestingMode = false; // Default: false = Strict Real Car Mode (OBD required)
  OBDDataSource get _obdDataSource => _isTestingMode ? _simulatedObdService : _realObdService;
  final PhoneSensorService _sensorService = PhoneSensorService();
  final PlacementDetector _placementDetector = PlacementDetector();
  late final DrivingBehaviorAnalyzer _behaviorAnalyzer;
  late final VibrationAnalyzer _vibrationAnalyzer;
  late final MLInferenceService _mlService;
  late final VHSCalculatorService _vhsCalculatorService;
  final VHSCalculator _vhsCalculator = VHSCalculator();

  StreamSubscription<OBDData>? _obdSubscription;
  StreamSubscription<SensorData>? _sensorSubscription;
  StreamSubscription<PhonePlacement>? _placementSubscription;
  Timer? _tripTimer;

  // Broadcast stream when a trip auto-ends & auto-saves (Engine OFF or 3-min stationary timeout)
  final StreamController<TripRecord> _autoSavedTripController =
      StreamController<TripRecord>.broadcast();
  Stream<TripRecord> get autoSavedTripStream => _autoSavedTripController.stream;

  // Broadcast stream when a bounded trip segment auto-saves and rolls seamlessly into the next segment
  final StreamController<TripRecord> _segmentSavedController =
      StreamController<TripRecord>.broadcast();
  Stream<TripRecord> get segmentSavedStream => _segmentSavedController.stream;

  TripState _state = TripState.idle;
  OBDConnectionState _obdConnectionState = OBDConnectionState.obdUnavailable;
  OBDData _currentObd = OBDData.initial();
  SensorData _currentSensor = SensorData.initial();
  VHSScore _currentVHS = VHSScore.initial();
  DrivingMLResult? _latestDrivingML;
  VehicleMLResult? _latestVehicleML;

  // Active Trip Metrics
  DateTime? _tripStartTime;
  int _elapsedSeconds = 0; // Active driving seconds (pauses during armed & pausedStop)
  double _accumulatedDistanceKm = 0.0;
  double _maxRpmSeen = 0.0;
  double _maxGForceSeen = 0.0;
  final List<double> _drivingScoresList = [];
  final List<double> _vehicleScoresList = [];
  final List<double> _mileageSamples = [];
  final Set<String> _detectedFaultsSet = {};
  final List<ScoreTimelinePoint> _timelinePoints = [];
  int _speedMismatchSeconds = 0;
  bool _speedSpoofFlagged = false;

  // Hands-free FSM dwell counters & bounded auto-segmentation
  int _movingStartSeconds = 0;
  int _resumeMovingSeconds = 0;
  int _stopDwellSeconds = 0;
  int _engineOffSeconds = 0;
  int _segmentNumber = 1;
  bool _isStopping = false;
  bool _isRollingSegment = false;
  String? _lastAutoEventNotice;

  PhonePlacement _currentPlacement = PhonePlacement.unknown;

  // Literature-backed UBI thresholds + bounded segment limits
  static const double _autoStartSpeedKmh = 5.0;
  static const int _autoStartConfirmSeconds = 3;
  static const double _stopSpeedKmh = 2.0;
  static const int _stopPauseSeconds = 5;
  static const int _resumeConfirmSeconds = 2;
  static const int _engineOffAutoEndSeconds = 10;
  static const int _stationaryAutoEndSeconds = 180; // 3 minutes
  static const int _minRealTripSeconds = 30;        // Discard micro-trips < 30s
  static const int _realSegmentMaxSeconds = 900;    // 15 minutes
  static const double _realSegmentMaxKm = 10.0;     // 10 km
  static const int _testingSegmentMaxSeconds = 90;  // 90 seconds in Testing Mode

  TripProvider({
    required this.settingsProvider,
    required this.tripRepository,
  }) {
    _behaviorAnalyzer = DrivingBehaviorAnalyzer(placementDetector: _placementDetector);
    _vibrationAnalyzer = VibrationAnalyzer(placementDetector: _placementDetector);
    _mlService = MLInferenceService();
    _mlService.loadModels();
    _vhsCalculatorService = VHSCalculatorService(_mlService);
    settingsProvider.addListener(_onProfileChanged);
    _refreshStaticBaselineVHS();
  }

  void _onProfileChanged() {
    if (_state == TripState.idle) {
      _refreshStaticBaselineVHS();
    }
  }

  /// Computes accurate Mid-Life Baseline VHS immediately when a vehicle profile is loaded or edited!
  void _refreshStaticBaselineVHS() {
    final profile = settingsProvider.vehicleProfile;
    if (profile == null || profile.brand.isEmpty) return;

    _vhsCalculator.obdHealthScore = 92.0;
    _vhsCalculator.setDrivingScore(86.0, profile: profile, tripCount: 0);
    _vhsCalculator.setVibrationScore(92.0);
    final overall = _vhsCalculator.computeFinalVHS(profile);

    _currentVHS = VHSScore(
      overallScore: double.parse(overall.toStringAsFixed(1)),
      drivingFactorScore: double.parse(_vhsCalculator.drivingBehaviorScore.toStringAsFixed(1)),
      vehicleFactorScore: double.parse(_vhsCalculator.obdHealthScore.toStringAsFixed(1)),
      componentFactorScore: double.parse(
        ((_vhsCalculator.structuralScore * 0.35) +
                (_vhsCalculator.exteriorScore * 0.25) +
                (_vhsCalculator.interiorScore * 0.20) +
                (_vhsCalculator.componentWearScore * 0.20))
            .toStringAsFixed(1),
      ),
      drivingClassification: VHSCalculator.scoreLabel(_vhsCalculator.drivingBehaviorScore),
      vehicleClassification: VHSCalculator.scoreLabel(_vhsCalculator.obdHealthScore),
      timestamp: DateTime.now(),
    );
    notifyListeners();
  }

  TripState get state => _state;
  bool get isTripIdle => _state == TripState.idle;
  bool get isArmed => _state == TripState.armed;
  bool get isDriving => _state == TripState.running;
  bool get isPausedAtStop => _state == TripState.pausedStop;
  bool get isTripRunning => _state != TripState.idle;

  String get tripStateLabel {
    switch (_state) {
      case TripState.armed:
        return 'Armed — Start Driving';
      case TripState.running:
        return 'Driving';
      case TripState.pausedStop:
        return 'Paused at Stop';
      case TripState.idle:
        return 'Idle';
    }
  }

  OBDData get currentObd => _currentObd;
  SensorData get currentSensor => _currentSensor;
  VHSScore get currentVHS => _currentVHS;
  DrivingMLResult? get latestDrivingML => _latestDrivingML;
  VehicleMLResult? get latestVehicleML => _latestVehicleML;
  VHSCalculator get vhsCalculator => _vhsCalculator;
  MLInferenceService get mlService => _mlService;
  bool get isTestingMode => AppConfig.isTestingBuild && _isTestingMode;
  int get stopDwellSeconds => _stopDwellSeconds;
  int get engineOffSeconds => _engineOffSeconds;
  int get segmentNumber => _segmentNumber;
  int get segmentMaxSeconds => _isTestingMode ? _testingSegmentMaxSeconds : _realSegmentMaxSeconds;
  double get segmentMaxKm => _realSegmentMaxKm;
  String? get lastAutoEventNotice => _lastAutoEventNotice;

  void setTestingMode(bool enabled) {
    if (AppConfig.isProductionBuild) {
      _isTestingMode = false;
      return;
    }
    if (_state != TripState.idle) return;
    _isTestingMode = enabled;
    notifyListeners();
  }

  OBDDataSource get obdDataSource => _obdDataSource;
  OBDConnectionState get obdConnectionState => _obdConnectionState;
  PhonePlacement get currentPlacement => _currentPlacement;
  bool get isOrientationLocked => _placementDetector.isOrientationLocked;

  int get elapsedSeconds => _elapsedSeconds;
  double get accumulatedDistanceKm => _accumulatedDistanceKm;

  bool get isOBDUnavailable => _obdConnectionState == OBDConnectionState.obdUnavailable;
  bool get isLiveOBD => _obdConnectionState == OBDConnectionState.liveObd;
  bool get isPhoneOnDashboard => _currentPlacement == PhonePlacement.dashboard;

  DrivingBehaviorAnalyzer get behaviorAnalyzer => _behaviorAnalyzer;
  VibrationAnalyzer get vibrationAnalyzer => _vibrationAnalyzer;

  String get formattedDuration {
    final minutes = _elapsedSeconds ~/ 60;
    final seconds = _elapsedSeconds % 60;
    return '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
  }

  int get minimumValidSeconds => _isTestingMode ? 10 : _minRealTripSeconds;

  bool get hasMetMinimumDuration => _elapsedSeconds >= minimumValidSeconds;
  bool get hasMoved => _accumulatedDistanceKm >= (_isTestingMode ? 0.01 : 0.05);
  bool get isSpeedSpoofFlagged => _speedSpoofFlagged;
  bool get isValidTrip => hasMetMinimumDuration && hasMoved && !_speedSpoofFlagged;

  /// Apply calibrated VHS from Smart Diagnostic Test directly to active session
  void applyDiagnosticCalibration({
    required VHSScore calibratedVhs,
    double? measuredMileageKmpl,
  }) {
    _currentVHS = calibratedVhs;
    if (measuredMileageKmpl != null &&
        measuredMileageKmpl > 1.0 &&
        settingsProvider.vehicleProfile != null) {
      final updated = settingsProvider.vehicleProfile!.copyWith(
        observedMileageKmpl: double.parse(measuredMileageKmpl.toStringAsFixed(1)),
      );
      settingsProvider.updateVehicleProfile(updated);
    }
    notifyListeners();
  }

  Future<String?> startTestingTrip() {
    return startTrip(connectionState: OBDConnectionState.liveObd);
  }

  Future<String?> startTrip({required OBDConnectionState connectionState}) async {
    if (_state != TripState.idle) return 'Trip already active';

    if (!_isTestingMode) {
      if (connectionState == OBDConnectionState.obdUnavailable) {
        return 'REAL CAR MODE: OBD-II Bluetooth dongle is required to start a live trip.\n\n'
            '• Plug ELM327 into your car OBD-II port & turn ignition ON.\n'
            '• To test without a car, switch ON "For Testing Purpose" mode on the Dashboard.';
      }

      final connected = await _realObdService.connect();
      if (!connected) {
        return 'Could not find a live Bluetooth ELM327 OBD-II dongle.\n\n'
            '1. Plug ELM327 into the OBD-II port under the steering column.\n'
            '2. Start your car engine & enable Phone Bluetooth.\n'
            '3. No car right now? Turn ON "For Testing Purpose" mode on Dashboard.';
      }

      bool engineRunning = false;
      for (int i = 0; i < 6; i++) {
        await Future.delayed(const Duration(milliseconds: 500));
        if (_realObdService.currentData.rpm >= 300) {
          engineRunning = true;
          break;
        }
      }

      if (!engineRunning) {
        await _realObdService.disconnect();
        return 'OBD connected, but Engine RPM is 0. Start your car engine to begin a Real Trip.';
      }
    } else {
      await _simulatedObdService.connect();
    }

    _obdConnectionState = connectionState;
    // Real Car Mode starts in ARMED (hands-free: duration stays 00:00 until car moves >= 5 km/h for 3s).
    // Testing Mode starts directly in RUNNING for instant demo & testing.
    _state = _isTestingMode ? TripState.running : TripState.armed;
    _tripStartTime = _isTestingMode ? DateTime.now() : null;
    _elapsedSeconds = 0;
    _accumulatedDistanceKm = 0.0;
    _maxRpmSeen = _obdDataSource.currentData.rpm;
    _maxGForceSeen = 0.0;
    _speedMismatchSeconds = 0;
    _speedSpoofFlagged = false;
    _movingStartSeconds = 0;
    _resumeMovingSeconds = 0;
    _stopDwellSeconds = 0;
    _engineOffSeconds = 0;
    _segmentNumber = 1;
    _isRollingSegment = false;
    _lastAutoEventNotice = null;
    _drivingScoresList.clear();
    _vehicleScoresList.clear();
    _mileageSamples.clear();
    _detectedFaultsSet.clear();
    _timelinePoints.clear();

    _mlService.resetBuffer();
    _behaviorAnalyzer.reset();
    _vibrationAnalyzer.reset();

    _placementDetector.setTestingLocked(_isTestingMode);
    _placementDetector.start();
    await _placementSubscription?.cancel();
    _placementSubscription = _placementDetector.placementStream.listen((p) {
      _currentPlacement = p;
      notifyListeners();
    });

    _behaviorAnalyzer.start();
    _vibrationAnalyzer.start();

    _obdSubscription = _obdDataSource.obdDataStream.listen(_onObdUpdate);

    if (!_isTestingMode) {
      await _sensorService.startListening();
      _sensorSubscription = _sensorService.sensorStream.listen(_onSensorUpdate);
    } else {
      _currentPlacement = PhonePlacement.dashboard;
    }

    final profile = settingsProvider.vehicleProfile;
    if (profile != null) {
      _vhsCalculator.computeAgeScore(profile);
      _vhsCalculator.computeMileageScore(profile);
      _vhsCalculator.computeComponentScore(profile);
    }

    _tripTimer?.cancel();
    _tripTimer = Timer.periodic(const Duration(seconds: 1), _onTripTick);

    notifyListeners();
    return null;
  }

  void _onTripTick(Timer timer) {
    if (_state == TripState.idle || _isStopping) return;

    final double speedKmh = _isTestingMode
        ? (_state == TripState.pausedStop ? 0.0 : max(32.0, _currentObd.vehicleSpeed))
        : max(_currentSensor.gpsSpeed, _currentObd.vehicleSpeed);
    final double rpm = _currentObd.rpm;

    // Suppress haptic pickup warnings when car is stopped/armed/paused; enable only while moving
    _placementDetector.setVehicleMoving(speedKmh >= 5.0 && _state == TripState.running);

    // ── STATE 1: ARMED (Real Car Mode — waiting for vehicle movement) ──
    if (_state == TripState.armed) {
      if (speedKmh >= _autoStartSpeedKmh && rpm >= 300) {
        _movingStartSeconds++;
        if (_movingStartSeconds >= _autoStartConfirmSeconds) {
          _state = TripState.running;
          _tripStartTime = DateTime.now();
          _movingStartSeconds = 0;
          _stopDwellSeconds = 0;
          _engineOffSeconds = 0;
          _lastAutoEventNotice = 'Trip auto-started on movement';
        }
      } else {
        _movingStartSeconds = 0;
      }

      // If engine turned off while still armed before ever moving, cancel cleanly
      if (rpm < 100) {
        _engineOffSeconds++;
        if (_engineOffSeconds >= _engineOffAutoEndSeconds) {
          _autoEndTrip('Engine OFF before trip started');
          return;
        }
      } else {
        _engineOffSeconds = 0;
      }

      notifyListeners();
      return;
    }

    // ── STATE 2: PAUSED AT STOP (traffic light / short stop) ──
    if (_state == TripState.pausedStop) {
      _stopDwellSeconds++;

      if (!_isTestingMode) {
        // Engine OFF detection
        if (rpm < 100) {
          _engineOffSeconds++;
          if (_engineOffSeconds >= _engineOffAutoEndSeconds) {
            _autoEndTrip('Engine OFF detected — trip auto-saved');
            return;
          }
        } else {
          _engineOffSeconds = 0;
        }

        // 3-minute stationary dwell timeout -> auto-end & save
        if (_stopDwellSeconds >= _stationaryAutoEndSeconds) {
          _autoEndTrip('Stationary for 3 min — trip auto-saved');
          return;
        }

        // Auto-resume when vehicle starts moving again (>= 5 km/h for 2s)
        if (speedKmh >= _autoStartSpeedKmh && rpm >= 300) {
          _resumeMovingSeconds++;
          if (_resumeMovingSeconds >= _resumeConfirmSeconds) {
            _state = TripState.running;
            _stopDwellSeconds = 0;
            _resumeMovingSeconds = 0;
            _lastAutoEventNotice = 'Resumed driving';
          }
        } else {
          _resumeMovingSeconds = 0;
        }
      }

      notifyListeners();
      return;
    }

    // ── STATE 3: RUNNING (Active Driving) ──
    _elapsedSeconds++;
    _accumulatedDistanceKm += (speedKmh / 3600.0);
    _behaviorAnalyzer.updateActiveDuration(_elapsedSeconds);

    if (_isTestingMode) {
      final hasFault = _currentObd.faultCodes.isNotEmpty;
      final syntheticSensor = SensorData(
        accelX: hasFault ? 1.8 : 0.35,
        accelY: hasFault ? 2.4 : 0.45,
        accelZ: 9.81,
        gyroX: 0.05,
        gyroY: 0.04,
        gyroZ: hasFault ? 0.35 : 0.08,
        gpsSpeed: speedKmh,
        latitude: 26.9124 + (_elapsedSeconds * 0.0001),
        longitude: 75.7873 + (_elapsedSeconds * 0.0001),
        timestamp: DateTime.now(),
      );
      _onSensorUpdate(syntheticSensor);
    } else {
      // Engine OFF check while running
      if (rpm < 100) {
        _engineOffSeconds++;
        if (_engineOffSeconds >= _engineOffAutoEndSeconds) {
          _autoEndTrip('Engine OFF detected — trip auto-saved');
          return;
        }
      } else {
        _engineOffSeconds = 0;
      }

      // Traffic stop detection (speed < 2 km/h for >= 5s -> pause duration, keep trip alive!)
      if (speedKmh < _stopSpeedKmh) {
        _stopDwellSeconds++;
        if (_stopDwellSeconds >= _stopPauseSeconds) {
          _state = TripState.pausedStop;
          _resumeMovingSeconds = 0;
          _lastAutoEventNotice = 'Paused at stop (trip stays active)';
        }
      } else {
        _stopDwellSeconds = 0;
      }
    }

    if (!_isTestingMode) {
      if ((_currentSensor.gpsSpeed - _currentObd.vehicleSpeed).abs() > 25.0 &&
          (_currentSensor.gpsSpeed > 15.0 || _currentObd.vehicleSpeed > 15.0)) {
        _speedMismatchSeconds++;
        if (_speedMismatchSeconds >= 20 && !_speedSpoofFlagged) {
          _speedSpoofFlagged = true;
          _lastAutoEventNotice = 'Trip flagged: GPS vs OBD speed spoofing mismatch detected.';
        }
      } else if (_speedMismatchSeconds > 0) {
        _speedMismatchSeconds--;
      }
    }

    if (_elapsedSeconds % 5 == 0) {
      _timelinePoints.add(ScoreTimelinePoint(
        elapsedSeconds: _elapsedSeconds,
        score: double.parse(_currentVHS.overallScore.toStringAsFixed(1)),
      ));
    }

    // Bounded Automatic Trip Segmentation:
    // Real Car Mode: 15 min (900s) OR 10 km | Testing Mode: 90s
    final bool hitSegmentCap = _isTestingMode
        ? _elapsedSeconds >= _testingSegmentMaxSeconds
        : (_elapsedSeconds >= _realSegmentMaxSeconds ||
            _accumulatedDistanceKm >= _realSegmentMaxKm);
    if (hitSegmentCap && !_isRollingSegment) {
      _rolloverSegment();
      return;
    }

    notifyListeners();
  }

  /// Auto-saves the completed trip segment and seamlessly rolls into the next segment
  /// without disconnecting OBD or interrupting live monitoring.
  Future<void> _rolloverSegment() async {
    if (_isRollingSegment || _isStopping || _state == TripState.idle) return;
    _isRollingSegment = true;

    try {
      final completedSegNum = _segmentNumber;
      final savedSegment = _speedSpoofFlagged ? null : await _persistCurrentTripRecord();

      if (savedSegment != null && !_segmentSavedController.isClosed) {
        _segmentSavedController.add(savedSegment);
      }

      // Seamlessly roll into the next segment while keeping OBD & sensors alive
      _segmentNumber = completedSegNum + 1;
      _tripStartTime = DateTime.now();
      _elapsedSeconds = 0;
      _accumulatedDistanceKm = 0.0;
      _maxRpmSeen = _currentObd.rpm;
      _maxGForceSeen = 0.0;
      _speedMismatchSeconds = 0;
      _speedSpoofFlagged = false;
      _drivingScoresList.clear();
      _vehicleScoresList.clear();
      _mileageSamples.clear();
      _timelinePoints.clear();
      _behaviorAnalyzer.reset();
      _vibrationAnalyzer.reset();
      _lastAutoEventNotice =
          'Segment #$completedSegNum auto-saved! Now recording Segment #$_segmentNumber';
    } finally {
      _isRollingSegment = false;
      notifyListeners();
    }
  }

  Future<void> _autoEndTrip(String reason) async {
    if (_isStopping || _state == TripState.idle) return;
    _lastAutoEventNotice = reason;
    final saved = await stopTrip();
    if (saved != null && !_autoSavedTripController.isClosed) {
      _autoSavedTripController.add(saved);
    }
  }

  // ── Testing Mode Interactive Driving Event & Lifecycle Simulators ──

  /// Simulates 'harsh_brake' | 'harsh_accel' | 'sharp_turn' in Testing Mode
  void simulateDrivingEvent(String eventType) {
    if (!_isTestingMode || _state != TripState.running) return;

    DrivingEvent event;
    SensorData spikeSensor;

    switch (eventType) {
      case 'harsh_brake':
        event = DrivingEvent.harshBraking;
        _lastAutoEventNotice = 'Simulated Harsh Brake (-0.55G)';
        spikeSensor = SensorData(
          accelX: 0.4,
          accelY: -5.4,
          accelZ: 9.81,
          gyroX: 0.1,
          gyroY: 0.15,
          gyroZ: 0.12,
          gpsSpeed: max(10.0, _currentObd.vehicleSpeed - 15.0),
          latitude: 26.9124 + (_elapsedSeconds * 0.0001),
          longitude: 75.7873 + (_elapsedSeconds * 0.0001),
          timestamp: DateTime.now(),
        );
        break;
      case 'harsh_accel':
        event = DrivingEvent.harshAcceleration;
        _lastAutoEventNotice = 'Simulated Hard Acceleration (+0.48G)';
        spikeSensor = SensorData(
          accelX: 0.3,
          accelY: 4.7,
          accelZ: 9.81,
          gyroX: 0.08,
          gyroY: 0.12,
          gyroZ: 0.10,
          gpsSpeed: _currentObd.vehicleSpeed + 14.0,
          latitude: 26.9124 + (_elapsedSeconds * 0.0001),
          longitude: 75.7873 + (_elapsedSeconds * 0.0001),
          timestamp: DateTime.now(),
        );
        break;
      case 'sharp_turn':
      default:
        event = DrivingEvent.sharpCorner;
        _lastAutoEventNotice = 'Simulated Sharp Turn (0.52G lateral)';
        spikeSensor = SensorData(
          accelX: 5.1,
          accelY: 0.6,
          accelZ: 9.81,
          gyroX: 0.12,
          gyroY: 0.10,
          gyroZ: 1.65,
          gpsSpeed: max(18.0, _currentObd.vehicleSpeed),
          latitude: 26.9124 + (_elapsedSeconds * 0.0001),
          longitude: 75.7873 + (_elapsedSeconds * 0.0001),
          timestamp: DateTime.now(),
        );
        break;
    }

    _behaviorAnalyzer.recordSimulatedEvent(event);
    _onSensorUpdate(spikeSensor);
    notifyListeners();
  }

  /// Toggles Traffic Stop pause/resume in Testing Mode so the hands-free pause state can be demoed
  void simulateTrafficStop() {
    if (!_isTestingMode) return;
    if (_state == TripState.running) {
      _state = TripState.pausedStop;
      _stopDwellSeconds = _stopPauseSeconds;
      _currentObd = _currentObd.copyWith(vehicleSpeed: 0.0, rpm: 780.0);
      _lastAutoEventNotice = 'Simulated Traffic Stop — duration paused';
      notifyListeners();
    } else if (_state == TripState.pausedStop) {
      _state = TripState.running;
      _stopDwellSeconds = 0;
      _currentObd = _currentObd.copyWith(vehicleSpeed: 38.0, rpm: 1950.0);
      _lastAutoEventNotice = 'Resumed Driving from Traffic Stop';
      notifyListeners();
    }
  }

  /// Simulates Engine OFF (RPM = 0) in Testing Mode to trigger auto-end & auto-save
  Future<TripRecord?> simulateEngineOff() async {
    if (!_isTestingMode || _state == TripState.idle) return null;
    _currentObd = _currentObd.copyWith(rpm: 0.0, vehicleSpeed: 0.0);
    _lastAutoEventNotice = 'Simulated Engine OFF — auto-saving trip';
    notifyListeners();
    final saved = await stopTrip();
    if (saved != null && !_autoSavedTripController.isClosed) {
      _autoSavedTripController.add(saved);
    }
    return saved;
  }

  void _onObdUpdate(OBDData obd) {
    if (_isTestingMode && _state == TripState.pausedStop) {
      // Keep simulated traffic stop speed at 0 while paused
      _currentObd = obd.copyWith(vehicleSpeed: 0.0, rpm: 780.0);
    } else {
      _currentObd = obd;
    }
    if (_currentObd.rpm > _maxRpmSeen) _maxRpmSeen = _currentObd.rpm;
    _detectedFaultsSet.addAll(_currentObd.faultCodes);

    final profile = settingsProvider.vehicleProfile;
    final instKmpl = _currentObd.estimateInstantMileageKmpl(
      engineCC: profile?.engineCC ?? 1200,
      fuelType: profile?.fuelType ?? 'petrol',
    );
    if (instKmpl > 2.0) {
      _mileageSamples.add(instKmpl);
    }

    _latestVehicleML = _mlService.evaluateVehicleCondition(_currentObd);
    _recalculateVHS();
  }

  void _onSensorUpdate(SensorData sensor) {
    _currentSensor = sensor;
    if (sensor.totalGForce > _maxGForceSeen) _maxGForceSeen = sensor.totalGForce;
    _latestDrivingML = _mlService.evaluateDrivingBehavior(sensor);
    _recalculateVHS();
  }

  void _recalculateVHS() {
    final profile = settingsProvider.vehicleProfile;

    if (profile != null && profile.brand.isNotEmpty) {
      _vhsCalculator.computeOBDScore(
        obdData: _currentObd,
        profile: profile,
        mlResult: _latestVehicleML,
      );
      _vhsCalculator.setDrivingScore(
        _behaviorAnalyzer.summary.behaviorScore,
        mlResult: _latestDrivingML,
        profile: profile,
        tripCount: 5,
      );
      _vhsCalculator.setVibrationScore(_vibrationAnalyzer.vibrationScore);
      final overall = _vhsCalculator.computeFinalVHS(profile, liveObd: _currentObd);

      final physicalComposite = (_vhsCalculator.structuralScore * 0.35) +
          (_vhsCalculator.exteriorScore * 0.25) +
          (_vhsCalculator.interiorScore * 0.20) +
          (_vhsCalculator.componentWearScore * 0.20);

      _currentVHS = VHSScore(
        overallScore: double.parse(overall.toStringAsFixed(1)),
        drivingFactorScore: double.parse(_vhsCalculator.drivingBehaviorScore.toStringAsFixed(1)),
        vehicleFactorScore: double.parse(_vhsCalculator.obdHealthScore.toStringAsFixed(1)),
        componentFactorScore: double.parse(physicalComposite.toStringAsFixed(1)),
        drivingClassification:
            _latestDrivingML?.predictedClass ?? _behaviorAnalyzer.summary.drivingClassification,
        vehicleClassification:
            _latestVehicleML?.predictedClass ?? VHSCalculator.scoreLabel(_vhsCalculator.obdHealthScore),
        timestamp: DateTime.now(),
      );
    } else {
      final compScore = settingsProvider.componentWearScore;
      _currentVHS = _vhsCalculatorService.calculateScore(
        _currentObd,
        _currentSensor,
        componentScore: compScore,
      );
    }

    if (_state == TripState.running) {
      _drivingScoresList.add(_currentVHS.drivingFactorScore);
      _vehicleScoresList.add(_currentVHS.vehicleFactorScore);
    }
    notifyListeners();
  }

  Future<TripRecord?> stopTrip() async {
    if (_state == TripState.idle || _isStopping) return null;
    _isStopping = true;

    _state = TripState.idle;
    _tripTimer?.cancel();
    _placementDetector.setVehicleMoving(false);
    _placementDetector.stop();
    _behaviorAnalyzer.stop();
    _vibrationAnalyzer.stop();

    await _placementSubscription?.cancel();
    await _obdSubscription?.cancel();
    await _sensorSubscription?.cancel();
    await _obdDataSource.disconnect();
    await _sensorService.stopListening();

    if (!isValidTrip) {
      // Strict Trip Verification: reject spoofed/micro/stationary trips so they never count toward 1/3 -> 3/3
      if (_speedSpoofFlagged) {
        _lastAutoEventNotice = 'Trip flagged: GPS vs OBD speed spoofing mismatch detected.';
      } else if (!hasMetMinimumDuration) {
        _lastAutoEventNotice =
            'Trip rejected: active driving (${_elapsedSeconds}s) below minimum (${minimumValidSeconds}s)';
      } else {
        _lastAutoEventNotice =
            'Trip rejected: insufficient movement (${_accumulatedDistanceKm.toStringAsFixed(2)} km)';
      }
      _isStopping = false;
      notifyListeners();
      return null;
    }

    final tripRecord = await _persistCurrentTripRecord();
    _isStopping = false;
    notifyListeners();
    return tripRecord;
  }

  /// Removes only simulated test trips (isSimulated == true) from storage, preserving real OBD trips.
  Future<int> clearTestTrips() async {
    final allTrips = await tripRepository.getAllTrips();
    int removed = 0;
    for (final trip in allTrips) {
      if (trip.isSimulated) {
        await tripRepository.deleteTrip(trip.id);
        removed++;
      }
    }
    notifyListeners();
    return removed;
  }

  /// Builds & saves the current trip (or segment) record to TripRepository
  Future<TripRecord?> _persistCurrentTripRecord() async {
    final endTime = DateTime.now();
    final startTime = _tripStartTime ?? endTime.subtract(Duration(seconds: _elapsedSeconds));

    final avgDriving = _drivingScoresList.isEmpty
        ? 90.0
        : _drivingScoresList.reduce((a, b) => a + b) / _drivingScoresList.length;

    final avgVehicle = _vehicleScoresList.isEmpty
        ? 90.0
        : _vehicleScoresList.reduce((a, b) => a + b) / _vehicleScoresList.length;

    // Auto-update vehicle's observed real mileage & odometer ONLY after a REAL car trip!
    final profile = settingsProvider.vehicleProfile;
    if (profile != null && !_isTestingMode) {
      double updatedKmpl = profile.observedMileageKmpl;
      if (_mileageSamples.length >= 5) {
        final tripKmpl = _mileageSamples.reduce((a, b) => a + b) / _mileageSamples.length;
        updatedKmpl = updatedKmpl > 0 ? (updatedKmpl * 0.7 + tripKmpl * 0.3) : tripKmpl;
      }
      final newOdo = profile.currentOdometerKm + _accumulatedDistanceKm.round();
      await settingsProvider.updateVehicleProfile(
        profile.copyWith(
          currentOdometerKm: newOdo,
          observedMileageKmpl: double.parse(updatedKmpl.toStringAsFixed(1)),
        ),
      );
    }

    final bhsSummary = _behaviorAnalyzer.summary;
    final dominantVibration = _vibrationAnalyzer.currentLevel == VibrationLevel.high
        ? 'High'
        : _vibrationAnalyzer.currentLevel == VibrationLevel.medium
            ? 'Medium'
            : 'Low';

    double finalScore = _currentVHS.overallScore;
    if (finalScore == 0) {
      finalScore = (avgDriving * 0.4) +
          (avgVehicle * 0.4) +
          (settingsProvider.componentWearScore * 0.2);
    }

    if (_timelinePoints.isEmpty) {
      _timelinePoints.add(const ScoreTimelinePoint(elapsedSeconds: 0, score: 92.0));
      _timelinePoints.add(ScoreTimelinePoint(
        elapsedSeconds: _elapsedSeconds,
        score: double.parse(finalScore.toStringAsFixed(1)),
      ));
    }

    final tripRecord = TripRecord(
      id: 'trip_${DateTime.now().millisecondsSinceEpoch}',
      startTime: startTime,
      endTime: endTime,
      durationSeconds: max(1, _elapsedSeconds),
      distanceKm: double.parse(_accumulatedDistanceKm.toStringAsFixed(2)),
      finalVHSScore: double.parse(finalScore.toStringAsFixed(1)),
      bhsScore: double.parse(bhsSummary.behaviorScore.toStringAsFixed(1)),
      avgDrivingScore: double.parse(avgDriving.toStringAsFixed(1)),
      avgVehicleScore: double.parse(avgVehicle.toStringAsFixed(1)),
      primaryDrivingClass: _currentVHS.drivingClassification,
      primaryVehicleClass: _currentVHS.vehicleClassification,
      maxRpm: double.parse(_maxRpmSeen.toStringAsFixed(0)),
      maxGForce: double.parse(_maxGForceSeen.toStringAsFixed(2)),
      detectedFaults: List.unmodifiable(_detectedFaultsSet),
      scoreTimeline: List.unmodifiable(_timelinePoints),
      isSimulated: _isTestingMode,
      obdMode: _isTestingMode ? 'testing_simulated' : _obdConnectionState.name,
      isRejected: false,
      rejectionReason: '',
      vehicleId: profile != null ? '${profile.brand} ${profile.model}' : '',
      vibrationScore: double.parse(_vibrationAnalyzer.vibrationScore.toStringAsFixed(1)),
      harshBrakingCount: bhsSummary.harshBrakingCount,
      harshAccelCount: bhsSummary.harshAccelCount,
      sharpCornerCount: bhsSummary.sharpCornerCount,
      vibrationLevel: dominantVibration,
    );

    await tripRepository.saveTrip(tripRecord);
    return tripRecord;
  }

  void injectTestFault(String dtc) => _obdDataSource.injectFaultCode(dtc);
  void clearTestFaults() => _obdDataSource.clearFaultCodes();

  @override
  void dispose() {
    settingsProvider.removeListener(_onProfileChanged);
    _tripTimer?.cancel();
    _placementSubscription?.cancel();
    _obdSubscription?.cancel();
    _sensorSubscription?.cancel();
    _autoSavedTripController.close();
    _segmentSavedController.close();
    _realObdService.dispose();
    _simulatedObdService.dispose();
    _sensorService.dispose();
    _placementDetector.dispose();
    _behaviorAnalyzer.dispose();
    _vibrationAnalyzer.dispose();
    super.dispose();
  }
}
