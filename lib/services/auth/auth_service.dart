import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Handles all Firebase Authentication operations
class AuthService extends ChangeNotifier {
  static const String _prefDisplayNameKey = 'vhs_user_display_name';
  FirebaseAuth? _authInstance;
  final GoogleSignIn _googleSignIn = GoogleSignIn();

  bool _isMockGuest = false;
  String _customDisplayName = '';

  AuthService() {
    try {
      _authInstance = FirebaseAuth.instance;
    } catch (e) {
      debugPrint('FirebaseAuth instance failed (missing google-services.json): $e');
    }
    _loadCustomDisplayName();
  }

  Future<void> _loadCustomDisplayName() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getString(_prefDisplayNameKey) ?? '';
      if (saved.isNotEmpty) {
        _customDisplayName = saved;
        notifyListeners();
      }
    } catch (_) {}
  }

  Future<void> setDisplayName(String name) async {
    final trimmed = name.trim();
    _customDisplayName = trimmed;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_prefDisplayNameKey, trimmed);
    } catch (_) {}
    notifyListeners();
  }
  
  void enableMockGuest() {
    _isMockGuest = true;
    notifyListeners();
  }

  User? get currentUser => _authInstance?.currentUser;
  bool get isLoggedIn => currentUser != null || _isMockGuest;
  
  Stream<User?> get authStateChanges => _authInstance?.authStateChanges() ?? const Stream.empty();

  // Phone verification state
  String? _verificationId;
  int? _resendToken;

  // ── Google Sign-In ──────────────────────────────────────────────
  Future<dynamic> signInWithGoogle() async {
    if (_authInstance == null) {
      debugPrint('Firebase Auth instance is null. Firebase failed to initialize.');
      return null;
    }

    try {
      final GoogleSignInAccount? googleUser = await _googleSignIn.signIn();
      if (googleUser == null) return null; // User cancelled

      final GoogleSignInAuthentication googleAuth =
          await googleUser.authentication;
      final credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );
      final result = await _authInstance!.signInWithCredential(credential);
      notifyListeners();
      return result;
    } catch (e) {
      debugPrint('Google sign-in error: $e');
      return null;
    }
  }

  // ── Phone Sign-In ───────────────────────────────────────────────
  Future<void> sendOTP({
    required String phoneNumber,
    required VoidCallback onCodeSent,
    required Function(String error) onError,
  }) async {
    if (_authInstance == null) {
      onError('Firebase could not connect. Check your internet or Google Play Services.');
      return;
    }

    await _authInstance!.verifyPhoneNumber(
      phoneNumber: phoneNumber, // e.g. '+919876543210'
      timeout: const Duration(seconds: 60),
      verificationCompleted: (PhoneAuthCredential credential) async {
        // Auto-verification on Android
        await _authInstance!.signInWithCredential(credential);
        notifyListeners();
      },
      verificationFailed: (FirebaseAuthException e) {
        onError(e.message ?? 'Verification failed');
      },
      codeSent: (String verificationId, int? resendToken) {
        _verificationId = verificationId;
        _resendToken = resendToken;
        onCodeSent();
      },
      codeAutoRetrievalTimeout: (String verificationId) {
        _verificationId = verificationId;
      },
      forceResendingToken: _resendToken,
    );
  }

  Future<dynamic> verifyOTP(String otp) async {
    if (_verificationId == null || _authInstance == null) return null;
    
    try {
      final credential = PhoneAuthProvider.credential(
        verificationId: _verificationId!,
        smsCode: otp,
      );
      final result = await _authInstance!.signInWithCredential(credential);
      notifyListeners();
      return result;
    } catch (e) {
      debugPrint('OTP verification error: $e');
      return null;
    }
  }

  // ── Sign Out ─────────────────────────────────────────────────────
  Future<void> signOut() async {
    _isMockGuest = false;
    _customDisplayName = '';
    try {
      await _googleSignIn.signOut();
      await _authInstance?.signOut();
    } catch (_) {}
    notifyListeners();
  }

  String get displayName {
    if (_customDisplayName.isNotEmpty) return _customDisplayName;
    return currentUser?.displayName ?? currentUser?.phoneNumber ?? 'User';
  }

  String get userEmail => currentUser?.email ?? '';

  String? get photoUrl => currentUser?.photoURL;
}
