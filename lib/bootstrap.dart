import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_ce_flutter/hive_flutter.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app/app.dart';
import 'app/config_error_app.dart';
import 'core/config/app_config.dart';
import 'core/data/active_session_hive.dart';
import 'core/services/notification_providers.dart';
import 'features/workout/data/workout_notification_background.dart';

Future<void> bootstrap() async {
  WidgetsFlutterBinding.ensureInitialized();

  if (!AppConfig.isConfigured) {
    runApp(const ConfigErrorApp());
    return;
  }

  try {
    await Hive.initFlutter();
    await ActiveSessionHive.init();
    await Hive.openBox<dynamic>('catalog_cache');
    await Hive.openBox<dynamic>('ghost_cache');
    await Hive.openBox<dynamic>('home_insights_cache');
  } catch (_) {
    // La caché local es opcional; la app sigue funcionando con red.
  }

  try {
    await Supabase.initialize(
      url: AppConfig.supabaseUrl,
      publishableKey: AppConfig.supabaseAnonKey,
    );
  } catch (error) {
    runApp(ConfigErrorApp(message: error.toString()));
    return;
  }

  final container = ProviderContainer(
    overrides: [
      notificationBackgroundHandlerProvider.overrideWithValue(
        workoutNotificationBackgroundHandler,
      ),
    ],
  );
  try {
    await container.read(notificationSchedulerProvider).initialize();
  } catch (_) {
    // Las notificaciones son opcionales; no bloquean el arranque.
  }

  runApp(
    UncontrolledProviderScope(container: container, child: const CrProApp()),
  );
}
