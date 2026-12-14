import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../models/trip_record.dart';

/// Storage repository for managing persistent trip records.
/// Persists locally via SharedPreferences (works on Web, Android, and Guest mode)
/// and optionally syncs to Firebase Cloud Firestore when authenticated.
class TripRepository {
  static const String _prefsKey = 'vhs_saved_trips_v1';

  final List<TripRecord> _memoryCache = [];
  bool _initialized = false;

  Future<void> init() async {
    if (_initialized) return;
    _initialized = true;
    await _loadFromLocalPrefs();
  }

  Future<void> _loadFromLocalPrefs() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_prefsKey);
      if (raw != null && raw.isNotEmpty) {
        final decoded = jsonDecode(raw) as List<dynamic>;
        _memoryCache.clear();
        for (final item in decoded) {
          if (item is Map<String, dynamic>) {
            _memoryCache.add(TripRecord.fromJson(item));
          }
        }
      }
    } catch (e) {
      debugPrint('Local trips load error: $e');
    }
  }

  Future<void> _saveToLocalPrefs() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final encoded = jsonEncode(_memoryCache.map((t) => t.toJson()).toList());
      await prefs.setString(_prefsKey, encoded);
    } catch (e) {
      debugPrint('Local trips save error: $e');
    }
  }

  String? get _userId {
    try {
      return FirebaseAuth.instance.currentUser?.uid;
    } catch (_) {
      return null;
    }
  }

  CollectionReference<Map<String, dynamic>>? get _tripsRef {
    try {
      final uid = _userId;
      if (uid == null) return null;
      return FirebaseFirestore.instance.collection('users').doc(uid).collection('trips');
    } catch (_) {
      return null;
    }
  }

  Future<List<TripRecord>> getAllTrips() async {
    await init();

    final ref = _tripsRef;
    if (ref != null) {
      try {
        final snapshot = await ref.orderBy('startTime', descending: true).get();
        if (snapshot.docs.isNotEmpty) {
          _memoryCache.clear();
          for (var doc in snapshot.docs) {
            try {
              _memoryCache.add(TripRecord.fromJson(doc.data()));
            } catch (e) {
              debugPrint('Error parsing trip ${doc.id}: $e');
            }
          }
          await _saveToLocalPrefs();
        }
      } catch (e) {
        debugPrint('Firestore fetch error: $e');
      }
    }

    return List.unmodifiable(_memoryCache);
  }

  Future<void> saveTrip(TripRecord trip) async {
    await init();
    _memoryCache.removeWhere((t) => t.id == trip.id);
    _memoryCache.insert(0, trip);
    await _saveToLocalPrefs();

    final ref = _tripsRef;
    if (ref == null) return;

    try {
      await ref.doc(trip.id).set(trip.toJson());
    } catch (e) {
      debugPrint('Firestore save error: $e');
    }
  }

  Future<void> deleteTrip(String id) async {
    await init();
    _memoryCache.removeWhere((t) => t.id == id);
    await _saveToLocalPrefs();

    final ref = _tripsRef;
    if (ref == null) return;

    try {
      await ref.doc(id).delete();
    } catch (e) {
      debugPrint('Firestore delete error: $e');
    }
  }

  Future<void> clearAll() async {
    await init();
    _memoryCache.clear();
    await _saveToLocalPrefs();

    final ref = _tripsRef;
    if (ref == null) return;

    try {
      final snapshot = await ref.get();
      final batch = FirebaseFirestore.instance.batch();
      for (var doc in snapshot.docs) {
        batch.delete(doc.reference);
      }
      await batch.commit();
    } catch (e) {
      debugPrint('Firestore clearAll error: $e');
    }
  }
}
