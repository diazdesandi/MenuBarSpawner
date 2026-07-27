import Foundation

#if DEBUG
extension SpawnerManager {
    /// Inert manager for Xcode previews: no control socket, no real `NSStatusItem`s.
    static func preview(populated: Bool = true) -> SpawnerManager {
        let manager = SpawnerManager(startIPC: false)
        guard populated else { return manager }

        manager.seedForPreview(items: [
            SpawnedItem(
                id: "build", title: "Build", icon: "hammer.fill", imageData: nil, imageIsTemplate: false,
                isSpacer: false, spacerWidth: 20, tint: .info, value: "thaw build --watch", nsItem: nil
            ),
            SpawnedItem(
                id: "tests", title: "Tests", icon: "checkmark.seal.fill", imageData: nil, imageIsTemplate: false,
                isSpacer: false, spacerWidth: 20, tint: .success, value: "128 passing", nsItem: nil
            ),
            SpawnedItem(
                id: "spacer-1", title: "", icon: "", imageData: nil, imageIsTemplate: false,
                isSpacer: true, spacerWidth: 32, tint: .neutral, value: nil, nsItem: nil
            ),
            SpawnedItem(
                id: "alerts", title: "", icon: "exclamationmark.triangle.fill", imageData: nil, imageIsTemplate: false,
                isSpacer: false, spacerWidth: 20, tint: .warning, value: "2 warnings", nsItem: nil
            ),
        ], activityLog: [
            ActivityEntry(date: Date(), action: "Spawned", detail: "Alerts (symbol)"),
            ActivityEntry(date: Date().addingTimeInterval(-42), action: "Updated", detail: "Tests"),
            ActivityEntry(date: Date().addingTimeInterval(-180), action: "Spawned", detail: "spacer-1 (spacer)"),
            ActivityEntry(date: Date().addingTimeInterval(-320), action: "Cleared", detail: "3 items"),
        ])
        return manager
    }
}
#endif
