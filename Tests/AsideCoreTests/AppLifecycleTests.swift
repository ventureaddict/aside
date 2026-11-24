import AppKit
import XCTest
import AsideCore
@testable import Aside

final class AppLifecycleTests: XCTestCase {
    func testMenuReopensSameShelfAfterHideAndClose() async {
        await MainActor.run {
            _ = NSApplication.shared
            let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
            defer { try? FileManager.default.removeItem(at: root) }
            let store = LibraryStore(root: root)
            let shelf = ShelfWindowController(store: store)
            defer { shelf.window.close() }
            let original = shelf.window
            let status = StatusBarController(actions: .init(openShelf: { shelf.show(activate: false) }, capture: {}, annotateLatest: {}, importImage: {}, settings: {}, quit: {}))
            defer { status.remove() }
            XCTAssertTrue(status.item.isVisible)
            XCTAssertNotNil(status.item.button?.image)
            XCTAssertTrue(status.item.button?.image?.isTemplate == true)
            XCTAssertTrue(status.item.menu === status.menu)
            status.menu.performActionForItem(at: 0)
            XCTAssertTrue(shelf.window.isVisible)
            shelf.window.orderOut(nil)
            XCTAssertFalse(shelf.window.isVisible)
            status.menu.performActionForItem(at: 0)
            XCTAssertTrue(shelf.window.isVisible)
            shelf.window.close()
            XCTAssertFalse(shelf.window.isVisible)
            status.menu.performActionForItem(at: 0)
            XCTAssertTrue(shelf.window.isVisible)
            XCTAssertTrue(shelf.window === original)
            XCTAssertTrue(status.item.isVisible)
        }
    }

    func testCommandReturnAndCloseSaveDraftAndAllowSecondCapture() async throws {
        try await MainActor.run {
            _ = NSApplication.shared
            let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
            defer { try? FileManager.default.removeItem(at: root) }
            let store = LibraryStore(root: root)
            let controller = CapturePanelController(store: store)
            defer { controller.shutdown() }
            let first = Capture(source: "QA", imageName: "test.png", note: "Keep this dictated thought.")
            controller.show(first)
            let panel = try XCTUnwrap(NSApp.windows.first { $0.title == "Aside Capture" && $0.isVisible })
            XCTAssertTrue(panel.canBecomeKey)
            let event = try XCTUnwrap(NSEvent.keyEvent(with: .keyDown, location: .zero, modifierFlags: .command, timestamp: 0, windowNumber: panel.windowNumber, context: nil, characters: "\r", charactersIgnoringModifiers: "\r", isARepeat: false, keyCode: 36))
            XCTAssertTrue(panel.performKeyEquivalent(with: event))
            XCTAssertNil(store.draft)
            XCTAssertFalse(panel.isVisible)
            XCTAssertEqual(try store.disk.load().first?.note, first.note)
            let second = Capture(source: "QA", imageName: "second.png", note: "An unfinished second thought.")
            controller.show(second)
            let next = try XCTUnwrap(NSApp.windows.first { $0.title == "Aside Capture" && $0.isVisible })
            next.performClose(nil)
            XCTAssertNil(store.draft)
            XCTAssertFalse(next.isVisible)
            XCTAssertEqual(try store.disk.load().count, 2)
            XCTAssertTrue(try store.disk.load().contains(second))
        }
    }

    func testStatusIconContainsVisiblePixels() async throws {
        try await MainActor.run {
            _ = NSApplication.shared
            let icon = StatusBarController.makeIcon()
            let data = try XCTUnwrap(icon.tiffRepresentation)
            let bitmap = try XCTUnwrap(NSBitmapImageRep(data: data))
            let visible = (0..<bitmap.pixelsWide).contains { x in
                (0..<bitmap.pixelsHigh).contains { y in (bitmap.colorAt(x: x, y: y)?.alphaComponent ?? 0) > 0.1 }
            }
            XCTAssertTrue(visible, "A menu bar item must not render as an empty shape.")
        }
    }

