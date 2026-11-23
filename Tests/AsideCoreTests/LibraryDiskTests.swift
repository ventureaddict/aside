import XCTest
@testable import AsideCore

final class LibraryDiskTests: XCTestCase {
    func testRoundTripPreservesNotesAndArchive() throws {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: root) }
        let disk = LibraryDisk(root: root)
        var item = Capture(source: "Obvious", imageName: "test.png", title: "Needs context", note: "Waiting on me, but what for?\nSecond thought: café 📷")
        item.archived = true
        try disk.save([item])
        XCTAssertEqual(try disk.load(), [item])
    }
    func testCorruptLibraryIsNotSilentlyReplaced() throws {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: root) }
        let disk = LibraryDisk(root: root); try disk.prepare()
        let file = root.appendingPathComponent("library.json")
        try Data("broken".utf8).write(to: file)
        XCTAssertThrowsError(try disk.load())
        XCTAssertEqual(try String(contentsOf: file, encoding: .utf8), "broken")
    }
    func testPortableExportContainsOriginalImageAndContext() throws {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: root) }
        let disk = LibraryDisk(root: root); try disk.prepare()
        let item = Capture(source: "Obvious", imageName: "image.png", note: "The artifact is wrong.")
        let bytes = Data([1, 2, 3, 4]); try bytes.write(to: disk.images.appendingPathComponent(item.imageName))
        let folder = root.appendingPathComponent("Export")
        try disk.export(item, to: folder)
        XCTAssertEqual(try Data(contentsOf: folder.appendingPathComponent("screenshot.png")), bytes)
        let text = try String(contentsOf: folder.appendingPathComponent("context.md"), encoding: .utf8)
        XCTAssertTrue(text.contains(item.note)); XCTAssertTrue(text.contains("Source: Obvious")); XCTAssertTrue(text.contains("(screenshot.png)"))
        XCTAssertThrowsError(try disk.export(item, to: folder))
        XCTAssertEqual(try Data(contentsOf: folder.appendingPathComponent("screenshot.png")), bytes)
    }
    func testFailedExportRemovesIncompleteFolder() throws {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: root) }
        let disk = LibraryDisk(root: root); try disk.prepare()
        let folder = root.appendingPathComponent("Export")
        XCTAssertThrowsError(try disk.export(Capture(source: "App", imageName: "missing.png"), to: folder))
        XCTAssertFalse(FileManager.default.fileExists(atPath: folder.path))
    }
}
