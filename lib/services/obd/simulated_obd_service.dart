import 'dart:async';
import 'dart:math';
import '../../models/obd_data.dart';
import 'obd_data_source.dart';

/// Hardware-free dev generator emitting realistic simulated OBD-II readings
/// scaled to match the training dataset of the ML model.
class SimulatedOBDService implements OBDDataSource {
  final StreamController<OBDData> _controller = StreamController<OBDData>.broadcast();
  Timer? _timer;
  bool _connected = false;
  
  double _timeSeconds = 0.0;
  
  // Baseline values based on dataset medians
  double _currentRpm = 746.0;
  double _coolantTemp = 78.35;
  double _fuelPressure = 6.20;
  double _lubOilPressure = 3.16;
  double _coolantPressure = 2.17;
  double _lubOilTemp = 76.82;
  
  double _vehicleSpeed = 0.0;
  double _throttlePos = 15.0;
  
  final List<String> _activeFaultCodes = [];
  OBDData _latestData = OBDData.initial();
  final Random _random = Random();

  @override
  Stream<OBDData> get obdDataStream => _controller.stream;

  @override
  OBDData get currentData => _latestData;

  @override
  bool get isConnected => _connected;

  @override
  bool get isSimulated => true;

  @override
  Future<bool> connect() async {
    if (_connected) return true;
    _connected = true;
    _timeSeconds = 0.0;
    
    // Publish telemetry every 500ms
    _timer = Timer.periodic(const Duration(milliseconds: 500), _generateNextTick);
    return true;
  }

  // Helper to generate gaussian noise
  double _nextGaussian(double mean, double stdDev) {
    double u1 = 1.0 - _random.nextDouble();
    double u2 = 1.0 - _random.nextDouble();
    double randStdNormal = sqrt(-2.0 * log(u1)) * sin(2.0 * pi * u2);
    return mean + stdDev * randStdNormal;
  }

  void _generateNextTick(Timer timer) {
    if (!_connected) return;

    _timeSeconds += 0.5;
    bool hasFault = _activeFaultCodes.isNotEmpty;

    if (hasFault) {
      // "Needs Attention" mode - push to extremes (5th or 95th percentile beyond)
      _currentRpm = _nextGaussian(1400.0, 100.0);
      _coolantTemp = _activeFaultCodes.contains('P0217')
          ? _nextGaussian(112.0, 2.0) // Severe overheat for P0217
          : _nextGaussian(95.0, 2.0);
      _fuelPressure = _nextGaussian(2.0, 0.5); // Low fuel pressure
      _lubOilPressure = _nextGaussian(1.5, 0.3); // Low oil pressure
      _coolantPressure = _nextGaussian(5.0, 0.5); // High coolant pressure
      _lubOilTemp = _nextGaussian(90.0, 2.0); // High oil temp
    } else {
      // "Normal" mode - clustered around medians with gaussian noise proportional to std
      _currentRpm = _nextGaussian(746.0, 267.0);
      _coolantTemp = _nextGaussian(78.35, 6.15);
      _fuelPressure = _nextGaussian(6.20, 2.76);
      _lubOilPressure = _nextGaussian(3.16, 1.02);
      _coolantPressure = _nextGaussian(2.17, 1.04);
      _lubOilTemp = _nextGaussian(76.82, 3.1);
    }

    // Vehicle speed and throttle for visual effect (not used by ML but used by dashboard)
    _vehicleSpeed = (_currentRpm / 30.0).clamp(0.0, 150.0);
    _throttlePos = (_currentRpm / 15.0).clamp(0.0, 100.0);

    _latestData = OBDData(
      rpm: _currentRpm.clamp(0.0, 6000.0),
      coolantTemp: _coolantTemp.clamp(0.0, 125.0),
      fuelPressure: _fuelPressure.clamp(0.0, 30.0),
      lubOilPressure: _lubOilPressure.clamp(0.0, 10.0),
      coolantPressure: _coolantPressure.clamp(0.0, 10.0),
      lubOilTemp: _lubOilTemp.clamp(0.0, 120.0),
      vehicleSpeed: _vehicleSpeed,
      throttlePos: _throttlePos,
      faultCodes: List.unmodifiable(_activeFaultCodes),
      timestamp: DateTime.now(),
      isSimulated: true,
    );

    if (!_controller.isClosed) {
      _controller.add(_latestData);
    }
  }

  @override
  void injectFaultCode(String dtcCode) {
    if (!_activeFaultCodes.contains(dtcCode)) {
      _activeFaultCodes.add(dtcCode);
      _generateNextTick(Timer(Duration.zero, () {}));
    }
  }

  @override
  void clearFaultCodes() {
    _activeFaultCodes.clear();
    _generateNextTick(Timer(Duration.zero, () {}));
  }

  @override
  Future<void> disconnect() async {
    _connected = false;
    _timer?.cancel();
  }

  @override
  void dispose() {
    disconnect();
    _controller.close();
  }
}
