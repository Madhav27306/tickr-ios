import XCTest
@testable import Tickr

final class WatchlistInteractorTests: XCTestCase {
    private var repository: FakeWatchlistRepository!
    private var market: ControllableMarketDataService!
    private var spy: WatchlistPresenterSpy!
    private var sut: WatchlistInteractor!

    override func setUp() {
        super.setUp()
        repository = FakeWatchlistRepository()
        market = ControllableMarketDataService()
        spy = WatchlistPresenterSpy()
        sut = WatchlistInteractor(
            repository: repository,
            marketDataService: market
        )
        sut.presenter = spy
    }

    override func tearDown() {
        sut.stop()
        sut = nil
        spy = nil
        market = nil
        repository = nil
        super.tearDown()
    }

    func testStartSeedsDefaultSymbolsAndNotifiesPresenter() {
        sut.start()

        XCTAssertTrue(repository.seeded)
        XCTAssertEqual(spy.symbolsUpdates.count, 1)
        XCTAssertEqual(spy.symbolsUpdates[0].map(\.symbol), ["AAPL", "NVDA"])
        XCTAssertEqual(market.subscribedSymbols.last, ["AAPL", "NVDA"])
    }

    func testDeleteSymbolRemovesFromRepositoryAndResubscribes() {
        repository.symbols = [
            StockSymbol(symbol: "AAPL", companyName: "Apple Inc."),
            StockSymbol(symbol: "MSFT", companyName: "Microsoft Corporation")
        ]

        sut.deleteSymbol("AAPL")

        XCTAssertEqual(repository.symbols.map(\.symbol), ["MSFT"])
        XCTAssertEqual(spy.symbolsUpdates.last?.map(\.symbol), ["MSFT"])
        XCTAssertEqual(market.subscribedSymbols.last, ["MSFT"])
    }

    func testQuoteTicksAreForwardedToPresenter() {
        repository.symbols = [StockSymbol(symbol: "AAPL", companyName: "Apple Inc.")]
        sut.refresh()

        market.emit(Quote(symbol: "AAPL", price: 190, previousClose: 188, timestamp: Date()))
        market.emit(Quote(symbol: "MSFT", price: 1, previousClose: 1, timestamp: Date()))

        TestWait.until(timeout: 2) { self.spy.quotes.count >= 1 }
        XCTAssertEqual(spy.quotes.count, 1)
        XCTAssertEqual(spy.quotes.first?.symbol, "AAPL")
        XCTAssertEqual(spy.quotes.first?.price, 190)
    }

    func testRefreshFailureSurfacesError() {
        repository.shouldThrow = true
        sut.refresh()
        XCTAssertEqual(spy.errors.count, 1)
    }

    func testMockQuoteStreamEmitsFirstQuote() throws {
        let service = MockMarketDataService()
        let quote = try QuoteCollector.firstQuote(from: service, symbols: ["AAPL"])
        XCTAssertEqual(quote.symbol, "AAPL")
        XCTAssertGreaterThan(quote.price, 0)
    }
}
