import XCTest
@testable import Tickr

final class PortfolioInteractorTests: XCTestCase {
    private var repository: FakePortfolioRepository!
    private var market: ControllableMarketDataService!
    private var spy: PortfolioPresenterSpy!
    private var sut: PortfolioInteractor!

    override func setUp() {
        super.setUp()
        repository = FakePortfolioRepository()
        market = ControllableMarketDataService()
        spy = PortfolioPresenterSpy()
        sut = PortfolioInteractor(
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

    func testStartEnsuresAccountAndReportsStartingCashWithNoPositions() {
        sut.start()

        XCTAssertTrue(repository.ensureCalled)
        XCTAssertEqual(spy.cashValues.last, 100_000)
        XCTAssertEqual(spy.positionsUpdates.last?.count, 0)
        XCTAssertTrue(market.subscribedSymbols.isEmpty)
    }

    func testRefreshWithPositionsSubscribesToThoseSymbols() {
        repository.positions = [
            PaperPosition(symbol: "AAPL", shares: 10, avgCost: 180, openedAt: Date()),
            PaperPosition(symbol: "NVDA", shares: 2, avgCost: 900, openedAt: Date())
        ]
        repository.cash = 95_000

        sut.refresh()

        XCTAssertEqual(spy.cashValues.last, 95_000)
        XCTAssertEqual(spy.positionsUpdates.last?.map(\.symbol), ["AAPL", "NVDA"])
        XCTAssertEqual(market.subscribedSymbols.last, ["AAPL", "NVDA"])
    }

    func testIncomingQuotesAreForwardedToPresenter() {
        repository.positions = [
            PaperPosition(symbol: "AAPL", shares: 5, avgCost: 100, openedAt: Date())
        ]
        sut.refresh()

        market.emit(Quote(symbol: "AAPL", price: 205.5, previousClose: 200, timestamp: Date()))

        TestWait.until(timeout: 2) { self.spy.quotes.count >= 1 }
        XCTAssertEqual(spy.quotes.count, 1)
        XCTAssertEqual(spy.quotes.first?.price, 205.5)
    }

    func testRefreshFailureSurfacesError() {
        repository.shouldThrow = true
        sut.refresh()
        XCTAssertEqual(spy.errors.count, 1)
    }

    func testQuoteStreamFiltersToSubscribedSymbolsOnly() {
        repository.positions = [
            PaperPosition(symbol: "AAPL", shares: 1, avgCost: 100, openedAt: Date())
        ]
        sut.refresh()

        market.emit(Quote(symbol: "MSFT", price: 2, previousClose: 2, timestamp: Date()))
        market.emit(Quote(symbol: "AAPL", price: 3, previousClose: 1, timestamp: Date()))

        TestWait.until(timeout: 2) { self.spy.quotes.count >= 1 }
        XCTAssertEqual(spy.quotes.map(\.symbol), ["AAPL"])
        XCTAssertEqual(spy.quotes.map(\.price), [3])
    }
}
