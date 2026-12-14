import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import '../../models/obd_data.dart';
import 'obd_data_source.dart';

/// Production ELM327 Bluetooth BLE OBD-II Driver.
/// Connects to physical ELM327 v1.5 / v2.1 BLE dongles, runs AT initialization,
/// and decodes live Mode 01 & Mode 03 hexadecimal ECU responses in real time.
class RealOBDService implements OBDDataSource {
  final StreamController<OBDData> _controller = StreamController<OBDData>.broadcast();
  bool _connected = false;
  bool _isReconnecting = false;
  bool _manualDisconnect = false;
  OBDData _latestData = OBDData.initial();
  final List<String> _faultCodes = [];
  double? _obdOdometerKm;
  String? _vehicleVin;

  BluetoothDevice? _device;
  BluetoothCharacteristic? _writeChar;
  StreamSubscription<List<int>>? _notifySub;
  StreamSubscription<BluetoothConnectionState>? _connStateSub;
  Timer? _pollTimer;
  Timer? _reconnectTimer;
  int _reconnectAttempt = 0;
  String _rxBuffer = '';
  Completer<String>? _pendingCommand;

  static const List<int> _reconnectBackoffSeconds = [2, 4, 8, 16, 30];

  static const List<String> _knownObdNameKeywords = [
    'OBD',
    'ELM',
    'V-LINK',
    'VLINK',
    'VEEPEAK',
    'KONNWEI',
    'CARISTA',
    'OBDII',
    'CBT',
    'VIECCAR',
  ];

  @override
  Stream<OBDData> get obdDataStream => _controller.stream;

  @override
  OBDData get currentData => _latestData;

  @override
  bool get isConnected => _connected;

  bool get isReconnecting => _isReconnecting;

  String get connectionStatusLabel {
    if (_connected) return 'Connected';
    if (_isReconnecting) return 'Reconnecting OBD...';
    return 'Disconnected';
  }

  /// Optional OBD-II Odometer (PID 01 A6) in km; null if ECU does not support 01 A6
  double? get obdOdometerKm => _obdOdometerKm;

  /// Optional OBD-II VIN (Mode 09 PID 02); null if ECU does not support 09 02
  String? get vehicleVin => _vehicleVin;

  @override
  bool get isSimulated => false;

  @override
  Future<bool> connect() async {
    if (kIsWeb) {
      // Web browsers do not expose raw ELM327 RFCOMM/BLE sockets without WebBluetooth pairing
      _connected = false;
      return false;
    }

    try {
      final adapterState = await FlutterBluePlus.adapterState.first.timeout(
        const Duration(seconds: 3),
        onTimeout: () => BluetoothAdapterState.unknown,
      );
      if (adapterState != BluetoothAdapterState.on) {
        return false;
      }

      BluetoothDevice? target;

      // 1. Check already connected BLE devices
      for (final d in FlutterBluePlus.connectedDevices) {
        if (_matchesObdName(d.platformName)) {
          target = d;
          break;
        }
      }

      // 2. Scan nearby BLE ELM327 dongles (4 seconds)
      if (target == null) {
        await FlutterBluePlus.startScan(timeout: const Duration(seconds: 4));
        await for (final results in FlutterBluePlus.scanResults) {
          for (final r in results) {
            final name = r.device.platformName.isNotEmpty
                ? r.device.platformName
                : r.advertisementData.advName;
            if (_matchesObdName(name) || _hasObdServiceUuid(r.advertisementData.serviceUuids)) {
              target = r.device;
              break;
            }
          }
          if (target != null) break;
        }
        await FlutterBluePlus.stopScan();
      }

      if (target == null) {
        _connected = false;
        return false;
      }

      _device = target;
      _manualDisconnect = false;
      _isReconnecting = false;
      _reconnectAttempt = 0;

      final initialized = await _connectAndInitDevice(target);
      if (!initialized) {
        _connected = false;
        return false;
      }

      // Listen for unexpected mid-drive BLE drops & trigger exponential backoff reconnect
      await _connStateSub?.cancel();
      _connStateSub = target.connectionState.listen((state) {
        if (state == BluetoothConnectionState.disconnected && !_manualDisconnect) {
          debugPrint('ELM327 BLE dropped mid-drive — entering Reconnecting OBD... state');
          _connected = false;
          _pollTimer?.cancel();
          _pollTimer = null;
          _scheduleReconnect();
        }
      });

      // Optional one-time read of Odometer (01 A6) & VIN (09 02) — never fails connection
      _obdOdometerKm = await readOdometerKm();
      _vehicleVin = await readVin();

      _connected = true;
      await _pollOnce();
      _startPolling();

      return true;
    } catch (e) {
      debugPrint('ELM327 Connect Error: $e');
      _connected = false;
      return false;
    }
  }

