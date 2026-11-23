import SwiftUI
import AppKit

@main struct AsideApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var delegate
    @State private var store = LibraryStore()
    var body: some Scene {
        WindowGroup("Aside", id: "library") {
            LibraryView(store: store)
                .onAppear { delegate.configure(store: store) }
        }
        .defaultSize(width: 1040, height: 820)
        .commands {
            CommandGroup(after: .newItem) {
                Button("Capture region") { store.captureRegion() }
                Button("Annotate latest screenshot") { store.latestScreenshot() }
                Button("Import screenshot…") { store.importImage() }.keyboardShortcut("i", modifiers: [.command])
            }
        }
        MenuBarExtra {
            MenuContent(store: store)
        } label: {
            AsideMark().frame(width: 18, height: 18).accessibilityLabel("Aside")
        }
        Settings { SettingsView() }
    }
}

@MainActor final class AppDelegate: NSObject, NSApplicationDelegate {
    private let shortcuts = GlobalShortcuts()
    private var configured = false
    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.regular)
        NSApp.activate(ignoringOtherApps: true)
    }
    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { false }
    func configure(store: LibraryStore) {
        guard !configured else { return }; configured = true
        shortcuts.action = { id in
            if id == 1 { store.captureRegion() }
            else { store.presentLibrary?(); NSApp.activate(ignoringOtherApps: true); store.latestScreenshot() }
        }
        if !shortcuts.register() { store.error = "A global shortcut is already in use. You can still capture and annotate from the menu bar." }
    }
}

struct MenuContent: View {
    let store: LibraryStore
    @Environment(\.openWindow) private var openWindow
    var body: some View {
        Button("Capture region     ⇧⌘2") { openWindow(id: "library"); store.captureRegion() }
        Button("Annotate latest    ⇧⌘1") { openWindow(id: "library"); NSApp.activate(ignoringOtherApps: true); store.latestScreenshot() }
        Button("Import screenshot…") { openWindow(id: "library"); NSApp.activate(ignoringOtherApps: true); store.importImage() }
        Divider()
        Button("Open library") { openWindow(id: "library"); NSApp.activate(ignoringOtherApps: true) }
        SettingsLink()
        Divider()
        Button("Quit Aside") { NSApp.terminate(nil) }.keyboardShortcut("q")
    }
}
