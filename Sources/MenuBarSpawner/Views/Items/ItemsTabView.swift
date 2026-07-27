import SwiftUI

struct ItemsTabView: View {
    @Environment(SpawnerManager.self) private var manager

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            optionsRow
            Divider()

            Text("Items spawned here are real \(Text("NSStatusItem").font(.callout.monospaced())) menu bar entries. Drag a row to reorder.")
                .font(.callout)
                .foregroundStyle(.secondary)
                .padding(.horizontal, 24)
                .padding(.top, 16)
                .padding(.bottom, 8)

            if manager.items.isEmpty {
                emptyState
            } else {
                itemsList
            }

            Divider()
            footer
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var optionsRow: some View {
        HStack {
            Text("\(manager.items.count) item\(manager.items.count == 1 ? "" : "s") active")
                .font(.callout)
                .foregroundStyle(.secondary)

            Label("Control socket active", systemImage: "terminal")
                .font(.callout)
                .foregroundStyle(.secondary)
                .padding(.leading, 16)

            Spacer()

            if !manager.items.isEmpty {
                Button("Remove All", role: .destructive) { manager.removeAll() }
                    .buttonStyle(.bordered)
                    .controlSize(.small)
            }
        }
        .padding(.horizontal, 24)
        .padding(.vertical, 12)
    }

    private var emptyState: some View {
        VStack(spacing: 8) {
            Spacer()
            Image(systemName: "menubar.rectangle")
                .font(.system(size: 32))
                .foregroundStyle(.secondary)
            Text("No items spawned yet.")
                .font(.callout)
                .foregroundStyle(.secondary)
            Spacer()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var itemsList: some View {
        List {
            ForEach(manager.items) { item in
                ItemRow(item: item, onRemove: { manager.remove(id: item.id) })
                    .listRowSeparator(.visible)
                    .listRowBackground(Color.clear)
            }
        }
        .listStyle(.inset)
        .scrollContentBackground(.hidden)
    }

    private var footer: some View {
        Text(
            "Drive MenuBarSpawner from scripts with the mbspawn CLI (talks NDJSON over the control " +
            "socket) so Thaw's build/watch pipeline can spawn, update, and clear status items without " +
            "clicking through this window."
        )
        .font(.callout)
        .foregroundStyle(.secondary)
        .padding(.horizontal, 24)
        .padding(.vertical, 16)
    }
}

#if DEBUG
#Preview("Items") {
    ItemsTabView()
        .environment(SpawnerManager.preview())
        .frame(width: 900, height: 640)
}

#Preview("Items – empty") {
    ItemsTabView()
        .environment(SpawnerManager.preview(populated: false))
        .frame(width: 900, height: 640)
}

#Preview("Add Item sheet") {
    AddItemSheet(isPresented: .constant(true))
        .environment(SpawnerManager.preview())
}
#endif
