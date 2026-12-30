import Combine
import Sparkle
import SwiftUI

/// Updates from GitHub Releases, through Sparkle. Canteiro looks for one
/// only when asked, unless automatic checks are turned on in Settings.
@MainActor @Observable
final class Updates {
    /// Nil without a feed address, as under `swift run`: Sparkle needs a
    /// real app to update.
    @ObservationIgnored private let controller: SPUStandardUpdaterController?
    @ObservationIgnored private var watching: Set<AnyCancellable> = []

    private(set) var canCheck = false
    /// Sparkle keeps this setting itself, and its own window can change it.
    private(set) var automatic = false

    var available: Bool { controller != nil }

    init(bundle: Bundle = .main) {
        guard bundle.object(forInfoDictionaryKey: "SUFeedURL") != nil else {
            controller = nil
            return
        }
        let controller = SPUStandardUpdaterController(startingUpdater: true, updaterDelegate: nil, userDriverDelegate: nil)
        self.controller = controller
        controller.updater.publisher(for: \.canCheckForUpdates)
            .sink { [weak self] in self?.canCheck = $0 }
            .store(in: &watching)
        controller.updater.publisher(for: \.automaticallyChecksForUpdates)
            .sink { [weak self] in self?.automatic = $0 }
            .store(in: &watching)
    }

    func check() { controller?.updater.checkForUpdates() }

    func setAutomatic(_ on: Bool) { controller?.updater.automaticallyChecksForUpdates = on }
}

/// Canteiro › Check for Updates…
struct UpdatesCommand: Commands {
    let updates: Updates

    var body: some Commands {
        CommandGroup(after: .appInfo) {
            Button("Check for Updates…") { updates.check() }
                .disabled(!updates.canCheck)
        }
    }
}

/// The Updates section in Settings › General.
struct UpdatesSection: View {
    @Environment(Updates.self) private var updates

    var body: some View {
        Section("Updates") {
            Toggle(isOn: Binding(get: { updates.automatic }, set: { updates.setAutomatic($0) })) {
                Text("Check for updates automatically")
                Text("Once a day, Canteiro asks GitHub whether there's a new version.")
            }
            .disabled(!updates.available)
        }
    }
}
