import Foundation
import RxSwift

protocol MarketDataService {
    /// Emits quote ticks for the given symbols about every 3 seconds.
    func quoteStream(for symbols: [String]) -> Observable<Quote>

    /// Simulated intraday price history for charting.
    func priceHistory(for symbol: String) -> [PricePoint]

    /// Simulated session stats kept consistent with the mock quote stream.
    func stats(for symbol: String) -> SymbolStats
}
