import AppKit
import SwiftUI

/// Owns a real status item for the entire process lifetime, independently of windows.
@MainActor final class StatusBarController {
    struct Actions {
        var openShelf: () -> Void
        var capture: () -> Void
        var annotateLatest: () -> Void
        var importImage: () -> Void
        var settings: () -> Void
        var quit: () -> Void
    }
    let item: NSStatusItem
    let menu = NSMenu(title: "Aside")
    private let actions: Actions
    init(actions: Actions) {
        self.actions = actions
        item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        item.autosaveName = "AsideMenuBar"
        item.isVisible = true
        let icon = Self.makeIcon()
        item.button?.image = icon
        item.button?.toolTip = "Aside · Screenshots and thoughts"
        item.button?.setAccessibilityLabel("Aside")
        menu.addItem(menuItem("Open shelf", #selector(openShelf)))
        menu.addItem(.separator())
        menu.addItem(menuItem("Capture region", #selector(capture), key: "2", modifiers: [.command, .shift]))
        menu.addItem(menuItem("Annotate latest screenshot", #selector(annotateLatest), key: "1", modifiers: [.command, .shift]))
        menu.addItem(menuItem("Import screenshot…", #selector(importImage)))
        menu.addItem(.separator())
        menu.addItem(menuItem("Settings…", #selector(settings)))
        menu.addItem(menuItem("Quit Aside", #selector(quit)))
        item.menu = menu
    }
    static func makeIcon() -> NSImage {
        let image = NSImage(size: NSSize(width: 19, height: 19), flipped: true) { rect in
            guard let context = NSGraphicsContext.current?.cgContext else { return false }
            context.setFillColor(NSColor.black.cgColor)
            context.addPath(AsideMark().path(in: rect.insetBy(dx: 1, dy: 1)).cgPath)
            context.fillPath()
            return true
        }
        image.isTemplate = true
        image.accessibilityDescription = "Aside"
        return image
    }
    func remove() { NSStatusBar.system.removeStatusItem(item) }
    private func menuItem(_ title: String, _ selector: Selector, key: String = "", modifiers: NSEvent.ModifierFlags = []) -> NSMenuItem {
        let item = NSMenuItem(title: title, action: selector, keyEquivalent: key)
        item.target = self; item.keyEquivalentModifierMask = modifiers
        return item
    }
    @objc private func openShelf() { actions.openShelf() }
    @objc private func capture() { actions.capture() }
    @objc private func annotateLatest() { actions.annotateLatest() }
    @objc private func importImage() { actions.importImage() }
    @objc private func settings() { actions.settings() }
    @objc private func quit() { actions.quit() }
}
