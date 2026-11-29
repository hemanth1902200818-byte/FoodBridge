import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/models/app_user_model.dart';
import '../../data/repositories/auth_repository.dart';

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepository();
});

final authStateProvider = StreamProvider<User?>((ref) {
  return ref.watch(authRepositoryProvider).authStateChanges();
});

final currentAppUserProvider = StreamProvider<AppUserModel?>((ref) {
  final authUser = ref.watch(authStateProvider).value;
  if (authUser == null) return Stream.value(null);
  return ref.watch(authRepositoryProvider).watchAppUser(authUser.uid);
});

class AuthActionNotifier extends StateNotifier<AsyncValue<void>> {
  final AuthRepository _repo;

  AuthActionNotifier(this._repo) : super(const AsyncData(null));

  Future<void> signInWithGoogle() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() => _repo.signInWithGoogle());
  }

  Future<void> sendPhoneOtp({
    required String phoneNumber,
    required void Function(String verificationId) onCodeSent,
    required void Function(String errorMessage) onFailed,
  }) async {
    state = const AsyncLoading();
    try {
      await _repo.sendPhoneOtp(
        phoneNumber: phoneNumber,
        onCodeSent: (verId) {
          state = const AsyncData(null);
          onCodeSent(verId);
        },
        onFailed: (err) {
          state = AsyncError(err, StackTrace.current);
          onFailed(err);
        },
      );
    } catch (e, st) {
      state = AsyncError(e, st);
    }
  }

  Future<bool> verifyPhoneOtp({
    required String verificationId,
    required String smsCode,
    required String phoneNumber,
  }) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(
      () => _repo.verifyPhoneOtp(
        verificationId: verificationId,
        smsCode: smsCode,
        phoneNumber: phoneNumber,
      ),
    );
    return !state.hasError;
  }

  Future<void> selectRole(String uid, UserRole role) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() => _repo.selectRole(uid, role));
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
    state = const AsyncLoading();
    state = await AsyncValue.guard(
      () => _repo.completeOnboarding(
        uid: uid,
        role: role,
        displayName: displayName,
        phoneNumber: phoneNumber,
        organizationName: organizationName,
        registrationNumber: registrationNumber,
        dailyCapacityServings: dailyCapacityServings,
        address: address,
      ),
    );
  }

  Future<void> signOut() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() => _repo.signOut());
  }
}

final authActionProvider =
    StateNotifierProvider<AuthActionNotifier, AsyncValue<void>>((ref) {
  return AuthActionNotifier(ref.watch(authRepositoryProvider));
});