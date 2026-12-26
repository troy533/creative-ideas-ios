import Foundation

struct Idea: Identifiable, Hashable {
    let id = UUID()
    let title: String
    let detail: String
    let usefulness: String
}
