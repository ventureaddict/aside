import SwiftUI
import AppKit

struct SettingsView: View {
    @AppStorage("screenshotFolder") private var folder = ""
    var body: some View {
        Form {
            Section("Capture") {
                LabeledContent("Capture region", value: "⇧⌘2")
                LabeledContent("Annotate latest screenshot", value: "⇧⌘1")
                LabeledContent("Screenshot folder") {
                    Button(folder.isEmpty ? "Choose folder…" : URL(fileURLWithPath: folder).lastPathComponent) {
                        let panel = NSOpenPanel(); panel.canChooseDirectories = true; panel.canChooseFiles = false
                        if panel.runModal() == .OK, let url = panel.url { folder = url.path }
                    }
                }
                Text("The latest-image shortcut uses the most recently modified image in this folder. By default, it uses your macOS screenshot location or Desktop.").font(.caption).foregroundStyle(.secondary)
                if !folder.isEmpty { Button("Use macOS default") { UserDefaults.standard.removeObject(forKey: "screenshotFolder") } }
            }
            Section("Your library") {
                Text("Screenshots and annotations stay in ~/Library/Application Support/Aside. No account, sync, or network service.").font(.callout)
                Button("Show library in Finder") {
                    NSWorkspace.shared.open(FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0].appendingPathComponent("Aside"))
                }
            }
        }.formStyle(.grouped).frame(width: 510, height: 390)
    }
}
