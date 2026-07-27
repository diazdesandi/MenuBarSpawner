import Foundation

enum ItemKindOption: String, CaseIterable {
    case symbol, image, spacer

    var label: String {
        switch self {
        case .symbol: "Symbol"
        case .image:  "Image"
        case .spacer: "Spacer"
        }
    }

    var systemImage: String {
        switch self {
        case .symbol: "app.badge"
        case .image:  "photo"
        case .spacer: "space"
        }
    }
}
