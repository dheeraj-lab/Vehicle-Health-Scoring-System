import 'dart:async';
import '../../models/obd_data.dart';

/// Clean interface abstraction for OBD-II telematics data source.
/// Swapping between Simulated Mode and Real ELM327 Bluetooth Mode requires ZERO UI changes.
abstract class OBDDataSource {
  /// Stream emitting live OBD telemetry updates
  Stream<OBDData> get obdDataStream;

  /// Current latest OBD snapshot
  OBDData get currentData;

  /// Connect to OBD source
  Future<bool> connect();

  /// Disconnect from OBD source
  Future<void> disconnect();

  /// Connection status
  bool get isConnected;

  /// Indicates if this data source is simulated or real hardware
  bool get isSimulated;

  /// Inject custom fault code (for testing alert UI)
  void injectFaultCode(String dtcCode);

  /// Clear active fault codes
  void clearFaultCodes();

  /// Dispose resources
  void dispose();
}
