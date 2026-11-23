import SwiftUI
import AsideCore

struct CaptureCard: View {
    let item: Capture
    let store: LibraryStore
    let preview: () -> Void
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Button(action: preview) {
                ScreenshotView(url: store.imageURL(item)).frame(maxWidth: .infinity).frame(height: 310).padding(16)
                    .background(Color.primary.opacity(0.04))
            }.buttonStyle(.plain).help("Open full screenshot")
            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    Label(item.source, systemImage: "app").lineLimit(1)
                    Spacer()
                    Text(item.createdAt, format: .dateTime.month(.abbreviated).day().hour().minute())
                }.font(.caption).foregroundStyle(.secondary)
                Text(item.displayTitle).font(.system(size: 18, weight: .semibold)).textSelection(.enabled)
                if !item.note.isEmpty { Text(item.note).font(.system(size: 14)).lineSpacing(5).textSelection(.enabled).fixedSize(horizontal: false, vertical: true) }
                else { Text("No annotation yet. Add the context while it’s fresh.").font(.callout).foregroundStyle(.secondary) }
                Divider().padding(.top, 4)
                HStack(spacing: 16) {
                    Button { store.draft = item } label: { Label("Edit thought", systemImage: "pencil") }
                    Spacer()
                    Menu {
                        Button("Copy screenshot") { store.copyImage(item) }
                        Button("Copy annotation") { store.copyNote(item) }
                        Button("Copy image + context") { store.copyBundle(item) }
                    } label: { Label("Copy", systemImage: "doc.on.doc") }.menuStyle(.borderlessButton).fixedSize()
                    Button { store.export(item) } label: { Label("Export bundle", systemImage: "square.and.arrow.up") }
                    Menu {
                        Button(item.archived ? "Move to inbox" : "Archive thought") { store.archive(item) }
                        Button("Reveal screenshot") { NSWorkspace.shared.activateFileViewerSelecting([store.imageURL(item)]) }
                    } label: { Image(systemName: "ellipsis") }.menuStyle(.borderlessButton).fixedSize().accessibilityLabel("More actions")
                }.buttonStyle(.plain).font(.system(size: 12)).foregroundStyle(.secondary)
            }.padding(20)
        }
        .background(.background, in: RoundedRectangle(cornerRadius: 12))
        .clipShape(.rect(cornerRadius: 12))
        .overlay { RoundedRectangle(cornerRadius: 12).strokeBorder(.primary.opacity(0.12), lineWidth: 1) }
    }
}

struct ScreenshotView: View {
    let url: URL
    @State private var image: NSImage?
    var body: some View {
        Group {
            if let image { Image(nsImage: image).resizable().scaledToFit() }
            else { ContentUnavailableView("Screenshot unavailable", systemImage: "photo") }
        }.task(id: url) { image = NSImage(contentsOf: url) }
    }
}