    @MainActor func testCancelledCaptureRestoresShelfAndAllowsRetry() async throws {
        _ = NSApplication.shared
        let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: root) }
        let store = LibraryStore(root: root, screenshotCapture: CancelledCapture(), screenAccess: AllowedScreenAccess())
        let shelf = ShelfWindowController(store: store)
        defer { shelf.window.close() }
        shelf.show(activate: false)
        store.captureRegion()
        await store.captureTask?.value
        XCTAssertFalse(store.capturing)
        XCTAssertTrue(shelf.window.isVisible)
        XCTAssertNil(store.draft)
        XCTAssertNil(store.error)
        store.captureRegion()
        await store.captureTask?.value
        XCTAssertFalse(store.capturing)
        XCTAssertTrue(shelf.window.isVisible)
    }

    @MainActor func testFailedCaptureRestoresShelfAndReportsError() async throws {
        _ = NSApplication.shared
        let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: root) }
        let store = LibraryStore(root: root, screenshotCapture: FailedCapture(), screenAccess: AllowedScreenAccess())
        let shelf = ShelfWindowController(store: store)
        defer { shelf.window.close() }
        var reported = false
        store.presentLibrary = { reported = true; shelf.show(activate: false) }
        shelf.show(activate: false)
        store.captureRegion()
        await store.captureTask?.value
        XCTAssertFalse(store.capturing)
        XCTAssertTrue(shelf.window.isVisible)
        XCTAssertNotNil(store.error)
        XCTAssertTrue(reported)
        XCTAssertNil(store.draft)
    }

    @MainActor func testCapturedImageSaveAndMenuReopenCycle() async throws {
        _ = NSApplication.shared
        let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: root) }
        let bitmap = try XCTUnwrap(NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: 2, pixelsHigh: 2, bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0))
        let png = try XCTUnwrap(bitmap.representation(using: .png, properties: [:]))
        let store = LibraryStore(root: root, screenshotCapture: CompletedCapture(png: png), screenAccess: AllowedScreenAccess())
        let controller = CapturePanelController(store: store)
        defer { controller.shutdown() }
        store.showComposer = { controller.show($0) }
        let shelf = ShelfWindowController(store: store)
        defer { shelf.window.close() }
        let status = StatusBarController(actions: .init(openShelf: { shelf.show(activate: false) }, capture: {}, annotateLatest: {}, importImage: {}, settings: {}, quit: {}))
        defer { status.remove() }
        shelf.show(activate: false)
        for index in 1...2 {
            store.captureRegion()
            await store.captureTask?.value
            XCTAssertFalse(store.capturing)
            XCTAssertNotNil(store.draft)
            XCTAssertTrue(NSApp.windows.contains { $0.title == "Aside Capture" && $0.isVisible })
            store.draft?.note = "Captured thought \(index)"
            controller.finish(later: false)
            XCTAssertNil(store.draft)
            XCTAssertEqual(try store.disk.load().count, index)
            status.menu.performActionForItem(at: 0)
            XCTAssertTrue(shelf.window.isVisible)
            XCTAssertTrue(status.item.isVisible)
        }
    }

}

private struct CancelledCapture: ScreenshotCapturing {
    func capture(to url: URL) async -> ScreenshotCaptureResult { .cancelled }
}

private struct CompletedCapture: ScreenshotCapturing {
    let png: Data
    func capture(to url: URL) async -> ScreenshotCaptureResult {
        do { try png.write(to: url); return .captured }
        catch { return .failed(error.localizedDescription) }
    }
}

private struct FailedCapture: ScreenshotCapturing {
    func capture(to url: URL) async -> ScreenshotCaptureResult { .failed("Screen access is unavailable.") }
}

private struct AllowedScreenAccess: ScreenCaptureAuthorizing {
    func hasAccess() -> Bool { true }
    func requestAccess() -> Bool { true }
}
