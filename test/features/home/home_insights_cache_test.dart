import 'dart:io';

import 'package:cr_pro/features/home/data/home_insights_cache.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';

import 'home_insights_test_helpers.dart';

void main() {
  late Directory tempDir;
  late Box<dynamic> box;
  late HiveHomeInsightsCache cache;

  setUpAll(() async {
    tempDir = await Directory.systemTemp.createTemp('crpro_home_insights_');
    Hive.init(tempDir.path);
  });

  setUp(() async {
    box = await Hive.openBox<dynamic>('home_insights_cache_test');
    cache = HiveHomeInsightsCache(box);
  });

  tearDown(() async {
    if (box.isOpen) {
      await box.close();
    }
  });

  tearDownAll(() async {
    await Hive.close();
    await tempDir.delete(recursive: true);
  });

  test('guarda una entrada por usuario', () async {
    await cache.write(
      'user-1',
      buildHomeInsights(title: 'Uno', loadedAt: DateTime(2026, 11, 28, 10)),
    );
    await cache.write(
      'user-2',
      buildHomeInsights(title: 'Dos', loadedAt: DateTime(2026, 11, 28, 11)),
    );

    final first = await cache.read('user-1');
    final second = await cache.read('user-2');

    expect(first?.recentSessions.single.title, 'Uno');
    expect(second?.recentSessions.single.title, 'Dos');
    expect(await cache.read('user-3'), isNull);
  });

  test('devuelve null con la caja cerrada y no rompe al escribir', () async {
    await cache.write(
      'user-1',
      buildHomeInsights(title: 'Uno', loadedAt: DateTime(2026, 11, 28, 10)),
    );

    await box.close();

    expect(await cache.read('user-1'), isNull);
    await cache.write(
      'user-1',
      buildHomeInsights(title: 'Dos', loadedAt: DateTime(2026, 11, 28, 11)),
    );
    await cache.clear('user-1');
  });

  test('devuelve null si los datos guardados están corruptos', () async {
    await box.put('user-1', 'no-es-un-mapa');
    expect(await cache.read('user-1'), isNull);

    await box.put('user-1', {'weekStart': 'fecha-mala'});
    expect(await cache.read('user-1'), isNull);
  });
}
