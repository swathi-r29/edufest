import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/user_model.dart';
import '../services/auth_service.dart';
import '../services/notification_service.dart';

enum AuthState { initial, loading, authenticated, unauthenticated, error, needsProfile }

class AuthProvider extends ChangeNotifier {
  final _authSvc  = AuthService();
  final _notifSvc = NotificationService();

  AuthState  _state        = AuthState.unauthenticated;
  UserModel? _user;
  String?    _errorMessage;
  String?    _verificationId;
  bool       _phoneOtpSent = false;

  AuthState  get state           => _state;
  UserModel? get user            => _user;
  String?    get errorMessage    => _errorMessage;
  bool       get isAuthenticated => _state == AuthState.authenticated;
  bool       get isLoading       => _state == AuthState.loading;
  bool       get phoneOtpSent    => _phoneOtpSent;

  AuthProvider() {
    _initialize();
  }

  Future<void> _initialize() async {
    // 1. Start listening IMMEDIATELY to catch any sign-in events
    _listenToAuthChanges();

    _state = AuthState.loading;
    notifyListeners();

    try {
      final fbUser = FirebaseAuth.instance.currentUser;
      debugPrint('>>> AuthProvider init — uid: ${fbUser?.uid ?? "null"}');

      if (fbUser != null) {
        // We already have a user, load them
        await _loadUser(fbUser.uid);
      } else {
        _state = AuthState.unauthenticated;
        notifyListeners();
      }
    } catch (e) {
      debugPrint('>>> AuthProvider._initialize error: $e');
      _state = AuthState.unauthenticated;
      notifyListeners();
    }
  }

  void _listenToAuthChanges() {
    _authSvc.authStateChanges.listen((User? fbUser) async {
      debugPrint('>>> authStateChanges fired — uid: ${fbUser?.uid ?? "null"}');
      if (fbUser != null) {
        await _loadUser(fbUser.uid);
      } else {
        _user  = null;
        _state = AuthState.unauthenticated;
        notifyListeners();
      }
    });
  }

  Future<void> refreshUser() async {
    final cur = FirebaseAuth.instance.currentUser;
    if (cur != null) await _loadUser(cur.uid);
  }

  Future<void> _loadUser(String uid) async {
    try {
      final model = await _authSvc.fetchUser(uid);
      debugPrint('>>> fetchUser result: ${model?.name} | role: ${model?.role}');

      if (model == null) {
        // User exists in Auth but not in Firestore -> redirection needed
        _user  = null;
        _state = AuthState.needsProfile;
      } else if (model.isBlocked) {
        await _authSvc.signOut();
        _setError('Your account has been blocked.');
      } else {
        _loadingTimer?.cancel();
        _user  = model;
        _state = AuthState.authenticated;
        _setupFcm(uid, model.role.name).ignore();
      }
    } catch (e) {
      debugPrint('>>> _loadUser error: $e');
      
      // 🛡️ NETWORK RESILIENCE: 
      // If we already have a user and this is just a flicker/DNS error,
      // KEEP the current user and state. Firestore will use cache automatically.
      final isNetworkError = e.toString().toLowerCase().contains('socketexception') || 
                             e.toString().toLowerCase().contains('network') ||
                             e.toString().toLowerCase().contains('unknownhostexception');
                             
      if (isNetworkError && _user != null) {
        debugPrint('>>> Network error during refresh, keeping cache: $_user');
        _state = AuthState.authenticated; // Keep authenticated
      } else {
        _user  = null;
        _state = AuthState.error;
        _errorMessage = _friendlyError(e);
      }
    }
    notifyListeners();
  }

  Future<void> _setupFcm(String uid, String roleName) async {
    try {
      await _notifSvc.init();
      final token = await _notifSvc.getToken();
      if (token != null) await _authSvc.updateFcmToken(uid, token);
      await _notifSvc.subscribeToTopic('role_$roleName');
    } catch (e) {
      debugPrint('>>> FCM setup (non-fatal): $e');
    }
  }

  Future<bool> signInWithEmail(String email, String password) async {
    _setLoading();
    try {
      await _authSvc.signInWithEmail(email, password).timeout(const Duration(seconds: 10));
      return true;
    } on TimeoutException {
      _setError('Login timed out. Check your internet.');
      return false;
    } on FirebaseAuthException catch (e) {
      _setError(_friendly(e.code));
      return false;
    } catch (e) {
      _setError(e.toString());
      return false;
    }
  }

  Future<bool> signInWithGoogle() async {
    _setLoading();
    try {
      final cred = await _authSvc.signInWithGoogle();
      if (cred == null) {
        _setError('Google sign-in cancelled');
        return false;
      }
      return true;
    } catch (e) {
      _setError(e.toString());
      return false;
    }
  }

