import Foundation

enum TradeSide: Equatable {
    case buy
    case sell

    var title: String {
        switch self {
        case .buy: return "Buy"
        case .sell: return "Sell"
        }
    }
}
