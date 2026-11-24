import AppKit
import SwiftUI
import AsideCore

struct CaptureCard: View {
    let item: Capture
    let store: LibraryStore
    @State private var hovering = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.colorScheme) private var colorScheme
    var body: some View {
        Button { store.edit(item) } label: {
            VStack(alignment: .leading, spacing: 0) {
                ScreenshotView(url: store.imageURL(item))
                    .frame(maxWidth: .infinity, maxHeight: 520)
                    .clipShape(.rect(cornerRadius: 20))
                    .overlay(alignment: .bottomTrailing) {
                        Label("Open capture", systemImage: "arrow.up.right")
                            .font(.system(size: 12, weight: .medium))
                            .padding(.horizontal, 13).padding(.vertical, 9)
                            .background(.regularMaterial, in: Capsule())
                            .padding(12).opacity(hovering ? 1 : 0)
                            .allowsHitTesting(false).accessibilityHidden(true)
                    }
                    .padding(10)
                VStack(alignment: .leading, spacing: 15) {
                    HStack(spacing: 7) {
                        Image(systemName: "app.fill").font(.system(size: 11))
                        Text(item.source).lineLimit(1)
                        Spacer(minLength: 8)
                        Text(item.createdAt, format: .dateTime.hour().minute())
                    }.font(.system(size: 11)).foregroundStyle(.secondary)
                    if !item.title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                        Text(item.title).font(.system(size: 16, weight: .medium)).tracking(-0.2)
                    }
                    if !item.note.isEmpty {
                        Text(item.note).font(.system(size: 14)).lineSpacing(6)
                            .fixedSize(horizontal: false, vertical: true)
                    } else {
                        Text("Add a thought…").font(.system(size: 14)).foregroundStyle(.secondary)
                    }
                }.padding(.horizontal, 24).padding(.top, 8).padding(.bottom, 27)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .background {
                RoundedRectangle(cornerRadius: 28)
                    .fill(colorScheme == .dark ? Color(white: hovering ? 0.25 : 0.20).opacity(0.9) : Color.white.opacity(hovering ? 0.95 : 0.8))
            }
            .clipShape(.rect(cornerRadius: 28))
            .shadow(color: .black.opacity(hovering ? 0.13 : 0.035), radius: hovering ? 14 : 5, y: hovering ? 8 : 2)
            .offset(y: hovering && !reduceMotion ? -4 : 0)
            .contentShape(.rect(cornerRadius: 28))
        }
        .buttonStyle(.plain)
        .onHover { hovering = $0 }
        .animation(reduceMotion ? nil : .easeOut(duration: 0.18), value: hovering)
        .accessibilityLabel("Open capture: \(item.displayTitle)")
        .contextMenu {
            Button("Edit thought") { store.edit(item) }
            Button("Preview screenshot") { store.previewImage?(store.imageURL(item)) }
            Divider()
            Button("Copy screenshot") { store.copyImage(item) }
            Button("Copy annotation") { store.copyNote(item) }
            Button("Copy image + context") { store.copyBundle(item) }
            Button("Export bundle…") { store.export(item) }
            Divider()
            Button(item.archived ? "Move to inbox" : "Archive capture") { store.archive(item) }
            Button("Reveal screenshot") { NSWorkspace.shared.activateFileViewerSelecting([store.imageURL(item)]) }
        }
    }
}

struct ScreenshotView: View {
    let url: URL
    @State private var image: NSImage?
    var body: some View {
        Group {
            if let image { Image(nsImage: image).resizable().scaledToFit() }
            else { Image(systemName: "photo").font(.largeTitle).foregroundStyle(.secondary).frame(height: 100) }
        }.task(id: url) { image = NSImage(contentsOf: url) }
    }
}
