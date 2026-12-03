import 'dart:io';
import 'dart:isolate';

import 'package:cr_pro/core/data/flutter_isolate_name_server.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('dos isolates comparten la misma caja', () async {
    final dir = await Directory.systemTemp.createTemp('crpro_hive_iso_');
    await IsolatedHive.init(
      dir.path,
      isolateNameServer: const FlutterIsolateNameServer(),
    );
    final box = await IsolatedHive.openBox<dynamic>('shared');
    await box.put('k', 'main');

    final port = ReceivePort();
    final errors = ReceivePort();
    await Isolate.spawn(_worker, <Object>[
      dir.path,
      port.sendPort,
    ], onError: errors.sendPort);

    final result = await Future.any<Object?>([port.first, errors.first])
        .timeout(const Duration(seconds: 15));

    expect(result, 'worker');
    expect(await box.get('k'), 'worker');

    await IsolatedHive.close();
    await dir.delete(recursive: true);
  });
}

Future<void> _worker(List<Object> args) async {
  await IsolatedHive.init(
    args[0] as String,
    isolateNameServer: const FlutterIsolateNameServer(),
  );
  final box = await IsolatedHive.openBox<dynamic>('shared');
  await box.put('k', 'worker');
  (args[1] as SendPort).send('worker');
}
