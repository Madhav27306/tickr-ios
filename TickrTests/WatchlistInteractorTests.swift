import XCTest
import RxSwift
import RxTest
import RxBlocking
@testable import Tickr

final class WatchlistInteractorTests: XCTestCase {
    private var repository: FakeWatchlistRepository!
    private var market: ControllableMarketDataService!
    private var spy: WatchlistPresenterSpy!
    private var sut: WatchlistInteractor!
    private let scheduler = SerialDispatchQueueScheduler(qos: .userInitiated)

    override func setUp() {
        super.setUp()
        repository = FakeWatchlistRepository()
        market = ControllableMarketDataService()
        spy = WatchlistPresenterSpy()
        sut = WatchlistInteractor(
            repository: repository,
            marketDataService: market,
            observeScheduler: scheduler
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

        market.subject.onNext(Quote(symbol: "AAPL", price: 190, previousClose: 188, timestamp: Date()))
        market.subject.onNext(Quote(symbol: "MSFT", price: 1, previousClose: 1, timestamp: Date()))

        waitUntil(timeout: 2) { self.spy.quotes.count >= 1 }
        XCTAssertEqual(spy.quotes.count, 1)
        XCTAssertEqual(spy.quotes.first?.symbol, "AAPL")
        XCTAssertEqual(spy.quotes.first?.price, 190)
    }

    func testRefreshFailureSurfacesError() {
        repository.shouldThrow = true
        sut.refresh()
        XCTAssertEqual(spy.errors.count, 1)
    }

    func testMockQuoteStreamEmitsWithRxBlocking() throws {
        let service = MockMarketDataService()
        let quotes = try service.quoteStream(for: ["AAPL"])
            .take(1)
            .toBlocking(timeout: 2)
            .toArray()

        XCTAssertEqual(quotes.count, 1)
        XCTAssertEqual(quotes[0].symbol, "AAPL")
        XCTAssertGreaterThan(quotes[0].price, 0)
    }

    private func waitUntil(timeout: TimeInterval, predicate: @escaping () -> Bool) {
        let deadline = Date().addingTimeInterval(timeout)
        while Date() < deadline {
            if predicate() { return }
            RunLoop.current.run(until: Date().addingTimeInterval(0.01))
        }
    }
}
