import AppKit
import Observation
import SwiftUI

@MainActor
@Observable
final class SpawnerManager: NSObject {
    private(set) var items: [SpawnedItem] = []
    private(set) var activityLog: [ActivityEntry] = []

    private var expiryTasks: [String: Task<Void, Never>] = [:]
    private var flashTasks: [String: Task<Void, Never>] = [:]
    private var ipc: IPCServer?

    /// - Parameter startIPC: false for previews/tests, which must not bind the control socket.
    init(startIPC: Bool = true) {
        super.init()
        guard startIPC else { return }
        let server = IPCServer(manager: self)
        ipc = server
        server.start()
    }

    // MARK: - Public

    @discardableResult
    func spawn(
        id: String? = nil,
        title: String,
        icon: String = "",
        imageData: Data? = nil,
        imageIsTemplate: Bool = false,
        isSpacer: Bool = false,
        spacerWidth: CGFloat = 20,
        tint: ItemTint = .neutral,
        value: String? = nil,
        ttl: TimeInterval? = nil
    ) -> String {
        if let id, items.contains(where: { $0.id == id }) {
            update(
                id: id, title: title, icon: icon, imageData: imageData, imageIsTemplate: imageIsTemplate,
                spacerWidth: isSpacer ? spacerWidth : nil, tint: tint, value: value, ttl: ttl
            )
            return id
        }

        let itemID = id ?? UUID().uuidString
        let nsItem = isSpacer
            ? NSStatusBar.system.statusItem(withLength: spacerWidth)
            : NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        let spawned = SpawnedItem(
            id: itemID, title: title, icon: icon, imageData: imageData, imageIsTemplate: imageIsTemplate,
            isSpacer: isSpacer, spacerWidth: spacerWidth, tint: tint, value: value, nsItem: nsItem
        )

        // macOS 27 dropped per-window WindowServer enumeration, so menu bar
        // managers (Thaw included) identify items via the Accessibility tree
        // instead. `autosaveName` isn't visible over AX, and AX doesn't surface
        // it either, so give every item (spacers included) a stable AX
        // identifier — mirrors Thaw's own ControlItem.swift pattern for its
        // control items. Without this, identity falls back to unstable
        // title/position heuristics and hide/show placement won't stick.
        nsItem.autosaveName = "MenuBarSpawner.\(itemID)"
        if #available(macOS 27, *) {
            nsItem.button?.setAccessibilityIdentifier(itemID)
        }

