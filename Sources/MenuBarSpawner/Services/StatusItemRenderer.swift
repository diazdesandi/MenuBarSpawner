import AppKit

/// Paints a ``SpawnedItem``'s appearance onto its `NSStatusItem` button.
///
/// Stateless and separate from ``SpawnerManager`` so the manager stays a store of
/// items plus lifecycle, and the AppKit drawing rules live in one readable place.
enum StatusItemRenderer {
    static func apply(_ item: SpawnedItem, to nsItem: NSStatusItem) {
        guard let btn = nsItem.button else { return }

        if item.isSpacer {
            // Mirrors Thaw's spacer status items: zero visual/interactive footprint,
            // just claims width in the menu bar.
            nsItem.length = item.spacerWidth
            btn.title = ""
            btn.image = nil
            btn.isEnabled = false
            btn.appearsDisabled = true
            btn.alphaValue = 0
            return
        }

        btn.isEnabled = true
        btn.appearsDisabled = false
        btn.alphaValue = 1

        var image: NSImage?
        if let data = item.imageData {
            image = NSImage(data: data).map { fitted($0) }
            image?.isTemplate = item.imageIsTemplate
        } else {
            let symbol = item.icon.isEmpty ? "circle.fill" : item.icon
            image = NSImage(systemSymbolName: symbol, accessibilityDescription: item.title.isEmpty ? nil : item.title)
            if let tintColor = item.tint.nsColor {
                image = image?.withSymbolConfiguration(.init(paletteColors: [tintColor]))
                image?.isTemplate = false
            }
        }
        btn.image = image
        btn.imageScaling = .scaleProportionallyDown
        if item.title.isEmpty {
            btn.imagePosition = .imageOnly
        } else {
            btn.title = " \(item.title)"
            btn.imagePosition = .imageLeft
        }
    }

    /// Caps a custom image to a menu-bar-appropriate box (mirrors Thaw's ~25x17pt custom icon sizing)
    /// so oversized source images don't blow out the status bar layout.
    private static func fitted(_ image: NSImage, maxWidth: CGFloat = 26, maxHeight: CGFloat = 18) -> NSImage {
        let size = image.size
        guard size.width > 0, size.height > 0 else { return image }
        let scale = min(maxWidth / size.width, maxHeight / size.height, 1)
        image.size = NSSize(width: size.width * scale, height: size.height * scale)
        return image
    }
}