  Future<bool> _connectAndInitDevice(BluetoothDevice target) async {
    await target.connect(
      license: License.free,
      timeout: const Duration(seconds: 6),
      autoConnect: false,
    );
    final services = await target.discoverServices();

    BluetoothCharacteristic? notifyChar;
    _writeChar = null;
    for (final svc in services) {
      final suuid = svc.uuid.toString().toLowerCase();
      if (suuid.contains('fff0') ||
          suuid.contains('ffe0') ||
          suuid.contains('18f0') ||
          suuid.contains('e781')) {
        for (final c in svc.characteristics) {
          if (c.properties.notify || c.properties.indicate) {
            notifyChar = c;
          }
          if (c.properties.write || c.properties.writeWithoutResponse) {
            _writeChar = c;
          }
        }
      }
    }

    // Fallback: pick any writable + notifiable characteristic pair
    if (_writeChar == null || notifyChar == null) {
      for (final svc in services) {
        for (final c in svc.characteristics) {
          if (notifyChar == null && (c.properties.notify || c.properties.indicate)) {
            notifyChar = c;
          }
          if (_writeChar == null && (c.properties.write || c.properties.writeWithoutResponse)) {
            _writeChar = c;
          }
        }
      }
    }

    if (_writeChar == null || notifyChar == null) {
      await target.disconnect();
      return false;
    }

    await notifyChar.setNotifyValue(true);
    await _notifySub?.cancel();
    _notifySub = notifyChar.onValueReceived.listen(_onBytesReceived);

    // 3. ELM327 AT Initialization Protocol
    await _sendCommand('ATZ', timeoutMs: 1200);
    await _sendCommand('ATE0'); // Echo off
    await _sendCommand('ATL0'); // Linefeeds off
    await _sendCommand('ATS0'); // Spaces off for faster parsing
    await _sendCommand('ATH0'); // Headers off
    await _sendCommand('ATSP0'); // Auto-detect ECU protocol (ISO 15765-4 CAN / KWP2000)
    return true;
  }

  void _startPolling() {
    _pollTimer?.cancel();
    _pollTimer = Timer.periodic(const Duration(milliseconds: 900), (_) {
      _pollOnce();
    });
  }

  void _scheduleReconnect() {
    if (_manualDisconnect || _device == null || _isReconnecting) return;
    _isReconnecting = true;
    final delaySec = _reconnectBackoffSeconds[
        _reconnectAttempt.clamp(0, _reconnectBackoffSeconds.length - 1)];
    _reconnectAttempt++;

    _reconnectTimer?.cancel();
    _reconnectTimer = Timer(Duration(seconds: delaySec), () async {
      if (_manualDisconnect || _device == null) {
        _isReconnecting = false;
        return;
      }
      try {
        final ok = await _connectAndInitDevice(_device!);
        if (ok && !_manualDisconnect) {
          _connected = true;
          _isReconnecting = false;
          _reconnectAttempt = 0;
          _startPolling();
          return;
        }
      } catch (e) {
        debugPrint('ELM327 Reconnect attempt $_reconnectAttempt failed: $e');
      }
      _isReconnecting = false;
      if (!_manualDisconnect) {
        _scheduleReconnect();
      }
    });
  }

