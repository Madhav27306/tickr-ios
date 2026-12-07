import Foundation

struct PaperPosition: Equatable {
    let symbol: String
    let shares: Double
    let avgCost: Double
    let openedAt: Date?
}
