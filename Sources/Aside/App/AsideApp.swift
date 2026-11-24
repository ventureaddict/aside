import SwiftUI
import AppKit

@main struct AsideApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var delegate
    @State private var store = LibraryStore()
    var body: some Scene {
        WindowGroup("Aside", id: "library") {
            LibraryView(store: store).onAppear { delegate.configure(store: store) }
        }
        .windowStyle(.hiddenTitleBar)
        .defaultSize(width: 1040, height: 860)
        .commands {
            CommandGroup(after: .newItem) {
                Button("Capture region") { store.captureRegion() }
                Button("Annotate latest screenshot") { store.latestScreenshot() }
                Button("Import screenshot…") { store.importImage() }.keyboardShortcut("i")
            }
        }
        MenuBarExtra { MenuContent(store: store) } label: {
            AsideMark().frame(width: 18, height: 18).accessibilityLabel("Aside")
        }
        Settings { SettingsView() }
    }
}

@MainActor final class AppDelegate: NSObject, NSApplicationDelegate {
    private let shortcuts = GlobalShortcuts()
    private var panels: CapturePanelController?
    private var store: LibraryStore?
    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.regular)
        NSApp.activate(ignoringOtherApps: true)
    }
    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { false }
    func applicationShouldTerminate(_ sender: NSApplication) -> NSApplication.TerminateReply {
        guard panels?.keepBeforeQuit() != false else { panels?.focus(); return .terminateCancel }
        return .terminateNow
    }
    func configure(store: LibraryStore) {
        guard panels == nil else { return }
        self.store = store
        let panels = CapturePanelController(store: store)
        self.panels = panels
        store.showComposer = { [weak panels] item in panels?.show(item) }
        store.focusComposer = { [weak panels] in panels?.focus() }
        store.previewImage = { [weak panels] url in panels?.showImage(url) }
        NSWorkspace.shared.notificationCenter.addObserver(self, selector: #selector(appActivated(_:)), name: NSWorkspace.didActivateApplicationNotification, object: nil)
        shortcuts.action = { [weak store] id in
            guard let store else { return }
            if id == 1 { store.captureRegion() }
            else { store.latestScreenshot(); if store.error != nil { store.presentLibrary?() } }
        }
        if !shortcuts.register() { store.error = "A global shortcut is already in use. You can still capture and annotate from the menu bar." }
    }
    @objc private func appActivated(_ notification: Notification) {
        guard let application = notification.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication,
              application.bundleIdentifier != Bundle.main.bundleIdentifier else { return }
        store?.lastExternalApplication = application
    }
}

struct MenuContent: View {
    let store: LibraryStore
    @Environment(\.openWindow) private var openWindow
    var body: some View {
        Button("Capture region     ⇧⌘2") { store.captureRegion() }
        Button("Annotate latest    ⇧⌘1") { store.latestScreenshot(); if store.error != nil { store.presentLibrary?() } }
        Button("Import screenshot…") { store.importImage() }
        Divider()
        Button("Open shelf") { openWindow(id: "library"); NSApp.activate(ignoringOtherApps: true) }
        SettingsLink()
        Divider()
        Button("Quit Aside") { NSApp.terminate(nil) }.keyboardShortcut("q")
    }
}
