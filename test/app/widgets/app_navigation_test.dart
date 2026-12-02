import 'package:cr_pro/app/design/app_colors.dart';
import 'package:cr_pro/app/theme.dart';
import 'package:cr_pro/app/widgets/app_avatar_menu.dart';
import 'package:cr_pro/app/widgets/app_bottom_nav.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _navHost(Widget nav) {
  return MaterialApp(
    theme: AppTheme.dark,
    home: Scaffold(body: const SizedBox.expand(), bottomNavigationBar: nav),
  );
}

Widget _avatarHost(Widget avatar) {
  return MaterialApp(
    theme: AppTheme.dark,
    home: Scaffold(body: Center(child: avatar)),
  );
}

AppAvatarMenu _avatar({
  required String displayName,
  bool isAdmin = false,
  VoidCallback? onSignOut,
}) {
  return AppAvatarMenu(
    displayName: displayName,
    isAdmin: isAdmin,
    onProfile: () {},
    onWorkshop: () {},
    onUsers: () {},
    onSignOut: onSignOut ?? () {},
  );
}

void main() {
  group('AppBottomNav', () {
    testWidgets('muestra los cinco destinos y notifica la selección', (
      tester,
    ) async {
      final selections = <int>[];
      var trainTaps = 0;

      await tester.pumpWidget(
        _navHost(
          AppBottomNav(
            selectedIndex: 0,
            onDestinationSelected: selections.add,
            onTrain: () => trainTaps++,
          ),
        ),
      );

      expect(find.text('Hoy'), findsOneWidget);
      expect(find.text('Progreso'), findsOneWidget);
      expect(find.text('Entrenar'), findsOneWidget);
      expect(find.text('Rutinas'), findsOneWidget);
      expect(find.text('Perfil'), findsOneWidget);

      await tester.tap(find.byKey(const Key('app_nav_progress')));
      await tester.pump();
      await tester.tap(find.byKey(const Key('app_nav_routines')));
      await tester.pump();
      await tester.tap(find.byKey(const Key('app_nav_profile')));
      await tester.pump();
      await tester.tap(find.byKey(const Key('app_nav_home')));
      await tester.pump();

      expect(selections, [1, 3, 4, 0]);
      expect(trainTaps, 0);
    });

    testWidgets('el centro llama onTrain y no cambia la selección', (
      tester,
    ) async {
      final selections = <int>[];
      var trainTaps = 0;

      await tester.pumpWidget(
        _navHost(
          AppBottomNav(
            selectedIndex: 3,
            onDestinationSelected: selections.add,
            onTrain: () => trainTaps++,
          ),
        ),
      );

      await tester.tap(find.byKey(const Key('app_nav_train')));
      await tester.pump();

      expect(trainTaps, 1);
      expect(selections, isEmpty);
      expect(find.byKey(const Key('app_nav_routines_active')), findsOneWidget);
    });

    testWidgets('el label del centro forma parte de la acción', (tester) async {
      final selections = <int>[];
      var trainTaps = 0;

      await tester.pumpWidget(
        _navHost(
          AppBottomNav(
            selectedIndex: 0,
            onDestinationSelected: selections.add,
            onTrain: () => trainTaps++,
          ),
        ),
      );

      await tester.tap(find.text('Entrenar'));
      await tester.pump();

      expect(trainTaps, 1);
      expect(selections, isEmpty);
    });

    testWidgets('solo el destino activo muestra el indicador sky', (
      tester,
    ) async {
      final selections = <int>[];

      await tester.pumpWidget(
        _navHost(
          AppBottomNav(
            selectedIndex: 1,
            onDestinationSelected: selections.add,
            onTrain: () {},
          ),
        ),
      );

      expect(find.byKey(const Key('app_nav_progress_active')), findsOneWidget);
      expect(find.byKey(const Key('app_nav_home_active')), findsNothing);
      expect(find.byKey(const Key('app_nav_routines_active')), findsNothing);
      expect(find.byKey(const Key('app_nav_profile_active')), findsNothing);

      expect(
        tester.widget<Text>(find.text('Progreso')).style?.color,
        AppColors.sky,
      );
      expect(
        tester.widget<Text>(find.text('Hoy')).style?.color,
        AppColors.textSecondary,
      );
    });

    testWidgets('hasActiveSession muestra el badge y anuncia reanudar', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();

      Widget build(bool hasActiveSession) {
        return _navHost(
          AppBottomNav(
            selectedIndex: 0,
            onDestinationSelected: (_) {},
            onTrain: () {},
            hasActiveSession: hasActiveSession,
          ),
        );
      }

      await tester.pumpWidget(build(false));

      var node = tester.semantics.find(find.byKey(const Key('app_nav_train')));
      expect(node.getSemanticsData().label, 'Entrenar');
      expect(find.byKey(const Key('app_nav_train_active')), findsNothing);

      await tester.pumpWidget(build(true));
      await tester.pump();

      node = tester.semantics.find(find.byKey(const Key('app_nav_train')));
      expect(node.getSemanticsData().label, 'Reanudar entrenamiento');
      expect(find.byKey(const Key('app_nav_train_active')), findsOneWidget);
      expect(find.text('Entrenar'), findsOneWidget);

      handle.dispose();
    });
  });

  group('AppBottomNav semantics', () {
    testWidgets('los destinos, el centro y el avatar exponen tap semántico', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();

      final selections = <int>[];
      var trainTaps = 0;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.dark,
          home: Scaffold(
            body: Center(child: _avatar(displayName: 'César')),
            bottomNavigationBar: AppBottomNav(
              selectedIndex: 0,
              onDestinationSelected: selections.add,
              onTrain: () => trainTaps++,
            ),
          ),
        ),
      );

      const keys = <Key>[
        Key('app_nav_home'),
        Key('app_nav_progress'),
        Key('app_nav_train'),
        Key('app_nav_routines'),
        Key('app_nav_profile'),
        Key('app_avatar'),
      ];

      final nodes = <Key, SemanticsNode>{
        for (final key in keys) key: tester.semantics.find(find.byKey(key)),
      };

      for (final entry in nodes.entries) {
        expect(
          entry.value.getSemanticsData().hasAction(SemanticsAction.tap),
          isTrue,
          reason: '${entry.key} debe exponer SemanticsAction.tap',
        );
      }

      for (final key in keys.take(5)) {
        final node = nodes[key]!;
        node.owner!.performAction(node.id, SemanticsAction.tap);
      }
      await tester.pump();

      expect(selections, [0, 1, 3, 4]);
      expect(trainTaps, 1);

      final avatarNode = nodes[const Key('app_avatar')]!;
      avatarNode.owner!.performAction(avatarNode.id, SemanticsAction.tap);
      await tester.pumpAndSettle();

      expect(find.text('Mi perfil'), findsOneWidget);

      handle.dispose();
    });
  });

  group('AppAvatarMenu', () {
    testWidgets('muestra la inicial y abre el menú de administrador', (
      tester,
    ) async {
      var profile = 0;
      var workshop = 0;
      var users = 0;
      var signOut = 0;

      await tester.pumpWidget(
        _avatarHost(
          AppAvatarMenu(
            displayName: 'César',
            isAdmin: true,
            onProfile: () => profile++,
            onWorkshop: () => workshop++,
            onUsers: () => users++,
            onSignOut: () => signOut++,
          ),
        ),
      );

      expect(find.text('C'), findsOneWidget);

      await tester.tap(find.byKey(const Key('app_avatar')));
      await tester.pumpAndSettle();

      expect(find.text('Mi perfil'), findsOneWidget);
      expect(find.text('Taller de ejercicios'), findsOneWidget);
      expect(find.text('Usuarios y roles'), findsOneWidget);
      expect(find.text('Cerrar sesión'), findsOneWidget);
    });

    testWidgets('cada elemento del menú admin invoca su callback', (
      tester,
    ) async {
      var profile = 0;
      var workshop = 0;
      var users = 0;
      var signOut = 0;

      await tester.pumpWidget(
        _avatarHost(
          AppAvatarMenu(
            displayName: 'César',
            isAdmin: true,
            onProfile: () => profile++,
            onWorkshop: () => workshop++,
            onUsers: () => users++,
            onSignOut: () => signOut++,
          ),
        ),
      );

      await tester.tap(find.byKey(const Key('app_avatar')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('app_avatar_profile')));
      await tester.pumpAndSettle();
      expect(profile, 1);
      expect(find.text('Mi perfil'), findsNothing);

      await tester.tap(find.byKey(const Key('app_avatar')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('app_avatar_workshop')));
      await tester.pumpAndSettle();
      expect(workshop, 1);

      await tester.tap(find.byKey(const Key('app_avatar')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('app_avatar_users')));
      await tester.pumpAndSettle();
      expect(users, 1);

      await tester.tap(find.byKey(const Key('app_avatar')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('app_avatar_signout')));
      await tester.pumpAndSettle();
      expect(signOut, 1);
    });

    testWidgets('el menú de un usuario normal oculta taller y usuarios', (
      tester,
    ) async {
      var signOut = 0;

      await tester.pumpWidget(
        _avatarHost(
          AppAvatarMenu(
            displayName: 'ana',
            isAdmin: false,
            onProfile: () {},
            onWorkshop: () {},
            onUsers: () {},
            onSignOut: () => signOut++,
          ),
        ),
      );

      expect(find.text('A'), findsOneWidget);

      await tester.tap(find.byKey(const Key('app_avatar')));
      await tester.pumpAndSettle();

      expect(find.text('Mi perfil'), findsOneWidget);
      expect(find.text('Taller de ejercicios'), findsNothing);
      expect(find.text('Usuarios y roles'), findsNothing);
      expect(find.text('Cerrar sesión'), findsOneWidget);

      await tester.tap(find.byKey(const Key('app_avatar_signout')));
      await tester.pumpAndSettle();

      expect(signOut, 1);
    });

    testWidgets('mantiene un objetivo táctil de al menos 44 px', (
      tester,
    ) async {
      await tester.pumpWidget(_avatarHost(_avatar(displayName: 'César')));

      final target = tester.getSize(find.byKey(const Key('app_avatar')));

      expect(target.width, greaterThanOrEqualTo(44));
      expect(target.height, greaterThanOrEqualTo(44));
    });

    testWidgets('un nombre vacío o en blanco muestra ?', (tester) async {
      await tester.pumpWidget(_avatarHost(_avatar(displayName: '   ')));
      expect(find.text('?'), findsOneWidget);

      await tester.pumpWidget(_avatarHost(_avatar(displayName: '')));
      expect(find.text('?'), findsOneWidget);
    });
  });
}
