import Foundation

struct AndroidMigrationExport {
    static let archivePath = "app/files/migration/payload.zip"

    let applicationSupportDirectory: URL

    private var source: URL {
        applicationSupportDirectory.appendingPathComponent("app_data_migration/outgoing/payload.zip")
    }

    var sizeEstimate: Int {
        guard let values = try? source.resourceValues(forKeys: [.isRegularFileKey, .fileSizeKey]),
              values.isRegularFile == true else {
            return 0
        }
        return values.fileSize ?? 0
    }

    func appendPayload(using append: (URL, String) async throws -> Void) async throws {
        guard sizeEstimate > 0 else { return }
        try await append(source, Self.archivePath)
    }
}
