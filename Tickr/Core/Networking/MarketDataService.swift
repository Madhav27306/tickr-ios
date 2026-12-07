import Foundation
import RxSwift

protocol MarketDataService {
    /// Emits quote ticks for the given symbols about every 3 seconds.
    func quoteStream(for symbols: [String]) -> Observable<Quote>
}
