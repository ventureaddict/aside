import SwiftUI
import AsideCore

struct ComposerView: View {
    @Bindable var store: LibraryStore
    let finish: (Bool) -> Void
    @FocusState private var noteFocused: Bool
    private var note: Binding<String> {
        Binding(get: { store.draft?.note ?? "" }, set: { store.draft?.note = $0 })
    }
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 8) {
                AsideMark().frame(width: 24, height: 24)
                Text("Aside").font(.system(size: 15, weight: .medium))
                Spacer()
                Menu {
                    if let item = store.draft {
                        Button("Copy screenshot") { store.copyImage(item) }
                        Button("Copy annotation") { store.copyNote(item) }
                        Button("Export bundle…") { store.export(item) }
                    }
                } label: { Image(systemName: "ellipsis").frame(width: 25, height: 25) }
                    .menuStyle(.borderlessButton).menuIndicator(.hidden).fixedSize()
                    .accessibilityLabel("Capture actions")
                Button { finish(true) } label: {
                    Image(systemName: "xmark").font(.system(size: 11, weight: .medium)).foregroundStyle(.secondary).frame(width: 28, height: 28)
                }.buttonStyle(.plain).keyboardShortcut("w").accessibilityLabel("Keep for later").help("Keep screenshot and thought for later (Esc)")
            }.padding(.bottom, 19)
            if let item = store.draft {
                HStack(spacing: 14) {
                    Button { store.previewImage?(store.imageURL(item)) } label: {
                        ScreenshotView(url: store.imageURL(item)).frame(width: 85, height: 66)
                            .background(.primary.opacity(0.07), in: RoundedRectangle(cornerRadius: 13))
                            .clipShape(.rect(cornerRadius: 13))
                    }.buttonStyle(.plain).accessibilityLabel("Preview captured screenshot")
                    VStack(alignment: .leading, spacing: 3) {
                        Text("Screenshot captured").font(.system(size: 13, weight: .medium))
                        Text(item.source).font(.system(size: 11)).foregroundStyle(.secondary).lineLimit(1)
                    }
                }.padding(.bottom, 20)
                ZStack(alignment: .topLeading) {
                    if item.note.isEmpty {
                        Text("What did you notice?").font(.system(size: 16)).foregroundStyle(.secondary)
                            .padding(.leading, 5).padding(.top, 8).allowsHitTesting(false)
                    }
                    TextEditor(text: note).font(.system(size: 16)).lineSpacing(5)
                        .scrollContentBackground(.hidden).focused($noteFocused)
                        .accessibilityLabel("Your thought")
                }.frame(height: 165)
            }
            if let error = store.error {
                Text(error).font(.system(size: 11)).foregroundStyle(.red).fixedSize(horizontal: false, vertical: true).padding(.top, 10)
            }
            HStack(spacing: 10) {
                Label("Use your Wispr shortcut", systemImage: "mic").font(.system(size: 11)).foregroundStyle(.secondary)
                Spacer(minLength: 6)
                Button { finish(false) } label: {
                    HStack(spacing: 10) { Text("Save & return"); Text("⌘ ↵").opacity(0.6).font(.system(size: 10)) }
                }.buttonStyle(PillButtonStyle(prominent: true)).keyboardShortcut(.return, modifiers: .command)
            }.padding(.top, 20)
        }
        .padding(24).frame(width: 460)
        .background { FrostedSurface().ignoresSafeArea() }
        .clipShape(.rect(cornerRadius: 32))
        .defaultFocus($noteFocused, true)
        .onExitCommand { finish(true) }
        .task { await Task.yield(); noteFocused = true }
    }
}
