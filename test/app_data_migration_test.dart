import 'dart:io';

import 'package:app_data_migration/app_data_migration.dart';
import 'package:flutter/foundation.dart';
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
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    root = await Directory.systemTemp.createTemp('migration-test-');
    messenger.setMockMethodCallHandler(channel, (call) async {
      return switch (call.method) {
        'getAndroidFilesDirectory' ||
        'getIosApplicationSupportDirectory' => root.path,
        'getAndroidNoBackupDirectory' => '${root.path}/no-backup',
        _ => throw MissingPluginException(),
      };
    });
  });

  tearDown(() async {
    debugDefaultTargetPlatformOverride = null;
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
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    expect(await migration.receivedImport(), isNull);
    final payload = File('${root.path}/app_data_migration/payload.zip');
    await payload.create(recursive: true);
    await payload.writeAsBytes([5, 6]);

    for (var read = 0; read < 2; read++) {
      expect(await (await migration.receivedImport())!.readAsBytes(), [5, 6]);
    }

    await migration.stageExport(Uint8List.fromList([7, 8]));
    final export = (await migration.preparedExport())!;
    expect(export.path, '${root.path}/app_data_migration/outgoing/payload.zip');
    expect(await export.readAsBytes(), [7, 8]);
    expect(await payload.readAsBytes(), [5, 6]);
  });

  test('reads the Android inbox independently of the staged export', () async {
    await migration.stageExport(Uint8List.fromList([1, 2]));
    expect(await migration.receivedImport(), isNull);

    final import = File(
      '${root.path}/no-backup/app_data_migration/payload.zip',
    );
    await import.create(recursive: true);
    await import.writeAsBytes([3, 4]);

    expect(await (await migration.receivedImport())!.readAsBytes(), [3, 4]);
    expect(await (await migration.preparedExport())!.readAsBytes(), [1, 2]);
  });
}