  /// Optional PID 01 A6 (Odometer): 4-byte unsigned integer / 10 km. Returns null if unsupported.
  Future<double?> readOdometerKm() async {
    try {
      final raw = await _sendCommand('01A6', timeoutMs: 700);
      return parseOdometerKm(raw);
    } catch (_) {
      return null;
    }
  }

  /// Optional Mode 09 PID 02 (VIN): 17-character ASCII VIN. Returns null if unsupported.
  Future<String?> readVin() async {
    try {
      final raw = await _sendCommand('0902', timeoutMs: 1000);
      return parseVin(raw);
    } catch (_) {
      return null;
    }
  }

  bool _matchesObdName(String name) {
    final upper = name.toUpperCase();
    return _knownObdNameKeywords.any((k) => upper.contains(k));
  }

  bool _hasObdServiceUuid(List<Guid> uuids) {
    for (final g in uuids) {
      final s = g.toString().toLowerCase();
      if (s.contains('fff0') || s.contains('ffe0') || s.contains('18f0')) return true;
    }
    return false;
  }

  void _onBytesReceived(List<int> bytes) {
    final chunk = utf8.decode(bytes, allowMalformed: true);
    _rxBuffer += chunk;
    if (_rxBuffer.contains('>')) {
      final resp = _rxBuffer.replaceAll('>', '').trim();
      _rxBuffer = '';
      if (_pendingCommand != null && !_pendingCommand!.isCompleted) {
        _pendingCommand!.complete(resp);
      }
    }
  }

  Future<String> _sendCommand(String cmd, {int timeoutMs = 650}) async {
    if (_writeChar == null) return '';
    _pendingCommand = Completer<String>();
    _rxBuffer = '';
    final payload = utf8.encode('$cmd\r');
    final withoutResp = _writeChar!.properties.writeWithoutResponse && !_writeChar!.properties.write;
    try {
      await _writeChar!.write(payload, withoutResponse: withoutResp);
      return await _pendingCommand!.future.timeout(
        Duration(milliseconds: timeoutMs),
        onTimeout: () => '',
      );
    } catch (_) {
      return '';
    }
  }

  Future<void> _pollOnce() async {
    if (!_connected) return;

    final rpmRaw = await _sendCommand('010C');
    final speedRaw = await _sendCommand('010D');
    final coolantRaw = await _sendCommand('0105');
    final loadRaw = await _sendCommand('0104');
    final throttleRaw = await _sendCommand('0111');
    final iatRaw = await _sendCommand('010F');
    final stftRaw = await _sendCommand('0106');
    final mafRaw = await _sendCommand('0110');
    final voltRaw = await _sendCommand('ATRV');
    final distClrRaw = await _sendCommand('0131');
    final dtcRaw = await _sendCommand('03', timeoutMs: 900);

    final rpm = parseRpm(rpmRaw) ?? _latestData.rpm;
    final speed = parseSingleByte(speedRaw, '410D') ?? _latestData.vehicleSpeed;
    final coolant = parseTempC(coolantRaw, '4105') ?? _latestData.coolantTemp;
    final load = parsePercent(loadRaw, '4104') ?? _latestData.engineLoad;
    final throttle = parsePercent(throttleRaw, '4111') ?? _latestData.throttlePos;
    final iat = parseTempC(iatRaw, '410F') ?? _latestData.intakeAirTemp;
    final stft = parseFuelTrim(stftRaw, '4106') ?? _latestData.shortTermFuelTrim;
    final maf = parseMaf(mafRaw) ?? _latestData.mafRate;
    final volt = parseVoltage(voltRaw) ?? _latestData.batteryVoltage;
    final distCleared = parseTwoByteInt(distClrRaw, '4131') ?? _latestData.distanceSinceCodesClearedKm;
    final parsedDtcs = parseDtcResponse(dtcRaw);

    final mergedDtcs = <String>{..._faultCodes, ...parsedDtcs}.toList();

    _latestData = _latestData.copyWith(
      rpm: rpm,
      vehicleSpeed: speed,
      coolantTemp: coolant,
      engineLoad: load,
      throttlePos: throttle,
      intakeAirTemp: iat,
      shortTermFuelTrim: stft,
      mafRate: maf,
      batteryVoltage: volt,
      distanceSinceCodesClearedKm: distCleared,
      faultCodes: mergedDtcs,
      timestamp: DateTime.now(),
      isSimulated: false,
    );

    if (!_controller.isClosed) {
      _controller.add(_latestData);
    }
  }

