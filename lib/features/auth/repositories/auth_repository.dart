import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../core/models/user_model.dart';
import '../../../core/services/notification_service.dart';

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  // Web Client ID from google-services.json
  const webClientId = '343138815478-31h81b784de8332555thq13plj42uerj.apps.googleusercontent.com';
  return AuthRepository(FirebaseAuth.instance, GoogleSignIn(clientId: webClientId), FirebaseFirestore.instance);
});

final authStateProvider = StreamProvider<User?>((ref) {
  return ref.read(authRepositoryProvider).authStateChanges;
});

class AuthRepository {
  final FirebaseAuth _firebaseAuth;
  final GoogleSignIn _googleSignIn;
  final FirebaseFirestore _firestore;

  AuthRepository(this._firebaseAuth, this._googleSignIn, this._firestore);

  Stream<User?> get authStateChanges => _firebaseAuth.authStateChanges();

  Future<void> signInWithPhone(String phoneNumber, Function(String, int?) codeSent, Function(String) onError) async {
    print("DEBUG: signInWithPhone called for $phoneNumber");
    await _firebaseAuth.verifyPhoneNumber(
      phoneNumber: phoneNumber,
      verificationCompleted: (PhoneAuthCredential credential) async {
        print("DEBUG: verificationCompleted triggered (Auto-retrieval/Instant)");
        try {
          UserCredential cred = await _firebaseAuth.signInWithCredential(credential);
          await _syncUserToFirestore(cred.user);
          print("DEBUG: Auto-verification successful. User: ${cred.user?.uid}");
        } catch (e) {
           print("DEBUG: Auto-verification error: $e");
        }
      },
      verificationFailed: (FirebaseAuthException e) {
        print("DEBUG: verificationFailed: ${e.code} - ${e.message}");
        onError(e.message ?? 'Verification failed');
      },
      codeSent: (String verificationId, int? resendToken) {
         print("DEBUG: codeSent triggered. ID: $verificationId");
         codeSent(verificationId, resendToken);
      },
      codeAutoRetrievalTimeout: (String verificationId) {
        print("DEBUG: codeAutoRetrievalTimeout: $verificationId");
      },
    );
  }


  Future<void> verifyOTP(String verificationId, String smsCode) async {
    PhoneAuthCredential credential = PhoneAuthProvider.credential(
      verificationId: verificationId,
      smsCode: smsCode,
    );
    UserCredential cred = await _firebaseAuth.signInWithCredential(credential);
    await _syncUserToFirestore(cred.user);
  }

  Future<UserCredential?> signInWithGoogle() async {
    try {
      final GoogleSignInAccount? googleUser = await _googleSignIn.signIn();
      if (googleUser == null) return null;

      final GoogleSignInAuthentication googleAuth = await googleUser.authentication;
      final OAuthCredential credential = GoogleAuthProvider.credential(
        idToken: googleAuth.idToken,
        accessToken: googleAuth.accessToken,
      );

      UserCredential cred = await _firebaseAuth.signInWithCredential(credential);
      await _syncUserToFirestore(cred.user);
      return cred;
    } catch (e) {
      print("Google Sign In Error: $e");
      return null;
    }
  }
  
  Future<void> _syncUserToFirestore(User? user) async {
    if (user == null) return;
    final userDoc = _firestore.collection('users').doc(user.uid);
    final snapshot = await userDoc.get();

    if (!snapshot.exists) {
      // New User: Give 12 credits trial
      await userDoc.set({
        'uid': user.uid,
        'displayName': user.displayName ?? 'User',
        'phoneNumber': user.phoneNumber,
        'email': user.email,
        'photoUrl': user.photoURL,
        'joinedAt': FieldValue.serverTimestamp(),
        'isSeller': false,
        'stats': {'posts': 0, 'sold': 0, 'rating': 0.0},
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
      print("Error updating FCM token: $e");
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
      print('Error fetching user data: $e');
      return null;
    }
  }

  Future<void> signOut() async {
    await _googleSignIn.signOut();
    await _firebaseAuth.signOut();
  }
}
