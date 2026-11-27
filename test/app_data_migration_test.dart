import 'dart:io';

import 'package:app_data_migration/app_data_migration.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const migration = AppDataMigration();
  const channel = MethodChannel('app_data_migration');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  late Directory root;

  setUp(() async {
    root = await Directory.systemTemp.createTemp('migration-test-');
    messenger.setMockMethodCallHandler(channel, (call) async {
      return switch (call.method) {
        'getAndroidFilesDirectory' ||
        'getIosApplicationSupportDirectory' => root.path,
        _ => throw MissingPluginException(),
      };
    });
  });

  tearDown(() async {
    messenger.setMockMethodCallHandler(channel, null);
    await root.delete(recursive: true);
  });

  test(
    'publishes one snapshot and preserves it after rejected writes',
    () async {
      expect(await migration.preparedExport(), isNull);
      await migration.stageExport(Uint8List.fromList([1, 2]));
      await migration.stageExport(Uint8List.fromList([3, 4]));
      await expectLater(
        migration.stageExport(Uint8List(0)),
        throwsArgumentError,
      );

      final export = (await migration.preparedExport())!;
      expect(export.path, '${root.path}/migration/payload.zip');
      expect(await export.readAsBytes(), [3, 4]);
      expect(await export.parent.list().length, 1);
    },
  );

  test('returns the iOS inbox snapshot without consuming it', () async {
    expect(await migration.receivedImport(), isNull);
    final payload = File('${root.path}/app_data_migration/payload.zip');
    await payload.create(recursive: true);
    await payload.writeAsBytes([5, 6]);

    for (var read = 0; read < 2; read++) {
      expect(await (await migration.receivedImport())!.readAsBytes(), [5, 6]);
    }
  });
}