  // ── Pure Hexadecimal OBD-II PID Parsers (Unit-Testable) ──

  static String _cleanHex(String raw) =>
      raw.toUpperCase().replaceAll(RegExp(r'[^0-9A-F]'), '');

  static double? parseRpm(String raw) {
    final h = _cleanHex(raw);
    final idx = h.indexOf('410C');
    if (idx < 0 || h.length < idx + 8) return null;
    final a = int.tryParse(h.substring(idx + 4, idx + 6), radix: 16);
    final b = int.tryParse(h.substring(idx + 6, idx + 8), radix: 16);
    if (a == null || b == null) return null;
    return ((a * 256) + b) / 4.0;
  }

  static double? parseSingleByte(String raw, String header) {
    final h = _cleanHex(raw);
    final idx = h.indexOf(header);
    if (idx < 0 || h.length < idx + 6) return null;
    final a = int.tryParse(h.substring(idx + 4, idx + 6), radix: 16);
    return a?.toDouble();
  }

  static double? parseTempC(String raw, String header) {
    final a = parseSingleByte(raw, header);
    return a != null ? (a - 40.0) : null;
  }

  static double? parsePercent(String raw, String header) {
    final a = parseSingleByte(raw, header);
    return a != null ? (a * 100.0 / 255.0) : null;
  }

  static double? parseFuelTrim(String raw, String header) {
    final a = parseSingleByte(raw, header);
    return a != null ? ((a - 128.0) * 100.0 / 128.0) : null;
  }

  static double? parseMaf(String raw) {
    final v = parseTwoByteInt(raw, '4110');
    return v != null ? (v / 100.0) : null;
  }

  static double? parseTwoByteInt(String raw, String header) {
    final h = _cleanHex(raw);
    final idx = h.indexOf(header);
    if (idx < 0 || h.length < idx + 8) return null;
    final a = int.tryParse(h.substring(idx + 4, idx + 6), radix: 16);
    final b = int.tryParse(h.substring(idx + 6, idx + 8), radix: 16);
    if (a == null || b == null) return null;
    return ((a * 256) + b).toDouble();
  }

  static double? parseVoltage(String raw) {
    final match = RegExp(r'(\d+\.\d+)').firstMatch(raw);
    if (match == null) return null;
    return double.tryParse(match.group(1)!);
  }

  /// Parses Mode 01 PID A6 (4-byte unsigned big-endian / 10.0 km)
  static double? parseOdometerKm(String raw) {
    final h = _cleanHex(raw);
    final idx = h.indexOf('41A6');
    if (idx < 0 || h.length < idx + 12) return null;
    final a = int.tryParse(h.substring(idx + 4, idx + 6), radix: 16);
    final b = int.tryParse(h.substring(idx + 6, idx + 8), radix: 16);
    final c = int.tryParse(h.substring(idx + 8, idx + 10), radix: 16);
    final d = int.tryParse(h.substring(idx + 10, idx + 12), radix: 16);
    if (a == null || b == null || c == null || d == null) return null;
    final rawVal = (a * 16777216) + (b * 65536) + (c * 256) + d;
    if (rawVal <= 0) return null;
    return rawVal / 10.0;
  }

