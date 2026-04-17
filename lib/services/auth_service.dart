import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../models/user_model.dart';

class AuthService {
  final _auth         = FirebaseAuth.instance;
  final _db           = FirebaseFirestore.instance;
  final _googleSignIn = GoogleSignIn();

  Stream<User?> get authStateChanges => _auth.authStateChanges();
  User?         get currentUser      => _auth.currentUser;

  // ── Email ─────────────────────────────────────────────────
  Future<UserCredential> signInWithEmail(String email, String pw) =>
      _auth.signInWithEmailAndPassword(email: email, password: pw);

  Future<UserCredential> registerWithEmail(String email, String pw) =>
      _auth.createUserWithEmailAndPassword(email: email, password: pw);

  Future<void> sendPasswordReset(String email) =>
      _auth.sendPasswordResetEmail(email: email);

  // ── Google ────────────────────────────────────────────────
  Future<UserCredential?> signInWithGoogle() async {
    final googleUser = await _googleSignIn.signIn();
    if (googleUser == null) return null;

    final googleAuth = await googleUser.authentication;
    final credential = GoogleAuthProvider.credential(
      accessToken: googleAuth.accessToken,
      idToken:     googleAuth.idToken,
    );
    return _auth.signInWithCredential(credential);
  }

  // ── Phone OTP ─────────────────────────────────────────────
  Future<void> sendOTP({
    required String phoneNumber,
    required void Function(String) onCodeSent,
    required void Function(String) onError,
  }) async {
    await _auth.verifyPhoneNumber(
      phoneNumber:              phoneNumber,
      verificationCompleted:    (cred) async =>
      await _auth.signInWithCredential(cred),
      verificationFailed:       (e) => onError(e.message ?? 'OTP error'),
      codeSent:                 (id, _) => onCodeSent(id),
      codeAutoRetrievalTimeout: (_) {},
    );
  }

  Future<UserCredential> verifyOTP({
    required String verificationId,
    required String otp,
  }) async {
    final cred = PhoneAuthProvider.credential(
      verificationId: verificationId,
      smsCode:        otp,
    );
    return _auth.signInWithCredential(cred);
  }

  // ── Firestore: save (merge so it never overwrites) ────────
  Future<void> saveUser(UserModel user) async {
    await _db
        .collection('users')
        .doc(user.uid)
        .set(user.toFirestore(), SetOptions(merge: true))
        .timeout(const Duration(seconds: 5));
  }

  // ── Firestore: fetch (auto-create on first login) ─────────
  Future<UserModel?> fetchUser(String uid) async {
    try {
      // ── TIMEOUT: max 4 seconds for Firestore read ──
      final doc = await _db
          .collection('users')
          .doc(uid)
          .get()
          .timeout(const Duration(seconds: 10));

      if (doc.exists) return UserModel.fromFirestore(doc);

      // First time → auto-create from Firebase Auth info
      final fbUser = _auth.currentUser;
      if (fbUser == null) return null;

      final newUser = UserModel(
        uid:        fbUser.uid,
        name:       fbUser.displayName ?? '',
        email:      fbUser.email ?? '',
        phone:      fbUser.phoneNumber ?? '',
        department: '',
        year:       '',
        role:       UserRole.student,
        photoUrl:   fbUser.photoURL,
        createdAt:  DateTime.now(),
      );

      await saveUser(newUser);
      return newUser;
    } catch (e) {
      debugPrint('fetchUser error: $e');
      rethrow;
    }
  }
  // ── FCM token (merge: true = never fails) ─────────────────
  Future<void> updateFcmToken(String uid, String token) async {
    await _db
        .collection('users')
        .doc(uid)
        .set({'fcmToken': token}, SetOptions(merge: true));
  }

  // ── Sign out ──────────────────────────────────────────────
  Future<void> signOut() async {
    try { await _googleSignIn.signOut(); } catch (_) {}
    await _auth.signOut();
  }
}