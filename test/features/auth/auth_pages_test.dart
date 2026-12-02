import 'package:cr_pro/app/theme.dart';
import 'package:cr_pro/features/auth/data/auth_providers.dart';
import 'package:cr_pro/features/auth/presentation/forgot_password_page.dart';
import 'package:cr_pro/features/auth/presentation/login_page.dart';
import 'package:cr_pro/features/auth/presentation/register_page.dart';
import 'package:cr_pro/features/auth/presentation/reset_password_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'fake_auth_repository.dart';

void main() {
  testWidgets('el login es oscuro y conserva sus campos y acciones', (
    tester,
  ) async {
    await _pumpAuth(tester, initialLocation: '/login');

    expect(find.byKey(const Key('auth_background')), findsOneWidget);
    expect(find.text('¡Bienvenido!'), findsOneWidget);
    expect(find.byKey(const Key('login_email')), findsOneWidget);
    expect(find.byKey(const Key('login_password')), findsOneWidget);
    expect(find.byKey(const Key('login_submit')), findsOneWidget);
    expect(find.byKey(const Key('login_google')), findsOneWidget);

    final region = tester.widget<AnnotatedRegion<SystemUiOverlayStyle>>(
      find.byType(AnnotatedRegion<SystemUiOverlayStyle>).first,
    );
    expect(region.value.statusBarIconBrightness, Brightness.light);
  });

  testWidgets('el login valida correo y contraseña', (tester) async {
    await _pumpAuth(tester, initialLocation: '/login');

    await tester.tap(find.byKey(const Key('login_submit')));
    await tester.pumpAndSettle();

    expect(find.text('El correo es obligatorio.'), findsOneWidget);
    expect(find.text('La contraseña es obligatoria.'), findsOneWidget);
  });

  testWidgets('el login navega a registro y recuperación', (tester) async {
    final router = await _pumpAuth(tester, initialLocation: '/login');

    await tester.tap(find.byKey(const Key('login_register')));
    await tester.pumpAndSettle();
    expect(router.state.matchedLocation, '/register');
    expect(find.text('Crea tu cuenta'), findsOneWidget);

    router.go('/login');
    await tester.pumpAndSettle();
    await tester.tap(find.text('¿Olvidaste tu contraseña?'));
    await tester.pumpAndSettle();
    expect(router.state.matchedLocation, '/forgot-password');
    expect(find.byKey(const Key('forgot_email')), findsOneWidget);
  });

  testWidgets('recuperación envía el enlace y confirma', (tester) async {
    final repository = FakeAuthRepository();
    final router = await _pumpAuth(
      tester,
      initialLocation: '/forgot-password',
      repository: repository,
    );

    await tester.enterText(
      find.byKey(const Key('forgot_email')),
      'cliente@example.com',
    );
    await tester.tap(find.byKey(const Key('forgot_submit')));
    await tester.pumpAndSettle();

    expect(repository.passwordResetSent, isTrue);
    expect(repository.lastResetEmail, 'cliente@example.com');
    expect(find.text('Revisa tu correo'), findsOneWidget);
    expect(router.state.matchedLocation, '/forgot-password');
  });

  testWidgets('recuperación exige un correo válido', (tester) async {
    await _pumpAuth(tester, initialLocation: '/forgot-password');

    await tester.tap(find.byKey(const Key('forgot_submit')));
    await tester.pumpAndSettle();

    expect(find.text('El correo es obligatorio.'), findsOneWidget);
  });

  testWidgets('registro valida sus cuatro campos', (tester) async {
    await _pumpAuth(tester, initialLocation: '/register');

    await tester.ensureVisible(find.byKey(const Key('register_submit')));
    await tester.tap(find.byKey(const Key('register_submit')));
    await tester.pumpAndSettle();

    expect(find.text('El nombre es obligatorio.'), findsOneWidget);
    expect(find.text('El correo es obligatorio.'), findsOneWidget);
    expect(find.text('La contraseña es obligatoria.'), findsOneWidget);
    expect(find.text('Confirma tu contraseña.'), findsOneWidget);
  });

  testWidgets('reset valida la nueva contraseña', (tester) async {
    await _pumpAuth(tester, initialLocation: '/reset-password');

    await tester.ensureVisible(find.byKey(const Key('reset_submit')));
    await tester.tap(find.byKey(const Key('reset_submit')));
    await tester.pumpAndSettle();

    expect(find.text('La contraseña es obligatoria.'), findsOneWidget);
    expect(find.text('Confirma tu contraseña.'), findsOneWidget);
  });

  testWidgets('reset guarda la contraseña y navega al inicio', (tester) async {
    final repository = FakeAuthRepository();
    final router = await _pumpAuth(
      tester,
      initialLocation: '/reset-password',
      repository: repository,
    );

    await tester.enterText(
      find.byKey(const Key('reset_password')),
      'NuevaClave123',
    );
    await tester.enterText(
      find.byKey(const Key('reset_confirm')),
      'NuevaClave123',
    );
    await tester.ensureVisible(find.byKey(const Key('reset_submit')));
    await tester.tap(find.byKey(const Key('reset_submit')));
    await tester.pumpAndSettle();

    expect(repository.updatedPassword, 'NuevaClave123');
    expect(router.state.matchedLocation, '/home');
  });

  testWidgets('en escritorio separa marca y formulario', (tester) async {
    await _pumpAuth(
      tester,
      initialLocation: '/login',
      size: const Size(1200, 900),
    );

    expect(find.byKey(const Key('auth_brand_panel')), findsOneWidget);
    expect(find.byKey(const Key('auth_form_card')), findsOneWidget);
    expect(find.byKey(const Key('auth_compact')), findsNothing);
    expect(find.text('Asciende cada semana.'), findsOneWidget);
    expect(find.text('CR SUPPS'), findsOneWidget);
    expect(find.byKey(const Key('login_submit')), findsOneWidget);
  });

  testWidgets('en compacto usa una sola columna sin marca lateral', (
    tester,
  ) async {
    await _pumpAuth(tester, initialLocation: '/login');

    expect(find.byKey(const Key('auth_compact')), findsOneWidget);
    expect(find.byKey(const Key('auth_brand_panel')), findsNothing);
    expect(find.byKey(const Key('auth_form_card')), findsNothing);
  });

  testWidgets('compacto con texto a 1.3x no desborda', (tester) async {
    await _pumpAuth(
      tester,
      initialLocation: '/login',
      size: const Size(360, 780),
      textScale: 1.3,
    );

    expect(find.byKey(const Key('login_email')), findsOneWidget);
    await tester.tap(find.byKey(const Key('login_register')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('register_name')), findsOneWidget);
  });
}

