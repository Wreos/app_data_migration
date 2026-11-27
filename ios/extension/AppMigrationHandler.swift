import AppMigrationKit
import Darwin
import ExtensionFoundation
import Foundation

@main
final class AppMigrationHandler: ResourcesImporting {
    let resourcesImportProgress = Progress(totalUnitCount: 1)

    func importResources(at url: URL, request: ResourcesImportRequest) async throws {
        let manager = FileManager.default
        let source = url.appending(path: "app/files/migration/payload.zip")
        guard manager.fileExists(atPath: source.path) else {
            resourcesImportProgress.completedUnitCount = 1
            return
        }
        let attributes = try source.resourceValues(forKeys: [.isRegularFileKey, .fileSizeKey])
        guard attributes.isRegularFile == true, let size = attributes.fileSize, size > 0 else {
            throw CocoaError(.fileReadCorruptFile)
        }

        let inbox = appContainer.applicationSupportDirectory
            .appending(path: "app_data_migration", directoryHint: .isDirectory)
        try manager.createDirectory(at: inbox, withIntermediateDirectories: true)
        let destination = inbox.appending(path: "payload.zip")
        let temporary = inbox.appending(path: UUID().uuidString)
        defer { try? manager.removeItem(at: temporary) }

        try manager.copyItem(at: source, to: temporary)
        guard rename(temporary.path, destination.path) == 0 else {
            throw POSIXError(POSIXErrorCode(rawValue: errno) ?? .EIO)
        }
        resourcesImportProgress.completedUnitCount = 1
    }
}