        StatusItemRenderer.apply(spawned, to: nsItem)
        if !isSpacer { wireInteraction(nsItem, id: itemID) }
        items.append(spawned)
        scheduleExpiry(id: itemID, ttl: ttl)
        log("Spawned", "\(title.isEmpty ? itemID : title) (\(isSpacer ? "spacer" : imageData != nil ? "image" : "symbol"))")
        return itemID
    }

    func update(
        id: String,
        title: String? = nil,
        icon: String? = nil,
        imageData: Data? = nil,
        imageIsTemplate: Bool? = nil,
        spacerWidth: CGFloat? = nil,
        tint: ItemTint? = nil,
        value: String? = nil,
        ttl: TimeInterval? = nil
    ) {
        guard let i = items.firstIndex(where: { $0.id == id }) else { return }
        if let title { items[i].title = title }
        if let icon, !icon.isEmpty {
            items[i].icon = icon
            items[i].imageData = nil
        }
        if let imageData {
            items[i].imageData = imageData
            items[i].icon = ""
        }
        if let imageIsTemplate { items[i].imageIsTemplate = imageIsTemplate }
        if let tint { items[i].tint = tint }
        if let value { items[i].value = value }
        if let spacerWidth, items[i].isSpacer {
            items[i].spacerWidth = spacerWidth
            items[i].nsItem?.length = spacerWidth
        }
        if let nsItem = items[i].nsItem { StatusItemRenderer.apply(items[i], to: nsItem) }
        if ttl != nil { scheduleExpiry(id: id, ttl: ttl) }
        log("Updated", items[i].title.isEmpty ? id : items[i].title)
    }

    func remove(id: String) {
        guard let i = items.firstIndex(where: { $0.id == id }) else { return }
        let title = items[i].title
        if let nsItem = items[i].nsItem { NSStatusBar.system.removeStatusItem(nsItem) }
        items.remove(at: i)
        expiryTasks.removeValue(forKey: id)?.cancel()
        flashTasks.removeValue(forKey: id)?.cancel()
        log("Removed", title.isEmpty ? id : title)
    }

    func removeAll() {
        let count = items.count
        items.compactMap(\.nsItem).forEach { NSStatusBar.system.removeStatusItem($0) }
        items.removeAll()
        expiryTasks.values.forEach { $0.cancel() }
        expiryTasks.removeAll()
        flashTasks.values.forEach { $0.cancel() }
        flashTasks.removeAll()
        if count > 0 { log("Cleared", "\(count) item\(count == 1 ? "" : "s")") }
    }

    private func log(_ action: String, _ detail: String) {
        activityLog.insert(ActivityEntry(date: Date(), action: action, detail: detail), at: 0)
        if activityLog.count > 50 { activityLog.removeLast(activityLog.count - 50) }
    }

    #if DEBUG
    /// Seam for `SpawnerManager.preview(_:)`, which lives in another file and so
    /// can't reach the `private(set)` storage directly.
    func seedForPreview(items: [SpawnedItem], activityLog: [ActivityEntry]) {
        self.items = items
        self.activityLog = activityLog
    }
    #endif

    /// Sendable snapshot for the IPC server to hand back over the socket.
    func snapshot() -> [[String: String]] {
        items.map {
            [
                "id": $0.id,
                "title": $0.title,
                "icon": $0.icon,
                "tint": $0.tint.rawValue,
                "value": $0.value ?? "",
                "kind": $0.isSpacer ? "spacer" : ($0.imageData != nil ? "image" : "symbol"),
            ]
        }
    }

    // MARK: - Interaction

    private func wireInteraction(_ nsItem: NSStatusItem, id: String) {
        guard let btn = nsItem.button else { return }
        btn.target = self
        btn.action = #selector(handleClick(_:))
        btn.sendAction(on: [.leftMouseUp, .rightMouseUp])
        btn.identifier = NSUserInterfaceItemIdentifier(id)
    }

    // AppKit always calls target-action on the main thread — matches @MainActor.
    @objc private func handleClick(_ sender: NSStatusBarButton) {
        guard let id = sender.identifier?.rawValue else { return }
        let event = NSApp.currentEvent
        if event?.type == .rightMouseUp || event?.modifierFlags.contains(.control) == true {
            showMenu(for: id)
        } else {
            copyValue(for: id)
        }
    }

    private func showMenu(for id: String) {
        guard let item = items.first(where: { $0.id == id }), let nsItem = item.nsItem else { return }
        // Attaching the menu only for the duration of the click keeps left-click free
        // for the copy-value action while still supporting a native right-click menu.
        nsItem.menu = buildMenu(for: item)
        nsItem.button?.performClick(nil)
        nsItem.menu = nil
    }

    private func buildMenu(for item: SpawnedItem) -> NSMenu {
        let menu = NSMenu()

        let header = NSMenuItem(title: item.title.isEmpty ? "(item)" : item.title, action: nil, keyEquivalent: "")
        header.isEnabled = false
        menu.addItem(header)

        if let value = item.value, !value.isEmpty {
            let valueItem = NSMenuItem(title: value, action: nil, keyEquivalent: "")
            valueItem.isEnabled = false
            menu.addItem(valueItem)
        }
        menu.addItem(.separator())

        let copy = NSMenuItem(title: "Copy Value", action: #selector(handleCopy(_:)), keyEquivalent: "")
        copy.target = self
        copy.representedObject = item.id
        copy.isEnabled = item.value?.isEmpty == false || !item.title.isEmpty
        menu.addItem(copy)

        let remove = NSMenuItem(title: "Remove", action: #selector(handleRemove(_:)), keyEquivalent: "")
        remove.target = self
        remove.representedObject = item.id
        menu.addItem(remove)

        return menu
    }

    @objc private func handleCopy(_ sender: NSMenuItem) {
        guard let id = sender.representedObject as? String else { return }
        copyValue(for: id)
    }

    @objc private func handleRemove(_ sender: NSMenuItem) {
        guard let id = sender.representedObject as? String else { return }
        remove(id: id)
    }

    private func copyValue(for id: String) {
        guard let item = items.first(where: { $0.id == id }) else { return }
        let text = item.value ?? item.title
        guard !text.isEmpty else { return }
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(text, forType: .string)
        flash(id: id)
    }

    private func flash(id: String) {
        guard let item = items.first(where: { $0.id == id }), let btn = item.nsItem?.button else { return }
        btn.image = NSImage(systemSymbolName: "checkmark", accessibilityDescription: nil)?
            .withSymbolConfiguration(.init(paletteColors: [.systemGreen]))
        flashTasks.removeValue(forKey: id)?.cancel()
        flashTasks[id] = Task { [weak self] in
            try? await Task.sleep(for: .milliseconds(500))
            guard !Task.isCancelled else { return }
            guard let self, let current = self.items.first(where: { $0.id == id }), let ns = current.nsItem else { return }
            StatusItemRenderer.apply(current, to: ns)
        }
    }

    // MARK: - Expiry

    private func scheduleExpiry(id: String, ttl: TimeInterval?) {
        expiryTasks.removeValue(forKey: id)?.cancel()
        guard let ttl, ttl > 0 else { return }
        expiryTasks[id] = Task { [weak self] in
            try? await Task.sleep(for: .seconds(ttl))
            guard !Task.isCancelled else { return }
            self?.remove(id: id)
        }
    }
}
