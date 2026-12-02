import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/auth_providers.dart';
import '../domain/auth_repository.dart';

/// Recuerda que la sesión actual viene de un enlace de recuperación.
///
/// Mientras esté activo, el router mantiene al usuario en la pantalla para
/// definir su nueva contraseña, aunque Supabase ya haya creado una sesión.
class PasswordRecoveryController extends Notifier<bool> {
  @override
  bool build() {
    final repository = ref.watch(authRepositoryProvider);
    final subscription = repository.authEvents.listen((event) {
      switch (event.type) {
        case AuthEventType.passwordRecovery:
          state = true;
        case AuthEventType.signedOut:
          state = false;
        case AuthEventType.signedIn:
        case AuthEventType.tokenRefreshed:
        case AuthEventType.userUpdated:
          break;
      }
    });
    ref.onDispose(subscription.cancel);
    return false;
  }

  void complete() {
    state = false;
  }
}

final passwordRecoveryProvider =
    NotifierProvider<PasswordRecoveryController, bool>(
      PasswordRecoveryController.new,
    );
