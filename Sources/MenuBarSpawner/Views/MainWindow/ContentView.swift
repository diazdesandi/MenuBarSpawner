import SwiftUI

struct ContentView: View {
    @Environment(SpawnerManager.self) private var manager
    @State private var tab: SpawnerTab = .items
    @State private var isAddingItem = false

    var body: some View {
        Group {
            switch tab {
            case .items:    ItemsTabView()
            case .activity: ActivityView()
            case .about:    AboutView()
            }
        }
        .environment(manager)
        .frame(minWidth: 760, idealWidth: 900, minHeight: 560, idealHeight: 700)
        .background(VisualEffectBackground().ignoresSafeArea())
        .containerBackground(.clear, for: .window)
        .toolbarBackgroundVisibility(.hidden, for: .windowToolbar)
        .toolbar {
            ToolbarItem(placement: .principal) {
                Picker("", selection: $tab) {
                    ForEach(SpawnerTab.allCases) { tab in
                        Text(tab.label).tag(tab)
                    }
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                .fixedSize()
            }
            ToolbarItem(placement: .primaryAction) {
                Button {
                    isAddingItem = true
                } label: {
                    Label("Add Item", systemImage: "plus")
                }
                .help("Add Item…")
            }
        }
        .sheet(isPresented: $isAddingItem) {
            AddItemSheet(isPresented: $isAddingItem)
                .environment(manager)
        }
    }
}

#if DEBUG
#Preview("Window") {
    ContentView()
        .environment(SpawnerManager.preview())
}

#Preview("Window – empty") {
    ContentView()
        .environment(SpawnerManager.preview(populated: false))
}
#endif
