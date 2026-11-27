# Native configuration

## Android

Read the package's `README.md` together with the Android example files listed
below. Resolve their paths from the installed package root.

- `example/android/app/src/main/AndroidManifest.xml`
- `example/android/app/src/main/res/xml/backup_rules.xml`
- `example/android/app/src/main/kotlin/dev/fluttermigration/app_data_migration_example/MigrationBackupAgent.kt`

**Android → iPhone.** Merge the `cross-platform-transfer` section for
`platform="ios"` into the host app's active `data-extraction-rules` resource.
Reference that resource with `android:dataExtractionRules` on the application.
Use the matching iOS Bundle ID, Apple Team ID and payload format version. The
included file is `migration/payload.zip` in the Android `file` domain. Merge
the example's exclusion for the staged snapshot into the ordinary cloud and
Android device transfer sections while retaining their other rules. If a custom
agent overrides full backup, preserve the standard full-backup behavior or
include the staged file during an iOS-bound full backup.

**iPhone → Android.** Keep the same cross-platform rules and compile the host
app against Android API 36.1 or newer. For a new backup agent, copy the example
Kotlin file into the application's sources, update its package declaration
and register the class with `android:backupAgent`. Use `android:fullBackupOnly`
as shown in the example for this new file-based agent. If the app already
has an agent, merge the iOS-specific `onRestoreFile(FullRestoreDataInput)`
branch into it and preserve its existing callbacks and backup mode. The
framework's iOS transport flag and expected destination path select the
migration ZIP. The branch saves the file to
`noBackupFilesDir/app_data_migration/payload.zip` using the example's bounded
copy and atomic replacement. Ordinary restores keep their existing handling.

Inspect the effective manifest and backup resource for each affected build
variant. Configure flavor-specific resources when Bundle IDs differ.

## iOS

Read `ios/extension/AppMigrationHandler.swift`,
`ios/extension/AndroidMigrationExport.swift`, `ios/extension/Info.plist`,
`ios/extension/AppMigration.entitlements` and
`example/ios/Runner.xcodeproj/project.pbxproj` from the installed package.

1. Add or update an **App Migration Extension** target using Xcode's template
   or the same ExtensionKit target structure. Add both Swift files to its
   Sources. For an existing migration extension, integrate with the existing
   handler so the target keeps one entry point. The handler's
   `ResourcesImporting` conformance handles Android → iPhone and
   `ResourcesExporting` handles iPhone → Android.
2. Set the extension point to `com.apple.app-migration` and give the extension
   the `com.apple.developer.app-migration.data-container-access` entitlement
   with an array containing the host Bundle ID. When using the packaged
   entitlements template, set `MIGRATION_HOST_BUNDLE_ID` for each build
   configuration.
3. Embed the extension in the host app's `Extensions` directory and set a
   target dependency, following the example's build phases. Place the
   extension embedding phase before Flutter's Thin Binary phase. Apply the
   host's signing team and matching version and build number to the extension.
   Use an Xcode SDK with AppMigrationKit and set the extension's deployment
   target to iOS 26.3 or later. Keep the host app's deployment target as set
   by its existing project and dependencies.
4. Match the archive version in the Swift handler to the application's payload
   format. Preserve the shared archive path `app/files/migration/payload.zip`
   used by the Android rules and agent.

## Pair app versions for system transfer

Use the Android application ID and SHA-256 **Play app signing certificate**
fingerprint to associate the apps in App Store Connect. Complete Google's
setup for the Android app. Check the effective signing identifiers for the
chosen build variant and the OS transfer support of the devices. Test the
system flow with the configured app pair when those prerequisites are
available.

[Android cross-platform rules](https://developer.android.com/identity/data/autobackup#configure-cross-platform-transfers) ·
[Apple OS data transfer setup](https://developer.apple.com/help/app-store-connect/manage-your-team/set-up-os-data-transfer/)
