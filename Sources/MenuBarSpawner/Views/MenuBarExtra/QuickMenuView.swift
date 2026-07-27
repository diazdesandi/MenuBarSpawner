import SwiftUI

/// Compact content shown when clicking MenuBarSpawner's own menu bar icon —
/// the full control surface now lives in a real window (see ContentView).
struct QuickMenuView: View {
    @Environment(SpawnerManager.self) private var manager
    @Environment(\.openWindow) private var openWindow

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                Image(systemName: "menubar.rectangle")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(.tint)
                Text("MenuBarSpawner")
                    .font(.callout.weight(.semibold))
                Spacer()
                Text("\(manager.items.count)")
                    .font(.system(size: 10, weight: .medium))
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(.quaternary, in: Capsule(style: .continuous))
            }

            Divider().opacity(0.5)

            Button {
                NSApp.activate(ignoringOtherApps: true)
                openWindow(id: "main")
            } label: {
                Label("Open MenuBarSpawner…", systemImage: "macwindow")
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .buttonStyle(.plain)

            if !manager.items.isEmpty {
                Button {
                    manager.removeAll()
                } label: {
                    Label("Remove All Items", systemImage: "trash")
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .buttonStyle(.plain)
                .foregroundStyle(.red)
            }

            Divider().opacity(0.5)

            Button {
                NSApplication.shared.terminate(nil)
            } label: {
                Label("Quit", systemImage: "power")
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .buttonStyle(.plain)
        }
        .padding(12)
        .frame(width: 220)
    }
}

#if DEBUG
#Preview("Quick menu") {
    QuickMenuView()
        .environment(SpawnerManager.preview())
}
#endif
