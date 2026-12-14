import 'dart:async';
import 'package:sensors_plus/sensors_plus.dart';
import 'package:geolocator/geolocator.dart';
import '../../models/sensor_data.dart';

/// Service managing physical smartphone accelerometer, gyroscope, and GPS streaming
class PhoneSensorService {
  final StreamController<SensorData> _controller = StreamController<SensorData>.broadcast();
  bool _isListening = false;
  
  StreamSubscription? _accelSub;
  StreamSubscription? _gyroSub;
  StreamSubscription? _gpsSub;

  SensorData _latestSensorData = SensorData.initial();
  double _lastAccelX = 0, _lastAccelY = 0, _lastAccelZ = 9.81;
  double _lastGyroX = 0, _lastGyroY = 0, _lastGyroZ = 0;

  Stream<SensorData> get sensorStream => _controller.stream;
  SensorData get currentSensorData => _latestSensorData;
  bool get isListening => _isListening;

  /// Start reading hardware phone sensors
  Future<void> startListening() async {
    if (_isListening) return;
    
    // Check GPS permissions
    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }

    _isListening = true;

    // Listen to Accelerometer (Phone Hardware)
    _accelSub = accelerometerEventStream().listen((AccelerometerEvent event) {
      _lastAccelX = event.x;
      _lastAccelY = event.y;
      _lastAccelZ = event.z;
      _emitCombinedData();
    });

    // Listen to Gyroscope (Phone Hardware)
    _gyroSub = gyroscopeEventStream().listen((GyroscopeEvent event) {
      _lastGyroX = event.x;
      _lastGyroY = event.y;
      _lastGyroZ = event.z;
      _emitCombinedData();
    });

    // Listen to GPS
    if (permission == LocationPermission.whileInUse || permission == LocationPermission.always) {
      _gpsSub = Geolocator.getPositionStream(
        locationSettings: const LocationSettings(accuracy: LocationAccuracy.high, distanceFilter: 1),
      ).listen((Position position) {
        // Update latest data with real GPS speed
        _latestSensorData = _latestSensorData.copyWith(
          gpsSpeed: position.speed * 3.6, // Convert m/s to km/h
          latitude: position.latitude,
          longitude: position.longitude,
          timestamp: DateTime.now(),
        );
        _emitCombinedData();
      });
    }
  }

  void _emitCombinedData() {
    if (!_isListening || _controller.isClosed) return;
    
    _latestSensorData = _latestSensorData.copyWith(
      accelX: _lastAccelX,
      accelY: _lastAccelY,
      accelZ: _lastAccelZ,
      gyroX: _lastGyroX,
      gyroY: _lastGyroY,
      gyroZ: _lastGyroZ,
      timestamp: DateTime.now(),
    );
    
    _controller.add(_latestSensorData);
  }

  Future<void> stopListening() async {
    _isListening = false;
    await _accelSub?.cancel();
    await _gyroSub?.cancel();
    await _gpsSub?.cancel();
  }

  void dispose() {
    stopListening();
    _controller.close();
  }
}
