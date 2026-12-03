import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../core/models/user_model.dart';
import '../../../core/services/notification_service.dart';
import '../../../core/services/rate_limiter_service.dart';
import '../../../core/utils/app_error_handler.dart';
import '../../../core/utils/password_validator.dart';

const String orbitWebClientId =
    '343138815478-31h81b784de8332555thq13plj42uerj.apps.googleusercontent.com';

/// Builds a platform-correct [GoogleSignIn] instance:
/// Web requires `clientId`, whereas Android/iOS require `serverClientId`
/// so Play Services / Credential Manager issues an ID token for Firebase Auth.
GoogleSignIn buildGoogleSignIn({bool isWeb = kIsWeb}) {
  return GoogleSignIn(
    clientId: isWeb ? orbitWebClientId : null,
    serverClientId: isWeb ? null : orbitWebClientId,
    scopes: const ['email', 'profile'],
  );
}

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepository(
    FirebaseAuth.instance,
    buildGoogleSignIn(),
    FirebaseFirestore.instance,
    ref.read(rateLimiterServiceProvider),
  );
});

final authStateProvider = StreamProvider<User?>((ref) {
  return ref.read(authRepositoryProvider).authStateChanges;
});

class AuthRepository {
  final FirebaseAuth _firebaseAuth;
  final GoogleSignIn _googleSignIn;
  final FirebaseFirestore _firestore;
  final RateLimiterService _rateLimiter;

  AuthRepository(
    this._firebaseAuth,
    this._googleSignIn,
    this._firestore,
    this._rateLimiter,
  );

  Stream<User?> get authStateChanges => _firebaseAuth.authStateChanges();

  Future<UserCredential> signInWithEmail({
    required String email,
    required String password,
  }) async {
    final normalizedEmail = email.trim().toLowerCase();
    final emailErr = AuthInputValidator.validateEmail(normalizedEmail);
    if (emailErr != null) {
      throw AppException(
        code: 'invalid-email',
        enMessage: emailErr,
        bnMessage: AuthInputValidator.validateEmail(normalizedEmail, isBangla: true)!,
      );
    }

    await _rateLimiter.ensureAllowed(RateLimitAction.login, identifier: normalizedEmail);

    try {
      final cred = await _firebaseAuth.signInWithEmailAndPassword(
        email: normalizedEmail,
        password: password,
      );
      await _syncUserToFirestore(cred.user);
      await _rateLimiter.reset(RateLimitAction.login, identifier: normalizedEmail);
      return cred;
    } catch (e) {
      await _rateLimiter.recordAttempt(RateLimitAction.login, identifier: normalizedEmail);
      rethrow;
    }
  }

  Future<UserCredential> registerWithEmail({
    required String name,
    required String email,
    required String password,
  }) async {
    final trimmedName = name.trim();
    final normalizedEmail = email.trim().toLowerCase();

    final nameErr = AuthInputValidator.validateDisplayName(trimmedName);
    if (nameErr != null) {
      throw AppException(
        code: 'invalid-name',
        enMessage: nameErr,
        bnMessage: AuthInputValidator.validateDisplayName(trimmedName, isBangla: true)!,
      );
    }

    final emailErr = AuthInputValidator.validateEmail(normalizedEmail);
    if (emailErr != null) {
      throw AppException(
        code: 'invalid-email',
        enMessage: emailErr,
        bnMessage: AuthInputValidator.validateEmail(normalizedEmail, isBangla: true)!,
      );
    }

    final pwdErr = AuthInputValidator.validatePassword(password, email: normalizedEmail);
    if (pwdErr != null) {
      throw AppException(
        code: 'weak-password',
        enMessage: pwdErr,
        bnMessage: AuthInputValidator.validatePassword(
          password,
          email: normalizedEmail,
          isBangla: true,
        )!,
      );
    }

    await _rateLimiter.ensureAllowed(RateLimitAction.register);

    try {
      final cred = await _firebaseAuth.createUserWithEmailAndPassword(
        email: normalizedEmail,
        password: password,
      );
      try {
        await cred.user?.updateDisplayName(trimmedName);
        await cred.user?.reload();
      } catch (e) {
        debugPrint('Profile displayName refresh skipped: $e');
      }
      final refreshedUser = _firebaseAuth.currentUser ?? cred.user;
      await _syncUserToFirestore(refreshedUser, overrideDisplayName: trimmedName);
      await _rateLimiter.recordAttempt(RateLimitAction.register);

      // Best-effort verification email
      try {
        await cred.user?.sendEmailVerification();
      } catch (e) {
        debugPrint('Email verification send skipped: $e');
      }

      return cred;
    } catch (e) {
      await _rateLimiter.recordAttempt(RateLimitAction.register);
      rethrow;
    }
  }

  Future<void> sendPasswordResetEmail(String email) async {
    final normalizedEmail = email.trim().toLowerCase();
    final emailErr = AuthInputValidator.validateEmail(normalizedEmail);
    if (emailErr != null) {
      throw AppException(
        code: 'invalid-email',
        enMessage: emailErr,
        bnMessage: AuthInputValidator.validateEmail(normalizedEmail, isBangla: true)!,
      );
    }

    await _rateLimiter.ensureAllowed(RateLimitAction.otpOrReset, identifier: normalizedEmail);
    await _rateLimiter.recordAttempt(RateLimitAction.otpOrReset, identifier: normalizedEmail);
    await _firebaseAuth.sendPasswordResetEmail(email: normalizedEmail);
  }

