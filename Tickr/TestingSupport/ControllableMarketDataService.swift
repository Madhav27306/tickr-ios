import Foundation
import RxSwift

/// Test double used by TickrTests via `@testable import Tickr`.
/// Lives in the app module so tests do not need to link/embed a second RxSwift.
final class ControllableMarketDataService: MarketDataService {
    private let subject = PublishSubject<Quote>()
    private(set) var subscribedSymbols: [[String]] = []
    var history: [String: [PricePoint]] = [:]
    var statsMap: [String: SymbolStats] = [:]

    func emit(_ quote: Quote) {
        subject.onNext(quote)
    }

    func quoteStream(for symbols: [String]) -> Observable<Quote> {
        subscribedSymbols.append(symbols)
        let allowed = Set(symbols.map { $0.uppercased() })
        return Observable.create { [subject] observer in
            subject.subscribe { event in
                switch event {
                case .next(let quote):
                    if allowed.contains(quote.symbol.uppercased()) {
                        observer.onNext(quote)
                    }
                case .error(let error):
                    observer.onError(error)
                case .completed:
                    observer.onCompleted()
                }
            }
        }
    }

    func priceHistory(for symbol: String) -> [PricePoint] {
        history[symbol.uppercased()] ?? []
    }

    func stats(for symbol: String) -> SymbolStats {
        statsMap[symbol.uppercased()]
            ?? SymbolStats(open: 0, high: 0, low: 0, previousClose: 0, volume: 0)
    }
}

enum QuoteCollector {
    enum CollectorError: Error {
        case timedOut
        case empty
    }

    /// Collects the first quote without requiring TickrTests to import RxBlocking.
    static func firstQuote(
        from service: MarketDataService,
        symbols: [String],
        timeout: TimeInterval = 2
    ) throws -> Quote {
        let semaphore = DispatchSemaphore(value: 0)
        var result: Quote?
        var failure: Error?

        let disposable = service.quoteStream(for: symbols)
            .take(1)
            .subscribe(
                onNext: { quote in
                    result = quote
                    semaphore.signal()
                },
                onError: { error in
                    failure = error
                    semaphore.signal()
                }
            )

        defer { disposable.dispose() }

        if semaphore.wait(timeout: .now() + timeout) == .timedOut {
            throw CollectorError.timedOut
        }
        if let failure {
            throw failure
        }
        guard let result else {
            throw CollectorError.empty
        }
        return result
    }
}
