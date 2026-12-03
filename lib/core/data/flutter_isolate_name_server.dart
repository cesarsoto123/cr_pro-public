import 'dart:isolate';
import 'dart:ui' as ui;

import 'package:hive_ce/hive.dart';

/// [IsolateNameServer] backed by Flutter's engine implementation.
///
/// `IsolatedHive` uses this to share one worker isolate between the app and the
/// notification action isolate.
class FlutterIsolateNameServer extends IsolateNameServer {
  const FlutterIsolateNameServer();

  @override
  dynamic lookupPortByName(String name) =>
      ui.IsolateNameServer.lookupPortByName(name);

  @override
  bool registerPortWithName(dynamic port, String name) =>
      ui.IsolateNameServer.registerPortWithName(port as SendPort, name);

  @override
  bool removePortNameMapping(String name) =>
      ui.IsolateNameServer.removePortNameMapping(name);
}
