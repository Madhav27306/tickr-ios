import Foundation

struct DetailViewModel: Equatable {
    let symbol: String
    let companyName: String
    let priceText: String
    let changePercentText: String
    let isChangePositive: Bool
    let isChangeNegative: Bool
    let openText: String
    let highText: String
    let lowText: String
    let previousCloseText: String
    let volumeText: String
    let history: [PricePoint]
    let isWatched: Bool
    let watchlistButtonTitle: String
}
