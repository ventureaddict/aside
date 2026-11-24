import AppKit
import SwiftUI
import AsideCore

@MainActor final class CapturePanelController {
    private let store: LibraryStore
    private var panel: CapturePanel?
    private var toast: NSPanel?
    private var preview: NSPanel?
    private var toastTask: Task<Void, Never>?

    init(store: LibraryStore) { self.store = store }

    func show(_ item: Capture) {
        toastTask?.cancel(); toast?.orderOut(nil)
        if panel?.isVisible == true { focus(); return }
        store.draft = item
        let panel = CapturePanel(contentRect: NSRect(x: 0, y: 0, width: 460, height: 410), styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        panel.onFinish = { [weak self] later in self?.finish(later: later) }
        panel.title = "Aside Capture"
        panel.isOpaque = false; panel.backgroundColor = .clear; panel.hasShadow = true
        panel.isFloatingPanel = true; panel.hidesOnDeactivate = false
        panel.level = .floating
        panel.collectionBehavior = [.moveToActiveSpace, .fullScreenAuxiliary]
        panel.isMovableByWindowBackground = true
        panel.contentView = NSHostingView(rootView: ComposerView(store: store) { [weak self] later in self?.finish(later: later) })
        self.panel = panel
        position(panel, margin: 30)
        focus()
    }

    func shutdown() {
        toastTask?.cancel()
        panel?.orderOut(nil)
        toast?.orderOut(nil)
        preview?.close()
    }

    func focus() {
        // A nonactivating key panel accepts text without bringing the Shelf forward.
        panel?.makeKeyAndOrderFront(nil)
    }

    @discardableResult func keepBeforeQuit() -> Bool {
        guard store.draft != nil else { return true }
        return store.finishDraft()
    }

    func finish(later: Bool) {
        guard let item = store.draft else { return }
        guard store.finishDraft() else {
            if let panel { panel.contentView?.layoutSubtreeIfNeeded(); position(panel, margin: 30) }
            return
        }
        panel?.orderOut(nil)
        preview?.orderOut(nil)
        let target = store.returnToApplication
        if let target, !target.isTerminated {
            target.activate(options: [])
        }
        showToast(item: item, message: later ? "Kept for later" : "Saved to Aside")
    }

    private func showToast(item: Capture, message: String) {
        toastTask?.cancel(); toast?.orderOut(nil)
        let toast = PassivePanel(contentRect: NSRect(x: 0, y: 0, width: 270, height: 58), styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        toast.title = "Aside saved"
        toast.isOpaque = false; toast.backgroundColor = .clear; toast.hasShadow = true
        toast.hidesOnDeactivate = false; toast.level = .floating
        toast.collectionBehavior = [.moveToActiveSpace, .fullScreenAuxiliary]
        toast.contentView = NSHostingView(rootView: CaptureToast(message: message) { [weak self] in
            guard let self else { return }
            self.toastTask?.cancel(); self.toast?.orderOut(nil)
            self.store.rememberReturnTarget()
            self.show(item)
        })
        self.toast = toast
        let screen = screenAtPointer().visibleFrame
        toast.setFrameOrigin(NSPoint(x: screen.maxX - toast.frame.width - 30, y: screen.minY + 30))
        toast.orderFrontRegardless()
        toastTask = Task { [weak self] in
            do { try await Task.sleep(for: .seconds(3)) } catch { return }
            self?.toast?.orderOut(nil)
        }
    }

    func showImage(_ url: URL) {
        if preview == nil {
            let window = NSPanel(contentRect: NSRect(x: 0, y: 0, width: 880, height: 680), styleMask: [.titled, .closable, .resizable], backing: .buffered, defer: false)
            window.title = "Screenshot"
            window.isReleasedWhenClosed = false
            window.level = .floating
            preview = window
        }
        preview?.contentView = NSHostingView(rootView: ScreenshotView(url: url).padding(20).frame(maxWidth: .infinity, maxHeight: .infinity))
        preview?.center(); preview?.makeKeyAndOrderFront(nil)
    }

    private func position(_ window: NSWindow, margin: CGFloat) {
        let screen = screenAtPointer().visibleFrame
        let fitting = window.contentView?.fittingSize ?? NSSize(width: 460, height: 410)
        let height = max(400, fitting.height)
        window.setFrame(NSRect(x: screen.maxX - 460 - margin, y: screen.maxY - height - margin, width: 460, height: height), display: false)
    }
    private func screenAtPointer() -> NSScreen {
        NSScreen.screens.first(where: { NSMouseInRect(NSEvent.mouseLocation, $0.frame, false) }) ?? NSScreen.main ?? NSScreen.screens[0]
    }
}

private final class CapturePanel: NSPanel {
    var onFinish: ((Bool) -> Void)?
    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { false }
    override func performClose(_ sender: Any?) { onFinish?(true) }
    override func performKeyEquivalent(with event: NSEvent) -> Bool {
        let modifiers = event.modifierFlags.intersection([.command, .control, .option, .shift])
        if modifiers == .command && [UInt16(36), UInt16(76)].contains(event.keyCode) {
            onFinish?(false); return true
        }
        if modifiers == .command && event.charactersIgnoringModifiers?.lowercased() == "w" {
            onFinish?(true); return true
        }
        if modifiers.isEmpty && event.keyCode == 53 && !((firstResponder as? NSTextView)?.hasMarkedText() ?? false) {
            onFinish?(true); return true
        }
        return super.performKeyEquivalent(with: event)
    }
}
private final class PassivePanel: NSPanel {
    override var canBecomeKey: Bool { false }
    override var canBecomeMain: Bool { false }
}

private struct CaptureToast: View {
    let message: String
    let edit: () -> Void
    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: "checkmark").font(.system(size: 12))
            Text(message).font(.system(size: 12, weight: .medium))
            Spacer()
            Button("Edit", action: edit).buttonStyle(PillButtonStyle())
        }.padding(.horizontal, 17).padding(.vertical, 8)
            .background { FrostedSurface() }.clipShape(Capsule())
    }
}
