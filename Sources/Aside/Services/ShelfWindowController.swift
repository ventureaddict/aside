import AppKit
import SwiftUI

/// A retained window can be reopened after either close or orderOut during capture.
@MainActor final class ShelfWindowController {
    let window: NSWindow
    init(store: LibraryStore) {
        window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 1040, height: 860), styleMask: [.titled, .closable, .miniaturizable, .resizable, .fullSizeContentView], backing: .buffered, defer: false)
        window.title = "Aside"
        window.identifier = NSUserInterfaceItemIdentifier("AsideShelf")
        window.isReleasedWhenClosed = false
        window.minSize = NSSize(width: 680, height: 540)
        window.isOpaque = false; window.backgroundColor = .clear
        window.titlebarAppearsTransparent = true; window.titleVisibility = .hidden
        window.isMovableByWindowBackground = true
        window.contentView = NSHostingView(rootView: LibraryView(store: store))
        window.center()
        window.setFrameAutosaveName("AsideShelf")
    }
    func show(activate: Bool = true) {
        if window.isMiniaturized { window.deminiaturize(nil) }
        window.makeKeyAndOrderFront(nil)
        if activate { NSApp.activate(ignoringOtherApps: true) }
    }
}
