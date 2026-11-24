import AppKit
import Observation
import AsideCore

@MainActor @Observable final class LibraryStore {
    var captures: [Capture] = []
    var error: String?
    var notice: String?
    var draft: Capture?
    var screenAccessRequired = false
    var relaunch: (() -> Void)?
    @ObservationIgnored private let screenAccess: any ScreenCaptureAuthorizing
    var capturing = false
    var ready = false
    var presentLibrary: (() -> Void)?
    var presentSettings: (() -> Void)?
    @ObservationIgnored private(set) var captureTask: Task<Void, Never>?
    @ObservationIgnored private let screenshotCapture: any ScreenshotCapturing
    var showComposer: ((Capture) -> Void)?
    var focusComposer: (() -> Void)?
    var previewImage: ((URL) -> Void)?
    @ObservationIgnored var returnToApplication: NSRunningApplication?
    @ObservationIgnored var lastExternalApplication: NSRunningApplication?
    let disk: LibraryDisk
    init(root suppliedRoot: URL? = nil, screenshotCapture: any ScreenshotCapturing = SystemScreenshotCapture(), screenAccess: any ScreenCaptureAuthorizing = SystemScreenCaptureAccess()) {
        self.screenAccess = screenAccess
        self.screenshotCapture = screenshotCapture
        let root = suppliedRoot ?? FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0].appendingPathComponent("Aside")
        disk = LibraryDisk(root: root)
        do {
            let legacyRoot = root.deletingLastPathComponent().appendingPathComponent("Unfiltered")
            if suppliedRoot == nil, !FileManager.default.fileExists(atPath: root.path), FileManager.default.fileExists(atPath: legacyRoot.path) {
                try FileManager.default.copyItem(at: legacyRoot, to: root)
            }
            try disk.prepare(); captures = try disk.load(); ready = true
        }
        catch { self.error = "Your library could not be opened. Existing files have been preserved. \(error.localizedDescription)" }
    }
    func rememberReturnTarget() {
        let front = NSWorkspace.shared.frontmostApplication
        returnToApplication = front?.bundleIdentifier == Bundle.main.bundleIdentifier ? nil : front
    }
    func edit(_ item: Capture) {
        guard !capturing else { notice = "Finish or cancel the current screenshot first."; return }
        guard draft == nil else { focusComposer?(); return }
        rememberReturnTarget()
        presentDraft(item)
    }
    private func presentDraft(_ item: Capture) {
        draft = item
        showComposer?(item)
    }
    @discardableResult func finishDraft() -> Bool {
        guard let draft else { return true }
        guard save(draft) else { return false }
        self.draft = nil
        return true
    }
    func imageURL(_ capture: Capture) -> URL { disk.images.appendingPathComponent(capture.imageName) }
    func save(_ capture: Capture) -> Bool {
        guard ready else { error = "Reopen Aside after resolving the library error."; return false }
        var updated = captures
        if let index = updated.firstIndex(where: { $0.id == capture.id }) { updated[index] = capture }
        else { updated.insert(capture, at: 0) }
        do { try disk.save(updated); captures = updated; error = nil; return true }
        catch { self.error = "Could not save your thought. \(error.localizedDescription)"; return false }
    }
    func archive(_ capture: Capture) {
        var changed = capture; changed.archived.toggle(); _ = save(changed)
    }
    func ingest(_ url: URL, source: String, reuseExisting: Bool = false) {
        guard !capturing else { return }
        guard draft == nil else { focusComposer?(); return }
        guard ready else { error = "Your library is unavailable."; return }
        guard let image = NSImage(contentsOf: url), let tiff = image.tiffRepresentation,
              let bitmap = NSBitmapImageRep(data: tiff), let png = bitmap.representation(using: .png, properties: [:]) else {
            error = "This file could not be read as an image."; return
        }
        if reuseExisting, let existing = captures.first(where: { (try? Data(contentsOf: imageURL($0))) == png }) {
            presentDraft(existing); return
        }
        let item = Capture(source: source, imageName: "\(UUID().uuidString).png")
        do { try png.write(to: imageURL(item), options: .atomic)
            if save(item) { presentDraft(item) }
            else { try? FileManager.default.removeItem(at: imageURL(item)) }
        } catch { self.error = "Could not import the screenshot. \(error.localizedDescription)" }
    }
    func importImage() {
        guard !capturing else { notice = "Finish or cancel the current screenshot first."; return }
        guard draft == nil else { focusComposer?(); return }
        rememberReturnTarget()
        let panel = NSOpenPanel(); panel.allowedContentTypes = [.image]; panel.allowsMultipleSelection = false
        panel.prompt = "Add screenshot"
        if panel.runModal() == .OK, let url = panel.url { ingest(url, source: "Imported screenshot") }
    }
    func latestScreenshot() {
        guard !capturing else { notice = "Finish or cancel the current screenshot first."; return }
        guard draft == nil else { focusComposer?(); return }
        rememberReturnTarget()
        let custom = UserDefaults.standard.string(forKey: "screenshotFolder")
        let system = UserDefaults(suiteName: "com.apple.screencapture")?.string(forKey: "location")
        let path = custom ?? system ?? "~/Desktop"
        let folder = URL(fileURLWithPath: (path as NSString).expandingTildeInPath)
        do {
            let urls = try FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: [.contentModificationDateKey], options: .skipsHiddenFiles)
            let images = urls.filter { ["png", "jpg", "jpeg", "heic", "tiff"].contains($0.pathExtension.lowercased()) }
            guard let newest = images.max(by: { (try? $0.resourceValues(forKeys: [.contentModificationDateKey]).contentModificationDate) ?? .distantPast < (try? $1.resourceValues(forKeys: [.contentModificationDateKey]).contentModificationDate) ?? .distantPast }) else {
                error = "No images found in \(folder.path). Choose your screenshots folder in Settings or import an image."; return
            }
            ingest(newest, source: "Screenshot folder", reuseExisting: true)
        } catch { self.error = "Cannot read \(folder.path). Choose your screenshots folder in Settings. \(error.localizedDescription)" }
    }
    func captureRegion() {
        guard draft == nil else { focusComposer?(); return }
        guard !capturing, ready else { return }
        guard screenAccess.hasAccess() || screenAccess.requestAccess() else {
            screenAccessRequired = true
            error = nil
            presentLibrary?()
            return
        }
        screenAccessRequired = false
        capturing = true
        error = nil
        rememberReturnTarget()
        let wasActive = NSApp.isActive
        if returnToApplication == nil { returnToApplication = lastExternalApplication }
        let source = returnToApplication?.localizedName ?? "Screen capture"
        let visibleWindows = NSApp.windows.filter { $0.isVisible && $0.level == .normal }
        for window in visibleWindows { window.orderOut(nil) }
        returnToApplication?.activate(options: [])
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("aside-\(UUID().uuidString).png")
        captureTask = Task {
            defer { capturing = false; try? FileManager.default.removeItem(at: url) }
            let result = await screenshotCapture.capture(to: url)
            capturing = false
            switch result {
            case .captured:
                ingest(url, source: source)
                if draft == nil { restoreAfterCapture(visibleWindows, activate: wasActive); presentLibrary?() }
            case .cancelled:
                restoreAfterCapture(visibleWindows, activate: wasActive)
            case .permissionRequired:
                restoreAfterCapture(visibleWindows, activate: wasActive)
                screenAccessRequired = true
                presentLibrary?()
            case .failed(let message):
                restoreAfterCapture(visibleWindows, activate: wasActive)
                error = message
                presentLibrary?()
            }
        }
    }
    private func restoreAfterCapture(_ windows: [NSWindow], activate: Bool) {
        for window in windows { window.orderBack(nil) }
        if activate, let window = windows.last {
            window.makeKeyAndOrderFront(nil)
            NSApp.activate(ignoringOtherApps: true)
        }
    }
    func openScreenAccessSettings() {
        guard let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_ScreenCapture") else { return }
        if !NSWorkspace.shared.open(url) {
            NSWorkspace.shared.open(URL(fileURLWithPath: "/System/Applications/System Settings.app"))
        }
    }
    func refreshScreenAccess() {
        if screenAccess.hasAccess() { screenAccessRequired = false }
    }
    func copyNote(_ item: Capture) {
        NSPasteboard.general.clearContents(); NSPasteboard.general.setString(item.note, forType: .string); notice = "Annotation copied"
    }
    func copyImage(_ item: Capture) {
        guard let image = NSImage(contentsOf: imageURL(item)) else { error = "Screenshot file is missing."; return }
        NSPasteboard.general.clearContents(); NSPasteboard.general.writeObjects([image]); notice = "Screenshot copied"
    }
    func copyBundle(_ item: Capture) {
        guard let data = try? Data(contentsOf: imageURL(item)) else { error = "Screenshot file is missing."; return }
        let paste = NSPasteboardItem(); paste.setString(item.markdown, forType: .string); paste.setData(data, forType: .png)
        NSPasteboard.general.clearContents(); NSPasteboard.general.writeObjects([paste]); notice = "Image and context copied. Paste support depends on the destination."
    }
    func export(_ item: Capture) {
        let panel = NSOpenPanel(); panel.canChooseDirectories = true; panel.canChooseFiles = false; panel.canCreateDirectories = true; panel.prompt = "Export here"
        guard panel.runModal() == .OK, let parent = panel.url else { return }
        let folder = parent.appendingPathComponent("Aside-\(item.createdAt.formatted(.iso8601).replacingOccurrences(of: ":", with: "-"))-\(item.id.uuidString.prefix(6))")
        do { try disk.export(item, to: folder); NSWorkspace.shared.activateFileViewerSelecting([folder]); notice = "Exported screenshot.png and context.md" }
        catch { self.error = "Export failed. \(error.localizedDescription)" }
    }
}
