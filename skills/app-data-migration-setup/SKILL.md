---
name: app-data-migration-setup
description: >-
  Integrate app_data_migration into a Flutter app for Android to iPhone,
  iPhone to Android, or both system setup transfer directions. Use when
  wiring Android Auto Backup and AppMigrationKit, adding a local export
  and startup import, or upgrading an existing one-way integration.
---

# Set up app data migration

Integrate the host project's native transfer configuration and its existing
data layer. Default to both directions when the developer asks for
bidirectional transfer. Preserve an existing one-way setup when the developer
asks for a targeted change.

1. Inspect the host's Android application IDs, manifests, backup rules and
   backup agent. Inspect its iOS bundle IDs, extension targets and signing
   configuration. Identify the existing storage, save paths and startup
   initialization.
2. Resolve the installed package from `.dart_tool/package_config.json`. In a
   Dart workspace use the workspace's package configuration. Find the
   `app_data_migration` entry and resolve `rootUri` relative to that JSON
   file. Read the README and native templates from that package root. Use
   the resolved version's files even when the skill is installed elsewhere.
3. Follow [native setup](references/native-setup.md) for the requested
   directions. Use the actual app identifiers for the matching variant.
4. Stage selected local data using the package's Flutter API after successful
   writes. Apply incoming data with the application's existing import or
   persistence layer during startup. Follow the [data workflow](references/data-workflow.md).
5. Analyze the Flutter changes and build the affected Android and iOS
   targets. Verify that the source ZIP contains the expected data and that the
   destination can validate and apply it without duplicating records. Report
   store configuration and system transfer verification as separate steps.

Use the host project's own account, application and signing identifiers.
Keep existing backup behavior and extension targets intact. Record any
missing Apple or Google setup using the project's actual identifiers when
available. Store configuration uses the project owner's accounts.
