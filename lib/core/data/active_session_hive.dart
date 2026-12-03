import 'package:hive_ce/hive.dart';
import 'package:path_provider/path_provider.dart';

import 'flutter_isolate_name_server.dart';

/// Shared storage for the workout that is currently in progress.
///
/// The box is opened with [IsolatedHive] so the app and the notification action
/// isolate can read and write it without Hive's file lock.
abstract final class ActiveSessionHive {
  static const String boxName = 'active_session_v1';

  static String? directory;

  static Future<void> init() async {
    final dir = await getApplicationDocumentsDirectory();
    await initAt(dir.path);
  }

  static Future<void> initAt(String path) async {
    directory = path;
    await IsolatedHive.init(
      path,
      isolateNameServer: const FlutterIsolateNameServer(),
    );
    await IsolatedHive.openBox<dynamic>(boxName);
  }

  static IsolatedBox<dynamic>? get box {
    if (!IsolatedHive.isBoxOpen(boxName)) {
      return null;
    }
    return IsolatedHive.box<dynamic>(boxName);
  }
}