  Future<bool> register({
    required String email,
    required String password,
    required String name,
    required String phone,
    required String department,
    required String year,
    String? assignedClub,
    String? staffSecret, // Added for security hardening
    UserRole role = UserRole.student,
  }) async {
    _setLoading();
    try {
      final cred = await _authSvc.registerWithEmail(email, password);
      
      // 🔒 SECURITY: Non-students require manual approval OR a valid secret
      bool isApproved = (role == UserRole.student);
      const String validStaffCode = "EDU_STAFF_TRUST"; // Should be moved to secure config later
      
      if ((role == UserRole.staff || role == UserRole.organizer) && staffSecret == validStaffCode) {
        isApproved = true;
      }

      
      final newUser = UserModel(
        uid:        cred.user!.uid,
        name:       name,
        email:      email,
        phone:      phone,
        department: department,
        year:       year,
        role:       role,
        isApproved: isApproved, // Added
        assignedClub: assignedClub, // Added
        createdAt:  DateTime.now(),
      );
      await _authSvc.saveUser(newUser);
      return true;
    } on FirebaseAuthException catch (e) {
      _setError(_friendly(e.code));
      return false;
    } catch (e) {
      _setError(e.toString());
      return false;
    }
  }

  Future<void> sendOTP(String phone) async {
    _setLoading();
    await _authSvc.sendOTP(
      phoneNumber: phone,
      onCodeSent: (id) {
        _verificationId = id;
        _phoneOtpSent   = true;
        _state          = AuthState.initial;
        notifyListeners();
      },
      onError: (e) => _setError(e),
    );
  }

  Future<bool> verifyOTP(String otp) async {
    if (_verificationId == null) {
      _setError('Session expired. Please resend OTP.');
      return false;
    }
    _setLoading();
    try {
      await _authSvc.verifyOTP(
        verificationId: _verificationId!,
        otp: otp,
      );
      return true;
    } on FirebaseAuthException catch (e) {
      _setError(_friendly(e.code));
      return false;
    }
  }

  Future<bool> sendPasswordReset(String email) async {
    try {
      await _authSvc.sendPasswordReset(email);
      return true;
    } catch (e) {
      _setError(e.toString());
      return false;
    }
  }

  Future<bool> updateProfile({
    String? name,
    String? phone,
    String? department,
    String? year,
    UserRole? role, // Added
  }) async {
    if (_user == null) return false;
    try {
      final updated = _user!.copyWith(
        name: name, phone: phone,
        department: department, year: year,
        role: role, // Added
      );
      await _authSvc.saveUser(updated);
      _user = updated;
      notifyListeners();
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<bool> updateUserApproval(String uid, bool approve) async {
    try {
      await FirebaseFirestore.instance.collection('users').doc(uid).update({
        'isApproved': approve,
      });
      return true;
    } catch (e) {
      debugPrint('updateUserApproval error: $e');
      return false;
    }
  }

  Future<void> signOut() async {
    _state = AuthState.loading;
    notifyListeners();
    
    try {
      if (_user != null) {
        await _notifSvc.unsubscribeFromTopic('role_${_user!.role.name}')
            .timeout(const Duration(seconds: 5), onTimeout: () => {});
      }
    } catch (e) {
      debugPrint('>>> FCM unsubscribe error during signOut: $e');
    }

    await _authSvc.signOut();
    _loadingTimer?.cancel();
    _user  = null;
    _state = AuthState.unauthenticated;
    notifyListeners();
  }

  Timer? _loadingTimer;

  void _setLoading() {
    _state        = AuthState.loading;
    _errorMessage = null;
    notifyListeners();

    // FAIL-SAFE: If still loading after 20s, force error
    _loadingTimer?.cancel();
    _loadingTimer = Timer(const Duration(seconds: 20), () {
      if (_state == AuthState.loading) {
        _setError('Connection timed out. Please try again.');
      }
    });
  }

  void _setError(String msg) {
    _loadingTimer?.cancel();
    _state        = AuthState.error;
    _errorMessage = msg;
    notifyListeners();
  }

  void clearError() {
    _errorMessage = null;
    if (_state == AuthState.error) _state = AuthState.unauthenticated;
    notifyListeners();
  }

  String _friendly(String code) => switch (code) {
    'user-not-found'            => 'No account with this email.',
    'wrong-password'            => 'Incorrect password.',
    'invalid-credential'        => 'Invalid email or password.',
    'email-already-in-use'      => 'Email already registered.',
    'weak-password'             => 'Password must be 6+ characters.',
    'invalid-email'             => 'Enter a valid email.',
    'too-many-requests'         => 'Too many attempts. Try later.',
    'network-request-failed'    => 'No internet connection.',
    'invalid-verification-code' => 'Wrong OTP entered.',
    'user-disabled'             => 'This account has been disabled.',
    'operation-not-allowed'     => 'Login method is not enabled.',
    _                           => 'Auth failed. ($code)',
  };

  String _friendlyError(Object e) {
    if (e is FirebaseAuthException) return _friendly(e.code);
    if (e is TimeoutException) return 'Connection timed out. Check your internet.';
    final msg = e.toString().toLowerCase();
    if (msg.contains('socketexception') || msg.contains('network') || msg.contains('unknownhostexception')) {
      return 'Network error: Unable to connect to server. Check your DNS/Internet.';
    }
    return 'An unexpected error occurred. Please try again.';
  }
}
