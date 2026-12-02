import 'package:cr_pro/features/auth/data/auth_providers.dart';
import 'package:cr_pro/features/auth/presentation/password_recovery_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fake_auth_repository.dart';

void main() {
  test('el evento passwordRecovery activa el modo recuperación', () async {
    final repository = FakeAuthRepository();
    addTearDown(repository.dispose);

    final container = ProviderContainer(
      overrides: [authRepositoryProvider.overrideWithValue(repository)],
    );
    addTearDown(container.dispose);

    expect(container.read(passwordRecoveryProvider), isFalse);

    repository.emitPasswordRecovery();
    await Future<void>.delayed(Duration.zero);

    expect(container.read(passwordRecoveryProvider), isTrue);

    container.read(passwordRecoveryProvider.notifier).complete();
    expect(container.read(passwordRecoveryProvider), isFalse);
  });
}
