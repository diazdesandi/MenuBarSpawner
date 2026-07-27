import AppKit
import SwiftUI

/// See-through window backing: an `NSVisualEffectView` blending with whatever is
/// *behind the window* (desktop, other apps) and a non-opaque host window so that
/// blend has something real to show. Mirrors Thaw's `VisualEffectBackground` so
/// the two apps read as the same surface when sat side by side while debugging.
struct VisualEffectBackground: NSViewRepresentable {
    var material: NSVisualEffectView.Material = .underWindowBackground

    func makeNSView(context: Context) -> NSVisualEffectView {
        let view = NSVisualEffectView()
        view.blendingMode = .behindWindow
        view.material = material
        view.state = .active
        makeWindowTransparent(view)
        return view
    }

    func updateNSView(_ nsView: NSVisualEffectView, context: Context) {
        nsView.material = material
        makeWindowTransparent(nsView)
    }

    private func makeWindowTransparent(_ view: NSView) {
        // Deferred one turn: view.window is nil until the view is attached.
        Task { @MainActor in
            guard let window = view.window else { return }
            window.isOpaque = false
            window.backgroundColor = .clear
            // Let this view span the full window height, titlebar included, so the
            // chrome shares one continuous material with the panes below it rather
            // than sitting on its own lighter slab.
            window.styleMask.insert(.fullSizeContentView)
            window.titlebarAppearsTransparent = true
        }
    }
}