Future<GoRouter> _pumpAuth(
  WidgetTester tester, {
  required String initialLocation,
  Size size = const Size(440, 900),
  double textScale = 1,
  FakeAuthRepository? repository,
}) async {
  tester.view.physicalSize = size * 3;
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  repository ??= FakeAuthRepository();
  addTearDown(repository.dispose);

  final router = GoRouter(
    initialLocation: initialLocation,
    routes: [
      GoRoute(path: '/login', builder: (_, _) => const LoginPage()),
      GoRoute(path: '/register', builder: (_, _) => const RegisterPage()),
      GoRoute(
        path: '/forgot-password',
        builder: (_, _) => const ForgotPasswordPage(),
      ),
      GoRoute(
        path: '/reset-password',
        builder: (_, _) => const ResetPasswordPage(),
      ),
      GoRoute(
        path: '/home',
        builder: (_, _) => const Scaffold(body: Text('Inicio')),
      ),
    ],
  );
  addTearDown(router.dispose);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [authRepositoryProvider.overrideWithValue(repository)],
      child: MaterialApp.router(
        theme: AppTheme.dark,
        routerConfig: router,
        builder: (context, child) {
          return MediaQuery(
            data: MediaQuery.of(context).copyWith(
              disableAnimations: true,
              textScaler: TextScaler.linear(textScale),
            ),
            child: child!,
          );
        },
      ),
    ),
  );
  await tester.pumpAndSettle();
  return router;
}
