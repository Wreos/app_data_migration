# Integrate the app's data layer

The same Flutter API handles both directions. The package stores a ZIP as an
opaque snapshot. Read the host app's data model and reuse its serializers and
persistence. The package example provides a text note plus JPEG; use the host's
real records and attachments.

## Stage local data

Build the first snapshot from existing records once storage initialization and
any startup import are finished. Refresh it after successful edits and deletions.
Version the ZIP contents and stage the snapshot while the app is running so
the OS can export it later. Keep credentials, session tokens, device-bound
keys and unrelated cache files out of the snapshot. Coordinate writes with the
app's save mechanism so an older snapshot cannot supersede a newer one.

```dart
import 'dart:typed_data';

import 'package:app_data_migration/app_data_migration.dart';

Future<void> stageMigrationSnapshot(Uint8List zipBytes) async {
  await const AppDataMigration().stageExport(zipBytes);
}
```

## Apply restored data on startup

Open the app's storage before reading the incoming snapshot. Have the app
validate the version, entries and required attachments before writing any
records. When extracting files, constrain entry names and destinations to
the expected payload format and the app's storage directory.

```dart
import 'dart:typed_data';

import 'package:app_data_migration/app_data_migration.dart';

Future<void> applyRestoredSnapshot(
  Future<void> Function(Uint8List bytes) validateAndApply,
) async {
  final restored = await const AppDataMigration().receivedImport();
  if (restored == null) return;

  await validateAndApply(await restored.readAsBytes());
}
```

Implement `validateAndApply` in the host data layer. Apply changes with the
existing transaction or equivalent recovery mechanism. Use stable record IDs
or persist an import receipt in the same transaction. The package retains
the incoming ZIP across starts, so repeat calls must be safe. Preserve
existing user data when validation fails or the import is interrupted.

`preparedExport()` is the locally staged snapshot. Read `receivedImport()`
for a payload from the other platform. Update both Android `contentVersion`
and Swift `resourcesVersion` when changing the transport data format.
