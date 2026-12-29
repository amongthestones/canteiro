import AppKit
import SwiftUI
import UniformTypeIdentifiers

/// File › New Entry (⌘N) and the list's compose button. What it opens
/// depends on the collection: the quick aside window for asides, a file
/// picker for an episode's MP3, else a blank draft named by its title.
struct NewEntryButton: View {
    @Environment(SiteStore.self) private var store
    @Environment(\.openWindow) private var openWindow
    var inMenu = false

    private var item: SchemaItem? {
        guard let key = store.selectedItem, let item = store.schema?.item(key), item.kind == .collection else { return nil }
        return item
    }

    var body: some View {
        if inMenu {
            button.keyboardShortcut("n")
        } else {
            button.help(item.map { "New entry in \($0.label) (⌘N)" } ?? "New entry")
        }
    }

    private var button: some View {
        Button("New Entry", systemImage: "square.and.pencil") {
            guard let item else { return }
            if item.isStream {
                openWindow(id: "aside")
            } else if store.isEpisodes(item) {
                pickAudio(for: item)
            } else {
                store.createUntitled(item)
            }
        }
        .disabled(item == nil || store.phase != .ready)
    }

    private func pickAudio(for item: SchemaItem) {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.mp3]
        panel.allowsMultipleSelection = true
        panel.prompt = "Upload"
        panel.message = "Choose the episode's MP3. It goes up to R2, and the length, number and guid fill in."
        guard panel.runModal() == .OK else { return }
        // One at a time: each episode's number comes from the ones before it.
        let files = panel.urls
        Task { for file in files { await store.createEpisode(item, from: file) } }
    }
}
