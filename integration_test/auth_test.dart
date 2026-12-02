import 'package:cr_pro/app/app.dart';
import 'package:cr_pro/core/config/app_config.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  const email = String.fromEnvironment('TEST_EMAIL');
  const password = String.fromEnvironment('TEST_PASSWORD');
  final skip = !AppConfig.isConfigured || email.isEmpty || password.isEmpty;

  testWidgets('login real contra Supabase, perfil y logout', (tester) async {
    await Supabase.initialize(
      url: AppConfig.supabaseUrl,
      publishableKey: AppConfig.supabaseAnonKey,
    );

    await Supabase.instance.client.auth.signOut();

    await tester.pumpWidget(const ProviderScope(child: CrProApp()));
    // La aurora de auth es una deriva lenta: no esperamos a que termine para
    // interactuar con el login.
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));

    expect(find.byKey(const Key('login_email')), findsOneWidget);

    await tester.enterText(find.byKey(const Key('login_email')), email);
    await tester.enterText(find.byKey(const Key('login_password')), password);
    await tester.tap(find.byKey(const Key('login_submit')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('app_avatar')), findsOneWidget);
    expect(find.byKey(const Key('week_line')), findsOneWidget);

    await tester.tap(find.byKey(const Key('app_avatar')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('app_avatar_profile')));
    await tester.pumpAndSettle();

    expect(find.text('Mi perfil'), findsOneWidget);

    final signOut = find.byKey(const Key('profile_signout'));
    await tester.ensureVisible(signOut);
    await tester.pumpAndSettle();
    await tester.tap(signOut);
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('login_email')), findsOneWidget);
  }, skip: skip);
}
