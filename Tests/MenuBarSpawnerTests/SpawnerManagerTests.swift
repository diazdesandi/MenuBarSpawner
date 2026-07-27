import Foundation
import Testing
@testable import MenuBarSpawner

@MainActor
struct SpawnerManagerTests {
    @Test
    func spawnAddsItemWithGeneratedID() {
        let manager = SpawnerManager()
        defer { manager.removeAll() }

        let id = manager.spawn(title: "Building", icon: "hammer.fill")

        #expect(manager.items.count == 1)
        #expect(manager.items.first?.id == id)
        #expect(manager.items.first?.title == "Building")
    }

    @Test
    func spawnWithExistingIDUpdatesInPlace() {
        let manager = SpawnerManager()
        defer { manager.removeAll() }

        let id = manager.spawn(id: "thaw-build", title: "Building", tint: .warning)
        manager.spawn(id: "thaw-build", title: "Build OK", tint: .success)

        #expect(manager.items.count == 1)
        #expect(manager.items.first?.id == id)
        #expect(manager.items.first?.title == "Build OK")
        #expect(manager.items.first?.tint == .success)
    }

    @Test
    func updateChangesOnlyProvidedFields() {
        let manager = SpawnerManager()
        defer { manager.removeAll() }

        let id = manager.spawn(title: "Building", icon: "hammer.fill", value: "42")
        manager.update(id: id, title: "Build OK")

        #expect(manager.items.first?.title == "Build OK")
        #expect(manager.items.first?.icon == "hammer.fill")
        #expect(manager.items.first?.value == "42")
    }

    @Test
    func removeDropsItem() {
        let manager = SpawnerManager()
        defer { manager.removeAll() }

        let id = manager.spawn(title: "Temp")
        manager.remove(id: id)

        #expect(manager.items.isEmpty)
    }

    @Test
    func removeAllClearsEverything() {
        let manager = SpawnerManager()

        manager.spawn(title: "One")
        manager.spawn(title: "Two")
        manager.removeAll()

        #expect(manager.items.isEmpty)
    }

    @Test
    func snapshotReflectsKindForEachItemType() {
        let manager = SpawnerManager()
        defer { manager.removeAll() }

        let symbolID = manager.spawn(title: "Symbol", icon: "star")
        let spacerID = manager.spawn(title: "", isSpacer: true, spacerWidth: 12)
        let imageID = manager.spawn(title: "Image", imageData: Data([0x89, 0x50, 0x4E, 0x47]))

        let snapshot = manager.snapshot()
        let kinds = Dictionary(uniqueKeysWithValues: snapshot.map { ($0["id"] ?? "", $0["kind"] ?? "") })

        #expect(kinds[symbolID] == "symbol")
        #expect(kinds[spacerID] == "spacer")
        #expect(kinds[imageID] == "image")
    }
}
