import 'dart:io';

import 'package:flutter/services.dart';

/// Stages a portable payload for Android-to-iPhone system migration.
class AppDataMigration {
  const AppDataMigration();

  static const _channel = MethodChannel('app_data_migration');
  static const _payloadName = 'payload.zip';

  /// Atomically replaces the Android export with a non-empty ZIP payload.
  ///
  /// Stage a new snapshot when the app's exportable data changes. System setup
  /// can read the last committed snapshot without launching the Flutter UI.
  Future<void> stageExport(Uint8List payload) async {
    if (payload.isEmpty) {
      throw ArgumentError('The migration payload must not be empty.');
    }
    final root = await _directory('getAndroidFilesDirectory');
    final exportDirectory = Directory('${root.path}/migration');
    await exportDirectory.create(recursive: true);
    final staging = await exportDirectory.createTemp('.staging-');
    try {
      final snapshot = File('${staging.path}/$_payloadName');
      await snapshot.writeAsBytes(payload, flush: true);
      await snapshot.rename('${exportDirectory.path}/$_payloadName');
    } finally {
      await staging.delete(recursive: true);
    }
  }

  /// Returns the current Android export, or null if none has been staged.
  Future<File?> preparedExport() async {
    final root = await _directory('getAndroidFilesDirectory');
    final file = File('${root.path}/migration/$_payloadName');
    return await file.exists() ? file : null;
  }

  /// Returns the payload delivered by the iOS migration extension, if present.
  ///
  /// Reads leave the payload available for retry. An app that writes imported
  /// records into its own database should apply the payload idempotently.
  Future<File?> receivedImport() async {
    final root = await _directory('getIosApplicationSupportDirectory');
    final file = File('${root.path}/app_data_migration/$_payloadName');
    return await file.exists() ? file : null;
  }

  Future<Directory> _directory(String method) async {
    final path = await _channel.invokeMethod<String>(method);
    if (path == null || path.isEmpty) {
      throw PlatformException(
        code: 'directory_unavailable',
        message: 'The migration storage directory is unavailable.',
      );
    }
    return Directory(path);
  }
}
