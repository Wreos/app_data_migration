import Foundation
import XCTest

final class RunnerTests: XCTestCase {
  @available(iOS 26.3, *)
  func testAndroidExportStagesOnlyTheOutgoingPayloadAtTheAndroidPath() async throws {
    let files = FileManager.default
    let root = files.temporaryDirectory.appending(path: UUID().uuidString)
    let migrationFolder = root.appending(path: "app_data_migration")
    let outgoing = migrationFolder.appending(path: "outgoing")
    try files.createDirectory(at: outgoing, withIntermediateDirectories: true)
    defer { try? files.removeItem(at: root) }

    let export = AndroidMigrationExport(applicationSupportDirectory: root)
    try Data([0x44]).write(to: migrationFolder.appending(path: "payload.zip"))
    XCTAssertEqual(export.sizeEstimate, 0)
    try await export.appendPayload { _, _ in
      XCTFail("The import must stay out of the export.")
    }

    let payload = Data([0x50, 0x4b, 0x03, 0x04, 0x65])
    try payload.write(to: outgoing.appending(path: "payload.zip"), options: .atomic)
    XCTAssertEqual(export.sizeEstimate, payload.count)

    var entryCount = 0
    try await export.appendPayload { source, path in
      entryCount += 1
      XCTAssertEqual(path, "app/files/migration/payload.zip")
      XCTAssertEqual(try Data(contentsOf: source), payload)
    }
    XCTAssertEqual(entryCount, 1)
  }
}
