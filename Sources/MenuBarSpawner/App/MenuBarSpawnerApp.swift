import SwiftUI

@main
struct MenuBarSpawnerApp: App {
    @State private var manager = SpawnerManager()
    @AppStorage("showDockIcon") private var showDockIcon = false

    var body: some Scene {
        WindowGroup(id: "main") {
            ContentView()
                .environment(manager)
                .onAppear { applyDockVisibility() }
                .onChange(of: showDockIcon) { _, _ in applyDockVisibility() }
        }
        .windowResizability(.contentSize)
        .defaultSize(width: 900, height: 700)
        .commands { CommandGroup(replacing: .newItem) {} }

        MenuBarExtra {
            QuickMenuView()
                .environment(manager)
        } label: {
            Image(systemName: "menubar.rectangle")
        }
    }

    private func applyDockVisibility() {
        NSApp.setActivationPolicy(showDockIcon ? .regular : .accessory)
    }
}
