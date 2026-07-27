import Foundation

struct ActivityEntry: Identifiable {
    let id = UUID()
    let date: Date
    let action: String
    let detail: String
}
