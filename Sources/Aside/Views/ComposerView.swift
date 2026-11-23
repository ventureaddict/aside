import SwiftUI
import AsideCore

struct ComposerView: View {
    let store: LibraryStore
    @State var item: Capture
    @Environment(\.dismiss) private var dismiss
    @FocusState private var noteFocused: Bool
    @State private var failure: String?
    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("What did you notice?").font(.system(size: 23, weight: .semibold))
                    Text("Rough thoughts welcome. You can make sense of them later.").font(.callout).foregroundStyle(.secondary)
                }
                Spacer()
                Image(systemName: "waveform").font(.title2).foregroundStyle(.secondary).help("Use your usual Wispr Flow shortcut in the note field")
            }
            ScreenshotView(url: store.imageURL(item)).frame(maxWidth: .infinity).frame(height: 240).padding(12).background(.primary.opacity(0.04), in: RoundedRectangle(cornerRadius: 8))
            TextField("Give it a title (optional)", text: $item.title).textFieldStyle(.plain).font(.system(size: 18, weight: .medium)).accessibilityLabel("Thought title")
            ZStack(alignment: .topLeading) {
                if item.note.isEmpty { Text("What’s happening here? What do you want to come back to?").foregroundStyle(.secondary).padding(.top, 8).padding(.leading, 5).allowsHitTesting(false) }
                TextEditor(text: $item.note).scrollContentBackground(.hidden).font(.system(size: 14)).focused($noteFocused).accessibilityLabel("Annotation")
            }.frame(minHeight: 130).padding(8).background(.primary.opacity(0.035), in: RoundedRectangle(cornerRadius: 8))
            if let failure { Text(failure).font(.caption).foregroundStyle(.red) }
            HStack {
                Text("Type or dictate with Wispr Flow").font(.caption).foregroundStyle(.secondary)
                Spacer()
                Button("Cancel") { dismiss() }.keyboardShortcut(.cancelAction)
                Button("Save thought") {
                    if store.save(item) { dismiss() }
                    else { failure = store.error; store.error = nil }
                }.buttonStyle(.borderedProminent).keyboardShortcut(.return, modifiers: .command)
            }
        }.padding(26).frame(width: 650).onAppear { noteFocused = true }
    }
}
