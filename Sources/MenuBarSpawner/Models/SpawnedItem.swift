import AppKit
import Foundation

struct SpawnedItem: Identifiable {
    let id: String
    var title: String
    var icon: String
    var imageData: Data?
    var imageIsTemplate: Bool
    var isSpacer: Bool
    var spacerWidth: CGFloat
    var tint: ItemTint
    var value: String?
    let created = Date()
    /// Nil only for preview/test fixtures, which must not claim real menu bar space.
    let nsItem: NSStatusItem?
}
