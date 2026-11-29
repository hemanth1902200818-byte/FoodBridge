import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import '../models/app_user_model.dart';

class AuthRepository {
  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;
  final GoogleSignIn _googleSignIn;

  AuthRepository({
    FirebaseAuth? auth,
    FirebaseFirestore? firestore,
    GoogleSignIn? googleSignIn,
  })  : _auth = auth ?? FirebaseAuth.instance,
        _firestore = firestore ?? FirebaseFirestore.instance,
        _googleSignIn = googleSignIn ?? GoogleSignIn();

  Stream<User?> authStateChanges() => _auth.authStateChanges();

  Stream<AppUserModel?> watchAppUser(String uid) {
    return _firestore.collection('users').doc(uid).snapshots().map((doc) {
      if (!doc.exists) return null;
      return AppUserModel.fromDoc(doc);
    });
  }

  Future<void> _ensureUserDocument(User user, {String? fallbackPhone}) async {
    final userRef = _firestore.collection('users').doc(user.uid);
    final doc = await userRef.get();
    if (!doc.exists) {
      await userRef.set({
        'uid': user.uid,
        'email': user.email,
        'phoneNumber': user.phoneNumber ?? fallbackPhone,
        'displayName': user.displayName ?? 'FoodBridge Member',
        'photoUrl': user.photoURL,
        'role': null,
        'onboardingCompleted': false,
        'isVerified': false,
        'ngoId': null,
        'stats': const UserStats().toMap(),
        'createdAt': FieldValue.serverTimestamp(),
      });
    }
  }

  /// Real Google OAuth 2.0 Sign-In
  Future<void> signInWithGoogle() async {
    final googleUser = await _googleSignIn.signIn();
    if (googleUser == null) return;

    final googleAuth = await googleUser.authentication;
    final credential = GoogleAuthProvider.credential(
      accessToken: googleAuth.accessToken,
      idToken: googleAuth.idToken,
    );

    final userCred = await _auth.signInWithCredential(credential);
    final user = userCred.user;
    if (user != null) {
      await _ensureUserDocument(user);
    }
  }

  /// Step 1 of Real Phone SMS OTP: Sends 6-digit verification SMS via Firebase Auth
  Future<void> sendPhoneOtp({
    required String phoneNumber,
    required void Function(String verificationId) onCodeSent,
    required void Function(String errorMessage) onFailed,
  }) async {
    await _auth.verifyPhoneNumber(
      phoneNumber: phoneNumber.trim(),
      timeout: const Duration(seconds: 60),
      verificationCompleted: (PhoneAuthCredential credential) async {
        final cred = await _auth.signInWithCredential(credential);
        if (cred.user != null) {
          await _ensureUserDocument(cred.user!, fallbackPhone: phoneNumber);
        }
      },
      verificationFailed: (FirebaseAuthException e) {
        onFailed(e.message ?? 'Phone verification failed.');
      },
      codeSent: (String verificationId, int? resendToken) {
        onCodeSent(verificationId);
      },
      codeAutoRetrievalTimeout: (_) {},
    );
  }

  /// Step 2 of Real Phone SMS OTP: Verifies the 6-digit code entered by user
  Future<void> verifyPhoneOtp({
    required String verificationId,
    required String smsCode,
    required String phoneNumber,
  }) async {
    final credential = PhoneAuthProvider.credential(
      verificationId: verificationId,
      smsCode: smsCode.trim(),
    );
    final userCred = await _auth.signInWithCredential(credential);
    if (userCred.user != null) {
      await _ensureUserDocument(userCred.user!, fallbackPhone: phoneNumber);
    }
  }

  Future<void> selectRole(String uid, UserRole role) async {
    await _firestore.collection('users').doc(uid).set({
      'role': role.value,
      'isVerified': role == UserRole.donor || role == UserRole.admin,
    }, SetOptions(merge: true));
  }

  Future<void> completeOnboarding({
    required String uid,
    required UserRole role,
    required String displayName,
    required String phoneNumber,
    String? organizationName,
    String? registrationNumber,
    int? dailyCapacityServings,
    String? address,
  }) async {
    String? ngoId;
    if (role == UserRole.ngo) {
      final ngoRef = _firestore.collection('ngos').doc();
      ngoId = ngoRef.id;
      await ngoRef.set({
        'id': ngoId,
        'ownerUid': uid,
        'name': organizationName?.trim() ?? displayName.trim(),
        'registrationNumber': registrationNumber?.trim() ?? '',
        'dailyCapacityServings': dailyCapacityServings ?? 100,
        'address': address?.trim() ?? '',
        'verificationStatus': 'pending',
        'createdAt': FieldValue.serverTimestamp(),
      });
    }

    await _firestore.collection('users').doc(uid).set({
      'displayName': displayName.trim(),
      'phoneNumber': phoneNumber.trim(),
      'ngoId': ngoId,
      'onboardingCompleted': true,
    }, SetOptions(merge: true));
  }

  Future<void> signOut() async {
    try {
      await _googleSignIn.signOut();
    } catch (_) {}
    await _auth.signOut();
  }
}