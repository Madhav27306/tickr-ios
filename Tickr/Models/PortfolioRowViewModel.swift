import Foundation

struct PortfolioRowViewModel: Equatable {
    let symbol: String
    let sharesText: String
    let avgCostText: String
    let marketValueText: String
    let pnlText: String
    let isProfit: Bool
    let isLoss: Bool
}

struct PortfolioSnapshotViewModel: Equatable {
    let cashText: String
    let equityText: String
    let totalPnLText: String
    let isTotalProfit: Bool
    let isTotalLoss: Bool
    let rows: [PortfolioRowViewModel]
}
