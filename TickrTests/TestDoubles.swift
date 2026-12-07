import Foundation
import RxSwift
@testable import Tickr

final class FakeWatchlistRepository: WatchlistRepository {
    var symbols: [StockSymbol] = []
    var seeded = false
    var shouldThrow = false

    func fetchWatchedSymbols() throws -> [StockSymbol] {
        if shouldThrow { throw TestError.repository }
        return symbols
    }

    func addSymbol(_ symbol: StockSymbol) throws {
        if shouldThrow { throw TestError.repository }
        if symbols.contains(where: { $0.symbol == symbol.symbol }) { return }
        symbols.append(symbol)
    }

    func deleteSymbol(_ symbol: String) throws {
        if shouldThrow { throw TestError.repository }
        symbols.removeAll { $0.symbol == symbol }
    }

    func isWatched(_ symbol: String) throws -> Bool {
        if shouldThrow { throw TestError.repository }
        return symbols.contains { $0.symbol == symbol }
    }

    func seedDefaultSymbolsIfNeeded() throws {
        if shouldThrow { throw TestError.repository }
        guard !seeded else { return }
        seeded = true
        symbols = [
            StockSymbol(symbol: "AAPL", companyName: "Apple Inc."),
            StockSymbol(symbol: "NVDA", companyName: "NVIDIA Corporation")
        ]
    }
}

final class FakePortfolioRepository: PortfolioRepository {
    var cash: Double = 100_000
    var positions: [PaperPosition] = []
    var ensureCalled = false
    var shouldThrow = false

    func ensureAccount() throws {
        if shouldThrow { throw TestError.repository }
        ensureCalled = true
    }

    func cashBalance() throws -> Double {
        if shouldThrow { throw TestError.repository }
        return cash
    }

    func fetchPositions() throws -> [PaperPosition] {
        if shouldThrow { throw TestError.repository }
        return positions
    }

    func position(for symbol: String) throws -> PaperPosition? {
        if shouldThrow { throw TestError.repository }
        return positions.first { $0.symbol == symbol }
    }

    func executeTrade(side: TradeSide, symbol: String, shares: Double, price: Double) throws {
        if shouldThrow { throw TestError.repository }
    }
}

final class ControllableMarketDataService: MarketDataService {
    let subject = PublishSubject<Quote>()
    var subscribedSymbols: [[String]] = []
    var history: [String: [PricePoint]] = [:]
    var statsMap: [String: SymbolStats] = [:]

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
        statsMap[symbol.uppercased()] ?? SymbolStats(open: 0, high: 0, low: 0, previousClose: 0, volume: 0)
    }
}

final class WatchlistPresenterSpy: WatchlistInteractorOutputProtocol {
    var symbolsUpdates: [[StockSymbol]] = []
    var quotes: [Quote] = []
    var errors: [Error] = []

    func didUpdateSymbols(_ symbols: [StockSymbol]) {
        symbolsUpdates.append(symbols)
    }

    func didReceiveQuote(_ quote: Quote) {
        quotes.append(quote)
    }

    func didFail(_ error: Error) {
        errors.append(error)
    }
}

final class PortfolioPresenterSpy: PortfolioInteractorOutputProtocol {
    var cashValues: [Double] = []
    var positionsUpdates: [[PaperPosition]] = []
    var quotes: [Quote] = []
    var errors: [Error] = []

    func didUpdate(cash: Double, positions: [PaperPosition]) {
        cashValues.append(cash)
        positionsUpdates.append(positions)
    }

    func didReceiveQuote(_ quote: Quote) {
        quotes.append(quote)
    }

    func didFail(_ error: Error) {
        errors.append(error)
    }
}

enum TestError: Error {
    case repository
}
