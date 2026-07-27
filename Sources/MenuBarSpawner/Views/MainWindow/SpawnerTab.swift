import Foundation

enum SpawnerTab: String, CaseIterable, Identifiable {
    case items, activity, about

    var id: String { rawValue }

    var label: String {
        switch self {
        case .items:    "Items"
        case .activity: "Activity"
        case .about:    "About"
        }
    }
}
