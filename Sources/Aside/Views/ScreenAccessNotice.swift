import SwiftUI

struct ScreenAccessNotice: View {
    let store: LibraryStore
    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .top, spacing: 12) {
                Image(systemName: "rectangle.inset.filled.and.person.filled").font(.system(size: 19)).foregroundStyle(.secondary)
                VStack(alignment: .leading, spacing: 5) {
                    Text("Allow screen capture").font(.system(size: 15, weight: .medium))
                    Text("Enable Aside in Screen & System Audio Recording. If macOS asks you to reopen the app, use Relaunch Aside below. Your captures stay saved.")
                        .font(.system(size: 13)).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                }
            }
            HStack(spacing: 9) {
                Button("Open System Settings") { store.openScreenAccessSettings() }.buttonStyle(PillButtonStyle(prominent: true))
                Button("Try capture again") { store.captureRegion() }.buttonStyle(PillButtonStyle())
                Button("Relaunch Aside") { store.relaunch?() }.buttonStyle(PillButtonStyle())
                Spacer(minLength: 0)
            }
            Button("Import an existing screenshot instead…") { store.importImage() }
                .buttonStyle(.plain).font(.system(size: 12)).foregroundStyle(.secondary)
        }.padding(20).background(.primary.opacity(0.055), in: RoundedRectangle(cornerRadius: 24))
            .padding(.horizontal, 28).padding(.top, 12).padding(.bottom, 8)
    }
}
