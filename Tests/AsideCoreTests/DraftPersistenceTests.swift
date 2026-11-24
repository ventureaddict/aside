import XCTest
import AsideCore
@testable import Aside

final class DraftPersistenceTests: XCTestCase {
    func testFinishingDraftPreservesRawNoteAndClearsEditor() async throws {
        try await MainActor.run {
            let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
            defer { try? FileManager.default.removeItem(at: root) }
            let store = LibraryStore(root: root)
            let item = Capture(source: "Obvious", imageName: "example.png", note: "A raw thought.\nKeep my exact words. 📷")
            store.draft = item
            XCTAssertTrue(store.finishDraft())
            XCTAssertNil(store.draft)
            XCTAssertEqual(try store.disk.load(), [item])
        }
    }
    func testSaveFailureKeepsDraftAvailable() async throws {
        try await MainActor.run {
            let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
            defer { try? FileManager.default.removeItem(at: root) }
            let store = LibraryStore(root: root)
            let item = Capture(source: "Obvious", imageName: "example.png", note: "Do not lose this thought.")
            store.draft = item
            // An index path occupied by a directory cannot be atomically replaced by a file.
            try FileManager.default.createDirectory(at: root.appendingPathComponent("library.json"), withIntermediateDirectories: false)
            XCTAssertFalse(store.finishDraft())
            XCTAssertEqual(store.draft, item)
            XCTAssertNotNil(store.error)
            XCTAssertTrue(store.captures.isEmpty)
        }
    }
}
