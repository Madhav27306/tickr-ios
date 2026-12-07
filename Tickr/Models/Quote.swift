import Foundation

struct Quote: Equatable {
    let symbol: String
    let price: Double
    let previousClose: Double
    let timestamp: Date

    var change: Double {
        price - previousClose
    }

    var changePercent: Double {
        guard previousClose != 0 else { return 0 }
        return (change / previousClose) * 100
    }
}
