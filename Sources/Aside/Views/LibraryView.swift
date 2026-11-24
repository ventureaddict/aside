import AppKit
import SwiftUI
import AsideCore

struct LibraryView: View {
    @Bindable var store: LibraryStore
    @State private var query = ""
    @State private var filter = ShelfFilter.inbox
    @State private var contentWidth: CGFloat = 900
    @Environment(\.openWindow) private var openWindow
    private enum ShelfFilter: String, CaseIterable { case inbox = "Inbox", all = "All captures", archive = "Archive" }
    private var items: [Capture] {
        store.captures.filter { item in
            (filter == .all || item.archived == (filter == .archive)) &&
            (query.isEmpty || "\(item.title) \(item.note) \(item.source)".localizedCaseInsensitiveContains(query))
        }.sorted { $0.createdAt > $1.createdAt }
    }
    var body: some View {
        VStack(spacing: 0) {
            header
            filters
            if items.isEmpty { emptyState }
            else {
                ScrollView {
                    VStack(alignment: .leading, spacing: 19) {
                        Text(filter == .archive ? "Archived captures" : "Newest first")
                            .font(.system(size: 12)).foregroundStyle(.secondary).padding(.horizontal, 2)
                        if contentWidth >= 740 {
                            HStack(alignment: .top, spacing: 24) {
                                column(Array(items.enumerated().filter { $0.offset.isMultiple(of: 2) }.map(\.element)))
                                column(Array(items.enumerated().filter { !$0.offset.isMultiple(of: 2) }.map(\.element)))
                            }
                        } else { column(items) }
                    }.padding(.horizontal, 28).padding(.top, 16).padding(.bottom, 28)
                }
            }
            footer
        }
        .frame(minWidth: 680, minHeight: 540)
        .background { FrostedSurface().ignoresSafeArea() }
        .clipShape(.rect(cornerRadius: 34))
        .background { ShelfWindowStyle() }
        .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { contentWidth = $0 }
        .onAppear { store.presentLibrary = { openWindow(id: "library"); NSApp.activate(ignoringOtherApps: true) } }
        .alert("Something needs attention", isPresented: Binding(get: { store.error != nil && store.draft == nil }, set: { if !$0 { store.error = nil } })) {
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
        HStack(spacing: 22) {
            HStack(spacing: 9) {
                AsideMark().frame(width: 27, height: 27)
                Text("Aside").font(.system(size: 18, weight: .medium)).tracking(-0.4)
            }
            HStack(spacing: 10) {
                Image(systemName: "magnifyingglass").foregroundStyle(.secondary)
                TextField("Search your captures…", text: $query).textFieldStyle(.plain).font(.system(size: 14))
                if !query.isEmpty {
                    Button { query = "" } label: { Image(systemName: "xmark.circle.fill") }.buttonStyle(.plain).foregroundStyle(.secondary).accessibilityLabel("Clear search")
                }
            }.padding(.horizontal, 16).padding(.vertical, 12).background(.primary.opacity(0.055), in: Capsule())
            Menu {
                Button("Import screenshot…") { store.importImage() }
                Button("Capture region") { store.captureRegion() }
                Button("Annotate latest screenshot") { store.latestScreenshot() }
                Divider()
                SettingsLink()
                Button("Close shelf") { NSApp.keyWindow?.performClose(nil) }.keyboardShortcut("w")
            } label: { Image(systemName: "plus").font(.system(size: 17, weight: .light)).frame(width: 32, height: 32) }
                .menuStyle(.borderlessButton).menuIndicator(.hidden).fixedSize().accessibilityLabel("Capture and shelf actions")
        }.padding(.horizontal, 28).padding(.top, 26).padding(.bottom, 14)
    }
    private var filters: some View {
        HStack(spacing: 7) {
            ForEach(ShelfFilter.allCases, id: \.self) { option in
                Button { filter = option } label: {
                    Text(option.rawValue).font(.system(size: 12))
                        .padding(.horizontal, 15).padding(.vertical, 8)
                        .background(.primary.opacity(filter == option ? 0.09 : 0), in: Capsule())
                }.buttonStyle(.plain).foregroundStyle(filter == option ? .primary : .secondary)
                    .accessibilityAddTraits(filter == option ? .isSelected : [])
            }
            Spacer()
            Text("\(items.count) \(items.count == 1 ? "capture" : "captures")").font(.system(size: 11)).foregroundStyle(.secondary)
        }.padding(.horizontal, 28).padding(.bottom, 6)
    }
    private func column(_ captures: [Capture]) -> some View {
        LazyVStack(spacing: 24) { ForEach(captures) { CaptureCard(item: $0, store: store) } }.frame(maxWidth: .infinity)
    }
    private var emptyState: some View {
        VStack(spacing: 17) {
            Spacer()
            AsideMark().frame(width: 42, height: 42).foregroundStyle(.tertiary)
            Text(query.isEmpty ? (filter == .archive ? "No archived captures" : "Your next thought starts here") : "No matching captures").font(.system(size: 20, weight: .medium))
            if query.isEmpty && filter != .archive {
                Text("Capture a screenshot. Keep the thought that goes with it.").foregroundStyle(.secondary)
                Button("Import screenshot…") { store.importImage() }.buttonStyle(PillButtonStyle())
            }
            Spacer()
        }.frame(maxWidth: .infinity)
    }
    private var footer: some View {
        HStack(spacing: 12) {
            Text(store.notice ?? "Only on this Mac").font(.system(size: 11)).foregroundStyle(.secondary).lineLimit(2)
            Spacer(minLength: 8)
            Button { store.captureRegion() } label: { Label("Capture  ⇧⌘2", systemImage: "viewfinder") }
                .buttonStyle(PillButtonStyle()).disabled(store.capturing)
            Button("Annotate latest  ⇧⌘1") { store.latestScreenshot() }.buttonStyle(PillButtonStyle())
        }.padding(.horizontal, 28).padding(.top, 8).padding(.bottom, 24)
    }
}
