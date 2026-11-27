# App Data Migration

A Flutter plugin for transferring app-owned local data between Android and iPhone
during system device transfer. Your app defines what to export and how to apply
the restored data.

[Package on pub.dev](https://pub.dev/packages/app_data_migration)

## Installation

```sh
flutter pub add app_data_migration:^0.0.1-dev.4
```

This development release implements **Android ↔ iPhone**. System transfer requires
iOS 26.3 or later, a compatible Android device, and an app pair configured for OS
data transfer. Android exposes the cross-platform backup API from Android 16
QPR2 (API 36.1). Use an Xcode SDK that includes AppMigrationKit to build the
extension. [Android requirements][android] · [Apple requirements][apple-setup]

## Agent setup skill

Run this command in the Flutter project that depends on the package.

```sh
dart run skills@ get app_data_migration
```

Ask your agent to use `app-data-migration-setup` to integrate system transfer
in both directions. The skill covers native setup and the app's export and
startup import. [Flutter package skills][package-skills]

## Android setup

Set `android:dataExtractionRules="@xml/backup_rules"` on the host app's
`<application>` element in `AndroidManifest.xml`. Add the following to
`android/app/src/main/res/xml/backup_rules.xml`. If the app already has backup
rules, merge these entries into the existing sections.

```xml
<data-extraction-rules>
    <cloud-backup>
        <exclude domain="file" path="migration/" />
    </cloud-backup>
    <device-transfer>
        <exclude domain="file" path="migration/" />
    </device-transfer>
    <cross-platform-transfer platform="ios">
        <platform-specific-params
            bundleId="com.example.notes"
            teamId="ABCDE12345"
            contentVersion="1" />
        <include domain="file" path="migration/payload.zip" />
    </cross-platform-transfer>
</data-extraction-rules>
```

Use your iOS app's Bundle ID and Apple Team ID. Set `contentVersion` to the
version of your payload format. The exclusion rules keep the staged snapshot
out of ordinary Android cloud backups and Android-to-Android transfers.
[Android backup rules][android]

To **receive data from iPhone**, compile the Android app against API 36.1 or
newer and register the `MigrationBackupAgent.kt` from the
example's Android app. Update its package declaration to match your app and
add these attributes to the host manifest's `<application>` element:

```xml
android:backupAgent=".MigrationBackupAgent"
android:fullBackupOnly="true"
```

If the app already has a backup agent, incorporate the migration branch from
the example into its `onRestoreFile(FullRestoreDataInput)` and preserve its
existing backup behavior. The agent routes the incoming iPhone snapshot to
`noBackupFilesDir/app_data_migration/payload.zip`, separate from the Android
export under `filesDir/migration/`. [Android BackupAgent][android-agent]

## iOS setup

1. Add an **App Migration Extension** target in Xcode and embed it in the host
   app. Add `AppMigrationHandler.swift` and `AndroidMigrationExport.swift` from
   `ios/extension/` to the extension's Sources. The included example shows the
   target configuration for importing from Android and exporting to Android.
2. Use the `com.apple.app-migration` extension point and set
   `com.apple.developer.app-migration.data-container-access` on the extension to
   an array containing the host app's Bundle ID. If you use the included
   entitlements file, set `MIGRATION_HOST_BUNDLE_ID` on the target to that ID.
3. Configure signing for the app and extension. Match the extension's version
   and build number to the host app's.
4. Set up the app pair for OS data transfer. In App Store Connect use the Android
   application ID and the SHA-256 fingerprint of the Play app signing
   certificate. [Apple setup][apple-setup]

## Usage

```dart
import 'package:app_data_migration/app_data_migration.dart';

const migration = AppDataMigration();
```

**Source device.** Call `await migration.stageExport(zipBytes)` whenever the
selected data changes. This atomically replaces the previous snapshot. The
system can read it during device setup without opening the Flutter app.

**Destination device.** Call `await migration.receivedImport()` during app startup. It returns
a `File?` for the delivered ZIP. Validate the schema and contents before
writing to app storage. The ZIP stays available across launches. Apply its
contents idempotently, for example by importing with stable record IDs.

`preparedExport()` reads the snapshot staged by this installation. The
example stores a text note and JPEG attachment in one ZIP and includes the
Android backup resource, backup agent, and iOS extension target.

If your format changes, update `contentVersion` in the Android backup rules
and `resourcesVersion` in the iOS extension.

[android]: https://developer.android.com/identity/data/autobackup#configure-cross-platform-transfers
[android-agent]: https://developer.android.com/identity/data/autobackup#handle-cross-platform-transfers-in-backupagent
[apple-setup]: https://developer.apple.com/help/app-store-connect/manage-your-team/set-up-os-data-transfer/
[package-skills]: https://dart.dev/tools/pub/package-skills
