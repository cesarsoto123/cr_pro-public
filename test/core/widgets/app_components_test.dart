import 'package:cr_pro/app/design/app_colors.dart';
import 'package:cr_pro/app/theme.dart';
import 'package:cr_pro/core/widgets/app_button.dart';
import 'package:cr_pro/core/widgets/app_card.dart';
import 'package:cr_pro/core/widgets/app_chip.dart';
import 'package:cr_pro/core/widgets/app_delta_chip.dart';
import 'package:cr_pro/core/widgets/app_empty_state.dart';
import 'package:cr_pro/core/widgets/app_section_header.dart';
import 'package:cr_pro/core/widgets/app_sheet.dart';
import 'package:cr_pro/core/widgets/app_skeleton.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _host(Widget child) {
  return MaterialApp(
    theme: AppTheme.dark,
    home: Scaffold(body: Center(child: child)),
  );
}

Future<void> _loadAppFonts() async {
  final archivo = FontLoader('Archivo')
    ..addFont(rootBundle.load('assets/fonts/archivo/Archivo-Variable.ttf'));
  final inter = FontLoader('Inter')
    ..addFont(rootBundle.load('assets/fonts/inter/Inter-Variable.ttf'));
  await Future.wait([archivo.load(), inter.load()]);
}

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await _loadAppFonts();
  });

  group('AppPrimaryButton', () {
    testWidgets('ejecuta onPressed cuando está habilitado', (tester) async {
      var pressed = 0;
      await tester.pumpWidget(
        _host(AppPrimaryButton(label: 'Empezar', onPressed: () => pressed++)),
      );

      await tester.tap(find.text('Empezar'));
      await tester.pump();

      expect(pressed, 1);
    });

    testWidgets('loading muestra spinner, conserva el label y bloquea el tap', (
      tester,
    ) async {
      var pressed = 0;
      await tester.pumpWidget(
        _host(
          AppPrimaryButton(
            label: 'Guardando',
            loading: true,
            onPressed: () => pressed++,
          ),
        ),
      );

      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.text('Guardando'), findsOneWidget);

      await tester.tap(find.text('Guardando'));
      await tester.pump();

      expect(pressed, 0);
    });

    testWidgets('deshabilitado no ofrece acción y usa texto atenuado', (
      tester,
    ) async {
      await tester.pumpWidget(_host(const AppPrimaryButton(label: 'Empezar')));

      final inkWell = tester.widget<InkWell>(
        find.descendant(
          of: find.byType(AppPrimaryButton),
          matching: find.byType(InkWell),
        ),
      );

      expect(inkWell.onTap, isNull);
      expect(
        tester.widget<Text>(find.text('Empezar')).style?.color,
        AppColors.textSecondary,
      );
    });
  });

  group('AppSecondaryButton y AppGhostButton', () {
    testWidgets('ejecutan su callback', (tester) async {
      var secondary = 0;
      var ghost = 0;
      await tester.pumpWidget(
        _host(
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AppSecondaryButton(
                label: 'Ver detalle',
                onPressed: () => secondary++,
              ),
              AppGhostButton(label: 'Saltar', onPressed: () => ghost++),
            ],
          ),
        ),
      );

      await tester.tap(find.text('Ver detalle'));
      await tester.pump();
      await tester.tap(find.text('Saltar'));
      await tester.pump();

      expect(secondary, 1);
      expect(ghost, 1);
    });
  });

  group('AppChip', () {
    testWidgets('distingue seleccionado de no seleccionado y notifica el tap', (
      tester,
    ) async {
      var taps = 0;
      await tester.pumpWidget(
        _host(
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              AppChip(label: 'Todos', selected: true, onTap: () => taps++),
              const SizedBox(width: 8),
              const AppChip(label: 'Pecho'),
            ],
          ),
        ),
      );

      final selected = tester.widget<AppChip>(
        find.widgetWithText(AppChip, 'Todos'),
      );
      final unselected = tester.widget<AppChip>(
        find.widgetWithText(AppChip, 'Pecho'),
      );
      expect(selected.selected, isTrue);
      expect(unselected.selected, isFalse);

      await tester.tap(find.text('Todos'));
      await tester.pump();

      expect(taps, 1);
    });

    testWidgets('acota el área táctil a 44–48 px en un padre alto', (
      tester,
    ) async {
      await tester.pumpWidget(
        _host(
          SizedBox(
            height: 500,
            width: 400,
            child: Center(
              child: AppChip(label: 'Pecho', onTap: () {}),
            ),
          ),
        ),
      );

      final target = find.descendant(
        of: find.byType(AppChip),
        matching: find.byType(InkWell),
      );
      final pill = find.descendant(
        of: find.byType(AppChip),
        matching: find.byType(Container),
      );
      final targetSize = tester.getSize(target);

      expect(targetSize.height, inInclusiveRange(44, 48));
      expect(targetSize.width, greaterThanOrEqualTo(44));
      expect(tester.getSize(pill).height, inInclusiveRange(36, 40));
    });
  });

  group('DeltaChip', () {
    testWidgets(
      'usa ámbar para peso, menta para reps y secundario para muted',
      (tester) async {
        await tester.pumpWidget(
          _host(
            const Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DeltaChip(label: '+5 lb', kind: DeltaKind.weight),
                DeltaChip(label: '+2 reps', kind: DeltaKind.reps),
                DeltaChip(label: '−1 lb', kind: DeltaKind.muted),
              ],
            ),
          ),
        );

        expect(
          tester.widget<Text>(find.text('+5 lb')).style?.color,
          AppColors.record,
        );
        expect(
          tester.widget<Text>(find.text('+2 reps')).style?.color,
          AppColors.reps,
        );
        expect(
          tester.widget<Text>(find.text('−1 lb')).style?.color,
          AppColors.textSecondary,
        );
      },
    );
  });

  group('AppSectionHeader', () {
    testWidgets('muestra la acción y la invoca', (tester) async {
      var taps = 0;
      await tester.pumpWidget(
        _host(
          AppSectionHeader(
            title: 'Últimos 3 entrenos',
            action: 'Ver todos',
            onAction: () => taps++,
          ),
        ),
      );

      expect(find.text('Últimos 3 entrenos'), findsOneWidget);

      await tester.tap(find.text('Ver todos'));
      await tester.pump();

      expect(taps, 1);
    });

    testWidgets('a 320 px y 1.3x envuelve el título sin recortarlo', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(320, 800);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 1.3;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

      await tester.pumpWidget(
        _host(
          AppSectionHeader(
            title: 'Últimos 3 entrenos',
            action: 'Ver todos',
            onAction: () {},
          ),
        ),
      );

      expect(tester.takeException(), isNull);
      final title = tester.renderObject<RenderParagraph>(
        find.text('Últimos 3 entrenos'),
      );
      expect(title.didExceedMaxLines, isFalse);
      expect(find.text('Ver todos'), findsOneWidget);
    });
  });

  group('AppSheet', () {
    testWidgets('muestra título, hijo y acciones', (tester) async {
      var saved = 0;
      await tester.pumpWidget(
        _host(
          AppSheet(
            title: 'Tu sesión',
            actions: [
              const AppGhostButton(label: 'Descartar'),
              AppPrimaryButton(label: 'Guardar', onPressed: () => saved++),
            ],
            child: const Text('Contenido del resumen'),
          ),
        ),
      );

      expect(find.text('Tu sesión'), findsOneWidget);
      expect(find.text('Contenido del resumen'), findsOneWidget);

      await tester.tap(find.text('Guardar'));
      await tester.pump();

      expect(saved, 1);
    });

    testWidgets('soporta 360 px a 1.3x con etiquetas largas', (tester) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      var saved = 0;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.dark,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: const TextScaler.linear(1.3)),
            child: child!,
          ),
          home: Scaffold(
            body: Builder(
              builder: (context) => Center(
                child: TextButton(
                  onPressed: () {
                    showModalBottomSheet<void>(
                      context: context,
                      isScrollControlled: true,
                      builder: (context) => FractionallySizedBox(
                        heightFactor: 0.95,
                        child: AppSheet(
                          title: 'Tu sesión',
                          actions: [
                            AppSecondaryButton(
                              label: 'Descartar el entrenamiento',
                              onPressed: () {},
                            ),
                            AppPrimaryButton(
                              label: 'Guardar entrenamiento',
                              onPressed: () => saved++,
                            ),
                          ],
                          child: const SizedBox(
                            height: 1200,
                            width: double.infinity,
                            child: Text('Contenido largo'),
                          ),
                        ),
                      ),
                    );
                  },
                  child: const Text('Abrir resumen'),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Abrir resumen'));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(
        tester.getSize(find.byType(SingleChildScrollView)).height,
        lessThan(1200),
      );

      final saveLabel = find.text('Guardar entrenamiento');
      final discardLabel = find.text('Descartar el entrenamiento');
      expect(saveLabel, findsOneWidget);
      expect(discardLabel, findsOneWidget);
      expect(
        tester.renderObject<RenderParagraph>(saveLabel).didExceedMaxLines,
        isFalse,
      );
      expect(
        tester.renderObject<RenderParagraph>(discardLabel).didExceedMaxLines,
        isFalse,
      );
      expect(saveLabel.hitTestable(), findsOneWidget);

      await tester.tap(saveLabel);
      await tester.pump();

      expect(saved, 1);
    });
  });

  group('AppEmptyState', () {
    testWidgets('centra título, cuerpo y CTA', (tester) async {
      var taps = 0;
      await tester.pumpWidget(
        _host(
          AppEmptyState(
            title: 'Tu primer entrenamiento',
            body: 'Empieza hoy y verás tu progreso aquí.',
            action: AppPrimaryButton(label: 'Empezar', onPressed: () => taps++),
          ),
        ),
      );

      expect(find.text('Tu primer entrenamiento'), findsOneWidget);
      expect(
        find.text('Empieza hoy y verás tu progreso aquí.'),
        findsOneWidget,
      );

      await tester.tap(find.text('Empezar'));
      await tester.pump();

      expect(taps, 1);
    });
  });

  group('AppCard y AppSkeleton', () {
    testWidgets('la tarjeta responde al tap', (tester) async {
      var taps = 0;
      await tester.pumpWidget(
        _host(AppCard(onTap: () => taps++, child: const Text('Semana'))),
      );

      await tester.tap(find.text('Semana'));
      await tester.pump();

      expect(taps, 1);
    });

    testWidgets('el skeleton respeta alto y ancho', (tester) async {
      await tester.pumpWidget(_host(const AppSkeleton(height: 24, width: 120)));
      await tester.pump(const Duration(milliseconds: 120));

      expect(tester.getSize(find.byType(AppSkeleton)), const Size(120, 24));
    });
  });
}
