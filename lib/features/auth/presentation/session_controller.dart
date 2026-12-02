import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/app_error.dart';
import '../../../core/result/result.dart';
import '../data/auth_providers.dart';
import '../domain/auth_repository.dart';
import '../domain/session_state.dart';
import '../domain/user_profile.dart';
import '../domain/weight_unit.dart';

class SessionController extends Notifier<SessionState> {
  @override
  SessionState build() {
    final repository = ref.watch(authRepositoryProvider);
    final subscription = repository.authEvents.listen(_onAuthEvent);
    ref.onDispose(subscription.cancel);

    final userId = repository.currentUserId;
    if (userId == null) {
      return const SessionState.unauthenticated();
    }

    Future<void>.microtask(() => _loadProfile(userId));
    return const SessionState.unknown();
  }

  void _onAuthEvent(AuthSessionEvent event) {
    if (event.type == AuthEventType.signedOut) {
      // Keep the explicit reason published by signOut(); the auth event that
      // follows must not erase it before async cleanup can read it.
      if (!state.explicitSignOut) {
        state = const SessionState.unauthenticated();
      }
      return;
    }

    final userId =
        event.userId ?? ref.read(authRepositoryProvider).currentUserId;
    if (userId == null) {
      return;
    }

    Future<void>.microtask(() => _loadProfile(userId));
  }

  Future<void> _loadProfile(String userId) async {
    final result = await ref.read(authRepositoryProvider).fetchProfile(userId);
    if (!ref.mounted) {
      return;
    }

    switch (result) {
      case Ok<UserProfile>(value: final profile):
        if (!profile.isActive) {
          await ref.read(authRepositoryProvider).signOut();
          if (!ref.mounted) {
            return;
          }
          state = const SessionState.unauthenticated(
            message: 'Cuenta suspendida. Contacta al administrador.',
          );
          return;
        }
        state = SessionState.authenticated(profile);
      case Failure<UserProfile>(error: final error):
        state = SessionState.unauthenticated(message: error.message);
    }
  }

  Future<Result<bool>> signIn({
    required String email,
    required String password,
  }) async {
    final repository = ref.read(authRepositoryProvider);
    final result = await repository.signInWithPassword(
      email: email.trim(),
      password: password,
    );

    if (result is Failure<bool>) {
      return Failure<bool>(result.error);
    }

    final userId = repository.currentUserId;
    if (userId == null) {
      return const Failure<bool>(
        AuthError('No se pudo iniciar sesión. Inténtalo de nuevo.'),
      );
    }

    final profileResult = await repository.fetchProfile(userId);
    if (!ref.mounted) {
      return const Failure<bool>(UnexpectedError());
    }

    switch (profileResult) {
      case Ok<UserProfile>(value: final profile):
        if (!profile.isActive) {
          await repository.signOut();
          if (!ref.mounted) {
            return const Failure<bool>(UnexpectedError());
          }
          state = const SessionState.unauthenticated(
            message: 'Cuenta suspendida. Contacta al administrador.',
          );
          return const Failure<bool>(
            AuthError('Cuenta suspendida. Contacta al administrador.'),
          );
        }
        state = SessionState.authenticated(profile);
        return const Ok<bool>(true);
      case Failure<UserProfile>(error: final error):
        await repository.signOut();
        if (!ref.mounted) {
          return const Failure<bool>(UnexpectedError());
        }
        state = SessionState.unauthenticated(message: error.message);
        return Failure<bool>(error);
    }
  }

  Future<Result<SignUpOutcome>> signUp({
    required String email,
    required String password,
    required String displayName,
  }) async {
    final repository = ref.read(authRepositoryProvider);
    final result = await repository.signUp(
      email: email.trim(),
      password: password,
      displayName: displayName.trim(),
    );

    if (result is Failure<SignUpOutcome>) {
      return Failure<SignUpOutcome>(result.error);
    }

    final outcome = (result as Ok<SignUpOutcome>).value;
    if (outcome.requiresEmailConfirmation) {
      state = const SessionState.unauthenticated(
        message: 'Revisa tu correo para confirmar la cuenta.',
      );
      return Ok<SignUpOutcome>(outcome);
    }

    final profile = outcome.profile;
    if (profile != null) {
      if (!profile.isActive) {
        await repository.signOut();
        return const Failure<SignUpOutcome>(
          AuthError('Cuenta suspendida. Contacta al administrador.'),
        );
      }
      state = SessionState.authenticated(profile);
    }

    return Ok<SignUpOutcome>(outcome);
  }

  Future<Result<bool>> signInWithGoogle() {
    return ref.read(authRepositoryProvider).signInWithGoogle();
  }

  Future<void> signOut() async {
    // Publish the explicit reason before the auth event so the app can clear
    // the device-scoped workout only for a deliberate sign out.
    state = const SessionState.unauthenticated(explicitSignOut: true);
    await ref.read(authRepositoryProvider).signOut();
  }

  Future<Result<UserProfile>> updateProfile({
    required String displayName,
    required WeightUnit preferredUnit,
    int? weeklyGoal,
  }) async {
    final profile = state.profile;
    if (profile == null) {
      return const Failure<UserProfile>(AuthError('No hay una sesión activa.'));
    }

    final result = await ref
        .read(authRepositoryProvider)
        .updateProfile(
          userId: profile.id,
          displayName: displayName.trim(),
          preferredUnit: preferredUnit,
          weeklyGoal: weeklyGoal ?? profile.weeklyGoal,
        );

    if (result is Ok<UserProfile>) {
      state = SessionState.authenticated(result.value);
    }

    return result;
  }
}

final sessionProvider = NotifierProvider<SessionController, SessionState>(
  SessionController.new,
);
