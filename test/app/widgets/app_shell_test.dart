import 'package:cr_pro/app/theme.dart';
import 'package:cr_pro/app/widgets/app_bottom_nav.dart';
import 'package:cr_pro/app/widgets/app_nav_rail.dart';
import 'package:cr_pro/app/widgets/app_shell.dart';
import 'package:cr_pro/app/widgets/app_top_bar.dart';
import 'package:cr_pro/features/auth/data/auth_providers.dart';
import 'package:cr_pro/features/auth/domain/user_profile.dart';
import 'package:cr_pro/features/auth/domain/user_role.dart';
import 'package:cr_pro/features/auth/domain/weight_unit.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../features/auth/fake_auth_repository.dart';

const UserProfile _profile = UserProfile(
  id: 'user-1',
  email: 'cesar@example.com',
  displayName: 'César',
  role: UserRole.client,
  preferredUnit: WeightUnit.lb,
  isActive: true,
  weeklyGoal: 4,
);

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await _loadAppFonts();
  });

  testWidgets('compacto conserva la bottom nav', (tester) async {
    var selected = 0;
    var trains = 0;

    await _pumpShell(
      tester,
      width: 440,
      onSelected: (index) => selected = index,
      onTrain: () => trains++,
    );

    expect(find.byType(AppBottomNav), findsOneWidget);
    expect(find.byType(AppTopBar), findsNothing);
    expect(find.byType(AppNavRail), findsNothing);
    expect(find.byKey(const Key('app_nav_home')), findsOneWidget);
    expect(find.byKey(const Key('app_nav_train')), findsOneWidget);
    expect(find.text('contenido'), findsOneWidget);

    await tester.tap(find.byKey(const Key('app_nav_progress')));
    await tester.tap(find.byKey(const Key('app_nav_train')));
    expect(selected, 1);
    expect(trains, 1);
  });

  testWidgets('medio usa top bar y limita el contenido a 760', (tester) async {
    var selected = 0;
    var trains = 0;

    await _pumpShell(
      tester,
      width: 800,
      onSelected: (index) => selected = index,
      onTrain: () => trains++,
    );

    expect(find.byType(AppTopBar), findsOneWidget);
    expect(find.byType(AppBottomNav), findsNothing);
    expect(find.byType(AppNavRail), findsNothing);
    expect(find.byKey(const Key('app_top_tab_home')), findsOneWidget);
    expect(find.byKey(const Key('app_top_tab_progress')), findsOneWidget);
    expect(find.byKey(const Key('app_top_tab_routines')), findsOneWidget);
    expect(find.byKey(const Key('app_top_train')), findsOneWidget);
    expect(
      tester.getSize(find.byKey(const Key('app_shell_content'))).width,
      760,
    );

    await tester.tap(find.byKey(const Key('app_top_tab_progress')));
    await tester.tap(find.byKey(const Key('app_top_train')));
    expect(selected, 1);
    expect(trains, 1);
  });

  testWidgets('expandido usa rail y limita el contenido a 1100', (
    tester,
  ) async {
    var selected = 0;
    var trains = 0;

    await _pumpShell(
      tester,
      width: 1200,
      onSelected: (index) => selected = index,
      onTrain: () => trains++,
    );

    expect(find.byType(AppNavRail), findsOneWidget);
    expect(find.byType(AppBottomNav), findsNothing);
    expect(find.byType(AppTopBar), findsNothing);
    expect(find.byKey(const Key('app_rail_home')), findsOneWidget);
    expect(find.byKey(const Key('app_rail_progress')), findsOneWidget);
    expect(find.byKey(const Key('app_rail_train')), findsOneWidget);
    expect(find.byKey(const Key('app_rail_routines')), findsOneWidget);
    expect(find.byKey(const Key('app_rail_profile')), findsOneWidget);
    expect(
      tester.getSize(find.byKey(const Key('app_shell_content'))).width,
      1100,
    );

    await tester.tap(find.byKey(const Key('app_rail_progress')));
    await tester.tap(find.byKey(const Key('app_rail_train')));
    expect(selected, 1);
    expect(trains, 1);
  });

  testWidgets('la sesión activa se refleja en el chrome compacto', (
    tester,
  ) async {
    await _pumpShell(
      tester,
      width: 440,
      hasActiveSession: true,
      onSelected: (_) {},
      onTrain: () {},
    );

    expect(find.byKey(const Key('app_nav_train_active')), findsOneWidget);
  });

  testWidgets('el shell expandido expone la sesión activa en el rail', (
    tester,
  ) async {
    await _pumpShell(
      tester,
      width: 1200,
      hasActiveSession: true,
      onSelected: (_) {},
      onTrain: () {},
    );

    expect(find.byKey(const Key('app_rail_train_active')), findsOneWidget);
  });
}

Future<void> _pumpShell(
  WidgetTester tester, {
  required double width,
  required ValueChanged<int> onSelected,
  required VoidCallback onTrain,
  bool hasActiveSession = false,
}) async {
  _configureView(tester, width: width);
  final auth = FakeAuthRepository(
    profile: _profile,
    initialUserId: _profile.id,
  );
  addTearDown(auth.dispose);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [authRepositoryProvider.overrideWithValue(auth)],
      child: MaterialApp(
        theme: AppTheme.dark,
        home: AppShell(
          selectedIndex: 0,
          hasActiveSession: hasActiveSession,
          onDestinationSelected: onSelected,
          onTrain: onTrain,
          child: const SizedBox(
            width: 2000,
            height: 200,
            child: Center(child: Text('contenido')),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void _configureView(WidgetTester tester, {required double width}) {
  tester.view.physicalSize = Size(width * 3, 1200 * 3);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

Future<void> _loadAppFonts() async {
  final archivo = FontLoader('Archivo')
    ..addFont(rootBundle.load('assets/fonts/archivo/Archivo-Variable.ttf'));
  final inter = FontLoader('Inter')
    ..addFont(rootBundle.load('assets/fonts/inter/Inter-Variable.ttf'));
  await Future.wait([archivo.load(), inter.load()]);
}
