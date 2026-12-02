import '../../../core/result/result.dart';
import 'user_profile.dart';
import 'weight_unit.dart';

enum AuthEventType {
  signedIn,
  signedOut,
  tokenRefreshed,
  userUpdated,
  passwordRecovery,
}

class AuthSessionEvent {
  const AuthSessionEvent({required this.type, this.userId});

  final AuthEventType type;
  final String? userId;
}

class SignUpOutcome {
  const SignUpOutcome({required this.requiresEmailConfirmation, this.profile});

  final bool requiresEmailConfirmation;
  final UserProfile? profile;
}

abstract interface class AuthRepository {
  String? get currentUserId;

  Stream<AuthSessionEvent> get authEvents;

  Future<Result<bool>> signInWithPassword({
    required String email,
    required String password,
  });

  Future<Result<SignUpOutcome>> signUp({
    required String email,
    required String password,
    required String displayName,
  });

  Future<Result<bool>> signInWithGoogle();

  Future<Result<bool>> sendPasswordReset(String email);

  Future<Result<bool>> updatePassword(String newPassword);

  Future<void> signOut();

  Future<Result<UserProfile>> fetchProfile(String userId);

  Future<Result<UserProfile>> updateProfile({
    required String userId,
    required String displayName,
    required WeightUnit preferredUnit,
    required int weeklyGoal,
  });
}
