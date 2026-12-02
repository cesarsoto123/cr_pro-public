import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_ce_flutter/hive_flutter.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app/app.dart';
import 'app/config_error_app.dart';
import 'core/config/app_config.dart';
import 'core/services/notification_providers.dart';

Future<void> bootstrap() async {
  WidgetsFlutterBinding.ensureInitialized();

  if (!AppConfig.isConfigured) {
    runApp(const ConfigErrorApp());
    return;
  }

  try {
    await Hive.initFlutter();
    await Hive.openBox<dynamic>('catalog_cache');
    await Hive.openBox<dynamic>('active_session_v1');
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

  final container = ProviderContainer();
  try {
    await container.read(notificationSchedulerProvider).initialize();
  } catch (_) {
    // Las notificaciones son opcionales; no bloquean el arranque.
  }

  runApp(
    UncontrolledProviderScope(container: container, child: const CrProApp()),
  );
}
