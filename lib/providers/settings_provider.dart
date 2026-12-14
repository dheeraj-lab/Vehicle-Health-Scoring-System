import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/vehicle_profile.dart';

enum OBDMode { realBluetooth }

enum OBDConnectionState { liveObd, obdUnavailable }

/// Application settings + Multi-Car Garage + Vehicle Profile state manager
class SettingsProvider extends ChangeNotifier {
  bool _audioAlertsEnabled = true;
  double _sampleRateHz = 2.0;
  bool _ecuMismatchAlertEnabled = true;

  bool _hasConsented = false;
  VehicleProfile? _vehicleProfile;
  List<VehicleProfile> _garageVehicles = [];
  bool _hasCompletedSetup = false;

  bool get audioAlertsEnabled => _audioAlertsEnabled;
  double get sampleRateHz => _sampleRateHz;
  bool get ecuMismatchAlertEnabled => _ecuMismatchAlertEnabled;
  bool get hasConsented => _hasConsented;
  bool get hasCompletedSetup => _hasCompletedSetup;
  VehicleProfile? get vehicleProfile => _vehicleProfile;
  List<VehicleProfile> get garageVehicles => List.unmodifiable(_garageVehicles);
  bool get hasVehicle => _vehicleProfile != null;

  OBDMode get obdMode => OBDMode.realBluetooth;
  bool get isSimulatedMode => false;

  int get vehicleAge =>
      _vehicleProfile != null ? DateTime.now().year - _vehicleProfile!.registrationYear : 0;

  String get vehicleAgeBucket {
    final age = vehicleAge;
    if (age <= 2) return '0-2yr';
    if (age <= 5) return '3-5yr';
    if (age <= 10) return '6-10yr';
    return '10+yr';
  }

  double get componentWearScore => 100.0;

  Future<void> loadFromPrefs() async {
    final prefs = await SharedPreferences.getInstance();
    _hasConsented = prefs.getBool('hasConsented') ?? false;
    _hasCompletedSetup = prefs.getBool('hasCompletedSetup') ?? false;
    _audioAlertsEnabled = prefs.getBool('audioAlerts') ?? true;
    _ecuMismatchAlertEnabled = prefs.getBool('ecuMismatchAlert') ?? true;
    _sampleRateHz = prefs.getDouble('sampleRateHz') ?? 2.0;

    final profileJson = prefs.getString('vehicleProfile');
    if (profileJson != null) {
      try {
        _vehicleProfile = VehicleProfile.fromJson(json.decode(profileJson) as Map<String, dynamic>);
      } catch (_) {}
    }

    final garageJson = prefs.getString('garageVehicles');
    if (garageJson != null) {
      try {
        final list = json.decode(garageJson) as List<dynamic>;
        _garageVehicles = list
            .map((item) => VehicleProfile.fromJson(item as Map<String, dynamic>))
            .toList();
      } catch (_) {}
    }

    if (_vehicleProfile != null && _garageVehicles.isEmpty) {
      _garageVehicles = [_vehicleProfile!];
    }

    _syncFromCloud();
    notifyListeners();
  }

  Future<void> _syncFromCloud() async {
    try {
      final uid = FirebaseAuth.instance.currentUser?.uid;
      if (uid == null) return;

      final doc = await FirebaseFirestore.instance.collection('users').doc(uid).get();
      if (doc.exists && doc.data()!.containsKey('vehicleProfile')) {
        final cloudProfile =
            VehicleProfile.fromJson(doc.data()!['vehicleProfile'] as Map<String, dynamic>);
        _vehicleProfile = cloudProfile;
        _hasCompletedSetup = true;
        _upsertIntoGarage(cloudProfile);

        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('vehicleProfile', json.encode(cloudProfile.toJson()));
        await prefs.setString(
            'garageVehicles', json.encode(_garageVehicles.map((v) => v.toJson()).toList()));
        await prefs.setBool('hasCompletedSetup', true);
        notifyListeners();
      }
    } catch (e) {
      debugPrint('Cloud sync error: $e');
    }
  }