  Future<void> signInWithPhone(
    String phoneNumber,
    Function(String, int?) codeSent,
    Function(String) onError,
  ) async {
    final phoneErr = AuthInputValidator.validateBdPhone(phoneNumber);
    if (phoneErr != null) {
      onError(phoneErr);
      return;
    }

    try {
      await _rateLimiter.ensureAllowed(RateLimitAction.otpOrReset, identifier: phoneNumber);
      await _rateLimiter.recordAttempt(RateLimitAction.otpOrReset, identifier: phoneNumber);
    } catch (e) {
      onError(AppErrorHandler.getMessage(e));
      return;
    }

    await _firebaseAuth.verifyPhoneNumber(
      phoneNumber: phoneNumber,
      verificationCompleted: (PhoneAuthCredential credential) async {
        try {
          UserCredential cred = await _firebaseAuth.signInWithCredential(credential);
          await _syncUserToFirestore(cred.user);
        } catch (e) {
          debugPrint('Auto-verification error: $e');
          onError(AppErrorHandler.getMessage(e));
        }
      },
      verificationFailed: (FirebaseAuthException e) {
        debugPrint('verificationFailed: ${e.code} - ${e.message}');
        onError(AppErrorHandler.getMessage(e));
      },
      codeSent: (String verificationId, int? resendToken) {
        codeSent(verificationId, resendToken);
      },
      codeAutoRetrievalTimeout: (String verificationId) {
        debugPrint('codeAutoRetrievalTimeout: $verificationId');
      },
    );
  }

  Future<void> verifyOTP(String verificationId, String smsCode) async {
    await _rateLimiter.ensureAllowed(RateLimitAction.login, identifier: 'otp_$verificationId');
    try {
      PhoneAuthCredential credential = PhoneAuthProvider.credential(
        verificationId: verificationId,
        smsCode: smsCode,
      );
      UserCredential cred = await _firebaseAuth.signInWithCredential(credential);
      await _syncUserToFirestore(cred.user);
      await _rateLimiter.reset(RateLimitAction.login, identifier: 'otp_$verificationId');
    } catch (e) {
      await _rateLimiter.recordAttempt(RateLimitAction.login, identifier: 'otp_$verificationId');
      rethrow;
    }
  }

  Future<UserCredential?> signInWithGoogle() async {
    await _rateLimiter.ensureAllowed(RateLimitAction.googleAuth);

    try {
      final GoogleSignInAccount? googleUser = await _googleSignIn.signIn();
      if (googleUser == null) return null; // User cancelled sign-in

      final GoogleSignInAuthentication googleAuth = await googleUser.authentication;
      if (googleAuth.idToken == null && googleAuth.accessToken == null) {
        throw const AppException(
          code: 'google-token-missing',
          enMessage: 'Google sign-in did not return authentication tokens. Please try again.',
          bnMessage: 'গুগল লগইন টোকেন পাওয়া যায়নি। অনুগ্রহ করে আবার চেষ্টা করুন।',
        );
      }

      final OAuthCredential credential = GoogleAuthProvider.credential(
        idToken: googleAuth.idToken,
        accessToken: googleAuth.accessToken,
      );

      UserCredential cred = await _firebaseAuth.signInWithCredential(credential);
      await _syncUserToFirestore(cred.user);
      await _rateLimiter.reset(RateLimitAction.googleAuth);
      return cred;
    } on PlatformException catch (e) {
      if (e.code == 'sign_in_canceled' || e.code == 'canceled') {
        return null;
      }
      await _rateLimiter.recordAttempt(RateLimitAction.googleAuth);
      rethrow;
    } catch (e) {
      await _rateLimiter.recordAttempt(RateLimitAction.googleAuth);
      rethrow;
    }
  }

  Future<void> ensureUserProfile(User user) => _syncUserToFirestore(user);

  Future<void> _syncUserToFirestore(User? user, {String? overrideDisplayName}) async {
    if (user == null) return;
    final userDoc = _firestore.collection('users').doc(user.uid);
    final snapshot = await userDoc.get();

    if (!snapshot.exists) {
      // New User: Give 12 credits trial
      await userDoc.set({
        'uid': user.uid,
        'displayName': overrideDisplayName ?? user.displayName ?? 'User',
        'phoneNumber': user.phoneNumber,
        'email': user.email,
        'photoUrl': user.photoURL,
        'joinedAt': FieldValue.serverTimestamp(),
        'isSeller': false,
        'isVerified': false,
        'isAdmin': false,
        'isBanned': false,
        'warningCount': 0,
        'stats': {'posts': 0, 'sold': 0, 'rating': 0.0, 'reviewCount': 0, 'responseRate': 0, 'responseTime': 0},
        'boostCredits': 12, // Free Trial
      });
    }

    // Always update FCM Token on login/sync
    try {
      final token = await NotificationService().getFCMToken();
      if (token != null) {
        await userDoc.update({'fcmToken': token});
      }
    } catch (e) {
      debugPrint('Failed to update FCM token: $e');
    }
  }

  Future<UserModel?> getUserData(String uid) async {
    try {
      final doc = await _firestore.collection('users').doc(uid).get();
      if (doc.exists && doc.data() != null) {
        return UserModel.fromMap(doc.data()!, doc.id);
      }
      return null;
    } catch (e) {
      debugPrint('Error fetching user data: $e');
      return null;
    }
  }

  Future<void> signOut() async {
    try {
      await _googleSignIn.signOut();
    } catch (e) {
      debugPrint('Google signOut error: $e');
    }
    await _firebaseAuth.signOut();
  }
}
