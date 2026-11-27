import 'dart:io';

import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform;
import 'package:flutter/services.dart';

/// Stages and receives a portable payload for Android–iPhone system migration.
class AppDataMigration {
  const AppDataMigration();

  static const _channel = MethodChannel('app_data_migration');
  static const _payloadName = 'payload.zip';

  /// Atomically replaces the local export with a non-empty ZIP payload.
  ///
  /// Stage a new snapshot when the app's exportable data changes. System setup
  /// can read the last committed snapshot without launching the Flutter UI.
  Future<void> stageExport(Uint8List payload) async {
    if (payload.isEmpty) {
      throw ArgumentError('The migration payload must not be empty.');
    }
    final export = await _exportFile();
    final exportDirectory = export.parent;
    await exportDirectory.create(recursive: true);
    final staging = await exportDirectory.createTemp('.staging-');
    try {
      final snapshot = File('${staging.path}/$_payloadName');
      await snapshot.writeAsBytes(payload, flush: true);
      await snapshot.rename(export.path);
    } finally {
      await staging.delete(recursive: true);
    }
  }

  /// Returns the current local export, or null if none has been staged.
  Future<File?> preparedExport() async => _existing(await _exportFile());

  /// Returns the payload restored from the other platform, if present.
  ///
  /// Reads leave the payload available for retry. An app that writes imported
  /// records into its own database should apply the payload idempotently.
  Future<File?> receivedImport() async {
    final root = await _directory(switch (defaultTargetPlatform) {
      TargetPlatform.android => 'getAndroidNoBackupDirectory',
      TargetPlatform.iOS => 'getIosApplicationSupportDirectory',
      _ => throw UnsupportedError('App migration requires Android or iOS.'),
    });
    return _existing(File('${root.path}/app_data_migration/$_payloadName'));
  }

  Future<File> _exportFile() async {
    final (method, path) = switch (defaultTargetPlatform) {
      TargetPlatform.android => ('getAndroidFilesDirectory', 'migration'),
      TargetPlatform.iOS => (
        'getIosApplicationSupportDirectory',
        'app_data_migration/outgoing',
      ),
      _ => throw UnsupportedError('App migration requires Android or iOS.'),
    };
    final root = await _directory(method);
    return File('${root.path}/$path/$_payloadName');
  }

  Future<File?> _existing(File file) async => await file.exists() ? file : null;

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
