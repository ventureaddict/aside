import SwiftUI
import AsideCore

struct LibraryView: View {
    @Bindable var store: LibraryStore
    @State private var query = ""
    @State private var section: String? = "inbox"
    @State private var preview: Capture?
    @Environment(\.openWindow) private var openWindow
    private var archived: Bool { section == "archive" }
    private var items: [Capture] {
        store.captures.filter { $0.archived == archived && (query.isEmpty || "\($0.title) \($0.note) \($0.source)".localizedCaseInsensitiveContains(query)) }
    }
    var body: some View {
        NavigationSplitView {
            VStack(alignment: .leading, spacing: 24) {
                HStack(spacing: 10) {
                    AsideMark().frame(width: 28, height: 28).foregroundStyle(.primary)
                    Text("aside").font(.system(size: 21, weight: .semibold, design: .rounded))
                }.padding(.horizontal, 18).padding(.top, 24)
                List(selection: $section) {
                    sidebarLabel("Inbox", icon: "tray", count: store.captures.filter { !$0.archived }.count).tag("inbox")
                    sidebarLabel("Archive", icon: "archivebox", count: store.captures.filter(\.archived).count).tag("archive")
                }.listStyle(.sidebar)
                VStack(alignment: .leading, spacing: 12) {
                    Label("Only on this Mac", systemImage: "internaldrive").font(.caption).foregroundStyle(.secondary)
                    Divider()
                    shortcut("Capture region", keys: "⇧⌘2")
                    shortcut("Annotate latest", keys: "⇧⌘1")
                    Text("A place for the things you notice along the way.")
                        .font(.callout).foregroundStyle(.secondary).lineSpacing(3).padding(.top, 8)
                }.padding(20)
            }.navigationSplitViewColumnWidth(min: 205, ideal: 220, max: 260)
        } detail: {
            VStack(spacing: 0) {
                header
                Divider()
                if items.isEmpty { emptyState }
                else {
                    ScrollView {
                        LazyVStack(alignment: .leading, spacing: 24) {
                            ForEach(items) { item in
                                CaptureCard(item: item, store: store, preview: { preview = item })
                            }
                        }.frame(maxWidth: 850).padding(28).frame(maxWidth: .infinity)
                    }
                }
                footer
            }
        }
        .frame(minWidth: 820, minHeight: 580)
        .onAppear { store.presentLibrary = { openWindow(id: "library") } }
        .toolbar {
            ToolbarItemGroup {
                Button { store.importImage() } label: { Label("Import", systemImage: "square.and.arrow.down") }.help("Import screenshot (⌘I)")
                Button { store.captureRegion() } label: { Label("Capture", systemImage: "viewfinder") }.disabled(store.capturing)
            }
        }
        .sheet(item: $store.draft) { item in ComposerView(store: store, item: item) }
        .sheet(item: $preview) { item in
            VStack(spacing: 16) {
                ScreenshotView(url: store.imageURL(item)).frame(maxWidth: .infinity, maxHeight: .infinity)
                Button("Close preview") { preview = nil }.keyboardShortcut(.cancelAction)
            }.padding(20).frame(width: 900, height: 700)
        }
        .alert("Something needs attention", isPresented: Binding(get: { store.error != nil }, set: { if !$0 { store.error = nil } })) {
            Button("OK") { store.error = nil }
        } message: { Text(store.error ?? "") }
        .onDrop(of: [.fileURL], isTargeted: nil) { providers in
            guard let provider = providers.first else { return false }
            _ = provider.loadObject(ofClass: URL.self) { url, _ in
                guard let url else { return }
                Task { @MainActor in store.ingest(url, source: "Dropped screenshot") }
            }
            return true
        }
    }
    private var header: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack(alignment: .firstTextBaseline) {
                VStack(alignment: .leading, spacing: 6) {
                    Text(archived ? "Filed away." : "A thought, captured.").font(.system(size: 28, weight: .semibold)).tracking(-0.6)
                    Text(archived ? "Context you can always come back to." : "Keep your context. Stay with what you’re doing.")
                        .font(.system(size: 13)).foregroundStyle(.secondary)
                }
                Spacer()
                Button { store.latestScreenshot() } label: { Label("Annotate latest", systemImage: "square.and.pencil") }
                    .controlSize(.large)
            }
            HStack {
                Image(systemName: "magnifyingglass").foregroundStyle(.secondary)
                TextField("Find a thought, app, or detail", text: $query).textFieldStyle(.plain)
                if !query.isEmpty { Button { query = "" } label: { Image(systemName: "xmark.circle.fill") }.buttonStyle(.plain).accessibilityLabel("Clear search") }
            }.padding(10).background(.quaternary.opacity(0.5), in: RoundedRectangle(cornerRadius: 8))
        }.padding(28)
    }
    private var emptyState: some View {
        VStack(spacing: 18) {
            Spacer()
            Image(systemName: query.isEmpty ? "viewfinder" : "magnifyingglass").font(.system(size: 42, weight: .ultraLight)).foregroundStyle(.secondary)
            Text(query.isEmpty ? (archived ? "Nothing filed away yet" : "Catch your next thought") : "No matching thoughts").font(.title2).fontWeight(.medium)
            Text(query.isEmpty ? "Capture a region or bring in a screenshot.\nAdd what you noticed, in your own words." : "Try a different word or check the archive.")
                .multilineTextAlignment(.center).foregroundStyle(.secondary).lineSpacing(4)
            if query.isEmpty && !archived {
                HStack { Button("Capture region  ⇧⌘2") { store.captureRegion() }.buttonStyle(.borderedProminent)
                    Button("Import screenshot…") { store.importImage() } }.controlSize(.large)
                Text("Use Wispr Flow in the note field, just as you would anywhere else.").font(.caption).foregroundStyle(.secondary)
            }
            Spacer()
        }.frame(maxWidth: .infinity)
    }
    private var footer: some View {
        HStack {
            Text(store.notice ?? "\(items.count) \(items.count == 1 ? "thought" : "thoughts") · \(archived ? "Archived" : "Newest first")")
                .lineLimit(1)
            Spacer()
            if store.notice != nil { Button { store.notice = nil } label: { Image(systemName: "xmark") }.buttonStyle(.plain).accessibilityLabel("Dismiss message") }
        }.font(.caption).foregroundStyle(.secondary).padding(.horizontal, 28).padding(.vertical, 12)
    }
    private func sidebarLabel(_ text: String, icon: String, count: Int) -> some View {
        HStack { Label(text, systemImage: icon); Spacer(); Text("\(count)").monospacedDigit().foregroundStyle(.secondary) }
            .padding(.vertical, 7)
    }
    private func shortcut(_ label: String, keys: String) -> some View {
        HStack { Text(label); Spacer(); Text(keys).monospaced() }.font(.caption).foregroundStyle(.secondary)
    }
}
