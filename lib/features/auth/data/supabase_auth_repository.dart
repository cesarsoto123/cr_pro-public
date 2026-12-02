import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/config/app_config.dart';
import '../../../core/errors/app_error.dart';
import '../../../core/result/result.dart';
import '../domain/auth_repository.dart';
import '../domain/user_profile.dart';
import '../domain/weight_unit.dart';
import 'auth_error_mapper.dart';
import 'user_profile_mapper.dart';

class SupabaseAuthRepository implements AuthRepository {
  SupabaseAuthRepository(this._client);

  static const String _profileColumns =
      'id, email, display_name, role, preferred_unit, is_active, weekly_goal';

  final SupabaseClient _client;

  @override
  String? get currentUserId => _client.auth.currentSession?.user.id;

  @override
  Stream<AuthSessionEvent> get authEvents =>
      _client.auth.onAuthStateChange.map(_mapAuthState);

  @override
  Future<Result<bool>> signInWithPassword({
    required String email,
    required String password,
  }) async {
    try {
      await _client.auth.signInWithPassword(email: email, password: password);
      return const Ok(true);
    } catch (error) {
      return Failure(AuthErrorMapper.map(error));
    }
  }

  @override
  Future<Result<SignUpOutcome>> signUp({
    required String email,
    required String password,
    required String displayName,
  }) async {
    try {
      final response = await _client.auth.signUp(
        email: email,
        password: password,
        data: {'full_name': displayName},
      );

      final session = response.session;
      if (session == null) {
        return const Ok(SignUpOutcome(requiresEmailConfirmation: true));
      }

      final profileResult = await fetchProfile(session.user.id);
      switch (profileResult) {
        case Ok<UserProfile>(value: final profile):
          return Ok(
            SignUpOutcome(requiresEmailConfirmation: false, profile: profile),
          );
        case Failure<UserProfile>(error: final error):
          await signOut();
          return Failure(error);
      }
    } catch (error) {
      return Failure(AuthErrorMapper.map(error));
    }
  }

  @override
  Future<Result<bool>> signInWithGoogle() async {
    try {
      final launched = await _client.auth.signInWithOAuth(
        OAuthProvider.google,
        // A custom scheme cannot be handled by the browser; web must return to
        // the origin that Supabase has allow-listed for this environment.
        redirectTo: kIsWeb ? Uri.base.origin : AppConfig.authRedirectUrl,
      );
      if (!launched) {
        return const Failure(
          AuthError('No se pudo abrir el inicio de sesión con Google.'),
        );
      }
      return const Ok(true);
    } catch (error) {
      return Failure(AuthErrorMapper.map(error));
    }
  }

  @override
  Future<Result<bool>> sendPasswordReset(String email) async {
    try {
      await _client.auth.resetPasswordForEmail(
        email.trim(),
        redirectTo: kIsWeb ? Uri.base.origin : AppConfig.authRedirectUrl,
      );
      return const Ok(true);
    } catch (error) {
      return Failure(AuthErrorMapper.map(error));
    }
  }

  @override
  Future<Result<bool>> updatePassword(String newPassword) async {
    try {
      final response = await _client.auth.updateUser(
        UserAttributes(password: newPassword),
      );
      return Ok(response.user != null);
    } catch (error) {
      return Failure(AuthErrorMapper.map(error));
    }
  }

  @override
  Future<void> signOut() async {
    try {
      await _client.auth.signOut();
    } on AuthException {
      // La sesión local se limpia igualmente en el controlador.
    }
  }

  @override
  Future<Result<UserProfile>> fetchProfile(String userId) async {
    try {
      if (userId == currentUserId) {
        final data = await _client
            .from('users')
            .select(_profileColumns)
            .eq('id', userId)
            .maybeSingle();

        if (data != null) {
          return Ok(UserProfileMapper.fromMap(data));
        }

        // Si RLS bloquea la lectura (cuenta suspendida), el RPC permite
        // leer el propio perfil para detectar el estado.
        try {
          final response = await _client.rpc('get_my_profile');
          final rows = (response as List<dynamic>).cast<Map<String, dynamic>>();
          if (rows.isNotEmpty) {
            return Ok(UserProfileMapper.fromMap(rows.first));
          }
        } on PostgrestException catch (error) {
          if (error.code != 'PGRST202' && error.code != '42883') {
            rethrow;
          }
        }

        return const Failure(
          AuthError('No se encontró el perfil del usuario.'),
        );
      }

      final data = await _client
          .from('users')
          .select(_profileColumns)
          .eq('id', userId)
          .maybeSingle();

      if (data == null) {
        return const Failure(
          AuthError('No se encontró el perfil del usuario.'),
        );
      }

      return Ok(UserProfileMapper.fromMap(data));
    } catch (error) {
      return Failure(AuthErrorMapper.map(error));
    }
  }

  @override
  Future<Result<UserProfile>> updateProfile({
    required String userId,
    required String displayName,
    required WeightUnit preferredUnit,
    required int weeklyGoal,
  }) async {
    try {
      final data = await _client
          .from('users')
          .update({
            'display_name': displayName,
            'preferred_unit': preferredUnit.dbValue,
            'weekly_goal': weeklyGoal,
          })
          .eq('id', userId)
          .select(_profileColumns)
          .single();

      return Ok(UserProfileMapper.fromMap(data));
    } catch (error) {
      return Failure(AuthErrorMapper.map(error));
    }
  }

  AuthSessionEvent _mapAuthState(AuthState state) {
    final type = switch (state.event) {
      AuthChangeEvent.signedIn => AuthEventType.signedIn,
      AuthChangeEvent.signedOut => AuthEventType.signedOut,
      AuthChangeEvent.tokenRefreshed => AuthEventType.tokenRefreshed,
      AuthChangeEvent.userUpdated => AuthEventType.userUpdated,
      AuthChangeEvent.initialSession =>
        state.session == null
            ? AuthEventType.signedOut
            : AuthEventType.signedIn,
      AuthChangeEvent.passwordRecovery => AuthEventType.passwordRecovery,
      _ => AuthEventType.userUpdated,
    };

    return AuthSessionEvent(type: type, userId: state.session?.user.id);
  }
}
