import 'dart:async';

import 'package:cr_pro/core/errors/app_error.dart';
import 'package:cr_pro/core/result/result.dart';
import 'package:cr_pro/features/auth/domain/auth_repository.dart';
import 'package:cr_pro/features/auth/domain/user_profile.dart';
import 'package:cr_pro/features/auth/domain/user_role.dart';
import 'package:cr_pro/features/auth/domain/weight_unit.dart';

class FakeAuthRepository implements AuthRepository {
  FakeAuthRepository({
    UserProfile? profile,
    this.signInError,
    this.requiresEmailConfirmation = false,
    String? initialUserId,
  }) : profile =
           profile ??
           const UserProfile(
             id: 'user-1',
             email: 'cliente@example.com',
             displayName: 'Cliente Demo',
             role: UserRole.client,
             preferredUnit: WeightUnit.lb,
             isActive: true,
           ) {
    _currentUserId = initialUserId;
  }

  UserProfile profile;
  AppError? signInError;
  AppError? passwordResetError;
  AppError? updatePasswordError;
  bool requiresEmailConfirmation;

  bool passwordResetSent = false;
  String? lastResetEmail;
  String? updatedPassword;

  String? _currentUserId;
  final StreamController<AuthSessionEvent> _events =
      StreamController<AuthSessionEvent>.broadcast();

  @override
  String? get currentUserId => _currentUserId;

  @override
  Stream<AuthSessionEvent> get authEvents => _events.stream;

  @override
  Future<Result<bool>> signInWithPassword({
    required String email,
    required String password,
  }) async {
    final error = signInError;
    if (error != null) {
      return Failure<bool>(error);
    }

    _currentUserId = profile.id;
    _events.add(
      AuthSessionEvent(type: AuthEventType.signedIn, userId: profile.id),
    );
    return const Ok<bool>(true);
  }

  @override
  Future<Result<SignUpOutcome>> signUp({
    required String email,
    required String password,
    required String displayName,
  }) async {
    if (requiresEmailConfirmation) {
      return const Ok<SignUpOutcome>(
        SignUpOutcome(requiresEmailConfirmation: true),
      );
    }

    profile = profile.copyWith(displayName: displayName);
    _currentUserId = profile.id;
    _events.add(
      AuthSessionEvent(type: AuthEventType.signedIn, userId: profile.id),
    );
    return Ok<SignUpOutcome>(
      SignUpOutcome(requiresEmailConfirmation: false, profile: profile),
    );
  }

  @override
  Future<Result<bool>> signInWithGoogle() async => const Ok<bool>(true);

  @override
  Future<Result<bool>> sendPasswordReset(String email) async {
    final error = passwordResetError;
    if (error != null) {
      return Failure<bool>(error);
    }

    passwordResetSent = true;
    lastResetEmail = email;
    return const Ok<bool>(true);
  }

  @override
  Future<Result<bool>> updatePassword(String newPassword) async {
    final error = updatePasswordError;
    if (error != null) {
      return Failure<bool>(error);
    }

    updatedPassword = newPassword;
    _events.add(
      AuthSessionEvent(
        type: AuthEventType.userUpdated,
        userId: _currentUserId ?? profile.id,
      ),
    );
    return const Ok<bool>(true);
  }

  /// Simula la llegada del enlace de recuperación desde Supabase.
  void emitPasswordRecovery() {
    _currentUserId = profile.id;
    _events.add(
      AuthSessionEvent(
        type: AuthEventType.passwordRecovery,
        userId: profile.id,
      ),
    );
  }

  @override
  Future<void> signOut() async {
    _currentUserId = null;
    _events.add(const AuthSessionEvent(type: AuthEventType.signedOut));
  }

  /// Simulates a token expiration / external sign out (not user-initiated).
  void emitSignedOut() {
    _currentUserId = null;
    _events.add(const AuthSessionEvent(type: AuthEventType.signedOut));
  }

  @override
  Future<Result<UserProfile>> fetchProfile(String userId) async {
    return Ok<UserProfile>(profile);
  }

  @override
  Future<Result<UserProfile>> updateProfile({
    required String userId,
    required String displayName,
    required WeightUnit preferredUnit,
    required int weeklyGoal,
  }) async {
    profile = profile.copyWith(
      displayName: displayName,
      preferredUnit: preferredUnit,
      weeklyGoal: weeklyGoal,
    );
    return Ok<UserProfile>(profile);
  }

  Future<void> dispose() => _events.close();
}
