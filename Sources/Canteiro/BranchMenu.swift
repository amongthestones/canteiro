import SwiftUI

/// The branches to switch to, for File › Branch and the toolbar. Branches
/// only on GitHub are listed apart; picking one checks it out here. The one
/// branch it can make is staging.
struct BranchItems: View {
    let store: SiteStore

    var body: some View {
        let (local, remote) = store.branches
        ForEach(local, id: \.self) { name in
            Toggle(name, isOn: Binding(get: { name == store.branch }, set: { _ in pick(name) }))
        }
        if !remote.isEmpty {
            Section("Only on GitHub") {
                ForEach(remote, id: \.self) { name in
                    Button(name) { pick(name) }
                }
            }
        }
        if !local.isEmpty, !(local + remote).contains(SiteStore.stagingBranch) {
            Divider()
            Button("Make a Staging Branch") {
                Task { await store.makeStagingBranch() }
            }
            .help("Starts a staging branch from main and pushes it, for trying things on a preview before they go live")
        }
    }

    private func pick(_ name: String) {
        Task { await store.switchBranch(to: name) }
    }
}

/// The checked-out branch in the toolbar, shown only away from main, where
/// it matters that Publish won't go live.
struct BranchMenu: View {
    @Environment(SiteStore.self) private var store

    var body: some View {
        Menu {
            BranchItems(store: store)
        } label: {
            Label(store.branch ?? "Branch", systemImage: "arrow.triangle.branch")
                .labelStyle(.titleAndIcon)
        }
        .help("Switch branch. Publish commits to the branch shown here.")
    }
}