  void _upsertIntoGarage(VehicleProfile profile) {
    final idx = _garageVehicles.indexWhere(
      (v) =>
          v.registrationNumber.isNotEmpty &&
          v.registrationNumber.toUpperCase() == profile.registrationNumber.toUpperCase(),
    );
    if (idx >= 0) {
      _garageVehicles[idx] = profile;
    } else if (_garageVehicles.isEmpty) {
      _garageVehicles.add(profile);
    } else {
      // Replace current active vehicle if registration number changed during edit
      final activeIdx = _vehicleProfile == null
          ? -1
          : _garageVehicles.indexWhere((v) =>
              v.brand == _vehicleProfile!.brand &&
              v.model == _vehicleProfile!.model &&
              v.registrationNumber == _vehicleProfile!.registrationNumber);
      if (activeIdx >= 0) {
        _garageVehicles[activeIdx] = profile;
      } else {
        _garageVehicles.add(profile);
      }
    }
  }

  Future<void> acceptConsent() async {
    _hasConsented = true;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('hasConsented', true);
    notifyListeners();
  }

  Future<void> saveVehicleProfile(VehicleProfile profile) async {
    _upsertIntoGarage(profile);
    _vehicleProfile = profile;
    _hasCompletedSetup = true;
    await _persistGarageAndActive();
    notifyListeners();
  }

  Future<void> updateVehicleProfile(VehicleProfile profile) => saveVehicleProfile(profile);

  Future<void> addGarageVehicle(VehicleProfile profile) async {
    final existingIdx = _garageVehicles.indexWhere(
      (v) =>
          v.registrationNumber.isNotEmpty &&
          v.registrationNumber.toUpperCase() == profile.registrationNumber.toUpperCase(),
    );
    if (existingIdx >= 0) {
      _garageVehicles[existingIdx] = profile;
    } else {
      _garageVehicles.add(profile);
    }
    _vehicleProfile = profile;
    _hasCompletedSetup = true;
    await _persistGarageAndActive();
    notifyListeners();
  }

  Future<void> switchActiveVehicle(VehicleProfile profile) async {
    _vehicleProfile = profile;
    await _persistGarageAndActive();
    notifyListeners();
  }

  Future<void> removeGarageVehicle(VehicleProfile profile) async {
    if (_garageVehicles.length <= 1) return; // Always keep at least 1 active car
    _garageVehicles.removeWhere((v) =>
        v.registrationNumber == profile.registrationNumber &&
        v.brand == profile.brand &&
        v.model == profile.model);
    if (_vehicleProfile?.registrationNumber == profile.registrationNumber) {
      _vehicleProfile = _garageVehicles.first;
    }
    await _persistGarageAndActive();
    notifyListeners();
  }

  Future<void> _persistGarageAndActive() async {
    final prefs = await SharedPreferences.getInstance();
    if (_vehicleProfile != null) {
      await prefs.setString('vehicleProfile', json.encode(_vehicleProfile!.toJson()));
    }
    await prefs.setString(
        'garageVehicles', json.encode(_garageVehicles.map((v) => v.toJson()).toList()));
    await prefs.setBool('hasCompletedSetup', _hasCompletedSetup);

    try {
      final uid = FirebaseAuth.instance.currentUser?.uid;
      if (uid != null && _vehicleProfile != null) {
        await FirebaseFirestore.instance.collection('users').doc(uid).set({
          'vehicleProfile': _vehicleProfile!.toJson(),
          'garageVehicles': _garageVehicles.map((v) => v.toJson()).toList(),
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      }
    } catch (e) {
      debugPrint('Failed to sync profile to cloud: $e');
    }
  }

  Future<void> toggleAudioAlerts(bool enabled) async {
    _audioAlertsEnabled = enabled;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('audioAlerts', enabled);
    notifyListeners();
  }

  Future<void> toggleEcuMismatchAlert(bool enabled) async {
    _ecuMismatchAlertEnabled = enabled;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('ecuMismatchAlert', enabled);
    notifyListeners();
  }

  Future<void> setSampleRate(double rateHz) async {
    _sampleRateHz = rateHz;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble('sampleRateHz', rateHz);
    notifyListeners();
  }

  /// Resets all local onboarding, consent, and vehicle profile state for a fresh new-user start
  Future<void> resetAll() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
    _hasConsented = false;
    _hasCompletedSetup = false;
    _vehicleProfile = null;
    _garageVehicles = [];
    _audioAlertsEnabled = true;
    _ecuMismatchAlertEnabled = true;
    _sampleRateHz = 2.0;
    notifyListeners();
  }
}
