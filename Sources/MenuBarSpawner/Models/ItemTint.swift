import AppKit
import SwiftUI

enum ItemTint: String, CaseIterable, Sendable, Codable {
    case neutral, info, success, warning, error

    var nsColor: NSColor? {
        switch self {
        case .neutral: nil
        case .info:    .systemBlue
        case .success: .systemGreen
        case .warning: .systemYellow
        case .error:   .systemRed
        }
    }

    var color: Color? {
        nsColor.map(Color.init(nsColor:))
    }

    var label: String {
        rawValue.capitalized
    }
}
