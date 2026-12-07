import Foundation
import RxSwift

final class MockMarketDataService: MarketDataService {
    struct Seed {
        let companyName: String
        let basePrice: Double
    }

    static let catalog: [String: Seed] = [
        "AAPL": Seed(companyName: "Apple Inc.", basePrice: 191.25),
        "MSFT": Seed(companyName: "Microsoft Corporation", basePrice: 428.60),
        "NVDA": Seed(companyName: "NVIDIA Corporation", basePrice: 912.40),
        "TSLA": Seed(companyName: "Tesla, Inc.", basePrice: 248.75),
        "AMZN": Seed(companyName: "Amazon.com, Inc.", basePrice: 186.30),
        "BTC": Seed(companyName: "Bitcoin", basePrice: 67_450.00)
    ]

    private let scheduler: SchedulerType
    private var prices: [String: Double] = [:]
    private var previousCloses: [String: Double] = [:]
    private let lock = NSLock()

    init(scheduler: SchedulerType = MainScheduler.instance) {
        self.scheduler = scheduler
        for (symbol, seed) in Self.catalog {
            prices[symbol] = seed.basePrice
            previousCloses[symbol] = seed.basePrice
        }
    }

    func quoteStream(for symbols: [String]) -> Observable<Quote> {
        let uniqueSymbols = Array(Set(symbols.filter { Self.catalog[$0] != nil })).sorted()
        guard !uniqueSymbols.isEmpty else {
            return Observable.empty()
        }

        let immediate = Observable.from(uniqueSymbols).map { [weak self] symbol -> Quote in
            self?.nextQuote(for: symbol, walk: false) ?? Quote(
                symbol: symbol,
                price: 0,
                previousClose: 0,
                timestamp: Date()
            )
        }

        let ticks = Observable<Int>
            .interval(.seconds(3), scheduler: scheduler)
            .flatMapLatest { [weak self] _ -> Observable<Quote> in
                guard let self else { return .empty() }
                return Observable.from(uniqueSymbols).map { symbol in
                    self.nextQuote(for: symbol, walk: true)
                }
            }

        return Observable.concat(immediate, ticks)
    }

    private func nextQuote(for symbol: String, walk: Bool) -> Quote {
        lock.lock()
        defer { lock.unlock() }

        let seed = Self.catalog[symbol]
        var price = prices[symbol] ?? seed?.basePrice ?? 0
        let previousClose = previousCloses[symbol] ?? price

        if walk {
            let volatility = max(price * 0.004, 0.05)
            let delta = Double.random(in: -volatility...volatility)
            price = max(price + delta, 0.01)
            prices[symbol] = price
        }

        return Quote(
            symbol: symbol,
            price: price,
            previousClose: previousClose,
            timestamp: Date()
        )
    }
}
