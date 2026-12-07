import Foundation
import RxSwift

final class MockMarketDataService: MarketDataService {
    static let shared = MockMarketDataService()

    struct Seed {
        let companyName: String
        let basePrice: Double
    }

    /// Well-known seeds; other directory symbols get a deterministic synthetic base.
    static let catalog: [String: Seed] = [
        "AAPL": Seed(companyName: "Apple Inc.", basePrice: 191.25),
        "MSFT": Seed(companyName: "Microsoft Corporation", basePrice: 428.60),
        "NVDA": Seed(companyName: "NVIDIA Corporation", basePrice: 912.40),
        "TSLA": Seed(companyName: "Tesla, Inc.", basePrice: 248.75),
        "AMZN": Seed(companyName: "Amazon.com, Inc.", basePrice: 186.30),
        "META": Seed(companyName: "Meta Platforms, Inc.", basePrice: 512.80),
        "GOOGL": Seed(companyName: "Alphabet Inc. Class A", basePrice: 175.40),
        "BTC": Seed(companyName: "Bitcoin", basePrice: 67_450.00),
        "ETH": Seed(companyName: "Ethereum", basePrice: 3_420.50)
    ]

    private let scheduler: SchedulerType
    private var prices: [String: Double] = [:]
    private var previousCloses: [String: Double] = [:]
    private var opens: [String: Double] = [:]
    private var highs: [String: Double] = [:]
    private var lows: [String: Double] = [:]
    private var volumes: [String: Double] = [:]
    private var histories: [String: [PricePoint]] = [:]
    private let lock = NSLock()

    init(scheduler: SchedulerType = MainScheduler.instance) {
        self.scheduler = scheduler
    }

    func quoteStream(for symbols: [String]) -> Observable<Quote> {
        let uniqueSymbols = Array(Set(symbols.map { $0.uppercased() }.filter { !$0.isEmpty })).sorted()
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

    func priceHistory(for symbol: String) -> [PricePoint] {
        lock.lock()
        defer { lock.unlock() }
        ensureStateLocked(for: symbol.uppercased())
        return histories[symbol.uppercased()] ?? []
    }

    func stats(for symbol: String) -> SymbolStats {
        lock.lock()
        defer { lock.unlock() }
        let key = symbol.uppercased()
        ensureStateLocked(for: key)
        return SymbolStats(
            open: opens[key] ?? 0,
            high: highs[key] ?? 0,
            low: lows[key] ?? 0,
            previousClose: previousCloses[key] ?? 0,
            volume: volumes[key] ?? 0
        )
    }

    private func nextQuote(for symbol: String, walk: Bool) -> Quote {
        lock.lock()
        defer { lock.unlock() }

        let key = symbol.uppercased()
        ensureStateLocked(for: key)

        var price = prices[key] ?? basePrice(for: key)
        let previousClose = previousCloses[key] ?? price

        if walk {
            let volatility = max(price * 0.004, key == "BTC" || key == "ETH" ? 5.0 : 0.05)
            let delta = Double.random(in: -volatility...volatility)
            price = max(price + delta, 0.01)
            prices[key] = price
            highs[key] = max(highs[key] ?? price, price)
            lows[key] = min(lows[key] ?? price, price)

            var history = histories[key] ?? []
            history.append(PricePoint(timestamp: Date(), price: price))
            if history.count > 78 {
                history.removeFirst(history.count - 78)
            }
            histories[key] = history

            volumes[key] = (volumes[key] ?? 0) + Double.random(in: 8_000...45_000)
        }

        return Quote(
            symbol: key,
            price: price,
            previousClose: previousClose,
            timestamp: Date()
        )
    }

    private func ensureStateLocked(for symbol: String) {
        guard prices[symbol] == nil else { return }

        let base = basePrice(for: symbol)
        let previousClose = base
        var generator = SeededGenerator(seed: UInt64(stableSeed(for: symbol)))

        var price = base * (1.0 + Double.random(in: -0.01...0.01, using: &generator))
        let open = price
        var high = price
        var low = price
        var history: [PricePoint] = []
        let start = Date().addingTimeInterval(-60 * 60 * 6.5)
        let steps = 78

        for index in 0..<steps {
            let volatility = max(base * 0.0035, symbol == "BTC" || symbol == "ETH" ? 8.0 : 0.04)
            let delta = Double.random(in: -volatility...volatility, using: &generator)
            price = max(price + delta, 0.01)
            high = max(high, price)
            low = min(low, price)
            let timestamp = start.addingTimeInterval(TimeInterval(index) * 5 * 60)
            history.append(PricePoint(timestamp: timestamp, price: price))
        }

        prices[symbol] = price
        previousCloses[symbol] = previousClose
        opens[symbol] = open
        highs[symbol] = high
        lows[symbol] = low
        volumes[symbol] = Double.random(in: 1_500_000...28_000_000, using: &generator)
        histories[symbol] = history
    }

    private func basePrice(for symbol: String) -> Double {
        if let seed = Self.catalog[symbol] {
            return seed.basePrice
        }
        let hash = abs(stableSeed(for: symbol))
        let bucket = Double((hash % 9000) + 1000) / 10.0
        if symbol == "BTC" { return 67_450 }
        if symbol == "ETH" { return 3_420.5 }
        return bucket
    }

    private func stableSeed(for symbol: String) -> Int {
        symbol.unicodeScalars.reduce(0) { partial, scalar in
            31 &* partial &+ Int(scalar.value)
        }
    }
}

/// Deterministic RNG so mock history/stats stay stable across launches for a symbol.
private struct SeededGenerator: RandomNumberGenerator {
    private var state: UInt64

    init(seed: UInt64) {
        state = seed == 0 ? 0x1234_5678_9ABC_DEF0 : seed
    }

    mutating func next() -> UInt64 {
        state = state &* 6364136223846793005 &+ 1
        return state
    }
}
