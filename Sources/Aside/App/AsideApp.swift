import AppKit
import SwiftUI

@main enum AsideApp {
    @MainActor static func main() {
        let application = NSApplication.shared
        let delegate = AppDelegate()
        application.delegate = delegate
        application.run()
        withExtendedLifetime(delegate) {}
    }
}

@MainActor final class AppDelegate: NSObject, NSApplicationDelegate {
    let store = LibraryStore()
    private let shortcuts = GlobalShortcuts()
    private var panels: CapturePanelController?
    private var shelf: ShelfWindowController?
    private var settings: NSWindowController?
    private var statusBar: StatusBarController?

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.regular)
        let panels = CapturePanelController(store: store)
        self.panels = panels
        shelf = ShelfWindowController(store: store)
        store.showComposer = { [weak panels] item in panels?.show(item) }
        store.focusComposer = { [weak panels] in panels?.focus() }
        store.previewImage = { [weak panels] url in panels?.showImage(url) }
        store.presentLibrary = { [weak self] in self?.openShelf() }
        store.presentSettings = { [weak self] in self?.openSettings() }
        store.relaunch = { [weak self] in self?.relaunch() }
        statusBar = StatusBarController(actions: .init(
            openShelf: { [weak self] in self?.openShelf() },
            capture: { [weak self] in self?.store.captureRegion() },
            annotateLatest: { [weak self] in self?.annotateLatest() },
            importImage: { [weak self] in self?.importImage() },
            settings: { [weak self] in self?.openSettings() },
            quit: { NSApp.terminate(nil) }
        ))
        NSApp.mainMenu = makeMainMenu()
        NSWorkspace.shared.notificationCenter.addObserver(self, selector: #selector(appActivated(_:)), name: NSWorkspace.didActivateApplicationNotification, object: nil)
        shortcuts.action = { [weak self] id in
            if id == 1 { self?.store.captureRegion() } else { self?.annotateLatest() }
        }
        if !shortcuts.register() { store.error = "A global shortcut is already in use. Capture is still available from the Aside menu bar icon." }
        openShelf()
    }
    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { false }
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool { openShelf(); return false }
    func applicationShouldTerminate(_ sender: NSApplication) -> NSApplication.TerminateReply {
        guard !store.capturing else { return .terminateCancel }
        guard panels?.keepBeforeQuit() != false else { panels?.focus(); return .terminateCancel }
        return .terminateNow
    }
    @objc func openShelf() { shelf?.show() }
    @objc private func capture() { store.captureRegion() }
    @objc private func annotateLatest() { store.latestScreenshot(); showAnyError() }
    @objc private func importImage() { store.importImage(); showAnyError() }
    @objc private func openSettings() {
        if settings == nil {
            let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 510, height: 390), styleMask: [.titled, .closable], backing: .buffered, defer: false)
            window.title = "Aside Settings"; window.isReleasedWhenClosed = false
            window.contentView = NSHostingView(rootView: SettingsView())
            window.center()
            settings = NSWindowController(window: window)
        }
        settings?.showWindow(nil)
        settings?.window?.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }
    private func relaunch() {
        guard !store.capturing, panels?.keepBeforeQuit() != false else { panels?.focus(); return }
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/bin/sh")
        // The bundle path is a positional argument, never interpolated into shell code.
        process.arguments = ["-c", #"sleep 1; exec /usr/bin/open -n "$1""#, "aside-relaunch", Bundle.main.bundleURL.path]
        do { try process.run(); NSApp.terminate(nil) }
        catch { store.error = "Aside could not relaunch. Quit and reopen it from Finder."; openShelf() }
    }
    private func showAnyError() { if store.error != nil { openShelf() } }
    @objc private func quit() { NSApp.terminate(nil) }
    @objc private func appActivated(_ notification: Notification) {
        guard let application = notification.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication else { return }
        if application.bundleIdentifier == Bundle.main.bundleIdentifier { store.refreshScreenAccess() }
        else { store.lastExternalApplication = application }
    }
    private func makeMainMenu() -> NSMenu {
        let main = NSMenu()
        let appItem = NSMenuItem(title: "Aside", action: nil, keyEquivalent: ""); main.addItem(appItem)
        let app = NSMenu(title: "Aside"); appItem.submenu = app
        app.addItem(item("Open shelf", action: #selector(openShelf), key: "o"))
        app.addItem(item("Settings…", action: #selector(openSettings), key: ","))
        app.addItem(.separator())
        app.addItem(item("Quit Aside", action: #selector(quit), key: "q"))
        let fileItem = NSMenuItem(title: "File", action: nil, keyEquivalent: ""); main.addItem(fileItem)
        let file = NSMenu(title: "File"); fileItem.submenu = file
        file.addItem(item("Import screenshot…", action: #selector(importImage), key: "i"))
        file.addItem(item("Capture region", action: #selector(capture)))
        file.addItem(item("Annotate latest screenshot", action: #selector(annotateLatest)))
        file.addItem(.separator())
        file.addItem(NSMenuItem(title: "Close window", action: #selector(NSWindow.performClose(_:)), keyEquivalent: "w"))
        let editItem = NSMenuItem(title: "Edit", action: nil, keyEquivalent: ""); main.addItem(editItem)
        let edit = NSMenu(title: "Edit"); editItem.submenu = edit
        for (title, action, key) in [("Undo", "undo:", "z"), ("Cut", "cut:", "x"), ("Copy", "copy:", "c"), ("Paste", "paste:", "v"), ("Select All", "selectAll:", "a")] {
            edit.addItem(NSMenuItem(title: title, action: Selector(action), keyEquivalent: key))
        }
        return main
    }
    private func item(_ title: String, action: Selector, key: String = "") -> NSMenuItem {
        let item = NSMenuItem(title: title, action: action, keyEquivalent: key); item.target = self; return item
    }
}
