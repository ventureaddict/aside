import AppKit
import XCTest
@testable import Aside

final class ScreenAccessTests: XCTestCase {
    @MainActor func testDeniedAccessDoesNotHideShelfOrStartCapture() async throws {
        _ = NSApplication.shared
        let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: root) }
        let permission = MutableScreenAccess(granted: false)
        let store = LibraryStore(root: root, screenshotCapture: NeverCapture(), screenAccess: permission)
        let shelf = ShelfWindowController(store: store)
        defer { shelf.window.close() }
        shelf.show(activate: false)
        var reopened = false
        store.presentLibrary = { reopened = true }
        store.captureRegion()
        XCTAssertTrue(store.screenAccessRequired)
        XCTAssertEqual(permission.requests, 1)
        XCTAssertFalse(store.capturing)
        XCTAssertNil(store.captureTask)
        XCTAssertNil(store.error)
        XCTAssertTrue(shelf.window.isVisible)
        XCTAssertTrue(reopened)
    }
    @MainActor func testRecoveryClearsAfterGrant() async throws {
        _ = NSApplication.shared
        let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: root) }
        let permission = MutableScreenAccess(granted: false)
        let store = LibraryStore(root: root, screenshotCapture: NeverCapture(), screenAccess: permission)
        store.captureRegion()
        XCTAssertTrue(store.screenAccessRequired)
        permission.granted = true
        store.refreshScreenAccess()
        XCTAssertFalse(store.screenAccessRequired)
        XCTAssertNil(store.error)
    }
    @MainActor func testCancelWithAccessDoesNotReportPermissionFailure() async throws {
        _ = NSApplication.shared
        let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: root) }
        let permission = MutableScreenAccess(granted: true)
        let store = LibraryStore(root: root, screenshotCapture: CancelSelection(), screenAccess: permission)
        store.captureRegion()
        await store.captureTask?.value
        XCTAssertEqual(permission.requests, 0)
        XCTAssertFalse(store.screenAccessRequired)
        XCTAssertFalse(store.capturing)
        XCTAssertNil(store.error)
    }
}
@MainActor private final class MutableScreenAccess: ScreenCaptureAuthorizing {
    var granted: Bool
    var requests = 0
    init(granted: Bool) { self.granted = granted }
    func hasAccess() -> Bool { granted }
    func requestAccess() -> Bool { requests += 1; return granted }
}
private struct NeverCapture: ScreenshotCapturing {
    func capture(to url: URL) async -> ScreenshotCaptureResult {
        XCTFail("Denied permission must not launch capture.")
        return .cancelled
    }
}
private struct CancelSelection: ScreenshotCapturing {
    func capture(to url: URL) async -> ScreenshotCaptureResult { .cancelled }
}
