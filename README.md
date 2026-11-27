# App Data Migration

A Flutter plugin for bringing app-owned local data from Android to iPhone during
system device transfer. Your app defines the data format and which records and
files to export. Android Auto Backup delivers the export to an iOS App Migration
Extension.

[Package on pub.dev](https://pub.dev/packages/app_data_migration)

## Installation

```sh
flutter pub add app_data_migration:^0.0.1-dev.2
```

This development release supports **Android → iPhone**. System transfer requires
iOS 26.3 or later, a compatible Android device, and an app pair configured for OS
data transfer. Android exposes the cross-platform backup rules from Android 16
QPR2 (API 36.1). Use an Xcode SDK that includes AppMigrationKit to build the
extension. [Android requirements][android] · [Apple requirements][apple-setup]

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

## iOS setup

1. Add an **App Migration Extension** target in Xcode and embed it in the host
   app. Use `ios/extension/AppMigrationHandler.swift` from the package in the
   extension's Sources. The included example shows the target configuration.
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

**Android.** Call `await migration.stageExport(zipBytes)` whenever the data
you want to transfer changes. This atomically replaces the previous snapshot.
The system can read it during device setup without opening the Flutter app.

**iOS.** Call `await migration.receivedImport()` during app startup. It returns
a `File?` for the delivered ZIP. Validate the schema and contents before
writing to app storage. The ZIP stays available across launches. Apply its
contents idempotently, for example by importing with stable record IDs.

The runnable example stores a text note and JPEG attachment in one ZIP. The
package example includes a complete Android backup resource and iOS extension
target.

[android]: https://developer.android.com/identity/data/autobackup#configure-cross-platform-transfers
[apple-setup]: https://developer.apple.com/help/app-store-connect/manage-your-team/set-up-os-data-transfer/
