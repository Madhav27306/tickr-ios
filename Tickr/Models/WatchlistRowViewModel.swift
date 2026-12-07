import Foundation

struct WatchlistRowViewModel: Equatable {
    let symbol: String
    let companyName: String
    let priceText: String
    let changePercentText: String
    let isChangePositive: Bool
    let isChangeNegative: Bool
}