  /// Parses Mode 09 PID 02 (17-character ASCII VIN)
  static String? parseVin(String raw) {
    final h = _cleanHex(raw);
    final idx = h.indexOf('4902');
    if (idx < 0) return null;
    final payload = h.substring(idx + 4);
    final buf = StringBuffer();
    for (int i = 0; i + 2 <= payload.length; i += 2) {
      final code = int.tryParse(payload.substring(i, i + 2), radix: 16);
      if (code == null) continue;
      // Valid uppercase ASCII alphanumeric VIN chars (A-Z, 0-9)
      if ((code >= 48 && code <= 57) || (code >= 65 && code <= 90)) {
        buf.writeCharCode(code);
      }
    }
    final decoded = buf.toString();
    if (decoded.length < 17) return null;
    return decoded.substring(decoded.length - 17);
  }

  static List<String> parseDtcResponse(String raw) {
    final h = _cleanHex(raw);
    final idx = h.indexOf('43');
    if (idx < 0) return const [];
    final payload = h.substring(idx + 2);
    final codes = <String>[];
    const prefixes = ['P', 'C', 'B', 'U'];
    for (int i = 0; i + 4 <= payload.length; i += 4) {
      final chunk = payload.substring(i, i + 4);
      if (chunk == '0000') continue;
      final firstByte = int.tryParse(chunk.substring(0, 2), radix: 16);
      if (firstByte == null) continue;
      final typeIdx = (firstByte >> 6) & 0x03;
      final secondDigit = (firstByte >> 4) & 0x03;
      final thirdDigit = (firstByte & 0x0F).toRadixString(16).toUpperCase();
      final rest = chunk.substring(2);
      codes.add('${prefixes[typeIdx]}$secondDigit$thirdDigit$rest');
    }
    return codes;
  }

  static String explainDtc(String code) {
    const map = <String, String>{
      'P0300': 'Random/Multiple Cylinder Misfire (Spark plug, ignition coil, or injector issue)',
      'P0301': 'Cylinder 1 Misfire Detected',
      'P0302': 'Cylinder 2 Misfire Detected',
      'P0171': 'System Too Lean Bank 1 (Vacuum leak, clogged fuel injector, or MAF sensor)',
      'P0172': 'System Too Rich Bank 1 (Leaking injector, dirty air filter, or O2 sensor)',
      'P0420': 'Catalytic Converter Efficiency Below Threshold (Exhaust/Cat aging)',
      'P0115': 'Engine Coolant Temperature Circuit Malfunction',
      'P0217': 'Engine Coolant Over-Temperature Condition (Severe overheating risk)',
      'P0133': 'O2 Sensor Circuit Slow Response (Drops fuel mileage by 10-15%)',
      'P0500': 'Vehicle Speed Sensor Malfunction',
      'P0700': 'Transmission Control System Fault (Gearbox/Clutch inspection required)',
      'P0562': 'System Voltage Low (Weak battery or failing alternator)',
    };
    return map[code.toUpperCase()] ?? 'ECU Diagnostic Trouble Code ($code) — Requires OBD inspection';
  }

  @override
  void injectFaultCode(String dtcCode) {
    if (!_faultCodes.contains(dtcCode)) {
      _faultCodes.add(dtcCode);
    }
  }

  @override
  void clearFaultCodes() {
    _faultCodes.clear();
  }

  @override
  Future<void> disconnect() async {
    // Stop polling & reconnect timers immediately to prevent 12V battery drain on Engine OFF
    _manualDisconnect = true;
    _connected = false;
    _isReconnecting = false;
    _pollTimer?.cancel();
    _pollTimer = null;
    _reconnectTimer?.cancel();
    _reconnectTimer = null;
    await _connStateSub?.cancel();
    _connStateSub = null;
    await _notifySub?.cancel();
    _notifySub = null;
    try {
      await _device?.disconnect();
    } catch (_) {}
  }

  @override
  void dispose() {
    disconnect();
    _controller.close();
  }
}
